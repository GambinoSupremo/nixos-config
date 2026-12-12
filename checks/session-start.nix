{ pkgs }:
let
  script =
    session: isVM:
    pkgs.writeText session (
      import ../home/desktop/session-start.nix {
        inherit (pkgs) lib;
        host = { inherit isVM; };
        osConfig = {
          gav.features = {
            streaming.enable = !isVM;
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
  bash ${script "hyprland" false} > hypr
  bash ${script "mango" false} > mango
  bash ${script "umbriel" false} > umbriel
  bash ${script "hyprland" true} > vm
  for log in hypr mango umbriel vm; do
    grep -q 'import-environment' "$log"
    grep -q 'restart noctalia' "$log"
    if grep -q reset-failed "$log"; then exit 1; fi
  done
  grep -q 'stop vesktop-ptt' hypr
  grep -q 'restart vesktop-ptt' mango
  grep -q 'restart vesktop-ptt' umbriel
  grep -q 'restart remoteplay-watch' umbriel
  if grep -Eq 'sunshine|game-dnd|vesktop-ptt' vm; then exit 1; fi
  touch "$out"
''
