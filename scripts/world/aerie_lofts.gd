class_name AerieLofts
extends AerieDepths
## The Aerie, y 12: the lofts, where the sails were made. The Whispering Floor (which hole is breathing out? key 2), the
## Kite Room (the chart and the five windows, key 3), the Sail Loft (weight against sail), the Drying Loft (mid-boss),
## the Rope Walk, and the Harness Room (the UPDRAFT).

const LOFT := Vector3(28, D2, 0)
const DRY := Vector3(28.8, D2, -30.0)
const SPIRES: Array[String] = ["twins", "needle", "table", "arch", "hook"]          # as the windows see them, east to west
const CHART: Array[String] = ["arch", "hook", "needle", "twins", "table"]          # as somebody drew them
const FLOWN := {"needle": "moon", "arch": "fish", "twins": "delta", "table": "diamond", "hook": "box"}
const TALL := {"twins": 36.0, "needle": 41.0, "table": 29.5, "arch": 28.5, "hook": 38.0}      # how high each stands
const SPIRE_Y := 3.0
const REEL: Array[String] = ["diamond", "moon", "delta", "fish", "box"]
const WIN_AT: Array[float] = [38.0, 64.0, 90.0, 116.0, 142.0]
const BREATHS0 := [130.0, 178.0, 214.0]             # holes in the floor (degrees); the first of them breathes out
const BREATHS1 := [258.0, 285.0, 312.0]             # and on the gallery; there it is the last

const T_CHART := "THE FIVE KITES\n\nOne kite for each rock. See the chart."
const T_FLOOR := "WATCH THE FLOOR\n\nSome holes blow. Some suck. Some do nothing."
const T_SAILS := "THE GATE\n\nFour bags hold it down. One sail lifts THREE.\n\nPut the bag back afterward."
const T_HARNESS := "This is a harness with straps and buckles. It has two small wings on the back, made of kite silk.\n\nYou found the UPDRAFT!"
const T_BEATS := "While your wings are open, press {jump} AGAIN to beat them and fly higher.\n\nYou can do this three times. After that you have to touch the ground, or find some wind."
const T_MURAL := "The painting shows a red-haired girl in a harness, high up in the air. She is laughing, and the people at the windows look scared.\n---\nFlick: \"She isn't even looking where she's going! That's just like you.\""

# whispering floor
var maws: Array[Dictionary] = []
var chest_k2: Chest
# kite room
var reels: Array[int] = [1, 3, 0, 4, 2]            # which kite is up at each window
var reel_its: Array[Interactable] = []
var _flying: Array = []
var chest_k3: Chest
var _net: Node3D
# sail loft
var pedal: EggPlate
var loft_vent: Vent
var b_sail: Broken
var bag_it: Interactable
var wedge_it: Interactable
var loft_gate: StaticBody3D
var dry_lock: StaticBody3D
var _bags: Array = []
var _rig: Node3D
var _gate_up := 0.0
# drying loft
var patches: AeriePatches
var dry_state := 0
var dry_vents: Array[Vent] = []
var dry_in: StaticBody3D
var dry_out: StaticBody3D
# harness room
var chest_updraft: Chest


# ====================================================================== the whispering floor

func _maw_at(deg: float, off: float) -> Vector2:
	var e: Vector2 = R("feather").edge(deg_to_rad(deg), -off)
	return e


func _build_feather() -> void:
	R("shaft2").back = Vector3(8.0, D2 + 0.3, 3.2)
	R("shaft3").back = Vector3(-8.0, D3 + 0.3, 3.2)
	var r: Room = enter("feather")
	r.back = Vector3(-18.6, D2 + 0.3, 0)
	# the gallery, with three mouths of its own in it
	var poly := PackedVector2Array()
	for i in 13:
		poly.append(r.edge(deg_to_rad(lerpf(240, 328, i / 12.0)), 0.35))
	for i in 13:
		poly.append(r.edge(deg_to_rad(lerpf(328, 240, i / 12.0)), -4.6 + 0.2 * sin(i * 2.0)))
	var holes: Array[PackedVector2Array] = []
	for d: float in BREATHS1:
		holes.append(disc_poly(_maw_at(d, 2.7), 1.02, 20))
	slab(_pieces(poly, holes), D2 + 2.9, 0.5, rings("loft", Vector2(-28, -4)))
	for d: float in [246.0, 271.0, 298.0, 323.0]:
		var foot: Vector2 = _maw_at(d, 4.0)
		var b := StaticBody3D.new()
		b.position = Vector3(foot.x, D2, foot.y)
		_root.add_child(b)
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 1.4, 0), Vector3(0, 2.5, 0)]), [0.16, 0.12, 0.17], 8), pole(), Vector3.ZERO)
		WorldProps.cyl(b, 0.18, 2.4)
	balcony("feather", 348, 420, 3.0, 5.4)
	for tier in 2:
		var list: Array = BREATHS0 if tier == 0 else BREATHS1
		for k in 3:
			var kind: String = [["out", "in", "none"], ["in", "none", "out"]][tier][k]
			var at2: Vector2 = _maw_at(list[k], 3.3 if tier == 0 else 2.7)
			_maw(Vector3(at2.x, D2 + (0.0 if tier == 0 else 2.9), at2.y), 1.25 if tier == 0 else 1.02, kind, tier)
	carving(Vector3(-22.0, D2, -3.4), -PI * 0.5 + 0.6 + PI * 0.5, T_FLOOR, "Read the notice")
	chest_k2 = key_chest(spot("feather", 24, 1.4, 5.4), 0.0, false, "k2")
	chest_k2.rotation.y = on_wall("feather", 24, 1.0, 0.0).basis.get_euler().y
	_light(Vector3(-28, D2 + 5.6, 0), Color(1.0, 0.90, 0.72), 3.0, 14.0)
	litter(r, 30, 21, Color(1.0, 0.96, 0.88))
	dress_room("feather", 5, [spot("feather", 24, 0), spot("feather", 130, 0), spot("feather", 178, 0), spot("feather", 214, 0), spot("feather", 285, 0)])
	pots([spot("feather", 40, 1.4), spot("feather", 48, 1.4)])
	_say("feather", "There are holes in this floor, and air moves through them. It does not move the same way in all of them.")


