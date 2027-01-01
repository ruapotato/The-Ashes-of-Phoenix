extends Node
## The same four pictures in every dungeon, to see whether each has surfaces of its own: a room as the game's camera sees it
## (five metres behind her, 1.78 m up), a corridor, the floor close to and a wall close to. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 960x540 --path . res://tools/shots_looks.tscn -- play out=before [sanctum ...]
## screens/looks_<out>_<dungeon>_<room|hall|floor|wall>.png; tools/looks_sheet.sh puts them side by side.

const ALL: Array[String] = ["sanctum", "shrine", "forge", "heartwood", "keep", "aerie", "understair", "thehollow"]
## Where to stand, when picking from the rooms is no good: dungeon -> {room|hall: [x, y, z, yaw]} (yaw: the way she looks, 0 = -z)
const AT: Dictionary = {
	"sanctum": {"room": [0.0, 0.0, -80.0, 0.0], "hall": [0.0, 0.0, -20.0, 0.0]},
	"shrine": {"room": [0.0, 0.0, -17.0, 0.0], "hall": [18.0, 0.0, -15.0, 0.0]},
	"forge": {"room": [64.0, 0.0, -56.0, 0.0]},
}

var main: Node
var cam: Camera3D
var out := "now"


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var want: Array[String] = []
	var g := -1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("g="):
			g = int(a.substr(2))
		elif ALL.has(a):
			want.append(a)
	if want.is_empty():
		want = ALL.duplicate()
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	if g >= 0:
		Settings.graphics = g
		Settings.apply_graphics()
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.set_time(11.0)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true}
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 600.0
	add_child(cam)
	for id in want:
		await _dungeon(id)
	get_tree().quit()


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	q.exclude = [main.player.get_rid()]
	return main.area.get_world_3d().direct_space_state.intersect_ray(q)


func _floor_under(p: Vector3) -> float:
	var h := _ray(p + Vector3(0, 2.5, 0), p - Vector3(0, 8, 0))
	return (h["position"] as Vector3).y if not h.is_empty() else p.y


## The rooms as zones: [centre, size, height]
func _zones() -> Array:
	var d: Dungeon = main.area
	var res: Array = []
	if d is HeartwoodKit:
		for r: HeartwoodKit.Room in (d as HeartwoodKit).room_list:
			if r.floored and r.rx > 2.5 and r.rz > 2.5:
				res.append([r.c, Vector2(r.rx * 2.0, r.rz * 2.0)])
		return res
	for z: Array in d._zones:
		var r: Rect2 = z[0]
		var cp: Vector3 = z[1]
		res.append([Vector3(r.get_center().x, cp.y, r.get_center().y), r.size])
	return res


func _stand(p: Vector3, yaw: float) -> void:
	main.player.visible = true
	main.player.frozen = true
	main.player.global_position = p
	main.player.rotation.y = yaw + PI
	main.player.velocity = Vector3.ZERO


func _look(from: Vector3, to: Vector3, her: Vector3, yaw: float, show: bool) -> void:
	main.hud.visible = false
	cam.look_at_from_position(from, to)
	cam.make_current()
	for i in 40:
		_stand(her, yaw)
		main.player.visible = show
		GameState.clear_all_messages()
		await get_tree().physics_frame


func _snap(id: String, what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/looks_%s_%s_%s.png" % [out, id, what])
	print("saved looks_%s_%s_%s" % [out, id, what])


func _pick(id: String, what: String, zs: Array) -> Array:
	var fixed: Dictionary = AT.get(id, {})
	if fixed.has(what):
		var f: Array = fixed[what]
		return [Vector3(f[0], f[1], f[2]), float(f[3])]
	# rooms: the middle-sized squarish one; halls: the longest thin one
	var best: Array = []
	var score := -1e9
	var sizes: Array[float] = []
	for z: Array in zs:
		sizes.append((z[1] as Vector2).x * (z[1] as Vector2).y)
	sizes.sort()
	var mid: float = sizes[sizes.size() / 2] if not sizes.is_empty() else 100.0
	for z: Array in zs:
		var s: Vector2 = z[1]
		var aspect: float = maxf(s.x, s.y) / maxf(0.1, minf(s.x, s.y))
		var sc: float = (-absf(log(s.x * s.y / mid)) - maxf(0.0, aspect - 1.6)) if what == "room" else (aspect - absf(minf(s.x, s.y) - 5.0) * 0.5)
		if sc > score:
			score = sc
			var yaw: float = 0.0 if s.y >= s.x else PI * 0.5
			var c: Vector3 = z[0]
			best = [c + Vector3(sin(yaw), 0, cos(yaw)) * minf(maxf(s.x, s.y) * 0.3, 6.0), yaw]
	return best


func _dungeon(id: String) -> void:
	await main.goto(id, true)
	for i in 30:
		await get_tree().physics_frame
	var zs := _zones()
	for what: String in ["room", "hall"]:
		var p: Array = _pick(id, what, zs)
		var at: Vector3 = p[0]
		var yaw: float = p[1]
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		_stand(at + Vector3(0, 1, 0), yaw)
		await get_tree().physics_frame
		at.y = _floor_under(at)
		var eye := at - fwd * 5.0 + Vector3(0, 1.78, 0)
		var back := _ray(at + Vector3(0, 1.78, 0), eye - fwd * 0.4)
		if not back.is_empty():
			eye = (back["position"] as Vector3) + fwd * 0.4
		await _look(eye, at + fwd * 6.0 + Vector3(0, 1.2, 0), at, yaw, true)
		await _snap(id, what)
		if what == "room":
			# the floor in front of her, and the nearest wall
			var f0 := at + Vector3(0, 1.55, 0)
			var side := fwd.rotated(Vector3.UP, 0.7)
			await _look(f0, at + side * 2.2, at - fwd * 30.0 + Vector3(0, -50, 0), yaw, false)
			await _snap(id, "floor")
			var near := {}
			var nd := 1e9
			nd = -1.0
			for a: float in [PI * 0.5, -PI * 0.5, 0.0]:
				var dir := fwd.rotated(Vector3.UP, a)
				var h := _ray(at + Vector3(0, 1.6, 0), at + Vector3(0, 1.6, 0) + dir * 14.0)
				if not h.is_empty():
					var dd: float = ((h["position"] as Vector3) - at).length()
					if dd > 2.8 and dd > nd and absf((h["normal"] as Vector3).y) < 0.3:
						nd = dd
						near = h
			if not near.is_empty():
				var hp: Vector3 = near["position"]
				var n: Vector3 = near["normal"]
				await _look(hp + n * 2.6 + Vector3(0, 0.1, 0), hp + Vector3(0, 0.4, 0), at - fwd * 30.0 + Vector3(0, -50, 0), yaw, false)
				await _snap(id, "wall")
