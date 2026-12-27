class_name UnderStairDeeps
extends UnderStairWorks
## The Under-Stair, y -9: the bottom. East the Quench, under the ringing floor. West the Ferry Stage, the Dark Water (only
## the ferryman knows the way, and only while he lasts) and the Far Bank (the FAR BANK lamp; cold air from the west).

const DOCK := Vector3(-28.0, LOW, -68.9)
const FAR := Vector3(-28.0, LOW, -85.0)
const WATER_Y := LOW - 0.45
const GATE_Z := -77.0

const T_STAGE := "FERRY. Please wake the ferryman.\n\nHe is on the quay, north. He is quite all right when he is up.\nThe water-gate opens for him, and for nobody else."
const T_FAR := "In the west wall there is a crack you could put your arm down, and a root as thick as a cart coming in through it. The air that comes with it is as cold as a key.\n---\nIt smells of grass, and cut hay, and somebody's supper.\n---\nFlick: \"That's funny. That smells like...\"\n\nHe doesn't finish."

var quench_door: StaticBody3D
var quench_it: Interactable
var lock_stage: StaticBody3D
var boat: AnimatableBody3D
var ferryman: Raised = null
var _boat_u := 0.0                    # 0 at the stage, 1 at the far quay
var _boat_len := 1.0
var _course: PackedVector3Array
var _gate: StaticBody3D
var _landed_t := 0.0
var crossings := 0
var lamp_d: Lamp
var gate_it: Interactable
var far_it: Interactable


func _build_deeps() -> void:
	_quench()
	_stage()
	_dark_water()
	_far_bank()


# ====================================================================== the quench

func _quench() -> void:
	var r: Room = enter("quench")
	r.back = Vector3(18.8, LOW + 0.3, -48)
	pond(rect_poly(20.4, 35.6, -54.4, -41.6), LOW - 0.35, 2.8, Vector2.ZERO, "canal")
	for q: Vector2 in [Vector2(20.0, -54.8), Vector2(36.0, -54.8), Vector2(20.0, -41.2), Vector2(36.0, -41.2)]:
		var b := StaticBody3D.new()
		b.position = Vector3(q.x, LOW, q.y)
		_root.add_child(b)
		_part(b, MeshKit.column([[0.0, 0.8, 0.8], [0.3, 0.6, 0.6], [6.8, 0.5, 0.5], [7.8, 0.9, 0.9], [8.3, 1.2, 1.2]], 10), stone("works"), Vector3.ZERO)
		WorldProps.cyl(b, 0.6, 8.0)
	quench_door = way_door("well0", "quench", true, 0.5)
	quench_it = lever(Vector3(18.0, LOW, -45.0), -PI * 0.5 + PI, "Turn the sluice-man's wheel", func() -> void:
		if done("quench"):
			tell("The door is down.")
			return
		mark("quench")
		_move_door(quench_door, true)
		tell("West, a door goes down. Beyond it is the foot of the stair."))[0]
	carving(Vector3(18.4, LOW, -51.6), 1.3, "THE QUENCH\n\nWhere they cooled the bells. If you have come in by the roof, you guessed.", "Read the plate")
	spill([Vector3(26, LOW - 2.7, -46), Vector3(28, LOW - 2.7, -50), Vector3(31, LOW - 2.7, -47)], 5)
	_light(Vector3(28, LOW + 5.0, -48), Color(1.0, 0.66, 0.38), 2.0, 13.0)
	_light(Vector3(28, LOW - 1.4, -48), Color(0.26, 0.90, 0.72), 2.0, 9.0)
	dress_room("quench", 6, [Vector3(17, 0, -45), Vector3(17, 0, -48)])
	pots([Vector3(37.4, LOW, -45.0), Vector3(37.6, LOW, -51.0)])
	_say("quench", "Flick, dripping: \"I'd just got DRY from last week.\"")


# ====================================================================== the ferry stage

