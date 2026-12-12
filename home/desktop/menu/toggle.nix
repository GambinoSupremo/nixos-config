[
  {
    id = "toggle";
    title = "Toggle";
    glyph = "toggle-left";
    sub = "Night light, DND, stay awake, gaps, transparency";
  }
  {
    id = "toggle.nightlight";
    title = "Night light";
    glyph = "moon-stars";
    run = "n nightlight-force-toggle";
    state = "plugin:nightlight";
  }
  {
    id = "toggle.dnd";
    title = "Do not disturb";
    glyph = "bell-off";
    run = "n notification-dnd-toggle";
    state = ''[ "$(n notification-dnd-status)" = on ]'';
  }
  {
    id = "toggle.awake";
    title = "Stay awake";
    glyph = "coffee";
    run = "n caffeine-toggle";
  }
  {
    id = "toggle.bar";
    title = "Bar";
    glyph = "layout-navbar";
    run = "n bar-toggle";
  }
  {
    id = "toggle.bluetooth";
    title = "Bluetooth";
    glyph = "bluetooth";
    run = "n bluetooth-toggle";
    state = ''[ "$(n bluetooth-status)" = on ]'';
  }
  {
    id = "toggle.gaps";
    title = "Window gaps";
    glyph = "layout-grid";
    run = "hypr-toggle gaps";
    state = "hypr-toggle state gaps";
  }
  {
    id = "toggle.blur";
    when = "in_umbriel";
    title = "Window blur";
    glyph = "shadow";
    run = "hypr-toggle opacity";
    state = "hypr-toggle state opacity";
  }
  {
    id = "toggle.opacity";
    when = "in_hyprland";
    title = "Window transparency";
    glyph = "shadow";
    run = "hypr-toggle opacity";
    state = "hypr-toggle state opacity";
  }
]
