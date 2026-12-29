# Built-in, community and custom themes for the `theme` command.
# Each entry is a Noctalia palette, a wallpaper folder under ~/Pictures, a window
# style (soft or sharp) and a font from font-list.nix. `hidden = true` keeps a
# theme out of the menu; delete that line to bring it back.
[
  {
    name = "Wallpaper";
    mode = "dark";
    source = "wallpaper";
    palette = "m3-content";
    dir = "themes";
    style = "soft";
    font = "JetBrains Mono";
    hidden = true;
  }
  {
    name = "Gruvbox";
    mode = "dark";
    source = "builtin";
    palette = "Gruvbox";
    dir = "themes/gruvbox";
    style = "soft";
    font = "Hack";
  }
  {
    name = "Everforest";
    mode = "dark";
    source = "community";
    palette = "Everforest";
    dir = "themes/everforest";
    style = "soft";
    font = "Commit Mono";
  }
  {
    name = "Nord";
    mode = "dark";
    source = "builtin";
    palette = "Nord";
    dir = "themes/nord";
    style = "soft";
    font = "JetBrains Mono";
  }
  {
    name = "Catppuccin";
    mode = "dark";
    source = "builtin";
    palette = "Catppuccin";
    dir = "themes/catppuccin";
    style = "soft";
    font = "Cascadia Mono";
  }
  {
    name = "Tokyo Night";
    mode = "dark";
    source = "builtin";
    palette = "Tokyo-Night";
    dir = "themes/tokyo-night";
    style = "soft";
    font = "JetBrains Mono";
  }
  {
    name = "Kanagawa";
    mode = "dark";
    source = "builtin";
    palette = "Kanagawa";
    dir = "themes/kanagawa";
    style = "soft";
    font = "Victor Mono";
    hidden = true;
  }
  {
    name = "Rosé Pine";
    mode = "dark";
    source = "builtin";
    palette = "Rosé Pine";
    dir = "themes/rose-pine";
    style = "soft";
    font = "Victor Mono";
  }
  {
    name = "Dracula";
    mode = "dark";
    source = "builtin";
    palette = "Dracula";
    dir = "themes/dracula";
    style = "soft";
    font = "Fira Code";
  }
  {
    name = "Ayu";
    mode = "dark";
    source = "builtin";
    palette = "Ayu";
    dir = "themes/ayu";
    style = "soft";
    font = "Commit Mono";
    hidden = true;
  }
  {
    name = "Eldritch";
    mode = "dark";
    source = "builtin";
    palette = "Eldritch";
    dir = "themes/eldritch";
    style = "soft";
    font = "Fira Code";
    hidden = true;
  }
  {
    name = "Solarized";
    mode = "dark";
    source = "community";
    palette = "Solarized";
    dir = "themes/solarized";
    style = "soft";
    font = "Meslo";
    hidden = true;
  }
  {
    name = "Anduril Bluechip";
    mode = "dark";
    source = "custom";
    palette = "Anduril-Bluechip";
    dir = "themes/anduril-bluechip";
    style = "sharp";
    font = "Geist Mono";
    hidden = true;
  }
  {
    name = "Ethereal";
    mode = "dark";
    source = "custom";
    palette = "Ethereal";
    dir = "themes/ethereal";
    style = "soft";
    font = "Commit Mono";
    hidden = true;
  }
  {
    name = "Starship";
    mode = "dark";
    source = "custom";
    palette = "Starship";
    dir = "themes/starship";
    style = "soft";
    font = "Cascadia Mono";
    hidden = true;
  }
  {
    name = "Jade Horse";
    mode = "dark";
    source = "custom";
    palette = "Jade-Horse";
    dir = "themes/jade-horse";
    style = "soft";
    font = "Iosevka";
    hidden = true;
  }
  {
    name = "Retro-82";
    mode = "dark";
    source = "custom";
    palette = "Retro-82";
    dir = "themes/retro-82";
    style = "sharp";
    font = "Departure Mono";
    hidden = true;
  }
  {
    name = "Solitude";
    mode = "dark";
    source = "custom";
    palette = "Solitude";
    dir = "themes/solitude";
    style = "soft";
    font = "Geist Mono";
    hidden = true;
  }
  {
    name = "Hackerman";
    mode = "dark";
    source = "custom";
    palette = "Hackerman";
    dir = "themes/hackerman";
    style = "sharp";
    font = "Iosevka";
    hidden = true;
  }
  {
    name = "Last Horizon";
    mode = "dark";
    source = "custom";
    palette = "Last-Horizon";
    dir = "themes/last-horizon";
    style = "soft";
    font = "Geist Mono";
    hidden = true;
  }
  {
    name = "Lumon";
    mode = "dark";
    source = "custom";
    palette = "Lumon";
    dir = "themes/lumon";
    style = "sharp";
    font = "Bitstream Vera";
    hidden = true;
  }
  {
    name = "Matte Black";
    mode = "dark";
    source = "custom";
    palette = "Matte-Black";
    dir = "themes/matte-black";
    style = "sharp";
    font = "JetBrains Mono";
    hidden = true;
  }
  {
    name = "Miasma";
    mode = "dark";
    source = "custom";
    palette = "Miasma";
    dir = "themes/miasma";
    style = "soft";
    font = "Iosevka";
    hidden = true;
  }
  {
    name = "Ristretto";
    mode = "dark";
    source = "custom";
    palette = "Ristretto";
    dir = "themes/ristretto";
    style = "soft";
    font = "Cascadia Mono";
    hidden = true;
  }
  {
    name = "Vantablack";
    mode = "dark";
    source = "custom";
    palette = "Vantablack";
    dir = "themes/vantablack";
    style = "sharp";
    font = "Geist Mono";
    hidden = true;
  }
  {
    name = "Catppuccin Latte";
    mode = "light";
    source = "custom";
    palette = "Catppuccin-Latte";
    dir = "themes/catppuccin-latte";
    style = "soft";
    font = "Cascadia Mono";
  }
  {
    name = "Lupine";
    mode = "light";
    source = "custom";
    palette = "Lupine";
    dir = "themes/lupine";
    style = "soft";
    font = "Commit Mono";
    hidden = true;
  }
  {
    name = "Flexoki Light";
    mode = "light";
    source = "custom";
    palette = "Flexoki-Light";
    dir = "themes/flexoki-light";
    style = "soft";
    font = "Iosevka";
    hidden = true;
  }
  {
    name = "White";
    mode = "light";
    source = "custom";
    palette = "White";
    dir = "themes/white";
    style = "sharp";
    font = "Geist Mono";
    hidden = true;
  }
]
