{
  gnugrep,
  sone,
  symlinkJoin,
  writeShellScriptBin,
}:
let
  # Sone 0.23 never refetches cached mixes (Daily Discovery lags ~28h); clear them on each launch.
  soneLauncher = writeShellScriptBin "sone" ''
    for m in "$HOME"/.config/sone/cache/v7/dynamic/*.meta; do
      ${gnugrep}/bin/grep -qs '"mix-page"' "$m" && rm -f -- "$m" "''${m%.meta}.dat"
    done
    exec ${sone}/bin/sone "$@"
  '';
in
symlinkJoin {
  name = "sone-fresh-mixes";
  paths = [
    soneLauncher
    sone
  ];
}
