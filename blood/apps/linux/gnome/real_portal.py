"""Runs inside the hidden GNOME session that `test.sh real` starts, with GNOME's own portal.

It answers the questions in GNOME's windows and presses a real F7. It clicks where GNOME 50 has its
buttons, so another GNOME may need other numbers.
"""

import subprocess
import time
from pathlib import Path

from stage import (
    INK,
    PALE,
    PLAY,
    SAID,
    answer,
    below_cursor,
    check,
    done,
    focus,
    held,
    hold,
    said,
    start,
    tap,
    texts,
    until,
)

# F10 is taken by a shortcut that someone made in Settings, so try.sh has to choose F7.
ESCAPE, F7 = 1, 65


def dictate():
    hold(F7, True)
    until(lambda: said()[-1:] == ["Listening"], 3)
    subprocess.run(PLAY, check=True)
    hold(F7, False)


# The bottom of the first screen, where Ghost says what isn't about the text at the cursor.
BOTTOM = (450, 600, 0)
ghost = start()
answer("GNOME asks for the key", (38, 24))
answer("then for Escape", (38, 24))
explained = until(lambda: below_cursor(PALE, BOTTOM) > 20, 3)
check("a bubble explains the next question", explained)
answer("GNOME asks if we may type", (81, 157), (38, 24))
ready = until(lambda: below_cursor(PALE, BOTTOM) > 20 and below_cursor(INK, BOTTOM) > 100, 3)
check("then a bubble says Ghost is ready", ready)

focus("text")
dictate()
check("the words are in the text field", until(lambda: held()["text"] == SAID, 5), said(), held())

focus("text")
hold(F7, True)
time.sleep(1)
tap(ESCAPE)
gone = until(lambda: said()[-1] == "Cancelled", 2)
hold(F7, False)
check("a real Escape drops it", gone and not any(texts().values()), said())

subprocess.run(["gnome-extensions", "disable", "ghost@heyghost.app"], check=True)
focus("text", helped=False)
dictate()
check(
    "without the helper it is typed, with no question",
    until(lambda: held()["text"] == SAID, 5),
    said(),
    held(),
)
# Ctrl+C, as someone in a terminal would.
subprocess.run(["pkill", "-INT", "-g", str(ghost.pid)], check=True)
left = Path.home() / ".local/share/applications"
check("nothing is left behind", until(lambda: not list(left.glob("ghost-try*")), 3))
done(ghost)
