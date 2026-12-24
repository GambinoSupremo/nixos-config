# Troubleshooting

Run `health` or `health full` in Ghostty for an overview. Use `health desktop`,
`health gaming` or `health backup` for one section. System menu → Tools →
System health opens the same report. Backup history comes from the user
journal across boots. It warns after 36 hours without a recorded success.
A missing journal entry is inconclusive. See [recovery](recovery.md) to test a restore.

| Problem | Read-only check in Ghostty |
|---|---|
| A system service failed | `systemctl --failed` |
| A user service failed | `systemctl --user --failed` |
| Menu or bar disappeared | `systemctl --user status noctalia.service` |
| Missing menu entry | `sysmenu hidden` |
| An app kept its old colors | `theme check` |
| Umbriel config error | `umbriel config validate -c ~/.config/umbriel/config.toml` |
| Hyprland error while logged into Hyprland | `hyprctl configerrors` |
| Backup is late | `systemctl --user list-timers nas-backup.timer` |
| Apply failed | `tail -60 ~/.cache/nixos-sync/last-apply.log` |

For a build error, find the first useful error above the final dependency
failures. Look for a file and line number. Check the reported stage before
retrying. Activation can succeed even when publishing later fails.

Waiting for a home alert address is expected when the private address file
is missing. The desktop subscriber starts when the file appears.
