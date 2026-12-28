class_name HeartwoodBoughs
extends HeartwoodGalleries
## The Heartwood, fourth level: the Hollow Boughs (floor y = 9). Wind, gaps, and a long way down.
##
##   the High Ring (top of the lift) -> the Windgate -> the Hanging Nests -> the Far Perch (key 5)
##   -> the Whistling Hollow -> the Two Nests (third tap) -> the Counterweight Loft -> up to the Crown

const HIGH := 9.0
const PIPES: Array[float] = [-26.0, -23.0, -20.0]       # west, middle, east
const LOFT_A := Vector2(-3.6, -65.6)       # the pan with the long drop under it
const LOFT_B := Vector2(2.5, -62.3)        # the pan that goes up
const LOFT_RISE := 9.0
const DOOR_TIME := 6.0
const GUST := 5.6                  # a lull and a gust, together

const T_RING := "THE HIGH RING\n\nEAST: the open branches.\nWEST: the whistling hollow.\n\nThe valve brings out the shelves."
const T_WIND := "THE WINDGATE\n\nWalk between the gusts."
const T_NESTS := "This is the last of the hanging nests. Someone used to sit here and look north.\n\nYou can glide from here to the FAR PERCH, below. There is a chest on it, but there is no way to climb back up.\n\nWords are cut into the rim: LEAVE YOURSELF A WAY HOME BEFORE YOU GO."
const T_WHISTLE := "THE WHISTLING HOLLOW\n\nThree holes through to the next room: one blows OUT, one sucks IN, one does both."
const T_TWO := "THE TWO NESTS\n\nAn egg in the nest holds the gate below open.\nThe spring below opens the east door, for a short time."
const T_LOFT := "THE COUNTERWEIGHT\n\nThe heavy pan goes down. The light pan goes up."
const T_CUCKOO := "Someone has painted a grey bird on this panel. There is a small gold light inside it.\n\nTHE GREY BIRD NEVER HAD AN EGG.\nIT SWALLOWS EVERY ONE LEFT LYING.\nBUT WHAT IS WARM DOES NOT GO COLD,\nAND WHAT IT SWALLOWED STILL CAN HATCH."
const T_CROWN := "THE CROWN DOOR\n\nI made a hollow in this door in the shape of an egg. Only one egg fits, and only one person will ever carry it.\n\n(Someone wrote underneath later:)  Something has put its own egg in here."

# the high ring
var cock_it: Interactable
# the windgate
var gust := 0.0                    # -1..1: which way it is blowing just now, and how hard
var _gust_t := 0.0
var _streaks: Array[CPUParticles3D] = []
# the hanging nests
var swings_: Array = []             # {body, rest, load}
var chest_k5: Chest
# the whistling hollow
var lock_whistle: StaticBody3D
var _pipe_t := 0.0
var _pipe_fx: Array = []
var _pipe_ribbons: Array[Node3D] = []
var door_hollow: StaticBody3D
# the two nests
var two_plate: EggPlate
var door_pit: StaticBody3D
var door_two: StaticBody3D
var spring_it: Interactable
var _spring_arm: Node3D
var two_t := 0.0
var _tick_wait := 0.0
var _tap3_node: Node3D
var tap3_it: Interactable
# the loft
var pan_a: AnimatableBody3D
var pan_b: AnimatableBody3D
var loft_d := 0.0                  # how far the west pan has gone down, and the east pan up
var _loft_wait := 0.0
var _loft_ropes: Array[MeshInstance3D] = []
var door_loft: StaticBody3D
var _loft_wheel: Node3D
var _lost_t := 0.0


func _build_boughs() -> void:
	_make_sky()
	_high_ring()
	_windgate()
	_hanging_nests()
	_far_perch()
	_whistling()
	_two_nests()
	_loft()


func _make_sky() -> void:
	_sky = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 170.0
	sph.height = 340.0
	sph.radial_segments = 48
	sph.rings = 24
	_sky.mesh = sph
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/heartwood_sky.gdshader")
	var day: float = GameState.daylight()
	m.set_shader_parameter("top", Color(0.05, 0.07, 0.20).lerp(Color(0.20, 0.30, 0.56), day))
	m.set_shader_parameter("low", Color(0.32, 0.26, 0.46).lerp(Color(1.0, 0.64, 0.44), day))
	m.set_shader_parameter("leaves", Color(0.03, 0.05, 0.08).lerp(Color(0.13, 0.21, 0.16), day))
	m.set_shader_parameter("stars", 1.0 - day * 0.85)
	_sky.material_override = m
	_sky.position = Vector3(30, 14, -40)
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.visible = false
	add_child(_sky)
	# the outside of the tree itself: only ever seen from out on the boughs (from within it has no back)
	var trunk := MeshKit.column([[-70.0, 44, 42], [-40.0, 35, 34], [-10.0, 31, 31], [8.0, 29.5, 30], [16.4, 30, 31], [17.0, 27, 28], [16.8, 1, 1]], 60)
	var arr: Array = trunk.surface_get_arrays(0)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in uv.size():
		uv[i] = Vector2(uv[i].x * 180.0, vs[i].y) * 0.45
	arr[Mesh.ARRAY_TEX_UV] = uv
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = bark("bough")
	mi.position = Vector3(-45, 0, -24)
	_sky.add_child(mi)
	mi.position -= Vector3(0, 14, 0) - Vector3(0, 0, 10)


# ====================================================================== the high ring

