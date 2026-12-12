[
  {
    id = "setup";
    title = "Setup";
    glyph = "adjustments";
    sub = "Audio, configs, web apps, restarts";
  }
  {
    id = "setup.audio";
    title = "Audio";
    glyph = "volume";
    run = "n panel-open control-center audio";
  }
  {
    id = "setup.webapp";
    title = "Add web app";
    glyph = "world-plus";
    run = "webapp-add";
  }
  {
    id = "setup.nixos";
    title = "Edit nixos-config";
    glyph = "folder-cog";
    run = "zeditor \"$HOME/nixos-config\"";
  }
  {
    id = "setup.dotfiles";
    title = "Edit dotfiles";
    glyph = "brand-git";
    run = "zeditor \"$HOME/Projects/dotfiles\"";
  }
  {
    id = "setup.noctalia";
    title = "Restart Noctalia";
    glyph = "reload";
    run = "systemctl --user restart noctalia.service";
  }
  {
    id = "setup.umbriel";
    when = "in_umbriel";
    title = "Reload Umbriel";
    glyph = "refresh";
    run = "umbriel msg config-reload";
  }
  {
    id = "setup.hyprland";
    when = "in_hyprland";
    title = "Reload Hyprland";
    glyph = "refresh";
    run = "hyprctl reload";
  }
]
