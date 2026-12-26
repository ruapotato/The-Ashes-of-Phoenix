class_name PyreMine
extends Dungeon
## Number Two: the old workings under Cinderford. Optional, one idea: BLUE AIR BURNS. Firedamp gathers here and there; a
## flame in it opens walls, if she is standing well away, and stings if she is not.
##
##   1 the lamp room        in by the adit                       (0, 0)
##   2 NO NAKED FLAME       the first blue air, by the first fall of rock: shoot it from across the room        (0, -21)
##   3 the breathing crack  it comes in puffs and drifts the length of the room; a candle spoils it: snuff the candle (24, -21)
##   4 the air doors        three flaps with levers: shut it off from the lamp, let it go to the rock           (22, -49)
##   5 the snap cabin       off the air doors, where the blue air came from: Amos's dinner, and his tally       (4, -49)
##   6 the big room         the Knocker (pyre_mole.gd)                                                             (4, -70)
##   7 the pay office       two ember shards, sixty sunstones, and the cage up to Cinderford                    (-21, -70)
##
## Kept (dng_mine): a, b, c (falls of rock blown down), candle, mole, c1, c2, c3 - and py_shaft (the cage works from
## above), py_tally, py_mole in GameState.flags. Needs sword and wand; nothing else.

const K := preload("res://scripts/world/pyre_kit.gd")
const CELL := 0.7
const X0 := -30.0
const X1 := 37.0
const Z0 := -85.0
const Z1 := 9.5

## The hollows: from, to, radius, height.
const HOLLOWS: Array = [
	[Vector2(0, 0), Vector2(0, 0.5), 5.8, 5.0], [Vector2(0, -4), Vector2(0, -16), 2.1, 3.5], [Vector2(-0.5, -21), Vector2(0.5, -21), 7.0, 5.6],
	[Vector2(5, -21), Vector2(18, -21), 2.1, 3.5], [Vector2(24, -26.5), Vector2(24, -16.5), 6.2, 6.0], [Vector2(24, -30), Vector2(23, -44), 2.1, 3.5],
	[Vector2(21.5, -49), Vector2(22.5, -49), 7.2, 6.0], [Vector2(16, -49), Vector2(6, -49), 1.9, 3.3], [Vector2(3.5, -49), Vector2(4.0, -48.6), 3.8, 4.0], [Vector2(27, -49), Vector2(32.0, -49), 1.9, 3.4],
	[Vector2(22, -54), Vector2(22, -66), 2.1, 3.5], [Vector2(22, -66), Vector2(12, -70), 2.2, 3.6], [Vector2(3.5, -70), Vector2(4.5, -70), 11.0, 8.0],
	[Vector2(-5, -70), Vector2(-18, -70), 2.1, 3.5], [Vector2(-21, -70), Vector2(-20.5, -70), 5.2, 4.8]]

static var by_shaft := false             # how she came out (MountPyre.spawn_for asks)
static var enter_by_shaft := false       # how she is going in

static var _nz: FastNoiseLite


## Firedamp: a patch of blue air. Any flame that touches it sets it off.
class Gas extends Node3D:
	signal blown(at: Vector3)

	var r := 1.7
	var amount := 0.0
	var want := 1.0                      # what it is filling to
	var fill := 0.5                      # how fast
	var stays := false                   # a store that fills again by itself
	var again := 3.5
	var _wait := 0.0
	var _fog: CPUParticles3D
	var _light: OmniLight3D
	var mine: PyreMine

	func _init(m: PyreMine, radius: float = 1.7) -> void:
		mine = m
		r = radius
		add_to_group("flare_target")
		add_to_group("py_gas")
		_fog = K.motes(Color(0.16, 0.36, 1.0), 44, 0.35, 1.5, 2.2)
		_fog.gravity = Vector3(0, 0.12, 0)
		_fog.emission_sphere_radius = r * 0.72
		_fog.spread = 180.0
		var g := Gradient.new()
		g.set_color(0, Color(0.10, 0.28, 0.95, 0.0))
		g.add_point(0.35, Color(0.12, 0.34, 1.0, 0.30))
		g.set_color(2, Color(0.25, 0.60, 1.0, 0.0))
		_fog.color_ramp = g
		_fog.local_coords = false
		add_child(_fog)
		_light = OmniLight3D.new()
		_light.light_color = Color(0.35, 0.62, 1.0)
		_light.omni_range = r * 3.4
		_light.light_energy = 0.0
		add_child(_light)

	func there() -> bool:
		return amount > 0.55

	func on_flare(at: Vector3) -> void:
		# a burst from the wand reaches about four metres
		if there() and at.distance_to(global_position) < r + 1.2:
			explode()
		elif there():
			var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
			if ember != null and at.distance_to(ember.global_position) < 0.6 and at.distance_to(global_position) < r + 3.6:
				explode()

	func explode() -> void:
		if amount <= 0.0:
			return
		amount = 0.0
		_wait = again
		var at: Vector3 = global_position
		Sfx.play("flare", 0.0, 0.5)
		Sfx.play("stone", -2.0, 0.6)
		FoeKit.puff_in(mine, at, Color(0.45, 0.75, 1.0), 40, 7.0, 0.8)
		FoeKit.puff_in(mine, at, Color(1.0, 0.62, 0.25), 50, 5.0, 0.9)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.75, 0.5)
		l.light_energy = 12.0
		l.omni_range = 16.0
		mine.add_child(l)
		l.global_position = at
		var tw := l.create_tween()
		tw.tween_property(l, "light_energy", 0.0, 0.6)
		tw.tween_callback(l.queue_free)
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		if ember != null and ember.global_position.distance_to(Vector3(at.x, ember.global_position.y, at.z)) < r + 1.5:
			ember.hurt(1, at)
			mine.singed()
		blown.emit(at)

	func _physics_process(delta: float) -> void:
		if _wait > 0.0:
			_wait -= delta
		else:
			amount = move_toward(amount, want, fill * delta)
		K.wake(_fog, amount > 0.25)
		_light.light_energy = 1.5 * amount
		if not there():
			return
		# a bolt going through it
		var ember := get_tree().get_first_node_in_group("player") as Node3D
		if ember != null:
			for c in ember.get_parent().get_children():
				if c is FireBolt and (c as Node3D).global_position.distance_to(global_position) < r:
					c.queue_free()
					explode()
					return