func _high_ring() -> void:
	var r: Room = enter("upper")
	r.back = Vector3(9.0, HIGH + 0.3, -36.6)
	# a root pier out to the lift
	var o := (BOWL - Vector2(0, -30)).normalized()
	var s := Vector2(-o.y, o.x)
	var c := Vector2(0, -30)
	slab([PackedVector2Array([c + o * 6.95 + s * 0.8, c + o * 10.4 + s * 1.5, c + o * 10.4 - s * 1.5, c + o * 6.95 - s * 0.8])], HIGH, 0.5, rings("bough", Vector2(3, -20), 0.4))
	root(PackedVector3Array([Vector3(c.x + o.x * 7.1, HIGH - 0.45, c.y + o.y * 7.1), Vector3(c.x + o.x * 9.0, HIGH - 0.9, c.y + o.y * 9.0), Vector3(c.x + o.x * 11.5, HIGH - 2.4, c.y + o.y * 11.5), Vector3(c.x + o.x * 13.2, HIGH - 4.6, c.y + o.y * 13.2)]), 0.20, 0.55, "bough")
	carving(Vector3(9.8, HIGH, -38.2), -0.7, T_RING)
	var lv: Array = lever(Vector3(11.4, HIGH, -34.6), -PI * 0.5, "Turn the valve in the wall", func() -> void:
		if done("shelves"):
			tell("The shelves are already out.")
			return
		mark("shelves")
		throw_arm(_cock_arm, true)
		_set_shelves(true, false)
		tell("Big shelves of fungus push out of the wall, all the way down to the gallery.\n---\nFlick: \"Stairs! Now we can get back up here any time we want!\""), 2.0)
	cock_it = lv[0]
	_cock_arm = lv[1]
	dress_room("upper", 6)
	litter(r, 20, 101)
	pots([Vector3(-6.0, HIGH, -40.2), Vector3(-6.9, HIGH, -39.5), Vector3(5.6, HIGH, -19.4)])
	beam(Vector3(3, HIGH + 7.4, -27), Vector3(-3, HIGH - 8.0, -33), 0.8, 3.4, Color(0.86, 0.88, 1.0), 0.10)
	_light(Vector3(0, HIGH + 5.0, -30), Color(0.84, 0.86, 1.0), 2.4, 16.0)
	_say("upper", "Flick: \"You just hatched on top of a fountain! You looked so surprised!\"")
	_pack("upper", "upper", [["m", Vector3(-9, HIGH + 3.4, -24)], ["m", Vector3(-10, HIGH + 3.4, -34)], ["c", Vector3(-11, HIGH + 0.3, -28)]])


var _cock_arm: Node3D


# ====================================================================== the windgate

func _windgate() -> void:
	var r: Room = enter("windgate")
	r.back = Vector3(16.4, HIGH + 0.3, -30.0)
	carving(Vector3(17.0, HIGH, -32.8), 0.2 - PI * 0.5 + 1.2, T_WIND)
	for x: float in [20.6, 27.4, 33.0]:
		var fx: CPUParticles3D = FoeKit.motes(Color(0.92, 0.94, 1.0, 0.8), 46, 10.0, 0.10, 0.9)
		fx.position = Vector3(x, HIGH + 1.4, -36.4)
		fx.direction = Vector3(0, 0, 1)
		fx.spread = 7.0
		fx.gravity = Vector3.ZERO
		fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fx.emission_box_extents = Vector3(3.0, 1.1, 0.3)
		fx.initial_velocity_min = 11.0
		fx.initial_velocity_max = 15.0
		fx.damping_min = 0.0
		fx.damping_max = 0.0
		_root.add_child(fx)
		_streaks.append(fx)
	# a rag of old nest on a thread at each end of the narrow way: it stands out straight before a gust
	for x: float in [19.6, 29.0]:
		var rag := Node3D.new()
		rag.position = Vector3(x, HIGH + 4.4, -30)
		_root.add_child(rag)
		_part(rag, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.02, -0.7, 0), Vector3(0, -1.4, 0.03), Vector3(0, -2.0, 0)]), [Vector2(0.02, 0.02), Vector2(0.10, 0.015), Vector2(0.17, 0.015), Vector2(0.05, 0.01)], 7), paint("rag", Color(0.80, 0.30, 0.18), {"outline": 0.008, "double_sided": true}), Vector3.ZERO)
		_rags.append(rag)
	for x: float in [18.8, 24.6, 31.4]:
		_light(Vector3(x, HIGH + 3.6, -30), Color(1.0, 0.80, 0.70), 2.0, 9.0)
	hanging(r, 5, 1.6, 102)
	dress_room("windgate", 4)
	_say("windgate", "Flick: \"Look at that red ribbon! It flies up, and then it hangs down again.\"")


var _rags: Array[Node3D] = []


## It blows from the north for a while, breathes, and blows from the south.
func _tick_wind(ember: EmberPlayer, delta: float) -> void:
	_gust_t = fposmod(_gust_t + delta, GUST * 2.0)
	var u: float = fposmod(_gust_t, GUST)
	var sgn: float = 1.0 if _gust_t < GUST else -1.0
	gust = sgn * smoothstep(3.3, 3.9, u) * (1.0 - smoothstep(5.2, GUST, u))
	var warn: float = sgn * smoothstep(2.6, 3.3, u) * (1.0 - smoothstep(5.2, GUST, u))
	for rag in _rags:
		rag.rotation.x = lerpf(rag.rotation.x, -warn * 1.25 + sin(_gust_t * 14.0) * 0.12 * absf(warn), 1.0 - exp(-6.0 * delta))
	var on: bool = absf(gust) > 0.3
	for fx in _streaks:
		if on and not fx.emitting:
			fx.position.z = -30.0 - sgn * 6.4
			fx.direction = Vector3(0, 0, sgn)
			if here == "windgate":
				Sfx.play("wisp", -10.0, 0.45)
		fx.emitting = on
	if here != "windgate" or GameState.message_text != "":
		return
	var p: Vector3 = ember.global_position
	if on and p.x > 18.4 and p.x < 34.6 and not ember.frozen:
		# a raised shield leans into it; ash goes wherever it is sent
		var hold: float = 0.25 if ember.guarding else (1.5 if ember._ash > 0.0 else 1.0)
		FoeKit.carry(ember, Vector3(0, 0, gust * 3.9 * hold * delta))
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg != null and on and R("windgate").has(egg.global_position):
		egg.drift += Vector3(0, 0, gust * 3.0)


