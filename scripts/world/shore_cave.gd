class_name SeaCave
extends Dungeon
## The sea cave under the Throat: eight rooms, about breath, tides, and air that runs uphill.
##
##   1 the Throat (0, -9)          daylight, a beach, a pool to go down by; the picture on the wall
##   2 the Sips (0, -38)           a round pool that rises and falls; high water puts her on the ledge
##   3 the Upside-down Room (24, -55)   pull the shell: air runs up the gutter, fills the bell, lifts the gate
##   4 the Gutters (48, -70)       one spring of air, two bronze fish, a pocket and two bells: both bells up at once
##   5 the Lamps (36..4, -98)      a long dark swim by lamps that go out when one comes near; one pocket on the way
##   6 the Larder (-26, -38)       off the Sips at low water, behind bars (ash form)
##   7 the Pool of the Breath (-12, -104)   see shore_slack.gd
##   8 Eben's room (-41, -98)      where he has been
##
## The whole of it is one hollow, carved by ShoreRock. Water levels are zones: see water_level().
## If she runs out of air where there is none to come up to, she is washed back to the last dry place.

const EBEN := ["A long rough warm room, with a lamp, and a chair made out of a boat; and in the chair, with his feet in a bucket, an old man reading aloud from the back of a tin.\n---\n\"- STORE IN A DRY PLACE. Ha! Did you hear that?\" Then he sees you. He looks at your hair for quite a long time.\n---\n\"Is it Tuesday?\"",
	"Eben: \"I chained it shut from the outside. And then found I was on the inside. I've thought about that a good deal.\"\n---\nEben: \"HE told it that if it ever breathed out again everybody would drown. Sat on the edge of the pool and said it ever so gently. And sewed its mouth up, to HELP, he said.\"\n---\nEben: \"Well, you can't leave a thing alone after somebody's said that to it. So I read to it. I've only the tins. It likes the soup one.\"",
	"Eben: \"It's breathing. Listen. In... and there. You can hear the whole coast go out.\"\n---\nEben: \"I've the skiff round the back. Say when. Moll'll have my SUPPER on.\"\n\nFlick: \"...Who's going to tell him?\""]

var air: ShoreAir
var slack: ShoreSlack
var pearl: Chest
var shard_box: Chest
var stage := 0                             # for tests: which gates are open (1 = upside-down, 2 = gutters)
var zones: Array = []                      # [AABB, level or Callable]
var dry: Array = []                        # [centre, radius, where she is put back]
var _surfaces: Array = []                  # [node, Callable]
var _rock: ShaderMaterial
var _t := 0.0
var _lamps_: Array = []                    # sea lamps: [node, bell material, light, open]
var _r3: Dictionary = {}
var _c3: Dictionary = {}
var _p3: Dictionary = {}
var _g3: StaticBody3D
var _ca: Dictionary = {}
var _cb: Dictionary = {}
var _p4: Dictionary = {}
var _g4: StaticBody3D
var _web: Node3D
var _washing := false
var _choke := 0.0
var _left := false
var _eben: Villager
var _said: Dictionary = {}
var _talked := 0


func _init() -> void:
	dungeon_id = "seacave"
	boss_flag = "seacave_done"
	setup(77, Color(0.46, 0.48, 0.50), Color(0.28, 0.31, 0.35), Color(0.56, 0.54, 0.50))
	set_meta("music", "shrine")
	add_to_group("swim_area")
	kill_y = -40.0
	checkpoint = Vector3(0, 0.6, -2.5)
	_rock = ShoreKit.rock({"pale": Color(0.50, 0.54, 0.56), "dark": Color(0.27, 0.30, 0.36), "seam": Color(0.46, 0.36, 0.38), "bed": 2.1, "glow": 0.55, "glow_color": Color(0.10, 0.62, 0.55), "deep_tint": Color(0.05, 0.20, 0.27), "murk": 0.035, "caustic": 1.0, "tide": 0.0})
	_carve()
	_waters()
	air = ShoreAir.new()
	add_child(air)
	_throat()
	_sips()
	_larder()
	_upside_down()
	_gutters()
	_lamps()
	_pool()
	_ebens()
	air.settled()
	_critters()
	_scatter()


# ---------------------------------------------------------------- the hollow

