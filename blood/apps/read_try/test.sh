#!/usr/bin/env bash
# Reads a recording with the real model. feathers.pcm is from Google's FLEURS (en_us, test), CC BY 4.0. Downloads the model once (33 MB) to ~/.cache/ghost/blood.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cache=${XDG_CACHE_HOME:-$HOME/.cache}/ghost/blood
model=$cache/en-ru-uk.tzf
commit=c2e03f26442ab2e4b9e14c3919a85eede2f86d84
mkdir -p "$cache"
if [[ ! -f $model ]]; then
  curl -fsSL "https://github.com/dkaraush/tinyasr/raw/$commit/models/en-ru-uk.tzf.gz" | gunzip >"$model.part"
  echo "78ab8bfdf294829dcc804ec9403283bb9ce4e69483ea59812c49ea5934b7ee69  $model.part" | sha256sum -c --quiet
  mv "$model.part" "$model"
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
(cd "$here/../.." && blood build --release read_try.main -o "$work/read_try")
want="Many people don't think about them as dinosaurs because they have feathers and can fly."
got=$("$work/read_try" "$model" "$here/feathers.pcm" | cut -f4)
if [[ $got == "$want" ]]; then echo "ok   $got"; else echo "FAIL $got"; exit 1; fi