# ====================================================================== the hanging nests, the far perch

func _hanging_nests() -> void:
	var r: Room = enter("hanging")
	r.back = Vector3(37.4, HIGH + 0.3, -30.0)
	# the lip of the broken bough
	slab([PackedVector2Array([Vector2(35.0, -32.6), Vector2(37.6, -32.2), Vector2(39.0, -30.6), Vector2(38.8, -28.8), Vector2(37.2, -27.6), Vector2(35.0, -27.4)])], HIGH, 0.8, rings("bough", Vector2(30, -30), 0.4))
	for k in 6:
		var a: float = k * 1.05
		# (each begins in the Windgate's wall, where that stands at its height: begun short of it, their cut ends hung in the room)
		var x0: float = R("windgate").wall_at("e", -30 + cos(a) * 3.4) + 0.2
		root(PackedVector3Array([Vector3(x0, HIGH + 1.4 + sin(a) * 2.4, -30 + cos(a) * 3.4), Vector3(maxf(x0 + 1.0, 35.9), HIGH + 1.6 + sin(a) * 3.2, -30 + cos(a) * 3.9), Vector3(maxf(x0 + 2.4, 37.6 + (k % 3)), HIGH + 2.2 + sin(a) * 4.4, -30 + cos(a) * 4.9)]), 0.55, 0.05, "bough")
	# the great branch they hang from, and its fellows
	var limb := func(pts: Array, r0: float, r1: float) -> void:
		root(MeshKit.bezier(pts[0], pts[1], pts[2], pts[3], 14), r0, r1, "bough")
	limb.call([Vector3(14, 19, -30), Vector3(32, 24, -26), Vector3(50, 23, -30), Vector3(70, 27, -26)], 2.2, 0.5)
	limb.call([Vector3(46, 23.4, -29.4), Vector3(52, 24, -36), Vector3(56, 22, -42), Vector3(60, 25, -52)], 1.1, 0.25)
	limb.call([Vector3(34, 22, -28.5), Vector3(40, 24, -20), Vector3(48, 22, -15), Vector3(58, 25, -8)], 1.0, 0.2)
	limb.call([Vector3(56, 23.6, -28.0), Vector3(62, 25, -32), Vector3(66, 24, -38), Vector3(74, 28, -44)], 0.8, 0.2)
	for e: Array in [[Vector3(43.4, HIGH + 0.1, -28.2), 1.55], [Vector3(48.6, HIGH + 0.3, -31.4), 1.45], [Vector3(53.8, HIGH + 0.5, -28.6), 1.55]]:
		_hung_nest(e[0], e[1])
	# a stub of bough half way, solid
	slab([disc_poly(Vector2(60.0, -32.6), 2.9, 22)], HIGH + 0.5, 0.9, rings("bough", Vector2(60, -32), 0.3))
	# (the bough it is the stub of runs under it: its back is not to come up through the rings)
	root(MeshKit.bezier(Vector3(60.0, HIGH - 2.3, -32.6), Vector3(62, HIGH - 2.7, -31.6), Vector3(67, HIGH - 1.4, -29.6), Vector3(78, HIGH + 3.0, -26.0), 10), 1.9, 2.4, "bough")
	_hung_nest(Vector3(56.8, HIGH + 0.7, -39.2), 2.1)
	# (it hangs with the nest, and stands to one side of the way north)
	_root = swings_[3]["body"]
	carving(Vector3(-1.35, -0.06, 0.1), PI * 0.5, T_NESTS, "Read the rim", 1.9)
	_root = r.node
	for p: Vector3 in [Vector3(44, 12, -24), Vector3(54, 13, -34), Vector3(60, 12, -30), Vector3(56, 12.5, -40)]:
		_light(p, Color(1.0, 0.80, 0.66), 2.6, 13.0)
	# dressing: small nests nobody could reach, hung all along the limbs
	var g := RandomNumberGenerator.new()
	g.seed = 5
	for i in 16:
		var p := Vector3(g.randf_range(40, 66), g.randf_range(14, 19), g.randf_range(-42, -14))
		nest(p, g.randf_range(0.5, 1.0))
		root(PackedVector3Array([p + Vector3(0, 7, 0), p + Vector3(0.1, 3, 0), p + Vector3(0, 0.3, 0)]), 0.025, 0.02, "bough")
	_say("hanging", "Flick: \"We're outside! Look how high up we are! Just don't look down. I looked down, and now I feel sick.\"")
	# (nobody waits out here: to be knocked off by a moth in mid-hop is bad luck, not a mistake)


func _hung_nest(at: Vector3, rad: float) -> void:
	var b: AnimatableBody3D = mover(at, rad, 0.4)
	nest(Vector3(0, -0.36, 0), rad * 1.02, [], b)
	_part(b, MeshKit.column([[-0.5, 0.2, 0.2], [-0.34, rad * 0.75, rad * 0.75], [-0.03, rad * 0.95, rad * 0.95], [0.0, rad * 0.9, rad * 0.9]], 20), paint("down2", Color(0.66, 0.54, 0.38), {"outline": 0.0, "grain": 0.0}), Vector3.ZERO)
	for k in 3:
		var a: float = TAU * k / 3.0 + at.x
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * rad, -0.05, sin(a) * rad), Vector3(cos(a) * rad * 0.5, 2.6, sin(a) * rad * 0.5), Vector3(0, 5.0, 0), Vector3(0, 13.5, 0)]), [0.05, 0.04, 0.05, 0.05], 5), paint("cord", Color(0.72, 0.60, 0.42), {"outline": 0.0}), Vector3.ZERO)
	swings_.append({"body": b, "rest": at, "load": 0.0, "rad": rad})


