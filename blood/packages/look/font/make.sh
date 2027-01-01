#!/usr/bin/env bash
# Makes src/inter.blood from Inter Medium 4 (https://github.com/rsms/inter): Latin, Cyrillic and the signs dictations use.
# And src/caslon.blood from Libre Caslon Condensed (https://github.com/ertekinno/libre-caslon-condensed): capitals and digits.
# Usage: make.sh Inter-Medium.ttf LibreCaslonCondensed-Medium.ttf. Needs uv.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
make() { # FONT SIGNS NAME WORDS
  uvx --from fonttools pyftsubset "$1" --unicodes="$2" --layout-features='' --no-hinting --desubroutinize \
    --drop-tables+=GPOS,GSUB,GDEF,DSIG,STAT,meta --name-IDs=0,1,2,13,14 --output-file="$work/$3.ttf"
  {
    echo "/// $4"
    echo "namespace look"
    echo
    echo "priv const ${3^^}: str = \"$(base64 -w0 "$work/$3.ttf")\""
  } >"$here/../src/$3.blood"
}
letters=U+0020-007E,U+00A0-017F,U+018F,U+0259,U+0218-021B,U+0400-045F,U+0490,U+0491,U+04D8,U+04D9
signs=U+2010-2015,U+2018-201E,U+2022,U+2026,U+2039,U+203A,U+20AC,U+20BD,U+2116,U+2122,U+2192
make "$1" "$letters,$signs" inter "Inter Medium, cut down by font/make.sh. SIL Open Font License 1.1: font/OFL.txt."
make "$2" U+0020,U+0027,U+002C,U+002E,U+0030-0039,U+003F,U+0041-005A,U+2019 caslon \
  "Libre Caslon Condensed, capitals and digits only. SIL Open Font License 1.1: font/OFL-caslon.txt."
