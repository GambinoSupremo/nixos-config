# Keeps pCloud Drive connected: waits for the network, and restarts it if it dies.
{
  pkgs,
  lib,
  osConfig,
  ...
}:

lib.mkIf osConfig.gav.features.sync.enable {
  systemd.user.services.pcloud = {
    Unit = {
      Description = "pCloud Drive";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      # Started offline, it forgets the login and shows the sign-in window.
      ExecStartPre = pkgs.writeShellScript "pcloud-wait" ''
        until ${lib.getExe pkgs.curl} -s -o /dev/null -m 10 https://api.pcloud.com; do sleep 5; done
        # A copy opened by hand would make this one quit.
        if ${pkgs.procps}/bin/pkill -x pcloud.bin; then sleep 3; fi
      '';
      ExecStart = lib.getExe' pkgs.pcloud "pcloud";
      # Clears a dead mount so the next start can use the folder.
      ExecStopPost = "-/run/wrappers/bin/fusermount3 -uzq %h/pCloudDrive";
      TimeoutStartSec = "infinity";
      Restart = "always";
      RestartSec = 15;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  # pCloud writes its own autostart entry; an empty unit masks it.
  xdg.configFile."systemd/user/app-pcloud@autostart.service".text = "";
}
