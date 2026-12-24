# shellcheck shell=bash
# shellcheck disable=SC2154
profile="$HOME/.local/state/window-style.toml"
case "${1:-preview}" in
  preview) exec xdg-open "$STYLE_GUIDE" ;;
  keys) exec xdg-open "file://$STYLE_GUIDE#iris" ;;
  current)
    if grep -qsx '# Sharp' "$profile"; then echo sharp; else echo soft; fi
    exit ;;
  soft|sharp) ;;
  *) echo "Choose soft, sharp, current, keys or preview." >&2; exit 1 ;;
esac

mkdir -p "$(dirname "$profile")"
if [[ -e "$profile" ]] && ! head -1 "$profile" | grep -qxE '# (Soft|Sharp)'; then
  echo "Unrecognised profile: $profile" >&2
  exit 1
fi
tmp=$(mktemp "$profile.XXXXXX")
if [[ $1 == sharp ]]; then
  cat "$SHARP_PROFILE" > "$tmp"
  spacing=12 weight=500 corners=0.0 glass=solid shadow=false
else
  echo '# Soft' > "$tmp"
  spacing=16 weight=400 corners=0.5 glass=glass shadow=true
fi
mv -T "$tmp" "$profile"
if [[ -n ${UMBRIEL_SOCKET:-} ]]; then
  umbriel msg config-reload
elif [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
  hyprctl reload
fi
noctalia msg config-set bar.default.widget_spacing "$spacing" >/dev/null
noctalia msg config-set bar.default.font_weight "$weight" >/dev/null
noctalia msg config-set shell.corner_radius_scale "$corners" >/dev/null
noctalia msg config-set shell.panel.transparency_mode "'$glass'" >/dev/null
noctalia msg config-set shell.panel.shadow "$shadow" >/dev/null
# The current theme keeps a style you pick yourself.
[[ -z ${FROM_THEME:-} ]] || exit 0
theme remember style "$1"
notify-send -a Theme "Window style" "${1^}"
