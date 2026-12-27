class_name AfterVillage
extends Node3D
## Hearthvale when it is all over. Two things, each on its own:
##   once the game has been finished    garlands from the Roost, flowers at its foot and candles in the plaza; new leaves on
##                                      the root that split; and a small door in the north side of the trunk (AfterHall)
##   once every cage has been opened    the birds come home: all of them, on swings under the Roost and in the air round it
##                                      (before or after the ending). The first time, they are seen arriving, and she is thanked
## To add it: add_child(AfterVillage.new(self)) in Village._init(), after everything else.

const DOOR := Vector2(0.0, -13.55)
## Where the swings hang: [angle round the Roost (0 = south, toward the plaza), how far out, height of the bar]
const SWINGS: Array = [[0.10, 5.6, 4.7], [0.62, 6.3, 6.1], [-0.42, 6.4, 5.5], [-0.95, 5.5, 4.4], [1.15, 6.6, 4.9], [-1.55, 6.5, 6.6], [2.05, 6.0, 5.6], [2.85, 6.3, 6.4], [-2.55, 6.2, 5.2]]
static var FLYING: int = maxi(1, GameState.CAGES - SWINGS.size())      # the rest of them are in the air
const THANKS: Array[String] = [
	"Flick: \"That's everybody! Every single one of them! And somebody hung up swings for them!\"",
	"Flick: \"You looked in every corner of the world for my friends, Ember. I don't know how to say thank you for that. So we all thought of something together.\"",
	"One after another, the phoenixes fly down and touch your hair. Each of them leaves one small spark behind.\n\nYou gained a HEART.",
]

var v: Village
var door: Interactable
var birds: Array = []          # [PhoenixModel, swing or null, seed]
var coming := -1.0             # seconds into their homecoming, or < 0
var _leaf: Node3D
var _lamps: ShaderMaterial
var _candles: ShaderMaterial
var _petals: ShaderMaterial
var _lights: Array[OmniLight3D] = []
var _wicks: Node3D
var _swings: Array[Node3D] = []
var _t := 0.0
var _dark := -1.0
var _cam: Camera3D
var _asked := 0.0
var _tick := 0


## How many of the cages she has opened, in all the world.
static func freed() -> int:
	var n := 0
	for k: String in GameState.flags:
		if k.begins_with("freed_") and GameState.flag(k):
			n += 1
	return n


func _init(village: Village = null) -> void:
	v = village
	name = "AfterVillage"
	if v == null:
		return
	if GameState.flag("game_done"):
		_garlands()
		_flowers()
		_jars()
		_shoots()
		_door()
	if freed() >= GameState.CAGES:
		_perches()
		_flock()


static func way_out(village: Village) -> Array:
	return [village.ground(0.0, -16.2) + Vector3(0, 0.3, 0), PI]


# ------------------------------------------------------------------ the garlands