## A fall of rock across a passage.
class Fall extends StaticBody3D:
	var id := ""
	var down := false

	func _init(p_id: String, wide: float, tall: float) -> void:
		id = p_id
		for k in 19:
			var row: int = k / 5
			var x: float = ((k % 5) - 2.0 + 0.5 * (row % 2)) * wide * 0.23
			var s: float = 0.62 - 0.05 * row
			WorldProps.part(self, PyreKit._stone_mesh(k), PyreKit.mat("rock" if k % 4 else "rock_red"), Vector3(x, 0.35 + row * tall * 0.27, 0.42 * sin(k * 2.1) - 0.12 * row), Vector3.ONE * s, Vector3(k, k * 1.7, 0))
		PyreKit.beam(self, Vector3(-wide * 0.42, 0.1, 0.8), Vector3(wide * 0.2, tall * 0.8, 0.55), 0.13)
		PyreKit.beam(self, Vector3(wide * 0.45, 0.0, 0.7), Vector3(wide * 0.05, tall * 0.55, 0.75), 0.11)
		WorldProps.bake(self)
		WorldProps.collider(self, Vector3(wide, tall + 0.6, 1.5), Vector3(0, tall * 0.5, 0))

	func blow(quiet: bool = false) -> void:
		if down:
			return
		down = true
		if quiet:
			queue_free()
			return
		collision_layer = 0
		Sfx.play("shatter", -2.0, 0.5)
		FoeKit.puff_in(get_parent(), global_position + Vector3(0, 1.4, 0), Color(0.46, 0.40, 0.38), 60, 5.0, 1.0)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3(1.15, 0.06, 1.3), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)


## An air door: a leather-hung flap in a frame, worked by a lever on a post.
class Flap extends Node3D:
	var open := false
	var leaf: Node3D
	var lever: Node3D
	var shape: CollisionShape3D

	func _init(is_open: bool, wide: float, tall: float) -> void:
		open = is_open
		for sx: float in [-1.0, 1.0]:
			PyreKit.baulk(self, Vector3(sx * wide * 0.5, -0.1, 0), Vector3(sx * wide * 0.5, tall + 0.1, 0.001), 0.3, 0.3)
		PyreKit.baulk(self, Vector3(-wide * 0.5 - 0.3, tall + 0.1, 0), Vector3(wide * 0.5 + 0.3, tall + 0.1, 0), 0.32, 0.32)
		leaf = Node3D.new()
		leaf.position = Vector3(0, tall - 0.05, 0)
		add_child(leaf)
		for k in 6:
			WorldProps.box(leaf, Vector3(wide / 6.0 - 0.03, tall - 0.12, 0.09), Vector3((k - 2.5) * wide / 6.0 * 0.96, -tall * 0.5, 0), PyreKit.mat("grey_timber" if k % 3 else "timber"), Vector3.ZERO, false, 0.02)
		for y: float in [-0.45, -tall + 0.5]:
			WorldProps.box(leaf, Vector3(wide - 0.3, 0.16, 0.15), Vector3(0, y, 0), PyreKit.mat("iron"), Vector3.ZERO, false, 0.01)
		WorldProps.bake(leaf)
		var body := StaticBody3D.new()
		add_child(body)
		shape = WorldProps.collider(body, Vector3(wide, tall, 0.2), Vector3(0, tall * 0.5, 0))
		_show(false)

	func _show(glide: bool) -> void:
		shape.set_deferred("disabled", open)
		var a: float = -1.45 if open else 0.0
		var b: float = 0.7 if open else -0.7
		if glide:
			Sfx.play("stone", -7.0, 1.3)
			create_tween().tween_property(leaf, "rotation:x", a, 0.5).set_trans(Tween.TRANS_BACK)
			create_tween().tween_property(lever, "rotation:x", b, 0.3)
		else:
			leaf.rotation.x = a
			if lever != null:
				lever.rotation.x = b

	func add_lever(at: Vector3, prompt: String, done: Callable) -> void:
		var post := Node3D.new()
		post.position = at
		add_child(post)
		PyreKit.beam(post, Vector3(0, -0.1, 0), Vector3(0, 0.95, 0), 0.10)
		lever = Node3D.new()
		lever.position = Vector3(0, 0.9, 0)
		post.add_child(lever)
		PyreKit.beam(lever, Vector3.ZERO, Vector3(0, 0.75, 0), 0.035, "iron")
		WorldProps.part(lever, WorldProps.ball(), PyreKit.mat("red_paint"), Vector3(0, 0.78, 0), Vector3.ONE * 0.09)
		lever.rotation.x = 0.7 if open else -0.7
		var it := Interactable.new(prompt, 1.7, func() -> void:
			open = not open
			_show(true)
			done.call())
		it.position = Vector3(0, 1.0, 0)
		post.add_child(it)


var falls_: Dictionary = {}              # id -> Fall
var gas_a: Gas
var puffs: Gas                           # the one that goes down the long room
var store: Gas                           # behind the west flap
var loose: Gas                           # what the west flap lets out
var candle_lit := true
var flap_w: Flap
var flap_n: Flap
var flap_e: Flap
var mole: PyreMole
var cracks: Array = []                   # the big room's three: [Gas, phase]
var tally_it: Interactable
var spots: Dictionary = {}
var _candle: Node3D
var _candle_it: Interactable
var _puff_t := 0.0
var _loose_to := ""
var _said: Dictionary = {}
var _singe := 0
var _tally_node: Node3D
var _t := 0.0


func _init() -> void:
	dungeon_id = "mine"
	setup(272, Color(0.36, 0.31, 0.30), Color(0.24, 0.21, 0.22), Color(0.40, 0.32, 0.27))
	set_meta("music", "forge")
	kill_y = -8.0
	_dig()
	_props()
	_lamp_room()
	_no_flame()
	_breathing()
	_air_doors()
	_cabin()
	_big_room()
	_pay_office()
	WorldProps.merge_static(self, [], 0, -1, 24.0)


# ---------------------------------------------------------------- the hole itself

static func inside(p: Vector2) -> Array:
	var d := -9.0
	var up := 0.0
	var wob: float = _nz.get_noise_2d(p.x * 3.0, p.y * 3.0) * 0.9
	for h: Array in HOLLOWS:
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, h[0], h[1])
		var e: float = float(h[2]) - p.distance_to(q) + wob * (0.9 if float(h[2]) > 3.0 else 0.35)
		d = maxf(d, e)
		if e > 0.0:
			var k: float = clampf(e / (1.3 if float(h[2]) < 3.0 else 2.6), 0.0, 1.0)
			up = maxf(up, float(h[3]) * (1.0 - pow(1.0 - k, 2.6)))
	return [d, up if d > 0.0 else d * 1.6]


