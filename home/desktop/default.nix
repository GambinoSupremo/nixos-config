{
  imports = [
    ./dotfiles.nix # copies my dotfiles repo into ~/.config
    ./noctalia.nix # the bar, launcher and wallpapers
    ./menu.nix # system menu
    ./shortcuts.nix # shortcut list and the Super+Shift+/ sheet
    ./capture-tools.nix # OCR, webcam bubble, recording fixes
    ./window-tools.nix # screen zoom, window look toggles (Hyprland)
    ./downloads.nix # old downloads go to the Trash after 14 days
    ./remind.nix # Super+Shift+R / `r`: Lunatask quick add
    ./quick-thought.nix
    ./voice-note.nix # Super+Alt+D: record a voice note
    ./espanso.nix # type :smile: and get the emoji
    ./screensaver.nix # screensaver and idle timeouts
    ./dictation.nix # Super+D speech to text
    ./philips-input.nix # flip the Philips between this PC and the work Mac
    ./home-alerts.nix # homelab alerts as desktop notifications
    ./bluetooth.nix # quieter Bluetooth
    ./umbriel.nix # Umbriel session, kept close to Hyprland
  ];
}
