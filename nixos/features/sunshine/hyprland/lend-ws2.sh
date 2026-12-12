# shellcheck shell=bash
jq=@jq@/bin/jq
hyprctl eval "hl.monitor({ output = \"SUNSHINE\", mode = \"${SUNSHINE_CLIENT_WIDTH:-1920}x${SUNSHINE_CLIENT_HEIGHT:-1080}@${SUNSHINE_CLIENT_FPS:-60}\", position = \"auto-right\", scale = 1 })"
hyprctl clients -j | $jq -r '.[] | select(.workspace.name == "2" and .fullscreen != 0) | .address' |
while read -r a; do
  hyprctl dispatch "hl.dsp.focus({ window = \"address:$a\" })"
  hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "fullscreen" })'
done
for _ in $(seq 25); do
  hyprctl dispatch 'hl.dsp.workspace.move({ workspace = "2", monitor = "SUNSHINE" })'
  hyprctl workspaces -j | $jq -e 'any(.[]; .name == "2" and .monitor == "SUNSHINE")' >/dev/null && break
  sleep 0.2
done
hyprctl dispatch 'hl.dsp.focus({ workspace = "2" })'
sleep 0.5
# Focus a running game (fullscreen) so Big Picture doesn't keep the controller on reconnect.
hyprctl clients -j | $jq -r '.[] | select((.class | test("^steam_app_|[.]exe$|^dota2$")) and (.floating | not) and (.title | test("^Battle[.]net") | not)) | "\(.address) \(.fullscreen)"' |
while read -r a fs; do
  hyprctl dispatch "hl.dsp.focus({ window = \"address:$a\" })"
  [ "$fs" = 0 ] && hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set" })'
done
