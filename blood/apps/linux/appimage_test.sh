#!/usr/bin/env bash
# Starts the AppImage on other kinds of Linux, with nothing else installed. Needs Docker.
# Usage: blood/apps/linux/appimage_test.sh FILE.AppImage [IMAGE...]
set -euo pipefail
file=$(realpath "$1"); shift
images=("$@")
[[ $# -gt 0 ]] || images=(archlinux:latest fedora:latest opensuse/tumbleweed:latest)
try() {
  docker run --rm -i --quiet -v "$file:/ghost:ro" "$1" bash -s <<'IN' 2>&1 | sed "s,^,[$1] ,"
set -euo pipefail
check() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; exit 1; fi; }
# A container can't mount anything, so it unpacks itself.
export HOME=/home/someone APPIMAGE_EXTRACT_AND_RUN=1
mkdir -p "$HOME/Down loads" && cp /ghost "$HOME/Down loads/Ghost.AppImage"
one=$HOME/Down\ loads/Ghost.AppImage two=$HOME/Ghost.AppImage
menu=$HOME/.local/share/applications/blood-ghost.desktop login=$HOME/.config/autostart/blood-ghost.desktop
check "it runs, and knows its version" "[[ \$('$one' version) =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]"
check "it finds nothing said yet" "'$one' history 2>&1 | grep -q 'Nothing is kept yet'"
check "looking things up leaves nothing in the menu" "[[ ! -e $menu ]]"
check "without a desktop it says what is missing" "[[ \$('$one' 2>&1) == *'no shortcuts for programs'* ]]"
check "it is in the menu, and starts at login" "grep -qxF 'Exec=\"$one\" window' $menu && grep -qxF 'Exec=\"$one\" --at-login' $login"
check "GNOME's helper is there" "[[ -s $HOME/.local/share/gnome-shell/extensions/ghost@heyghost.app/extension.js ]]"
mv "$one" "$two" && "$two" >/dev/null 2>&1 || true
check "both follow when the file moves" "grep -qxF 'Exec=\"$two\" window' $menu && grep -qxF 'Exec=\"$two\" --at-login' $login"
rm "$login" && "$two" >/dev/null 2>&1 || true
check "whoever doesn't want it at login is left alone" "[[ ! -e $login ]]"
IN
}
pids=()
for image in "${images[@]}"; do try "$image" & pids+=($!); done
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
exit "$failed"
