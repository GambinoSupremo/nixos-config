[
  {
    id = "style";
    title = "Style";
    glyph = "palette";
    sub = "Theme, window style, font and wallpaper";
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
    sub = "Colors, wallpaper, window style and font together";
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
    id = "style.fav";
    title = "Favorite this theme";
    glyph = "star";
    run = "theme fav";
    state = "theme fav state";
  }
  {
    id = "style.daily";
    title = "Theme of the day";
    glyph = "calendar";
    run = "theme daily toggle";
    state = "theme daily state";
  }
  {
    id = "style.lights";
    title = "Office lights";
    glyph = "bulb";
    sub = "Follow the day and the theme";
    when = "command -v office-lights >/dev/null";
    run = "office-lights toggle";
    state = "office-lights state";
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
    id = "style.reset";
    title = "Reset theme's look";
    glyph = "restore";
    sub = "Back to the theme's own window style and font";
    run = "theme reset";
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
