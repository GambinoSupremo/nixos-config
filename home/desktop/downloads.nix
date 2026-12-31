# downloads-cleanup: once a day, anything untouched in ~/Downloads for 14 days goes to the Trash.
{ pkgs, ... }:

let
  downloads-cleanup = pkgs.writeShellApplication {
    name = "downloads-cleanup";
    runtimeInputs = [
      pkgs.findutils
      pkgs.glib
    ];
    text = ''
      shopt -s nullglob
      for item in "$HOME"/Downloads/*; do
        # A folder stays while anything inside it is newer than 14 days.
        recent=$(find "$item" -newerct "14 days ago" -print -quit)
        if [ -z "$recent" ]; then
          gio trash -- "$item" && echo "To the Trash: $item"
        fi
      done
    '';
  };
in
{
  systemd.user.services.downloads-cleanup = {
    Unit.Description = "Move old downloads to the Trash";
    Service = {
      Type = "oneshot";
      ExecStart = "${downloads-cleanup}/bin/downloads-cleanup";
    };
  };
  systemd.user.timers.downloads-cleanup = {
    Unit.Description = "Tidy Downloads once a day";
    Timer = {
      OnCalendar = "daily";
      Persistent = true; # catches up if the PC was off
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
