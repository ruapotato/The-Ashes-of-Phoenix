extends Node
## Writes down how the dice lie at the start of every patch of grass (scripts/world/grass_lots.gd).
##   ./godot --headless --path . res://tools/bake_grass.tscn -- play
## To be run after a change to the ground, the roads or what is built in one of these places. Forgetting it does no harm but
## that the place takes longer to load.


func _ready() -> void:
	if FileAccess.file_exists(GrassLots.FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GrassLots.FILE))
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 20:
		await get_tree().process_frame
	for id: String in ["village", "town", "nestwood", "pyre", "shore", "grounds"]:
		await main.goto(id, true)
		await get_tree().process_frame
	GameState.flags["keep_done"] = true          # (the Burnt Keep's grounds grow green again once the watch is over)
	await main.goto("village", true)
	await main.goto("grounds", true)
	GrassLots.save()
	print("BAKED %s: %s" % [GrassLots.FILE, GrassLots._lots.keys()])
	get_tree().quit()
