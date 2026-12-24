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

current() { cat "$state" 2>/dev/null || echo Wallpaper; }
row_of() { awk -F'|' -v n="$1" '$1 == n && !seen { print; seen = 1 }' <<<"$themes"; }
field() { row_of "$1" | cut -d'|' -f"$2"; }
names() { awk -F'|' -v m="$1" '$2 == m { print $1 }' <<<"$themes"; }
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
  if find -L "$dir" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) -print -quit 2>/dev/null | grep -q .; then
    noctalia msg config-set wallpaper.directory "'$dir'" >/dev/null
    noctalia msg wallpaper-random >/dev/null
  else
    notify-send -a Theme "$name" "No wallpapers in $dir yet; kept the current ones."
  fi
  echo "$name" >"$state"
  echo "$name" >"$sdir/theme-last-$mode"
  apply_look "$name"
  [ -n "${THEME_NOTIFY:-}" ] && notify-send -a Theme -t 2000 "Theme" "$name"
  export THEME_NAME="$name" THEME_MODE="$mode" THEME_SOURCE="$source" THEME_PALETTE="$palette" THEME_DIR="$dir"
  # shellcheck source=/dev/null
  source "$THEME_HOOKS_FILE"
}

# Next or previous theme in the current mode (bar scroll, Super+Ctrl+T).
step() {
  local list cur i n
  cur=$(current)
  mapfile -t list < <(names "$(mode_of "$cur")")
  n=${#list[@]}
  for i in "${!list[@]}"; do [ "${list[$i]}" = "$cur" ] && break; done
  THEME_NOTIFY=1 apply "${list[$(((i + $1 + n) % n))]}"
}

# Light <-> dark: back to the last theme used in the other mode.
toggle() {
  local m t
  m=$(other "$(mode_of "$(current)")")
  t=$(cat "$sdir/theme-last-$m" 2>/dev/null || names "$m" | head -1)
  THEME_NOTIFY=1 apply "$t"
}

# Menu rows: name, subtitle, thumbnail. Optional mode filter (dark|light).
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
  } |
    while IFS='|' read -r name mode _ _ dir _; do
      look=$(look_of "$name")
      sub="${look/|/ · }"
      sub=${sub^}
      [ -n "$filter" ] || sub="${mode^} · $sub"
      [ "$name" = "$cur" ] && sub="$sub · current"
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
  # Called by `font` and `window-style`: theme remember font|style VALUE
  remember)
    remember "${2:-}" "${3:-}"
    exit
    ;;
  "") exec sysmenu style.theme ;;
esac

# One switch at a time, so fast scrolling doesn't pile up.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/theme.lock"
flock -n 9 || exit 0

case "${1:-}" in
  next) step 1 ;;
  prev) step -1 ;;
  toggle) toggle ;;
  reset)
    save_look "" ""
    apply_look "$(current)"
    notify-send -a Theme -t 2000 "$(current)" "Back to its own window style and font."
    ;;
  *) apply "$*" ;;
esac