func _garlands() -> void:
	_lamps = Mats.toon(Color(1.0, 0.80, 0.42), {"emission": Color(0.35, 0.18, 0.04), "outline": 0.0})
	var cols: Array[Color] = [Color(0.92, 0.26, 0.12), Color(1.0, 0.74, 0.22), Color(0.97, 0.92, 0.80), Color(0.32, 0.56, 0.62)]
	var tools: Array[SurfaceTool] = []
	for c in cols:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools.append(st)
	var ropes := SurfaceTool.new()
	ropes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bulbs := SurfaceTool.new()
	bulbs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bulb: Mesh = MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2)
	var trunk: Vector3 = v.ground(Village.ROOST.x, Village.ROOST.y)
	var n := 0
	# from the trunk to the lamp posts of the plaza, and on from post to post
	var lines: Array = []
	for e: Array in [[Vector2(6, 9), 6.6], [Vector2(-7, 8), 6.9], [Vector2(7, -3), 5.9], [Vector2(-7, -3), 6.1]]:
		var p: Vector2 = e[0]
		var d: Vector2 = (p - Village.ROOST).normalized()
		lines.append([trunk + Vector3(d.x * 1.85, e[1], d.y * 1.85), v.ground(p.x, p.y) + Vector3(0, 2.22, 0), 0.9])
	for e: Array in [[Vector2(6, 9), Vector2(0, 13)], [Vector2(0, 13), Vector2(-7, 8)]]:
		var a2: Vector2 = e[0]
		var b2: Vector2 = e[1]
		lines.append([v.ground(a2.x, a2.y) + Vector3(0, 2.22, 0), v.ground(b2.x, b2.y) + Vector3(0, 2.22, 0), 0.28])
	for l: Array in lines:
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		var pts := PackedVector3Array()
		var rad: Array = []
		for k in 17:
			var u: float = k / 16.0
			pts.append(a.lerp(b, u) - Vector3(0, float(l[2]) * 4.0 * u * (1.0 - u), 0))
			rad.append(0.018)
		WorldProps.append(ropes, MeshKit.tube(pts, rad, 5), 0, Transform3D.IDENTITY)
		var long: float = a.distance_to(b)
		var count: int = int(long / 0.62)
		var along: Vector3 = Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		for k in range(1, count):
			var u: float = float(k) / count
			var at: Vector3 = a.lerp(b, u) - Vector3(0, float(l[2]) * 4.0 * u * (1.0 - u) + 0.015, 0)
			n += 1
			if k % 4 == 2:
				WorldProps.append(bulbs, bulb, 0, Transform3D(Basis.from_scale(Vector3.ONE * 0.17), at - Vector3(0, 0.12, 0)))
				continue
			# a paper flame: broad above, curling to a point below, no two hung alike
			var st: SurfaceTool = tools[n % 4]
			var lean: Vector3 = along.cross(Vector3.UP) * 0.07 * sin(n * 1.7)
			var w: float = 0.15 + 0.03 * sin(n * 2.9)
			var tip: Vector3 = at - Vector3(0, 0.40 + 0.05 * sin(n * 1.3), 0) + lean * 2.0 + along * 0.05 * sin(n)
			var mid: Vector3 = at - Vector3(0, 0.20, 0) + lean
			var nrm: Vector3 = along.cross(Vector3.UP)
			for tri: Array in [[at - along * w, at + along * w, mid + along * w * 0.78], [at - along * w, mid + along * w * 0.78, mid - along * w * 0.78], [mid - along * w * 0.78, mid + along * w * 0.78, tip]]:
				for q: Vector3 in tri:
					st.set_normal(nrm)
					st.add_vertex(q)
	WorldProps.part(self, ropes.commit(), WorldProps.mat("dark_wood"))
	WorldProps.part(self, bulbs.commit(), _lamps)
	for k in 4:
		WorldProps.part(self, tools[k].commit(), Mats.toon(cols[k], {"outline": 0.0, "double_sided": true, "grain": 0.2, "grain_scale": 9.0, "emission": cols[k] * 0.10}))
	for p: Vector3 in [Vector3(2.8, 4.2, -0.4), Vector3(-3.4, 4.2, -0.8), Vector3(0.4, 2.9, 11.4)]:
		_light(v.ground(p.x, p.z) + Vector3(0, p.y, 0), Color(1.0, 0.74, 0.40), 1.5, 9.0)


