# shellcheck shell=bash
row() { printf '%-18s %s\n' "$1" "$2"; }
section() {
  if [[ -t 1 && -z ${NO_COLOR:-} ]]; then
    printf '\n\033[1m%s\033[0m\n' "$1"
  else
    printf '\n%s\n' "$1"
  fi
}

state() {
  local result
  result=$(systemctl --user is-active "$1" 2>/dev/null) || true
  echo "${result:-Unavailable}"
}

failed_units() {
  local units
  if ! units=$(systemctl "$@" --failed --no-pager --no-legend --plain); then
    echo "Unavailable"
  elif [[ -z $units ]]; then
    echo "None"
  else
    awk '{print $1}' <<< "$units"
  fi
}

summary() {
  row Session "${XDG_CURRENT_DESKTOP:-Unknown}"
  row Kernel "$(uname -r)"
  if [[ ! -e /run/booted-system/kernel || ! -e /run/current-system/kernel ]]; then
    row "Kernel restart" "Unknown"
  elif [[ /run/booted-system/kernel -ef /run/current-system/kernel &&
          /run/booted-system/kernel-modules -ef /run/current-system/kernel-modules ]]; then
    row "Kernel restart" "Not needed"
  else
    row "Kernel restart" "Reboot recommended"
  fi
  row "Root free" "$(df -h --output=avail / | awk 'NR==2 {print $1}')"
  row "System failures" "$(failed_units)"
  row "User failures" "$(failed_units --user)"
}

desktop() {
  row Noctalia "$(state noctalia.service)"
  row Audio "$(state pipewire.service)"
  if [[ $(state home-alerts.path) == active && ! -e $HOME/.config/home-alerts/url ]]; then
    row "Home alerts" "Waiting for address"
  else
    row "Home alerts" "$(state home-alerts.service)"
  fi
  if [[ -S ${UMBRIEL_SOCKET:-} ]]; then
    umbriel outputs --json | jq -r '.[] | select(.enabled) | .model as $model |
      .modes[] | select(.current) | "\($model)  \(.width)×\(.height) at \(.refresh_mhz/1000|round) Hz"' ||
      row Displays Unavailable
  elif [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
    hyprctl monitors -j | jq -r '.[] | "\(.model)  \(.width)×\(.height) at \(.refreshRate|round) Hz"' ||
      row Displays Unavailable
  fi
}

gaming() {
  if [[ -r /sys/kernel/sched_ext/root/ops ]]; then
    row Scheduler "$(< /sys/kernel/sched_ext/root/ops)"
  else
    row Scheduler "No active sched_ext policy detected"
  fi
  for driver in /sys/class/drm/card*/device/driver; do
    if [[ -L $driver ]]; then row "GPU driver" "$(basename "$(readlink "$driver")")"; fi
  done
  row "Nix Proton" "${GAV_PROTON:-Unavailable}"
  if command -v gamemoderun >/dev/null; then row GameMode Installed; else row GameMode Unavailable; fi
  row "Game DND" "$(state game-dnd.service)"
  if [[ -z ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
    row "Push-to-talk" "$(state vesktop-ptt.service)"
  else
    row "Push-to-talk" "Hyprland bindings"
  fi
  row Sunshine "$(state sunshine.service)"
  row "Remote Play" "$(state remoteplay-watch.service)"
}

backup() {
  local last next stamp history now
  row "Backup timer" "$(state nas-backup.timer)"
  next=$(systemctl --user show nas-backup.timer -p NextElapseUSecRealtime --value 2>/dev/null) || next=""
  row "Next run" "${next:-Unavailable}"
  if [[ $(state nas-backup.service) == activating ]]; then row "NAS backup" Running; fi
  # Read only completion events from the user manager, including earlier boots.
  # A backup stopped partway logs a "stop" job that is also "done"; skip those.
  if ! history=$(journalctl --user USER_UNIT=nas-backup.service -n 60 --no-pager -o json \
      --output-fields=JOB_TYPE,JOB_RESULT,UNIT_RESULT,MESSAGE_ID 2>/dev/null |
      jq -sr 'reverse | map(select((.JOB_RESULT and .JOB_TYPE == "start") or .UNIT_RESULT)) |
        .[] | [(.JOB_RESULT // .UNIT_RESULT), (.__REALTIME_TIMESTAMP | tonumber / 1000000 | floor)] | @tsv'); then
    row "Backup history" "Unavailable"
    return
  fi
  last=${history%%$'\n'*}
  if [[ -n $last && $last != done$'\t'* ]]; then
    row "Last result" "${last%%$'\t'*} at $(date -d "@${last##*$'\t'}" '+%F %T')"
  fi
  stamp=$(awk '$1=="done" {print $2; exit}' <<< "$history")
  if [[ -n $stamp ]]; then
    now=$(date +%s)
    row "Last success" "$(date -d "@$stamp" '+%F %T')"
    if (( now - stamp > 36 * 3600 )); then row Attention "Last backup is over 36 hours old"; fi
  else
    row "Last success" "No success in recent history"
  fi
}

case "${1:-full}" in
  full) summary; section Desktop; desktop; section Gaming; gaming; section Backups; backup ;;
  desktop) summary; desktop ;;
  gaming) gaming ;;
  backup) backup ;;
  -h|--help) echo 'health [desktop|gaming|backup|full]' ;;
  *) echo 'Use health [desktop|gaming|backup|full]' >&2; exit 2 ;;
esac
