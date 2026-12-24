# shellcheck shell=bash
# Reopening the stream onto a running game: gameWatch already put it on the stream.
@procps@/bin/pgrep -x Wow.exe >/dev/null && exit 0
# Hyprland only; Umbriel's window rules already handle both helpers below.
onHyprland() { [ "$XDG_CURRENT_DESKTOP" = Hyprland ]; }
(
  onHyprland || exit 0
  while :; do
    # The stream can sit on an empty workspace, hiding the sign-in window.
    hyprctl dispatch 'hl.dsp.focus({ workspace = "2" })'
    # Keep a real password prompt usable on the stream.
    a=$(hyprctl clients -j | @jq@/bin/jq -r 'first(.[] | select(.class == "steam_app_default" and .title == "Battle.net Login" and (.floating | not)) | .address) // empty')
    if [ -n "$a" ]; then
      hyprctl dispatch "hl.dsp.window.float({ action = \"enable\", window = \"address:$a\" })"
      hyprctl dispatch "hl.dsp.window.resize({ x = 600, y = 700, window = \"address:$a\" })"
      hyprctl dispatch "hl.dsp.window.center({ window = \"address:$a\" })"
    fi
    @coreutils@/bin/sleep 1
  done
) >/dev/null 2>&1 &
keep_visible=$!
@systemd@/bin/systemctl --user start battlenet-signin.service
rc=$?
kill "$keep_visible" 2>/dev/null
if [ "$rc" -ne 0 ]; then
  @alerts@/bin/notify-send -a "WoW Forever" "WoW Forever" "Battle.net didn't sign in. WoW wasn't started."
  exit 1
fi
# WoW can draw its menus and scene misaligned on the stream until its window changes size.
(
  onHyprland || exit 0
  for _ in $(@coreutils@/bin/seq 300); do
    a=$(hyprctl clients -j | @jq@/bin/jq -r 'first(.[] | select(.title == "World of Warcraft") | .address) // empty')
    [ -n "$a" ] && break
    @coreutils@/bin/sleep 1
  done
  [ -n "$a" ] || exit 0
  @coreutils@/bin/sleep 20
  hyprctl dispatch "hl.dsp.window.fullscreen_state({ internal = 0, client = 0, window = \"address:$a\" })"
  @coreutils@/bin/sleep 4
  hyprctl dispatch "hl.dsp.window.fullscreen_state({ internal = 2, client = 2, window = \"address:$a\" })"
) >/dev/null 2>&1 &
exec @coreutils@/bin/env LUTRIS_SKIP_INIT=1 @lutris@/bin/lutris lutris:rungameid/6