## One of the mouths: a rim, a dark shaft going down, and beside it whatever gives it away.
func _maw(pos: Vector3, rad: float, kind: String, tier: int) -> void:
	_part(_root, hoop(rad + 0.10, 0.09, 0.17, 28), clay(), pos)
	var deep: float = 5.0 if tier == 0 else 2.7
	var tube := MeshKit.tube(PackedVector3Array([Vector3(0, -deep, 0), Vector3(0, -deep * 0.72, 0), Vector3(0, 0.04, 0)]), [rad * 0.40, rad * 0.84, rad * 0.95], 28, Vector3.RIGHT, true, false)
	if tier == 1:          # (from under the gallery one sees what it goes down into: a great jar)
		_part(_root, MeshKit.column([[-2.88, 0.50, 0.50], [-2.80, 0.78, 0.78], [-2.2, 1.02, 1.02], [-1.3, 1.10, 1.10], [-0.8, 1.06, 1.06], [-0.52, 1.12, 1.12]], 24, true, false), clay(Color(0.70, 0.40, 0.30)), pos, Vector3(rad, 1, rad) * Vector3(1, 1, 1))
		for y: float in [-2.2, -0.9]:
			_part(_root, hoop(rad * 1.09, y, 0.05, 28, 6), brass(), pos)
	_part(_root, tube, _mat("gullet", func() -> ShaderMaterial: return Mats.toon(Color(0.05, 0.03, 0.04), {"color2": Color(0.44, 0.24, 0.16), "gradient": 1.0, "grad_pow": 3.0, "outline": 0.0, "double_sided": true})), pos)
	var flow: float = {"out": 7.0, "in": -5.0, "none": 0.0}[kind]
	var w: Wind = null
	if kind == "out":
		w = Wind.new(Vector3(rad * 2.0, 7.0 if tier == 0 else 5.0, rad * 2.0), Vector3(0, flow, 0))
		w.position = pos + Vector3(0, 3.3 if tier == 0 else 2.3, 0)
		_root.add_child(w)
		w._streaks.visible = false                # she has to read it
	if tier == 0:
		# ribbons knotted to the rim
		for k in 5:
			var a: float = TAU * k / 5.0 + 0.3
			var s := streamer(pos + Vector3(cos(a) * rad, 0.24, sin(a) * rad), 1.1, [RUST, GOLDEN, CREAM, BLUE, RUST][k], CREAM, 0.12)
			s.forced = {"out": Vector3(cos(a) * 1.0, 7.0, sin(a) * 1.0), "in": Vector3(-cos(a) * 5.0, -3.0, -sin(a) * 5.0), "none": Vector3.ZERO}[kind]
	else:
		# dry reeds in jars: they bow away from a breath, and lean in to a gulp
		for k in 5:
			var a: float = TAU * k / 5.0 + 0.9
			var o := Vector3(cos(a), 0, sin(a))
			var foot: Vector3 = pos + o * (rad + 0.42)
			var lean: Vector3 = {"out": o * 0.62, "in": -o * 0.62, "none": Vector3(0.05 * sin(k), 0, 0.05)}[kind]
			_part(_root, MeshKit.column([[0.0, 0.09, 0.09], [0.12, 0.14, 0.14], [0.26, 0.08, 0.08]], 9), clay(Color(0.52, 0.30, 0.34)), foot)
			var l: Array = []
			for j in 5:
				var q := Vector3(sin(j * 2.4 + k) * 0.10, 0, cos(j * 2.4 + k) * 0.10)
				var top: Vector3 = lean * (0.85 + 0.12 * j) + q + Vector3(0, 0.95 - 0.35 * lean.length() + 0.06 * j, 0)
				l.append([MeshKit.tube(MeshKit.bezier(Vector3(0, 0.2, 0) + q * 0.3, Vector3(0, 0.5, 0) + q * 0.4 + lean * 0.10, Vector3(0, 0.8, 0) + q * 0.7 + lean * 0.45, top, 6), [0.012, 0.012, 0.012, 0.013, 0.034, 0.040, 0.008], 5), Transform3D.IDENTITY])
			_part(_root, bunch(l), paint("reed", Color(0.86, 0.66, 0.34), {"color2": Color(0.96, 0.86, 0.62), "gradient": 1.0, "outline": 0.0}), foot)
	maws.append({"at": pos, "r": rad, "kind": kind, "tier": tier, "wind": w})


func _tick_feather(ember: EmberPlayer) -> void:
	if here != "feather":
		return
	var p: Vector3 = ember.global_position
	for m in maws:
		var at: Vector3 = m["at"]
		if flat_dist(p, at) < float(m["r"]) + 0.2 and p.y < at.y - (1.2 if m["tier"] == 0 else 0.9) and p.y > at.y - 4.0 and (m["tier"] == 0 or p.y > D2 + 0.4 and flat_dist(p, at) < float(m["r"]) - 0.1):
			_whisked += 1
			put_back(ember, Vector3(-20.0, D2 + 0.1, 1.6), false)
			Sfx.play("pop", -4.0, 0.5)
			FoeKit.puff_in(self, ember.global_position + Vector3(0, 0.6, 0), Color(0.95, 0.90, 0.82), 24, 3.0, 0.2)
			if once("swallowed"):
				tell("The hole sucks you in. You slide through a long pipe, and you come out by the door.\n---\nFlick: \"That was the wrong one!\"")
			return


# ====================================================================== the kite room

