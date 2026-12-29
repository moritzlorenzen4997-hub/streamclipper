extends SceneTree
func _initialize() -> void:
	var M = load("res://skripte/moebel.gd"); var o := "class_name Moebelmasse\n# erzeugt aus moebel.gd (tools/moebelmasse.gd): Stück -> [halbe Breite, Tiefe, Höhe, steht im Weg]\nconst M := {"; var l := []
	for m in M.new().get_script().get_script_method_list():
		if m.name.begins_with("_") and m.args.is_empty() and not m.name in ["_index", "_init"]:
			var x = M.hol(m.name.substr(1)); l.append("\"%s\": [%.2f, %.2f, %.2f, %d]" % [m.name.substr(1), x.hw, x.tf, x.ho, int(x.fest)])
	var f := FileAccess.open("res://skripte/moebelmasse.gd", FileAccess.WRITE); f.store_string(o + ", ".join(l) + "}\n"); f.close(); print(l.size(), " Stücke"); quit()
