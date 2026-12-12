# shellcheck shell=bash
log="$HOME/.local/share/Steam/logs/streaming_log.txt"
flag="$XDG_RUNTIME_DIR/remoteplay-active"
rm -f "$flag"
@coreutils@/bin/tail -F -n0 "$log" 2>/dev/null | while IFS= read -r line; do
  case "$line" in
  *"Streaming started to "*)
    # Skip if a Moonlight stream already owns SUNSHINE.
    @wlr_randr@/bin/wlr-randr --json | @jq@/bin/jq -e 'any(.[]; .name == "SUNSHINE")' >/dev/null && continue
    touch "$flag"
    SUNSHINE_CLIENT_WIDTH=2560 SUNSHINE_CLIENT_HEIGHT=1440 SUNSHINE_CLIENT_FPS=120 @streamDisplay@ start
    ;;
  *"PipeWire: Unloading null sink"*)
    [ -f "$flag" ] && { rm -f "$flag"; @streamDisplay@ stop; }
    ;;
  esac
done
