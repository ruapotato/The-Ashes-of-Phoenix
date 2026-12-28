extends Node
## Scripted runs at small steps, slopes, corners, thin floors, low roofs and bars: what the suites do not try.
##   ./godot --headless --fixed-fps 60 --path . res://tools/probe_player.tscn -- play [steps slopes corners fall roof bars wall cam wallrun drops thicket nook early reach]
## Prints what happened; lines beginning FAIL are faults.

var fails := 0
var main: Node
var ember: EmberPlayer
var arena: Node3D
var trace := false
const Y := 400.0


func check(what: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + what + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func box(pos: Vector3, size: Vector3, rot := Vector3.ZERO, layer := 1) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation = rot
	b.collision_layer = layer
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	b.add_child(cs)
	arena.add_child(b)
	return b


func put(p: Vector3, yaw := PI) -> void:
	for a: String in ["move_forward", "move_back", "move_left", "move_right", "jump", "block", "attack", "ash"]:
		Input.action_release(a)
	GameState.clear_all_messages()
	ember._end_moves()
	ember._grab_wait = 0.0
	ember._ash = 0.0
	ember._ash_cd = 0.0
	ember.collision_mask = 5
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	ember.rotation.y = yaw
	main.rig.yaw = 0.0
	await frames(20)


func fresh() -> void:
	if arena != null:
		arena.queue_free()
	arena = Node3D.new()
	add_child(arena)
	box(Vector3(0, Y - 0.5, 0), Vector3(200, 1, 200))
	await frames(2)


func _ready() -> void:
	var args: Array = Array(OS.get_cmdline_user_args())
	args.erase("play")
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	ember = main.player
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "ashform": true}
	GameState.max_hearts = 10
	GameState.hearts = 10
	for a: String in (args if not args.is_empty() else ["steps", "slopes", "corners", "fall", "roof", "bars", "wall", "cam", "wallrun", "drops", "thicket", "nook", "early"]):
		await fresh()
		await call(a)
	print("probe_player: %d failures" % fails)
	get_tree().quit()


## Walks north (-Z) for n frames at `push` of the stick. Returns [how far she got, the least speed after the first half second, her greatest height].
func walk(n: int, push := 1.0) -> Array:
	var from: Vector3 = ember.global_position
	Input.action_press("move_forward", push)
	var least := 99.0
	var top := -INF
	for i in n:
		await get_tree().physics_frame
		if i > 30:
			least = minf(least, Vector2(ember.velocity.x, ember.velocity.z).length())
		if trace and (i % 6 == 0 or (i > 78 and i < 92)):
			print("    ", i, " ", ember.global_position - Vector3(0, Y, 0), " v ", ember.velocity, " wall ", ember.is_on_wall(), " grab ", ember._grab_t, " wedged ", ember._wedged, " floor ", ember.is_on_floor(), " n ", ember.get_wall_normal(), " cols ", ember.get_slide_collision_count())
		top = maxf(top, ember.global_position.y)
	Input.action_release("move_forward")
	return [from.z - ember.global_position.z, least, top - Y]


