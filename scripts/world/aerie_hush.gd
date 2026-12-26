class_name AerieHush
extends CharacterBody3D
## THE HUSH - what is lying on the wind. It came down on the great harp at the top of the Windpipe the way dust comes
## down on anything, and went to sleep there, and it has been there so long that it thinks it is part of the place.
##
##   First it only lies there. All six vents round it are stopped with its lint. Every one she clears stands up a
##   column of wind, and from the top of one she can come down on the back of its neck, which is the one thin place.
##   It pats at her, slowly, with a hand like a mattress; and it shakes loose more lint, and stops the vents again.
##   Then so much air has got in under it that it floats, blown up tight, and there is no thin place any more. It hangs
##   over her like a ceiling, and drops, and for a moment lies flat. It yawns, and she had better not be near. But it
##   hangs over the vents too, and what a vent will not do for her with that on top of it, it will do for an egg: the
##   egg goes up, and sticks in the lint; and somebody hatching in there lets all the air out.
##   Last it wraps itself round everything, and there is no wind at all. High over the wall hangs a great broken cowl.
##   While she holds that whole the canyon blows straight through the Hush, and strips it down to what is in the
##   middle of it: something small, and grey, and cold, holding on to a string.

signal died

const MAX_HP := 24
const EACH := 3                       # what one opening is worth
const RAD := 3.3
const ARENA := 16.4
const FLOAT := 6.2                    # how high it hangs

class Plug extends StaticBody3D:
	## A wad of lint in the mouth of a vent. Two cuts, or one lick of fire.
	signal cleared
	var hp := 2
	var dying := false
	var _soft: Node3D

	func _init() -> void:
		add_to_group("flare_target")
		_soft = Node3D.new()
		add_child(_soft)
		var m := Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 0.4, "rim_color": Color(0.95, 0.95, 1.0), "shade_soft": 0.35})
		FoeKit.part(_soft, FoeKit.shape("hush_plug", func() -> Array:
			var b: Array = []
			for i in 12:
				var a: float = i * 2.4
				var r: float = 0.95 * sqrt(i / 12.0)
				b.append(FoeKit.lump(Vector3(sin(a) * r, 0.22 + 0.26 * (1.0 - r), cos(a) * r), Vector3(0.56, 0.34, 0.52), Color(0.42, 0.41, 0.45), Color(0.72, 0.71, 0.75), 0.08, 40 + i, Vector3(0, a, 0)))
			return b, 0.2, 2.0), m)
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 1.2
		cyl.height = 0.8
		cs.shape = cyl
		cs.position.y = 0.4
		add_child(cs)

	func take_hit(_from: Node3D, dmg: int) -> void:
		if dying:
			return
		hp -= dmg
		FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.74, 0.73, 0.77), 16, 2.6, 0.3)
		Sfx.play("rustle", -5.0, 0.7)
		_soft.scale = Vector3(1.1, 0.8, 1.1)
		if hp <= 0:
			_go()

	func on_flare(at: Vector3) -> void:
		if not dying and at.distance_to(global_position) < 3.2:
			_go()

	func _go() -> void:
		dying = true
		remove_from_group("flare_target")
		collision_layer = 0
		FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.78, 0.77, 0.80), 40, 5.0, 0.34)
		cleared.emit()
		queue_free()


