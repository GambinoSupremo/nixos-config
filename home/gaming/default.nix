{
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  bootFortnite = pkgs.writeShellApplication {
    name = "boot-fortnite";
    runtimeInputs = [ pkgs.zenity ];
    text = ''
      zenity --question --title="Fortnite" --ok-label="Restart" \
        --text="Restart into NixOS (EAC)? Save your work first. After login, open Fortnite again to start Epic Games Launcher." || exit 0
      if ! /run/wrappers/bin/pkexec --disable-internal-agent /run/current-system/sw/bin/eac-reboot; then
        zenity --error --title="Fortnite" \
          --text="Restart cancelled or failed. If you approved the restart, the next boot may still use NixOS (EAC)."
        exit 1
      fi
    '';
  };
in
{
  imports = [
    ./battlenet.nix # Battle.net background sign-in, WoW launcher
    ./deadlock-coach.nix # opens the item helper when Deadlock starts
    ./deadlock-fov.nix # keeps Deadlock's wide camera after updates
    ./game-dnd.nix # auto Do Not Disturb while a fullscreen game is open
    ./vesktop-mic.nix # mutes Discord's mic during in-game push-to-talk
    ./steam-colours.nix # Steam's Millennium theme follows the Noctalia colours
  ];

  # Each boot entry has its own system configuration and launcher.
  xdg.desktopEntries.fortnite = lib.mkIf (osConfig.boot.eac.enable or false) {
    name = "Fortnite";
    genericName = "Boot to Fortnite";
    exec =
      if osConfig.boot.eac.isEacSystem then
        lib.getExe pkgs.epic-games-launcher
      else
        lib.getExe bootFortnite;
    icon = "EpicGamesLauncher";
    categories = [ "Game" ];
    settings.Keywords = "fortnite;eac;boot;reboot;epic;game;Boot to Fortnite;";
  };
}
