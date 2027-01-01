"""Runs inside the hidden GNOME session that `test.sh guide` starts, with GNOME's own portal.

Goes through Ghost's guide the way someone does who has just installed it.
"""

import os
import subprocess
import time

from gi.repository import GdkPixbuf
from stage import (
    PLAY,
    SAID,
    answer,
    asks,
    check,
    click,
    done,
    hold,
    photograph,
    place,
    tap,
    until,
    visible,
    work,
)

F7 = 65
NEXT = (668, 460)
program = os.environ["APPIMAGE"]
state = work / "home/.local/state/ghost"


def step():
    file = work / "run/blood-ghost.step"
    return file.read_text() if file.exists() else ""


def bright(name, left, top, right, bottom):
    """How many pixels of writing are in a part of the window."""
    image = GdkPixbuf.Pixbuf.new_from_file(photograph(name))
    data, line, size = image.get_pixels(), image.get_rowstride(), image.get_n_channels()
    x, y = place()
    found = 0
    for row in range(y + top, y + bottom):
        for column in range(x + left, x + right):
            at = row * line + column * size
            found += min(data[at : at + 3]) > 200
    return found


# Someone else on this computer, who never opened Ghost, logs in.
alone = subprocess.run([program, "--at-login"], timeout=10)
check("at login it leaves people alone who don't know it", alone.returncode == 0 and not step())

# Without a word more, as from a double click on an AppImage. The menu does the same.
window = subprocess.Popen([program], stderr=(work / "window.log").open("w"))
check("the first start opens the guide", until(visible) and not step())
time.sleep(0.5)
photograph("1-alive.png")
click(*NEXT)
time.sleep(0.3)
photograph("2-tongue.png")
click(*NEXT)
time.sleep(0.3)
tap(F7)
time.sleep(0.3)
photograph("3-key.png")
click(*NEXT)
# Cancel is at the left of the window.
answer("someone says no to GNOME", (450, 24))
# GNOME never tells Ghost of that. After a while the guide offers to ask again.
time.sleep(13)
photograph("3-late.png")
click(*NEXT)
check("the guide lets it ask again", until(asks, 15))
answer("GNOME asks for the key once the guide has said so", (38, 24))
answer("then for Escape", (38, 24))
check("the guide notices", until(lambda: step() == "keys", 10), step())
time.sleep(1.5)
photograph("4-typing.png")
check("and GNOME asks nothing more yet", step() == "keys")
# Someone is so curious that they dictate already. The click must not get lost.
hold(F7, True)
time.sleep(1.5)
click(*NEXT)
time.sleep(0.5)
hold(F7, False)
answer("until the guide asks it to", (81, 157), (38, 24))
check("that is settled, too", until(lambda: step() == "all", 10), step())
time.sleep(1.5)
empty = bright("5-talk.png", 105, 155, 655, 182)
hold(F7, True)
time.sleep(1)
subprocess.run(PLAY, check=True)
hold(F7, False)
written = until(lambda: bright("6-heard.png", 105, 155, 655, 182) > empty + 300, 15)
check("the words are in the guide's own field", written)
kept = subprocess.run([program, "history"], capture_output=True, text=True).stdout
check("and they are the right ones", SAID in kept, kept)
click(*NEXT)
time.sleep(0.5)
photograph("7-home.png")
click(*NEXT)
time.sleep(0.5)
photograph("8-window.png")
check("the guide is over", until((state / "guided").exists, 3))
window.terminate()
again = subprocess.Popen([program, "window"], stderr=subprocess.DEVNULL)
until(visible)
time.sleep(0.5)
photograph("9-again.png")
check("and doesn't come back", until(lambda: place() is not None))
subprocess.run(["pkill", "-f", f"{program} --app"])
done(window, again)
