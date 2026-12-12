# Custom options for my hosts: monitor IDs and desktop feature switches.
# Values are set in nixos/hosts/<host>/configuration.nix.
{ lib, ... }:

let
  displays = import ../hosts/desktop/displays.nix;
  monitorOption = name: defaults: {
    desc = lib.mkOption {
      type = lib.types.str;
      default = defaults.desc;
      description = "EDID description string for the ${name} monitor.";
    };
    model = lib.mkOption {
      type = lib.types.str;
      default = defaults.model;
      description = "Short model string reported by hyprctl/ddcutil for the ${name} monitor.";
    };
  };
in
{
  options.gav = {
    monitors = {
      main = monitorOption "main" displays.main;
      side = monitorOption "side" displays.side;
    };

    sessions = {
      umbriel = lib.mkEnableOption "the Umbriel session";
      mango = lib.mkEnableOption "the Mango session";
      niri = lib.mkEnableOption "the niri session";
    };

    features = {
      amd.enable = lib.mkEnableOption "AMD GPU drivers, LACT undervolting, and Wayland/Proton env";
      gaming.enable = lib.mkEnableOption "Steam, gamescope, GameMode, scx_bpfland, and game tools";
      streaming.enable = lib.mkEnableOption "Sunshine and Steam Remote Play virtual-display streaming";
      tuning.enable = lib.mkEnableOption "zram, ananicy-cpp, and low-priority Nix builds";
      espanso.enable = lib.mkEnableOption "Espanso Wayland text expansion";
      battlenetAutostart.enable = lib.mkEnableOption "Battle.net background sign-in at login";
    };
  };
}
