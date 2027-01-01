#!/usr/bin/env bash
# Dictates into real text fields in a GNOME session nobody sees: a made-up microphone plays a recording, and the words
# must arrive. Needs gnome-shell, Xwayland, gnome-keyring, PipeWire and python3-gi with GTK 4, and the models that
# apps/read_try/test.sh downloads. A stand-in answers for the desktop's portal. With `real` it is GNOME's own, and
# Ghost starts by way of ../try.sh.
# With `measure` it prints the numbers for docs/numbers.md. With `window` it uses Ghost's own window, and with
# `guide` it goes through the guide for the first time, with GNOME's own portal and the package as people get it. With `update`
# Ghost's window gets a new version, from a made-up GitHub and with a key made for this test, which needs minisign.
# With GHOST=FILE it tests that program and builds none.
# Usage: blood/apps/linux/gnome/test.sh [real|measure|window|guide|update] [KEEP_DIR]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../../.." && pwd)
models=${XDG_CACHE_HOME:-$HOME/.cache}/ghost/blood
script=session.py portal='python3 "$here/portal.py" &'
if [[ ${1:-} == real ]]; then script=real_portal.py portal=''; shift; fi
if [[ ${1:-} == guide ]]; then portal=''; fi
if [[ ${1:-} == measure || ${1:-} == window || ${1:-} == guide || ${1:-} == update ]]; then script=$1.py; shift; fi
work=${1:-$(mktemp -d)}
# On a real computer both folders are there before Ghost is.
mkdir -p "$work"/home/.local/share/{gnome-shell/extensions,applications} && work=$(cd "$work" && pwd)
[[ $# -gt 0 ]] || trap 'rm -rf "$work"' EXIT
if [[ -n ${GHOST:-} ]]; then cp "$GHOST" "$work/ghost"
else (cd "$root/blood" && blood build --release linux.main -o "$work/ghost"); fi
cp -r "$here/../gnome-helper/ghost@heyghost.app" "$work/home/.local/share/gnome-shell/extensions/"
if [[ $script == guide.py ]]; then
  # The package, unpacked, in the place of an AppImage.
  GHOST="$work/ghost" "$here/../package.sh" 0.0.1 "$work/package" >/dev/null
  dpkg-deb -x "$work"/package/*.deb "$work/app" && rm -r "$work/package"
  export APPDIR="$work/app" APPIMAGE="$work/app/usr/bin/blood-ghost"
fi
if [[ $script == update.py ]]; then
  # shellcheck source=../made_up_github.sh
  . "$here/../made_up_github.sh"
  export GHOST="$work/ghost"
  make_key "$work"
  pack 2026.12.20 "$work/old" && pack 2027.1.0 "$work/new"
  mkdir -p "$work/bin" && cp "$here/../fake_curl.sh" "$work/bin/curl" && export PATH="$work/bin:$PATH"
  export GITHUB="$work/github" APPIMAGE="$work/Ghost.AppImage"
  cp "$work"/old/*.AppImage "$APPIMAGE"
  mkdir "$GITHUB" && cp "$work"/new/*.AppImage "$GITHUB/"
  new=$(echo "$GITHUB"/*.AppImage)
  sign "$new" 2027.1.0
  list 2027.1.0 appimage "$new"
fi
if [[ $script == window.py || $script == guide.py ]]; then
  # GitHub is made up, but what comes from it is the real German.
  export TONGUES=$models
  file=fr-de.tzf.gz from=https://github.com/dkaraush/tinyasr/raw/c2e03f26442ab2e4b9e14c3919a85eede2f86d84/models
  [[ -s $models/$file ]] || { curl -fsSL "$from/$file" -o "$models/$file.part" && mv "$models/$file.part" "$models/$file"; }
  mkdir -p "$work/bin" && cp "$here/../fake_curl.sh" "$work/bin/curl" && export PATH="$work/bin:$PATH"
fi
export root here
export SETTINGS="[org/gnome/shell]
enabled-extensions=['ghost@heyghost.app']
welcome-dialog-last-shown-version='999'
[org/gnome/desktop/interface]
toolkit-accessibility=true
[org/gnome/desktop/input-sources]
sources=[('xkb','us'),('xkb','ru'),('xkb','ua')]
[org/gnome/settings-daemon/plugins/media-keys]
custom-keybindings=['/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/mine/']
[org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/mine]
name='Someone made this one in Settings'
command='true'
binding='F10'"
export BEFORE="$portal"' echo -n test | gnome-keyring-daemon --unlock --components=secrets >/dev/null; . "$root/blood/tools/own-sound.sh"
  pactl load-module module-null-sink sink_name=speaker >/dev/null; pactl set-default-sink speaker'
ghost=("$work/ghost" --model "$models/en-ru-uk.tzf" --voice "$models/silero_vad.onnx" --app ghost-test)
if [[ $script == real_portal.py ]]; then
  export GHOST="$work/ghost" MODELS="$models"
  ghost=("$root/blood/apps/linux/try.sh")
fi
"$root/blood/tools/own-gnome.sh" "$work" python3 "$here/$script" "$work" "${ghost[@]}"
