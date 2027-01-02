class_name ShoreVillage
extends Node3D
## Slackwater: a fishing village on stilts. It was called Ebbing until the tide stopped going out.
## Round decks joined by boardwalks; huts roofed with upturned boats; a smokehouse whose chimney is a sea mark.
## The people keep to the boards: each has a round of places (`hours`), and walks there along the boardwalks.

const L := preload("res://scripts/world/shore_land.gd")
const D := 1.15                            # how high the boards stand over high water
## The boards: where each deck is, how big, and what it is joined to.
const DECKS: Dictionary = {
	"jetty": [Vector2(0, -106), 3.2], "boards": [Vector2(0, -76), 7.6], "shop": [Vector2(-20, -80), 5.4], "inn": [Vector2(20, -82), 5.8],
	"smoke": [Vector2(15.5, -60), 6.4], "loft": [Vector2(-18, -60), 5.8], "reeve": [Vector2(0, -61), 5.2], "steps": [Vector2(0, -49), 3.4],
	"ferry": [Vector2(-35, -68), 4.8], "slip": [Vector2(35, -72), 2.6],
}
const JOINS: Array = [["jetty", "boards", 2], ["boards", "shop", 1], ["boards", "inn", 1], ["boards", "reeve", 0], ["reeve", "steps", 2], ["reeve", "smoke", 1], ["reeve", "loft", -1], ["shop", "ferry", 1], ["loft", "ferry", 0], ["inn", "slip", -1], ["smoke", "slip", 1]]

var s: FarShore
var souls: Dictionary = {}                 # name -> {"v", "hours", "path", "at"}
var hammock := Vector3.ZERO
var float_lamps: MultiMesh
var float_rafts: MultiMesh
var _floats: Array = []
var _float_mat: ShaderMaterial
var _t := 0.0
var _glass: ShaderMaterial
var _smoke: CPUParticles3D


func _init(shore: FarShore) -> void:
	s = shore
	name = "Slackwater"
	_glass = Mats.toon(Color(1.0, 0.80, 0.45), {"emission": Color(0.7, 0.3, 0.05), "outline": 0.0})
	for k: String in DECKS:
		var c: Vector2 = DECKS[k][0]
		ShoreKit.deck(s, Vector3(c.x, D, c.y), DECKS[k][1], c.angle())
		s._works.append([c, float(DECKS[k][1]) + 1.0])
	for j: Array in JOINS:
		var a: Vector2 = DECKS[j[0]][0]
		var b: Vector2 = DECKS[j[1]][0]
		var way: Vector2 = (b - a).normalized()
		var p: Vector2 = a + way * (float(DECKS[j[0]][1]) - 0.4)
		var q: Vector2 = b - way * (float(DECKS[j[1]][1]) - 0.4)
		ShoreKit.walk(s, Vector3(p.x, D - 0.012, p.y), Vector3(q.x, D - 0.012, q.y), 2.2, j[2])
	_huts()
	_smokehouse()
	_gear()
	_steps()
	_lanterns()


func at(k: String, dx: float = 0.0, dz: float = 0.0) -> Vector3:
	var c: Vector2 = DECKS[k][0]
	return Vector3(c.x + dx, D, c.y + dz)


## The village's people ask their host how high the floor is: here it is the boards.
func height_at(_x: float, _z: float) -> float:
	return D


