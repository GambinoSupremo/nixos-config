{ pkgs }:
let
  # Vesktop 1.6.9 expects 4 args in Discord's setObservedGamesCallback (now 3), breaking game detection.
  vesktopFixed = pkgs.runCommandLocal "vesktop-${pkgs.vesktop.version}" { } ''
    mkdir -p $out/bin $out/opt/Vesktop/resources
    ln -s ${pkgs.vesktop}/share $out/share
    for f in ${pkgs.vesktop}/opt/Vesktop/resources/*; do
      name=$(basename "$f")
      [ "$name" = "app.asar" ] || ln -s "$f" "$out/opt/Vesktop/resources/$name"
    done
    cp ${pkgs.vesktop}/opt/Vesktop/resources/app.asar $out/opt/Vesktop/resources/app.asar
    chmod u+w $out/opt/Vesktop/resources/app.asar
    ${pkgs.python3}/bin/python3 - "$out/opt/Vesktop/resources/app.asar" <<'PY'
    import sys
    from pathlib import Path
    p = Path(sys.argv[1])
    old = rb"match:/setObservedGamesCallback\(\i,\i,(\i),\i\)\{/,"
    new = rb"match:/setObservedGamesCallback\(\i,(\i),\i\)\{/   ,"
    assert len(old) == len(new)
    p.write_bytes(p.read_bytes().replace(old, new))
    PY
    sed "s|${pkgs.vesktop}/opt/Vesktop/resources/app.asar|$out/opt/Vesktop/resources/app.asar|g" \
      ${pkgs.vesktop}/bin/vesktop > $out/bin/vesktop
    chmod +x $out/bin/vesktop
  '';
in
vesktopFixed
