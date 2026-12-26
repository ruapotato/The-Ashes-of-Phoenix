class_name CanyonPlaces
extends Node3D
## The parts of the canyon that are neither the wind nor the wind-people: the hanging garden behind its fall, the violet
## slot, the painted room, the whistling gallery, the Still, the fins in the narrows, the bridges, the Candle, the arch,
## the Swallow Stair (only wings with a beat in them get up it) and the bleached rim it leads to.

const L := preload("res://scripts/world/canyon_land.gd")
const K := preload("res://scripts/world/canyon_kit.gd")
const NARROWS := Vector2(-90.0, -63.0)
const LIFT_Z := 50.0

var g: Node3D                             # Canyon
var span: Broken                          # the bridge that fell
var stopper: Broken                       # the stone over the crack in the gallery
var gallery_wind: CanyonGust
var narrows: CanyonGust
var fins: Array[Vector3] = []
var candle := Vector3.ZERO
var arch_top := Vector3.ZERO
var stair: Array[Vector3] = []            # where each shelf can be landed on
var basket: AnimatableBody3D
var basket_low := 0.0
var basket_high := 0.0
var perch := Vector3.ZERO
var _basket_to := 0.0
var _works: Array = []                    # [middle, radius]
var _birds: MultiMesh
var _bird_data: Array = []
var _motes: CPUParticles3D
var _falls: Array[ShaderMaterial] = []
var _sprays: Array[CPUParticles3D] = []
var _shafts: Array[MeshInstance3D] = []
var _t := 0.0


func _init(canyon: Node3D) -> void:
	g = canyon
	name = "CanyonPlaces"
	_garden()
	_slot()
	_room()
	_gallery()
	_still()
	_narrows()
	_bridges()
	_candle()
	_arch()
	_swallow_stair()
	_rim()
	_head_fall()
	_lines()
	_stepping_stones()
	_swallows()
	_drift()


func keep_clear(p: Vector3) -> bool:
	for w: Array in _works:
		if p.distance_to(w[0]) < float(w[1]):
			return true
	return false


## The frame of an opening: x along the wall, y up from its sill, z out into the canyon.
static func frame(id: String) -> Transform3D:
	var m: Array = K.mouth(id)
	return Transform3D(Basis(Vector3.UP, float(m[1])), m[0])


func _light(p: Vector3, col: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.position = p
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70.0
	l.distance_fade_length = 20.0
	g.add_child(l)
	return l


## Falling water along a line of points, `wide` across.
func _fall(pts: PackedVector3Array, side: Vector3, wide: Array, speed: float) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var run := 0.0
	for i in pts.size():
		if i > 0:
			run += pts[i].distance_to(pts[i - 1])
		for k in 5:
			var f: float = k / 4.0
			var mid: Vector3 = side.cross(Vector3.UP) * sin(f * PI) * 0.35
			v.append(pts[i] + side * lerpf(-0.5, 0.5, f) * float(wide[i]) + mid * signf(-mid.dot(pts[0] - pts[pts.size() - 1])))
			uv.append(Vector2(f, run))
		if i > 0:
			for k2 in 4:
				var a: int = (i - 1) * 5 + k2
				idx.append_array(PackedInt32Array([a, a + 1, a + 5, a + 1, a + 6, a + 5]))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/canyon_water.gdshader")
	m.set_shader_parameter("fall", 1.0)
	m.set_shader_parameter("speed", speed)
	var mi := WorldProps.part(g, MeshKit.build(v, uv, idx), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_falls.append(m)


func _spray(p: Vector3, wide: float, amount: int) -> void:
	var s: CPUParticles3D = FoeKit.motes(Color(0.92, 0.97, 0.96, 0.55), amount, 1.6, 0.5, 1.3)
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	s.emission_box_extents = Vector3(wide * 0.5, 0.1, wide * 0.5)
	s.gravity = Vector3(0, -1.6, 0)
	s.direction = Vector3.UP
	s.spread = 50.0
	s.position = p
	g.start_later.append(s)
	_sprays.append(s)
	s.visibility_range_end = 90.0
	g.add_child(s)


# ---------------------------------------------------------------- the hanging garden

func _garden() -> void:
	var f: Transform3D = frame("garden")
	K.hollow(g, "garden", PackedVector3Array([Vector3(0, 0, 0.5), Vector3(0, 0, -2.5), Vector3(0, 0, -5.5), Vector3(0, 0, -8.5), Vector3(0, 0, -10.5)]),
		[[8.6, 10.5], [8.8, 9.8], [8.0, 8.4], [6.2, 6.4], [4.4, 4.6]], "garden", "garden", 0.9)
	# the water comes out of the green seam and lets go of the rock
	_fall(PackedVector3Array([f * Vector3(0.6, 14.4, -0.6), f * Vector3(0.6, 14.2, 0.9), f * Vector3(0.6, 12.6, 2.2), f * Vector3(0.6, 8.0, 3.1), f * Vector3(0.6, 0.05, 3.5)]), f.basis.x, [3.0, 3.4, 4.0, 4.6, 5.0], 2.2)
	_spray(f * Vector3(0.6, 0.3, 3.5), 4.6, 46)
	_spray(f * Vector3(0.6, -7.2, 9.6), 3.0, 24)
	# a basin worn by it, and the runnel over the lip
	var basin: Vector3 = f * Vector3(0.6, 0, 3.9)
	var b := WorldProps.body(g, basin, 0.4)
	WorldProps.part(b, K.weathered(MeshKit.ring(3.0, 2.1, Vector2(0.34, 0.42), 30, 8), 0.16, basin, 2.0), K.mat("garden"), Vector3(0, 0.0, 0))
	var pool := WorldProps.part(b, MeshKit.column([[-0.1, 2.95, 2.05], [0.20, 2.95, 2.05]], 30), _still_water())
	pool.set_meta("nobake", true)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fall(PackedVector3Array([f * Vector3(0.6, 0.20, 5.2), f * Vector3(0.7, 0.04, 7.4), f * Vector3(0.7, -0.30, 8.35), f * Vector3(0.8, -3.2, 9.35), f * Vector3(0.9, -7.35, 9.9)]), f.basis.x, [1.0, 1.4, 1.6, 2.0, 2.3], 2.0)
	# green things: thick at the back and round the water, hanging from the brow
	var ferns: Array = []
	var broad: Array = []
	var trail: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for k in 150:
		var q := Vector3(rng.randf_range(-8.0, 8.0), 0.0, rng.randf_range(-8.6, 6.6))
		if absf(q.x) > 7.8 - maxf(0.0, -q.z) * 0.42 or (absf(q.x - 0.6) < 3.3 and absf(q.z - 3.9) < 2.5) or (absf(q.x + 0.6) < 2.6 and q.z < -6.4) or (absf(q.x + 4.4) < 1.5 and q.z > -7.5):
			continue
		var w: Vector3 = f * q
		if q.z > 0.4:
			w.y = g.height_at(w.x, w.z)
		var s: float = rng.randf_range(0.6, 1.35)
		(ferns if k % 4 != 0 else broad).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), w - Vector3(0, 0.03, 0)))
	for k2 in 44:
		var u: float = rng.randf_range(-0.94, 0.94)
		var p := Vector3(u * 8.5, L.arch(u) * 10.3 - 0.1, rng.randf_range(-2.2, 0.8))
		trail.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, rng.randf_range(0.7, 1.7), 1.0)), f * p))
	g.batch(K.plant("fern", 13, 0.95, 0.075, 0.95), K.mat("fern"), ferns)
	g.batch(K.plant("broad", 7, 1.25, 0.19, 0.6), K.mat("fern"), broad)
	g.batch(WorldProps.mesh("cn_trail", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in 5:
			var a: float = v * 1.3
			var o := Vector3(cos(a) * 0.3, 0, sin(a) * 0.3)
			var ln: float = 1.1 + 0.9 * absf(sin(v * 2.2))
			for j in 9:
				var y: float = -ln * j / 9.0
				var side := Vector3(cos(a + j * 2.1), -0.35, sin(a + j * 2.1)) * 0.17
				for e: Array in [[o + Vector3(0, y, 0), 0.0], [o + Vector3(0, y - 0.05, 0) + side + Vector3(0, 0.08, 0), 0.7], [o + Vector3(0, y - 0.16, 0) + side * 0.9, 1.0]]:
					st.set_normal(Vector3(o.x, 0.6, o.z).normalized())
					st.set_uv(Vector2(0.5, e[1]))
					st.add_vertex(e[0])
		st.index()
		return st.commit()), K.mat("fern"), trail)
	# flowers, in twos and threes
	for k3 in 11:
		var q2 := Vector3([-6.6, -5.9, 5.4, 6.2, 4.6, -1.4, 2.2, -6.4, 6.4, 3.4, 5.2][k3], 0, [1.6, -1.5, 1.8, -0.8, -3.0, -5.6, -6.4, 4.2, 4.0, -4.6, 5.4][k3])
		var w2: Vector3 = f * q2
		if q2.z > 0.4:
			w2.y = g.height_at(w2.x, w2.z)
		_flower(w2, [Color(1.0, 0.52, 0.30), Color(0.98, 0.84, 0.36), Color(0.92, 0.42, 0.62)][k3 % 3])
	_light(f * Vector3(0, 4.6, -3.0), Color(0.72, 1.0, 0.76), 1.5, 12.0)
	# at the back, where the wet does not reach: her again
	var slab: Vector3 = f * Vector3(-0.6, 0, -10.42)
	var sb := WorldProps.body(g, slab, atan2(f.basis.z.x, f.basis.z.z))
	K.painting(sb, Vector3(0, 1.95, 0), 0.0, Vector2(5.2, 3.1), 1)
	WorldProps.plaque(sb, Vector3(0, 1.4, 1.2), "Look at the painting", "Red earth and soot, put on with a finger. A girl with her arms out, and on her arms a pair of wings that somebody has clearly SEWN: you can count the seams.\n\nHer hair goes off to one side like a flag. It is the only thing up there painted with a good red.\n---\nFlick: \"Sewn-on wings. And she got off the ground?\"\n---\nFlick: \"...I've got real ones and I can't get off a BOOKSHELF.\"", 2.7)
	g.spots["garden_painting"] = [slab + f.basis.z * 2.2 + Vector3(0, 0.05, 0), atan2(-f.basis.z.x, -f.basis.z.z)]


