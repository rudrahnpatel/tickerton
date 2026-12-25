#!/bin/bash
# Compiles addons/tickerton_google/java into tickerton_google.aar.
# Needs: a JDK, curl, zip, ANDROID_HOME with platforms/android-36, and Godot's Android build template
# (Project > Install Android Build Template) for the library the plugin talks to.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${ANDROID_HOME:?set ANDROID_HOME to your Android SDK}"
w=build/android_plugin; mkdir -p $w/jars $w/classes $w/aar
maven=https://dl.google.com/dl/android/maven2/com/google/android/gms
for x in play-services-auth:22.0.0 play-services-base:18.5.0 play-services-basement:18.4.0 play-services-tasks:18.2.0; do
  n=${x%:*}; v=${x#*:}
  [ -f $w/jars/$n.jar ] || { curl -fsSL -o $w/$n.aar $maven/$n/$v/$n-$v.aar; unzip -p $w/$n.aar classes.jar > $w/jars/$n.jar; }
done
[ -f $w/jars/godot.jar ] || unzip -p android/build/libs/release/godot-lib.template_release.aar classes.jar > $w/jars/godot.jar
rm -rf $w/classes/* $w/aar/*
javac --release 11 -Xlint:-options -cp "$ANDROID_HOME/platforms/android-36/android.jar:$(echo $w/jars/*.jar | tr ' ' ':')" \
  -d $w/classes $(find addons/tickerton_google/java -name '*.java')
(cd $w/classes && zip -qrX ../aar/classes.jar .)
cat > $w/aar/AndroidManifest.xml <<'X'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="com.tickerton.google">
    <uses-sdk android:minSdkVersion="24" />
    <application>
        <meta-data android:name="org.godotengine.plugin.v2.TickertonGoogle" android:value="com.tickerton.google.TickertonGoogle" />
    </application>
</manifest>
X
touch $w/aar/R.txt
rm -f addons/tickerton_google/tickerton_google.aar
(cd $w/aar && zip -qrX ../../../addons/tickerton_google/tickerton_google.aar .)
ls -l addons/tickerton_google/tickerton_google.aar
