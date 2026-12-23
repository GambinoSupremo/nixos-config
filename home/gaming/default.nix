{
  imports = [
    ./battlenet.nix # Battle.net background sign-in, WoW launcher
    ./deadlock-coach.nix # opens the item helper when Deadlock starts
    ./deadlock-fov.nix # keeps Deadlock's wide camera after updates
    ./game-dnd.nix # auto Do Not Disturb while a fullscreen game is open
    ./vesktop-mic.nix # mutes Discord's mic during in-game push-to-talk
    ./steam-colours.nix # Steam's Millennium theme follows the Noctalia colours
  ];
}
