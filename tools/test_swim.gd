extends Node
## Swimming, with real inputs: the pond, the barrow's cistern, Mirrormere, the open water, the shrine.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_swim.tscn -- play
## Name parts to run only those: pond cistern lake shrine (they are independent, so they can run side by side).
## Add "shots" (and drop --headless) to take review pictures into res://screens/swim_*.png instead.

var fails := 0
var main: Node
var ember: EmberPlayer
var rig: FollowCamera


func check(name_: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name_ + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _release() -> void:
	for a: String in ["move_forward", "jump", "block", "interact"]:
		Input.action_release(a)


func _go(area: String) -> void:
	_release()
	await main.goto(area, true)
	await _frames(12)
	GameState.clear_all_messages()


func _put(p: Vector3) -> void:
	_release()
	GameState.clear_all_messages()
	ember._stop_swimming()
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	ember.breath = EmberPlayer.BREATH
	await _frames(50)


func _aim(at: Vector3) -> void:
	var d: Vector3 = at - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)


## Swims (or walks) toward a point until near it or out of frames; returns the distance left.
func _toward(at: Vector3, n: int, near: float = 0.6) -> float:
	Input.action_press("move_forward")
	var left := 1e9
	for i in n:
		_aim(at)
		await get_tree().physics_frame
		left = Vector2(at.x - ember.global_position.x, at.z - ember.global_position.z).length()
		if left < near:
			break
	Input.action_release("move_forward")
	return left


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(40)
	ember = main.player
	rig = main.rig
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	if OS.get_cmdline_user_args().has("shots"):
		await _shots()
	else:
		var parts: Dictionary = {"pond": _pond, "cistern": _cistern, "lake": _lake, "shrine": _shrine}
		var asked: Array = Array(OS.get_cmdline_user_args()).filter(func(x: String) -> bool: return parts.has(x))
		for part: String in (parts.keys() if asked.is_empty() else asked):
			await (parts[part] as Callable).call()
		print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


func _pond() -> void:
	await _go("village")
	var v: Village = main.area
	var c: Vector2 = Village.POND
	var wy: float = VillageBuild.WATER_Y
	var bank: Vector3 = v.ground(c.x - 8.5, c.y)
	await _put(bank + Vector3(0, 0.3, 0))
	check("dry on the bank", not ember.swimming)
	var left: float = await _toward(Vector3(c.x - 3.2, 0, c.y), 200)
	await _frames(60)
	check("she walks in off the bank and is swimming in the middle", ember.swimming and left < 0.7, "%.1f m short" % left)
	check("she floats with her head out", absf(wy - ember.global_position.y - EmberPlayer.FLOAT_DEPTH) < 0.12, "%.2f deep" % (wy - ember.global_position.y))
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true}
	await _frames(3)
	var y0: float = ember.global_position.y
	for a: String in ["attack", "flare", "ash", "jump"]:
		Input.action_press(a)
		await _frames(8)
		Input.action_release(a)
		await _frames(8)
	check("no sword, fire, ash or jumping in the water", ember.swimming and ember._attack < 0.0 and ember._ash <= 0.0 and ember.jump_attack == 0 and absf(ember.global_position.y - y0) < 0.15)
	Input.action_press("block")
	await _frames(70)
	Input.action_release("block")
	await _frames(20)
	var low: float = ember.global_position.y
	check("block dives, to the bottom", ember.under and low < wy - 2.3, "%.2f deep" % (wy - low))
	await _frames(60)
	check("she stays down when she lets go", ember.under and absf(ember.global_position.y - low) < 0.1)
	check("breath is going", ember.breath < EmberPlayer.BREATH - 1.5, "%.1f s left" % ember.breath)
	GameState.show_message("hold on")
	var b0: float = ember.breath
	await _frames(60)
	check("breath waits while there is something to read", ember.breath == b0)
	GameState.clear_all_messages()
	Input.action_press("jump")
	await _frames(100)
	Input.action_release("jump")
	await _frames(110)
	check("jump brings her up, and she gets her breath back", not ember.under and ember.swimming and ember.breath == EmberPlayer.BREATH)
	left = await _toward(bank, 300)
	check("she swims back and walks out", not ember.swimming and left < 0.7 and ember.is_on_floor())
	# a dive from a height
	await _put(Vector3(c.x - 3.2, wy + 6.0, c.y))
	await _frames(120)
	check("falling in from six metres: a splash, then she floats", ember.swimming and not ember.under and GameState.hearts == GameState.max_hearts)
	# running out of air
	Input.action_press("block")
	await _frames(50)
	ember.breath = 0.3
	await _frames(30)
	Input.action_release("block")
	var h: int = GameState.hearts
	await _frames(150)
	check("out of air: it costs one heart and she comes up by herself", h == GameState.max_hearts - 1 and GameState.hearts == h and not ember.under, "%d of %d" % [GameState.hearts, GameState.max_hearts])
	GameState.heal_full()
	# the first post is low enough to climb, the rock is not
	await _put(Vector3(c.x - 3.4, wy - 1.0, c.y - 1.6))
	await _toward(Vector3(c.x - 0.4, 0, c.y - 1.6), 180)
	check("the tall rock cannot be climbed from the water", ember.global_position.y < wy, "y %.2f" % ember.global_position.y)
	await _put(Vector3(c.x + 0.8, wy - 1.2, c.y + 3.2))
	await _toward(Vector3(c.x + 0.8, 0, c.y + 5.0), 120, 0.2)
	await _frames(40)
	check("the lowest jetty post can", ember.global_position.y > wy + 0.2 and not ember.swimming, "y %.2f" % ember.global_position.y)


