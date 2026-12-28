"""Sync the plugins and app templates declared in Nix into the running Noctalia.

Usage: sync.py <noctalia> <systemctl> <data.json> <plugin folder> <stamp file>
Exits 1 if anything failed, so the next apply tries again.
"""

import json
import os
import subprocess
import sys
import time
import tomllib
from pathlib import Path

noctalia, systemctl, data, plugin_dir, stamp = sys.argv[1:]
want = json.loads(Path(data).read_text())
plugin_dir, stamp = Path(plugin_dir), Path(stamp)
pending = stamp.with_name(stamp.name + ".pending")
failures = []

# Activation can run outside the desktop session; find the display ourselves.
runtime = os.environ.setdefault("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")
if not os.environ.get("WAYLAND_DISPLAY"):
    for socket in sorted(Path(runtime).glob("wayland-*")):
        if socket.is_socket():
            os.environ["WAYLAND_DISPLAY"] = socket.name
            break


def msg(*args):
    return subprocess.run([noctalia, "msg", *args], capture_output=True, text=True)


def change(*args):
    result = msg(*args)
    if result.returncode != 0:
        failures.append(f"{' '.join(args)}: {(result.stderr or result.stdout).strip()}")


def running():
    return msg("config-get", "plugins.enabled").returncode == 0


def get(key):
    result = msg("config-get", key)
    text = result.stdout.strip()
    if result.returncode != 0 or not text:
        return None
    # Lists and strings come back bare, tables as TOML.
    for candidate, pick in ((f"v = {text}", lambda d: d["v"]), (text, lambda d: d)):
        try:
            return pick(tomllib.loads(candidate))
        except tomllib.TOMLDecodeError:
            pass
    return None


def quote(text):
    return f"'{text}'" if "'" not in text else json.dumps(text)


def quote_list(items):
    return "[ " + ", ".join(map(quote, items)) + " ]"


def restart_for_new_plugins():
    """Plugin code stays in memory, so new code needs a restart."""
    if not plugin_dir.is_dir():
        return
    targets = "".join(f"{p.name}={p.resolve()}\n" for p in sorted(plugin_dir.iterdir()))
    changed = stamp.exists() and stamp.read_text() != targets
    active = subprocess.run([systemctl, "--user", "is-active", "-q", "noctalia.service"]).returncode == 0
    if changed and active:
        if subprocess.run([systemctl, "--user", "restart", "noctalia.service"]).returncode != 0:
            failures.append("noctalia.service didn't restart")
            return
        for _ in range(20):
            if running():
                break
            time.sleep(0.5)
        else:
            failures.append("Noctalia didn't answer after its restart")
            return
    stamp.parent.mkdir(parents=True, exist_ok=True)
    stamp.write_text(targets)


def sync_plugins():
    enabled = get("plugins.enabled") or []
    for plugin in want["plugins"]:
        if plugin not in enabled:
            change("plugins", "enable", plugin)


def sync_clipboard_editor():
    key = "shell.clipboard_image_action_command"
    # Only fill in an empty setting; one picked by hand stays.
    if get(key) == "":
        change("config-set", key, quote(want["clipboardEditor"]))


def sync_templates():
    changed = False
    pending.parent.mkdir(parents=True, exist_ok=True)
    for key, field in (("builtin_ids", "builtinTemplates"), ("community_ids", "communityTemplates")):
        key = f"theme.templates.{key}"
        current = get(key)
        if current is not None and sorted(current) != sorted(want[field]):
            change("config-set", key, quote_list(want[field]))
            changed = True

    live = get("theme.templates.user")
    live = live if isinstance(live, dict) else {}
    for name, template in want["userTemplates"].items():
        current = live.get(name) or {}
        key = f"theme.templates.user.{name}"
        output = current.get("output_path")
        output = [output] if isinstance(output, str) else output
        if current.get("input_path") != template["input_path"]:
            change("config-set", f"{key}.input_path", quote(template["input_path"]))
            changed = True
        if output != [template["output_path"]]:
            change("config-set", f"{key}.output_path", quote_list([template["output_path"]]))
            changed = True
        if current.get("post_hook", "") != template["post_hook"]:
            change("config-set", f"{key}.post_hook", quote(template["post_hook"]))
            changed = True
    # Remembered until it works, since the settings will already match next time.
    if changed:
        pending.touch()
    if pending.exists():
        before = len(failures)
        change("templates-apply")
        if len(failures) == before:
            pending.unlink()


restart_for_new_plugins()
# Not running (first install, or applying from a console): nothing live to sync.
if running():
    sync_plugins()
    sync_clipboard_editor()
    sync_templates()
for failure in failures:
    print(f"noctalia sync: {failure}", file=sys.stderr)
sys.exit(bool(failures))
