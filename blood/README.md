# Ghost in Blood

Ghost, written in [Blood](https://github.com/anomalyco/blood). This is the version that gets released
([docs/releasing.md](../docs/releasing.md)). The Rust version in `crates/` and `apps/` is on its way out.
What it could do and this one can't yet comes first, and new features after that.

At the end no Rust, TypeScript or CSS is left: the window is made with Blood's own UI framework. Blood is new,
so parts are missing. We build them, as packages anyone can use. The one exception is the GNOME helper: GNOME
Shell runs only JavaScript.

## What is here

| Folder | What it is |
|---|---|
| `packages/ghost` | Ghost itself: one dictation from the key to the text. It touches nothing outside directly, so tests run whole dictations in made-up time |
| `packages/desktop` | What Ghost asks of a Linux desktop: which text field has the keyboard, writing in it, the shortcut, Escape, the keyring |
| `packages/overlay` | A see-through window that floats above the others and lets clicks through. For any program |
| `packages/history` | Past dictations in an SQLite file, for this user alone: keep, find, forget |
| `packages/clipboard` | Puts text on the clipboard. For any program |
| `packages/x11` | The connection to the X server that `overlay` and `clipboard` share. For any program |
| `packages/look` | What Ghost looks like, as pixels: the bubble and its letters |
| `packages/dbus` | Calls, answers and signals over D-Bus, which Linux programs use to talk to the desktop. For any program |
| `packages/pulse` | The sound of this computer: listens to a microphone, lists them, mutes a speaker. For any program |
| `packages/update` | Whether there is a newer Ghost, and whether a file really is it: versions, the list of a release, signatures of minisign |
| `packages/tinyasr` | Speech to text with Telegram's TinyASR models. For any program |
| `apps/linux` | **Ghost for Linux.** Hold the key, talk, let go, and the words are at your cursor. A bubble shows your voice and your words, players pause and the speaker is muted meanwhile. `blood-ghost history` finds past ones. It keeps itself new. No settings window yet |
| `apps/hear` | The first dictation in Blood: listens for some seconds and prints what was said |
| `apps/read_try` | Reads recordings with a speech model and says how long it took |
| `apps/bubble` | Shows the bubble alone. Tries `overlay` |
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
apps/linux/test.sh                      # a whole dictation, with a stand-in for the desktop
apps/linux/try.sh                       # Ghost in Blood on your own desktop, with a free key, next to an installed Ghost
apps/linux/package.sh 2027.1.0 /tmp/p    # the Debian package and the AppImage. They take the Rust version's place
apps/linux/package_test.sh /tmp/p/*.deb # installs and removes it on clean systems, in Docker
apps/linux/appimage_test.sh /tmp/p/*.AppImage    # starts it on Arch, Fedora and openSUSE, in Docker
apps/linux/update_test.sh               # updates Ghost from a made-up GitHub. Needs Docker and minisign
apps/linux/gnome/test.sh                # dictates into real windows, in a GNOME session nobody sees
apps/linux/gnome/test.sh real           # the same with GNOME's own portal, and clicks through its questions
apps/read_try/test.sh                   # reads a recording; gets the models (35 MB) the first time
m=~/.cache/ghost/blood; blood run --release hear.main -- $m/en-ru-uk.tzf $m/silero_vad.onnx 10    # say something
```

CI runs all of it except the three GNOME tests. They need GNOME Shell, so run them yourself: the bubble's after changing
`overlay`, the two of `linux` after changing `ghost`, `desktop` or `linux`.

## Names, snippets and "um"

"Um", "uh" and stutters are left out. `~/.config/ghost/taste.json` holds the rest, and a change counts from the next
dictation on:

```json
{
  "dictionary": [{ "term": "PostgreSQL", "sounds_like": ["post gress"] }],
  "snippets": [{ "say": "my email", "write": "me@example.com" }],
  "keep_fillers": false,
  "history_days": 7
}
```

Someone who had the Rust version finds their dictionary, snippets and history setting there after the first start, and their history
in `blood-ghost history`.

Dictations are kept for 7 days, as text, never as sound, and never from a password field. `blood-ghost history plan` finds those
with "plan" in them, `blood-ghost history --clear` forgets all, and `"history_days": 0` keeps none. What is let go leaves no trace
in the file.

## New versions

Once a day Ghost asks GitHub for the newest version. When there is one, a notification says so, and a click on it updates Ghost and
starts it again, never in the middle of a dictation. After "Later" it asks again in a week. `blood-ghost update` does the same at once, and
`"updates": false` in `taste.json` stops it from looking on its own.

- **Getting it** is left to `curl`, or `wget` where there is no `curl`. They ask for one file and send nothing about the computer or its user.
- **Nothing is installed without a good signature.** It covers the file, its name and its version, so an old Ghost can't pass for a new
  one. The public key comes with Ghost (`apps/linux/release.pub`), and `packages/update` checks with it.
- **The Debian package** needs the password, which the desktop asks for. What then runs as root is Ghost again, and it checks a copy of
  its own, because the first one could be swapped in between. `apt-get` does the rest.
- **The AppImage** is swapped in one move, after the new one has shown that it runs here.
- **One you built yourself** never replaces itself.

## Rules

- **Not a copy of the Rust version.** The Rust code says what Ghost must do and which problems people ran into, not
  how to build it. Before moving a part over, ask what Blood makes unnecessary. See the next section.
- **Each package lists what it may touch** (`caps` in `package.blood`). None of them gets to the internet, and
  what was said never leaves the computer. New versions come by way of `curl`. `overlay`, `dbus` and `pulse` have network access because a socket
  on this computer counts as one.
- **What Ghost does better than others stays, and gets a test:** text goes straight to the cursor, the
  shortcut comes from the desktop, password fields are refused, and a dictation's sound isn't saved unless you
  turn that on.

## What Blood is for here

The Rust version is a background service, a desktop app, a web API between them and a client made from that API.
In Blood it is one program, so the API, the client and the code that restarts one half when it falls over have
nothing left to do.

| Blood has | Ghost uses it for |
|---|---|
| Services and layers | Everything outside (key, microphone, screen, clipboard) is a service in `ghost/world.blood`. A test swaps in a made-up world |
| A clock that tests control | A ten-minute dictation is tested in a fraction of a second, with no real waiting |
| Tests with random stories | Any mix of presses, Escape, slow reading and broken parts, and the promises must hold after each |
| `defer` | The microphone closes and other sound comes back however a dictation ends, said once |
| `Redacted` | Dictated words print as `<REDACTED>`, so they can't slip into a log |
| `linear` values | A microphone, bus or window that isn't closed doesn't compile |
| `caps` | A package that shouldn't reach the internet can't |
| Tasks and channels | Key, Escape, microphone and speech model each have a task, so none waits for another, and nothing runs between dictations |
| `bsqlite` | The history is a real SQLite file, read and written without SQLite's C code |
| SIMD and parallel loops | Speech to text without a C++ library |

Still to use: `@budget`, so that a test fails when the sound
path starts asking for memory; the simulated network for `dbus` and `pulse`; `pkg/ui` for the window.

## Numbers to beat

Where the Blood version stands is in [docs/numbers.md](../docs/numbers.md).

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