func _stage() -> void:
	var r: Room = enter("stage")
	r.back = Vector3(-20.6, LOW + 0.3, -48)
	lock_stage = way_lock("well0", "stage", "l_stage", 0.5)
	not_before(lock_stage, func() -> bool: return GameState.has_item("breath"), "FERRY. CLOSED.\n\nThe ferryman is asleep. Nobody has the breath to wake him.\n\nThe chains stay as they are.")
	carving(Vector3(-24.0, LOW, -52.6), 0.5, T_STAGE)
	# where he used to sleep, before he moved nearer to his work
	bed_niche(r, 2.6)
	var it := Interactable.new("Look at the empty niche", 1.8, func() -> void: tell("Nobody in it. There is a saucer for the fares, with one coin and a sugar mouse in it, and a card:

GONE TO BE NEARER THE BOAT."))
	it.position = bed_niche_front(r, 2.6) + Vector3(0, 0.9, 0)
	_root.add_child(it)
	for e: Array in [[-33.6, -50.6, 1.0], [-34.2, -49.2, 0.9], [-22.0, -42.6, 1.0]]:
		barrel(Vector3(e[0], LOW, e[1]), e[2])
	for k in 3:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(-30.0 + k * 2.4, LOW + 0.1, -41.4), Vector3(-29.6 + k * 2.4, LOW + 2.4, -40.4)]), [0.05, 0.04], 6), oak(), Vector3.ZERO)
	_part(_root, MeshKit.ring(0.55, 0.55, Vector2(0.10, 0.10), 24, 7), soft(Color(0.60, 0.46, 0.28)), Vector3(-23.6, LOW + 0.1, -50.0))
	_part(_root, MeshKit.ring(0.40, 0.40, Vector2(0.10, 0.10), 24, 7), soft(Color(0.60, 0.46, 0.28)), Vector3(-23.6, LOW + 0.28, -50.0))
	draught(Vector3(-28.0, LOW, -43.0))
	_light(Vector3(-28, LOW + 4.6, -48), Color(0.56, 1.0, 0.62), 2.4, 12.0)
	_light(Vector3(-33, LOW + 2.8, -45), Color(1.0, 0.78, 0.48), 1.8, 7.0)
	dress_room("stage", 6, [r_spot(r, 2.6)])
	_pack("stage", "stage", [["g", Vector3(-32, LOW + 0.1, -44)], ["c", Vector3(-24, LOW + 0.3, -45)]])


# ====================================================================== the dark water

