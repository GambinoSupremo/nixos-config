{
  imports = [
    ./shell.nix # fish, aliases, apply/update commands (nixos-sync.sh)
    ./starship.nix # prompt
    ./git.nix # git and SSH
    ./editors.nix # Neovim
  ];
}
