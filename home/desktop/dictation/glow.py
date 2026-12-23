"""Light up the window being dictated into, following the microphone level."""

import json
import os
import select
import socket
import struct
import subprocess
import time

RUN = os.environ["XDG_RUNTIME_DIR"]
MIC = f"{RUN}/voxtype/audio.sock"
STATE = f"{RUN}/voxtype/state"
FRAME = struct.Struct("<Ifff")  # index, min, max, level in dB
TICK = 1 / 50


def umbriel(*args):
    return subprocess.run(["umbriel", *args], capture_output=True, text=True, check=True).stdout


def focused():
    return next((w["id"] for w in json.loads(umbriel("windows", "--json")) if w["active"]), None)


def state():
    try:
        with open(STATE) as f:
            return f.read().strip()
    except OSError:
        return "idle"


def toward(now, goal, up, down):
    step = TICK / (up if goal > now else down)
    return now + (goal - now) * min(1, step)


def glow(mic, first):
    window = focused()
    if not window:
        return
    umbriel("msg", "effect-window-set", "dictation", "--window", window)
    out = socket.socket(socket.AF_UNIX)
    out.settimeout(1)
    fade = level = busy = 0.0
    loud, buf, last = 0.0, first, time.monotonic()
    try:
        out.connect(os.environ["UMBRIEL_SOCKET"])
        while True:
            started = time.monotonic()
            while select.select([mic], [], [], 0)[0]:
                data = mic.recv(4096)
                if not data:
                    break
                buf += data
            whole = len(buf) // FRAME.size * FRAME.size
            if whole:
                last = started
                peak = max(f[3] for f in FRAME.iter_unpack(buf[:whole]))
                loud = min(1, max(0, (peak + 52) / 34))  # quiet room .. normal speech
                buf = buf[whole:]
            now = state()
            live = now == "recording" and started - last < 0.4
            if not live:
                loud = 0.0
            fade = toward(fade, 1.0 if live or now == "transcribing" else 0.0, 0.10, 0.12)
            level = toward(level, loud, 0.06, 0.22)
            busy = toward(busy, 1.0 if now == "transcribing" else 0.0, 0.08, 0.10)
            if fade < 0.01 and not live:
                return
            bands = [round(fade, 3)] * 20 + [round(level, 3)] * 24 + [round(busy, 3)] * 20
            out.sendall(json.dumps({"cmd": "effect-audio", "version": 2, "bands": bands}).encode() + b"\n")
            if b'"ok":true' not in out.recv(4096):
                return
            time.sleep(max(0, TICK - (time.monotonic() - started)))
    finally:
        out.close()
        umbriel("msg", "effect-window-reset", window)


def main():
    while True:
        try:
            with socket.socket(socket.AF_UNIX) as mic:
                mic.connect(MIC)
                # voxtype only sends while recording, so this waits at no cost.
                while data := mic.recv(4096):
                    glow(mic, data)
        except (OSError, subprocess.CalledProcessError) as e:
            print(e, flush=True)
        time.sleep(2)


if __name__ == "__main__":
    main()
