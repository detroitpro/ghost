#!/usr/bin/env bash
# Dictates into real text fields in a GNOME session nobody sees: a made-up microphone plays a recording, and the words
# must arrive. Needs gnome-shell, Xwayland, gnome-keyring, PipeWire and python3-gi with GTK 4, and the models that
# apps/read_try/test.sh downloads. A stand-in answers for the desktop's portal. With `real` it is GNOME's own, and
# Ghost starts by way of ../try.sh.
# With `measure` it prints the numbers for docs/numbers.md.
# Usage: blood/apps/linux/gnome/test.sh [real|measure] [KEEP_DIR]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../../.." && pwd)
models=${XDG_CACHE_HOME:-$HOME/.cache}/ghost/blood
script=session.py portal='python3 "$here/portal.py" &'
if [[ ${1:-} == real ]]; then script=real_portal.py portal=''; shift; fi
if [[ ${1:-} == measure ]]; then script=measure.py; shift; fi
work=${1:-$(mktemp -d)}
# On a real computer both folders are there before Ghost is.
mkdir -p "$work"/home/.local/share/{gnome-shell/extensions,applications} && work=$(cd "$work" && pwd)
[[ $# -gt 0 ]] || trap 'rm -rf "$work"' EXIT
(cd "$root/blood" && blood build --release linux.main -o "$work/ghost")
cp -r "$root/apps/desktop/gnome-shell/ghost-desktop@heka.dev" "$work/home/.local/share/gnome-shell/extensions/"
export root here
export SETTINGS="[org/gnome/shell]
enabled-extensions=['ghost-desktop@heka.dev']
welcome-dialog-last-shown-version='999'
[org/gnome/desktop/interface]
toolkit-accessibility=true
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