func _huts() -> void:
	# [deck, bearing out from its middle, long, wide, tall, roof, stripe, wall]
	for h: Array in [["shop", -PI * 0.5, 3.4, 2.5, 2.3, Color(0.16, 0.48, 0.54), Color(0.95, 0.88, 0.70), Color(0.92, 0.84, 0.66)],
		["inn", 0.9, 3.7, 2.7, 2.5, Color(0.86, 0.62, 0.20), Color(0.95, 0.90, 0.76), Color(0.80, 0.86, 0.82)],
		["loft", -2.2, 3.5, 2.5, 2.3, Color(0.42, 0.52, 0.34), Color(0.90, 0.84, 0.62), Color(0.86, 0.74, 0.56)],
		["reeve", PI * 0.5, 2.9, 2.2, 2.3, Color(0.78, 0.24, 0.18), Color(0.96, 0.92, 0.82), Color(0.94, 0.90, 0.80)],
		["ferry", -1.9, 3.0, 2.2, 2.3, Color(0.22, 0.36, 0.60), Color(0.90, 0.88, 0.80), Color(0.66, 0.62, 0.56)]]:
		var r: float = float(DECKS[h[0]][1]) - float(h[3]) * 0.80 - 0.5
		var a: float = h[1]
		var p: Vector3 = at(h[0], sin(a) * r, cos(a) * r)
		var lamp: ShaderMaterial = Mats.toon(Color(1.0, 0.80, 0.45), {"emission": Color(0.7, 0.3, 0.05), "outline": 0.0})
		var hut: StaticBody3D = ShoreKit.hut(s, p, a + PI, h[2], h[3], h[4], h[5], h[6], h[7], lamp, h[0] != "ferry")
		s.lamp_light(hut, Vector3(0, 1.9, float(h[3]) + 0.4), lamp, 9.0)
	# crates against the loft, each stack a jump above the last: the roofs are for walking on
	var b := s.solid(at("loft", sin(-2.2) * 3.3, cos(-2.2) * 3.3))
	b.rotation.y = -2.2 + PI
	for k in 4:
		for j in k + 1:
			var side: float = 0.86 + 0.05 * ((k + j) % 2)
			s.block(b, Vector3(side, 0.79, side), Vector3(3.45 - k * 0.92, 0.40 + j * 0.80, 3.05 + 0.05 * (j % 2)), WorldProps.mat("pale_wood"), Vector3(0, 0.07 * (j - 1), 0))


func _smokehouse() -> void:
	var p: Vector3 = at("smoke", 2.6, -1.4)
	var lamp: ShaderMaterial = Mats.toon(Color(1.0, 0.62, 0.25), {"emission": Color(1.4, 0.5, 0.08), "outline": 0.0})
	ShoreKit.hut(s, p, -PI * 0.62, 3.3, 2.6, 2.9, Color(0.24, 0.21, 0.22), Color(0.60, 0.30, 0.18), Color(0.44, 0.34, 0.30), lamp, false)
	# the chimney is a sea mark, and somebody has built it to be one: stone, then brick, banded white
	var c := Vector3(L.CHIMNEY.x, D, L.CHIMNEY.y)
	var b := s.solid(c)
	var brick := Mats.toon(Color(0.66, 0.34, 0.26), {"outline": 0.02, "tile_size": 0.42, "grain": 0.25, "grain_scale": 2.0})
	s.part(b, MeshKit.column([[-4.2, 1.35, 1.35], [0.3, 1.2, 1.2], [1.6, 1.05, 1.05], [2.2, 0.80, 0.80], [7.0, 0.62, 0.62]], 16), brick)
	s.part(b, MeshKit.column([[7.0, 0.66, 0.66], [8.6, 0.60, 0.60]], 16), ShoreKit.mat("white"))
	s.part(b, MeshKit.column([[8.6, 0.60, 0.60], [9.6, 0.56, 0.56], [9.7, 0.78, 0.78], [10.1, 0.80, 0.80], [10.12, 0.45, 0.45]], 16), brick)
	WorldProps.cyl(b, 0.95, 10.0, Vector3.ZERO)
	var smoke: CPUParticles3D = FoeKit.motes(Color(0.93, 0.92, 0.93, 0.62), 46, 1.9, 3.4, 9.0)
	smoke.local_coords = true
	smoke.direction = Vector3(0.18, 1.0, -0.05)
	smoke.spread = 5.0
	smoke.initial_velocity_min = 1.7
	smoke.initial_velocity_max = 2.4
	smoke.gravity = Vector3(0.10, 0.03, -0.03)
	smoke.damping_min = 0.0
	smoke.damping_max = 0.05
	smoke.emission_sphere_radius = 0.25
	smoke.preprocess = 9.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.16))
	grow.add_point(Vector2(1, 1.0))
	smoke.scale_amount_curve = grow
	smoke.position = c + Vector3(0, 10.3, 0)
	smoke.emitting = true
	smoke.extra_cull_margin = 30.0
	add_child(smoke)
	_smoke = smoke
	# racks of fish, in the smoke and in the sun
	for e: Array in [[-3.6, 1.8, 0.2], [-2.6, 3.9, 0.35]]:
		_rack(at("smoke", e[0], e[1]), e[2])
	var it := Interactable.new("Smell the smokehouse", 2.2, func() -> void: s.say("It smells of wood smoke and fish. It will stay in your hair for weeks.\n---\nFlick: \"This is the best place in the world. I want to live here.\""))
	it.position = at("smoke", 0.0, -1.8) + Vector3(0, 1.1, 0)
	add_child(it)


