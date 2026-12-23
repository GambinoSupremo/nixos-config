# notify-send with a line icon in the theme colour, cut from the bar's own icon
# font. Each app gets the icon below; --icon=NAME picks another one from it.
{
  lib,
  coreutils,
  jq,
  libnotify,
  noctalia,
  python3,
  runCommand,
  writeShellApplication,
}:

let
  apps = {
    "Copy text" = "text-scan-2";
    "Crash" = "bug";
    "Convert" = "transform";
    "Desktop" = "layout-dashboard";
    "Download" = "download";
    "Font" = "typography";
    "Home alerts" = "home-exclamation";
    "NAS backup" = "cloud-upload";
    "QR code" = "qrcode";
    "Quick thought" = "bulb";
    "Recorder" = "video";
    "Screenshot" = "screenshot";
    "Tasks" = "checklist";
    "Theme" = "palette";
    "Web apps" = "world-plus";
    "Weekly check-in" = "heartbeat";
    "Workshop" = "tools";
    "WoW Forever" = "sword";
  };
  extra = [
    "alert-triangle"
    "circle-check"
    "message-question"
  ];
  # SVG templates; COLOR is filled in when an alert is sent.
  icons =
    runCommand "alert-icons" { nativeBuildInputs = [ (python3.withPackages (p: [ p.fonttools ])) ]; }
      ''
        mkdir "$out"
        python3 ${./cut-icons.py} ${noctalia}/share/noctalia/assets/fonts "$out" \
          ${lib.escapeShellArgs (lib.unique (builtins.attrValues apps ++ extra))}
      '';
in
writeShellApplication {
  name = "notify-send";
  runtimeInputs = [
    coreutils
    jq
  ];
  text = ''
    app="" icon="" color=accent args=() take=""
    for a in "$@"; do
      case "$take" in
        app) app=$a ;;
        icon) icon=$a ;;
        urgency) [ "$a" = critical ] && color=error ;;
      esac
      [ "$take" = icon ] && { take=""; continue; }
      take=""
      case "$a" in
        -a | --app-name) take=app ;;
        --app-name=*) app=''${a#*=} ;;
        -i | --icon) take=icon; continue ;;
        --icon=*) icon=''${a#*=}; continue ;;
        -u | --urgency) take=urgency ;;
        -u=critical | --urgency=critical) color=error ;;
      esac
      args+=("$a")
    done
    if [ -z "$icon" ]; then
      case "$app" in
        ${lib.concatStringsSep "\n    " (
          lib.mapAttrsToList (app: icon: "${lib.escapeShellArg app}) icon=${icon} ;;") apps
        )}
      esac
    fi
    if [ -n "$icon" ] && [ -f "${icons}/$icon.svg" ]; then
      case "$icon" in alert-triangle | bug) color=error ;; esac
      cache=''${XDG_CACHE_HOME:-$HOME/.cache}
      hex=$(jq -r --arg c "$color" '.[$c] // empty' "$cache/noctalia/desktop-palette.json" 2>/dev/null || true)
      hex=''${hex:-#bbbbbb}
      # Noctalia remembers pictures by name, so the colour is part of it.
      file=$cache/alert-icons/$icon-''${hex#\#}.svg
      if [ ! -s "$file" ]; then
        mkdir -p "''${file%/*}"
        svg=$(<"${icons}/$icon.svg")
        printf '%s\n' "''${svg//COLOR/$hex}" >"$file"
      fi
      icon=$file
    fi
    exec ${lib.getExe' libnotify "notify-send"} ''${icon:+"--icon=$icon"} "''${args[@]}"
  '';
}
