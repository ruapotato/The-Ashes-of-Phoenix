extends Node
## What the blade does to what it meets: it rings and springs back off stone, thuds on wood, brings a fence down in two
## blows, and three quick presses always make the same three cuts.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_blade.tscn -- play

var main: Node
var ember: EmberPlayer
var fails := 0


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await steps(40)
	ember = main.player
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true}
	await main.goto("meadow", true)
	await steps(20)
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var at := Vector3(0, 200, 0)
	_box(at, Vector3(30, 1, 30))
	var wall := _box(at + Vector3(0, 1.5, 4), Vector3(4, 3, 0.4))
	# three presses in a row, in open air
	await put(at + Vector3(-8, 0.6, -8), PI)
	var cuts: Array[int] = []
	for round_ in 2:
		cuts.clear()
		for k in 3:
			await tap()
			await steps(8)
			cuts.append(ember.model.anim._atk_combo)
			await steps(14)
		await steps(80)
		check("three presses: left, right, and down from the top (round %d)" % (round_ + 1), cuts == [0, 1, 2], str(cuts))
	# pressed early, while the first is still under way
	await tap()
	await steps(14)
	await tap()
	await steps(12)
	check("a press during a cut follows straight on with the next", ember._attack >= 0.0 and ember.model.anim._atk_combo == 1, "%.2f, cut %d" % [ember._attack, ember.model.anim._atk_combo])
	await steps(80)
	# stone
	await put(wall.global_position + Vector3(0, -1.0, -1.1), 0.0)
	await tap()
	await steps(16)
	check("stone throws the blade back", ember.model.anim._bounced and ember._attack < 0.0 and ember._jarred > 0.0, "%.2f %.2f" % [ember._attack, ember._jarred])
	check("...and the stone does not mind", is_instance_valid(wall))
	await steps(60)
	await tap()
	check("and she can swing again", ember._attack >= 0.0)
	await steps(80)
	await put(wall.global_position + Vector3(0, -1.0, -2.4), 0.0)
	await tap()
	await steps(22)
	check("a wall two steps off is out of the blade's way", not ember.model.anim._bounced)
	await steps(60)
	# the shield, by the real left bumper
	await put(at + Vector3(-8, 0.6, -8), 0.0)
	_bumper(true)
	await steps(30)
	check("the left bumper raises the shield, and it stays up", ember.guarding and ember.model.anim.guard_w > 0.8)
	var hearts: int = GameState.hearts
	var stopped := [0]
	ember.blocked.connect(func() -> void: stopped[0] += 1)
	ember.hurt(1, ember.global_position + ember.global_basis.z * 2.0)
	await steps(4)
	check("...and a blow from in front stops on it", stopped[0] == 1 and GameState.hearts == hearts, "%d stopped, hearts %d -> %d" % [stopped[0], hearts, GameState.hearts])
	_bumper(false)
	await steps(20)
	check("let go, it comes down", not ember.guarding)
	await steps(60)
	# a fence
	var run: FenceRun = null
	for n in main.area.get_children():
		if n is FenceRun and not (n as FenceRun).firm:
			run = n
	check("there is a fence", run != null)
	if run != null:
		var p: Dictionary = run._parts[1]
		var mid: Vector3 = p["mid"]
		var off := Vector3(cos(p["yaw"]), 0, -sin(p["yaw"]))
		var blows := 0
		while not p["down"] and blows < 5:
			await put(mid + off * 1.1 + Vector3(0, 0.3, 0), atan2(-off.x, -off.z))
			await tap()
			await steps(40)
			blows += 1
		check("two blows bring a length of it down", blows == 2 and (p["shape"] as CollisionShape3D).disabled, "%d" % blows)
		check("...and only that length", run._parts.filter(func(q: Dictionary) -> bool: return q["down"]).size() == 1)
	print("RESULT: %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit()


func _bumper(down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_LEFT_SHOULDER
	e.pressed = down
	Input.parse_input_event(e)


func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	WorldProps.collider(b, size, Vector3.ZERO)
	add_child(b)
	b.global_position = at
	return b


func put(at: Vector3, yaw: float) -> void:
	ember.global_position = at
	ember.velocity = Vector3.ZERO
	ember.rotation.y = yaw
	await steps(25)


func tap() -> void:
	Input.action_press("attack")
	await steps(2)
	Input.action_release("attack")


func steps(n: int) -> void:
	for i in n:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func check(what: String, good: bool, note: String = "") -> void:
	fails += 0 if good else 1
	print("%s  %s%s" % ["PASS" if good else "FAIL", what, "   [%s]" % note if note != "" else ""])
