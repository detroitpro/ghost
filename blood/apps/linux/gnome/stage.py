"""What both tests need in the hidden GNOME session: text fields, a keyboard, a voice and eyes."""

import json
import os
import subprocess
import sys
import time
from pathlib import Path

from gi.repository import GdkPixbuf, Gio, GLib

here = Path(__file__).parent
work = Path(sys.argv[1])
log = work / "ghost.log"
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
MUTTER = "org.gnome.Mutter.RemoteDesktop"
SESSION = f"{MUTTER}.Session"
SAID = "Many people don't think about them as dinosaurs because they have feathers and can fly."
PLAY = ["pacat", "--raw", "--format=s16le", "--rate=16000", "--channels=1", "--device=made_up"]
PLAY.append(str(here / "../../read_try/feathers.pcm"))
results = []


def call(name, path, interface, method, signature=None, *values):
    args = GLib.Variant(signature, values) if signature else None
    return bus.call_sync(name, path, interface, method, args, None, 0, 10000, None).unpack()


def helper(method):
    return json.loads(
        call("app.heyghost.Helper", "/app/heyghost/Helper", "app.heyghost.Helper", method)[0]
    )


def portal(method, *args):
    """Asks the stand-in for the desktop's portal."""
    where = ("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "dev.ghost.Test")
    return (call(*where, method, *args) or [None])[0]


def until(what, seconds=10.0):
    end = time.monotonic() + seconds
    while not what():
        if time.monotonic() > end:
            return False
        time.sleep(0.05)
    return True


def check(what, ok, *facts):
    print("ok  " if ok else "FAIL", what, *([] if ok else facts), flush=True)
    results.append(ok)


def said():
    """The program's own words: moods and how each dictation ended."""
    return [line.partition(".")[2] or line for line in log.read_text().splitlines()]


def ended():
    return said() and said()[-1].split()[0] in (
        "Written",
        "Copied",
        "NothingHeard",
        "Cancelled",
        "Secret",
        "Failed",
    )


def held():
    return json.loads(fields_file.read_text())


def texts():
    return {name: text for name, text in held().items() if name != "keyboard"}


def tell_fields(name):
    fields.stdin.write(name + "\n")
    fields.stdin.flush()


def focus(name, helped=True):
    """Empties the fields and gives `name` the keyboard. Waits until the app and GNOME both know."""
    for _ in range(4):
        tell_fields("clear")
        tell_fields(name)
        there = until(lambda: held().get("keyboard") == name and not any(texts().values()), 3)
        if there and (not helped or until(lambda: helper("Where")["text_input"], 2)):
            return
        # After a quick change of windows GTK may forget to tell GNOME about the field. Click again.
        tell_fields("password" if name == "text" else "text")
        time.sleep(0.3)
    check(f"the keyboard goes to {name}", False, held())


keys = call(MUTTER, "/org/gnome/Mutter/RemoteDesktop", MUTTER, "CreateSession")[0]
call(MUTTER, keys, SESSION, "Start")


def hold(code, down):
    call(MUTTER, keys, SESSION, "NotifyKeyboardKeycode", "(ub)", code, down)


def tap(code):
    for down in (True, False):
        hold(code, down)


def paste():
    """Ctrl+V, for real."""
    for code, down in ((29, True), (47, True), (47, False), (29, False)):
        hold(code, down)


def photograph(name):
    """Takes a picture of both screens."""
    # GNOME does that only for its own programs, so take the name of one.
    Gio.bus_own_name_on_connection(bus, "org.gnome.SettingsDaemon.MediaKeys", 0, None, None)
    shots, file = "org.gnome.Shell.Screenshot", str(work / name)
    call(shots, "/org/gnome/Shell/Screenshot", shots, "Screenshot", "(bbs)", True, False, file)
    return file


# Ghost's voice bars, the dot of a message, and its words, as they end up on the screen.
RED, PALE, INK = (255, 42, 34), (255, 179, 166), (245, 233, 227)


def below_cursor(colour, cursor=None):
    """Takes a picture of the desktop, and counts the pixels of a colour below the text cursor.

    `cursor` is another place to look below.
    """
    x, y, high = cursor or helper("Where")["caret"]
    image = GdkPixbuf.Pixbuf.new_from_file(photograph("bubble.png"))
    data, line, step = image.get_pixels(), image.get_rowstride(), image.get_n_channels()
    count = 0
    for row in range(y + high, y + high + 100):
        for column in range(max(x - 30, 0), x + 420):
            at = row * line + column * step
            count += all(abs(a - b) < 12 for a, b in zip(data[at : at + 3], colour, strict=True))
    return count


tap(42)  # The session has no keyboard before its first key: Shift.
fields_file = work / "fields.json"
fields = subprocess.Popen(
    [sys.executable, str(here / "fields.py"), str(fields_file)],
    stdin=subprocess.PIPE,
    text=True,
    env={**os.environ, "GDK_BACKEND": "wayland"},
)
# The last window to open gets the keyboard.
until(lambda: fields_file.exists() and held().get("keyboard") == "chat")
if helper("Where")["overview"]:
    tap(125)  # Super
check("the overview is closed", until(lambda: not helper("Where")["overview"]))


def start():
    """Starts Ghost the way test.sh says."""
    log.touch()
    return subprocess.Popen(sys.argv[2:], stderr=log.open("w"), start_new_session=True)


def done(*programs):
    for program in (*programs, fields):
        program.terminate()
    sys.exit(0 if all(results) else 1)