## A light that comes on in the evening.
func _light(at: Vector3, c: Color, power: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 0.0
	l.omni_range = reach
	l.position = at
	l.visible = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 50.0
	l.distance_fade_length = 15.0
	l.set_meta("power", power)
	add_child(l)
	_lights.append(l)


# ------------------------------------------------------------------ at the foot of the tree

func _flowers() -> void:
	_petals = Mats.toon(Color(1.0, 0.93, 0.72), {"color2": Color(1.0, 0.70, 0.26), "gradient": 0.5, "outline": 0.0, "double_sided": true, "emission": Color(0.10, 0.07, 0.03)})
	# a cup of six petals on a stem
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		var a: float = TAU * k / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.042
		var foot := Vector3(0, 0.24, 0)
		var belly: Vector3 = foot + out * 0.055 + Vector3(0, 0.055, 0)
		var tip: Vector3 = foot + out * 0.105 + Vector3(0, 0.10, 0)
		for q: Vector3 in [foot, belly + side, belly - side, belly - side, belly + side, tip]:
			st.set_normal((Vector3.UP * 0.6 + out * 0.4).normalized())
			st.add_vertex(q)
	var cup: ArrayMesh = st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	WorldProps.append(st, MeshKit.tube(PackedVector3Array([Vector3(0, -0.06, 0), Vector3(0.012, 0.12, 0), Vector3(0, 0.25, 0)]), [0.012, 0.010, 0.008], 5), 0, Transform3D.IDENTITY)
	for sx: float in [-1.0, 1.0]:
		WorldProps.append(st, MeshKit.tube(PackedVector3Array([Vector3(0, 0.0, 0), Vector3(sx * 0.06, 0.09, 0.02), Vector3(sx * 0.13, 0.10, 0.03)]), [Vector2(0.012, 0.004), Vector2(0.026, 0.004), Vector2(0.002, 0.002)], 5), 0, Transform3D.IDENTITY)
	var stem: ArrayMesh = st.commit()
	var g := RandomNumberGenerator.new()
	g.seed = 505
	var xf: Array[Transform3D] = []
	var split := HollowDoor.AT
	for tries in 1400:
		if xf.size() >= 230:
			break
		var a: float = g.randf() * TAU
		var r: float = 3.5 + pow(g.randf(), 1.8) * 4.2
		# in drifts between the roots, not in a ring
		if sin(a * 7.0 + 1.2) + 0.5 * sin(a * 3.0) < g.randf_range(-0.7, 0.9):
			continue
		var x: float = Village.ROOST.x + sin(a) * r
		var z: float = Village.ROOST.y + cos(a) * r
		if Vector2(x, z).distance_to(split) < 2.4 or Vector2(x, z).distance_to(DOOR + Vector2(0, -0.8)) < 1.6 or v.path_at(x, z) > 0.45 or Vector2(x, z).distance_to(Vector2(0, -4)) < 1.2:
			continue
		var s: float = g.randf_range(0.8, 1.45)
		xf.append(Transform3D(Basis(Vector3.UP, g.randf() * TAU).rotated(Vector3.RIGHT, g.randf_range(-0.16, 0.16)).scaled(Vector3(s, s, s)), Vector3(x, v.surface_y(x, z), z)))
	v._strewn(cup, xf, _petals).name = "AfterFlowers"
	v._strewn(stem, xf, Mats.toon(Color(0.36, 0.56, 0.24), {"outline": 0.0, "double_sided": true})).name = "AfterStems"
	# what drifts down out of the tree
	var p: CPUParticles3D = FoeKit.motes(Color(1.0, 0.86, 0.56, 0.9), 26, 0.3, 0.09, 9.0)
	p.gravity = Vector3(0.05, -0.10, 0.03)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(8.0, 1.5, 8.0)
	p.position = v.ground(Village.ROOST.x, Village.ROOST.y) + Vector3(0, 8.4, 0)
	p.ready.connect(func() -> void: p.emitting = true)
	add_child(p)


## Green shoots on the root that split: it is growing together.
func _shoots() -> void:
	var hold := Node3D.new()
	hold.position = v.ground(HollowDoor.AT.x, HollowDoor.AT.y)
	hold.rotation.y = HollowDoor.YAW
	add_child(hold)
	var twig := Mats.toon(Color(0.42, 0.50, 0.20), {"outline": 0.0})
	var leaf := Mats.toon(Color(0.52, 0.76, 0.26), {"color2": Color(0.84, 0.90, 0.40), "gradient": 1.0, "outline": 0.008, "double_sided": true, "emission": Color(0.04, 0.06, 0.01)})
	var blade: Mesh = MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.05, 0.09), Vector3(0, 0.07, 0.19), Vector3(0, 0.04, 0.30)]), [Vector2(0.008, 0.005), Vector2(0.065, 0.008), Vector2(0.055, 0.007), Vector2(0.003, 0.003)], 6, Vector3.UP)
	var k := 0
	for e: Array in [[Vector3(-0.62, 2.55, -1.2), 0.55], [Vector3(0.55, 2.62, -1.35), 0.70], [Vector3(-0.98, 1.72, -0.35), 0.45], [Vector3(1.05, 1.60, -0.25), 0.60], [Vector3(0.0, 2.62, -0.9), 0.80], [Vector3(-1.28, 0.95, 0.35), 0.40], [Vector3(1.32, 0.80, 0.45), 0.42]]:
		var at: Vector3 = e[0]
		var tall: float = e[1]
		k += 1
		var bend := Vector3(0.18 * sin(k * 2.1), 0, 0.14 * cos(k * 1.3))
		var pts := MeshKit.bezier(at - Vector3(0, 0.18, 0), at + Vector3(0, tall * 0.35, 0), at + bend + Vector3(0, tall * 0.7, 0), at + bend * 1.8 + Vector3(0, tall, 0), 6)
		WorldProps.part(hold, MeshKit.tube(pts, AfterHall.thin(pts, 0.030, 0.008), 6), twig)
		for j in 5:
			var q: Vector3 = pts[2 + mini(j, pts.size() - 3)]
			var s: float = 0.75 + 0.35 * sin(j * 1.9 + k)
			WorldProps.part(hold, blade, leaf, q, Vector3(s, s, s), Vector3(-0.35, j * 2.4 + k, 0))


