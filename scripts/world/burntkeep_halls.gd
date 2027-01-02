class_name BurntKeepHalls
extends BurntKeepTowers
## The Burnt Keep, the rooms between: what lies between a key and its lock.
##
##   CELLARS (y -11)   THE BARREL RUN    east of the Undercroft: barrels come down it, and always have
##                    THE ROOT CELLAR   north of that, and round to the Gaol
##                    THE DIG           what the prisoners were doing behind the strong cell: a tunnel, on planks
##                    THE CINDER PIT    where the dig came out, and the Drill Cellar's back door
##   y 0 to 18        THE WEIGHT SHAFT  west of the Guardroom, under the clock: up it on the clock's own weights

const RUN := Vector3(60.0, LOW, -30.0)
const RUN_X := Vector2(52.3, 71.0)                    # how far a barrel rolls: from the east end to the west
const LANE_Z := -32.2                                  # the one way over, and it is as wide as a barrel is long
const LANE_W := 1.6                                   # (half of it)
const VATS := Vector2(52.0, 64.0)                     # from here to here there is nothing on either side of it
const ROLL := 5.4                                     # metres a second
const ROLL_EVERY := 3.0
const DIG := Vector3(37.0, LOW, -86.0)
const PITCH := LOW - 4.6                              # the bottom of the dig
const SHAFT_C := Vector3(-59.0, 0, -30.0)
const SHAFT_HOLE := 4.7
const BEAM_Y := 24.5                                  # what the weights hang from
## The four weights: [x, z, lowest, highest, where in its swing it starts]. Heights are of the top of it.
const WEIGHTS: Array = [[-1.9, 0.6, 0.35, 5.3, 0.0], [1.9, -0.4, 4.4, 9.05, 2.6], [-1.8, -1.0, 9.35, 14.2, 1.0], [1.8, 0.8, 13.3, 18.05, 3.6]]

const T_RUN := "BARREL RUN\n\nNo lights near the vats."
const T_ROOTS := "TURNIPS\n\nFor the kitchen."
const T_DIG := "Scratched on a prop:\n\nDAY 212. Still digging."
const T_CINDERS := "CINDER PIT\n\nTip ash here. Rake it level."
const T_SHAFT := "CLOCK WEIGHTS\n\nUp to the clock room."

var _rolls: Array = []           # {node, x, hit}
var _roll_t := 0.0
var weights: Array[AnimatableBody3D] = []
var _weight_t := 0.0
var _chains: Array[MultiMesh] = []
var clock_bolt: Interactable
var clock_front: StaticBody3D
var gaol_back: StaticBody3D


func _plan_halls() -> void:
	_chamber("run", "The Barrel Run", "cellar", RUN, 12.6, 8.0, 7.6, {"p": 4.6, "piers": 8, "low": 3.4})
	_chamber("roots", "The Root Cellar", "cellar", Vector3(63.0, LOW, -57.0), 11.5, 11.0, 7.4, {"p": 2.5, "piers": 9})
	_chamber("dig", "The Dig", "cold", DIG, 7.4, 7.6, 7.0, {"p": 2.8, "piers": 0, "low": 6.0})
	_chamber("cinder", "The Cinder Pit", "cellar", Vector3(7.0, LOW, -89.5), 13.0, 11.0, 8.4, {"sides": 9, "piers": 11})
	for k in 3:
		_chamber("shaft%d" % k, "The Weight Shaft", "tower", SHAFT_C + Vector3(0, 9.0 * k, 0), 11.0, 11.0, 9.0 if k < 2 else 8.8, {"tube": k < 2, "sides": 10, "sd": 4.0, "piers": 0, "hull": k == 2, "low": 1.6 if k == 0 else 0.3})
	_way("under", "e", "run", -32.2)
	_way("run", "n", "roots", 66.0)
	_way("roots", "w", "gaol", -52.6)
	_way("gaol", "n", "dig", 37.0)
	_way("dig", "w", "cinder", -87.4)
	_way("cinder", "s", "drill", 0.0)
	_way("guard", "w", "shaft0", -26.6)
	_way("shaft2", "e", "clock", -30.0)
	join("shaft0", "shaft1")
	join("shaft1", "shaft2")
	for e: Array in [[-42.0, LANE_Z - LANE_W], [LANE_Z + LANE_W, -18.0]]:
		_cut("run", rect_poly(VATS.x, VATS.y, e[0], e[1]), false)
	_cut("dig", rect_poly(DIG.x - 5.2, DIG.x + 5.2, DIG.z - 3.4, DIG.z + 3.6), false)
	for k in [1, 2]:
		_cut("shaft%d" % k, disc_poly(Vector2(SHAFT_C.x, SHAFT_C.z), SHAFT_HOLE, 36), false)


