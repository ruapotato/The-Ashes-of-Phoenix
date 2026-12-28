extends Node
## A free camera for looking closely at things. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --path . res://tools/peek.tscn -- play area=keep [flags=a,b] [only=emberblade,...] [hour=10] eye=x,y,z,tx,ty,tz ...
## see=x,z,distance,bearing[,height] looks at a spot on the ground from someone's height instead.
## Each eye= is a place to look from and a point to look at; pictures go to screens/peek_<area>_<n>.png.

func _nums(t: String) -> PackedFloat64Array:
	return t.split_floats(",")


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	var area := "village"
	var eyes: Array = []
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):          # only these things in her bag
			GameState.items = {}
			for k: String in a.trim_prefix("only=").split(","):
				GameState.items[k] = true
		elif a.begins_with("area="):
			area = a.substr(5)
		elif a.begins_with("eye="):
			eyes.append(_nums(a.substr(4)))
		elif a.begins_with("see="):
			eyes.append(_nums(a.substr(4)))
		elif a.begins_with("hour="):
			GameState.set_time(float(a.substr(5)))
		elif a.begins_with("flags="):
			for f in a.substr(6).split(","):
				GameState.flags[f] = true
	await main.goto(area, true)
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 600.0
	add_child(cam)
	for n in eyes.size():
		var e: PackedFloat64Array = eyes[n]
		if e.size() < 6:
			# see=x,z,how far off,from which bearing[,how high]: a place on the ground, from the height of her eyes
			var g := Vector3(e[0], main.area.call("height_at", e[0], e[1]), e[1])
			var o := Vector3(e[0] + sin(e[3]) * e[2], 0, e[1] + cos(e[3]) * e[2])
			o.y = maxf(float(main.area.call("height_at", o.x, o.z)) + (e[4] if e.size() > 4 else 1.4), g.y + 0.2)
			e = PackedFloat64Array([o.x, o.y, o.z, g.x, g.y + 0.4, g.z])
		var at := Vector3(e[0], e[1], e[2])
		# she is put where the camera is, out of sight, so that rooms, grass and creatures near it wake up
		main.player.global_position = at
		main.player.frozen = true
		main.player.visible = false
		GameState.clear_all_messages()
		cam.look_at_from_position(at, Vector3(e[3], e[4], e[5]))
		cam.make_current()
		for i in 25:
			main.player.global_position = at
			main.player.velocity = Vector3.ZERO
			GameState.clear_all_messages()
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screens/peek_%s_%d.png" % [area, n])
	print("peeked at %s: %d" % [area, eyes.size()])
	get_tree().quit()
