# Steam (Millennium's Material-Theme, "Matugen" colour) follows the Noctalia theme.
# The theme re-reads its colour file every 1.5s, so Steam never needs a restart.
{ pkgs, ... }:

let
  steam-recolour = pkgs.writeShellApplication {
    name = "steam-recolour";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      src="$HOME/.local/share/Steam/millennium/themes/Material-Theme/css/main/colors/matugen.css"
      dst="$HOME/.local/share/Steam/steamui/skins/Material-Theme/css/main/colors/matugen.css"
      [ -f "$src" ] || exit 0
      # The theme reads this old-path copy first, so a stale one wins; keep it in step.
      mkdir -p "$(dirname "$dst")"
      cp "$src" "$dst"
    '';
  };
in
{
  home.packages = [ steam-recolour ];

  # Noctalia's community steam template, aimed at Millennium 3's theme folder.
  xdg.configFile."noctalia/templates/steam.css".text = ''
    :root {
        --theme-color: "Matugen";
        --hue-rotate: 220deg;
        <* for name, value in colors *>
        --md-sys-color-{{name | replace: "_", "-" }}: {{value.default.rgb}};
        <* endfor *>
    }
  '';
}
