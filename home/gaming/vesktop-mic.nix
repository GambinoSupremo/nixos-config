# vesktop-mic mute|unmute|toggle: silences only Vesktop's copy of the mic, so in-game
# voice still hears you. vesktop-ptt watches push-to-talk keys passively on non-Hyprland sessions.
{
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  render = import ../../lib/render.nix;
  vesktop-mic = pkgs.writeShellApplication {
    name = "vesktop-mic";
    runtimeInputs = [
      pkgs.pipewire
      pkgs.wireplumber
      pkgs.jq
      pkgs.gnugrep
      pkgs.util-linux # flock
    ];
    text = ''
      started=''${EPOCHREALTIME/./}
      # Streams push-to-talk muted, as "<id> <serial>"; ones muted by hand aren't in here.
      held="$XDG_RUNTIME_DIR/vesktop-mic-held"
      # One at a time. A press that gets here after its own release does nothing.
      exec 9>"$held.lock"
      flock 9
      # IDs get reused by other apps, serials never do.
      streams() {
        pw-dump | jq -r '.[] | .info.props? // {}
          | select(."media.class" == "Stream/Input/Audio" and ."node.name" == "vesktop")
          | "\(."object.id") \(."object.serial")"'
      }
      case "''${1:-}" in
        mute)
          released=$(cat "$held.released" 2>/dev/null || echo 0)
          [ "$started" -gt "$released" ] || exit 0
          streams | while read -r id serial; do
            volume=$(wpctl get-volume "$id") || continue
            [[ $volume == *MUTED* ]] && continue
            echo "$id $serial" >>"$held"
            wpctl set-mute "$id" 1 || true
          done ;;
        unmute)
          echo "$started" >"$held.released"
          [ -s "$held" ] || exit 0
          current=$(streams)
          failed=""
          while read -r row; do
            grep -qxF -- "$row" <<<"$current" || continue # that stream is gone
            wpctl set-mute "''${row%% *}" 0 || failed+="$row"$'\n'
          done <"$held"
          # Anything that failed is tried again on the next release.
          printf '%s' "$failed" >"$held" ;;
        toggle)
          rm -f "$held"
          streams | while read -r id _; do wpctl set-mute "$id" toggle; done ;;
        *) echo "usage: vesktop-mic mute|unmute|toggle" >&2; exit 1 ;;
      esac
    '';
  };

  # Passive evdev watcher so games still receive KP_0 (Caps Lock) / Scroll Lock.
  vesktop-ptt = pkgs.writeScript "vesktop-ptt" (
    render ./vesktop-ptt.py {
      inherit (pkgs) python3;
      mic = lib.getExe vesktop-mic;
    }
  );
in
lib.mkIf osConfig.gav.features.gaming.enable {
  home.packages = [ vesktop-mic ];

  systemd.user.services.vesktop-ptt = {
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
