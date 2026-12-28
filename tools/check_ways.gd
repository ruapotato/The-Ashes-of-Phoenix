extends Node
## What stands in a doorway? Walks a body as wide as she is through every way between two rooms, from three metres
## inside one to three metres inside the other, down the middle and a metre to each side, and prints whatever solid
## it meets that is not a door.
##   ./godot --headless --fixed-fps 60 --path . res://tools/check_ways.tscn -- play [keep|aerie|understair|thehollow ...]

func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	var args: Array = Array(OS.get_cmdline_user_args())
	var n := 0
	for id: String in ["keep", "aerie", "understair", "thehollow"]:
		if args.size() > 1 and not args.has(id):
			continue
		await main.goto(id, true)
		for i in 20:
			await get_tree().physics_frame
		var d: Node3D = main.area
		var space: PhysicsDirectSpaceState3D = main.player.get_world_3d().direct_space_state
		var cap := CapsuleShape3D.new()
		cap.radius = 0.36
		cap.height = 1.4
		for hl: Dictionary in d.get("_halls"):
			if str(hl["kind"]) != "hall":
				continue
			var ra: Variant = d.get("rooms")[hl["a"]]
			var rb: Variant = d.get("rooms")[hl["b"]]
			var other: String = {"n": "s", "s": "n", "e": "w", "w": "e"}[hl["side"]]
			var ea: Vector2 = ra.edge(ra.angle_at(hl["side"], hl["g"]), -3.0)
			var eb: Vector2 = rb.edge(rb.angle_at(other, hl["g"]), -3.0)
			var a := Vector3(ea.x, ra.c.y, ea.y)
			var b := Vector3(eb.x, rb.c.y, eb.y)
			var across: Vector3 = (b - a).cross(Vector3.UP).normalized()
			var met := {}
			for off: float in [-1.0, 0.0, 1.0]:
				for k in 41:
					var p: Vector3 = a.lerp(b, k / 40.0) + across * off
					var q := PhysicsShapeQueryParameters3D.new()
					q.shape = cap
					q.transform.origin = p + Vector3(0, 1.15, 0)
					q.collision_mask = 1
					var ex: Array[RID] = [main.player.get_rid()]
					q.exclude = ex
					for hit: Dictionary in space.intersect_shape(q, 6):
						var c: Node = hit["collider"]
						if c is StaticBody3D and not c.has_meta("base_y") and not c.has_meta("lock"):
							var key: String = str(c.get_path())
							if not met.has(key):
								met[key] = "%s at %s (side %+.0f)" % [key.right(60), str(p.snappedf(0.1)), off]
			for m: String in met:
				n += 1
				print("WAY %s %s-%s: %s" % [id, hl["a"], hl["b"], met[m]])
	print("RESULT: %d things in ways" % n)
	get_tree().quit()