func _far_perch() -> void:
	var r: Room = enter("perch")
	r.back = R("hanging").back
	slab([disc_poly(Vector2(52, -57), 4.6, 26)], 5.0, 0.9, rings("bough", Vector2(52.6, -57), 0.36))
	# (under the perch, not through it: it used to come up in the middle as a grey hump, with the key's chest inside)
	root(MeshKit.bezier(Vector3(52, 1.4, -57), Vector3(48, 0.9, -60), Vector3(38, 0.0, -62), Vector3(20, -4, -64), 12), 2.6, 3.2, "bough")
	for k in 5:
		var a: float = 2.0 + k * 0.7
		root(MeshKit.bezier(Vector3(52 + cos(a) * 3.8, 4.7, -57 + sin(a) * 3.8), Vector3(52 + cos(a) * 5.0, 6.2, -57 + sin(a) * 5.0), Vector3(52 + cos(a) * 4.6, 8.4, -57 + sin(a) * 4.6), Vector3(52 + cos(a) * 5.8, 10.6 + (k % 2), -57 + sin(a) * 5.8), 8), 0.34, 0.04, "bough")
	nest(Vector3(53.8, 5.0, -59.6), 1.2)
	chest_k5 = key_chest(Vector3(51.2, 5.0, -59.4), 0.25, false, "k5")
	carving(Vector3(49.0, 5.0, -56.8), PI * 0.4, "You are at the end of the north branch. All of Nestwood is far below you.\n\nFlick: \"There's Highbough! I can see all of our lamps from here. It's so pretty.\"\n---\n(It is a long way back up. You can jump down from here, but it will hurt a little.)", "Look out over the wood")
	_light(Vector3(52, 8, -56), Color(1.0, 0.80, 0.66), 2.6, 11.0)
	spill([Vector3(50.0, 5.0, -54.6), Vector3(54.6, 5.0, -55.0), Vector3(55.2, 5.0, -57.4)], 5)


func _tick_swings(ember: EmberPlayer, delta: float) -> void:
	if here != "hanging" and here != "perch" and here != "windgate":
		return
	var t: float = Time.get_ticks_msec() * 0.001
	for s: Dictionary in swings_:
		var b: AnimatableBody3D = s["body"]
		var d: Vector3 = ember.global_position - b.global_position
		var on: bool = ember.is_on_floor() and Vector2(d.x, d.z).length() < float(s["rad"]) + 0.2 and absf(d.y) < 0.4
		s["load"] = move_toward(float(s["load"]), 1.0 if on else 0.0, delta * (0.22 if on else 0.5))
		var rest: Vector3 = s["rest"]
		b.position = rest + Vector3(sin(t * 0.8 + rest.x) * 0.10, -0.8 * smoothstep(0.0, 1.0, s["load"]) + sin(t * 1.1 + rest.z) * 0.04, cos(t * 0.7 + rest.z) * 0.10)


# ====================================================================== the whistling hollow

func _whistling() -> void:
	var r: Room = enter("whistle")
	r.back = Vector3(-18.8, HIGH + 0.3, -30.0)
	lock_whistle = way_lock("upper", "whistle", "l_whistle", 0.5)
	carving(Vector3(-24.6, HIGH, -37.6), PI * 0.0 + 0.1, T_WHISTLE)
	for i in 3:
		var x: float = PIPES[i]
		var z: float = r.wall_at("n", x)
		var fx: CPUParticles3D = FoeKit.motes(Color(0.95, 0.95, 1.0, 0.9), 26, 3.0, 0.07, 0.8)
		fx.gravity = Vector3.ZERO
		fx.emission_sphere_radius = 0.28
		fx.spread = 9.0
		fx.damping_max = 0.5
		fx.position = Vector3(x, HIGH + 0.4, z + 0.2)
		_root.add_child(fx)
		_pipe_fx.append(fx)
		var rib := Node3D.new()
		rib.position = Vector3(x, HIGH + 1.05, z + 0.55)
		_root.add_child(rib)
		_part(rib, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.02, -0.25, 0), Vector3(0, -0.5, 0.0), Vector3(0, -0.72, 0)]), [Vector2(0.012, 0.012), Vector2(0.06, 0.01), Vector2(0.09, 0.01), Vector2(0.02, 0.006)], 7), paint("rag", Color(0.80, 0.30, 0.18), {"outline": 0.008, "double_sided": true}), Vector3.ZERO)
		_pipe_ribbons.append(rib)
	door_hollow = way_door("whistle", "twonests", true, 0.7)
	_light(Vector3(-28.5, HIGH + 5.6, -30), Color(0.84, 0.88, 1.0), 3.0, 17.0)
	_light(Vector3(-23, HIGH + 1.8, -37.4), Color(1.0, 0.82, 0.64), 1.8, 7.0)
	dress_room("whistle", 9, [Vector3(-26, 0, -41), Vector3(-20, 0, -38.6)])
	litter(r, 26, 110)
	hanging(r, 8, 2.2, 111)
	for e: Array in [[-37.4, -34.0, 1.2], [-36.0, -36.6, 0.8], [-34.4, -21.8, 1.0]]:
		nest(Vector3(e[0], HIGH, e[1]), e[2], [Color(0.80, 0.78, 0.74)] if float(e[2]) > 1.1 else [])
	# in the middle: the oldest nest of all, trodden flat, and over it a hoop of hollow twigs that somebody hung in the draught
	for q: Vector3 in [Vector3(2.7, 0.36, 0.0), Vector3(1.9, 0.40, 1.1), Vector3(1.1, 0.44, 2.3)]:
		var flat_: Node3D = nest(r.c, 1.0)
		flat_.scale = Vector3(q.x, q.y, q.x)
		flat_.rotation.y = q.z
	_chimes(Vector3(-28.5, HIGH + 6.0, -30.0), HIGH + r.h + 0.1)
	pots([Vector3(-38.6, HIGH, -27.4), Vector3(-38.2, HIGH, -26.4), Vector3(-19.8, HIGH, -24.6)])
	_say("whistle", "Flick: \"I'd never want to sleep in one of those nests. It's such a long way down.\"")
	_pack("whistle", "whistle", [["u", Vector3(-32.0, HIGH + 0.1, -26.4)], ["c", Vector3(-31, HIGH + 0.3, -34)], ["c", Vector3(-26, HIGH + 0.3, -24.6)]])