func _flower(p: Vector3, c: Color) -> void:
	var b := WorldProps.body(g, p, p.x)
	var m := Mats.toon(c, {"color2": c.lightened(0.35), "gradient": 1.0, "outline": 0.006, "emission": c * 0.12})
	for k in 3:
		var a: float = k * 2.1
		var top := Vector3(cos(a) * 0.22, 0.42 + 0.14 * k, sin(a) * 0.22)
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3.ZERO, top * 0.55 + Vector3(0, 0.05, 0), top]), [0.016, 0.013, 0.011], 4), K.mat("fern"))
		WorldProps.part(b, WorldProps.mesh("cn_bell", func() -> Mesh: return K.lathe([[0.0, 0.015], [0.05, 0.05], [0.12, 0.07], [0.19, 0.135], [0.185, 0.10], [0.08, 0.03]], 10)), m, top - Vector3(0, 0.02, 0), Vector3.ONE, Vector3(0.5 * cos(a), a, 0.5 * sin(a)))


static func _still_water() -> StandardMaterial3D:
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.22, 0.52, 0.48, 0.80)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.1
	wet.metallic = 0.2
	wet.emission_enabled = true
	wet.emission = Color(0.03, 0.09, 0.08)
	return wet


# ---------------------------------------------------------------- the violet slot

const SLOT_PATH: Array = [Vector3(0, 0, 0.5), Vector3(0, 0, -3.0), Vector3(1.1, 0.1, -7.0), Vector3(0.2, 0.3, -11.0), Vector3(-2.2, 0.5, -15.0), Vector3(-1.8, 0.7, -19.5), Vector3(0.6, 0.8, -23.0), Vector3(1.4, 0.8, -27.0), Vector3(1.4, 0.8, -31.5), Vector3(1.4, 0.8, -34.5)]

func _slot() -> void:
	var f: Transform3D = frame("slot")
	K.hollow(g, "slot", PackedVector3Array(SLOT_PATH), [[1.9, 7.8], [1.45, 8.6], [1.25, 10.0], [1.5, 10.5], [1.2, 9.5], [1.35, 10.0], [2.4, 9.5], [4.4, 9.0], [4.8, 8.5], [3.2, 6.5]], "slot", "rock", 0.55)
	# a crack of sky far overhead, seen as nothing but the light that gets down it
	for e: Array in [[2, 1.1, Color(0.95, 0.62, 1.0)], [4, 1.0, Color(0.70, 0.55, 1.0)], [6, 0.9, Color(0.85, 0.60, 1.0)]]:
		_light(f * ((SLOT_PATH[e[0]] as Vector3) + Vector3(0, 4.6, 0)), e[2], e[1], 8.5)
	_shafts.append(K.light_shaft(g, f * Vector3(0.2, 10.5, -11.2), f * Vector3(0.5, 0.3, -10.6), 0.25, 0.9, Color(0.95, 0.72, 1.0)))
	_shafts.append(K.light_shaft(g, f * Vector3(1.0, 9.8, -29.5), f * Vector3(1.9, 0.8, -28.6), 0.7, 2.1, Color(1.0, 0.82, 0.55)))
	_light(f * Vector3(1.7, 3.0, -29.0), Color(1.0, 0.78, 0.55), 1.5, 8.5)
	var hark := FoeHark.new()
	hark.position = f * Vector3(1.2, 0.95, -29.6)
	hark.rotation.y = atan2(f.basis.z.x, f.basis.z.z)
	hark.roam = 1.6
	g.add_child(hark)
	var cache := WorldCache.new("cn_slot", false, 40, "Pushed right to the back, where the sun has never been: a surveyor's satchel. In it, a purse, half a biscuit, and a map of the canyon with \"NO\" written across it.")
	cache.position = f * Vector3(2.6, 0.82, -33.2)
	cache.rotation.y = atan2(f.basis.z.x, f.basis.z.z) - 0.4
	g.add_child(cache)
	g.spots["slot_cache"] = [f * Vector3(2.2, 0.9, -31.6), atan2(-f.basis.z.x, -f.basis.z.z)]
	for k in 5:
		K.boulder(g, f * Vector3([-1.9, 5.3, -2.4, 5.4, -0.4][k], 0.8, [-26.9, -28.2, -30.6, -31.4, -33.4][k]), [0.5, 0.6, 0.7, 0.45, 0.5][k], "slot_loose")
	WorldProps.plaque(g, f * Vector3(-0.2, 1.4, 1.4), "Read what is scratched here", "Scratched beside the crack at about the height of a very annoyed person:\n\nIT HEARS YOU. IT CANNOT SEE YOU. I CANNOT STRESS THIS ENOUGH.\nWALK LIKE YOU OWE IT MONEY.", 2.0)


