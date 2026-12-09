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
  philips = "Philips Consumer Electronics Company PHL 278E1 0x0000065F";
  # Keep Philips ws 2 in order: Vesktop left (master), Signal top-right, Sone bottom-right.
  commsArrange = pkgs.writeShellScript "umbriel-comms-arrange" ''
    set -u
    philips_out=$(${umbriel} outputs --json 2>/dev/null \
      | ${jq} -r --arg c "${philips}" 'first(.[] | select(.config_name == $c) | .name) // empty')
    [ -n "$philips_out" ] || exit 0
    ws=$(${umbriel} workspaces --json 2>/dev/null \
      | ${jq} -r --arg o "$philips_out" 'first(.[] | select(.output == $o and .index == 2 and .layout == "master") | .id) // empty')
    [ -n "$ws" ] || exit 0

    state() {
      ${umbriel} windows --json 2>/dev/null | ${jq} -r --arg ws "$ws" '
        [ .[] | select(.workspace == $ws and (.floating | not)) ] as $all
        | ($all | map(.x) | min // 0) as $minx
        | ($all | map(select(.app_id == "vesktop")) | first // null) as $v
        | ($all | map(select(.app_id | test("^(signal|Signal)$"))) | first // null) as $sig
        | ($all | map(select(.app_id == "sone")) | first // null) as $sone
        | [
            ($v.id // "-"),
            (if $v != null and $v.x > $minx then "1" else "0" end),
            ($sig.id // "-"),
            (if $sig != null and $sone != null and $sig.x > $minx and $sone.x > $minx and $sig.y > $sone.y then "1" else "0" end)
          ] | @tsv
      '
    }

    IFS=$'\t' read -r vid v_not_left sigid sig_below < <(state)
    if [ "$v_not_left" = "0" ] && [ "$sig_below" = "0" ]; then
      exit 0
    fi

    prev_win=$(${umbriel} focused-window --json 2>/dev/null | ${jq} -r '.id // empty' || true)
    prev_out=$(${umbriel} outputs --json 2>/dev/null | ${jq} -r 'first(.[] | select(.focused) | .name) // empty' || true)
    prev_philips_ws=$(${umbriel} workspaces --json 2>/dev/null \
      | ${jq} -r --arg o "$philips_out" 'first(.[] | select(.output == $o and .active) | .index) // empty' || true)

    cleanup() {
      if [ -n "$prev_philips_ws" ] && [ "$prev_philips_ws" != "2" ]; then
        ${umbriel} msg workspace-switch --index "$prev_philips_ws" --output "$philips_out" >/dev/null 2>&1 || true
      fi
      if [ -n "$prev_win" ]; then
        ${umbriel} msg window-focus-warp "$prev_win" >/dev/null 2>&1 || true
      elif [ -n "$prev_out" ] && [ "$prev_out" != "$philips_out" ]; then
        ${umbriel} msg output-focus-left >/dev/null 2>&1 || true
      fi
    }
    trap cleanup EXIT

    # Layout swaps target the pointer output, so warp focus to the window being moved.
    if [ "$vid" != "-" ] && [ "$v_not_left" = "1" ]; then
      ${umbriel} msg window-focus-warp "$vid" >/dev/null 2>&1 || true
      ${umbriel} msg window-swap-left >/dev/null 2>&1 || true
      sleep 0.2
    fi

    IFS=$'\t' read -r _ _ sigid sig_below < <(state)
    if [ "$sigid" != "-" ] && [ "$sig_below" = "1" ]; then
      ${umbriel} msg window-focus-warp "$sigid" >/dev/null 2>&1 || true
      ${umbriel} msg window-swap-up >/dev/null 2>&1 || true
      sleep 0.2
    fi
  '';
  # Start comms sequentially so master gets Vesktop, then Signal over Sone; verify after.
  commsAutostart = pkgs.writeShellScript "umbriel-comms-autostart" ''
    set -u
    sleep 5
    philips_out=$(${umbriel} outputs --json 2>/dev/null \
      | ${jq} -r --arg c "${philips}" 'first(.[] | select(.config_name == $c) | .name) // empty')
    ws=""
    if [ -n "$philips_out" ]; then
      ws=$(${umbriel} workspaces --json 2>/dev/null \
        | ${jq} -r --arg o "$philips_out" 'first(.[] | select(.output == $o and .index == 2) | .id) // empty')
    fi

    wait_for_win() {
      local pattern="$1" timeout="$2" stable="$3"
      [ -n "$ws" ] || return 0
      local deadline=$((SECONDS + timeout)) id="" seen=0 cur=""
      while [ "$SECONDS" -lt "$deadline" ]; do
        cur=$(${umbriel} windows --json 2>/dev/null \
          | ${jq} -r --arg ws "$ws" --arg re "$pattern" \
            'first(.[] | select(.workspace == $ws and (.floating | not) and (.app_id | test($re))) | .id) // empty')
        if [ -n "$cur" ]; then
          if [ "$cur" = "$id" ]; then
            seen=$((seen + 1))
          else
            id="$cur"
            seen=1
          fi
          [ "$seen" -ge "$stable" ] && return 0
        else
          id=""
          seen=0
        fi
        sleep 0.5
      done
      return 1
    }

    mullvad-exclude vesktop </dev/null >/dev/null 2>&1 &
    wait_for_win '^vesktop$' 30 4 || true

    signal-desktop --password-store=gnome-libsecret </dev/null >/dev/null 2>&1 &
    wait_for_win '^(signal|Signal)$' 25 2 || true

    sone </dev/null >/dev/null 2>&1 &
    wait_for_win '^sone$' 25 2 || true

    sleep 1
    ${commsArrange}
  '';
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
    xdg.configFile."umbriel/config.toml".text =
      builtins.replaceStrings
        [ "@BOOTSTRAP@" "@COMMS_AUTOSTART@" "@SUMMON@" "@DND@" ]
        [ "${bootstrap}" "${commsAutostart}" "${summon}" "${dnd}" ]
        (builtins.readFile ./umbriel/config.toml);
    xdg.configFile."umbriel/games.toml".source = ./umbriel/games.toml;
  };
}