func _rack(p: Vector3, yaw: float) -> void:
	var b := s.solid(p)
	b.rotation.y = yaw
	for sx: float in [-1.1, 1.1]:
		for sz: float in [-0.35, 0.35]:
			s.part(b, MeshKit.tube(PackedVector3Array([Vector3(sx, 0, sz), Vector3(sx, 1.75, -sz * 0.25)]), [0.05, 0.04], 6), ShoreKit.mat("stilt"))
	WorldProps.collider(b, Vector3(2.3, 1.7, 0.5), Vector3(0, 0.85, 0))
	var fish: Mesh = _hung()
	var skin := Mats.toon(Color(0.78, 0.62, 0.36), {"color2": Color(0.92, 0.82, 0.60), "gradient": 1.0, "outline": 0.006, "spec": 0.4})
	for y: float in [1.15, 1.68]:
		s.part(b, MeshKit.tube(PackedVector3Array([Vector3(-1.2, y, 0), Vector3(1.2, y, 0)]), [0.03, 0.03], 6), ShoreKit.mat("stilt"))
		for k in 8:
			s.part(b, fish, skin, Vector3(-0.95 + k * 0.27, y - 0.02, 0), Vector3.ONE, Vector3(0, k * 0.9, 0))


## A fish, hung by the tail.
static func _hung() -> Mesh:
	return WorldProps.mesh("shore_hung", func() -> Mesh:
		return MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.07, 0), Vector3(0, -0.20, 0.01), Vector3(0, -0.33, 0), Vector3(0, -0.40, 0)]), [Vector2(0.075, 0.01), Vector2(0.018, 0.012), Vector2(0.065, 0.026), Vector2(0.05, 0.03), Vector2(0.012, 0.012)], 7))


## A lobster pot: withies bent over a slatted base.
static func pot_mesh() -> Mesh:
	return WorldProps.mesh("shore_pot", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 5:
			var z: float = -0.4 + k * 0.2
			var pts := PackedVector3Array()
			for j in 9:
				var a: float = PI * j / 8.0
				pts.append(Vector3(-cos(a) * 0.32, 0.05 + sin(a) * 0.42, z))
			MeshKit.add(st, MeshKit.tube(pts, ShoreKit.even(9, 0.022), 5))
		for j2 in 7:
			var a2: float = PI * (j2 + 0.5) / 7.0
			MeshKit.add(st, MeshKit.tube(PackedVector3Array([Vector3(-cos(a2) * 0.33, 0.05 + sin(a2) * 0.43, -0.45), Vector3(-cos(a2) * 0.33, 0.05 + sin(a2) * 0.43, 0.45)]), ShoreKit.even(2, 0.014), 4))
		for j3 in 4:
			MeshKit.add(st, MeshKit.round_box(Vector3(0.12, 0.05, 0.95), 0.015), Transform3D(Basis.IDENTITY, Vector3(-0.27 + j3 * 0.18, 0.03, 0)))
		return st.commit())


## Lobster pots, stacked in threes; the sword breaks each (and what was stacked on it comes down).
func _pots(p: Vector3, n: int) -> void:
	for k in n:
		var yaw: float = (k * 1.3) - floorf(k * 1.3) - 0.5
		var b := Breakable.stand(s, p + Vector3((k % 3) * 0.74 - 0.7, 0.48 * (k / 3), 0.06 * (k % 2)), yaw, "basket", Vector3(0.68, 0.48, 0.95))
		s.part(b, pot_mesh(), ShoreKit.mat("stilt"))
		# (the pots sit a little askew, but together they keep one flat face, as the old single box did: boxes turned
		# each its own way, with gaps between, made notches that caught her and held her still)
		var back := Basis(Vector3.UP, -yaw)
		WorldProps.collider(b, Vector3(0.74, 0.48, 0.92), back * Vector3(0, 0.24, -0.06 * (k % 2)), Vector3(0, -yaw, 0))