var hp: int = MAX_HP
var music_cue := "boss"
var home := Vector3.ZERO
var vents: Array[AerieKit.Vent] = []
var gale: Wind                         # the canyon, through the great cowl
var cowl: Broken
var state := "sleep"
var stage := 1
var landed := 0                        # for tests: openings of each kind
var bursts := 0
var bared := 0
var _t := 0.0
var _timer := 0.0
var _hurt := 0.0
var _dealt := 0
var _next := 0
var _aim := Vector3.ZERO
var _hints: Dictionary = {}
var _bump := 0
var _ring_r := -1.0
var _on_it := 0.0
var _egg_t := 0.0
var _windy := 0.0
var _heard: EmberPlayer
var _heap: Node3D
var _head: Node3D
var _mouth: Node3D
var _smile: Node3D
var _lamp: MeshInstance3D
var _lids: Array[Node3D] = []
var _mitts: Array[Node3D] = []
var _nape: Node3D
var _core: Node3D
var _fringe: Array[Node3D] = []
var _light: OmniLight3D
var _shape: CollisionShape3D
var _skin: ShaderMaterial
var _ring: MeshInstance3D
var _mark: MeshInstance3D
var _shade: MeshInstance3D
var _pieces: Array[Node3D] = []
var _loose: CPUParticles3D
var _core_shape: CollisionShape3D
var _want := Vector3.ONE


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 0
	_skin = Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 0.55, "rim_color": Color(0.92, 0.93, 1.0), "shade_soft": 0.35})
	_heap = Node3D.new()
	add_child(_heap)
	# its bulk, in five wads, so that the wind can take it to pieces
	for k in 5:
		var n := Node3D.new()
		_heap.add_child(n)
		_pieces.append(n)
		FoeKit.part(n, FoeKit.shape("hush_wad_%d" % k, _wad.bind(k), 0.22, 0.7), _skin)
	# a head the size of a cart, sunk in its own shoulders
	_head = Node3D.new()
	_head.position = Vector3(0, 1.75, 2.55)
	_heap.add_child(_head)
	FoeKit.part(_head, FoeKit.shape("hush_head", func() -> Array:
		var d := Color(0.46, 0.45, 0.50)
		var p := Color(0.76, 0.75, 0.79)
		var b: Array = [FoeKit.lump(Vector3(0, 0.10, -0.25), Vector3(1.55, 1.12, 1.15), d, p, 0.05, 3)]
		for i in 15:
			var a: float = -0.5 + (PI + 1.0) * i / 14.0
			b.append(FoeKit.lump(Vector3(cos(a) * 1.45, 0.15 + sin(a) * 1.02, -0.05), Vector3(0.46, 0.40, 0.55), d.lerp(p, 0.3 * (i % 3) * 0.5), p, 0.07, 50 + i, Vector3(0, 0, a)))
		for sx: float in [-1.0, 1.0]:                # jowls
			b.append(FoeKit.lump(Vector3(sx * 0.70, -0.62, 0.45), Vector3(0.62, 0.42, 0.50), d.lightened(0.12), p, 0.08, 12))
			for j in 3:
				b.append(FoeKit.blade(Vector3(sx * 0.95, -0.55 - j * 0.10, 0.72), Vector3(sx * (1.95 - j * 0.1), -0.45 - j * 0.32, 0.95), 0.030, Color(0.90, 0.89, 0.92), Color(0.7, 0.69, 0.72), Vector3(0, 0.10, 0), Vector3.UP))
		return b, 0.18, 0.9), _skin)
	var face := Node3D.new()
	face.position = Vector3(0, 0.16, 0.80)
	face.scale = Vector3.ONE * 2.9
	_head.add_child(face)
	AerieLull.build_face(face, _lids, _skin)
	_smile = face.get_node("Smile")
	_mouth = Node3D.new()
	_mouth.position = Vector3(0, -0.72, 0.66)
	_head.add_child(_mouth)
	FoeKit.part(_mouth, FoeKit.shape("hush_mouth", func() -> Array:
		var b: Array = [FoeKit.lump(Vector3(0, 0, 0), Vector3(0.95, 0.80, 0.40), Color(0.10, 0.07, 0.12), Color(0.20, 0.13, 0.20), 0.03, 2)]
		for i in 14:
			var a: float = TAU * i / 14.0
			b.append(FoeKit.lump(Vector3(cos(a) * 0.98, sin(a) * 0.82, 0.06), Vector3(0.28, 0.24, 0.30), Color(0.50, 0.48, 0.54), Color(0.66, 0.64, 0.70), 0.07, 70 + i))
		b.append(FoeKit.lump(Vector3(0, -0.42, 0.20), Vector3(0.46, 0.20, 0.30), Color(0.52, 0.38, 0.46), Color(0.62, 0.46, 0.54), 0.05, 5))
		return b, 0.1), _skin)
	_mouth.scale = Vector3(0.5, 0.02, 0.5)
	for sx: float in [-1.0, 1.0]:
		var m := Node3D.new()
		m.position = Vector3(sx * 2.7, 1.0, 1.7)
		_heap.add_child(m)
		FoeKit.part(m, FoeKit.shape("hush_mitt_%d" % int(sx), func() -> Array:
			var d := Color(0.50, 0.49, 0.54)
			var p := Color(0.76, 0.75, 0.79)
			var b: Array = [FoeKit.stick(Vector3.ZERO, Vector3(sx * 0.6, -0.42, 1.5), 0.78, 0.60, d, Vector3(sx * 0.35, 0.25, 0), 12, p), FoeKit.lump(Vector3(sx * 0.65, -0.50, 1.85), Vector3(0.92, 0.50, 1.02), d.lightened(0.1), p, 0.05, 8), FoeKit.lump(Vector3(-sx * 0.12, -0.44, 1.70), Vector3(0.34, 0.30, 0.52), d.lightened(0.1), p, 0.05, 9)]
			for j in 3:
				b.append(FoeKit.lump(Vector3(sx * (0.25 + 0.40 * j), -0.56, 2.65 - 0.08 * absf(j - 1)), Vector3(0.27, 0.26, 0.40), d.lightened(0.18), p, 0.05, 14 + j))
			return b, 0.18, 1.0), _skin)
		_mitts.append(m)
	# the thin place at the back of its neck: the wind it is lying on shows through
	_nape = Node3D.new()
	_nape.position = Vector3(0, 3.55, 0.35)
	_heap.add_child(_nape)
	var glow := Mats.toon(Color(0.60, 0.95, 1.0), {"emission": Color(0.35, 0.95, 1.15), "outline": 0.0})
	for k in 3:
		var sp := PackedVector3Array()
		var rr: Array = []
		for i in 16:
			var a: float = k * TAU / 3.0 + i * 0.34
			var q: float = 0.10 + 0.92 * i / 15.0
			sp.append(Vector3(cos(a) * q, 0.16 * (1.0 - q), sin(a) * q))
			rr.append(0.02 + 0.07 * sin(PI * i / 15.0))
		FoeKit.part(_nape, MeshKit.tube(sp, rr, 6), glow)
	# rags of it that hang down when it floats
	for k in 16:
		var a: float = TAU * k / 16.0
		var f := Node3D.new()
		f.position = Vector3(cos(a) * 2.9, 0.35, sin(a) * 2.9)
		f.rotation.y = -a
		_heap.add_child(f)
		FoeKit.part(f, FoeKit.shape("hush_rag_%d" % (k % 4), func() -> Array:
			var ln: float = 1.5 + 0.5 * (k % 4)
			var out: Array = []
			for j in 3:
				var x: float = (j - 1) * 0.30
				out.append(FoeKit.blade(Vector3(0, 0.1, x), Vector3(0.30 + 0.10 * j, -ln * (0.7 + 0.15 * j), x * 1.3), 0.20, Color(0.46, 0.45, 0.50), Color(0.76, 0.75, 0.79), Vector3(0.22, 0.1, 0.05), Vector3.BACK, 0.05, 0.15))
			return out, 0.2, 1.5), _skin)
		f.scale = Vector3(1, 0.05, 1)
		_fringe.append(f)
	# what is in the middle of it: a handful of ash, in the shape of the hand
	_core = Node3D.new()
	_core.top_level = true
	_core.visible = false
	add_child(_core)
	var cold := Mats.toon(Color(0.40, 0.41, 0.46), {"outline": 0.012, "rim": 1.0, "rim_color": Color(0.70, 0.85, 1.0), "emission": Color(0.05, 0.07, 0.12)})
	FoeKit.part(_core, MeshKit.blob(4, 0.05, 1.2), cold, Vector3(0, -0.10, 0.12), Vector3(0.40, 0.46, 0.20))
	for k in 4:
		var x: float = -0.32 + k * 0.205
		var up: float = [0.34, 0.50, 0.56, 0.46][k]
		var r: float = [0.085, 0.10, 0.10, 0.095][k]
		FoeKit.part(_core, MeshKit.tube(MeshKit.bezier(Vector3(x * 0.9, 0.12, 0.12), Vector3(x * 1.1, up + 0.10, 0.16), Vector3(x * 1.15, up + 0.22, -0.16), Vector3(x * 1.0, up - 0.16, -0.24), 10), [r, r * 1.08, r, r * 1.04, r * 1.06, r, r * 0.98, r * 0.95, r * 0.88, r * 0.74, r * 0.34], 12), cold)
	FoeKit.part(_core, MeshKit.tube(MeshKit.bezier(Vector3(0.22, -0.28, 0.12), Vector3(0.52, -0.14, 0.10), Vector3(0.60, 0.08, 0.0), Vector3(0.44, 0.26, -0.18), 8), [0.16, 0.15, 0.13, 0.12, 0.115, 0.11, 0.10, 0.08, 0.03], 12), cold)
	for k in 7:             # where there ought to be an arm there is only ash, coming away in threads
		var x: float = -0.21 + k * 0.07
		var ln: float = 0.75 + 0.35 * absf(sin(k * 2.3))
		FoeKit.part(_core, MeshKit.tube(MeshKit.bezier(Vector3(x, -0.34, 0.12), Vector3(x * 1.1, -0.34 - ln * 0.3, 0.20), Vector3(x * 0.8 + 0.1 * sin(k), -0.34 - ln * 0.7, 0.34), Vector3(x * 1.4 + 0.16 * sin(k * 1.7), -0.34 - ln, 0.62), 8), [0.13, 0.12, 0.10, 0.085, 0.07, 0.052, 0.036, 0.02, 0.004], 9), cold)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.70, 0.90, 1.0)
	_light.light_energy = 1.2
	_light.omni_range = 9.0
	_light.position = Vector3(0, 4.6, 0.3)
	add_child(_light)
	_shape = CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RAD * 0.88
	cyl.height = 3.3
	_shape.shape = cyl
	_shape.position.y = 1.65
	add_child(_shape)
	_core_shape = CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.85
	_core_shape.shape = ball
	_core_shape.disabled = true
	add_child(_core_shape)
	# (an egg stuck in it shows through from underneath)
	_lamp = MeshInstance3D.new()
	_lamp.mesh = MeshKit.blob(2, 0.06, 1.2)
	_lamp.material_override = Mats.toon(Color(1.0, 0.62, 0.26), {"emission": Color(1.7, 0.72, 0.18), "outline": 0.0})
	_lamp.position = Vector3(0.3, -0.16, 0.5)
	_lamp.scale = Vector3(0.62, 0.42, 0.62)
	_lamp.visible = false
	_heap.add_child(_lamp)
	_ring = MeshInstance3D.new()
	_ring.mesh = MeshKit.ring(1.0, 1.0, Vector2(0.05, 0.16), 48)
	_ring.material_override = Mats.toon(Color(0.86, 0.86, 0.92), {"emission": Color(0.45, 0.46, 0.55), "outline": 0.0})
	_ring.top_level = true
	_ring.visible = false
	add_child(_ring)
	_shade = AerieLull.shade_under(0.78)          # (its shadow: it is a heavy thing, and has to look it)
	add_child(_shade)
	_mark = AerieLull.shade_under(0.93)
	_mark.visible = false
	add_child(_mark)
	_loose = FoeKit.motes(Color(0.76, 0.75, 0.79, 0.9), 60, 1.6, 0.16, 2.6)
	_loose.emission_sphere_radius = 2.6
	_loose.position.y = 2.0
	add_child(_loose)


