[
  {
    id = "style";
    title = "Style";
    glyph = "palette";
    sub = "Window style, theme, font and wallpaper";
  }
  {
    id = "style.preview";
    title = "Compare window styles";
    glyph = "layout";
    sub = "Side by side, with Iris shortcuts";
    run = "window-style preview";
  }
  {
    id = "style.soft";
    title = "Soft windows";
    glyph = "circle";
    sub = "Rounded windows and panels, translucent, relaxed movement";
    run = "window-style soft";
  }
  {
    id = "style.sharp";
    title = "Sharp windows";
    glyph = "square";
    sub = "Square windows and panels, no shadows or blur, quicker movement";
    run = "window-style sharp";
  }
  {
    id = "style.theme";
    title = "Theme";
    glyph = "brush";
    sub = "Dark and light themes";
  }
  {
    id = "style.theme.dark";
    title = "Dark";
    glyph = "moon";
    sub = "Dark themes";
    list = "theme";
    listArg = "dark";
  }
  {
    id = "style.theme.light";
    title = "Light";
    glyph = "sun";
    sub = "Light themes";
    list = "theme";
    listArg = "light";
  }
  {
    id = "style.check";
    title = "Check theme colors";
    glyph = "checklist";
    sub = "Which apps follow the current theme";
    run = "term 'theme check'";
  }
  {
    id = "style.add";
    title = "Add theme from GitHub";
    glyph = "brand-github";
    run = "theme-install";
  }
  {
    id = "style.font";
    title = "Font";
    glyph = "typography";
    list = "font";
  }
  {
    id = "style.wallpaper";
    title = "Wallpaper";
    glyph = "photo";
    run = "n panel-open wallpaper";
  }
  {
    id = "style.random";
    title = "Random wallpaper";
    glyph = "arrows-shuffle";
    run = "n wallpaper-random";
  }
  {
    id = "style.mode";
    title = "Light/dark";
    glyph = "sun-moon";
    run = "theme toggle";
  }
  {
    id = "style.settings";
    title = "Noctalia settings";
    glyph = "settings";
    run = "n settings-open";
  }
]