func _cistern() -> void:
	Barrow.arrival = "well"
	await _go("barrow")
	await _put(Vector3(4.0, 0.5, -20.0))
	GameState.clear_all_messages()
	check("the cistern can be swum", ember.swimming)
	var far: float = await _toward(Vector3(2.0, 0, -27.5), 260)
	check("there is no getting out on the far side", ember.swimming and far > 0.7)
	await _put(Vector3(3.0, -2.4, -14.0))
	await _toward(Vector3(4.9, 0, -9.4), 260, 0.35)
	await _frames(40)
	check("the steps on the near side let her out", not ember.swimming and ember.global_position.y > -1.1, "%s" % ember.global_position)
	Input.action_press("move_forward")
	for i in 150:
		_aim(Vector3(4.9, 0, -6.5))
		if ember.is_on_floor() and i % 20 == 5:
			Input.action_press("jump")
		elif i % 20 == 12:
			Input.action_release("jump")
		await get_tree().physics_frame
		if ember.global_position.z > -7.2 and ember.is_on_floor():
			break
	_release()
	check("and two hops bring her back to the ledge", ember.global_position.y > -0.1, "%s" % ember.global_position)


func _lake() -> void:
	await _go("field")
	for foe in get_tree().get_nodes_in_group("enemy"):      # (the skimmers have their own test, and no patience)
		foe.queue_free()
	var f: Field = main.area
	var wy: float = FieldLand.WATER_Y
	var dock := Vector3(0.0, 0, Field.LAKE.y - 41.0)
	await _put(Vector3(8.0, wy - 1.0, Field.LAKE.y - 30.0))
	check("Mirrormere holds her up: no message, no being put back", ember.swimming and not GameState.message_text.contains("water") and ember.global_position.z > Field.LAKE.y - 33.0, "swimming %s, says %s, at %s" % [ember.swimming, GameState.message_text.left(50), ember.global_position])
	var isle := Vector3(Field.ISLE.x, 0, Field.ISLE.y)
	var ashore := 0
	var closest := 99.0
	for k in 12:
		var a: float = TAU * k / 12.0
		var from := Vector3(isle.x + sin(a) * 13.0, wy - 1.2, isle.z + cos(a) * 13.0)
		await _put(from)
		Input.action_press("jump")
		await _toward(isle, 170, 0.5)
		Input.action_release("jump")
		closest = minf(closest, Vector2(ember.global_position.x - isle.x, ember.global_position.z - isle.z).length())
		if ember.global_position.y > wy + 0.2:
			ashore += 1
	check("the island cannot be climbed out onto from any of 12 sides", ashore == 0 and closest > 8.5, "%d ashore, closest %.1f m" % [ashore, closest])
	await _put(Vector3(isle.x + 6.7, 1.7, isle.z + 4.0))       # (on the rock, which stands prouder than the ground under it)
	check("its top is dry and level to the brink", ember.is_on_floor() and ember.global_position.y > 1.0, "%s on floor %s" % [ember.global_position - isle, ember.is_on_floor()])
	await _put(Vector3(isle.x - 12.0, wy - 1.0, isle.z - 10.0))
	await _toward(dock, 700, 1.5)
	await _toward(f.ground(-2.0, Field.LAKE.y - 52.0), 500, 1.5)
	check("from the island's foot she can swim home and stand on dry land", not ember.swimming and ember.global_position.y > wy, "%s" % ember.global_position)
	# the wreck in the deep, there and back on one breath
	var finds: Node = null
	for n in f.find_children("*", "", true, false):
		if n is WorldFinds:
			finds = n
	var box: Vector3 = (finds.get("sites") as Dictionary)["sunken"]
	await _put(Vector3(box.x + 1.2, wy - 1.0, box.z + 1.0))
	var stones: int = GameState.sunstones
	Input.action_press("block")
	for i in 420:
		await get_tree().physics_frame
		if ember.global_position.y < box.y + 0.9:
			break
	Input.action_release("block")
	await _frames(20)
	check("the strongbox is in reach at the bottom of the deep", GameState.prompt_text.contains("strongbox"), "%.1f m down, prompt '%s'" % [wy - ember.global_position.y, GameState.prompt_text])
	Input.action_press("interact")
	await _frames(3)
	Input.action_release("interact")
	check("it opens under water", GameState.sunstones == stones + 50 and GameState.message_text != "")
	GameState.clear_all_messages()
	Input.action_press("jump")
	for i in 420:
		await get_tree().physics_frame
		if not ember.under:
			break
	_release()
	check("there and back on one breath, with some to spare", ember.breath > 4.0 and not ember.under and GameState.hearts == GameState.max_hearts, "%.1f s left" % ember.breath)
	# out to sea
	await _put(Vector3(-60, wy - 1.0, 480.0))
	Input.action_press("move_forward")
	var furthest := 0.0
	for i in 1500:
		rig.yaw = PI
		await get_tree().physics_frame
		furthest = maxf(furthest, ember.global_position.z)
	Input.action_release("move_forward")
	check("the open mere turns her back before the edge of the country", furthest < 512.0 and ember.swimming, "z %.0f" % furthest)
	# everything called swimmable is the lake, a tarn or the fen: nowhere is there water out of sight in a pit
	var lowest := 0.0
	var pits: Array[String] = []
	for x in range(-510, 511, 5):
		for z in range(-510, 330, 5):
			var gh: float = FieldLand.height(x, z)
			if gh < wy - EmberPlayer.SWIM_IN:
				lowest = minf(lowest, gh)
				if pits.size() < 6:
					pits.append("(%d, %d) %.1f" % [x, z, gh])
	print("     deep water north of the fen: ", pits, " lowest %.1f" % lowest)