func steps() -> void:
	var k := 0
	var hs: Array[float] = [0.02, 0.04, 0.05, 0.06, 0.08, 0.12, 0.2, 0.3, 0.38, 0.40, 0.42, 0.5, 0.55, 0.6]
	for h: float in hs:
		box(Vector3(-60 + k * 6.0, Y + h * 0.5, -8), Vector3(4, h, 8))
		k += 1
	k = 0
	for h: float in hs:
		for push: float in [1.0, 0.35]:
			await put(Vector3(-60 + k * 6.0, Y + 0.05, -1.5))
			var r: Array = await walk(150 if push == 1.0 else 330, push)
			var up: bool = float(r[2]) > h - 0.03 and ember.global_position.z < -4.2
			print("step %.2f push %.2f: went %.2f m, on top %s, y %.3f" % [h, push, float(r[0]), up, ember.global_position.y - Y])
			if h <= EmberPlayer.WALK_UP:
				check("a %.2f m kerb is walked up at push %.2f" % [h, push], up)
		# and slantwise
		await put(Vector3(-60 + k * 6.0 - 1.5, Y + 0.05, -2.5))
		Input.action_press("move_right", 0.7)
		var r2: Array = await walk(150, 0.7)
		Input.action_release("move_right")
		var up2: bool = ember.global_position.y > Y + h - 0.03
		if h <= EmberPlayer.WALK_UP:
			check("a %.2f m kerb is walked up slantwise" % h, up2, "y %.3f z %.2f" % [ember.global_position.y - Y, ember.global_position.z])
		k += 1
	# off the top again, running: she should not hang in the air or stop at the edge
	await put(Vector3(-60 + 9 * 6.0, Y + 0.45, -6.0), 0.0)
	Input.action_press("move_back")
	await frames(90)
	Input.action_release("move_back")
	check("she runs off a 0.40 kerb again", ember.global_position.z > -3.0 and ember.is_on_floor(), str(ember.global_position))


func slopes() -> void:
	var k := 0
	var degs: Array[float] = [15.0, 30.0, 40.0, 48.0, 52.0, 60.0, 70.0]
	for d: float in degs:
		# a ramp rising to the north
		var a: float = deg_to_rad(d)
		box(Vector3(-40 + k * 10.0, Y + sin(a) * 4.0 - cos(a) * 0.25, -4.0 - cos(a) * 4.0), Vector3(5, 0.5, 8.0), Vector3(a, 0, 0))
		k += 1
	k = 0
	for d: float in degs:
		await put(Vector3(-40 + k * 10.0, Y + 0.05, -1.5))
		var r: Array = await walk(120)
		var high: float = ember.global_position.y - Y
		# then let go and stand
		await frames(40)
		var p0: Vector3 = ember.global_position
		var jit := 0.0
		for i in 90:
			var was: Vector3 = ember.global_position
			await get_tree().physics_frame
			jit = maxf(jit, absf(ember.global_position.y - was.y))
		var slid: float = p0.distance_to(ember.global_position)
		print("slope %d: climbed to %.2f, then slid %.3f in 1.5 s, worst step %.4f, on floor %s" % [int(d), high, slid, jit, ember.is_on_floor()])
		if d <= 48.0:
			check("she stands still on a %d degree slope" % int(d), slid < 0.02 and high > 1.0, "slid %.3f, climbed %.2f" % [slid, high])
		else:
			check("she does not stay hung up on a %d degree slope" % int(d), ember.is_on_floor() or ember.global_position.y < Y + 0.6 or slid > 0.2, "y %.2f floor %s slid %.3f wedged %.2f" % [high, ember.is_on_floor(), slid, ember._wedged])
		k += 1


func corners() -> void:
	# a wall met at a slant, a pillar's corner met head on, the inside corner of two walls
	box(Vector3(0, Y + 1.5, -6), Vector3(12, 3, 1), Vector3(0, deg_to_rad(40.0), 0))
	await put(Vector3(-2, Y + 0.05, 0))
	var r: Array = await walk(150)
	trace = false
	check("she slides along a wall met at 40 degrees", float(r[1]) > 3.0, "least speed %.2f, went %.2f" % [float(r[1]), float(r[0])])
	box(Vector3(30, Y + 1.5, -6), Vector3(2, 3, 2), Vector3(0, deg_to_rad(45.0), 0))
	await put(Vector3(30.12, Y + 0.05, 0))
	r = await walk(150)
	check("she slips past a pillar's corner met almost head on", ember.global_position.z < -7.0, "z %.2f, least speed %.2f" % [ember.global_position.z, float(r[1])])
	# a gap just wide enough
	box(Vector3(59.0, Y + 1.5, -6), Vector3(2, 3, 2))
	box(Vector3(61.6, Y + 1.5, -6), Vector3(2, 3, 2))
	await put(Vector3(60.1, Y + 0.05, 0))
	r = await walk(150)
	check("she goes through a 0.6 m gap she is pointed nearly at", ember.global_position.z < -7.0, "z %.2f x %.2f" % [ember.global_position.z, ember.global_position.x])


