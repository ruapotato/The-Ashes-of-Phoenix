extends Node
## Looks for daylight under things: every mesh of every plain body in an outdoor area is cut into upright sectors
## round its own middle, and where a body that touches the ground on one side stands clear of it on another, it is named.
## Then every rock that was laid (scripts/gen/stones.gd notes them, instances of a MultiMesh too): from each corner of its
## underside a line is dropped onto the land itself. If it meets any, there is daylight there.
## Usage: ./godot --headless --path . res://tools/check_ground.tscn -- play bare [village hollow ...]

const GAP := 0.10


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 30:
		await get_tree().physics_frame
	GameState.save_path = ""
	var bad := 0
	var all: Array = ["village", "hollow", "town", "field", "nestwood", "shore", "pyre", "canyon", "gorge", "keep"]
	var named: Array = all.filter(func(x: String) -> bool: return OS.get_cmdline_user_args().has(x))
	for a: String in (all if named.is_empty() else named):
		await main.goto(a, true)
		await get_tree().physics_frame
		var area: Node3D = main.area
		if a in ["village", "hollow", "town", "field"] and not OS.get_cmdline_user_args().has("rocks"):
			for b in area.get_children():
				if b is StaticBody3D:
					bad += _look(area, b)
		bad += _rocks(area, a)
	print("==== %d hanging" % bad)
	get_tree().quit()


func _ground(area: Node3D, x: float, z: float) -> float:
	if area.has_method("surface_y"):
		return area.surface_y(x, z)
	if area.has_method("drawn_at"):
		return area.drawn_at(x, z)
	return area.height_at(x, z)


## Each mesh piece on its own: the lowest it reaches in each of eight sectors against the ground there.
func _look(area: Node3D, b: Node3D) -> int:
	var found := 0
	var pieces: Array = b.find_children("*", "MeshInstance3D", true, false)
	for mi: MeshInstance3D in pieces:
		if mi.mesh == null or not mi.visible:
			continue
		var box: AABB = mi.global_transform * mi.mesh.get_aabb()
		var c: Vector3 = box.get_center()
		if box.size.x > 40.0 or box.position.y > _ground(area, c.x, c.z) + 0.6:
			continue                          # (the land itself, or up in the air on purpose: something else holds it)
		var low: Array[float] = []
		var gap: Array[float] = []
		low.resize(8)
		low.fill(1e9)
		gap.resize(8)
		gap.fill(-1e9)
		for s in mi.mesh.get_surface_count():
			for p: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var w: Vector3 = mi.global_transform * p
				var k: int = int(fposmod(atan2(w.x - c.x, w.z - c.z) + PI / 8.0, TAU) / (TAU / 8.0)) % 8
				if w.y < low[k] - 0.02:
					low[k] = w.y
					gap[k] = w.y - _ground(area, w.x, w.z)
		var most := -1e9
		var least := 1e9
		for k2 in 8:
			if low[k2] < 1e8 and low[k2] < box.position.y + box.size.y * 0.35:
				most = maxf(most, gap[k2])
				least = minf(least, gap[k2])
		if least < 0.06 and most > GAP:
			found += 1
			print("     %s/%s at (%.1f, %.1f): up to %.2f m clear on one side, size %s" % [b.name, mi.name, c.x, c.z, most, box.size.snapped(Vector3.ONE * 0.1)])
	return found


func _rocks(area: Node3D, called: String) -> int:
	var land: Array[RID] = []
	var others: Array[RID] = []
	for b in area.find_children("*", "CollisionObject3D", true, false):
		if b.has_meta("terrain"):
			land.append((b as CollisionObject3D).get_rid())
		else:
			others.append((b as CollisionObject3D).get_rid())
	var holders: Array = [area]
	holders.append_array(area.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("laid")))
	var space := area.get_world_3d().direct_space_state
	var n := 0
	var found := 0
	var worst := 0.0
	var tilt := 0.0
	for h: Node in holders:
		for e: Array in h.get_meta("laid", []):
			n += 1
			var xf: Transform3D = e[1]
			var gap := 0.0
			tilt += rad_to_deg(xf.basis.y.angle_to(Vector3.UP))
			for p: Vector3 in e[0]:
				var w: Vector3 = xf * p
				var q := PhysicsRayQueryParameters3D.create(w, w - Vector3(0, 6.0, 0), 1)
				q.exclude = others
				q.hit_from_inside = false
				var hit: Dictionary = space.intersect_ray(q)
				if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.0:
					# (behind the face of a cliff the floor runs on below: from the rock's own top the land hides that corner)
					var q2 := PhysicsRayQueryParameters3D.create(xf * Vector3(0, 0.5, 0), w, 1, others)
					if not space.intersect_ray(q2).is_empty():
						continue
					gap = maxf(gap, w.y - (hit["position"] as Vector3).y)
			worst = maxf(worst, gap)
			if gap > 0.005:
				found += 1
				print("     a rock at (%.1f, %.1f, %.1f): %.2f m of daylight" % [xf.origin.x, xf.origin.y, xf.origin.z, gap])
	if OS.get_cmdline_user_args().has("list"):
		for h2: Node in holders:
			for e2: Array in h2.get_meta("laid", []):
				print("  %s lean %.0f size %s" % [(e2[1] as Transform3D).origin.snappedf(0.1), rad_to_deg((e2[1] as Transform3D).basis.y.angle_to(Vector3.UP)), (e2[1] as Transform3D).basis.get_scale().snappedf(0.1)])
	print("ROCKS %-9s %4d laid, %d with daylight under them (worst %.3f m), leaning %.0f degrees on average, %d pieces of land" % [called, n, found, worst, tilt / maxi(n, 1), land.size()])
	return found