## The lock between the belfry and the leads knows whose key it wants, and says so.
func _bell_lock() -> void:
	lock_bell = way_lock("belfry", "leads", "l_bell", 0.5)
	_only_key(lock_bell, "k4", "The key does not fit. The tag on this lock says MINSTRELS.")


## A lock that takes no key until the one meant for it has been found. The weight shaft can be climbed from the first
## hour, with the guardroom's key in hand: spent up there, it would leave the cellar door shut on every other key.
func _only_key(door: StaticBody3D, key: String, says: String) -> void:
	for c in door.get_children():
		if c is Interactable:
			var it := c as Interactable
			var turn: Callable = it.action
			it.action = func() -> void:
				if it.enabled and GameState.keys > 0 and not done(key):
					var ch: DoorLock = chains_on(door)
					if ch != null:
						ch.rattle()
					tell(says)
				else:
					turn.call()


func _build_halls() -> void:
	_bell_lock()
	_barrel_run()
	_root_cellar()
	_dig()
	_cinder_pit()
	_weight_shaft()


# ====================================================================== the barrel run

func _barrel_run() -> void:
	var r: Room = enter("run")
	r.back = Vector3(49.0, LOW + 0.3, -32.2)
	# one gangway, as wide as a hogshead is long, and what was in the vats still burning on both sides of it
	var mid: float = (VATS.x + VATS.y) * 0.5
	var pool := _part(_root, MeshKit.round_box(Vector3(VATS.y - VATS.x + 0.4, 0.2, 22.4), 0.02), _spirit_mat("brandy"), Vector3(mid, LOW - 1.7, RUN.z))
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: float in [VATS.x - 0.22, VATS.y + 0.22]:
		var face := StaticBody3D.new()
		face.position = Vector3(x, LOW - 1.32, RUN.z)
		_root.add_child(face)
		_part(face, MeshKit.round_box(Vector3(0.5, 2.5, 22.2), 0.05, 0.05, int(x)), stone("cellar"), Vector3.ZERO)
		WorldProps.collider(face, Vector3(0.5, 2.5, 22.2), Vector3.ZERO)
	for k in 5:          # the gangway stands on trestles, and is planked along both edges
		var x: float = VATS.x + 1.2 + k * 2.4
		for sz: float in [-1.0, 1.0]:
			_part(_root, MeshKit.tube(PackedVector3Array([Vector3(x, LOW - 0.5, LANE_Z + sz * 0.9), Vector3(x + 0.1 * sz, LOW - 2.4, LANE_Z + sz * 1.35)]), [0.17, 0.20], 7), char_wood(), Vector3.ZERO)
	for sz: float in [-1.0, 1.0]:
		_part(_root, MeshKit.round_box(Vector3(RUN_X.y - VATS.x + 0.2, 0.62, 0.20), 0.04, 0.03, 7), oak(), Vector3((RUN_X.y + VATS.x) * 0.5, LOW - 0.27, LANE_Z + sz * (LANE_W + 0.02)))
	for z: float in [-36.2, -26.6]:
		_light(Vector3(mid, LOW - 0.5, z), Color(0.42, 0.55, 1.0), 2.0, 8.0)
	for k in 22:         # and it burns: two sheets of flame through one another, wherever one stands
		var at := Vector3(VATS.x + 0.9 + fmod(k * 4.7, VATS.y - VATS.x - 1.8), LOW - 1.62, (-35.6 - fmod(k * 0.9, 1.9) if k % 3 == 0 else -29.2 + fmod(k * 1.9, 6.4)))
		var tall: float = 1.5 + 0.9 * fmod(k * 0.37, 1.0)
		for turn: float in [0.4 * k, 0.4 * k + PI * 0.5]:
			var sheet := PlaneMesh.new()
			sheet.orientation = PlaneMesh.FACE_Z
			sheet.size = Vector2(tall, 1.7)
			var stand := Node3D.new()
			stand.position = at + Vector3(0, tall * 0.5, 0)
			stand.rotation.y = turn
			_root.add_child(stand)
			var fire: MeshInstance3D = _part(stand, sheet, _spirit_mat("lick"), Vector3.ZERO)
			fire.rotation.z = PI * 0.5              # (the fire runs along the sheet: stand it on end)
			fire.set_instance_shader_parameter("seed_", float(k) + turn)
			fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# the hatch they come out of, and the beam they break on
	var hold := Node3D.new()
	hold.position = Vector3(RUN_X.y + 0.2, LOW, LANE_Z)
	_root.add_child(hold)
	_part(hold, MeshKit.round_box(Vector3(0.6, 2.1, 4.2), 0.07, 0.04), stone("cellar"), Vector3(0.35, 1.05, 0))
	_part(hold, MeshKit.round_box(Vector3(0.10, 1.35, 3.3), 0.04), soot_mat(), Vector3(0.03, 0.70, 0))
	for sz: float in [-1.0, 1.0]:
		_part(hold, MeshKit.round_box(Vector3(0.24, 1.55, 0.22), 0.04, 0.03), oak(), Vector3(0.0, 0.77, sz * 1.76))
	_part(hold, MeshKit.round_box(Vector3(0.26, 0.24, 3.9), 0.04, 0.03), oak(), Vector3(0.0, 1.62, 0))
	var b := StaticBody3D.new()
	b.position = hold.position + Vector3(0.35, 0, 0)
	_root.add_child(b)
	WorldProps.collider(b, Vector3(0.7, 2.1, 4.2), Vector3(0, 1.05, 0))
	var beam := StaticBody3D.new()
	beam.position = Vector3(VATS.x - 0.1, LOW, LANE_Z)
	_root.add_child(beam)
	_part(beam, MeshKit.round_box(Vector3(0.34, 0.30, 3.5), 0.05, 0.03), iron(), Vector3(0, 0.12, 0))
	WorldProps.collider(beam, Vector3(0.34, 0.27, 3.5), Vector3(0, 0.135, 0))
	for p: Vector3 in [Vector3(49.0, LOW, -27.0), Vector3(49.8, LOW, -26.4)]:
		_make_pot(p, _root, true)
	lock_kitchen = way_lock("under", "run", "l_kitchen", 0.8)
	enter("run")
	carving(Vector3(49.4, LOW, -36.0), PI * 0.5 - 0.5, T_RUN, "Read the board")
	_light(Vector3(53.5, LOW + 4.4, -30), Color(1.0, 0.60, 0.32), 2.4, 12.0)
	_light(Vector3(66.5, LOW + 4.4, -30), Color(1.0, 0.64, 0.36), 2.4, 12.0)
	# (nothing against the walls beside the brandy: there is no floor there for it to lie on)
	var clear: Array = [Vector3(72, 0, -30), Vector3(72, 0, -34), Vector3(72, 0, -26), Vector3(48, 0, -32), Vector3(48, 0, -36)]
	for x: float in [51.0, 53.5, 56.0, 58.5, 61.0, 63.5, 65.5]:
		for side: String in ["n", "s"]:
			clear.append(Vector3(x, 0, r.wall_at(side, x)))
	dress_room("run", 6, clear)
	pots([Vector3(69.6, LOW, -36.2), Vector3(68.8, LOW, -36.5)])
	_say("run", "Barrels are rolling down the gangway toward you, one after another. The brandy on both sides of it is on fire.\n---\nFlick: \"There's no room to get out of the way!\"")


