# lauf.sh <name> <argumente>: Prüfung ohne Bild. N Sekunden Höchstdauer, K Zeilen Ausgabe
T=$(cd "$(dirname "$0")" && pwd); cd "$T/../godot"; f=$1; shift
XDG_DATA_HOME=$(mktemp -d) timeout ${N:-100} godot --headless --path . --fixed-fps 60 -s $T/$f.gd -- "$@" </dev/null 2>&1 | grep -A3 "FALLE\|SCRIPT ERR\|Parse\|KANTE\|^>>\|^BOT\|^ZER" | cut -c1-900 | head -${K:-30}
