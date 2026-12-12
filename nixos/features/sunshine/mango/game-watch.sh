# shellcheck shell=bash
jq=@jq@/bin/jq
seen=" "
@mmsg@ watch all-clients | while IFS= read -r ev; do
  while read -r id mon; do
    [ -n "$id" ] || continue
    [ "$mon" = SUNSHINE ] || @mmsg@ dispatch tagmon,SUNSHINE,1 "client,$id" >/dev/null
    case "$seen" in *" $id "*) continue ;; esac
    seen="$seen$id "
    sleep 1
    @mmsg@ get client "$id" | $jq -e '.is_fullscreen or .is_floating' >/dev/null ||
      @mmsg@ dispatch togglefullscreen "client,$id" >/dev/null
  done <<< "$(echo "$ev" | $jq -r '.clients[]? | select(.appid | startswith("steam_app_")) | "\(.id) \(.monitor)"')"
done
