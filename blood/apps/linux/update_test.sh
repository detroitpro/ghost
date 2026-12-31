#!/usr/bin/env bash
# Updates Ghost for real, but from a made-up GitHub and with a key made for this test. Two parts, side by side:
# - `ghost update` replaces the package on a clean Debian, through the real pkexec.
# - A Ghost that runs notices a new version, asks, takes it, and starts again as the new one.
# With GHOST=FILE it tests that program and builds none. Needs minisign and Docker, what ./test.sh needs, and the models
# that apps/read_try/test.sh downloads.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
export here
export models=${models:-${XDG_CACHE_HOME:-$HOME/.cache}/ghost/blood}
from=https://github.com/detroitpro/ghost/releases/download

sign() { # FILE VERSION [WHAT IT SAYS IT IS]
  minisign -S -s "$WORK/key" -m "$1" -x "$1.minisig" \
    -t "$(printf 'timestamp:1798761600\tfile:%s\tversion:%s' "${3:-$(basename "$1")}" "$2")" >/dev/null
}
list() { # VERSION KIND FILE: what GitHub says is the newest
  printf '{"version":"%s","notes":"","pub_date":"2027-01-01T00:00:00Z","platforms":{"linux-x86_64-%s":{"signature":"%s","url":"%s"}}}' \
    "$1" "$2" "$(base64 -w0 "$3.minisig")" "$from/v$1/$(basename "$3")" >"$(dirname "$3")/latest.json"
}

package() { # On a clean Debian, as someone who may become root when the desktop's rule says so.
  mkdir "$WORK/github"
  "$here/package.sh" 2026.12.20 "$WORK/old" >/dev/null &
  "$here/package.sh" 2027.1.0 "$WORK/github" >/dev/null
  wait $!
  new=$WORK/github/heka-ghost-desktop_2027.1.0_amd64.deb
  sign "$new" 2027.1.0
  list 2027.1.0 deb "$new"
  docker run --rm -i -v "$WORK:/work:ro" -v "$here/fake_curl.sh:/usr/local/bin/curl:ro" debian:13 bash -s <<'IN' 2>&1 | sed 's/^/[package] /'
set -euo pipefail
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; cat /tmp/said 2>/dev/null; exit 1; fi; }
apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends pkexec polkitd dbus >/dev/null 2>&1
useradd -m someone
dpkg -i /work/old/*.deb >/dev/null
mkdir -p /run/dbus && dbus-daemon --system --fork
cp -r /work/github /srv/github && chmod -R a+rX /srv/github
as() { su someone -c "GITHUB=/srv/github $1" >/tmp/said 2>&1; }
check "it knows its version" "[[ \$(ghost version) == 2026.12.20 ]]"
check "without the password nothing changes" "! as 'ghost update' && [[ \$(ghost version) == 2026.12.20 ]]"
cat >/etc/polkit-1/rules.d/10-test.rules <<'RULE'
polkit.addRule(function (action, subject) {
  if (action.id == "dev.heka.ghost.install" && subject.user == "someone") return polkit.Result.YES;
});
RULE
sleep 1
deb=/srv/github/heka-ghost-desktop_2027.1.0_amd64.deb
cp $deb /tmp/good && printf x >>$deb
check "a package that was changed on the way isn't installed" "! as 'ghost update' && grep -q 'Not safe' /tmp/said && [[ \$(ghost version) == 2026.12.20 ]]"
cp $deb /home/someone/bad.deb && cp $deb.minisig /home/someone/ && chmod a+r /home/someone/*
check "root doesn't install it either" "! as 'pkexec /usr/bin/ghost install /home/someone/bad.deb /home/someone/$(basename $deb).minisig' && grep -q 'Not safe' /tmp/said && [[ \$(ghost version) == 2026.12.20 ]]"
cp /tmp/good $deb
check "the good one is" "as 'ghost update' && [[ \$(ghost version) == 2027.1.0 ]]"
check "and then there is nothing newer" "as 'ghost update' && grep -q 'newest Ghost, 2027.1.0' /tmp/said"
cp /tmp/good /home/someone/good.deb && chmod a+r /home/someone/good.deb
check "the same or an older one can't be put back in by it" "! as 'pkexec /usr/bin/ghost install /home/someone/good.deb /home/someone/$(basename $deb).minisig' && grep -q 'Not safe' /tmp/said"
check "nothing is left lying around" "[[ ! -e /var/cache/ghost-update && ! -e /home/someone/.cache/ghost/update ]]"
IN
}

running() { # One file that holds all of Ghost. Here it is a script that starts one from a folder.
  # shellcheck source=../../tools/own-sound.sh
  work=$WORK/running
  . "$here/../../tools/own-sound.sh"
  pids=("${sound_pids[@]}")
  trap 'kill "${pids[@]}" 2>/dev/null || true; wait 2>/dev/null || true' EXIT
  python3 "$here/gnome/portal.py" alone >"$work/portal.log" &
  pids+=($!)
  export GITHUB=$work/github APPIMAGE=$work/Ghost.AppImage
  mkdir "$GITHUB" "$work/bin" && ln -s "$here/fake_curl.sh" "$work/bin/curl"
  for version in 2026.12.20 2027.1.0; do
    app=$work/$version
    mkdir -p "$app/usr/bin" "$app/usr/share/ghost"
    ln "$GHOST" "$app/usr/bin/ghost" 2>/dev/null || cp "$GHOST" "$app/usr/bin/ghost"
    ln -s "$models"/{en-ru-uk.tzf,silero_vad.onnx} "$KEY" "$app/usr/share/ghost/"
    echo "$version" >"$app/usr/share/ghost/version"
    printf '#!/bin/sh\necho "%s starts with $*" >>"%s/log"\nAPPDIR="%s" exec "%s/usr/bin/ghost" "$@"\n' \
      "$version" "$work" "$app" "$app" >"$work/$version.AppImage"
    chmod 755 "$work/$version.AppImage"
  done
  cp "$work/2026.12.20.AppImage" "$APPIMAGE"
  new=$GITHUB/heka-ghost-desktop_2027.1.0_amd64.AppImage
  mv "$work/2027.1.0.AppImage" "$new"
  sign "$new" 2027.1.0
  list 2027.1.0 appimage "$new"
  portal() {
    gdbus call --session --dest org.freedesktop.portal.Desktop --object-path /org/freedesktop/portal/desktop \
      --method "dev.ghost.Test.$1" "${@:2}"
  }
  waits() { # WHAT FOR, then a command that says when it's there
    for _ in $(seq 300); do "${@:2}" >/dev/null 2>&1 && { echo "ok   $1"; return; }; sleep 0.1; done
    echo "FAIL $1"; cat "$work/log"; portal Seen; exit 1
  }
  seen() { [[ $(portal Seen) == *"$1"* ]]; }
  waits "the desktop is there" grep -q ready "$work/portal.log"
  PATH="$work/bin:$PATH" "$APPIMAGE" --app ghost-test 2>>"$work/log" &
  pids+=($!)
  waits "it asks for the key" seen "binds dictate"
  waits "it notices a new version and says so" seen "Ghost 2027.1.0 is here"
  portal Press dictate true >/dev/null
  waits "someone dictates meanwhile" grep -q Listening "$work/log"
  portal Click update >/dev/null
  waits "the new version is in its place" cmp "$APPIMAGE" "$new"
  sleep 1
  if grep -q "2027.1.0 starts with --app" "$work/log"; then echo "FAIL it started again in the middle of a dictation"; exit 1; fi
  echo "ok   it doesn't start again in the middle of a dictation"
  portal Press dictate false >/dev/null
  waits "it does when that is over, the way it was started" grep -q "2027.1.0 starts with --app ghost-test --hello" "$work/log"
  binds() { [[ $(portal Seen | grep -o "binds dictate" | wc -l) == 2 ]]; }
  waits "and it is ready for the key again" binds
  [[ $(pgrep -cf "$work/.*/usr/bin/ghost") == 1 ]] || { echo "FAIL there are two of them now"; exit 1; }
  echo "ok   as the only one"
  # The same day it doesn't look again, however often it starts.
  [[ $(<"$HOME/.local/state/ghost/look-again-at") -gt $(date +%s) ]] || { echo "FAIL it looks again at once"; exit 1; }
}