## One of the five wads of its body: 0 the middle, then left, right, back, and the hump of the shoulders.
func _wad(k: int) -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 500 + k
	var d := Color(0.40, 0.39, 0.44)
	var p := Color(0.72, 0.71, 0.76)
	var c: Vector3 = [Vector3(0, 1.0, 0), Vector3(-1.75, 1.0, 0), Vector3(1.75, 1.0, 0), Vector3(0, 0.95, -1.75), Vector3(0, 2.45, 0.35)][k]
	var s: Vector3 = [Vector3(2.5, 1.5, 2.5), Vector3(1.6, 1.15, 2.1), Vector3(1.6, 1.15, 2.1), Vector3(2.2, 1.1, 1.6), Vector3(1.95, 1.15, 1.75)][k]
	var b: Array = [FoeKit.lump(c, s, d, p, 0.06, 3 + k)]
	for i in 20:
		var dir := Vector3(g.randfn(), absf(g.randfn()) * 0.9, g.randfn()).normalized()
		if k == 4 and dir.y > 0.86:
			continue                        # (the thin place)
		var q: Vector3 = c + dir * s * 0.92
		if q.y < 0.15:
			q.y = 0.15
		b.append(FoeKit.lump(q, Vector3(g.randf_range(0.42, 0.72), g.randf_range(0.30, 0.48), g.randf_range(0.42, 0.70)), d.lerp(p, g.randf() * 0.35), p, 0.08, g.randi() % 60, Vector3(0, g.randf() * TAU, 0)))
		if i % 2 == 0:                 # wisps of it curl up here and there
			var o2: Vector3 = (dir + Vector3(g.randfn(), absf(g.randfn()), g.randfn()) * 0.3).normalized()
			var at2: Vector3 = q + o2 * 0.25
			b.append(FoeKit.stick(at2, at2 + o2 * g.randf_range(0.5, 0.8) + Vector3(0.2 * sin(i), 0, 0.2 * cos(i)), 0.075, 0.012, p.darkened(0.16), o2.cross(Vector3(0.3, 1, 0.2)).normalized() * 0.22, 6, p))
	# what has fallen into it: feathers, a sail's corner, the bones of a kite, buttons
	for i in 4:
		var a: float = g.randf() * TAU
		var o := Vector3(sin(a), 0.55, cos(a)).normalized()
		var at: Vector3 = c + o * s
		if k != 4:
			b.append(FoeKit.blade(at, at + o * 0.9 + Vector3(0, 0.5, 0), 0.13, Color(0.88, 0.86, 0.84), Color(0.66, 0.50, 0.44), Vector3(0, 0.15, 0), Vector3(cos(a), 0, -sin(a))))
	if k in [1, 2, 3]:
		var side: Vector3 = Vector3(c.x, 0, c.z).normalized()
		var at: Vector3 = c + side * s.x * 0.8 + Vector3(0, 0.75, 0)
		var dye: Color = [Color(0.66, 0.36, 0.30), Color(0.30, 0.48, 0.52), Color(0.74, 0.60, 0.36)][k - 1]
		b.append(FoeKit.bit(MeshKit.round_box(Vector3(1.1, 0.05, 0.9), 0.02), at, Vector3.ONE, Vector3(0.5, atan2(side.x, side.z), 0.3), dye))
		b.append(FoeKit.stick(at + Vector3(0, -0.4, 0), at + side * 0.7 + Vector3(0, 1.1, 0), 0.05, 0.035, Color(0.44, 0.32, 0.26)))
		b.append(FoeKit.bit(MeshKit.column([[-0.05, 0.20, 0.20], [0.05, 0.22, 0.22], [0.07, 0.15, 0.15]], 12), c + (side + Vector3(side.z, 0.2, -side.x) * 0.5).normalized() * s * 0.98, Vector3.ONE, Vector3(1.2, atan2(side.x, side.z), 0), Color(0.80, 0.64, 0.30)))
	return b


