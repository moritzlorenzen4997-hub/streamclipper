# Lädt das ganze Spiel kurz und meldet Skript- und Shaderfehler. Keine Ausgabe = gut
cd "$(dirname "$0")/../godot"; XDG_DATA_HOME=$(mktemp -d) timeout 60 godot --headless --path . --quit-after 60 </dev/null 2>&1 | grep -A2 "SCRIPT ERROR\|SHADER ERROR" | sort | uniq -c | head