func _chimes(at: Vector3, top: float) -> void:
	var n := Node3D.new()
	n.position = at
	_root.add_child(n)
	var straw: ShaderMaterial = nest_straw()
	var bone := paint("chime", Color(0.44, 0.38, 0.33), {"outline": 0.012, "grain": 0.3, "grain_scale": 6.0, "kind": "wood"})
	for k in 2:
		_part(n, MeshKit.ring(1.35 + 0.05 * k, 1.25, Vector2(0.05, 0.05), 26, 6), straw, Vector3(0, 0.07 * k, 0)).rotation = Vector3(0.05 * k, 0, 0.06 - 0.09 * k)
	for k in 3:
		var a: float = k * TAU / 3.0 + 0.4
		_part(n, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 1.3, 0, sin(a) * 1.3), Vector3(cos(a) * 0.5, (top - at.y) * 0.62, sin(a) * 0.5), Vector3(0, top - at.y, 0)]), [0.025, 0.025, 0.03], 5), straw, Vector3.ZERO)
	for k in 9:
		var a: float = k * TAU / 9.0
		var foot := Vector3(cos(a) * 1.3, 0, sin(a) * 1.25)
		var ln: float = 0.75 + 0.5 * absf(sin(k * 2.3))
		_part(n, MeshKit.tube(PackedVector3Array([foot, foot + Vector3(0, -0.34, 0)]), [0.012, 0.012], 4), straw, Vector3.ZERO)
		# hollow: open at the foot, dark inside
		var lean := Vector3(sin(k * 1.9) * 0.07, -ln, cos(k * 2.7) * 0.07)
		_part(n, MeshKit.tube(PackedVector3Array([foot + Vector3(0, -0.34, 0), foot + Vector3(0, -0.34, 0) + lean]), [0.075, 0.085], 8), bone, Vector3.ZERO)
		_part(n, MeshKit.column([[-0.012, 0.055, 0.055], [0.0, 0.055, 0.055]], 8), paint("bore", Color(0.07, 0.05, 0.05), {"outline": 0.0}), foot + Vector3(0, -0.345, 0) + lean)


## Which way pipe i is breathing: 1 in (north), -1 out (south).
func breath(i: int) -> float:
	match i:
		0:
			return -1.0
		1:
			return 1.0
	return 1.0 if fposmod(_pipe_t, 3.6) < 1.8 else -1.0


var _pipe_no := 0.0
var _pipe_told: Dictionary = {}


func _tick_pipes(delta: float) -> void:
	_pipe_t += delta
	if here != "whistle" and here != "twonests":
		return
	for i in 3:
		var b: float = breath(i)
		var fx: CPUParticles3D = _pipe_fx[i]
		fx.emitting = here == "whistle"
		fx.direction = Vector3(0, 0.05, -b)
		fx.position.z = R("whistle").wall_at("n", PIPES[i]) + (1.7 if b > 0.0 else -0.2) if fx.get_meta("b", 0.0) != b else fx.position.z
		fx.set_meta("b", b)
		_pipe_ribbons[i].rotation.x = lerpf(_pipe_ribbons[i].rotation.x, b * 1.0 + sin(_pipe_t * 9.0 + i) * 0.12, 1.0 - exp(-7.0 * delta))
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg == null or egg.global_position.y < HIGH - 0.6 or egg.global_position.y > HIGH + 1.5:
		return
	var p: Vector3 = egg.global_position
	for i in 3:
		if absf(p.x - PIPES[i]) > 0.75:
			continue
		var z0: float = R("whistle").wall_at("n", PIPES[i])
		var z1: float = R("twonests").wall_at("s", PIPES[i])
		if p.z < z0 + 1.9 and p.z > z1 - 0.7:
			egg.drift += Vector3(clampf((PIPES[i] - p.x) * 3.0, -1.2, 1.2), 0, -breath(i) * 3.0)
			# a hole that gives it back says why
			if p.z > z1 - 0.2 and breath(i) < 0.0 and i != 1 and GameState.message_text == "":
				_pipe_no += delta
				if _pipe_no > 0.8 and int(_pipe_told.get(i, 0)) < 2:
					_pipe_no = 0.0
					_pipe_told[i] = int(_pipe_told.get(i, 0)) + 1
					tell("The egg comes straight back out.\n---\nFlick: \"It came right back! Look at the ribbon next to that hole.\"" if i == 0 else "The egg goes in a little way, and then it comes back.\n---\nFlick: \"That hole can't make up its mind.\"")


# ====================================================================== the two nests

