# shellcheck shell=bash
tree() { echo "$1"; for c in $(@procps@/bin/ps -o pid= --ppid "$1"); do tree "$c"; done; }
mapfile -t pids < <(@procps@/bin/ps -eo pid=,args= | @gawk@/bin/awk '$2 ~ /\/reaper$/ && $3 == "SteamLaunch" { print $1 }' |
  while read -r r; do tree "$r"; done)
if (( ${#pids[@]} )); then
  kill -TERM "${pids[@]}" 2>/dev/null
  sleep 5
  kill -KILL "${pids[@]}" 2>/dev/null
fi
steam steam://open/bigpicture
