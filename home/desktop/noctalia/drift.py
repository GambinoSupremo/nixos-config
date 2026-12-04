"""noctalia-drift: show where live Noctalia settings differ from the repo copy.

Report only: never writes. Usage: noctalia-drift [path/to/config.toml]
"""

import os
import subprocess
import sys
import tomllib

# Per-monitor, per-wallpaper, screensaver-managed (idle.toml) and personal keys.
IGNORE = ("lockscreen_widgets.", "wallpaper.", "location.", "weather.", "idle.behavior.")


def flat(d, prefix=""):
    out = {}
    for k, v in d.items():
        key = f"{prefix}.{k}" if prefix else k
        if isinstance(v, dict) and v:
            out.update(flat(v, key))
        else:
            out[key] = v
    return out


def norm(v):
    # Noctalia stores some single paths as one-item lists.
    return v[0] if isinstance(v, list) and len(v) == 1 else v


def keep(key):
    return not key.startswith(IGNORE)


repo_path = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("NOCTALIA_REPO_CONFIG")
if not repo_path:
    sys.exit("Usage: noctalia-drift [path/to/config.toml]")
try:
    with open(repo_path, "rb") as f:
        repo = {k: v for k, v in flat(tomllib.load(f)).items() if keep(k)}
except (OSError, tomllib.TOMLDecodeError) as e:
    sys.exit(f"Can't read the repo config: {e}")

r = subprocess.run(
    ["noctalia", "config", "export", "merged", "--credentials", "omit"],
    capture_output=True,
    text=True,
)
if r.returncode != 0:
    sys.exit(f"Can't read live settings (is Noctalia running?): {r.stderr.strip()}")
try:
    live = {k: v for k, v in flat(tomllib.loads(r.stdout)).items() if keep(k)}
except tomllib.TOMLDecodeError as e:
    sys.exit(f"Can't parse live settings: {e}")

changed = sorted(k for k in repo.keys() & live.keys() if norm(repo[k]) != norm(live[k]))
live_only = sorted(live.keys() - repo.keys())
repo_only = sorted(repo.keys() - live.keys())

print(f"Comparing live Noctalia settings with {repo_path}")
print(f"(ignoring {', '.join(p.rstrip('.') for p in IGNORE)})\n")

if changed:
    print(f"Changed since the repo copy ({len(changed)}):")
    for k in changed:
        print(f"  {k}\n    repo: {repo[k]!r}\n    live: {live[k]!r}")
    print()
if live_only:
    print(f"Set live, not in the repo ({len(live_only)}):")
    for k in live_only:
        print(f"  {k} = {live[k]!r}")
    print()
if repo_only:
    print(f"In the repo, not live ({len(repo_only)}):")
    for k in repo_only:
        print(f"  {k} = {repo[k]!r}")
    print()

if not (changed or live_only or repo_only):
    print("No drift.")
else:
    print("Nothing was changed. Copy any keys you want to keep into the repo config.")