## The brandy itself, and the flames that stand on it.
func _spirit_mat(what: String) -> ShaderMaterial:
	return _mat("spirit_" + what, func() -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/burntkeep_%s.gdshader" % what)
		return m)


func _tick_run(ember: EmberPlayer, delta: float) -> void:
	if not here in ["run", "under", "roots"]:
		for b: Dictionary in _rolls:
			(b["node"] as Node).queue_free()
		_rolls.clear()
		return
	if GameState.message_text != "":
		return
	var was: int = int(_roll_t / ROLL_EVERY)
	_roll_t += delta
	if int(_roll_t / ROLL_EVERY) != was:
		var n := Node3D.new()
		R("run").node.add_child(n)
		_part(n, MeshKit.column([[-1.5, 0.01, 0.01], [-1.5, 0.36, 0.36], [-0.8, 0.45, 0.45], [0.0, 0.48, 0.48], [0.8, 0.45, 0.45], [1.5, 0.36, 0.36], [1.5, 0.01, 0.01]], 16), oak(), Vector3.ZERO)
		for y: float in [-1.2, -0.5, 0.5, 1.2]:
			_part(n, MeshKit.ring(0.41 if absf(y) > 1.0 else 0.47, 0.41 if absf(y) > 1.0 else 0.47, Vector2(0.03, 0.05), 20, 5), iron(), Vector3(0, y, 0))
		n.rotation.x = PI * 0.5
		_rolls.append({"node": n, "x": RUN_X.y - 0.4, "hit": false})
		if here == "run":
			Sfx.play("stone", -14.0, 1.3)
	for b: Dictionary in _rolls.duplicate():
		b["x"] = float(b["x"]) - ROLL * delta
		var x: float = b["x"]
		var n: Node3D = b["node"]
		n.position = Vector3(x, LOW + 0.49, LANE_Z)
		n.rotation = Vector3(PI * 0.5, 0, 0)
		n.rotate_z(x / 0.49)
		var p: Vector3 = ember.global_position
		if not b["hit"] and ember._ash <= 0.0 and absf(p.x - x) < 0.62 and absf(p.z - LANE_Z) < LANE_W + 0.2 and p.y < LOW + 0.78 and p.y > LOW - 0.5:
			b["hit"] = true
			ember.hurt(1, p + Vector3(1.0, 0, 0))
		if x < RUN_X.x:
			Sfx.play("shatter", -12.0, 0.7)
			var puff: CPUParticles3D = FoeKit.motes(Color(0.5, 0.36, 0.2), 16, 3.0, 0.14, 0.6)
			puff.position = n.position
			puff.one_shot = true
			R("run").node.add_child(puff)
			puff.restart()
			get_tree().create_timer(1.5, false).timeout.connect(puff.queue_free)
			n.queue_free()
			_rolls.erase(b)
	# into the brandy: out again, at the start of it, a heart poorer
	var q: Vector3 = ember.global_position
	if here == "run" and q.y < LOW - 1.25 and q.x > VATS.x - 0.6 and q.x < VATS.y + 0.6:
		Sfx.play("flame", -4.0, 0.7)
		put_back(ember, R("run").back, true)


