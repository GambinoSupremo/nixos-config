{ pkgs }:
let
  script =
    session: enable:
    pkgs.writeText session (
      import ../home/desktop/session-start.nix {
        inherit (pkgs) lib;
        osConfig = {
          gav.features = {
            gaming = { inherit enable; };
            streaming = { inherit enable; };
            dictation = { inherit enable; };
            officeLights = { inherit enable; };
            battlenetAutostart.enable = false;
          };
          programs.umbriel.package = pkgs.writeShellScriptBin "umbriel" ''echo "umbriel $*"'';
        };
      } session
    );
in
pkgs.runCommand "check-session-start" { } ''
  export HOME="$TMPDIR"
  systemctl() { echo "$*"; }
  dbus-update-activation-environment() { echo "dbus $*"; }
  export -f systemctl dbus-update-activation-environment
  bash ${script "hyprland" true} > hypr
  bash ${script "umbriel" true} > umbriel
  bash ${script "hyprland" false} > vm
  for log in hypr umbriel vm; do
    grep -q 'import-environment' "$log"
    grep -q 'restart noctalia' "$log"
    if grep -q reset-failed "$log"; then exit 1; fi
  done
  grep -q 'stop vesktop-ptt' hypr
  grep -q 'restart vesktop-ptt' umbriel
  grep -q 'restart remoteplay-watch' umbriel
  grep -q 'restart dictation-glow' umbriel
  grep -q 'restart office-lights' umbriel
  if grep -Eq 'sunshine|game-dnd|vesktop-ptt|dictation|office-lights' vm; then exit 1; fi
  touch "$out"
''