## A spire of rock about 40 high, its foot at the origin. The same shapes stand in the canyon and on the chart.
## (`foot`: how far below its base the rock goes on down.)
static func spire(kind: String, foot: float = -14.0) -> ArrayMesh:
	var l: Array = []
	var up := func(pts: Array, rad: Array) -> void:
		var v := PackedVector3Array()
		for q: Array in pts:
			v.append(Vector3(q[0], q[1], 0))
		l.append([MeshKit.tube(v, rad, 11), Transform3D.IDENTITY])
	match kind:
		"needle":
			up.call([[0, foot], [0.4, 0], [-0.5, 12], [0.4, 24], [0, 33], [0.3, 41]], [7.5, 4.4, 2.9, 2.5, 1.7, 0.3])
		"arch":
			up.call([[-9.5, foot], [-9.0, 0], [-8.8, 12], [-7.0, 21], [-3.2, 26.5], [1.5, 27.5], [6.0, 24.5], [8.6, 17], [9.0, 6], [9.6, foot]], [5.4, 3.7, 3.2, 3.3, 3.3, 3.0, 3.2, 3.3, 3.9, 6.0])
		"twins":
			up.call([[-5.6, foot], [-5.2, 0], [-5.4, 14], [-5.0, 27], [-5.2, 34], [-5.1, 36]], [5.6, 3.6, 2.8, 3.1, 2.5, 0.6])
			up.call([[5.4, foot], [5.0, 0], [5.4, 10], [5.0, 18], [5.2, 23], [5.1, 25]], [5.8, 3.8, 3.0, 3.3, 2.7, 0.6])
		"table":
			up.call([[0, foot], [0, 0], [0.4, 10], [0, 18], [0, 21], [0, 23.5], [0, 28], [0, 29.5]], [8.0, 5.0, 3.2, 3.4, 7.0, 11.5, 11.0, 9.6])
		"hook":
			up.call([[5.0, foot], [4.0, 0], [2.0, 11], [-0.6, 21], [-1.0, 29], [2.0, 35], [7.6, 36], [11.6, 32.0], [13.0, 28.0]], [7.0, 4.8, 3.8, 3.3, 3.1, 3.0, 2.7, 1.9, 0.4])
	return bunch(l)


func _build_spires() -> void:
	for k in 5:
		var a: float = deg_to_rad(WIN_AT[k])
		var at := Vector3(cos(a) * 138.0, SPIRE_Y, 27.0 + sin(a) * 138.0)
		var mi := _part(outside, spire(SPIRES[k], -80.0), rock("canyon", false, 0.30), at)
		mi.basis = Basis(Vector3.UP, atan2(-cos(a), -sin(a)) )
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# others, further off, to stand among
	for e: Array in [[24.0, 210.0, "twins", 0.8], [77.0, 235.0, "table", 0.7], [103.0, 220.0, "needle", 0.7], [156.0, 215.0, "table", 0.9], [168.0, 170.0, "needle", 0.6], [12.0, 175.0, "table", 0.7], [-20.0, 190.0, "needle", 1.0], [-48.0, 200.0, "twins", 0.9], [-5.0, 230.0, "table", 1.1]]:
		var a: float = deg_to_rad(e[0])
		var mi := _part(outside, spire(e[2], -70.0), rock("canyon", false, 0.62), Vector3(cos(a) * float(e[1]), -24.0, sin(a) * float(e[1])), Vector3(1.4, float(e[3]) * 0.8, 1.4))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_kites() -> void:
	var r: Room = enter("kites")
	r.back = Vector3(0, D2 + 0.3, 21.4)
	# five reels, a window to each
	for k in 5:
		var t: Transform3D = on_wall("kites", WIN_AT[k], 1.15, 0.0)
		var b := StaticBody3D.new()
		b.transform = t
		_root.add_child(b)
		for sx: float in [-1.0, 1.0]:
			_part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.42, 0, 0.12), Vector3(sx * 0.36, 0.72, 0)]), [0.06, 0.05], 6), pole(), Vector3.ZERO)
		_part(b, MeshKit.column([[-0.34, 0.24, 0.24], [-0.30, 0.24, 0.24], [-0.28, 0.13, 0.13], [0.28, 0.13, 0.13], [0.30, 0.24, 0.24], [0.34, 0.24, 0.24]], 14), pole(), Vector3(0, 0.70, 0)).rotation.z = PI * 0.5
		_part(b, MeshKit.column([[-0.26, 0.17, 0.17], [0.26, 0.17, 0.17]], 14), rope(), Vector3(0, 0.70, 0)).rotation.z = PI * 0.5
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(0.34, 0.70, 0), Vector3(0.48, 0.70, 0), Vector3(0.48, 0.92, 0), Vector3(0.62, 0.92, 0)]), _same(0.03, 4), 5), brass(), Vector3.ZERO)
		WorldProps.collider(b, Vector3(1.0, 0.9, 0.5), Vector3(0, 0.45, 0))
		var it := Interactable.new("", 1.7, _turn_reel.bind(k))
		it.position = Vector3(0, 0.9, 0.8)
		b.add_child(it)
		reel_its.append(it)
		_flying.append(null)
	# the chart: the same five rocks, in no particular order, and what each of them flies
	var ct: Transform3D = on_wall("kites", 226, 1.05, 0.0)
	var ch := Node3D.new()
	ch.transform = ct
	_root.add_child(ch)
	var body := StaticBody3D.new()
	ch.add_child(body)
	WorldProps.collider(body, Vector3(5.8, 3.6, 0.2), Vector3(0, 2.1, -0.1))
	_part(ch, poly_mesh(PackedVector2Array([Vector2(-2.85, 1.55), Vector2(0, 1.5), Vector2(2.85, 1.58), Vector2(2.80, 0), Vector2(2.86, -1.55), Vector2(0, -1.5), Vector2(-2.86, -1.55), Vector2(-2.80, 0)]), 0.04), paint("chart", Color(0.96, 0.88, 0.68), {"outline": 0.0, "double_sided": true, "grain": 0.2, "grain_scale": 4.0, "emission": Color(0.22, 0.19, 0.13)}), Vector3(0, 2.1, 0))
	var fr: Array = []
	for sx: float in [-1.0, 1.0]:
		fr.append([MeshKit.tube(PackedVector3Array([Vector3(sx * 3.0, 0, 0.1), Vector3(sx * 3.02, 2.0, 0.02), Vector3(sx * 3.0, 3.95, -0.05)]), [0.09, 0.08, 0.06], 7), Transform3D.IDENTITY])
	for y: float in [0.42, 3.78]:
		fr.append([MeshKit.tube(PackedVector3Array([Vector3(-3.15, y, 0.02), Vector3(0, y + 0.04, 0.04), Vector3(3.15, y, 0.02)]), [0.06, 0.07, 0.06], 7), Transform3D.IDENTITY])
	_part(ch, bunch(fr), pole(), Vector3.ZERO)
	var ink := paint("sepia", Color(0.46, 0.22, 0.13), {"outline": 0.0, "rim": 0.0, "grain": 0.25, "grain_scale": 9.0, "emission": Color(0.10, 0.04, 0.02)})
	for k in 5:
		var x: float = -2.24 + k * 1.12
		_part(ch, spire(CHART[k]), ink, Vector3(x, 1.10, 0.06), Vector3(0.037, 0.037, 0.0025))
		var kt: Node3D = kite(ch, FLOWN[CHART[k]], 0.30, true, true)
		kt.position = Vector3(x, 3.18, 0.09)
		_part(ch, MeshKit.tube(PackedVector3Array([Vector3(x, 2.65, 0.06), Vector3(x + 0.05, 2.75, 0.06), Vector3(x, 2.88, 0.06)]), _same(0.008, 3), 4), ink, Vector3.ZERO)
	_part(ch, MeshKit.tube(PackedVector3Array([Vector3(-2.7, 0.66, 0.05), Vector3(-1.4, 0.72, 0.06), Vector3(0, 0.64, 0.06), Vector3(1.5, 0.72, 0.06), Vector3(2.7, 0.66, 0.05)]), _same(0.02, 5), 4), ink, Vector3.ZERO)
	_light(ct * Vector3(0, 3.4, 2.4), Color(1.0, 0.92, 0.74), 2.4, 7.0)
	carving(spot("kites", 306, 1.5), on_wall("kites", 306, 1.0, 0).basis.get_euler().y, T_CHART, "Read the round")
	# the key, up under the roof in a net
	_net = Node3D.new()
	_net.position = Vector3(0, D2 + 6.4, 25.4)
	_root.add_child(_net)
	_part(_net, MeshKit.column([[0.0, 0.10, 0.10], [0.14, 0.62, 0.62], [0.5, 0.80, 0.80], [0.9, 0.62, 0.62], [1.4, 0.16, 0.16], [2.6, 0.05, 0.05]], 14), cloth(Color(0.92, 0.80, 0.56)), Vector3.ZERO)
	for k in 7:
		var a: float = TAU * k / 7.0
		_part(_net, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.1, 0, sin(a) * 0.1), Vector3(cos(a + 0.4) * 0.66, 0.15, sin(a + 0.4) * 0.66), Vector3(cos(a + 0.8) * 0.84, 0.5, sin(a + 0.8) * 0.84), Vector3(cos(a + 1.2) * 0.65, 0.92, sin(a + 1.2) * 0.65), Vector3(cos(a + 1.6) * 0.15, 1.45, sin(a + 1.6) * 0.15)]), _same(0.025, 5), 5), rope(), Vector3.ZERO)
	chest_k3 = key_chest(Vector3(0, D2, 25.4), PI, false, "k3")
	_show_chest(chest_k3, false)
	_light(Vector3(0, D2 + 5.2, 26), Color(0.90, 0.86, 1.0), 2.6, 13.0)
	dress_room("kites", 6, [ct.origin, spot("kites", 306, 0)])
	pots([spot("kites", 6, 1.5), spot("kites", 174, 1.5)])
	_say("kites", "There are five windows, and a kite is flying outside each one, on a very long string.\n---\nFlick: \"Somebody left all of their kites up. I wonder where they went.\"")