func _carve() -> void:
	var s: Array = [
		# 1
		{"at": Vector3(0, 2.5, -8), "r": Vector3(9, 6, 11), "floor": 0.35},
		{"at": Vector3(0, -1.3, -13), "r": Vector3(6.5, 4.6, 6.2)},
		{"a": Vector3(0, 2.0, 0), "b": Vector3(0, 2.2, 8), "ra": 2.4, "rb": 2.6, "floor": 0.35, "rough": 0.4},
		{"a": Vector3(0, -4.0, -16), "b": Vector3(0, -4.6, -30), "ra": 1.9, "rb": 1.8, "rough": 0.4},
		# 2
		{"at": Vector3(0, 0.8, -38), "r": Vector3(10, 9.5, 10), "floor": -6.6},
		{"a": Vector3(6, 3.6, -38), "b": Vector3(20, 3.6, -40), "ra": 2.1, "rb": 2.0, "floor": 1.9, "rough": 0.4},
		# 6
		{"a": Vector3(-7, -4.6, -38), "b": Vector3(-17, -4.4, -38), "ra": 1.8, "rb": 1.7, "rough": 0.4},
		{"at": Vector3(-20.5, -2.4, -38), "r": Vector3(5, 4, 4.6), "floor": -3.5},
		{"at": Vector3(-17.4, -4.4, -38), "r": Vector3(2.6, 2.4, 2.4)},
		{"a": Vector3(-22, -1.9, -38), "b": Vector3(-29, -1.9, -38), "ra": 1.7, "rb": 1.7, "floor": -3.5, "rough": 0.2},
		{"at": Vector3(-31, -1.6, -38), "r": Vector3(4.2, 3.6, 4.2), "floor": -3.5},
		# 3
		{"at": Vector3(22.5, 3.8, -41), "r": Vector3(4.6, 3.4, 4.4), "floor": 1.9},
		{"a": Vector3(23, 0.6, -45), "b": Vector3(23.5, -4.5, -49), "ra": 2.2, "rb": 2.4, "rough": 0.4},
		{"at": Vector3(24, -4.6, -55), "r": Vector3(9.5, 5.6, 9), "floor": -9.0},
		{"a": Vector3(31, -5.4, -58), "b": Vector3(39, -5.4, -64), "ra": 1.9, "rb": 2.0, "rough": 0.3},
		# 4
		{"at": Vector3(48, -5, -70), "r": Vector3(13, 7.4, 11.5), "floor": -11.0},
		{"at": Vector3(48, 1.6, -70), "r": Vector3(3.6, 2.8, 3.6), "rough": 0.3},
		{"a": Vector3(48, -6, -79), "b": Vector3(46, -5.4, -89), "ra": 1.9, "rb": 1.9, "rough": 0.3},
		{"a": Vector3(46, -5.4, -89), "b": Vector3(46, -1.0, -92), "ra": 1.9, "rb": 2.0, "rough": 0.3},
		# a dry shelf between 4 and 5
		{"at": Vector3(44, 0.2, -94), "r": Vector3(6.0, 3.8, 4.8), "floor": -1.2},
		# 5
		{"a": Vector3(40.6, -1.4, -95), "b": Vector3(35.5, -6, -98), "ra": 1.9, "rb": 2.1, "rough": 0.4},
		{"a": Vector3(35.5, -6, -98), "b": Vector3(27, -7, -93), "ra": 2.1, "rb": 2.3},
		{"a": Vector3(27, -7, -93), "b": Vector3(20, -5.6, -99), "ra": 2.3, "rb": 2.3},
		{"at": Vector3(20, -3.4, -99), "r": Vector3(2.9, 2.9, 2.9), "rough": 0.3},
		{"a": Vector3(20, -5.6, -99), "b": Vector3(12, -7, -105), "ra": 2.3, "rb": 2.2},
		{"a": Vector3(12, -7, -105), "b": Vector3(2, -5, -101), "ra": 2.2, "rb": 2.1},
		{"a": Vector3(27, -7, -93), "b": Vector3(26, -9, -83), "ra": 2.0, "rb": 1.9},
		{"a": Vector3(12, -7, -105), "b": Vector3(15, -8, -115), "ra": 1.9, "rb": 1.9},
		# 7
		{"at": Vector3(-12, 1, -104), "r": Vector3(16, 12, 15), "floor": -8.0},
		{"at": Vector3(-12, 6.4, -86.0), "r": Vector3(6.4, 4.6, 6.4), "floor": 3.35},
		{"at": Vector3(1.4, 2.4, -94.0), "r": Vector3(6.0, 4.6, 5.4), "floor": 0.35},
		{"at": Vector3(1.0, -8, -93.5), "r": Vector3(5.2, 70, 4.8), "roof": 0.35, "cut": true, "rough": 0.3},
		{"at": Vector3(-25.0, -8, -98.0), "r": Vector3(5.4, 70, 5.6), "roof": 0.35, "cut": true, "rough": 0.3},
		{"at": Vector3(-12.0, -6, -90.0), "r": Vector3(5.4, 70, 4.2), "roof": 3.35, "cut": true, "rough": 0.3},
		{"a": Vector3(-17, -9, -102), "b": Vector3(-17, 3.6, -102), "ra": 1.9, "rb": 0.8, "roof": 3.7, "cut": true, "rough": 0.3},
		# 8
		{"a": Vector3(-25, 2.4, -98), "b": Vector3(-37, 2.4, -98), "ra": 2.0, "rb": 2.0, "floor": 0.35, "rough": 0.3},
		{"at": Vector3(-42, 2.8, -98), "r": Vector3(7.6, 5.2, 7.2), "floor": 0.35},
	]
	var meshes: Array[ArrayMesh] = ShoreRock.carve(s, AABB(Vector3(-54, -13, -124), Vector3(118, 30, 136)), 0.95, true, 0.85)
	ShoreRock.body(self, meshes, _rock).name = "Rock"


func flooded(a: Vector3, b: Vector3) -> void:
	zones.append([AABB(a, Vector3.ZERO).expand(b), 40.0])


func pool(a: Vector3, b: Vector3, level: Variant) -> void:
	zones.append([AABB(a, Vector3.ZERO).expand(b), level])


## A sheet of water at the level a Callable (or a number) gives, over a box of ground.
func _sheet(c: Vector3, size: Vector2, level: Variant) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/shore_pool.gdshader")
	var pm := PlaneMesh.new()
	pm.size = size
	pm.subdivide_width = int(size.x)
	pm.subdivide_depth = int(size.y)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = m
	mi.position = c
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_surfaces.append([mi, level])


func sip_level() -> float:
	return -0.95 - 2.55 * cos(TAU * _t / 15.0)


func boss_level() -> float:
	return slack.level if slack != null else 0.0


