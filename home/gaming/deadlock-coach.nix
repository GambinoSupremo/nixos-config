# Opens Deadlock Coach (~/Projects/deadlock-coach, runs from its folder) with the game.
{
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  # Super+Alt+G: show or hide its panel over the game.
  deadlock-coach-panel = pkgs.writeShellApplication {
    name = "deadlock-coach-panel";
    runtimeInputs = [
      pkgs.glib
      pkgs.systemd
    ];
    text = ''
      busctl --user status local.DeadlockCoach >/dev/null 2>&1 || exit 0
      exec gapplication action local.DeadlockCoach panel
    '';
  };
in
lib.mkIf osConfig.gav.features.gaming.enable {
  home.packages = [ deadlock-coach-panel ];

  systemd.user.services.deadlock-coach = {
    Unit = {
      Description = "Deadlock Coach";
      ConditionPathExists = "%h/Projects/deadlock-coach/deadlock-coach";
    };
    Service = {
      Environment = "PATH=${
        lib.makeBinPath [
          pkgs.bash
          pkgs.coreutils
          pkgs.nix
        ]
      }";
      ExecStart = "${lib.getExe pkgs.bash} %h/Projects/deadlock-coach/deadlock-coach --auto";
    };
  };

  # The game writes this log from launch to exit; the app closes itself afterwards.
  systemd.user.paths.deadlock-coach = {
    Unit.Description = "Notice when Deadlock starts";
    Path.PathModified = "%h/.local/share/Steam/steamapps/common/Deadlock/game/citadel/console.log";
    Install.WantedBy = [ "default.target" ];
  };
}
