#!/usr/bin/env bash
# Tries the bubble in a GNOME session nobody sees. Needs gnome-shell, Xwayland and python3-gi with GTK 4.
# Usage: blood/apps/bubble/gnome/test.sh [KEEP_DIR]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=${1:-$(mktemp -d)}
mkdir -p "$work" && work=$(cd "$work" && pwd)
[[ $# -gt 0 ]] || trap 'rm -rf "$work"' EXIT
(cd "$here/../../.." && blood build --release bubble.main -o "$work/bubble")
"$here/../../../tools/own-gnome.sh" "$work" python3 "$here/session.py" "$work" "$work/bubble"