# ------------------------------------------------------------------ candles in the plaza

func _jars() -> void:
	var glass := Mats.toon(Color(0.86, 0.90, 0.82), {"outline": 0.010, "spec": 0.9, "emission": Color(0.05, 0.05, 0.04)})
	var wax := Mats.toon(Color(0.98, 0.93, 0.80), {"outline": 0.0})
	_candles = Mats.flame(Color(1.0, 0.45, 0.08), Color(1.0, 0.92, 0.5), 2.2, 0.0)
	_wicks = Node3D.new()
	add_child(_wicks)
	var glassy := Node3D.new()
	add_child(glassy)
	var cup: Mesh = MeshKit.column([[0.0, 0.085, 0.085], [0.02, 0.10, 0.10], [0.12, 0.105, 0.105], [0.15, 0.085, 0.085], [0.17, 0.09, 0.09]], 12, true, false)
	var tongue: Mesh = MeshKit.gem(6, 0.45, 1.5, 0.6, 0.1)
	var g := RandomNumberGenerator.new()
	g.seed = 9
	for k in 22:
		var a: float = TAU * k / 22.0 + g.randf_range(-0.06, 0.06)
		var r: float = 9.7 + g.randf_range(-0.35, 0.35)
		var p := Vector2(sin(a) * r, 2.0 + cos(a) * r)
		if p.distance_to(Village.ROOST) < 5.0 or p.distance_to(HollowDoor.AT) < 3.4 or p.distance_to(VillageBuild.WELL) < 1.7 or absf(p.x) < 1.6 and p.y < 0.0 or p.x > 7.0 and absf(p.y) < 1.8:
			continue
		var at := Vector3(p.x, v.surface_y(p.x, p.y), p.y)
		var s: float = g.randf_range(0.9, 1.35)
		WorldProps.part(glassy, cup, glass, at, Vector3(s, s, s))
		WorldProps.part(glassy, MeshKit.column([[0.0, 0.045, 0.045], [0.16, 0.042, 0.042]], 8), wax, at + Vector3(0, 0.02, 0), Vector3(s, s, s))
		WorldProps.part(_wicks, tongue, _candles, at + Vector3(0, 0.235 * s, 0), Vector3(0.05, 0.075, 0.05) * s).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	WorldProps.bake(glassy)
	WorldProps.bake(_wicks)
	_wicks.visible = false


# ------------------------------------------------------------------ the small door

