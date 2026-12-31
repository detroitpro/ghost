"""Runs inside the hidden GNOME session that `test.sh measure` starts.

Prints the numbers for docs/numbers.md. Each dictation is the same recording of 4.3 seconds, and is
over when the words are in the text field.
"""

import os
import statistics
import subprocess
import time

from stage import SAID, call, check, done, focus, held, said, start, until, work

ROUNDS = 8


def press(down):
    where = ("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop", "dev.ghost.Test")
    return call(*where, "Press", "(sb)", "dictate", down)[0]


def status(what):
    """A line of the kernel's own account of the program, in MB."""
    with open(f"/proc/{ghost.pid}/status") as lines:
        return next(int(line.split()[1]) / 1024 for line in lines if line.startswith(what))


def processor():
    """Seconds of processor time so far, all threads together."""
    with open(f"/proc/{ghost.pid}/stat") as line:
        ticks = line.read().rpartition(")")[2].split()
    return (int(ticks[11]) + int(ticks[12])) / os.sysconf("SC_CLK_TCK")


began = time.monotonic()
ghost = start()
until(lambda: press(False), 20)
print(f"start to ready: {time.monotonic() - began:.2f} s")
focus("chat")

waits, work_done = [], []
for _ in range(ROUNDS):
    focus("text")
    before = processor()
    play = ["pacat", "--raw", "--format=s16le", "--rate=16000", "--channels=1", "--device=made_up"]
    press(True)
    until(lambda: said()[-1:] == ["Listening"], 3)
    time.sleep(0.3)
    recording = os.path.join(os.path.dirname(__file__), "../../read_try/feathers.pcm")
    subprocess.run([*play, recording], check=True)
    press(False)
    let_go = time.monotonic()
    while held()["text"] != SAID and time.monotonic() - let_go < 10:
        time.sleep(0.005)
    waits.append(time.monotonic() - let_go)
    work_done.append(processor() - before)
check("all words arrived each time", max(waits) < 10, waits)

time.sleep(1)
before, at_rest = processor(), 10
time.sleep(at_rest)
idle = processor() - before
print(f"key up to text in the field: {statistics.median(waits):.2f} s, worst {max(waits):.2f} s")
print(f"processor time for one dictation: {statistics.median(work_done):.2f} s")
print(f"processor time at rest: {100 * idle / at_rest:.1f}% of one core")
print(f"memory: {status('VmRSS'):.0f} MB, at most {status('VmHWM'):.0f} MB")
print(f"program: {(work / 'ghost').stat().st_size / 1e6:.1f} MB")
print(f"load of this computer meanwhile: {os.getloadavg()[0]:.0f}, on {os.cpu_count()} threads")
done(ghost)
