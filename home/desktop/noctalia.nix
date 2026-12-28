# Noctalia: the bar, launcher and wallpapers. Live state stays editable, while
# declared plugins and templates sync on apply and plugins auto-reload on change.
{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:

let
  cfg = config.gav.noctalia;
  # Use the upstream palettes without installers that rewrite managed browser files.
  browserTemplate =
    path: hash:
    pkgs.fetchurl {
      url = "https://raw.githubusercontent.com/noctalia-dev/community-templates/a86865816f37812fd2838dea73a7b859d2b34832/${path}";
      inherit hash;
    };
  # Plugins and templates are listed once, in the first-run copy.
  seed = lib.importTOML ./noctalia/config.toml;
  syncData = pkgs.writeText "noctalia-sync.json" (
    builtins.toJSON {
      inherit (cfg) plugins userTemplates;
      builtinTemplates = cfg.templates.builtin;
      communityTemplates = cfg.templates.community;
      clipboardEditor = seed.shell.clipboard_image_action_command;
    }
  );
in
{
  options.gav.noctalia = {
    plugins = lib.mkOption {
      description = "Noctalia plugin IDs to ensure are enabled.";
      type = lib.types.listOf lib.types.str;
      default = seed.plugins.enabled;
    };
    templates.builtin = lib.mkOption {
      description = "Enabled Noctalia built-in app templates.";
      type = lib.types.listOf lib.types.str;
      default = seed.theme.templates.builtin_ids;
    };
    templates.community = lib.mkOption {
      description = "Enabled Noctalia community app templates.";
      type = lib.types.listOf lib.types.str;
      default = seed.theme.templates.community_ids;
    };
    userTemplates = lib.mkOption {
      description = "Custom Noctalia user templates synced to live settings.";
      default = seed.theme.templates.user;
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            input_path = lib.mkOption { type = lib.types.str; };
            output_path = lib.mkOption { type = lib.types.str; };
            post_hook = lib.mkOption {
              type = lib.types.str;
              default = "";
            };
          };
        }
      );
    };
  };

  config = {
    programs.noctalia = {
      enable = true;
      systemd.enable = true;
    };

    # Custom bar plugins (enabled via gav.noctalia.plugins).
    xdg.dataFile."noctalia/plugins/status".source = ./noctalia/plugins/status;
    xdg.dataFile."noctalia/plugins/workspaces".source = ./noctalia/plugins/workspaces;
    xdg.configFile."noctalia/templates/browser.json".source =
      browserTemplate "pywalfox/pywalfox.json" "sha256-xohjkoQvpvwnnlO7Nx7oVZWdmJ3+XPLIPOlkRZArJ3k=";
    xdg.configFile."noctalia/templates/zen-userChrome.css".source =
      browserTemplate "zen-browser/zen-userChrome.css" "sha256-ruDrwSsVCU0yDDRtNJ5A8dsTIKuLbVeKyZSabm8CbUA=";
    xdg.configFile."noctalia/templates/zen-userContent.css".source =
      browserTemplate "zen-browser/zen-userContent.css" "sha256-dMlYPj9WgFZw64Bh0r7sE3n/StfMy8FCNhyQmZSG9BI=";
    xdg.configFile."noctalia/templates/desktop-palette.json".text = builtins.toJSON {
      canvas = "{{ colors.surface.default.hex }}";
      accent = "{{ colors.primary.default.hex }}";
      foreground = "{{ colors.on_surface.default.hex }}";
      error = "{{ colors.error.default.hex }}";
    };

    # One wallpaper folder per theme.
    home.file."Pictures/themes".source = "${inputs.wallpapers}/themes";

    # `noctalia-drift`: list live settings that differ from the repo copy (read only).
    home.packages = [
      (pkgs.writeShellApplication {
        name = "noctalia-drift";
        runtimeInputs = [
          pkgs.python3
          config.programs.noctalia.package
        ];
        text = ''
          repo="$HOME/nixos-config/home/desktop/noctalia/config.toml"
          [ -f "$repo" ] || repo=${./noctalia/config.toml}
          exec python3 -I ${./noctalia/drift.py} "''${1:-$repo}"
        '';
      })
    ];

    # --- First-run copies ---
    # Only copies a file that isn't there yet.
    home.activation.seedNoctaliaTemplates = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      seedNoctalia() {
        if [ ! -e "$2" ]; then
          run mkdir -p "$(dirname "$2")"
          run cp "$1" "$2"
          run chmod u+w "$2"
        fi
      }
      seedNoctalia ${inputs.dotfiles}/ghostty/themes/noctalia ${config.xdg.configHome}/ghostty/themes/noctalia
      # Empty placeholder so Hyprland's config loads before Noctalia's first run.
      seedNoctalia ${pkgs.writeText "noctalia-lua-stub" ''
        -- Seeded by home-manager; Noctalia overwrites with theme colors.
      ''} ${config.xdg.configHome}/hypr/noctalia.lua

      seedNoctalia ${./noctalia/config.toml} ${config.xdg.configHome}/noctalia/config.toml
    '';

    # Restart Noctalia when plugin code changes, and sync declared plugins + templates.
    # A failure is reported and retried on the next apply; it never blocks one.
    home.activation.syncNoctalia = lib.hm.dag.entryAfter [ "linkGeneration" "starshipConfig" ] ''
      run ${lib.getExe pkgs.python3} -I ${./noctalia/sync.py} \
        ${lib.getExe config.programs.noctalia.package} \
        ${lib.getExe' pkgs.systemd "systemctl"} \
        ${syncData} ${config.xdg.dataHome}/noctalia/plugins ${config.xdg.cacheHome}/noctalia-plugin-targets \
        || warnEcho "Noctalia settings didn't fully sync; the next apply tries again."
    '';
  };
}