func _two_nests() -> void:
	var r: Room = enter("twonests")
	r.back = Vector3(-24.0, HIGH + 0.3, -52.2)
	var bar: Array = lever(Vector3(-28.8, HIGH, -50.4), PI * 0.9, "Lift the bar on the door", func() -> void:
		if not done("hollow"):
			mark("hollow")
			_move_door(door_hollow, true)
			tell("You lift the bar, and the door back to the hollow opens."))
	bar[0].reach = 1.8
	carving(Vector3(-25.4, HIGH, -55.4), 0.1, T_TWO)
	two_plate = EggPlate.new(0.8, true)
	dull(two_plate)
	two_plate.position = Vector3(-19.6, HIGH, -55.2)
	_root.add_child(two_plate)
	door_two = way_door("twonests", "loft", true, 0.25)
	_light(Vector3(-24, HIGH + 6.4, -60), Color(0.88, 0.88, 1.0), 3.4, 19.0)
	_light(Vector3(-34, HIGH + 4.6, -66), Color(1.0, 0.82, 0.64), 2.0, 12.0)
	hanging(r, 11, 2.8, 120)
	dress_room("twonests", 10)
	litter(r, 34, 121)
	# there were more than two, once: a row of them against the north wall, emptied, and two boughs gone to stone between
	for e: Array in [[-24.0, -70.8, 1.5], [-28.4, -71.8, 1.1], [-32.6, -70.6, 1.7], [-19.4, -67.4, 1.0], [-37.6, -66.6, 1.2]]:
		nest(Vector3(e[0], HIGH, e[1]), e[2], [Color(0.70, 0.68, 0.66)] if float(e[2]) > 1.6 else [])
	for e: Array in [[-22.2, -66.0, 0.55], [-35.6, -63.6, 0.6]]:
		var p := Vector3(e[0], HIGH, e[1])
		root(MeshKit.bezier(p + Vector3(0, -0.4, 0), p + Vector3(0.8, 2.8, 0.6), p + Vector3(-0.6, 5.8, -0.4), p + Vector3(0.5, 9.4, 0.6), 9), float(e[2]) * 1.25, float(e[2]) * 0.8, "bough", true)
	pots([Vector3(-20.0, HIGH, -52.8), Vector3(-20.9, HIGH, -52.0), Vector3(-17.4, HIGH, -64.6)])
	_pack("twonests", "twonests", [["c", Vector3(-21.5, HIGH + 0.3, -57)], ["c", Vector3(-25.0, HIGH + 0.3, -63.0)]])
	var pt: Room = enter("pit")
	pt.back = Vector3(-34.5, 5.3, -54.8)
	door_pit = way_door("pit", "cell3", true, 0.5)
	two_plate.changed.connect(func(down: bool) -> void: _move_door(door_pit, down))
	# warm air comes up out of the pit, so that nobody made of ash need ever stay down there
	var d := Draft.new(Vector3(3.0, 8.0, 3.0), Vector3(0, 30, 0))
	d.position = Vector3(-32.7, 8.6, -58.3)
	add_child(d)
	_light(Vector3(-34.5, 7.6, -56.8), Color(1.0, 0.72, 0.44), 2.2, 7.0)
	var c3: Room = enter("cell3")
	c3.back = pt.back
	_tap3_node = HeartwoodProps.tap_wheel(self, Vector3(-46.6, 5.0, -56.8), PI * 0.5)
	tap3_it = Interactable.new("Turn the tap", 1.9, _turn_tap3)
	tap3_it.position = Vector3(0, 1.0, 1.4)
	_tap3_node.add_child(tap3_it)
	var lv: Array = lever(Vector3(-43.4, 5.0, -59.0), 0.0, "Wind the spring of the upper door", _wind_spring, 1.6)
	spring_it = lv[0]
	_spring_arm = lv[1]
	_light(Vector3(-44.4, 8.4, -56.8), Color(1.0, 0.80, 0.60), 2.0, 7.0)


func _turn_tap3() -> void:
	if done("tap3"):
		tell("The tap is already open.")
		return
	mark("tap3")
	_spin(_tap3_node)
	HeartwoodProps.tap_stream(_tap3_node)
	_light_vein()
	_free_door(false)
	tell("You turn the third tap, and it opens easily.\n\nSap rushes up past you, all the way to the top of the tree. Far above, the cold grey egg is washed out of the door.\n---\nFlick: \"That's all three taps! The tree is waking up, Ember! I can feel it moving.\"")
	GameState.set_objective("The Mother Tree is awake")


## The crown clears its door when the last tap is turned.
func _free_door(_at_once: bool) -> void:
	pass


func _wind_spring() -> void:
	throw_arm(_spring_arm, true)
	get_tree().create_timer(0.8, false).timeout.connect(func() -> void: throw_arm(_spring_arm, false))
	if done("two"):
		tell("You wind up the spring, but the door above is already open.")
		return
	two_t = DOOR_TIME
	_tick_wait = 0.0
	_move_door(door_two, true)
	if not _said.has("spring"):
		_said["spring"] = true
		tell("You wind up the spring as far as it goes. The door on the floor above opens, but the spring is already running down fast.\n---\nFlick: \"That's not enough time to run all the way back up!\"")


func _tick_two(ember: EmberPlayer, delta: float) -> void:
	if done("two") or two_t <= 0.0 or GameState.message_text != "":
		return
	two_t -= delta
	_tick_wait -= delta
	if _tick_wait <= 0.0:
		_tick_wait = 0.5 if two_t > 2.0 else 0.22
		Sfx.play("step_wood", -4.0, 1.7)
	var p: Vector3 = ember.global_position
	var gate: float = door_two.position.x
	if p.y > HIGH - 0.5 and absf(p.z + 58.0) < 2.2 and p.x > gate - 0.9:
		mark("two")
		tell("You got through in time. The spring stops behind you, but the door stays open now.")
	elif two_t <= 0.0:
		_move_door(door_two, false)


# ====================================================================== the counterweight loft

