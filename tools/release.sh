#!/bin/bash
# tools/release.sh <version> <notes.md>: builds all four, checks them, and publishes them as the GitHub
# release v<version>, which installed copies then offer as an update (scripts/updater.gd).
#   tools/release.sh 1.2.0 notes.md
#   DRY=1 tools/release.sh 1.2.0 notes.md     # everything except the commit, the push and the release
#   VIA=branch tools/release.sh 1.2.0 notes.md   # leave the files for the "Publish release" button on GitHub's Actions page
# The version is written into the project here. Needs key.properties (see docs/releasing.md), gh, and
# what tools/build.sh needs. The notes are shown in the game, so write them for players: short "- " points.
set -euo pipefail
cd "$(dirname "$0")/.."
die() { echo "$*" >&2; exit 1; }
v="${1:-}"; notes="${2:-}"; repo=$(sed -n 's/^const REPO := "\(.*\)"/\1/p' scripts/updater.gd); out=build/release
[[ "$v" =~ ^[0-9]+\.[0-9]{1,2}\.[0-9]{1,2}$ ]] || die "Give a version like 1.2.0"
[ -s "$notes" ] || die "Give a file with what is new"
[ -f key.properties ] || die "key.properties is missing. Android would refuse the update. See docs/releasing.md"
[ -n "${DRY:-}" ] || [ -z "$(git status --porcelain)" ] || die "Commit your changes first"
[ -f google.cfg ] || echo "Note: no google.cfg here, so the Windows, Linux and web builds cannot sign in with Google by themselves."
key() { sed -n "s/^$1=//p" key.properties; }
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$(key storeFile)" GODOT_ANDROID_KEYSTORE_RELEASE_USER="$(key keyAlias)" GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(key storePassword)"

# Android only takes an update with a higher number: 1.2.3 is 10203
IFS=. read -r a b c <<< "$v"; code=$((a * 10000 + b * 100 + c))
sed -i "s|^config/version=.*|config/version=\"$v\"|" project.godot
sed -i "s|^version/code=.*|version/code=$code|" export_presets.cfg
tools/build.sh

rm -rf "$out"; mkdir -p "$out"
cp build/android/Tickerton.apk "$out/tickerton-$v.apk"
(cd build/linux && zip -9 -q "../release/tickerton-$v-linux.zip" Tickerton.x86_64) &
(cd build/windows && zip -9 -q "../release/tickerton-$v-windows.zip" Tickerton.exe) &
(cd build/web && zip -9 -q -r "../release/tickerton-$v-web.zip" . -x '*.import') &
wait
for f in "$out"/*.zip; do unzip -tq "$f" >/dev/null || die "$f is broken"; done

# The key every installed copy knows. With another one, nobody could update.
want=d7747baab545db833d6afd84fd44ab7ec0c99d2b25283210cd963a33f0bf756d
bt=$(ls -d "${ANDROID_HOME:-$HOME/Android/Sdk}"/build-tools/* | sort -V | tail -1)
got=$("$bt/apksigner" verify --print-certs "$out/tickerton-$v.apk" 2>/dev/null | sed -n 's/^Signer #1 certificate SHA-256 digest: //p')
[ "$got" = "$want" ] || die "The APK is signed with another key: $got"
says=$("$bt/aapt2" dump badging "$out/tickerton-$v.apk" 2>/dev/null)
[[ "$says" == *"versionCode='$code' versionName='$v'"* ]] || die "The APK does not say it is $v ($code)"
[[ "$says" == *REQUEST_INSTALL_PACKAGES* ]] || die "The APK may not ask to install updates"

{ cat "$notes"; cat <<X2

---

**Install**

| | File | |
|---|---|---|
| Android 7 or newer | \`tickerton-$v.apk\` | Open it and allow installs from your browser when asked. |
| Windows 10 or newer | \`tickerton-$v-windows.zip\` | Unpack, then open \`Tickerton.exe\`. It is not code-signed, so if Windows warns, choose *More info*, then *Run anyway*. |
| Linux | \`tickerton-$v-linux.zip\` | Unpack, then open \`Tickerton.x86_64\`. |
| Web | \`tickerton-$v-web.zip\` | For putting it on a web host. Practice town only. |

From 1.1.0 on, the Android, Windows and Linux versions update themselves.
X2
} > "$out/notes.md"
ls -lh "$out"
[ -z "${DRY:-}" ] || { echo "Dry run: nothing published."; exit 0; }

git diff --quiet || git commit -qam "Version $v"
git push -q origin HEAD
if [ "${VIA:-}" = branch ]; then
  t=$(mktemp -d); cp "$out"/* "$t"; echo "$v" > "$t/version"; git rev-parse HEAD > "$t/commit"
  (cd "$t" && sha256sum tickerton-* notes.md > SHA256SUMS && git init -q -b release-files && git add -A \
    && git -c user.name="$(git -C "$OLDPWD" log -1 --format=%an)" -c user.email="$(git -C "$OLDPWD" log -1 --format=%ae)" commit -qm "Files for $v")
  git fetch -q "$t" release-files && git push -q -f origin FETCH_HEAD:refs/heads/release-files; rm -rf "$t"
  echo "Now press Run workflow: https://github.com/$repo/actions/workflows/release.yml"; exit 0
fi
gh release create "v$v" "$out"/tickerton-* --repo "$repo" --title "Tickerton $v" --notes-file "$out/notes.md" --target "$(git rev-parse HEAD)"