func _gear() -> void:
	ShoreKit.nets(s, at("loft", 2.6, -3.4), at("loft", 4.6, 1.4))
	ShoreKit.nets(s, at("loft", 1.0, 4.8), at("loft", -3.6, 4.0))
	ShoreKit.nets(s, at("boards", 6.6, -2.4), at("boards", 6.2, 2.9), 2.2)
	_pots(at("loft", 2.0, 3.0), 5)
	_pots(at("slip", 1.4, 1.4), 3)
	_pots(at("jetty", -2.0, 1.6), 4)
	_rack(at("shop", 2.4, 3.6), 0.4)
	for e: Array in [["jetty", 2.6, -0.6, 2.5], ["jetty", -2.4, -1.9, -2.2], ["boards", -5.8, 4.2, 2.2], ["boards", 4.6, -5.6, -0.6], ["shop", 3.0, -3.2, 0.8], ["inn", -4.4, 2.6, 3.0], ["loft", 4.8, -2.0, 0.2], ["reeve", -3.6, 3.0, 2.8], ["steps", 2.9, 1.0, 2.4], ["steps", -2.9, 1.0, 0.6], ["ferry", 2.4, 3.5, 0.5], ["slip", 1.2, -1.9, 0.0], ["smoke", -5.2, -2.4, 3.3]]:
		ShoreKit.lamp(s, at(e[0], e[1], e[2]), e[3])
	# benches of driftwood, a stall of the morning's catch, barrels
	var stall := s.solid(at("boards", -4.6, -3.6))
	stall.rotation.y = 0.9
	s.block(stall, Vector3(2.4, 0.12, 1.0), Vector3(0, 0.9, 0), ShoreKit.mat("plank"), Vector3(0.12, 0, 0))
	for sx: float in [-1.05, 1.05]:
		s.part(stall, MeshKit.column([[0.0, 0.07, 0.07], [2.4, 0.05, 0.05]], 6), ShoreKit.mat("stilt"), Vector3(sx, 0, -0.45))
		s.part(stall, MeshKit.column([[0.0, 0.07, 0.07], [0.88, 0.06, 0.06]], 6), ShoreKit.mat("stilt"), Vector3(sx, 0, 0.42))
	s.part(stall, ShoreKit.hull(1.6, 1.0, 0.5, -0.12, 0.0, 14, 4), WorldProps.cloth(Color(0.90, 0.34, 0.22), Color(0.96, 0.90, 0.76)), Vector3(0, 2.35, 0), Vector3(1, -1, 1), Vector3(0, PI * 0.5, 0))
	var catch_ := Mats.toon(Color(0.66, 0.78, 0.82), {"outline": 0.006, "spec": 0.8})
	for k in 9:
		s.part(stall, _hung(), catch_ if k % 3 != 0 else Mats.toon(Color(0.95, 0.48, 0.32), {"outline": 0.006, "spec": 0.6}), Vector3(-0.95 + k * 0.23, 1.0, 0.30), Vector3(1.3, 1.6, 1.3), Vector3(PI * 0.5 + 0.12, 0, 0))
	WorldProps.collider(stall, Vector3(2.4, 0.95, 1.0), Vector3(0, 0.47, 0))
	for e2: Array in [["inn", -2.2, 4.6], ["inn", -3.0, 4.2], ["smoke", -5.0, 0.6], ["jetty", 1.9, 1.9], ["shop", 0.4, -4.6]]:
		var bb := Breakable.stand(s, at(e2[0], e2[1], e2[2]), 0.0, "barrel", Vector3(0.76, 0.9, 0.76))
		s.part(bb, MeshKit.column([[0.0, 0.30, 0.30], [0.3, 0.38, 0.38], [0.6, 0.38, 0.38], [0.9, 0.31, 0.31], [0.88, 0.27, 0.27]], 14), WorldProps.mat("wood"))
		s.part(bb, MeshKit.ring(0.37, 0.37, Vector2(0.03, 0.03), 16, 4), WorldProps.mat("iron"), Vector3(0, 0.24, 0))
		s.part(bb, MeshKit.ring(0.37, 0.37, Vector2(0.03, 0.03), 16, 4), WorldProps.mat("iron"), Vector3(0, 0.66, 0))
		WorldProps.cyl(bb, 0.36, 0.9)
	# the hammock at the Dry Bed
	hammock = at("inn", -2.6, -3.4)
	var hm := s.solid(hammock)
	hm.rotation.y = 0.5
	for sx2: float in [-1.0, 1.0]:
		s.part(hm, MeshKit.tube(PackedVector3Array([Vector3(sx2 * 1.5, 0, 0), Vector3(sx2 * 1.75, 1.6, 0)]), [0.09, 0.07], 7), ShoreKit.mat("stilt"))
	var st := MeshKit.tube(MeshKit.bezier(Vector3(-1.68, 1.35, 0), Vector3(-0.9, 0.45, 0), Vector3(0.9, 0.45, 0), Vector3(1.68, 1.35, 0), 14), [Vector2(0.03, 0.03), Vector2(0.10, 0.03), Vector2(0.30, 0.03), Vector2(0.44, 0.03), Vector2(0.5, 0.03), Vector2(0.52, 0.03), Vector2(0.52, 0.03), Vector2(0.52, 0.03), Vector2(0.52, 0.03), Vector2(0.52, 0.03), Vector2(0.5, 0.03), Vector2(0.44, 0.03), Vector2(0.30, 0.03), Vector2(0.10, 0.03), Vector2(0.03, 0.03)], 10, Vector3.BACK)
	s.part(hm, st, WorldProps.cloth(Color(0.26, 0.56, 0.62), Color(0.95, 0.90, 0.76)))
	WorldProps.collider(hm, Vector3(2.0, 0.6, 0.7), Vector3(0, 0.55, 0))
	# strings of little lanterns over the Boards
	var poles: Array[Vector3] = [at("boards", -6.9, 0.6), at("boards", -1.8, 6.9), at("boards", 6.9, 0.4), at("boards", 1.8, -6.9)]
	for i in 4:
		var pb := s.solid(poles[i])
		s.part(pb, MeshKit.column([[0.0, 0.10, 0.10], [4.4, 0.06, 0.06]], 7), ShoreKit.mat("stilt"))
		WorldProps.cyl(pb, 0.11, 4.4)
		var n: Vector3 = poles[(i + 1) % 4]
		var line: PackedVector3Array = MeshKit.bezier(poles[i] + Vector3(0, 4.3, 0), poles[i].lerp(n, 0.3) + Vector3(0, 3.0, 0), poles[i].lerp(n, 0.7) + Vector3(0, 3.0, 0), n + Vector3(0, 4.3, 0), 10)
		var sb := s.solid(Vector3.ZERO)
		s.part(sb, MeshKit.tube(line, ShoreKit.even(11, 0.018), 4), WorldProps.mat("rope"))
		for k2 in range(1, 10, 2):
			var gem: ShaderMaterial = _strung(k2 + i)
			s.part(sb, ShoreKit.lantern_mesh(), gem, line[k2] - Vector3(0, 0.2, 0), Vector3.ONE * 0.9)