func fall() -> void:
	# a thin floor far below a great height
	box(Vector3(0, Y + 3.0, -30), Vector3(6, 0.1, 6))
	GameState.items.erase("phoenix_plume")
	await put(Vector3(0, Y + 160.0, -30))
	var most := 0.0
	for i in 400:
		await get_tree().physics_frame
		most = maxf(most, -ember.velocity.y)
		if ember.is_on_floor():
			break
	check("a thin floor stops her at any speed", ember.global_position.y > Y + 2.9, "y %.2f, fastest %.1f m/s" % [ember.global_position.y - Y, most])
	GameState.items["phoenix_plume"] = true


func roof() -> void:
	# a ledge with too little room above it must not be caught; a real one right under a roof with room must
	box(Vector3(0, Y + 0.75, -6), Vector3(4, 1.5, 4))
	box(Vector3(0, Y + 2.7, -6), Vector3(4, 0.4, 4))          # one metre of room above the block
	await put(Vector3(0, Y + 0.05, -3.0))
	Input.action_press("move_forward")
	await frames(8)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	var caught := false
	for i in 90:
		await get_tree().physics_frame
		caught = caught or ember._grab_t >= 0.0
	Input.action_release("move_forward")
	check("no edge is caught where there is no room to stand", not caught)
	# gliding up under a roof and into a wall: never stuck
	box(Vector3(20, Y + 4.0, -10), Vector3(8, 0.4, 12))
	box(Vector3(20, Y + 2.0, -16), Vector3(8, 4, 0.5))
	await put(Vector3(20, Y + 0.05, -5.0))
	Input.action_press("move_forward")
	Input.action_press("jump")
	await frames(240)
	Input.action_release("jump")
	Input.action_release("move_forward")
	await frames(60)
	check("after gliding into a wall under a roof she is down on the floor", ember.is_on_floor() and ember.global_position.y < Y + 0.3, str(ember.global_position - Vector3(0, Y, 0)))


func bars() -> void:
	# iron bars (layer 3) 0.12 thick, and a wall 0.45 m behind them: ash goes through the bars, not the wall,
	# and she is never whole again inside either
	box(Vector3(0, Y + 1.5, -6), Vector3(4, 3, 0.12), Vector3.ZERO, 4)
	box(Vector3(0, Y + 1.5, -6.9), Vector3(4, 3, 0.6))
	box(Vector3(-2.3, Y + 1.5, -6.4), Vector3(0.6, 3, 2))
	box(Vector3(2.3, Y + 1.5, -6.4), Vector3(0.6, 3, 2))
	await put(Vector3(0, Y + 0.05, -3.5))
	var r: Array = await walk(60)
	check("bars stop her on foot", ember.global_position.z > -5.7, "z %.2f" % ember.global_position.z)
	ember.ash_form()
	Input.action_press("move_forward")
	var whole_in_bars := false
	for i in 240:
		await get_tree().physics_frame
		if ember._ash <= 0.0 and ember._in_bars():
			whole_in_bars = true
	Input.action_release("move_forward")
	check("she never re-forms inside the bars", not whole_in_bars, "z %.2f ash %.2f" % [ember.global_position.z, ember._ash])
	check("the wall behind the bars stops the ash", ember.global_position.z > -6.4, "z %.2f" % ember.global_position.z)
	print("  in the gap: z %.2f, ash left %.2f, mask %d" % [ember.global_position.z, ember._ash, ember.collision_mask])
	# and can she get out again?
	Input.action_press("move_back")
	await frames(200)
	Input.action_release("move_back")
	check("she can come out of the gap again", ember.global_position.z > -5.6 and ember._ash <= 0.0, "z %.2f ash %.2f" % [ember.global_position.z, ember._ash])


class Dummy extends StaticBody3D:
	var hits := 0
	func take_hit(_from: Node3D, _dmg: int) -> void:
		hits += 1


