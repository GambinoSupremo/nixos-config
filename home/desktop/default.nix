{
  imports = [
    ./dotfiles.nix # copies my dotfiles repo into ~/.config
    ./noctalia.nix # the bar, launcher and wallpapers
    ./menu.nix # system menu + keybind cheatsheet
    ./capture-tools.nix # zoom, OCR, webcam bubble, recording fixes
    ./remind.nix # Super+Shift+R / `r`: Lunatask quick add
    ./quick-thought.nix
    ./espanso.nix # type :smile: and get the emoji
    ./screensaver.nix # screensaver and idle timeouts
    ./dictation.nix # Super+D speech to text
    ./philips-input.nix # flip the Philips between this PC and the work Mac
    ./home-alerts.nix # homelab alerts as desktop notifications
    ./bluetooth.nix # quieter Bluetooth
    ./umbriel.nix # Umbriel session, kept close to Hyprland
  ];
}
