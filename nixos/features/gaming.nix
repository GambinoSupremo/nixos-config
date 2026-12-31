# Gaming: Steam, gamescope, GameMode, kernel settings for games, and the
# novpn and hdr-game launch options.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  render = import ../../lib/render.nix;
  gameFullscreen = pkgs.writeShellScript "game-fullscreen" (
    render ./gaming/game-fullscreen.sh { inherit (pkgs) jq socat; }
  );
in
lib.mkIf config.gav.features.gaming.enable {
  # --- Fullscreen new game windows ---
  systemd.user.services.game-fullscreen = {
    description = "Fullscreen new game windows on Hyprland";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    unitConfig.ConditionEnvironment = "HYPRLAND_INSTANCE_SIGNATURE";
    path = [ config.programs.hyprland.package ];
    serviceConfig = {
      ExecStart = gameFullscreen;
      Restart = "on-failure";
    };
  };

  # --- Steam ---
  programs.steam = {
    enable = true;
    # Millennium theming, from nixpkgs (prebuilt; no flake input to break `update`).
    # Env stops Steam's windows coming up huge after a Sunshine stream.
    package = pkgs.steamWithMillennium.override { extraEnv.STEAM_FORCE_DESKTOPUI_SCALING = "1"; };
    remotePlay.openFirewall = config.gav.features.streaming.enable;
    dedicatedServer.openFirewall = true;
    extraCompatPackages = with pkgs; [ proton-ge-bin ];
    extest.enable = true; # makes controller-as-mouse work on Wayland
    protontricks.enable = true;
  };

  # --- Gamescope ---
  programs.gamescope = {
    enable = true;
    capSysNice = true; # keeps it smooth when the CPU is busy
  };

  # --- Screen recording ---
  # Used by the menu's Capture entry.
  programs.gpu-screen-recorder.enable = true;

  # --- GameMode ---
  programs.gamemode = {
    enable = true;
    settings.general = {
      desiredgov = "performance";
      softrealtime = "auto";
      reaper_freq = 5; # seconds between checks
      inhibit_screensaver = 1;
    };
  };

  # --- Proton settings ---
  environment.sessionVariables = {
    PROTON_FORCE_LARGE_ADDRESS_AWARE = "1"; # stops 32-bit games running out of memory
    PROTON_USE_NTSYNC = "1"; # needs the ntsync module below
  };

  # --- Kernel settings ---
  # ntsync: faster Windows-game sync for Proton.
  boot.kernelModules = [ "ntsync" ];
  services.udev.extraRules = ''
    KERNEL=="ntsync", MODE="0644"
  '';

  services.scx-loader = {
    enable = true;
    config.default_sched = "scx_bpfland"; # not scx_lavd: it freezes the PC on kernel 7.2+
  };

  boot.kernel.sysctl."vm.max_map_count" = 2147483642;

  # Left on, this makes several Proton games stutter badly.
  boot.kernel.sysctl."kernel.split_lock_mitigate" = 0;

  # Keep ASLR mappings above 0x700000000000 so Proton's seccomp filter won't kill wine64-preloader.
  boot.kernel.sysctl."vm.mmap_rnd_bits" = 28;

  # --- Programs ---
  environment.systemPackages = with pkgs; [
    # `novpn %command%`: runs a game outside the VPN. mullvad-exclude
    # doesn't work inside Steam, so this asks the Mullvad service instead.
    (writeShellScriptBin "novpn" ''
      mullvad split-tunnel add $$ >/dev/null 2>&1 || true
      exec "$@"
    '')
    # Use Gamescope directly because Steam cannot inherit the wrapper's capabilities.
    (writeShellScriptBin "ultrawide" ''
      exec ${config.programs.gamescope.package}/bin/gamescope -f -w 2560 -h 1440 -W 3440 -H 1440 -S stretch -- "$@"
    '')
    # `hdr-game %command%`: HDR when playing at the desk. Streamed launches
    # are left alone, Remote Play can't capture HDR game windows.
    (writeShellScriptBin "hdr-game" ''
      if [ "''${SteamStreaming:-0}" != 1 ]; then
        export PROTON_ENABLE_WAYLAND=1 PROTON_ENABLE_HDR=1 SDL_VIDEODRIVER=wayland
      fi
      exec "$@"
    '')
    epic-games-launcher
    lutris
    wowup-cf # WoW addon manager
    mangohud
    (callPackage ../packages/deadlock-mod-manager.nix { })
  ];
}
