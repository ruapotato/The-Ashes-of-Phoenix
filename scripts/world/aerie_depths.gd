class_name AerieDepths
extends AerieKit
## The Aerie, its two lowest floors. y 0: the Doorstep (a door that answers to the wind), the foot of the climb, the
## Lodge, the Fledging Room. y -12: the Foot of the Windpipe, the Vent Hall, the Slats (ash in a cross-wind), the Flue
## Room (the egg goes up; key 1) and the Lungs, where the wind comes in, and where something was sitting on it.
## Also the Windpipe itself, all five floors of it.

const HOLE := 6.2                          # the hole in each ring floor of the Windpipe
const D0 := -12.0
const D2 := 12.0
const D3 := 24.0
const D4 := 36.0
const TOPS: Array[float] = [14.6, 27.6, 41.0]      # how high the column stands, as the place is mended
const FLUE := Vector3(0, D0, -32.95)
const SLOT := Vector3(0, D0, -32.50)       # where the egg must be put
const LANES: Array[float] = [-22.8, -27.0, -31.4]

const T_DOOR := "DO NOT KNOCK\n\nOnly the wind can open this door.\nKEEP THE HORN OPEN, so that the wind can blow in.\n---\nSomeone has added a note in chalk:\n\nWe covered the horn with a sail while we are away. THREE KNOTS hold it. You can cut the two low ones. The one on the mast is tied with TARRED ROPE, so keep fire away from it."
const T_KITE := "THE WEATHER KITE\n\nThis kite flies in the Windpipe.\nEVERY SHUTTER THAT IS OPEN IN THE SHAFT MAKES IT SINK. Close them, and it rises.\n\nWhen it reaches the GOLD HOOK, it winds up the lid at the top.\n(There are four shutters, one on each floor.)"
const T_LOG := "THE DIARY\n\nMonday. Good weather, windy.\nTuesday. Good weather, windy.\nWednesday. Something lay down up there.\nThursday. We can't hear the pipes anymore.\nFriday. We are all leaving until it gets better. SOMEBODY PLEASE REMEMBER THE LITTLE ONE."
const T_NAMES := "THESE BIRDS LEARNED TO FLY IN THIS ROOM\n\nBarley, from the first perch.\nTam and Tansy, from the third perch, on the same day.\nOld Drum, from the fifth perch, in his sleep.\n\nAt the bottom, in small letters: \"Not yet. But there is no hurry.\""

# the windpipe
var segs: Array[Wind] = []
var stage := 0                             # how much of the column stands (0 none, 1 to the lofts, 2 to the pipes, 3 to the sky)
var foot_vent: Vent
var shutters: Array[Dictionary] = []       # one to a floor: {n, open, slats, it, level}
# doorstep
var cock: AnimatableBody3D
var cowl: Node3D
var knots: Array = []                      # what ties the canvas over its mouth: Lashing, three of them
var _canvas: Node3D
var _cord: MeshInstance3D
var _pipe_flags: Array = []
# vent hall
var vent_a: Vent
var vent_b: Vent
var flap_to_b := false
var flap_it: Interactable
var gate_it: Interactable
var slat_gate: Node3D
var vent_lull: AerieLull
var _flap: Node3D
# flue room
var flue_wind: Wind
var flue_cross: Wind
var flue_east := false
var _flue_tails: Array = []                # [the streamers of a window, which way is in]: east, west
var b_shutter: Broken                      # the shutter of the east window, over the flue
var _flue_vane: Node3D
var chest_k1: Chest
var foot_gate: Node3D
var foot_gate_it: Interactable
# lungs
var lung_lulls: Array = []
var lung_vents: Array[Vent] = []
var valve_it: Interactable
var _valve: Node3D
# fledging room
var names_it: Interactable