func wall() -> void:
	# something that can be hit stands behind a stone wall: the blade must not reach it
	box(Vector3(0, Y + 1.5, -5.0), Vector3(4, 3, 0.4))
	var d := Dummy.new()
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.4
	cs.shape = sh
	d.add_child(cs)
	arena.add_child(d)
	d.global_position = Vector3(0, Y + 0.6, -5.8)
	await put(Vector3(0, Y + 0.05, -4.5))
	await frames(5)
	for k in 3:
		Input.action_press("attack")
		await frames(3)
		Input.action_release("attack")
		await frames(40)
	check("the blade does not strike through a stone wall", d.hits == 0, "%d blows landed, she stands at z %.2f" % [d.hits, ember.global_position.z])
	# nor does a bolt of fire thrown with her nose to it
	GameState.items["wand"] = true
	await put(Vector3(0, Y + 0.05, -4.55))
	d.global_position = Vector3(0, Y + 1.15, -5.8)
	d.hits = 0
	ember.bolt()
	await frames(30)
	check("a bolt thrown against a wall does not start beyond it", d.hits == 0, "%d" % d.hits)
	# the same thing in the open, at the tip of the blade and beyond it
	for far: float in [1.2, 1.6, 2.0, 2.4]:
		d.hits = 0
		d.global_position = Vector3(20, Y + 0.6, -5.0 - far)
		await put(Vector3(20, Y + 0.05, -5.0))
		Input.action_press("attack")
		await frames(3)
		Input.action_release("attack")
		await frames(40)
		print("  a 0.4 m ball %.1f m ahead: %d blows" % [far, d.hits])
	for side: float in [0.8, 1.2, 1.6]:
		d.hits = 0
		d.global_position = Vector3(20 + side, Y + 0.6, -4.8)
		await put(Vector3(20, Y + 0.05, -5.0))
		Input.action_press("attack")
		await frames(3)
		Input.action_release("attack")
		await frames(40)
		print("  a 0.4 m ball %.1f m to the side and 0.2 behind: %d blows" % [side, d.hits])


func cam() -> void:
	var rig: FollowCamera = main.rig
	var space := ember.get_world_3d().direct_space_state
	# a passage 1.4 m wide and 2.2 m high, 12 m long, shut at the far end; she walks in, turns round and walks out
	box(Vector3(-1.2, Y + 1.5, -10), Vector3(1.0, 3, 12))
	box(Vector3(1.2, Y + 1.5, -10), Vector3(1.0, 3, 12))
	box(Vector3(0, Y + 2.45, -10), Vector3(3.4, 0.5, 12))
	box(Vector3(0, Y + 1.5, -16.5), Vector3(3.4, 3, 1.0))
	await put(Vector3(0, Y + 0.05, -1.0))
	var inside := 0
	var near := 0
	var least := 99.0
	var probe := SphereShape3D.new()
	probe.radius = 0.06
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = probe
	q.collision_mask = 1
	q.exclude = [ember.get_rid()]
	for leg in 3:
		Input.action_press(["move_forward", "move_back", "move_forward"][leg])
		if leg == 2:
			Input.action_press("block")
		for i in 150:
			await get_tree().physics_frame
			await get_tree().process_frame
			q.transform = Transform3D(Basis.IDENTITY, rig.camera.global_position)
			if not space.intersect_shape(q, 1).is_empty():
				inside += 1
			var d: float = rig.camera.global_position.distance_to(ember.global_position + Vector3(0, 1.5, 0))
			least = minf(least, d)
			if d < 0.45 and rig.camera.get_cull_mask_value(20):
				near += 1
		Input.action_release(["move_forward", "move_back", "move_forward"][leg])
		Input.action_release("block")
	check("in a narrow passage the camera is never in the stone", inside == 0, "%d frames" % inside)
	check("...nor inside her head while she is drawn", near == 0, "%d frames, nearest %.2f" % [near, least])
	# a corner, back to the walls, shield up
	box(Vector3(30, Y + 1.5, -10.5), Vector3(8, 3, 1.0))
	box(Vector3(34.5, Y + 1.5, -7), Vector3(1.0, 3, 8))
	await put(Vector3(33.6, Y + 0.05, -9.6), 0.0)      # facing south, out of the corner... camera would be behind her, in the wall
	await frames(5)
	Input.action_press("block")
	inside = 0
	near = 0
	for i in 120:
		await get_tree().physics_frame
		await get_tree().process_frame
		q.transform = Transform3D(Basis.IDENTITY, rig.camera.global_position)
		if not space.intersect_shape(q, 1).is_empty():
			inside += 1
		if rig.camera.global_position.distance_to(ember.global_position + Vector3(0, 1.5, 0)) < 0.45 and rig.camera.get_cull_mask_value(20):
			near += 1
	Input.action_release("block")
	check("shield up with her back in a corner: the camera is not in the wall (but for the moment it swings)", inside <= 2, "%d frames" % inside)
	check("...nor in her head", near == 0, "%d frames; out %.2f" % [near, rig._out])


