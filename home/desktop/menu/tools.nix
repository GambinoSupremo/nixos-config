[
  {
    id = "tools";
    title = "Tools";
    glyph = "tools";
    sub = "btop, lazygit, dua, wiremix, calc, speed test";
  }
  {
    id = "tools.health";
    title = "System health";
    glyph = "activity";
    run = "term health";
  }
  {
    id = "tools.btop";
    title = "System monitor (btop)";
    glyph = "cpu";
    run = "tui -e btop";
  }
  {
    id = "tools.git";
    title = "Git (lazygit)";
    glyph = "git-branch";
    run = "tui --working-directory=\"$HOME/nixos-config\" -e lazygit";
  }
  {
    id = "tools.dua";
    title = "Disk usage (dua)";
    glyph = "chart-pie";
    run = "tui --working-directory=\"$HOME\" -e dua interactive";
  }
  {
    id = "tools.mixer";
    title = "Audio mixer (wiremix)";
    glyph = "volume";
    run = "tui --class=com.ghostty.floating -e wiremix";
  }
  {
    id = "tools.calc";
    title = "Calculator (qalc)";
    glyph = "calculator";
    run = "tui --class=com.ghostty.floating -e qalc";
  }
  {
    id = "tools.speedtest";
    title = "Speed test";
    glyph = "gauge";
    run = "term speedtest-go";
  }
]
