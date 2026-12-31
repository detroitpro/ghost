"""Runs inside the hidden GNOME session that test.sh starts: does the bubble let clicks through?"""

import os
import subprocess
import sys
import time
from pathlib import Path

from gi.repository import Gio, GLib

here = Path(__file__).parent
work, bubble = Path(sys.argv[1]), sys.argv[2]
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
MUTTER = "org.gnome.Mutter.RemoteDesktop"
SHOTS = "org.gnome.Shell.Screenshot"


def call(name, path, interface, method, signature=None, *values):
    args = GLib.Variant(signature, values) if signature else None
    reply = bus.call_sync(name, path, interface, method, args, None, 0, 10000, None)
    return reply.unpack()


mouse = call(MUTTER, "/org/gnome/Mutter/RemoteDesktop", MUTTER, "CreateSession")[0]


def send(method, signature=None, *values):
    call(MUTTER, mouse, f"{MUTTER}.Session", method, signature, *values)


def aim():
    """Puts the mouse on the middle of the bubble, or a few pixels off."""
    # By way of the bottom left corner. The top left one opens the overview.
    for dx, dy in ((-4000, 4000), (410, -387)):
        for _ in range(20):
            send("NotifyPointerMotionRelative", "(dd)", dx / 20, dy / 20)
        time.sleep(0.1)


def click():
    for down in (True, False):
        send("NotifyPointerButton", "(ib)", 0x110, down)
        time.sleep(0.05)


def key(code):
    for down in (True, False):
        send("NotifyKeyboardKeycode", "(ub)", code, down)


def picture(name):
    # GNOME takes pictures only for its own programs, so take the name of one.
    Gio.bus_own_name_on_connection(bus, "org.gnome.SettingsDaemon.MediaKeys", 0, None, None)
    file = str(work / name)
    call(SHOTS, "/org/gnome/Shell/Screenshot", SHOTS, "Screenshot", "(bbs)", True, False, file)


def heard(word, seconds=3.0):
    end = time.monotonic() + seconds
    while word not in log.read_text().split():
        if time.monotonic() > end:
            return False
        time.sleep(0.05)
    return True


def check(what, ok):
    print("ok  " if ok else "FAIL", what, "" if ok else f"(heard: {log.read_text().split()})")
    return ok


def with_bubble(*args):
    out = work / "bubble.log"
    shown = subprocess.Popen([bubble, *args], stdout=out.open("w"), stderr=subprocess.STDOUT)
    end = time.monotonic() + 10
    while "shown" not in out.read_text() and time.monotonic() < end:
        time.sleep(0.05)
    time.sleep(0.5)
    return shown


send("Start")
key(42)  # The session has no keyboard before its first key: Shift.
log = work / "below.log"
log.touch()
env = {**os.environ, "GDK_BACKEND": "wayland"}
below = subprocess.Popen([sys.executable, str(here / "below.py"), str(log)], env=env)

results = []
for _ in range(15):
    aim()
    click()
    if heard("click", 1.0):
        break
results.append(check("without a bubble, a click arrives", heard("click", 0)))

log.write_text("")
shown = with_bubble("300", "300", "8")
picture("bubble.png")
click()
results.append(check("a click on the bubble reaches the window below", heard("click")))
key(30)
results.append(check("the window below keeps the keyboard", heard("97")))
shown.wait()

log.write_text("")
shown = with_bubble("300", "300", "6", "0", "solid")
click()
results.append(check("a bubble told to take clicks takes them", not heard("click")))
shown.wait()
click()
results.append(check("once it is gone, a click arrives again", heard("click")))

below.terminate()
sys.exit(0 if all(results) else 1)
