# vesktop-mic mute|unmute|toggle: silences only Vesktop's copy of the mic, so in-game
# voice still hears you. vesktop-ptt watches push-to-talk keys passively on non-Hyprland sessions.
{
  lib,
  pkgs,
  host,
  ...
}:

let
  vesktop-mic = pkgs.writeShellApplication {
    name = "vesktop-mic";
    runtimeInputs = [
      pkgs.pipewire
      pkgs.wireplumber
      pkgs.jq
    ];
    text = ''
      case "''${1:-}" in
        mute) m=1 ;;
        unmute) m=0 ;;
        toggle) m=toggle ;;
        *) echo "usage: vesktop-mic mute|unmute|toggle" >&2; exit 1 ;;
      esac
      pw-dump | jq -r '.[] | .info.props? // {}
        | select(."media.class" == "Stream/Input/Audio" and ."node.name" == "vesktop")
        | ."object.id"' | while read -r id; do wpctl set-mute "$id" "$m"; done
    '';
  };

  # Passive evdev watcher so games still receive KP_0 (Caps Lock) / Scroll Lock.
  vesktop-ptt = pkgs.writeScript "vesktop-ptt" ''
    #!${pkgs.python3}/bin/python3 -I
    import fcntl, os, struct, subprocess, sys, time

    if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        sys.exit(0)

    EV_KEY = 1
    PTT_CODES = {82, 70}  # KEY_KP0 (keyd Caps Lock), KEY_SCROLLLOCK
    EVIOCGNAME_256 = 0x81004506
    EVENT_FMT = "qqHHi"
    EVENT_SIZE = struct.calcsize(EVENT_FMT)
    MIC = "${lib.getExe vesktop-mic}"

    def find_keyd():
        for name in sorted(os.listdir("/dev/input")):
            if not name.startswith("event"):
                continue
            path = f"/dev/input/{name}"
            try:
                fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
                try:
                    buf = bytearray(256)
                    fcntl.ioctl(fd, EVIOCGNAME_256, buf)
                    dev = buf.split(b"\0", 1)[0].decode("utf-8", "replace")
                finally:
                    os.close(fd)
                if dev == "keyd virtual keyboard":
                    return path
            except OSError:
                pass
        return None

    held = set()
    while True:
        path = find_keyd()
        if not path:
            time.sleep(2)
            continue
        try:
            fd = os.open(path, os.O_RDONLY)
        except OSError:
            time.sleep(2)
            continue
        try:
            while True:
                data = os.read(fd, EVENT_SIZE)
                if len(data) != EVENT_SIZE:
                    break
                _, _, etype, code, val = struct.unpack(EVENT_FMT, data)
                if etype != EV_KEY or code not in PTT_CODES:
                    continue
                if val == 1:
                    was_empty = not held
                    held.add(code)
                    if was_empty:
                        subprocess.run([MIC, "mute"], check=False)
                elif val == 0 and code in held:
                    held.discard(code)
                    if not held:
                        subprocess.run([MIC, "unmute"], check=False)
        except OSError:
            pass
        finally:
            os.close(fd)
            if held:
                held.clear()
                subprocess.run([MIC, "unmute"], check=False)
        time.sleep(1)
  '';
in
{
  home.packages = [ vesktop-mic ];

  systemd.user.services.vesktop-ptt = lib.mkIf (!host.isVM) {
    Unit = {
      Description = "Mute Vesktop mic while push-to-talk key is held";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
      ConditionEnvironment = "!HYPRLAND_INSTANCE_SIGNATURE";
    };
    Service = {
      ExecStart = toString vesktop-ptt;
      Restart = "on-failure";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