func _dig() -> void:
	if _nz == null:
		_nz = FastNoiseLite.new()
		_nz.seed = 22
		_nz.frequency = 0.07
	var nx: int = int((X1 - X0) / CELL) + 1
	var nz: int = int((Z1 - Z0) / CELL) + 1
	var dist := PackedFloat32Array()
	var fv := PackedVector3Array()
	var cv := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	for j in nz:
		for i in nx:
			var p := Vector2(X0 + i * CELL, Z0 + j * CELL)
			var e: Array = inside(p)
			dist.append(e[0])
			var low: float = _nz.get_noise_2d(p.x * 5.0, p.y * 5.0) * 0.07
			fv.append(Vector3(p.x, low, p.y))
			# the roof is hacked, not poured
			var hack: float = _nz.get_noise_3d(p.x * 9.0, float(e[1]) * 7.0, p.y * 9.0) * 0.75 * clampf(float(e[1]) * 0.5, 0.0, 1.0)
			var side := Vector3(_nz.get_noise_2d(p.x * 11.0, p.y * 11.0 + 60.0), 0, _nz.get_noise_2d(p.x * 11.0 + 80.0, p.y * 11.0)) * 0.5
			cv.append(Vector3(p.x, float(e[1]) + hack, p.y) + side)
			uv.append(Vector2(i, j))
			col.append(Color(0.30 * smoothstep(0.6, 2.0, float(e[0])), 0.0, 0.25, 0.0))
	var fi := PackedInt32Array()
	var ci := PackedInt32Array()
	for j2 in nz - 1:
		for i2 in nx - 1:
			var a: int = j2 * nx + i2
			if maxf(maxf(dist[a], dist[a + 1]), maxf(dist[a + nx], dist[a + nx + 1])) < -0.5:
				continue
			fi.append_array(PackedInt32Array([a, a + 1, a + nx, a + 1, a + nx + 1, a + nx]))
			ci.append_array(PackedInt32Array([a, a + nx, a + 1, a + 1, a + nx, a + nx + 1]))
	var body := StaticBody3D.new()
	body.set_meta("nobake", true)
	add_child(body)
	for e2: Array in [[fv, fi, K._rock({"tint": Color(0.80, 0.86, 0.92), "heat": 0.0})], [cv, ci, K.mat("mine")]]:
		var mesh: ArrayMesh = MeshKit.build(e2[0], uv, e2[1], col)
		WorldProps.part(body, mesh, e2[2])
		var cs := CollisionShape3D.new()
		var sh: ConcavePolygonShape3D = mesh.create_trimesh_shape()
		sh.backface_collision = true
		cs.shape = sh
		body.add_child(cs)


## A miner's lamp hung from a prop. (They are shut in gauze: they do not set off anything.)
func _lamp(at: Vector3, reach: float = 9.0, energy: float = 2.2) -> void:
	var b := WorldProps.body(self, at)
	K.beam(b, Vector3(0, 0.34, 0), Vector3(0, 0.75, 0), 0.012, "iron")
	WorldProps.part(b, WorldProps.mesh("py_lamp", func() -> Mesh: return CanyonKit.lathe([[-0.17, 0.02], [-0.17, 0.12], [-0.12, 0.125], [-0.12, 0.09]], 10)), K.mat("brass"))
	WorldProps.part(b, WorldProps.mesh("py_lamptop", func() -> Mesh: return MeshKit.column([[0.12, 0.13, 0.13], [0.16, 0.12, 0.12], [0.27, 0.04, 0.04], [0.34, 0.02, 0.02]], 10)), K.mat("brass"))
	WorldProps.part(b, WorldProps.mesh("py_lampglass", func() -> Mesh: return MeshKit.column([[-0.12, 0.075, 0.075], [-0.02, 0.09, 0.09], [0.12, 0.06, 0.06]], 9)), K.mat("glow"))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.80, 0.58)
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.position.y = -0.15
	b.add_child(l)


## A set of props and a bar across a passage.
func _set_of(at: Vector2, way: Vector2, wide: float, tall: float, lamp: bool = false) -> void:
	var b := WorldProps.body(self, Vector3(at.x, 0, at.y), atan2(way.x, way.y))
	for sx: float in [-1.0, 1.0]:
		K.beam(b, Vector3(sx * wide, -0.2, 0), Vector3(sx * wide * 0.9, tall, 0), 0.15, "timber" if K.rnd(at.x + at.y + sx) > 0.3 else "grey_timber", true)
	K.beam(b, Vector3(-wide - 0.15, tall + 0.08, 0), Vector3(wide + 0.15, tall + 0.05 + 0.1 * sin(at.y), 0), 0.17)
	if lamp:
		_lamp(Vector3(at.x, tall - 0.85, at.y) + Vector3(way.y, 0, -way.x) * wide * 0.55, 8.0, 1.8)


