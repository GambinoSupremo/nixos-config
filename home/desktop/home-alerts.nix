# Homelab alerts (the same ones my phone gets) as desktop notifications.
# The secret ntfy address goes in ~/.config/home-alerts/url; without it this stays off.
{
  pkgs,
  lib,
  host,
  ...
}:

let
  address = "%h/.config/home-alerts/url";
  # Kuma sends down alerts at priority 5 and recoveries at 2.
  notify = pkgs.writeShellScript "home-alerts-notify" ''
    urgency=normal
    [ "''${NTFY_PRIORITY:-3}" -ge 4 ] && urgency=critical
    [ "''${NTFY_PRIORITY:-3}" -le 2 ] && urgency=low
    exec ${pkgs.libnotify}/bin/notify-send --app-name="Home alerts" --urgency="$urgency" \
      "''${NTFY_TITLE:-Home alert}" "$NTFY_MESSAGE"
  '';
  subscribe = pkgs.writeShellScript "home-alerts" ''
    exec ${lib.getExe' pkgs.ntfy-sh "ntfy"} subscribe "$(< "$HOME/.config/home-alerts/url")" ${notify}
  '';
in
{
  systemd.user.services.home-alerts = lib.mkIf (!host.isVM) {
    Unit = {
      Description = "Uptime Kuma alerts as desktop notifications";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
      ConditionPathExists = address;
    };
    Service = {
      ExecStart = toString subscribe;
      # ntfy reconnects on its own; this covers it giving up.
      Restart = "always";
      RestartSec = 30;
    };
  };

  systemd.user.paths.home-alerts = lib.mkIf (!host.isVM) {
    Unit = {
      Description = "Wait for the home alert address";
      PartOf = [ "graphical-session.target" ];
    };
    Path.PathExists = address;
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
