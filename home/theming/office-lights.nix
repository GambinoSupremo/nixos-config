# Office Hue lights follow the time of day and the theme, and a warm theme
# comes on at sunset. Pair once with `openhue setup`.
{
  config,
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  render = import ../../lib/render.nix;

  # Desk lamp first (it lights the wall), then the two floor lamps, then the accent.
  colors = saturation: desk: corner: flag: gold: {
    inherit saturation;
    colors = {
      "Gavin 3" = desk;
      "Gavin 1" = corner;
      "Gavin 2" = flag;
      "Gold Lamp" = gold;
    };
  };

  settings = {
    room = "Gavin";
    accent = "Gold Lamp"; # keeps the theme's color during the day
    themes = {
      Nord = colors 0.6 "5E81AC" "88C0D0" "8FBCBB" "8F7FD0";
      Gruvbox = colors 0.7 "D79921" "FABD2F" "98971A" "D65D0E";
      Everforest = colors 0.55 "DBBC7F" "83C092" "A7C080" "E69875";
      Catppuccin = colors 0.5 "B4BEFE" "CBA6F7" "89B4FA" "FAB387";
    };
    # Every other theme: the accent color, turned this many degrees per light.
    turns = {
      "Gavin 3" = 0;
      "Gavin 1" = 25;
      "Gavin 2" = -25;
      "Gold Lamp" = 50;
    };
  };

  office-lights = pkgs.writeScriptBin "office-lights" (
    render ./scripts/office-lights.py {
      inherit (pkgs) python3;
      settings = builtins.toJSON settings;
      systemctl = lib.getExe' pkgs.systemd "systemctl";
      hyprctl = lib.getExe' osConfig.programs.hyprland.package "hyprctl";
      umbriel = lib.optionalString osConfig.gav.sessions.umbriel (
        lib.getExe' osConfig.programs.umbriel.package "umbriel"
      );
    }
  );
in
lib.mkIf osConfig.gav.features.officeLights.enable {
  home.packages = [
    office-lights
    pkgs.openhue-cli
  ];

  systemd.user.services.office-lights = {
    Unit = {
      Description = "Office lights follow the day and the theme";
      ConditionPathExists = "%h/.openhue/config.yaml";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${office-lights}/bin/office-lights run";
      Restart = "on-failure";
      RestartSec = 30;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