func _loft() -> void:
	var r: Room = enter("loft")
	r.back = Vector3(3.0, HIGH + 0.3, -58.6)
	carving(Vector3(-1.4, HIGH, -58.6), 0.3, T_LOFT)
	pan_a = _pan(Vector3(LOFT_A.x, HIGH + 0.12, LOFT_A.y))
	pan_b = _pan(Vector3(LOFT_B.x, HIGH + 0.12, LOFT_B.y))
	door_loft = way_door("upper", "loft", true, 0.9)
	var bar: Array = lever(Vector3(5.8, HIGH, -59.6), -PI * 0.75, "Lift the bar on the south door", func() -> void:
		if not done("loft_door"):
			mark("loft_door")
			_move_door(door_loft, true)
			tell("You lift the bar. A long path goes south from here, back to the high ring."))
	bar[0].reach = 1.9
	dress_room("loft", 9)
	pots([Vector3(-6.6, HIGH, -60.4), Vector3(9.2, HIGH, -66.4), Vector3(8.8, HIGH, -67.6), Vector3(-8.6, HIGH, -70.6)])
	litter(r, 24, 130)
	# coils of the old rope, and weights nobody needed in the end
	for e: Array in [[5.6, -73.2, 0.7], [-3.6, -75.0, 0.85], [7.4, -71.0, 0.5]]:
		for k in 4:
			_part(_root, MeshKit.ring(float(e[2]) - 0.05 * k, float(e[2]) - 0.05 * k, Vector2(0.085, 0.085), 22, 6), paint("cord", Color(0.72, 0.60, 0.42), {"outline": 0.0}), Vector3(float(e[0]) + 0.04 * sin(k * 2.0), HIGH + 0.08 + k * 0.15, float(e[1])))
	for e: Array in [[1.6, -76.0, 0.55], [2.9, -75.6, 0.42], [-6.6, -72.6, 0.5]]:
		_part(_root, MeshKit.blob(int(absf(float(e[1]))), 0.2, 1.4, 0.4), paint("stone", Color(0.50, 0.48, 0.48), {"outline": 0.014, "grain": 0.4}), Vector3(e[0], HIGH + float(e[2]) * 0.6, e[1]), Vector3.ONE * float(e[2]))
	_light(Vector3(0, HIGH + 5.6, -70.0), Color(0.86, 0.88, 1.0), 2.4, 15.0)
	_pack("loft", "loft", [["t", Vector3(1.0, HIGH + 0.1, -70.6)]])
	enter("well")
	R("well").back = Vector3(LOFT_A.x, 0.4, LOFT_A.y)
	_light(Vector3(LOFT_A.x, 3.0, LOFT_A.y), Color(1.0, 0.70, 0.44), 1.6, 6.0)
	var lt: Room = enter("lofttop")
	lt.back = Vector3(0, 18.3, -58.0)
	# the landing in the crown, and the root the whole thing hangs over
	var outline := PackedVector2Array()
	for i in 60:
		outline.append(lt.edge(TAU * i / 60.0, 0.5))
	slab(Geometry2D.intersect_polygons(outline, rect_poly(-12, 12, -60.75, -50)), 18.0, 0.8, rings("crown", Vector2(0, -60), 0.4))
	_loft_wheel = Node3D.new()
	_loft_wheel.position = Vector3(-0.5, 23.6, -64.0)
	_root.add_child(_loft_wheel)
	_part(_loft_wheel, MeshKit.column([[-0.5, 1.1, 1.1], [-0.35, 0.85, 0.85], [0.35, 0.85, 0.85], [0.5, 1.1, 1.1]], 18), wood("bough"), Vector3.ZERO).rotation = Vector3(PI * 0.5, 0, 0.0)
	for k in 4:
		_part(_loft_wheel, MeshKit.tube(PackedVector3Array([Vector3(-1.0, 0, 0.55), Vector3(1.0, 0, 0.55)]), [0.07, 0.07], 6), _gold, Vector3.ZERO).rotation.z = k * PI * 0.25
	root(PackedVector3Array([Vector3(-0.5, 23.6, -78.4), Vector3(-0.5, 23.7, -68), Vector3(-0.5, 23.6, -61), Vector3(-0.4, 24.2, -55.6)]), 0.5, 0.42, "bough")
	for k in 2:
		var c: Vector2 = [LOFT_A, LOFT_B][k]
		var top := _part(_root, MeshKit.column([[0.0, 0.045, 0.045], [1.0, 0.045, 0.045]], 6), paint("cord", Color(0.72, 0.60, 0.42), {"outline": 0.0}), Vector3(c.x, HIGH, c.y))
		_loft_ropes.append(top)
	var peg: Array = lever(Vector3(4.6, 18.0, -58.2), -PI * 0.6, "Peg the beam", func() -> void:
		if done("peg"):
			tell("The beam is fixed in place. You can ride the east pan up and down now.")
			return
		mark("peg")
		tell("You fix the beam in place with a peg. From now on you can stand on the EAST pan and ride it up or down, even without the egg."), 1.9)
	peg[0].reach = 1.9
	_light(Vector3(0, 22.6, -61), Color(1.0, 0.80, 0.66), 2.4, 12.0)
	shelves(lt, 0.4, 1.6, 4, 0.5, Color(0.82, 0.80, 0.74), 0.35)
	shelves(lt, 2.8, 1.8, 4, 0.5, Color(0.82, 0.80, 0.74), 0.35)
	R("lofttop").node.visible = true


