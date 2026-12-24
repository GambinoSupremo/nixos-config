# Automatically turns Noctalia Do Not Disturb on while a fullscreen game is open,
# and back off when it closes (leaves manual Do Not Disturb alone).
{
  config,
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  render = import ../../lib/render.nix;
  noctalia = lib.getExe config.programs.noctalia.package;
  umbriel =
    if osConfig.gav.sessions.umbriel then
      lib.getExe' osConfig.programs.umbriel.package "umbriel"
    else
      "";
  hyprctl = lib.getExe' osConfig.programs.hyprland.package "hyprctl";

  game-dnd = pkgs.writeScript "game-dnd" (
    render ./game-dnd.py {
      inherit noctalia umbriel hyprctl;
      inherit (pkgs) python3;
    }
  );
in
lib.mkIf osConfig.gav.features.gaming.enable {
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
