# Settings for apps too small for their own file: OBS, btop and Satty.
{ config, pkgs, ... }:

{
  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      obs-vaapi # GPU encoding
      obs-vkcapture # game capture
    ];
  };

  # Colors come from the theme Noctalia writes.
  programs.btop = {
    enable = true;
    settings = {
      color_theme = "noctalia";
      theme_background = false;
    };
  };

  # Screenshot editor: Enter copies and closes, Ctrl+S saves.
  programs.satty = {
    enable = true;
    settings.general = {
      fullscreen = false;
      early-exit = true;
      copy-command = "wl-copy";
      corner-roundness = 12;
      initial-tool = "arrow";
      output-filename = "${config.home.homeDirectory}/Pictures/Screenshots/Screenshot-%Y-%m-%d_%H-%M-%S.png";
    };
  };
}
