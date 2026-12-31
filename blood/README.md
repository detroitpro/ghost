# Ghost in Blood

Ghost is being rewritten in [Blood](https://github.com/anomalyco/blood), here. The Rust version in
`crates/` and `apps/` is the one people use until this one does everything it does, at least as well.
New features wait until then.

At the end no Rust, TypeScript or CSS is left: the window is made with Blood's own UI framework. Blood is new,
so parts are missing. We build them, as packages anyone can use. The one exception is the GNOME helper: GNOME
Shell runs only JavaScript.

## What is here

| Folder | What it is |
|---|---|
| `packages/overlay` | A see-through window that floats above the others and lets clicks through. For any program |
| `packages/dbus` | Calls, answers and signals over D-Bus, which Linux programs use to talk to the desktop. For any program |
| `packages/pulse` | The sound of this computer: listens to a microphone, lists them, mutes a speaker. For any program |
| `packages/tinyasr` | Speech to text with Telegram's TinyASR models. For any program |
| `apps/hear` | The first dictation in Blood: listens for some seconds and prints what was said |
| `apps/read_try` | Reads recordings with a speech model and says how long it took |
| `apps/bubble` | A first try of Ghost's floating bubble on top of `overlay` |
| `apps/desk` | Says what this desktop offers Ghost: shortcut, typing, pictures, tray and so on |
| `apps/dbus_try` | Tries `dbus` against GLib |
| `apps/mic_try` | Listens to a microphone and says what it hears in numbers. Tries `pulse` on a made-up sound card |

## Work on it

Blood's version is pinned in `workspace.blood`. `blood toolchain install 0.0.28` gets it. It needs Clang 16
or newer.

```sh
cd blood
blood check && blood test && blood lint
blood run bubble.main -- 300 300 5      # shows the bubble at 300, 300 for 5 seconds
apps/bubble/gnome/test.sh               # tries it in a GNOME session nobody sees
blood run desk.main                     # what this desktop offers
apps/dbus_try/test.sh                   # tries `dbus` against GLib, on a bus of its own
blood run mic_try.main -- listen 2      # how fast the microphone starts, and how loud it is
apps/mic_try/test.sh                    # tries `pulse` on a sound server of its own
apps/read_try/test.sh                   # reads a recording; gets the models (35 MB) the first time
m=~/.cache/ghost/blood; blood run --release hear.main -- $m/en-ru-uk.tzf $m/silero_vad.onnx 10    # say something
```

CI runs all of it except the GNOME test. That one needs GNOME Shell, so run it yourself after changing `overlay`.

## Rules

- **Each package lists what it may touch** (`caps` in `package.blood`). Only the packages for Tidy and for
  downloading models will get to the internet. `overlay`, `dbus` and `pulse` have network access because a socket
  on this computer counts as one.
- **What Ghost does better than others stays, and gets a test:** text goes straight to the cursor, the
  shortcut comes from the desktop, password fields are refused, and a dictation's sound isn't saved unless you
  turn that on.

## Numbers to beat

The Rust version on an Intel Core i5-11600K with no graphics card, from
Ghost's own log of 251 real dictations, December 20 to 31, 2026:

| | Half are faster than | Nine in ten are faster than |
|---|---|---|
| Key press to first sound recorded | 0.20 s | 0.31 s |
| Key release to text, without Tidy | 0.46 s | 1.2 s |
| Key release to text, with Tidy | 1.5 s | 4.1 s |

| | |
|---|---|
| Memory | 2.6 GB for `ghostd`, 0.33 GB for the desktop app |
| Installed size | 72 MB, and 2.4 GB for the speech model |

Accuracy of the Rust version is still to be measured on a quiet computer. With `tinyasr` and
its `en-ru-uk` model, 8.4% of the words are wrong on 115 public recordings, against 9.5% with the original library.
