# `window-style`: Soft or Sharp windows, and the page that compares them.
{ pkgs, inputs, ... }:

let
  guide = pkgs.runCommand "window-style-guide" { nativeBuildInputs = [ pkgs.imagemagick ]; } ''
    mkdir "$out"
    cp ${./styles.html} "$out/index.html"
    for slug in rose-pine anduril-bluechip ethereal starship; do
      image=$(find "${inputs.wallpapers}/themes/$slug" -type f -iname '*.png' -o -iname '*.jpg' | sort | head -1)
      magick "$image" -thumbnail 1280x720^ -gravity center -extent 1280x720 -quality 90 "$out/$slug.jpg"
    done
  '';
in
{
  home.packages = [
    (pkgs.writeShellApplication {
      name = "window-style";
      runtimeInputs = [
        pkgs.coreutils
        pkgs.alerts
        pkgs.xdg-utils
      ];
      runtimeEnv = {
        SHARP_PROFILE = "${../desktop/umbriel/sharp.toml}";
        STYLE_GUIDE = "${guide}/index.html";
      };
      text = builtins.readFile ./scripts/window-style.sh;
    })
  ];
}
