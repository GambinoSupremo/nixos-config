# shellcheck shell=bash
jq=@jq@/bin/jq
onStream() { @mmsg@ get all-clients | $jq -r '.clients[] | select(.monitor == "SUNSHINE") | .id'; }
case "$1" in
start)
  # Reuse a leftover from a stream whose undo never ran; windows on it stay put.
  if ! @mmsg@ get all-monitors | $jq -e 'any(.monitors[]; .name == "SUNSHINE")' >/dev/null; then
    @mmsg@ dispatch create_virtual_output,SUNSHINE
    for _ in $(seq 50); do
      @mmsg@ get all-monitors | $jq -e 'any(.monitors[]; .name == "SUNSHINE")' >/dev/null && break
      sleep 0.1
    done
  fi
  @mangoLend@
  [ -f "@watchPid@" ] && kill -- "-$(cat "@watchPid@")" 2>/dev/null
  setsid @mangoGameWatch@ >/dev/null 2>&1 < /dev/null & echo $! > "@watchPid@"
  ;;
stop)
  [ -f "@watchPid@" ] && kill -- "-$(cat "@watchPid@")" 2>/dev/null; rm -f "@watchPid@"
  # Windows left on a destroyed output are stranded until it comes back; move them all first.
  for _ in $(seq 10); do
    ids=$(onStream)
    [ -n "$ids" ] || break
    for id in $ids; do
      @mmsg@ dispatch 'tagmon,model:@alienwareModel@,1' "client,$id" >/dev/null
    done
    sleep 0.2
  done
  [ -z "$(onStream)" ] && @mmsg@ dispatch destroy_all_virtual_output
  # Drops the stream's runtime window rules.
  @mmsg@ dispatch reload_config
  ;;
esac
