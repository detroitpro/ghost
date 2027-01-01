#!/usr/bin/env bash
# Installs the package on clean systems and removes it again. Needs Docker.
# Usage: blood/apps/linux/package_test.sh FILE.deb [IMAGE...]
set -euo pipefail
new=$(realpath "$1"); shift
images=("$@")
[[ $# -gt 0 ]] || images=(ubuntu:24.04 ubuntu:26.04 debian:13)
try() {
  docker run --rm -i -v "$new:/new.deb:ro" "$1" bash -s <<'IN' 2>&1 | sed "s/^/[$1] /"
set -euo pipefail
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; exit 1; fi; }
export HOME=/home/someone; mkdir -p $HOME/.local/share/ghost; echo mine >$HOME/.local/share/ghost/keep
mkdir -p /etc/xdg/autostart; touch /etc/xdg/autostart/heka-ghost-desktop.desktop
dpkg -i /new.deb >/dev/null
check "it starts once at login, also after an update from the old name" "[[ \$(ls /etc/xdg/autostart) == blood-ghost.desktop ]]"
check "it runs, with nothing else installed" "blood-ghost --help | grep -q history"
check "it finds nothing said yet" "blood-ghost history 2>&1 | grep -q 'Nothing is kept yet'"
check "its models are there" "[[ -s /usr/share/ghost/en-ru-uk.tzf && -s /usr/share/ghost/silero_vad.onnx ]]"
check "only root can change it" "! dpkg -L blood-ghost | xargs -d '\\n' stat -c '%A %U' | grep -vE '^.{5}-.{2}-.{1,2} root$' | grep -v '^l'"
dpkg --purge blood-ghost >/dev/null
check "removed without a trace, and what is someone's own stays" "[[ ! -e /usr/bin/blood-ghost && ! -e /usr/share/ghost && ! -e /etc/xdg/autostart/blood-ghost.desktop && -s \$HOME/.local/share/ghost/keep ]]"
IN
}
pids=()
for image in "${images[@]}"; do try "$image" & pids+=($!); done
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
exit "$failed"
