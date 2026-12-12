# Learn Nix on this desktop

Start with a question you can verify. Where does the Projects menu come from?

1. Open `flake.nix`. A flake names the inputs the system uses and the
   outputs it can build. `flake.lock` records the exact input versions.
2. Find `users.gav.imports`. Home Manager looks after the user's files and
   programs. Its index is `home/default.nix`. Each folder has its own index.
3. Follow `./desktop` to `home/desktop/default.nix`, then `./menu.nix`.
   A module contributes settings. The `imports` list joins modules together.
4. Open `menu-entries.nix`. The order here is the order of the sections.
   Find `menu/projects.nix`. Each entry has a name, a title and an action.
   A `when` test hides missing projects.

## Read the punctuation

`{ pkgs, lib, ... }:` introduces a function. Nix provides the package
collection as `pkgs`, helper functions as `lib` and other arguments through
the same input. The dots allow arguments this function does not use.

`let` introduces local names. The expression after `in` is the result.
Braces group named values. Square brackets hold an ordered list.
A semicolon finishes a setting. A relative path starts at the current file.

## Try a read-only exercise

In Ghostty, predict which features are on by reading
`nixos/hosts/desktop/configuration.nix`. Then compare with the evaluated settings.

```fish
cd ~/nixos-config
nix eval --json .#nixosConfigurations.desktop.config.gav.features | jq
rg -n 'battlenetAutostart' home nixos
```

The first command after changing folders shows the final values. The search
shows where one switch is defined and where the desktop reads it.

For a first package exercise, find `godot` in `nixos/base/packages.nix`.
A simple application goes in that list. A program with its own service or
settings usually belongs in a module. Check for an existing entry first.
See [editing](editing.md) for formatting and checks.
