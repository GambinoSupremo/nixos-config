{
  lib,
  fetchFromGitHub,
  python3,
  runCommandLocal,
  vesktop,
}:
let
  # 1.7.3 stops the false "failed to start" dialog when the network is slow at login.
  # Drop this once nixpkgs has 1.7.3.
  fixedVersion =
    if lib.versionAtLeast vesktop.version "1.7.3" then
      vesktop
    else
      vesktop.overrideAttrs (
        final: prev: {
          version = "1.7.3";
          src = fetchFromGitHub {
            owner = "Vencord";
            repo = "Vesktop";
            rev = "v${final.version}";
            hash = "sha256-8TvMUCv4qdqd4mGCbBNwnlY4TlJEBwkcfJWhlZoOBHg=";
          };
          pnpmDeps = prev.pnpmDeps.overrideAttrs {
            outputHash = "sha256-pzRa7KNcW5Neh0ojh0jRI6GFk8eSSyS1cAjLJnj8jJE=";
          };
        }
      );
in
# Vesktop (still in 1.7.3) expects 4 args in Discord's setObservedGamesCallback, which takes 3.
# Drop this once upstream's src/renderer/patches/rpc.ts matches 3.
runCommandLocal "vesktop-${fixedVersion.version}" { } ''
  mkdir -p $out/bin $out/opt/Vesktop/resources
  ln -s ${fixedVersion}/share $out/share
  for f in ${fixedVersion}/opt/Vesktop/resources/*; do
    name=$(basename "$f")
    [ "$name" = "app.asar" ] || ln -s "$f" "$out/opt/Vesktop/resources/$name"
  done
  cp ${fixedVersion}/opt/Vesktop/resources/app.asar $out/opt/Vesktop/resources/app.asar
  chmod u+w $out/opt/Vesktop/resources/app.asar
  ${python3}/bin/python3 - "$out/opt/Vesktop/resources/app.asar" <<'PY'
  import sys
  from pathlib import Path
  p = Path(sys.argv[1])
  old = rb"match:/setObservedGamesCallback\(\i,\i,(\i),\i\)\{/,"
  new = rb"match:/setObservedGamesCallback\(\i,(\i),\i\)\{/   ,"
  assert len(old) == len(new)
  data = p.read_bytes()
  assert data.count(old) == 1, "Vesktop changed; check whether this fix is still needed"
  p.write_bytes(data.replace(old, new))
  PY
  sed "s|${fixedVersion}/opt/Vesktop/resources/app.asar|$out/opt/Vesktop/resources/app.asar|g" \
    ${fixedVersion}/bin/vesktop > $out/bin/vesktop
  grep -q "$out/opt/Vesktop/resources/app.asar" $out/bin/vesktop
  chmod +x $out/bin/vesktop
''
