"""Runs inside the hidden GNOME session that test.sh starts: dictates into real text fields."""

import subprocess
import time

from stage import (
    FITS,
    FRESH,
    INK,
    PALE,
    PLAY,
    RED,
    SAID,
    below_cursor,
    check,
    done,
    ended,
    focus,
    held,
    helper,
    log,
    paste,
    photograph,
    portal,
    said,
    start,
    tell_fields,
    texts,
    until,
)


def typing():
    """Each time Ghost asked for a keyboard. The first is the question at the start."""
    return [line for line in portal("Seen") if line.startswith("typing")]


def press(name, down):
    return portal("Press", "(sb)", name, down)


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
    play = subprocess.Popen(PLAY)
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


def muted():
    ask = ["pactl", "get-sink-mute", "speaker"]
    return "yes" in subprocess.run(ask, capture_output=True, text=True, check=True).stdout


def music():
    return [line for line in portal("Seen") if line.startswith("player")]


ghost = start()
check(
    "asks for the key",
    until(lambda: "ghost-test binds dictate to F9" in portal("Seen")),
    portal("Seen"),
)

check("asks at the start if it may type", until(lambda: typing() == ["typing, token none"]))

# GTK gives the first text to the wrong one of two windows that opened together, until each had the
# keyboard once. Nobody can stop it, but Ghost notices.
tell_fields("clear")
end, _ = dictate()
lost = end.startswith("Copied") and "Lost" in end
check("words never get lost without a word", held()["text"] == SAID or lost, end, held())
print(f"     {end}, and the fields have {texts()}")
focus("chat")
focus("text")
end, took = dictate()
check(
    "the words are in the text field, all at once",
    until(lambda: held()["text"] == SAID, 1),
    end,
    held(),
)
check("our helper wrote them", typing() == ["typing, token none"], typing())
print(f"     {took:.2f} s after the key was let go")
check(
    "Escape is ours while dictating", "ghost-test.Cancel binds cancel to Escape" in portal("Seen")
)
check("and free again after", until(lambda: not press("cancel", True), 2))

focus("text")
tell_fields("begun")
end, _ = dictate()
there = until(lambda: held()["text"] == FITS, 1)
check("in the middle of a sentence they fit in", there, end, held())

focus("text")
end, _ = dictate(lambda: tell_fields("restless"))
there = until(lambda: held()["text"].startswith("Many people"), 2)
check("a field that announces itself again still gets the words", there, end, held())
check("from our helper, not typed", len(typing()) == 1, typing())
why = "announced its text field again" in log.read_text()
check("and Ghost writes down why it took two tries", why)

focus("password")
check("the helper knows a password field", helper("Where")["text_input"]["sensitive"])
end, _ = dictate()
check("a password field gets nothing", end == "Secret" and not any(texts().values()), end, held())

seen = {}


def look():
    # Between two words the bars are low, so look a few times.
    red = [below_cursor(RED) for _ in range(4)]
    seen.update(muted=muted(), music=music(), red=red)
    press("cancel", True)


plays = music().count("player: Play")
focus("text")
end, _ = dictate(look)
check("Escape drops it", end == "Cancelled" and not any(texts().values()), end, held())
check("meanwhile the speaker was muted", seen["muted"])
check("and isn't any more", until(lambda: not muted(), 2))
check("the music was paused", seen["music"][-1:] == ["player: Pause"], seen)
check("and plays on", until(lambda: music().count("player: Play") == plays + 1, 2), music())
check(
    "the bubble showed the voice, right below the cursor",
    min(seen["red"]) > 50 and max(seen["red"]) > 150,
    seen,
)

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
    end.startswith("Copied") and not any(texts().values()),
    end,
    held(),
)
check("the bubble says so", until(lambda: below_cursor(PALE) > 20, 2))
paste()
there = until(lambda: held()["chat"].startswith("Many people"), 3)
check("the words are on the clipboard", there, held())
pasted = held()["chat"]
paste()
check("and can be pasted again", until(lambda: held()["chat"] == pasted * 2, 3), held())

focus("text")
press("dictate", True)
until(lambda: said()[-1] == "Listening", 3)
speaker = subprocess.Popen(PLAY)
shown = until(lambda: below_cursor(FRESH) > 100, 6)
check("the bubble shows the words while one still talks", shown and speaker.poll() is None)
photograph("live.png")
speaker.wait()
calm = until(lambda: below_cursor(INK) > 300 and below_cursor(FRESH) < 20, 3)
check("and in a pause it reads them again, and they turn white", calm)
photograph("white.png")
press("cancel", True)
press("dictate", False)
until(ended, 3)

subprocess.run(["gnome-extensions", "disable", "ghost@heyghost.app"], check=True)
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
focus("text", helped=False)
tell_fields("begun")
end, _ = dictate()
there = until(lambda: held()["text"] == FITS, 5)
check("typed words fit into a sentence too", there, end, held())
asked = typing()
check(
    "the permission to type is remembered in the keyring",
    asked == ["typing, token none", *(f"typing, token token-{n}" for n in (1, 2, 3))],
    asked,
)

done(ghost)
