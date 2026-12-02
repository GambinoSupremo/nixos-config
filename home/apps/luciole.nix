# Luciole, Noctalia's file manager: opens folders, "Show in folder" and file dialogs.
# Nautilus stays installed as a backup (nixos/base/packages.nix).
{ inputs, ... }:

{
  imports = [ inputs.luciole.homeModules.default ];

  programs.luciole = {
    enable = true;
    # Base settings; changes made in its Settings page win over these.
    settings.browser.terminal_command = "ghostty";
  };
}
