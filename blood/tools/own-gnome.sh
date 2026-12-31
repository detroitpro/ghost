#!/usr/bin/env bash
# Runs a command in a GNOME session nobody sees, with its own bus, settings, home and runtime folder. Two screens.
# Usage: own-gnome.sh WORK_DIR COMMAND...   SETTINGS="[org/gnome/...]..." adds settings. Needs gnome-shell and Xwayland.
set -euo pipefail
work=$1; shift
mkdir -p -m 700 "$work/run" "$work/home"
mkdir -p "$work/home/.config/glib-2.0/settings"
printf '%s\n' "${SETTINGS:-}" >"$work/home/.config/glib-2.0/settings/keyfile"
export XDG_RUNTIME_DIR="$work/run" HOME="$work/home" GSETTINGS_BACKEND=keyfile
export XDG_CURRENT_DESKTOP=GNOME XDG_SESSION_TYPE=wayland GIO_USE_VFS=local
unset DISPLAY WAYLAND_DISPLAY XAUTHORITY DBUS_SESSION_BUS_ADDRESS XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME
unset PULSE_SERVER PIPEWIRE_REMOTE PIPEWIRE_RUNTIME_DIR
export work
# shellcheck disable=SC2016
code=0
dbus-run-session -- bash -c '
  # What must be there before the shell, such as a stand-in for the portal.
  if [[ -n ${BEFORE:-} ]]; then eval "$BEFORE"; fi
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
  timeout 90 "$@" || code=$?
  kill "$shell" $(jobs -p) 2>/dev/null || true
  wait || true
  exit "$code"
' own-gnome "$@" 2>"$work/session.err" || code=$?
# GNOME's document folder unmounts itself a moment after its bus is gone. Until then nobody can remove $work.
for _ in $(seq 50); do mountpoint -q "$work/run/doc" || break; sleep 0.1; done
exit "$code"