func _props() -> void:
	for e: Array in [[0, -7.5, 0, 1, true], [0, -11.0, 0, 1, false], [0, -14.0, 0, 1, false], [8.4, -21, 1, 0, false], [14.0, -21, 1, 0, true], [16.6, -21, 1, 0, false], [23.8, -38.0, 0, 1, true], [23.3, -41.0, 0, 1, false],
			[22, -61.5, 0, 1, true], [22, -64.5, 0, 1, false], [17.5, -67.9, 1, -0.4, false], [-11.8, -70, 1, 0, false], [-14.4, -70, 1, 0, true]]:
		_set_of(Vector2(e[0], e[1]), Vector2(e[2], e[3]).normalized(), 1.55, 2.72, e[4])
	var line := PackedVector3Array()
	for p: Vector2 in [Vector2(0, 4), Vector2(0, -4), Vector2(0, -12), Vector2(0, -18), Vector2(3, -21), Vector2(12, -21), Vector2(20, -21), Vector2(24, -26), Vector2(24, -34), Vector2(23.2, -42), Vector2(22, -48), Vector2(22, -56), Vector2(22, -64), Vector2(17, -68), Vector2(9, -70)]:
		line.append(Vector3(p.x, 0.03, p.y))
	var fine := PackedVector3Array()
	var ctl: Array[Vector3] = []
	ctl.assign(Array(line))
	fine = PyreLand.smooth(ctl, 0.85)
	K.track(self, fine)
	# loose rock along the feet of the walls, and seams of ore that catch the light
	for k in 90:
		var h: Array = HOLLOWS[k % HOLLOWS.size()]
		var a: float = k * 2.4
		var q: Vector2 = (h[0] as Vector2).lerp(h[1], K.rnd(k)) + Vector2(cos(a), sin(a)) * (float(h[2]) - 0.55)
		var d: float = inside(q)[0]
		if d < 0.1 or d > 1.1:
			continue
		WorldProps.part(self, K._stone_mesh(k), K.mat("rock_plain" if k % 3 else "coals_black"), Vector3(q.x, 0.08, q.y), Vector3.ONE * (0.16 + 0.26 * K.rnd(k * 3.0)), Vector3(k, a, 0))
	for e2: Array in [[Vector2(-5.2, -23), 0.6], [Vector2(28.8, -18), 2.6], [Vector2(18.4, -45), 5.4], [Vector2(12.0, -76), 2.2], [Vector2(-4.0, -77), 4.0], [Vector2(-24.6, -72.5), 4.6]]:
		var o := WorldProps.body(self, Vector3((e2[0] as Vector2).x, 0.1, (e2[0] as Vector2).y))
		for k2 in 6:
			var a2: float = k2 * 1.1 + float(e2[1])
			WorldProps.part(o, WorldProps.mesh("py_ore", func() -> Mesh: return MeshKit.gem(6, 0.5, 1.3, 0.4, 0.3)), Mats.toon(Color(1.0, 0.60, 0.18), {"emission": Color(0.75, 0.30, 0.03), "spec": 0.9, "outline": 0.006}) if k2 % 2 == 0 else K.mat("rock_red"), Vector3(cos(a2) * 0.36, 0.12 + 0.12 * (k2 % 3), sin(a2) * 0.36), Vector3.ONE * (0.20 + 0.10 * (k2 % 3)), Vector3(cos(a2) * 0.6, a2, sin(a2) * 0.6))


func _notice(at: Vector3, yaw: float, prompt: String, text: Variant) -> void:
	var b := WorldProps.body(self, at, yaw)
	for sx: float in [-0.5, 0.5]:
		K.beam(b, Vector3(sx, -0.1, 0), Vector3(sx, 1.6, 0), 0.055)
	WorldProps.box(b, Vector3(1.3, 0.74, 0.06), Vector3(0, 1.25, 0.05), K.mat("grey_timber"), Vector3(-0.05, 0, 0.03), true, 0.03)
	for k in 4:
		WorldProps.box(b, Vector3(0.95 - (k % 3) * 0.2, 0.045, 0.012), Vector3(0, 1.46 - k * 0.14, 0.09), K.mat("chalk"), Vector3(-0.05, 0, 0.03), false, 0.0)
	WorldProps.plaque(b, Vector3(0, 1.0, 0.7), prompt, text, 2.0)


func _fall(id: String, at: Vector3, yaw: float) -> Fall:
	var f := Fall.new(id, 4.4, 3.0)
	f.position = at
	f.rotation.y = yaw
	add_child(f)
	falls_[id] = f
	return f


## Something went off at `at`: does it bring down a fall of rock?
func _bring_down(id: String, at: Vector3, reach: float) -> bool:
	if done(id) or not falls_.has(id):
		return false
	var f: Fall = falls_[id]
	if f.down or at.distance_to(f.global_position + Vector3(0, 1.4, 0)) > reach:
		return false
	f.blow()
	mark(id)
	return true


func tell(t: String) -> void:
	for c: String in t.split("\n---\n"):
		if c.strip_edges() != "":
			GameState.show_message(c)


func singed() -> void:
	_singe += 1
	if _singe == 1:
		get_tree().create_timer(0.6).timeout.connect(func() -> void: tell("Flick: \"AAH. My TAIL. Right. New rule. We set fire to things that are OVER THERE.\""))


# ---------------------------------------------------------------- 1: the lamp room

func _lamp_room() -> void:
	_lamp(Vector3(-3.0, 2.5, -1.0), 11.0, 2.6)
	_lamp(Vector3(3.2, 2.6, 1.2), 10.0, 2.2)
	zone(-7, 7, 8, -12, Vector3(0, 0.3, 2.6))
	# daylight, and the way back to it
	var day := StandardMaterial3D.new()
	day.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	day.albedo_color = Color(1.0, 0.90, 0.72)
	var arch := WorldProps.body(self, Vector3(0, 0, 5.6))
	WorldProps.part(arch, MeshKit.round_box(Vector3(2.7, 2.7, 0.08), 0.03), day, Vector3(0, 1.3, 0.25))
	WorldProps.collider(arch, Vector3(4.0, 4.0, 0.6), Vector3(0, 2.0, 0.6))
	for sx: float in [-1.0, 1.0]:
		K.baulk(arch, Vector3(sx * 1.5, -0.2, 0), Vector3(sx * 1.38, 2.75, 0.001), 0.34, 0.34)
	K.baulk(arch, Vector3(-1.9, 2.85, 0), Vector3(1.9, 2.9, 0), 0.36, 0.36)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.92, 0.78)
	l.light_energy = 2.4
	l.omni_range = 7.0
	l.position = Vector3(0, 1.8, 4.6)
	add_child(l)
	var out := Interactable.new("Go back out to the road", 1.5, func() -> void:
		by_shaft = false
		get_tree().call_group("main", "goto", "pyre"))
	out.position = Vector3(0, 1.0, 5.1)
	add_child(out)
	# a rack of lamps with nobody's name on them, a bench, a brush
	var r := WorldProps.body(self, Vector3(-4.6, 0, 0.6), PI * 0.5)
	for y: float in [0.7, 1.25, 1.8]:
		WorldProps.box(r, Vector3(2.4, 0.06, 0.34), Vector3(0, y, 0), K.mat("grey_timber"), Vector3.ZERO, false, 0.02)
		for k in 5:
			if (k + int(y * 10.0)) % 3 == 0:
				continue
			WorldProps.part(r, WorldProps.mesh("py_lamptop", func() -> Mesh: return MeshKit.column([[0.12, 0.13, 0.13], [0.16, 0.12, 0.12], [0.27, 0.04, 0.04], [0.34, 0.02, 0.02]], 10)), K.mat("brass"), Vector3(-0.95 + k * 0.47, y + 0.03, 0))
			WorldProps.part(r, MeshKit.column([[0.0, 0.11, 0.11], [0.14, 0.10, 0.10]], 10), K.mat("iron"), Vector3(-0.95 + k * 0.47, y + 0.03, 0))
	for sx2: float in [-1.2, 1.2]:
		K.beam(r, Vector3(sx2, 0, 0), Vector3(sx2, 2.05, 0), 0.06)
	WorldProps.collider(r, Vector3(2.5, 2.0, 0.45), Vector3(0, 1.0, 0))
	_notice(Vector3(3.0, 0, -2.6), -0.7, "Read the rules", "NUMBER TWO - RULES\n\n1. Take your tally.\n2. NO NAKED FLAME past the second set.\n3. If the air is BLUE, it is not air.\n4. Knock before entering. (This one has been added.)")
	pots([Vector3(3.9, 0, 2.6), Vector3(4.3, 0, 1.8), Vector3(-3.6, 0, 3.4)])


