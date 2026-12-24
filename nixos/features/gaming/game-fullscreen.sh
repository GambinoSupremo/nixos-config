# shellcheck shell=bash
# Fullscreens games on Hyprland that open without focus, where its own rule is skipped.
# Games tagged "windowed" in dotfiles hypr/rule.lua are left alone.
set -o pipefail
@socat@/bin/socat -U - UNIX-CONNECT:"$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock" |
while IFS= read -r ev; do
  case "$ev" in openwindow\>\>*) ;; *) continue ;; esac
  IFS=, read -r a _ cls title <<< "${ev#openwindow>>}"
  case "$cls" in steam_app_*|*.exe|dota2|gamescope) ;; *) continue ;; esac
  case "$title" in Launcher|broken) continue ;; esac
  sleep 1
  hyprctl clients -j | @jq@/bin/jq -e --arg a "0x$a" '.[] | select(.address == $a and .fullscreen == 0 and (.floating | not) and (any(.tags[]; startswith("windowed")) | not))' >/dev/null || continue
  hyprctl dispatch "hl.dsp.focus({ window = \"address:0x$a\" })"
  hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set" })'
done
