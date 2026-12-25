#!/bin/bash
# tools/test.sh: every automated check, in parallel. Exits 1 if anything failed.
cd "$(dirname "$0")/.."; O=$(mktemp -d); G=${GODOT:-godot}
run() { local n=$1; shift; ( export XDG_DATA_HOME=$(mktemp -d); timeout 110 $G --headless "$@" > "$O/$n" 2>&1; echo "exit $?" >> "$O/$n" ) & }
run compile res://tests/check_all.tscn
run books -s tests/sim_probe.gd
for p in lessons games season screens; do run $p res://tests/play.tscn -- $p; done
wait
bad=0
for f in "$O"/*; do
  n=$(basename "$f"); line=$(grep -E "checks,|scripts bad|worst" "$f" | tail -1)
  sed -i "/RID allocations.*leaked at exit/d" "$f"  # font cache still held when the process ends
  if grep -qE "SCRIPT ERROR|^ERROR|^FAIL|Parse Error" "$f" || ! grep -q "^exit 0" "$f" || { [ $n = compile ] && ! grep -q "scripts bad: 0" "$f"; }; then
    bad=1; echo "NOT OK  $n  $line"; grep -A3 -E "SCRIPT ERROR|^ERROR|^FAIL|Parse Error|^exit [^0]" "$f" | grep -v "GDScript backtrace" | awk '!x[$0]++' | head -14
  else echo "ok      $n  $line"; fi
done
exit $bad