# ---------------------------------------------------------------- 2: no naked flame

func _no_flame() -> void:
	_lamp(Vector3(-4.0, 3.0, -23.0), 11.0, 2.4)
	_lamp(Vector3(1.0, 3.4, -16.8), 9.0, 1.8)
	zone(-8, 8, -13, -29, Vector3(0, 0.3, -16.6))
	_fall("a", Vector3(10.6, 0, -21), PI * 0.5)
	gas_a = Gas.new(self, 1.6)
	gas_a.position = Vector3(8.7, 1.5, -21)
	gas_a.amount = 1.0
	add_child(gas_a)
	gas_a.blown.connect(func(at: Vector3) -> void:
		if _bring_down("a", at, 4.0):
			gas_a.want = 0.0
			tell("Flick: \"It went BOOM! The blue stuff went BOOM! Can we do it again? Is there more? I want there to be more.\""))
	_notice(Vector3(-3.4, 0, -17.0), 0.55, "Read the notice", "NO NAKED FLAME.\n\nBLUE AIR lies about in the low places and the dead ends. It smells of nothing and it is very pleased to meet you.\nA flame will bring the wall down. Any wall. Including the one next to you.\n---\nIn pencil: \"From across the room it's a TREAT. - A., No. 17\"")
	for p: Vector2 in [Vector2(-3.6, -24.0), Vector2(1.5, -26.0)]:
		var c := Cinderling.new()
		c.position = Vector3(p.x, 0.12, p.y)
		add_child(c)
	pots([Vector3(-5.0, 0, -19.4), Vector3(-5.4, 0, -20.6)])
	K.tub(self, Vector3(-1.6, 0.05, -26.0), 1.2, true)


# ---------------------------------------------------------------- 3: the breathing crack

func _breathing() -> void:
	_lamp(Vector3(20.0, 3.4, -18.0), 11.0, 2.2)
	_lamp(Vector3(27.6, 3.2, -28.0), 11.0, 2.2)
	zone(17, 31, -9, -32, Vector3(20.6, 0.3, -21.0))
	var b := WorldProps.body(self, Vector3(24.0, 0, -11.6))
	for k in 7:
		var a: float = (k - 3) * 0.42
		WorldProps.part(b, K._stone_mesh(k), K.mat("coals_black"), Vector3(sin(a) * 1.25, 0.5 + cos(a) * 1.0, -0.2), Vector3(0.42, 0.42, 0.42), Vector3(k, a, a))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-0.15, 0.1, -0.25), Vector3(0.12, 0.8, -0.28), Vector3(-0.08, 1.5, -0.2)]), [Vector2(0.10, 0.03), Vector2(0.24, 0.04), Vector2(0.04, 0.02)], 7), Mats.toon(Color(0.05, 0.10, 0.22), {"emission": Color(0.10, 0.35, 0.95), "outline": 0.0}))
	_fall("b", Vector3(23.9, 0, -34.6), 0.0)
	puffs = Gas.new(self, 1.5)
	puffs.want = 0.0
	puffs.position = Vector3(24, 1.5, -13.2)
	add_child(puffs)
	puffs.blown.connect(func(at: Vector3) -> void:
		_puff_t = -1.6
		if _bring_down("b", at, 3.9):
			return
		if candle_lit and at.distance_to(_candle.global_position) < 3.4:
			_say_once("candle", "Flick: \"Oh! It was going so well! It just got to that candle and - \"\n---\nFlick: \"...Who leaves a CANDLE down here?\""))
	# somebody's candle, on somebody's keg
	_candle = Node3D.new()
	_candle.position = Vector3(25.3, 0, -23.4)
	add_child(_candle)
	var cb := WorldProps.body(self, Vector3(25.3, 0, -23.4))
	WorldProps.part(cb, WorldProps.mesh("barrel", func() -> Mesh: return MeshKit.column([[0.0, 0.30, 0.30], [0.4, 0.38, 0.38], [0.8, 0.30, 0.30]], 12)), K.mat("timber"))
	WorldProps.cyl(cb, 0.34, 0.8)
	WorldProps.part(cb, MeshKit.column([[0.0, 0.07, 0.07], [0.02, 0.06, 0.06], [0.03, 0.035, 0.035], [0.20, 0.03, 0.03]], 9), K.mat("chalk"), Vector3(0, 0.8, 0))
	var fl := WorldProps.part(_candle, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.06, 0), Vector3(0.005, 0.17, 0)]), [0.012, 0.032, 0.002], 7), WorldProps._fire_mat("flame"), Vector3(0, 1.02, 0))
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.4)
	l.light_energy = 1.3
	l.omni_range = 5.0
	l.position.y = 1.3
	_candle.add_child(l)
	_candle_it = Interactable.new("Snuff the candle", 1.8, _snuff)
	_candle_it.position = Vector3(0, 1.0, 0)
	_candle.add_child(_candle_it)
	_notice(Vector3(18.6, 0, -24.6), 1.9, "Read the slate", "THE LONG ROOM. The south crack breathes about every ten seconds. What comes out goes north with the draught.\n\nIt used to get as far as the end. Look, it's brought half the end down.\n---\nIt has not got to the end since SOMEBODY started having his dinner in here by candle-light, AMOS.")
	pots([Vector3(28.4, 0, -15.4), Vector3(28.9, 0, -16.6), Vector3(19.6, 0, -29.4)])


