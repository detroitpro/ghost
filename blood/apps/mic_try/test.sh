#!/usr/bin/env bash
# Tries the `pulse` package on a sound server of its own: a made-up speaker, a known tone, no real devices.
# Needs pipewire, pipewire-pulse, wireplumber, pulseaudio-utils and dbus-run-session.
set -euo pipefail
# WirePlumber before 0.5 doesn't start without a message bus. Give it one that isn't the desktop's.
# Its folder is ours too, or what the bus starts would reach for the desktop's. And no virtual file systems:
# they would mount one in that folder.
if [[ -z ${WORK:-} ]]; then
  WORK=$(mktemp -d)
  export WORK
  mkdir -m 700 "$WORK/run"
  GIO_USE_VFS=local XDG_RUNTIME_DIR="$WORK/run" exec dbus-run-session -- "$0"
fi
here=$(cd "$(dirname "$0")" && pwd)
work=$WORK
pids=()
trap 'kill "${pids[@]}" 2>/dev/null || true; wait 2>/dev/null || true; rm -rf "$work"' EXIT
(cd "$here/../.." && blood build --release mic_try.main -o "$work/mic_try")
mkdir -p -m 700 "$work/config/wireplumber/wireplumber.conf.d" "$work/state"
export XDG_CONFIG_HOME="$work/config" XDG_STATE_HOME="$work/state"
unset PULSE_SERVER PIPEWIRE_REMOTE PIPEWIRE_RUNTIME_DIR
# Real sound cards, Bluetooth and cameras stay with the real server.
cat >"$work/config/wireplumber/wireplumber.conf.d/none.conf" <<'CONF'
wireplumber.profiles = {
  main = {
    monitor.alsa = disabled
    monitor.alsa-midi = disabled
    monitor.bluez = disabled
    monitor.bluez-midi = disabled
    monitor.v4l2 = disabled
    monitor.libcamera = disabled
  }
}
CONF
# The same for WirePlumber before 0.5.
mkdir "$work/config/wireplumber/main.lua.d" "$work/config/wireplumber/bluetooth.lua.d"
printf '%s_monitor.enabled = false\n' alsa v4l2 libcamera >"$work/config/wireplumber/main.lua.d/51-none.lua"
printf '%s_monitor.enabled = false\n' bluez bluez_midi >"$work/config/wireplumber/bluetooth.lua.d/51-none.lua"
for server in pipewire wireplumber pipewire-pulse; do
  "$server" >"$work/$server.log" 2>&1 &
  pids+=($!)
  sleep 0.5
done
for _ in $(seq 50); do pactl info >/dev/null 2>&1 && break; sleep 0.1; done
pactl load-module module-null-sink sink_name=made_up rate=48000 channels=2 >/dev/null
pactl set-default-sink made_up
"$work/mic_try" tone 25 >"$work/tone.raw"
pacat --raw --format=s16le --rate=48000 --channels=2 --device=made_up "$work/tone.raw" &
pids+=($!)
sleep 1

failed=0
check() { # what, pattern, text
  if grep -qE "$2" <<<"$3"; then echo "ok   $1"; else echo "FAIL $1: $3"; failed=1; fi
}
# Alone, the left channel is 440 Hz and the right one 1000 Hz. A few hertz off is the counting.
left=$("$work/mic_try" listen 2 made_up.monitor 0)
check "100 frames in 2 seconds" "frames 100 " "$left"
check "the left channel alone" "hertz 4(3[5-9]|4[0-5])$" "$left"
right=$("$work/mic_try" listen 2 made_up.monitor 1)
check "the right channel alone" "hertz (99[0-9]|100[0-9]|1010)$" "$right"
mixed=$("$work/mic_try" listen 1 made_up.monitor)
check "both mixed when no channel is asked for" "frames 50 .*peak [1-9][0-9]{3,}" "$mixed"
check "a channel that isn't there" "has no channel 7" "$("$work/mic_try" listen 1 made_up.monitor 7 2>&1 || true)"
check "a microphone that isn't there" "said no, code 5" "$("$work/mic_try" listen 1 nobody 2>&1 || true)"
"$work/mic_try" mute on >/dev/null
check "muted, as another program sees it" "yes" "$(pactl get-sink-mute made_up)"
"$work/mic_try" mute off >/dev/null
check "and unmuted" "no" "$(pactl get-sink-mute made_up)"
echo "$left"
[[ $failed == 0 ]] || tail -n 5 "$work"/*.log
exit "$failed"
