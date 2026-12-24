# The `font` command: one coding font across apps. The list is font-list.nix;
# modules can hook font switches via gav.hooks.onFontChange.
{
  config,
  pkgs,
  lib,
  ...
}:

let
  fonts = import ./font-list.nix pkgs;
  fontHooks = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (name: body: ''
      # hook: ${name}
      (
        ${body}
      )
    '') config.gav.hooks.onFontChange
  );

  # "Aa" tile per font for the menu rows.
  previews =
    pkgs.runCommand "font-previews"
      {
        nativeBuildInputs = [
          pkgs.imagemagick
          pkgs.fontconfig
        ];
        FONTCONFIG_FILE = pkgs.makeFontsConf { fontDirectories = map (f: f.package) fonts; };
      }
      ''
        export HOME=$TMPDIR XDG_CACHE_HOME=$TMPDIR
        mkdir -p $out
        ${lib.concatMapStrings (f: ''
          fc-match -f '%{family}' ${lib.escapeShellArg "${f.family}:style=Regular"} | grep -qF ${lib.escapeShellArg f.family} \
            || { echo "font family not found: ${f.family}" >&2; exit 1; }
          magick -size 128x128 xc:none -fill '#26262b' -draw 'roundrectangle 0,0 127,127 26,26' \
            -font "$(fc-match -f '%{file}' ${lib.escapeShellArg "${f.family}:style=Regular"})" \
            -pointsize 62 -fill '#ececec' -gravity center -annotate +0+0 Aa \
            "$out"/${lib.escapeShellArg "${f.name}.png"}
        '') fonts}
      '';

  font = pkgs.writeShellApplication {
    name = "font";
    runtimeInputs = [
      pkgs.dconf
      pkgs.fontconfig # fc-list
      pkgs.alerts
      pkgs.procps # pkill
      pkgs.python3
    ];
    runtimeEnv = {
      FONTS_LIST = lib.concatMapStringsSep "\n" (f: "${f.name}|${f.family}") fonts;
      FONT_PREVIEWS = "${previews}";
      FONT_HOOKS_FILE = "${pkgs.writeText "font-hooks.sh" fontHooks}";
    };
    text = builtins.readFile ./scripts/font.sh;
  };
in
{
  options.gav.hooks.onFontChange = lib.mkOption {
    description = "Shell hooks run when `font` switches (FONT_FAMILY, FONT_NAME, CFG_DIR).";
    type = lib.types.attrsOf lib.types.lines;
    default = { };
  };

  config = {
    gav.hooks.onFontChange = {
      # Ghostty includes ~/.config/ghostty/font; SIGUSR2 reloads open windows.
      ghostty = ''
        mkdir -p "$CFG_DIR/ghostty"
        printf 'font-family = %s\n' "$FONT_FAMILY" >"$CFG_DIR/ghostty/font"
        pkill -USR2 -f '^ghostty( |$)' || true
      '';

      noctalia = ''
        noctalia msg config-set shell.font_family "'$FONT_FAMILY'" >/dev/null
      '';

      # Zed's settings.json has comments, so only the one line is touched.
      zed = ''
        [ ! -w "$CFG_DIR/zed/settings.json" ] \
          || python3 -I ${./scripts/zed-font.py} "$CFG_DIR/zed/settings.json" "$FONT_FAMILY"
      '';

      # GTK apps' monospace font, keeping the size.
      gtk = ''
        size=$(dconf read /org/gnome/desktop/interface/monospace-font-name | grep -oE '[0-9.]+' | tail -1 || true)
        dconf write /org/gnome/desktop/interface/monospace-font-name "'$FONT_FAMILY ''${size:-10}'" || true
      '';

      # Everything else that asks for "monospace".
      fontconfig = ''
        mkdir -p "$CFG_DIR/fontconfig/conf.d"
        cat >"$CFG_DIR/fontconfig/conf.d/60-font-picker.conf" <<EOF
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <!-- Written by the font command. -->
        <fontconfig>
          <alias><family>monospace</family><prefer><family>$FONT_FAMILY</family></prefer></alias>
        </fontconfig>
        EOF
      '';

      # Hyprland window/groupbar text (live + persisted in ~/.config/hypr/font.lua).
      hyprland = ''
        fam=''${FONT_FAMILY//\'/\\\'}
        mkdir -p "$CFG_DIR/hypr"
        printf "hl.config({ misc = { font_family = '%s' }, group = { groupbar = { font_family = '%s' } } })\n" "$fam" "$fam" >"$CFG_DIR/hypr/font.lua"
        if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
          hyprctl eval "hl.config({ misc = { font_family = '$fam' }, group = { groupbar = { font_family = '$fam' } } })" >/dev/null 2>&1 || true
        fi
      '';
    };

    home.packages = [ font ];
  };
}