func _snuff() -> void:
	candle_lit = false
	_candle.visible = false
	_candle_it.enabled = false
	Sfx.play("pop", -8.0, 1.3)
	mark("candle")
	tell("You pinch it out. It has been burning for forty-four years, and does not appear to have got any shorter.\n---\nFlick: \"I'm not going to think about that one. I'm just not.\"")


func _say_once(id: String, t: String) -> void:
	if not _said.has(id):
		_said[id] = true
		get_tree().create_timer(0.8).timeout.connect(func() -> void: tell(t))


# ---------------------------------------------------------------- 4: the air doors

func _air_doors() -> void:
	_lamp(Vector3(19.0, 3.5, -46.0), 11.0, 2.3)
	_lamp(Vector3(25.4, 3.5, -53.0), 10.0, 2.0)
	zone(14, 30, -42, -57, Vector3(22.6, 0.3, -44.6))
	flap_w = Flap.new(false, 3.3, 2.75)
	flap_w.position = Vector3(13.6, 0, -49)
	flap_w.rotation.y = PI * 0.5
	add_child(flap_w)
	flap_w.add_lever(Vector3(-2.6, 0, 1.4), "Work the west door", _doors_moved)
	flap_n = Flap.new(false, 3.4, 2.75)
	flap_n.position = Vector3(22, 0, -56.6)
	add_child(flap_n)
	flap_n.add_lever(Vector3(2.7, 0, 1.6), "Work the north door", _doors_moved)
	flap_e = Flap.new(true, 3.3, 2.75)
	flap_e.position = Vector3(29.4, 0, -49)
	flap_e.rotation.y = -PI * 0.5
	add_child(flap_e)
	flap_e.add_lever(Vector3(-2.5, 0, 1.3), "Work the east door", _doors_moved)
	# the east dead-end: a naked lamp somebody left, burning
	var lb := WorldProps.body(self, Vector3(32.3, 0, -49))
	WorldProps.box(lb, Vector3(0.8, 0.8, 0.8), Vector3(0, 0.4, 0), K.mat("timber"), Vector3(0, 0.3, 0), true, 0.03)
	WorldProps.part(lb, CanyonKit.lathe([[0.0, 0.05], [0.0, 0.30], [0.12, 0.38], [0.14, 0.34], [0.06, 0.2]], 14), K.mat("iron"), Vector3(0, 0.8, 0))
	var flames := _flames(self, 0.42)
	flames.position = Vector3(32.3, 0.9, -49)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.25)
	l.light_energy = 2.2
	l.omni_range = 8.0
	l.position = Vector3(31.6, 1.7, -49)
	add_child(l)
	_fall("c", Vector3(22, 0, -59.4), 0.0)
	store = Gas.new(self, 1.7)
	store.position = Vector3(10.6, 1.5, -49)
	store.amount = 1.0
	store.again = 5.0
	add_child(store)
	loose = Gas.new(self, 1.5)
	loose.want = 0.0
	loose.position = Vector3(22, 1.6, -49)
	add_child(loose)
	loose.blown.connect(func(at: Vector3) -> void:
		var lamp: bool = _loose_to == "e"
		_loose_to = ""
		if _bring_down("c", at, 4.3):
			return
		if lamp:
			_say_once("lamp", "Flick: \"It went to the light. Everything goes to the light. I'd have gone to the light.\""))
	_notice(Vector3(25.8, 0, -45.6), -2.5, "Read the notice", "THE AIR DOORS\n\nAir comes in from the WEST and leaves by whatever is open.\nIf two doors are open it goes to the LAMP. It likes the lamp.\nIf nothing is open it stops in here, with you.")
	var h := FoeHuffer.new()
	h.position = Vector3(18.4, 0.1, -52.0)
	add_child(h)


## A door has been worked: if the west one is open, what is behind it comes out.
func _doors_moved() -> void:
	if flap_w.open and store.there() and _loose_to == "":
		store.amount = 0.0
		store._wait = 9.0
		loose.position = Vector3(12.6, 1.6, -49)
		loose.amount = 1.0
		loose.want = 1.0
		loose._wait = 0.0
		_loose_to = "m"
		_puffed = 0.0


var _puffed := 0.0


func _drift(delta: float) -> void:
	# the long room: out of the crack, away north, and gone
	if not done("b"):
		_puff_t += delta
		if _puff_t < 0.0:
			puffs.want = 0.0
			puffs.position = Vector3(24, 1.5, -13.2)
		elif _puff_t < 12.5:
			puffs.want = 1.0
			puffs.fill = 0.9
			var f: float = clampf((_puff_t - 1.2) / 8.4, 0.0, 1.0)
			puffs.position = Vector3(24.0 + 0.5 * sin(_puff_t * 0.9), 1.5 + 0.15 * sin(_puff_t * 1.7), lerpf(-13.2, -32.9, f))
			if candle_lit and puffs.there() and puffs.global_position.distance_to(_candle.global_position + Vector3(0, 1.0, 0)) < 2.15:
				puffs.explode()
		else:
			puffs.want = 0.0
			if puffs.amount <= 0.0:
				_puff_t = -1.0
	else:
		puffs.want = 0.0
	# the air doors
	if _loose_to == "":
		if loose.want > 0.0:
			loose.want = 0.0
		if flap_w.open and store.there() and not done("c"):
			_doors_moved()
		return
	_puffed += delta
	var goal := Vector3(22, 1.6, -49)
	if loose.position.x > 20.5 or _loose_to != "m":
		if _loose_to in ["m", "n", "e"]:
			_loose_to = "e" if flap_e.open else ("n" if flap_n.open else "m")
		goal = {"e": Vector3(31.6, 1.6, -49), "n": Vector3(22, 1.6, -57.6), "m": Vector3(22, 1.6, -49)}[_loose_to]
	loose.position = loose.position.move_toward(goal, 2.3 * delta)
	if _loose_to == "e" and loose.position.x > 30.6:
		loose.explode()
	elif _puffed > (17.0 if _loose_to == "n" else 9.0):
		loose.want = 0.0
		loose.amount = 0.0
		_loose_to = ""


# ---------------------------------------------------------------- 5: the snap cabin

