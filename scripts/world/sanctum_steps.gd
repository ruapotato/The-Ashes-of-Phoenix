class_name SanctumSteps
extends SanctumKit
## The Sanctum's east wing: what lies between the first lock and the second. Five rooms, no two alike, that climb
## from the floor of the house to its rafters and come down again a good deal faster.
##
##   5a The Drowsing Stones   an L of a room over embers: stones that go to sleep under her, and sink
##   5b The Kiln Throat       a round shaft eighteen metres high, climbed by its ledges (edges to jump at and catch)
##   5c The Censer Walk       a long low loft: a narrow way, with fires swinging across it on chains
##   5  The Three Birds       (sanctum.gd) a round aviary at the top; riddle 2, small key 2
##   5d The Slag Run          a steep passage down, and something round coming after her
##   5e The Coffer Court      a stone block in a groove, to be pushed to where it will be some use
##
## Then lock 2 and the Roost. Nothing here needs wings.

const RAFTERS := 9.0                              # how high the upper rooms stand
const THROAT := Vector3(39.5, 0, -5.0)
const AVIARY := Vector3(39.5, RAFTERS, -49.5)
const COFFER_TEXT := "A square of old stone in a groove, worn smooth along one side at the height of a girl's two hands.\n\nWalk up against it and lean. It goes the way the groove goes."

var stones: Array[SinkStone] = []
var censers: Array[Censer] = []
var slag: SlagBall
var coffer: Coffer
var _door_run: StaticBody3D          # out of the aviary, once the key is found
var _run_wall: Array = []            # the old masonry at the foot of the run
var _run_state := 0                  # 0 not yet, 1 it is coming, 2 it has been
var _run_blocks: Array = []          # [body, z] - fallen pillars on the slope


func _build_east() -> void:
	_build_stones()
	_build_throat()
	_build_censers()
	_build_run()
	_build_coffer()


func _restore_east() -> void:
	if done("urn"):
		_set_door(_door_run, true)
	if done("run"):
		_run_state = 2
		_open_run_wall(true)
	if done("coffer"):
		coffer.settle()


# ------------------------------------------------------------------ 5a. the drowsing stones

## A flat stone standing in the embers. It bears her for a moment, then it nods, and goes down; left alone, it
## comes up again.
class SinkStone extends AnimatableBody3D:
	const WAIT := 0.75
	var top := 0.0
	var quick := 1.0
	var _held := 0.0
	var _down := 0.0
	var _rim: ShaderMaterial

	func _init(at: Vector3, r: float, stone: Material, speed: float = 1.0) -> void:
		position = at
		top = at.y
		quick = speed
		_rim = Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
		for e: Array in [[MeshKit.column([[-7.5, r * 0.66, r * 0.60], [-0.9, r * 0.78, r * 0.74], [-0.35, r * 1.04, r], [-0.05, r * 1.02, r], [0.0, r * 0.94, r * 0.92]], 11), stone, 0.0], [MeshKit.ring(r * 0.72, r * 0.70, Vector2(0.07, 0.02), 26), _rim, 0.015], [MeshKit.ring(r * 0.26, r * 0.26, Vector2(0.05, 0.02), 16), _rim, 0.015]]:
			var mi := MeshInstance3D.new()
			mi.mesh = e[0]
			mi.material_override = e[1]
			mi.position.y = e[2]
			add_child(mi)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = r
		cyl.height = 0.9
		cs.shape = cyl
		cs.position.y = -0.45
		add_child(cs)
		set_meta("r", r)

	func _physics_process(delta: float) -> void:
		var ember := get_tree().get_first_node_in_group("player") as CharacterBody3D
		var on := false
		if ember != null and GameState.message_text == "":
			var off: Vector3 = ember.global_position - global_position
			on = ember.is_on_floor() and Vector2(off.x, off.z).length() < float(get_meta("r")) + 0.25 and absf(off.y) < 0.35
		elif GameState.message_text != "":
			return
		if on:
			if _held == 0.0:
				Sfx.play("stone", -16.0, 1.7)
			_held += delta
		else:
			_held = 0.0
		if _held > WAIT:
			_down = minf(_down + delta * (1.15 if _down < 2.0 else 3.4) * quick, 6.6)      # (all the way: into the embers, and back to where she started)
		elif not on:
			_down = maxf(_down - delta * 1.7, 0.0)
		var nod: float = 0.05 * sin(_held * 26.0) * clampf(_held / WAIT, 0.0, 1.0) if _held > 0.0 and _held < WAIT else 0.0
		position.y = top - _down + nod
		_rim.set_shader_parameter("emission", Color(0.25, 0.12, 0.0).lerp(Color(2.6, 0.7, 0.08), clampf(_held / WAIT, 0.0, 1.0)))


