extends Node
## Pictures of chained doors, unlocking, and heart pots. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --path . res://tools/shots_rooms.tscn -- play [dungeon ...]
## screens/lock_<dungeon>_<id>_<front|back>.png, lock_<dungeon>_undo_<frame>.png, pots_<dungeon>_<fight>.png

var main: Node
var cam: Camera3D


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true}
	cam = Camera3D.new()
	cam.fov = 58.0
	add_child(cam)
	for id: String in ["sanctum", "shrine", "forge", "heartwood", "keep", "aerie", "understair", "thehollow"]:
		if OS.get_cmdline_user_args().size() == 1 or OS.get_cmdline_user_args().has(id):
			await _dungeon(id)
	get_tree().quit()


func look(from: Vector3, to: Vector3, wait: int = 14) -> void:
	main.hud.visible = false
	main.player.visible = false
	main.player.frozen = true
	cam.look_at_from_position(from, to)
	cam.make_current()
	for i in wait:
		main.player.global_position = from
		main.player.velocity = Vector3.ZERO
		GameState.clear_all_messages()
		await get_tree().physics_frame


func snap(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/%s.png" % name_)


func _dungeon(id: String) -> void:
	await main.goto(id, true)
	var d: Dungeon = main.area
	var n := 0
	for e: Dictionary in d._locks:
		var door: Node3D = e["door"]
		var foot: Vector3 = door.global_position - Vector3(0, 1.8, 0)
		var b: Basis = (door.get_meta("lock") as Node3D).global_basis
		for sz: float in [1.0, -1.0]:
			if n > 0 and not bool(e["boss"]) and sz < 0.0:
				continue
			await look(foot + b.z * sz * 5.2 + b.x * 0.8 + Vector3(0, 1.9, 0), foot + Vector3(0, 1.6, 0))
			await snap("lock_%s_%s_%s" % [id, e["id"], "front" if sz > 0.0 else "back"])
		n += 1
	for e: Dictionary in d._locks:
		if e == d._locks[0] or bool(e["boss"]):
			GameState.keys = 1
			GameState.boss_key = bool(e["boss"])
			var door: Node3D = e["door"]
			var foot: Vector3 = door.global_position - Vector3(0, 1.8, 0)
			var b: Basis = (door.get_meta("lock") as Node3D).global_basis
			await look(foot + b.z * 4.4 + b.x * 1.2 + Vector3(0, 1.9, 0), foot + Vector3(0, 1.4, 0))
			(e["inter"] as Interactable).action.call()
			for k in 9:
				for i in (12 if k < 6 else 20):
					GameState.clear_all_messages()
					await get_tree().physics_frame
				await snap("lock_%s_%s_undo_%d" % [id, e["id"], k])
	for f: Dictionary in d._fight_pots:
		var mid := Vector3.ZERO
		for p: Vector3 in f["spots"]:
			mid += p / (f["spots"] as Array).size()
		var root_: Node3D = f["root"]
		var a: Vector3 = root_.to_global(f["spots"][0] as Vector3)
		var c: Vector3 = root_.to_global(mid)
		var way: Vector3 = (c - a) * Vector3(1, 0, 1)
		await look(a + way.normalized() * 4.2 + Vector3(0, 2.0, 0), a + Vector3(0, 0.5, 0))
		await snap("pots_%s_%s" % [id, f["id"]])
	Dungeon.forget(d.dungeon_id)
