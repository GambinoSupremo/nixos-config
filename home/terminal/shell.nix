# Fish shell: shared dotfiles config, the apply/update commands, and small helpers.
{
  pkgs,
  host,
  inputs,
  osConfig,
  ...
}:

let
  # The script behind apply, update, dotsync and save.
  nixosSync = pkgs.writeShellApplication {
    name = "nixos-sync";
    runtimeInputs = [
      pkgs.git
      pkgs.jq
      pkgs.nh
      pkgs.coreutils
      pkgs.gnused
      pkgs.util-linux # script(1): keeps the sudo prompt on a TTY while logging
      pkgs.dix
    ];
    runtimeEnv.NIXOS_SYNC_HOST = host.name;
    text = builtins.readFile ./nixos-sync.sh;
  };
in
{
  home.packages = [
    (pkgs.writeShellApplication {
      name = "health";
      runtimeInputs = [
        pkgs.coreutils
        pkgs.jq
        pkgs.gawk
        pkgs.systemd
      ];
      runtimeEnv.GAV_PROTON =
        if osConfig.gav.features.gaming.enable then pkgs.proton-ge-bin.version else "Gaming disabled";
      text = builtins.readFile ./health.sh;
    })
    pkgs.krabby # the Pokémon in the greeting
    pkgs.ouch # compress / decompress any archive type
  ];

  # --- Fish ---
  # Shared greeting, abbreviations and krabby live in dotfiles/fish/conf.d/shared.fish.
  xdg.configFile."fish/conf.d/shared.fish".source = "${inputs.dotfiles}/fish/conf.d/shared.fish";

  programs.fish = {
    enable = true;
    shellAbbrs = {
      rebuild = "sudo nixos-rebuild switch --flake ~/nixos-config#${host.name}";
    };
    functions = {
      apply = "${nixosSync}/bin/nixos-sync apply";
      update = "${nixosSync}/bin/nixos-sync update";
      dotsync = "${nixosSync}/bin/nixos-sync dotsync";
      save = "${nixosSync}/bin/nixos-sync save";
    };
  };

  # Searchable shell history on Ctrl+R (Up arrow stays Fish's default).
  programs.atuin = {
    enable = true;
    flags = [ "--disable-up-arrow" ];
    settings = {
      auto_sync = false;
      update_check = false;
      style = "compact";
      inline_height = 16;
    };
  };

  # --- Helpers ---
  # `tldr <cmd>`: short example-first help.
  programs.tealdeer = {
    enable = true;
    settings.updates.auto_update = true;
  };

  programs.tmux = {
    enable = true;
    mouse = true;
    baseIndex = 1;
    escapeTime = 0;
    terminal = "tmux-256color";
    # Theme colors, written + reloaded by Noctalia on every theme change.
    extraConfig = "source-file -q ~/.config/tmux/themes/noctalia.conf";
  };
  xdg.configFile."noctalia/templates/tmux.conf".source = ./tmux-noctalia.conf;

  programs.fzf = {
    enable = true;
    enableFishIntegration = false; # it would take over Ctrl+T
  };

  programs.zoxide.enable = true;

  # Auto-load Nix dev shells when entering a project folder.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.bat = {
    enable = true;
    config = {
      theme = "base16";
      style = "plain";
    };
  };

  # Lets one-off nix-shell / nix-env use unfree packages too.
  xdg.configFile."nixpkgs/config.nix" = {
    force = true;
    text = "{ allowUnfree = true; }\n";
  };
}
