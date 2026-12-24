# Quieter Bluetooth notifications.
{ lib, osConfig, ... }:

{
  # No popup every time a device connects or drops.
  dconf.settings."org/blueman/general".plugin-list = lib.mkIf osConfig.hardware.bluetooth.enable [
    "!ConnectionNotifier"
  ];
}
