{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  zlib,
  libxcb,
}:
# Keeper Commander isn't in nixpkgs; package its official Linux bundle.
stdenv.mkDerivation (finalAttrs: {
  pname = "keeper-commander";
  version = "18.1.11";

  src = fetchurl {
    url = "https://github.com/Keeper-Security/Commander/releases/download/v${finalAttrs.version}/keeper-commander-v${finalAttrs.version}-linux-x86_64.tar.gz";
    hash = "sha256-aVCemQ1Z7ef+ppIxISm8Rae6YVyZXtHBNd9BN7EfmKw=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [
    zlib
    stdenv.cc.cc.lib
    libxcb
  ];

  # PyInstaller appends its archive to the ELF binary; stripping destroys it.
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/keeper-commander $out/bin
    cp -r . $out/lib/keeper-commander/
    ln -s $out/lib/keeper-commander/keeper-commander $out/bin/keeper
    runHook postInstall
  '';

  meta = {
    description = "Keeper Commander CLI and SDK";
    homepage = "https://github.com/Keeper-Security/Commander";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "keeper";
  };
})