static func sector(c: Vector2, r0: float, r1: float, a0: float, a1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = maxi(3, int(absf(a1 - a0) / 6.0))
	for i in n + 1:
		var a: float = deg_to_rad(lerpf(a0, a1, float(i) / n))
		out.append(c + Vector2(cos(a), sin(a)) * r1)
	for i in n + 1:
		var a: float = deg_to_rad(lerpf(a1, a0, float(i) / n))
		out.append(c + Vector2(cos(a), sin(a)) * r0)
	return out


## A balcony round part of a room's wall (degrees), `wide` across, its top at height y above the floor.
func balcony(id: String, a0: float, a1: float, wide: float, y: float, deep: float = 1.3) -> void:
	var r: Room = R(id)
	var poly := PackedVector2Array()
	var n: int = maxi(4, int(absf(a1 - a0) / 6.0))
	for i in n + 1:
		poly.append(r.edge(deg_to_rad(lerpf(a0, a1, float(i) / n)), 0.35))
	for i in n + 1:
		var k: float = float(i) / n
		poly.append(r.edge(deg_to_rad(lerpf(a1, a0, k)), -wide + 0.25 * sin(k * 9.0) + 0.9 * pow(absf(k - 0.5) * 2.0, 5.0)))
	ledge_of(poly, r.c.y + y, r.wing, deep, Vector2(r.c.x, r.c.z))


func on_wall(id: String, deg: float, off: float, y: float) -> Transform3D:
	return wall_spot(R(id), deg_to_rad(deg), off, y)


## A spot on a room's floor by the compass: degrees (0 east, 90 south) and how far in from the wall.
func spot(id: String, deg: float, off: float, y: float = 0.0) -> Vector3:
	return on_wall(id, deg, off, y).origin


# ====================================================================== the windpipe

func _build_windpipe() -> void:
	for lv in 5:
		var id: String = SHAFTS[lv]
		var r: Room = enter(id)
		var y: float = r.c.y
		# lanterns on the wall, streamers round the brink: the whole height of it can be read from any floor
		for k in 4:
			var a: float = PI * 0.25 + k * PI * 0.5 + 0.22
			if lv != 0 or k != 1:
				sconce(r, a, 3.0, 1.9, 10.0)
		if lv > 0:
			for k in 6:
				var a: float = k * TAU / 6.0 + 0.3 + lv * 0.4
				var p := Vector3(cos(a) * (HOLE + 0.12), y - 0.05, sin(a) * (HOLE + 0.12))
				streamer(p, 2.2, [RUST, BLUE, GOLDEN, CREAM][(k + lv) % 4], CREAM, 0.20).forced = Vector3.INF
			# a kerb of rope on short posts, with gaps
			for k in 12:
				if k % 3 == 2:
					continue
				var a0: float = TAU * k / 12.0 + 0.13
				var a1: float = TAU * (k + 1) / 12.0 + 0.13
				var pa := Vector3(cos(a0) * (HOLE + 0.42), y, sin(a0) * (HOLE + 0.42))
				var pb := Vector3(cos(a1) * (HOLE + 0.42), y, sin(a1) * (HOLE + 0.42))
				for p: Vector3 in [pa, pb]:
					_part(_root, MeshKit.column([[-0.1, 0.11, 0.11], [0.32, 0.08, 0.08], [0.36, 0.11, 0.11], [0.42, 0.04, 0.04]], 8), pole(), p)
				_part(_root, MeshKit.tube(MeshKit.bezier(pa + Vector3(0, 0.31, 0), pa.lerp(pb, 0.33) + Vector3(0, 0.12, 0), pa.lerp(pb, 0.67) + Vector3(0, 0.12, 0), pb + Vector3(0, 0.31, 0), 7), _same(0.035, 8), 5), rope(), Vector3.ZERO)
		_light(Vector3(0, y + 6.0, 0), Color(1.0, 0.90, 0.76), 3.0, 17.0)
	# the foot of it: a vent you could drop a house down, its slats shut
	var r0: Room = enter("shaft0")
	foot_vent = vent(Vector3(0, D0, 0), 4.7, TOPS[0] - D0, 8.0, false)
	segs.append(foot_vent.wind)
	for k in 2:
		enter(SHAFTS[2 + k * 1])
		var w := Wind.new(Vector3(9.0, TOPS[k + 1] - TOPS[k] + 0.2, 9.0), Vector3(0, 8.0, 0))
		w.position = Vector3(0, (TOPS[k + 1] + TOPS[k]) * 0.5, 0)
		w.on = false
		w.strength = 0.0
		add_child(w)
		segs.append(w)
	enter("shaft0")
	var st := StaticBody3D.new()
	_root.add_child(st)
	steps_round(st, 8.35, 10.3, deg_to_rad(48), deg_to_rad(235), D0, 0.0, rock_step())
	for k in 9:         # what holds the stair up: struts of bent pole
		var f: float = (k + 1.0) / 9.6
		var a: float = deg_to_rad(lerpf(48, 235, f))
		var y: float = lerpf(D0, 0.0, f) - 0.4
		var o := Vector3(cos(a), 0, sin(a))
		_part(_root, MeshKit.tube(PackedVector3Array([o * 8.8 + Vector3(0, y, 0), o * 9.8 + Vector3(0, y - 1.2, 0), o * 10.8 + Vector3(0, y - 1.9, 0)]), [0.10, 0.11, 0.13], 7), pole(), Vector3.ZERO)
	fluff(Vector3(2.6, D0, 1.0), 1.5, 3)
	fluff(Vector3(-3.4, D0, 3.6), 1.1, 4)
	fluff(Vector3(4.8, D0, -5.8), 1.3, 5)
	pots([spot("shaft0", 300, 1.6), spot("shaft0", 310, 1.5), spot("shaft0", 222, 1.6)])
	r0.back = Vector3(6.8, D0 + 0.3, 1.6)
	R("shaft1").back = Vector3(0, 0.3, 8.4)
	# the shutters: one to a floor
	_shutter(0, 330.0, 2)
	_shutter(1, 315.0, 3)
	_shutter(2, 135.0, 4)
	_shutter(3, 315.0, 7)
	_say("shaft1", "A huge shaft goes up through all the floors. There is a lid on it, far above.\n\nThe air in there is not moving.\n---\nFlick: \"This is the Windpipe. Be careful, Ember, that's a really big hole!\"")


func rock_step() -> ShaderMaterial:
	return stone("shaft")


## Louvres in the wall of the shaft, so many slats to the frame, and an oar to work them.
func _shutter(level: int, deg: float, n: int) -> void:
	var id: String = SHAFTS[level]
	enter(id)
	var t: Transform3D = on_wall(id, deg, 1.05, 0.0)
	var hold := Node3D.new()
	hold.transform = t
	_root.add_child(hold)
	var high: float = 0.40 * n + 0.3
	var base: float = 1.0
	var wide := 2.3
	_part(hold, MeshKit.round_box(Vector3(wide, high, 0.10), 0.04), soot_mat(), Vector3(0, base + high * 0.5, -0.20))
	for sx: float in [-1.0, 1.0]:          # it stands on feet, and is stayed back to the rock
		_part(hold, MeshKit.tube(PackedVector3Array([Vector3(sx * wide * 0.52, 0.0, 0.10), Vector3(sx * wide * 0.52, base, 0.0)]), [0.12, 0.09], 7), brass(), Vector3.ZERO)
		_part(hold, MeshKit.tube(PackedVector3Array([Vector3(sx * wide * 0.5, base + high, 0.0), Vector3(sx * wide * 0.5, base + high + 0.2, -1.2)]), [0.07, 0.07], 6), brass(), Vector3.ZERO)
	var fr: Array = []
	for sx: float in [-1.0, 1.0]:
		fr.append([MeshKit.tube(PackedVector3Array([Vector3(sx * wide * 0.52, base - 0.25, 0), Vector3(sx * wide * 0.54, base + high * 0.5, 0.03), Vector3(sx * wide * 0.52, base + high + 0.2, 0)]), _same(0.10, 3), 7), Transform3D.IDENTITY])
	for sy: float in [0.0, 1.0]:
		fr.append([MeshKit.tube(PackedVector3Array([Vector3(-wide * 0.62, base + high * sy, 0.02), Vector3(wide * 0.62, base + high * sy + 0.03, 0.02)]), _same(0.09, 2), 7), Transform3D.IDENTITY])
	_part(hold, bunch(fr), brass(), Vector3.ZERO)
	var slats: Array = []
	for k in n:
		var s := Node3D.new()
		s.position = Vector3(0, base + 0.15 + 0.40 * (k + 0.5), 0.02)
		hold.add_child(s)
		_part(s, MeshKit.round_box(Vector3(wide * 0.97, 0.36, 0.05), 0.02, 0.015, k), cloth([RUST, CREAM][k % 2]), Vector3.ZERO)
		_part(s, MeshKit.tube(PackedVector3Array([Vector3(-wide * 0.5, 0, 0.03), Vector3(wide * 0.5, 0, 0.03)]), [0.03, 0.03], 5), pole(), Vector3.ZERO)
		slats.append(s)
	var rag := streamer(t * Vector3(wide * 0.62, base + high + 0.15, 0.1), 1.0, GOLDEN, CREAM, 0.14)
	var d: Dictionary = {"n": n, "open": true, "slats": slats, "level": level, "rag": rag, "arm": null, "it": null}
	var l: Array = lever(t * Vector3(-1.85, 0, 0.55), t.basis.get_euler().y, "Work the shutter", func() -> void: _work_shutter(level), 2.0)
	d["it"] = l[0]
	d["arm"] = l[1]
	shutters.append(d)
	_set_shutter(level, true, true)


func _set_shutter(level: int, open: bool, at_once: bool) -> void:
	var d: Dictionary = shutters[level]
	d["open"] = open
	(d["it"] as Interactable).prompt = "%s the shutter (%d slats)" % ["Shut" if open else "Open", int(d["n"])]
	for s: Node3D in d["slats"]:
		var want: float = 1.25 if open else 0.0
		if at_once:
			s.rotation.x = want
		else:
			create_tween().tween_property(s, "rotation:x", want, 0.5)
	(d["rag"] as Streamer).forced = (d["rag"] as Streamer).global_basis.z * 5.0 if open and stage > 0 and is_inside_tree() else Vector3.ZERO
	if at_once:
		(d["arm"] as Node3D).rotation.x = 0.55 if open else -0.5
	else:
		throw_arm(d["arm"], open)


func _work_shutter(level: int) -> void:
	_set_shutter(level, not bool(shutters[level]["open"]), false)


## What the four shutters let out between them, in slats.
func bled() -> int:
	var n := 0
	for d in shutters:
		if bool(d["open"]):
			n += int(d["n"])
	return n


## How much of the great column stands.
func set_stage(n: int, at_once: bool = false) -> void:
	stage = n
	foot_vent.set_open(n >= 1, at_once)
	for i in range(1, 3):
		segs[i].on = n >= i + 1
		if at_once:
			segs[i].strength = 1.0 if segs[i].on else 0.0
	for i in shutters.size():
		_set_shutter(i, bool(shutters[i]["open"]), true)


# ====================================================================== the doorstep

func _build_doorstep() -> void:
	var r: Room = enter("doorstep")
	r.back = Vector3(0, 0.3, 33.0)
	var blow := Wind.new(Vector3(30, 5.5, 11), Vector3(4.5, 0, 0))
	blow.position = Vector3(0, 3.4, 31.0)
	_root.add_child(blow)
	for e: Array in [[Vector3(-9.0, 0, 33.2), 4.4, RUST], [Vector3(9.6, 0, 32.4), 5.0, BLUE], [Vector3(-3.8, 0, 35.6), 3.6, GOLDEN], [Vector3(5.0, 0, 36.0), 3.9, RUST]]:
		mast_pole(e[0], e[1])
		streamer((e[0] as Vector3) + Vector3(0, float(e[1]) - 0.1, 0), 2.6, e[2], CREAM, 0.34)
	# the cowl on its turntable, and its pipe along the ground to the door
	var tt := StaticBody3D.new()
	tt.position = Vector3(5.6, 0, 27.2)
	_root.add_child(tt)
	_part(tt, MeshKit.column([[0.0, 1.05, 1.05], [0.16, 1.0, 1.0], [0.22, 0.80, 0.80], [0.60, 0.42, 0.42], [1.3, 0.34, 0.34], [1.5, 0.46, 0.46], [1.62, 0.44, 0.44]], 18), clay(), Vector3.ZERO)
	WorldProps.cyl(tt, 0.60, 2.6)
	cowl = Node3D.new()
	cowl.position.y = 1.6
	tt.add_child(cowl)
	_horn(cowl)
	_part(_root, MeshKit.tube(PackedVector3Array([Vector3(5.6, 0.14, 27.0), Vector3(5.2, 0.20, 24.4), Vector3(4.2, 0.22, 21.6), Vector3(3.3, 0.26, 20.0), Vector3(2.8, 1.2, 19.3), Vector3(2.7, 2.4, 19.0)]), [0.34, 0.27, 0.27, 0.27, 0.25, 0.30], 12), clay(), Vector3.ZERO)
	for p: Vector3 in [Vector3(5.2, 0.20, 24.4), Vector3(4.2, 0.22, 21.6)]:
		_part(_root, loop(0.31, 0.31, Vector2(0.05, 0.07), 16, 5), brass(), p).rotation = Vector3(PI * 0.5, 0.35, 0)
	for k in 3:
		_pipe_flags.append(streamer(Vector3(2.55 - k * 0.12, 2.75 + 0.12 * k, 19.05), 1.3, [GOLDEN, CREAM, RUST][k], CREAM, 0.14))
	var pipe_body := StaticBody3D.new()
	_root.add_child(pipe_body)
	cowl.rotation.y = -PI * 0.5                # (it looks west, into the wind. It always has)
	_tie_up_horn(tt)
	carving(Vector3(-3.6, 0, 22.4), 0.35, T_DOOR, "Read the door-board")
	cock = cock_door(way_point("doorstep", "shaft1", 0.10), true, false)
	_light(Vector3(0, 5.0, 26), Color(1.0, 0.86, 0.68), 2.6, 16.0)
	dress_room("doorstep", 5, [Vector3(5.6, 0, 20), Vector3(-3.6, 0, 20)])
	basket(Vector3(-7.6, 0, 26.0), 1.1, 2)
	coil(Vector3(-6.4, 0, 27.0), 0.5, 6)
	pots([Vector3(10.6, 0, 26.6), Vector3(11.4, 0, 27.6), Vector3(-11.0, 0, 28.2)])
	_say("doorstep", "You are standing on a small ledge, very high up. In front of you there is a big round door with a face on it.\n---\nFlick: \"We're really high up. Please don't go near the edge.\"", func() -> bool: return not done("cock"))


## A bare pole stepped in a ring of stones.
func mast_pole(pos: Vector3, tall: float) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	_root.add_child(b)
	_part(b, MeshKit.tube(PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0.05, tall * 0.5, 0.03), Vector3(0, tall, 0)]), [0.10, 0.08, 0.05], 8), pole(), Vector3.ZERO)
	_part(b, _ball, brass(), Vector3(0, tall + 0.05, 0), Vector3.ONE * 0.10)
	for k in 6:
		var a: float = TAU * k / 6.0 + pos.x
		_part(b, MeshKit.blob(k, 0.2, 1.4, 0.4), stone(_wing()), Vector3(cos(a) * 0.30, 0.08, sin(a) * 0.30), Vector3(0.21, 0.17, 0.19))
	WorldProps.cyl(b, 0.22, tall * 0.8)


