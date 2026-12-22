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
  startup = import ./session-start.nix { inherit lib host osConfig; };
  bootstrap = pkgs.writeShellScript "umbriel-session-bootstrap" (startup "umbriel");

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
    xdg.configFile."umbriel/soft.toml".source = ./umbriel/soft.toml;
  };
}
