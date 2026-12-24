# shellcheck shell=bash
log="$HOME/.local/share/Steam/logs/streaming_log.txt"
flag="$XDG_RUNTIME_DIR/remoteplay-active"
set -o pipefail # so systemd restarts this if tail dies
hasScreen() { @wlr_randr@/bin/wlr-randr --json | @jq@/bin/jq -e 'any(.[]; .name == "SUNSHINE" and .enabled)' >/dev/null; }
# Restarted mid-stream: keep the flag, so the end of the stream still cleans up.
hasScreen || rm -f "$flag"
@coreutils@/bin/tail -F -n0 "$log" 2>/dev/null | while IFS= read -r line; do
  case "$line" in
  *"Streaming started to "*)
    # Skip if a Moonlight stream already owns SUNSHINE.
    hasScreen && continue
    touch "$flag"
    SUNSHINE_CLIENT_WIDTH=2560 SUNSHINE_CLIENT_HEIGHT=1440 SUNSHINE_CLIENT_FPS=120 @streamDisplay@ start || rm -f "$flag"
    ;;
  *"PipeWire: Unloading null sink"*)
    [ -f "$flag" ] && { rm -f "$flag"; @streamDisplay@ stop; }
    ;;
  esac
done