func _build_stones() -> void:
	_own_stone(Color(0.56, 0.47, 0.48), Color(0.37, 0.29, 0.34), Color(0.60, 0.48, 0.44))
	banner_color = Color(0.80, 0.34, 0.08)
	# an L: east over the embers to an island, then south to the foot of the shaft
	_wall(10.0, 32.0, -28.5, true, -8.0, H)
	_wall(10.0, 20.0, -13.5, true, -8.0, H)
	_wall(-14.0, -1.0, 20.5, false, -8.0, H)
	_wall(20.0, 32.0, -1.5, true, -8.0, H)
	_wall(-29.0, -7.0, 31.5, false, -8.0, H)
	_wall(-3.0, -1.0, 31.5, false, -8.0, H)
	_wall(-7.0, -3.0, 31.5, false, 3.6, 4.3)            # (over the door, a window: see the Kiln Throat)
	_wall(-7.0, -3.0, 31.5, false, -8.0, -1.0)
	_block(Vector3(1.2, 0.3, 4.4), Vector3(31.5, 3.6, -5), _gold, false)
	_adorn(11, 31, -14, -28, {"w": [-21.0]}, true)
	_adorn(21, 31, -2, -14, {"e": [-5.0], "e_high": [-5.0]}, true)
	_floor(11, 15, -14, -28, 0.0, 8.0)
	_floor(25, 31, -19.5, -28, 0.0, 8.0)
	_floor(21, 31, -2, -10, 0.0, 8.0)
	_pit(15, 25, -14, -28, [])
	_pit(25, 31, -14, -19.5, [])
	_pit(21, 31, -10, -14, [])
	for e: Array in [[Vector3(18.0, 0, -21.0), 1.35, 0.8], [Vector3(22.0, 0, -22.6), 1.25, 1.0], [Vector3(27.9, 0, -16.9), 1.25, 1.0], [Vector3(25.3, 0, -13.1), 1.2, 1.35]]:
		var st := SinkStone.new(e[0], e[1], _trim, e[2])
		_root.add_child(st)
		stones.append(st)
	# broken teeth of other stones, too low and too far to be any use
	for k in 7:
		var q := Vector3(16.4 + 1.35 * k, -5.2 - 0.3 * (k % 3), -15.8 - 1.3 * (k % 2) if k < 5 else -26.6)
		_part(_root, MeshKit.column([[-2.0, 0.7, 0.62], [1.0, 0.6, 0.55], [1.4 + 0.3 * (k % 2), 0.32, 0.40]], 7), _stone_dark, q).rotation = Vector3(0.10 * sin(k * 2.0), k, 0.12 * cos(k * 3.0))
	for z: float in [-16.5, -25.8]:
		_torch(Vector3(11.6, 3.0, z))
	for q: Vector3 in [Vector3(30.4, 3.0, -21.5), Vector3(30.4, 3.0, -26.6), Vector3(21.6, 3.0, -8.4), Vector3(21.6, 3.0, -3.4)]:
		_torch(q)
	_chain(Vector3(20.0, 8.4, -19.0), 4.6)
	_chain(Vector3(24.4, 8.4, -16.4), 5.4)
	_tablet(Vector3(12.0, 0, -25.4), PI * 0.5, "Read the plaque", "THE DROWSING STONES\n\nThey have carried people since before there was a door. They are tired, and they mean no harm by it.\n\nDo not stand on one long enough for it to nod.")
	pots([Vector3(12.0, 0, -15.0), Vector3(30.2, 0, -24.6), Vector3(29.6, 0, -27.2), Vector3(22.2, 0, -2.9), Vector3(23.1, 0, -2.8)])
	zone(11, 15, -14, -28, Vector3(12.6, 0.3, -21))
	zone(25, 31, -19.5, -28, Vector3(28.4, 0.3, -23.6))
	zone(21, 31, -2, -10, Vector3(26.0, 0.3, -6.0))
	_rise(_rect(11, 15, -14, -28), Vector3(8, 0.3, -21))
	_rise(_rect(25, 31, -19.5, -28), Vector3(28.4, 0.3, -23.6))
	_rise(_rect(21, 31, -2, -10), Vector3(26.0, 0.3, -6.0))
	_when(_rect(11, 15, -14, -28), func() -> void:
		GameState.show_message("Flick: \"Those stones look comfortable. Too comfortable. Don't dawdle on them.\""))
	_when(_rect(25, 31, -20, -28), func() -> void:
		_foe("cinderling", Vector3(29.6, 0.3, -26.0)))
	_when(_rect(21, 31, -2, -10), func() -> void:
		_foe("moth", Vector3(23.0, 3.4, -4.5)))
	_own_stone()


# ------------------------------------------------------------------ 5b. the kiln throat

func _build_throat() -> void:
	_own_stone(Color(0.66, 0.44, 0.34), Color(0.60, 0.27, 0.18), Color(0.80, 0.60, 0.44))
	_passage(32.05, 33.6, -2.97, -7.03, 0.0, true)
	_arch(Vector3(31.5, 0, -5.0), false)
	_disc(THROAT, 7.2, 0.0, 1.0, _stone)
	_round_wall(THROAT, 6.6, 0.0, 18.0, [[180.0, 0.0, 3.6], [180.0, 4.3, 5.9], [270.0, RAFTERS, RAFTERS + 3.6]])
	var lid := Mats.toon(Color(0.13, 0.08, 0.07), {"outline": 0.0, "rim": 0.0})
	_part(_root, MeshKit.column([[18.0, 7.6, 7.6], [18.5, 7.6, 7.6]], 32), lid, THROAT)
	_part(_root, MeshKit.column([[17.4, 6.8, 6.8], [17.96, 2.0, 2.0]], 32, false, false), _stone_dark, THROAT)
	for y: float in [3.95, 8.55, 13.4]:
		_part(_root, MeshKit.ring(6.55, 6.55, Vector2(0.17, 0.15), 48), _trim if y < 13.0 else _gold, THROAT + Vector3(0, y, 0))
	# ribs of old brick, and what the fires left on them
	for k in 8:
		var a: float = deg_to_rad(22.5 + 45.0 * k)
		var o := Vector3(cos(a), 0, sin(a))
		if k == 3 or k == 4:
			continue
		_part(_root, MeshKit.tube(PackedVector3Array([THROAT + o * 6.6, THROAT + o * 6.55 + Vector3(0, 9, 0), THROAT + o * 6.2 + Vector3(0, 14.5, 0), THROAT + o * 3.6 + Vector3(0, 17.6, 0)]), [0.34, 0.27, 0.27, 0.22], 9), _trim, Vector3.ZERO)
	# the ledges: [degrees, height, half as wide as this]. Up the south wall, along the east, round to the north
	for e: Array in [[128.0, 1.45, 1.35], [91.0, 2.95, 1.35], [53.0, 3.35, 1.20], [16.0, 4.80, 1.30], [-19.0, 6.35, 1.25], [-54.0, 7.80, 1.20]]:
		_ledge(float(e[0]), float(e[1]), float(e[2]))
	_floor(37.4, 41.6, -9.0, -12.2, RAFTERS, 1.1, _trim)
	_block(Vector3(4.3, 0.12, 0.22), Vector3(39.5, RAFTERS + 0.02, -9.05), _gold, false)
	# the kiln's own fire, in the middle of the floor: it has never quite gone out
	_fire_bowl(THROAT + Vector3(0, 0, 0))
	_ash_heap(THROAT + Vector3(2.4, 0, 2.6), 0.9)
	_ash_heap(THROAT + Vector3(-1.6, 0, -4.0), 1.2)
	for e: Array in [[150.0, 2.9], [35.0, 6.6], [-75.0, 11.4], [200.0, 11.0]]:
		var a: float = deg_to_rad(float(e[0]))
		_torch(THROAT + Vector3(cos(a) * 6.0, float(e[1]), sin(a) * 6.0))
	_glow(THROAT + Vector3(0, 14.0, 0), Color(1.0, 0.80, 0.56), 2.6, 11.0)
	pots([THROAT + Vector3(-3.4, 0, -4.4), THROAT + Vector3(-2.6, 0, -4.9), THROAT + Vector3(4.9, 0, 2.2)])
	_rise(_rect(32, 47, 2.5, -12.2), Vector3(29.6, 0.3, -5.0), -2.0, 8.5)
	_rise(_rect(37, 42, -8.8, -12.6), Vector3(39.5, RAFTERS + 0.3, -11.0), 8.6, 14.0)
	_when(_rect(33, 46, 2, -11), func() -> void:
		GameState.show_message("Flick: \"Up? UP. All right. If your fingers can reach an edge, jump at it - you can pull yourself up from there. I'll shout if I see a better way. I won't see a better way.\""), -2.0, 1.0)
	# (the moth in here is met on the floor: nothing pecks at her while she hangs by her hands)
	_when(_rect(35, 46, 2, -11), func() -> void: _foe("moth", THROAT + Vector3(1.5, 3.6, 2.6)), -1.0, 1.0)
	_own_stone()