## First zone that holds the point wins. A level far overhead means there is no air there at all.
func _waters() -> void:
	pool(Vector3(-10, -9, -22.5), Vector3(10, 9, 9), 0.0)
	_sheet(Vector3(0, 0, -13), Vector2(15, 14), 0.0)
	flooded(Vector3(-3, -9, -28.6), Vector3(3, -1, -22.5))
	pool(Vector3(-10.4, -9, -49), Vector3(10.4, 12, -27.5), sip_level)
	_sheet(Vector3(0, 0, -38), Vector2(21, 21), sip_level)
	pool(Vector3(-24, -9, -44), Vector3(-15.2, 4, -32), -3.75)
	_sheet(Vector3(-18, -3.75, -38), Vector2(7, 7), -3.75)
	flooded(Vector3(-15.2, -9, -42), Vector3(-9.8, -1.8, -34))
	pool(Vector3(17, -0.9, -47.6), Vector3(28, 9, -35), 1.6)
	_sheet(Vector3(23, 1.6, -45), Vector2(7, 6), 1.6)
	flooded(Vector3(12, -12, -68), Vector3(40.5, 0.2, -43))
	pool(Vector3(38, -4.4, -99.5), Vector3(51, 6, -88.6), -1.55)
	_sheet(Vector3(44, -1.55, -93.5), Vector2(14, 11), -1.55)
	flooded(Vector3(34, -13, -92), Vector3(62, 9, -57))
	flooded(Vector3(36, -13, -100), Vector3(50, -2.6, -88))
	pool(Vector3(17.6, -8.6, -101.4), Vector3(22.4, 0.0, -96.6), -3.6)
	_sheet(Vector3(20, -3.6, -99), Vector2(6, 6), -3.6)
	flooded(Vector3(3.2, -13, -120), Vector3(38, -1.2, -80))
	pool(Vector3(-30, -10, -122), Vector3(7, 16, -86), boss_level)
	_sheet(Vector3(-12, 0, -104), Vector2(34, 33), boss_level)


func water_level(p: Vector3) -> float:
	for pk: Dictionary in air.pockets:
		if float(pk["level"]) >= 1.0 and Vector2(p.x - (pk["at"] as Vector3).x, p.z - (pk["at"] as Vector3).z).length() < float(pk["r"]) and p.y > float(pk["y"]) - 5.0:
			return float(pk["y"])
	for z: Array in zones:
		if (z[0] as AABB).has_point(p):
			return (z[1] as Callable).call() if z[1] is Callable else float(z[1])
	return -INF


func current_at(p: Vector3) -> Vector3:
	if slack != null and p.x < 6.0 and p.z < -86.0:
		return slack.current(p)
	return Vector3.ZERO


func safe_at(c: Vector3, r: float, back: Vector3) -> void:
	dry.append([c, r, back])


func _glow(at: Vector3, c: Color, reach: float, energy: float = 1.6) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	add_child(l)
	return l


func note(at: Vector3, yaw: float, text: String, prompt: String = "Read the slate") -> void:
	var b := StaticBody3D.new()
	b.position = at
	b.rotation.y = yaw
	add_child(b)
	WorldProps.part(b, MeshKit.round_box(Vector3(0.9, 1.15, 0.14), 0.05, 0.03, 5), Mats.toon(Color(0.26, 0.30, 0.34), {"outline": 0.012, "grain": 0.3, "grain_scale": 3.0}), Vector3(0, 0.72, 0), Vector3.ONE, Vector3(-0.16, 0, 0.05))
	for k in 5:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-0.32, 1.08 - k * 0.15, 0.03 + k * 0.024), Vector3(0.05, 1.10 - k * 0.15, 0.03 + k * 0.024), Vector3(0.12 + 0.05 * (k % 3), 1.08 - k * 0.15, 0.03 + k * 0.024)]), [0.012, 0.014, 0.008], 4), Mats.toon(Color(0.92, 0.92, 0.86), {"outline": 0.0, "emission": Color(0.25, 0.25, 0.22)}))
	WorldProps.collider(b, Vector3(0.9, 1.2, 0.3), Vector3(0, 0.65, 0))
	WorldProps.plaque(b, Vector3(0, 0.9, 0.5), prompt, text)


# ---------------------------------------------------------------- 1, 2 and 6

func _throat() -> void:
	safe_at(Vector3(0, 0, -3), 8.0, Vector3(0, 0.6, -2.5))
	# daylight in the doorway behind her
	var sky := StandardMaterial3D.new()
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_color = Color(0.86, 0.95, 0.98)
	sky.emission_enabled = true
	sky.emission = Color(0.8, 0.95, 1.0)
	_part(self, MeshKit.column([[-1.0, 4.0, 0.2], [7.0, 4.0, 0.2]], 16), sky, Vector3(0, 0, 8.2))
	_glow(Vector3(0, 3.0, 4.5), Color(0.86, 0.95, 1.0), 13.0, 3.4)
	_glow(Vector3(0, -2.0, -14), Color(0.25, 0.85, 0.85), 10.0, 1.8)
	mural(Vector3(-7.5, 2.55, -7.4), PI * 0.5 - 0.15, "Somebody painted this before there was a village. A ferry on a flat sea; and in it, standing up, the same red-haired girl, in a fisherman's smock, with one finger to her lips.\n---\nThe other side of the boat sits a little lower in the water than hers. The painter has left that seat empty.", Color(0.20, 0.42, 0.52))
	note(Vector3(4.6, 0.35, -4.6), -0.8, "EBEN HIS MARK\n\nWay's down through the pool, under the arch, and up. Twelve good strokes. Look for the light.\nIF YOU'RE A LOBSTER, GO HOME.")
	note(Vector3(-3.6, 0.35, -1.0), 0.7, "And under that, newer, and smaller:\n\nIt is quite safe. It only SIPS.", "Read the second slate")
	pots([Vector3(5.4, 0.35, -6.4), Vector3(6.0, 0.35, -7.3), Vector3(-5.6, 0.35, -3.4)])
	# round the side passage, once there is no more need of the long way
	var side := Interactable.new("Go round by Eben's passage", 2.4, func() -> void: _shift(Vector3(-37.0, 0.7, -96.0)))
	side.position = Vector3(6.4, 1.4, -2.6)
	side.name = "Side"
	side.enabled = false
	add_child(side)


