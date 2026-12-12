[
  {
    id = "learn";
    title = "Learn";
    glyph = "school";
    sub = "Keybindings and docs";
  }
  {
    id = "learn.keys";
    title = "Keybindings";
    glyph = "keyboard";
    run = "keybinds";
  }
  {
    id = "learn.shortcuts";
    title = "Find a shortcut";
    glyph = "search";
    when = "in_umbriel";
    run = "settle; keybinds search";
  }
  {
    id = "learn.umbriel";
    when = "in_umbriel";
    title = "Umbriel docs";
    glyph = "world";
    run = "web https://docs.noctalia.dev/umbriel/";
  }
  {
    id = "learn.hyprland";
    when = "in_hyprland";
    title = "Hyprland wiki";
    glyph = "world";
    run = "web https://wiki.hypr.land";
  }
  {
    id = "learn.nixos";
    title = "NixOS options";
    glyph = "book";
    run = "web https://search.nixos.org/options";
  }
  {
    id = "learn.hm";
    title = "Home Manager options";
    glyph = "book-2";
    run = "web https://home-manager-options.extranix.com";
  }
  {
    id = "learn.noctalia";
    title = "Noctalia docs";
    glyph = "sparkles";
    run = "web https://noctalia.dev";
  }
]
