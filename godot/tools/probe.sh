#!/bin/bash
# Installiert die APK im Android-Emulator, beginnt ein Spiel und macht Bildschirmfotos
set -u
P=de.schattenklinge.godot; mkdir -p probe "$HOME/avd"; export ANDROID_AVD_HOME="$HOME/avd"; export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
IMG="system-images;android-35;google_apis;x86_64"
(yes || true) | sdkmanager --install emulator platform-tools "$IMG" > /dev/null
echo no | avdmanager create avd -n t -k "$IMG" -d pixel_6 > /dev/null
emulator -avd t -no-window -no-audio -no-boot-anim -no-snapshot -gpu ${GPU:-swiftshader_indirect} -memory 6144 -cores 4 -partition-size 6000 > probe/emulator.txt 2>&1 &
timeout 200 adb wait-for-device; timeout 300 bash -c 'until [ "$(adb shell getprop sys.boot_completed | tr -d "\r")" = 1 ]; do sleep 2; done'
adb shell settings put global window_animation_scale 0; adb shell settings put secure immersive_mode_confirmations confirmed; adb shell cmd connectivity airplane-mode enable || true
adb install ${APK:-probe.apk}; adb logcat -c; adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 > /dev/null
foto(){ adb exec-out screencap -p > "probe/$1.png"; }
for i in $(seq 1 110); do sleep 5; [ $i = 5 ] && foto 0-laden; adb logcat -d -s godot:* | grep -q "SK bereit" && break; done
sleep 35; foto 1-titel; read -r B H <<< "$(python3 -c "
import struct;d=open('probe/1-titel.png','rb').read(24);print(*struct.unpack('>II',d[16:24]))")"
tipp(){ adb shell input tap $((B * $1 / 1000)) $((H * $2 / 1000)); sleep "$3"; }
tipp 237 643 6; adb logcat -d -s godot:* | grep -q "SK Figurwahl" || tipp 237 643 6; sleep 6; foto 2-start
# Figur erstellen: zweimal Weiter, dann Aufbrechen; danach die Begrüßung wegtippen
for i in 1 2 3; do tipp 897 928 8; done; sleep 6; foto 2b-vorspann; tipp 910 135 20; for i in 1 2 3 4 5 6; do tipp 500 860 3; done; sleep 6; foto 3-spiel
adb shell input swipe $((B/6)) $((H*3/4)) $((B/6)) $((H/3)) 5000; sleep 1; foto 4-gelaufen; tipp 812 733 1; foto 4a-zauber; sleep 1; foto 4b-zauber; adb shell input keyevent 4; sleep 3; foto 5-menue
echo "Läuft: $(adb shell pidof $P)"; adb logcat -d -s godot:* GodotEngine:* Godot:* AndroidRuntime:E DEBUG:* TextToSpeech:E > probe/log.txt; grep -v "^-" probe/log.txt | cut -c1-260 | tail -70
for f in probe/*.png; do convert "$f" -resize 900x -quality 60 k.jpg && echo "BILD $(basename "$f") $(base64 -w0 k.jpg)"; done
grep "SK Erweiterungen\|loading extension" probe/log.txt; F=$(grep -c "Error loading extension" probe/log.txt)
A=$(adb shell pidof $P); adb emu kill || true; [ -n "$A" ] && [ "$F" = 0 ]
