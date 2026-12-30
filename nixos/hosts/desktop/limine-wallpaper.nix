# Boot menu wallpapers: those of the themes in the menu, cropped to ultrawide and dimmed
# so the menu text is readable. Limine picks one at random each boot.
{
  lib,
  runCommand,
  imagemagick,
  inputs,
}:

let
  src = "${inputs.wallpapers}/themes";
  themes = map (t: lib.removePrefix "themes/" t.dir) (
    lib.filter (t: !(t.hidden or false)) (import ../../../home/theming/theme-list.nix)
  );
  isImage =
    n:
    lib.any (e: lib.hasSuffix e (lib.toLower n)) [
      ".jpg"
      ".jpeg"
      ".png"
    ];
  files = lib.concatMap (
    theme:
    map (f: "${theme}/${f}") (lib.filter isImage (lib.attrNames (builtins.readDir "${src}/${theme}")))
  ) themes;
  # Keep the source extension in the name: some themes have foo.jpg and foo.png.
  outName = f: "${builtins.replaceStrings [ "/" ] [ "-" ] f}.jpg";
  dir = runCommand "limine-wallpapers" { nativeBuildInputs = [ imagemagick ]; } ''
    mkdir $out
    ${lib.concatMapStrings (f: ''
      magick ${lib.escapeShellArg "${src}/${f}"} \
        -resize 3440x1440^ -gravity center -extent 3440x1440 \
        -fill black -colorize 35% -quality 88 \
        $out/${lib.escapeShellArg (outName f)}
    '') files}
  '';
in
map (f: "${dir}/${outName f}") files