func _show_chest(c: Chest, on: bool) -> void:
	c.visible = on
	c.collision_layer = 1 if on else 0
	c._inter.enabled = on and not c.taken


func _turn_reel(k: int) -> void:
	if done("kites"):
		return
	reels[k] = (reels[k] + 1) % REEL.size()
	Sfx.play("ring", -12.0, 1.4)
	_fly(k, false)
	# a kite over its own rock pulls: its line sings, and she is told once what that means
	if REEL[reels[k]] == FLOWN[SPIRES[k]]:
		get_tree().create_timer(1.5, false).timeout.connect(func() -> void:
			Sfx.play("ring", -5.0, 0.7)
			if not done("kites") and once("sings"):
				tell("That kite flies up over its rock, and the string starts to hum.\n---\nFlick: \"It likes it there! I think that's the right rock for that one.\""))
	if _kites_right():
		mark("kites")
		get_tree().create_timer(1.0, false).timeout.connect(func() -> void: _kites_done(false))


func _kites_right() -> bool:
	for k in 5:
		if REEL[reels[k]] != FLOWN[SPIRES[k]]:
			return false
	return true


## Sends up the kite that is on reel k, out beyond its window, over its rock.
func _fly(k: int, at_once: bool) -> void:
	var a: float = deg_to_rad(WIN_AT[k])
	var o := Vector3(cos(a), 0, sin(a))
	var from: Vector3 = Vector3(0, D2 + 2.0, 27) + o * 11.5
	# just over the head of its rock, as it is seen from the window
	var to: Vector3 = Vector3(0, D2 + 2.4 + (float(TALL[SPIRES[k]]) + SPIRE_Y - D2 - 2.4) * 122.0 / 138.0 + 11.0, 27) + o * 122.0
	var was: Node3D = _flying[k]
	if was != null and is_instance_valid(was):
		var tw0 := create_tween()
		tw0.tween_property(was, "position", from, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw0.tween_callback(was.queue_free)
	var hold := Node3D.new()
	outside.add_child(hold)
	hold.basis = Basis(Vector3.UP, atan2(-o.x, -o.z)) * Basis(Vector3.RIGHT, 0.25)
	kite(hold, REEL[reels[k]], 8.0, true, false, true)
	var line_ := _part(hold, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -3.0, 6.0)]), [0.05, 0.05], 4), rope(), Vector3.ZERO)
	line_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flying[k] = hold
	if at_once:
		hold.position = to
	else:
		hold.position = from
		var tw := create_tween()
		tw.tween_interval(0.4)
		tw.tween_property(hold, "position", to, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	const NAMES := {"diamond": "red diamond", "moon": "white moon", "delta": "blue wing", "fish": "green fish", "box": "orange box"}
	reel_its[k].prompt = "Wind in the %s" % NAMES[REEL[reels[k]]]


func _kites_done(at_once: bool) -> void:
	for it in reel_its:
		it.enabled = false
	if at_once:
		_net.visible = false
		_show_chest(chest_k3, true)
		return
	Reveal.show(self, _net.global_position, func() -> void:
		var tw := create_tween()
		tw.tween_property(_net, "position:y", D2 + 0.1, 1.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void:
			_net.visible = false
			_show_chest(chest_k3, true)
			FoeKit.puff_in(self, _net.global_position + Vector3(0, 0.6, 0), Color(0.95, 0.90, 0.82), 20, 2.5, 0.2)), 2.4)
	tell("Flick: \"Now all five kites are in the right place!\"")


# ====================================================================== the sail loft: weight against sail

func _build_sailloft() -> void:
	var r: Room = enter("sails")
	r.back = Vector3(19.4, D2 + 0.3, 0)
	way_lock("shaft2", "sails", "l_sails", 0.45)
	var c := LOFT
	loft_vent = vent(c + Vector3(1.0, 0, 0.8), 1.75, 2.8, 7.0, false)      # (enough to fill a sail, not to lift her: she climbs in here)
	pedal = EggPlate.new(0.85)
	pedal.position = c + Vector3(-5.4, 0, 3.6)
	_root.add_child(pedal)
	dull(pedal)
	pedal.changed.connect(func(down: bool) -> void: loft_vent.set_open(down))
	_part(_root, MeshKit.tube(PackedVector3Array([c + Vector3(-4.6, 0.06, 3.3), c + Vector3(-2.6, 0.08, 2.2), c + Vector3(-0.9, 0.06, 1.4)]), [0.07, 0.07, 0.07], 6), brass(), Vector3.ZERO)
	# the lifting sail, over the vent: it hangs in strips until somebody makes it whole
	b_sail = broken("loft_sail", c + Vector3(1.0, 0, 0.8))
	b_sail.centre = Vector3(0, 3.4, 0)
	b_sail.reach = 9.0
	for k in 8:
		var a0: float = TAU * k / 8.0
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		for i in 5:
			for j in 7:
				var a: float = a0 + TAU / 8.0 * i / 4.0
				var phi: float = PI * 0.5 * j / 6.0
				var bulge: float = 1.0 + 0.06 * sin(PI * i / 4.0)
				verts.append(Vector3(cos(a) * cos(phi) * 2.3 * bulge, 3.2 + sin(phi) * 1.7 * bulge, sin(a) * cos(phi) * 2.3 * bulge))
				uvs.append(Vector2(i / 4.0, j / 6.0))
		for i in 4:
			for j in 6:
				var p0: int = i * 7 + j
				idx.append_array(PackedInt32Array([p0, p0 + 7, p0 + 1, p0 + 7, p0 + 8, p0 + 1]))
		piece(b_sail, MeshKit.build(verts, uvs, idx), cloth([Color(0.12, 0.54, 0.56), CREAM][k % 2]), Vector3.ZERO)
		var o := Vector3(cos(a0), 0, sin(a0))
		piece(b_sail, MeshKit.tube(PackedVector3Array([o * 2.3 + Vector3(0, 3.2, 0), o * 1.4 + Vector3(0, 1.9, 0), Vector3(0, 1.1, 0)]), _same(0.025, 3), 5), rope(), Vector3.ZERO)
	for k in 5:
		var a: float = k * 1.3
		_part(b_sail.ruin, poly_mesh(PackedVector2Array([Vector2(-0.5, 0.3), Vector2(0.4, 0.5), Vector2(0.6, -0.4), Vector2(-0.3, -0.6)]), 0.12), cloth([Color(0.12, 0.54, 0.56), CREAM][k % 2]), Vector3(cos(a) * 2.6, 0.06, sin(a) * 2.6)).rotation = Vector3(-PI * 0.5, 0, a)
	for k in 3:
		_part(b_sail.ruin, MeshKit.tube(PackedVector3Array([Vector3(0.2 * k, 5.4, 0), Vector3(0.3 * k - 0.4, 4.2, 0.2), Vector3(0.5 * k - 0.6, 3.4 - 0.3 * k, 0.1)]), [Vector2(0.10, 0.02), Vector2(0.26, 0.02), Vector2(0.03, 0.01)], 6), cloth(CREAM), Vector3.ZERO)
	b_sail.mended.connect(func(on: bool) -> void:
		loft_vent.wind.size.y = 2.2 if on else 2.8            # (the sail has the wind now, and there is none above it)
		loft_vent.wind.position.y = loft_vent.wind.size.y * 0.5)
	# the rig: a line from the sail over two blocks to the gate, and the ballast on its hook
	var blk := c + Vector3(1.0, 8.6, 0.8)
	var gate_top := Vector3(28, D2 + 6.0, -8.8)
	_part(_root, MeshKit.tube(PackedVector3Array([blk - Vector3(0, 3.4, 0), blk]), [0.035, 0.035], 5), rope(), Vector3.ZERO)
	_part(_root, MeshKit.tube(PackedVector3Array([blk, blk.lerp(gate_top, 0.5) - Vector3(0, 0.25, 0), gate_top]), [0.035, 0.035, 0.035], 5), rope(), Vector3.ZERO)
	for p: Vector3 in [blk, gate_top]:
		_part(_root, cog(0.34, 10, 0.10), brass(), p).rotation.y = PI * 0.5
	loft_gate = StaticBody3D.new()
	loft_gate.position = way_point("sails", "dry", 0.16)
	_root.add_child(loft_gate)
	WorldProps.collider(loft_gate, Vector3(4.1, 3.7, 0.4), Vector3(0, 1.85, 0))
	var gl: Array = []
	for k in 9:
		gl.append([MeshKit.round_box(Vector3(0.44, 3.64, 0.18), 0.04, 0.03, k), Transform3D(Basis.IDENTITY, Vector3(-1.78 + k * 0.445, 1.84, 0))])
	for y: float in [0.5, 1.9, 3.2]:
		gl.append([MeshKit.round_box(Vector3(3.95, 0.30, 0.30), 0.05, 0.03), Transform3D(Basis.IDENTITY, Vector3(0, y, 0.02))])
	_part(loft_gate, bunch(gl), pole(), Vector3.ZERO)
	_rig = Node3D.new()
	_rig.position = Vector3(21.7, D2 + 4.7, -8.0)
	_root.add_child(_rig)
	_part(_rig, MeshKit.tube(PackedVector3Array([Vector3(-0.9, 1.0, 0), Vector3(1.0, 1.06, 0)]), [0.07, 0.07], 6), pole(), Vector3.ZERO)
	for k in 4:
		var bag := Node3D.new()
		bag.position = Vector3(-0.72 + k * 0.48, 0, 0)
		_rig.add_child(bag)
		_part(bag, MeshKit.column([[-0.42, 0.10, 0.10], [-0.36, 0.22, 0.22], [0.0, 0.25, 0.25], [0.24, 0.14, 0.14], [0.34, 0.06, 0.06], [0.46, 0.11, 0.11]], 11), cloth(Color(0.78, 0.60, 0.38)), Vector3.ZERO)
		_part(bag, MeshKit.tube(PackedVector3Array([Vector3(0, 0.36, 0), Vector3(0, 1.0, 0)]), [0.025, 0.025], 4), rope(), Vector3.ZERO)
		_bags.append(bag)
	_part(_root, MeshKit.tube(PackedVector3Array([Vector3(22.7, D2 + 5.76, -8.0), Vector3(24.8, D2 + 5.9, -8.4), gate_top]), _same(0.03, 3), 5), rope(), Vector3.ZERO)
	balcony("sails", 226, 252, 3.0, 4.2)
	# the way up to the ballast: bales of sailcloth, stacked as such things are, each an arm's reach over the last
	_bale(spot("sails", 215.5, 4.4), 0.35, 1.0, 1.4)
	_bale(spot("sails", 229, 4.1), -0.25, 1.05, 2.8)
	no_huffers(spot("sails", 215.5, 4.4), 1.7)
	no_huffers(spot("sails", 229, 4.1), 1.8)
	bag_it = Interactable.new("Unhook a bag of ballast", 2.2, func() -> void:
		if done("ballast"):
			return
		mark("ballast")
		_drop_bag(false)
		tell("The bag falls onto the floor below with a loud thump. Three bags are left."))
	bag_it.position = Vector3(22.1, D2 + 5.2, -7.4)
	_root.add_child(bag_it)
	wedge_it = Interactable.new("Kick the wedge in", 2.2, func() -> void:
		if done("loftgate"):
			return
		mark("loftgate")
		wedge_it.enabled = false
		Sfx.play("block", -4.0, 0.7)
		tell("Now the gate will stay open."))
	wedge_it.position = way_point("sails", "dry", 0.40) + Vector3(1.4, 0.9, 0)
	_root.add_child(wedge_it)
	_part(_root, MeshKit.gem(4, 0.24, 0.5, 0.02, 0.02), pole(), way_point("sails", "dry", 0.40) + Vector3(1.6, 0.12, 0), Vector3(0.8, 1, 0.8)).rotation.z = PI * 0.5
	carving(Vector3(31.6, D2, -6.4), 0.0 - 0.4, T_SAILS, "Read the notice")
	# the cutting floor: a long table, cloth over it, sails hung to be looked at
	trestle(c + Vector3(6.4, 0, 3.2), Vector3(3.6, 0.88, 1.5), 0.5, CREAM)
	no_huffers(c + Vector3(6.4, 0, 3.2), 1.9)               # (nor over the table, or in the corner behind it)
	no_huffers(c + Vector3(7.6, 0, 6.8), 2.6)
	for e: Array in [[62.0, RUST], [118.0, Color(0.12, 0.54, 0.56)], [20.0, CREAM]]:
		var t: Transform3D = on_wall("sails", e[0], 1.0, 5.4)
		sail(_root, t.origin, 4.0, 3.8, e[1], 0.5, t.basis.get_euler().y)
	_light(c + Vector3(0, 6.0, 0), Color(1.0, 0.92, 0.74), 3.2, 15.0)
	_light(c + Vector3(-6, 2.6, 4), Color(1.0, 0.84, 0.60), 1.6, 8.0)
	dress_room("sails", 6, [Vector3(21.4, 0, -9), Vector3(31, 0, -10), spot("sails", 62, 0), spot("sails", 118, 0), spot("sails", 20, 0)])
	pots([spot("sails", 150, 1.4), spot("sails", 157, 1.5)])
	_say("sails", "They made the kites in here. There is cloth everywhere.")
	_pack("sails", "sails", [["vane", c + Vector3(3.5, 0.1, -2)], ["u", c + Vector3(1.5, 0.2, 7)]])


## Bolts of sailcloth roped into a stack, `tall` high, that can be climbed onto.
func _bale(at: Vector3, yaw: float, half: float, tall: float) -> void:
	var b := StaticBody3D.new()
	b.position = at
	b.rotation.y = yaw
	_root.add_child(b)
	WorldProps.collider(b, Vector3(half * 2.0, tall, half * 2.0), Vector3(0, tall * 0.5, 0))
	var rows: int = int(round(tall / 0.35))
	for r in rows:
		var y: float = (r + 0.5) * tall / rows
		for k in 3:
			var o: float = (k - 1) * half * 0.66
			var end := Vector3(half * 0.98, 0, 0) if r % 2 == 0 else Vector3(0, 0, half * 0.98)
			var mid := Vector3(0, y, o) if r % 2 == 0 else Vector3(o, y, 0)
			_part(b, MeshKit.tube(PackedVector3Array([mid - end, mid - end * 0.9, mid, mid + end * 0.9, mid + end]), [Vector2(0.14, 0.10), Vector2(half * 0.34, tall / rows * 0.52), Vector2(half * 0.35, tall / rows * 0.54), Vector2(half * 0.34, tall / rows * 0.52), Vector2(0.14, 0.10)], 11, Vector3(0, 0, 1) if r % 2 == 0 else Vector3(1, 0, 0)), cloth([CREAM, RUST, Color(0.12, 0.54, 0.56), GOLDEN][(r * 2 + k) % 4]), Vector3.ZERO)
	for sx: float in [-0.5, 0.5]:
		var h: float = half * 1.03
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * half, 0.02, h), Vector3(sx * half, tall + 0.02, h * 0.96), Vector3(sx * half, tall + 0.03, -h * 0.96), Vector3(sx * half, 0.02, -h)]), _same(0.035, 4), 6), rope(), Vector3.ZERO)


