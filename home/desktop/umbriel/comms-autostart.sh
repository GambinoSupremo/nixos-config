# shellcheck shell=bash
# jq expands its own variables.
# shellcheck disable=SC2016
set -u
sleep 5
philips_out=$(@umbriel@ outputs --json 2>/dev/null \
  | @jq@ -r --arg c "@philips@" 'first(.[] | select(.config_name == $c) | .name) // empty')
ws=""
if [ -n "$philips_out" ]; then
  ws=$(@umbriel@ workspaces --json 2>/dev/null \
    | @jq@ -r --arg o "$philips_out" 'first(.[] | select(.output == $o and .index == 2) | .id) // empty')
fi

wait_for_win() {
  local pattern="$1" timeout="$2" stable="$3"
  [ -n "$ws" ] || return 0
  local deadline=$((SECONDS + timeout)) id="" seen=0 cur=""
  while [ "$SECONDS" -lt "$deadline" ]; do
    cur=$(@umbriel@ windows --json 2>/dev/null \
      | @jq@ -r --arg ws "$ws" --arg re "$pattern" \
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
@commsArrange@
