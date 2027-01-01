"""Runs inside the hidden GNOME session that `test.sh window` starts.

Uses Ghost's own window with a real keyboard and a real mouse.
"""

import json
import subprocess
import sys
import time
from pathlib import Path

from stage import (
    PLAY,
    check,
    click,
    done,
    ended,
    focus,
    held,
    hold,
    paste,
    photograph,
    place,
    portal,
    press_mouse,
    said,
    start,
    step,
    tap,
    tell_fields,
    until,
    visible,
    work,
    write,
)

log = work / "window.log"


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
# With Ghost installed on this computer, it is on already.
for on in (
    (False, True) if Path("/etc/xdg/autostart/blood-ghost.desktop").exists() else (True, False)
):
    click(400, 198)
    switched = until(lambda on=on: login.exists() and ("Hidden" in login.read_text()) != on, 3)
    check("it starts at login" if on else "it doesn't start at login", switched)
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
