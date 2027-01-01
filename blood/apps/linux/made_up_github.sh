# Releases for tests, with a key made for each test. To be read by another script, after it has set GHOST
# to a program. Needs minisign and what package.sh needs.
# shellcheck shell=bash

linux=$(dirname "${BASH_SOURCE[0]}")

make_key() { # FOLDER
  export KEYS=$1
  # Since version 2 minisign makes another kind of key, unless it is told to make the kind Ghost has.
  local kind=()
  [[ $(minisign -v) != "minisign 2"* ]] || kind=(-E)
  minisign -G "${kind[@]}" -W -f -p "$KEYS/release.pub" -s "$KEYS/key" >/dev/null
}
pack() { KEY=$KEYS/release.pub "$linux/package.sh" "$1" "$2" >/dev/null; } # VERSION OUT_DIR
sign() { # FILE VERSION [WHAT IT SAYS IT IS]
  minisign -S -s "$KEYS/key" -m "$1" -x "$1.minisig" \
    -t "$(printf 'timestamp:1798761600\tfile:%s\tversion:%s' "${3:-$(basename "$1")}" "$2")" >/dev/null
}
list() { # VERSION KIND FILE: what GitHub says is the newest
  printf '{"version":"%s","notes":"","pub_date":"2027-01-01T00:00:00Z","platforms":{"linux-x86_64-%s":{"signature":"%s","url":"%s"}}}' \
    "$1" "$2" "$(base64 -w0 "$3.minisig")" "https://github.com/detroitpro/ghost/releases/download/v$1/$(basename "$3")" >"$(dirname "$3")/latest.json"
}
