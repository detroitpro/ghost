#!/bin/sh
# Stands in for curl in update_test.sh: what would come from GitHub comes from the folder $GITHUB.
while [ $# -gt 1 ]; do
  if [ "$1" = --output ]; then to=$2; fi
  shift
done
case $1 in https://github.com/detroitpro/ghost/releases/*) exec cp "$GITHUB/${1##*/}" "$to" ;; esac
echo "nobody should ask for $1" >&2
exit 1
