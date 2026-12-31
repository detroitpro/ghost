"""Runs inside the hidden GNOME session that test.sh starts: dictates into real text fields."""

import json
import os
import subprocess
import sys
import time
from pathlib import Path

from gi.repository import Gio, GLib

here = Path(__file__).parent
work = Path(sys.argv[1])
program = sys.argv[2:]
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
MUTTER = "org.gnome.Mutter.RemoteDesktop"
SAID = "Many people don't think about them as dinosaurs because they have feathers and can fly."
results = []


def call(name, path, interface, method, signature=None, *values):
    args = GLib.Variant(signature, values) if signature else None
    return bus.call_sync(name, path, interface, method, args, None, 0, 10000, None).unpack()


def portal(method, *args):
    where = ("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "dev.ghost.Test")
    return call(*where, method, *args)[0]


def helper(method):
    return json.loads(
        call("dev.heka.Ghost.Desktop", "/dev/heka/Ghost/Desktop", "dev.heka.Ghost.Desktop", method)[
            0
        ]
    )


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


def press(name, down):
    return portal("Press", "(sb)", name, down)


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
    tell_fields("clear")
    tell_fields(name)
    there = until(lambda: held().get("keyboard") == name and not any(texts().values()))
    if helped:
        there = there and until(lambda: helper("Where")["text_input"])
    if not there:
        check(f"the keyboard goes to {name}", False, held())


def dictate(during=None):
    """Holds the key while the recording plays, or its start when something happens `during` it.

    Gives how it ended, and how long after the key was let go.
    """
    before = len(said())
    time.sleep(0.1)  # Down again within 50 ms of up counts as a key that is still held.
    press("dictate", True)
    if not until(lambda: len(said()) > before, 5) or said()[before] != "Listening":
        press("dictate", False)
        return said()[-1], 0
    play = subprocess.Popen(
        [
            "pacat",
            "--raw",
            "--format=s16le",
            "--rate=16000",
            "--channels=1",
            "--device=made_up",
            str(here / "../../read_try/feathers.pcm"),
        ]
    )
    if during:
        time.sleep(1.5)
        during()
        time.sleep(0.5)
        play.kill()
    play.wait()
    press("dictate", False)
    let_go = time.monotonic()
    until(ended, 15)
    return said()[-1], time.monotonic() - let_go


keys = call(MUTTER, "/org/gnome/Mutter/RemoteDesktop", MUTTER, "CreateSession")[0]
call(MUTTER, keys, f"{MUTTER}.Session", "Start")


def tap(code):
    for down in (True, False):
        call(MUTTER, keys, f"{MUTTER}.Session", "NotifyKeyboardKeycode", "(ub)", code, down)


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

log = work / "ghost.log"
log.touch()
ghost = subprocess.Popen(program, stderr=log.open("w"))
check(
    "asks for the key",
    until(lambda: "ghost-test binds dictate to F9" in portal("Seen")),
    portal("Seen"),
)

# GTK gives the first text to the wrong one of two windows that opened together, until each had the
# keyboard once.
focus("chat")
focus("text")
end, took = dictate()
check(
    "the words are in the text field, all at once",
    until(lambda: held()["text"] == SAID, 1),
    end,
    held(),
)
check("our helper wrote them", not any(s.startswith("typing") for s in portal("Seen")))
print(f"     {took:.2f} s after the key was let go")
check(
    "Escape is ours while dictating", "ghost-test.Cancel binds cancel to Escape" in portal("Seen")
)
check("and free again after", until(lambda: not press("cancel", True), 2))

focus("password")
check("the helper knows a password field", helper("Where")["text_input"]["sensitive"])
end, _ = dictate()
check("a password field gets nothing", end == "Secret" and not any(texts().values()), end, held())

focus("text")
end, _ = dictate(lambda: press("cancel", True))
check("Escape drops it", end == "Cancelled" and not any(texts().values()), end, held())

end, _ = dictate(lambda: tell_fields("password"))
check(
    "a password field that got the keyboard meanwhile gets nothing",
    end == "Secret" and not any(texts().values()),
    end,
    held(),
)

focus("text")
end, _ = dictate(lambda: tell_fields("chat"))
check(
    "nor does another window",
    not end.startswith("Written") and not any(texts().values()),
    end,
    held(),
)

subprocess.run(["gnome-extensions", "disable", "ghost-desktop@heka.dev"], check=True)
for n in (1, 2):
    focus("text", helped=False)
    end, took = dictate()
    # The app may still be taking in letters.
    check(
        "without the helper it is typed" if n == 1 else "and again",
        until(lambda: held()["text"] == SAID, 5),
        end,
        held(),
    )
    print(f"     {took:.2f} s after the key was let go")
asked = [s for s in portal("Seen") if s.startswith("typing")]
check(
    "the permission to type is remembered in the keyring",
    asked == ["typing, token none", "typing, token token-1"],
    asked,
)

ghost.terminate()
fields.terminate()
sys.exit(0 if all(results) else 1)
