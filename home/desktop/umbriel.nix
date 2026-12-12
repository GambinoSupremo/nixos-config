# Daily desktop session and application startup.
{
  lib,
  pkgs,
  osConfig,
  host,
  ...
}:
let
  render = import ../../lib/render.nix;
  umbriel = lib.getExe' osConfig.programs.umbriel.package "umbriel";
  jq = lib.getExe pkgs.jq;
  inherit (osConfig.gav) monitors;
  philips = monitors.side.desc;
  displays = {
    MAIN_DISPLAY = monitors.main.desc;
    SIDE_DISPLAY = monitors.side.desc;
  };
  # Keep Philips ws 2 in order: Vesktop left (master), Signal top-right, Sone bottom-right.
  commsArrange = pkgs.writeShellScript "umbriel-comms-arrange" (
    render ./umbriel/comms-arrange.sh { inherit umbriel jq philips; }
  );
  # Start comms sequentially so master gets Vesktop, then Signal over Sone; verify after.
  commsAutostart = pkgs.writeShellScript "umbriel-comms-autostart" (
    render ./umbriel/comms-autostart.sh {
      inherit
        umbriel
        jq
        philips
        commsArrange
        ;
    }
  );
  # A stream.toml left by a crashed stream would pin games to SUNSHINE.
  bootstrap = pkgs.writeShellScript "umbriel-session-bootstrap" ''
    systemctl --user unset-environment HYPRLAND_INSTANCE_SIGNATURE MANGO_INSTANCE_SIGNATURE
    systemctl --user import-environment WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE UMBRIEL_SOCKET
    dbus-update-activation-environment --systemd WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE
    if [ -e "$HOME/.config/umbriel/stream.toml" ]; then
      rm -f "$HOME/.config/umbriel/stream.toml"
      ${umbriel} msg config-reload
    fi
    systemctl --user reset-failed
    systemctl --user restart noctalia.service
    systemctl --user restart sunshine.service || true
    # Remote Play's display prep needs the Umbriel env too.
    systemctl --user restart remoteplay-watch.service || true
    ${lib.optionalString (!host.isVM) ''
      systemctl --user restart game-dnd.service vesktop-ptt.service || true
    ''}
    ${lib.optionalString (!host.isVM && osConfig.gav.features.battlenetAutostart.enable) ''
      systemctl --user start --no-block battlenet-background.service
    ''}
  '';
  # summon <app_id regex> <command...>: focus the open window, else launch.
  summon = pkgs.writeShellScript "umbriel-summon" ''
    id=$(${umbriel} windows --json | ${jq} -r --arg a "$1" 'first(.[] | select(.app_id | test($a)) | .id) // empty')
    if [ -n "$id" ]; then exec ${umbriel} msg window-focus "$id"; fi
    shift
    exec "$@"
  '';
  dnd = pkgs.writeShellScript "umbriel-dnd" ''
    if noctalia msg notification-dnd-status | grep -qx on; then
      noctalia msg notification-dnd-set off
      noctalia msg notification-show "Do not disturb" off
    else
      noctalia msg notification-show "Do not disturb" on
      sleep 1.6
      noctalia msg notification-dnd-set on
    fi
  '';
in
{
  config = lib.mkIf osConfig.gav.sessions.umbriel {
    xdg.configFile."umbriel/config.toml".text = render ./umbriel/config.toml (
      displays
      // {
        BOOTSTRAP = bootstrap;
        COMMS_AUTOSTART = commsAutostart;
        SUMMON = summon;
        DND = dnd;
      }
    );
    xdg.configFile."umbriel/games.toml".text = render ./umbriel/games.toml displays;
  };
}