# ====================================================================== the root cellar

func _root_cellar() -> void:
	var r: Room = enter("roots")
	r.back = Vector3(66.0, LOW + 0.3, -48.2)
	carving(Vector3(69.0, LOW, -50.0), -0.5, T_ROOTS, "Read the label")
	# bins of roots, two high, with a way up over them to what somebody hid
	crate(Vector3(70.6, LOW, -60.4), Vector3(2.6, 1.35, 2.2), 0.08)
	crate(Vector3(69.2, LOW, -63.4), Vector3(2.6, 2.7, 2.4), -0.06)
	crate(Vector3(58.6, LOW, -64.6), Vector3(2.4, 1.2, 1.8), 0.3)
	crate(Vector3(54.5, LOW, -58.6), Vector3(1.8, 1.0, 2.0), 0.0)
	var root_ := paint("turnip", Color(0.72, 0.60, 0.62), {"color2": Color(0.44, 0.20, 0.34), "gradient": 1.0, "outline": 0.01})
	for e: Array in [[70.6, 1.35, -60.4], [58.6, 1.2, -64.6], [54.5, 1.0, -58.6]]:
		for k in 8:
			_part(_root, MeshKit.column([[-0.26, 0.02, 0.02], [-0.06, 0.16, 0.16], [0.10, 0.17, 0.17], [0.20, 0.05, 0.05]], 9), root_, Vector3(float(e[0]) - 0.6 + 0.4 * (k % 4), LOW + float(e[1]) + 0.12, float(e[2]) - 0.3 + 0.6 * (k / 4))).rotation = Vector3(1.2 + k, 0, k * 0.8)
	spill([Vector3(68.8, LOW + 2.8, -63.0), Vector3(69.5, LOW + 2.8, -63.7), Vector3(69.7, LOW + 2.8, -63.0)], 5)
	for e: Array in [[53.9, -52.0, 0.9], [73.1, -54.6, 1.0]]:
		barrel(Vector3(e[0], LOW, e[1]), e[2])
	_light(Vector3(63, LOW + 4.0, -56), Color(1.0, 0.70, 0.44), 2.8, 15.0)
	_root_beds(r)
	_light(Vector3(67, LOW + 3.8, -61), Color(0.70, 0.80, 1.0), 1.4, 6.0)
	drips(r, 13, 2.2, 77)
	dress_room("roots", 8, [Vector3(73.6, 0, -60), Vector3(69, 0, -66.2), Vector3(59, 0, -66.8), Vector3(52, 0, -58)])
	_say("roots", "Flick: \"It's full of old turnips. Something has been eating them, so be careful.\"")
	_pack("roots", "roots", [["c", Vector3(60, LOW + 0.3, -57)], ["h", Vector3(65, LOW + 0.1, -56)], ["g", Vector3(62, LOW + 0.1, -61)]])


## The beds the roots were laid in, long boxes of sand down both sides, one of them split open.
func _root_beds(r: Room) -> void:
	var sand := paint("sand", Color(0.50, 0.42, 0.32), {"color2": Color(0.62, 0.53, 0.40), "gradient": 0.6, "outline": 0.0, "grain": 0.8, "grain_scale": 3.0})
	for e: Array in [[56.4, -53.6, 0.5], [69.4, -54.4, -0.45]]:
		var b: StaticBody3D = crate(Vector3(e[0], LOW, e[1]), Vector3(1.6, 0.62, 3.2), e[2], char_wood())
		_part(b, MeshKit.blob(4, 0.06, 1.2, 0.6), sand, Vector3(0, 0.56, 0), Vector3(0.70, 0.22, 1.5))
		for k in 4:
			_part(b, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.05, 0.22, 0.03), Vector3(0.16, 0.36, 0.05 * k)]), [0.05, 0.03, 0.01], 5), paint("sprout", Color(0.62, 0.70, 0.52), {"outline": 0.008}), Vector3(-0.2 + 0.13 * k, 0.70, -1.0 + 0.65 * k)).rotation.y = k * 1.7
	skirts(r, 8, 346, [Vector3(73.6, 0, -60), Vector3(69, 0, -66.2)])