func _cabin() -> void:
	zone(-1, 13, -44, -54, Vector3(6.2, 0.3, -49.0))
	_lamp(Vector3(3.0, 2.3, -51.2), 8.0, 1.8)
	var b := WorldProps.body(self, Vector3(2.2, 0, -49.4), 1.35)
	WorldProps.box(b, Vector3(1.9, 0.1, 0.5), Vector3(0, 0.48, 0), K.mat("grey_timber"), Vector3.ZERO, true, 0.03)
	for sx: float in [-0.75, 0.75]:
		WorldProps.box(b, Vector3(0.12, 0.46, 0.42), Vector3(sx, 0.23, 0), K.mat("timber"), Vector3.ZERO, false, 0.02)
	WorldProps.part(b, CanyonKit.lathe([[0.0, 0.02], [0.0, 0.16], [0.12, 0.17], [0.13, 0.15], [0.03, 0.13]], 14), K.mat("iron"), Vector3(-0.35, 0.53, 0))
	WorldProps.part(b, WorldProps.mesh("py_pasty", func() -> Mesh: return MeshKit.blob(17, 0.08, 1.6, 0.6)), K.mat("rock_red"), Vector3(-0.35, 0.60, 0), Vector3(0.10, 0.06, 0.14))
	WorldProps.part(b, CanyonKit.lathe([[0.0, 0.07], [0.22, 0.075], [0.27, 0.03], [0.33, 0.03]], 10), K.mat("tile_green"), Vector3(0.2, 0.53, 0.02))
	K.beam(b, Vector3(-0.9, 0, -0.55), Vector3(-0.85, 2.2, -0.6), 0.10)
	K.beam(b, Vector3(-0.86, 1.72, -0.52), Vector3(-0.84, 1.75, -0.38), 0.014, "iron")
	_tally_node = Node3D.new()
	_tally_node.position = Vector3(-0.85, 1.64, -0.38)
	b.add_child(_tally_node)
	b.set_meta("nobake", true)
	WorldProps.part(_tally_node, WorldProps.mesh("py_tally", func() -> Mesh: return MeshKit.column([[-0.012, 0.055, 0.055], [0.012, 0.055, 0.055]], 12)), K.mat("brass"), Vector3.ZERO, Vector3.ONE * 1.4, Vector3(PI * 0.5, 0, 0))
	tally_it = Interactable.new("Look at the nail", 2.0, _take_tally)
	tally_it.position = Vector3(-0.6, 1.0, 0.2)
	b.add_child(tally_it)
	if int(GameState.flags.get("py_tally", 0)) >= 2:
		_tally_node.visible = false
	spots["tally"] = Vector3(3.6, 0.2, -49.3)
	VillageBuild.kept_stone(self, "py_s_cabin", 20, Vector3(4.4, 0.1, -46.6))


func _take_tally() -> void:
	if int(GameState.flags.get("py_tally", 0)) >= 2:
		tell("A bench, a bottle of cold tea, and a pasty that has turned to stone. It was probably most of the way there already.")
		return
	var asked: bool = int(GameState.flags.get("py_tally", 0)) == 1
	GameState.flags["py_tally"] = 2
	_tally_node.visible = false
	Sfx.play("ring", -6.0, 1.5)
	tell("A brass tally on a nail, over somebody's dinner: No. 17.\n---\nScratched on the back: \"IF FOUND, I AM AT MY WEDDING.\"" + ("\n---\nFlick: \"That's the one! Forty-four years of overtime. They'll have to sell the town.\"" if asked else "\n---\nFlick: \"Somebody up top must be one short.\""))
	save_progress()


# ---------------------------------------------------------------- 6: the big room

func _big_room() -> void:
	for p: Vector3 in [Vector3(-2.6, 4.2, -64.0), Vector3(11.0, 4.2, -64.5), Vector3(4.0, 4.6, -79.0)]:
		_lamp(p, 14.0, 2.5)
	zone(-7, 15, -59, -82, Vector3(12.8, 0.3, -69.6))
	_fall("d", Vector3(-8.6, 0, -70), PI * 0.5)
	var k := 0
	for a: float in [0.5, 2.6, 4.7]:
		var at := Vector3(4.0 + cos(a) * 6.2, 0, -70.0 + sin(a) * 6.2)
		var b := WorldProps.body(self, at)
		for j in 8:
			var a2: float = TAU * j / 8.0
			WorldProps.part(b, K._stone_mesh(j), K.mat("coals_black"), Vector3(cos(a2) * 0.72, 0.03, sin(a2) * 0.72), Vector3.ONE * (0.17 + 0.05 * (j % 3)), Vector3(j, a2, 0))
		WorldProps.part(b, MeshKit.column([[0.0, 0.5, 0.42], [0.05, 0.42, 0.36]], 12), Mats.toon(Color(0.05, 0.10, 0.22), {"emission": Color(0.08, 0.28, 0.8), "outline": 0.0}))
		var g := Gas.new(self, 2.0)
		g.position = at + Vector3(0, 1.35, 0)
		g.want = 0.0
		g.fill = 0.8
		g.again = 2.0
		add_child(g)
		g.blown.connect(func(p2: Vector3) -> void: mole.blast(p2, 2.0))
		cracks.append([g, k * 3.6])
		k += 1
	mole = PyreMole.new()
	mole.position = Vector3(3.0, 0.02, -70.0)
	mole.home = mole.position
	add_child(mole)
	mole.leave_by(Vector3(-8.6, 0, -70))
	mole.beaten.connect(_mole_gone)


func _mole_gone() -> void:
	GameState.flags["py_mole"] = true
	if falls_.has("d") and is_instance_valid(falls_["d"]):
		(falls_["d"] as Fall).blow()
	mark("mole")
	tell("There is a noise like a wall being offended, and then there is not a wall there.\n---\nFar off, getting further: knock. Knock. Knock. It sounds as if it is looking for somewhere quieter.\n---\nFlick: \"Bless you!\" he shouts after it. Then, to you: \"What? It SNEEZED.\"")


# ---------------------------------------------------------------- 7: the pay office

