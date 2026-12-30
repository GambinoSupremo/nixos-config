# The `theme` command: colors, wallpapers, window style and font in one switch.
# The list is theme-list.nix; `theme check` finds apps that didn't follow.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

let
  noctalia = config.programs.noctalia.package;
  themeList = import ./theme-list.nix;
  visible = builtins.filter (t: !(t.hidden or false)) themeList;
  themeSlugs = map (t: lib.removePrefix "themes/" t.dir) visible;
  paletteFiles = builtins.attrNames (builtins.readDir ./palettes);
  missingPalettes = map (t: t.palette) (
    builtins.filter (
      t: t.source == "custom" && !(builtins.elem "${t.palette}.json" paletteFiles)
    ) themeList
  );

  fontNames = map (f: f.name) (import ./font-list.nix pkgs);
  badLooks = map (t: t.name) (
    builtins.filter (
      t:
      !(builtins.elem t.style [
        "soft"
        "sharp"
      ])
      || !(builtins.elem t.font fontNames)
    ) themeList
  );

  themeHooksFile = pkgs.writeText "theme-hooks.sh" (
    lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: body: ''
        # hook: ${name}
        (
          ${body}
        ) 9>&-
      '') config.gav.hooks.onThemeChange
    )
  );

  # First wallpaper of each theme folder, cropped to a rounded square.
  thumbs = pkgs.runCommand "theme-thumbs" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
    mkdir -p $out
    for slug in ${lib.escapeShellArgs themeSlugs}; do
      dir=${inputs.wallpapers}/themes/$slug
      img=$(find "$dir" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.png' -o -iname '*.webp' \) | sort | head -1)
      [ -n "$img" ] || continue
      magick "$img" -resize 128x128^ -gravity center -extent 128x128 \
        \( -size 128x128 xc:none -fill white -draw 'roundrectangle 0,0 127,127 26,26' \) \
        -compose DstIn -composite "$out/$slug.png"
    done
  '';

  theme-check = pkgs.writeShellApplication {
    name = "theme-check";
    runtimeInputs = [
      pkgs.python3
      noctalia
    ];
    text = "exec python3 -I ${./scripts/theme-check.py} ${noctalia}/share/noctalia/assets/templates/builtin.toml";
  };

  theme = pkgs.writeShellApplication {
    name = "theme";
    runtimeInputs = [
      theme-check
      pkgs.alerts
      pkgs.util-linux # flock
    ];
    runtimeEnv = {
      THEMES_LIST = lib.concatMapStringsSep "\n" (
        t: "${t.name}|${t.mode}|${t.source}|${t.palette}|${t.dir}|${t.style}|${t.font}"
      ) visible;
      THEME_THUMBS = "${thumbs}";
      THEME_HOOKS_FILE = "${themeHooksFile}";
    };
    text = builtins.readFile ./scripts/theme.sh;
  };

  theme-install = pkgs.writeShellApplication {
    name = "theme-install";
    runtimeInputs = [
      pkgs.git
      pkgs.python3
      pkgs.imagemagick
      pkgs.zenity
      pkgs.wl-clipboard
      pkgs.alerts
    ];
    runtimeEnv = {
      THEME_PALETTE_PY = "${./theme-palette.py}";
      # Hidden themes too, and words `theme` reads as commands.
      RESERVED_NAMES = lib.concatStringsSep "\n" (
        map (t: t.name) themeList
        ++ lib.splitString " " "list rows current install check fav daily evening remember next prev toggle reset"
      );
    };
    text = builtins.readFile ./scripts/theme-install.sh;
  };

  wallpaper-check = pkgs.writeShellApplication {
    name = "wallpaper-check";
    runtimeInputs = [ pkgs.imagemagick ];
    text = builtins.readFile ./scripts/wallpaper-check.sh;
  };

  wallpaper-import = pkgs.writeShellApplication {
    name = "wallpaper-import";
    runtimeInputs = [
      pkgs.imagemagick
      pkgs.git
    ];
    text = builtins.readFile ./scripts/wallpaper-import.sh;
  };
in
{
  options.gav.hooks.onThemeChange = lib.mkOption {
    description = "Shell hooks run after `theme` switches (THEME_NAME, THEME_MODE, THEME_SOURCE, THEME_PALETTE, THEME_DIR).";
    type = lib.types.attrsOf lib.types.lines;
    default = { };
  };

  config = {
    assertions = [
      {
        assertion = missingPalettes == [ ];
        message = "theme-list.nix references missing custom palettes: ${lib.concatStringsSep ", " missingPalettes}";
      }
      {
        assertion = badLooks == [ ];
        message = "theme-list.nix has an unknown window style or font for: ${lib.concatStringsSep ", " badLooks}";
      }
    ];

    # Login screen follows too, once the new wallpaper has landed.
    gav.hooks.onThemeChange.greeter = ''
      (sleep 3; noctalia msg greeter-sync >/dev/null 2>&1) &
    '';

    home.packages = [
      theme
      theme-install
      wallpaper-check
      wallpaper-import
    ];

    # Typing "theme" in the launcher opens the theme list, once the launcher has closed.
    xdg.desktopEntries.theme = {
      name = "Theme";
      comment = "Colors, wallpaper, window style and font together";
      exec = "${pkgs.writeShellScript "theme-open" "sleep 0.3; exec theme"}";
      icon = "preferences-desktop-theme";
      categories = [ "Settings" ];
      settings.Keywords = "style;colors;look;appearance;";
    };

    # Keep one staging subfolder per theme in ~/Pictures/wallpaper-inbox.
    home.activation.wallpaperInbox = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      for slug in ${lib.escapeShellArgs themeSlugs}; do
        run mkdir -p "$HOME/Pictures/wallpaper-inbox/$slug"
      done
    '';

    # Runs at login too (session-start.nix); `theme daily` acts once a day.
    systemd.user.services.theme-daily = {
      Unit.Description = "Switch to today's favorite theme";
      Service = {
        Type = "oneshot";
        ExecStart = "${lib.getExe theme} daily";
      };
    };
    systemd.user.timers.theme-daily = {
      Unit.Description = "Pick a new favorite theme each morning";
      Timer.OnCalendar = "05:00";
      Install.WantedBy = [ "timers.target" ];
    };

    # Started by office-lights at sunset.
    systemd.user.services.theme-evening = {
      Unit.Description = "Switch to a warm theme for the evening";
      Service = {
        Type = "oneshot";
        ExecStart = "${lib.getExe theme} evening";
      };
    };

    # Custom palettes for the "custom" source.
    xdg.configFile = builtins.listToAttrs (
      map (f: {
        name = "noctalia/palettes/${f}";
        value.source = ./palettes + "/${f}";
      }) paletteFiles
    );
  };
}