# ---------------------------------------------------------------- the painted room, at the Reed's ledge

func _room() -> void:
	var f: Transform3D = frame("room")
	K.hollow(g, "room", PackedVector3Array([Vector3(0, 0, 0.4), Vector3(0, 0, -1.6), Vector3(0, 0, -4.0), Vector3(0, 0, -6.6)]), [[2.1, 3.7], [2.4, 3.9], [3.1, 4.3], [2.9, 3.8]], "cave", "rock", 0.18)
	var bars := WorldBars.new(4.9, 3.9)
	bars.transform = f * Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.2))
	g.add_child(bars)
	var slab: Vector3 = f * Vector3(-0.1, 0, -6.52)
	var sb := WorldProps.body(g, slab, atan2(f.basis.z.x, f.basis.z.z))
	K.painting(sb, Vector3(0, 1.60, 0), 0.0, Vector2(4.2, 2.2), 0)
	WorldProps.plaque(sb, Vector3(-0.9, 1.3, 1.1), "Look at the painting", "Four pipes, and a river of wind running along under them. There is a girl at each. It is the same girl; she has the same hair.\n---\nAt the first pipe she holds up her hand, and the lid is drawn all in gold.\n\nAt the second she is behind bars, with a stick.\n---\nAt the third she is not there. There is a round gold thing in a hanging dish, all by itself.\n\nAt the fourth there is a fire. And over the fourth, right up at the top, there she is again.\n---\nFlick: \"First, second, third, fourth. That's not a picture, that's INSTRUCTIONS.\"\n---\nFlick: \"...Funny. Whoever she was, she had an egg.\"", 2.5)
	g.spots["room_painting"] = [f * Vector3(-1.0, 0.05, -3.8), atan2(-f.basis.z.x, -f.basis.z.z)]
	g.spots["room_door"] = [f * Vector3(0, 0.05, 1.4), atan2(-f.basis.z.x, -f.basis.z.z)]
	var hands: Vector3 = f * Vector3(-2.75, 0, -3.2)
	var hb := WorldProps.body(g, hands, atan2(f.basis.z.x, f.basis.z.z) + 1.25)
	K.painting(hb, Vector3(0, 1.5, 0.18), 0.0, Vector2(1.7, 1.2), 2)
	_light(f * Vector3(0, 2.7, -3.6), Color(1.0, 0.72, 0.45), 1.7, 7.0)
	# a lamp somebody left, and a stool
	KeepKit.stool(sb, Vector3(-2.0, 0.0, 1.6), WorldProps.mat("pale_wood"))
	WorldProps.plaque(g, f * Vector3(0, 1.2, 0.2), "Look through the bars", func() -> String:
		if GameState.flag("cn_reed"):
			return "The keeper's room: a stool, a painted wall, and the stick, leaning the way you left it."
		return "Bars as thick as your wrist. Behind them somebody has painted the whole of the back wall; there is a stool, and a stick standing up out of a stone, with a blue knob on it.\n---\nFlick: \"Too narrow for you. Too narrow for ME, and I'm mostly fluff. It'd have to be something you could blow through a keyhole. ({ash}.)\"", 1.7)


# ---------------------------------------------------------------- the whistling gallery

