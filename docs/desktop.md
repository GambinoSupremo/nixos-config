# Desktop settings

| Task | Start here |
|---|---|
| Choose available sessions | `nixos/hosts/desktop/configuration.nix` |
| Replace a monitor | `nixos/hosts/desktop/displays.nix` |
| Change Umbriel layout or keys | `home/desktop/umbriel/config.toml` |
| Change Hyprland layout or keys | `~/Projects/dotfiles/hypr/` |
| Change application startup order | `home/desktop/umbriel/comms-autostart.sh` or `hypr/autostart.lua` |
| Add a menu entry | The matching file in `home/desktop/menu/` |
| Change the bar on a new install | `home/desktop/noctalia/config.toml` (a running desktop: Noctalia's settings) |

Display identities feed both active desktops. Nix fills the Umbriel templates
and generates Hyprland's `displays.lua`. Resolution, scaling and placement
remain native to each desktop. Check both when replacing a monitor.

Use Super+Shift+/ to see the built-in shortcuts. On Umbriel, open
Super+Shift+Space → Learn → Find a shortcut to search the public configuration
by key or action. In Ghostty, `keybinds list` prints the same list.
Private shortcuts and temporary overrides are outside this list.

Keep shared launches in sync. The check
in `checks/desktop.py` compares selected literal commands. Window actions,
generated shortcuts and private bindings still need a manual comparison.
The keyboard remapper handles Super with Z, X, C or V before the desktop.

Noctalia owns several writable files. Updated defaults may only affect a new
profile. Check the current settings in Noctalia before diagnosing a difference.
