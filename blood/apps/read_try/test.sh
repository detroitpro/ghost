#!/usr/bin/env bash
# Reads a recording with the real model. feathers.pcm and graffiti.pcm are from Google's FLEURS
# (en_us and ru_ru, test), CC BY 4.0.
# Downloads the models once (35 MB) to ~/.cache/ghost/blood.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cache=${XDG_CACHE_HOME:-$HOME/.cache}/ghost/blood
from=https://github.com/dkaraush/tinyasr/raw/c2e03f26442ab2e4b9e14c3919a85eede2f86d84/models
mkdir -p "$cache"
get() { # name, sha256
  [[ -f $cache/$1 ]] && return
  curl -fsSL "$from/$1.gz" | gunzip >"$cache/$1.part"
  echo "$2  $cache/$1.part" | sha256sum -c --quiet
  mv "$cache/$1.part" "$cache/$1"
}
get en-ru-uk.tzf 78ab8bfdf294829dcc804ec9403283bb9ce4e69483ea59812c49ea5934b7ee69
get silero_vad.onnx f6f4407b41e05e277e7f5cfd9b9ae957b1dfe763c6076a934734c0b448e09b31
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
(cd "$here/../.." && blood build --release read_try.main -o "$work/read_try")
want="Many people don't think about them as dinosaurs because they have feathers and can fly."
failed=0
for voice in "" "$cache/silero_vad.onnx"; do # In one go, and read along as in a dictation.
  got=$("$work/read_try" "$cache/en-ru-uk.tzf" ${voice:+"$voice"} "$here/feathers.pcm" | cut -f4)
  if [[ $got == "$want" ]]; then echo "ok   $got"; else echo "FAIL $got"; failed=1; fi
done
# The live mode hears the same words here, and puts no full stop where the sound ends.
got=$(STREAM=1 "$work/read_try" "$cache/en-ru-uk.tzf" "$here/feathers.pcm" | cut -f4)
if [[ ${got%.} == "${want%.}" ]]; then echo "ok   live: $got"; else echo "FAIL live: $got"; failed=1; fi
got=$("$work/read_try" "$cache/en-ru-uk.tzf:ru" "$here/graffiti.pcm" | cut -f4)
want="Не оскверняйте это место, нанося или выцарапывая граффити на объекты вокруг."
if [[ $got == "$want" ]]; then echo "ok   $got"; else echo "FAIL $got"; failed=1; fi
exit "$failed"