func _sips() -> void:
	_glow(Vector3(0, 6.5, -38), Color(0.35, 0.90, 0.85), 15.0, 2.2)
	_glow(Vector3(0, -4.0, -36), Color(0.20, 0.70, 0.80), 10.0, 1.4)
	safe_at(Vector3(14, 1.9, -39), 7.0, Vector3(14, 2.2, -39.2))
	note(Vector3(10.6, 1.9, -36.9), -1.8, "IT SIPS.\n\nUp, and down, and up again. It has got to breathe a LITTLE.\nNever climb what the water will carry you to.")
	# tide marks: white lines all round, where it has stood
	for y: float in [1.55, -3.4]:
		var pts := PackedVector3Array()
		for k in 33:
			var a: float = TAU * k / 32.0
			var r: float = 10.4 * sqrt(maxf(0.1, 1.0 - pow((y - 0.8) / 9.5, 2.0)))
			pts.append(Vector3(sin(a) * r, y, -38 + cos(a) * r))
		_part(self, MeshKit.tube(pts, ShoreKit.even(33, 0.10), 5), ShoreKit.mat("white"), Vector3.ZERO)


func _larder() -> void:
	safe_at(Vector3(-21.5, -3.5, -38), 3.2, Vector3(-21.5, -3.2, -38))
	_glow(Vector3(-21, -0.8, -38), Color(1.0, 0.70, 0.40), 8.0, 1.6)
	_glow(Vector3(-31, -0.6, -38), Color(1.0, 0.70, 0.40), 7.0, 1.4)
	ShoreSites.bars(self, Vector3(-25.6, -1.9, -38), PI * 0.5, 4.6, 4.2)
	note(Vector3(-21.6, -3.5, -40.6), 0.3, "LARDER. Tins, twine, candle ends. The bars are for the CRABS.\n\n(I put the bars up from the inside. I am getting better at this.)")
	var c := WorldCache.new("sh_larder", false, 60, "Eben's larder: forty tins of soup with the labels worn off by reading, and his ferry money, which he had nothing to spend on.")
	c.position = Vector3(-32.6, -3.48, -38)
	c.rotation.y = PI * 0.5
	add_child(c)
	for k in 9:
		var tin := Mats.toon([Color(0.80, 0.34, 0.26), Color(0.88, 0.78, 0.50), Color(0.40, 0.60, 0.62)][k % 3], {"outline": 0.008, "spec": 0.5})
		_part(self, MeshKit.column([[0.0, 0.13, 0.13], [0.02, 0.14, 0.14], [0.30, 0.14, 0.14], [0.32, 0.12, 0.12]], 12), tin, Vector3(-30.2 + (k % 5) * 0.31, -3.48 + 0.33 * (k / 5), -35.9 + 0.05 * (k % 2)))


# ---------------------------------------------------------------- 3: air goes up

