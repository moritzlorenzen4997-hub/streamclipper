# hx.sh <name> <argumente>: Prüfung mit Bildern (braucht xvfb)
T=$(cd "$(dirname "$0")" && pwd); cd "$T/../godot"; f=$1; shift
XDG_DATA_HOME=$(mktemp -d) timeout ${N:-280} xvfb-run -a godot --path . --audio-driver Dummy --resolution 1280x576 --fixed-fps 30 --disable-vsync -s $T/$f.gd -- "$@" </dev/null 2>&1 | grep -A3 ">>\|SCRIPT ERR\|SHADER ERR\|Parse" | cut -c1-700 | head -${K:-30}
