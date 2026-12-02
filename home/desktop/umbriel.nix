# Umbriel: a spare session next to Hyprland, set up to match it (gav.sessions.umbriel).
{
  lib,
  pkgs,
  osConfig,
  host,
  ...
}:
let
  umbriel = lib.getExe' osConfig.programs.umbriel.package "umbriel";
  jq = lib.getExe pkgs.jq;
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
    ${lib.optionalString (!host.isVM) "systemctl --user start --no-block battlenet-background.service"}
  '';
  # summon <app_id regex> <command...>: focus the open window, else launch.
  summon = pkgs.writeShellScript "umbriel-summon" ''
    id=$(${umbriel} windows --json | ${jq} -r --arg a "$1" 'first(.[] | select(.app_id | test($a)) | .id) // empty')
    if [ -n "$id" ]; then exec ${umbriel} msg window-focus "$id"; fi
    shift
    exec "$@"
  '';
  battlenet = pkgs.writeShellScript "umbriel-battlenet" ''
    if ${umbriel} windows --json | ${jq} -e 'any(.[]; .scratchpad == "battlenet")' >/dev/null; then
      exec ${umbriel} msg scratchpad-toggle battlenet
    fi
    exec noctalia msg notification-show Battle.net 'Not running, nothing to show.'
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
    xdg.configFile."umbriel/config.toml".text =
      builtins.replaceStrings
        [ "@BOOTSTRAP@" "@SUMMON@" "@BATTLENET@" "@DND@" ]
        [ "${bootstrap}" "${summon}" "${battlenet}" "${dnd}" ]
        (builtins.readFile ./umbriel/config.toml);
    xdg.configFile."umbriel/games.toml".source = ./umbriel/games.toml;
  };
}