## A ledge on the wall of the shaft, on two corbels.
func _ledge(deg: float, top: float, half: float) -> void:
	var a: float = deg_to_rad(deg)
	var o := Vector3(cos(a), 0, sin(a))
	var yaw: float = PI * 0.5 - a
	var b := _block(Vector3(half * 2.0, 0.85, 2.5), THROAT + o * 5.55 + Vector3(0, top - 0.425, 0), _trim)
	b.rotation.y = yaw
	var lip := _block(Vector3(half * 2.0 + 0.08, 0.14, 0.18), THROAT + o * 4.32 + Vector3(0, top - 0.05, 0), _gold, false)
	lip.rotation.y = yaw
	for sx: float in [-0.7, 0.7]:
		var side := Vector3(-o.z, 0, o.x) * sx * half
		_part(_root, MeshKit.tube(PackedVector3Array([THROAT + side + o * 4.9 + Vector3(0, top - 0.8, 0), THROAT + side + o * 5.9 + Vector3(0, top - 1.15, 0), THROAT + side + o * 6.6 + Vector3(0, top - 2.0, 0)]), [0.16, 0.24, 0.20], 8), _stone_dark, Vector3.ZERO)


# ------------------------------------------------------------------ 5c. the censer walk

## A fire bowl on a long chain, swinging across the way.
class Censer extends Node3D:
	const LONG := 3.15
	var period := 2.6
	var phase := 0.0
	var reach := 0.92
	var bob: Node3D
	var _t := 0.0
	var _last := 0.0

	func _init(p_period: float, p_phase: float) -> void:
		period = p_period
		phase = p_phase
		bob = Node3D.new()
		bob.position.y = -LONG
		add_child(bob)

	func _process(delta: float) -> void:
		if GameState.message_text != "":
			return
		_t += delta
		var s: float = sin((_t / period + phase) * TAU)
		rotation.z = 0.84 * s
		if _last * s < 0.0:
			Sfx.play("swing", -21.0, 0.45)
		_last = s
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		if ember == null:
			return
		# the bowl, and the fire standing up out of it: there is no hopping over
		var at: Vector3 = ember.global_position + Vector3(0, 0.95, 0)
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(at, bob.global_position, bob.global_position + bob.global_basis.y * 1.5)
		if near.distance_to(at) < reach:
			ember.guarding = false              # (it weighs as much as a cow: no shield turns it)
			# it throws her back the way she came at it, to where she stood waiting - not over the side
			var side: float = ember.global_position.z - global_position.z
			if absf(side) < 0.25:
				side = -ember.global_basis.z.z
			ember.hurt(1, ember.global_position - Vector3(0, 0, signf(side) * 0.6))


const SLAG_Y := RAFTERS - 1.45
const RESTS: Array[float] = [-14.6, -19.2, -33.1, -37.4]
const WALK_HEAD := Vector3(39.5, RAFTERS + 0.1, -11.8)


## In the slag beside the walk: it burns, and she is back at the head of the passage.
func _tick_walk() -> void:
	var ember := _kept_player()
	if ember == null or ember.dying or ember.frozen:
		return
	var p: Vector3 = ember.global_position
	if p.x < 36.0 or p.x > 43.0 or p.z > -13.0 or p.z < -39.0 or p.y > SLAG_Y - 0.15 or p.y < 6.0:
		return
	Sfx.play("flame", -4.0, 0.7)
	ember.global_position = WALK_HEAD
	ember.velocity = Vector3.ZERO
	ember.rotation.y = PI
	ember.reset_physics_interpolation()
	ember.hurt(1, ember.global_position)


