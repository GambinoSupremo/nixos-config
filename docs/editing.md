# Editing the config

Open `~/nixos-config` as a folder in Neovim (`nvim .`) or Zed. Start with
the README's file map; `home/default.nix` lists the home-manager modules.
Use `desktop` for the physical machine's flake output; `gavos` is its hostname.

## Editors

Zed uses `nixd` (with live NixOS and Home Manager option docs), Neovim uses
`nil`, and both use `nixfmt` for formatting. NixOS installs these tools; there
is no second Nix server to install through Mason. The formatter version follows
`flake.lock`.

- **Neovim:** `~/Projects/dotfiles/nvim/lua/plugins/nix.lua` configures Nix
  support. LazyVim's normal format-on-save behavior applies. Run `:LspInfo`
  to check the server or `:ConformInfo` to check formatting.
- **Zed:** install the Nix extension once. `.zed/settings.json` selects
  `nixd` and `nixfmt` for this project, without replacing your global settings.
- **Terminal:** `nix fmt home/terminal/editors.nix` formats a specific file. Review
  `git diff` before committing. `nix flake check` runs `nixfmt --check`,
  `deadnix`, `statix`, `shellcheck`, and the repo's JSON/theme/menu checks.

`.editorconfig` keeps indentation and line endings consistent. Add settings
to the file that owns the feature; avoid repeating options across modules.
Keep comments short and explain constraints rather than restating the code.

## Recipes

Search first: `rg -i NAME ~/nixos-config ~/Projects/dotfiles`. It shows whether
the thing already exists and everywhere it is used.

| To | Do |
|---|---|
| Add an app or tool | One line in `nixos/base/packages.nix`. If it needs settings, give it a module instead |
| Add a command of your own | Copy `home/desktop/remind.nix`. Over about 15 lines, put the script in its own `.sh` file and load it with `builtins.readFile` |
| Add a background program | Copy `home/gaming/game-dnd.nix`. If it needs the desktop session, also restart it in `home/desktop/session-start.nix` |
| Add a switch | Define it in `nixos/base/options.nix`, turn it on in `nixos/hosts/desktop/configuration.nix`, wrap the module in `lib.mkIf` |
| Change a key | `home/desktop/umbriel/config.toml` and `~/Projects/dotfiles/hypr/bind.lua`. A new action also needs a name in `home/desktop/umbriel/shortcut-list.nix` |
| Replace a monitor | `nixos/hosts/desktop/displays.nix` (names from `umbriel outputs`), then size and position in `umbriel/config.toml`, `home/desktop/dotfiles.nix` and `hypr/monitor.lua`. The `ultrawide` command in `gaming.nix` and `limine-wallpaper.nix` hold sizes too |
| Change what a theme sets | `home/theming/theme-list.nix`: palette, wallpapers, window style and font. `hidden = true` takes a theme out of the menu, boot menu and thumbnails. Picking a font or style yourself is remembered for the current theme; `theme reset` undoes that |
| Star a theme | `theme fav`, or the Style menu. With two or more, the next-theme key steps through those and `theme-daily` picks one each morning |
| Change the office lights | `home/theming/office-lights.nix` for theme colors, `scripts/office-lights.py` for the times. `office-lights toggle` pauses them, `office-lights resume` takes back lights changed by hand. `theme evening` picks the sunset theme |
| Change the coding font | Run `font`. The one in `noctalia/config.toml` only applies to a new install |
| Remove an app | Search as above and clear every match. Its data stays in your home folder |

New files must be known to git (`git add`) or the build can't see them.

## House style

- **One job per file**, with a plain comment on top saying what it does. Each
  folder's `default.nix` lists its files with a short note.
- **Lists of imports are written out**, never automatic, and stay in order.
- **Switches, not host checks.** Optional things use `gav.features.*`. Nothing in
  `home/` or `nixos/` asks whether it is running on the VM.
- **A feature keeps its settings together**, including its environment variables.
- **Scripts:** `writeShellApplication`, with everything it runs in `runtimeInputs`.
  One helper file sits beside its module; several go in a folder named after it.
- **Programs by path:** `lib.getExe pkgs.foo`, or `lib.getExe' pkgs.foo "name"`.
- **Packages:** `pkgs.foo` spelled out. `with pkgs;` only for the long lists.
- **Own packages** live in `nixos/packages/` and are loaded with `pkgs.callPackage`.
- **App config stays in its own format** (TOML, Lua) when the app or its checks read
  it. Don't rewrite it in Nix.
- **Don't restate defaults**, unless the comment says why it matters.

## What becomes live

| Files | When changes take effect |
|---|---|
| NixOS and home-manager modules | After `apply` |
| Compositor and terminal dotfiles | After `apply`, which builds from the local checkout |
| Neovim files in the dotfiles checkout | Live symlink; restart Neovim |
| Zed project settings and EditorConfig | When the editor reads the project |
| Noctalia seed files | First activation only; existing runtime files are preserved |
| Plugin and app template lists in `noctalia/config.toml` | Every `apply` |
| Hyprland plugins | After rebuild and logout/login |

Edit source files in the repos, not generated links under `~/.config`.
Noctalia's writable runtime settings are an exception: changing a seed in
this repo does not overwrite an existing runtime file.

## Validate without deploying

From `~/nixos-config`, stage new files so the flake can see them, then run:

```sh
git diff --check
nix build .#nixosConfigurations.desktop.config.system.build.toplevel --no-link
nix build .#nixosConfigurations.vm.config.system.build.toplevel --no-link
nix flake check --no-write-lock-file
```

For unpushed compositor edits, add
`--override-input dotfiles path:/home/gav/Projects/dotfiles --no-write-lock-file`
to the builds and to `nix flake check`. This tests the local checkout without
refreshing the committed input. `apply` builds from the local commits too, but
doesn't run `nix flake check`, so run that yourself after changing keys or menus.

Keep one pending `cleanup/*` branch per repo. Commit there, return to clean
`main`, then run `apply` when ready. Do not reorder module imports casually:
list-valued options merge in import order.
