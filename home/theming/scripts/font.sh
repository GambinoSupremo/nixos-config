# shellcheck shell=bash
# Switch the coding font everywhere and run the onFontChange hooks.
# Inputs from runtimeEnv: FONTS_LIST (name|family lines), FONT_PREVIEWS, FONT_HOOKS_FILE.

cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
state="${XDG_STATE_HOME:-$HOME/.local/state}/font-current"

current() { cat "$state" 2>/dev/null || echo "JetBrains Mono"; }
# Only fonts that are actually installed.
names() {
  local name family
  while IFS='|' read -r name family; do
    fc-list -q "$family" && echo "$name"
  done <<<"$FONTS_LIST"
}

# Menu rows: name, subtitle, preview image.
rows() {
  local cur name
  cur=$(current)
  names | while read -r name; do
    printf '%s\t%s\t%s\n' "$name" "$([ "$name" = "$cur" ] && echo Current)" "$FONT_PREVIEWS/$name.png"
  done
}

apply() {
  local family
  family=$(grep -m1 "^$1|" <<<"$FONTS_LIST" | cut -d'|' -f2 || true)
  [ -n "$family" ] || { echo "unknown font: $1" >&2; exit 1; }

  export FONT_FAMILY="$family" FONT_NAME="$1" CFG_DIR="$cfg"
  # shellcheck source=/dev/null
  source "$FONT_HOOKS_FILE"

  mkdir -p "${state%/*}"
  echo "$1" >"$state"
  # The current theme keeps a font you pick yourself.
  [ -z "${FROM_THEME:-}" ] || return 0
  theme remember font "$1"
  notify-send -a Font -t 2000 -i "$FONT_PREVIEWS/$1.png" "Font" "$1"
}

case "${1:-}" in
  list) names ;;
  rows) rows ;;
  current) current ;;
  "") exec sysmenu style.font ;;
  *) apply "$*" ;;
esac
