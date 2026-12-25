#!/bin/bash
# tools/build.sh [Linux Windows Android Web]: release builds into build/<platform>/
# Needs Godot 4.7.2 with export templates. Android also needs the SDK and Java paths
# set in the Godot editor settings, and a signing key:
#   GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD
cd "$(dirname "$0")/.."; G=${GODOT:-godot}
[ $# -eq 0 ] && set -- Linux Windows Android Web
declare -A OUT=([Linux]=linux/Tickerton.x86_64 [Windows]=windows/Tickerton.exe [Android]=android/Tickerton.apk [Web]=web/index.html)
mkdir -p build && touch build/.gdignore
# Android is built with Gradle, because of the Google sign-in library. The first build downloads a lot.
T=(); [ -d android/build ] || T=(--install-android-build-template)
timeout 90 "$G" --headless --import >/dev/null 2>&1
bad=0
for p in "$@"; do
  mkdir -p "build/$(dirname "${OUT[$p]}")"
  X=(); [ "$p" = Android ] && X=("${T[@]}")
  ( timeout 580 "$G" --headless "${X[@]}" --export-release "$p" "build/${OUT[$p]}" > "build/$p.log" 2>&1; echo "exit $?" >> "build/$p.log" ) &
done; wait
# The web engine is 40 MB raw. web/shell.html unpacks the .gz in the browser.
[ -f build/web/index.wasm ] && gzip -9 -n -f build/web/index.wasm
for p in "$@"; do
  if grep -q "^exit 0" "build/$p.log" && ! grep -qE "^ERROR|SCRIPT ERROR" "build/$p.log" && [ -s "build/${OUT[$p]}" ]; then
    echo "ok      $p  $(du -h "build/${OUT[$p]}" | cut -f1)"
  else bad=1; echo "NOT OK  $p"; grep -E "ERROR|WARNING|^exit" -A2 "build/$p.log" | head -12; fi
done
exit $bad