## Runs along long walls set at several angles, pressing into them, and counts the frames in which she all but stops.
func wallrun() -> void:
	var k := 0
	for d: float in [0.0, 10.0, 20.0, 30.0, 40.0, 50.0, 60.0, 70.0, 80.0]:
		await fresh()
		k = 0
		box(Vector3(-60 + k * 40.0, Y + 1.5, -8), Vector3(90, 3, 1), Vector3(0, deg_to_rad(d), 0))
		await put(Vector3(-60 + k * 40.0 - 6.0 * cos(deg_to_rad(d)), Y + 0.05, -8.0 + 6.0 * sin(deg_to_rad(d)) + 3.0))
		Input.action_press("move_forward")
		if d < 30.0:
			Input.action_press("move_right", 0.6)
		var stops := 0
		var sum := 0.0
		var n := 0
		var when := ""
		for i in 420:
			var was: Vector3 = ember.global_position
			await get_tree().physics_frame
			if i > 60:
				var v: float = was.distance_to(ember.global_position) * 60.0
				sum += v
				n += 1
				if v < 0.8:
					stops += 1
					when += " %d" % i
		Input.action_release("move_forward")
		Input.action_release("move_right")
		check("along a wall turned %d degrees she keeps going" % int(d), stops <= 2 and sum / n > 2.0, "y %.4f, %d frames all but stopped (%s), mean speed %.2f, should be %.2f" % [ember.global_position.y - Y, stops, when.left(60), sum / n, 5.5 * sin(deg_to_rad(d)) if d >= 30.0 else 0.0])
		k += 1


## A cinder struck at the top of its hop leaves what it leaves on the floor.
func drops() -> void:
	await put(Vector3(0, Y + 0.05, 0))
	var highest := -INF
	for k in 6:
		var c := Cinderling.new()
		arena.add_child(c)
		c.global_position = Vector3(3.0 + k, Y + 1.1, -3.0)
		await frames(1)
		c.take_hit(ember, 9)
	await frames(3)
	var n := 0
	for s in arena.get_children():
		if s is Sunstone or s is HeartPickup:
			n += 1
			highest = maxf(highest, (s as Node3D).global_position.y - Y)
	check("what a cinder drops lies on the floor", n > 0 and highest < 0.1, "%d things, the highest %.2f m up" % [n, highest])


