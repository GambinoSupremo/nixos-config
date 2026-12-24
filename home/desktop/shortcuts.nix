# The shortcut list: `keybinds`, and the sheet on Super+Shift+/.
# Names for new keys go in umbriel/shortcut-list.nix.
{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  shortcuts = import ./umbriel/shortcut-list.nix {
    inherit lib;
    extra = inputs.private.umbrielShortcuts or { };
  };
  shortcutList = pkgs.writeText "umbriel-shortcuts" (
    lib.concatMapStrings (row: row.title + "  ·  " + lib.concatStringsSep "+" row.keys + "\n") shortcuts
  );
  keybinds = pkgs.writeShellApplication {
    name = "keybinds";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      list() {
        if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
          # Only binds with a description (hypr/bind.lua sets them).
          hyprctl binds -j | jq -r '
            def bit($n): ((.modmask / $n) | floor) % 2 == 1;
            .[] | select(.has_description) | .description as $d
            | [ (if bit(64) then "SUPER" else empty end), (if bit(4) then "CTRL" else empty end),
                (if bit(8) then "ALT" else empty end), (if bit(1) then "SHIFT" else empty end), .key ]
            | "\($d)  ·  \(join(" + "))"'
        fi
      }
      if [ -n "''${UMBRIEL_SOCKET:-}" ]; then
        case "''${1:-}" in
          list) exec cat ${shortcutList} ;;
          search) ;;
          *) if noctalia msg panel-toggle gav/shortcuts:sheet; then exit 0; fi ;;
        esac
        noctalia dmenu -p "Find shortcut" < ${shortcutList} >/dev/null || true
        exit 0
      fi
      list | noctalia dmenu -p "Keybindings" >/dev/null || true
    '';
  };
in
{
  home.packages = [ keybinds ];

  # Enabled via [plugins] in noctalia/config.toml.
  xdg.dataFile."noctalia/plugins/shortcuts".source = ./noctalia/plugins/shortcuts;
  xdg.configFile."sysmenu/shortcuts.json".text = builtins.toJSON shortcuts;
}