## A cowl: a horn of clay and brass that looks along +z.
func _horn(at: Node3D, s: float = 1.0) -> void:
	_part(at, MeshKit.tube(MeshKit.bezier(Vector3(0, 0, 0), Vector3(0, 0.75, -0.15) * s, Vector3(0, 0.95, 0.15) * s, Vector3(0, 0.95, 1.15) * s, 10), [0.36 * s, 0.38 * s, 0.41 * s, 0.45 * s, 0.50 * s, 0.56 * s, 0.63 * s, 0.72 * s, 0.84 * s, 1.0 * s, 1.18 * s], 20, Vector3.RIGHT, true, false), _mat("horn", func() -> ShaderMaterial: return Mats.toon(Color(0.84, 0.50, 0.30), {"color2": Color(0.96, 0.72, 0.46), "gradient": 1.0, "outline": 0.0, "double_sided": true, "grain": 0.25, "grain_scale": 5.0})), Vector3.ZERO)
	_part(at, loop(1.18 * s, 1.18 * s, Vector2(0.07, 0.09) * s, 30, 7), brass(), Vector3(0, 0.95, 1.15) * s).rotation.x = PI * 0.5
	_part(at, loop(0.40 * s, 0.40 * s, Vector2(0.06, 0.08) * s, 20, 6), brass(), Vector3(0, 0.03, 0) * s)


## A rope from the canvas to something it is made fast to, with a fat knot where a blade - or a spark - can get at it.
class Lashing extends StaticBody3D:
	signal parted
	var cut := false
	var fuse := PackedVector3Array()       # a tarred cord that comes down from it, foot first: fire takes it, a blade does not
	var _burning := false
	var _rope: MeshInstance3D
	var _knot: Node3D

	func _init(at: Vector3, to: Vector3, m: Material, m_knot: Material) -> void:
		add_to_group("flare_target")
		position = at
		_rope = MeshInstance3D.new()
		var far: Vector3 = to - at
		_rope.mesh = MeshKit.tube(PackedVector3Array([Vector3.ZERO, far * 0.5 - Vector3(0, 0.05, 0), far]), [0.05, 0.045, 0.05], 7)
		_rope.material_override = m
		add_child(_rope)
		_knot = Node3D.new()
		add_child(_knot)
		for k in 3:
			var mi := MeshInstance3D.new()
			mi.mesh = MeshKit.ring(0.13, 0.13, Vector2(0.055, 0.055), 18, 7)
			mi.material_override = m_knot
			mi.rotation = Vector3(k * 1.1, k * 0.8, 0.4)
			_knot.add_child(mi)
		for sx: float in [-1.0, 1.0]:
			var tail := MeshInstance3D.new()
			tail.mesh = MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(sx * 0.14, -0.12, 0.05), Vector3(sx * 0.17, -0.36, 0.08)]), [0.04, 0.035, 0.05], 6)
			tail.material_override = m_knot
			_knot.add_child(tail)
		var cs := CollisionShape3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 0.34
		cs.shape = ball
		add_child(cs)

	func take_hit(_from: Node3D, _dmg: int) -> void:
		if fuse.is_empty():
			part()

	func on_flare(at: Vector3) -> void:
		if fuse.is_empty():
			if at.distance_to(global_position) < 1.5:
				part()
		elif not _burning and Vector2(at.x - fuse[0].x, at.z - fuse[0].z).length() < 1.9 and at.y < fuse[0].y + 1.6:
			_burn()

	## The fire goes up the cord to the knot.
	func _burn() -> void:
		_burning = true
		Sfx.play("flame", -4.0, 1.2)
		var fire := FoeKit.motes(Color(1.0, 0.62, 0.20), 44, 1.2, 0.13, 0.5)
		fire.gravity = Vector3(0, 1.6, 0)
		fire.emission_sphere_radius = 0.10
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.6, 0.25)
		glow.light_energy = 2.6
		glow.omni_range = 5.0
		fire.add_child(glow)
		get_parent().add_child(fire)
		fire.global_position = fuse[0]
		fire.emitting = true
		var tw := create_tween()
		for i in range(1, fuse.size()):
			tw.tween_property(fire, "global_position", fuse[i], 1.1 / (fuse.size() - 1))
		tw.tween_callback(func() -> void:
			fire.emitting = false
			glow.queue_free()
			part())
		tw.tween_interval(0.8)
		tw.tween_callback(fire.queue_free)

	func part(at_once: bool = false) -> void:
		if cut:
			return
		cut = true
		remove_from_group("flare_target")
		collision_layer = 0
		if at_once:
			visible = false
			return
		Sfx.play("swing", -6.0, 1.5)
		Sfx.play("rustle", -6.0, 1.3)
		var tw := create_tween()
		tw.tween_property(_rope, "scale", Vector3(0.02, 0.02, 0.02), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_knot, "position:y", -0.6, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_knot, "scale", Vector3.ONE * 0.05, 0.35)
		tw.tween_callback(func() -> void: visible = false)
		parted.emit()