func _gallery() -> void:
	var f: Transform3D = frame("gallery")
	K.hollow(g, "gallery", PackedVector3Array([Vector3(0, 0, 0.4), Vector3(0, 0, -3.5), Vector3(0.5, 0, -7.5), Vector3(0.7, 0, -11.0), Vector3(0.7, 0, -14.0)]), [[1.9, 3.7], [1.7, 3.6], [2.3, 3.8], [2.6, 4.0], [1.9, 3.2]], "cave", "rock", 0.22)
	gallery_wind = CanyonGust.new(Vector3(4.6, 4.2, 12.0), Vector3(0, 0, 9.0), Color(1.0, 0.95, 0.85))
	gallery_wind.shoves = 7.6
	gallery_wind.transform = f * Transform3D(Basis.IDENTITY, Vector3(0.3, 1.9, -5.2))
	g.add_child(gallery_wind)
	# the crack it comes from, and the round stone that used to sit in it
	var at: Vector3 = f * Vector3(-1.55, 0, -7.4)
	var yaw: float = atan2(f.basis.z.x, f.basis.z.z) + 0.95
	var hole := WorldProps.body(g, at, yaw)
	WorldProps.part(hole, WorldProps.ball(), K.mat("dark"), Vector3(0, 1.35, 0.02), Vector3(0.70, 0.95, 0.10))
	WorldProps.part(hole, K.weathered(MeshKit.ring(0.92, 1.12, Vector2(0.24, 0.26), 22, 8), 0.07, at, 2.0), K.mat("carved"), Vector3(0, 1.35, 0.06), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	stopper = Broken.new("cn_stopper")
	stopper.position = at
	stopper.rotation.y = yaw
	stopper.centre = Vector3(0, 1.3, 0.3)
	stopper.reach = 12.0
	for k in 6:
		var a: float = TAU * k / 6.0 + 0.3
		var o := Vector3(cos(a), sin(a), 0)
		WorldProps.part(stopper.whole, _wedge(k), K.mat("carved"), Vector3(0, 1.35, 0.30) + o * 0.02, Vector3.ONE, Vector3(0, 0, a))
		var piece := WorldProps.part(stopper.ruin, _wedge(k), K.mat("carved"), Vector3(0.7 + sin(k * 2.0) * 0.7, 0.10, 0.9 + cos(k * 3.0) * 0.5), Vector3.ONE * 0.9, Vector3(PI * 0.5 + 0.1 * sin(k * 4.0), 0, k * 1.4))
		piece.set_meta("piece", true)
	WorldProps.collider(stopper.whole, Vector3(1.9, 2.2, 0.3), Vector3(0, 1.3, 0.25))
	g.add_child(stopper)
	if GameState.flags.get("cn_held", "") == "stopper":
		stopper.set_whole(true)
		gallery_wind.on = false
	stopper.mended.connect(func(on: bool) -> void:
		g.held(stopper, "stopper", on)
		gallery_wind.on = not on
		if on and not GameState.flag("cn_said_stop"):
			GameState.flags["cn_said_stop"] = true
			g.say("The round stone puts itself back in its crack and the whistling stops, in the middle of a note.\n---\nFlick: \"Ooh. My feathers have gone back the right way. ...And there's somebody IN there, Ember. Listen.\""))
	var cage := CagedPhoenix.new("canyon_gallery")
	cage.position = f * Vector3(0.7, 0.0, -12.2)
	g.add_child(cage)
	_light(f * Vector3(0.7, 2.8, -11.0), Color(1.0, 0.70, 0.40), 1.7, 6.5)
	WorldProps.plaque(g, f * Vector3(1.6, 1.3, 1.5), "Look into the whistling hole", func() -> String:
		if stopper.on:
			return "A tunnel, going back into the rock. Quite still."
		return "A tunnel, and a wind coming out of it that would take the hat off a statue. It is not coming from the end, though. It is coming from a crack in the left-hand wall, a few steps in, with bits of round stone lying under it.\n---\nSomething at the far end is cheeping, in between gusts.", 2.0)


static func _wedge(k: int) -> Mesh:
	return WorldProps.mesh("cn_wedge", func() -> Mesh:
		var pts := PackedVector3Array()
		var radii: Array = []
		for i in 6:
			var f: float = i / 5.0
			pts.append(Vector3(0.10 + f * 0.98, 0, 0))
			radii.append(Vector2(0.13, 0.06 + f * 0.52 * (1.0 if i < 5 else 0.94)))
		return MeshKit.tube(pts, radii, 8, Vector3.BACK))


# ---------------------------------------------------------------- the Still

func _still() -> void:
	var f: Transform3D = frame("still")
	K.hollow(g, "still", PackedVector3Array([Vector3(0, 0, 0.5), Vector3(0, 0, -2.0), Vector3(0, 0, -4.4)]), [[2.7, 4.2], [2.9, 4.0], [2.3, 3.0]], "cave", "rock", 0.3)
	var b := WorldProps.body(g, f * Vector3(-0.9, 0, -3.2), 0.4)
	# ash that has lain where it fell: low ridges, one on another, and a few black sticks
	for e: Array in [[0.0, 0.0, 1.7, 0.20, 0.3], [0.5, 0.5, 1.1, 0.17, 1.9], [-0.8, 0.3, 1.0, 0.24, 2.6], [0.1, -0.5, 0.8, 0.30, 0.9]]:
		WorldProps.part(b, WorldProps.mesh("cn_ash", func() -> Mesh: return K.weathered(MeshKit.column([[-0.1, 1.0, 0.62], [0.12, 0.88, 0.52], [0.45, 0.62, 0.34], [0.78, 0.36, 0.18], [1.0, 0.10, 0.05]], 22), 0.10, Vector3(4, 0, 2), 3.0)), KeepKit.mat("ash"), Vector3(e[0], -0.02, e[1]), Vector3(e[2], e[3], e[2]), Vector3(0, e[4], 0))
	for k in 6:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(cos(k * 2.0) * 0.7, 0.10, sin(k * 2.0) * 0.5), Vector3(cos(k * 2.0 + 0.5) * 1.25, 0.16 + 0.05 * (k % 3), sin(k * 2.0 + 0.5) * 0.9)]), [0.045, 0.02], 5), K.mat("dark"))
	if GameState.flag("aerie_done"):
		K.streamer(g, f * Vector3(1.2, 0, -1.4), 2.3, K.DYES[1], Vector3(0.2, 0.4, 1.0), 1.3)
		_flower(f * Vector3(-0.7, 0.24, -3.0), Color(1.0, 0.62, 0.25))
		WorldProps.plaque(g, f * Vector3(0, 1.2, -1.6), "Stand here a moment", "There is a breeze in here. It has the shy, careful look of something that has only just been told it is allowed.\n\nOut of the middle of the ash, a flower is coming up.\n---\nFlick: \"...Warm.\"", 2.4)
		return
	var dead: Array = K.streamer(g, f * Vector3(1.2, 0, -1.4), 2.3, Color(0.34, 0.31, 0.30), Vector3(0.1, 0.2, 1.0), 1.3)
	(dead[1] as ShaderMaterial).set_shader_parameter("blow", 0.0)
	var mi: MeshInstance3D = dead[0]
	var top: Vector3 = dead[2]
	var hang := Basis(Vector3(1, 0, 0), 1.42)
	mi.transform = Transform3D(hang, top - hang * top)
	WorldProps.plaque(g, f * Vector3(0, 1.2, -1.6), "Stand here a moment", "No wind.\n\nEverywhere else in this canyon something is always moving: a flag, a leaf, your hair. In here a streamer hangs down its pole like a wet sock, and a little heap of grey ash has lain on the floor for so long that it has edges.\n---\nYour breath smokes.\n---\nFlick is right down inside your collar.\n\nFlick: \"It isn't that the wind can't get in. It's that it doesn't WANT to. ...Can we go? Can we go now, please?\"", 2.4)
	_light(f * Vector3(0, 2.2, -2.6), Color(0.45, 0.58, 0.85), 0.9, 5.0)
	surface(f * Vector3(0, 0, -2.5), 4.0, "dirt")


func surface(p: Vector3, r: float, kind: String) -> void:
	g.surface_zones.append([Vector2(p.x, p.z), r, kind, p.y - 1.0])


# ---------------------------------------------------------------- the narrows

## A wind down the west bank that comes and goes, and fins of rock to get behind.
func _narrows() -> void:
	for z: float in [-69.0, -76.5, -84.0]:
		var p: Vector3 = L.bank(L.WEST, z, 0.48)
		fins.append(p)
		_works.append([p, 4.6])
		var b := WorldProps.body(g, p - Vector3(0, 0.6, 0), 0.0)
		var pts := PackedVector3Array()
		var radii: Array = []
		for i in 13:                       # broad in the foot, waisted, and leaning over at the top like a breaking wave
			var f: float = i / 12.0
			pts.append(Vector3(0.30 * sin(f * 4.0 + z), f * 5.2, 0.95 * pow(f, 2.4)))
			var wide: float = L.tab([[0.0, 1.95], [0.18, 1.62], [0.42, 1.30], [0.62, 1.42], [0.80, 1.05], [0.93, 0.62], [1.0, 0.16]], f)
			radii.append(Vector2(wide, lerpf(0.80, 0.20, pow(f, 1.3))))
		K.stand(b, K.weathered(MeshKit.tube(pts, radii, 18), 0.26, p, 1.5), K.mat("rock"))
		for row in 2:
			var wave := PackedVector3Array()
			for q in 9:
				var x: float = lerpf(-0.85, 0.85, q / 8.0)
				wave.append(Vector3(x + 0.1, 1.75 + row * 0.34 + 0.09 * sin(q * 1.6), 0.10 + 0.72 * sqrt(1.0 - pow(x / 1.45, 2.0))))
			WorldProps.part(b, MeshKit.tube(wave, MeshKit.taper(9, Vector2(0.025, 0.05), Vector2(0.055, 0.07), 0.4), 6), K.mat("blue"))
	var mid := Vector3(fins[1].x, 4.5, (NARROWS.x + NARROWS.y) * 0.5)
	narrows = CanyonGust.new(Vector3(15.0, 8.0, NARROWS.y - NARROWS.x), Vector3(0, 0, 10.0), Color(1.0, 0.92, 0.80))
	narrows.position = mid
	narrows.shoves = 6.6
	narrows.pulse = Vector2(2.6, 3.0)
	narrows.lee.append(sheltered)
	g.add_child(narrows)
	WorldProps.plaque(g, L.bank(L.WEST, -61.0, 0.7) + Vector3(0, 1.2, 0), "Read the stone", "THE NARROWS.\n\nIt breathes OUT. It breathes IN.\nWalk on the IN.", 2.2)
	var st: Vector3 = L.bank(L.WEST, -61.0, 0.86)
	_works.append([st, 3.0])
	var sb := WorldProps.body(g, st, 0.35)
	K.stand(sb, K.weathered(MeshKit.column([[-0.4, 0.75, 0.4], [0.8, 0.66, 0.34], [1.5, 0.5, 0.28], [1.7, 0.2, 0.14]], 12), 0.07, st, 1.5), K.mat("carved"))
	for k in 3:
		WorldProps.part(sb, MeshKit.tube(PackedVector3Array([Vector3(-0.36, 1.22 - k * 0.26, 0.36 + k * 0.03), Vector3(0, 1.28 - k * 0.26, 0.40 + k * 0.03), Vector3(0.36, 1.22 - k * 0.26, 0.36 + k * 0.03)]), [0.03, 0.045, 0.02], 5), K.mat("blue"))


