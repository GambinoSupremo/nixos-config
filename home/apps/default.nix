{
  imports = [
    ./zen.nix # Zen browser, search, privacy
    ./webapps.nix # sites in their own window
    ./default-apps.nix # what opens what
    ./app-settings.nix # OBS, btop, screenshot editor
    ./launchers.nix # fixed-up launcher entries (Signal, Discord, Lunatask...)
    ./spotify.nix # Spotify with Noctalia's colors
    ./luciole.nix # Luciole file manager
  ];
}
