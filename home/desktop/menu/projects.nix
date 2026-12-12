[
  {
    id = "projects";
    title = "Projects";
    glyph = "folder";
    sub = "Code, art and desktop settings";
  }
  {
    id = "projects.workshop";
    title = "Workshop";
    glyph = "tools";
    sub = "Resume a project, learn or capture an idea";
    when = ''command -v workshop >/dev/null'';
    run = ''ghostty -e workshop &'';
  }
  {
    id = "projects.godot";
    title = "Godot learning";
    glyph = "device-gamepad";
    when = ''test -f "$HOME/Projects/godot-learn/project.godot"'';
    run = ''godot --editor --path "$HOME/Projects/godot-learn" &'';
  }
  {
    id = "projects.python";
    title = "Python learning";
    glyph = "code";
    when = ''test -d "$HOME/Projects/python-learn"'';
    run = ''zeditor "$HOME/Projects/python-learn"'';
  }
  {
    id = "projects.art";
    title = "Pixel art";
    glyph = "palette";
    when = ''test -d "$HOME/Projects/pixel-art"'';
    run = ''xdg-open "$HOME/Projects/pixel-art" &'';
  }
  {
    id = "projects.all";
    title = "Browse projects";
    glyph = "folders";
    when = ''test -d "$HOME/Projects"'';
    run = ''xdg-open "$HOME/Projects" &'';
  }
  {
    id = "projects.config";
    title = "Desktop configuration";
    glyph = "folder-cog";
    run = ''zeditor "$HOME/nixos-config" "$HOME/Projects/dotfiles"'';
  }
]
