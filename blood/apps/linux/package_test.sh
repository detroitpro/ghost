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
dpkg --force-confold -i /new.deb >/dev/null
check "it runs, with nothing else installed" "ghost --help | grep -q history"
check "it finds nothing said yet" "ghost history 2>&1 | grep -q 'Nothing is kept yet'"
check "its models are there" "[[ -s /usr/share/ghost/en-ru-uk.tzf && -s /usr/share/ghost/silero_vad.onnx ]]"
check "nothing of the old one is left" "[[ ! -e /usr/bin/ghostd && ! -e /usr/lib/heka-ghost-desktop ]]"
check "its old name still starts it" "[[ \$(heka-ghost-desktop --hidden 2>&1) == *'no shortcuts for programs'* ]]"
check "only root can change it" "! dpkg -L heka-ghost-desktop | xargs -d '\\n' stat -c '%A %U' | grep -vE '^.{5}-.{2}-.{1,2} root$' | grep -v '^l'"
dpkg --purge heka-ghost-desktop >/dev/null
check "removed without a trace, and what is someone's own stays" "[[ ! -e /usr/bin/ghost && ! -e /usr/share/ghost && ! -e /etc/xdg/autostart/heka-ghost-desktop.desktop && -s \$HOME/.local/share/ghost/keep ]]"
IN
}
pids=()
for image in "${images[@]}"; do try "$image" & pids+=($!); done
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
exit "$failed"