# ====================================================================== the dig

func _dig() -> void:
	var r: Room = enter("dig")
	r.back = Vector3(37.0, LOW + 0.3, -80.2)
	# the way in is the hole the strong cell's prisoners made; what they dug through fell into something older
	var bed: Rect2 = Rect2(DIG.x - 5.2, DIG.z - 3.4, 10.4, 7.0)
	slab([rect_poly(bed.position.x - 0.4, bed.end.x + 0.4, bed.position.y - 0.4, bed.end.y + 0.4)], PITCH, 0.6, rings("cold", Vector2(DIG.x, DIG.z)))
	for e: Array in [[Vector3(DIG.x, 0, bed.position.y - 0.25), Vector3(bed.size.x + 1.0, 4.1, 0.5)], [Vector3(DIG.x, 0, bed.end.y + 0.25), Vector3(bed.size.x + 1.0, 4.1, 0.5)], [Vector3(bed.position.x - 0.25, 0, bed.get_center().y), Vector3(0.5, 4.1, bed.size.y)], [Vector3(bed.end.x + 0.25, 0, bed.get_center().y), Vector3(0.5, 4.1, bed.size.y)]]:
		var size: Vector3 = e[1]
		var at: Vector3 = (e[0] as Vector3) + Vector3(0, PITCH + 2.05, 0)
		var b := StaticBody3D.new()
		b.position = at
		_root.add_child(b)
		_part(b, MeshKit.round_box(size, 0.08, 0.10, int(at.x)), stone("cold"), Vector3.ZERO)
		WorldProps.collider(b, size, Vector3.ZERO)
	# props with a plank across each, no two at a height
	for e: Array in [[38.6, -83.6, 0.0, 0.2], [35.2, -84.6, 0.5, -0.3], [37.8, -86.8, 0.9, 0.5], [34.4, -88.0, 0.35, -0.1]]:
		var top: float = LOW + float(e[2])
		var b := StaticBody3D.new()
		b.position = Vector3(e[0], top, e[1])
		b.rotation.y = e[3]
		_root.add_child(b)
		for k in 4:
			_part(b, MeshKit.round_box(Vector3(1.9, 0.16, 0.42), 0.04, 0.03, k), char_wood() if k % 2 == 0 else oak(), Vector3(0, -0.08, -0.66 + k * 0.44))
		WorldProps.collider(b, Vector3(1.9, 0.18, 1.76), Vector3(0, -0.09, 0))
		for q: Vector2 in [Vector2(-0.7, -0.5), Vector2(0.7, 0.5), Vector2(0.7, -0.5), Vector2(-0.7, 0.5)]:
			_part(b, MeshKit.tube(PackedVector3Array([Vector3(q.x, -0.1, q.y), Vector3(q.x * 1.25, PITCH - top, q.y * 1.3)]), [0.10, 0.12], 6), oak(), Vector3.ZERO)
	# the way out of the bottom: rubble, all the way up the south side
	for k in 3:
		crate(Vector3(41.0 - k * 0.2, PITCH, -84.0 - 1.9 * k + 1.0), Vector3(2.0, 1.25 + 1.2 * k, 1.8), 0.1 * k, stone("cold"))
	# the roof has come down on the ledges either side of the hole: the planks are the way over, and the rubble in the
	# bottom leads back up to the side she came in by
	_cave_in(Vector3(30.75, LOW, -83.3), 0.25, 71)
	_cave_in(Vector3(43.3, LOW, -89.0), PI + 0.2, 72)
	timber(Vector3(32.6, LOW, -81.0), Vector3(32.9, LOW + 4.8, -81.4), 0.3, true)
	timber(Vector3(41.6, LOW, -81.2), Vector3(41.2, LOW + 4.8, -81.6), 0.3, true)
	timber(Vector3(32.6, LOW + 4.7, -81.2), Vector3(41.6, LOW + 4.8, -81.4), 0.3)
	for k in 5:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(33.0 + k * 0.5, LOW + 0.05, -79.7), Vector3(33.1 + k * 0.5, LOW + 1.4, -79.2)]), [0.03, 0.02], 5), oak(), Vector3.ZERO)
	carving(Vector3(39.8, LOW, -80.4), -0.6, T_DIG, "Read the prop")
	spill([Vector3(38.6, LOW + 0.3, -83.6), Vector3(37.8, LOW + 1.2, -86.8)], 5)
	_light(Vector3(37, LOW + 3.8, -85), Color(0.70, 0.82, 1.0), 2.2, 11.0)
	_light(Vector3(37, PITCH + 1.4, -86), Color(0.44, 0.58, 1.0), 1.5, 7.0)
	drips(r, 7, 1.5, 78)
	_say("dig", "Flick: \"The prisoners dug this whole tunnel. Those planks look like the only way across.\"")


