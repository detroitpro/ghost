#!/usr/bin/env bash
# Tries the `dbus` package against GLib on a private bus. Needs dbus-run-session and python3-gi.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
(cd "$here/../.." && blood build --release dbus_try.main -o "$work/dbus_try")
timeout 60 dbus-run-session -- python3 "$here/peer.py" "$work/dbus_try"