func _pan(at: Vector3) -> AnimatableBody3D:
	var b: AnimatableBody3D = mover(at, 1.12, 0.24)
	_part(b, MeshKit.column([[-0.26, 0.5, 0.5], [-0.20, 1.0, 1.0], [-0.02, 1.14, 1.14], [0.0, 1.10, 1.10]], 24), door_wood(), Vector3.ZERO)
	_part(b, MeshKit.ring(1.13, 1.13, Vector2(0.06, 0.07), 28), _gold, Vector3.ZERO)
	for k in 3:
		var a: float = TAU * k / 3.0 + 0.4
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 1.08, 0, sin(a) * 1.08), Vector3(0, 3.6, 0)]), [0.035, 0.035], 5), paint("cord", Color(0.72, 0.60, 0.42), {"outline": 0.0}), Vector3.ZERO)
	return b


func _rides(who: Node3D, pan: Node3D) -> bool:
	if who == null:
		return false
	var d: Vector3 = who.global_position - pan.global_position
	return Vector2(d.x, d.z).length() < 1.15 and d.y > -0.35 and d.y < 0.6


var _peg_up := false


func _tick_loft(ember: EmberPlayer, delta: float) -> void:
	if not here in ["loft", "lofttop", "well", "crownstair", "twonests"]:
		return
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	var she_a: bool = ember._ash <= 0.0 and _rides(ember, pan_a)
	var she_b: bool = ember._ash <= 0.0 and _rides(ember, pan_b)
	var want := 0.0
	if she_a and _rides(egg, pan_b):
		want = LOFT_RISE
		_loft_wait = 2.2
	elif done("peg") and she_b:
		# pegged: it goes to the other end from wherever she got on
		if not _peg_ride:
			_peg_ride = true
			_peg_up = loft_d < LOFT_RISE * 0.5
			_loft_wait = 0.6
		_loft_wait -= delta
		want = loft_d if _loft_wait > 0.0 else (LOFT_RISE if _peg_up else 0.0)
	elif _loft_wait > 0.0 and not she_a:
		_loft_wait -= delta
		want = loft_d                      # she has just come out of the egg up there: time to step off
	elif done("peg") and ember.global_position.y > 16.0:
		want = LOFT_RISE                   # it waits for her where she is
	if not she_b:
		_peg_ride = false
	# standing in a pan that will not go: say what it is waiting for
	var stuck := ""
	if loft_d < 0.1 and GameState.message_text == "":
		if she_a and not _rides(egg, pan_b):
			stuck = "The pan goes down a little and stops. There is nothing in the other pan for it to lift.\n---\nFlick: \"If we stand here, this side goes down.\""
		elif she_b and not done("peg") and _rides(egg, pan_a):
			stuck = "You are standing in the pan that goes up, but you are too heavy.\n---\nFlick: \"I think it's the wrong way around.\""
		elif she_b and not done("peg"):
			stuck = "The pan does not move. It only goes up when something heavier is in the other pan.\n---\nFlick: \"You're the heaviest thing here. Sorry.\""
	_pan_t = _pan_t + delta if stuck != "" else 0.0
	if _pan_t > 2.2 and not _said.has(stuck):
		_said[stuck] = true
		tell(stuck)
	var was: float = loft_d
	loft_d = move_toward(loft_d, want, delta * (2.2 if want > loft_d else 1.9))
	pan_a.position.y = HIGH + 0.12 - loft_d
	pan_b.position.y = HIGH + 0.12 + loft_d
	_loft_wheel.rotation.z += (loft_d - was) * 0.9
	for k in 2:
		var y: float = [pan_a, pan_b][k].position.y + 3.5
		_loft_ropes[k].position.y = y
		_loft_ropes[k].scale.y = maxf(0.1, 24.2 - y)


var _peg_ride := false
var _pan_t := 0.0                # how long she has stood in a pan that will not go


# ====================================================================== falling off, and losing the egg

func _tick_falls(ember: EmberPlayer, delta: float) -> void:
	var p: Vector3 = ember.global_position
	var floor_: float = -INF
	match here:
		"windgate":
			floor_ = HIGH - 1.2
		"hanging":
			floor_ = HIGH - 1.2 if p.x < 39.5 else 3.2
		"perch":
			floor_ = 3.2
	if p.y < floor_ and not ember.frozen:
		Sfx.play("swing", -4.0, 0.5)
		put_back(ember, R(here).back, true)
		if not _said.has("fell"):
			_said["fell"] = true
			tell("You fall a long way.\n\nA branch catches you and lifts you back up.\n---\nFlick: \"The tree caught us! Thank you, tree!\"")
	# an egg that has got to somewhere that is not anywhere comes home by itself
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg == null or ember.hatching or egg.has_meta("swallowed") or in_tree(egg.global_position):
		_lost_t = 0.0
		return
	_lost_t += delta
	if _lost_t > 1.2:
		_lost_t = 0.0
		egg.take_back("Flick: \"The egg fell over the edge, but now it's back in your bag. That's handy!\"")


## Whether a point is in some room, or in a way between two.
func in_tree(p: Vector3) -> bool:
	if room_at(p) != "":
		var r: Room = R(room_at(p))
		return r.walled or r.id == "crown" or p.y > r.c.y - 2.0
	for hl: Dictionary in _halls:
		var span: Vector2 = way_span(hl)
		var ns: bool = str(hl["side"]) in ["n", "s"]
		var s: float = p.z if ns else p.x
		var o: float = p.x if ns else p.z
		if s > minf(span.x, span.y) - 1.0 and s < maxf(span.x, span.y) + 1.0 and absf(o - float(hl["g"])) < float(hl["w"]) + 0.6 and absf(p.y - R(hl["a"]).c.y - 0.5) < 2.5:
			return true
	return false


func _restore_boughs() -> void:
	if done("hollow"):
		_set_door(door_hollow, true)
	if done("tap3"):
		HeartwoodProps.tap_stream(_tap3_node)
	if done("two"):
		_set_door(door_two, true)
	if done("loft_door"):
		_set_door(door_loft, true)