if [[ ${1:-} == running ]]; then running; exit; fi
WORK=$(mktemp -d)
export WORK
trap 'rm -rf "$WORK" 2>/dev/null || true' EXIT
if [[ -z ${GHOST:-} ]]; then
  GHOST=$WORK/ghost
  (cd "$here/../.." && blood build --release linux.main -o "$GHOST")
fi
# Since version 2 minisign makes another kind of key, unless it is told to make the kind Ghost has.
kind=()
[[ $(minisign -v) != "minisign 2"* ]] || kind=(-E)
minisign -G "${kind[@]}" -W -f -p "$WORK/release.pub" -s "$WORK/key" >/dev/null
export GHOST KEY=$WORK/release.pub
package &
package=$!
mkdir -m 700 "$WORK/running" "$WORK/running/run" "$WORK/running/home"
# Like ./test.sh: a home, a sound server and a bus of its own, and no screen.
(
  unset DISPLAY WAYLAND_DISPLAY XAUTHORITY XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME XDG_STATE_HOME PULSE_SERVER PIPEWIRE_REMOTE PIPEWIRE_RUNTIME_DIR
  GIO_USE_VFS=local XDG_RUNTIME_DIR="$WORK/running/run" HOME="$WORK/running/home" dbus-run-session -- "$0" running 2>&1 | sed 's/^/[running] /'
) &
running=$!
failed=0
wait "$package" || failed=1
wait "$running" || failed=1
exit "$failed"
