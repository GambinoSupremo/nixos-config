# GTK theme and icons, file manager sidebar pins, mouse cursor, Qt app style.
{ config, pkgs, ... }:

{
  # --- GTK theme and icons ---
  gtk = {
    enable = true;
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
    # Sidebar pins for Luciole and Nautilus. Add them here; pinning in the app won't stick.
    gtk3.bookmarks = [
      # Downloads, Documents and the like are always listed. Headings: home/apps/luciole.nix.
      "file://${config.home.homeDirectory}/Documents/Personal Notes"
      "file://${config.home.homeDirectory}/Pictures/Screenshots"
      "file://${config.home.homeDirectory}/pCloudDrive pCloud"
      # Real folders, not smb:// links, so Luciole can delete in them.
      "file:///mnt/nas/personal NAS"
      "file:///mnt/nas/plexmedia Plex"
    ];
  };

  # --- Cursor ---
  home.pointerCursor = {
    enable = true;
    gtk.enable = true;
    name = "Bibata-Modern-Ice";
    package = pkgs.bibata-cursors;
    size = 24;
  };

  # --- Qt apps ---
  # Qt apps take their colors from Noctalia through qt6ct. papirus.nix writes
  # ~/.config/qt6ct/qt6ct.conf, since its icons change with light and dark.
}
