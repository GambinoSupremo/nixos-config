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
    ];
    text = ''
      # Streams push-to-talk muted; ones muted by hand aren't in here.
      held="$XDG_RUNTIME_DIR/vesktop-mic-held"
      streams() {
        pw-dump | jq -r '.[] | .info.props? // {}
          | select(."media.class" == "Stream/Input/Audio" and ."node.name" == "vesktop")
          | ."object.id"'
      }
      case "''${1:-}" in
        mute)
          streams | while read -r id; do
            [[ $(wpctl get-volume "$id") == *MUTED* ]] && continue
            echo "$id" >>"$held"
            wpctl set-mute "$id" 1
          done ;;
        unmute)
          [ -f "$held" ] || exit 0
          while read -r id; do wpctl set-mute "$id" 0 || true; done <"$held"
          rm -f "$held" ;;
        toggle)
          rm -f "$held"
          streams | while read -r id; do wpctl set-mute "$id" toggle; done ;;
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