func _door() -> void:
	var base: Vector3 = v.ground(DOOR.x, DOOR.y)
	var hold := WorldProps.body(self, base, PI)          # its own +Z faces north, away from the tree
	hold.name = "RingDoor"
	hold.set_meta("no_grab", true)
	var bark := v._trunk_mat
	var wood := Mats.toon(Color(0.52, 0.31, 0.17), {"outline": 0.012, "grain": 0.4, "grain_scale": 6.0})
	var dark := Mats.toon(Color(0.05, 0.025, 0.02), {"outline": 0.0, "rim": 0.0})
	# the lips of it: two roots that lean together, and go back into the trunk
	for sx: float in [-1.0, 1.0]:
		var pts := MeshKit.bezier(Vector3(sx * 1.05, -0.35, 0.12), Vector3(sx * 1.16, 0.9, 0.10), Vector3(sx * 0.98, 2.0, -0.10), Vector3(-sx * 0.12, 2.28, -0.42), 12)
		var rad: Array = []
		for j in pts.size():
			rad.append(lerpf(0.33, 0.24, float(j) / (pts.size() - 1)) * (1.0 + 0.07 * sin(j * 2.0 + sx)))
		WorldProps.part(hold, MeshKit.tube(pts, rad, 10), bark)
		var back := MeshKit.bezier(Vector3(sx * 1.10, 1.0, 0.0), Vector3(sx * 1.25, 1.3, -0.4), Vector3(sx * 1.2, 1.7, -0.9), Vector3(sx * 0.9, 2.2, -1.5), 8)
		WorldProps.part(hold, MeshKit.tube(back, AfterHall.thin(back, 0.30, 0.42), 9), bark)
		WorldProps.collider(hold, Vector3(0.5, 2.2, 1.4), Vector3(sx * 1.08, 1.1, -0.55))
	for k in 3:
		var u: float = (k - 1) * 0.55
		var top := MeshKit.bezier(Vector3(u, 2.15 - absf(u) * 0.3, -0.05), Vector3(u, 2.35, -0.5), Vector3(u * 0.9, 2.6, -1.0), Vector3(u * 0.8, 3.1, -1.5), 8)
		WorldProps.part(hold, MeshKit.tube(top, AfterHall.thin(top, 0.26, 0.45), 9), bark)
	WorldProps.collider(hold, Vector3(2.2, 0.5, 1.4), Vector3(0, 2.35, -0.55))
	WorldProps.part(hold, MeshKit.blob(3, 0.05, 1.2), dark, Vector3(0, 1.05, -0.62), Vector3(0.96, 1.16, 0.42))
	# a step, worn in the middle
	WorldProps.part(hold, MeshKit.round_box(Vector3(1.9, 0.26, 0.9), 0.09, 0.05, 5), WorldProps.mat("old_stone"), Vector3(0, -0.04, 0.42))
	WorldProps.collider(hold, Vector3(1.8, 0.2, 0.85), Vector3(0, -0.01, 0.42))
	# the leaf: round-headed planks on a hinge, a ring for a handle, and a small flame cut in it
	_leaf = Node3D.new()
	_leaf.position = Vector3(-0.80, 0.09, -0.04)
	hold.add_child(_leaf)
	for k in 5:
		var x: float = 0.16 + k * 0.32
		var hi: float = 1.28 + 0.70 * sqrt(maxf(0.0, 1.0 - pow((x - 0.80) / 0.86, 2.0)))
		WorldProps.part(_leaf, MeshKit.round_box(Vector3(0.305, hi, 0.10), 0.03, 0.02, k + 1), wood, Vector3(x, hi * 0.5, 0))
	for y: float in [0.42, 1.28]:
		WorldProps.part(_leaf, MeshKit.round_box(Vector3(1.40, 0.10, 0.03), 0.012), WorldProps.mat("iron"), Vector3(0.74, y, 0.065))
	WorldProps.part(_leaf, MeshKit.ring(0.085, 0.085, Vector2(0.016, 0.016), 18), WorldProps.mat("gold"), Vector3(1.36, 0.94, 0.09), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	WorldProps.part(_leaf, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.012, 0.06, 0), Vector3(-0.01, 0.15, 0), Vector3(0.025, 0.24, 0), Vector3(0.0, 0.36, 0)]), [Vector2(0.02, 0.012), Vector2(0.080, 0.012), Vector2(0.088, 0.012), Vector2(0.048, 0.012), Vector2(0.003, 0.004)], 8),
		Mats.toon(Color(1.0, 0.80, 0.40), {"emission": Color(1.6, 0.85, 0.25), "outline": 0.0}), Vector3(0.80, 1.44, 0.062))
	var shut := WorldProps.collider(hold, Vector3(1.7, 2.0, 0.2), Vector3(0, 1.0, -0.06))
	door = Interactable.new("Open the small door", 2.2, func() -> void:
		if not GameState.flag("ring_seen"):
			GameState.flags["ring_seen"] = true
			GameState.show_message("There is a small round door in the back of the Roost. You have walked past here every day of your life, and you have never seen it before.")
			GameState.show_message("Flick: \"It wasn't there yesterday! I would know, I live in this tree. Well, I live in your hair. But I USED to live in this tree!\"")
		Threshold.enter(self, "afterhall", {"at": hold.to_global(Vector3(0, 0.1, 0.0)), "way": -hold.global_basis.z, "leaves": [[_leaf, -1.75]], "shut": [shut],
			"glow": Color(1.0, 0.72, 0.36), "power": 0.8, "deep": 0.75, "stand": 1.2}))
	door.position = Vector3(0, 1.0, 0.7)
	hold.add_child(door)
	_light(base + Vector3(0, 1.9, -1.4), Color(1.0, 0.72, 0.38), 1.0, 5.0)