## A fall of rock from wall to pit, too high and too steep to get over.
func _cave_in(at: Vector3, yaw: float, seed_: int) -> void:
	var b := StaticBody3D.new()
	b.position = at
	b.rotation.y = yaw
	_root.add_child(b)
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var list: Array = []
	# a slope of it, not a pile: big at the foot, leaning back against the wall as it goes up
	for e: Array in [[Vector3(0.5, 0.35, 0.5), 0.95], [Vector3(-0.6, 0.45, 0.45), 1.05], [Vector3(0.1, 0.5, -0.35), 1.15], [Vector3(0.75, 0.9, -0.3), 0.8], [Vector3(-0.5, 1.3, -0.1), 0.95], [Vector3(0.25, 1.7, -0.25), 0.85], [Vector3(-0.75, 2.2, -0.35), 0.8], [Vector3(-0.2, 2.7, -0.45), 0.8], [Vector3(-0.85, 3.3, -0.5), 0.75], [Vector3(-0.45, 3.9, -0.6), 0.7]]:
		var s: float = e[1]
		var turn := Basis.from_euler(Vector3(g.randf_range(-0.5, 0.5), g.randf() * TAU, g.randf_range(-0.5, 0.5)))
		list.append([MeshKit.blob(seed_ + list.size(), 0.30, 1.3), Transform3D(turn.scaled(Vector3(s, s * g.randf_range(0.62, 0.8), s * g.randf_range(0.8, 1.0))), e[0])])
	_part(b, bunch(list), stone("cold"), Vector3.ZERO)
	WorldProps.collider(b, Vector3(2.4, 4.6, 1.9), Vector3(0, 2.3, 0))
	heap(at + Vector3(0.2, 0, 0.0).rotated(Vector3.UP, yaw), 1.2, 9, seed_, "cold")
	timber(at + Vector3(0.5, 0.2, 0.7).rotated(Vector3.UP, yaw), at + Vector3(-0.6, 2.6, 1.0).rotated(Vector3.UP, yaw), 0.26)


# ====================================================================== the cinder pit

func _cinder_pit() -> void:
	var r: Room = enter("cinder")
	r.back = Vector3(17.6, LOW + 0.3, -87.4)
	var grey := paint("cinders", Color(0.24, 0.20, 0.20), {"color2": Color(0.40, 0.34, 0.33), "gradient": 0.6, "outline": 0.0, "grain": 0.7, "grain_scale": 2.4})
	for e: Array in [[-1.2, -94.4, 2.8, 0.6], [10.6, -95.6, 2.4, 0.5], [16.4, -91.6, 1.5, 0.3], [-3.0, -85.6, 1.7, 0.35], [4.6, -97.6, 1.6, 0.3]]:
		_part(_root, MeshKit.blob(int(float(e[0]) * 3.0) + 40, 0.16, 1.6, 0.6), grey, Vector3(e[0], LOW, e[1]), Vector3(e[2], e[3], float(e[2]) * 0.8))
	# three chutes in the roof, and what still comes down them
	for q: Vector2 in [Vector2(-1.2, -94.4), Vector2(10.6, -95.6), Vector2(6.4, -87.0)]:
		_part(_root, MeshKit.column([[5.6, 1.0, 1.0], [6.8, 0.75, 0.75], [8.6, 0.75, 0.75]], 10), iron(), Vector3(q.x, LOW, q.y))
		sparks(Vector3(q.x, LOW + 3.0, q.y), Vector3(0.5, 2.2, 0.5), 18)
	brazier(Vector3(16.8, LOW, -94.0))
	lock_drill = way_lock("cinder", "drill", "l_drill", 0.12)
	drill_in = way_door("cinder", "drill", false, 0.8)
	gaol_back = way_door("gaol", "drill", true, 0.5)
	enter("cinder")
	carving(Vector3(14.4, LOW, -82.0), -0.7, T_CINDERS, "Read the notice")
	_light(Vector3(8.5, LOW + 5.4, -89.5), Color(1.0, 0.56, 0.30), 2.8, 17.0)
	_light(Vector3(-1.0, LOW + 3.0, -91.0), Color(1.0, 0.50, 0.24), 1.8, 10.0)
	_cinder_things(r)
	dress_room("cinder", 9, [Vector3(19.6, 0, -87.4)])
	for p: Vector3 in [Vector3(-3.4, LOW, -82.4), Vector3(-4.1, LOW, -83.3)]:
		_make_pot(p, _root, true)
	_say("cinder", "Flick: \"Ember, I think something is moving under the ash.\"")
	# not all of the ash at the bottom is ash
	_pack("cinder", "cinder", [["c", Vector3(2, LOW + 0.3, -91.0)], ["sinker", Vector3(8.0, LOW + 0.05, -90.5)], ["u", Vector3(-3.0, LOW + 0.2, -90.0)]])