func _dark_water() -> void:
	var r: Room = enter("canal")
	r.back = Vector3(-28, LOW + 0.3, -63.6)
	lay_out("ferryman", UnderStairFolk.new("ferryman"), Vector3(-32.6, LOW + 0.05, -64.8), 0.9)
	draught(Vector3(-24.0, LOW, -64.8))
	pond(rect_poly(-35.6, -20.4, -87.0, -67.0), WATER_Y, 3.2, Vector2.ZERO, "canal")
	# a wall across it from roof to bed, with one low gate
	var wall := StaticBody3D.new()
	_root.add_child(wall)
	for e: Array in [[Vector3(-33.6, 0, GATE_Z), Vector3(7.4, 12.0, 1.1)], [Vector3(-22.4, 0, GATE_Z), Vector3(7.4, 12.0, 1.1)], [Vector3(-28.0, 6.2, GATE_Z), Vector3(4.0, 5.6, 1.1)]]:
		var size: Vector3 = e[1]
		var at: Vector3 = e[0]
		at.y = LOW + (6.8 if at.y > 1.0 else 2.3)
		_part(wall, _box(size), stone("canal"), at)
		WorldProps.collider(wall, size, at)
	for sz: float in [-0.62, 0.62]:
		var arch_ := PackedVector3Array()
		for k in 13:
			var a: float = PI * k / 12.0
			arch_.append(Vector3(-28.0 - cos(a) * 1.95, LOW + 2.2 + sin(a) * 1.6, GATE_Z + sz))
		arch_.insert(0, Vector3(-29.95, LOW - 1.0, GATE_Z + sz))
		arch_.append(Vector3(-26.05, LOW - 1.0, GATE_Z + sz))
		_part(_root, MeshKit.tube(arch_, _same(0.24, arch_.size()), 7), stone("works"), Vector3.ZERO)
		for sx: float in [-1.0, 1.0]:          # the corners over the arch
			var corner := PackedVector2Array([Vector2(sx * 2.1, 2.2), Vector2(sx * 2.1, 4.2), Vector2(0.0, 4.2)])
			for k in 7:
				var a: float = PI * 0.5 * (1.0 - k / 6.0)
				corner.append(Vector2(sx * cos(a) * 1.95, 2.2 + sin(a) * 1.6))
			_part(_root, _plate_mesh(corner, 0.10), stone("canal"), Vector3(-28.0, LOW, GATE_Z + sz * 0.92))
		for k in 9:
			_part(_root, MeshKit.blob(k, 0.3, 1.2), soft(Color(0.24, 0.40, 0.24)), Vector3(-34.6 + k * 1.65, LOW - 0.35, GATE_Z + sz * 0.95), Vector3(0.6, 0.22, 0.16))
	_gate = StaticBody3D.new()
	_gate.position = Vector3(-28.0, LOW + 0.6, GATE_Z)
	_root.add_child(_gate)
	WorldProps.collider(_gate, Vector3(4.0, 7.0, 0.3), Vector3(0, -0.2, 0))
	for k in 8:
		_part(_gate, MeshKit.round_box(Vector3(0.46, 7.0, 0.22), 0.04, 0.03, k), oak() if k % 2 == 0 else char_wood(), Vector3(-1.72 + k * 0.49, -0.2, 0))
	for y: float in [-0.2, 1.4, 2.9]:
		_part(_gate, MeshKit.round_box(Vector3(3.9, 0.2, 0.36), 0.03, 0.02), iron(), Vector3(0, y, 0))
	# old piers standing about in it
	for q: Vector3 in [Vector3(-32.4, 0, -72.4), Vector3(-24.0, 0, -73.6), Vector3(-31.0, 0, -82.6), Vector3(-23.6, 0, -80.6)]:
		var b := StaticBody3D.new()
		b.position = Vector3(q.x, LOW - 3.6, q.z)
		_root.add_child(b)
		_part(b, MeshKit.column([[0.0, 0.9, 0.9], [3.2, 0.7, 0.7], [4.0, 0.62, 0.62], [9.0, 0.55, 0.55], [10.6, 1.2, 1.2]], 10), stone("canal"), Vector3.ZERO)
		WorldProps.cyl(b, 0.72, 10.0)
	# the boat: a flat black punt, with a lantern on its nose
	boat = AnimatableBody3D.new()
	boat.sync_to_physics = false
	add_child(boat)
	var hull: Array = []
	for k in 6:
		var z0: float = -1.9 + k * 3.8 / 6.0
		var z1: float = z0 + 3.8 / 6.0
		var rise := func(z: float) -> float: return 0.42 * pow(absf(z) / 1.9, 3.0)
		var ps := PackedVector3Array()
		for z: float in [z0, z1]:
			var y: float = rise.call(z)
			ps.append_array(PackedVector3Array([Vector3(-0.92, y, z), Vector3(0.92, y, z), Vector3(0.76, y - 0.26, z), Vector3(-0.76, y - 0.26, z)]))
		var l: Array = lump8(ps)
		hull.append([l[0], Transform3D(Basis.IDENTITY, l[1])])
		for sx: float in [-1.0, 1.0]:
			hull.append([MeshKit.round_box(Vector3(0.10, 0.34, 0.70), 0.02, 0.01), Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(sx * 0.96, 0.10 + (float(rise.call(z0)) + float(rise.call(z1))) * 0.5, (z0 + z1) * 0.5))])
	_part(boat, bunch(hull), char_wood(), Vector3.ZERO)
	_part(boat, MeshKit.round_box(Vector3(1.7, 0.08, 0.4), 0.02, 0.02), oak(), Vector3(0, 0.30, 0.3))
	_part(boat, MeshKit.tube(PackedVector3Array([Vector3(0, 0.35, -1.75), Vector3(0, 1.1, -1.9), Vector3(0, 1.3, -1.7)]), [0.05, 0.04, 0.03], 6), iron(), Vector3.ZERO)
	_part(boat, _ball, glow_mat("prow", Color(0.70, 1.0, 0.60), 1.6), Vector3(0, 1.12, -1.66), Vector3(0.10, 0.13, 0.10))
	_light(Vector3(0, 1.4, -1.4), Color(0.70, 1.0, 0.62), 2.0, 8.0, boat)
	WorldProps.collider(boat, Vector3(1.9, 0.26, 3.6), Vector3(0, -0.13, 0))
	_course = MeshKit.bezier(DOCK, DOCK + Vector3(2.6, 0, -2.6), Vector3(-28.0, LOW, GATE_Z + 3.6), Vector3(-28.0, LOW, GATE_Z + 0.4), 14)
	_course.append_array(MeshKit.bezier(Vector3(-28.0, LOW, GATE_Z - 0.4), Vector3(-28.0, LOW, GATE_Z - 3.0), FAR + Vector3(-1.8, 0, 3.0), FAR, 14))
	_boat_len = 0.0
	for i in _course.size() - 1:
		_boat_len += _course[i].distance_to(_course[i + 1])
	gate_it = lever(Vector3(-24.6, LOW, -88.6), PI, "Wind up the water-gate", func() -> void:
		if done("watergate"):
			tell("The gate is up, and wedged.")
			return
		mark("watergate")
		tell("The water-gate goes up into its slot, and you kick the wedge in. Anybody can swim it now."))[0]
	_light(Vector3(-28, LOW + 5.0, -70), Color(0.50, 1.0, 0.58), 2.0, 12.0)
	_light(Vector3(-28, LOW + 5.0, -84), Color(0.50, 0.90, 0.80), 2.0, 12.0)
	_light(Vector3(-28, LOW - 1.6, -72), Color(0.20, 0.80, 0.50), 1.8, 8.0)
	dress_room("canal", 7, [Vector3(-36, 0, -70), Vector3(-36, 0, -77), Vector3(-20, 0, -77), Vector3(-36, 0, -84), Vector3(-20, 0, -84), Vector3(-20, 0, -72)])
	_say("canal", "On the quay a man is lying with his hat over his face.\n---\nFlick: \"We're not going to WAKE him, are we. We're going to do the other thing.\"")


