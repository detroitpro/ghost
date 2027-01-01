# Set up Ghost: a guide for the person's coding agent

You are a coding agent on a person's Linux computer. They asked you to set up Ghost, which turns speech into text at
the cursor (<https://github.com/detroitpro/ghost>). Read all of this before you run anything, and do the steps in order, as the
person's own user.

## Never do these

1. Never ask for, read or type a password or a key.
2. Never open the microphone or start a dictation yourself.
3. Never run `curl … | sh`, add a package source, or edit a system file.
4. If a result isn't what this guide says, stop and ask.

## 1. Say what it is, and get a yes

- Hold a key, talk, and the words are at the cursor. The speech model runs on this computer, and nothing that is said leaves it.
- What was said in the last 7 days is kept as text on this computer. That can be turned off.
- Once a day Ghost asks GitHub whether there is a new version. That can be turned off too.
- The download is about 40 MB. The `.deb` needs their password once, typed by them.

## 2. Look at the computer

```bash
uname -m; ldd --version | head -1; . /etc/os-release; echo "$PRETTY_NAME"; echo "$XDG_CURRENT_DESKTOP $XDG_SESSION_TYPE"; gnome-shell --version
```

It has to say `x86_64`, glibc 2.38 or newer, and GNOME 48 or newer or KDE. Otherwise tell them that Ghost doesn't run here, and stop.

## 3. Download

```bash
dir=$(mktemp -d) && cd "$dir"
# Ubuntu and Debian:
gh release download -R detroitpro/ghost -p '*.deb' || curl -fsSL "$(curl -fsSL https://github.com/detroitpro/ghost/releases/latest/download/latest.json | grep -oE 'https://[^"]*\.deb' | head -1)" -O
# Everything else: the same with '*.AppImage' and \.AppImage
```

## 4. Install

- **Ubuntu and Debian:** ask them to run `sudo apt install ./blood-ghost_*.deb` in their own terminal, in that folder.
  Then `blood-ghost version` prints the version.
- **Everything else:** `mkdir -p ~/Applications && mv *.AppImage ~/Applications/Ghost.AppImage && chmod +x ~/Applications/Ghost.AppImage`.
  Then `~/Applications/Ghost.AppImage version` prints the version.

## 5. On GNOME: the helper

It lets Ghost write in more apps. `gnome-extensions enable ghost@heyghost.app`. If GNOME doesn't know it yet, they have to log out
and in first. A GNOME without `gnome-extensions` works without it.

## 6. Hand over

Ask them to start **Ghost** from the menu. Its window opens, and the desktop asks two things: for the key, and whether Ghost may type ("Remote Desktop").
Both need a yes. Then they click into a text field, hold the key, talk, and let go.

Ask which language they dictate in. If it isn't English, they choose it under "Language" in the window, or `blood-ghost learn de` does
it. `blood-ghost learn` alone lists them. Most are fetched from GitHub, about 32 MB.

Tell them where things are: names, short words for long texts, past dictations and the switches are in Ghost's window, which opens from
the menu. It keeps them in `~/.config/ghost/taste.json`.