## Ash in among bars: her time is up all the same, and she comes out on the nearer side; never through a wall.
func thicket() -> void:
	for far: float in [-5.9, -7.0]:          # (she drifts on for the best part of a metre)
		await fresh()
		box(Vector3(0, Y + 1.5, -7), Vector3(6, 3, 2.0), Vector3.ZERO, 4)          # 2 m deep: z -6 to -8
		await put(Vector3(0, Y + 0.05, -4.0))
		ember.ash_form()
		Input.action_press("move_forward")
		while ember.global_position.z > far:
			await get_tree().physics_frame
		Input.action_release("move_forward")
		var n := 0
		while ember._ash > 0.0 and n < 300:
			n += 1
			await get_tree().physics_frame
		await frames(20)
		var z: float = ember.global_position.z
		check("in the bars at %.1f her time is up in time" % far, n < 110 and not ember._in_bars(), "%d frames, z %.2f" % [n, z])
		check("...and she is out on the nearer side", (z > -5.8 if far > -6.5 else z < -8.2) and ember.is_on_floor(), "z %.2f" % z)
	# the same, with a shut door just beyond the bars: back the way she came
	await fresh()
	box(Vector3(0, Y + 1.5, -7), Vector3(6, 3, 2.0), Vector3.ZERO, 4)
	box(Vector3(0, Y + 1.5, -8.05), Vector3(6, 3, 0.1))
	await put(Vector3(0, Y + 0.05, -4.0))
	ember.ash_form()
	Input.action_press("move_forward")
	await frames(130)
	Input.action_release("move_forward")
	await frames(10)
	check("a door behind the bars is not passed", ember.global_position.z > -5.8 and ember._ash <= 0.0, "z %.2f" % ember.global_position.z)
	# and with nothing but air beyond them
	await fresh()
	box(Vector3(0, Y + 99.5, 0), Vector3(20, 1, 14))
	box(Vector3(0, Y + 101.5, -7), Vector3(6, 3, 2.0), Vector3.ZERO, 4)
	await put(Vector3(0, Y + 100.05, -4.0))
	ember.ash_form()
	Input.action_press("move_forward")
	while ember.global_position.z > -5.9 and ember._ash > 0.0:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await frames(110)
	check("nor is she put out over a drop", ember.global_position.z > -5.8 and ember.is_on_floor(), str(ember.global_position - Vector3(0, Y, 0)))


## Eggs in places she does not fit in.
func nook() -> void:
	GameState.items["egg"] = true
	# a low passage 0.8 m high between two walls, 6 m long: open at both ends
	for z: float in [-5.5, -7.0, -8.5]:
		await fresh()
		box(Vector3(0, Y + 2.3, -7), Vector3(12, 3, 4.0))
		await put(Vector3(0, Y + 0.05, 0.0))
		var e: PhoenixEgg = _lay(Vector3(0, Y + 0.05, z))
		await frames(5)
		ember.use_egg()
		await frames(50)
		var p: Vector3 = ember.global_position - Vector3(0, Y, 0)
		check("an egg under a wall at %.1f: she comes up clear of it, on the floor" % z, ember._fits(ember.global_position) and ember.is_on_floor() and (p.z > -4.8 or p.z < -9.1) and absf(p.z - z) < 3.0 and not ember.frozen, "%s" % p)
		if is_instance_valid(e):
			e.take_back()
	# a hole just big enough for it, with a wall all round but for one side: never through the wall
	await fresh()
	box(Vector3(0, Y + 2.3, -7), Vector3(3, 3, 3.0))
	box(Vector3(-1.5, Y + 0.4, -7), Vector3(0.1, 0.8, 3.0))
	box(Vector3(1.5, Y + 0.4, -7), Vector3(0.1, 0.8, 3.0))
	box(Vector3(0, Y + 0.4, -8.5), Vector3(3, 0.8, 0.1))
	await put(Vector3(5, Y + 0.05, 0.0))
	_lay(Vector3(0, Y + 0.05, -8.0))
	await frames(5)
	ember.use_egg()
	await frames(50)
	check("an egg at the back of a hole: out by the mouth of it", ember.global_position.z > -5.4 and ember._fits(ember.global_position), str(ember.global_position - Vector3(0, Y, 0)))
	# shut in altogether
	box(Vector3(0, Y + 0.4, -5.5), Vector3(3, 0.8, 0.1))
	await put(Vector3(5, Y + 0.05, 0.0))
	var last: PhoenixEgg = _lay(Vector3(0, Y + 0.05, -7.0))
	await frames(5)
	ember.use_egg()
	await frames(50)
	check("an egg with no way to it: she is where she was, and so is the egg", ember.global_position.distance_to(Vector3(5, Y, 0)) < 0.3 and is_instance_valid(last) and last.is_in_group("egg") and ember.model.visible and not ember.frozen, str(ember.global_position - Vector3(0, Y, 0)))
	last.take_back()
	GameState.items.erase("egg")


