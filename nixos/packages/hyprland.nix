{
  lib,
  hyprland,
  symlinkJoin,
  systemd,
}:
# Leaves one Hyprland entry on the login screen (the package ships two) and
# sends its startup text to the journal.
let
  singleSession =
    hl:
    symlinkJoin {
      name = "hyprland-single-session";
      paths = [ hl ];
      postBuild = ''
        rm $out/share/wayland-sessions/hyprland-uwsm.desktop
        rm $out/share/wayland-sessions/hyprland.desktop
        sed 's|^Exec=|Exec=${lib.getExe' systemd "systemd-cat"} -t hyprland |' \
          ${hl}/share/wayland-sessions/hyprland.desktop > $out/share/wayland-sessions/hyprland.desktop
      '';
      inherit (hl) version meta;
      # The Hyprland module overrides the package, so pass that through.
      passthru = hl.passthru or { } // {
        inherit (hl) man;
        providedSessions = [ "hyprland" ];
        override = args: singleSession (hl.override args);
      };
    };
in
singleSession hyprland
