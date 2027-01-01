"""Runs inside the hidden GNOME session that `test.sh window` starts.

Uses Ghost's own window with a real keyboard and a real mouse.
"""

import json
import re
import subprocess
import sys
import time
from pathlib import Path

from gi.repository import GdkPixbuf
from stage import (
    MUTTER,
    PLAY,
    SESSION,
    call,
    check,
    done,
    ended,
    focus,
    held,
    hold,
    keys,
    paste,
    photograph,
    portal,
    said,
    start,
    tap,
    tell_fields,
    until,
    work,
)

LETTERS = {"\t": 0xFF09, "\n": 0xFF0D, "\x1b": 0xFF1B}
log = work / "window.log"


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
    """Clicks a place in the window."""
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


def open_window():
    program = [sys.argv[2], "window", "--app", "ghost-test"]
    return subprocess.Popen(program, stderr=log.open("a"))


def taste():
    file = work / "home/.config/ghost/taste.json"
    return json.loads(file.read_text()) if file.exists() else {}


def keyboard(steps):
    """Super and space: to the Russian or Ukrainian one, or back. The last one used comes first."""
    hold(125, True)
    for _ in range(steps):
        time.sleep(0.15)
        tap(57)
    time.sleep(0.3)
    hold(125, False)
    time.sleep(0.5)


WORDS, LANGUAGE, HISTORY, SWITCHES = (60, 175), (60, 209), (60, 243), (60, 277)

ghost = start()
key = work / "run/ghost-test.key"
check("Ghost writes down its key", until(lambda: key.exists() and key.read_text() == "Press F9"))
# Each window has to have the keyboard once, or GTK gives the first text to the wrong one.
focus("chat")
focus("text")
portal("Press", "(sb)", "dictate", True)
until(lambda: said()[-1:] == ["Listening"], 3)
subprocess.run(PLAY, check=True)
portal("Press", "(sb)", "dictate", False)
until(ended, 15)
until(lambda: held()["text"], 3)
heard = held()["text"]
check("something was said", heard.startswith("Many people"), heard)

window = open_window()
check("the window opens", until(visible), log.read_text())
click(290, 140)
write("Nosferatu ")
keyboard(1)
for code in (39, 18, 19):
    tap(code)
keyboard(2)
tap(40)
keyboard(2)
write("\tnose for a two\n")
names = [{"term": "Nosferatu жукє", "sounds_like": ["nose for a two"]}]
check("a name is kept", until(lambda: taste().get("dictionary") == names, 3), taste())
mode = (work / "home/.config/ghost/taste.json").stat().st_mode & 0o777
check("for this user alone", mode == 0o600, oct(mode))

click(*HISTORY)
write("feathers")
time.sleep(0.3)
photograph("history.png")
click(400, 160)
tell_fields("clear")
# Alt+Tab, back to the text field.
hold(56, True)
tap(15)
hold(56, False)
until(lambda: held().get("keyboard") == "text", 3)
paste()
check("what was said is found and copied", until(lambda: held()["text"] == heard, 3), held())

click(*WORDS)
click(290, 263)
write("dino\t")
paste()
time.sleep(0.3)
write("\n")
long = [{"say": "dino", "write": heard, "enabled": True}]
check("and pasted into the window", until(lambda: taste().get("snippets") == long, 3), taste())
portal("Rebind", "(ss)", "dictate", "F8")
check("another key is written down", until(lambda: key.read_text() == "Press F8", 3))
click(290, 263)
photograph("words.png")

click(*LANGUAGE)
# German isn't here yet. GitHub is made up, and slow enough to see how far it is.
click(290, 181)
until(lambda: (work / "home/.local/share/ghost/tongues/fr-de.tzf.part").exists(), 5)
time.sleep(0.6)
photograph("fetching.png")
check("another language is fetched and used", until(lambda: taste()["tongue"] == "de", 30), taste())
binds = sum("binds dictate" in line for line in portal("Seen"))
# Ghost is still starting again for German.
click(290, 275)
check("or used at once, if it is here", until(lambda: taste()["tongue"] == "ru", 5), taste())
time.sleep(0.5)
photograph("language.png")
tell_fields("clear")
hold(56, True)
tap(15)
hold(56, False)
until(lambda: held().get("keyboard") == "text", 3)
again = until(lambda: sum("binds dictate" in line for line in portal("Seen")) > binds, 15)
check("Ghost starts again for it", again, log.read_text())
time.sleep(0.5)
portal("Press", "(sb)", "dictate", True)
until(lambda: said()[-1:] == ["Listening"], 5)
subprocess.run([*PLAY[:-1], str(Path(PLAY[-1]).with_name("graffiti.pcm"))], check=True)
portal("Press", "(sb)", "dictate", False)
russian = "Не оскверняйте это место, нанося или выцарапывая граффити на объекты вокруг."
check(
    "Ghost reads it from the next dictation on",
    until(lambda: held()["text"] == russian, 15),
    held(),
)

click(*SWITCHES)
click(400, 126)
check("music may go on", until(lambda: taste().get("quiet") is False, 3), taste())
login = work / "home/.config/autostart/blood-ghost.desktop"
click(400, 198)
check("it starts at login", until(lambda: login.exists() and "Hidden" not in login.read_text(), 3))
click(400, 198)
check("and not any more", until(lambda: "Hidden=true" in login.read_text(), 3), login.read_text())
photograph("switches.png")

# By any place where nothing else is.
before = place()
click(600, 400)
press_mouse(True)
for _ in range(10):
    step(10, 3)
press_mouse(False)
moved = until(lambda: place() == (before[0] + 100, before[1] + 30), 3)
check("it can be dragged", moved, before, place())

second = open_window()
check("a second window takes the place of the first", until(lambda: window.poll() == 0, 5))
until(visible)
with open(f"/proc/{second.pid}/status") as lines:
    print("    ", next(line for line in lines if line.startswith("VmHWM")).strip())
write("\x1b")
check("Escape closes it", until(lambda: second.poll() == 0, 5))
done(ghost)
