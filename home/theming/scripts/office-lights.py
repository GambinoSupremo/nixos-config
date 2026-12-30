#!@python3@/bin/python3 -I
"""Office Hue lights: work light by day, theme colors from sunset, low amber at night.

Usage: office-lights [run|resume|toggle|state]. Bridge address and key come from
~/.openhue/config.yaml. Lights that are off, or changed by hand, are left alone.
"""

import colorsys
import hashlib
import http.client
import json
import os
import ssl
import subprocess
import sys
import time
from datetime import datetime, timedelta
from itertools import pairwise
from pathlib import Path

STATE = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state")
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache")
DIR = STATE / "office-lights"
CONFIG = Path.home() / ".openhue/config.yaml"
SETTINGS = json.loads("""@settings@""")
ACCENT_LIGHT = SETTINGS["accent"]

# Minutes after midnight, color temperature in kelvin, brightness in percent.
DAY = [(330, 2200, 20), (360, 2700, 40), (510, 3500, 70), (600, 4600, 100), (840, 4600, 100), (900, 3800, 80)]
NIGHT = (2200, 20)
WIND_DOWN, BEDTIME = 20 * 60 + 30, 21 * 60 + 30
EVENING_BRIGHTNESS = 60


def read(path, default=""):
    try:
        return path.read_text().strip()
    except OSError:
        return default


def day_key(now):
    return (now - timedelta(hours=5)).strftime("%F")


def phase_of(minute, sunset):
    if minute < DAY[0][0] or minute >= BEDTIME:
        return "night"
    return "evening" if minute >= min(sunset, WIND_DOWN) else "day"


def wake_phase(now, wake):
    """Whether the Hue app's own wake-up fade is "running" or "done" today."""
    minute = now.hour * 60 + now.minute
    todays = [w for w in wake if now.strftime("%A").lower() in w["days"]]
    if any(w["start"] <= minute <= w["end"] for w in todays):
        return "running"
    return "done" if any(minute > w["end"] for w in todays) else None


def evening_brightness(minute):
    """Steady until the wind-down, then dimming to the night level by bedtime."""
    f = max(0, minute - WIND_DOWN) / (BEDTIME - WIND_DOWN)
    return EVENING_BRIGHTNESS + (NIGHT[1] - EVENING_BRIGHTNESS) * f


def day_light(minute):
    for (m0, k0, b0), (m1, k1, b1) in pairwise(DAY):
        if minute < m1:
            f = (minute - m0) / (m1 - m0)
            return k0 + (k1 - k0) * f, b0 + (b1 - b0) * f
    return DAY[-1][1:]


def xy(color, saturation):
    """Hex color to Hue's xy, with the saturation raised so bulbs don't look white."""
    r, g, b = (int(color.lstrip("#")[i : i + 2], 16) / 255 for i in (0, 2, 4))
    h, s, _ = colorsys.rgb_to_hsv(r, g, b)
    r, g, b = (
        c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
        for c in colorsys.hsv_to_rgb(h, max(s, saturation), 1)
    )
    x = 0.4124 * r + 0.3576 * g + 0.1805 * b
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = 0.0193 * r + 0.1192 * g + 0.9505 * b
    return [round(x / (x + y + z), 4), round(y / (x + y + z), 4)]


def theme_colors(theme, accent):
    """Tuned colors, or neighbors of the accent color. None for a gray theme."""
    tuned = SETTINGS["themes"].get(theme)
    if tuned:
        return {name: xy(c, tuned["saturation"]) for name, c in tuned["colors"].items()}
    r, g, b = (int(accent.lstrip("#")[i : i + 2], 16) / 255 for i in (0, 2, 4))
    h, s, _ = colorsys.rgb_to_hsv(r, g, b)
    if s < 0.12:
        return None
    colors = {}
    for name, turn in SETTINGS["turns"].items():
        rgb = colorsys.hsv_to_rgb((h + turn / 360) % 1, s, 1)
        colors[name] = xy("".join(f"{round(c * 255):02x}" for c in rgb), 0.55)
    return colors


def targets(minute, sunset, theme, accent):
    phase = phase_of(minute, sunset)
    minute -= minute % 5
    colors = theme_colors(theme, accent)
    kelvin, bri = {"night": NIGHT, "evening": (2700, evening_brightness(minute))}.get(phase) or day_light(minute)
    white = {"mirek": round(1e6 / kelvin), "bri": round(bri)}
    result = {}
    for name in SETTINGS["turns"]:
        tinted = phase == "evening" or (phase == "day" and name == ACCENT_LIGHT)
        result[name] = {"xy": colors[name], "bri": round(bri)} if tinted and colors else white
    return phase, result


