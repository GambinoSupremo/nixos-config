# shellcheck shell=bash
# Switch themes (palette, wallpapers, window style, font) and run onThemeChange hooks.
# Inputs from runtimeEnv: THEMES_LIST, THEME_THUMBS, THEME_HOOKS_FILE.

themes="$THEMES_LIST"
thumbs="$THEME_THUMBS"
sdir="${XDG_STATE_HOME:-$HOME/.local/state}"
state="$sdir/theme-current"
# Themes added from GitHub links (theme-install).
[ -s "$sdir/theme-added" ] && themes+=$'\n'$(cat "$sdir/theme-added")
added_thumbs="${XDG_CACHE_HOME:-$HOME/.cache}/theme-thumbs"

row_of() { awk -F'|' -v n="$1" '$1 == n && !seen { print; seen = 1 }' <<<"$themes"; }
field() { row_of "$1" | cut -d'|' -f"$2"; }
names() { awk -F'|' -v m="$1" '$2 == m { print $1 }' <<<"$themes"; }
# A saved theme that has since been hidden counts as Everforest, the first-run theme.
current() {
  local name
  name=$(cat "$state" 2>/dev/null || true)
  [ -n "$(row_of "$name")" ] || name=Everforest
  echo "$name"
}
mode_of() {
  local m
  m=$(field "$1" 2)
  echo "${m:-dark}"
}
# Window style and font picked while a theme was on: name|style|font.
looks="$sdir/theme-looks"
look_of() {
  local style="" font="" own_style="" own_font=""
  IFS='|' read -r _ _ _ _ _ style font <<<"$(row_of "$1")"
  IFS='|' read -r _ own_style own_font <<<"$(awk -F'|' -v n="$1" '$1 == n' "$looks" 2>/dev/null)"
  # Themes from GitHub links come without either.
  style=${own_style:-${style:-soft}}
  font=${own_font:-${font:-JetBrains Mono}}
  echo "$style|$font"
}
# Favorites, one name per line.
favs="$sdir/theme-favorites"
is_fav() { grep -qxF -- "$1" "$favs" 2>/dev/null; }
# Only names that still exist.
fav_names() {
  local name
  [ -e "$favs" ] || return 0
  while IFS= read -r name; do
    [ -z "$(row_of "$name")" ] || echo "$name"
  done <"$favs"
}
fav_toggle() {
  local name tmp said
  name=$(current)
  if is_fav "$name"; then
    tmp=$(mktemp "$favs.XXXXXX")
    grep -vxF -- "$name" "$favs" >"$tmp" || true
    mv "$tmp" "$favs"
    said="No longer a favorite."
  else
    echo "$name" >>"$favs"
    said="Added to favorites."
  fi
  notify-send -a Theme -t 2000 "$name" "$said"
}

wait_noctalia() {
  for _ in {1..60}; do
    noctalia msg notification-dnd-status >/dev/null 2>&1 && break
    sleep 1
  done
}

# A different favorite each day; the day starts at 5 AM. Needs two favorites.
daily() {
  local day list
  [ ! -e "$sdir/theme-daily-off" ] || return 0
  day=$(date -d '5 hours ago' +%F)
  [ "$(cat "$sdir/theme-daily-last" 2>/dev/null)" != "$day" ] || return 0
  mapfile -t list < <(fav_names)
  [ "${#list[@]}" -ge 2 ] || return 0
  wait_noctalia
  mapfile -t list < <(fav_names | grep -vxF -- "$(current)")
  THEME_NOTIFY=1 apply "${list[RANDOM % ${#list[@]}]}"
  echo "$day" >"$sdir/theme-daily-last"
}
# Once a day at sunset: Gruvbox, or Everforest about one evening in four.
evening() {
  local day pick=Gruvbox
  [ ! -e "$sdir/theme-daily-off" ] || return 0
  day=$(date -d '5 hours ago' +%F)
  [ "$(cat "$sdir/theme-evening-last" 2>/dev/null)" != "$day" ] || return 0
  [ $((RANDOM % 4)) -ne 0 ] || pick=Everforest
  wait_noctalia
  [ "$(current)" = "$pick" ] || THEME_NOTIFY=1 apply "$pick"
  # After a late login the morning pick is skipped, not run on top.
  echo "$day" | tee "$sdir/theme-daily-last" >"$sdir/theme-evening-last"
}
daily_toggle() {
  if [ -e "$sdir/theme-daily-off" ]; then
    rm "$sdir/theme-daily-off"
    notify-send -a Theme -t 3000 "Theme of the day" "On. Needs at least two favorites."
  else
    touch "$sdir/theme-daily-off"
    notify-send -a Theme -t 3000 "Theme of the day" "Off"
  fi
}

# Rewrite the current theme's saved row; empty style and font drop it.
save_look() {
  local name tmp
  name=$(current)
  tmp=$(mktemp "$looks.XXXXXX")
  awk -F'|' -v n="$name" '$1 != n' "$looks" >"$tmp" 2>/dev/null || true
  [ -z "$1$2" ] || echo "$name|$1|$2" >>"$tmp"
  mv "$tmp" "$looks"
}
remember() {
  local style="" font=""
  IFS='|' read -r _ style font <<<"$(awk -F'|' -v n="$(current)" '$1 == n' "$looks" 2>/dev/null)"
  case "$1" in
    style) style=$2 ;;
    font) font=$2 ;;
    *) return 1 ;;
  esac
  save_look "$style" "$font"
}
# FROM_THEME keeps these two quiet and stops them saving the choice again.
apply_look() {
  local style font
  IFS='|' read -r style font <<<"$(look_of "$1")"
  if [ "$(window-style current)" != "$style" ]; then
    FROM_THEME=1 window-style "$style" 9>&- || notify-send -a Theme "$1" "Couldn't switch to $style windows."
  fi
  if [ "$(font current)" != "$font" ]; then
    FROM_THEME=1 font "$font" 9>&- || notify-send -a Theme "$1" "Couldn't switch the font to $font."
  fi
}