## Behind (south of) a fin.
func sheltered(p: Vector3) -> bool:
	for q in fins:
		if absf(p.x - q.x) < 1.75 and p.z > q.z - 0.2 and p.z < q.z + 3.3 and p.y < q.y + 5.0:
			return true
	return false


# ---------------------------------------------------------------- bridges

func _bridges() -> void:
	var cloth: CanyonKit.Cloth = g.cloth
	var a: Vector3 = L.bench(L.WEST, 0, 40.0, 0.01) + Vector3(0, 0.08, 0)
	var b: Vector3 = L.bench(L.EAST, 0, 37.5, 0.02) + Vector3(0, 0.08, 0)
	K.bridge(g, a, b, 1.9)
	var way: Vector3 = Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	K.gateposts(g, a - way * 0.1, way)
	K.gateposts(g, b + way * 0.1, way)
	for s: float in [-1.0, 1.0]:
		var side: Vector3 = way.cross(Vector3.UP) * s * 1.05
		K.flags(g, cloth, a + side + Vector3(0, 2.4, 0), b + side + Vector3(0, 2.4, 0), 1.5, 0.34, 0.95)
	surface(a.lerp(b, 0.5), a.distance_to(b) * 0.5, "wood")
	g.spots["bridge_w"] = [a, 0.0]
	g.spots["bridge_e"] = [b, 0.0]
	# the one that fell, from the garden's lip over to Wilf's perch
	var c: Vector3 = L.bench(L.EAST, 0, -32.5, 0.02) + Vector3(0, 0.08, 0)
	var d: Vector3 = L.bench(L.WEST, 0, -33.0, 0.02) + Vector3(0, 0.08, 0)
	perch = L.bench(L.WEST, 0, -33.0, 0.5)
	var way2: Vector3 = Vector3(d.x - c.x, 0, d.z - c.z).normalized()
	K.gateposts(g, c - way2 * 0.1, way2)
	K.gateposts(g, d + way2 * 0.1, way2)
	span = Broken.new("cn_span")
	span.position = c
	span.centre = way2 * 2.6 + Vector3(0, 0.9, 0)
	span.reach = 8.5
	K.bridge(g, c, d, 1.4, null, span.whole)
	for e: Array in [[Vector3.ZERO, way2, 0.0], [d - c, -way2, 1.0]]:
		for s2: float in [-0.88, 0.88]:
			var side2: Vector3 = way2.cross(Vector3.UP) * s2
			var o: Vector3 = (e[0] as Vector3) + side2
			WorldProps.part(span.ruin, MeshKit.tube(PackedVector3Array([o + Vector3(0, 0.95, 0), o + (e[1] as Vector3) * 0.55 + Vector3(0, 0.1, 0), o + (e[1] as Vector3) * 0.75 + Vector3(0, -1.4, 0), o + (e[1] as Vector3) * 0.7 + Vector3(0, -3.0 - s2, 0)]), [0.03, 0.03, 0.028, 0.02], 5), WorldProps.mat("rope"))
		for k in 4:
			WorldProps.part(span.ruin, MeshKit.round_box(Vector3(1.6, 0.08, 0.34), 0.03, 0.035, 21 + k), WorldProps.mat("wood"), (e[0] as Vector3) + (e[1] as Vector3) * (0.62 + 0.06 * k) + Vector3(0, -0.45 - k * 0.62, 0), Vector3.ONE, Vector3(1.35, atan2(way2.x, way2.z), 0.12 * sin(k * 2.0)))
	g.add_child(span)
	span.whole.set_meta("bridge", true)
	if GameState.flags.get("cn_held", "") == "span":
		span.set_whole(true)
	span.mended.connect(func(on: bool) -> void:
		g.held(span, "span", on))
	WorldProps.plaque(g, c - way2 * 0.9 + Vector3(0, 1.0, 0), "Look at the posts", func() -> String:
		if span.on:
			return "WILF'S BRIDGE, it says on the post. It is all there, every plank, as long as you go on thinking about it."
		return "WILF'S BRIDGE, it says on the post. Under that, in newer paint: MIND THE BRIDGE. Under that: WHAT BRIDGE.\n---\nThe rest of it is hanging down the cliff on both sides.", 1.7)


# ---------------------------------------------------------------- the Candle, and the arch

func _candle() -> void:
	var foot := Vector3(L.centre(-23.0) - 9.8, 0, -23.0)
	foot.y = g.height_at(foot.x, foot.z) - 1.0
	var h: float = 47.6 - foot.y
	K.stack(g, foot, h, 2.7, [[0.0, 1.75], [0.08, 1.35], [0.2, 0.92], [0.34, 1.10], [0.42, 0.78], [0.58, 0.95], [0.66, 0.70], [0.8, 0.72], [0.90, 0.80], [0.94, 1.22], [1.0, 1.15]])
	_works.append([foot, 6.0])
	candle = Vector3(foot.x, 47.9, foot.z)
	var cache := WorldCache.new("cn_candle", true, 10, "On top of the Candle, under a flat stone: a child's shoe, very old, stuffed with wool to make it fit - and wrapped in the wool, something warm.")
	cache.position = candle + Vector3(-0.5, -0.04, -0.5)
	cache.rotation.y = 0.7
	g.add_child(cache)


