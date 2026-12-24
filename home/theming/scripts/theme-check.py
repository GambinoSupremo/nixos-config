"""`theme check`: did every app get the current theme's colors? Read only.

Usage: theme-check.py <noctalia's built-in template list>
Compares each app's theme file with the accent color Noctalia wrote last.
"""

import json
import os
import re
import subprocess
import sys
import tomllib
from pathlib import Path

home = Path.home()
folders = {
    "XDG_CONFIG_HOME": home / ".config",
    "XDG_DATA_HOME": home / ".local/share",
    "XDG_STATE_HOME": home / ".local/state",
    "XDG_CACHE_HOME": home / ".cache",
}
for name, default in folders.items():
    os.environ.setdefault(name, str(default))
community = Path(os.environ["XDG_STATE_HOME"]) / "noctalia/community-templates"

live = subprocess.run(["noctalia", "msg", "config-get", "theme.templates"], capture_output=True, text=True)
if live.returncode != 0:
    sys.exit("Noctalia isn't answering, so there's nothing to compare.")
live = tomllib.loads(live.stdout)
palette = json.loads((Path(os.environ["XDG_CACHE_HOME"]) / "noctalia/desktop-palette.json").read_text())


def spellings(color):
    r, g, b = (int(color[i : i + 2], 16) for i in (1, 3, 5))
    return re.compile(rf"{color[1:]}|\b{r}\s*[, ;]\s*{g}\s*[, ;]\s*{b}\b", re.IGNORECASE)


accent, canvas = spellings(palette["accent"]), spellings(palette["canvas"])


def templates(path):
    try:
        return tomllib.loads(path.read_text()).get("templates", {})
    except FileNotFoundError:
        return {}


def outputs(entries):
    for entry in entries:
        paths = entry.get("output_path", [])
        for path in [paths] if isinstance(paths, str) else paths:
            yield Path(os.path.expandvars(os.path.expanduser(path)))


builtin = templates(Path(sys.argv[1]))
apps = {name: [builtin.get(name, {})] for name in live.get("builtin_ids", [])}
for name in live.get("community_ids", []):
    apps[name] = list(templates(community / name / "template.toml").values())
apps |= {name: [entry] for name, entry in live.get("user", {}).items()}

stale = 0
for name, entries in sorted(apps.items()):
    paths = list(outputs(entries))
    found = [path for path in paths if path.is_file()]
    if not paths:
        print(f"?  {name}: picks its own file, not checked")
    elif not found:
        stale += 1
        print(f"✗  {name}: no theme file yet ({paths[0]})")
    elif name not in live.get("community_ids", []) and len(found) < len(paths):
        # Community templates list many apps' folders, so gaps there are normal.
        stale += 1
        print(f"✗  {name}: missing {next(p for p in paths if p not in found)}")
    else:
        old = [p for p in found if not (accent.search(t := p.read_text(errors="replace")) or canvas.search(t))]
        stale += bool(old)
        print(f"✗  {name}: old colors in {old[0]}" if old else f"✓  {name}")
if stale:
    print(f"\n{stale} didn't follow. Try `noctalia msg templates-apply`, then check again.")
sys.exit(bool(stale))