func _shrine() -> void:
	await _go("shrine")
	check("the shrine's dead water is not for swimming", ember.water_here(Vector3(0, -3.0, -30.0)) == -INF and get_tree().get_nodes_in_group("swim_area").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty())


# ---------------------------------------------------------------- pictures

func _snap(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/swim_%s.png" % file)


func _shots() -> void:
	GameState.items = {"emberblade": true, "wingshield": true}
	await _go("village")
	var c: Vector2 = Village.POND
	await _put(Vector3(c.x - 3.2, -1.7, c.y))
	rig.pitch = -0.25
	rig.yaw = 0.8
	rig.distance = 3.6
	await _frames(40)
	await _snap("tread")
	await _go("field")
	rig.pitch = -0.3
	await _put(Vector3(-4.0, -1.8, 380.0))
	Input.action_press("move_forward")
	for i in 130:
		rig.yaw = -2.0 + (1.3 if i > 60 else 0.0)
		await get_tree().physics_frame
		if i == 58:
			await _snap("stroke_a")
	_release()
	Input.action_press("move_right")
	rig.yaw = -2.0
	for i in 110:
		await get_tree().physics_frame
		if i in [60, 74, 88, 102]:
			await _snap("side_%d" % i)
	Input.action_release("move_right")
	rig.distance = 5.0
	var d: Vector2 = FieldLand.DEEP
	await _put(Vector3(d.x + 5.0, -2.0, d.y + 5.0))
	rig.yaw = 0.8
	rig.pitch = -0.35
	Input.action_press("block")
	await _frames(120)
	Input.action_press("move_forward")
	await _frames(35)
	await _snap("deep")
	_release()
	rig.pitch = -0.12
	rig.distance = 9.0
	await _put(Vector3(Field.ISLE.x - 14.0, -2.0, Field.ISLE.y - 14.0))
	rig.yaw = atan2(-14.0, -14.0)
	await _frames(40)
	await _snap("island")