func _lay(at: Vector3) -> PhoenixEgg:
	var e := PhoenixEgg.new()
	arena.add_child(e)
	e.global_position = at
	return e


## A press of jump a little too early, or a little too late, is still a jump.
func early() -> void:
	GameState.items.erase("phoenix_plume")
	for ahead: int in [1, 3, 5, 14]:
		await put(Vector3(0, Y + 0.05, 0))
		Input.action_press("jump")
		await frames(2)
		Input.action_release("jump")
		var t := 2
		while not (ember.is_on_floor() and t > 10):          # how long a jump lasts
			await get_tree().physics_frame
			t += 1
		await frames(20)
		Input.action_press("jump")
		await frames(2)
		Input.action_release("jump")
		await frames(t - 2 - ahead)
		Input.action_press("jump")
		await frames(1)
		Input.action_release("jump")
		var again := false
		for i in 25:
			await get_tree().physics_frame
			again = again or (i > ahead + 2 and ember.velocity.y > 2.0)
		check("jump pressed %d frames before she lands %s" % [ahead, "is kept" if ahead < 6 else "is not"], again == (ahead < 6))
		await frames(60)
	box(Vector3(30, Y + 2.0, 0), Vector3(4, 0.4, 4))
	for late: int in [3, 12]:
		await put(Vector3(30, Y + 2.25, 0.0))
		Input.action_press("move_forward")
		while ember.is_on_floor():
			await get_tree().physics_frame
		await frames(late)
		Input.action_press("jump")
		await frames(2)
		Input.action_release("jump")
		check("jump pressed %d frames after she runs off an edge %s" % [late, "is a jump" if late < 7 else "is not"], (ember.velocity.y > 2.0) == (late < 7), "%.1f" % ember.velocity.y)
		Input.action_release("move_forward")
		await frames(60)
	GameState.items["phoenix_plume"] = true


## Where the point of the sword really goes while a blow is live, by the picture, next to what the blow takes in.
func reach() -> void:
	for what: String in ["cut 1", "cut 2", "cut 3", "stab", "leap"]:
		if what == "cut 1" or what == "stab":
			await put(Vector3(0, Y + 0.05, 0))
			await frames(80)
		if what == "stab":
			Input.action_press("block")
			await frames(30)
		if what == "leap":
			Input.action_release("block")
			await put(Vector3(0, Y + 0.05, 0))
			Input.action_press("jump")
			await frames(2)
			Input.action_release("jump")
			await frames(14)
		Input.action_press("attack")
		await frames(2)
		Input.action_release("attack")
		var most := -9.0
		var left := 0.0
		var right := 0.0
		var path := ""
		for i in 60:
			await get_tree().physics_frame
			var live: bool = (ember._stab > 0.09 and ember._stab < 0.22) or (ember.jump_attack == 1 and ember.velocity.y < 0.0) or (ember.jump_attack == 2 and ember._jump_atk_t < 0.12) or (ember.jump_attack == 0 and ember._attack / EmberPlayer.ATTACK_TIME > 0.22 and ember._attack / EmberPlayer.ATTACK_TIME < 0.70)
			if live:
				var tip: Vector3 = ember.global_transform.affine_inverse() * (ember.model.sword.global_transform * Vector3(0, 0, 0.80))
				path += " (%.2f %.2f %.2f)" % [tip.x, tip.y, tip.z]
				most = maxf(most, tip.z)
				left = maxf(left, tip.x)
				right = minf(right, tip.x)
			elif path != "" and ember._attack < 0.0 and ember._stab < 0.0:
				break
		print("%s: point at most %.2f m ahead, %.2f left, %.2f right:%s" % [what, most, left, -right, path])
		Input.action_release("block")
