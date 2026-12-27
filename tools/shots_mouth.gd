extends Node
## Frames of Ember coming out of the barrow (screens/mouth_<n>.png). Usage: ./godot --fixed-fps 60 --disable-vsync --path . res://tools/shots_mouth.tscn -- play

func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.items = {"emberblade": true}
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	Barrow.arrival = "well"
	await main.goto("barrow", true)
	for i in 10:
		await get_tree().physics_frame
	GameState.clear_all_messages()
	(main.area as Barrow).slab.action.call()
	while main.area_name != "village":
		await get_tree().physics_frame
	var n := 0
	for i in 420:
		await get_tree().physics_frame
		if i in [40, 75, 110, 150, 200, 250, 300, 380]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://screens/mouth_%d.png" % n)
			print("saved mouth_%d  ember %s  open %.2f  hers %s" % [n, main.player.global_position, (main.area as Village).works.mouth.opened, not main.player.frozen])
			n += 1
	get_tree().quit()