func _build_censers() -> void:
	_own_stone(Color(0.44, 0.38, 0.40), Color(0.33, 0.27, 0.33), Color(0.74, 0.56, 0.40))
	var y := RAFTERS
	var low := RAFTERS - 1.6
	var x0 := 36.0
	var x1 := 43.0
	_passage(37.5, 41.5, -11.6, -13.2, y, false)
	# slag on both sides, from the path to the wall. Whoever goes in begins the walk again (_tick_walk)
	_block(Vector3(x1 - x0, 0.2, 26.0), Vector3(39.5, SLAG_Y - 0.1, -26.0), _lava, false)
	_floor(x0, x1, -13.0, -39.0, SLAG_Y - 0.6, 0.4, _stone_dark)       # (a bed under it, so that nobody falls through)
	for z: float in [-17.0, -26.0, -35.0]:
		for sx: float in [-1.0, 1.0]:
			_glow(Vector3(39.5 + sx * 2.6, SLAG_Y + 0.7, z), Color(1.0, 0.36, 0.10), 1.0, 4.6)
	for k in 12:
		var crust := Vector3(39.5 + (2.75 if k % 2 == 0 else -2.75) + 0.35 * sin(k * 2.3), SLAG_Y - 0.10, -14.2 - 2.1 * k)
		_part(_root, MeshKit.blob(k + 3, 0.3, 1.4, 0.4), _stone_dark, crust, Vector3(0.42, 0.16, 0.5) * (0.8 + 0.5 * absf(sin(k * 1.7))))
	for x: float in [x0 - 0.5, x1 + 0.5]:
		_block(Vector3(1.0, 6.8, 28.0), Vector3(x, low + 2.5, -26.0), _stone_dark)
	for e: Array in [[-12.5, 1], [-39.5, 1]]:
		for sx: float in [-1.0, 1.0]:
			_block(Vector3(1.6, 6.8, 1.0), Vector3(39.5 + sx * 2.75, low + 2.5, float(e[0])), _stone_dark)
		_block(Vector3(4.0, 0.9, 1.0), Vector3(39.5, y + 4.05, float(e[0])), _stone_dark)
		_block(Vector3(4.4, 0.24, 1.2), Vector3(39.5, y + 3.6, float(e[0])), _gold, false)
		_floor(37.5, 41.5, float(e[0]) + 0.5, float(e[0]) - 0.5, y - 0.03, 1.7, _stone_dark)
	# the way itself, two paces wide, with a landing half-way
	_floor(38.35, 40.65, -13.0, -39.0, y, 1.55, _trim)
	_floor(37.0, 42.0, -24.4, -27.6, y - 0.01, 1.5, _trim)
	# where the bowls do not reach there is a round flag to stand and breathe on
	for z: float in RESTS:
		_disc(Vector3(39.5, 0, z), 1.2, y + 0.03, 1.5, _stone)
		_part(_root, MeshKit.ring(1.02, 1.02, Vector2(0.05, 0.02), 36), _gold, Vector3(39.5, y + 0.035, z))
	for sx: float in [-1.0, 1.0]:
		for e: Vector2 in [Vector2(-13.0, -24.4), Vector2(-27.6, -39.0)]:
			_block(Vector3(0.16, 0.10, e.x - e.y), Vector3(39.5 + sx * 1.10, y + 0.01, (e.x + e.y) * 0.5), _gold, false)
	# a low barrel of a roof on close ribs: she could nearly touch it
	_block(Vector3(8.6, 0.4, 28.0), Vector3(39.5, y + 4.35, -26.0), Mats.toon(Color(0.13, 0.08, 0.07), {"outline": 0.0, "rim": 0.0}), false)
	for k in 9:
		var z: float = -14.0 - 3.0 * k
		var rib := PackedVector3Array()
		var fat: Array = []
		for i in 11:
			var a: float = PI * i / 10.0
			rib.append(Vector3(39.5 - cos(a) * 3.4, y + 1.6 + sin(a) * 2.5, z))
			fat.append(0.19)
		_part(_root, MeshKit.tube(rib, fat, 8, Vector3.BACK), _trim, Vector3.ZERO)
		for sx: float in [-1.0, 1.0]:
			_part(_root, MeshKit.column([[low, 0.30, 0.30], [low + 0.3, 0.22, 0.22], [y + 1.7, 0.19, 0.19]], 9), _trim, Vector3(39.5 + sx * 3.4, 0, z))
	# four of them, each a little brisker than the one before
	var iron := Mats.toon(Color(0.16, 0.14, 0.15), {"outline": 0.008, "spec": 0.6})
	for e: Array in [[-17.0, 3.1, 0.0], [-21.4, 2.8, 0.3], [-31.0, 2.5, 0.1], [-35.2, 2.2, 0.55]]:
		var c := Censer.new(e[1], e[2])
		c.position = Vector3(39.5, y + 4.0, e[0])
		_root.add_child(c)
		censers.append(c)
		var link: ArrayMesh = MeshKit.ring(0.06, 0.10, Vector2(0.022, 0.022), 10, 6)
		for i in 15:
			var l := _part(c, link, iron, Vector3(0, -0.08 - i * 0.165, 0))
			l.rotation = Vector3(PI * 0.5, (PI * 0.5) * (i % 2), 0)
		_part(c.bob, MeshKit.column([[-0.42, 0.05, 0.05], [-0.34, 0.26, 0.26], [-0.10, 0.44, 0.44], [0.04, 0.48, 0.48], [0.06, 0.40, 0.40]], 14), _gold, Vector3.ZERO)
		for k in 3:
			var a: float = TAU * k / 3.0
			_part(c.bob, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.44, 0.02, sin(a) * 0.44), Vector3(cos(a) * 0.20, 0.34, sin(a) * 0.20), Vector3(0, 0.62, 0)]), [0.03, 0.025, 0.03], 6), iron, Vector3.ZERO)
		_flames(c.bob, 0.55).position.y = -0.05
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.55, 0.2)
		glow.light_energy = 1.3
		glow.omni_range = 6.5
		c.bob.add_child(glow)
	for z: float in [-14.6, -25.8, -38.0]:
		_glow(Vector3(39.5, y + 2.8, z), Color(1.0, 0.72, 0.42), 0.6, 7.0)
	pots([Vector3(37.4, y, -25.0), Vector3(37.4, y, -27.0), Vector3(41.6, y, -25.0), Vector3(41.6, y, -27.0)])
	_rise(_rect(x0, x1, -12.5, -39.5), Vector3(39.5, y + 0.3, -11.2), low - 0.5, 14.0)
	_when(_rect(x0, x1, -13.0, -39.5), func() -> void:
		GameState.show_message("Flick: \"They only go back and forth. Back - and forth. You go on the forth. Or is it the back?\"\n---\nFlick: \"And that down there isn't a carpet. Stay on the round stones till you're sure.\""), low, 14.0)
	_own_stone()


# ------------------------------------------------------------------ 5d. the slag run

