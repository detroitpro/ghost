#!/usr/bin/env bash
# Tries the bubble in a GNOME session nobody sees, with its own bus, settings and runtime folder.
# Needs gnome-shell, Xwayland and python3-gi with GTK 4. Usage: blood/apps/bubble/gnome/test.sh [KEEP_DIR]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=${1:-$(mktemp -d)}
mkdir -p "$work" && work=$(cd "$work" && pwd)
[[ $# -gt 0 ]] || trap 'rm -rf "$work"' EXIT
(cd "$here/../../.." && blood build --release bubble.main -o "$work/bubble")
mkdir -p -m 700 "$work/run" "$work/home"
export XDG_RUNTIME_DIR="$work/run" HOME="$work/home" GSETTINGS_BACKEND=memory
export XDG_CURRENT_DESKTOP=GNOME XDG_SESSION_TYPE=wayland
unset DISPLAY WAYLAND_DISPLAY XAUTHORITY DBUS_SESSION_BUS_ADDRESS XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME
export work here
dbus-run-session -- bash -c '
  gnome-shell --headless --wayland-display ghost-test \
    --virtual-monitor 1280x720 --virtual-monitor 1280x720 >"$work/shell.log" 2>&1 &
  shell=$!
  for _ in $(seq 100); do
    grep -q "GNOME Shell started" "$work/shell.log" && break
    sleep 0.3
  done
  export WAYLAND_DISPLAY=ghost-test
  DISPLAY=$(grep -oE "public X11 display :[0-9]+" "$work/shell.log" | grep -oE ":[0-9]+")
  XAUTHORITY=$(ls "$XDG_RUNTIME_DIR"/.mutter-Xwaylandauth.*)
  export DISPLAY XAUTHORITY
  code=0
  timeout 90 python3 "$here/session.py" "$work" "$work/bubble" || code=$?
  kill "$shell"
  wait "$shell" || true
  exit "$code"
' 2>"$work/session.err"
