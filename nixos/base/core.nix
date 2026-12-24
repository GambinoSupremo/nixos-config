# Basics for every host: time zone, Nix settings, cleanup of old builds.
# Boot loader and kernel are per host (nixos/hosts/).
{ config, pkgs, ... }:

{
  # --- Locale and time ---
  time.timeZone = "America/Los_Angeles";
  i18n.defaultLocale = "en_US.UTF-8";

  # --- Nix ---
  # nh shows the progress tree and package diff when switching.
  programs.nh = {
    enable = true;
    flake = "${config.users.users.gav.home}/nixos-config";
  };

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      auto-optimise-store = true;
      warn-dirty = false;
      # Stops "download buffer is full" stalls on big updates.
      download-buffer-size = 1024 * 1024 * 1024;
      # Under 5 GiB free, clean up during builds until 15 GiB is free.
      min-free = 5 * 1024 * 1024 * 1024;
      max-free = 15 * 1024 * 1024 * 1024;
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
      persistent = true; # catch up after the PC was off
    };
  };

  # Obsidian, Steam, Spotify and friends.
  nixpkgs.config.allowUnfree = true;
  # notify-send with theme-coloured icons, used by all my scripts.
  nixpkgs.overlays = [ (final: _: { alerts = final.callPackage ../../home/desktop/alerts { }; }) ];

  # --- Prebuilt programs ---
  # nix-ld lets downloaded binaries find the libraries they expect.
  # The usual ones are built in; icu is the extra.
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = [ pkgs.icu ];

  # --- System version ---
  # Never change this after install.
  system.stateVersion = "26.05";
}