## The clinker of a thousand years, rolled up into a ball. It goes down hill.
class SlagBall extends Node3D:
	signal landed
	const R := 2.35                   # the passage is 5 m wide: there is no standing beside it
	var going := false
	var speed := 0.0
	var foot := Vector3.ZERO
	var head := Vector3.ZERO
	var along := 0.0
	var _ball: Node3D
	var _hit := 0.0
	var _rumble := 0.0

	func _init() -> void:
		visible = false
		_ball = Node3D.new()
		add_child(_ball)

	func body() -> Node3D:
		return _ball

	func start() -> void:
		going = true
		visible = true
		speed = 1.0                    # (it takes its time to get going: that is her start)
		along = 0.0
		_place()

	func _place() -> void:
		var long: float = Vector2(foot.x - head.x, foot.z - head.z).length()
		var slope: float = clampf(along / long, 0.0, 1.0)
		var way: Vector3 = Vector3(foot.x - head.x, 0, foot.z - head.z).normalized()
		var p: Vector3 = head + way * along
		p.y = lerpf(head.y, foot.y, slope) + R
		global_position = p

	func _physics_process(delta: float) -> void:
		if not going or GameState.message_text != "":
			return
		var long: float = Vector2(foot.x - head.x, foot.z - head.z).length()
		speed = minf(speed + 2.2 * delta, 4.7)
		along += speed * delta
		_place()
		_ball.rotate_x(speed * delta / R)
		_hit = maxf(0.0, _hit - delta)
		_rumble -= delta
		if _rumble <= 0.0:
			_rumble = 0.34
			Sfx.play("stone", -5.0, 0.55 + 0.1 * randf())
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		if ember != null and _hit <= 0.0 and _under(ember.global_position, long):
			_hit = 99.0                        # (once is enough: it goes on without her)
			ember.guarding = false              # (no shield turns this)
			ember.hurt(1, global_position)
		if along > long + 3.6:
			going = false
			landed.emit()

	## Wall to wall, whatever is where it is, it is on. At the bottom only the niche is out of its way.
	func _under(p: Vector3, long: float) -> bool:
		if p.x < 50.2 or p.x > 56.1 or absf(p.y - (global_position.y - R)) > 3.4:
			return false
		var dz: float = p.z - global_position.z
		return absf(dz) < R * 0.82 or along > long + 1.6 and dz > -R * 0.82


