# Super+Alt+D: record a voice note for the journal. The same key saves it.
# Recordings wait in ~/.local/share/voice-note until the server has them.
{ pkgs, lib, ... }:

let
  voice-note = pkgs.writeShellApplication {
    name = "voice-note";
    runtimeInputs = [
      pkgs.pipewire
      pkgs.libnotify
    ];
    text = ''exec ${lib.getExe pkgs.python3} -I ${./voice-note/voice-note.py} "$@"'';
  };
in
{
  home.packages = [ voice-note ];

  systemd.user.services.voice-note-send = {
    Unit.Description = "Send waiting voice notes to the journal server";
    Service = {
      Type = "oneshot";
      ExecStart = "${lib.getExe voice-note} send";
    };
  };
  systemd.user.timers.voice-note-send = {
    Unit.Description = "Retry waiting voice notes every 5 minutes";
    Timer = {
      OnStartupSec = "1min";
      OnUnitInactiveSec = "5min";
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