func _pay_office() -> void:
	_lamp(Vector3(-19.4, 2.9, -72.6), 11.0, 2.6)
	_lamp(Vector3(-22.6, 2.9, -67.4), 9.0, 2.0)
	zone(-28, -10, -63, -77, Vector3(-18.4, 0.3, -70.0))
	var n := 0
	for e: Array in [[Vector3(-22.4, 0, -73.0), 0.25, "An EMBER SHARD, in a pay-packet. The name on it has been crossed out and \"WHOEVER GETS PAST HIM\" written in."], [Vector3(-24.2, 0, -70.6), PI * 0.5, "An EMBER SHARD, wrapped in a wage-slip for sixty years' danger money."], [Vector3(-20.2, 0, -73.9), 0.05, "The tea-money. All of it. Sixty years of tea. 60 SUNSTONES."]]:
		n += 1
		var c := Chest.new("", str(e[2]))
		c.position = e[0]
		c.rotation.y = e[1]
		add_child(c)
		var prize: int = n
		c.opened.connect(func() -> void:
			if prize < 3:
				GameState.add_shard()
			else:
				GameState.add_sunstones(60))
		keep_chest(c, "c%d" % n)
	# a desk with a ledger on it
	var d := WorldProps.body(self, Vector3(-17.6, 0, -73.4), -0.35)
	WorldProps.box(d, Vector3(1.5, 0.1, 0.8), Vector3(0, 0.95, 0), K.mat("timber"), Vector3(0.1, 0, 0), true, 0.03)
	for sx: float in [-0.62, 0.62]:
		WorldProps.box(d, Vector3(0.12, 0.95, 0.65), Vector3(sx, 0.47, 0), K.mat("grey_timber"), Vector3.ZERO, true, 0.02)
	WorldProps.box(d, Vector3(0.7, 0.07, 0.46), Vector3(0, 1.04, 0.02), K.mat("chalk"), Vector3(0.1, 0.1, 0), false, 0.02)
	WorldProps.plaque(d, Vector3(0, 1.1, 0.5), "Read the ledger", "The last page:\n\n\"KNOCKING again. All men up.\"\n\"Went down to have a word with it.\"\n\"It is a MOLE. It was here first. It has asked us, in its way, to keep it down.\"\n\"Have closed the pit. Have not said why. They would only laugh.\"", 1.7)
	# the cage up to the town
	var c2 := WorldProps.body(self, Vector3(-21.4, 0, -66.6))
	WorldProps.box(c2, Vector3(2.2, 0.16, 2.0), Vector3(0, 0.05, 0), K.mat("grey_timber"), Vector3.ZERO, true, 0.03)
	for sx2: float in [-1.0, 1.0]:
		for sz: float in [-0.9, 0.9]:
			K.beam(c2, Vector3(sx2, 0.1, sz), Vector3(sx2, 2.5, sz), 0.05, "iron")
		for y: float in [0.6, 1.2, 1.8, 2.45]:
			K.beam(c2, Vector3(sx2, y, -0.9), Vector3(sx2, y, 0.9), 0.032, "iron")
		WorldProps.collider(c2, Vector3(0.1, 2.4, 1.8), Vector3(sx2, 1.2, 0))
	K.rope(c2, Vector3(0, 2.45, 0), Vector3(0, 5.5, 0), 0.0, 0.03)
	for sx3: float in [-1.0, 1.0]:
		K.beam(c2, Vector3(sx3, 2.45, 0), Vector3(0, 2.85, 0), 0.04, "iron")
	var up := Interactable.new("Go up in the cage", 1.8, func() -> void:
		by_shaft = true
		GameState.flags["py_shaft"] = true
		get_tree().call_group("main", "goto", "pyre"))
	up.position = Vector3(0, 1.1, -0.9)
	c2.add_child(up)
	spots["cage"] = Vector3(-21.4, 0.3, -68.8)


# ---------------------------------------------------------------- coming in, and what is kept

func spawn_for(_prev: String) -> Array:
	if enter_by_shaft and GameState.flag("py_shaft"):
		enter_by_shaft = false
		return [Vector3(-21.4, 0.3, -69.0), PI]
	enter_by_shaft = false
	return [Vector3(0, 0.2, 2.6), PI]


func respawn_point() -> Array:
	return [checkpoint if checkpoint != Vector3.ZERO else Vector3(0, 0.3, 2.6), PI]


func _ready() -> void:
	super()
	if not GameState.flag("py_mine_in"):
		GameState.flags["py_mine_in"] = true
		tell("Flick: \"It's dark, it's propped up with sticks, and something down there is knocking. ...Two, three. Two, three. It's got rhythm, I'll give it that.\"")


func _restore() -> void:
	for id: String in ["a", "b", "c"]:
		if done(id):
			(falls_[id] as Fall).blow(true)
	if done("a"):
		gas_a.want = 0.0
		gas_a.amount = 0.0
	if done("candle"):
		candle_lit = false
		_candle.visible = false
		_candle_it.enabled = false
	if done("c"):
		flap_n.open = true
		flap_n._show(false)
	if done("mole"):
		(falls_["d"] as Fall).blow(true)
		mole.queue_free()
		mole = null


## For route tests.
func debug_complete() -> void:
	for id: String in ["a", "b", "c", "candle", "mole", "c1", "c2", "c3"]:
		mark(id)
	GameState.flags["py_mole"] = true
	GameState.flags["py_shaft"] = true


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return
	_t += delta
	_drift(delta)
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	var p: Vector3 = ember.global_position
	var fighting: bool = mole != null and is_instance_valid(mole) and mole.hp > 0
	for e: Array in cracks:
		var g: Gas = e[0]
		g.want = 1.0 if fighting and fposmod(_t + float(e[1]), 10.8) < 6.4 else 0.0
	if fighting:
		var d: float = Vector2(p.x - 4.0, p.z + 70.0).length()
		if d < 9.4 and mole.state == "sleep":
			mole.wake()
			_say_once("mole", "Flick: \"Ember, the floor's got a LUMP in it. Ember. The lump's MOVING.\"")
		elif d > 15.0:
			mole.settle()
	if mole != null and is_instance_valid(mole) and mole.state == "sit":
		_say_once("crust", "Flick: \"It's all coal! You'd only blunt it! ...It's sat in the blue, though. LOOK at it, sat in the blue.\"" if _in_blue() else "Flick: \"Look at the state of it. It's got a HAT.\"")


func _in_blue() -> bool:
	for e: Array in cracks:
		if (e[0] as Gas).there() and Vector2((e[0] as Gas).global_position.x - mole.global_position.x, (e[0] as Gas).global_position.z - mole.global_position.z).length() < 3.2:
			return true
	return false
