# Steam (Millennium's Material-Theme, "Matugen" colour) follows the Noctalia theme.
# Noctalia writes the colours; the hook reloads Steam's UI when they change.
{ pkgs, ... }:

let
  steam-recolour = pkgs.writeShellApplication {
    name = "steam-recolour";
    runtimeInputs = [
      pkgs.procps
      pkgs.coreutils
    ];
    text = ''
      css="$HOME/.local/share/Steam/millennium/themes/Material-Theme/css/main/colors/matugen.css"
      state="''${XDG_STATE_HOME:-$HOME/.local/state}/steam-recolour"
      [ -f "$css" ] || exit 0
      sum=$(sha256sum "$css" | cut -d' ' -f1)
      [ "$(cat "$state" 2>/dev/null)" = "$sum" ] && exit 0
      # Never during a game; the next theme change after it catches up.
      pgrep -f 'SteamLaunch AppId=' >/dev/null && exit 0
      # Steam respawns its UI helper and Millennium re-themes it.
      pkill -x steamwebhelper || true
      mkdir -p "$(dirname "$state")"
      echo "$sum" >"$state"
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