other() { [ "$1" = dark ] && echo light || echo dark; }

apply() {
  local line name mode source palette dir
  line=$(row_of "$1")
  [ -n "$line" ] || {
    echo "unknown theme: $1" >&2
    exit 1
  }
  IFS='|' read -r name mode source palette dir _ <<<"$line"
  dir="$HOME/Pictures/$dir"
  noctalia msg theme-mode-set "$mode" >/dev/null
  noctalia msg color-scheme-set "$source" "$palette" >/dev/null
  echo "$name" >"$state"
  echo "$name" >"$sdir/theme-last-$mode"
  if find -L "$dir" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) -print -quit 2>/dev/null | grep -q .; then
    { noctalia msg config-set wallpaper.directory "'$dir'" && noctalia msg wallpaper-random; } >/dev/null ||
      notify-send -a Theme "$name" "Couldn't change the wallpaper."
  else
    notify-send -a Theme "$name" "No wallpapers in $dir yet; kept the current ones."
  fi
  apply_look "$name"
  [ -n "${THEME_NOTIFY:-}" ] && notify-send -a Theme -t 2000 "Theme" "$name"
  export THEME_NAME="$name" THEME_MODE="$mode" THEME_SOURCE="$source" THEME_PALETTE="$palette" THEME_DIR="$dir"
  # shellcheck source=/dev/null
  source "$THEME_HOOKS_FILE"
}

# Next or previous favorite; with fewer than two, every theme in the current mode (bar scroll, Super+Alt+Shift+T).
step() {
  local list cur i k n
  cur=$(current)
  mapfile -t list < <(fav_names)
  [ "${#list[@]}" -ge 2 ] || mapfile -t list < <(names "$(mode_of "$cur")")
  n=${#list[@]}
  # Not in the list: next starts at the first, previous at the last.
  i=$(($1 > 0 ? n - 1 : 0))
  for k in "${!list[@]}"; do [ "${list[$k]}" = "$cur" ] && i=$k; done
  THEME_NOTIFY=1 apply "${list[$(((i + $1 + n) % n))]}"
}

# Light <-> dark: back to the last theme used in the other mode.
toggle() {
  local m t
  m=$(other "$(mode_of "$(current)")")
  t=$(cat "$sdir/theme-last-$m" 2>/dev/null || true)
  [ "$(field "$t" 2)" = "$m" ] || t=$(names "$m" | head -1)
  THEME_NOTIFY=1 apply "$t"
}

# Menu rows, favorites first: name, subtitle, thumbnail. Optional mode filter (dark|light).
rows() {
  local filter="${1:-}" cur m name mode dir sub look thumb t
  cur=$(current)
  m=$(mode_of "$cur")
  {
    if [ -n "$filter" ]; then
      awk -F'|' -v m="$filter" '$2 == m' <<<"$themes"
    else
      awk -F'|' -v m="$m" '$2 == m' <<<"$themes"
      awk -F'|' -v m="$m" '$2 != m' <<<"$themes"
    fi
  } | awk -F'|' 'NR == FNR { fav[$0]; next } $1 in fav { print; next } { rest = rest $0 "\n" } END { printf "%s", rest }' \
    <(fav_names; echo) - |
    while IFS='|' read -r name mode _ _ dir _; do
      look=$(look_of "$name")
      sub="${look/|/ · }"
      sub=${sub^}
      [ -n "$filter" ] || sub="${mode^} · $sub"
      [ "$name" = "$cur" ] && sub="$sub · current"
      is_fav "$name" && sub="★ $sub"
      thumb=""
      for t in "$added_thumbs/${dir##*/}.png" "$thumbs/${dir##*/}.png"; do
        [ -e "$t" ] && thumb=$t && break
      done
      printf '%s\t%s\t%s\n' "$name" "$sub" "$thumb"
    done
}

case "${1:-}" in
  list)
    cut -d'|' -f1,2 <<<"$themes" | tr '|' '\t'
    exit
    ;;
  rows)
    rows "${2:-}"
    exit
    ;;
  current)
    current
    exit
    ;;
  install)
    shift
    exec theme-install "$@"
    ;;
  check) exec theme-check ;;
  fav)
    if [ "${2:-}" = state ]; then
      is_fav "$(current)"
    else
      fav_toggle
    fi
    exit
    ;;
  daily)
    case "${2:-}" in
      state)
        [ ! -e "$sdir/theme-daily-off" ]
        exit
        ;;
      toggle)
        daily_toggle
        exit
        ;;
    esac
    ;;
  # Called by `font` and `window-style`: theme remember font|style VALUE
  remember)
    remember "${2:-}" "${3:-}"
    exit
    ;;
  "") exec sysmenu style.theme ;;
esac

# One switch at a time. Fast scrolling is dropped, anything else waits its turn.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/theme.lock"
case "${1:-}" in
  next | prev | toggle) flock -n 9 || exit 0 ;;
  *) flock -w 30 9 ;;
esac

case "${1:-}" in
  next) step 1 ;;
  prev) step -1 ;;
  toggle) toggle ;;
  daily) daily ;;
  evening) evening ;;
  reset)
    save_look "" ""
    apply_look "$(current)"
    notify-send -a Theme -t 2000 "$(current)" "Back to its own window style and font."
    ;;
  *) apply "$*" ;;
esac
