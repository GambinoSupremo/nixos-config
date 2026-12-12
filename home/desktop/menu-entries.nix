# Section order in the launcher. Each file contains a parent and its rows.
builtins.concatLists [
  (import ./menu/learn.nix)
  (import ./menu/capture.nix)
  (import ./menu/projects.nix)
  (import ./menu/tools.nix)
  (import ./menu/toggle.nix)
  (import ./menu/style.nix)
  (import ./menu/setup.nix)
  (import ./menu/update.nix)
  (import ./menu/system.nix)
]
