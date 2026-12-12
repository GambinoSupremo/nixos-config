{
  imports = [
    ./zen.nix # Zen browser, search, privacy
    ./ladybird.nix # Ladybird with the same search + privacy as Zen
    ./webapps.nix # sites in their own window
    ./programs.nix # what opens what, OBS, screenshots
    ./spotify.nix # Spotify with Noctalia's colors
    ./luciole.nix # Luciole file manager
    ./herdr.nix # Herdr terminal workspace with Don Layout
  ];
}
