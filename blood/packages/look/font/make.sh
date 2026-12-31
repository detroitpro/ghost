#!/usr/bin/env bash
# Makes src/inter.blood from Inter Medium 4 (https://github.com/rsms/inter): Latin, Cyrillic and the signs dictations use.
# Usage: make.sh Inter-Medium.ttf. Needs uv.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
letters=U+0020-007E,U+00A0-017F,U+0218-021B,U+0400-045F,U+0490,U+0491,U+04D8,U+04D9
signs=U+2010-2015,U+2018-201E,U+2022,U+2026,U+2039,U+203A,U+20AC,U+20BD,U+2116,U+2122,U+2192
uvx --from fonttools pyftsubset "$1" --unicodes="$letters,$signs" --layout-features='' --no-hinting --desubroutinize \
  --drop-tables+=GPOS,GSUB,GDEF,DSIG,STAT,meta --name-IDs=0,1,2,13,14 --output-file="$work/inter.ttf"
{
  echo "/// Inter Medium, cut down by font/make.sh. SIL Open Font License 1.1: font/OFL.txt."
  echo "namespace look"
  echo
  echo "priv const INTER: str = \"$(base64 -w0 "$work/inter.ttf")\""
} >"$here/../src/inter.blood"