# ------------------------------------------------------------------ the birds

func _perches() -> void:
	var rope := WorldProps.mat("nest")
	var bar := WorldProps.mat("pale_wood")
	var base: Vector3 = v.ground(Village.ROOST.x, Village.ROOST.y)
	for i in SWINGS.size():
		var e: Array = SWINGS[i]
		var a: float = e[0]
		var at: Vector3 = base + Vector3(sin(a) * float(e[1]), 0, cos(a) * float(e[1]))
		var top: float = 12.4
		var s := Node3D.new()                     # (it swings from up there)
		s.position = at + Vector3(0, top, 0)
		s.rotation.y = a + (0.5 if i % 2 == 0 else -0.4)
		add_child(s)
		var low: float = float(e[2]) - top
		for sx: float in [-0.34, 0.34]:
			WorldProps.part(s, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.7, 0, 0), Vector3(sx, low * 0.5, 0), Vector3(sx, low - 0.02, 0)]), [0.016, 0.016, 0.016], 5), rope)
			WorldProps.part(s, MeshKit.blob(2, 0.1, 1.4), rope, Vector3(sx, low - 0.05, 0), Vector3(0.04, 0.05, 0.04))
		WorldProps.part(s, MeshKit.tube(PackedVector3Array([Vector3(-0.44, low, 0), Vector3(0, low - 0.012, 0), Vector3(0.44, low, 0)]), [0.032, 0.035, 0.032], 8), bar)
		# a ribbon on one end, each its own colour
		var c: Color = [Color(0.92, 0.26, 0.12), Color(1.0, 0.74, 0.22), Color(0.32, 0.56, 0.62), Color(0.60, 0.42, 0.70)][i % 4]
		var tail := MeshKit.bezier(Vector3(0.42, low, 0), Vector3(0.50, low - 0.16, 0.05), Vector3(0.40, low - 0.32, -0.04), Vector3(0.50, low - 0.50, 0.03), 7)
		var wide: Array = []
		for j in tail.size():
			wide.append(Vector2(0.004, 0.035))
		WorldProps.part(s, MeshKit.tube(tail, wide, 6), Mats.toon(c, {"outline": 0.0, "double_sided": true}))
		WorldProps.bake(s)
		s.set_meta("low", low)
		_swings.append(s)


