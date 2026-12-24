# shellcheck shell=bash
# jq expands its own variables.
# shellcheck disable=SC2016
jq=@jq@/bin/jq
cfg="$HOME/.config/umbriel/stream.toml"
# Focus each matching window, then move it (the move acts on the focused window).
moveAll() {
  @umbriel@ windows --json | $jq -r --arg sel "$1" '.[] | select(.app_id | test("^(steam|steam_app_.*|.*[.]exe|dota2)$")) | select((.output == "SUNSHINE") == ($sel == "on")) | .id' |
  while read -r id; do
    @umbriel@ msg window-focus "$id" >/dev/null
    @umbriel@ msg window-move-to-workspace-silent "$2" --output "$3" >/dev/null
  done
}
case "$1" in
start)
  @umbriel@ output-destroy SUNSHINE >/dev/null 2>&1
  @umbriel@ output-create SUNSHINE "${SUNSHINE_CLIENT_WIDTH:-1920}x${SUNSHINE_CLIENT_HEIGHT:-1080}@${SUNSHINE_CLIENT_FPS:-60}" >/dev/null
  for _ in $(seq 50); do
    @wlr_randr@/bin/wlr-randr --json | $jq -e 'any(.[]; .name == "SUNSHINE" and .enabled)' >/dev/null && break
    sleep 0.1
  done
  @wlr_randr@/bin/wlr-randr --json | $jq -e 'any(.[]; .name == "SUNSHINE" and .enabled)' >/dev/null || exit 1
  printf '%s' @streamRules@ > "$cfg"
  @umbriel@ msg config-reload >/dev/null
  moveAll off 1 SUNSHINE
  @umbriel@ msg workspace-switch 1 --output SUNSHINE >/dev/null
  [ -f "@watchPid@" ] && kill -- "-$(cat "@watchPid@")" 2>/dev/null
  setsid @umbrielGameWatch@ >/dev/null 2>&1 < /dev/null & echo $! > "@watchPid@"
  ;;
stop)
  [ -f "@watchPid@" ] && kill -- "-$(cat "@watchPid@")" 2>/dev/null; rm -f "@watchPid@"
  rm -f "$cfg"
  @umbriel@ msg config-reload >/dev/null
  aw=$(@wlr_randr@/bin/wlr-randr --json | $jq -r '.[] | select(.model == "@alienwareModel@") | .name')
  if [ -n "$aw" ]; then moveAll on 2 "$aw"; fi
  @umbriel@ output-destroy SUNSHINE >/dev/null
  ;;
esac
