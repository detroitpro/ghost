#!/usr/bin/env bash
# Makes what people install: a Debian package, and an AppImage for every other Linux. They take the
# place of the Rust version, and of any Ghost called heka-ghost-desktop, and keep its key, its permissions and starting at login. Needs dpkg-deb, mksquashfs
# and the models that apps/read_try/test.sh downloads.
# With GHOST=FILE it packs that program and builds none. With KEY=FILE it trusts that key for updates, for tests.
# Usage: blood/apps/linux/package.sh VERSION OUT_DIR
set -euo pipefail
umask 022
version=$1
mkdir -p "$2" && out=$(cd "$2" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
models=${MODELS:-${XDG_CACHE_HOME:-$HOME/.cache}/ghost/blood}
name=blood-ghost
# The name the desktop knows Ghost by (src/renew.blood). It is that of its .desktop files.
id=heka-ghost-desktop
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
chmod 755 "$work"
put() { install -D -m "$1" "$2" "$work/$3"; } # MODE FROM TO

if [[ -z ${GHOST:-} ]]; then
  (cd "$root/blood" && blood build --release linux.main -o "$work/ghost")
  put 755 "$work/ghost" "usr/bin/$name" && rm "$work/ghost"
else put 755 "$GHOST" "usr/bin/$name"; fi
# What an entry in someone's own autostart folder calls, and the Rust version when it starts again after its last update.
printf '#!/bin/sh\nexec /usr/bin/blood-ghost\n' >"$work/old" && put 755 "$work/old" "usr/bin/$id" && rm "$work/old"
put 644 "$models/en-ru-uk.tzf" usr/share/ghost/en-ru-uk.tzf
put 644 "$models/silero_vad.onnx" usr/share/ghost/silero_vad.onnx
put 644 "${KEY:-$here/release.pub}" usr/share/ghost/release.pub
echo "$version" >"$work/version" && put 644 "$work/version" usr/share/ghost/version && rm "$work/version"
put 644 "$here/dev.heka.ghost.policy" usr/share/polkit-1/actions/dev.heka.ghost.policy
for file in extension.js metadata.json; do
  put 644 "$root/apps/desktop/gnome-shell/ghost-desktop@heka.dev/$file" \
    "usr/share/gnome-shell/extensions/ghost-desktop@heka.dev/$file"
done
put 644 "$root/blood/packages/look/icon.svg" "usr/share/icons/hicolor/scalable/apps/$id.svg"

entry() { # NAME EXTRA...
  printf '%s\n' '[Desktop Entry]' 'Type=Application' "Name=$1" 'Comment=Hold a key, talk, and the words are at your cursor' \
    'Exec=blood-ghost' "Icon=$id" 'Terminal=false' "${@:2}"
}
mkdir -p "$work"/usr/share/applications "$work/etc/xdg/autostart"
entry Ghost 'Categories=Utility;' >"$work/usr/share/applications/$id.desktop"
# The desktop lets Ghost have Escape under a name of its own, and a name counts only with a file like this.
entry 'Ghost: stop dictating' 'NoDisplay=true' >"$work/usr/share/applications/$id.Cancel.desktop"
entry Ghost 'NoDisplay=true' >"$work/etc/xdg/autostart/$id.desktop"

doc=$work/usr/share/doc/$name
mkdir -p "$doc"
{
  echo 'Ghost: https://github.com/detroitpro/ghost'; echo; cat "$root/LICENSE"
  printf '\n\n---- The speech model and the code that runs it come from TinyASR ----\n\n'
  cat "$root/blood/packages/tinyasr/NOTICE" "$root/blood/packages/tinyasr/LICENSE"
  printf '\n\n---- The voice detector is Silero VAD, https://github.com/snakers4/silero-vad, MIT ----\n'
  printf '\n\n---- The letters are Inter ----\n\n'; cat "$root/blood/packages/look/font/OFL.txt"
} >"$doc/copyright"

# The AppImage is the same folder, packed, behind a small program that opens it. That one needs nothing installed.
runtime=$models/appimage-runtime-20251108
if [[ ! -s $runtime ]]; then
  curl -fsSL https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-x86_64 -o "$work/runtime"
  echo "2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d  $work/runtime" | sha256sum -c - >/dev/null
  mv "$work/runtime" "$runtime"
fi
image=$out/${name}_${version}_amd64.AppImage
cp -r "$work" "$work.dir" && trap 'rm -rf "$work" "$work.dir"' EXIT
# What only a package can use.
rm -r "$work.dir/etc" "$work.dir/usr/share/polkit-1" "$work.dir/usr/bin/$id"
# The Rust version's entry for starting at login says --hidden.
printf '#!/bin/sh\nif [ "$1" = --hidden ]; then shift; fi\nexec "$APPDIR/usr/bin/blood-ghost" "$@"\n' >"$work.dir/AppRun"
chmod 755 "$work.dir/AppRun"
cp "$work.dir/usr/share/applications/$id.desktop" "$work.dir/usr/share/icons/hicolor/scalable/apps/$id.svg" "$work.dir/"
mksquashfs "$work.dir" "$work.fs" -all-root -noappend -comp zstd -quiet -no-progress >/dev/null
cat "$runtime" "$work.fs" >"$image" && rm "$work.fs"
chmod 755 "$image"

mkdir "$work/DEBIAN"
echo "/etc/xdg/autostart/$id.desktop" >"$work/DEBIAN/conffiles"
cat >"$work/DEBIAN/control" <<CONTROL
Package: $name
Version: $version
Architecture: amd64
Maintainer: Ghost <https://github.com/detroitpro/ghost/issues>
Installed-Size: $(du -sk --exclude=DEBIAN "$work" | cut -f1)
Depends: libc6 (>= 2.38)
Conflicts: $id
Replaces: $id
Provides: $id
Recommends: curl | wget, pipewire-pulse | pulseaudio, pkexec, xdg-desktop-portal, xwayland
Section: utils
Priority: optional
Homepage: https://github.com/detroitpro/ghost
Description: Hold a key, talk, and the words are at your cursor
 Ghost turns speech into text on this computer. What you say never leaves it.
CONTROL
# The models hardly get smaller, however hard one tries, so it may be quick.
dpkg-deb --root-owner-group -Zzstd -z12 --build "$work" "$out/${name}_${version}_amd64.deb"
