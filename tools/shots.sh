#!/bin/bash
# tools/shots.sh <WxH> <outdir> <sets...>: screenshots of every screen, sets run in parallel
R=$1; O=$2; shift 2; mkdir -p "$O"; cd "$(dirname "$0")/.."
for s in "$@"; do
  ( export XDG_DATA_HOME=$(mktemp -d); timeout ${T:-22} xvfb-run -a -s "-screen 0 ${SCREEN:-1400x1300}x24" godot --rendering-driver opengl3 --audio-driver Dummy --resolution $R res://tests/shots.tscn -- "$O" $s > "$O/$s.log" 2>&1; grep -A2 -E "SCRIPT ERROR|^ERROR" "$O/$s.log" | grep -vE "GDScript backtrace|^--" | awk "!x[\$0]++" | head -${ERRS:-8} | sed "s/^/[$s] /" ) &
done; wait
