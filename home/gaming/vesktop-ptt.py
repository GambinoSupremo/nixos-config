#!@python3@/bin/python3 -I
import fcntl, os, struct, subprocess, sys, time

if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
    sys.exit(0)

EV_KEY = 1
PTT_CODES = {82, 70}  # KEY_KP0 (keyd Caps Lock), KEY_SCROLLLOCK
EVIOCGNAME_256 = 0x81004506
EVENT_FMT = "qqHHi"
EVENT_SIZE = struct.calcsize(EVENT_FMT)
MIC = "@mic@"

def find_keyd():
    for name in sorted(os.listdir("/dev/input")):
        if not name.startswith("event"):
            continue
        path = f"/dev/input/{name}"
        try:
            fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
            try:
                buf = bytearray(256)
                fcntl.ioctl(fd, EVIOCGNAME_256, buf)
                dev = buf.split(b"\0", 1)[0].decode("utf-8", "replace")
            finally:
                os.close(fd)
            if dev == "keyd virtual keyboard":
                return path
        except OSError:
            pass
    return None

held = set()
while True:
    path = find_keyd()
    if not path:
        time.sleep(2)
        continue
    try:
        fd = os.open(path, os.O_RDONLY)
    except OSError:
        time.sleep(2)
        continue
    try:
        while True:
            data = os.read(fd, EVENT_SIZE)
            if len(data) != EVENT_SIZE:
                break
            _, _, etype, code, val = struct.unpack(EVENT_FMT, data)
            if etype != EV_KEY or code not in PTT_CODES:
                continue
            if val == 1:
                was_empty = not held
                held.add(code)
                if was_empty:
                    subprocess.run([MIC, "mute"], check=False)
            elif val == 0 and code in held:
                held.discard(code)
                if not held:
                    subprocess.run([MIC, "unmute"], check=False)
    except OSError:
        pass
    finally:
        os.close(fd)
        if held:
            held.clear()
            subprocess.run([MIC, "unmute"], check=False)
    time.sleep(1)
