{ lib }:
let
  bindings = (builtins.fromTOML (builtins.readFile ./config.toml)).keybinds;
  names = {
    "spawn ghostty" = "Terminal";
    "spawn sysmenu" = "System menu";
    "spawn sysmenu capture" = "Screenshots and recording";
    "spawn sysmenu style" = "Appearance and fonts";
    "spawn remind" = "Quick task in Lunatask";
    "spawn luciole" = "File manager";
    "spawn zen-beta" = "Zen browser";
    "spawn @DND@" = "Do Not Disturb";
    "spawn voxtype record start" = "Hold for dictation";
    "spawn voxtype record toggle" = "Toggle dictation";
    "spawn philips-input" = "Switch Philips input";
    "spawn noctalia msg panel-toggle omerfuyar/overview:center" = "Workspace overview";
  };
  describe =
    action:
    if lib.hasPrefix "spawn @SUMMON@" action then
      if lib.hasSuffix " 01M5K7BCQEJQ4BGRNA0T8WVXPA" action then
        "YouTube"
      else
        lib.last (lib.splitString " " action)
    else
      names.${action} or (lib.removePrefix "spawn " action);
  row =
    key: binding:
    let
      action = if builtins.isAttrs binding then binding.action else binding;
      keys = lib.replaceStrings [ "Mod+" "Alt_R" ] [ "Super+" "Right Alt" ] key;
    in
    "${describe action}  ·  ${keys}";
in
lib.concatStringsSep "\n" (lib.sort builtins.lessThan (lib.mapAttrsToList row bindings)) + "\n"
