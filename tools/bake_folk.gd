extends Node
## Makes every piece the townspeople are put together from and stores them (FolkMesh.PACK), so that nobody waits for it in the
## game. Run it after changing scripts/gen/folk_mesh.gd, face_mesh.gd or folk_looks.gd:
##   ./godot --headless --path . res://tools/bake_folk.tscn
## It walks through everybody known, and through chance people of every kind.

func _ready() -> void:
	var t := Time.get_ticks_msec()
	FolkMesh._parts = {"none": FolkMesh.Sheet.new().mesh()}
	for e: Array in FolkLooks.PEOPLE:
		var small: bool = str(e[2].get("do", "")) in ["pigtails", "mop", "bob"] or str(e[2].get("wear", "")) == "smock"
		for extra: Dictionary in [{}, {"apron": true}, {"hat": "straw"}, {"hat": "cap"}, {"hat": "hood"}, {"beard": true, "staff": true}, {"scale": 0.72} if small else {}, {"scale": 0.72, "hat": "cap"} if small else {}, {"basket": true}]:
			var look: Dictionary = {"robe": e[0], "hair": e[1]}
			look.merge(extra)
			Villager.new(look, []).free()
	Villager.new({"robe": Color(0.62, 0.12, 0.10), "hair": Color(0.9, 0.9, 0.86), "beard": true, "staff": true, "hat": "crest", "scale": 1.15}, []).free()
	for look: Dictionary in GorgeFolk.LOOKS:          # people who are not in the list, and so are dressed by chance
		Villager.new(look, []).free()
	FolkMesh.ember_head()
	for sx: float in [1.0, -1.0]:
		FolkMesh.ember_eye(sx)
	var keep: Dictionary = {}
	for id: String in FolkMesh._parts:
		if id != "none":
			keep[id] = FolkMesh._parts[id]
	var pack := Resource.new()
	pack.set_meta("mark", FolkMesh.mark())
	pack.set_meta("parts", keep)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets"))
	var err: int = ResourceSaver.save(pack, FolkMesh.PACK, ResourceSaver.FLAG_COMPRESS)
	print("folk: %d pieces in %d ms, saved %s (%d kB)" % [keep.size(), Time.get_ticks_msec() - t, error_string(err), FileAccess.get_file_as_bytes(FolkMesh.PACK).size() / 1024])
	get_tree().quit()