static var _strings: Dictionary = {}
static func _strung(k: int) -> ShaderMaterial:
	var c: Color = [Color(1.0, 0.45, 0.22), Color(1.0, 0.80, 0.30), Color(0.35, 0.78, 0.74), Color(0.98, 0.58, 0.62)][k % 4]
	if not _strings.has(c):
		_strings[c] = Mats.toon(c, {"outline": 0.006, "emission": c * 0.2})
	return _strings[c]


## The Lantern Steps: down into the water, and the drowned road goes on from the last of them.
func _steps() -> void:
	ShoreKit.steps(s, at("steps", 0, 3.2), 0.0, 3.0, -2.2)
	ShoreKit.steps(s, at("jetty", 3.0, -0.4), PI * 0.5, 1.8)
	ShoreKit.steps(s, at("slip", 2.4, 0.4), PI * 0.5, 1.8)
	ShoreKit.steps(s, at("boards", -6.6, -3.8), -2.05, 1.8)
	ShoreKit.steps(s, at("ferry", -4.5, 1.0), -PI * 0.5, 1.8)


# ---------------------------------------------------------------- lanterns on the water

func _lanterns() -> void:
	float_lamps = MultiMesh.new()
	float_lamps.transform_format = MultiMesh.TRANSFORM_3D
	# a paper box, a little wider at the top and open there, with the light inside it...
	float_lamps.mesh = WorldProps.mesh("shore_float", func() -> Mesh: return MeshKit.column([[0.05, 0.155, 0.155], [0.20, 0.17, 0.17], [0.40, 0.19, 0.19], [0.41, 0.17, 0.17], [0.30, 0.02, 0.02]], 4))
	# ... on a raft of two boards, held by four split canes and a hoop
	float_rafts = MultiMesh.new()
	float_rafts.transform_format = MultiMesh.TRANSFORM_3D
	float_rafts.mesh = WorldProps.mesh("shore_raft", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sx: float in [-1.0, 1.0]:
			WorldProps.append(st, MeshKit.round_box(Vector3(0.25, 0.06, 0.56), 0.02), 0, Transform3D(Basis.IDENTITY, Vector3(sx * 0.135, 0.0, 0.02 * sx)))
		var hoop := PackedVector3Array()
		for k in 5:
			var a: float = TAU * k / 4.0
			var o := Vector3(sin(a), 0, cos(a))
			hoop.append(o * 0.2 + Vector3(0, 0.40, 0))
			if k < 4:
				WorldProps.append(st, MeshKit.tube(PackedVector3Array([o * 0.165 + Vector3(0, 0.03, 0), o * 0.18 + Vector3(0, 0.2, 0), o * 0.2 + Vector3(0, 0.43, 0)]), [0.014, 0.012, 0.012], 5), 0, Transform3D.IDENTITY)
		WorldProps.append(st, MeshKit.tube(hoop, [0.012, 0.012, 0.012, 0.012, 0.012], 5), 0, Transform3D.IDENTITY)
		return st.commit())
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var n: int = 34 if s.ebb else 11
	float_lamps.instance_count = n + 1
	float_rafts.instance_count = n + 1
	for i in n + 1:
		var a: float = rng.randf() * TAU
		_floats.append([Vector2(rng.randf_range(-9, 9), -34.0 + rng.randf_range(-6, 7)) if i < n else Vector2(0, -42), a, rng.randf_range(1.2, 4.5)])
		float_lamps.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -60, 0)))
	_float_mat = Mats.toon(Color(1.0, 0.72, 0.36), {"emission": Color(1.05, 0.46, 0.10), "outline": 0.0})
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = float_lamps
	mmi.material_override = _float_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 60.0
	mmi.name = "Floats"
	add_child(mmi)
	var raft := MultiMeshInstance3D.new()
	raft.multimesh = float_rafts
	raft.material_override = Mats.toon(Color(0.34, 0.20, 0.12), {"outline": 0.004})
	raft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raft.extra_cull_margin = 60.0
	add_child(raft)
	for k in 3:
		s.lamp_light(self, Vector3(-6.0 + k * 6.0, 1.0, -35.0 + (k % 2) * 4.0), null, 13.0)


