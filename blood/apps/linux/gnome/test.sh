#!/usr/bin/env bash
# Dictates into real text fields in a GNOME session nobody sees: a made-up microphone plays a recording, and the words
# must arrive. Needs gnome-shell, Xwayland, gnome-keyring, PipeWire and python3-gi with GTK 4, and the models that
# apps/read_try/test.sh downloads. Usage: blood/apps/linux/gnome/test.sh [KEEP_DIR]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../../.." && pwd)
models=${XDG_CACHE_HOME:-$HOME/.cache}/ghost/blood
work=${1:-$(mktemp -d)}
mkdir -p "$work/home/.local/share/gnome-shell/extensions" && work=$(cd "$work" && pwd)
[[ $# -gt 0 ]] || trap 'rm -rf "$work"' EXIT
(cd "$root/blood" && blood build --release linux.main -o "$work/ghost")
cp -r "$root/apps/desktop/gnome-shell/ghost-desktop@heka.dev" "$work/home/.local/share/gnome-shell/extensions/"
export root here
export SETTINGS="[org/gnome/shell]
enabled-extensions=['ghost-desktop@heka.dev']
welcome-dialog-last-shown-version='999'
[org/gnome/desktop/interface]
toolkit-accessibility=true"
export BEFORE='python3 "$here/portal.py" & echo -n test | gnome-keyring-daemon --unlock --components=secrets >/dev/null; . "$root/blood/tools/own-sound.sh"
  pactl load-module module-null-sink sink_name=speaker >/dev/null; pactl set-default-sink speaker'
"$root/blood/tools/own-gnome.sh" "$work" python3 "$here/session.py" "$work" "$work/ghost" \
  --model "$models/en-ru-uk.tzf" --voice "$models/silero_vad.onnx" --app ghost-test