func _boat_at(u: float) -> Vector3:
	var want: float = u * _boat_len
	for i in _course.size() - 1:
		var d: float = _course[i].distance_to(_course[i + 1])
		if want <= d or i == _course.size() - 2:
			return _course[i].lerp(_course[i + 1], clampf(want / maxf(d, 0.001), 0.0, 1.0))
		want -= d
	return _course[_course.size() - 1]


func aboard(p: Vector3) -> bool:
	var l: Vector3 = boat.to_local(p)
	return absf(l.x) < 1.15 and absf(l.z) < 2.1 and l.y > -0.5 and l.y < 1.6


func _tick_ferry(ember: EmberPlayer, delta: float) -> void:
	if boat == null or GameState.message_text != "":
		return
	var bones_: Remains = laid_out["ferryman"]
	# whoever gets up off that shelf goes and stands at the back of the boat: it is what he does
	if ferryman == null and is_instance_valid(bones_.raised_now) and bones_.raised_now != null and bones_.raised_now.is_in_group("raised") and bones_.raised_now._t > 0.6:
		ferryman = bones_.raised_now
		ferryman.set_physics_process(false)
		ferryman.remove_from_group("raised")
		if once("ferry"):
			tell("He gets up, puts on his hat, and goes down to the boat without looking round.")
	var up: bool = ferryman != null and is_instance_valid(ferryman)
	if not up:
		ferryman = null
	var speed := 0.0
	if up:
		var stern: Vector3 = boat.to_global(Vector3(0, 0.12, 1.45))
		if ferryman.global_position.distance_to(stern) > 0.35 and not ferryman.has_meta("aboard"):
			ferryman.global_position = ferryman.global_position.move_toward(stern, delta * 4.2)
			var d: Vector3 = stern - ferryman.global_position
			ferryman.rotation.y = atan2(d.x, d.z)
			ferryman._body.position.y = absf(sin(ferryman.life * 9.0)) * 0.08
		else:
			ferryman.set_meta("aboard", true)
			ferryman.global_position = stern
			ferryman.rotation.y = boat.rotation.y + PI
			ferryman._body.rotation.z = 0.10 * sin(ferryman.life * 2.4)
			if aboard(ember.global_position) and ember.is_on_floor() or _boat_u > 0.02 and _boat_u < 0.999:
				speed = 1.75
		ferryman.life -= delta
		ferryman._mesh.set_instance_shader_parameter("hold", clampf(0.35 + ferryman.life / Raised.LIFE * 1.2, 0.0, 1.0))
		if ferryman.life <= 0.0 or _boat_u >= 0.999 and _landed_t > 4.0 and not aboard(ember.global_position):
			ferryman.let_go()
			ferryman = null
	if speed > 0.0:
		_boat_u = minf(1.0, _boat_u + speed * delta / _boat_len)
		if _boat_u >= 1.0:
			crossings += 1
			_landed_t = 0.0
			Sfx.play("step_wood", -4.0, 0.7)
	elif not up and _boat_u > 0.0 and not (_boat_u >= 1.0 and aboard(ember.global_position)):
		# nobody to pole it: it drifts home
		_boat_u = maxf(0.0, _boat_u - (1.5 if _boat_u < 1.0 or _landed_t > 6.0 else 0.0) * delta / _boat_len)
	if _boat_u >= 1.0:
		_landed_t += delta
	var at: Vector3 = _boat_at(_boat_u)
	var next: Vector3 = _boat_at(minf(1.0, _boat_u + 0.03)) - _boat_at(maxf(0.0, _boat_u - 0.03))
	var bob: float = 0.02 * sin(Time.get_ticks_msec() * 0.0014)
	boat.global_position = Vector3(at.x, LOW - 0.02 + bob, at.z)
	boat.rotation.y = lerp_angle(boat.rotation.y, clampf(atan2(-next.x, -next.z), -0.7, 0.7), 1.0 - exp(-2.0 * delta))
	# the water-gate knows him
	var near_gate: bool = absf(at.z - GATE_Z) < 5.2
	var want: float = LOW + 0.6 + (5.2 if done("watergate") or near_gate and _boat_u > 0.0 else 0.0)
	if _gate.position.y != want:
		if absf(_gate.position.y - want) > 5.1:
			Sfx.play("stone", -6.0, 0.8)
		_gate.position.y = move_toward(_gate.position.y, want, delta * 3.4)