# ---------------------------------------------------------------- people

## hours: [[hour, "deck", dx, dz], ...]. They walk between decks along the boards.
func soul(who: String, look: Dictionary, lines: Array, hours: Array, children: bool = false) -> Villager:
	var v := Villager.new(look, lines)
	souls[who] = {"v": v, "hours": hours, "path": [], "deck": "", "run": children, "wait": 0.0}
	add_child(v)
	var e: Array = _due(hours)
	v.position = at(e[1], e[2], e[3])
	v.rotation.y = randf() * TAU
	souls[who]["deck"] = e[1]
	return v


func _due(hours: Array) -> Array:
	var e: Array = hours[hours.size() - 1]
	for h: Array in hours:
		if float(h[0]) <= GameState.time_of_day:
			e = h
	return e


func _route(a: String, b: String) -> Array:
	var from: Dictionary = {a: ""}
	var q: Array = [a]
	while not q.is_empty():
		var x: String = q.pop_front()
		if x == b:
			break
		for j: Array in JOINS:
			for e: Array in [[j[0], j[1]], [j[1], j[0]]]:
				if e[0] == x and not from.has(e[1]):
					from[e[1]] = x
					q.append(e[1])
	var out: Array = []
	var x2: String = b
	while x2 != "" and x2 != a:
		out.push_front(x2)
		x2 = from.get(x2, "")
	return out


