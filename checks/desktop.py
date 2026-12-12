"""Check shared app shortcuts without starting a graphical session."""
import re
import sys
import tomllib
from pathlib import Path

root, hypr = map(Path, sys.argv[1:])
for source in root.rglob("*.py"):
    compile(source.read_bytes(), str(source), "exec")

umbriel = root / "home/desktop/umbriel"
with (umbriel / "config.toml").open("rb") as file:
    bindings = tomllib.load(file)["keybinds"]
for path in [umbriel / "games.toml", root / "nixos/features/sunshine/umbriel/stream.toml"]:
    with path.open("rb") as file:
        tomllib.load(file)


def shortcut(keys):
    parts = keys.lower().replace("super", "mod").replace(" ", "").split("+")
    if "mod" in parts and parts[-1] in {"z", "x", "c", "v"}:
        raise ValueError(f"keyd intercepts {keys}")
    return tuple(sorted(parts[:-1])), parts[-1]


# Only compare literal launches. Window actions use desktop-specific APIs.
actions = {shortcut(k): v for k, v in bindings.items()}
lua = (hypr / "bind.lua").read_text().replace('mod .. "', '"SUPER')
launches = re.findall(r'hl\.bind\("([^"]+)",\s*hl\.dsp\.exec_cmd\("([^"]+)"\)', lua)
shared = {
    "ghostty", "sysmenu", "sysmenu style", "sysmenu capture", "theme", "theme next",
    "remind", "zen-beta", "zen-beta --private-window", "luciole", "zeditor",
    "philips-input", "mullvad-exclude vesktop", "voxtype record toggle",
    "noctalia msg panel-toggle launcher", "noctalia msg screenshot-region",
    "noctalia msg panel-toggle control-center audio",
}
seen = set()
for keys, command in launches:
    if command in shared:
        if actions.get(shortcut(keys)) != "spawn " + command:
            raise ValueError(f"Shortcut mismatch for {command} at {keys}")
        seen.add(command)
if shared - seen:
    raise ValueError(f"Missing Hyprland launches: {sorted(shared - seen)}")
print(f"Verified {len(seen)} shared commands")
