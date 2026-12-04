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

  # Vesktop 1.6.9 expects 4 args in Discord's setObservedGamesCallback (now 3), breaking game detection.
  vesktopFixed = pkgs.runCommandLocal "vesktop-${pkgs.vesktop.version}" { } ''
    mkdir -p $out/bin $out/opt/Vesktop/resources
    ln -s ${pkgs.vesktop}/share $out/share
    for f in ${pkgs.vesktop}/opt/Vesktop/resources/*; do
      name=$(basename "$f")
      [ "$name" = "app.asar" ] || ln -s "$f" "$out/opt/Vesktop/resources/$name"
    done
    cp ${pkgs.vesktop}/opt/Vesktop/resources/app.asar $out/opt/Vesktop/resources/app.asar
    chmod u+w $out/opt/Vesktop/resources/app.asar
    ${pkgs.python3}/bin/python3 - "$out/opt/Vesktop/resources/app.asar" <<'PY'
    import sys
    from pathlib import Path
    p = Path(sys.argv[1])
    old = rb"match:/setObservedGamesCallback\(\i,\i,(\i),\i\)\{/,"
    new = rb"match:/setObservedGamesCallback\(\i,(\i),\i\)\{/   ,"
    assert len(old) == len(new)
    p.write_bytes(p.read_bytes().replace(old, new))
    PY
    sed "s|${pkgs.vesktop}/opt/Vesktop/resources/app.asar|$out/opt/Vesktop/resources/app.asar|g" \
      ${pkgs.vesktop}/bin/vesktop > $out/bin/vesktop
    chmod +x $out/bin/vesktop
  '';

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
