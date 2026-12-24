# shellcheck shell=bash
# Shared by convert-file and media-fix (capture-tools.nix puts it in front of them).

# pick <prompt> <folders...>: choose one of the 40 newest files.
pick() {
  local prompt=$1
  shift
  local choice
  choice=$(find "$@" -maxdepth 1 -type f -printf '%T@\t%p\n' 2>/dev/null \
    | sort -rn | head -40 | cut -f2- | sed "s|^$HOME/||" \
    | noctalia dmenu -p "$prompt") || exit 0
  [ -n "$choice" ] && echo "$HOME/$choice"
}

# free_name <path without extension> <extension>: adds -2, -3... so nothing is overwritten.
free_name() {
  local out=$1.$2 n=2
  while [ -e "$out" ]; do
    out=$1-$n.$2
    n=$((n + 1))
  done
  echo "$out"
}
