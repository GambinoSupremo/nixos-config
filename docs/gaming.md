# Gaming and streaming

| Symptom | Check |
|---|---|
| Matchmaking fails | Existing `novpn gamemoderun %command%` launch option for games that need it |
| Fullscreen stutter | Keep variable refresh off on the Alienware |
| HDR game looks SDR | `hdr-game %command%` launch option, then HDR in the game's settings |
| Discord hears in-game chat | `home/gaming/vesktop-mic.nix` and `vesktop-ptt.py` |
| Do Not Disturb turns itself on | Expected in fullscreen games: `home/gaming/game-dnd.py` |
| Steam opens on the wrong display | Umbriel games.toml or Hyprland rule.lua |
| Stream leaves windows on the wrong output | The current desktop's stream script under `nixos/features/sunshine/` |

Sunshine and Steam Remote Play share the virtual display. The Nix module
selects the session and supplies program paths. The scripts manage windows.
Check a stream start, reconnect and stop before changing the timing.
A game can open after the client connects.

Keep the current kernel and scheduler until a measured comparison justifies a
change. Record frame times in the same scene with the same resolution and cap.
See [performance](performance.md).
