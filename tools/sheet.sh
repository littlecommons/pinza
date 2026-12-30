#!/bin/zsh
# Puts pictures side by side: tools/sheet.sh out.png height a.png b.png ...
out=$1; h=$2; shift 2; i=(); f=""; n=0
for p in "$@"; do i+=(-i $p); f+="[${n}:v]scale=-2:$h,pad=iw+16:ih:8:0:gray[v${n}];"; n=$((n+1)); done
for k in {0..$((n-1))}; do f+="[v$k]"; done
if (( n > 1 )); then f+="hstack=inputs=${n}[o]"; else f+="null[o]"; fi
ffmpeg -y -loglevel error $i -filter_complex $f -map "[o]" -frames:v 1 $out
