{
  lib,
  aseprite,
  fetchpatch,
  skia-aseprite,
}:
# Clang 22+ can't build Aseprite's Skia without this upstream fix (nixpkgs PR 604357).
# Skipped by itself once nixpkgs patches or updates Skia; delete this file then.
if skia-aseprite.version != "m124-08a5439a6b" || (skia-aseprite.patches or [ ]) != [ ] then
  lib.warn "nixpkgs changed Aseprite's Skia; nixos/packages/aseprite.nix can go" aseprite
else
  aseprite.override {
    skia-aseprite = skia-aseprite.overrideAttrs {
      patches = [
        (fetchpatch {
          name = "skcms-clang-22.patch";
          url = "https://skia.googlesource.com/skcms/+/135488419331644e59091ecc73e682299d3937a4%5E%21/?format=TEXT";
          decode = "base64 -d";
          stripLen = 1;
          extraPrefix = "modules/skcms/";
          hash = "sha256-926sDfvk8Yua63vdF53njzVqhB27o+D8vSuEDLjEWRw=";
        })
      ];
    };
  }
