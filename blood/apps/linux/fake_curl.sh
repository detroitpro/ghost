#!/bin/sh
# Stands in for curl in tests. What would come from Ghost's releases comes from the folder $GITHUB, and TinyASR's files from
# the folder $TONGUES, in pieces, so that one can see how far it is.
while [ $# -gt 1 ]; do
  if [ "$1" = --output ]; then to=$2; fi
  shift
done
case $1 in
  https://github.com/detroitpro/ghost/releases/*) exec cp "$GITHUB/${1##*/}" "$to" ;;
  https://github.com/dkaraush/tinyasr/raw/*/models/*)
    from=$TONGUES/${1##*/} part=$(($(stat -c %s "$TONGUES/${1##*/}") / 12 + 1)) i=0
    : >"$to"
    while [ $i -lt 12 ]; do dd if="$from" bs=$part skip=$i count=1 2>/dev/null >>"$to"; i=$((i + 1)); sleep 0.2; done
    exit 0 ;;
esac
echo "nobody should ask for $1" >&2
exit 1
