{
  imports = [
    ./desktop # Umbriel, Hyprland, Noctalia and small desktop tools
    ./theming # colors, icons, cursor
    ./apps # browser, web apps, default apps
    ./terminal # shell, git, editor
    ./gaming # game fixes (Steam itself is in nixos/features/gaming.nix)
    ./sync # backups and logs into the Obsidian vault
  ];

  home.stateVersion = "26.05";
}
