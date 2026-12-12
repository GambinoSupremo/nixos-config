# vesktop-mic mute|unmute|toggle: silences only Vesktop's copy of the mic, so in-game
# voice still hears you. vesktop-ptt watches push-to-talk keys passively on non-Hyprland sessions.
{
  lib,
  pkgs,
  host,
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
  vesktop-ptt = pkgs.writeScript "vesktop-ptt" (
    render ./vesktop-ptt.py {
      inherit (pkgs) python3;
      mic = lib.getExe vesktop-mic;
    }
  );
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
