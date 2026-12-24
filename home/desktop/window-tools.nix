# Hyprland helpers used by keys and the System menu: screen zoom, and window look toggles.
{ pkgs, ... }:

let
  zoom = pkgs.writeShellApplication {
    name = "zoom";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      cur=$(hyprctl getoption cursor:zoom_factor -j | jq '.float')
      case "''${1:-in}" in
        in) new=$(jq -n "[$cur * 1.5, 8] | min") ;;
        out) new=$(jq -n "[$cur / 1.5, 1] | max") ;;
        *) new=1 ;;
      esac
      hyprctl eval "hl.config({ cursor = { zoom_factor = $new } })" >/dev/null
    '';
  };

  hypr-toggle = pkgs.writeShellApplication {
    name = "hypr-toggle";
    runtimeInputs = [
      pkgs.gawk
      pkgs.jq
      pkgs.alerts
    ];
    text = builtins.readFile ./window-tools/hypr-toggle.sh;
  };
in
{
  home.packages = [
    zoom
    hypr-toggle
  ];
}
