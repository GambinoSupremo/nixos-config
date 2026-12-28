# Import the new display before restarting anything that captures it.
{
  lib,
  osConfig,
}:
session:
let
  sockets = {
    hyprland = "HYPRLAND_INSTANCE_SIGNATURE";
    umbriel = "UMBRIEL_SOCKET";
  };
  socket = sockets.${session};
  stale = lib.remove socket (builtins.attrValues sockets);
  display = "WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP";
  umbriel = session == "umbriel";
  inherit (osConfig.gav) features;
in
''
  systemctl --user unset-environment ${lib.concatStringsSep " " stale}
  systemctl --user import-environment ${display} XDG_SESSION_TYPE ${socket}
  dbus-update-activation-environment --systemd ${display} ${
    if umbriel then "XDG_SESSION_TYPE" else socket
  }
  ${lib.optionalString umbriel ''
    # A crashed stream can leave games pinned to a missing virtual output.
    if [ -e "$HOME/.config/umbriel/stream.toml" ]; then
      rm -f "$HOME/.config/umbriel/stream.toml"
      ${lib.getExe' osConfig.programs.umbriel.package "umbriel"} msg config-reload
    fi
  ''}
  systemctl --user restart noctalia.service
  systemctl --user start --no-block theme-daily.service || true
  ${lib.optionalString features.officeLights.enable "systemctl --user restart office-lights.service || true"}
  ${lib.optionalString features.streaming.enable ''
    systemctl --user restart sunshine.service || true
    ${lib.optionalString umbriel "systemctl --user restart remoteplay-watch.service || true"}
  ''}
  ${lib.optionalString features.gaming.enable ''
    systemctl --user restart game-dnd.service || true
    systemctl --user ${if session == "hyprland" then "stop" else "restart"} vesktop-ptt.service || true
    ${lib.optionalString features.battlenetAutostart.enable "systemctl --user start --no-block battlenet-background.service"}
  ''}
  ${lib.optionalString (
    umbriel && features.dictation.enable
  ) "systemctl --user restart dictation-glow.service || true"}
''
