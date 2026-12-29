{
  lib,
  extra ? { },
}:
let
  bindings =
    (builtins.fromTOML (builtins.readFile ./config.toml)).keybinds // (extra.bindings or { });
  names = (extra.names or { }) // {
    "spawn noctalia msg panel-toggle control-center audio" = "Audio controls";
    "spawn noctalia msg panel-toggle launcher" = "App launcher";
    "spawn noctalia msg panel-toggle clipboard" = "Clipboard history";
    "spawn noctalia msg panel-toggle wallpaper" = "Wallpaper picker";
    "spawn noctalia msg screenshot-region --copy-to-clipboard --no-pipe-to-command" =
      "Copy a screenshot region";
    "spawn noctalia msg panel-toggle session" = "Power menu";
    "spawn vesktop-mic toggle" = "Mute or unmute Discord microphone";
    "spawn mullvad-exclude vesktop" = "Discord (Vesktop)";
    "spawn theme" = "Choose theme";
    "spawn theme next" = "Next theme";
    "spawn zeditor" = "Zed editor";
    "spawn ghostty" = "Terminal";
    "spawn sysmenu" = "System menu";
    "spawn sysmenu capture" = "Screenshots and recording";
    "spawn sysmenu style" = "Appearance and fonts";
    "spawn remind" = "Quick task in Lunatask";
    "spawn quick-thought" = "Quick thought in Obsidian";
    "spawn voice-note toggle" = "Voice note for the journal";
    "spawn luciole" = "File manager";
    "spawn zen-beta" = "Zen browser";
    "spawn noctalia msg notification-dnd-toggle" = "Do Not Disturb";
    "spawn dictate start" = "Hold for dictation";
    "spawn dictate toggle" = "Toggle dictation";
    "spawn philips-input" = "Switch Philips input";
    "spawn deadlock-coach-panel" = "Deadlock Coach panel over the game";
    "spawn noctalia msg panel-toggle omerfuyar/overview:center" = "Workspace overview";
    "spawn keybinds" = "Find a keyboard shortcut";
    "spawn ghostty --gtk-single-instance=false --class=com.ghostty.floating" = "Floating terminal";
    "spawn zen-beta --private-window" = "Zen private window";
    "spawn noctalia msg panel-open launcher /emo" = "Emoji picker";
    "spawn systemctl --user restart noctalia.service" = "Restart Noctalia";
    "spawn noctalia msg notification-invoke-latest" = "Open latest notification";
    "spawn noctalia msg notification-clear-active" = "Dismiss active notifications";
    "spawn playerctl play-pause" = "Play or pause media";
    "spawn playerctl next" = "Next track";
    "spawn playerctl previous" = "Previous track";
    "spawn wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+" = "Raise volume by 5%";
    "spawn wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-" = "Lower volume by 5%";
    "spawn wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle" = "Mute or unmute sound";
    "session-quit" = "Log out of Umbriel";
    "config-reload" = "Reload Umbriel settings";
    "layout-toggle-split" = "Change split direction";
    "window-close" = "Close window";
    "window-toggle-floating" = "Switch between floating and tiled";
    "window-toggle-fullscreen" = "Enter or leave fullscreen";
    "window-toggle-maximize" = "Maximize or restore window";
    "window-toggle-pinned" = "Pin or unpin window across workspaces";
    "window-modify-primary-extent +0.015" = "Make window wider";
    "window-modify-primary-extent -0.015" = "Make window narrower";
    "window-modify-secondary-extent +0.015" = "Make window taller";
    "window-modify-secondary-extent -0.015" = "Make window shorter";
    "column-toggle-tabbed" = "Show or hide column tabs";
    "column-focus-tab-next" = "Next tab in column";
    "column-focus-tab-previous" = "Previous tab in column";
    "window-consume-or-expel-left" = "Join or leave column on the left";
    "window-consume-or-expel-right" = "Join or leave column on the right";
    "window-focus-next" = "Switch to next window";
    "window-focus-previous" = "Switch to previous window";
    "scratchpad-toggle scratchpad" = "Show or hide scratchpad";
    "window-toggle-scratchpad scratchpad" = "Add window to scratchpad or remove it";
    "workspace-previous" = "Previous workspace";
    "workspace-next" = "Next workspace";
    "window-move-to-workspace-previous" = "Move window to previous workspace";
    "window-move-to-workspace-next" = "Move window to next workspace";
    "window-focus-left" = "Focus window to the left";
    "window-focus-right" = "Focus window to the right";
    "window-focus-up" = "Focus window above";
    "window-focus-down" = "Focus window below";
    "window-move-or-output-left" = "Move window left across monitors";
    "window-move-or-output-right" = "Move window right across monitors";
    "window-swap-up" = "Swap with window above";
    "window-swap-down" = "Swap with window below";
    "output-focus-left" = "Focus left monitor";
    "output-focus-right" = "Focus right monitor";
    "window-move-to-output-left" = "Move window to left monitor";
    "window-move-to-output-right" = "Move window to right monitor";
  };
  apps = {
    obsidian = "Obsidian";
    lunatask = "Lunatask";
    tutanota-desktop = "Tuta Mail";
    "01M5K7BCQEJQ4BGRNA0T8WVXPA" = "YouTube";
  };
  describe =
    action:
    let
      arg = lib.last (lib.splitString " " action);
    in
    if lib.hasPrefix "spawn @SUMMON@ " action then
      apps.${arg}
    else if lib.hasPrefix "workspace-switch " action then
      "Switch to workspace ${arg}"
    else if lib.hasPrefix "window-move-to-workspace " action then
      "Move window to workspace ${arg}"
    else if lib.hasPrefix "workspace-set-layout " action then
      "Use ${arg} layout"
    else
      names.${action} or (throw "Missing shortcut description for ${action}");
  keyNames = {
    Mod = "Super";
    Alt_R = "Right Alt";
    Return = "Enter";
    space = "Space";
    slash = "/";
    backslash = "\\";
    grave = "`";
    comma = ",";
    equal = "=";
    minus = "-";
    KP_3 = "Numpad 3 (knob press)";
    KP_Next = "Numpad 3 (Num Lock off)";
    XF86AudioPlay = "Play/Pause";
    XF86AudioNext = "Next track";
    XF86AudioPrev = "Previous track";
    XF86AudioRaiseVolume = "Volume up";
    XF86AudioLowerVolume = "Volume down";
    XF86AudioMute = "Mute";
  };
  label = key: keyNames.${key} or (if builtins.stringLength key == 1 then lib.toUpper key else key);
  category =
    action:
    let
      matches = prefixes: lib.any (prefix: lib.hasPrefix prefix action) prefixes;
    in
    if
      matches [
        "spawn theme"
        "spawn sysmenu style"
        "spawn noctalia msg panel-toggle wallpaper"
      ]
    then
      "Appearance"
    else if
      matches [
        "spawn playerctl"
        "spawn wpctl"
        "spawn vesktop-mic"
        "spawn dictate"
        "spawn noctalia msg panel-toggle control-center"
      ]
    then
      "Media"
    else if
      matches [
        "workspace-set-layout"
        "layout-"
        "column-"
        "window-consume"
      ]
    then
      "Layouts"
    else if
      matches [
        "workspace-"
        "window-move-to-workspace"
        "spawn noctalia msg panel-toggle omerfuyar"
      ]
    then
      "Workspaces"
    else if
      matches [
        "output-"
        "window-move-to-output"
        "spawn philips-input"
      ]
    then
      "Monitors"
    else if
      matches [
        "window-focus"
        "window-swap"
        "window-move"
      ]
    then
      "Navigation"
    else if
      matches [
        "window-"
        "scratchpad-toggle scratchpad"
      ]
    then
      "Windows"
    else if matches [ "spawn noctalia msg panel-toggle launcher" ] then
      "Apps"
    else if
      matches [
        "spawn noctalia"
        "spawn sysmenu"
        "spawn keybinds"
        "spawn systemctl"
        "session-"
        "config-"
        "spawn quick-thought"
        "spawn remind"
      ]
    then
      "System"
    else
      "Apps";
  row =
    key: binding:
    let
      action = if builtins.isAttrs binding then binding.action else binding;
    in
    {
      title = describe action;
      keys = map label (lib.splitString "+" key);
      group = category action;
    };
in
lib.sort (a: b: a.title < b.title) (lib.mapAttrsToList row bindings)
