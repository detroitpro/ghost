<p align="center"><img src="blood/packages/look/icon.svg" alt="" width="96"></p>
<h1 align="center">Ghost</h1>
<p align="center">Hold a key, talk, and the words are at your cursor. In any app, on Linux.<br>
Free, open source, and written in <a href="https://github.com/anomalyco/blood">Blood</a>.</p>

<p align="center">
  <img src="docs/screenshots/live.gif" width="600" alt="Someone talks, and Ghost's bubble shows each word in red. In a pause they turn white, and at the end the sentence is in the text field">
</p>

| | |
|---|---|
| **0.3 GB** of memory | with the speech model loaded. The version before this one, in Rust, took 2.9 GB |
| **47 MB** on the disk | speech model and all |
| **0%** of the processor | while you don't talk. The microphone is closed until you press the key |
| **Nothing** you say leaves the computer | the speech model runs on it. No account, no telemetry |

How we measured: [docs/numbers.md](docs/numbers.md).

## Live mode

**Each word shows up while you are already saying the next.** What was just heard is red. When you pause, Ghost reads it again as a
whole, fixes what it got wrong, and it turns white. Only that second reading gets into your text, because it is the better one.

It is the live mode of [TinyASR](https://github.com/dkaraush/tinyasr) itself, ported to Blood. It works in all 15 languages, on your own
processor, and the first word is mostly there within a second. It hears every sound once, so a dictation takes less than half the
work that reading everything again and again took before.

## Get it

From the [latest release](https://github.com/detroitpro/ghost/releases/latest). One file has everything in it.

- **Ubuntu 26.04 and Debian 13** (24.04 with KDE): the `.deb`. `sudo apt install ./blood-ghost_*.deb`
- **Arch, Fedora, openSUSE and others:** the `.AppImage`. Make it executable and start it. It puts itself in the menu.

It needs an x86-64 computer, glibc 2.38 or newer, and a desktop that gives programs shortcuts: GNOME 48 or newer, or KDE
Plasma. **Ubuntu 24.04 comes with GNOME 46, which can't do that.** So far only GNOME is really tried.

**Then start Ghost from the menu.** It shows you around: your language, your key, and what the desktop asks and why. On GNOME it
also offers its helper, with which it writes faster and in more programs, from your next login on.

<p align="center">
  <img src="docs/screenshots/guide.png" width="560" alt="The first page of Ghost's guide: It's alive">
</p>

Ghost looks for a new version once a day and when you open its window. It asks before it takes one, and then starts again by itself.

## Use it

- **Hold F9**, talk, let go. Or tap it, talk as long as you like, and tap again. **Escape** drops it.
- Where Ghost can't write, the words are on your clipboard. Without GNOME's helper that is also so for letters such as ß, é or ж. In password fields it does nothing at all.
- **The bubble shows your words while you talk:** red for just heard, white for read again.
- "Um", "uh" and stutters are left out.
- **In the middle of a sentence your words fit in:** with a space, and without a capital or a full stop that doesn't belong there.
  For that Ghost looks at the 24 letters before the cursor and the 8 after it, at the moment it writes, and forgets them. It never
  does in a password field. Terminals don't tell, so there it can't.
- Music pauses and the speaker is muted while you talk.

**Ghost** in the menu opens its window. Teach it names it gets wrong, give it short words for long texts, find what you said
before, and choose how long it is kept. In a terminal, `blood-ghost history plan` finds what had "plan" in it.

<p align="center">
  <img src="docs/screenshots/window.png" width="760" alt="Ghost's window: names it should know, and short words for long texts">
</p>

It reads **English, Spanish, French, German, Italian, Portuguese, Polish, Czech, Slovak, Russian, Ukrainian, Turkish,
Azerbaijani, Indonesian and Malay**, one at a time. Choose yours in the window. All but English, Russian and Ukrainian are
fetched once, about 32 MB, and then work without the internet. Ghost uses [TinyASR](https://github.com/dkaraush/tinyasr) models
by Telegram. It isn't connected with Telegram.

**Gone on purpose:** Tidy, which sent the text to an AI service, and the tray icon.
The last version that had them is [2026.12.12](https://github.com/detroitpro/ghost/releases/tag/v2026.12.12).

## What it keeps

| Where | What |
|---|---|
| `~/.local/share/ghost/history` | what you said in the last 7 days, as text. Never as sound, never from a password field. "Keep it: not at all" in the window keeps none |
| `~/.config/ghost/taste.json` | your settings |
| `~/.local/share/ghost/tongues` | the languages you fetched |
| `~/.local/state/ghost` | when it last looked for a new version, and that you have seen the guide |
| the desktop's keyring | the permission to type |

**To remove Ghost:** `sudo apt remove blood-ghost`, or delete the AppImage,
`~/.config/autostart/blood-ghost.desktop`, `~/.local/share/applications/blood-ghost*.desktop` and
`~/.local/share/gnome-shell/extensions/ghost@heyghost.app`. What it kept stays until you delete that too.

## New Blood

Blood is young and changes every few days. Each time Ghost moves to a newer one, we measure the same Ghost before and after. So this is
what the compiler did, and nobody else.

| Blood | In Ghost | Program | Memory | Processor time for a dictation | Letting go of the key to the words |
|---|---|---|---|---|---|
| 0.0.28 → **0.0.30** | 2027.1.2, January 2, 2027 | 7.5 → **6.9 MB** | 299 MB, no change | 0.68 s, no change | 0.08 s, no change |

The program is without the speech model, the memory with it. [How we measure it](docs/numbers.md#a-newer-blood).

## Work on it

[blood/README.md](blood/README.md) says what is where, how to build it and how to test it. [CONTRIBUTING.md](CONTRIBUTING.md) is about
reporting a problem and sending a change. Releases: [docs/releasing.md](docs/releasing.md).

[MIT](LICENSE)
