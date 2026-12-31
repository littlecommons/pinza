#!/bin/zsh
# Pictures of the app in a chosen state. Usage: tools/shoot.sh <simulator> <folder> "name|arguments" ...
# The arguments are listed in App/Shared/Rehearsals.swift. The app says when it is ready; WAIT=seconds waits longer. A foldable needs DISPLAY_ID=1 (closed) or 3 (open).
s=$1; out=$2; shift 2; mkdir -p $out
for x in "$@"; do
  name=${x%%|*}; a=(${=${x#*|}})
  rm -f $out/.ready
  xcrun simctl launch --terminate-running-process $s com.may.closet.dev -skip-intro -library ${LIBRARY:-shots} -ready ${out:A}/.ready $a >/dev/null || exit 1
  for i in {1..60}; do [[ -e $out/.ready ]] && break; sleep 0.5; done; [[ -e $out/.ready ]] || echo "$name: not ready"
  sleep ${WAIT:-0}; xcrun simctl io $s screenshot ${DISPLAY_ID:+--display=$DISPLAY_ID} $out/$name.png >/dev/null 2>&1
done
