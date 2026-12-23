# Luciole, Noctalia's file manager: opens folders, "Show in folder" and file dialogs.
# Nautilus stays installed as a backup (nixos/base/packages.nix).
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  home = "file://${config.home.homeDirectory}";
  place = label: uri: { inherit label uri; };
  pin = label: icon: uri: { inherit label icon uri; };
  # Sidebar groups and icons. The pins themselves are in home/theming/gtk-cursor.nix.
  sidebar = (pkgs.formats.toml { }).generate "luciole-state.toml" {
    schema_version = 1;
    places_customized = true;
    windows = [ ];
    bookmarks = [
      (place "Home" home)
      (place "Documents" "${home}/Documents")
      (place "Downloads" "${home}/Downloads")
      (place "Pictures" "${home}/Pictures")
      (place "Videos" "${home}/Videos")
      (place "Projects" "${home}/Projects")
      (pin "Notes" "notebook" "${home}/Documents/Personal")
      (pin "Screenshots" "screenshot" "${home}/Pictures/Screenshots")
      (pin "pCloud" "cloud" "${home}/pCloudDrive")
      (pin "NAS" "server" "file:///mnt/nas/personal")
      (pin "Plex" "movie" "file:///mnt/nas/plexmedia")
      (place "Trash" "trash:///")
    ];
    # Row numbers, counted from 0, that a group starts at.
    place_separators = [
      6
      8
      11
    ];
    place_separator_headings = {
      "6" = "Quick access";
      "8" = "Cloud and NAS";
    };
  };
in
{
  imports = [ inputs.luciole.homeModules.default ];

  programs.luciole = {
    enable = true;
    # Base settings; changes made in its Settings page win over these.
    settings.browser = {
      terminal_command = "ghostty";
      # The NAS has no Trash, so this is the only right-click delete there.
      show_permanent_deletion = true;
    };
  };

  # Only until the sidebar is rearranged in the app; after that the app's layout stays.
  home.activation.lucioleSidebar = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    state="${config.xdg.stateHome}/luciole/state.toml"
    if ! grep -qs '^places_customized = true' "$state"; then
      run install -Dm600 ${sidebar} "$state"
    fi
  '';
}
