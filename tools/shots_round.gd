extends Node
## Walks a camera round the outside of a dungeon's entrance (or anything else), so that its back and sides are seen too.
## Usage: ./godot --fixed-fps 60 --disable-vsync --path . res://tools/shots_round.tscn -- play at=area:x,y,z:radius:height[:first,second,...bearings in degrees] ...
##    or: ... -- play sanctum shrine forge heartwood keep aerie understair thehollow barrow hill
## Pictures go to screens/round_<name>_<bearing>.png. Bearing 0 looks from the south (+Z).

const SPOTS := {
	"sanctum": ["hollow", Vector3(0, 6, -40), 34.0, 7.0], "shrine": ["field", Vector3.INF, 26.0, 7.0], "forge": ["pyre", Vector3.INF, 26.0, 8.0],
	"heartwood": ["nestwood", Vector3.INF, 34.0, 10.0], "keep": ["grounds", Vector3.INF, 30.0, 9.0], "aerie": ["canyon", Vector3.INF, 24.0, 7.0],
	"understair": ["town", Vector3.INF, 11.0, 4.0], "thehollow": ["village", Vector3.INF, 9.0, 3.0],
	"barrow": ["village", Vector3(-21, 3, -15), 9.0, 2.5], "hill": ["village", Vector3(-28, 6, -22), 13.0, 1.5],
}
const DOOR_TEXT := {"shrine": "Mirrormere Shrine", "forge": "Pyre Forge", "heartwood": "Mother Tree", "understair": "Under-Stair", "thehollow": "root"}
const FLAGS: Array[String] = ["sanctum_boss", "warden_down", "pyre_open", "forge_boss", "forge_done", "heartwood_boss", "heartwood_done", "nw_door_open", "kg_door", "keep_boss", "keep_done", "aerie_boss", "aerie_done", "understair_open", "understair_done"]

var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true, "breath": true}
	for f in FLAGS:
		GameState.flags[f] = true
	GameState.set_time(10.0)
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 900.0
	add_child(cam)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("hour="):
			GameState.set_time(float(a.substr(5)))
			continue
		var job: Array = []
		var turns: Array = [0, 60, 120, 180, 240, 300]
		if SPOTS.has(a):
			job = [a] + (SPOTS[a] as Array)
		elif a.begins_with("at="):
			var e: PackedStringArray = a.substr(3).split(":")
			var p: PackedFloat64Array = e[1].split_floats(",")
			job = [e[0], e[0], Vector3(p[0], p[1], p[2]), float(e[2]), float(e[3])]
			if e.size() > 4:
				turns = Array(e[4].split(",")).map(func(t: String) -> int: return int(t))
		else:
			continue
		await main.goto(job[1], true)
		main.hud.visible = false
		var c: Vector3 = job[2]
		if c == Vector3.INF:
			c = _find(job[0])
			print("%s stands at %s" % [job[0], c])
		for t: int in turns:
			var b: float = deg_to_rad(t)
			var eye: Vector3 = c + Vector3(sin(b) * float(job[3]), float(job[4]), cos(b) * float(job[3]))
			if main.area.has_method("height_at"):
				eye.y = maxf(eye.y, main.area.height_at(eye.x, eye.z) + 1.6)
			cam.look_at_from_position(eye, c, Vector3.UP)
			cam.make_current()
			main.player.frozen = true
			main.player.visible = false
			for i in 12:
				main.player.global_position = eye
				main.player.velocity = Vector3.ZERO
				GameState.clear_all_messages()
				await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://screens/round_%s_%03d.png" % [job[0], t])
			print("saved round_%s_%03d" % [job[0], t])
	get_tree().quit()


func _find(id: String) -> Vector3:
	if id == "aerie":
		(main.area as Canyon).door_open()
		for e: Array in main.area._ways:
			if e[2] == "aerie":
				return (e[0] as Vector3) + Vector3(0, 3, 0)
	if id == "keep":
		for e2: Array in main.area._ways:
			if e2[2] == "keep":
				return (e2[0] as Vector3) + Vector3(0, 4, 0)
	for n in get_tree().get_nodes_in_group("interactable"):
		if DOOR_TEXT.has(id) and (n as Interactable).prompt.contains(DOOR_TEXT[id]):
			return (n as Node3D).global_position + Vector3(0, 1.5, 0)
	return Vector3.ZERO
