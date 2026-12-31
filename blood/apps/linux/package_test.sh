#!/usr/bin/env bash
# Installs the package on clean systems, over an older one if you give it, and removes it again. Needs Docker.
# Usage: blood/apps/linux/package_test.sh NEW.deb [OLD.deb] [IMAGE...]
set -euo pipefail
new=$(realpath "$1"); shift
old=""
if [[ ${1:-} == *.deb ]]; then old=$(realpath "$1"); shift; fi
images=("$@")
[[ $# -gt 0 ]] || images=(ubuntu:24.04 ubuntu:26.04 debian:13)
try() {
  docker run --rm -i -v "$new:/new.deb:ro" ${old:+-v "$old:/old.deb:ro"} "$1" bash -s <<'IN' 2>&1 | sed "s/^/[$1] /"
set -euo pipefail
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; exit 1; fi; }
export HOME=/home/someone; mkdir -p $HOME/.local/share/ghost; echo mine >$HOME/.local/share/ghost/keep
if [[ -f /old.deb ]]; then
  # Without the libraries it asks for. It only has to be there, not to run.
  dpkg --force-depends -i /old.deb >/dev/null 2>&1
  check "the old one is there" "[[ -x /usr/bin/ghostd ]]"
fi
# A Ghost in Blood from before it was called blood-ghost.
before=$(mktemp -d); mkdir -p $before/DEBIAN $before/usr/bin $before/etc/xdg/autostart
printf 'Package: heka-ghost-desktop\nVersion: 2026.12.16\nArchitecture: amd64\nMaintainer: x\nDescription: x\n' >$before/DEBIAN/control
echo /etc/xdg/autostart/heka-ghost-desktop.desktop >$before/DEBIAN/conffiles
echo before | tee $before/usr/bin/ghost >$before/etc/xdg/autostart/heka-ghost-desktop.desktop
if [[ ! -f /old.deb ]]; then dpkg-deb --build $before /before.deb >/dev/null && dpkg -i /before.deb >/dev/null; fi
dpkg --force-confold -i /new.deb >/dev/null
check "it took the place of the one called heka-ghost-desktop" "[[ \$(dpkg-query -W -f '\${db:Status-Status}' heka-ghost-desktop 2>/dev/null) != installed && ! -e /usr/bin/ghost ]]"
dpkg --purge heka-ghost-desktop >/dev/null 2>&1 || true
check "it still starts at login when what is left of that is gone too" "[[ -s /etc/xdg/autostart/heka-ghost-desktop.desktop ]]"
check "it runs, with nothing else installed" "blood-ghost --help | grep -q history"
check "it finds nothing said yet" "blood-ghost history 2>&1 | grep -q 'Nothing is kept yet'"
check "its models are there" "[[ -s /usr/share/ghost/en-ru-uk.tzf && -s /usr/share/ghost/silero_vad.onnx ]]"
check "nothing of the old one is left" "[[ ! -e /usr/bin/ghostd && ! -e /usr/lib/heka-ghost-desktop ]]"
check "its old name still starts it" "[[ \$(heka-ghost-desktop --hidden 2>&1) == *'no shortcuts for programs'* ]]"
check "only root can change it" "! dpkg -L blood-ghost | xargs -d '\\n' stat -c '%A %U' | grep -vE '^.{5}-.{2}-.{1,2} root$' | grep -v '^l'"
dpkg --purge blood-ghost >/dev/null
check "removed without a trace, and what is someone's own stays" "[[ ! -e /usr/bin/blood-ghost && ! -e /usr/share/ghost && ! -e /etc/xdg/autostart/heka-ghost-desktop.desktop && -s \$HOME/.local/share/ghost/keep ]]"
IN
}
pids=()
for image in "${images[@]}"; do try "$image" & pids+=($!); done
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
exit "$failed"