# ---------------------------------------------------------------- waking, resting, being struck

func wake() -> void:
	state = "drowse"
	_timer = 3.0
	stop_all()


func reset() -> void:
	_drop_egg()
	hp = MAX_HP
	stage = 1
	state = "sleep"
	_dealt = 0
	_next = 0
	_ring_r = -1.0
	_windy = 0.0
	_on_it = 0.0
	_mark.visible = false
	_ring.visible = false
	gale.on = false
	if cowl.on:
		cowl.crumble()
	cowl.enabled = false
	global_position = home
	rotation = Vector3.ZERO
	_bare(false)
	stop_all()


## Lint in every vent.
func stop_all() -> void:
	for v in vents:
		_plug(v)


func _plug(v: AerieKit.Vent) -> void:
	if v.blocked():
		return
	var p := Plug.new()
	get_parent().add_child(p)
	p.global_position = v.global_position + Vector3(0, 0.05, 0)
	v.sitters = [p]
	v.set_open(true)


func unplugged() -> int:
	var n := 0
	for v in vents:
		if not v.blocked():
			n += 1
	return n


func _floor_hp() -> int:
	return [16, 8, 0][stage - 1]


func open_() -> bool:
	return state in ["burst", "bare"] or (state in ["drowse", "pat_up", "pat", "shrug", "float", "gather", "flat", "yawn", "full"] and stage < 3)


## Whether the thin place on its neck is to be got at: while it lies there; or, once it floats (and is blown up as tight
## as a drum), only when it has just come down flat.
func thin() -> bool:
	return stage == 1 or (stage == 2 and state == "flat")


## How high the top of it is.
func crown_y() -> float:
	return global_position.y + 3.2 * _heap.scale.y


func take_hit(from: Node3D, dmg: int) -> void:
	if hp <= 0 or _hurt > 0.0 or state in ["sleep", "gone", "lift", "wrap", "toss", "shrug"]:
		return
	_hurt = 0.24
	var from_above: bool = from.global_position.y > crown_y() - 0.9
	if state == "burst" or state == "bare" or (from_above and thin()):
		var least: int = maxi(_floor_hp(), hp - maxi(0, EACH - _dealt))
		var was: int = hp
		hp = maxi(hp - dmg, least)
		if _dealt == 0 and from_above and state != "burst" and state != "bare":
			landed += 1
		_dealt += was - hp
		Sfx.play("hit", -2.0, 0.7)
		_puff((_core.global_position if state == "bare" else from.global_position), 30)
		if hp <= 0:
			_end()
		elif hp <= _floor_hp() or _dealt >= EACH:
			if state in ["burst", "bare"]:
				_timer = minf(_timer, 0.3)
			else:
				_on_it = maxf(_on_it, 1.7)
		return
	if from_above and stage == 2 and not _hints.has("drum"):
		_hints["drum"] = true
		GameState.show_message("It booms. It is blown up as tight as a drum, and the thin place has gone.")
		GameState.show_message("Flick: \"Too much air in it. Wait till it lies DOWN. Or - can we let some OUT? From underneath?\"")
	Sfx.play("rustle", -4.0, 0.5)
	_puff(from.global_position + from.global_basis.z * 1.0 + Vector3(0, 1.0, 0), 14)
	_bump += 1
	if _bump >= 2 and not _hints.has("soft"):
		_hints["soft"] = true
		GameState.show_message("Your arm goes in to the elbow, and comes out grey.")
		GameState.show_message("Flick: \"There's a thin bit! On the back of its NECK! You'd have to be on top of it - clear the vents, Ember! Let some WIND in!\"")


func _puff(at: Vector3, n: int) -> void:
	FoeKit.puff_in(get_parent(), at, Color(0.76, 0.75, 0.79), n, 4.0, 0.36)


func _end() -> void:
	_drop_egg()
	state = "gone"
	_timer = 3.4
	remove_from_group("enemy")
	_mark.visible = false
	_ring_r = -1.0
	_ring.visible = false
	_core_shape.set_deferred("disabled", true)
	died.emit()


