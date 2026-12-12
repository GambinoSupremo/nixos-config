# shellcheck shell=bash
# jq expands its own variables.
# shellcheck disable=SC2016
set -u
philips_out=$(@umbriel@ outputs --json 2>/dev/null \
  | @jq@ -r --arg c "@philips@" 'first(.[] | select(.config_name == $c) | .name) // empty')
[ -n "$philips_out" ] || exit 0
ws=$(@umbriel@ workspaces --json 2>/dev/null \
  | @jq@ -r --arg o "$philips_out" 'first(.[] | select(.output == $o and .index == 2 and .layout == "master") | .id) // empty')
[ -n "$ws" ] || exit 0

state() {
  @umbriel@ windows --json 2>/dev/null | @jq@ -r --arg ws "$ws" '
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

prev_win=$(@umbriel@ focused-window --json 2>/dev/null | @jq@ -r '.id // empty' || true)
prev_out=$(@umbriel@ outputs --json 2>/dev/null | @jq@ -r 'first(.[] | select(.focused) | .name) // empty' || true)
prev_philips_ws=$(@umbriel@ workspaces --json 2>/dev/null \
  | @jq@ -r --arg o "$philips_out" 'first(.[] | select(.output == $o and .active) | .index) // empty' || true)

cleanup() {
  if [ -n "$prev_philips_ws" ] && [ "$prev_philips_ws" != "2" ]; then
    @umbriel@ msg workspace-switch --index "$prev_philips_ws" --output "$philips_out" >/dev/null 2>&1 || true
  fi
  if [ -n "$prev_win" ]; then
    @umbriel@ msg window-focus-warp "$prev_win" >/dev/null 2>&1 || true
  elif [ -n "$prev_out" ] && [ "$prev_out" != "$philips_out" ]; then
    @umbriel@ msg output-focus-left >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

# Layout swaps target the pointer output, so warp focus to the window being moved.
if [ "$vid" != "-" ] && [ "$v_not_left" = "1" ]; then
  @umbriel@ msg window-focus-warp "$vid" >/dev/null 2>&1 || true
  @umbriel@ msg window-swap-left >/dev/null 2>&1 || true
  sleep 0.2
fi

IFS=$'\t' read -r _ _ sigid sig_below < <(state)
if [ "$sigid" != "-" ] && [ "$sig_below" = "1" ]; then
  @umbriel@ msg window-focus-warp "$sigid" >/dev/null 2>&1 || true
  @umbriel@ msg window-swap-up >/dev/null 2>&1 || true
  sleep 0.2
fi
