# Custom options for my hosts: monitor IDs and desktop feature switches.
# Values are set in nixos/hosts/<host>/configuration.nix.
{ lib, ... }:

let
  monitorOption = name: {
    desc = lib.mkOption {
      type = lib.types.str;
      description = "EDID description string for the ${name} monitor.";
    };
    model = lib.mkOption {
      type = lib.types.str;
      description = "Short model string reported by hyprctl/ddcutil for the ${name} monitor.";
    };
  };
in
{
  options.gav = {
    monitors = {
      main = monitorOption "main";
      side = monitorOption "side";
    };

    sessions.umbriel = lib.mkEnableOption "the Umbriel session";

    features = {
      amd.enable = lib.mkEnableOption "AMD GPU drivers, LACT undervolting, and Wayland/Proton env";
      gaming.enable = lib.mkEnableOption "Steam, gamescope, GameMode, scx_bpfland, and the game helpers in home/gaming";
      streaming.enable = lib.mkEnableOption "Sunshine and Steam Remote Play virtual-display streaming";
      tuning.enable = lib.mkEnableOption "zram, ananicy-cpp, and low-priority Nix builds";
      espanso.enable = lib.mkEnableOption "Espanso Wayland text expansion";
      dictation.enable = lib.mkEnableOption "speech to text on Super+D (home/desktop/dictation.nix)";
      officeLights.enable = lib.mkEnableOption "Hue office lights that follow the day and the theme (home/theming/office-lights.nix)";
      sync.enable = lib.mkEnableOption "NAS backup, pCloud, homelab alerts, and game and Kobo logs (home/sync)";
      battlenetAutostart.enable = lib.mkEnableOption "Battle.net background sign-in at login";
    };
  };
}