func _on_egg(what: String) -> void:
	if what != "hatched" or state != "full":
		return
	bursts += 1
	state = "burst"
	_timer = 5.6
	_dealt = 0
	_mark.visible = false
	Sfx.play("flare", 0.0, 0.7)
	Sfx.play("shatter", -4.0, 0.6)
	_puff(global_position + Vector3(0, 2.0, 0), 90)
	var ember: EmberPlayer = _heard
	ember.global_position = global_position + global_basis.z * (RAD + 1.7) + Vector3(0, 0.6, 0)
	ember.velocity = global_basis.z * 3.0 + Vector3(0, 5.0, 0)
	if not _hints.has("burst"):
		_hints["burst"] = true
		GameState.show_message("Flick: \"We went off INSIDE it! It's going down! Hit it hit it hit it!\"")


# ---------------------------------------------------------------- the fight

func _physics_process(delta: float) -> void:
	_t += delta
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember != null and _heard != ember:
		_heard = ember
		ember.egg_moved.connect(_on_egg)
	if state == "gone":
		_going(delta)
		return
	if ember == null or (GameState.message_text != "" and state != "sleep"):
		return
	_hurt = maxf(0.0, _hurt - delta)
	_timer -= delta
	var to: Vector3 = ember.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var on_top: bool = flat.length() < RAD and ember.global_position.y > crown_y() - 0.9
	var open_mouth := 0.0
	var lids := 0.25
	_want = Vector3.ONE
	match state:
		"sleep":
			lids = 0.0
			var br: float = sin(_t * 0.9)
			_want = Vector3(1.0 + 0.02 * br, 1.0 - 0.03 * br, 1.0 + 0.02 * br)
		"drowse":
			_turn(flat, 0.7, delta)
			var br: float = sin(_t * 1.3)
			_want = Vector3(1.0 + 0.02 * br, 1.0 - 0.03 * br, 1.0 + 0.02 * br)
			if _timer <= 0.0 and not on_top:
				_next += 1
				if _next % 4 == 0:
					state = "shrug"
					_timer = 1.5
				else:
					state = "pat_up"
					_timer = 0.95
		"pat_up":
			_turn(flat, 1.6, delta)
			lids = 0.6
			if _timer > 0.35:
				_aim = Vector3(ember.global_position.x, home.y, ember.global_position.z)
				var o: Vector3 = _aim - global_position
				if o.length() > 8.5:
					_aim = global_position + o.normalized() * 8.5
			_show_mark(_aim, 2.5, 1.0 - _timer)
			if _timer <= 0.0:
				state = "pat"
				_timer = 0.9
				Sfx.play("stone", 0.0, 0.5)
				_puff(_aim + Vector3(0, 0.3, 0), 50)
				if Vector2(ember.global_position.x - _aim.x, ember.global_position.z - _aim.z).length() < 2.6 and ember.global_position.y < home.y + 1.5:
					ember.hurt(1, global_position)
				_mark.visible = false
		"pat":
			if _timer <= 0.0:
				state = "drowse"
				_timer = 1.7
		"shrug":
			# it shakes itself: lint flies, and stops up a vent or two again
			_want = Vector3(1.0 + 0.10 * sin(_t * 26.0), 1.08, 1.0 + 0.10 * cos(_t * 26.0))
			if _timer <= 0.0:
				_restop(1 if unplugged() < 5 else 2)
				_ring_r = RAD
				Sfx.play("rustle", 0.0, 0.4)
				state = "drowse"
				_timer = 3.0
		"toss":
			_want = Vector3(0.9, 1.22, 0.9)
			lids = 1.0
			if _timer <= 0.0:
				_on_it = 0.0
				_dealt = 0
				if hp <= _floor_hp() and stage < 3:
					_grow_up()
				elif stage == 1:
					state = "shrug"            # and it makes itself comfortable again: most of the vents are stopped
					_timer = 1.2
					_restop(4)
				else:
					state = "float" if stage == 2 else "pall"
					_timer = 3.2
		"lift":
			global_position.y = move_toward(global_position.y, home.y + FLOAT, delta * 3.0)
			_want = Vector3(1.35, 0.62, 1.35)
			lids = 1.0
			if _timer <= 0.0:
				state = "float"
				_timer = 3.0
		"float":
			_want = Vector3(1.35, 0.62 + 0.04 * sin(_t * 1.8), 1.35)
			lids = 0.7
			var goal := Vector3(ember.global_position.x, home.y + FLOAT + 0.35 * sin(_t * 1.1), ember.global_position.z)
			goal = _inside(goal, 11.0)
			if not on_top:
				var step: Vector3 = goal - global_position
				global_position += step.limit_length(2.7 * delta)
				_turn(flat, 1.4, delta)
			_show_mark(global_position, 3.4, 0.4)
			if _catch_egg(ember):
				return
			if not _hints.has("over") and _over_vent() and _next >= 1:
				_hints["over"] = true
				GameState.show_message("Flick: \"It's stuck itself right over that vent. Like a lid. ...We can't get up there past it. But we send things up flues all the TIME.\"")
			if _timer <= 0.0 and not on_top:
				_next += 1
				if _next % 2 == 0:
					state = "yawn"
					_timer = 4.2
				else:
					state = "gather"
					_timer = 0.95
		"gather":
			_want = Vector3(1.05, 0.95, 1.05)
			lids = 1.0
			global_position.y = move_toward(global_position.y, home.y + FLOAT + 0.8, delta * 2.0)
			_show_mark(global_position, 3.9, 1.0 - _timer)
			if _catch_egg(ember):
				return
			if _timer <= 0.0:
				state = "drop"
				_timer = 1.4
				Sfx.play("swing", 0.0, 0.35)
		"drop":
			_want = Vector3(1.2, 0.8, 1.2)
			global_position.y = move_toward(global_position.y, home.y, delta * 17.0)
			if flat.length() < RAD + 0.2 and ember.global_position.y < global_position.y + 0.6 and ember.global_position.y > global_position.y - 1.6:
				_shove_out(ember, flat, true)
			if global_position.y <= home.y + 0.02:
				state = "flat"
				_timer = 3.4
				_mark.visible = false
				_ring_r = RAD
				Sfx.play("stone", 0.0, 0.45)
				_puff(global_position + Vector3(0, 0.4, 0), 80)
				_restop(1)
		"flat":
			_want = Vector3(1.42, 0.62, 1.42)
			lids = 0.2
			if _timer <= 0.0 and not on_top:
				state = "lift"
				_timer = 1.6
				Sfx.play("flare", -6.0, 0.5)
		"yawn":
			# it sinks to a man's height, and in goes everything that is not tied down
			_want = Vector3(1.1, 0.95, 1.1)
			open_mouth = 1.0
			lids = 0.0
			_turn(flat, 1.4, delta)
			global_position.y = move_toward(global_position.y, home.y + 0.9, delta * 6.0)
			_mark.visible = false
			if not _hints.has("yawn"):
				_hints["yawn"] = true
				GameState.show_message("Flick: \"It's YAWNING! Everything's going IN! RUN!\"")
			if _timer < 3.4 and not on_top and ember._ash <= 0.0:
				if flat.length() < 13.0 and flat.length() > 1.0:
					FoeKit.carry(ember, -flat.normalized() * 3.9 * delta)
				if flat.length() < RAD + 1.0 and to.y < 2.6:
					_shove_out(ember, flat, true)
			if _timer <= 0.0:
				_restop(1)
				state = "float"
				_timer = 2.6
		"full":
			_want = Vector3(1.25 + 0.03 * sin(_t * 9.0), 0.95, 1.25)
			lids = 0.9
			global_position.y = move_toward(global_position.y, home.y + FLOAT - 0.6 + 0.3 * sin(_t * 4.0), delta * 1.5)
			var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
			if egg != null:
				egg.visible = false
				egg.velocity = Vector3.ZERO
				egg.global_position = global_position + Vector3(0, 1.4, 0)
			if egg == null and not ember.hatching:
				state = "float"               # she called it home
				_timer = 2.0
			elif _timer <= 0.0 and not ember.hatching:
				egg.global_position = _inside(global_position + global_basis.z * (RAD + 1.6), 14.0) * Vector3(1, 0, 1) + Vector3(0, home.y + 0.4, 0)
				_drop_egg()
				Sfx.play("pop", 0.0, 0.8)
				state = "float"
				_timer = 2.0
				if not _hints.has("spat"):
					_hints["spat"] = true
					GameState.show_message("It thinks better of the egg, and hands it back.")
					GameState.show_message("Flick: \"You were supposed to come OUT of it! While it was IN there! {egg}!\"")
		"burst":
			_want = Vector3(1.5, 0.48, 1.5)
			open_mouth = 0.8
			lids = 1.0
			global_position.y = move_toward(global_position.y, home.y, delta * 9.0)
			if _timer <= 0.0:
				_dealt = 0
				if hp <= _floor_hp():
					_grow_up()
				else:
					state = "lift"
					_timer = 1.6
		"wrap":
			global_position = global_position.move_toward(home, delta * 7.0)
			_want = Vector3(1.7, 0.80, 1.7)
			lids = 0.8
			if _timer <= 0.0:
				state = "pall"
				_timer = 3.0
				cowl.enabled = true
				GameState.show_message("There is no wind left in the place at all.")
				GameState.show_message("Flick: \"It's stopped up EVERYTHING. We'd need the whole - Ember. Up there, over the wall. That's a BIG cowl.\"")
		"pall":
			_turn(flat, 1.0, delta)
			_want = Vector3(1.7 + 0.03 * sin(_t * 1.4), 0.80, 1.7)
			lids = 0.8
			_blow_through(ember, delta)
			if _timer <= 0.0 and _windy <= 0.0:
				_aim = Vector3(ember.global_position.x, home.y, ember.global_position.z)
				_ring_r = RAD * 1.4
				_timer = 4.4
				Sfx.play("stone", -4.0, 0.5)
		"bare":
			_blow_through(ember, delta)
			if _timer <= 0.0 or not cowl.on:
				_dealt = 0
				_bare(false)
				if cowl.on:
					cowl.crumble()
					GameState.show_message("Grey comes in from every corner of the place at once, and closes over it; and overhead the cowl goes, like a dropped plate." if not _hints.has("again") else "The grey closes over it again.")
					_hints["again"] = true
				_windy = 0.0
				gale.on = false
				state = "pall"
				_timer = 3.0
	if on_top and state in ["drowse", "pat_up", "pat", "shrug", "float", "gather", "flat", "yawn", "pall"]:
		_on_it += delta
		if _on_it > (2.6 if thin() else 1.1) or (_dealt >= EACH and _on_it > 0.5) or (hp <= _floor_hp() and _on_it > 0.5):
			# it notices, and stands up straight
			_drop_egg()
			state = "toss"
			_timer = 0.8
			_mark.visible = false
			var side: Vector3 = Vector3(flat.x, 0, flat.z)
			side = side.normalized() if side.length() > 0.2 else -global_basis.z
			ember.velocity = side * 8.5 + Vector3(0, 7.0, 0)
			ember.global_position += side * 0.3 + Vector3(0, 0.5, 0)
			Sfx.play("swing", 0.0, 0.5)
	elif not on_top:
		_on_it = maxf(0.0, _on_it - delta)
		if _dealt > 0 and _on_it <= 0.0 and state in ["drowse", "float"]:
			_dealt = 0
			if hp <= _floor_hp() and stage < 3:
				_grow_up()
	_under(flat, ember)
	_wave(ember, flat, delta)
	_pose(delta, open_mouth, lids)


