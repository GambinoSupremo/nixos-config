# shellcheck shell=bash
row() { printf '%-18s %s\n' "$1" "$2"; }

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

row Desktop "${XDG_CURRENT_DESKTOP:-Unknown}"
row Kernel "$(uname -r)"
if [[ ! -e /run/booted-system/kernel || ! -e /run/current-system/kernel ]]; then
  row "Kernel restart" "Unknown"
elif [[ /run/booted-system/kernel -ef /run/current-system/kernel &&
        /run/booted-system/kernel-modules -ef /run/current-system/kernel-modules ]]; then
  row "Kernel restart" "Not needed"
else
  row "Kernel restart" "Reboot recommended"
fi
if [[ -r /sys/kernel/sched_ext/root/ops ]]; then
  row Scheduler "$(< /sys/kernel/sched_ext/root/ops)"
fi
row "Root free" "$(df -h --output=avail / | tail -1 | xargs)"
row "System failures" "$(failed_units)"
row "User failures" "$(failed_units --user)"

state() {
  local result
  result=$(systemctl --user is-active "$1" 2>/dev/null) || true
  echo "${result:-Unavailable}"
}
row Noctalia "$(state noctalia.service)"
row Audio "$(state pipewire.service)"
if [[ $(state home-alerts.path) == active && ! -e $HOME/.config/home-alerts/url ]]; then
  row "Home alerts" "Waiting for address"
else
  row "Home alerts" "$(state home-alerts.service)"
fi

backup() { systemctl --user show nas-backup.service -p "$1" --value 2>/dev/null || true; }
row "Backup timer" "$(state nas-backup.timer)"
last=$(backup ExecMainExitTimestamp)
if [[ $(backup ActiveState) == activating ]]; then
  row "NAS backup" "Running"
elif [[ -n $last ]]; then
  row "NAS backup" "$(backup Result) at $last"
else
  row "NAS backup" "No completion recorded in this session"
fi
