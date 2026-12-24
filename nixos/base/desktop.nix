# The desktop: login screen, Umbriel, Hyprland, file dialogs, keyring and fonts.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

let
  cfg = config.gav.sessions;
  luciole = inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  imports = [ inputs.umbriel.nixosModules.default ];

  config = {
    # --- Umbriel ---
    # Config in home/desktop/umbriel.nix; prebuilt cache is under nix.settings below.
    programs.umbriel.enable = cfg.umbriel;

    # --- Hyprland ---
    # Started through the session start script (home/desktop/session-start.nix).
    programs.hyprland = {
      enable = true;
      withUWSM = false;
      package = pkgs.callPackage ../packages/hyprland.nix { };
    };

    # --- Login screen ---
    # Noctalia Greeter. `noctalia msg greeter-sync` copies over the wallpaper,
    # colors and monitor layout.
    services.displayManager.noctalia-greeter = {
      enable = true;
      passwordlessSyncUsers = [ "gav" ];
      cursorTheme = {
        package = pkgs.bibata-cursors;
        name = "Bibata-Modern-Ice";
      };
    };
    # Tells the greeter where the list of sessions is.
    services.greetd.settings.default_session.command =
      lib.mkForce "env XDG_DATA_DIRS=${config.services.displayManager.sessionData.desktops}/share ${lib.getExe' config.services.displayManager.noctalia-greeter.package "noctalia-greeter-session"}";

    # Only matters the first time; the greeter remembers the last one used.
    services.displayManager.defaultSession = "hyprland";

    # --- File dialogs and screen sharing (portals) ---
    # Open/save dialogs use Luciole, falling back to GTK.
    xdg.portal = {
      enable = true;
      extraPortals = [
        pkgs.xdg-desktop-portal-gtk
        luciole
      ];
      config.common = {
        default = [ "gtk" ];
        "org.freedesktop.impl.portal.FileChooser" = [
          "luciole"
          "gtk"
        ];
      };
      # Upstream sets umbriel;gtk; keep that fallback for screen share + screenshots.
      config.umbriel = lib.mkIf cfg.umbriel {
        default = [
          "umbriel"
          "gtk"
        ];
        "org.freedesktop.impl.portal.FileChooser" = [
          "luciole"
          "gtk"
        ];
        "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
      };
    };
    # Luciole comes prebuilt from Noctalia's cache, Umbriel from its own.
    nix.settings = {
      substituters = [
        "https://noctalia.cachix.org"
      ]
      ++ lib.optional cfg.umbriel "https://umbriel.cachix.org";
      trusted-public-keys = [
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      ]
      ++ lib.optional cfg.umbriel "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw=";
    };

    environment.sessionVariables.NIXOS_OZONE_WL = "1"; # Electron apps use Wayland
    services.upower.enable = true; # Noctalia's battery widget
    security.polkit.enable = true;

    # --- Keyring ---
    # Unlocks with my password at the login screen.
    services.gnome.gnome-keyring.enable = true;
    # Points Hyprland's apps at the keyring's SSH agent.
    environment.extraInit = ''
      if [ -z "$SSH_AUTH_SOCK" ] && [ -n "$XDG_RUNTIME_DIR" ]; then
        export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/gcr/ssh"
      fi
    '';

    # --- Fonts ---
    fonts = {
      enableDefaultPackages = true; # emoji, CJK, DejaVu and Liberation come with this
      packages =
        with pkgs;
        [
          noto-fonts
          open-sans
          ttf-bitstream-vera
        ]
        # Coding fonts for the `font` picker.
        ++ map (f: f.package) (import ../../home/theming/font-list.nix pkgs);
      fontconfig.defaultFonts = {
        serif = [ "Noto Serif" ];
        sansSerif = [ "Noto Sans" ];
        monospace = [ "JetBrainsMono Nerd Font Mono" ];
        emoji = [ "Noto Color Emoji" ];
      };
    };
  };
}
