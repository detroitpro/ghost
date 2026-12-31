#!/usr/bin/env bash
# Tries Ghost in Blood on this desktop, next to a Ghost that is already installed: it has a name and a key of its own.
# The first time, GNOME asks for the key and for Escape. Ctrl+C stops it. Usage: blood/apps/linux/try.sh [OPTIONS OF GHOST]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
models=${MODELS:-${XDG_CACHE_HOME:-$HOME/.cache}/ghost/blood}
if [[ ! -f $models/en-ru-uk.tzf || ! -f $models/silero_vad.onnx ]]; then
  echo "The speech models aren't here yet. This gets them (35 MB): blood/apps/read_try/test.sh"
  exit 1
fi
if [[ -z ${GHOST:-} ]]; then
  GHOST=$models/ghost
  (cd "$here/../.." && blood build --release linux.main -o "$GHOST")
fi
# The desktop knows a program by its .desktop file. These two are hidden from every menu, and gone when Ghost stops.
apps=${XDG_DATA_HOME:-$HOME/.local/share}/applications
mkdir -p "$apps"
trap 'rm -f "$apps/ghost-try.desktop" "$apps/ghost-try.Cancel.desktop"' EXIT
for app in ghost-try ghost-try.Cancel; do
  printf '[Desktop Entry]\nType=Application\nName=Ghost in Blood\nExec=true\nNoDisplay=true\n' >"$apps/$app.desktop"
done
echo "Hold F8, talk, and let go. Or whichever key you choose in the desktop's window."
"$GHOST" --model "$models/en-ru-uk.tzf" --voice "$models/silero_vad.onnx" --app ghost-try --key F8 "$@"