func _flock() -> void:
	for i in SWINGS.size() + FLYING:
		var b := PhoenixModel.new()
		WorldProps.bake(b)                # (one mesh to a wing or a head, not a dozen)
		add_child(b)
		b.scale = Vector3.ONE * (0.92 + 0.05 * (i * 7 % 4))
		for m in b.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).visibility_range_end = 95.0
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.animate(i * 0.7, 0.0)
		birds.append([b, _swings[i] if i < SWINGS.size() else null, i])
		if i >= SWINGS.size():
			var sparks: CPUParticles3D = FoeKit.motes(Color(1.0, 0.62, 0.20, 0.85), 12, 0.15, 0.07, 1.3)
			sparks.local_coords = false
			sparks.gravity = Vector3(0, -0.25, 0)
			sparks.position = Vector3(0, 0.3, -0.3)
			sparks.ready.connect(func() -> void: sparks.emitting = true)
			b.add_child(sparks)
	_light(v.ground(Village.ROOST.x, Village.ROOST.y) + Vector3(2.5, 6.4, 5.0), Color(1.0, 0.56, 0.24), 1.6, 9.0)
	_light(v.ground(Village.ROOST.x, Village.ROOST.y) + Vector3(-3.0, 6.0, 4.4), Color(1.0, 0.56, 0.24), 1.6, 9.0)


## Where a bird belongs at this moment, and which way it is going (zero for one that sits).
func _place(e: Array) -> Array:
	var i: int = e[2]
	if e[1] != null:
		var s: Node3D = e[1]
		return [s.to_global(Vector3(0.03 * sin(i * 2.0), float(s.get_meta("low")) + 0.03, 0)), Vector3.ZERO, s.global_rotation.y]
	# round the crown, out where it can be seen, dipping and rising
	var k: int = i - SWINGS.size()
	var a: float = _t * (0.30 + 0.02 * k) + TAU * k / FLYING
	var r: float = 14.0 + 2.0 * sin(_t * 0.23 + k * 1.7)
	var mid: Vector3 = v.ground(Village.ROOST.x, Village.ROOST.y)
	var y: float = 10.0 + 2.6 * sin(_t * 0.37 + k * 2.3)
	return [mid + Vector3(sin(a) * r, y, cos(a) * r), Vector3(cos(a), 0.10 * cos(_t * 0.37 + k * 2.3), -sin(a)), 0.0]


