# Herdr terminal workspace with a customized Don Layout and live Noctalia colors.
{
  config,
  pkgs,
  lib,
  ...
}:

let
  cfg = config.gav.herdr;

  donLayoutSrc = pkgs.fetchFromGitHub {
    owner = "theblack-don";
    repo = "don-layout";
    rev = "688100c677f825f5e9359cca2075f6d3c294dce3";
    hash = "sha256-qrZJuDqhjtrudWzSkWXxpp13fQhpgk80EwPfQOlzwek=";
  };

  sidePanelJson = pkgs.writeText "herdr-side-panel.json" (builtins.toJSON cfg.sidePanel);

  donLayout = pkgs.runCommand "herdr-don-layout" { nativeBuildInputs = [ pkgs.python3 ]; } ''
    mkdir -p "$out"
    cp -R ${donLayoutSrc}/layouts ${donLayoutSrc}/mods ${donLayoutSrc}/themes "$out/"
    chmod -R u+w "$out"

    python3 -I - "$out" "${sidePanelJson}" <<'PY'
    import json, pathlib, sys

    root = pathlib.Path(sys.argv[1])
    side = json.loads(pathlib.Path(sys.argv[2]).read_text())

    def replace_once(path, old, new):
        txt = path.read_text()
        assert txt.count(old) == 1, f"{path}: expected 1 match for {old!r}, got {txt.count(old)}"
        path.write_text(txt.replace(old, new, 1))

    # Follow Noctalia in both dark and light modes.
    layout_path = root / "layouts/don-layout.json"
    layout = json.loads(layout_path.read_text())
    layout["theme"] = "noctalia"
    layout_path.write_text(json.dumps(layout, indent=2) + "\n")

    # Shift-click in Files opens Neovim instead of Helix.
    replace_once(root / "mods/my-files/main.js", 'argv: ["hx",', 'argv: ["nvim",')

    # Hide one-click Push in Changes so repos stay on the normal apply flow.
    replace_once(
        root / "mods/my-changes/main.js",
        '\n        .child(div().id("push").h(32).px(14).flex().items_center().rounded(8).bg(t.raised).text_color(pushEnabled ? t.foreground : t.dim).text_size(12).when(pushEnabled, (e) => e.cursor_pointer()).on_click((_e, cx) => this.push(cx)).child(this.pushing ? "Pushing…" : "Push"))',
        "",
    )

    tabs = root / "mods/my-tabs/main.js"
    agents = root / "mods/my-agents/main.js"
    if side is None:
        replace_once(
            tabs,
            "const canOpen = Boolean(space && !space.machine && body);",
            "const canOpen = false;",
        )
    else:
        cmd = json.dumps(side["command"])
        label = json.dumps(side["label"])
        icon = json.dumps(side["icon"])
        replace_once(tabs, '"--", "opencode"', f'"--", {cmd}')
        replace_once(tabs, 'notify({ title: "opencode",', f"notify({{ title: {label},")
        replace_once(
            tabs,
            'panelButton("opencode", "opencode", "icons/opencode.svg")',
            f'panelButton("opencode", {label}, {icon})',
        )
        replace_once(agents, 'tab_name: "opencode",', f"tab_name: {label},")
        replace_once(agents, 'title: term.title || "opencode",', f"title: term.title || {label},")
    PY
  '';

  # Herdr replaces its built-in new-menu on startup. Leave it writable.
  modNames = [
    "my-spaces"
    "my-agents"
    "my-tabs"
    "my-files"
    "my-changes"
    "my-menu"
    "space-folders"
  ];

  herdrDir = "${config.xdg.configHome}/herdr-app";
in
{
  options.gav.herdr = {
    sidePanel = lib.mkOption {
      description = "Optional right-hand terminal side panel in Don Layout.";
      default = null;
      type = lib.types.nullOr (
        lib.types.submodule {
          options = {
            command = lib.mkOption { type = lib.types.str; };
            label = lib.mkOption { type = lib.types.str; };
            icon = lib.mkOption {
              type = lib.types.str;
              default = "icons/agent.svg";
            };
          };
        }
      );
    };
  };

  config = {
    home.packages = [
      pkgs.herdr-desktop
      pkgs.herdr-core
    ];

    # Live Noctalia theme template (Herdr watches themes/ and reloads on write).
    xdg.configFile = {
      "noctalia/templates/herdr.json".source = ./herdr-noctalia.json;
    }
    // lib.genAttrs (map (m: "herdr-app/mods/${m}") modNames) (path: {
      source = "${donLayout}/mods/${builtins.baseNameOf path}";
    });

    # Keep Herdr's terminal font in step with the `font` command.
    gav.hooks.onFontChange.herdr = ''
      s="$CFG_DIR/herdr-app/settings.json"
      mkdir -p "$(dirname "$s")"
      python3 -I - "$s" "$FONT_FAMILY" <<'PY'
      import json, pathlib, sys
      path, fam = pathlib.Path(sys.argv[1]), sys.argv[2]
      try:
          data = json.loads(path.read_text()) if path.exists() else {}
      except Exception:
          data = {}
      if isinstance(data, dict) and data.get("font_family") != fam:
          data["font_family"] = fam
          path.write_text(json.dumps(data, indent=2) + "\n")
      PY
    '';

    # Writable files Herdr updates itself: seed once on first run.
    home.activation.seedHerdr = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      seedHerdrFile() {
        if [ ! -e "$2" ]; then
          run mkdir -p "$(dirname "$2")"
          run cp "$1" "$2"
          run chmod u+w "$2"
        fi
      }
      seedHerdrFile ${donLayout}/layouts/don-layout.json ${herdrDir}/layouts/don-layout.json
      seedHerdrFile ${donLayout}/themes/noctalia.json ${herdrDir}/themes/noctalia.json
      seedHerdrFile ${
        pkgs.writeText "herdr-shared.json" (builtins.toJSON { layout = "don-layout"; })
      } ${herdrDir}/shared.json
      seedHerdrFile ${
        pkgs.writeText "herdr-settings.json" (builtins.toJSON { updates = "off"; })
      } ${herdrDir}/settings.json
    '';
  };
}
