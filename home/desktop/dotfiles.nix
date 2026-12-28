# Copies my dotfiles repo into ~/.config, with a few changes NixOS needs.
{
  config,
  pkgs,
  lib,
  inputs,
  osConfig,
  ...
}:

let
  monitors = osConfig.gav.monitors;
  configDirs = [
    "hypr"
    "ghostty"
  ];

  startup = import ./session-start.nix { inherit lib osConfig; };
  hyprSessionBootstrap = pkgs.writeShellScriptBin "hypr-session-bootstrap" (startup "hyprland");

  # --- Hyprland fallback ---
  # Bare-bones hyprland.conf, only used if hyprland.lua fails to load.
  # The "\n" is there because Nix drops a leading blank line.
  hyprFallbackConf = pkgs.writeText "hyprland.conf" (
    "\n"
    + ''
      source = optional:${config.xdg.configHome}/hypr/noctalia/noctalia-colors.conf

      # Monitors are matched by name because the port numbers change.
      # The last line catches any other screen.
      monitor = desc:${monitors.main.desc}, 3440x1440@174, 0x0, 1
      monitor = desc:${monitors.side.desc}, 3840x2160@60, 3440x0, 1.5
      monitor = , preferred, auto, 1
      misc {
          vrr = 0    # off: stutters on the RX 9070 XT, same as hyprland.lua
      }
      exec-once = systemctl --user start noctalia.service
      exec-once = sleep 5 && mullvad-exclude vesktop
      bind = SUPER, Return, exec, ghostty
      bind = SUPER, Q, killactive
      bind = SUPER SHIFT, E, exit
      bind = SUPER SHIFT, D, exec, mullvad-exclude vesktop
      bind = SUPER, code:51, exec, noctalia msg panel-toggle control-center audio
      # Slightly see-through windows
      windowrule = match:class ^(signal)$, opacity 0.95 0.90
      windowrule = match:class ^(vesktop)$, opacity 0.95 0.90
      windowrule = match:class ^(obsidian)$, opacity 0.95 0.90
    ''
  );

  # --- The patched copy ---
  # Files Noctalia rewrites are left out here; noctalia.nix copies those in.
  dotfiles = pkgs.runCommandLocal "dotfiles-patched" { } ''
    mkdir -p $out
    for d in ${lib.concatStringsSep " " configDirs}; do
      cp -r ${inputs.dotfiles}/$d $out/$d
    done
    chmod -R u+w $out

    cp ${hyprFallbackConf} $out/hypr/hyprland.conf

    # Files Noctalia rewrites (noctalia.nix copies them in instead).
    rm $out/ghostty/themes/noctalia

    # No commands from the old Noctalia v4 may be left.
    if grep -rn 'qs -c\|noctalia-shell ipc' $out; then
      echo "dotfiles patch FAILED: v4 Noctalia references remain (see above)" >&2
      exit 1
    fi
  '';

  # recursive: folders stay writable. force: replace whatever was there before.
  deploy = dir: {
    source = "${dotfiles}/${dir}";
    recursive = true;
    force = true;
  };
  hidden = {
    force = true;
    text = "[Desktop Entry]\nHidden=true\n";
  };
in
{
  home.packages = [ hyprSessionBootstrap ];

  xdg.configFile = {
    # --- Into ~/.config ---
    "hypr" = deploy "hypr";
    "hypr/displays.lua".text = ''
      return {
        main = ${builtins.toJSON ("desc:" + monitors.main.desc)},
        side = ${builtins.toJSON ("desc:" + monitors.side.desc)},
        mainModel = ${builtins.toJSON monitors.main.model},
        sideModel = ${builtins.toJSON monitors.side.model},
      }
    '';
    "ghostty" = deploy "ghostty";

    # --- Autostart entries switched off ---
    # The VPN runs without its window (open Mullvad from the launcher). Signal and
    # Vesktop start from the desktop config; two Signals at login lock its database.
    "autostart/mullvad-vpn.desktop" = hidden;
    "autostart/signal.desktop" = hidden;
    "autostart/vesktop.desktop" = hidden;

    # --- LocalSend, waiting in the tray from login ---
    "autostart/localsend_app.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=LocalSend
      Exec=localsend_app --hidden
      Icon=localsend
    '';
  };
}
