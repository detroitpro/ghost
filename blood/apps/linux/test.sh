#!/usr/bin/env bash
# One dictation from the key to the text, without a desktop: a stand-in for the portal presses the key and keeps what is
# typed, and a made-up microphone plays a recording. gnome/test.sh does it in real windows. Needs what
# apps/mic_try/test.sh needs, python3-gi, and the models that apps/read_try/test.sh downloads. With GHOST=FILE it tests
# that program and builds none.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
if [[ -z ${WORK:-} ]]; then
  WORK=$(mktemp -d)
  models=${XDG_CACHE_HOME:-$HOME/.cache}/ghost/blood
  export WORK models
  if [[ -n ${GHOST:-} ]]; then cp "$GHOST" "$WORK/ghost"
  else (cd "$here/../.." && blood build --release linux.main -o "$WORK/ghost"); fi
  mkdir -m 700 "$WORK/run" "$WORK/home"
  mkdir -p "$WORK/home/.config/ghost"
  echo '{ "dictionary": [{ "term": "DINO", "sounds_like": ["dinosaurs"] }], "snippets": [{ "say": "can fly", "write": "can dance" }] }' \
    >"$WORK/home/.config/ghost/taste.json"
  # A home of its own, or the keyring that Ghost asks for would open the real one's files.
  # And no screen: the bubble and the clipboard would be the real ones.
  unset DISPLAY WAYLAND_DISPLAY XAUTHORITY XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME PULSE_SERVER PIPEWIRE_REMOTE PIPEWIRE_RUNTIME_DIR
  GIO_USE_VFS=local XDG_RUNTIME_DIR="$WORK/run" HOME="$WORK/home" exec dbus-run-session -- "$0"
fi
work=$WORK
pids=()
trap 'kill "${pids[@]}" 2>/dev/null || true; wait 2>/dev/null || true; rm -rf "$work"' EXIT
# shellcheck source=../../tools/own-sound.sh
. "$here/../../tools/own-sound.sh"
# Ghost mutes the speaker while it listens. The made-up microphone must not hang on that one.
pactl load-module module-null-sink sink_name=speaker >/dev/null
pactl set-default-sink speaker
python3 "$here/gnome/portal.py" alone >"$work/portal.log" &
pids+=("${sound_pids[@]}" $!)
portal() {
  gdbus call --session --dest org.freedesktop.portal.Desktop --object-path /org/freedesktop/portal/desktop \
    --method "dev.ghost.Test.$1" "${@:2}"
}
heard() { # Waits until Ghost says it.
  for _ in $(seq 100); do grep -q "$1" "$work/ghost.log" && return; sleep 0.1; done
  echo "FAIL Ghost never said $1:"; cat "$work/ghost.log"; exit 1
}
for _ in $(seq 50); do grep -q ready "$work/portal.log" && break; sleep 0.1; done
start() {
  "$work/ghost" --model "$models/en-ru-uk.tzf" --voice "$models/silero_vad.onnx" --app ghost-test 2>"$work/ghost.log" &
  ghost=$!
  pids+=("$ghost")
}
muted() { # yes or no: waits until the speaker is
  for _ in $(seq 50); do [[ $(pactl get-sink-mute speaker) == *"$1" ]] && return; sleep 0.1; done
  echo "FAIL the speaker never was muted: $1"; exit 1
}
start
for _ in $(seq 50); do [[ $(portal Seen) == *"binds dictate"* ]] && break; sleep 0.1; done
portal Press dictate true >/dev/null
heard Listening
pacat --raw --format=s16le --rate=16000 --channels=1 --device=made_up "$here/../read_try/feathers.pcm"
portal Press dictate false >/dev/null
heard Written
typed=$(portal Typed)
awk '/VmHWM/ { printf "     %d MB of memory at most\n", $2 / 1024 }' "/proc/$ghost/status"
# "dinosaurs" and "can fly" are in the dictionary and the snippets made above.
want="Many people don't think about them as DINO because they have feathers and can dance."
if [[ $typed == *"$want"* ]]; then echo "ok   $typed"; else echo "FAIL $typed"; exit 1; fi
kept=""
for _ in $(seq 50); do kept=$("$work/ghost" history DANCE feathers 2>/dev/null) && [[ -n $kept ]] && break; sleep 0.1; done
folder=$HOME/.local/share/ghost/history
if [[ $kept == *"$want"* && -z $("$work/ghost" history elephant 2>/dev/null) && $(stat -c %a "$folder") == 700 ]]; then
  echo "ok   it is in the history, for this user alone, and nothing else is"
else echo "FAIL the history: $kept"; exit 1; fi
"$work/ghost" history --clear 2>/dev/null
if grep -rq dance "$folder"; then echo "FAIL a trace is left"; exit 1; fi
echo "ok   and gone without a trace when told to forget"
if second=$(timeout 10 "$work/ghost" --model "$models/en-ru-uk.tzf" --voice "$models/silero_vad.onnx" --app ghost-test 2>&1) &&
  [[ $second == *"running already"* ]]; then echo "ok   a second Ghost doesn't start"
else echo "FAIL a second Ghost: $second"; exit 1; fi
muted no
echo "ok   the speaker has its sound back"
heard "no bubble"
echo "ok   without a screen there is no bubble, and dictation works all the same"
portal Press dictate true >/dev/null
muted yes
kill -9 "$ghost"
wait "$ghost" 2>/dev/null || true
muted yes
start
muted no
echo "ok   it gets its sound back after Ghost died while it was muted, too"
# Another language of the same file. What `learn` says goes to people, what the running Ghost does is what counts.
"$work/ghost" learn ru --app ghost-test 2>/dev/null
for _ in $(seq 100); do (($(portal Seen | grep -o "binds dictate" | wc -l) > 2)) && break; sleep 0.1; done
sleep 0.5
portal Press dictate true >/dev/null
for _ in $(seq 50); do [[ $(tail -1 "$work/ghost.log") == *Listening* ]] && break; sleep 0.1; done
pacat --raw --format=s16le --rate=16000 --channels=1 --device=made_up "$here/../read_try/graffiti.pcm"
portal Press dictate false >/dev/null
# These letters aren't on an American keyboard, so they can't be typed one by one. Without a screen there is no clipboard
# either, but what was said is in the history.
for _ in $(seq 100); do kept=$("$work/ghost" history граффити 2>/dev/null) && [[ -n $kept ]] && break; sleep 0.1; done
if [[ $kept == *"нанося или выцарапывая граффити"* ]]; then echo "ok   after \`learn ru\` it reads Russian"
else echo "FAIL $kept"; cat "$work/ghost.log"; exit 1; fi
if "$work/ghost" learn klingon >/dev/null 2>&1; then echo "FAIL it says it knows Klingon"; exit 1; fi
echo "ok   and it admits that it doesn't know Klingon"