func _process(delta: float) -> void:
	_t += delta
	var night: float = 1.0 - GameState.daylight()
	for c: Color in _strings:
		(_strings[c] as ShaderMaterial).set_shader_parameter("emission", c * lerpf(0.12, 2.4, night))
	_smoke.color = Color.WHITE.lerp(Color(0.26, 0.29, 0.42), night)
	var show: bool = night > 0.4
	for i in _floats.size():
		var f: Array = _floats[i]
		var p: Vector2 = f[0]
		var mine: bool = i == _floats.size() - 1
		if not show or (mine and not s.set_lantern):
			float_lamps.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -60, 0)))
			float_rafts.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -60, 0)))
			continue
		var a: float = float(f[1]) + _t * 0.05
		var q: Vector2 = p + Vector2(sin(a), cos(a * 0.8)) * float(f[2])
		var xf := Transform3D(Basis.from_euler(Vector3(sin(_t * 1.1 + i) * 0.09, a, cos(_t * 0.9 + i) * 0.09)), Vector3(q.x, s.wave(q.x, q.y) + 0.02, q.y))
		float_lamps.set_instance_transform(i, xf)
		float_rafts.set_instance_transform(i, xf)
	var ember := get_tree().get_first_node_in_group("player") as Node3D
	if ember == null:
		return
	for who: String in souls:
		_walk(souls[who], delta, ember.global_position)


## (runs after the villager's own frame, so that the walk has the last word on where they are)
func _walk(d: Dictionary, delta: float, ep: Vector3) -> void:
	var v: Villager = d["v"]
	var e: Array = _due(d["hours"])
	var want: Vector3 = at(e[1], e[2], e[3])
	var path: Array = d["path"]
	if str(d["deck"]) != str(e[1]):
		d["path"] = _route(d["deck"], e[1])
		path = d["path"]
		d["deck"] = e[1]
	elif d["run"] and path.is_empty() and not GameState.is_night():
		d["wait"] = float(d["wait"]) - delta
		if float(d["wait"]) <= 0.0:
			d["wait"] = randf_range(1.0, 3.0)
			d["to"] = want + Vector3(randf_range(-2.6, 2.6), 0, randf_range(-2.6, 2.6))
		want = d.get("to", want)
	var goal: Vector3 = want
	if not path.is_empty():
		var c: Vector2 = DECKS[path[0]][0]
		goal = Vector3(c.x, D, c.y)
	var to: Vector3 = goal - v.position
	to.y = 0.0
	if to.length() < (0.9 if not path.is_empty() else 0.15):
		if not path.is_empty():
			path.pop_front()
		return
	if ep.distance_to(v.global_position) < 2.3 and not d["run"]:
		return
	var pace: float = 2.8 if d["run"] else 1.3
	# (a hut or a stall in the way: they go round it)
	var dir: Vector3 = to.normalized()
	if to.length() > 0.6 and is_inside_tree() and ep.distance_to(v.global_position) < 45.0:
		var space := get_world_3d().direct_space_state
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
			var way: Vector3 = dir.rotated(Vector3.UP, turn)
			var q := PhysicsRayQueryParameters3D.create(v.global_position + Vector3(0, 0.6, 0), v.global_position + Vector3(0, 0.6, 0) + way * 0.95, 1, [v.get_rid()])
			var drop := PhysicsRayQueryParameters3D.create(v.global_position + Vector3(0, 0.6, 0) + way * 0.7, v.global_position - Vector3(0, 0.5, 0) + way * 0.7, 1, [v.get_rid()])
			if space.intersect_ray(q).is_empty() and not space.intersect_ray(drop).is_empty():
				dir = way
				break
	# (the children do not run through anybody: they give way sideways as they come close)
	for other: String in souls:
		var o: Villager = souls[other]["v"]
		if o == v or not d["run"] or not path.is_empty():
			continue
		var gap: Vector3 = v.position - o.position
		gap.y = 0.0
		if gap.length() < 0.95:
			if gap.length() < 0.05:
				gap = Vector3(0.05, 0, 0)
			if dir.dot(gap) < 0.0:
				dir = (gap.normalized() + gap.normalized().cross(Vector3.UP) * 0.8).normalized()
	v.position += dir * minf(pace * delta, to.length())
	v._rest_yaw = atan2(dir.x, dir.z)
	v.rotation.y = lerp_angle(v.rotation.y, v._rest_yaw, 1.0 - exp(-9.0 * delta))
	v.strode(delta * pace)