func _drop_bag(at_once: bool) -> void:
	bag_it.enabled = false
	var bag: Node3D = _bags[3]
	var down := Vector3(22.2 - _rig.position.x, 0.42 - 4.7, 2.0)
	for c in bag.get_children():
		if (c as MeshInstance3D).material_override == rope():
			c.visible = false
	if at_once:
		bag.position = down
	else:
		var tw := create_tween()
		tw.tween_property(bag, "position", down, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void: Sfx.play("stone", -3.0, 0.7))


func _tick_sails(delta: float) -> void:
	if loft_gate == null:
		return
	# the wedge is kicked in under a gate that is up, or from beyond it: not through the bars from the loft
	var who: EmberPlayer = player()
	var beyond: bool = who != null and who.global_position.z < loft_gate.position.z - 0.3
	wedge_it.enabled = not done("loftgate") and (_gate_up > 3.5 or beyond)
	# and nobody turns a key in a lock two metres behind a shut gate
	if dry_lock != null and not done("l_dry"):
		for c in dry_lock.get_children():
			if c is Interactable:
				(c as Interactable).enabled = _gate_up > 2.0 or beyond
	var full: bool = loft_vent.open and seen(b_sail)
	var want := 0.0
	if done("loftgate"):
		want = 3.75
	elif full:
		want = 3.75 if done("ballast") else 0.35
	if _gate_up != want:
		if _gate_up == 0.0 and want > 0.0:
			Sfx.play("stone", -6.0, 0.8)
		# (it comes down slowly: a sail lets go of its wind a little at a time)
		_gate_up = move_toward(_gate_up, want, delta * (1.6 if want > _gate_up else 0.9))
		loft_gate.position.y = D2 + _gate_up
		_rig.position.y = D2 + 4.7 - _gate_up * 0.10
	if full and not done("ballast") and _gate_up >= 0.34 and once("short"):
		tell("The sail fills with wind. The gate goes up a little, and then it stops.\n---\nFlick: \"It's almost strong enough!\"")