func _build_run() -> void:
	_own_stone(Color(0.50, 0.40, 0.36), Color(0.40, 0.31, 0.27), Color(0.58, 0.46, 0.38))
	banner_color = Color(0.36, 0.20, 0.16)
	var top := Vector3(53.0, RAFTERS, -46.0)
	var foot := Vector3(53.0, 0.0, -20.0)
	# out of the aviary by its east side, onto a landing; then down
	_passage(48.4, 50.4, -47.5, -51.5, RAFTERS, true)
	_door_run = door_at(Vector3(49.4, RAFTERS, -49.5), false, true)
	_floor(50.0, 56.0, -46.0, -54.5, RAFTERS, 1.2)
	_ramp(foot, top, 6.0)
	_floor(50.0, 56.0, -14.0, -20.0, 0.0, 1.0)
	for e: Array in [[49.5, -1.0, -14.0, -47.4], [49.5, 0.0, -51.6, -55.5], [56.5, 0.0, -21.6, -55.5], [56.5, 0.0, -13.0, -17.4]]:
		if float(e[0]) == 49.5 and float(e[2]) == -14.0:
			_block(Vector3(1.0, 15.0, 25.4), Vector3(49.5, 6.5, -34.7), _stone_dark)
			_block(Vector3(1.0, 11.4, 9.0), Vector3(49.5, 9.3, -17.6), _stone_dark)
			_block(Vector3(1.0, 5.0, 2.0), Vector3(49.5, 1.2, -14.1), _stone_dark)
			_block(Vector3(1.0, 5.0, 3.1), Vector3(49.5, 1.2, -20.55), _stone_dark)
		else:
			_wall(float(e[3]), float(e[2]), float(e[0]), false, -1.0, 14.0)
	_block(Vector3(1.0, 10.4, 4.4), Vector3(56.5, 8.8, -19.5), _stone_dark)
	_block(Vector3(8.0, 15.0, 1.0), Vector3(53.0, 6.5, -13.5), _stone_dark)
	_block(Vector3(8.0, 6.0, 1.0), Vector3(53.0, 11.0, -55.0), _stone_dark)
	# the passage is no wider than what comes down it
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(0.55, 15.0, 24.2), Vector3(53.0 + sx * 2.775, 6.5, -33.8), _stone_dark)
	# the roof follows the slope down
	var roof := Mats.toon(Color(0.13, 0.08, 0.07), {"outline": 0.0, "rim": 0.0})
	var tilt: float = atan2(RAFTERS, 26.0)
	var lid := _block(Vector3(7.0, 0.5, 40.0), Vector3(53.0, RAFTERS * 0.5 + 5.4, -33.0), roof, false)
	lid.rotation.x = tilt
	for k in 8:
		var u: float = k / 7.0
		var c: Vector3 = foot.lerp(top, u)
		var rib := PackedVector3Array()
		var fat: Array = []
		for i in 11:
			var a: float = PI * i / 10.0
			rib.append(c + Vector3(-cos(a) * 2.62, 2.5 + sin(a) * 2.55, 0))
			fat.append(0.24)
		_part(_root, MeshKit.tube(rib, fat, 8, Vector3.BACK), _trim, Vector3.ZERO)
		for sx: float in [-1.0, 1.0]:
			_part(_root, MeshKit.column([[-0.6, 0.34, 0.34], [0.4, 0.26, 0.26], [2.6, 0.23, 0.23]], 9), _trim, c + Vector3(sx * 2.64, 0, 0))
	for e: Array in [[-24.5, 1.0], [-31.5, -1.0], [-38.5, 1.0], [-45.0, -1.0], [-52.0, 1.0]]:
		var h: float = clampf((-float(e[0]) - 20.0) / 26.0, 0.0, 1.0) * RAFTERS
		var on_slope: bool = float(e[0]) > -46.0
		_torch(Vector3(53.0 + (2.15 if on_slope else 2.55) * float(e[1]), h + (4.0 if on_slope else 2.9), float(e[0])))
	_torch(Vector3(50.6, 2.9, -15.0))
	# the groove it has worn, and three pillars that came down across it
	for sx: float in [-0.55, 0.55]:
		var g := _block(Vector3(0.14, 0.05, 27.4), (foot + top) * 0.5 + Vector3(sx, 0.02, 0), Mats.toon(Color(0.20, 0.13, 0.11), {"outline": 0.0, "grain": 0.4}), false)
		g.rotation.x = tilt
	for z: float in [-39.2, -32.6, -26.4]:
		var h: float = (-z - 20.0) / 26.0 * RAFTERS
		var b := StaticBody3D.new()
		b.position = Vector3(53.0, h + 0.30, z)
		b.rotation = Vector3(0, 0.05 * sin(z), 0)
		var log_ := _part(b, MeshKit.column([[-2.56, 0.46, 0.46], [-2.2, 0.38, 0.38], [2.1, 0.36, 0.36], [2.56, 0.42, 0.44]], 11), _stone, Vector3.ZERO)
		log_.rotation.z = PI * 0.5
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(5.2, 0.72, 0.72)
		cs.shape = sh
		b.add_child(cs)
		_root.add_child(b)
		_run_blocks.append([b, z])
	# the niche at the bottom, just deep enough to stand in
	_floor(56.0, 58.8, -17.4, -21.6, 0.0, 1.0)
	_block(Vector3(1.0, 5.0, 6.2), Vector3(59.3, 1.9, -19.5), _stone_dark)
	for z: float in [-16.9, -22.1]:
		_block(Vector3(2.4, 5.0, 1.0), Vector3(58.0, 1.9, z), _stone_dark)
	_block(Vector3(3.4, 0.6, 5.2), Vector3(57.9, 3.7, -19.5), _stone_dark)
	_glow(Vector3(57.6, 2.2, -19.5), Color(1.0, 0.74, 0.44), 2.4, 5.0)
	pots([Vector3(58.2, 0, -18.2), Vector3(58.2, 0, -20.9), Vector3(55.2, RAFTERS, -53.6), Vector3(54.3, RAFTERS, -53.8), Vector3(55.4, RAFTERS, -52.7)])
	# old masonry where a doorway was, badly bricked up: it will not stand a knock
	for row in 6:
		for k in 5:
			var w: float = 0.86
			var off: float = 0.43 if row % 2 == 1 else 0.0
			var z: float = -18.95 + k * w - off + 0.35
			if z < -19.0 or z > -15.1:
				continue
			_run_wall.append(_block(Vector3(0.74, 0.60, 0.82), Vector3(49.45 + 0.05 * sin(row * 3.0 + k), 0.31 + row * 0.62, z), _stone if (row + k) % 3 else _trim, false))
	var plug := StaticBody3D.new()
	plug.position = Vector3(49.45, 1.9, -17.05)
	var pcs := CollisionShape3D.new()
	var psh := BoxShape3D.new()
	psh.size = Vector3(0.8, 3.8, 4.0)
	pcs.shape = psh
	plug.add_child(pcs)
	_root.add_child(plug)
	_run_wall.append(plug)
	_block(Vector3(1.3, 0.3, 4.4), Vector3(49.5, 3.62, -17.05), _gold, false)
	slag = SlagBall.new()
	slag.head = Vector3(53.0, RAFTERS, -52.0)
	slag.foot = foot
	_root.add_child(slag)
	var clinker := Mats.toon(Color(0.24, 0.17, 0.16), {"outline": 0.02, "grain": 0.6, "grain_scale": 1.8})
	_part(slag.body(), MeshKit.blob(77, 0.12, 2.2), clinker, Vector3.ZERO, Vector3.ONE * SlagBall.R)
	for k in 26:
		var y: float = 1.0 - 2.0 * (k + 0.5) / 26.0
		var rr: float = sqrt(1.0 - y * y)
		var o := Vector3(cos(k * 2.4) * rr, y, sin(k * 2.4) * rr)
		_part(slag.body(), MeshKit.blob(k % 5 + 80, 0.35, 2.0), _lava if k % 2 == 0 else clinker, o * SlagBall.R * 0.93, Vector3.ONE * (0.20 + 0.14 * absf(sin(k * 1.9))))
	var hot := OmniLight3D.new()
	hot.light_color = Color(1.0, 0.45, 0.15)
	hot.light_energy = 3.4
	hot.omni_range = 9.0
	slag.add_child(hot)
	slag.landed.connect(_on_slag)
	_rise(_rect(49.5, 59, -13.5, -55), Vector3(45.6, RAFTERS + 0.3, -49.5), -2.0, 20.0)
	_when(_rect(50, 56, -14, -44.4), _loose, 4.0, 20.0)
	_own_stone()


func _loose() -> void:
	if done("run") or _run_state != 0:
		return
	_run_state = 1
	_set_door(_door_run, false)            # (no going back to stand in the doorway while it passes)
	Sfx.play("stone", 0.0, 0.42)
	GameState.show_message("Something very heavy, a long way up behind you, has just made up its mind.")
	GameState.show_message("Flick: \"Oh no. Oh NO. Run. RUN! And when you get to the bottom go SIDEWAYS! There's a hole in the wall - it can't follow you in there!\"")
	slag.start()


func _tick_run() -> void:
	if _run_state != 1:
		return
	var still: Array = []
	for e: Array in _run_blocks:
		var b: StaticBody3D = e[0]
		if slag.global_position.z > float(e[1]) - SlagBall.R:
			WorldBreak.burst(self, b.global_position, Basis.IDENTITY, _rubble(9, 2.6), _stone, slag.global_position, Color(0.70, 0.58, 0.46), {"speed": 3.4, "up": 4.2, "dust": 2.0})
			Sfx.play("shatter", -3.0, 0.55)
			b.queue_free()
		else:
			still.append(e)
	_run_blocks = still


func _rubble(n: int, wide: float) -> Array:
	var out: Array = []
	for k in n:
		out.append([WorldProps.mesh("sanctum_rubble%d" % (k % 3), func() -> Mesh: return MeshKit.round_box(Vector3(0.42, 0.30, 0.36), 0.07, 0.08, k % 3 + 5)), Vector3(lerpf(-wide, wide, (k + 0.5) / n), 0.15 * (k % 3), 0.1 * sin(k * 2.0))])
	return out


