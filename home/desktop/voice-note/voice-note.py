"""Record a voice note for the journal. One key starts it, the same key saves it.

voice-note toggle [--reply]   start, or stop and save
voice-note cancel             stop and throw it away
voice-note send               send everything still waiting (a timer runs this)
voice-note status             recording or idle, and how many are waiting
"""
import fcntl
import hashlib
import json
import os
import secrets
import signal
import subprocess
import sys
import time
import urllib.error
import urllib.request
import wave
from datetime import datetime
from pathlib import Path

HOME = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / "voice-note"
CONF = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "voice-note"
RUN = Path(os.environ["XDG_RUNTIME_DIR"]) / "voice-note"
RAW, OUTBOX, SENT = HOME / "recording", HOME / "outbox", HOME / "sent"
RECORD = os.environ.get("VOICE_NOTE_RECORDER", "pw-record").split()
RATE = 16000
MIN_SECONDS, MAX_SECONDS = 0.5, 30 * 60
SENT_DAYS = 30


def notify(text, *extra):
    cmd = ["notify-send", "-a", "Voice note", "-h", "string:x-canonical-private-synchronous:voice-note",
           *extra, "Voice note", text]
    try:
        return subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    except OSError:
        return None


def has_mic():
    try:
        dump = json.loads(subprocess.run(["pw-dump"], capture_output=True, timeout=5).stdout)
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return False
    return any(((n.get("info") or {}).get("props") or {}).get("media.class") == "Audio/Source" for n in dump)


def finish(raw):
    """Turn raw samples into a wav in the outbox. False (and no entry) if nothing was heard."""
    data = raw.read_bytes()
    data = data[:len(data) // 2 * 2]
    if len(data) < MIN_SECONDS * RATE * 2 or not any(data):
        raw.unlink()  # too short to hold a word, or pure digital silence
        return False
    target = OUTBOX / (raw.stem + ".wav")
    part = OUTBOX / (raw.stem + ".part")
    with open(part, "wb") as f:
        with wave.open(f, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(data)
        f.flush()
        os.fsync(f.fileno())
    os.replace(part, target)
    fd = os.open(OUTBOX, os.O_RDONLY)
    os.fsync(fd)
    os.close(fd)
    raw.unlink()
    return True


def recover():
    """Keep what a crash or power cut left behind. Only runs while holding the recording lock."""
    return sum(finish(raw) for raw in sorted(RAW.glob("*.raw")))


def record(lock, reply):
    recover()
    if not has_mic():
        notify("No microphone found. Nothing was recorded.", "-u", "critical")
        return 1
    # The name is the recording's ID and capture time. It never changes, however often it is sent.
    name = f"{datetime.now().astimezone():%Y-%m-%dT%H%M%S%z}_{secrets.token_hex(6)}{'-reply' if reply else ''}"
    raw = RAW / f"{name}.raw"
    stop = []
    signal.signal(signal.SIGUSR1, lambda *_: stop.append("save"))
    signal.signal(signal.SIGTERM, lambda *_: stop.append("save"))
    signal.signal(signal.SIGUSR2, lambda *_: stop.append("cancel"))
    with open(raw, "wb") as f:
        try:
            rec = subprocess.Popen([*RECORD, "--raw", "--rate", str(RATE), "--channels", "1", "--format", "s16", "-"],
                                   stdout=f, stderr=subprocess.DEVNULL)
        except OSError:
            raw.unlink()
            notify("The recorder could not start.", "-u", "critical")
            return 1
        lock.seek(0)
        lock.truncate()
        lock.write(str(os.getpid()))
        lock.flush()
        (RUN / "state").write_text("recording")
        bubble = notify("● Recording. Press the key again to save.", "-t", "0", "-A", "cancel=Throw away")
        end = time.monotonic() + MAX_SECONDS
        try:
            while not stop and rec.poll() is None and time.monotonic() < end:
                if bubble and bubble.poll() is not None:
                    if bubble.stdout.read().strip() == "cancel":
                        stop.append("cancel")
                    bubble = None
                time.sleep(0.1)
        finally:
            (RUN / "state").write_text("idle")
            lock.seek(0)
            lock.truncate()
            lock.flush()
            if rec.poll() is None:
                rec.send_signal(signal.SIGINT)
                try:
                    rec.wait(3)
                except subprocess.TimeoutExpired:
                    rec.kill()
                    rec.wait()
            if bubble:
                bubble.terminate()
    if stop[:1] == ["cancel"]:
        raw.unlink()
        notify("Thrown away.", "-t", "2000")
        return 0
    if not finish(raw):
        notify("Nothing was heard, so nothing was saved.", "-t", "5000")
        return 1
    notify("Saved." if stop else "Recording stopped by itself. Saved what was heard.", "-t", "2000")
    return None


def start_or_stop(action, reply=False):
    lock = open(RUN / "lock", "a+")
    for _ in range(20):
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            lock.seek(0)
            if pid := lock.read().strip():
                os.kill(int(pid), signal.SIGUSR2 if action == "cancel" else signal.SIGUSR1)
                return 0
            time.sleep(0.1)  # just starting, or just saving
            continue
        if action == "cancel":
            return 0
        result = record(lock, reply)
        lock.close()
        if result is None:
            send()  # best effort now; the timer retries
            return 0
        return result
    return 1


def send():
    """Offer every waiting recording to Lifelog. A copy leaves the outbox only once it is stored there."""
    with open(RUN / "send-lock", "w") as one:
        try:
            fcntl.flock(one, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return 0
        waiting = sorted(OUTBOX.glob("*.wav"))
        try:
            url, token = ((CONF / f).read_text().strip() for f in ("url", "token"))
        except OSError:
            if waiting:
                print(f"{len(waiting)} waiting; {CONF}/url and token are not set up yet")
            return 0
        opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
        problems = 0
        for path in waiting:
            data = path.read_bytes()
            req = urllib.request.Request(f"{url.rstrip('/')}/{path.name}", data, {
                "Authorization": f"Bearer {token}", "Content-Type": "audio/wav"})
            try:
                with opener.open(req, timeout=60) as r:
                    answer = r.read(200).decode(errors="replace").strip()
            except urllib.error.HTTPError as e:
                print(f"{path.name}: refused ({e.code}), kept here")
                problems += 1
                continue
            except OSError as e:
                print(f"Lifelog can't be reached ({type(e).__name__}); {len(waiting)} waiting")
                return 0
            if answer == f"saved {hashlib.sha256(data).hexdigest()}":
                os.replace(path, SENT / path.name)
                os.utime(SENT / path.name)
            else:
                print(f"{path.name}: unclear answer, kept here")
                problems += 1
        for old in SENT.glob("*.wav"):
            if old.stat().st_mtime < time.time() - SENT_DAYS * 86400:
                old.unlink()  # Lifelog confirmed its own copy a month ago
        return 1 if problems else 0


def main(argv):
    for d in (RAW, OUTBOX, SENT, RUN):
        d.mkdir(parents=True, exist_ok=True, mode=0o700)
    cmd = argv[1] if len(argv) > 1 else ""
    if cmd in ("toggle", "cancel"):
        return start_or_stop(cmd, "--reply" in argv)
    if cmd == "send":
        with open(RUN / "lock", "a+") as lock:
            try:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                recover()
            except BlockingIOError:
                pass  # recording right now
        return send()
    if cmd == "status":
        state = RUN / "state"
        print(state.read_text() if state.exists() else "idle", f"· {len(list(OUTBOX.glob('*.wav')))} waiting")
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
