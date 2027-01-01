"""What both tests need in the hidden GNOME session: text fields, a keyboard, a voice and eyes."""

import json
import os
import re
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
# The same in the middle of "They say is true."
FITS = f"They say m{SAID[1:-1]} is true."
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


# Ghost's voice bars, the dot of a message, its words, and those it has only just heard, as they
# end up on the screen.
RED, PALE, INK, FRESH = (255, 42, 34), (255, 179, 166), (245, 233, 227), (245, 110, 93)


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


LETTERS = {"\t": 0xFF09, "\n": 0xFF0D, "\x1b": 0xFF1B}


def write(text):
    for letter in text:
        for down in (True, False):
            sign = LETTERS.get(letter, ord(letter))
            call(MUTTER, keys, SESSION, "NotifyKeyboardKeysym", "(ub)", sign, down)


def place():
    """Where the window is. The bubble is called Ghost too, but it has another size."""
    ask = ["xwininfo", "-root", "-tree"]
    windows = subprocess.run(ask, capture_output=True, text=True, check=True).stdout
    found = re.search(r'"Ghost": .* 760x500\+\d+\+\d+ +\+(\d+)\+(\d+)', windows)
    at = found and (int(found[1]), int(found[2]))
    # Until GNOME has found a place for it, it is in the corner.
    return at if at != (0, 0) else None


def step(x, y):
    call(MUTTER, keys, SESSION, "NotifyPointerMotionRelative", "(dd)", float(x), float(y))
    time.sleep(0.05)


def press_mouse(down):
    time.sleep(0.15)
    call(MUTTER, keys, SESSION, "NotifyPointerButton", "(ib)", 272, down)


def click(x, y):
    """Clicks a place in Ghost's window."""
    left, top = place()
    # The mouse only knows steps, so by way of a corner where nothing opens.
    for dx, dy in ((0, 5000), (-5000, 0), (-5000, 0), (left + x - 3, top + y - 719)):
        step(dx, dy)
    # A small step, as a hand does. After one jump GNOME doesn't tell a new window of the mouse.
    step(3, 0)
    press_mouse(True)
    press_mouse(False)
    time.sleep(0.15)


def visible():
    """Whether it is on the screen: dark in the middle, where the desktop is blue."""
    left, top = place() or (0, 0)
    image = GdkPixbuf.Pixbuf.new_from_file(photograph("now.png"))
    at = (top + 250) * image.get_rowstride() + (left + 600) * image.get_n_channels()
    return left > 0 and max(image.get_pixels()[at : at + 3]) < 40


def move(dx, dy):
    """The mouse, as a hand moves it."""
    for _ in range(20):
        call(MUTTER, keys, SESSION, "NotifyPointerMotionRelative", "(dd)", dx / 20, dy / 20)


def click_screen(x, y):
    # By way of the bottom left corner. The top left one opens the overview.
    move(-4000, 4000)
    move(x, y - 719)
    time.sleep(0.2)
    for down in (True, False):
        call(MUTTER, keys, SESSION, "NotifyPointerButton", "(ib)", 0x110, down)
        time.sleep(0.05)


def asks():
    """Whether the desktop asks something: a window has the keyboard that isn't ours."""
    return helper("Where")["wm_class"] not in ("dev.ghost.Fields", "blood-ghost", None)


def answer(what, *clicks):
    """Waits for a window that isn't ours and clicks in it, measured from its top right corner."""
    if not until(asks, 15):
        return check(what, False, helper("Where"))
    time.sleep(0.5)
    window = helper("Where")
    x, y, wide, _ = window["focus"]
    for _ in range(6):  # It isn't always ready for the first click.
        for left, below in clicks:
            click_screen(x + wide - left, y + below)
            time.sleep(0.3)
        if until(lambda: helper("Where")["window"] != window["window"], 1):
            return check(what, True)
    return check(what, False, window)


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
