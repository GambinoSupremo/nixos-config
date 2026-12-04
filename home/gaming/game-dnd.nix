# Automatically turns Noctalia Do Not Disturb on while a fullscreen game is open,
# and back off when it closes (leaves manual Do Not Disturb alone).
{
  config,
  lib,
  pkgs,
  osConfig,
  host,
  ...
}:

let
  noctalia = lib.getExe config.programs.noctalia.package;
  umbriel =
    if osConfig.gav.sessions.umbriel then
      lib.getExe' osConfig.programs.umbriel.package "umbriel"
    else
      "";
  hyprctl = lib.getExe' osConfig.programs.hyprland.package "hyprctl";

  game-dnd = pkgs.writeScript "game-dnd" ''
    #!${pkgs.python3}/bin/python3 -I
    import json, os, re, signal, socket, stat, subprocess, sys, time

    NOCTALIA = "${noctalia}"
    UMBRIEL = "${umbriel}"
    HYPRCTL = "${hyprctl}"
    GAME_RE = re.compile(r"^(steam_app_.*|.*\.exe|dota2|gamescope)$", re.I)

    auto_on = False

    def dnd_status():
        r = subprocess.run([NOCTALIA, "msg", "notification-dnd-status"], capture_output=True, text=True)
        return r.stdout.strip() if r.returncode == 0 else None

    def set_dnd(state):
        subprocess.run([NOCTALIA, "msg", "notification-dnd-set", state], check=False, stdout=subprocess.DEVNULL)

    def sync(has_game):
        global auto_on
        if has_game and not auto_on:
            if dnd_status() == "off":
                set_dnd("on")
                auto_on = True
        elif not has_game and auto_on:
            set_dnd("off")
            auto_on = False

    def is_game(app_id, title):
        if not app_id or not GAME_RE.match(app_id):
            return False
        if title in ("Launcher", "broken") or title.startswith("Battle.net"):
            return False
        return True

    def on_exit(_sig, _frame):
        if auto_on:
            set_dnd("off")
        sys.exit(0)

    signal.signal(signal.SIGTERM, on_exit)
    signal.signal(signal.SIGINT, on_exit)

    def has_umbriel_socket():
        p = os.environ.get("UMBRIEL_SOCKET", "")
        try:
            return bool(p) and stat.S_ISSOCK(os.stat(p).st_mode)
        except OSError:
            return False

    def watch_umbriel():
        proc = subprocess.Popen([UMBRIEL, "subscribe", "windows"], stdout=subprocess.PIPE, text=True)
        try:
            assert proc.stdout is not None
            for line in proc.stdout:
                try:
                    msg = json.loads(line)
                except json.JSONDecodeError:
                    continue
                wins = msg.get("data")
                if not isinstance(wins, list):
                    continue
                sync(any(
                    w.get("fullscreen") is True and is_game(w.get("app_id", ""), w.get("title", ""))
                    for w in wins if isinstance(w, dict)
                ))
        finally:
            proc.terminate()
            proc.wait()

    def check_hypr():
        r = subprocess.run([HYPRCTL, "clients", "-j"], capture_output=True, text=True)
        if r.returncode != 0:
            return
        try:
            wins = json.loads(r.stdout)
        except json.JSONDecodeError:
            return
        if not isinstance(wins, list):
            return
        sync(any(
            (w.get("fullscreen") or 0) != 0 and is_game(w.get("class", ""), w.get("title", ""))
            for w in wins if isinstance(w, dict)
        ))

    def watch_hypr(sig):
        sock_path = os.path.join(os.environ.get("XDG_RUNTIME_DIR", ""), "hypr", sig, ".socket2.sock")
        check_hypr()
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
            s.connect(sock_path)
            buf = ""
            while True:
                chunk = s.recv(4096)
                if not chunk:
                    break
                buf += chunk.decode("utf-8", "replace")
                while "\n" in buf:
                    line, buf = buf.split("\n", 1)
                    if line.startswith(("openwindow>>", "closewindow>>", "fullscreen>>", "windowtitlev2>>")):
                        check_hypr()

    while True:
        try:
            if UMBRIEL and has_umbriel_socket():
                watch_umbriel()
            elif os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
                watch_hypr(os.environ["HYPRLAND_INSTANCE_SIGNATURE"])
            else:
                time.sleep(5)
                continue
        except OSError:
            pass
        time.sleep(2)
  '';
in
lib.mkIf (!host.isVM) {
  systemd.user.services.game-dnd = {
    Unit = {
      Description = "Enable Do Not Disturb while a fullscreen game is open";
      After = [
        "graphical-session.target"
        "noctalia.service"
      ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = toString game-dnd;
      Restart = "always";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
