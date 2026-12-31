#!/usr/bin/env bash
# Tries Ghost in Blood on this desktop, next to a Ghost that is already installed: it has a name and a key of its own.
# The first time, GNOME asks for the key and for Escape. When it is ready, a bubble says so. Ctrl+C stops it.
# Usage: blood/apps/linux/try.sh [KEY, such as F7]
#        blood/apps/linux/try.sh history [WORDS]    what you dictated before, kept for 7 days
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
models=${MODELS:-${XDG_CACHE_HOME:-$HOME/.cache}/ghost/blood}
if [[ ! -f $models/en-ru-uk.tzf || ! -f $models/silero_vad.onnx ]]; then
  echo "The speech models aren't here yet. This gets them (35 MB): blood/apps/read_try/test.sh"
  exit 1
fi
if [[ ${1:-} == history && -x $models/ghost ]]; then exec "$models/ghost" "$@"; fi
# GNOME gives a key to whoever had it first and doesn't tell the other. So stay away from every key that is in use:
# GNOME's own, the ones someone made in Settings, and the installed Ghost's.
in_use() {
  local media=org.gnome.settings-daemon.plugins.media-keys path
  for schema in org.gnome.desktop.wm.keybindings org.gnome.shell.keybindings org.gnome.mutter.keybindings "$media"; do
    gsettings list-recursively "$schema"
  done
  for path in $(gsettings get "$media" custom-keybindings | grep -oE "/[^']+"); do
    gsettings get "$media.custom-keybinding:$path" binding
  done
  gsettings get org.gnome.settings-daemon.global-shortcuts.application:/org/gnome/settings-daemon/global-shortcuts/heka-ghost-desktop/ \
    shortcuts
}
used=$(in_use 2>/dev/null || true)
key=${1:-}
if [[ -z $key ]]; then
  for key in F10 F7 F6 F9 F8; do grep -qF "'$key'" <<<"$used" || break; done
elif grep -qF "'$key'" <<<"$used"; then
  echo "$key is in use for something else already, so Ghost would never hear it. Choose another."
  exit 1
fi
if [[ -z ${GHOST:-} ]]; then
  GHOST=$models/ghost
  (cd "$here/../.." && blood build --release linux.main -o "$GHOST")
fi
# GNOME remembers the key by the program's name, so each key has a name of its own.
app=ghost-try-$key
# The desktop knows a program by its .desktop file. These two are hidden from every menu, and gone when Ghost stops.
apps=${XDG_DATA_HOME:-$HOME/.local/share}/applications
mkdir -p "$apps"
trap 'rm -f "$apps/$app.desktop" "$apps/$app.Cancel.desktop"' EXIT
for name in "$app" "$app.Cancel"; do
  printf '[Desktop Entry]\nType=Application\nName=Ghost in Blood\nExec=true\nNoDisplay=true\n' >"$apps/$name.desktop"
done
echo "Ghost asks for $key. When the bubble says it is ready: hold $key, talk, and let go."
"$GHOST" --model "$models/en-ru-uk.tzf" --voice "$models/silero_vad.onnx" --app "$app" --key "$key" --hello
