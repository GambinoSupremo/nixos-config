# shellcheck shell=bash
# Move checked wallpapers from the inbox into the wallpapers repo (never recolours).
# Usage: wallpaper-import [--all]   (--all also moves SMALL/TALL images)

inbox=${WALLPAPER_INBOX:-$HOME/Pictures/wallpaper-inbox}
repo=${WALLPAPER_REPO:-$HOME/Projects/wallpapers}
all=0
case "${1:-}" in
  "") ;;
  --all) all=1 ;;
  *) echo "usage: wallpaper-import [--all]" >&2; exit 1 ;;
esac

[ -d "$inbox" ] || { echo "No inbox: $inbox" >&2; exit 1; }
[ -d "$repo/themes" ] || { echo "No wallpapers repo: $repo" >&2; exit 1; }

shopt -s nullglob
moved=0
skipped=0
for dir in "$inbox"/*/; do
  slug=$(basename "$dir")
  while IFS= read -r -d "" f; do
    name=$(basename "$f")
    dims=$(identify -format '%w %h' "${f}[0]" 2>/dev/null || true)
    read -r w h _ <<<"$dims"
    if [[ ! "$w" =~ ^[0-9]+$ || ! "$h" =~ ^[0-9]+$ ]]; then
      echo "SKIP  $slug/$name (not a readable image)"
      skipped=$((skipped + 1)); continue
    fi
    flag=""
    [ "$w" -lt 2560 ] && flag="SMALL"
    [ -z "$flag" ] && [ "$h" -gt "$w" ] && flag="TALL"
    if [ -n "$flag" ] && [ "$all" -eq 0 ]; then
      echo "SKIP  $slug/$name ($flag ${w}x${h}; use --all to take it anyway)"
      skipped=$((skipped + 1)); continue
    fi
    if [ ! -d "$repo/themes/$slug" ]; then
      echo "SKIP  $slug/$name (no theme folder $slug in the repo)"
      skipped=$((skipped + 1)); continue
    fi
    dst="$repo/themes/$slug/$name"
    if [ -e "$dst" ] || [ -L "$dst" ]; then
      echo "SKIP  $slug/$name (a file with that name is already there)"
      skipped=$((skipped + 1)); continue
    fi
    mv -n -- "$f" "$dst"
    echo "MOVED $slug/$name (${w}x${h})"
    moved=$((moved + 1))
  done < <(find "$dir" -maxdepth 1 -type f -print0 | sort -z)
done

echo "Moved $moved, skipped $skipped."
[ "$moved" -eq 0 ] && exit 0
echo
git -C "$repo" status --short
cat <<EOF

Next:
  1. Ask your assistant to save and upload the new wallpapers in $repo.
  2. Then run 'update' (or refresh the wallpapers pin) so ~/Pictures/themes sees them.
EOF