## The rakes and barrows of whoever kept it level, and drifts of ash that have gone hard along the walls.
func _cinder_things(r: Room) -> void:
	var grey := paint("cinders", Color(0.24, 0.20, 0.20))
	for a: float in [0.55, 1.05, 2.35, 3.05, 3.9, 5.15]:
		var t: Transform3D = wall_spot(r, a, 0.5, 0.0)
		_part(_root, MeshKit.blob(int(a * 10.0), 0.18, 1.4, 0.5), grey, t.origin, Vector3(2.2, 0.42, 1.3)).rotation.y = atan2(t.basis.z.x, t.basis.z.z)
	var b := StaticBody3D.new()
	b.position = Vector3(13.6, LOW, -96.4)
	b.rotation.y = 0.8
	_root.add_child(b)
	_part(b, MeshKit.round_box(Vector3(1.1, 0.5, 1.5), 0.08, 0.06), char_wood(), Vector3(0, 0.55, 0))
	_part(b, MeshKit.blob(2, 0.2, 1.3, 0.6), grey, Vector3(0, 0.74, 0), Vector3(0.50, 0.26, 0.68))
	_part(b, MeshKit.ring(0.30, 0.30, Vector2(0.05, 0.05), 18, 6), iron(), Vector3(0, 0.33, 0.95)).rotation.z = PI * 0.5
	for sx: float in [-1.0, 1.0]:
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.40, 0.5, 0.9), Vector3(sx * 0.46, 0.52, -0.6), Vector3(sx * 0.42, 0.70, -1.6)]), [0.05, 0.05, 0.04], 6), oak(), Vector3.ZERO)
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.40, 0.45, -0.6), Vector3(sx * 0.46, 0.0, -0.7)]), [0.05, 0.05], 6), oak(), Vector3.ZERO)
	WorldProps.collider(b, Vector3(1.2, 0.9, 1.8), Vector3(0, 0.45, 0))
	skirts(r, 8, 347)


# ====================================================================== the weight shaft