## An egg that comes up on the wind under it (or bobs about on top of a column when it drifts across) sticks in it.
func _catch_egg(ember: EmberPlayer) -> bool:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg == null or ember.hatching:
		return false
	var d: Vector3 = egg.global_position - global_position
	if Vector2(d.x, d.z).length() > RAD * 1.05 or d.y < -1.9 or d.y > 4.4 or egg.global_position.y < home.y + 2.0:
		return false
	egg.set_physics_process(false)
	state = "full"
	_timer = 9.0
	_mark.visible = false
	Sfx.play("pop", 0.0, 0.5)
	_puff(egg.global_position, 20)
	if not _hints.has("full"):
		_hints["full"] = true
		GameState.show_message("The egg goes up into the lint, and stays there. You can see it, glowing, like a lamp behind a blanket.")
	return true


func _over_vent() -> bool:
	for v in vents:
		if not v.blocked() and Vector2(v.global_position.x - global_position.x, v.global_position.z - global_position.z).length() < RAD:
			return true
	return false


## The egg is let go of, wherever it has got to.
func _drop_egg() -> void:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg != null:
		egg.visible = true
		egg.set_physics_process(true)


## Nobody is left standing inside it.
func _under(flat: Vector3, ember: EmberPlayer) -> void:
	if state in ["bare", "gone", "drop", "burst", "full"] or ember.hatching:
		return
	if flat.length() < RAD * 0.80 and ember.global_position.y < global_position.y + 1.6 and ember.global_position.y > global_position.y - 0.8:
		_shove_out(ember, flat, false)