# ====================================================================== the drying loft, and what is hanging in it

func _build_drying() -> void:
	var r: Room = enter("dry")
	r.back = Vector3(28, D2 + 0.3, -6.0)             # (a fight lost begins again outside the doors)
	dry_lock = way_lock("sails", "dry", "l_dry", 0.62)
	dry_in = way_door("sails", "dry", false, 0.92)
	dry_out = way_door("dry", "ropes", not done("patches"), 0.3)
	for k in 4:
		var q: Vector2 = [Vector2(7.2, 0), Vector2(0, 7.2), Vector2(-7.2, 0), Vector2(0, -7.2)][k]
		dry_vents.append(vent(DRY + Vector3(q.x, 0, q.y), 1.8, 9.0, 7.5, false))
	# washing lines, high up, with a hundred years of somebody's sails on them
	for k in 6:
		var a: float = k * PI / 6.0 + 0.2
		var pa: Vector2 = r.edge(a, -0.4)
		var pb: Vector2 = r.edge(a + PI, -0.4)
		var y: float = D2 + 9.6 + 0.3 * k
		var va := Vector3(pa.x, y, pa.y)
		var vb := Vector3(pb.x, y, pb.y)
		_part(_root, MeshKit.tube(PackedVector3Array([va, va.lerp(vb, 0.5) - Vector3(0, 0.8, 0), vb]), _same(0.03, 3), 5), rope(), Vector3.ZERO)
		for j in 2:
			var u: float = 0.16 + 0.68 * j
			var p: Vector3 = va.lerp(vb, u) - Vector3(0, 0.45, 0)
			sail(_root, p, 1.9, 2.2 + 0.3 * (k % 3), [RUST, CREAM, Color(0.12, 0.54, 0.56), GOLDEN][(k + j) % 4], 0.22, -a, false)
	_part(_root, loop(1.5, 1.5, Vector2(0.10, 0.05), 34, 6), brass(), DRY + Vector3(0, 0.05, 0))
	_light(DRY + Vector3(0, 8.0, 0), Color(1.0, 0.90, 0.72), 4.0, 20.0)
	_light(DRY + Vector3(7, 3.0, 6), Color(1.0, 0.80, 0.56), 1.8, 11.0)
	_light(DRY + Vector3(-7, 3.0, -6), Color(0.80, 0.90, 1.0), 1.6, 11.0)
	dress_room("dry", 8, [])
	fight_pots("patches", [spot("dry", 60, 1.4), spot("dry", 66, 1.6), spot("dry", 240, 1.4), spot("dry", 234, 1.6), spot("dry", 150, 1.5)], func() -> int: return 2 if done("patches") else dry_state)