## The horn's mouth has a canvas over it, tied down in three places: to a peg on either side, and to the mast in front.
func _tie_up_horn(tt: StaticBody3D) -> void:
	var mouth := Vector3(5.6 - 1.15, 1.6 + 0.95, 27.2)
	_canvas = Node3D.new()
	_canvas.position = mouth
	_canvas.rotation.y = -PI * 0.5             # (its own +z looks out of the mouth)
	_root.add_child(_canvas)
	var prof: Array = [[-0.30, 1.26, 1.26], [-0.06, 1.33, 1.33], [0.06, 1.28, 1.28], [0.12, 0.90, 0.90], [0.05, 0.45, 0.45], [0.0, 0.02, 0.02]]      # (the wind has pushed it in, in the middle)
	_part(_canvas, MeshKit.column(prof, 26, false, false), cloth(CREAM), Vector3.ZERO).rotation.x = PI * 0.5
	_part(_canvas, loop(1.33, 1.33, Vector2(0.05, 0.06), 30, 6), rope(), Vector3(0, 0, -0.05)).rotation.x = PI * 0.5
	for k in 9:
		var a: float = TAU * k / 9.0 + 0.2
		var hem := _part(_canvas, poly_mesh(PackedVector2Array([Vector2(-0.24, 0.0), Vector2(0.24, 0.0), Vector2(0.17, -0.34), Vector2(-0.12, -0.42)]), 0.03), cloth(CREAM if k % 2 == 0 else RUST), Vector3(cos(a) * 1.28, sin(a) * 1.28, -0.24))
		hem.rotation = Vector3(-0.5, 0, a + PI * 0.5)
	var mast := Vector3(1.9, 0, 27.2)
	mast_pole(mast, 4.9)
	var spots: Array = [[Vector3(3.1, 0.95, 29.7), mouth + Vector3(-0.05, -0.75, 1.05)], [Vector3(3.1, 0.95, 24.7), mouth + Vector3(-0.05, -0.75, -1.05)], [mast + Vector3(0.16, 4.35, 0), mouth + Vector3(-0.05, 1.30, 0)]]
	for i in 3:
		var k := Lashing.new(spots[i][0], spots[i][1], rope(), cloth([RUST, BLUE, GOLDEN][i]))
		_root.add_child(k)
		knots.append(k)
		k.parted.connect(_knot_gone.bind(i))
		if i < 2:
			var foot: Vector3 = spots[i][0]
			_part(_root, MeshKit.tube(PackedVector3Array([Vector3(foot.x - 0.10, -0.1, foot.z), Vector3(foot.x, 0.6, foot.z), Vector3(foot.x + 0.02, 0.92, foot.z)]), [0.13, 0.10, 0.08], 8), pole(), Vector3.ZERO)
	# the last of them is made fast with a tarred cord, wound down the mast to where a person can reach it
	var cord := PackedVector3Array()
	for i in 41:
		var u: float = i / 40.0
		var a: float = u * TAU * 5.0 + PI
		cord.append(mast + Vector3(cos(a) * 0.15, lerpf(0.75, 4.30, u), sin(a) * 0.15))
	(knots[2] as Lashing).fuse = cord
	_cord = _part(_root, MeshKit.tube(cord, _same(0.045, 41), 6), Mats.toon(Color(0.10, 0.08, 0.08), {"spec": 0.7, "outline": 0.0}), Vector3.ZERO)
	_part(_root, MeshKit.tube(PackedVector3Array([mast + Vector3(-0.15, 0.75, 0), mast + Vector3(-0.32, 0.60, 0.05), mast + Vector3(-0.38, 0.30, 0.02)]), [0.045, 0.05, 0.075], 7), Mats.toon(Color(0.10, 0.08, 0.08), {"spec": 0.7, "outline": 0.0}), Vector3.ZERO).name = "CordTail"
	tt.set_meta("no_grab", true)


func _knot_gone(i: int) -> void:
	mark("knot%d" % i)
	if i == 2:
		_burnt_cord()
	var left: int = knots.filter(func(k: Lashing) -> bool: return not k.cut).size()
	if left > 0:
		create_tween().tween_property(_canvas, "rotation:z", _canvas.rotation.z + (0.16 if i == 0 else -0.16), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if left == 1 and not (knots[2] as Lashing).cut:
			tell("Only the knot at the top of the mast is left.\n---\nFlick: \"You can't reach that one with your sword. But the cord comes all the way down the mast, and tar burns really well.\"")
		else:
			GameState.toast("One knot left" if left == 1 else "Two knots left")
		return
	if done("cock"):
		return
	mark("cock")
	# the wind takes it off her hands
	Sfx.play("swing", -2.0, 0.4)
	Sfx.play("rustle", 0.0, 0.6)
	var tw := create_tween()
	tw.tween_property(_canvas, "position", _canvas.position + Vector3(-0.7, 1.5, 0.3), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_canvas, "rotation", Vector3(-1.2, -PI * 0.5, 0.4), 0.35)
	tw.tween_property(_canvas, "position", Vector3(24.0, 9.0, 33.0), 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_canvas, "rotation", Vector3(-9.0, 2.0, 5.0), 1.9)
	tw.tween_callback(func() -> void: _canvas.visible = false)
	get_tree().create_timer(1.3, false).timeout.connect(func() -> void:
		_open_cock(false)
		tell("The wind blows into the horn and along the pipe. The big door turns on its pin, and now you can walk past it.\n---\nFlick: \"It worked! Come on, let's go in.\""))


func _burnt_cord() -> void:
	_cord.visible = false
	var tail := _cord.get_parent().find_child("CordTail", false, false) as Node3D
	if tail != null:
		tail.visible = false


func _open_cock(at_once: bool) -> void:
	turn_door(cock, true, at_once)
	for s: Streamer in _pipe_flags:
		s.forced = Vector3(-4.0, 2.5, 1.0)
	if at_once:
		_canvas.visible = false
		for k: Lashing in knots:
			k.part(true)
		_burnt_cord()


# ====================================================================== the lodge

func _build_lodge() -> void:
	var r: Room = enter("lodge")
	r.back = Vector3(20.2, 0.3, 0)
	carving(Vector3(27.4, 0, -4.9), 0.0, T_KITE, "Read the notice")
	carving(Vector3(31.8, 0, 3.4), PI + 0.7, T_LOG, "Read the log")
	# a table with the whole Windpipe on it, in little: five hoops on a stand, and a kite on a thread
	var tb := StaticBody3D.new()
	tb.position = Vector3(26.0, 0, 0.6)
	_root.add_child(tb)
	_part(tb, MeshKit.column([[0.72, 1.05, 1.05], [0.80, 1.12, 1.12], [0.86, 1.08, 1.08]], 22), pole(), Vector3.ZERO)
	for k in 3:
		var a: float = k * TAU / 3.0
		_part(tb, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.5, 0.75, sin(a) * 0.5), Vector3(cos(a) * 0.62, 0.35, sin(a) * 0.62), Vector3(cos(a) * 0.86, 0.0, sin(a) * 0.86)]), [0.07, 0.06, 0.08], 6), pole(), Vector3.ZERO)
	for k in 5:
		_part(tb, loop(0.46, 0.46, Vector2(0.09, 0.02), 26, 6), clay([Color(0.50, 0.32, 0.42), Color(0.90, 0.60, 0.40), Color(0.20, 0.56, 0.56), Color(0.12, 0.40, 0.44), Color(0.96, 0.80, 0.58)][k]), Vector3(0, 0.95 + k * 0.42, 0))
	for k in 4:
		var a: float = k * TAU / 4.0 + 0.4
		_part(tb, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.52, 0.86, sin(a) * 0.52), Vector3(cos(a) * 0.52, 2.75, sin(a) * 0.52)]), [0.018, 0.018], 5), brass(), Vector3.ZERO)
	var toy := Node3D.new()
	toy.position = Vector3(0, 2.05, 0)
	tb.add_child(toy)
	kite(toy, "diamond", 0.17, false)
	_part(tb, MeshKit.tube(PackedVector3Array([Vector3(0, 0.88, 0), Vector3(0.03, 1.4, 0), Vector3(0, 1.95, 0)]), _same(0.008, 3), 4), rope(), Vector3.ZERO)
	WorldProps.cyl(tb, 1.05, 0.9)
	# a hammock, still with the shape of somebody in it
	hammock(spot("lodge", 38, 0.9, 1.5), spot("lodge", 82, 0.9, 1.5), 0.55, Color(0.94, 0.84, 0.62))
	var c := Chest.new("", "You find forty sunstones in a handkerchief, and a note: \"For the ferry home.\"")
	c.position = spot("lodge", 318, 1.5)
	c.rotation.y = -PI * 0.5 - 0.8 + PI * 0.25
	_root.add_child(c)
	c.opened.connect(func() -> void: GameState.add_sunstones(40))
	keep_chest(c, "ferry")
	_light(Vector3(27, 4.4, 0), Color(1.0, 0.84, 0.56), 3.0, 12.0)
	dress_room("lodge", 7, [spot("lodge", 38, 0), spot("lodge", 82, 0), spot("lodge", 318, 0), spot("lodge", 60, 0), Vector3(27.4, 0, -7)])
	pots([spot("lodge", 200, 1.4), spot("lodge", 210, 1.6)])