func _on_slag() -> void:
	_run_state = 2
	_move_door(_door_run, true)
	slag.visible = false
	Sfx.play("stone", 2.0, 0.4)
	Sfx.play("shatter", 0.0, 0.4)
	Sfx.play("hit", 2.0, 0.35)
	WorldBreak.burst(self, slag.global_position, Basis.IDENTITY, _rubble(16, 1.2), Mats.toon(Color(0.24, 0.17, 0.16), {"outline": 0.01}), slag.global_position - Vector3(0, 0, 2), Color(0.6, 0.45, 0.36), {"speed": 4.6, "up": 5.0, "dust": 2.6})
	_open_run_wall(false)
	mark("run")
	GameState.show_message("It bursts against the end wall like a dropped plate. The whole passage jumps - and in the west side a piece of bad old brickwork thinks it over, and falls down.")
	GameState.show_message("Flick: \"...We MEANT to do that.\"")


func _open_run_wall(at_once: bool) -> void:
	for b: Node3D in _run_wall:
		if at_once:
			b.queue_free()
		elif b is MeshInstance3D:
			var tw := create_tween()
			tw.tween_property(b, "position", b.position + Vector3(-1.0 - randf() * 1.6, -b.position.y + 0.12, randf_range(-0.7, 0.7)), 0.32 + 0.10 * b.position.y).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(b, "rotation", Vector3(randf() * 3.0, randf(), randf() * 3.0), 0.5)
			tw.tween_interval(1.6)
			tw.tween_property(b, "scale", Vector3.ONE * 0.01, 0.4)
			tw.tween_callback(b.queue_free)
		else:
			b.queue_free()
	if at_once:
		for e: Array in _run_blocks:
			(e[0] as Node).queue_free()
		_run_blocks.clear()
	_run_wall.clear()


# ------------------------------------------------------------------ 5e. the coffer court

## A block of stone in a groove. She walks against it, and after a moment it goes: along the groove, either way.
class Coffer extends AnimatableBody3D:
	signal home
	const HALF := 0.85
	const TALL := 1.4
	const PACE := 1.75
	var path: Array[Vector3] = []
	var s := 0.0                      # how far along the groove it is
	var there := false
	var _lean := 0.0
	var _grind := 0.0
	var _dust: CPUParticles3D

	func _init(points: Array[Vector3]) -> void:
		path = points
		position = path[0]
		sync_to_physics = false
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(HALF * 2.0, TALL, HALF * 2.0)
		cs.shape = sh
		cs.position.y = TALL * 0.5
		add_child(cs)
		_dust = FoeKit.motes(Color(0.72, 0.64, 0.52, 0.8), 26, 0.9, 0.16, 0.8)
		_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_dust.emission_box_extents = Vector3(HALF, 0.04, HALF)
		_dust.emitting = false
		add_child(_dust)

	func long() -> float:
		var d := 0.0
		for i in path.size() - 1:
			d += path[i].distance_to(path[i + 1])
		return d

	func at(d: float) -> Vector3:
		for i in path.size() - 1:
			var l: float = path[i].distance_to(path[i + 1])
			if d <= l:
				return path[i].lerp(path[i + 1], d / l)
			d -= l
		return path[path.size() - 1]

	func settle() -> void:
		s = long()
		position = at(s)
		there = true

	func _physics_process(delta: float) -> void:
		_dust.emitting = false
		if there or GameState.message_text != "":
			return
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		if ember == null or ember.frozen or not ember.is_on_floor():
			_lean = 0.0
			return
		var off: Vector3 = global_position - ember.global_position
		if absf(off.y) > 0.4 or Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() < 0.4:
			_lean = 0.0
			return
		var way := Vector3(signf(off.x), 0, 0) if absf(off.x) > absf(off.z) else Vector3(0, 0, signf(off.z))
		var gap: float = maxf(absf(off.x), absf(off.z)) - HALF
		var aside: float = minf(absf(off.x), absf(off.z))
		if gap > 0.78 or aside > HALF or ember.global_basis.z.dot(way) < 0.7:
			_lean = 0.0
			return
		var here: Vector3 = at(s)
		var step: float = 0.0
		for sign_: float in [1.0, -1.0]:
			var next: float = clampf(s + sign_ * 0.05, 0.0, long())
			if next != s and (at(next) - here).normalized().dot(way) > 0.9:
				step = sign_
		if step == 0.0:
			_lean = 0.0
			return
		ember.pushing = way                   # (hands on it, and her weight behind them)
		_lean += delta
		if _lean < 0.22:
			return
		# it starts heavy, and then it goes
		s = clampf(s + step * PACE * smoothstep(0.15, 0.7, _lean) * delta, 0.0, long())
		position = at(s)
		# an arm's length from it, and no quicker than it goes
		var stand: Vector3 = position - way * (HALF + 0.62)
		var off_by: float = (stand - ember.global_position).dot(way)
		ember.global_position += way * clampf(off_by, -4.0 * delta - 0.1, 4.0 * delta)
		ember.velocity -= way * maxf(0.0, ember.velocity.dot(way) - PACE)
		_dust.emitting = true
		_dust.position = way * HALF + Vector3(0, 0.08, 0)
		_grind -= delta
		if _grind <= 0.0:
			_grind = 0.32
			Sfx.play("stone", -9.0, randf_range(0.72, 0.88))
		if s >= long() - 0.02:
			settle()
			Sfx.play("hit", -3.0, 0.5)
			Sfx.play("stone", -3.0, 0.6)
			home.emit()


