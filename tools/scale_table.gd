extends Node
## How tall the things people use are, measured where they stand (rays against what is solid, and the drawn pieces where
## nothing is), beside what is right for somebody of Ember's height.
##   ./godot --headless --path . res://tools/scale_table.tscn -- play

var main: Node
var space: PhysicsDirectSpaceState3D


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(40)
	GameState.time_scale = 0.0
	GameState.set_time(11.0)
	var e: EmberModel = main.player.model
	await _go("village")
	main.player.global_position = Vector3(3, main.area.height_at(3, 3) + 0.2, 3)
	await _frames(60)
	var feet: float = main.player.global_position.y
	_say("Ember, feet to crown", (e.head.global_transform * Vector3(0, 0.261, 0)).y - feet, "-")
	_say("Ember, to the top of her hair", (e.head.global_transform * Vector3(0, 0.300, 0)).y - feet, "-")
	var tall: Array = []
	for c in main.area.get_children():
		if c is Villager:
			var top := 0.0
			for m: Node in c.find_children("*", "MeshInstance3D", true, false):
				if (m as MeshInstance3D).mesh and not c.get("tall"):
					top = maxf(top, ((m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()).end.y - c.global_position.y)
			tall.append(snappedf(c.get("tall") if c.get("tall") else top, 0.01))
	print("| people of Hearthvale (old: with hats) | %s | 1.62-1.85, children 1.05-1.30 |" % str(tall))
	var v: Node3D = main.area
	for i in Village.HUTS.size():
		var h: Array = Village.HUTS[i]
		var out := Vector3(sin(h[2]), 0, cos(h[2]))
		var c := Vector3(h[0], 0, h[1])
		var p: Vector3 = c + out.rotated(Vector3.UP, 0.75) * (3.6 * float(h[3]))
		p.y = v.height_at(p.x, p.z) + 0.05
		_say("hut %d: under the eaves" % i, _up(p) + 0.05, "2.3 or more")
	var door := _door(v)
	_say("hut doors (Ember's), step to arch", door, "2.05-2.20")
	_say("fence along the north road", _down(4.0, -40.0), "0.9-1.3")
	_say("well, its rim", _down(VillageBuild.WELL.x + 1.04, VillageBuild.WELL.y), "0.8-0.95")
	_say("bench (Granny Iseult's)", _down(29.0, 20.0), "0.45")
	_say("barrel by the pond house", _down(17.6, 8.2), "0.85-0.95")
	_say("signpost, top of the board", _down(3.6 + 0.4, -18.0 - 0.1, 0.35), "1.6-1.8 (board at the eyes)")
	_say("lantern post", _down(6.0, 9.0), "2.4 or more")
	for id: String in ["home", "smithy", "house_maren", "house_pip"]:
		await _go(id)
		match id:
			"home":
				_say("home: table", _down(sin(1.9) * 2.7 + 0.45, cos(1.9) * 2.7 + 0.45), "0.74")
				_say("home: stool", _down(sin(1.9) * 1.6, cos(1.9) * 1.6), "0.45")
				_say("home: bed, top of the covers", _down(sin(-2.2) * 3.1, cos(-2.2) * 3.1), "0.50-0.60")
				_say("home: wall plate and rafters' foot", Interior.WALL, "2.5 or more")
				_say("home: door", _drawn(main.area, 1.0, 1.3, 1.9, 2.3), "2.05-2.20")
			"smithy":
				_say("smithy: counter", _down(0.6, -0.6 + 0.25), "0.95")
			"house_pip":
				_say("bunk: the upper one", _down(sin(2.2) * 3.2, cos(2.2) * 3.2), "1.5-1.7")
	await _go("town")
	_say("market stall counter", _down(4.0, -9.0), "0.90-0.97")
	get_tree().quit()


func _say(what: String, m: float, right: String) -> void:
	print("| %s | %.2f | %s |" % [what, m, right])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _go(area: String) -> void:
	GameState.clear_all_messages()
	await main.goto(area, true)
	await _frames(15)
	space = main.player.get_world_3d().direct_space_state


func _ground(x: float, z: float) -> float:
	return main.area.height_at(x, z) if main.area.has_method("height_at") else 0.0


## The highest solid thing within `r` of a point, over the ground there.
func _down(x: float, z: float, r: float = 0.12) -> float:
	var best := 0.0
	for o: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
		var g: float = _ground(x, z)
		var q := PhysicsRayQueryParameters3D.create(Vector3(x + o.x, g + 2.75, z + o.y), Vector3(x + o.x, g - 0.5, z + o.y), 1, [main.player.get_rid()])
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty() and not hit["collider"] is Villager:
			best = maxf(best, (hit["position"] as Vector3).y - g)
	return best


func _up(p: Vector3) -> float:
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3(0, 8, 0), 1, [main.player.get_rid()]))
	return (hit["position"] as Vector3).y - p.y if not hit.is_empty() else -1.0


## The height of a drawn piece of about this width and height.
func _drawn(n: Node, w0: float, w1: float, h0: float, h1: float) -> float:
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (m as MeshInstance3D).get_aabb()
		if b.size.x > w0 and b.size.x < w1 and b.size.y > h0 and b.size.y < h1:
			return b.size.y
	return -1.0


func _door(_v: Node) -> float:
	var hut := Node3D.new()
	VillageHomes._door(hut, "b8321c", WorldProps.mat("dark_wood"))
	var top := 0.0
	for c in hut.get_children():
		var m := c as MeshInstance3D
		if (m.material_override as Material) == VillageHomes.mat("b8321c"):
			top = maxf(top, (m.transform * m.get_aabb()).end.y)
	hut.free()
	return (top - 0.14) * float(Village.HUTS[0][3])
