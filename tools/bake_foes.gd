extends Node
## Makes the shapes of every ordinary foe (FoeKit.PACKED) and stores them (FoeKit.PACK), so that no dungeon's first
## load, nor the field's, waits while a doorman or a huffer is put together. Run it after changing one of those scripts:
##   ./godot --headless --path . res://tools/bake_foes.tscn

func _ready() -> void:
	var t := Time.get_ticks_msec()
	FoeKit._pack_read = true            # (made afresh here, not read from the old file)
	FoeKit._shapes.clear()
	var host := Node3D.new()
	add_child(host)
	var made: Array = []
	for k: String in ["doorman", "huffer", "hark", "gloam", "sinker", "skimmer", "lodger", "boot", "kettle", "jar", "dropnest", "twigs"]:
		made.append_array(DungeonFoes.make(k, host, Vector3(0, -500, 0)))
	var keep: Dictionary = FoeKit._shapes.duplicate()
	for e: Variant in made:
		(e as Node).free()
	var pack := Resource.new()
	pack.set_meta("mark", FoeKit.pack_mark())
	pack.set_meta("shapes", keep)
	var err: int = ResourceSaver.save(pack, FoeKit.PACK, ResourceSaver.FLAG_COMPRESS)
	print("foes: %d shapes in %d ms, saved %s (%d kB)" % [keep.size(), Time.get_ticks_msec() - t, error_string(err), FileAccess.get_file_as_bytes(FoeKit.PACK).size() / 1024])
	get_tree().quit()