def matches(light, sent):
    if abs(light["dimming"]["brightness"] - sent["bri"]) > 3:
        return False
    if "mirek" in sent:
        mirek = (light.get("color_temperature") or {}).get("mirek")
        return mirek is not None and abs(mirek - sent["mirek"]) <= 5
    c = light["color"]["xy"]
    return abs(c["x"] - sent["xy"][0]) <= 0.02 and abs(c["y"] - sent["xy"][1]) <= 0.02


def power_on_default(light):
    """What a bulb shows after its wall switch or plug was off."""
    mirek = (light.get("color_temperature") or {}).get("mirek")
    return mirek == 366 and light["dimming"]["brightness"] >= 99.5


class Bridge:
    def __init__(self):
        lines = [line.split(":", 1) for line in CONFIG.read_text().splitlines() if ":" in line]
        config = {k.strip(): v.strip().strip("\"'") for k, v in lines}
        self.host, self.key = config["bridge"], config["key"]

    def call(self, method, path, body=None):
        # Self-signed, so remember its certificate and never send the key to another.
        conn = http.client.HTTPSConnection(self.host, timeout=6, context=ssl._create_unverified_context())
        try:
            conn.connect()
            seen = hashlib.sha256(conn.sock.getpeercert(True)).hexdigest()
            pin = DIR / "bridge-cert"
            if not read(pin):
                pin.write_text(seen)
            elif read(pin) != seen:
                raise OSError(f"bridge certificate changed; if that is expected, delete {pin}")
            conn.request(method, f"/clip/v2/resource/{path}", json.dumps(body) if body else None, {"hue-application-key": self.key})
            reply = json.loads(conn.getresponse().read())
        finally:
            conn.close()
        if reply.get("errors"):
            raise OSError(f"bridge: {reply['errors'][0].get('description')}")
        return reply["data"]

    def lights(self):
        room = next((r for r in self.call("GET", "room") if r["metadata"]["name"] == SETTINGS["room"]), None)
        if not room:
            raise OSError(f"no Hue room called {SETTINGS['room']}")
        devices = {c["rid"] for c in room["children"]}
        return {
            light["metadata"]["name"]: light
            for light in self.call("GET", "light")
            if light["owner"]["rid"] in devices and light["metadata"]["name"] in SETTINGS["turns"]
        }

    def sunset(self):
        return self.call("GET", "geolocation")[0]["sun_today"]["sunset_time"][:5]

    def wake(self):
        """Enabled wake-up automations for this room, in minutes after midnight."""
        room = next(r["id"] for r in self.call("GET", "room") if r["metadata"]["name"] == SETTINGS["room"])
        found = []
        for item in self.call("GET", "behavior_instance"):
            config = item["configuration"]
            if not item["enabled"] or "fade_in_duration" not in config:
                continue
            at = config["when"]["time_point"].get("time")
            if at and any(w["group"]["rid"] == room for w in config["where"]):
                end = at["hour"] * 60 + at["minute"]
                start = end - config["fade_in_duration"]["seconds"] // 60
                found.append({"days": config["when"].get("recurrence_days", []), "start": start, "end": end})
        return found

    def set(self, light, want, seconds):
        body = {"dimming": {"brightness": want["bri"]}, "dynamics": {"duration": int(seconds * 1000)}}
        if "mirek" in want:
            body["color_temperature"] = {"mirek": want["mirek"]}
        else:
            body["color"] = {"xy": dict(zip("xy", want["xy"]))}
        self.call("PUT", f"light/{light['id']}", body)


class Keeper:
    """Remembers what each light was told, to notice changes made by hand."""

    def __init__(self, bridge, state=None):
        self.bridge = bridge
        state = state or {}
        self.sent = state.get("sent", {})
        self.hands_off = state.get("hands_off", {})
        self.look = state.get("look")
        self.settled = {}
        self.first_fade = 2

    def adopt(self):
        """Take every light back gently, whatever it shows now."""
        self.sent, self.hands_off, self.first_fade = {}, {}, 60

    def state(self):
        return {"sent": self.sent, "hands_off": self.hands_off, "look": self.look}

    def update(self, today, look, want, clock):
        """look is [phase, theme, accent]; its change decides how fast to fade."""
        for name, light in self.bridge.lights().items():
            if self.hands_off.get(name) == today or not light["on"]["on"]:
                continue
            self.hands_off.pop(name, None)
            sent, target = self.sent.get(name), want[name]
            fade = 60
            if sent and clock >= self.settled.get(name, 0) and not matches(light, sent):
                if not power_on_default(light):
                    self.hands_off[name] = today
                    self.sent.pop(name)
                    continue
                sent = None
            if sent == target:
                continue
            if not sent:
                fade = self.first_fade
            elif self.look and self.look[0] != look[0]:
                fade = 120
            elif self.look != look:
                fade = 2
            self.bridge.set(light, target, fade)
            self.sent[name] = target
            self.settled[name] = clock + fade + 10
        self.look = look
        self.first_fade = 2


