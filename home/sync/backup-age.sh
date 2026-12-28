# shellcheck shell=bash
# Alert once when the last good NAS backup is over three days old.

warned="${XDG_STATE_HOME:-$HOME/.local/state}/nas-backup-warned"
# JOB_TYPE=start: a backup that was stopped partway also ends as "done".
last=$(journalctl --user USER_UNIT=nas-backup.service JOB_TYPE=start JOB_RESULT=done -n 1 --no-pager -o json |
  jq -r '.__REALTIME_TIMESTAMP | tonumber / 1000000 | floor')

if [[ -n $last ]] && (($(date +%s) - last <= 3 * 86400)); then
  rm -f "$warned"
  exit 0
fi
[[ ! -e $warned || $(cat "$warned") != "${last:-never}" ]] || exit 0

if [[ -n $last ]]; then
  when="Last good backup: $(date -d "@$last" '+%A %-d %B')."
else
  when="No good backup on record."
fi
notify-send -a "NAS backup" -u critical "NAS backup is getting old" "$when Is the home server on?"
echo "${last:-never}" >"$warned"
