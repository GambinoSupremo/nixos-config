{ symlinkJoin, nautilus }:
# Backup file manager. Its "Show in folder" handler is dropped so Luciole gets those.
symlinkJoin {
  name = "nautilus-backup";
  paths = [ nautilus ];
  postBuild = "rm $out/share/dbus-1/services/org.freedesktop.FileManager1.service";
}