func hammock(a: Vector3, b: Vector3, sag: float, c: Color) -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var side: Vector3 = (b - a).normalized().cross(Vector3.UP)
	for i in 17:
		var u: float = i / 16.0
		var in_: float = clampf((u - 0.12) / 0.76, 0.0, 1.0)
		var mid: Vector3 = a.lerp(b, lerpf(0.12, 0.88, u)) - Vector3(0, sag * 4.0 * in_ * (1.0 - in_) * 0.85 + 0.25, 0)
		for j in 7:
			var v: float = j / 6.0 * 2.0 - 1.0
			var w: float = 0.16 + 0.42 * sin(PI * clampf(u * 0.9 + 0.05, 0.0, 1.0))
			verts.append(mid + side * v * w + Vector3(0, v * v * 0.28 + 0.02 * sin(u * 30.0 + j), 0))
			uvs.append(Vector2(j / 6.0, u))
	for i in 16:
		for j in 6:
			var p0: int = i * 7 + j
			idx.append_array(PackedInt32Array([p0, p0 + 7, p0 + 1, p0 + 7, p0 + 8, p0 + 1]))
	_part(_root, MeshKit.build(verts, uvs, idx), cloth(c), Vector3.ZERO)
	var cords: Array = []
	for e: Array in [[a, 0], [b, 16]]:
		for j in 7:
			cords.append([MeshKit.tube(PackedVector3Array([e[0], (e[0] as Vector3).lerp(verts[int(e[1]) * 7 + j], 0.5), verts[int(e[1]) * 7 + j]]), [0.015, 0.012, 0.012], 4), Transform3D.IDENTITY])
		cords.append([WorldProps.ball(), Transform3D(Basis.from_scale(Vector3.ONE * 0.09), e[0])])
	_part(_root, bunch(cords), rope(), Vector3.ZERO)


# ====================================================================== the fledging room

func _build_fledge() -> void:
	var r: Room = enter("fledge")
	r.back = Vector3(0, 0.3, -20.6)
	# five perches going up round the wall, each a little further than the last, worn thin in the middle by small feet
	for k in 5:
		var a: float = deg_to_rad(150 + k * 36.0 if k < 3 else 190.0 + k * 40.0)
		var y: float = 1.1 + k * 1.15
		var t: Transform3D = wall_spot(r, a, 0.3, 0.0)
		var from: Vector3 = t * Vector3(0, y, 0)
		var to: Vector3 = t * Vector3(0, y + 0.08, 1.9 + 0.2 * k)
		_part(_root, MeshKit.tube(PackedVector3Array([from, from.lerp(to, 0.4), from.lerp(to, 0.7), to]), [0.12, 0.10, 0.07, 0.10], 8), pole(), Vector3.ZERO)
		_part(_root, MeshKit.tube(PackedVector3Array([t * Vector3(0, y - 0.9, 0.0), t * Vector3(0, y - 0.05, 0.9)]), [0.07, 0.06], 6), pole(), Vector3.ZERO)
		# (no numbers and no colours on them: there is nothing here to work out)
		streamer(to + Vector3(0, -0.05, 0), 0.8, CREAM, CREAM, 0.12)
		if k == 2:
			nest(t * Vector3(0, y + 0.02, 0.62), 0.34)
	names_it = carving(Vector3(3.9, 0, -23.6), -0.5, T_NAMES + "\n---\nFlick is quiet for a moment.\n---\nFlick: \"The people here were really nice to us birds.\"", "Read the names")
	# the top shelf, for later: only wings will get her there
	balcony("fledge", 236, 304, 3.0, 7.3)
	var shard := Chest.new("aerie_shard", "Under a lot of small feathers, you find an EMBER SHARD. It is still warm.")
	shard.position = spot("fledge", 270, 1.5, 7.3)
	_root.add_child(shard)
	shard.opened.connect(func() -> void: GameState.add_shard())
	for q: Vector2 in [Vector2(-4.6, -30.0), Vector2(4.2, -31.4), Vector2(-1.0, -27.6)]:
		nest(Vector3(q.x, 0, q.y), 0.55)
	_light(Vector3(0, 5.0, -27), Color(1.0, 0.88, 0.70), 3.0, 14.0)
	litter(r, 26, 8, Color(1.0, 0.80, 0.52))
	dress_room("fledge", 5, [spot("fledge", 270, 0)])
	pots([Vector3(-6.6, 0, -23.0), Vector3(-7.0, 0, -24.2)])
	_pack("fledge", "fledge", [["m", Vector3(-3, 3.4, -28)], ["m", Vector3(3, 4.0, -30)], ["d", Vector3(0, 0.1, -29)]])


# ====================================================================== the vent hall

func _build_vents() -> void:
	var r: Room = enter("vents")
	r.back = Vector3(19.6, D0 + 0.3, 0)
	var c := Vector3(28, D0, 0)
	vent_a = vent(c + Vector3(-3.0, 0, -2.6), 1.7, 8.0, 7.0, true)
	vent_b = vent(c + Vector3(5.0, 0, 3.0), 1.7, 9.4, 7.0, false)
	# one fat pipe out of the wall, and a flap where it parts in two
	var fork := c + Vector3(1.0, 0.35, -0.4)
	_part(_root, MeshKit.tube(PackedVector3Array([spot("vents", 74, -0.3, 0.7), spot("vents", 74, 1.4, 0.6), fork + Vector3(0.3, 0.05, 2.0), fork]), [0.62, 0.55, 0.50, 0.46], 14), clay(Color(0.60, 0.36, 0.36)), Vector3.ZERO)
	_part(_root, MeshKit.tube(PackedVector3Array([fork, fork + Vector3(-1.4, -0.12, -0.6), vent_a.position + Vector3(1.5, 0.10, 0.6)]), [0.44, 0.34, 0.30], 12), clay(Color(0.60, 0.36, 0.36)), Vector3.ZERO)
	_part(_root, MeshKit.tube(PackedVector3Array([fork, fork + Vector3(1.4, -0.12, 0.8), vent_b.position + Vector3(-1.4, 0.10, -0.9)]), [0.44, 0.34, 0.30], 12), clay(Color(0.60, 0.36, 0.36)), Vector3.ZERO)
	var pb := StaticBody3D.new()
	_root.add_child(pb)
	WorldProps.cyl(pb, 0.6, 0.9, fork - Vector3(0, 0.35, 0))
	_flap = Node3D.new()
	_flap.position = fork + Vector3(0, 0.45, 0)
	_root.add_child(_flap)
	_part(_flap, MeshKit.column([[0.0, 0.08, 0.08], [0.55, 0.06, 0.06]], 8), brass(), Vector3.ZERO)
	_part(_flap, poly_mesh(PackedVector2Array([Vector2(0.0, 0.12), Vector2(1.0, 0.32), Vector2(0.0, 0.52)]), 0.0), cloth(GOLDEN), Vector3.ZERO)
	balcony("vents", 204, 250, 2.8, 4.8)
	balcony("vents", 322, 376, 3.0, 6.2)
	flap_it = lever(spot("vents", 222, 1.6, 4.8), 0.9, "Throw the flap", _throw_flap)[0]
	gate_it = lever(spot("vents", 350, 1.6, 6.2), -PI * 0.5, "Wind up the gate", func() -> void:
		if done("ventgate"):
			return
		mark("ventgate")
		_lift_bars(slat_gate)
		tell("Below you, the bars go up."))[0]
	slat_gate = bars(way_point("vents", "slats", 0.3) + Vector3(0, 1.8, 0), Vector3(4.1, 3.6, 0.12))
	carving(c + Vector3(-7.0, 0, -4.2), 0.5, "THE AIR VENTS\n\nThere is only ONE wind here. When it blows out of one vent, it does not blow out of the others.\n\nHold {jump} to spread your wings, and it will carry you up. If a vent does not blow, something is probably SITTING on it.", "Read the caution")
	_light(c + Vector3(0, 5.4, 0), Color(1.0, 0.74, 0.54), 3.0, 14.0)
	_light(c + Vector3(5, 1.6, 3), Color(0.86, 0.70, 1.0), 1.4, 7.0)
	dress_room("vents", 8, [spot("vents", 74, 0), spot("vents", 220, 0), spot("vents", 350, 0)])
	pots([spot("vents", 110, 1.5), spot("vents", 118, 1.5), spot("vents", 40, 1.5)])
	_say("vents", "There is a hole in the middle of the floor, and wind is blowing up out of it.")
	_say("vents", "Flick: \"That grey pile over there has a face! I think it's asleep.\"", func() -> bool: return ember_near(vent_b.global_position, 7.0))