func _gate_slab(at: Vector3, yaw: float) -> StaticBody3D:
	var g := StaticBody3D.new()
	g.position = at
	g.rotation.y = yaw
	add_child(g)
	WorldProps.part(g, MeshKit.round_box(Vector3(5.0, 5.0, 0.55), 0.2, 0.08, 9), _trim)
	WorldProps.part(g, MeshKit.ring(1.25, 1.25, Vector2(0.12, 0.12), 28, 7), _gold, Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.part(g, ShoreAir._scallop(), _gold, Vector3(0, -0.55, 0.26), Vector3.ONE * 1.1, Vector3(-PI * 0.5, 0, 0))
	WorldProps.collider(g, Vector3(5.0, 5.0, 0.55), Vector3.ZERO)
	g.set_meta("y", at.y)
	return g


func _upside_down() -> void:
	safe_at(Vector3(22, 1.9, -40.5), 4.4, Vector3(21.0, 2.2, -39.6))
	_glow(Vector3(22, 5.2, -41), Color(0.55, 0.90, 0.85), 8.0, 1.6)
	_glow(Vector3(24, -3.0, -55), Color(0.25, 0.80, 0.85), 13.0, 2.4)
	note(Vector3(25.0, 1.9, -39.4), -0.9, "THE UPSIDE-DOWN ROOM\n\nWater runs down and lies in the bottom of things. Everybody knows that.\nUnder the water it's the AIR that runs. It runs UP, and lies in the top of things.\nSo whoever dug this hung his gutters on the ceiling, and his bucket upside down.\n\nPull up the shell and see.")
	_r3 = air.run(PackedVector3Array([Vector3(18.5, -8.7, -58), Vector3(18.5, -4.2, -58), Vector3(21.5, -3.6, -57), Vector3(25.5, -2.9, -56), Vector3(29.0, -2.3, -55.4)]), false)
	air._gutter(PackedVector3Array([Vector3(18.1, -4.25, -58.1), Vector3(21.5, -3.6, -57), Vector3(25.5, -2.9, -56), Vector3(29.0, -2.3, -55.4)]))
	air.plug(Vector3(18.5, -8.95, -58), _r3, func() -> void:
		mark("shell")
		_r3["fed"] = true)
	_c3 = air.cup(Vector3(29.4, -2.2, -55.3), 6.0, 1.2)
	_r3["to"] = _c3
	# what the bell cannot hold goes on up into the roof
	_p3 = air.pocket(Vector3(24, 0, -55), 3.6, -0.55, 3.0)
	_g3 = _gate_slab(Vector3(32.4, -5.4, -59.0), 0.93)


# ---------------------------------------------------------------- 4: one spring, two fish, two bells

func _gutters() -> void:
	_glow(Vector3(44, -3.0, -66), Color(0.25, 0.75, 0.88), 14.0, 2.2)
	_glow(Vector3(53, -5.0, -75), Color(0.35, 0.60, 0.90), 13.0, 1.8)
	# the spring, always running: up from the west side to the first fish
	var spring: Dictionary = air.run(PackedVector3Array([Vector3(39.0, -10.8, -67), Vector3(39.4, -5.6, -67.2), Vector3(42.5, -5.0, -68.5)]), false)
	air._gutter(PackedVector3Array([Vector3(39.0, -5.65, -67.0), Vector3(42.5, -5.0, -68.5)]))
	spring["fed"] = true
	_part(self, MeshKit.ring(0.7, 0.7, Vector2(0.25, 0.2), 20, 7), _trim, Vector3(39, -10.9, -67))
	# first fish: A (south, to the pocket in the roof) or B (on to the second)
	var up: Dictionary = air.run(PackedVector3Array([Vector3(42.7, -4.9, -68.6), Vector3(45.0, -3.4, -67.2), Vector3(47.4, -1.4, -69.2)]))
	var on_: Dictionary = air.run(PackedVector3Array([Vector3(42.7, -4.9, -68.6), Vector3(45.6, -4.5, -71.6), Vector3(49.0, -4.1, -73.0)]))
	spring["to"] = air.fork(Vector3(42.6, -4.6, -68.55), up, on_)
	_p4 = air.pocket(Vector3(48, 0, -70), 3.0, 0.35, 3.2)
	up["to"] = _p4
	# second fish: west bell or east bell
	var ra: Dictionary = air.run(PackedVector3Array([Vector3(49.2, -4.0, -73.1), Vector3(47.4, -3.6, -76.0), Vector3(43.8, -3.1, -76.6)]))
	var rb: Dictionary = air.run(PackedVector3Array([Vector3(49.2, -4.0, -73.1), Vector3(52.6, -3.6, -72.6), Vector3(55.6, -3.0, -71.0)]))
	on_["to"] = air.fork(Vector3(49.1, -3.7, -73.05), ra, rb)
	_ca = air.cup(Vector3(43.4, -3.0, -76.7), 16.0, 1.2)
	_cb = air.cup(Vector3(56.0, -2.9, -70.8), 16.0, 1.2)
	ra["to"] = _ca
	rb["to"] = _cb
	_g4 = _gate_slab(Vector3(47.6, -6.0, -80.8), 0.18)
	note(Vector3(36.6, -7.25, -61.9), 0.93 + PI, "TWO BELLS TO ONE GATE\n\nIt wants them BOTH. There is air for one. But a full bell is in no hurry to come down.\nThe fish look where the air is going. Breathe first.")
	# the shelf beyond: air, and a floor
	safe_at(Vector3(43, -1.2, -94), 4.0, Vector3(43.0, -0.9, -92.6))
	_glow(Vector3(44, 1.6, -94), Color(1.0, 0.72, 0.42), 9.0, 1.9)
	note(Vector3(46.6, -1.2, -96.6), 0.5, "THE LAMPS\n\nThey are not lamps, they are shy. Come near one and it shuts. So steer by the ones FURTHER OFF.\nBlue means go on. GOLD means air above you: there's one, half way.\nIf they've all been red for a while, I'm sorry, that's the wrong way. I should have started with that.")


# ---------------------------------------------------------------- 5: the lamps that shut

func _lamps() -> void:
	var blue := Color(0.30, 0.70, 1.0)
	var gold := Color(1.0, 0.76, 0.28)
	var red := Color(1.0, 0.32, 0.28)
	for e: Array in [[Vector3(37.0, -6.3, -96.0), blue], [Vector3(33.5, -4.6, -99.0), blue], [Vector3(31.0, -8.2, -93.8), blue], [Vector3(28.0, -5.0, -95.6), blue], [Vector3(24.5, -8.0, -97.0), blue],
			[Vector3(22.4, -5.4, -101.0), gold], [Vector3(18.0, -4.8, -97.2), gold], [Vector3(20.0, -7.4, -100.2), gold],
			[Vector3(16.6, -7.4, -100.2), blue], [Vector3(13.6, -5.2, -105.6), blue], [Vector3(9.4, -8.0, -102.4), blue], [Vector3(7.0, -5.0, -104.6), blue], [Vector3(3.4, -6.4, -100.0), blue],
			[Vector3(25.4, -9.4, -89.4), red], [Vector3(27.4, -8.0, -85.6), red], [Vector3(25.0, -9.6, -82.6), red], [Vector3(14.6, -8.8, -109.0), red], [Vector3(13.8, -7.0, -112.6), red], [Vector3(16.0, -8.8, -115.4), red]]:
		_lamp(e[0], e[1])
	VillageBuild.kept_stone(self, "sh_s_c1", 20, Vector3(25.9, -10.4, -83.0))
	VillageBuild.kept_stone(self, "sh_s_c2", 20, Vector3(15.1, -9.5, -115.0))
	_part(self, MeshKit.column([[-0.4, 0.3, 0.3], [0.0, 0.2, 0.2]], 8), _trim, Vector3(25.9, -10.2, -83.0))


## A sea lamp: a stalk with a ring of petals round a light, that folds itself up when anybody comes close.
func _lamp(at: Vector3, c: Color) -> void:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var m := Mats.toon(c.lightened(0.35), {"emission": c * 2.4, "outline": 0.0})
	var skin := Mats.toon(Color(0.34, 0.22, 0.36), {"color2": c.lightened(0.2), "gradient": 1.0, "outline": 0.008, "double_sided": true})
	_part(n, WorldProps.ball(), m, Vector3.ZERO, Vector3.ONE * 0.16)
	var petals := Node3D.new()
	n.add_child(petals)
	for k in 9:
		var pv := Node3D.new()
		pv.rotation.y = TAU * k / 9.0
		petals.add_child(pv)
		var arm := Node3D.new()
		arm.position = Vector3(0, -0.12, 0.10)
		pv.add_child(arm)
		_part(arm, WorldProps.mesh("shore_petal", func() -> Mesh: return MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0, 0.05, 0.22), Vector3(0, 0.16, 0.42), Vector3(0, 0.36, 0.52), 7), MeshKit.taper(8, Vector2(0.05, 0.03), Vector2(0.09, 0.025), 0.4, 0.02), 6)), skin, Vector3.ZERO)
	_part(n, WorldProps.mesh("shore_stalk", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(0, -0.08, 0), Vector3(0.06, -0.5, 0.03), Vector3(-0.05, -1.2, 0), Vector3(0.02, -2.6, 0)]), [0.14, 0.09, 0.10, 0.16], 8)), skin, Vector3.ZERO)
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = 6.5
	l.light_energy = 2.0
	n.add_child(l)
	_lamps_.append([n, m, l, 1.0, petals, c])


