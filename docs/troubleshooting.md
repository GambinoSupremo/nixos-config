# Troubleshooting

Start with `health` in Ghostty. This reads the current session and the most
recent backup result available to the service manager. It does not test a restore.

| Problem | Read-only check in Ghostty |
|---|---|
| A system service failed | `systemctl --failed` |
| A user service failed | `systemctl --user --failed` |
| Menu or bar disappeared | `systemctl --user status noctalia.service` |
| Missing menu entry | `sysmenu hidden` |
| Umbriel config error | `umbriel config validate -c ~/.config/umbriel/config.toml` |
| Hyprland error while logged into Hyprland | `hyprctl configerrors` |
| Backup is late | `systemctl --user list-timers nas-backup.timer` |
| Apply failed | `tail -60 ~/.cache/nixos-sync/last-apply.log` |

For a build error, find the first useful error above the final dependency
failures. Look for a file and line number. Check the reported stage before
retrying. Activation can succeed even when publishing later fails.

Waiting for a home alert address is expected when the private address file
is missing. The desktop subscriber starts when the file appears.