def fullscreen():
    """Any fullscreen window but the screensaver."""
    if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        command, app = ["@hyprctl@", "clients", "-j"], "class"
    elif "@umbriel@" and os.environ.get("UMBRIEL_SOCKET"):
        command, app = ["@umbriel@", "windows", "--json"], "app_id"
    else:
        return False
    try:
        windows = json.loads(subprocess.run(command, check=False, capture_output=True, text=True, timeout=5).stdout)
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return False
    return any(w.get("fullscreen") and "screensaver" not in (w.get(app) or "") for w in windows)


def run():
    DIR.mkdir(parents=True, exist_ok=True)
    state_file = DIR / "state.json"
    saved = json.loads(read(state_file) or "{}")
    keeper = Keeper(Bridge(), saved)
    sunset = saved.get("sunset", "18:00")
    wake, woke = saved.get("wake", []), saved.get("woke")
    sunset_check = lights_check = theme_check = 0
    last = complaint = None
    while True:
        now, clock = datetime.now(), time.monotonic()
        try:
            if clock >= sunset_check:
                sunset_check = clock + 300
                sunset = keeper.bridge.sunset()
                wake = keeper.bridge.wake()
                sunset_check = clock + 3600
        except (OSError, ValueError, http.client.HTTPException, LookupError) as e:
            complaint = complain(complaint, e)
        minute = now.hour * 60 + now.minute
        sunset_minute = int(sunset[:2]) * 60 + int(sunset[3:])
        evening = minute >= sunset_minute or now.hour < 5
        due = evening and not (STATE / "theme-daily-off").exists()
        if due and clock >= theme_check and read(STATE / "theme-evening-last") != day_key(now):
            theme_check = clock + 60
            if not fullscreen():
                subprocess.run(["@systemctl@", "--user", "start", "theme-evening.service"], check=False)
        if (DIR / "resume").exists():
            (DIR / "resume").unlink()
            keeper = Keeper(keeper.bridge)
            last = None
        waking = wake_phase(now, wake)
        if waking == "done" and woke != day_key(now):
            woke = day_key(now)
            keeper.adopt()
            last = None
        if not (DIR / "off").exists() and waking != "running":
            theme = read(STATE / "theme-current", "Wallpaper")
            try:
                accent = json.loads(read(CACHE / "noctalia/desktop-palette.json"))["accent"]
            except (ValueError, LookupError):
                accent = "#ffffff"
            phase, want = targets(minute, sunset_minute, theme, accent)
            look = [phase, theme, accent]
            if (look, want) != last or clock >= lights_check:
                lights_check = clock + 15
                try:
                    keeper.update(day_key(now), look, want, clock)
                    last, complaint = (look, want), None
                except (OSError, ValueError, http.client.HTTPException, LookupError) as e:
                    last = (look, want)
                    complaint = complain(complaint, e)
                new = json.dumps(keeper.state() | {"sunset": sunset, "wake": wake, "woke": woke})
                if new != read(state_file):
                    tmp = state_file.with_suffix(".tmp")
                    tmp.write_text(new)
                    tmp.replace(state_file)
        time.sleep(2)


def complain(before, error):
    """Log each problem once, not every few seconds."""
    if str(error) != before:
        print(error, file=sys.stderr, flush=True)
    return str(error)


def main():
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    off = DIR / "off"
    if command == "run":
        run()
    elif command == "state":
        sys.exit(off.exists())
    elif command in ("resume", "toggle"):
        DIR.mkdir(parents=True, exist_ok=True)
        if command == "toggle" and not off.exists():
            off.touch()
            return print("Office lights: left as they are.")
        off.unlink(missing_ok=True)
        (DIR / "resume").touch()
        print("Office lights: back on schedule.")
    else:
        sys.exit("usage: office-lights resume|toggle|state")


if __name__ == "__main__":
    main()