func _weight_shaft() -> void:
	var foot: Room = enter("shaft0")
	foot.back = Vector3(-50.0, 0.3, -27.0)
	carving(Vector3(-50.8, 0, -32.6), -1.0, T_SHAFT, "Read the board")
	heap(Vector3(-67.2, 0, -33.6), 1.0, 9, 210, "tower", true)
	for p: Vector3 in [Vector3(-62.6, 0, -21.6), Vector3(-61.8, 0, -21.0)]:
		_make_pot(p, _root, true)
	_light(SHAFT_C + Vector3(0, 5.0, 0), Color(1.0, 0.74, 0.52), 2.8, 17.0)
	skirts(foot, 8, 341)
	dress_room("shaft0", 7, [Vector3(-67.2, 0, -33.6), Vector3(-62, 0, -20)])
	enter("shaft0")
	inlay(SHAFT_C, 5.4, 0.24, "tower")
	heap(Vector3(-65.6, 0, -23.4), 1.1, 9, 342, "tower", true)
	_say("shaft0", "Four big iron weights go slowly up and down on their chains.\n---\nFlick: \"They go all the way to the top!\"")
	_pack("shaft0", "shaft0", [["c", Vector3(-62, 0.3, -27)], ["g", Vector3(-61, 0.1, -37.6)]])
	for k in [1, 2]:
		var r: Room = enter("shaft%d" % k)
		r.back = SHAFT_C + Vector3(5.8, 9.0 * k + 0.3, -0.6)
		_part(_root, MeshKit.ring(SHAFT_HOLE + 0.1, SHAFT_HOLE + 0.1, Vector2(0.12, 0.10), 44, 6), brass(), SHAFT_C + Vector3(0, 9.0 * k + 0.03, 0))
		_light(SHAFT_C + Vector3(0, 9.0 * k + 4.6, 0), Color(1.0, 0.76, 0.54), 2.6, 16.0)
		skirts(r, 7, 343 + k)
		heap(SHAFT_C + Vector3(-6.4, 9.0 * k, 6.0), 1.0, 9, 345 + k, "tower", true)
	enter("shaft1")
	# wheels on the wall, all of them still turning over
	for e: Array in [[2.4, 2.4, 1.3, 14], [3.6, 3.0, 0.9, 10], [4.9, 2.2, 1.1, 12]]:
		var w := Node3D.new()
		w.transform = wall_spot(R("shaft1"), e[0], 0.4, e[1])
		_root.add_child(w)
		var rad: float = e[2]
		_part(w, MeshKit.ring(rad, rad, Vector2(0.08, 0.10), 30, 6), brass(), Vector3.ZERO).rotation.x = PI * 0.5
		for k in int(e[3]):
			var a: float = TAU * k / float(e[3])
			_part(w, MeshKit.round_box(Vector3(0.18, 0.16, 0.16), 0.03), brass(), Vector3(cos(a), sin(a), 0) * (rad + 0.11)).rotation.z = a
		for k in 3:
			_part(w, MeshKit.round_box(Vector3(rad * 1.9, 0.12, 0.08), 0.02), iron(), Vector3.ZERO).rotation.z = k * PI / 3.0
	enter("shaft0")
	for e: Array in WEIGHTS:
		var b: AnimatableBody3D = mover(SHAFT_C + Vector3(e[0], e[2], e[1]), 1.55, 0.5)
		b.get_parent().remove_child(b)
		add_child(b)                      # (they go from floor to floor: they belong to no room)
		b.set_meta("no_grab", true)       # (she would hang on where the rim was, and it would go on without her)
		_part(b, MeshKit.column([[-2.0, 0.5, 0.5], [-1.9, 1.15, 1.15], [-0.45, 1.3, 1.3], [-0.3, 1.55, 1.55], [0.0, 1.55, 1.55], [0.005, 0.01, 0.01]], 24), iron(), Vector3.ZERO)
		_part(b, MeshKit.ring(1.5, 1.5, Vector2(0.06, 0.05), 32, 6), brass(), Vector3(0, 0.02, 0))
		# its chain, all the way up to the beam; what has been wound in is not shown (see _tick_weights)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = MeshKit.ring(0.09, 0.13, Vector2(0.028, 0.028), 9, 5)
		mm.instance_count = int((BEAM_Y - float(e[2])) / 0.21) + 1
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, (i % 2) * PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(1.25, 0.1 + 0.21 * i, 0)))
		var chain := MultiMeshInstance3D.new()
		chain.multimesh = mm
		chain.material_override = iron()
		b.add_child(chain)
		_chains.append(mm)
		weights.append(b)
	enter("shaft2")
	for x: float in [-0.6, 3.1]:          # two beams under the roof, and a wheel on them for every chain
		_part(_root, MeshKit.tube(PackedVector3Array([SHAFT_C + Vector3(x, BEAM_Y + 0.35, -8.4), SHAFT_C + Vector3(x, BEAM_Y + 0.42, 0), SHAFT_C + Vector3(x, BEAM_Y + 0.35, 8.4)]), _same(0.21, 3), 7), oak(), Vector3.ZERO)
	for e: Array in WEIGHTS:
		_part(_root, MeshKit.ring(0.26, 0.26, Vector2(0.07, 0.08), 20, 6), brass(), SHAFT_C + Vector3(float(e[0]) + 1.25, BEAM_Y - 0.05, e[1])).rotation.x = PI * 0.5
	# the lock is at the top, on the clock's own back door; and the clock's front door is bolted on the inside
	lock_clock = way_lock("shaft2", "clock", "l_clock", 0.5)
	_only_key(lock_clock, "k5", "The key does not fit. The tag on this lock says CLOCK ROOM.")
	enter("clock")
	clock_front = way_door("batt", "clock", true, 0.5)
	clock_bolt = Interactable.new("Draw the bolt", 2.4, func() -> void: _open_clock())
	clock_bolt.position = way_point("clock", "batt", 0.12) + Vector3(0, 1.0, 0)
	_root.add_child(clock_bolt)
	enter("batt")
	var it := Interactable.new("Try the door", 2.0, func() -> void:
		if not done("clock_front"):
			tell("It won't open."))
	it.position = way_point("batt", "clock", 0.1) + Vector3(0, 1.0, 0)
	_root.add_child(it)
	clock_front.set_meta("try", it)


func _open_clock() -> void:
	if done("clock_front"):
		return
	mark("clock_front")
	clock_bolt.enabled = false
	(clock_front.get_meta("try") as Interactable).enabled = false
	_move_door(clock_front, true)


func _tick_weights(delta: float) -> void:
	for w in weights:              # (they belong to no room, so nothing else would put them out of sight)
		w.visible = here in ["shaft0", "shaft1", "shaft2", "guard", "clock"]
	if GameState.message_text != "" or not here in ["shaft0", "shaft1", "shaft2", "guard", "clock"]:
		return
	_weight_t += delta
	for i in weights.size():
		var e: Array = WEIGHTS[i]
		var k: float = 0.5 - 0.5 * cos(_weight_t * 0.62 + float(e[4]))
		weights[i].position.y = lerpf(e[2], e[3], k)
		_chains[i].visible_instance_count = clampi(int((BEAM_Y - weights[i].position.y) / 0.21), 0, _chains[i].instance_count)


func _open_gaol_back() -> void:
	Reveal.show(self, gaol_back.global_position, func() -> void: _move_door(gaol_back, true))


func _restore_halls() -> void:
	if done("quarter"):
		_set_door(gaol_back, true)
	if done("clock_front"):
		clock_bolt.enabled = false
		(clock_front.get_meta("try") as Interactable).enabled = false
		_set_door(clock_front, true)
