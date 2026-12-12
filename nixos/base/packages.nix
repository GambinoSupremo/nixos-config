# Programs installed for everyone. Anything with its own settings block
# (Steam, fish, OBS...) is switched on where those settings live instead.
{ pkgs, ... }:

let
  soneFreshMixes = import ../packages/sone.nix { inherit pkgs; };
  nautilusBackup = import ../packages/nautilus.nix { inherit pkgs; };
  vesktopFixed = import ../packages/vesktop.nix { inherit pkgs; };
  keeperCommander = import ../packages/keeper-commander.nix { inherit pkgs; };
in
{
  environment.systemPackages = with pkgs; [

    # --- Terminal ---
    ghostty
    eza
    ripgrep
    fd
    tree
    less
    wget
    curl

    # --- Files ---
    rsync
    unrar
    unzip

    # --- Editors ---
    neovim # here as well as in home/, so root has it for repairs
    nano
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
    cliphist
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
    # No kvantum here: it black-screened Plasma (docs/decisions.md).

    # --- Apps ---
    obsidian # nixpkgs pins it to Electron 43 now (45 threw a main-process error)
    lunatask # tasks/habits; keep on XWayland (native Wayland starts with a hidden window)
    pcloud
    signal-desktop
    vesktopFixed # Discord (patched for 3-arg game detection until 1.7+)
    mpv
    nomacs # image viewer
    nautilusBackup
    gnome-disk-utility
    pavucontrol
    qbittorrent
    matugen # colors from the wallpaper
    ladybird # independent browser engine (pre-alpha)
    tutanota-desktop
    pinta # simple image editor
    libreoffice
    xournalpp # sign / write on PDFs

    # --- Music ---
    # Spotify: home/apps/spotify.nix (themed copy)
    soneFreshMixes # TIDAL

    # --- Creative / Game dev ---
    godot
    pixelorama

    # --- Gaming ---
    protonplus
    heroic # Epic, GOG and Amazon games

    # Mullvad comes from its service (networking.nix). Don't add pkgs.mullvad:
    # it's an older build and would replace the mullvad command.
  ];
}
