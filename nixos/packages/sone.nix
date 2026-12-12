{ pkgs }:
let
  # Sone 0.23 never refetches cached mixes (Daily Discovery lags ~28h); clear them on each launch.
  soneLauncher = pkgs.writeShellScriptBin "sone" ''
    for m in "$HOME"/.config/sone/cache/v7/dynamic/*.meta; do
      ${pkgs.gnugrep}/bin/grep -qs '"mix-page"' "$m" && rm -f -- "$m" "''${m%.meta}.dat"
    done
    exec ${pkgs.sone}/bin/sone "$@"
  '';
  soneFreshMixes = pkgs.symlinkJoin {
    name = "sone-fresh-mixes";
    paths = [
      soneLauncher
      pkgs.sone
    ];
  };
in
soneFreshMixes
