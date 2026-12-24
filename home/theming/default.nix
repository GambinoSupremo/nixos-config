{
  imports = [
    ./gtk-cursor.nix # GTK theme, icons, cursor, file manager sidebar
    ./theme.nix # `theme` command: palette + matching wallpapers
    ./window-style.nix # Soft or Sharp windows
    ./papirus.nix # folder icons follow the accent color
    ./font.nix # `font` command: one coding font everywhere
  ];
}