func _arch() -> void:
	var a: Vector3 = L.face(L.WEST, 20.0, 33.0, -5.0)[0]
	var b: Vector3 = L.face(L.EAST, 23.0, 35.0, -5.0)[0]
	var pts := MeshKit.bezier(a, a.lerp(b, 0.22) + Vector3(0, 13.0, 0), a.lerp(b, 0.74) + Vector3(0, 11.0, 2.5), b, 26)
	var radii: Array = []
	for k in pts.size():
		var f: float = k / 26.0
		var fat: float = 1.0 + 1.9 * pow(absf(f * 2.0 - 1.0), 2.0) + 0.18 * sin(f * 19.0)
		radii.append(Vector2(2.1 * lerpf(1.0, fat, 0.55), 1.75 * fat))
	var body := WorldProps.body(g, Vector3.ZERO)
	K.stand(body, K.weathered(MeshKit.tube(pts, radii, 18, Vector3(0, 0, 1)), 0.6), K.mat("rock"))
	arch_top = pts[13] + Vector3(0, 1.8, 0)
	VillageBuild.kept_stone(g, "cn_arch", 20, pts[13] + Vector3(0, 2.0, 0))
	VillageBuild.kept_stone(g, "cn_arch2", 5, pts[7] + Vector3(0, 2.7, 0))


# ---------------------------------------------------------------- the Swallow Stair, the rim, the basket

func _swallow_stair() -> void:
	for e: Array in [[41.0, 23.3], [33.5, 30.4]]:
		stair.append(K.shelf(g, L.WEST, e[0], e[1], 1.9))
	stair.append(L.bench(L.WEST, 1, 27.0, 0.45))
	for e2: Array in [[34.0, 43.2], [28.0, 49.2], [34.5, 55.0]]:
		stair.append(K.shelf(g, L.WEST, e2[0], e2[1], 1.9))
	stair.append(L.bench(L.WEST, 2, 29.0, 0.10))
	var vals: Array[int] = [5, 5, 5, 5, 20, 5]
	for k in 6:
		VillageBuild.kept_stone(g, "cn_stair%d" % k, vals[k], stair[k] + Vector3(0, 0.02, 0))
	# nests: mud cups under the shelves and up the wall beside them
	for k2 in 26:
		var y: float = 21.0 + k2 * 1.45
		var f: Array = L.face(L.WEST, 37.0 + sin(k2 * 2.3) * 9.0, y, 0.0)
		var b := WorldProps.body(g, f[0])
		WorldProps.part(b, WorldProps.mesh("cn_nest", func() -> Mesh: return K.weathered(K.lathe([[-0.26, 0.04], [-0.16, 0.17], [0.0, 0.25], [0.07, 0.23], [0.02, 0.16]], 12), 0.02, Vector3.ZERO, 6.0)), WorldProps.mat("nest"))
	WorldProps.plaque(g, L.bench(L.WEST, 0, 41.0, 0.86) + Vector3(0, 1.2, 0), "Look up", func() -> String:
		if GameState.has_item("updraft"):
			return "The Swallow Stair: a shelf, and a shelf, and a shelf, all the way up to the rim. Each one is about as far over the last as three good wingbeats.\n---\nFlick: \"You flap. I'll shout encouragement.\""
		return "Shelves of rock, one over another, all the way up to the rim. The lowest is six times as high as you can jump. The swallows use it as a stair, and are smug about it.\n---\nFlick: \"There's no wind here to ride. You'd have to push yourself UP, somehow. With what? ...No, really, I'm asking. For a friend.\"", 2.0)


func _rim() -> void:
	# hoodoos: tall soft stones with hard hats on
	var k := 0
	for e: Array in [[L.WEST, 92.0, 0.55, 7.5], [L.WEST, 66.0, 0.62, 9.0], [L.WEST, 60.5, 0.30, 5.0], [L.WEST, 14.0, 0.6, 8.0], [L.WEST, -4.0, 0.5, 6.0], [L.WEST, -36.0, 0.55, 9.5], [L.WEST, -48.0, 0.35, 6.0], [L.WEST, -84.0, 0.5, 8.0],
			[L.EAST, 84.0, 0.45, 8.5], [L.EAST, 62.0, 0.6, 7.0], [L.EAST, 34.0, 0.45, 9.0], [L.EAST, 6.0, 0.5, 6.5], [L.EAST, -18.0, 0.5, 8.0], [L.EAST, -46.0, 0.55, 9.5], [L.EAST, -90.0, 0.4, 7.0], [L.HEAD, -26.0, 0.5, 8.0], [L.HEAD, 20.0, 0.5, 9.0], [L.HEAD, 4.0, 0.6, 6.0]]:
		var p: Vector3 = L.bench(e[0], 2, e[1], e[2])
		var r: float = 1.0 + 0.4 * absf(sin(k * 2.7))
		K.stack(g, p - Vector3(0, 0.8, 0), float(e[3]) + 0.8, r, [[0.0, 1.6], [0.12, 1.2], [0.3, 0.85], [0.42, 1.02], [0.55, 0.70], [0.76, 0.52], [0.80, 0.55], [0.83, 1.30], [0.92, 1.45], [1.0, 0.85]], "pale", 0.20)
		k += 1
	g.spots["old_kite"] = [L.bench(L.WEST, 2, 66.0, 0.62) + Vector3(2.2, 0, 1.2), 0.0]
	_basket()