# ---------------------------------------------------------------- 7 and 8

func _pool() -> void:
	safe_at(Vector3(1.0, 0.35, -93.5), 4.6, Vector3(1.6, 0.7, -93.0))
	_glow(Vector3(-12, 9, -100), Color(0.40, 0.80, 0.90), 22.0, 2.6)
	_glow(Vector3(-12, -4, -108), Color(0.20, 0.60, 0.75), 16.0, 1.6)
	_glow(Vector3(1.0, 4.0, -93.0), Color(1.0, 0.76, 0.46), 9.0, 1.6)
	slack = ShoreSlack.new(self, Vector3(-12, 0, -104))
	slack.position = Vector3(-12, 1.2, -115.0)
	add_child(slack)
	slack.cord(0, Vector3(-23.4, 0.40, -100.4), false)
	slack.cord(1, Vector3(-6.0, -7.95, -104.0), true)
	slack.cord(2, Vector3(-17, 3.70, -102.0), false)
	slack.cord_cut.connect(_on_cord)
	slack.let_go.connect(_on_let_go)
	# the same grey, spun across the way to Eben's room
	_web = Node3D.new()
	_web.position = Vector3(-29.4, 2.4, -98)
	add_child(_web)
	var m: ShaderMaterial = ShoreSlack.ash()
	var body := StaticBody3D.new()
	_web.add_child(body)
	WorldProps.collider(body, Vector3(0.6, 5.4, 5.4), Vector3.ZERO)
	for k in 11:
		var a: float = PI * k / 11.0
		var o := Vector3(0.1 * sin(k * 3.0), sin(a), cos(a)) * 2.9
		_part(_web, MeshKit.tube(PackedVector3Array([o, Vector3(0.15 * cos(k * 2.0), 0.2 * sin(k * 1.7), 0.2 * cos(k)), -o]), [0.06, 0.05, 0.06], 6), m, Vector3.ZERO)
	for j in 4:
		_part(_web, MeshKit.ring(0.5 + j * 0.55, 0.5 + j * 0.55, Vector2(0.035, 0.035), 11, 5), m, Vector3.ZERO).rotation = Vector3(0, 0, PI * 0.5)
	note(Vector3(3.6, 0.35, -95.6), -0.7, "DO NOT SHOUT AT IT.\n\nIt is only frightened. So would you be.\nWhen its cheeks go out, hold on to something: it's taking a sip. Then get out of the road of the other thing.\n\nIt was sewn left to right, and it will only come undone the way it was done: the LEDGE, the BOTTOM, the PILLAR.")


func _on_cord(n: int) -> void:
	match n:
		1:
			say("The grey cord parts, and does not so much fall as forget to be there. One corner of the great mouth twitches.\n---\nFlick: \"It let a bit GO! The water's coming up! ...The end of that string's got a needle on it. Why's it got a needle on it. EMBER.\"")
		2:
			say("The knot comes undone in your hand like wet ash. The whole pool lurches.\n---\nFlick: \"Oh no. It's got the HICCUPS. Up, down - ride it UP, Ember, get on the high shelf - the last one's tied to the pillar, and nobody's sword's that long!\"")


func _on_let_go() -> void:
	GameState.flags["seacave_done"] = true
	mark("breath")
	_calm()
	Sfx.play("quest", -4.0)
	say("And then it is quiet; and in the quiet, a long way off and all along the coast, the tide is going out.\n---\nThe big eyes close. After a while, very gently, it breathes in.\n---\nFlick: \"That's all it wanted to do. Eleven YEARS. ...Somebody was cruel to it, Ember. Somebody who doesn't breathe.\"")


func _calm() -> void:
	(get_node("Side") as Interactable).enabled = true
	if _web != null:
		for c in _web.get_children():
			if c is StaticBody3D:
				c.queue_free()
			elif is_inside_tree() and c is MeshInstance3D:
				create_tween().tween_property(c, "transparency", 1.0, 1.5)
		var w: Node3D = _web
		_web = null
		if is_inside_tree():
			get_tree().create_timer(1.6).timeout.connect(w.queue_free)
		else:
			w.queue_free()


