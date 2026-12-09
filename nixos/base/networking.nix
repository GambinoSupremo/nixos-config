# Network, firewall, Mullvad VPN and DNS.
{ pkgs, ... }:

{
  networking = {
    networkmanager.enable = true;
    # Sunshine opens its own ports (nixos/features/sunshine.nix).
    firewall.enable = true;
  };

  # --- Mullvad ---
  # After a fresh install: mullvad account login
  services.mullvad-vpn = {
    enable = true;
    gui.enable = true;
  };

  # --- LocalSend ---
  # AirDrop-style sharing with phones on the LAN; opens its port. With Mullvad
  # on, its "Local network sharing" setting must be enabled to be seen.
  programs.localsend = {
    enable = true;
    # 1.18.0 can't find zlib and won't open; drop this once nixpkgs PR 597053
    # is in our nixpkgs.
    package = pkgs.symlinkJoin {
      name = "localsend-zlib";
      paths = [ pkgs.localsend ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/localsend_app \
          --prefix LD_LIBRARY_PATH : ${pkgs.lib.makeLibraryPath [ pkgs.zlib ]}
      '';
    };
  };

  # --- DNS ---
  # DNSSEC stays off, it breaks Mullvad's DNS. Don't set domains here either.
  services.resolved = {
    enable = true;
    settings.Resolve.DNSSEC = "false";
  };
}