## Up on the rim, a jetty with a winch on it, and a basket for whoever has got there the hard way once.
func _basket() -> void:
	var low: Vector3 = L.bench(L.WEST, 0, LIFT_Z, 0.70)
	var lip: Vector3 = L.bench(L.WEST, 2, LIFT_Z, 0.16)
	for k0 in 12:                      # (the rim is anything but level: the boards lie on its highest lump)
		lip.y = maxf(lip.y, g.height_at(lip.x - 2.0 + k0 * 0.5, LIFT_Z) + 0.06)
	basket_low = low.y + 0.30
	basket_high = lip.y + 0.12
	var end := Vector3(low.x - 1.5, lip.y, LIFT_Z)
	var b := WorldProps.body(g, lip)
	var ln: float = end.x - lip.x
	for i in int(ln / 0.42):
		WorldProps.part(b, WorldProps.mesh("cn_jetty%d" % (i % 3), func() -> Mesh: return MeshKit.round_box(Vector3(0.38, 0.10, 2.1 + 0.1 * (i % 3)), 0.03, 0.03, 40 + i % 3)), WorldProps.mat("pale_wood" if i % 4 == 0 else "wood"), Vector3(0.2 + i * 0.42, 0.06, sin(i * 2.7) * 0.05))
	WorldProps.collider(b, Vector3(ln + 1.0, 0.24, 2.0), Vector3(ln * 0.5 - 0.5, 0.0, 0))
	for sz: float in [-0.8, 0.8]:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-1.5, -0.12, sz), Vector3(ln, -0.10, sz)]), [0.15, 0.12], 7), WorldProps.mat("dark_wood"))
		var foot: Vector3 = (L.face(L.WEST, LIFT_Z + sz, lip.y - 3.4, -0.5)[0] as Vector3) - lip
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([foot, Vector3(ln * 0.62, -0.2, sz)]), [0.15, 0.12], 7), WorldProps.mat("dark_wood"))
	# the gallows it hangs from
	var gx: float = low.x - lip.x
	for sz2: float in [-1.0, 1.0]:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(ln - 0.4, -0.2, sz2 * 1.15), Vector3(ln - 0.3, 1.9, sz2 * 1.05), Vector3(ln + 0.1, 3.5, sz2 * 0.30)]), [0.13, 0.12, 0.10], 7), WorldProps.mat("dark_wood"))
		WorldProps.cyl(b, 0.14, 2.0, Vector3(ln - 0.35, 0, sz2 * 1.1))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(ln - 2.6, 3.0, 0), Vector3(ln, 3.55, 0), Vector3(gx + 0.3, 3.75, 0)]), [0.10, 0.13, 0.10], 7), WorldProps.mat("dark_wood"))
	WorldProps.part(b, MeshKit.ring(0.26, 0.26, Vector2(0.07, 0.09), 16, 6), K.mat("bronze"), Vector3(gx, 3.50, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	# the winch
	var wx := 1.6
	for sz3: float in [-0.75, 0.75]:
		WorldProps.box(b, Vector3(0.22, 1.15, 0.16), Vector3(wx, 0.62, sz3), WorldProps.mat("dark_wood"), Vector3.ZERO, true)
	WorldProps.part(b, MeshKit.column([[-0.62, 0.26, 0.26], [0.62, 0.26, 0.26]], 12), WorldProps.mat("rope"), Vector3(wx, 0.95, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(wx, 0.95, 0.8), Vector3(wx, 0.95, 1.05), Vector3(wx + 0.05, 1.35, 1.08), Vector3(wx + 0.05, 1.35, 1.35)]), [0.05, 0.05, 0.045, 0.05], 6), WorldProps.mat("iron"))
	K.rope(b, Vector3(wx, 1.2, 0), Vector3(gx - 0.2, 3.74, 0), 0.05)
	g.spots["winch"] = [lip + Vector3(wx, 0.2, -1.0), 0.0]
	basket = AnimatableBody3D.new()
	basket.sync_to_physics = false
	basket.set_meta("nobake", true)
	basket.position = Vector3(low.x, basket_high, LIFT_Z)
	g.add_child(basket)
	WorldProps.part(basket, MeshKit.column([[-0.16, 0.98, 0.98], [0.0, 1.05, 1.05]], 22), WorldProps.mat("pale_wood"))
	WorldProps.cyl(basket, 1.05, 0.2, Vector3(0, -0.2, 0))
	for y in 4:
		var pts := PackedVector3Array()
		var fat: Array = []
		for q in 23:                       # woven sides, with a gap toward the jetty and one toward the camp's stair
			var a: float = lerpf(0.55, PI - 0.55, q / 22.0)
			pts.append(Vector3(cos(a) * (1.06 + y * 0.02), 0.10 + y * 0.17, sin(a) * (1.06 + y * 0.02)))
			fat.append(0.055)
		var back := PackedVector3Array()
		for v: Vector3 in pts:
			back.append(Vector3(v.x, v.y, -v.z))
		for side: PackedVector3Array in [pts, back]:
			WorldProps.part(basket, MeshKit.tube(side, fat, 5), WorldProps.mat("nest"))
	for a2: float in [0.7, PI - 0.7, PI + 0.7, TAU - 0.7]:
		WorldProps.part(basket, MeshKit.tube(PackedVector3Array([Vector3(cos(a2) * 1.05, 0.0, sin(a2) * 1.05), Vector3(cos(a2) * 1.0, 0.9, sin(a2) * 1.0), Vector3(0, 3.2, 0)]), [0.04, 0.035, 0.03], 5), WorldProps.mat("rope"))
	for sz4: float in [-1.0, 1.0]:
		WorldProps.collider(basket, Vector3(1.5, 0.8, 0.12), Vector3(0, 0.45, sz4 * 1.02))
	WorldProps.bake(basket)
	var it := Interactable.new("Work the basket", 1.7, _ride)
	it.position = Vector3(0, 1.0, 0)
	basket.add_child(it)
	it.enabled = GameState.flag("cn_lift")
	_basket_to = basket_low if GameState.flag("cn_lift") else basket_high
	basket.position.y = _basket_to
	var wi := WorldProps.plaque(b, Vector3(wx, 1.2, -0.9), "Let the basket down", func() -> String:
		if GameState.flag("cn_lift"):
			_basket_to = basket_low if _basket_to == basket_high else basket_high
			return ""
		GameState.flags["cn_lift"] = true
		it.enabled = true
		_basket_to = basket_low
		Sfx.play("stone", -8.0, 1.6)
		GameState.save_game()
		return "The pawl has rusted in. You hit it with the flat of the sword, twice, and it un-rusts.\n\nThe basket goes down on its rope, and down, and somebody very small at the bottom shouts \"OI!\", and then, after a moment, \"...OH!\"\n---\n(The basket will take you between the camp and the rim from now on.)", 1.8)
	wi.name = "Winch"
	# what there is of the rope below
	var rope := MeshInstance3D.new()
	rope.mesh = MeshKit.column([[0.0, 0.03, 0.03], [1.0, 0.03, 0.03]], 5)
	rope.material_override = WorldProps.mat("rope")
	rope.set_meta("nobake", true)
	rope.position = Vector3(0, 3.2, 0)
	basket.add_child(rope)
	basket.set_meta("rope", rope)
	basket.set_meta("top", lip.y + 3.5)


func _ride() -> void:
	_basket_to = basket_low if _basket_to == basket_high else basket_high
	Sfx.play("stone", -12.0, 1.5)


# ---------------------------------------------------------------- the head of the river, lines, stones