func _shove_out(ember: EmberPlayer, flat: Vector3, hurts: bool) -> void:
	var d: Vector3 = flat.normalized() if flat.length() > 0.2 else global_basis.z
	var at: Vector3 = _inside(global_position + d * (RAD + 1.2), 15.6)
	ember.global_position = Vector3(at.x, maxf(home.y + 0.1, minf(ember.global_position.y, home.y + 1.0)), at.z)
	ember.velocity = d * 5.0 + Vector3(0, 2.0, 0)
	if hurts:
		ember.hurt(1, global_position)


func _inside(p: Vector3, r: float) -> Vector3:
	var o := Vector3(p.x - home.x, 0, p.z - home.z)
	if o.length() > r:
		o = o.normalized() * r
	return Vector3(home.x + o.x, p.y, home.z + o.z)


func _grow_up() -> void:
	stage += 1
	_next = 0
	_dealt = 0
	_on_it = 0.0
	if stage == 2:
		state = "lift"
		_timer = 2.2
		for v in vents:                  # (it comes away from every vent at once)
			for p: Variant in v.sitters:
				if is_instance_valid(p) and not bool((p as Node).get("dying")):
					(p as Node).call("_go")
		Sfx.play("flare", 0.0, 0.5)
		GameState.show_message("So much air has got in underneath it that it comes up off the harp like a tent off its pegs, and does not come down.")
		GameState.show_message("Flick: \"It FLOATS? That's not fair. WE float.\"")
	else:
		state = "wrap"
		_timer = 1.8
		stop_all()
		_mark.visible = false
		_drop_egg()
		GameState.show_message("It lets go of the air, and comes down on everything.")


## The gale: it takes a little time to lift the dust off what is under it.
func _blow_through(ember: EmberPlayer, delta: float) -> void:
	var blowing: bool = cowl.on and not cowl.busy
	if gale.on != blowing:
		gale.on = blowing
		if blowing:
			Sfx.play("flare", 0.0, 0.4)
	if state != "pall":
		return
	_windy = move_toward(_windy, 1.0 if blowing else 0.0, delta / (2.0 if blowing else 1.0))
	if _windy >= 1.0:
		bared += 1
		state = "bare"
		_timer = 13.0
		_dealt = 0
		_ring_r = -1.0
		_ring.visible = false
		_bare(true)
		_puff(global_position + Vector3(0, 2.0, 0), 90)
		if not _hints.has("bare"):
			_hints["bare"] = true
			GameState.show_message("The canyon goes through it like a broom. Half-way up the harp something small has hold of a string, and will not let go.")
			GameState.show_message("Flick: \"It's just a - it's a HAND, Ember.\"")
	if ember.global_position.y > home.y + 13.0:
		ember.velocity.y = minf(ember.velocity.y, 0.0)


func _bare(on: bool) -> void:
	_core.visible = on
	_core.global_position = home + Vector3(0, 5.6, 0)
	_shape.set_deferred("disabled", on)
	_core_shape.set_deferred("disabled", not on)
	_core_shape.position = Vector3(0, 5.6, 0)


func _restop(n: int) -> void:
	var open_ones: Array = []
	for v in vents:
		if not v.blocked():
			open_ones.append(v)
	for k in mini(n, open_ones.size() - 1):          # (it never gets the last one)
		var v: AerieKit.Vent = open_ones[(_next + k * 2) % open_ones.size()]
		if v.global_position.distance_to(_heard.global_position) > 2.4:
			FoeKit.puff_in(get_parent(), v.global_position + Vector3(0, 0.6, 0), Color(0.76, 0.75, 0.79), 26, 3.0, 0.34)
			_plug(v)


func _show_mark(at: Vector3, rad: float, k: float) -> void:
	_mark.visible = true
	_mark.global_position = Vector3(at.x, home.y + 0.08, at.z)
	_mark.scale = Vector3.ONE * rad * lerpf(0.6, 1.0, clampf(k, 0.0, 1.0))


func _turn(flat: Vector3, rate: float, delta: float) -> void:
	if flat.length() > 0.5:
		rotation.y = rotate_toward(rotation.y, atan2(flat.x, flat.z), rate * delta)


func _wave(ember: EmberPlayer, flat: Vector3, delta: float) -> void:
	if _ring_r < 0.0:
		return
	var before: float = _ring_r
	_ring_r += 8.0 * delta
	_ring.visible = true
	_ring.global_position = Vector3(global_position.x, home.y + 0.14, global_position.z)
	_ring.scale = Vector3(_ring_r, 1.0, _ring_r)
	if flat.length() >= before and flat.length() < _ring_r and ember.is_on_floor() and ember.global_position.y < home.y + 0.6:
		ember.hurt(1, global_position)
	if _ring_r > 17.0:
		_ring_r = -1.0
		_ring.visible = false


