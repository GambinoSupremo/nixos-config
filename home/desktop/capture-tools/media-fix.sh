# shellcheck shell=bash
# Trim a recording in LosslessCut or normalize its audio volume.

file=$(pick "Recording to fix" "$HOME/Videos/Recordings") || exit 0
[ -n "$file" ] || exit 0
what=$(printf 'Trim\nEven out volume\n' | noctalia dmenu -p "${file##*/}") || exit 0
case "$what" in
  Trim) exec losslesscut "$file" ;;
  "Even out volume")
    out=$(free_name "${file%.*}-clean" mp4)
    notify-send -a Recorder "Evening out volume" "${file##*/}"
    ffmpeg -n -loglevel error -i "$file" -c:v copy -af loudnorm=I=-16:TP=-1.5:LRA=11 "$out"
    notify-send -a Recorder "Saved" "${out##*/}"
    ;;
esac