func _tick_dry(ember: EmberPlayer) -> void:
	if done("patches"):
		return
	var inside: bool = here == "dry" and ember.global_position.z < -18.9
	if dry_state == 0 and not is_instance_valid(patches) and here != "" and R(here).near.has("dry"):
		# it hangs among the others to dry, as still as they are, from before she can see in
		patches = AeriePatches.new()
		patches.home = DRY
		patches.vents = dry_vents
		patches.position = DRY + Vector3(0, 0, -7.0)
		add_child(patches)
		patches.died.connect(_on_patches_down)
		FoeKit.hold(patches, true)
	if dry_state == 0 and inside and GameState.message_text == "" and is_instance_valid(patches):
		dry_state = 1
		_move_door(dry_in, false)
		FoeKit.hold(patches, false)
		tell("One of the sails that are hanging here to dry has eyes painted on it.\n\nIts string goes tight.\n---\nOLD PATCHES\nAn old practice kite that nobody ever brought home.\n---\nFlick: \"It goes up wherever the wind goes up!\"")
	elif dry_state == 1 and (here != "dry" or ember.global_position.z > -16.9) and not ember.hatching:
		dry_state = 0
		if is_instance_valid(patches):
			patches.queue_free()
		for v in dry_vents:
			v.set_open(false)
		_move_door(dry_in, true)


func _on_patches_down() -> void:
	dry_state = 2
	mark("patches")
	_move_door(dry_in, true)
	_move_door(dry_out, true)
	dry_vents[0].set_open(true)
	tell("The string goes loose. The old kite comes down gently and lies on the floor.\n---\nFlick: \"I think it only wanted somebody to bring it in.\"")


# ====================================================================== the rope walk