func _build_coffer() -> void:
	_own_stone(Color(0.70, 0.62, 0.44), Color(0.46, 0.44, 0.32), Color(0.78, 0.66, 0.46))
	banner_color = Color(0.62, 0.36, 0.12)
	var tall := 5.7
	# a Z of a court under the censer walk: two of its corners were filled in long ago
	_floor(32.0, 49.0, -15.0, -41.0, 0.0, 1.0)
	_wall(-42.0, -14.0, 48.0, false, tall, tall + 0.6)
	_wall(-42.0, -19.05, 48.0, false, 0.0, tall)
	_wall(-15.05, -14.0, 48.0, false, 0.0, tall)
	_wall(-19.05, -15.05, 48.0, false, 3.6, tall)
	_floor(48.4, 50.2, -15.05, -19.05, -0.02, 0.98, _stone_dark)
	_wall(31.0, 49.0, -14.5, true, 0.0, tall)
	_wall(31.0, 49.0, -41.5, true, 0.0, tall)
	_wall(-36.0, -14.0, 32.0, false, 0.0, tall)
	_wall(-42.0, -40.0, 32.0, false, 0.0, tall)
	_wall(-40.0, -36.0, 32.0, false, 0.0, 1.8)
	_block(Vector3(17.6, 0.5, 28.0), Vector3(40.0, tall + 0.2, -28.0), _stone_dark, false)
	_block(Vector3(5.0, tall, 6.0), Vector3(45.0, tall * 0.5, -38.0), _stone_dark)
	_block(Vector3(5.0, tall, 6.0), Vector3(35.0, tall * 0.5, -18.0), _stone_dark)
	# beams across, on short fat pillars
	for z: float in [-18.6, -24.4, -30.4, -36.6]:
		_block(Vector3(16.0, 0.55, 0.62), Vector3(40.0, tall - 0.25, z), _trim, false)
	for q: Vector3 in [Vector3(39.6, 0, -20.0), Vector3(44.6, 0, -33.2), Vector3(39.9, 0, -39.4)]:
		var b := StaticBody3D.new()
		b.position = q
		_part(b, MeshKit.column([[0.0, 0.80, 0.80], [0.4, 0.62, 0.62], [tall - 1.0, 0.54, 0.54], [tall - 0.5, 0.86, 0.86]], 9), _stone, Vector3.ZERO)
		WorldProps.cyl(b, 0.62, tall)
		_root.add_child(b)
	# the shelf with the way out on it: more than she can jump, with a block or without - but not from ON a block
	_floor(32.5, 35.0, -35.4, -41.0, 2.9, 2.9, _trim)
	_block(Vector3(0.2, 0.14, 5.6), Vector3(34.95, 2.87, -38.2), _gold, false)
	# the groove
	var pts: Array[Vector3] = [Vector3(42.4, 0, -28.6), Vector3(36.0, 0, -28.6), Vector3(36.0, 0, -37.6)]
	var worn := Mats.toon(Color(0.30, 0.21, 0.17), {"outline": 0.0, "grain": 0.5, "grain_scale": 3.0})
	for i in 2:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var mid: Vector3 = (a + b) * 0.5
		for side: float in [-1.0, 1.0]:
			if i == 0:
				_block(Vector3(a.distance_to(b) + 2.3, 0.05, 0.16), mid + Vector3(0, 0.012, side * 1.02), worn, false)
			else:
				_block(Vector3(0.16, 0.05, a.distance_to(b) + 2.3), mid + Vector3(side * 1.02, 0.014, 0), worn, false)
	coffer = Coffer.new(pts)
	_root.add_child(coffer)
	_part(coffer, MeshKit.round_box(Vector3(1.66, 1.28, 1.66), 0.07, 0.04, 9), _stone, Vector3(0, 0.66, 0))
	_part(coffer, MeshKit.round_box(Vector3(1.74, 0.16, 1.74), 0.05, 0.02, 4), _trim, Vector3(0, 1.32, 0))
	_part(coffer, MeshKit.round_box(Vector3(1.74, 0.18, 1.74), 0.05, 0.02, 3), _trim, Vector3(0, 0.09, 0))
	for k in 4:
		var a: float = PI * 0.5 * k
		var face := Node3D.new()
		face.rotation.y = a
		coffer.add_child(face)
		_part(face, MeshKit.ring(0.34, 0.34, Vector2(0.05, 0.03), 22), _gold, Vector3(0, 0.70, 0.84)).rotation.x = PI * 0.5
		for w: float in [-1.0, 1.0]:
			for j in 3:
				_part(face, MeshKit.tube(MeshKit.bezier(Vector3(w * 0.36, 0.70, 0.84), Vector3(w * 0.48, 0.74 + j * 0.04, 0.85), Vector3(w * 0.60, 0.88 - j * 0.10, 0.85), Vector3(w * (0.74 - j * 0.05), 0.98 - j * 0.20, 0.84), 6), MeshKit.taper(7, Vector2(0.014, 0.014), Vector2(0.02, 0.05), 0.5), 6, Vector3.BACK), _gold, Vector3.ZERO)
	coffer.home.connect(func() -> void:
		mark("coffer")
		GameState.show_message("The block goes home against the shelf with a sound like a full stop."))
	_tablet(Vector3(46.6, 0, -23.6), -PI * 0.5, "Read the plaque", COFFER_TEXT)
	for q: Vector3 in [Vector3(47.2, 3.0, -21.2), Vector3(47.2, 3.0, -29.4), Vector3(38.2, 3.0, -15.3), Vector3(33.0, 3.0, -23.6), Vector3(33.0, 3.0, -32.6), Vector3(41.0, 3.0, -40.7)]:
		_torch(q)
	for q: Vector3 in [Vector3(42.0, 4.4, -20.0), Vector3(38.0, 4.4, -28.0), Vector3(38.0, 4.4, -37.0)]:
		_glow(q, Color(1.0, 0.70, 0.42), 1.8, 9.0)
	pots([Vector3(46.8, 0, -31.0), Vector3(46.9, 0, -34.2), Vector3(33.4, 0, -22.0), Vector3(41.6, 0, -40.4)])
	# out by the shelf to the second lock
	_passage(27.4, 32.6, -36.0, -40.0, 2.9, true, 2.9)
	_rise(_rect(32, 49, -14, -41.5), Vector3(48.0, 0.3, -17.0), -1.0, 5.6)
	_when(_rect(32, 47, -15, -41), func() -> void:
		_foe("cinderling", Vector3(38.5, 0.3, -24.0))
		_foe("cinderling", Vector3(41.0, 0.3, -35.0))
		GameState.show_message("Flick: \"There's the way out. Up there. On the shelf. Whoever built this had a very long ladder, or a very clever block.\""), -1.0, 2.0)
	_own_stone()


func _tick_east() -> void:
	_tick_run()
	_tick_walk()
