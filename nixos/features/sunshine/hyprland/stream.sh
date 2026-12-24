# shellcheck shell=bash
case "$1" in
start)
  # Clear a leftover from a stream whose undo never ran.
  hyprctl output destroy SUNSHINE >/dev/null 2>&1
  # Noctalia rewrites noctalia.lua on wallpaper changes; no auto-reload mid-stream.
  hyprctl eval 'hl.config({ misc = { disable_autoreload = true } })'
  hyprctl output create headless SUNSHINE
  # Output appears asynchronously; mode/workspace calls before then silently fail.
  for _ in $(seq 50); do
    hyprctl monitors -j | @jq@/bin/jq -e 'any(.[]; .name == "SUNSHINE")' >/dev/null && break
    sleep 0.1
  done
  hyprctl monitors -j | @jq@/bin/jq -e 'any(.[]; .name == "SUNSHINE")' >/dev/null || exit 1
  # Hypr rules pin Steam + games to workspace 2; lend it to the stream.
  @lendWs2@
  # XWayland games size borderless windows from the X11 primary output.
  @xrandr@/bin/xrandr --output SUNSHINE --primary
  [ -f "@watchPid@" ] && kill -- "-$(cat "@watchPid@")" 2>/dev/null
  setsid @gameWatch@ >/dev/null 2>&1 < /dev/null & echo $! > "@watchPid@"
  ;;
stop)
  [ -f "@watchPid@" ] && kill -- "-$(cat "@watchPid@")" 2>/dev/null; rm -f "@watchPid@"
  # A fullscreen game can block the move, so drop fullscreen until the output is gone.
  full=$(hyprctl clients -j | @jq@/bin/jq -r '.[] | select(.workspace.id == 2 and .fullscreen != 0) | "\(.address) \(.fullscreen) \(.fullscreenClient)"')
  while read -r a _; do
    [ -n "$a" ] && hyprctl dispatch "hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = \"address:$a\" })"
  done <<< "$full"
  for _ in $(seq 25); do
    hyprctl dispatch 'hl.dsp.workspace.move({ workspace = "2", monitor = "desc:@alienware@" })'
    hyprctl workspaces -j | @jq@/bin/jq -e 'any(.[]; .id == 2 and .monitor == "SUNSHINE") | not' >/dev/null && break
    sleep 0.2
  done
  hyprctl output destroy SUNSHINE
  aw=$(hyprctl monitors -j | @jq@/bin/jq -r '.[] | select(.model == "@alienwareModel@") | .name')
  [ -n "$aw" ] && @xrandr@/bin/xrandr --output "$aw" --primary
  # Re-enable and pick up any theme changes made during the stream.
  hyprctl eval 'hl.config({ misc = { disable_autoreload = false } })'
  hyprctl reload
  while read -r a i c; do
    [ -n "$a" ] && hyprctl dispatch "hl.dsp.window.fullscreen_state({ internal = $i, client = $c, window = \"address:$a\" })"
  done <<< "$full"
  ;;
esac