func _ebens() -> void:
	safe_at(Vector3(-40, 0.35, -98), 7.0, Vector3(-37.0, 0.7, -97.0))
	_glow(Vector3(-42, 3.6, -98), Color(1.0, 0.68, 0.36), 12.0, 3.0)
	var plank: ShaderMaterial = ShoreKit.mat("plank")
	# a chair made out of a boat
	var chair := StaticBody3D.new()
	chair.position = Vector3(-45.4, 0.35, -100.2)
	chair.rotation.y = 0.9
	add_child(chair)
	WorldProps.part(chair, ShoreKit.hull(1.5, 0.62, 0.6, 0.25), ShoreKit.paint(Color(0.24, 0.46, 0.56), Color(0.86, 0.76, 0.56)), Vector3(0, 1.45, -0.35), Vector3.ONE, Vector3(-PI * 0.5 + 0.15, 0, 0))
	WorldProps.part(chair, MeshKit.round_box(Vector3(0.95, 0.12, 0.75), 0.04), plank, Vector3(0, 0.48, 0.0))
	for sx: float in [-0.4, 0.4]:
		WorldProps.part(chair, MeshKit.column([[0.0, 0.06, 0.06], [0.46, 0.05, 0.05]], 6), plank, Vector3(sx, 0, 0.28))
	WorldProps.collider(chair, Vector3(1.0, 1.6, 0.9), Vector3(0, 0.8, -0.2))
	# shelf of tins, a hanging lamp, a line of socks
	for y: float in [1.5, 2.1]:
		var sh := _part(self, MeshKit.round_box(Vector3(2.4, 0.08, 0.34), 0.02), plank, Vector3(-41.5, y, -103.6))
		sh.rotation.y = 0.05
		for k in 8:
			_part(self, MeshKit.column([[0.0, 0.10, 0.10], [0.24, 0.10, 0.10], [0.26, 0.085, 0.085]], 10), Mats.toon([Color(0.80, 0.34, 0.26), Color(0.88, 0.78, 0.50), Color(0.40, 0.60, 0.62)][(k + int(y)) % 3], {"outline": 0.006, "spec": 0.5}), Vector3(-42.5 + k * 0.28, y + 0.04, -103.55))
	_part(self, ShoreKit.lantern_mesh(), Mats.toon(Color(1.0, 0.78, 0.4), {"emission": Color(2.6, 1.3, 0.35), "outline": 0.0}), Vector3(-42, 3.3, -98), Vector3.ONE * 1.4)
	_part(self, ShoreKit.lantern_cage(), WorldProps.mat("iron"), Vector3(-42, 3.3, -98), Vector3.ONE * 1.4)
	_part(self, MeshKit.tube(PackedVector3Array([Vector3(-42, 3.8, -98), Vector3(-42, 8.5, -98)]), [0.02, 0.02], 4), WorldProps.mat("rope"), Vector3.ZERO)
	_eben = Villager.new({"robe": Color(0.20, 0.36, 0.42), "hair": Color(0.88, 0.86, 0.80), "beard": true, "hat": "hood", "scale": 1.06}, [func() -> String:
		say(EBEN[mini(_talked, 2)])
		_talked += 1
		return ""])
	_eben.position = Vector3(-43.6, 0.36, -98.6)
	_eben.rotation.y = PI * 0.5
	add_child(_eben)
	pearl = Chest.new("tide_pearl", "You found the TIDE PEARL: a grey pearl, warm, going very slowly in and out.\n\nYou can stay under water TWICE as long.")
	pearl.position = Vector3(-42.6, 0.35, -93.4)
	pearl.rotation.y = PI
	add_child(pearl)
	keep_chest(pearl, "pearl")
	shard_box = Chest.new("", "Under a folded oilskin, wrapped in the last page of a letter about soup:")
	shard_box.position = Vector3(-39.6, 0.35, -93.2)
	shard_box.rotation.y = PI
	add_child(shard_box)
	keep_chest(shard_box, "shard")
	shard_box.opened.connect(func() -> void: GameState.add_shard())
	mural(Vector3(-48.3, 2.4, -96.0), PI * 0.5 + 0.1, "Not old, this one: lamp-black and brick dust, on the back of a sail. A tall grey shape. And beside it a girl with red hair, very like.\n---\nEben: \"That's him. I never could do the face. And that's you. He told me what you'd look like, the whole way over. I drew it so that I'd know you, and could say: MIND.\"", Color(0.42, 0.42, 0.45), true)
	var home := Interactable.new("Go home in Eben's skiff", 2.6, func() -> void:
		if not _left:
			_left = true
			GameState.set_prompt("")
			get_tree().call_group("main", "goto", "shore"))
	home.position = Vector3(-47.6, 1.4, -92.8)
	add_child(home)
	var arrow := _part(self, ShoreKit.hull(1.9, 0.8, 0.7, 0.35), ShoreKit.paint(Color(0.80, 0.34, 0.24), Color(0.90, 0.80, 0.58)), Vector3(-47.4, 0.95, -92.6))
	arrow.rotation = Vector3(0, 0.6, 0.16)


# ---------------------------------------------------------------- what else is in there

func _critters() -> void:
	for e: Array in [[Vector3(0, -4.4, -24), 0.7], [Vector3(26, -6.0, -52), 2.0], [Vector3(48, -8.0, -73), 3.0], [Vector3(52, -2.4, -68), 1.6], [Vector3(16, -6.2, -102), 0.6], [Vector3(-4, -3.5, -103), 2.0], [Vector3(-19, -4.0, -106), 2.2]]:
		var b := ShoreFoeBlinker.new(e[1], Color(0.95, 0.55, 0.90))
		b.position = e[0]
		add_child(b)
	for l: Array in [[Vector3(16.5, 2.0, -39.4), 2], [Vector3(-22.4, -3.4, -36.6), 1]]:
		var c := ShoreFoeLodger.new(l[1])
		c.position = l[0]
		add_child(c)


## Weed and shells on the floors, felt for once the rock is there.
func _scatter() -> void:
	var weed: ShaderMaterial = ShoreKit.weed(Color(0.08, 0.20, 0.18), Color(0.25, 0.72, 0.58), 0.4, 1.0)
	weed.set_shader_parameter("tide", -50.0)
	set_meta("weed", weed)


