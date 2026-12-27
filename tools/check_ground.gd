extends Node
## Looks for daylight under things: every mesh of every plain body in an outdoor area is cut into upright sectors
## round its own middle, and where a body that touches the ground on one side stands clear of it on another, it is named.
## Usage: ./godot --headless --path . res://tools/check_ground.tscn -- play bare [village hollow ...]

const GAP := 0.10


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 30:
		await get_tree().physics_frame
	GameState.save_path = ""
	var bad := 0
	for a: String in ["village", "hollow", "town", "field"]:
		if OS.get_cmdline_user_args().size() > 2 and not OS.get_cmdline_user_args().has(a):
			continue
		await main.goto(a, true)
		await get_tree().physics_frame
		var area: Node3D = main.area
		for b in area.get_children():
			if b is StaticBody3D:
				bad += _look(area, b)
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
