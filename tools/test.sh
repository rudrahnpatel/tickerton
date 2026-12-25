#!/bin/bash
# tools/test.sh: every automated check, in parallel. Exits 1 if anything failed.
cd "$(dirname "$0")/.."; O=$(mktemp -d); G=${GODOT:-godot}
run() { local n=$1; shift; ( export XDG_DATA_HOME=$(mktemp -d); S=$SECONDS; timeout 75 $G --headless "$@" > "$O/$n" 2>&1; E=$?; echo "took $((SECONDS-S))s" >> "$O/$n"; echo "exit $E" >> "$O/$n" ) & }
run compile res://tests/check_all.tscn
run books -s tests/sim_probe.gd
run live -s tests/live_probe.gd
for p in lessons games cloud opening update; do run play-$p res://tests/play.tscn -- $p; done
for k in nse bse us; do run live-$k res://tests/play.tscn -- live $k; done
for p in a b rest; do run touch-$p res://tests/play.tscn -- touch $p; done
for p in 'town lessons' 'town screens' 'nse lessons' 'nse screens' 'us screens'; do run layout-${p// /-} res://tests/play.tscn -- layout $p; done
for i in 0 1 2; do run screens-$i res://tests/play.tscn -- screens $i; done
for r in '1 3' '4 6' '7 8'; do run season-${r// /-} res://tests/play.tscn -- season $r; done
wait
bad=0
for f in "$O"/*; do
  n="$(basename "$f") ($(grep -o "took .*" "$f" | cut -c6-))"; line=$(grep -E "checks,|scripts bad|worst" "$f" | tail -1)
  sed -i "/RID allocations.*leaked at exit/d" "$f"  # font cache still held when the process ends
  [[ "$f" == */play-update ]] && sed -i "/TLS handshake error/d" "$f"  # the test cuts a download off on purpose
  if grep -qE "SCRIPT ERROR|^ERROR|^FAIL|Parse Error" "$f" || ! grep -q "^exit 0" "$f" || { [ "$(basename "$f")" = compile ] && ! grep -q "scripts bad: 0" "$f"; }; then
    bad=1; echo "NOT OK  $n  $line"; grep -A3 -E "SCRIPT ERROR|^ERROR|^FAIL|Parse Error|^exit [^0]" "$f" | grep -v "GDScript backtrace" | awk '!x[$0]++' | head -14
  else echo "ok      $n  $line"; fi
done
exit $bad
