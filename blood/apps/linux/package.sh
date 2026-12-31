#!/usr/bin/env bash
# Makes Ghost's Debian package. It has the name of the Rust version's, so it takes its place, and keeps its key, its
# permissions and starting at login. Needs dpkg-deb and the models that apps/read_try/test.sh downloads.
# Usage: blood/apps/linux/package.sh VERSION OUT_DIR
set -euo pipefail
umask 022
version=$1
mkdir -p "$2" && out=$(cd "$2" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
models=${MODELS:-${XDG_CACHE_HOME:-$HOME/.cache}/ghost/blood}
name=heka-ghost-desktop
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
chmod 755 "$work"
put() { install -D -m "$1" "$2" "$work/$3"; } # MODE FROM TO

(cd "$root/blood" && blood build --release linux.main -o "$work/ghost")
put 755 "$work/ghost" usr/bin/ghost && rm "$work/ghost"
# What the Rust version's entry in someone's own autostart folder calls.
printf '#!/bin/sh\nexec /usr/bin/ghost\n' >"$work/old" && put 755 "$work/old" "usr/bin/$name" && rm "$work/old"
put 644 "$models/en-ru-uk.tzf" usr/share/ghost/en-ru-uk.tzf
put 644 "$models/silero_vad.onnx" usr/share/ghost/silero_vad.onnx
for file in extension.js metadata.json; do
  put 644 "$root/apps/desktop/gnome-shell/ghost-desktop@heka.dev/$file" \
    "usr/share/gnome-shell/extensions/ghost-desktop@heka.dev/$file"
done
for size in 16 24 32 48 64 128 256; do
  put 644 "$root/apps/desktop/src-tauri/icons/${size}x$size.png" "usr/share/icons/hicolor/${size}x$size/apps/$name.png"
done

entry() { # NAME EXTRA...
  printf '%s\n' '[Desktop Entry]' 'Type=Application' "Name=$1" 'Comment=Hold a key, talk, and the words are at your cursor' \
    'Exec=ghost' "Icon=$name" 'Terminal=false' "${@:2}"
}
mkdir -p "$work"/usr/share/applications "$work/etc/xdg/autostart"
entry Ghost 'Categories=Utility;' >"$work/usr/share/applications/$name.desktop"
# The desktop lets Ghost have Escape under a name of its own, and a name counts only with a file like this.
entry 'Ghost: stop dictating' 'NoDisplay=true' >"$work/usr/share/applications/$name.Cancel.desktop"
entry Ghost 'NoDisplay=true' >"$work/etc/xdg/autostart/$name.desktop"

doc=$work/usr/share/doc/$name
mkdir -p "$doc"
{
  echo 'Ghost: https://github.com/detroitpro/ghost'; echo; cat "$root/LICENSE"
  printf '\n\n---- The speech model and the code that runs it come from TinyASR ----\n\n'
  cat "$root/blood/packages/tinyasr/NOTICE" "$root/blood/packages/tinyasr/LICENSE"
  printf '\n\n---- The voice detector is Silero VAD, https://github.com/snakers4/silero-vad, MIT ----\n'
  printf '\n\n---- The letters are Inter ----\n\n'; cat "$root/blood/packages/look/font/OFL.txt"
} >"$doc/copyright"

mkdir "$work/DEBIAN"
echo "/etc/xdg/autostart/$name.desktop" >"$work/DEBIAN/conffiles"
cat >"$work/DEBIAN/control" <<CONTROL
Package: $name
Version: $version
Architecture: amd64
Maintainer: Ghost <https://github.com/detroitpro/ghost/issues>
Installed-Size: $(du -sk --exclude=DEBIAN "$work" | cut -f1)
Depends: libc6 (>= 2.38)
Recommends: pipewire-pulse | pulseaudio, xdg-desktop-portal, xwayland
Section: utils
Priority: optional
Homepage: https://github.com/detroitpro/ghost
Description: Hold a key, talk, and the words are at your cursor
 Ghost turns speech into text on this computer. Nothing is sent anywhere.
CONTROL
dpkg-deb --root-owner-group --build "$work" "$out/${name}_${version}_amd64.deb"
