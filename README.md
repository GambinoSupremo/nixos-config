# nixos-config

My NixOS gaming desktop uses Umbriel daily and keeps Hyprland as the login default.

## Start here

Open **Super+Shift+Space** for Projects or choose **Tools → System health**.
The same report is available as `health` in Ghostty. It runs only on request.

- [Read your first module](docs/learning.md)
- [Desktop and shortcuts](docs/desktop.md)
- [Gaming and streaming](docs/gaming.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Recovery checklist](docs/recovery.md)

## Highlights

- **Dotfiles as a pinned input.** [Dotfiles](https://github.com/GambinoSupremo/dotfiles)
  supplies Hyprland and Ghostty settings. `home/desktop/dotfiles.nix` installs
  the Hyprland startup command. Umbriel settings live in `home/desktop/umbriel/`.
- **Noctalia** provides the bar, shell and greeter on greetd.
- **Gaming on AMD.** Steam, gamescope and gamemode on an RX 9070 XT, a QD-OLED
  ultrawide, and a `novpn` wrapper so games can skip Mullvad.
- **Game streaming.** Sunshine streams to Moonlight through a virtual display
  sized for the client.
- **One-command upkeep.** `apply`, `update` and `dotsync` build and switch in one go;
  `apply` validates before publishing and keeps cleanup branches on failure.

## Hardware

| | |
|---|---|
| CPU | AMD Ryzen 7 7800X3D |
| GPU | AMD Radeon RX 9070 XT |
| Board / RAM | Gigabyte B650E AORUS ELITE X AX ICE, 32 GB DDR5-6000 |
| Storage | Samsung 980 PRO 2 TB, WD 1 TB HDD |
| Displays | Alienware AW3423DW (3440×1440, 175 Hz), Philips 278E1 (4K, 60 Hz) |

## Hosts

Both track nixos-unstable. `apply`, `update` and `dotsync` build and activate
only the host they run on.

- **desktop** (`gavos`): the machine above.
- **vm** (`nix-vm`): a build-only target. It evaluates the shared modules
  without the desktop's hardware (no GPU, Bluetooth or gaming) and is built
  when checking a change, not by `apply`.

## Layout

```
flake.nix            inputs (where everything is downloaded from) and the two hosts
nixos/               the system: needs root, same for every user
  base/              every host: users, network, audio, login screen, packages
  features/          desktop only: AMD GPU, gaming, Sunshine streaming, tuning
  hosts/             per machine: boot, kernel, disks and display identities
  packages/          package recipes and application workarounds
checks/              automated checks for code and shared shortcuts
home/                my user: apps, desktop, scripts (each folder has a default.nix index)
  desktop/           dotfiles, Noctalia, system menu, screensaver, dictation
  theming/           GTK theme, cursor, palettes, folder icon colors
  apps/              Zen, web apps, default apps, launchers, OBS
  terminal/          fish, git, Neovim, the apply/update script
  gaming/            Battle.net sign-in, Deadlock camera, Discord mic
  sync/              NAS backup, game and Kobo logs into Obsidian
docs/                notes on why things are the way they are
```

## Where to edit

| Change | File |
|---|---|
| Inputs, host definitions, formatter | `flake.nix` |
| Automated checks | `checks/default.nix` |
| Monitor identities | `nixos/hosts/desktop/displays.nix` |
| Feature switches, Bluetooth, NAS folders, kernel, boot | `nixos/hosts/desktop/configuration.nix` |
| Custom `gav.*` option definitions | `nixos/base/options.nix` |
| Login screen, sessions, portals, fallback fonts | `nixos/base/desktop.nix` |
| Installed applications | `nixos/base/packages.nix` |
| Keyboard remapping, printer, SSH | `nixos/base/services.nix` |
| VPN and DNS | `nixos/base/networking.nix` |
| Steam and game launch wrappers | `nixos/features/gaming.nix` |
| Streaming and virtual display | `nixos/features/sunshine.nix` |
| GPU and system tuning | `nixos/features/amd.nix`, `tuning.nix` |
| Dotfile deployment | `home/desktop/dotfiles.nix` |
| Noctalia bar, first-run copies | `home/desktop/noctalia.nix` |
| Noctalia defaults for a new install | `home/desktop/noctalia/config.toml` |
| Menu behaviour | `home/desktop/menu.nix` |
| Shortcut list and key names | `home/desktop/shortcuts.nix`, `home/desktop/umbriel/shortcut-list.nix` |
| Menu sections and order | `home/desktop/menu/`, `home/desktop/menu-entries.nix` |
| GTK, Qt, cursor, Nautilus sidebar | `home/theming/gtk-cursor.nix` |
| Themes (palette, wallpapers, window style, font) | `home/theming/theme-list.nix`, `home/theming/palettes/` |
| Coding font | the `font` command, list in `home/theming/font-list.nix` |
| Browser, search, privacy | `home/apps/zen.nix` |
| Web apps | `home/apps/webapps.nix` |
| Default apps | `home/apps/default-apps.nix` |
| Launcher entries | `home/apps/launchers.nix` |
| OBS, btop, screenshot editor | `home/apps/app-settings.nix` |
| Shell setup | `home/terminal/shell.nix` (abbreviations: `~/Projects/dotfiles/fish/`) |
| Prompt | `home/terminal/starship.nix` |
| Git and SSH | `home/terminal/git.nix` |
| Neovim and editing tools | `home/terminal/editors.nix` |
| Do Not Disturb in games | `home/gaming/game-dnd.nix` |
| Battle.net and WoW launcher | `home/gaming/battlenet.nix` |
| Backup and activity logs | `home/sync/` |
| Rebuild workflow | `home/terminal/nixos-sync.sh`, [workflow](docs/workflow.md) |

`home/default.nix` and `nixos/base/default.nix` list the imported modules.
Umbriel lives in `home/desktop/umbriel/`. Hyprland lives in `~/Projects/dotfiles/hypr/`.
See [editing](docs/editing.md) for recipes, house style and validation commands,
and [notes](docs/notes.md) before changing hardware or session behavior.
[Performance](docs/performance.md) covers build concurrency, background work,
and how to compare gaming settings.

## How I use it

Run `apply` in Ghostty to land prepared changes. It builds the current host
with the local inputs before activation. The second host is a separate build
check. See [workflow](docs/workflow.md) for updates and recovery from errors.
