extends Node
## Dead trees are trees: the bare snags on Mount Pyre, the burnt wood in the Ashlands and the dead oaks in the Keep's grounds
## stand in her way, and come down under the blade in a few blows - sooner than a live one.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_deadwood.tscn -- play [shots]

var fails := 0


func check(what: String, ok: bool, note: String = "") -> void:
	fails += 0 if ok else 1
	print(("PASS  " if ok else "FAIL  ") + what + ("" if note == "" else "   [%s]" % note))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.set_time(11.0)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true}
	var e: EmberPlayer = main.player
	var shots: bool = OS.get_cmdline_user_args().has("shots")
	for area: String in ["pyre", "ashlands", "grounds"]:
		await main.goto(area, true)
		await frames(20)
		GameState.clear_all_messages()
		var dead: Array = []
		var grove: Grove = null
		for g in main.area.find_children("*", "StaticBody3D", true, false):
			if g is Grove:
				for t in (g as Grove).trees:
					if t.leaf == null:
						dead.append(t)
						grove = g
		check("%s: there are dead trees to cut" % area, dead.size() > 10, "%d" % dead.size())
		if dead.is_empty():
			continue
		var whole := true
		for t: Grove.Stem in dead:
			whole = whole and t.drawn.size() == 1 and t.drawn[0][0] is MultiMesh and t.shapes.size() == 1 and t.hp >= 3 and t.hp <= 5
		check("%s: each is drawn once, is solid, and takes three to five blows" % area, whole)
		var t0: Grove.Stem = dead[dead.size() / 2]
		var foot: Vector3 = t0.foot.origin
		var from: Vector3 = foot + Vector3(0.0, 0.4, 1.0 + t0.girth())
		e.global_position = from
		e.velocity = Vector3.ZERO
		e.rotation.y = PI
		await frames(30)
		GameState.clear_all_messages()
		# she cannot walk through it
		var was: Vector3 = e.global_position
		check("%s: it stands in her way" % area, e.test_move(e.global_transform, Vector3(0, 0, -(1.2 + t0.girth()))), "%s" % was)
		var blows := 0
		while not t0.down and blows < 12:
			e.set("_struck", [])
			e.strike(1)
			blows += 1
			if shots and blows == 1:
				await _shot(main, e, "audit_far_deadwood_%s_bitten" % area)
			await frames(12)
		check("%s: it comes down in as many blows as it had" % area, t0.down and blows == t0.whole, "%d of %d" % [blows, t0.whole])
		var mm: MultiMesh = t0.drawn[0][0]
		# (without a window nothing is drawn, and a MultiMesh keeps no transforms)
		var hidden: bool = DisplayServer.get_name() == "headless" or mm.get_instance_transform(int(t0.drawn[0][1])).basis.get_scale().length() < 0.001
		check("%s: the standing one is gone" % area, hidden and t0.shapes[0].disabled)
		await frames(20)
		if shots:
			await _shot(main, e, "audit_far_deadwood_%s_falling" % area)
		await frames(200)
		if shots:
			await _shot(main, e, "audit_far_deadwood_%s_stump" % area)
		check("%s: nothing she can no longer walk over is left" % area, not e.test_move(Transform3D(e.global_basis, from + Vector3(0, 0.5, 0)), Vector3(0, 0, -(1.2 + t0.girth()))))
		# a bolt of fire does it too
		var t1: Grove.Stem = dead[dead.size() / 2 + 1]
		var hp: int = t1.hp
		grove.on_flare(t1.foot.origin + Vector3(0.5, 1.0, 0))
		check("%s: fire bites one" % area, t1.hp < hp)
	print("==== deadwood: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _shot(main: Node, e: EmberPlayer, name: String) -> void:
	main.hud.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(e.global_position + Vector3(2.6, 1.8, 4.6), e.global_position + Vector3(0, 1.4, -1.5))
	cam.make_current()
	await frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/%s.png" % name)
	cam.queue_free()
