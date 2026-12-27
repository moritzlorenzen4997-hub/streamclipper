#!/bin/bash
# Baut kreuzfeuer.apk ohne Android Studio.
# Ubuntu: apt-get install aapt apksigner zipalign dalvik-exchange libandroid-23-java default-jdk-headless
set -euo pipefail
cd "$(dirname "$0")"
JAR=${ANDROID_JAR:-/usr/lib/android-sdk/platforms/android-23/android.jar}
KEY=${KEYSTORE:-$PWD/debug.keystore}   # nur Testschlüssel; für den Play Store einen eigenen, geheimen verwenden
B=$(mktemp -d); trap 'rm -rf "$B"' EXIT
mkdir -p "$B/assets/js" "$B/assets/fonts" "$B/cls" "$B/apk"
cp ../index.html "$B/assets/"; cp ../js/*.js "$B/assets/js/"; cp ../fonts/*.woff2 "$B/assets/fonts/"
javac -nowarn -source 8 -target 8 -bootclasspath "$JAR" -d "$B/cls" $(find src -name '*.java') 2>&1 | grep -v -e warning -e 'Picked up' || true
dalvik-exchange --dex --min-sdk-version=24 --output="$B/apk/classes.dex" "$B/cls"
aapt package -f -M AndroidManifest.xml -S res -A "$B/assets" -I "$JAR" -F "$B/raw.apk"
(cd "$B/apk" && aapt add "$B/raw.apk" classes.dex >/dev/null)
zipalign -f -p 4 "$B/raw.apk" "$B/al.apk"
[ -f "$KEY" ] || keytool -genkeypair -keystore "$KEY" -storepass android -keypass android -alias debug -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Kreuzfeuer Debug" 2>/dev/null
apksigner sign --ks "$KEY" --ks-pass pass:android --key-pass pass:android --min-sdk-version 24 --out ../kreuzfeuer.apk "$B/al.apk"
rm -f ../kreuzfeuer.apk.idsig
apksigner verify --verbose --min-sdk-version 24 ../kreuzfeuer.apk | head -4