func _spawn_lulls() -> void:
	if not done("ventgate"):
		vent_lull = AerieLull.new()
		vent_lull.position = vent_b.global_position + Vector3(0, 0.12, 0)
		add_child(vent_lull)
		vent_b.sitters = [vent_lull]
	if not done("wind"):
		for v in lung_vents:
			var l := AerieLull.new(1.15)
			l.position = v.global_position + Vector3(0, 0.12, 0)
			add_child(l)
			v.sitters = [l]
			lung_lulls.append(l)
			l.died.connect(_on_lung_lull)


func ember_near(p: Vector3, d: float) -> bool:
	var e: EmberPlayer = player()
	return e != null and e.global_position.distance_to(p) < d


func _throw_flap() -> void:
	flap_to_b = not flap_to_b
	Sfx.play("block", -7.0, 0.8)
	_show_flap(false)
	if flap_to_b and once("flap"):
		tell("The wind in front of you stops. On the other side of the room, something heavy grunts in its sleep." if vent_b.blocked() else "The wind in front of you stops, and it starts to blow on the other side of the room.")


func _show_flap(at_once: bool) -> void:
	vent_a.set_open(not flap_to_b, at_once)
	vent_b.set_open(flap_to_b, at_once)
	var want: float = atan2(-0.8, 1.4) if flap_to_b else atan2(0.6, -1.4)
	if at_once:
		_flap.rotation.y = want
	else:
		create_tween().tween_property(_flap, "rotation:y", want, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _lift_bars(b: Node3D, up: float = 3.7) -> void:
	if b == null or not is_instance_valid(b):
		return
	Sfx.play("ring", -6.0, 0.6)
	var tw := create_tween()
	tw.tween_property(b, "position:y", b.position.y + up, 1.0)
	tw.tween_callback(b.queue_free)


# ====================================================================== the slats: ash in a cross-wind

func _build_slats() -> void:
	var r: Room = enter("slats")
	r.back = Vector3(34.0, D0 + 0.3, -21.6)
	pit("slats", _slat_pit(), 4.0)
	var y: float = D0
	# a fence of bars along each brink, and between them only air
	_grate(Vector3(31.7, y + 2.2, -25.6), Vector3(0.12, 4.4, 14.6))
	_grate(Vector3(22.3, y + 2.2, -27.0), Vector3(0.12, 4.4, 17.0))
	var st := StaticBody3D.new()
	_root.add_child(st)
	steps_straight(st, Vector3(26.0, y - 4.0, -33.9), Vector3(31.3, y, -33.9), 1.6, stone("roots"))
	# three lanes of wind across it. Tell them apart by what is tied to the bars.
	for k in 3:
		var z: float = LANES[k]
		var push: Vector3 = [Vector3(52, 3, 0), Vector3(0, -30, 0), Vector3(-46, 9.0, 0)][k]
		var show_: Vector3 = [Vector3(7, 0, 0), Vector3(0, -6, 0), Vector3(-7, 0, 0)][k]
		var d := Draft.new(Vector3(13.4, 4.6, 3.4), push)
		d.position = Vector3(27.0, y + 1.6, z)
		_root.add_child(d)
		for ch in d.get_children():
			(ch as Node3D).visible = false            # (this is not the forge: the air here is cold)
		var w := Wind.new(Vector3(9.2, 3.6, 3.0), show_ * 0.6)
		w.position = Vector3(27.0, y + 1.6, z)
		_root.add_child(w)
		for sx: float in [31.7, 22.3]:
			for j in 3:
				var s := streamer(Vector3(sx, y + 1.2 + j * 1.1, z + (j - 1) * 0.6), 1.3, [RUST, CREAM, GOLDEN][j], CREAM, 0.16)
				s.forced = show_
	# canvas screens hung between the lanes
	for z: float in [-24.9, -29.2]:
		for k in 2:
			sail(_root, Vector3(25.0 + k * 4.2, y + 4.6, z), 3.6, 4.2, [Color(0.40, 0.24, 0.48), Color(0.96, 0.70, 0.44)][k], 0.25)
	carving(Vector3(35.6, 0 + y, -29.0), -PI * 0.5, "THE DUST ROOM\n\nThe wind carries all the ash and dust through here, on its way OUT.\nSome of it falls into the pit in the middle.", "Read the board")
	_light(Vector3(34, y + 4.4, -26), Color(1.0, 0.76, 0.56), 2.4, 11.0)
	_light(Vector3(22.0, y + 4.4, -28), Color(1.0, 0.76, 0.56), 2.0, 9.0)
	_light(Vector3(27, y - 1.8, -28), Color(0.70, 0.56, 1.0), 1.6, 10.0)
	fluff(Vector3(24.6, y - 4.0, -24.0), 1.3, 61)
	fluff(Vector3(28.6, y - 4.0, -30.6), 1.6, 62)
	dress_room("slats", 6, [Vector3(37, 0, -29), Vector3(27, 0, -36)])
	_pack("slats", "slats", [["c", Vector3(35.5, y + 0.3, -26)], ["c", Vector3(34.0, y + 0.3, -31)]])
	_say("slats", "Flick: \"There are bars on that side and bars on this side, and wind in between. You can fly through as ash! I'm coming too, so please hold on to me.\"")


func _slat_pit() -> PackedVector2Array:
	return rect_poly(22.6, 31.4, -34.8, -19.6)


# ====================================================================== the flue room: the egg goes up

func _build_flue() -> void:
	var r: Room = enter("flue")
	r.back = Vector3(6.6, D0 + 0.3, -27)
	var y: float = D0
	# the flue: a clay chimney with a mouth no higher than a loaf
	var f := StaticBody3D.new()
	f.position = Vector3(FLUE.x, y, FLUE.z)
	_root.add_child(f)
	var red := clay(Color(0.70, 0.38, 0.30))
	for e: Array in [[Vector3(-0.80, 2.6, 0), Vector3(0.5, 5.2, 1.9)], [Vector3(0.80, 2.6, 0), Vector3(0.5, 5.2, 1.9)], [Vector3(0, 2.6, -0.95), Vector3(1.2, 5.2, 0.5)], [Vector3(0, 3.05, 0.80), Vector3(1.2, 4.3, 0.30)]]:
		WorldProps.collider(f, e[1], e[0])
	# (seen as one round-shouldered stack of drums, with a window of slots up the front of it)
	for k in 6:
		var y0: float = 0.92 + k * 0.72
		var ring_ := PackedVector3Array()
		for i in 25:
			var a: float = TAU * i / 24.0
			ring_.append(Vector3(cos(a) * 1.02, y0 + 0.36, sin(a) * 1.00))
		_part(f, MeshKit.tube(ring_, _same2(Vector2(0.37, 0.20), 25), 8, Vector3.UP, false, false), red if k % 2 == 0 else clay(Color(0.84, 0.52, 0.36)), Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:
		_part(f, MeshKit.round_box(Vector3(0.62, 0.98, 1.9), 0.10, 0.04, 3), red, Vector3(sx * 0.86, 0.48, 0))
	_part(f, MeshKit.round_box(Vector3(2.3, 0.98, 0.5), 0.10, 0.04, 5), red, Vector3(0, 0.48, -0.98))
	_part(f, MeshKit.round_box(Vector3(1.12, 0.03, 1.7), 0.01), soot_mat(), Vector3(0, 0.015, 0.02))
	_part(f, MeshKit.tube(PackedVector3Array([Vector3(-0.62, 0.05, 1.0), Vector3(-0.58, 0.80, 1.02), Vector3(0, 0.98, 1.05), Vector3(0.58, 0.80, 1.02), Vector3(0.62, 0.05, 1.0)]), _same(0.10, 5), 7), brass(), Vector3.ZERO)
	for k in 5:
		_part(f, MeshKit.round_box(Vector3(0.36, 0.10, 0.06), 0.02), glow_mat("slot", Color(1.0, 0.78, 0.46), 0.7), Vector3(0, 1.65 + k * 0.72, 1.20))
	flue_wind = Wind.new(Vector3(1.05, 6.6, 1.5), Vector3(0, 7.0, -1.2))
	flue_wind.position = Vector3(FLUE.x, y + 3.3, FLUE.z)
	_root.add_child(flue_wind)
	# at the top of it a cross-wind, and a vane that says which way the cross-wind goes
	flue_cross = Wind.new(Vector3(5.2, 1.8, 1.8), Vector3(-6.5, 0, 0.6))
	flue_cross.position = Vector3(FLUE.x, y + 6.1, FLUE.z)
	_root.add_child(flue_cross)
	_flue_vane = vane(Vector3(FLUE.x, y + 5.0, FLUE.z - 1.0), PI * 0.5, 2.2, GOLDEN, 1.0)
	streamer(Vector3(FLUE.x + 0.1, y + 6.6, FLUE.z + 0.2), 1.6, RUST, CREAM, 0.2)
	# east of it a ledge with a chest; west of it a chute, straight back to the floor
	ledge_of(PackedVector2Array([Vector2(1.02, -35.6), Vector2(1.02, -31.6), Vector2(3.6, -30.9), Vector2(6.0, -31.2), Vector2(7.0, -33.4), Vector2(4.6, -35.2)]), y + 5.15, "roots", 1.3, Vector2(2.6, -25.0))
	var ch := StaticBody3D.new()
	_root.add_child(ch)
	var pa := Vector3(-1.05, y + 5.10, FLUE.z)
	var pb := Vector3(-6.4, y + 0.15, FLUE.z + 2.6)
	var sd: Vector3 = Vector3(pb.x - pa.x, 0, pb.z - pa.z).normalized().cross(Vector3.UP) * 0.62
	var up := Vector3(0, 0.02, 0)
	ch.add_child(hull_of(PackedVector3Array([pa + sd, pa - sd, pa + sd - Vector3(0, 0.2, 0), pa - sd - Vector3(0, 0.2, 0), pb + sd, pb - sd, pb + sd - Vector3(0, 0.12, 0), pb - sd - Vector3(0, 0.12, 0)])))
	for q: float in [-1.0, 1.0]:
		ch.add_child(hull_of(PackedVector3Array([pa + sd * q, pa + sd * q * 1.2, pa + sd * q + Vector3(0, 0.5, 0), pa + sd * q * 1.2 + Vector3(0, 0.5, 0), pb + sd * q, pb + sd * q * 1.2, pb + sd * q + Vector3(0, 0.4, 0), pb + sd * q * 1.2 + Vector3(0, 0.4, 0)])))
		_part(_root, MeshKit.tube(PackedVector3Array([pa + sd * q * 1.1 + Vector3(0, 0.38, 0), pa.lerp(pb, 0.5) + sd * q * 1.1 + Vector3(0, 0.34, 0), pb + sd * q * 1.1 + Vector3(0, 0.28, 0)]), [0.07, 0.07, 0.07], 6), pole(), Vector3.ZERO)
	var trough := PackedVector3Array()
	var tr_r: Array = []
	for i in 9:
		trough.append(pa.lerp(pb, i / 8.0) - Vector3(0, 0.07, 0))
		tr_r.append(Vector2(0.68, 0.06))
	_part(_root, MeshKit.tube(trough, tr_r, 8, sd.normalized()), cloth(Color(0.96, 0.70, 0.44)), up)
	for q: float in [0.25, 0.6]:
		var p: Vector3 = pa.lerp(pb, q)
		_part(_root, MeshKit.tube(PackedVector3Array([p - Vector3(0, 0.1, 0), Vector3(p.x, y, p.z)]), [0.07, 0.09], 6), pole(), Vector3.ZERO)
	_flue_windows(y)
	chest_k1 = key_chest(Vector3(5.0, y + 5.15, -33.5), -0.5, false, "k1")
	chest_k1.opened.connect(func() -> void: keep_it(b_shutter))        # (she needs her hold for other things from here on)
	foot_gate = bars(way_point("flue", "shaft0", 0.4) + Vector3(0, 1.8, 0), Vector3(4.1, 3.6, 0.12))
	foot_gate_it = lever(Vector3(2.7, y + 5.15, -32.3), 0.0, "Wind up the gate", func() -> void:
		if done("footgate"):
			return
		mark("footgate")
		_lift_bars(foot_gate)
		tell("The bars in the south door go up. Now you can get back to the bottom of the Windpipe."))[0]
	carving(Vector3(-3.6, y, -28.0), 0.4, "THE LAUNDRY PIPE\n\nPut your washing in at the bottom, and take it out at the top.\nWind comes in through both of the top windows. KEEP THE EAST SHUTTER CLOSED, or everything slides back down.\n\nPeople are not allowed to ride in the pipe. (This means you, Osric.)", "Read the board")
	_light(Vector3(0, y + 4.6, -26), Color(1.0, 0.76, 0.54), 3.0, 13.0)
	dress_room("flue", 6, [Vector3(0, 0, -35), Vector3(5, 0, -35), Vector3(-5, 0, -33)])
	pots([spot("flue", 130, 1.5), spot("flue", 140, 1.5)])
	_pack("flue", "flue", [["L", Vector3(-4.6, y + 0.1, -25.0)], ["m", Vector3(3, y + 3.6, -25)]])


## Two round windows high in the wall, one at either end of the cross-wind. The east one blows the harder, and its
## shutter is on the floor in bits. Shut, it leaves the air to the west one.
func _flue_windows(y: float) -> void:
	for e: Array in [[334.0, BLUE], [206.0, RUST]]:
		var t: Transform3D = on_wall("flue", e[0], 0.75, 0.0)
		_part(_root, loop(1.06, 1.06, Vector2(0.16, 0.20), 30, 7), brass(), t * Vector3(0, 5.1, 0.10)).basis = t.basis * Basis(Vector3.RIGHT, PI * 0.5)
		_part(_root, MeshKit.column([[0.0, 1.0, 1.0], [0.02, 1.0, 1.0]], 30), glow_mat("dawn", Color(1.0, 0.86, 0.64), 1.0), t * Vector3(0, 5.1, 0.02)).basis = t.basis * Basis(Vector3.RIGHT, PI * 0.5)
		var tails: Array = []
		for k in 3:
			var st: Streamer = streamer(t * Vector3(-0.7 + 0.7 * k, 6.02 - 0.18 * absf(k - 1.0), 0.32), 1.5, e[1], CREAM, 0.16)
			tails.append(st)
		_flue_tails.append([tails, t.basis.z])
	var te: Transform3D = on_wall("flue", 334.0, 0.75, 0.0)
	b_shutter = broken("flue_shutter", te.origin, te.basis.get_euler().y)
	b_shutter.centre = Vector3(0, 5.1, 0.3)
	b_shutter.reach = 13.0
	for k in 5:
		var x: float = -0.82 + k * 0.41
		var tall: float = 2.0 * sqrt(maxf(0.05, 1.0 - x * x * 0.86))
		piece(b_shutter, MeshKit.round_box(Vector3(0.39, tall, 0.10), 0.03, 0.03, k), pole() if k % 2 == 0 else oak(), Vector3(x, 5.1, 0.30))
	for dy: float in [-0.5, 0.5]:
		piece(b_shutter, MeshKit.round_box(Vector3(1.8, 0.16, 0.08), 0.03, 0.02), brass(), Vector3(0, 5.1 + dy, 0.39))
	for k in 4:
		_part(b_shutter.ruin, MeshKit.round_box(Vector3(0.38, 1.0 + 0.3 * (k % 2), 0.10), 0.03, 0.05, k + 2), pole() if k % 2 == 0 else oak(), Vector3(-0.7 + 0.5 * k, 0.10 + 0.05 * k, 1.3 + 0.35 * sin(k * 2.0))).rotation = Vector3(PI * 0.5 - 0.08 * k, 0.7 * k, 0)
	b_shutter.mended.connect(func(on: bool) -> void:
		flue_east = on or done("k1")
		_show_flue(false)
		if on and once("shutter"):
			tell("The east window is closed. Now the wind at the top of the pipe blows toward the ledge with the chest.\n---\nFlick: \"Try sending the egg up again!\""))


func _show_flue(at_once: bool) -> void:
	flue_cross.flow = Vector3(6.5 if flue_east else -6.5, 0, 0.6)
	var st: CPUParticles3D = flue_cross._streaks
	st.direction = flue_cross.flow.normalized()
	st.position.x = -absf(st.position.x) if flue_east else absf(st.position.x)
	for i in _flue_tails.size():
		for tail: Streamer in _flue_tails[i][0]:
			tail.forced = (_flue_tails[i][1] as Vector3) * (5.5 if i == 0 else 3.0) if i == 1 or not flue_east else Vector3.ZERO
	var want: float = PI * 0.5 if flue_east else -PI * 0.5
	if at_once:
		_flue_vane.rotation.y = want
	else:
		create_tween().tween_property(_flue_vane, "rotation:y", want, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## If she is born inside the chimney she is not left there.
func _tick_flue(ember: EmberPlayer) -> void:
	if here != "flue":
		return
	var p: Vector3 = ember.global_position
	if absf(p.x - FLUE.x) < 0.7 and absf(p.z - FLUE.z) < 1.0 and p.y < D0 + 4.9 and p.y > D0 - 0.5 and not ember.hatching:
		put_back(ember, Vector3(0, D0 + 0.1, -30.6), false)
		Sfx.play("pop", -6.0, 0.7)
		if once("osric"):
			tell("You slide back out of the bottom of the pipe, covered in soot.\n---\nFlick: \"The sign said people can't ride in it! But something smaller could.\"")


# ====================================================================== the lungs: where the wind comes in

func _build_lungs() -> void:
	var r: Room = enter("lungs")
	r.back = Vector3(-18.4, D0 + 0.3, 0)
	var y: float = D0
	way_lock("shaft0", "lungs", "l_lungs", 0.45)
	# ribs of rock, like the inside of something that breathes, closing on a great dark throat in the west wall
	for k in 5:
		for sz: float in [-1.0, 1.0]:
			var x: float = -36.6 + k * 2.5
			var z: float = sz * (4.0 + 1.15 * k - 0.08 * k * k)
			_part(_root, MeshKit.tube(MeshKit.bezier(Vector3(x, y - 0.2, z), Vector3(x - 0.6, y + 3.0, z * 1.18), Vector3(x - 0.3, y + 6.8, z * 0.95), Vector3(x + 0.4, y + 8.4, z * 0.30), 12), [0.62, 0.52, 0.44, 0.40, 0.38, 0.36, 0.35, 0.34, 0.33, 0.32, 0.30, 0.27, 0.22], 9), rock("roots"), Vector3.ZERO)
			var b := StaticBody3D.new()
			b.position = Vector3(x, y, z)
			_root.add_child(b)
			WorldProps.cyl(b, 0.5, 4.0)
	var throat: Transform3D = on_wall("lungs", 180, 0.5, 0.0)
	for k in 4:
		_part(_root, loop(2.7 - k * 0.5, 2.9 - k * 0.5, Vector2(0.42, 0.40), 30, 8), rock("roots"), throat * Vector3(0, 3.3, -0.1 - k * 0.24)).basis = throat.basis * Basis(Vector3.RIGHT, PI * 0.5)
	_part(_root, _ball, soot_mat(), throat * Vector3(0, 3.3, -0.75), Vector3(0.3, 1.5, 1.4))
	for e: Array in [[Vector3(-34.6, y, -4.4)], [Vector3(-35.6, y, 0.0)], [Vector3(-34.6, y, 4.4)]]:
		var v := vent(e[0], 1.35, 6.0, 6.0, true)
		lung_vents.append(v)
	# the great valve: a wheel with a sail on every spoke
	var vb := StaticBody3D.new()
	vb.position = Vector3(-27.0, y, -7.4)
	_root.add_child(vb)
	_part(vb, MeshKit.column([[0.0, 0.62, 0.52], [0.3, 0.44, 0.36], [1.1, 0.30, 0.26], [1.5, 0.36, 0.30]], 11), stone("roots"), Vector3.ZERO)
	WorldProps.cyl(vb, 0.5, 2.6)
	_valve = Node3D.new()
	_valve.position = Vector3(0, 1.75, 0.42)
	vb.add_child(_valve)
	_part(_valve, loop(1.05, 1.05, Vector2(0.08, 0.09), 34, 7), brass(), Vector3.ZERO).rotation.x = PI * 0.5
	for k in 6:
		var a: float = TAU * k / 6.0
		_part(_valve, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 1.35]), [0.06, 0.05], 6), brass(), Vector3.ZERO)
		_part(_valve, poly_mesh(PackedVector2Array([Vector2(0.25, 0.03), Vector2(1.0, 0.05), Vector2(0.92, 0.50), Vector2(0.35, 0.24)]), 0.05), cloth([RUST, CREAM][k % 2]), Vector3(0, 0, 0.03)).rotation.z = a
	valve_it = Interactable.new("Turn the great valve", 2.4, _turn_valve)
	valve_it.position = Vector3(0, 1.0, 1.5)
	vb.add_child(valve_it)
	valve_it.enabled = false
	_light(Vector3(-28, y + 5.0, 0), Color(1.0, 0.70, 0.50), 3.0, 14.0)
	_light(Vector3(-35.5, y + 2.6, 0), Color(0.60, 0.62, 0.90), 2.2, 10.0)
	fluff(Vector3(-37.0, y, 2.2), 1.3, 71)
	fluff(Vector3(-37.0, y, -2.2), 1.2, 72)
	dress_room("lungs", 6, [Vector3(-40, 0, 0), Vector3(-40, 0, 4), Vector3(-40, 0, -4), Vector3(-27, 0, -10)])
	pots([spot("lungs", 40, 1.4), spot("lungs", 48, 1.4), spot("lungs", 320, 1.4)])
	_say("lungs", "The wind for the whole tower should come in here, but it is quiet.\n\nThree big grey piles are lying across the opening, fast asleep.\n---\nFlick: \"They're blocking the wind! We have to get them out of there.\"", func() -> bool: return not done("wind"))