func _ready() -> void:
	super._ready()
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	var xf: Array[Transform3D] = []
	for i in 900:
		var c: Array = [[Vector3(0, -4, -13), 6.0], [Vector3(0, -2, -38), 9.5], [Vector3(24, -5, -55), 9.0], [Vector3(48, -6, -70), 12.0], [Vector3(-12, -4, -104), 14.0], [Vector3(28, -6.4, -95), 7.0], [Vector3(11, -6.6, -104), 6.0]][i % 7]
		var o := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * float(c[1])
		var p: Vector3 = (c[0] as Vector3) + o
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 9, 0), 1))
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.6 or not hit["collider"].name == "Rock":
			continue
		xf.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(2.0, _rng.randf_range(1.6, 4.6), 2.0)), (hit["position"] as Vector3) - Vector3(0, 0.05, 0)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = MeshKit.grass_clump(6, 3, 0.45, 0.08, 31)
	mm.instance_count = xf.size()
	for k in xf.size():
		mm.set_instance_transform(k, xf[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = get_meta("weed")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ---------------------------------------------------------------- kept, and put back

func _restore() -> void:
	if done("shell"):
		air.unplug(_r3)
		_c3["level"] = 1.0
		_p3["level"] = 1.0
	if done("gate3"):
		stage = 1
		_g3.position.y = float(_g3.get_meta("y")) + 5.4
	if done("pocket"):
		_p4["level"] = 1.0
	if done("gate4"):
		stage = 2
		_ca["held"] = true
		_cb["held"] = true
		_g4.position.y = float(_g4.get_meta("y")) + 5.4
	if done("breath") or _boss_beaten():
		slack.at_rest()
		_calm()


func debug_complete() -> void:
	for id: String in ["shell", "gate3", "pocket", "gate4", "breath", "pearl", "shard"]:
		mark(id)
	GameState.flags["seacave_done"] = true
	GameState.items["tide_pearl"] = true


static func hint() -> String:
	var rec: Dictionary = GameState.flags.get("dng_seacave", {})
	if rec.get("breath", false):
		return "Flick: \"Round the west ledge, where the grey stuff was. I can smell SOUP.\""
	if rec.get("gate4", false):
		return "Flick: \"Blue lamps, gold for air, NOT red. And at the end of it: ledge, bottom, pillar. In that order. Somebody wrote it on a slate, bless him.\""
	if rec.get("gate3", false):
		return "Flick: \"First fish toward the roof, so there's somewhere to breathe. Then send the air on, fill one bell, turn the second fish, fill the other. A full one takes ages to come down.\""
	if rec.get("shell", false):
		return "Flick: \"The bell went up and the gate went with it. East side. Take a breath up in the roof first - there's AIR there now.\""
	return "Flick: \"Under water, air goes up and stays up. So if you want to fill something, start at the BOTTOM. And if you want lifting, wait for the water to do it.\""


func say(t: String) -> void:
	for chunk: String in t.split("\n---\n"):
		if chunk.strip_edges() != "":
			GameState.show_message(chunk)


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.6, -0.5), PI]


func respawn_point() -> Array:
	return [checkpoint, PI]


# ---------------------------------------------------------------- the frame

func _shift(to: Vector3) -> void:
	if _washing:
		return
	_washing = true
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	ember.frozen = true
	var hud: Variant = null
	for n in get_tree().get_nodes_in_group("main"):
		if "hud" in n:
			hud = n.get("hud")
	if hud != null:
		await create_tween().tween_property(hud, "fade", 1.0, 0.3).finished
	ember._stop_swimming()
	ember.global_position = to
	ember.velocity = Vector3.ZERO
	ember.breath = EmberPlayer.BREATH
	await get_tree().physics_frame
	ember.frozen = false
	if hud != null:
		await create_tween().tween_property(hud, "fade", 0.0, 0.4).finished
	_washing = false


func _lift(g: StaticBody3D, id: String, n: int) -> void:
	stage = n
	mark(id)
	Sfx.play("stone", -4.0, 0.6)
	create_tween().tween_property(g, "position:y", float(g.get_meta("y")) + 5.4, 2.4).set_trans(Tween.TRANS_SINE)


func _once(id: String, t: String) -> void:
	if not _said.has(id) and not done("said_" + id):
		_said[id] = true
		mark("said_" + id)
		say(t)


func _physics_process(delta: float) -> void:
	_t += delta
	if stage < 1 and float(_c3["level"]) >= 1.0:
		_lift(_g3, "gate3", 1)
	if float(_p4["level"]) >= 1.0 and not done("pocket"):
		mark("pocket")
	if stage < 2 and float(_ca["level"]) > 0.45 and float(_cb["level"]) > 0.45:
		_ca["held"] = true
		_cb["held"] = true
		_lift(_g4, "gate4", 2)
	if done("shell"):
		_p3["always"] = true
	for e: Array in _surfaces:
		var lv: Variant = e[1]
		(e[0] as Node3D).position.y = (lv as Callable).call() if lv is Callable else float(lv)


func _process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	var p: Vector3 = ember.global_position
	if ember.is_on_floor():
		for d: Array in dry:
			if p.distance_to(d[0]) < float(d[1]) and p.y > water_level(p) - 0.9:
				checkpoint = d[2]
	super._process(delta)
	# the lamps
	for l: Array in _lamps_:
		var n: Node3D = l[0]
		var dist: float = n.position.distance_to(p + Vector3(0, 0.9, 0))
		l[3] = move_toward(float(l[3]), 0.0 if dist < 3.6 else 1.0, delta * (4.0 if dist < 3.6 else 0.6))
		var k: float = l[3]
		(l[2] as OmniLight3D).light_energy = 2.2 * k
		(l[1] as ShaderMaterial).set_shader_parameter("emission", (l[5] as Color) * (0.05 + 2.4 * k))
		if dist < 34.0:
			for q in (l[4] as Node3D).get_children():
				(q.get_child(0) as Node3D).rotation.x = lerpf(-1.15, 0.10 + 0.08 * sin(_t * 1.3 + n.position.x), k)
	# nothing to come up to: she is washed back
	if ember.swimming and ember._gasp and water_level(p) > 30.0:
		_choke += delta
		if _choke > 0.7 and not _washing:
			_choke = 0.0
			_shift(checkpoint)
			_once("choke", "The last of the air goes out of you in one bright string, and runs up to the ceiling, and along it, and away.\n\nSomething passes you back from hand to hand, the way you came.\n---\nFlick: \"Never do that again. I mean it. I haven't got GILLS.\"")
	else:
		_choke = 0.0
	# the way out
	if p.z > 3.4 and not _left and not ember.frozen:
		_left = true
		get_tree().call_group("main", "goto", "shore")
	if slack.state == "wait" and p.x < 5.0 and p.x > -30.0 and p.z < -88.0 and p.z > -122.0 and p.y > -2.0:
		_once("boss", "A round black pool under a high roof. The far wall is looking at you.\n---\nIt has two eyes, each as big as a cartwheel, and cheeks like full sails; and somebody has sewn its mouth shut with grey cord.\n---\nFlick: \"Oh, you poor old THING. ...Ember, don't fight it. Somebody's already done that.\"")
		slack.begin()
	if stage < 1 and p.distance_to(Vector3(24, -5, -55)) < 9.0 and done("shell"):
		_once("up", "Flick: \"It's running UP! It's running along the CEILING! I've never seen air do as it's told!\"")
