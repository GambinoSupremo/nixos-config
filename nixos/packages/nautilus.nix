{ pkgs }:
let
  # Backup file manager. Its "Show in folder" handler is dropped so Luciole gets those.
  nautilusBackup = pkgs.symlinkJoin {
    name = "nautilus-backup";
    paths = [ pkgs.nautilus ];
    postBuild = "rm $out/share/dbus-1/services/org.freedesktop.FileManager1.service";
  };
in
nautilusBackup
