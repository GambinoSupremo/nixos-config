# shellcheck shell=bash
@socat@/bin/socat -U - UNIX-CONNECT:"$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock" |
while IFS= read -r ev; do
  # Reloads (e.g. Noctalia's wallpaper→theme) reset SUNSHINE's mode and re-pin ws 2 to the Alienware.
  if [ "${ev%%>>*}" = configreloaded ]; then
    sleep 0.5
    @lendWs2@
    continue
  fi
  # Hyprland 0.57: the steam-games monitor rule pulls ws 2 back to the Alienware when a game maps.
  case "$ev" in
  moveworkspacev2\>\>2,*)
    [ "${ev##*,}" = SUNSHINE ] && continue
    hyprctl dispatch 'hl.dsp.workspace.move({ workspace = 2, monitor = "SUNSHINE" })'
    sleep 0.2
    # A fullscreen game can block the move and strand ws 2.
    hyprctl workspaces -j | @jq@/bin/jq -e 'any(.[]; .name == "2" and .monitor == "SUNSHINE")' >/dev/null || @lendWs2@
    continue ;;
  esac
  case "$ev" in openwindow\>\>*|movewindowv2\>\>*) ;; *) continue ;; esac
  # Battle.net's main window stays hidden (dotfiles hypr/rule.lua), even on a stream.
  hyprctl clients -j | @jq@/bin/jq -r '.[] | select((.class | test("^steam_app_|[.]exe$|^dota2$")) and .workspace.name != "2" and .title != "Battle.net") | .address' |
  while read -r a; do
    hyprctl dispatch "hl.dsp.window.move({ workspace = \"2\", window = \"address:$a\", follow = true })"
  done
  # Games open "silent" (unfocused) behind Big Picture, which then eats the controller.
  # Focus each new game window and make sure it's fullscreen.
  case "$ev" in openwindow\>\>*) ;; *) continue ;; esac
  IFS=, read -r a _ cls _ <<< "${ev#openwindow>>}"
  case "$cls" in steam_app_*|*.exe|dota2) ;; *) continue ;; esac
  sleep 1
  # Battle.net shares WoW's class but isn't a game; its title arrives after it opens.
  hyprctl clients -j | @jq@/bin/jq -e --arg a "0x$a" '.[] | select(.address == $a and (.title | test("^Battle[.]net")))' >/dev/null && continue
  hyprctl dispatch "hl.dsp.focus({ window = \"address:0x$a\" })"
  hyprctl clients -j | @jq@/bin/jq -e --arg a "0x$a" '.[] | select(.address == $a and .fullscreen == 0 and (.floating | not))' >/dev/null &&
    hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set" })'
done