func _move_birds(delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var eye: Vector3 = cam.global_position if cam else Vector3.ZERO
	if eye.distance_to(v.ground(Village.ROOST.x, Village.ROOST.y)) > 110.0:
		return
	for e: Array in birds:
		var b: PhoenixModel = e[0]
		var i: int = e[2]
		var at: Array = _place(e)
		var pos: Vector3 = at[0]
		var way: Vector3 = at[1]
		var flap := 0.0
		if way != Vector3.ZERO:
			flap = 0.55 + 0.45 * sin(_t * 0.9 + i)            # beat, beat, glide
			flap = maxf(flap, 0.18)
		if coming >= 0.0:
			# in over the gorge, one behind another
			var u: float = clampf((coming - i * 0.28) / 5.2, 0.0, 1.0)
			if u < 1.0:
				var k: float = smoothstep(0.0, 1.0, u)
				var from := Vector3(92.0 + i * 2.2, 26.0 + 4.0 * sin(i * 1.9), 26.0 + 7.0 * cos(i * 2.7))
				var by := Vector3(26.0 + 3.0 * sin(i * 1.3), 19.0 + 3.0 * sin(i), 24.0)
				var p0: Vector3 = from.lerp(by, k).lerp(by.lerp(pos, k), k)
				var k2: float = smoothstep(0.0, 1.0, minf(1.0, u + 0.01))
				way = (from.lerp(by, k2).lerp(by.lerp(pos, k2), k2) - p0).normalized()
				pos = p0
				flap = 0.9 if u > 0.80 else 0.45 + 0.45 * sin(_t * 1.6 + i)
		b.global_position = pos
		if way.length() > 0.1:
			b.global_rotation = Vector3(-asin(clampf(way.y, -0.8, 0.8)), atan2(way.x, way.z), 0.18 if coming < 0.0 else 0.0)
		else:
			b.global_rotation = Vector3(0, float(at[2]) + 0.25 * sin(i * 1.4), 0)
		# those that only sit are looked after every third frame
		if flap > 0.0 or (_tick + i) % 3 == 0:
			b.animate(delta * (1.0 if flap > 0.0 else 3.0), 0.0, flap)


# ------------------------------------------------------------------ the day they come home

func _homecoming(delta: float) -> void:
	var main: Node = get_tree().get_first_node_in_group("main")
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if main == null or ember == null:
		return
	if coming < 0.0:
		# when she is home, the picture is clear, and nobody is talking
		var free: bool = not ember.frozen and not ember.dying and not main._busy and main.hud.fade < 0.02 and GameState.message_text == "" and ember.is_on_floor() and not ember.is_mounted()
		_asked = _asked + delta if free else 0.0
		if _asked < 0.8:
			return
		coming = 0.0
		ember.frozen = true
		ember.velocity = Vector3.ZERO
		_cam = Camera3D.new()
		_cam.fov = 58.0
		_cam.far = 700.0
		add_child(_cam)
		_cam.make_current()
		main.hud.visible = false
		Sfx.play("item", -10.0, 1.2)
	coming += delta
	var g: Vector3 = v.ground(0.0, 9.0)
	var lead: Vector3 = (birds[7][0] as Node3D).global_position
	var tree: Vector3 = v.ground(Village.ROOST.x, Village.ROOST.y) + Vector3(0, 6.6, 1.0)
	var k: float = smoothstep(3.2, 6.4, coming)
	_cam.fov = lerpf(50.0, 62.0, k)
	_cam.look_at_from_position(g + Vector3(3.6 - 2.4 * k, 1.7 + 1.3 * k, -3.0 + 4.6 * k), lead.lerp(tree, k), Vector3.UP)
	if int(coming * 2.0) != int((coming - delta) * 2.0) and coming < 8.0:
		Sfx.play("chirp", -14.0, randf_range(0.8, 1.4))
	if coming > 10.6:
		_let_go(true)


func _let_go(said: bool) -> void:
	coming = -1.0
	var main: Node = get_tree().get_first_node_in_group("main") if is_inside_tree() else null
	if _cam:
		_cam.queue_free()
		_cam = null
	if main != null and is_instance_valid(main.player):
		main.rig.camera.make_current()
		main.hud.visible = true
		main.player.frozen = false
	if said:
		GameState.flags["birds_home"] = true
		for t in THANKS:
			GameState.show_message(t)
		GameState.max_hearts += 1
		GameState.heal_full()
		Sfx.play("item", -4.0)
		GameState.save_game()


func _exit_tree() -> void:
	if coming >= 0.0:
		_let_go(false)


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	_t += delta
	_tick += 1
	for i in _swings.size():
		_swings[i].rotation.x = 0.035 * sin(_t * 0.9 + i * 1.3)
		_swings[i].rotation.z = 0.020 * sin(_t * 0.7 + i * 2.1)
	if not birds.is_empty():
		_move_birds(delta)
		if not GameState.flag("birds_home"):
			_homecoming(delta)
	if _tick % 12 != 0:
		return
	var dark: float = 1.0 - smoothstep(0.25, 0.7, GameState.daylight())
	if absf(dark - _dark) < 0.01:
		return
	_dark = dark
	for l in _lights:
		l.visible = dark > 0.02
		l.light_energy = float(l.get_meta("power")) * dark
	if _lamps:
		_lamps.set_shader_parameter("emission", Color(0.35, 0.18, 0.04).lerp(Color(3.0, 1.7, 0.6), dark))
		_petals.set_shader_parameter("emission", Color(0.10, 0.07, 0.03).lerp(Color(0.75, 0.52, 0.20), dark))
		_wicks.visible = dark > 0.35
