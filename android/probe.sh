#!/bin/bash
# Installiert die APK in einem Android-Emulator, startet ein Abenteuer und macht Bildschirmfotos
set -eu
mkdir -p probe "$HOME/avd"; export ANDROID_AVD_HOME="$HOME/avd"; export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
IMG="system-images;android-35;google_apis;x86_64"
(yes || true) | sdkmanager --install emulator platform-tools "$IMG" > /dev/null
echo no | avdmanager create avd -n t -k "$IMG" -d pixel_6 > /dev/null
emulator -avd t -no-window -no-audio -no-boot-anim -no-snapshot -gpu ${GPU:-swiftshader_indirect} -memory 6144 -cores 4 > probe/emulator.txt 2>&1 &
sleep 15; cat probe/emulator.txt; timeout 200 adb wait-for-device; timeout 300 bash -c 'until [ "$(adb shell getprop sys.boot_completed | tr -d "\r")" = 1 ]; do sleep 2; done'
adb shell settings put global window_animation_scale 0; adb shell settings put secure immersive_mode_confirmations confirmed
# Flugmodus: Das Spiel muss ohne Internet laufen
adb shell cmd connectivity airplane-mode enable || true
adb install Schattenklinge.apk; adb logcat -c; adb shell am start -W -n de.schattenklinge.spiel/.MainActivity
adb forward tcp:9222 "localabstract:webview_devtools_remote_$(adb shell pidof de.schattenklinge.spiel | tr -d '\r')" || true
(cd /tmp && npm init -y > /dev/null && npm i ws@8 > /dev/null 2>&1); NODE_PATH=/tmp/node_modules node android/probe.js || F=1
adb logcat -d -s Schattenklinge:* AndroidRuntime:E chromium:E TextToSpeech:* > probe/log.txt; tail -60 probe/log.txt
# Verkleinerte Bilder zusätzlich ins Protokoll, damit man sie ohne Herunterladen prüfen kann
for f in probe/*.png; do convert "$f" -resize 900x -quality 60 k.jpg && echo "BILD $(basename "$f") $(base64 -w0 k.jpg)"; done
adb emu kill || true; exit ${F:-0}
