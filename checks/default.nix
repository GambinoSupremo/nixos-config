{ pkgs, dotfiles }:
let
  inherit (pkgs) lib;
  themes = import ../home/theming/theme-list.nix;
  palettes = builtins.attrNames (builtins.readDir ../home/theming/palettes);
  entries = import ../home/desktop/menu-entries.nix;
  parentOf = id: lib.concatStringsSep "." (lib.init (lib.splitString "." id));
  entryIds = map (e: e.id) entries;
  themeNames = map (t: t.name) themes;
  statixConfig = pkgs.writeText "statix.toml" ''
    disabled = [
      "repeated_keys",
      "empty_pattern",
    ]
    ignore = [
      "**/hardware-configuration.nix",
    ]
  '';
in
{
  session-start = import ./session-start.nix { inherit pkgs; };
  desktop =
    pkgs.runCommand "check-desktop"
      {
        nativeBuildInputs = [
          pkgs.python3
          pkgs.lua5_4
          pkgs.jq
          pkgs.gawk
        ];
      }
      ''
        python3 ${./desktop.py} ${../.} ${dotfiles}/hypr
        lua ${./menu.lua} ${../home/desktop/noctalia/plugins/sysmenu/sysmenu.luau}
        bash ${./backup.sh} ${../home/terminal/health.sh}
        for source in ${dotfiles}/hypr/*.lua; do
          luac -p "$source"
        done
        touch $out
      '';

  formatting = pkgs.runCommand "check-formatting" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
    find ${../.} -name '*.nix' ! -name 'hardware-configuration.nix' -print0 \
      | xargs -0 nixfmt --check
    touch $out
  '';

  deadnix = pkgs.runCommand "check-deadnix" { nativeBuildInputs = [ pkgs.deadnix ]; } ''
    find ${../.} -name '*.nix' ! -name 'hardware-configuration.nix' -print0 \
      | xargs -0 deadnix --fail --no-lambda-pattern-names
    touch $out
  '';

  statix = pkgs.runCommand "check-statix" { nativeBuildInputs = [ pkgs.statix ]; } ''
    statix check -c ${statixConfig} ${../.}
    touch $out
  '';

  shellcheck = pkgs.runCommand "check-shellcheck" { nativeBuildInputs = [ pkgs.shellcheck ]; } ''
    find ${../.} -name '*.sh' -print0 | xargs -0 shellcheck
    touch $out
  '';

  json-valid = pkgs.runCommand "check-json-valid" { nativeBuildInputs = [ pkgs.jq ]; } ''
    jq empty ${../home/apps/webapps.json}
    for f in ${../home/theming/palettes}/*.json; do
      jq empty "$f"
    done
    touch $out
  '';

  themes-valid =
    let
      dupNames = builtins.length themeNames != builtins.length (lib.unique themeNames);
      missingPalettes = map (t: t.palette) (
        builtins.filter (t: t.source == "custom" && !(builtins.elem "${t.palette}.json" palettes)) themes
      );
      badModes = map (t: t.name) (
        builtins.filter (
          t:
          !(builtins.elem t.mode [
            "dark"
            "light"
          ])
        ) themes
      );
      visible = builtins.filter (t: !(t.hidden or false)) themes;
      # `theme toggle` needs both modes; `theme evening` picks these two.
      shown = map (t: t.mode) visible ++ map (t: t.name) visible;
    in
    assert !dupNames;
    assert lib.all (x: builtins.elem x shown) [
      "dark"
      "light"
      "Gruvbox"
      "Everforest"
    ];
    assert missingPalettes == [ ];
    assert badModes == [ ];
    pkgs.runCommand "check-themes-valid" { } "touch $out";

  menu-valid =
    let
      dupIds = builtins.length entryIds != builtins.length (lib.unique entryIds);
      missingParents = builtins.filter (p: p != "" && !(builtins.elem p entryIds)) (
        map (e: parentOf e.id) entries
      );
      hasChildren = id: lib.any (e: parentOf e.id == id) entries;
      deadLeaves = map (e: e.id) (
        builtins.filter (
          e: !(hasChildren e.id) && (e.run or null) == null && (e.list or null) == null
        ) entries
      );
    in
    assert !dupIds;
    assert missingParents == [ ];
    assert deadLeaves == [ ];
    pkgs.runCommand "check-menu-valid" { } "touch $out";
}