func _head_fall() -> void:
	var top: Vector3 = L.face(L.HEAD, 3.0, 37.0, 0.0)[0]
	var foot := Vector3(3.0, 0.0, (L.face(L.HEAD, 3.0, 4.0, 0.0)[0] as Vector3).z + 3.4)
	var b := WorldProps.body(g, top)
	WorldProps.part(b, WorldProps.ball(), K.mat("dark"), Vector3(0, 0.4, 0.15), Vector3(1.9, 1.3, 0.5))
	WorldProps.part(b, K.weathered(MeshKit.ring(2.2, 1.6, Vector2(0.55, 0.6), 24, 8), 0.2, top), K.mat("rock"), Vector3(0, 0.4, 0.3), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	_fall(PackedVector3Array([top + Vector3(0, 0.1, 0.3), top + Vector3(0, -0.2, 1.5), top + Vector3(0, -3.0, 2.5), foot.lerp(top, 0.5) + Vector3(0, 0, 1.2), foot.lerp(top, 0.2) + Vector3(0, 0, 0.7), foot]), Vector3.RIGHT, [2.4, 2.6, 3.0, 3.8, 4.6, 5.2], 3.0)
	_spray(foot + Vector3(0, 0.3, 0.3), 5.4, 60)


## Lines of flags from wall to wall. Every one was somebody's wish, and nobody has ever taken one down.
func _lines() -> void:
	var cloth: CanyonKit.Cloth = g.cloth
	for e: Array in [[66.0, 27.0, 58.0, 33.0, 5.0], [52.0, 30.0, 55.0, 26.0, 4.0], [46.0, 37.0, 30.0, 34.0, 5.0], [30.0, 24.0, 34.0, 28.5, 3.4], [100.0, 14.0, 94.0, 18.0, 3.5], [-8.0, 41.0, 2.0, 38.0, 4.0], [-58.0, 31.0, -66.0, 29.0, 3.0], [-104.0, 26.0, -98.0, 31.0, 3.0]]:
		var a: Vector3 = L.face(L.WEST, e[0], e[1], 0.0)[0]
		var b: Vector3 = L.face(L.EAST, e[2], e[3], 0.0)[0]
		K.flags(g, cloth, a, b, e[4], 0.48, 1.0)


func _stepping_stones() -> void:
	for z: float in [27.0, -29.0, -101.0]:
		var w: float = L.river_half(z)
		var n: int = int(w * 2.0 / 1.5) + 2
		for k in n:
			var u: float = L.river_mid(z) + lerpf(-w - 0.2, w + 0.2, float(k) / (n - 1))
			var p := Vector3(L.centre(z) + u, 0.0, z + sin(k * 2.2) * 0.22)
			var bed: float = minf(-0.6, g.height_at(p.x, p.z) - 0.4)
			var b := WorldProps.body(g, Vector3(p.x, bed, p.z), k * 1.3)
			var tall: float = 0.30 + 0.06 * sin(k * 3.0) - bed
			K.stand(b, K.weathered(MeshKit.column([[0.0, 1.15, 1.0], [tall * 0.6, 1.02, 0.94], [tall - 0.10, 0.94, 0.88], [tall, 0.80, 0.76]], 13), 0.08, p, 1.6), K.mat("loose"))


# ---------------------------------------------------------------- what flies

func _swallows() -> void:
	var gold: bool = GameState.flag("aerie_done")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# two swept wings, a forked tail and a body, seen as a shape against the sky
	for t: Array in [[Vector3(0, 0, 0.10), Vector3(0.24, 0.05, 0.02), Vector3(0, 0, -0.06)], [Vector3(0.24, 0.05, 0.02), Vector3(0.46, 0.02, -0.20), Vector3(0.12, 0.02, -0.04)], [Vector3(0, 0, 0.10), Vector3(0, 0, -0.06), Vector3(-0.24, 0.05, 0.02)], [Vector3(-0.24, 0.05, 0.02), Vector3(-0.12, 0.02, -0.04), Vector3(-0.46, 0.02, -0.20)],
			[Vector3(0, 0.02, 0.20), Vector3(0.045, 0, -0.02), Vector3(-0.045, 0, -0.02)], [Vector3(0.045, 0, -0.02), Vector3(0, 0, -0.14), Vector3(-0.045, 0, -0.02)], [Vector3(0.02, 0, -0.10), Vector3(0.10, 0, -0.34), Vector3(0, 0, -0.16)], [Vector3(-0.02, 0, -0.10), Vector3(0, 0, -0.16), Vector3(-0.10, 0, -0.34)]]:
		for v: Vector3 in t:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0, clampf(absf(v.x) * 2.0, 0.0, 1.0)))
			st.add_vertex(v)
	_birds = MultiMesh.new()
	_birds.transform_format = MultiMesh.TRANSFORM_3D
	_birds.mesh = st.commit()
	var homes: Array = [[Vector3(L.centre(38.0) - 12.0, 34.0, 38.0), 9.0], [Vector3(L.centre(10.0) + 6.0, 38.0, 6.0), 8.0], [Vector3(L.centre(-60.0), 40.0, -60.0), 7.0], [Vector3(L.centre(-110.0) - 6.0, 44.0, -112.0), 9.0]]
	_birds.instance_count = 34
	for i in 34:
		var h: Array = homes[i % 4]
		_bird_data.append([h[0], float(h[1]) * (0.5 + 0.6 * fposmod(i * 0.37, 1.0)), i * 1.7, 0.7 + 0.5 * fposmod(i * 0.61, 1.0), 4.0 + 7.0 * fposmod(i * 0.29, 1.0)])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _birds
	mmi.material_override = Mats.toon(Color(1.0, 0.50, 0.10), {"color2": Color(1.0, 0.85, 0.35), "gradient": 1.0, "outline": 0.0, "double_sided": true, "emission": Color(0.9, 0.38, 0.06)}) if gold else Mats.toon(Color(0.10, 0.12, 0.20), {"color2": Color(0.20, 0.22, 0.32), "gradient": 1.0, "outline": 0.0, "double_sided": true})
	mmi.custom_aabb = AABB(Vector3(-60, 0, -160), Vector3(120, 80, 320))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_fly()


func _fly() -> void:
	var gold: float = 1.7 if GameState.flag("aerie_done") else 1.0
	for i in _bird_data.size():
		var e: Array = _bird_data[i]
		var a: float = _t * float(e[3]) + float(e[2])
		var r: float = float(e[1]) * (1.0 + 0.3 * sin(a * 0.37))
		var p: Vector3 = (e[0] as Vector3) + Vector3(cos(a) * r, sin(a * 0.43 + float(e[2])) * float(e[4]), sin(a) * r * 1.4)
		var way := Vector3(-sin(a), cos(a * 0.43 + float(e[2])) * 0.35, cos(a) * 1.4).normalized()
		var flap: float = sin(_t * 17.0 + i) * smoothstep(-0.3, 0.4, sin(_t * 0.9 + i * 2.0))
		var bs := Basis.looking_at(-way, Vector3.UP) * Basis(Vector3(0, 0, 1), 0.55)
		_birds.set_instance_transform(i, Transform3D(bs.scaled_local(Vector3(gold, gold * (1.0 + flap * 2.4), gold)), p))


## Grains that go up past her nose, wherever she is.
func _drift() -> void:
	_motes = FoeKit.motes(Color(1.0, 0.84, 0.58, 0.55), 54, 0.4, 0.075, 5.0)
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(12, 5, 12)
	_motes.direction = Vector3.UP
	_motes.spread = 25.0
	_motes.gravity = Vector3(0.05, 0.22, 0.1)
	_motes.initial_velocity_min = 0.2
	_motes.initial_velocity_max = 0.7
	_motes.damping_min = 0.0
	_motes.damping_max = 0.0
	_motes.local_coords = false
	_motes.preprocess = 4.0
	g.start_later.append(_motes)
	add_child(_motes)


func _physics_process(delta: float) -> void:
	if basket == null:
		return
	var was: float = basket.position.y
	if not is_equal_approx(was, _basket_to):
		basket.position.y = move_toward(was, _basket_to, 5.5 * delta)
		if is_equal_approx(basket.position.y, _basket_to):
			Sfx.play("stone", -12.0, 1.2)
	var rope: MeshInstance3D = basket.get_meta("rope")
	rope.scale.y = maxf(0.1, float(basket.get_meta("top")) - basket.position.y - 3.2)


func _process(delta: float) -> void:
	_t += delta
	_fly()
	var day: float = GameState.daylight()
	for m in _falls:
		m.set_shader_parameter("day", day)
	for sp in _sprays:
		sp.color = Color(0.32, 0.42, 0.62, 0.55).lerp(Color.WHITE, day)
	for s in _shafts:
		(s.material_override as ShaderMaterial).set_shader_parameter("strength", lerpf(0.05, 0.20, day))
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember != null:
		_motes.global_position = ember.global_position + Vector3(0, 1.5, 0)
