# Launcher entries. Each one replaces the entry the app ships with.
{ lib, osConfig, ... }:

{
  # Signal's key is in the GNOME keyring, so always start it with that.
  xdg.desktopEntries.signal = {
    name = "Signal";
    exec = "signal-desktop --password-store=gnome-libsecret %U";
    icon = "signal-desktop";
    comment = "Private messaging from your desktop";
    categories = [
      "Network"
      "InstantMessaging"
      "Chat"
    ];
    mimeType = [
      "x-scheme-handler/sgnl"
      "x-scheme-handler/signalcaptcha"
    ];
  };

  # Discord only connects outside the VPN.
  xdg.desktopEntries.vesktop = {
    name = "Vesktop";
    exec = "mullvad-exclude vesktop %U";
    icon = "discord"; # the round Discord icon, not the rainbow Vencord one
    comment = "Vesktop — Discord via Mullvad split tunnel";
    categories = [
      "Network"
      "InstantMessaging"
      "Chat"
    ];
    mimeType = [ "x-scheme-handler/discord" ];
  };

  # Searching "Tidal" finds Sone.
  xdg.desktopEntries.SONE = {
    name = "Sone";
    genericName = "Tidal";
    exec = "sone";
    icon = "sone";
    comment = "TIDAL music player";
    categories = [
      "AudioVideo"
      "Audio"
      "Music"
    ];
    mimeType = [ "x-scheme-handler/tidal" ];
    settings = {
      Keywords = "tidal;music;";
      StartupWMClass = "sone";
    };
  };

  # Sunshine already runs in the background; this opens its web page.
  xdg.desktopEntries."dev.lizardbyte.app.Sunshine" = lib.mkIf osConfig.gav.features.streaming.enable {
    name = "Sunshine";
    exec = "xdg-open https://localhost:47990";
    icon = "dev.lizardbyte.app.Sunshine";
    comment = "Sunshine web UI";
    categories = [
      "RemoteAccess"
      "Network"
    ];
  };

  # Upstream passes --ozone-platform-hint=auto, which starts Lunatask hidden on Wayland.
  xdg.desktopEntries.lunatask = {
    name = "Lunatask";
    exec = "lunatask --ozone-platform=x11 %U";
    icon = "lunatask";
    comment = "Encrypted to-do list, habit and mood tracker, journaling and notes app";
    categories = [ "Office" ];
    mimeType = [ "x-scheme-handler/lunatask" ];
    settings = {
      StartupWMClass = "Lunatask";
    };
  };

  # pCloud adds a second, broken launcher of its own; hide it.
  xdg.dataFile."applications/appimagekit-pcloud.desktop" = {
    force = true;
    text = "[Desktop Entry]\nHidden=true\n";
  };
}
