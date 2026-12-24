[
  {
    id = "capture";
    title = "Capture";
    glyph = "camera";
    sub = "Screenshots, recording, text, QR codes";
  }
  {
    id = "capture.stop";
    title = "Stop recording";
    glyph = "player-stop";
    when = "recording";
    run = ''
      recording || exit 0
      { read -r pid; read -r file; } <"$rec_state"
      kill -INT "$pid"
      # Long recordings take a moment to finish writing.
      for _ in {1..100}; do recording || break; sleep 0.2; done
      if recording || [ ! -s "$file" ]; then
        notify-send -a Recorder -u critical "Recording may not have saved" "''${file##*/}"
        exit 1
      fi
      rm -f "$rec_state"
      case "$(notify-send -a Recorder --action=open=Open --action=folder="Show folder" "Recording saved" "''${file##*/}")" in
        open) xdg-open "$file" ;;
        folder) xdg-open "''${file%/*}" ;;
      esac
    '';
  }
  {
    id = "capture.region";
    title = "Region";
    glyph = "screenshot";
    run = "settle; n screenshot-region";
  }
  {
    id = "capture.window";
    title = "Window";
    glyph = "app-window";
    run = "settle; n screenshot-window";
  }
  {
    id = "capture.screen";
    title = "Screen";
    glyph = "device-desktop";
    run = "settle; n screenshot-fullscreen";
  }
  {
    id = "capture.draw";
    title = "Draw on screen";
    glyph = "pencil";
    run = "settle; n annotate";
  }
  {
    id = "capture.clip";
    title = "Region to clipboard";
    glyph = "clipboard";
    run = ''
      settle
      area=$(slurp) || exit 0
      grim -g "$area" - | wl-copy
      # Edit opens the copy in Satty (annotate, then copy or save from there).
      [ "$(notify-send -a Screenshot --action=edit=Edit "Copied to clipboard" "Region screenshot")" = edit ] \
        && wl-paste | satty --filename -
    '';
  }
  {
    id = "capture.qr";
    title = "Scan QR code";
    glyph = "qrcode";
    run = ''
      settle
      area=$(slurp) || exit 0
      if code=$(grim -g "$area" - | zbarimg -q --raw -); then
        printf '%s' "$code" | wl-copy
        notify-send -a "QR code" "Copied" "$code"
      else
        notify-send -a "QR code" "No QR code found"
      fi
    '';
  }
  {
    id = "capture.rec-region";
    title = "Record region";
    glyph = "player-record";
    run = "settle; area=$(slurp -f '%wx%h+%x+%y') || exit 0; record -w region -region \"$area\"";
  }
  {
    id = "capture.rec-screen";
    title = "Record screen";
    glyph = "screen-share";
    run = "settle; output=$(slurp -o -f '%o') || exit 0; record -w \"$output\"";
  }
  {
    id = "capture.audio";
    title = "Recording audio";
    glyph = "microphone";
    sub = "Desktop, mic, both or none";
    list = "recaudio";
  }
  {
    id = "capture.webcam";
    title = "Webcam bubble";
    glyph = "camera-selfie";
    run = "webcam &";
  }
  {
    id = "capture.fix";
    title = "Fix a recording";
    glyph = "cut";
    sub = "Trim or even out volume";
    run = "media-fix";
  }
  {
    id = "capture.convert";
    title = "Shrink or convert";
    glyph = "file-export";
    sub = "Videos, GIFs, images";
    run = "convert-file";
  }
  {
    id = "capture.download";
    title = "Download from link";
    glyph = "download";
    sub = "Video or MP3 via yt-dlp";
    run = "dl-media &";
  }
  {
    id = "capture.ocr";
    title = "Copy text from screen";
    glyph = "text-scan-2";
    run = "settle; ocr";
  }
  {
    id = "capture.color";
    title = "Color picker";
    glyph = "color-picker";
    run = "settle; hyprpicker -a";
  }
]
