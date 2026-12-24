# Game streaming to the Steam Machine (Sunshine + Moonlight, or Steam Remote Play).
# Each stream gets its own invisible screen sized for the TV; my monitors stay on.
{
  config,
  lib,
  pkgs,
  host,
  ...
}:

let
  render = import ../../lib/render.nix;
  alienware = config.gav.monitors.main.desc;
  alienwareModel = config.gav.monitors.main.model;
  # Steam Controller puck: unplugged during a stream, or a controller paired
  # to it takes player 1 from the Moonlight one.
  puck = state: ''
    for d in /sys/bus/usb/devices/*; do
      [ "$(cat "$d/idVendor" 2>/dev/null):$(cat "$d/idProduct" 2>/dev/null)" = 28de:1304 ] && echo ${state} > "$d/authorized"
    done
  '';
  setsid = lib.getExe' pkgs.util-linux "setsid";
  watchPid = "$XDG_RUNTIME_DIR/sunshine-game-watch.pid";

  # --- Hyprland ---
  # Moves workspace 2 (Steam + games) onto the stream screen. Fullscreen windows
  # can block the move, so it drops fullscreen, retries, then restores it.
  lendWs2 = pkgs.writeShellScript "sunshine-lend-ws2" (
    render ./sunshine/hyprland/lend-ws2.sh { inherit (pkgs) jq; }
  );
  # Runs during a stream: pulls games that open on the wrong workspace back
  # to 2, and focuses and fullscreens each new one.
  gameWatch = pkgs.writeShellScript "sunshine-game-watch" (
    render ./sunshine/hyprland/game-watch.sh {
      inherit lendWs2;
      inherit (pkgs) socat jq;
    }
  );
  # Starts WoW on the stream. Waits for Battle.net to sign in first, otherwise
  # WoW asks for the password; if sign-in fails, WoW isn't started.
  wowLaunch = pkgs.writeShellScript "sunshine-wow-launch" (
    render ./sunshine/wow-launch.sh {
      inherit (pkgs)
        procps
        jq
        coreutils
        systemd
        alerts
        lutris
        ;
    }
  );
  # Closes whatever game Steam is running, then goes back to Big Picture.
  closeGame = pkgs.writeShellScript "sunshine-close-game" (
    render ./sunshine/close-game.sh { inherit (pkgs) procps gawk; }
  );
  # Sets the stream screen up when a stream starts and puts everything back after.
  hyprStream = pkgs.writeShellScript "sunshine-hypr-stream" (
    render ./sunshine/hyprland/stream.sh {
      inherit
        lendWs2
        watchPid
        gameWatch
        alienware
        alienwareModel
        ;
      inherit (pkgs) jq xrandr;
    }
  );

  # --- Umbriel ---
  # Virtual output via IPC; stream.toml (included after games.toml) points Steam/game
  # rules at SUNSHINE for new windows, existing ones are moved by id.
  umbriel = "${config.programs.umbriel.package}/bin/umbriel";
  streamToml = builtins.readFile ./sunshine/umbriel/stream.toml;
  # Pull stray games onto SUNSHINE, then focus + fullscreen each one once (running ones
  # included) so Big Picture doesn't keep the controller, like gameWatch.
  umbrielGameWatch = pkgs.writeShellScript "sunshine-umbriel-game-watch" (
    render ./sunshine/umbriel/game-watch.sh {
      inherit umbriel;
      inherit (pkgs) jq;
    }
  );
  umbrielStream = pkgs.writeShellScript "sunshine-umbriel-stream" (
    render ./sunshine/umbriel/stream.sh {
      inherit
        umbriel
        watchPid
        umbrielGameWatch
        alienwareModel
        ;
      inherit (pkgs) jq;
      streamRules = lib.escapeShellArg streamToml;
      wlr_randr = pkgs.wlr-randr;
    }
  );

  # --- Start and stop ---
  # What Sunshine runs when a stream starts and ends; picks the right desktop.
  streamDisplay = pkgs.writeShellScript "sunshine-stream-display" ''
    [ "$1" = start ] && { ${puck "0"} }
    # Any other desktop: Sunshine falls back to streaming monitor 0.
    ok=true
    case "$XDG_CURRENT_DESKTOP" in
    Hyprland) ${hyprStream} "$1" || ok=false ;;
    ${lib.optionalString config.gav.sessions.umbriel ''umbriel) ${umbrielStream} "$1" || ok=false ;;''}
    esac
    # No stream screen: undo it all and refuse, or the real monitor would be streamed.
    if [ "$1" = start ] && [ "$ok" = false ]; then
      "$0" stop
      ${lib.getExe pkgs.alerts} -a Sunshine "Stream didn't start" "The stream screen couldn't be made."
      exit 1
    fi
    [ "$1" = stop ] && { ${puck "1"} }
    exit 0
  '';
  # Remote Play has no start/stop hook, so this watches Steam's log and does
  # the same setup at the Steam Machine's 1440p 120 Hz.
  remotePlayWatch = pkgs.writeShellScript "remoteplay-watch" (
    render ./sunshine/remoteplay-watch.sh {
      inherit streamDisplay;
      inherit (pkgs) coreutils jq;
      wlr_randr = pkgs.wlr-randr;
    }
  );
in
lib.mkIf config.gav.features.streaming.enable {
  # --- Controller puck ---
  # Lets the stream script switch the puck off and on without sudo.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="28de", ATTR{idProduct}=="1304", RUN+="${pkgs.coreutils}/bin/chgrp users /sys%p/authorized", RUN+="${pkgs.coreutils}/bin/chmod g+w /sys%p/authorized"
  '';

  # --- Remote Play watcher ---
  systemd.user.services.remoteplay-watch = {
    description = "Virtual display for Steam Remote Play sessions";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    # The stream scripts need hyprctl and setsid.
    path = [
      config.programs.hyprland.package
      pkgs.util-linux
    ];
    serviceConfig = {
      ExecStart = remotePlayWatch;
      Restart = "on-failure";
    };
  };

  # --- Sunshine ---
  services.sunshine = {
    enable = true;
    openFirewall = true;
    settings = {
      sunshine_name = host.hostName;
      # Without this the screen-share picker pops up on every login.
      capture = "wlr";
      # The tray's Quit kills the service and it comes back without these settings.
      system_tray = "disabled";
      # The stream screen; falls back to the first monitor if it's missing.
      output_name = "SUNSHINE";
      global_prep_cmd = builtins.toJSON [
        {
          do = "${streamDisplay} start";
          undo = "${streamDisplay} stop";
        }
      ];
    };
    applications.apps = [
      {
        name = "WoW Forever";
        detached = [ "${setsid} ${wowLaunch}" ];
      }
      {
        name = "Steam Big Picture";
        image-path = "steam.png";
        detached = [ "${setsid} steam steam://open/bigpicture" ];
        prep-cmd = [
          {
            do = "";
            undo = "${setsid} steam steam://close/bigpicture";
          }
        ];
      }
      {
        name = "Close game";
        image-path = "steam.png";
        detached = [ "${setsid} ${closeGame}" ];
        prep-cmd = [
          {
            do = "";
            undo = "${setsid} steam steam://close/bigpicture";
          }
        ];
      }
      {
        name = "Desktop";
        image-path = "desktop.png";
      }
    ];
  };
}