# ====================================================================== the far bank

func _far_bank() -> void:
	var r: Room = enter("farbank")
	r.back = Vector3(-28, LOW + 0.3, -99.6)
	lamp_d = lamp(Vector3(-28, LOW, -107), "great", Color(0.60, 0.95, 1.0), 4.0, 13.0)
	lamp_d.out.connect(_great_out.bind("lamp_d", "the far bank"))
	_great_look(lamp_d)
	draught(Vector3(-32.6, LOW, -104.4))
	# the root, and the crack it came in by
	var w: Transform3D = wall_spot(r, PI, 0.0, 0.0)
	var crack := PackedVector2Array([Vector2(-0.25, 0.4), Vector2(0.1, 0.9), Vector2(0.75, 1.5), Vector2(0.95, 2.4), Vector2(0.55, 3.0), Vector2(0.62, 3.6), Vector2(0.10, 4.5), Vector2(-0.05, 3.7), Vector2(-0.62, 3.2), Vector2(-0.90, 2.3), Vector2(-0.55, 1.7), Vector2(-0.60, 1.0)])
	_part(_root, _plate_mesh(crack, 0.06), soot_mat(), w * Vector3(0, 0, 0.30)).basis = w.basis
	var lip := PackedVector3Array()
	for q in crack:
		lip.append(w * Vector3(q.x, q.y, 0.34))
	lip.append(lip[0])
	_part(_root, MeshKit.tube(lip, _same(0.14, lip.size()), 6), stone("root"), Vector3.ZERO)
	root(MeshKit.bezier(w * Vector3(0, 2.6, -0.4), w * Vector3(0.4, 2.0, 1.6), w * Vector3(-1.6, 0.8, 2.4), w * Vector3(-3.4, -0.1, 3.0), 12), 0.62, 0.20, "root", true)
	root(MeshKit.bezier(w * Vector3(0.2, 3.0, -0.2), w * Vector3(1.4, 3.4, 0.9), w * Vector3(2.8, 2.0, 0.7), w * Vector3(3.8, 0.0, 1.5), 12), 0.34, 0.07, "root")
	root(MeshKit.bezier(w * Vector3(-0.2, 2.2, 0.0), w * Vector3(0.6, 1.2, 1.2), w * Vector3(1.4, 0.4, 1.4), w * Vector3(1.8, -0.1, 3.4), 10), 0.26, 0.05, "root")
	var wind := FoeKit.motes(Color(0.80, 0.92, 1.0, 0.6), 34, 3.4, 0.05, 2.0)
	wind.position = w * Vector3(0, 2.0, 0.6)
	wind.direction = Vector3(1, -0.1, 0)
	wind.spread = 14.0
	wind.gravity = Vector3.ZERO
	wind.ready.connect(func() -> void: wind.emitting = true)
	_root.add_child(wind)
	far_it = Interactable.new("Look at the crack in the wall", 2.6, func() -> void: tell(T_FAR))
	far_it.position = w * Vector3(1.4, 1.0, 2.4)
	_root.add_child(far_it)
	for e: Array in [[0.55, 1.1, "ferryman"], [5.3, 0.6, "widow"]]:
		var at: Vector2 = r.edge(e[0], -1.8)
		tomb(Vector3(at.x, LOW, at.y), e[1], "canal", e[2])
	_light(Vector3(-27, LOW + 4.4, -106), Color(0.60, 0.92, 1.0), 1.8, 11.0)
	roots_in(r, 6, 2.0, 51)
	dress_room("farbank", 5, [Vector3(-36, 0, -106)])
	_say("farbank", "The far bank. It is colder here, and the cold is going somewhere: it moves past you, from the west.")
	_pack("farbank", "farbank", [["h", Vector3(-24, LOW + 0.1, -110)], ["g", Vector3(-31, LOW + 0.1, -110)]])


func _restore_deeps() -> void:
	if done("quench"):
		_set_door(quench_door, true)
	if done("watergate"):
		_gate.position.y = LOW + 5.8
	if done("lamp_d"):
		lamp_d.set_lit(false, true)
		lamp_d.locked = true
