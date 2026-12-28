# shellcheck shell=bash
set -eu
systemctl() { echo active; }
journalctl() { printf '%s\n' "$events"; }
export -f systemctl journalctl
export events
events='{"JOB_TYPE":"start","JOB_RESULT":"done","__REALTIME_TIMESTAMP":"1700000000000000"}'
report=$(bash "$1" backup)
grep -q 'over 36 hours' <<< "$report"
events+=$'\n{"JOB_TYPE":"start","JOB_RESULT":"failed","__REALTIME_TIMESTAMP":"1700000200000000"}'
report=$(bash "$1" backup)
grep -q 'Last result .*failed' <<< "$report"
grep -q 'Last success .*2023' <<< "$report"
# Stopping a backup partway is not a success.
events='{"JOB_TYPE":"stop","JOB_RESULT":"done","__REALTIME_TIMESTAMP":"1700000300000000"}'
report=$(bash "$1" backup)
grep -q 'No success in recent history' <<< "$report"
events=""
report=$(bash "$1" backup)
grep -q 'No success in recent history' <<< "$report"
