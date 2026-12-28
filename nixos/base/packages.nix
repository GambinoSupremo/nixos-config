# Programs installed for everyone. Anything with its own settings block
# (Steam, fish, OBS...) is switched on where those settings live instead.
{ pkgs, ... }:

let
  soneFreshMixes = pkgs.callPackage ../packages/sone.nix { };
  nautilusBackup = pkgs.callPackage ../packages/nautilus.nix { };
  vesktopFixed = pkgs.callPackage ../packages/vesktop.nix { };
  asepriteFixed = pkgs.callPackage ../packages/aseprite.nix { };
  keeperCommander = pkgs.callPackage ../packages/keeper-commander.nix { };
in
{
  environment.systemPackages = with pkgs; [

    # --- Terminal ---
    ghostty
    eza
    ripgrep
    fd
    tree
    wget

    # --- Files ---
    unrar
    unzip

    # --- Editors ---
    neovim # here as well as in home/, so root has it for repairs
    zed-editor

    # --- Dev tools ---
    git
    github-cli
    github-desktop
    nil # Nix language server for Neovim
    nixd # Nix language server for Zed (NixOS + Home Manager option docs)
    jq
    python3
    keeperCommander

    # --- System info ---
    fastfetch
    dmidecode
    smartmontools
    usbutils
    pciutils # lspci
    ddcutil # monitor settings
    dnsutils # dig, nslookup

    # --- Desktop tools ---
    grim
    slurp
    wl-clipboard
    hyprshutdown # clean logout on Ctrl+Alt+Delete
    glib.bin # gsettings
    wlr-randr
    wtype
    wev
    playerctl
    xrandr

    # --- Themes ---
    bibata-cursors
    papirus-icon-theme
    adw-gtk3
    qt6Packages.qt6ct
    kdePackages.breeze
    # No kvantum here: it black-screened Plasma (docs/notes.md).

    # --- Apps ---
    obsidian # nixpkgs pins it to Electron 43 now (45 threw a main-process error)
    lunatask # tasks/habits; keep on XWayland (native Wayland starts with a hidden window)
    pcloud
    signal-desktop
    vesktopFixed # Discord (game detection fix; see packages/vesktop.nix)
    mpv
    nomacs # image viewer
    nautilusBackup
    gnome-disk-utility
    pavucontrol
    qbittorrent
    tutanota-desktop
    libreoffice
    xournalpp # sign / write on PDFs

    # --- Music ---
    # Spotify: home/apps/spotify.nix (themed copy)
    soneFreshMixes # TIDAL

    # --- Creative / Game dev ---
    godot
    asepriteFixed
    pixelorama

    # Mullvad comes from its service (networking.nix). Don't add pkgs.mullvad:
    # it's an older build and would replace the mullvad command.
  ];
}
