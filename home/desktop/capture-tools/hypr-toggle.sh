# shellcheck shell=bash
# Toggle window gaps or transparency/blur live (Hyprland or Umbriel).
# `hypr-toggle state gaps|opacity` exits 0 when that one is on.

umb() { [ -n "${UMBRIEL_SOCKET:-}" ] && [ -S "${UMBRIEL_SOCKET}" ]; }

gaps_on() {
  local cur
  if umb; then
    cur=$(umbriel config get layout.gap) || return 1
  else
    cur=$(hyprctl getoption general:gaps_in -j | jq -r '.css // "5"' | awk '{print $1}') || return 1
  fi
  [ -n "$cur" ] && [ "$cur" != "0" ]
}

blur_on() {
  local cur
  if umb; then
    cur=$(umbriel config get appearance.blur.enabled) || return 1
    [ -n "$cur" ] && [ "$cur" != "false" ]
  else
    cur=$(hyprctl getoption decoration:blur:enabled -j | jq -r '.int // 1') || return 1
    [ -n "$cur" ] && [ "$cur" != "0" ]
  fi
}

case "${1:-}" in
  state)
    case "${2:-}" in
      gaps) gaps_on ;;
      opacity) blur_on ;;
      *) exit 2 ;;
    esac
    ;;
  gaps)
    if gaps_on; then
      if umb; then
        for k in layout.gap layout.struts.left layout.struts.right; do umbriel config set "$k" 0 >/dev/null; done
      else
        hyprctl eval 'hl.config({ general = { gaps_in = 0, gaps_out = 0 } })' >/dev/null
      fi
      notify-send -a Desktop -t 2000 "Window gaps" "Off"
    else
      if umb; then
        for k in layout.gap layout.struts.left layout.struts.right; do umbriel config unset "$k" >/dev/null; done
      else
        hyprctl eval 'hl.config({ general = { gaps_in = 5, gaps_out = 10 } })' >/dev/null
      fi
      notify-send -a Desktop -t 2000 "Window gaps" "Normal"
    fi
    ;;
  opacity)
    # Umbriel can only switch blur live; its inactive opacity is a window rule.
    title="Window transparency"
    off="Solid"
    if umb; then
      title="Window blur"
      off="Off"
    fi
    if blur_on; then
      if umb; then
        umbriel config set appearance.blur.enabled false >/dev/null
      else
        hyprctl eval 'hl.config({ decoration = { inactive_opacity = 1.0, blur = { enabled = false } } })' >/dev/null
      fi
      notify-send -a Desktop -t 2000 "$title" "$off"
    else
      if umb; then
        umbriel config unset appearance.blur.enabled >/dev/null
      else
        hyprctl eval 'hl.config({ decoration = { inactive_opacity = 0.98, blur = { enabled = true } } })' >/dev/null
      fi
      notify-send -a Desktop -t 2000 "$title" "On"
    fi
    ;;
  *)
    echo "usage: hypr-toggle gaps|opacity|state <gaps|opacity>" >&2
    exit 1
    ;;
esac
