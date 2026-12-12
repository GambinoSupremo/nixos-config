[
  {
    id = "system";
    title = "System";
    glyph = "power";
    sub = "Lock, suspend, reboot, shut down";
  }
  {
    id = "system.screensaver";
    title = "Screensaver";
    glyph = "device-tv";
    run = "settle; screensaver";
  }
  {
    id = "system.lock";
    title = "Lock";
    glyph = "lock";
    run = "n session lock";
  }
  {
    id = "system.suspend";
    title = "Suspend";
    glyph = "zzz";
    run = "n session suspend";
  }
  {
    id = "system.logout";
    title = "Log out";
    glyph = "logout";
    run = "n session logout";
  }
  {
    id = "system.reboot";
    title = "Reboot";
    glyph = "rotate-clockwise";
    run = "n session reboot";
  }
  {
    id = "system.uefi";
    title = "Reboot to UEFI";
    glyph = "settings";
    run = "n session reboot-uefi";
  }
  {
    id = "system.shutdown";
    title = "Shut down";
    glyph = "power";
    run = "n session shutdown";
  }
]
