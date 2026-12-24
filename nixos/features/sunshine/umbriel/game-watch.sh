# shellcheck shell=bash
# jq expands its own variables.
# shellcheck disable=SC2016
jq=@jq@/bin/jq
seen=" "
@umbriel@ subscribe windows | while IFS= read -r ev; do
  while read -r id out; do
    [ -n "$id" ] || continue
    if [ "$out" != SUNSHINE ]; then
      @umbriel@ msg window-focus "$id" >/dev/null
      @umbriel@ msg window-move-to-workspace-silent 1 --output SUNSHINE >/dev/null
    fi
    case "$seen" in *" $id "*) continue ;; esac
    seen="$seen$id "
    sleep 1
    @umbriel@ msg window-focus "$id" >/dev/null
    @umbriel@ windows --json | $jq -e --arg id "$id" '.[] | select((.id | tostring) == $id and (.fullscreen or .floating | not)
      and ((.title // "") | test("^(Launcher|broken)$") | not))' >/dev/null &&
      @umbriel@ msg window-toggle-fullscreen >/dev/null
  done <<< "$(echo "$ev" | $jq -r '.data[]? | select(.app_id | test("^steam_app_|[.]exe$|^dota2$")) | "\(.id) \(.output)"')"
done
