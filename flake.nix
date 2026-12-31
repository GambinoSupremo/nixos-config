# The entry point: where everything is downloaded from (inputs) and the two
# systems built from it (outputs): desktop and the vm test build.
{
  description = "gav's nixos configuration";

  # --- Where things come from ---
  inputs = {
    # The main package collection, rolling release.
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # Separate boot entry for games that need Easy Anti-Cheat.
    eac-flake = {
      url = "https://github.com/albertbogusz/eac-flake/archive/8fa602fcc0a808f4a5b0e9907bf950aa8d2e28bf1914af00eaee5fe96d3c49b1.tar.gz";
      flake = false;
    };

    # Manages my home folder settings (home/).
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Zen browser isn't in nixpkgs.
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # My desktop config files (home/desktop/dotfiles.nix puts them in place).
    dotfiles = {
      url = "github:GambinoSupremo/dotfiles";
      flake = false;
    };

    # Private repo. Shallow so it skips old history.
    wallpapers = {
      url = "git+ssh://git@github.com/GambinoSupremo/wallpapers?shallow=1";
      flake = false;
    };

    # Noctalia's file manager, not in nixpkgs. The cachix branch is always
    # prebuilt; no nixpkgs.follows so the cache matches (desktop.nix).
    luciole.url = "github:noctalia-dev/luciole/cachix";

    # Noctalia's compositor, the daily session. Same cachix
    # branch setup as luciole (desktop.nix).
    umbriel.url = "github:noctalia-dev/umbriel/cachix";

    # Personal settings kept out of this public repo.
    private.url = "git+ssh://git@github.com/GambinoSupremo/nixos-private";

    # Firefox extensions for web apps, updated with `update`.
    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # --- What gets built ---
  outputs =
    { nixpkgs, home-manager, ... }@inputs:
    let
      # Home folder settings, the same on every host.
      hmModule =
        { host, ... }:
        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            extraSpecialArgs = { inherit inputs host; };
            users.gav.imports = [
              ./home/default.nix
              inputs.private.homeModules.default
            ];
            # A file already in the way is renamed to *.hm-bak instead of failing.
            backupFileExtension = "hm-bak";
          };
        };

      # Builds one system. The other files get its details as `host`
      # (host.name is "desktop" or "vm", host.hostName is the network name).
      mkHost =
        name:
        { hostName, isVM }:
        nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = {
            inherit inputs;
            host = { inherit name hostName isVM; };
          };
          modules = [
            ./nixos/hosts/${name}/configuration.nix
            { networking.hostName = hostName; }
            home-manager.nixosModules.home-manager
            hmModule
            inputs.private.nixosModules.default
          ];
        };
    in
    {
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree;

      checks.x86_64-linux = import ./checks {
        inherit (inputs) dotfiles;
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };

      nixosConfigurations = {

        # Test build only, no real VM.
        vm = mkHost "vm" {
          hostName = "nix-vm";
          isVM = true;
        };

        # My PC.
        desktop = mkHost "desktop" {
          hostName = "gavos";
          isVM = false;
        };
      };
    };
}
