{
  imports = [
    ./backup.nix # nightly NAS -> pCloud backup
    ./pcloud.nix # keeps pCloud Drive connected
    ./nas-mount.nix # login file for the NAS folders in /mnt/nas
    ./daily-note.nix # where the daily notes live (used by game-log)
    ./game-log.nix # Steam playtime into the daily note
    ./kobo-sync.nix # Kobo reading log into Books notes
  ];
}