func _on_lung_lull() -> void:
	if alive(lung_lulls) == 0:
		valve_it.enabled = true
		if not done("wind"):
			tell("You can feel the wind coming back into the room.\n\nNow you can turn the big valve under the wheel.")


func _turn_valve() -> void:
	if done("wind"):
		return
	mark("wind")
	valve_it.enabled = false
	Sfx.play("flare", 0.0, 0.5)
	create_tween().tween_property(_valve, "rotation:z", TAU * 3.0, 3.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	set_stage(1)
	GameState.set_objective("Ride the Windpipe up")
	tell("The valve turns by itself, faster and faster. Behind you, the wind starts to blow in the Windpipe.\n---\nFlick: \"Do we have to go up there now?\"\n\nHe does not sound happy about it.")


func _restore_depths() -> void:
	if done("cock"):
		_open_cock(true)
	for i in knots.size():
		if done("knot%d" % i):
			(knots[i] as Lashing).part(true)
			if i == 2:
				_burnt_cord()
	if done("ventgate"):
		slat_gate.queue_free()
		flap_to_b = true
	_show_flap(true)
	if done("footgate"):
		foot_gate.queue_free()
	if done("k1") or done("footgate"):
		flue_east = true
		keep_it(b_shutter)
	_show_flue(true)
	_spawn_lulls()
	if done("wind"):
		_valve.rotation.z = 0.6