# ---------------------------------------------------------------- how it looks doing it

func _pose(delta: float, open_mouth: float, lids: float) -> void:
	var k: float = 1.0 - exp(-5.0 * delta)
	if _hurt > 0.0 and open_():
		_want *= Vector3(1.05, 0.93, 1.05)
	_heap.scale = _heap.scale.lerp(_want, k)
	(_shape.shape as CylinderShape3D).height = maxf(0.6, 3.3 * _heap.scale.y)
	_shape.position.y = (_shape.shape as CylinderShape3D).height * 0.5
	var floating: float = clampf((global_position.y - home.y) / 3.0, 0.0, 1.0)
	for i in _fringe.size():
		_fringe[i].scale.y = lerpf(_fringe[i].scale.y, maxf(0.05, floating * (1.0 + 0.15 * sin(_t * 2.0 + i))), k)
		_fringe[i].rotation.z = 0.20 * sin(_t * 2.4 + i * 1.3) * floating
	AerieLull.set_lids(_lids, lids, k)
	_shade.visible = state != "bare"
	_shade.global_position = Vector3(global_position.x, home.y + 0.05, global_position.z)
	_shade.scale = Vector3.ONE * (5.4 * _heap.scale.x)
	_smile.visible = _mouth.scale.y < 0.2
	_mouth.scale = _mouth.scale.lerp(Vector3(lerpf(0.5, 1.15, open_mouth), lerpf(0.02, 1.25, open_mouth), lerpf(0.5, 1.0, open_mouth)), k)
	_head.rotation.x = lerpf(_head.rotation.x, -0.42 * open_mouth + (0.10 if state in ["sleep", "drowse"] else 0.0), k)
	_head.position.y = lerpf(_head.position.y, 1.75 + 0.55 * open_mouth, k)
	for i in 2:
		var sx: float = -1.0 if i == 0 else 1.0
		var arm := Vector3(0, 0, 0)
		if state in ["pat_up", "pat"]:
			var local: Vector3 = global_basis.inverse() * (_aim - global_position)
			var mine: bool = (local.x >= 0.0) == (sx > 0.0)
			if mine:
				var yaw: float = clampf(atan2(local.x - sx * 2.7, maxf(local.z - 1.7, 0.3)), -1.1, 1.1)
				arm = Vector3(-1.15 if state == "pat_up" else 0.05, yaw, 0)
		elif state in ["float", "gather", "lift", "yawn", "full"]:
			arm = Vector3(0.35 + 0.15 * sin(_t * 2.0 + i), sx * 0.5, 0)
		elif state == "toss":
			arm = Vector3(-0.9, 0, 0)
		_mitts[i].rotation = _mitts[i].rotation.lerp(arm, 1.0 - exp(-(22.0 if state == "pat" else 6.0) * delta))
		_mitts[i].scale = _mitts[i].scale.lerp(Vector3.ONE * (1.0 if not (state == "pat" and arm != Vector3.ZERO) else 1.0) * Vector3(1, 1, clampf((_aim - global_position).length() / 4.4, 1.0, 1.9) if state == "pat" and arm != Vector3.ZERO else 1.0), 1.0 - exp(-14.0 * delta))
	# stripped by the wind, its wads blow away one after another; when it stops they come back
	var gone_: float = 1.0 if state == "bare" else _windy * 0.35
	for i in _pieces.size():
		var u: float = clampf(gone_ * 1.6 - i * 0.12, 0.0, 1.0)
		_pieces[i].scale = _pieces[i].scale.lerp(Vector3.ONE * maxf(0.001, 1.0 - u), k)
		_pieces[i].position = _pieces[i].position.lerp(Vector3(0, u * 1.5, u * 6.0) * (Basis(Vector3.UP, -rotation.y)).transposed() if u > 0.0 else Vector3.ZERO, k)
	var here_: bool = state != "bare"
	for n: Node3D in [_head, _mitts[0], _mitts[1]]:
		n.visible = here_ or _pieces[0].scale.x > 0.5
	for f in _fringe:
		f.visible = here_ and floating > 0.05
	_nape.visible = here_ and thin()
	_nape.rotation.y = _t * 1.6
	_lamp.visible = state == "full"
	_lamp.scale = Vector3(0.62, 0.42, 0.62) * (1.0 + 0.12 * sin(_t * 6.0))
	_loose.emitting = state in ["shrug", "toss"] or _windy > 0.0 or state == "bare"
	_light.light_energy = lerpf(_light.light_energy, 5.0 + 1.5 * sin(_t * 9.0) if state == "full" else (2.4 if _nape.visible else 0.4), k)
	_light.light_color = Color(1.0, 0.62, 0.28) if state == "full" else Color(0.70, 0.90, 1.0)
	_light.position.y = -1.0 if state == "full" else 4.6
	if _core.visible:
		_core.global_position = home + Vector3(0.05 * sin(_t * 21.0), 5.6 + 0.04 * sin(_t * 17.0), 0.10 * sin(_t * 9.0))
	_skin.set_shader_parameter("emission", Color(0.26, 0.26, 0.32) if _hurt > 0.10 and open_() else Color(0, 0, 0))


func _going(delta: float) -> void:
	_timer -= delta
	_core.global_position += Vector3(0.6, 1.2, 2.4) * delta * clampf(2.6 - _timer, 0.0, 2.0)
	_core.scale = Vector3.ONE * clampf(_timer / 2.4, 0.01, 1.0)
	_loose.emitting = _timer > 1.0
	_shade.visible = false
	for p in _pieces:
		p.scale = p.scale.lerp(Vector3.ONE * 0.001, 1.0 - exp(-4.0 * delta))
	for n: Node3D in [_head, _mitts[0], _mitts[1]]:
		n.visible = false
	for f in _fringe:
		f.visible = false
	_nape.visible = false
	if _timer <= 0.0:
		queue_free()
