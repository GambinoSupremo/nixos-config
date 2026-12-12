# Screensaver: text effects full screen on every monitor, gone on any input.
# Starts after 5 idle minutes, screens off after 10, never while gaming.
{
  pkgs,
  lib,
  osConfig,
  ...
}:

let
  logo = pkgs.runCommand "screensaver-logo" { } ''
    ${pkgs.figlet}/bin/figlet -f slant gavos >$out
  '';

  # Runs inside each fullscreen terminal.
  loop = pkgs.writeShellScript "screensaver-loop" ''
    printf '\e[?25l'
    while :; do
      printf '\e[2J\e[H'
      ${pkgs.terminaltexteffects}/bin/tte -i ${logo} --frame-rate 120 \
        --canvas-width 0 --canvas-height 0 --anchor-canvas c --anchor-text c \
        --random-effect --no-eol --no-restore-cursor
      sleep 3
    done
  '';

  screensaver = pkgs.writeShellApplication {
    name = "screensaver";
    runtimeInputs = [
      pkgs.jq
      pkgs.procps
      pkgs.swayidle
      pkgs.util-linux
    ]
    ++ lib.optional osConfig.gav.sessions.umbriel osConfig.programs.umbriel.package;
    text = ''
      hypr() { [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl version >/dev/null 2>&1; }
      umbriel_up() { [ -n "''${UMBRIEL_SOCKET:-}" ] && command -v umbriel >/dev/null 2>&1; }

      # A Steam game, or any fullscreen window that isn't the screensaver itself.
      gaming() {
        pgrep -f 'SteamLaunc[h] AppId=' >/dev/null && return 0
        if hypr; then
          hyprctl clients -j | jq -e 'any(.[]; .fullscreen >= 2 and ((.class // "") | startswith("com.ghostty.screensaver") | not))' >/dev/null && return 0
        elif umbriel_up; then
          umbriel windows --json | jq -e 'any(.[]; .fullscreen == true and ((.app_id // "") | startswith("com.ghostty.screensaver") | not))' >/dev/null && return 0
        fi
        return 1
      }

      start() {
        pgrep -f 'ghostty .*--class=com\.ghostty\.screensaver' >/dev/null && exit 0
        if hypr; then
          hyprctl monitors -j | jq -r '.[] | select(.disabled | not) | .name' | while read -r m; do
            hyprctl dispatch "hl.dsp.exec_cmd(\"ghostty --gtk-single-instance=false --class=com.ghostty.screensaver --background=000000 --background-opacity=1 --font-size=28 --confirm-close-surface=false -e ${loop}\", { monitor = \"$m\", fullscreen = true })" >/dev/null
          done
        elif umbriel_up; then
          umbriel outputs --json | jq -r '.[] | select(.powered) | .description' | while IFS= read -r desc; do
            case "$desc" in
              *"${osConfig.gav.monitors.main.model}"*) cls=com.ghostty.screensaver.alienware ;;
              *"${osConfig.gav.monitors.side.model}"*) cls=com.ghostty.screensaver.philips ;;
              *) cls=com.ghostty.screensaver ;;
            esac
            setsid ghostty --gtk-single-instance=false --class="$cls" \
              --background=000000 --background-opacity=1 --font-size=28 \
              --confirm-close-surface=false -e ${loop} </dev/null >/dev/null 2>&1 &
          done
          umbriel msg cursor-hide >/dev/null 2>&1 || true
        else
          exit 0
        fi
        # Any key or mouse movement ends it, whoever started it.
        setsid swayidle timeout 2 true resume "$0 stop" </dev/null >/dev/null 2>&1 &
      }

      stop() {
        pkill -f 'ghostty .*--class=com\.ghostty\.screensaver' || true
        pkill -f 'swayidle timeout 2 true resume .*screensaver stop' || true
      }

      case "''${1:-start}" in
        start) start ;;
        stop) stop ;;
        idle) gaming || start ;;
        screen-off) gaming || noctalia msg dpms-off ;;
        *) echo "usage: screensaver [start|stop|idle|screen-off]" >&2; exit 1 ;;
      esac
    '';
  };
in
{
  home.packages = [ screensaver ];

  # Noctalia reads every .toml here on top of config.toml.
  xdg.configFile."noctalia/idle.toml".text = ''
    [idle.behavior.screensaver]
    timeout = 300
    action = "command"
    command = "screensaver idle"
    resume_command = "screensaver stop"

    [idle.behavior.screen-off]
    timeout = 600
    action = "command"
    command = "screensaver screen-off"
    resume_command = "noctalia msg dpms-on"
  '';
}
