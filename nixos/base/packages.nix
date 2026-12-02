# Programs installed for everyone. Anything with its own settings block
# (Steam, fish, OBS...) is switched on where those settings live instead.
{ pkgs, ... }:

let
  # Sone 0.23 never refetches cached mixes (Daily Discovery lags ~28h); clear them on each launch.
  soneLauncher = pkgs.writeShellScriptBin "sone" ''
    for m in "$HOME"/.config/sone/cache/v7/dynamic/*.meta; do
      ${pkgs.gnugrep}/bin/grep -qs '"mix-page"' "$m" && rm -f -- "$m" "''${m%.meta}.dat"
    done
    exec ${pkgs.sone}/bin/sone "$@"
  '';
  soneFreshMixes = pkgs.symlinkJoin {
    name = "sone-fresh-mixes";
    paths = [
      soneLauncher
      pkgs.sone
    ];
  };

  # Backup file manager. Its "Show in folder" handler is dropped so Luciole gets those.
  nautilusBackup = pkgs.symlinkJoin {
    name = "nautilus-backup";
    paths = [ pkgs.nautilus ];
    postBuild = "rm $out/share/dbus-1/services/org.freedesktop.FileManager1.service";
  };

  # Keeper Commander isn't in nixpkgs; package its official Linux bundle.
  keeperCommander = pkgs.stdenv.mkDerivation rec {
    pname = "keeper-commander";
    version = "18.1.11";

    src = pkgs.fetchurl {
      url = "https://github.com/Keeper-Security/Commander/releases/download/v${version}/keeper-commander-v${version}-linux-x86_64.tar.gz";
      hash = "sha256-aVCemQ1Z7ef+ppIxISm8Rae6YVyZXtHBNd9BN7EfmKw=";
    };

    nativeBuildInputs = [ pkgs.autoPatchelfHook ];
    buildInputs = [
      pkgs.zlib
      pkgs.stdenv.cc.cc.lib
      pkgs.libxcb
    ];

    # PyInstaller appends its archive to the ELF binary; stripping destroys it.
    dontStrip = true;

    installPhase = ''
      runHook preInstall
      mkdir -p $out/lib/keeper-commander $out/bin
      cp -r . $out/lib/keeper-commander/
      ln -s $out/lib/keeper-commander/keeper-commander $out/bin/keeper
      runHook postInstall
    '';

    meta = with pkgs.lib; {
      description = "Keeper Commander CLI and SDK";
      homepage = "https://github.com/Keeper-Security/Commander";
      license = licenses.mit;
      platforms = [ "x86_64-linux" ];
      mainProgram = "keeper";
    };
  };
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
    (obsidian.override { electron = electron_43; }) # its own build ships Electron 43; 45 throws a main-process error
    lunatask # tasks/habits; keep on XWayland (native Wayland starts with a hidden window)
    pcloud
    signal-desktop
    vesktop # Discord
    mpv
    nomacs # image viewer
    nautilusBackup
    gnome-disk-utility
    pavucontrol
    qbittorrent
    matugen # colors from the wallpaper
    firefox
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
    libresprite

    # --- Gaming ---
    protonplus
    heroic # Epic, GOG and Amazon games

    # Mullvad comes from its service (networking.nix). Don't add pkgs.mullvad:
    # it's an older build and would replace the mullvad command.
  ];
}