func _build_ropes() -> void:
	var r: Room = enter("ropes")
	r.back = Vector3(0, D2 + 0.3, -17.6)
	# rope, forty ells at a time: a spinning-wheel at each end, and the last rope they were laying still between them
	for e: Array in [[-17.6, 5.0], [-39.4, 5.0]]:
		var b := StaticBody3D.new()
		b.position = Vector3(e[1], D2, e[0])
		_root.add_child(b)
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(-0.1, 1.5, 0), Vector3(0.3, 0, 0.3)]), [0.09, 0.08, 0.09], 6), pole(), Vector3.ZERO)
		_part(b, cog(0.95, 16, 0.12), pole(), Vector3(0, 1.5, 0.0))
		WorldProps.cyl(b, 0.6, 2.2)
	for k in 3:
		var x: float = 4.4 + k * 0.5
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(x, D2 + 1.5 + 0.5 * sin(k * 2.0), -17.6), Vector3(x + 0.2, D2 + 0.9, -24), Vector3(x + 0.1, D2 + 0.8, -32), Vector3(x, D2 + 1.5 + 0.5 * sin(k * 2.0), -39.4)]), _same(0.05, 4), 6), rope(), Vector3.ZERO)
	for e: Array in [[-3.0, -16.8], [2.2, -40.6]]:
		coil(Vector3(e[0], D2, e[1]), 0.7, 8)
	for k in 4:
		streamer(Vector3(-4.5 + k * 3.0, D2 - 0.1, -20.9), 2.0, [RUST, CREAM, GOLDEN, BLUE][k], CREAM, 0.2)
		streamer(Vector3(-4.5 + k * 3.0, D2 - 0.1, -32.9), 2.0, [BLUE, GOLDEN, CREAM, RUST][k], CREAM, 0.2)
	for z: float in [-18.0, -35.0, -40.0]:
		_light(Vector3(0, D2 + 5.0, z), Color(1.0, 0.90, 0.72), 2.4, 12.0)
	dress_room("ropes", 6, [Vector3(5, 0, -17), Vector3(5, 0, -40), Vector3(-8, 0, -24), Vector3(8, 0, -24), Vector3(-8, 0, -30), Vector3(8, 0, -30)])
	pots([Vector3(-4.8, D2, -39.0), Vector3(-4.0, D2, -40.0)])
	_say("ropes", "A big part of the floor is missing here.\n---\nFlick: \"I wish I could fly over there and help you. But I'm still too little.\"", func() -> bool: return not GameState.has_item("updraft") and player().global_position.z > -21.0)


# ====================================================================== the harness room

func _build_harness() -> void:
	var r: Room = enter("harness")
	r.back = Vector3(-19.4, D2 + 0.3, -37)
	var c: Vector3 = r.c
	mural(on_wall("harness", 180, 0.55, 2.3).origin, PI * 0.5, T_MURAL, Color(0.94, 0.72, 0.38))
	chest_updraft = Chest.new("updraft", T_HARNESS)
	chest_updraft.position = c + Vector3(-1.2, 0.30, 0)
	chest_updraft.rotation.y = PI * 0.5
	_part(_root, MeshKit.column([[0.0, 2.1, 1.9], [0.16, 2.0, 1.8], [0.30, 1.7, 1.5], [0.301, 0.01, 0.01]], 22), stone("loft"), c + Vector3(-1.2, 0, 0))
	var step := StaticBody3D.new()
	step.position = c + Vector3(-1.2, 0, 0)
	_root.add_child(step)
	var sh := CollisionShape3D.new()
	var cone := ConvexPolygonShape3D.new()
	var ps := PackedVector3Array()
	for k in 16:
		var a: float = TAU * k / 16.0
		ps.append(Vector3(cos(a) * 1.75, 0.30, sin(a) * 1.55))
		ps.append(Vector3(cos(a) * 2.3, 0.0, sin(a) * 2.1))
	cone.points = ps
	sh.shape = cone
	step.add_child(sh)
	_root.add_child(chest_updraft)
	chest_updraft.opened.connect(_on_updraft)
	# stands with other people's harnesses on them, waiting
	for d: float in [118.0, 242.0, 300.0]:
		var t: Transform3D = on_wall("harness", d, 1.2, 0.0)
		var b := StaticBody3D.new()
		b.transform = t
		_root.add_child(b)
		_part(b, MeshKit.column([[0.0, 0.34, 0.34], [0.06, 0.30, 0.30], [0.1, 0.06, 0.06], [0.95, 0.05, 0.05]], 12), pole(), Vector3.ZERO)
		_part(b, MeshKit.column([[0.92, 0.10, 0.08], [1.0, 0.17, 0.12], [1.2, 0.15, 0.11], [1.42, 0.21, 0.14], [1.56, 0.20, 0.12], [1.62, 0.07, 0.06], [1.74, 0.05, 0.05]], 14), cloth(CREAM), Vector3.ZERO)
		for sx: float in [-1.0, 1.0]:
			_part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.08, 1.58, 0.08), Vector3(sx * 0.10, 1.35, 0.15), Vector3(-sx * 0.08, 1.08, 0.13)]), _same2(Vector2(0.03, 0.012), 3), 5), oak(), Vector3.ZERO)
			_part(b, poly_mesh(PackedVector2Array([Vector2(0, 0), Vector2(sx * 0.20, 0.16), Vector2(sx * 0.42, 0.10), Vector2(sx * 0.30, -0.12)]), 0.03), cloth([RUST, BLUE, GOLDEN][int(d) % 3]), Vector3(sx * 0.10, 1.40, -0.12))
		_part(b, loop(0.17, 0.12, Vector2(0.03, 0.05), 18, 5), oak(), Vector3(0, 1.10, 0))
		WorldProps.cyl(b, 0.3, 1.7)
	_light(c + Vector3(-1.0, 4.4, 0), Color(1.0, 0.92, 0.74), 3.0, 12.0)
	beam(c + Vector3(1.5, 8.6, 1.0), c + Vector3(-1.2, 0.3, 0), 0.5, 1.7, Color(1.0, 0.90, 0.68), 0.16)
	dress_room("harness", 5, [on_wall("harness", 180, 0, 0).origin, spot("harness", 118, 0), spot("harness", 242, 0), spot("harness", 300, 0)])


func _on_updraft() -> void:
	GameState.set_objective("Climb higher than the wind does")
	tell(T_BEATS + "\n---\nFlick is quiet for a moment.\n\nFlick: \"Three wing beats. That's how many a bird needs to do, and then it counts as real flying.\"")


func _restore_lofts() -> void:
	for k in 5:
		if done("kites"):
			reels[k] = REEL.find(FLOWN[SPIRES[k]])
		_fly(k, true)
	if done("kites"):
		_kites_done(true)
	if done("ballast"):
		_drop_bag(true)
	if done("loftgate"):
		_gate_up = 3.75
		loft_gate.position.y = D2 + 3.75
		wedge_it.enabled = false
	if done("patches"):
		dry_state = 2
		dry_vents[0].set_open(true, true)
