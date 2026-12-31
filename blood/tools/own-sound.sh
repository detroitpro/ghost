# Starts a sound server of our own in $XDG_RUNTIME_DIR: one made-up speaker, `made_up`, whose sound is also a microphone,
# `made_up.monitor`. No real devices. Source it with $work set, in a session with its own bus and runtime folder, and
# kill "${sound_pids[@]}" at the end. Needs pipewire, pipewire-pulse, wireplumber and pulseaudio-utils.
# shellcheck shell=bash
sound_pids=()
mkdir -p -m 700 "$work/config/wireplumber/wireplumber.conf.d" "$work/state"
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
mkdir -p "$work/config/wireplumber/main.lua.d" "$work/config/wireplumber/bluetooth.lua.d"
printf '%s_monitor.enabled = false\n' alsa v4l2 libcamera >"$work/config/wireplumber/main.lua.d/51-none.lua"
printf '%s_monitor.enabled = false\n' bluez bluez_midi >"$work/config/wireplumber/bluetooth.lua.d/51-none.lua"
for server in pipewire wireplumber pipewire-pulse; do
  XDG_CONFIG_HOME="$work/config" XDG_STATE_HOME="$work/state" "$server" >"$work/$server.log" 2>&1 &
  sound_pids+=($!)
  sleep 0.5
done
for _ in $(seq 50); do pactl info >/dev/null 2>&1 && break; sleep 0.1; done
pactl load-module module-null-sink sink_name=made_up rate=48000 channels=2 >/dev/null
pactl set-default-sink made_up
pactl set-default-source made_up.monitor
