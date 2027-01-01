"""Runs inside the hidden GNOME session that `test.sh update` starts.

Gets a new version of Ghost by way of its window, as an AppImage and from a made-up GitHub.
"""

import filecmp
import os
import subprocess
from pathlib import Path

from gi.repository import GdkPixbuf
from stage import (
    call,
    check,
    click,
    done,
    photograph,
    place,
    portal,
    until,
    visible,
    work,
    write,
)

program = os.environ["APPIMAGE"]
new = next(Path(os.environ["GITHUB"]).glob("*.AppImage"))
SWITCHES, LINE, BUTTON = (60, 277), (400, 342), (705, 341)
log = (work / "update.log").open("w")
taste = work / "home/.config/ghost/taste.json"


def is_new():
    return filecmp.cmp(program, new, shallow=False)


def runs():
    """Which version the Ghost is that listens."""
    try:
        ear = "app.heyghost.Ghost.blood_ghost.New"
        return call(ear, "/app/heyghost/Ghost", "app.heyghost.Ghost", "Version")[0]
    except Exception:
        return None


def button(name="now.png"):
    """How red the button is, from 0 to 1: full for the arrow that installs."""
    image = GdkPixbuf.Pixbuf.new_from_file(photograph(name))
    left, top = place() or (0, 0)
    data, line, size = image.get_pixels(), image.get_rowstride(), image.get_n_channels()
    red = 0
    for y in range(-10, 10):
        for x in range(-10, 10):
            red += data[(top + BUTTON[1] + y) * line + (left + BUTTON[0] + x) * size] > 200
    return red / 400


def open_window():
    window = subprocess.Popen([program, "window"], stderr=log)
    check("the window opens", until(visible))
    return window


for name in ("known", "guided"):
    mark = work / "home/.local/state/ghost" / name
    mark.parent.mkdir(parents=True, exist_ok=True)
    mark.write_text("yes\n")
taste.parent.mkdir(parents=True, exist_ok=True)
taste.write_text('{"updates": false}')
# As 2027.1.0 starts again after an update when the guide had started it.
old = [program, "--app", "blood-ghost", "--guide", "x11:1", "--hello"]
ghost = subprocess.Popen(old, stderr=log)
check("Ghost says which version it is", until(lambda: runs() == "2026.12.20", 15), runs())

asked = until(lambda: any(line.startswith("typing") for line in portal("Seen")), 5)
check("it doesn't wait for a guide that is long over", asked, portal("Seen"))

window = open_window()
click(*SWITCHES)
check("it doesn't look on its own when it may not", not until(lambda: button() > 0.6, 2))
click(*LINE)
check("a click looks", until(lambda: button("arrow.png") > 0.6), button())
check("and installs nothing yet", not is_new() and runs() == "2026.12.20")
write("\x1b")
check("Escape closes it", until(lambda: window.poll() == 0, 5))

taste.write_text("{}")
window = open_window()
click(*SWITCHES)
check("it has looked by itself", until(lambda: button() > 0.6), button())
click(*LINE)
check("the arrow gets the new version", until(is_new, 15))
check("Ghost starts again as the new one", until(lambda: runs() == "2027.1.0", 15), runs())
check("and so does its window", until(lambda: window.poll() == 0, 5) and until(visible))
binds = [line for line in portal("Seen") if "binds dictate" in line]
check("Ghost has its key again", len(binds) == 2, binds)
check("the button is no arrow any more", until(lambda: button("done.png") < 0.4), button())
click(*LINE)
check("there is nothing newer", not until(lambda: button("newest.png") > 0.6, 2))
write("\x1b")

helper = ("app.heyghost.Helper", "/app/heyghost/Helper", "app.heyghost.Helper", "IsCurrent")
check("GNOME has the helper of this version", call(*helper)[0])
code = work / "home/.local/share/gnome-shell/extensions/ghost@heyghost.app/extension.js"
code.write_text(code.read_text() + "// newer\n")
check("and notices a newer one, which needs a new login", not call(*helper)[0])
open_window()
click(*SWITCHES)
check("the window still opens", until(visible))
photograph("login.png")
write("\x1b")
done(ghost)
