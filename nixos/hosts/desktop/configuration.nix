# My desktop PC (gavos): feature switches, Bluetooth, disks, kernel, boot menu and suspend.
{
  config,
  eacPackages,
  lib,
  pkgs,
  inputs,
  ...
}:

{
  # Keep this order; changing it rebuilds the system for no reason.
  imports = [
    ./hardware-configuration.nix
    ../../features/amd.nix
    ../../base
    ../../features/gaming.nix
    ../../features/sunshine.nix
    ../../features/tuning.nix
    ../../features/espanso.nix
    "${inputs.eac-flake}/modules"
  ];

  # --- Control panel ---
  # Hardware names and major desktop features switched on for this PC.
  gav = {
    monitors = import ./displays.nix;

    sessions.umbriel = true;

    features = {
      amd.enable = true;
      gaming.enable = true;
      streaming.enable = true; # Sunshine + Steam Remote Play
      tuning.enable = true; # zram, process priorities, low-priority builds
      espanso.enable = true; # :emoji: text expansion
      dictation.enable = true; # speech to text on Super+D
      officeLights.enable = true; # Hue lights follow the day and the theme
      sync.enable = true; # NAS backup, pCloud, homelab alerts, game and Kobo logs
      battlenetAutostart.enable = false; # flip to true to sign Battle.net in at login
    };
  };

  # --- Bluetooth ---
  hardware.bluetooth.enable = true;
  services.blueman.enable = true;
  # USB power saving on the Bluetooth chip makes keyboards drop and reconnect.
  boot.extraModprobeConfig = "options btusb enable_autosuspend=0";

  # --- Disk ---
  # Monthly check of the disk for silent corruption.
  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" ];
  };
  # Pop up a warning when a drive starts reporting problems.
  services.smartd = {
    enable = true;
    defaults.monitored = "-a -n standby,q"; # don't wake a sleeping hard drive
    # Needs the terminal ("wall") messages left on, or nothing is sent at all.
    notifications.systembus-notify.enable = true;
  };

  # --- NAS shares ---
  # Connect on first open, drop after 10 idle minutes, never hold up boot.
  # Login file comes from home/sync/nas-mount.nix.
  fileSystems =
    let
      share = name: {
        device = "//10.0.0.117/${name}";
        fsType = "cifs";
        options = [
          "credentials=${config.users.users.gav.home}/.config/nas/credentials"
          "uid=gav"
          "gid=users"
          "file_mode=0644"
          "dir_mode=0755"
          "noauto"
          "nofail"
          "_netdev"
          "x-systemd.automount"
          "x-systemd.idle-timeout=10min"
          "x-systemd.mount-timeout=15s"
        ];
      };
    in
    {
      "/mnt/nas/plexmedia" = share "PlexMedia";
      "/mnt/nas/personal" = share "Personal";
    };

  # --- Kernel ---
  # Newest plain kernel. Not zen: 7.3.4 crashed at boot.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Fortnite uses a separate signed kernel. Keep the usual tuning on normal boots.
  boot.eac = {
    enable = true;
    kernel = "znver4";
    config = {
      services.scx-loader.enable = lib.mkForce false;
      services.lact.enable = lib.mkForce false;
    };
  };

  # Let the Fortnite launcher run eac-reboot via pkexec without a polkit agent.
  security.polkit.extraConfig =
    let
      eacReboot = lib.findFirst (
        p: (p.name or "") == "eac-reboot"
      ) (throw "eac-reboot not found") config.environment.systemPackages;
    in
    ''
      polkit.addRule(function(action, subject) {
        if (action.id == "org.freedesktop.policykit.exec" &&
            action.lookup("program") == "${lib.getExe eacReboot}" &&
            action.lookup("user") == "root" &&
            subject.local && subject.active &&
            subject.isInGroup("wheel")) {
          return polkit.Result.YES;
        }
      });
    '';

  # Keep the downloads through weekly cleanup. Epic replaces its file in place.
  system.extraDependencies = with eacPackages; [
    easyanticheat-eos.src
    linux-cachyos-eac-znver4-bin.src
    cachyos-eac-signing-key.src
  ];
  environment.systemPackages = [ pkgs.sbctl ];

  # --- Suspend ---
  # The mouse receivers and Steam puck woke the PC seconds after suspend.
  # Only the power button wakes it now.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="1532", ATTR{idProduct}=="00b4", ATTR{power/wakeup}="disabled"
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="3057", ATTR{idProduct}=="2002", ATTR{power/wakeup}="disabled"
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="28de", ATTR{idProduct}=="1304", ATTR{power/wakeup}="disabled"
  '';

  # --- Boot menu (Limine) ---
  # Shows a random theme wallpaper each boot. The old systemd-boot entries still
  # on the boot partition point at deleted builds, so they are no fallback.
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.limine = {
    enable = true;
    # Leave room for the EAC kernel and initrd on the 1 GiB boot partition.
    maxGenerations = 4;
    enableEditor = false;
    secureBoot = {
      enable = true;
      autoEnrollKeys.extraArgs = [ "--microsoft" ];
    };
    style = {
      wallpapers = pkgs.callPackage ./limine-wallpaper.nix { inherit inputs; };
      wallpaperStyle = "stretched";
      interface = {
        branding = "gavos";
        brandingColor = "ffffff";
        helpColor = "c0c4d6";
        helpColorBright = "ffffff";
      };
      # Neutral colors, since the wallpaper changes every boot.
      graphicalTerminal = {
        font.scale = "2x2";
        background = "60101014";
        foreground = "e6e6ea";
        brightForeground = "ffffff";
        palette = "101014;e06c75;98c379;e5c07b;8fa3c8;b39ddb;88c0d0;e6e6ea";
        brightPalette = "5c6370;ef8a92;b5e09a;f0d494;aec3e8;cdb8f0;a8d8e6;ffffff";
        margin = 96;
        marginGradient = 0;
      };
    };
  };

  # --- Boot splash (Plymouth) ---
  # The "gavos" logo from plymouth-gavos.nix. Esc during boot shows the text log.
  boot.plymouth = {
    enable = true;
    theme = "gavos";
    themePackages = [ (pkgs.callPackage ./plymouth-gavos.nix { }) ];
  };

  # Hides the boot text the splash would otherwise cover.
  boot.consoleLogLevel = 3;
  boot.kernelParams = [
    "quiet"
    "udev.log_priority=3"
  ];

  # No btrfs-assistant: it pulls snapper back in.
}
