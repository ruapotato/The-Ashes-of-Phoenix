extends Node
## How big is each room really? Rolls a disc 4.3 m wide (too wide for a doorway) about the floor from the middle of every
## room and prints how much floor it can cover: clutter, pillars and leaning walls all count against it.
##   ./godot --headless --fixed-fps 60 --path . res://tools/room_sizes.tscn -- play [dungeon ...]
## Prints: SIZE dungeon | room | F if a fight is fixed to it | metres east-west | north-south | square metres

const R := 2.15
const STEP := 0.5
const DUNGEONS: Array = ["sanctum", "shrine", "forge", "heartwood", "keep", "aerie", "understair", "thehollow"]
## Fights that are not in a kit room and have no heart pots to find them by: [name, a spot on the floor inside]
const EXTRA := {"shrine": [["threedoors", Vector3(25.0, 0.0, -108)]], "forge": [["furnace", Vector3(44, 0, -55)], ["gallery", Vector3(-54, 9.0, -85.6)]]}

var main: Node
var space: PhysicsDirectSpaceState3D
var shape := CylinderShape3D.new()


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	shape.radius = R
	shape.height = 0.9
	for id: String in DUNGEONS:
		if OS.get_cmdline_user_args().size() > 1 and not OS.get_cmdline_user_args().has(id):
			continue
		await main.goto(id, true)
		for i in 20:
			await get_tree().physics_frame
		space = main.player.get_world_3d().direct_space_state
		var d: Node3D = main.area
		var fights: Array = []
		for f: Dictionary in d.get("_fight_pots"):
			var mid := Vector3.ZERO
			for p: Vector3 in f["spots"]:
				mid += p / float((f["spots"] as Array).size())
			fights.append([f["id"], mid])
		if d.get("rooms") is Dictionary:
			for k: String in d.get("rooms"):
				var r: Variant = d.get("rooms")[k]
				var has: String = ""
				for f: Array in fights:
					var e: Vector3 = f[1] - r.c
					if absf(e.y) < 2.0 and absf(e.x) < r.rx and absf(e.z) < r.rz:
						has = "F:" + str(f[0])
				_measure(id, k, has, r.c)
		else:
			for f: Array in fights + EXTRA.get(id, []):
				_measure(id, f[0], "F", f[1])
	get_tree().quit()


func _free(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform.origin = p + Vector3(0, 1.15, 0)
	q.collision_mask = 1
	var out: Array[RID] = [main.player.get_rid()]
	q.exclude = out
	for hit: Dictionary in space.intersect_shape(q, 8):
		if hit["collider"] is StaticBody3D:
			return false
	return true


func _measure(d: String, room: String, has: String, c: Vector3) -> void:
	var start := Vector2i(9999, 0)
	for ring in 16:                 # the nearest clear spot to the middle
		for ix in range(-ring, ring + 1):
			for iz in range(-ring, ring + 1):
				if start.x == 9999 and maxi(absi(ix), absi(iz)) == ring and _free(c + Vector3(ix, 0, iz) * STEP):
					start = Vector2i(ix, iz)
	if start.x == 9999:
		print("SIZE %s | %s | %s | no clear floor" % [d, room, has])
		return
	var seen := {start: true}
	var todo: Array[Vector2i] = [start]
	while not todo.is_empty() and seen.size() < 20000:
		var at: Vector2i = todo.pop_back()
		for s: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = at + s
			if not seen.has(n) and _free(c + Vector3(n.x, 0, n.y) * STEP):
				seen[n] = true
				todo.append(n)
	var floor_ := {}
	var lo := start
	var hi := start
	var reach: int = int(R / STEP)
	for at: Vector2i in seen:
		lo = Vector2i(mini(lo.x, at.x), mini(lo.y, at.y))
		hi = Vector2i(maxi(hi.x, at.x), maxi(hi.y, at.y))
		for ix in range(-reach, reach + 1):
			for iz in range(-reach, reach + 1):
				if ix * ix + iz * iz <= reach * reach:
					floor_[at + Vector2i(ix, iz)] = true
	print("SIZE %s | %s | %s | %.1f | %.1f | %d" % [d, room, has, (hi.x - lo.x) * STEP + 2 * R, (hi.y - lo.y) * STEP + 2 * R, floor_.size() * STEP * STEP])
