#!/usr/bin/env bash
# Updates Ghost for real, but from a made-up GitHub and with a key made for this test. Two parts, side by side:
# - `blood-ghost update` replaces the package on a clean Debian, through the real pkexec.
# - A Ghost that runs notices a new version, asks, takes it, and starts again as the new one.
# With GHOST=FILE it tests that program and builds none. Needs minisign and Docker, what ./test.sh and ./package.sh need, and the models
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
  mkdir "$WORK/github" && cp "$WORK"/new/*.deb "$WORK/github/"
  new=$(echo "$WORK"/github/*.deb)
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
check "it knows its version" "[[ \$(blood-ghost version) == 2026.12.20 ]]"
check "without the password nothing changes" "! as 'blood-ghost update' && [[ \$(blood-ghost version) == 2026.12.20 ]]"
cat >/etc/polkit-1/rules.d/10-test.rules <<'RULE'
polkit.addRule(function (action, subject) {
  if (action.id == "app.heyghost.install" && subject.user == "someone") return polkit.Result.YES;
});
RULE
sleep 1
deb=/srv/github/blood-ghost_2027.1.0_amd64.deb
cp $deb /tmp/good && printf x >>$deb
check "a package that was changed on the way isn't installed" "! as 'blood-ghost update' && grep -q 'Not safe' /tmp/said && [[ \$(blood-ghost version) == 2026.12.20 ]]"
cp $deb /home/someone/bad.deb && cp $deb.minisig /home/someone/ && chmod a+r /home/someone/*
check "root doesn't install it either" "! as 'pkexec /usr/bin/blood-ghost install /home/someone/bad.deb /home/someone/$(basename $deb).minisig' && grep -q 'Not safe' /tmp/said && [[ \$(blood-ghost version) == 2026.12.20 ]]"
cp /tmp/good $deb
check "the good one is" "as 'blood-ghost update' && [[ \$(blood-ghost version) == 2027.1.0 ]]"
check "and then there is nothing newer" "as 'blood-ghost update' && grep -q 'newest Ghost, 2027.1.0' /tmp/said"
cp /tmp/good /home/someone/good.deb && chmod a+r /home/someone/good.deb
check "the same or an older one can't be put back in by it" "! as 'pkexec /usr/bin/blood-ghost install /home/someone/good.deb /home/someone/$(basename $deb).minisig' && grep -q 'Not safe' /tmp/said"
check "nothing is left lying around" "[[ ! -e /var/cache/ghost-update && ! -e /home/someone/.cache/ghost/update ]]"
IN
}

running() { # The AppImage, on a desktop of its own.
  work=$WORK/running
  # shellcheck source=../../tools/own-sound.sh
  . "$here/../../tools/own-sound.sh"
  pids=("${sound_pids[@]}")
  trap 'kill "${pids[@]}" 2>/dev/null || true; wait 2>/dev/null || true' EXIT
  python3 "$here/gnome/portal.py" alone >"$work/portal.log" &
  pids+=($!)
  export GITHUB=$work/github
  mkdir "$GITHUB" "$work/bin" && ln -s "$here/fake_curl.sh" "$work/bin/curl"
  image=$work/My\ Ghost.AppImage
  cp "$WORK"/old/*.AppImage "$image"
  cp "$WORK"/new/*.AppImage "$GITHUB/"
  new=$(echo "$GITHUB"/*.AppImage)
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
  PATH="$work/bin:$PATH" "$image" --app ghost-test 2>>"$work/log" &
  pids+=($!)
  ghost=$!
  is() { # VERSION
    # `cat` and not `$(<file)`: Bash 5.2 ends the whole script when there is no file for a moment, as while Ghost starts again.
    [[ $(cat "$(dirname "$(readlink "/proc/$ghost/exe")")/../share/ghost/version") == "$1" ]]
  }
  waits "it asks for the key" seen "binds dictate"
  waits "it is the old one" is 2026.12.20
  waits "it is in the menu" grep -qxF "Exec=\"$image\" window" "$HOME/.local/share/applications/blood-ghost.desktop"
  waits "and starts at login" grep -qxF "Exec=\"$image\" --at-login" "$HOME/.config/autostart/blood-ghost.desktop"
  waits "it notices a new version and says so" seen "Ghost 2027.1.0 is here"
  portal Press dictate true >/dev/null
  waits "someone dictates meanwhile" grep -q Listening "$work/log"
  portal Click update >/dev/null
  waits "the new version is in its place" cmp "$image" "$new"
  sleep 1
  if ! is 2026.12.20; then echo "FAIL it started again in the middle of a dictation"; exit 1; fi
  echo "ok   it doesn't start again in the middle of a dictation"
  portal Press dictate false >/dev/null
  waits "it does when that is over" is 2027.1.0
  same() { [[ $(tr '\0' ' ' <"/proc/$ghost/cmdline") == *" --app ghost-test --hello " ]]; }
  waits "the way it was started" same
  binds() { [[ $(portal Seen | grep -o "binds dictate" | wc -l) == 2 ]]; }
  waits "and it is ready for the key again" binds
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
"$here/package.sh" 2026.12.20 "$WORK/old" >/dev/null &
"$here/package.sh" 2027.1.0 "$WORK/new" >/dev/null
wait $!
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
