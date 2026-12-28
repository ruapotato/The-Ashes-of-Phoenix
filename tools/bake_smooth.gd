extends Node
## Lays the smooth parts of Ember and of the Ashlands' giants ready in assets/smooth_parts, so that no first start has to make them.
##   ./godot --headless --path . res://tools/bake_smooth.tscn -- play
## To be run after a change to scripts/gen/ember_model.gd or scripts/gen/sdf_mesher.gd.

const TO := "res://assets/smooth_parts/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TO))
	for f: String in DirAccess.get_files_at(TO):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TO + f))
	var ember := EmberModel.new()
	var key: String = ember._cache_key
	ember.free()
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 20:
		await get_tree().process_frame
	await main.goto("ashlands", true)
	for f: String in DirAccess.get_files_at("user://sdf_cache"):
		if f.begins_with("ember_") and f.ends_with("_%s.res" % key) or f.begins_with("al_"):
			ResourceSaver.save(load("user://sdf_cache/" + f), TO + f, ResourceSaver.FLAG_COMPRESS)
			print("BAKED ", f)
	get_tree().quit()
