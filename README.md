<p align="center"><img src="blood/packages/look/icon.svg" alt="" width="96"></p>
<h1 align="center">Ghost</h1>
<p align="center">Hold a key, talk, and the words are at your cursor. In any app, on Linux.<br>
Free, open source, and written in <a href="https://github.com/anomalyco/blood">Blood</a>.</p>

<p align="center">
  <img src="docs/screenshots/bubble.png" width="600" alt="Ghost's bubble below a text field shows the words as they are read">
</p>

| | |
|---|---|
| **0.3 GB** of memory | with the speech model loaded. The version before this one, in Rust, took 2.9 GB |
| **47 MB** on the disk | speech model and all |
| **0%** of the processor | while you don't talk. The microphone is closed until you press the key |
| **Nothing** you say leaves the computer | the speech model runs on it. No account, no telemetry |

How we measured: [docs/numbers.md](docs/numbers.md).

## Get it

From the [latest release](https://github.com/detroitpro/ghost/releases/latest). One file has everything in it.

- **Ubuntu 26.04 and Debian 13** (24.04 with KDE): the `.deb`. `sudo apt install ./blood-ghost_*.deb`
- **Arch, Fedora, openSUSE and others:** the `.AppImage`. Make it executable and start it. It puts itself in the menu.

It needs an x86-64 computer, glibc 2.38 or newer, and a desktop that gives programs shortcuts: GNOME 48 or newer, or KDE
Plasma. **Ubuntu 24.04 comes with GNOME 46, which can't do that.** So far only GNOME is really tried. The first time, the desktop asks for the key (F9, or another) and whether Ghost may type for you.

On GNOME, Ghost writes faster and in more apps with its helper: `gnome-extensions enable ghost-desktop@heka.dev`, then
log out and in.

Ghost looks for a new version once a day and asks before it takes one.

## Use it

- **Hold F9**, talk, let go. Or tap it, talk as long as you like, and tap again. **Escape** drops it.
- Where Ghost can't write, the words are on your clipboard. In password fields it does nothing at all.
- "Um", "uh" and stutters are left out.
- Music pauses and the speaker is muted while you talk.
- `blood-ghost history` shows what you said, `blood-ghost history plan` finds the ones with "plan" in them.
- Names it should know, short words for long texts, and the other settings are in
  [`~/.config/ghost/taste.json`](blood/README.md#names-snippets-and-um).

It reads English, Russian and Ukrainian, with a [TinyASR](https://github.com/dkaraush/tinyasr) model by Telegram. Ghost isn't
connected with Telegram.

**Not there yet:** a window for the settings. **Gone on purpose:** Tidy, which sent the text to an AI service, and the tray icon.
The last version that had them is [2026.12.12](https://github.com/detroitpro/ghost/releases/tag/v2026.12.12).

## What it keeps

| Where | What |
|---|---|
| `~/.local/share/ghost/history` | what you said in the last 7 days, as text. Never as sound, never from a password field. `"history_days": 0` keeps none |
| `~/.config/ghost/taste.json` | your settings |
| the desktop's keyring | the permission to type |

**To remove Ghost:** `sudo apt remove blood-ghost`, or delete the AppImage,
`~/.config/autostart/heka-ghost-desktop.desktop`, `~/.local/share/applications/heka-ghost-desktop*.desktop` and
`~/.local/share/gnome-shell/extensions/ghost-desktop@heka.dev`. What it kept stays until you delete that too. If you had the Rust
version, `~/.cache/ghost/models` still has its speech model, 2.4 GB that nothing needs any more.

## Work on it

[blood/README.md](blood/README.md) says what is where, how to build it and how to test it. [CONTRIBUTING.md](CONTRIBUTING.md) is about
reporting a problem and sending a change. Releases: [docs/releasing.md](docs/releasing.md).

[MIT](LICENSE)
