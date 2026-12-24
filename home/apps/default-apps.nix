# Which app opens what.
{ lib, ... }:

{
  # Text and code open in Zed, folders in Luciole (Nautilus as backup), images in nomacs,
  # email links in Tuta.
  xdg.mimeApps = {
    enable = true;
    # nomacs doesn't say it can open Canon RAW, so tell it here.
    associations.added = {
      "image/x-canon-cr2" = [ "org.nomacs.ImageLounge.desktop" ];
      "image/x-canon-cr3" = [ "org.nomacs.ImageLounge.desktop" ];
    };
    # mkForce: Zen also wants text and json.
    defaultApplications =
      lib.genAttrs [
        "text/plain"
        "text/markdown"
        "text/x-log"
        "text/csv"
        "text/x-nix"
        "text/x-python"
        "text/x-shellscript"
        "application/x-shellscript"
        "text/x-csrc"
        "text/x-chdr"
        "text/x-c++src"
        "text/rust"
        "text/javascript"
        "application/json"
        "application/toml"
        "application/x-yaml"
        "application/xml"
        "text/x-ini"
        "application/x-zerosize"
      ] (_: lib.mkForce [ "dev.zed.Zed.desktop" ])
      // {
        "application/pdf" = [ "zen-beta.desktop" ];
        "inode/directory" = [
          "dev.noctalia.luciole.desktop"
          "org.gnome.Nautilus.desktop"
        ];
        "x-scheme-handler/mailto" = [ "tutanota-desktop.desktop" ];
      }
      // lib.genAttrs [
        "image/png"
        "image/jpeg"
        "image/webp"
        "image/gif"
        "image/tiff"
        "image/x-canon-cr2"
        "image/x-canon-cr3"
      ] (_: [ "org.nomacs.ImageLounge.desktop" ]);
  };
}
