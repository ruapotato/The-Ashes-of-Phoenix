class_name PyreTown
extends Node3D
## Cinderford: a mining town on a terrace, with a cliff at its back and a drop at its feet. Nine people, a public hearth, an
## inn, a shop, a bath-house over a spring, a dead steam-engine, and a wheel older than all of it.
## The Forge up at the top went out a long time ago, but the mountain held its heat, the way a brick does. This winter it
## ran out. Once the Forge is lit again (MountPyre.is_warm) everything here changes.
##
## Errands: Dilly Farrow wants a live clinker for her baths before it goes cold (py_bath: 1 asked, 2 done).
##          Enoch is one brass tally short (py_tally: 1 asked, 2 she has it, 3 hung up). It is down in Number Two.

const L := preload("res://scripts/world/pyre_land.gd")
const K := preload("res://scripts/world/pyre_kit.gd")
const HAT := 60
const PASTY := 12
const CLINKER_TIME := 58.0

var g: MountPyre
var folk: Dictionary = {}
var warm := false
var hot := 0.0                           # seconds before the clinker she is carrying goes cold
var _clinker: Node3D
var _hearth_fire: Node3D
var _hearth_light: OmniLight3D
var _hearth_t := 0.0
var _hat_show: Node3D
var _greeted := 0
var _tally: Node3D
var _leeks: Node3D
var _trough_show: Node3D
var _bath_steam: CPUParticles3D


func _init(area: MountPyre) -> void:
	g = area
	name = "Town"
	warm = g.warm
	_houses()
	_inn()
	_shop()
	_baths()
	_square()
	_pithead()
	_rim()
	_people()


## (WorldProps asks whatever it is building in.)
func height_at(x: float, z: float) -> float:
	return L.height(x, z)


func _at(x: float, z: float) -> Vector3:
	return L.ground(x, z)


func _part(parent: Node3D, m: Mesh, id: String, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return WorldProps.part(parent, m, K.mat(id), pos, scl, rot)


func _smokes(house: Node3D, lit: bool) -> void:
	if not lit:
		return
	var pots: Array = house.get_meta("pots")
	if not pots.is_empty():
		K.smoke(house, pots[0], 1.7, Color(0.58, 0.55, 0.56, 0.40), 1.1, 24, 6.5)


# ---------------------------------------------------------------- houses

func _houses() -> void:
	for e: Array in [
			[-27.5, -2.5, 0.35, 5.4, 4.6, {"roof": "slate", "wall": "wall_warm", "chimney": -1}],               # Otho Peck
			[-38.0, -1.6, 0.05, 4.8, 4.2, {"roof": "slate_green", "chimney": 1}],                                # Rhoda
			[-51.0, 23.5, PI - 0.15, 5.6, 4.6, {"roof": "slate", "stilts": 6.5, "chimney": 1}],
			[-15.5, 22.5, PI + 0.10, 5.0, 4.4, {"roof": "slate_red", "wall": "wall_pale", "stilts": 5.5, "chimney": -1}],
			[-4.5, 24.0, PI - 0.06, 4.6, 4.8, {"roof": "slate", "high": 3.5, "pitch": 0.62, "stilts": 6.5, "chimney": 1}],
			[21.5, 26.5, PI + 0.08, 5.8, 4.6, {"roof": "slate_green", "wall": "wall_warm", "stilts": 6.0, "chimney": -1}],
			[31.5, 25.5, PI - 0.20, 4.8, 4.4, {"roof": "slate_red", "stilts": 6.0, "chimney": 1, "high": 3.1}],
			[8.5, -9.5, 0.0, 4.4, 4.0, {"roof": "slate_red", "wall": "wall_pale", "high": 3.6, "pitch": 0.7, "chimney": 1}],
			[-62.0, 19.0, PI - 0.7, 4.4, 4.0, {"roof": "slate_red", "wall": "wall_warm", "chimney": 1}],
			[15.0, -11.0, -0.12, 4.2, 4.2, {"roof": "slate", "wall": "wall", "high": 3.3, "pitch": 0.75, "chimney": -1}],
			[59.0, -5.0, -0.6, 4.8, 4.4, {"roof": "slate", "wall": "wall_warm", "chimney": 1}],
			[45.0, 18.5, PI + 0.55, 5.2, 4.4, {"roof": "slate_green", "wall": "wall_pale", "chimney": -1, "high": 3.0}],
			[12.5, 23.5 + 0.0, PI - 0.05, 0.0, 0.0, {}],
			[-25.0, 21.0, PI + 0.3, 4.6, 4.2, {"roof": "slate_green", "wall": "wall", "chimney": 1, "high": 3.2, "pitch": 0.66}]]:
		if float(e[3]) == 0.0:
			continue
		var h: Node3D = K.cottage(self, _at(e[0], e[1]) + Vector3(0, 0.06, 0), e[2], e[3], e[4], e[5])
		_smokes(h, warm)
		var f: Vector3 = h.get_meta("front")
		var pot := WorldProps.body(self, L.ground(f.x + 1.0, f.z), float(e[2]))
		_part(pot, WorldProps.mesh("py_tubpot", func() -> Mesh: return CanyonKit.lathe([[0.0, 0.20], [0.30, 0.27], [0.34, 0.29], [0.34, 0.23], [0.26, 0.22]], 12)), "rust", Vector3(0.2, 0, -0.6))
		_part(pot, WorldProps.mesh("py_potsoil", func() -> Mesh: return MeshKit.column([[0.24, 0.24, 0.24], [0.28, 0.2, 0.2]], 10)), "soil", Vector3(0.2, 0, -0.6))
		if warm:
			_part(pot, CanyonKit.plant("py_heather", 26, 0.36, 0.013, 0.55), "heather", Vector3(0.2, 0.25, -0.6), Vector3.ONE * 0.9)


## The Warm Hearth. The only fire left in the town is in its porch, and nobody lets it out.
func _inn() -> void:
	var at := _at(25.0, -7.5) + Vector3(0, 0.06, 0)
	var h: Node3D = K.cottage(self, at, 0.0, 8.6, 6.0, {"roof": "slate", "wall": "wall_pale", "high": 4.7, "pitch": 0.55, "chimney": 1, "door_x": 1.0})
	_smokes(h, true)
	var b := WorldProps.body(self, at)
	for wx: float in [-3.0, -0.9, 1.2, 3.2]:         # the upper windows
		WorldProps.box(b, Vector3(0.95, 1.15, 0.12), Vector3(wx, 3.45, 3.12), K.mat("timber"), Vector3.ZERO, false, 0.02)
		_part(b, MeshKit.round_box(Vector3(0.74, 0.94, 0.05), 0.02), "window", Vector3(wx, 3.45, 3.19))
		WorldProps.box(b, Vector3(0.05, 0.94, 0.04), Vector3(wx, 3.45, 3.23), K.mat("timber"), Vector3.ZERO, false, 0.0)
	K.baulk(b, Vector3(-4.4, 2.6, 3.05), Vector3(4.4, 2.62, 3.05), 0.12, 0.2)
	K.hanging_sign(b, Vector3(2.6, 3.3, 3.0), 0.0, "flame")
	# the porch, on its west side: four posts, a slate roof, a hearth against the gable, a settle and a rug
	var c := at + Vector3(-6.5, 0, 0.4)
	var p := WorldProps.body(self, c)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			if sx < 0.0:
				K.baulk(p, Vector3(sx * 1.9, -0.3, sz * 2.0), Vector3(sx * 1.88, 2.5, sz * 2.0 + 0.001), 0.2, 0.2, "timber", true)
				K.beam(p, Vector3(sx * 1.88, 1.7, sz * 2.0), Vector3(sx * 1.88 + 0.7, 2.45, sz * 2.0), 0.07)
	K.baulk(p, Vector3(-1.9, 2.5, -2.3), Vector3(-1.9, 2.5, 2.3), 0.2, 0.2)
	for k in 7:
		K.baulk(p, Vector3(-2.35, 2.44, -2.1 + k * 0.7), Vector3(2.25, 3.55, -2.1 + k * 0.7), 0.10, 0.12)
	_part(p, MeshKit.round_box(Vector3(4.95, 0.12, 4.9), 0.03, 0.03, 5), "slate", Vector3(-0.05, 3.12, 0), Vector3.ONE, Vector3(0, 0, 0.236))
	WorldProps.collider(p, Vector3(4.95, 0.2, 4.9), Vector3(-0.05, 3.12, 0), Vector3(0, 0, 0.236))
	WorldProps.box(p, Vector3(4.2, 0.16, 4.6), Vector3(0.1, 0.02, 0), K.mat("flag"), Vector3.ZERO, true, 0.03)
	# the hearth itself
	for sz2: float in [-1.0, 1.0]:
		WorldProps.box(p, Vector3(0.8, 1.35, 0.42), Vector3(1.75, 0.75, sz2 * 0.95), K.mat("block"), Vector3.ZERO, true, 0.05)
	WorldProps.box(p, Vector3(0.95, 0.30, 2.5), Vector3(1.72, 1.55, 0), K.mat("block"), Vector3.ZERO, true, 0.05)
	_part(p, MeshKit.tube(PackedVector3Array([Vector3(1.85, 1.6, 0), Vector3(1.95, 2.4, 0), Vector3(2.05, 3.4, 0)]), [Vector2(0.42, 1.05), Vector2(0.36, 0.7), Vector2(0.32, 0.45)], 8, Vector3.RIGHT), "block")
	WorldProps.box(p, Vector3(0.10, 1.3, 1.6), Vector3(2.02, 0.8, 0), K.mat("dark"), Vector3.ZERO, false, 0.0)
	_fire(p, Vector3(1.66, 0.12, 0), 0.62 if not warm else 0.95, true)
	WorldProps.box(p, Vector3(0.62, 0.42, 1.9), Vector3(-0.9, 0.31, 0.4), K.mat("timber"), Vector3.ZERO, true, 0.03)
	WorldProps.box(p, Vector3(0.09, 1.25, 1.9), Vector3(-1.2, 0.72, 0.4), K.mat("timber"), Vector3(0, 0, 0.08), true, 0.03)
	_part(p, MeshKit.round_box(Vector3(0.60, 0.13, 1.78), 0.06, 0.05, 3), "red_paint", Vector3(-0.88, 0.57, 0.4))
	WorldProps.part(p, MeshKit.round_box(Vector3(0.50, 0.17, 0.42), 0.08, 0.03, 8), WorldProps.cloth(Color(0.90, 0.86, 0.76)), Vector3(-0.90, 0.71, 1.06), Vector3.ONE, Vector3(0.12, 0.1, 0.08))
	for k0 in 4:                          # a rag rug, in rings
		WorldProps.part(p, MeshKit.column([[0.0, 1.15 - 0.25 * k0, 0.85 - 0.19 * k0], [0.022, 1.13 - 0.25 * k0, 0.83 - 0.19 * k0]], 26), WorldProps.cloth([Color(0.55, 0.18, 0.14), Color(0.80, 0.68, 0.48), Color(0.28, 0.38, 0.44), Color(0.72, 0.44, 0.20)][k0]), Vector3(0.45, 0.10 + 0.012 * k0, 0.2))
	g.spots["hearth"] = [c + Vector3(0.25, 0.2, 0.4), PI * 0.5]
	WorldProps.plaque(p, Vector3(-0.35, 0.9, 0.4), "Lie down by the fire", func() -> String:
		GameState.heal_full()
		if GameState.is_night() or GameState.time_of_day < 6.0:
			GameState.set_time(6.6)
			return "You only mean to shut your eyes.\n\nIt is morning. Somebody has put a coat over you, and somebody else has put a cat on the coat. Your hearts are whole."
		GameState.set_time(20.3)
		return "The settle is exactly the right length. This has never happened to you before.\n\nIt is evening. Your hearts are whole.\n---\nFlick: \"You snore in B flat. I have been harmonising.\"", 1.6)
	WorldProps.bench(self, 21.0, -1.6, 0.0)
	WorldProps.barrel(self, 30.6, -3.6)
	WorldProps.barrel(self, 31.3, -4.5)


## Flames that do not all move together, over a bed of coals.
func _fire(parent: Node3D, at: Vector3, s: float, light: bool) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.set_meta("nobake", true)
	parent.add_child(n)
	WorldProps.part(n, WorldProps.mesh("fire_coals", func() -> Mesh: return MeshKit.blob(12, 0.35, 2.4, 0.5)), WorldProps._fire_mat("coals"), Vector3(0, 0.05, 0), Vector3(0.45, 0.14, 0.45) * s)
	for k in 7:
		var a: float = k * 2.4
		var tall: float = [1.05, 0.72, 0.84, 0.52, 0.64, 0.46, 0.40][k] * s
		var o := Vector3(cos(a), 0, sin(a)) * (0.0 if k == 0 else 0.10 + 0.035 * k) * s
		var f := WorldProps.part(n, MeshKit.tube(MeshKit.bezier(o, o * 1.3 + Vector3(0, tall * 0.35, 0), o * 0.6 + Vector3(0, tall * 0.7, 0), o * 0.8 + Vector3(0, tall, 0), 7), MeshKit.taper(8, Vector2(0.06, 0.06) * s, Vector2(0.14, 0.14) * s, 0.3), 7), WorldProps._fire_mat("flame"), Vector3(0, 0.06, 0))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.set_instance_shader_parameter("fire_phase", k * 1.9)
	if light:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.25)
		l.light_energy = 1.5 + s
		l.omni_range = 6.0 + 3.0 * s
		l.position = Vector3(-0.3, 0.9, 0)
		n.add_child(l)
	return n


# ---------------------------------------------------------------- the shop

func _shop() -> void:
	var at := _at(38.0, -7.0) + Vector3(0, 0.06, 0)
	var yaw := -0.28
	K.cottage(self, at, yaw, 5.8, 4.6, {"roof": "slate_green", "wall": "wall", "high": 3.0, "door_x": -1.7, "chimney": -1})
	var b := WorldProps.body(self, at, yaw)
	K.hanging_sign(b, Vector3(-0.3, 3.0, 2.2), 0.0, "pick")
	# the counter, under an awning of patched sailcloth
	WorldProps.box(b, Vector3(3.1, 0.88, 0.75), Vector3(1.4, 0.44, 3.3), K.mat("timber"), Vector3.ZERO, true, 0.03)
	WorldProps.box(b, Vector3(3.35, 0.08, 0.95), Vector3(1.4, 0.92, 3.3), K.mat("pale_wood"), Vector3.ZERO, false, 0.02)
	for sx: float in [-0.1, 2.9]:
		K.beam(b, Vector3(sx, 0, 3.75), Vector3(sx, 2.35, 3.75), 0.05)
	var cl := CanyonKit.Cloth.new()
	for k in 5:
		var x0: float = -0.25 + k * 0.66
		cl.strip(Vector3(x0, 2.95, 2.2), Vector3(x0 + 0.66, 2.95, 2.2), Vector3(x0, 2.3, 4.15), Vector3(x0 + 0.66, 2.3, 4.15), Color(0.70, 0.28, 0.18) if k % 2 == 0 else Color(0.86, 0.78, 0.62), 5, 0.12, 0.0, 0.25)
		cl.strip(Vector3(x0, 2.3, 4.15), Vector3(x0 + 0.66, 2.3, 4.15), Vector3(x0 + 0.06, 2.04, 4.17), Vector3(x0 + 0.60, 2.04, 4.17), Color(0.70, 0.28, 0.18) if k % 2 == 0 else Color(0.86, 0.78, 0.62), 2, 0.0, 0.2, 0.7)
	CanyonKit.hang(b, cl, "cloth")
	# what is on it: the hat, on a block; pasties; candles; a coil of rope, picks along the wall
	_hat_show = Node3D.new()
	_hat_show.set_meta("nobake", true)              # (it comes and goes: it must not be merged into what stays)
	_hat_show.position = Vector3(0.35, 0.97, 3.3)
	b.add_child(_hat_show)
	hat_mesh(_hat_show)
	_hat_show.visible = not GameState.flag("py_hat")
	for k2 in 4:
		_part(b, WorldProps.mesh("py_pasty", func() -> Mesh: return MeshKit.blob(17, 0.08, 1.6, 0.6)), "hay", Vector3(1.25 + k2 * 0.27, 1.01, 3.36 + 0.05 * sin(k2 * 2.0)), Vector3(0.12, 0.075, 0.19), Vector3(0, 0.5 + k2 * 0.3, 0))
	for k3 in 5:
		_part(b, MeshKit.column([[0.0, 0.03, 0.03], [0.24 - 0.03 * (k3 % 3), 0.028, 0.028]], 7), "chalk", Vector3(2.45 + 0.09 * k3, 0.96, 3.2 + 0.09 * (k3 % 2)))
	for k4 in 3:
		_part(b, MeshKit.ring(0.24 - 0.02 * k4, 0.24 - 0.02 * k4, Vector2(0.04, 0.04), 18, 6), "rope", Vector3(3.5, 0.06 + 0.075 * k4, 3.2))
	for k5 in 3:
		var x5: float = 1.0 + k5 * 0.55
		K.beam(b, Vector3(x5, 1.35, 2.42), Vector3(x5 + 0.05, 2.35, 2.42), 0.025, "pale_wood")
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(x5 - 0.30, 2.18, 2.44), Vector3(x5 + 0.05, 2.33, 2.44), Vector3(x5 + 0.38, 2.18, 2.44)]), [0.008, 0.035, 0.008], 5), "iron")
	var out := func(x: float, z: float) -> Vector3: return at + Vector3(x, 0, z).rotated(Vector3.UP, yaw)
	g.spots["hat"] = [out.call(0.35, 4.75) + Vector3(0, 0.1, 0), yaw + PI]
	g.spots["pasty"] = [out.call(1.75, 4.75) + Vector3(0, 0.1, 0), yaw + PI]
	var it := Interactable.new("See what Cuthbert sells", 2.1, open_shop)
	it.position = Vector3(1.05, 1.0, 4.2)
	b.add_child(it)


## A tin hat with a candle on the front of it.
static func hat_mesh(parent: Node3D) -> void:
	WorldProps.part(parent, WorldProps.mesh("py_hat", func() -> Mesh: return CanyonKit.lathe([[0.02, 0.27], [0.0, 0.29], [0.03, 0.26], [0.05, 0.185], [0.13, 0.175], [0.20, 0.13], [0.235, 0.06], [0.24, 0.0]], 18)), PyreKit.mat("brass"))
	WorldProps.part(parent, MeshKit.tube(PackedVector3Array([Vector3(0, 0.06, 0.18), Vector3(0, 0.14, 0.17), Vector3(0, 0.235, 0.02), Vector3(0, 0.15, -0.16)]), [Vector2(0.02, 0.01), Vector2(0.02, 0.01), Vector2(0.02, 0.01), Vector2(0.015, 0.008)], 5), PyreKit.mat("iron"))
	WorldProps.part(parent, MeshKit.column([[0.0, 0.026, 0.026], [0.09, 0.024, 0.024]], 8), PyreKit.mat("chalk"), Vector3(0, 0.09, 0.21))


## The shop: from the front of the counter, or from Cuthbert.
func open_shop() -> void:
	_greeted += 1
	var greet: String = "Cuthbert Rowe: \"The top road's been coming down on people since the frost got in it. A tin hat's sixty sunstones. A head's more.\""
	if _greeted % 2 == 1 or GameState.flag("py_hat"):
		greet = str(Villager.by_story([
			["ashform", "Cuthbert Rowe: \"I've sold out of blankets. I sold out of blankets the day BEFORE it got warm. I want that remembered, as a piece of business.\""],
			["flag:py_hat", "Cuthbert Rowe: \"Is that - is that bird wearing my HAT?\"\n---\nFlick: \"MY hat.\""],
			["", "Cuthbert Rowe: \"Tin hats at that end, pasties at this end. Don't mix them up. A gentleman did.\""]]).call())
	ShopMenu.open_shop(self, {"title": "CUTHBERT ROWE", "greet": greet, "wares": [
		{"id": "hat", "name": "Tin hat", "price": HAT, "pic": ShopPics.tin_hat, "closes": true, "what": "Only slightly dented. Falling rocks go PONK and you go on walking.",
			"sold": func() -> bool: return GameState.flag("py_hat"),
			"gone": "There is a hat-shaped place on the counter with no dust on it.",
			"poor": func() -> String: return "A TIN HAT, only slightly dented. %d sunstones. \"Falling rocks go PONK and you go on walking. As worn by my late uncle, who died in bed.\" You have %d." % [HAT, GameState.sunstones],
			"buy": func() -> String:
				GameState.flags["py_hat"] = true
				_hat_show.visible = false
				GameState.save_game()
				return "You bought the TIN HAT.\n\nRocks that fall on you, on this mountain or in it, go PONK.\n---\nIt will not go on over the hair. After some discussion, Flick is wearing it.\n---\nFlick: \"Rap on it. Go on. Harder. HA! Nothing! I'm INVINCIBLE!\""},
		{"id": "pasty", "name": "Pasty", "price": PASTY, "pic": ShopPics.pasties, "what": "Turnip at one end and jam at the other, a whole dinner if you go straight through. Fills all your hearts.",
			"no": func() -> String: return "You are not hungry enough to be that brave." if GameState.whole() else "",
			"poor": func() -> String: return "PASTIES, %d sunstones. You have %d, and a rumble in your middle." % [PASTY, GameState.sunstones],
			"buy": func() -> String:
				GameState.heal_full()
				return "Turnip. Turnip. Turnip. Something that might be either. JAM. Your hearts are whole."},
	]})


# ---------------------------------------------------------------- the baths

func _baths() -> void:
	var c := Vector3(L.BATH.x, L.TOWN_Y, L.BATH.y)
	var hot_now: bool = warm or int(GameState.flags.get("py_bath", 0)) == 2
	g.pool(L.BATH, L.BATH_R + 0.25, L.BATH_Y, Color(0.22, 0.56, 0.58, 0.72) if hot_now else Color(0.20, 0.38, 0.46, 0.78))
	var b := WorldProps.body(self, c)
	# the rim, worn stones; a step or two down into it on the near side
	for k in 26:
		var a: float = TAU * k / 26.0
		var r: float = L.BATH_R + 0.62
		WorldProps.box(b, Vector3(1.22, 0.30, 0.95), Vector3(cos(a) * r, 0.02, sin(a) * r), K.mat("flag"), Vector3(0, -a + PI * 0.5, 0), true, 0.05)
	# ten posts, a low wall between most of them, and a roof with a hole in the middle for the steam
	var n := 10
	for k2 in n:
		var a0: float = TAU * (k2 + 0.5) / n
		var a1: float = TAU * (k2 + 1.5) / n
		var p0 := Vector3(cos(a0), 0, sin(a0)) * 6.7
		var p1 := Vector3(cos(a1), 0, sin(a1)) * 6.7
		_part(b, MeshKit.tube(PackedVector3Array([p0 + Vector3(0, -0.4, 0), p0 + Vector3(0, 1.4, 0), p0 * 0.985 + Vector3(0, 2.9, 0)]), [0.17, 0.14, 0.13], 8), "timber")
		WorldProps.cyl(b, 0.17, 2.9, p0)
		WorldProps.box(b, Vector3(0.52, 0.5, 0.52), p0 + Vector3(0, 0.05, 0), K.mat("block"), Vector3(0, -a0, 0), false, 0.05)
		K.baulk(b, p0 * 0.985 + Vector3(0, 2.95, 0), p1 * 0.985 + Vector3(0, 2.95, 0), 0.18, 0.2)
		K.beam(b, p0 * 0.985 + Vector3(0, 2.2, 0), p0.lerp(p1, 0.16) * 0.985 + Vector3(0, 2.86, 0), 0.055)
		var open: bool = k2 in [0, 1, 6]               # the ways in: south-east, south, and where the water comes
		if not open:
			var m := (p0 + p1) * 0.5
			var w := StaticBody3D.new()
			w.position = c + m + Vector3(0, -0.3, 0)
			w.rotation.y = -(a0 + a1) * 0.5 + PI * 0.5
			add_child(w)
			var ln: float = p0.distance_to(p1)
			KeepKit.stand(w, KeepKit.panel(KeepKit.bowed(ln, 0.12), ln, func(s: float) -> float: return 1.25 + 0.06 * sin(s * 3.0), 0.34, [], 0.06, 0.08), K.mat("wall_warm"))
	_part(b, WorldProps.mesh("py_bathroof", func() -> Mesh: return CanyonKit.lathe([[2.85, 7.7], [3.0, 7.75], [3.9, 5.2], [4.8, 3.1], [5.3, 1.95], [5.18, 1.85], [4.6, 3.0], [3.75, 5.1], [2.85, 7.55]], 20)), "slate")
	_part(b, MeshKit.ring(1.95, 1.95, Vector2(0.13, 0.13), 20, 6), "timber", Vector3(0, 5.3, 0))
	for k3 in 5:
		var a3: float = TAU * k3 / 5.0
		K.beam(b, Vector3(cos(a3) * 1.9, 5.3, sin(a3) * 1.9), Vector3(cos(a3) * 1.9, 6.1, sin(a3) * 1.9), 0.06)
	_part(b, MeshKit.column([[6.05, 2.5, 2.5], [6.5, 1.5, 1.5], [7.0, 0.5, 0.5], [7.5, 0.05, 0.05]], 14), "slate_red")
	var roof := WorldProps.collider(b, Vector3(9.0, 0.3, 9.0), Vector3(0, 4.0, 0))
	roof.shape = CylinderShape3D.new()
	(roof.shape as CylinderShape3D).radius = 5.4
	(roof.shape as CylinderShape3D).height = 0.5
	K.hanging_sign(b, Vector3(4.9, 2.5, 5.0), 0.72, "wave")
	# the spring: a stone face with its mouth open
	var sp := Vector3(cos(-1.9), 0, sin(-1.9)) * (L.BATH_R + 0.75)
	_part(b, CanyonKit.weathered(MeshKit.round_box(Vector3(1.5, 1.7, 0.9), 0.3, 0.15, 9), 0.12, c), "block", sp + Vector3(0, 0.75, 0), Vector3.ONE, Vector3(0, 1.9 + PI * 0.5 + PI, 0))
	WorldProps.collider(b, Vector3(1.5, 1.6, 0.9), sp + Vector3(0, 0.75, 0), Vector3(0, 1.9 - PI * 0.5, 0))
	# towels
	var tw := WorldProps.body(self, c + Vector3(5.6, 0, -1.0), 1.3)
	for sx: float in [-0.7, 0.7]:
		K.beam(tw, Vector3(sx, -0.1, 0), Vector3(sx, 1.25, 0), 0.04)
	K.beam(tw, Vector3(-0.85, 1.22, 0), Vector3(0.85, 1.22, 0), 0.03)
	var cl := CanyonKit.Cloth.new()
	for k4 in 3:
		var x: float = -0.62 + k4 * 0.42
		var col: Color = [Color(0.90, 0.86, 0.78), Color(0.72, 0.30, 0.22), Color(0.34, 0.52, 0.58)][k4]
		cl.strip(Vector3(x, 1.25, 0.04), Vector3(x + 0.36, 1.25, 0.04), Vector3(x, 0.45 + 0.1 * k4, 0.07), Vector3(x + 0.36, 0.45 + 0.1 * k4, 0.07), col, 4, 0.0, 0.0, 0.3)
	CanyonKit.hang(tw, cl, "cloth_still")
	_bath_steam = K.smoke(self, c + Vector3(0, 0.0, 0), 3.4, Color(0.94, 0.95, 0.97, 0.20), 0.65, 20, 6.0)
	_bath_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_bath_steam.emission_sphere_radius = 3.2
	_bath_steam.emitting = hot_now
	_bath_steam.visible = hot_now
	g.spots["bath"] = [c + Vector3(5.9, 0.1, 3.0), -PI * 0.7]
	var drop := Interactable.new("Drop the clinker in", 3.2, _drop_clinker)
	drop.position = c + Vector3(4.4, 0.9, 3.6)
	drop.enabled = false
	drop.name = "Drop"
	add_child(drop)
	var sl := WorldProps.body(self, L.ground(c.x + 8.3, c.z + 1.2), 1.1)
	for sx9: float in [-0.35, 0.35]:
		K.beam(sl, Vector3(sx9, -0.2, 0.12), Vector3(sx9 * 0.8, 1.45, -0.05), 0.04)
	K.beam(sl, Vector3(0, -0.1, -0.5), Vector3(0, 1.4, -0.08), 0.035)
	WorldProps.box(sl, Vector3(0.95, 0.85, 0.05), Vector3(0, 0.95, 0.04), K.mat("coals_black"), Vector3(-0.10, 0, 0), true, 0.02)
	for r9 in 4:
		WorldProps.box(sl, Vector3(0.62 - 0.1 * (r9 % 3), 0.03, 0.01), Vector3(0, 1.2 - 0.15 * r9, 0.09 - 0.015 * r9), K.mat("chalk"), Vector3(-0.10, 0, 0), false, 0.0)
	WorldProps.plaque(sl, Vector3(0, 0.95, 0.5), "Read the slate", func() -> String:
		return "THE BATHS\n\nNo boots. No picks. No singing before noon.\nTemperature today, in chalk: \"%s\"" % ("LOVELY" if warm else ("RATHER NICE, ACTUALLY" if int(GameState.flags.get("py_bath", 0)) == 2 else "BRISK. (This has been written over COLD, which has been written over WET.)")), 1.6)


## Where the live clinker lies, up by the Forge's court: PyreRoad puts the prompt there.
func take_clinker() -> void:
	if int(GameState.flags.get("py_bath", 0)) == 2:
		g.say("Clinkers, still glowing, straight out of the crack. You have had one of those. It was a success.")
		return
	if hot > 0.0:
		return
	var first: bool = int(GameState.flags.get("py_bath", 0)) == 0
	hot = CLINKER_TIME
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	_clinker = Node3D.new()
	WorldProps.part(_clinker, K._stone_mesh(3), K.mat("glow"), Vector3.ZERO, Vector3.ONE * 0.13)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.15)
	l.light_energy = 2.0
	l.omni_range = 5.0
	_clinker.add_child(l)
	_clinker.position = Vector3(0.0, 1.02, 0.36)
	ember.add_child(_clinker)
	(get_node("Drop") as Interactable).enabled = true
	Sfx.play("flame", -5.0, 1.3)
	if first:
		g.say("A lump of clinker out of the mountain's own grate, as bright as a lamp. Anybody else would have dropped it.\n---\nFlick: \"It'll be cold in a minute. Literally one minute. Who do we know who wants something HOT?\"")


func _drop_clinker() -> void:
	if hot <= 0.0:
		return
	_lose_clinker()
	var asked: int = int(GameState.flags.get("py_bath", 0))
	GameState.flags["py_bath"] = 2
	Sfx.play("splash", -3.0, 0.8)
	Sfx.play("wisp", -6.0, 0.5)
	FoeKit.puff_in(self, Vector3(L.BATH.x, L.BATH_Y + 0.6, L.BATH.y), Color(0.95, 0.96, 1.0), 60, 4.0, 1.0)
	_bath_steam.visible = true
	_bath_steam.emitting = true
	g.errand("bath", 2, "Something Hot")
	g.say("It goes in with a noise like a very large cat being told no, and the whole bath-house vanishes in steam.\n---\nDilly Farrow, somewhere in it: \"OH. Oh, that's got it. That'll hold till Sunday week, will that. ENOCH! GET YOUR TOWEL!\"%s" % ("" if asked > 0 else "\n---\nDilly Farrow: \"I don't know who you are, and I don't care. You are my favourite.\""))
	GameState.add_sunstones(60)
	GameState.show_message("Dilly pressed 60 SUNSTONES into your hand. They are damp.")
	GameState.save_game()


func _lose_clinker() -> void:
	hot = 0.0
	GameState.set_banner("")
	(get_node("Drop") as Interactable).enabled = false
	if _clinker != null and is_instance_valid(_clinker):
		_clinker.queue_free()
	_clinker = null


# ---------------------------------------------------------------- the square

func _square() -> void:
	# the town's own hearth: a ring of stone seats round a great iron basket
	var c := _at(0.0, 6.0)
	var b := WorldProps.body(self, c)
	_part(b, CanyonKit.lathe([[-0.3, 2.1], [0.18, 1.95], [0.30, 1.8], [0.30, 1.35], [0.12, 1.25]], 18), "block")
	WorldProps.cyl(b, 1.95, 0.30)
	_part(b, WorldProps.mesh("py_basket", func() -> Mesh: return CanyonKit.lathe([[0.55, 0.05], [0.55, 0.50], [0.7, 0.72], [1.15, 0.92], [1.2, 0.95], [1.2, 0.88], [0.72, 0.62]], 12)), "iron")
	for k in 4:
		var a: float = TAU * k / 4.0 + 0.4
		K.beam(b, Vector3(cos(a) * 0.8, 0.1, sin(a) * 0.8), Vector3(cos(a) * 0.45, 0.62, sin(a) * 0.45), 0.05, "iron")
	for k2 in 6:
		var a2: float = k2 * 2.4
		K.beam(b, Vector3(cos(a2) * 0.5, 0.95, sin(a2) * 0.5), Vector3(-cos(a2) * 0.35, 1.42 + 0.1 * (k2 % 2), -sin(a2) * 0.3), 0.08, "dead")
	WorldProps.cyl(b, 0.85, 1.25)
	_hearth_fire = _fire(self, c + Vector3(0, 1.05, 0), 1.7, false)
	_hearth_light = OmniLight3D.new()
	_hearth_light.light_color = Color(1.0, 0.6, 0.25)
	_hearth_light.omni_range = 16.0
	_hearth_light.position = c + Vector3(0, 2.6, 0)
	add_child(_hearth_light)
	_hearth_fire.visible = warm
	_hearth_light.light_energy = 3.0 if warm else 0.0
	if not warm:
		var t := HearthTarget.new()
		t.town = self
		t.position = c
		add_child(t)
	for k3 in 5:
		var a3: float = TAU * k3 / 5.0 + 0.3
		var p := c + Vector3(cos(a3), 0, sin(a3)) * 3.7
		var st := WorldProps.body(self, L.ground(p.x, p.z), -a3 + PI * 0.5)
		WorldProps.box(st, Vector3(1.9, 0.2, 0.55), Vector3(0, 0.46, 0), K.mat("flag"), Vector3(0, 0, 0.01), true, 0.05)
		for sx: float in [-0.7, 0.7]:
			WorldProps.box(st, Vector3(0.36, 0.5, 0.46), Vector3(sx, 0.18, 0), K.mat("block"), Vector3.ZERO, false, 0.05)
	WorldProps.plaque(self, c + Vector3(0, 1.2, 0), "Look at the town hearth", func() -> String:
		if warm:
			return "The town's own fire, back in the town's own grate. There is a chair pulled up to it with a cushion on it and a note: ENOCH'S. DON'T."
		return "An iron basket as wide as a cart, laid ready with good dry wood. It has been laid ready since the autumn.\n\nThe stones round it are so cold that they hurt.", 2.9)
	# lamps, benches, tubs, things people have put down
	for e: Array in [[-9.5, 9.0, 0.4], [9.0, 0.5, 2.6], [15.0, 14.5, -0.6], [33.0, 7.5, 3.0], [45.0, 9.0, 0.4], [-21.0, 11.5, 0.0], [-42.5, 9.5, 0.9], [-9.0, 17.0, 1.7], [51.0, 17.5, 2.4], [-31.5, 7.0, 2.8]]:
		K.lamp(g, e[0], e[1], e[2])
	WorldProps.crates(self, 33.2, -1.5, 3)
	WorldProps.crates(self, -20.5, 16.5, 2)
	WorldProps.barrel(self, 12.8, -8.4)
	WorldProps.cart(self, 46.0, 1.5, 0.9)
	WorldProps.bench(self, -44.0, 12.5, PI - 0.3)
	# the tramway: tubs came up the shaft and went across the square to the lift
	var rail := PackedVector3Array()
	var ctl: Array[Vector3] = [Vector3(-32.6, 0, 13.2), Vector3(-25, 0, 13.6), Vector3(-14, 0, 14.6), Vector3(-3, 0, 14.2), Vector3(4.8, 0, 11.0), Vector3(6.6, 0, 4.0), Vector3(4.6, 0, -3.0), Vector3(-1.0, 0, -7.2), Vector3(-4.0, 0, -10.6)]
	for q0 in L.smooth(ctl, 0.85):
		rail.append(L.ground(q0.x, q0.z) - Vector3(0, 0.05, 0))
	K.track(self, rail)
	K.tub(self, L.ground(-19.2, 14.1) + Vector3(0, 0.08, 0), PI * 0.5 - 0.09, true)
	K.tub(self, L.ground(-17.2, 14.3) + Vector3(0, 0.08, 0), PI * 0.5 - 0.09, false)
	# little yards: a low wall, a gap for a gate, and something being grown in the teeth of it
	for y: Array in [[Vector2(-32.2, 3.9), Vector2(-31.8, 7.4), Vector2(-26.0, 8.6)], [Vector2(4.8, -5.4), Vector2(5.0, -3.6), Vector2(8.0, -3.4)], [Vector2(12.2, -6.6), Vector2(12.6, -4.6), Vector2(16.4, -4.4)], [Vector2(41.8, 13.6), Vector2(45.0, 12.2), Vector2(49.0, 14.0)], [Vector2(18.0, 20.6), Vector2(20.0, 19.4), Vector2(25.6, 20.2)], [Vector2(-54.8, 18.0), Vector2(-52.4, 16.6), Vector2(-47.6, 17.4)], [Vector2(29.0, 20.4), Vector2(33.4, 18.6), Vector2(36.6, 20.8)]]:
		var pl: Array = KeepKit.along(g, y, 0.4)
		var yb := WorldProps.body(self, Vector3.ZERO)
		KeepKit.stand(yb, KeepKit.panel(pl[0], pl[1], KeepKit.crest(0.95, 0.07, (y[0] as Vector2).x), 0.38, [], 0.06, 0.08), K.mat("wall"))
	for pl2: Array in [[-29.0, 5.6, 0.35], [46.0, 14.6, 0.5], [22.6, 21.4, 0.1], [-50.5, 18.8, -0.1]]:
		var patch := WorldProps.body(self, _at(pl2[0], pl2[1]), pl2[2])
		for r in 3:
			WorldProps.box(patch, Vector3(2.6, 0.22, 0.42), Vector3(0, 0.03, (r - 1) * 0.72), K.mat("soil"), Vector3.ZERO, false, 0.08)
			for k0 in 6:
				if (k0 + r) % 4 == 3 and not warm:
					continue
				_part(patch, WorldProps.mesh("py_cabbage", func() -> Mesh: return MeshKit.blob(33, 0.30, 2.6, 0.5)), "tile_green" if not warm else "pine", Vector3(-1.1 + k0 * 0.44, 0.20, (r - 1) * 0.72), Vector3(0.15, 0.11, 0.15) * (1.0 if not warm else 1.35), Vector3(0, k0, 0))
	# pit-props, stacked; coal, what there is of it; a pump
	for st0: Array in [[13.5, 2.6, 0.5], [30.0, 2.8, 1.4], [-20.5, 9.8, 1.7]]:
		var sb := WorldProps.body(self, _at(st0[0], st0[1]), st0[2])
		for r2 in 4:
			for k1 in 5 - r2:
				var x1: float = (k1 - (4 - r2) * 0.5) * 0.34
				K.beam(sb, Vector3(x1, 0.17 + r2 * 0.29, -1.5 - 0.1 * K.rnd(k1 + r2)), Vector3(x1, 0.17 + r2 * 0.29, 1.5 + 0.1 * K.rnd(k1 * 3.0)), 0.165, "bark" if (k1 + r2) % 3 else "timber")
		WorldProps.collider(sb, Vector3(1.7, 1.1, 3.0), Vector3(0, 0.55, 0))
	var coal := WorldProps.body(self, _at(-40.4, 14.6))
	_part(coal, MeshKit.blob(19, 0.28, 2.8, 0.7), "coals_black", Vector3.ZERO, Vector3(1.6, 0.85, 1.3))
	Outdoor.dome_collider(coal, 1.35, 0.8)
	var pump := WorldProps.body(self, _at(10.6, 8.6), -2.2)
	WorldProps.box(pump, Vector3(1.9, 0.5, 0.8), Vector3(0, 0.22, 0.75), K.mat("block"), Vector3.ZERO, true, 0.06)
	WorldProps.box(pump, Vector3(1.5, 0.05, 0.45), Vector3(0, 0.46, 0.75), K.mat("ice") if not warm else K.mat("tile_blue"), Vector3.ZERO, false, 0.0)
	_part(pump, MeshKit.column([[-0.1, 0.17, 0.17], [1.35, 0.14, 0.14], [1.4, 0.19, 0.19], [1.55, 0.10, 0.10], [1.72, 0.03, 0.03]], 10), "iron")
	_part(pump, MeshKit.tube(PackedVector3Array([Vector3(0, 1.05, 0.1), Vector3(0, 1.1, 0.42), Vector3(0, 0.92, 0.55)]), [0.06, 0.055, 0.05], 8), "iron")
	_part(pump, MeshKit.tube(PackedVector3Array([Vector3(0, 1.45, -0.1), Vector3(0, 1.55, -0.45), Vector3(0, 0.9, -0.72)]), [0.03, 0.03, 0.035], 6), "iron")
	WorldProps.cyl(pump, 0.2, 1.6)
	WorldProps.plaque(pump, Vector3(0, 1.0, 0.9), "Try the pump", "It gives a long iron groan, and one icicle." if not warm else "Warm water. WARM water, out of a pump, in the street. A small boy has written HOT on it, with an arrow.", 1.7)
	# somebody's washing, right under the second divide
	WorldProps.laundry(self, Vector2(-42.5, -9.2), Vector2(-33.6, -8.6))
	# Otho's bed of leeks, in three yards of somebody else's launder
	var bed := WorldProps.body(self, _at(-22.8, 4.2), 0.35)
	_trough_show = Node3D.new()
	_trough_show.set_meta("nobake", true)              # (it comes and goes: it must not be merged into what stays)
	bed.add_child(_trough_show)
	WorldProps.box(_trough_show, Vector3(3.15, 0.07, 0.95), Vector3(0, 0.28, 0), K.mat("grey_timber"), Vector3.ZERO, false, 0.02)
	for sz: float in [-1.0, 1.0]:
		for y: float in [0.42, 0.66]:
			WorldProps.box(_trough_show, Vector3(3.15, 0.24, 0.06), Vector3(0, y, sz * 0.46), K.mat("grey_timber" if y < 0.5 else "timber"), Vector3.ZERO, false, 0.02)
	for sx2: float in [-1.1, 1.1]:
		WorldProps.box(bed, Vector3(0.3, 0.28, 1.0), Vector3(sx2, 0.1, 0), K.mat("block"), Vector3.ZERO, false, 0.05)
	WorldProps.box(bed, Vector3(3.05, 0.42, 0.85), Vector3(0, 0.45, 0), K.mat("soil"), Vector3.ZERO, false, 0.05)
	WorldProps.collider(bed, Vector3(3.2, 0.78, 1.0), Vector3(0, 0.39, 0))
	var leek: Mesh = WorldProps.mesh("py_leek", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.05, 0), Vector3(0, 0.12, 0)]), [0.032, 0.032, 0.034], 6), 0, Transform3D.IDENTITY)
		for k in 6:
			var s: float = 1.0 if k % 2 == 0 else -1.0
			var tip := Vector3(s * (0.10 + 0.035 * k), 0.50 - 0.045 * k, 0.03 * sin(k * 2.0))
			st.append_from(MeshKit.tube(MeshKit.bezier(Vector3(0, 0.08, 0), Vector3(s * 0.02, 0.24, 0), tip * 0.8 + Vector3(0, 0.05, 0), tip, 5), [Vector2(0.012, 0.030), Vector2(0.010, 0.034), Vector2(0.008, 0.032), Vector2(0.006, 0.026), Vector2(0.005, 0.016), Vector2(0.002, 0.003)], 5), 0, Transform3D.IDENTITY)
		return st.commit())
	for k4 in 14:
		_part(bed, leek, "leek", Vector3(-1.3 + (k4 % 7) * 0.43, 0.62, -0.2 + 0.4 * (k4 / 7)), Vector3.ONE * (0.9 + 0.35 * K.rnd(k4)), Vector3(0, k4 * 1.1, 0.06 * sin(k4)))
	_trough_show.visible = int(GameState.flags.get("py_trough", 0)) == 0 and not PyreWater.running()
	WorldProps.plaque(bed, Vector3(0, 0.8, 0.9), "Look at the leeks", func() -> String:
		if _trough_show.visible:
			return "Prize leeks, in a long wooden trough. It is very good wood: old oak, tarred at the joints.\n---\nYou have a feeling you have recently seen a gap exactly this long."
		return "Prize leeks, in a heap of earth with string round it. They look as if they have been through something.", 1.6)
	# the arch over the road where it comes in
	var ar := WorldProps.body(self, _at(53.5, 12.4), PI * 0.5 + 0.12)
	for sx3: float in [-1.0, 1.0]:
		K.baulk(ar, Vector3(sx3 * 3.1, -0.5, 0), Vector3(sx3 * 3.0, 4.3, 0.001), 0.3, 0.3, "timber", true)
		K.beam(ar, Vector3(sx3 * 3.0, 3.1, 0), Vector3(sx3 * 1.9, 4.2, 0), 0.11)
		WorldProps.box(ar, Vector3(0.9, 0.8, 0.9), Vector3(sx3 * 3.1, 0.15, 0), K.mat("block"), Vector3.ZERO, true, 0.06)
	K.baulk(ar, Vector3(-3.7, 4.35, 0), Vector3(3.7, 4.42, 0), 0.26, 0.3)
	WorldProps.box(ar, Vector3(4.2, 0.85, 0.1), Vector3(0, 5.0, 0), K.mat("grey_timber"), Vector3(0, 0, 0.02), false, 0.03)
	for s2: float in [-1.0, 1.0]:
		var lb := Label3D.new()
		lb.text = "CINDERFORD"
		lb.font_size = 96
		lb.pixel_size = 0.0058
		lb.outline_size = 0
		lb.modulate = Color(0.16, 0.10, 0.08)
		lb.position = Vector3(0, 5.0, s2 * 0.07)
		lb.rotation = Vector3(0, 0.0 if s2 > 0.0 else PI, 0.02 * s2)
		ar.add_child(lb)
	if warm:
		# flags across the square; nobody will admit whose idea it was
		var cl := CanyonKit.Cloth.new()
		for e2: Array in [[Vector3(-9.5, 38.5, 9.0), Vector3(9.0, 38.5, 0.5)], [Vector3(9.0, 38.5, 0.5), Vector3(15.0, 38.5, 14.5)], [Vector3(-9.5, 38.5, 9.0), Vector3(-9.0, 38.5, 17.0)]]:
			K.rope(self, e2[0], e2[1], 0.5, 0.014, "rope")
			for k5 in 12:
				var f: float = (k5 + 0.5) / 12.0
				var q: Vector3 = (e2[0] as Vector3).lerp(e2[1], f) - Vector3(0, sin(f * PI) * 0.5, 0)
				var d: Vector3 = ((e2[1] as Vector3) - (e2[0] as Vector3)).normalized() * 0.17
				cl.tri(q - d, q + d, q - Vector3(0, 0.42, 0), CanyonKit.DYES[k5 % 6], 1.0)
		CanyonKit.hang(self, cl, "cloth")


## The cold hearth in the square takes fire from anybody, and cannot keep it.
class HearthTarget extends Node3D:
	var town: PyreTown

	func _init() -> void:
		add_to_group("flare_target")

	func on_flare(at: Vector3) -> void:
		if at.distance_to(global_position + Vector3(0, 0.9, 0)) < 2.6:
			town.flare_up()


func flare_up() -> void:
	if warm or _hearth_t > 0.0:
		return
	_hearth_t = 9.0
	_hearth_fire.visible = true
	_hearth_light.light_energy = 3.0
	Sfx.play("flame", -3.0)
	if not GameState.flag("py_said_hearth"):
		GameState.flags["py_said_hearth"] = true
		get_tree().create_timer(5.0).timeout.connect(func() -> void: g.say("It takes. It burns up tall and yellow, and for a moment everybody in the square has a shadow. Then it looks at how much cold there is, and gives up.\n---\nOld Enoch: \"Nice try. It's not the fire that's wrong, it's the FLOOR.\""))


# ---------------------------------------------------------------- the pit-head

## Two leaning legs, two straight ones, and a wheel in the sky: Number Two. Beside it the engine that used to turn it.
func _pithead() -> void:
	var c := _at(-34.5, 17.0)
	var b := WorldProps.body(self, c)
	for sx: float in [-1.0, 1.0]:
		K.baulk(b, Vector3(sx * 1.6, -0.5, -1.5), Vector3(sx * 1.1, 10.2, -0.3), 0.32, 0.32, "timber", true)
		K.baulk(b, Vector3(sx * 1.6, -0.5, 1.5), Vector3(sx * 1.1, 10.2, 0.3), 0.32, 0.32, "timber", true)
		K.baulk(b, Vector3(sx * 1.7, -0.5, 6.0), Vector3(sx * 1.1, 9.6, 0.4), 0.30, 0.30, "timber", true)
		for y: float in [2.7, 5.2, 7.7]:
			var f: float = y / 10.4
			K.baulk(b, Vector3(sx * lerpf(1.6, 1.1, f), y, -lerpf(1.5, 0.3, f)), Vector3(sx * lerpf(1.6, 1.1, f), y, lerpf(1.5, 0.3, f)), 0.16, 0.18)
	for y2: float in [2.7, 5.2, 7.7]:
		var f2: float = y2 / 10.4
		for sz: float in [-1.0, 1.0]:
			K.baulk(b, Vector3(-lerpf(1.6, 1.1, f2), y2, sz * lerpf(1.5, 0.3, f2)), Vector3(lerpf(1.6, 1.1, f2), y2, sz * lerpf(1.5, 0.3, f2)), 0.16, 0.18)
	K.baulk(b, Vector3(-1.5, 10.2, -0.3), Vector3(1.5, 10.2, -0.3), 0.26, 0.26)
	K.baulk(b, Vector3(-1.5, 10.2, 0.3), Vector3(1.5, 10.2, 0.3), 0.26, 0.26)
	var wh := WorldSway.new()
	wh.position = c + Vector3(0, 10.7, 0)
	wh.axis = Vector3.RIGHT
	wh.amount = 0.0
	wh.spin = 0.5 if warm else 0.0
	add_child(wh)
	_part(wh, MeshKit.ring(1.35, 1.35, Vector2(0.09, 0.09), 30, 6), "red_paint", Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI * 0.5))
	for k in 6:
		var a: float = TAU * k / 6.0
		K.beam(wh, Vector3.ZERO, Vector3(0, cos(a), sin(a)) * 1.32, 0.04, "iron")
	_part(wh, MeshKit.column([[-0.3, 0.16, 0.16], [0.3, 0.16, 0.16]], 10), "iron", Vector3.ZERO, Vector3.ONE, Vector3(0, 0, PI * 0.5))
	WorldProps.bake(wh)
	# the shaft: a black square with a rail round it, and the cage standing in the mouth of it
	WorldProps.box(b, Vector3(2.6, 0.10, 2.4), Vector3(0, 0.03, 0), K.mat("dark"), Vector3.ZERO, false, 0.0)
	for sx2: float in [-1.0, 1.0]:
		K.baulk(b, Vector3(sx2 * 1.35, 0.1, -1.3), Vector3(sx2 * 1.35, 0.1, 1.3), 0.22, 0.24)
	K.planking(b, Vector3(0, 0.2, -1.0), Vector3(0, 0.2, 1.0), 2.0, "grey_timber")
	for sx3: float in [-1.0, 1.0]:
		for sz2: float in [-0.95, 0.95]:
			K.beam(b, Vector3(sx3 * 0.98, 0.2, sz2), Vector3(sx3 * 0.98, 2.45, sz2), 0.045, "iron")
		for y3: float in [0.75, 1.3, 1.85, 2.4]:
			K.beam(b, Vector3(sx3 * 0.98, y3, -0.95), Vector3(sx3 * 0.98, y3, 0.95), 0.03, "iron")
	K.rope(b, Vector3(0, 2.4, 0), Vector3(0, 9.5, 0), 0.0, 0.03)
	g.spots["shaft"] = [c + Vector3(0, 0.5, -2.7), PI]
	var down := Interactable.new("Look at the cage", 2.0, func() -> void:
		if GameState.flag("py_shaft"):
			PyreMine.enter_by_shaft = true
			get_tree().call_group("main", "goto", "mine")
		else:
			g.say("The cage for Number Two. It is bolted from below, which is unusual, and there is a notice:\n\nCLOSED ON ACCOUNT OF KNOCKING.\n---\nThe old way in is by the adit, on the road under the town."))
	down.position = Vector3(0, 1.1, -0.9)
	if GameState.flag("py_shaft"):
		down.prompt = "Go down in the cage"
	b.add_child(down)
	# the tally-board: forty hooks, thirty-nine tallies
	var tb := WorldProps.body(self, _at(-30.2, 15.0), -2.5)
	for sx4: float in [-0.95, 0.95]:
		K.beam(tb, Vector3(sx4, -0.3, 0), Vector3(sx4, 2.2, 0), 0.07)
	WorldProps.box(tb, Vector3(2.2, 1.25, 0.08), Vector3(0, 1.45, 0), K.mat("grey_timber"), Vector3.ZERO, true, 0.03)
	_part(tb, WorldProps.roof_mesh(2.5, 0.42, 0.32), "slate", Vector3(0, 2.18, 0.05))
	var disc: Mesh = WorldProps.mesh("py_tally", func() -> Mesh: return MeshKit.column([[-0.012, 0.055, 0.055], [0.012, 0.055, 0.055]], 12))
	for k2 in 40:
		var p := Vector3(-0.9 + (k2 % 10) * 0.2, 1.86 - (k2 / 10) * 0.27, 0.06)
		_part(tb, WorldProps.ball(), "iron", p, Vector3(0.012, 0.012, 0.03))
		if k2 != 16:
			_part(tb, disc, "brass", p + Vector3(0, -0.06, 0.015), Vector3.ONE, Vector3(PI * 0.5, 0, 0.1 * sin(k2 * 3.0)))
	_tally = Node3D.new()
	_tally.set_meta("nobake", true)              # (it comes and goes: it must not be merged into what stays)
	tb.add_child(_tally)
	_part(_tally, disc, "brass", Vector3(-0.9 + 6 * 0.2, 1.86 - 0.27 - 0.06, 0.075), Vector3.ONE * 1.05, Vector3(PI * 0.5, 0, 0))
	_tally.visible = int(GameState.flags.get("py_tally", 0)) == 3
	WorldProps.plaque(tb, Vector3(0, 1.3, 0.8), "Look at the tally-board", func() -> String:
		match int(GameState.flags.get("py_tally", 0)):
			2:
				return hang_tally()
			3:
				return "Forty hooks, forty brass tallies. Everybody is up."
		return "TAKE YOUR TALLY DOWN WITH YOU. HANG IT UP WHEN YOU COME OUT.\n\nForty hooks. Thirty-nine brass tallies. The empty hook is Number 17.", 1.8)
	g.spots["tallies"] = [L.ground(-31.1, 13.7) + Vector3(0, 0.1, 0), 0.65]
	# the engine: a boiler on brick, a tall stack, a dial that says nothing
	var e := WorldProps.body(self, _at(-43.5, 19.5), 0.12)
	for x: float in [-1.7, 0.0, 1.7]:
		WorldProps.box(e, Vector3(0.7, 1.0, 2.3), Vector3(x, 0.4, 0), K.mat("block"), Vector3.ZERO, false, 0.05)
	_part(e, MeshKit.tube(PackedVector3Array([Vector3(-2.7, 1.95, 0), Vector3(-2.5, 1.95, 0), Vector3(2.5, 1.95, 0), Vector3(2.7, 1.95, 0)]), [0.85, 1.12, 1.12, 0.85], 20, Vector3.UP), "rust")
	for x2: float in [-1.9, -0.6, 0.7, 1.9]:
		_part(e, MeshKit.ring(1.14, 1.14, Vector2(0.03, 0.07), 26, 5), "iron", Vector3(x2, 1.95, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	WorldProps.collider(e, Vector3(5.4, 3.0, 2.3), Vector3(0, 1.5, 0))
	_part(e, MeshKit.tube(PackedVector3Array([Vector3(-2.2, 2.8, 0), Vector3(-2.22, 6.0, 0.02), Vector3(-2.15, 9.6, 0), Vector3(-2.15, 9.8, 0)]), [0.42, 0.36, 0.33, 0.42], 12), "rust")
	for a4: float in [0.6, 2.7, 4.8]:
		K.rope(e, Vector3(-2.15, 8.6, 0), Vector3(-2.15 + cos(a4) * 4.2, 0.2 if sin(a4) < 0.5 else 0.0, sin(a4) * 4.0), 0.1, 0.012)
	_part(e, MeshKit.column([[-0.03, 0.26, 0.26], [0.03, 0.26, 0.26]], 18), "brass", Vector3(2.78, 2.1, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	_part(e, MeshKit.column([[0.0, 0.21, 0.21], [0.01, 0.21, 0.21]], 18), "chalk", Vector3(2.81, 2.1, 0), Vector3.ONE, Vector3(0, 0, -PI * 0.5))
	K.beam(e, Vector3(2.83, 2.1, 0), Vector3(2.83, 2.1 + (0.13 if warm else -0.12), 0.10), 0.012, "dark")
	if warm:
		K.smoke(e, Vector3(-2.15, 9.9, 0), 2.6, Color(0.42, 0.39, 0.40, 0.55), 1.7, 16, 7.0)
	WorldProps.plaque(e, Vector3(2.9, 1.2, 0.9), "Look at the engine", func() -> String:
		return "Steam, up to the red line, and somebody has oiled everything that can be oiled and polished everything that cannot." if warm else "A steam-engine. It ran off the mountain: a pipe goes straight down into the rock, and heat came up it for nothing, for sixty years. The needle is lying on its back.\n\nUnder the dial, in chalk: SORRY.", 1.9)


# ---------------------------------------------------------------- the edge

func _rim() -> void:
	# a drystone wall along the drop, with gaps where people like to sit
	for run: Array in [[Vector2(-45.5, 27.2), Vector2(-36, 26.5), Vector2(-24, 25.4)], [Vector2(12.5, 29.3), Vector2(17, 29.6)], [Vector2(36, 28.4), Vector2(43, 26.6), Vector2(50.5, 22.8)], [Vector2(-67, 25.5), Vector2(-58, 27.4)]]:
		var pl: Array = KeepKit.along(g, run, 0.5)
		var b := WorldProps.body(self, Vector3.ZERO)
		KeepKit.stand(b, KeepKit.panel(pl[0], pl[1], KeepKit.crest(1.45, 0.10, (run[0] as Vector2).x), 0.55, [], 0.08, 0.12), K.mat("wall"))
	WorldProps.bench(self, 40.0, 24.6, 0.25)
	WorldProps.plaque(self, _at(40.0, 25.4) + Vector3(0, 1.1, 0), "Look over the wall", "The whole of Sunreach Field, with the road drawn on it like something a child has done with a stick. There is the stone circle. There is the lake. And away in the west, very small, one tree that is bigger than it ought to be.\n---\nFlick: \"I can see our house! I can see our house from HERE!\"\n---\nFlick: \"...There's a dark bit under it. That'll be the shade.\"", 1.7)


# ---------------------------------------------------------------- who lives here

func _person(id: String, x: float, z: float, yaw: float, look: Dictionary, lines: Array, routine: Array = []) -> Villager:
	var v := Villager.new(look, lines)
	v.position = L.ground(x, z)
	v.rotation.y = yaw
	v.routine = routine
	g.add_child(v)
	folk[id] = v
	g.spots[id] = [L.ground(x, z), yaw]
	return v


func _people() -> void:
	var W := "ashform"
	var marta := _person("marta", 0.6, -6.6, 0.1, {"robe": Color(0.56, 0.24, 0.16), "hair": Color(0.30, 0.22, 0.18), "hat": "cap", "scale": 1.08}, [
		Villager.by_story([
			[W, "Marta Gudge: \"Steam AND water. I've two ways of working it and I don't know which to be proud of. Up or down? Go on, have a go for nothing.\""],
			["flag:py_wheel", "Marta Gudge: \"Up you go, then. Left at the top, mind the vents - they breathe IN before they breathe OUT - and if you hear pebbles, don't look up. MOVE.\""],
			["", "Marta Gudge: \"Tarn, shelf, wheel. It's only water. My gran used to say you don't drive it, you walk it home.\""]])])
	marta.lead = _marta
	_person("otho", -22.4, 6.6, 2.4, {"robe": Color(0.34, 0.44, 0.26), "hair": Color(0.72, 0.70, 0.66), "beard": true, "hat": "straw"}, [
		Villager.by_story([
			[W, "Otho Peck: \"Warm soil! In WINTER! They've gone in at a hundred leeks and I believe they're coming up as something else. I'm not stopping them.\""],
			["", "Otho Peck: \"You can't hurry a leek.\""]]),
		"Otho Peck: \"People ask me why I don't grow something else. And I say, 'Else than what?'\""], [[0.0, Vector2(-22.4, 6.6)]])
	(folk["otho"] as Villager).lead = _otho
	var dilly := _person("dilly", -43.2, 5.6, 1.1, {"robe": Color(0.30, 0.50, 0.56), "hair": Color(0.76, 0.40, 0.20), "apron": true}, [
		Villager.by_story([
			[W, "Dilly Farrow: \"Hot! And cold, if you ask for cold! And NOBODY'S asking for cold! Get in, get in, there's room for a small horse.\""],
			["q:bath=2", "Dilly Farrow: \"Get in while it lasts! Enoch's been in since you left. He's gone all pleated.\""],
			["", "Dilly Farrow: \"It's a bath-house. It's got a bath in it. That's as much as I can promise.\""]]),
		"Dilly Farrow: \"You can swim in it, if you don't mind an audience. It's deeper than it looks. Most things are.\""])
	dilly.lead = _dilly
	_person("cuthbert", 40.4, -1.8, -0.2, {"robe": Color(0.62, 0.50, 0.28), "hair": Color(0.20, 0.16, 0.14), "apron": true, "scale": 1.05}, [
		func() -> String:
			open_shop()
			return ""], [[0.0, Vector2(40.4, -1.8)]]).prompt("See what Cuthbert sells")
	_person("winnow", 22.6, -1.4, 0.2, {"robe": Color(0.48, 0.28, 0.42), "hair": Color(0.86, 0.84, 0.80), "apron": true, "scale": 0.96}, [
		Villager.by_story([
			[W, "Mrs Winnow: \"Every hearth in the town's lit and they STILL all come and sit round mine. I've had to buy chairs.\""],
			["night", "Mrs Winnow: \"There's the settle in the porch, love, and the fire. No charge. I'd not charge anybody for a fire, this winter.\""],
			["", "Mrs Winnow: \"The Warm Hearth. It's the last one, too, so we take it in turns to mind it. Lie down a bit, if you like. You look as if you've walked up.\""]]),
		"Mrs Winnow: \"There was a guest here in my great-gran's day who paid in horseshoes. Red-headed girl, arms like a carter. She'd come down from the top of an evening, black as your boot, eat a whole pie, and go back up. She never signed the book. She drew a little anvil.\"\n---\nFlick: \"A WHOLE pie. Well, that's never - no. No, go on.\""])
	var enoch := _person("enoch", 3.3, 8.2, -2.4, {"robe": Color(0.36, 0.34, 0.40), "hair": Color(0.90, 0.88, 0.85), "beard": true, "staff": false, "scale": 0.94}, [
		Villager.by_story([
			[W, "Old Enoch: \"I put my hand on the ground this morning, same as every morning. Nine years it's been like touching a fish. And this morning it was like touching a DOG.\""],
			["", "Old Enoch: \"The Forge went out before my gran's day. Everybody knows that. But a mountain's like a brick, it holds its heat. We've been living off the last of it, all this time, and thinking it was ours. This winter it ran out.\""]]),
		"Old Enoch: \"There was a smith. She lit it from where she stood, they say, and when she'd done she put it out, hung her apron on a nail, and walked down through the town with her hair all down her back like the inside of an oven. Said good evening to my gran's gran. Never seen again.\"\n---\nOld Enoch: \"Well. I say never.\"",
		"Old Enoch: \"What did she put it out FOR, is what I'd ask. You don't bank a fire like that because you're tired of it. You do it because there's something you don't want let out.\""], [[0.0, Vector2(3.3, 8.2)]])
	enoch.lead = _enoch
	_person("rhoda", -36.6, -5.6, 2.9, {"robe": Color(0.70, 0.62, 0.52), "hair": Color(0.44, 0.26, 0.16), "basket": true}, [
		Villager.by_story([
			[W, "Rhoda: \"Dry in ten minutes! I hang it up at one end and take it down at the other! I've washed things that weren't even MINE!\""],
			["flag:py_board2", "Rhoda: \"It's stopped raining on my sheets. Thank you. I don't know what you did. I know it was you.\""],
			["flag:py_gate&flag:py_board1", "Rhoda: \"There is a RIVER in my YARD. There was not a river in my yard this morning. I'd remember.\""],
			["", "Rhoda: \"They freeze. Look. That's my husband's good shirt. You could knock on a door with it.\""]])])
	_person("silas", -9.0, 11.0, 0.6, {"robe": Color(0.24, 0.30, 0.42), "hair": Color(0.60, 0.44, 0.24), "staff": true, "hat": "hood"}, [
		Villager.by_story([
			["night", "Silas Grice: \"Ten lamps. I light them, I put them out. I used to do the ones on the top road and all, but they kept getting knocked on the head.\""],
			[W, "Silas Grice: \"I can put my hand on the glass and not leave any of it behind. That's what I call spring.\""],
			["", "Silas Grice: \"The top road's all right if you listen to it. A vent goes quiet, then it mutters, then it ROARS. Cross on the quiet. It's the same with my wife's mother.\""]]),
		"Silas Grice: \"If you're ever up there with something hot in your hands and no time to be sensible: there's a gully by the Forge's yard. The Ash Run. My brother went down it on a tray. He's fine. He's married.\""],
		[[0.0, Vector2(-9.0, 13.0)], [6.0, Vector2(-9.0, 11.0)], [9.0, Vector2(14.0, 10.5)], [13.0, Vector2(30.0, 10.0)], [17.0, Vector2(14.0, 10.5)], [19.0, Vector2(-8.0, 11.0)]])
	var perkin := _person("perkin", 7.0, 12.0, 0.0, {"robe": Color(0.82, 0.48, 0.18), "hair": Color(0.24, 0.15, 0.10), "scale": 0.68, "hat": "cap"}, [
		Villager.by_story([
			[W, "Perkin: \"I'm not wearing a coat! I'm not wearing a coat! I'm not wearing a coat!\""],
			["flag:py_mole", "Perkin: \"Was it REALLY a mole? Was it THIS big? Was it THIS big? Did you say sorry?\""],
			["", "Perkin: \"There's something in Number Two that knocks. Enoch says it's the props settling. Props don't STOP when you shout at them.\""]]),
		"Perkin: \"If you see blue air down the mine you've not to light it. If you're standing in it. If you're NOT standing in it, it's BRILLIANT.\""],
		[[0.0, Vector2(7.0, 12.0)], [7.0, Vector2(6.0, 14.0)], [12.0, Vector2(24.0, 13.0)], [16.0, Vector2(6.0, 14.0)]])
	perkin.wander_radius = 3.2
	perkin.indoors_at_night = true


func _marta() -> String:
	if GameState.flag("py_met") or PyreWater.running():
		GameState.flags["py_met"] = true
		return "" if PyreWater.running() or not GameState.flag("py_gate") else "Marta Gudge: \"%s\"" % _marta_knows()
	GameState.flags["py_met"] = true
	g.goal.call_deferred()
	return "Marta Gudge: \"You want to go UP? Everybody's trying to get DOWN. Well, that's the lift, there, and it's not going, because it runs on steam, and the steam ran on the mountain, and the mountain's gone out from under us like a rug.\"\n\nShe looks at the great wheel for a while, and then at you.\n\nMarta Gudge: \"There's the old way. Water. From the tarn, west end, up the goat path; along the Water Shelf there, half-way up the cliff; and over the wheel. Nobody's run it in sixty years. You'd have to walk it home.\""


func _marta_knows() -> String:
	if not PyreWater.board(1):
		return "I can hear it! It's gone in the baths! There's a board up there wants turning - follow it along!"
	if not PyreWater.board(2):
		return "It's in Rhoda's yard now. Same again: there's a second board, further along the shelf."
	if not PyreWater.fitted():
		return "Three yards gone? 'O.P.'? There's only one O.P. in this town, and he's a very keen gardener." if int(GameState.flags.get("py_trough", 0)) == 0 else "You've got it off him! Up you go and drop it in the gap."
	return "It's at the spout. It's all ice, spout and wheel both. You walk along in the launder for the one, and there's two great lumps down here at the bottom for the rest."


func _otho() -> String:
	if PyreWater.running() or int(GameState.flags.get("py_trough", 0)) != 0:
		return ""
	if not (g.water_.strips["m3"] as PyreWater.Strip).full() and not GameState.flag("py_gate"):
		return "Otho Peck: \"Leeks. Prize leeks. It's the bed that does it. Lovely bit of oak, that. I found it. Up on the shelf. In between two other bits.\""
	_trough_show.visible = false
	g.water_.has_trough()
	Sfx.play("pickup", -5.0, 0.7)
	return "Otho Peck: \"What, THIS? I only borrowed it. I left a note. ...Forty years ago. Is it for the WHEEL?\"\n\nHe looks at the leeks. He looks at the wheel. He tips the whole bed out on the ground, in one go, with his eyes shut.\n\nOtho Peck: \"Take it. TAKE it. Before I look.\"\n\nYou were given THREE YARDS OF LAUNDER. It is heavier than you, and smells of dinner."


func _dilly() -> String:
	var s: int = int(GameState.flags.get("py_bath", 0))
	if s == 0:
		GameState.flags["py_bath"] = 1
		g.errand("bath", 1, "Something Hot")
		if warm:
			return "Dilly Farrow: \"You wouldn't think I'd a care in the world, would you, with all this steam. But there's folk like it HOT. Enoch says it's 'tepid'. I'd like to put one good live clinker in there and hear him say tepid then.\n\nThey lie about up by the Forge's yard, still glowing. You'd have about a minute before it went dull. Sixty sunstones, if you can do it.\""
		return "Dilly Farrow: \"It was a HOT spring. That was the whole idea of it. Now it's a spring. I've people sat in there in their coats.\n\nThere's clinkers still alight, right up at the top by the Forge's yard. One of those in the bottom would do it for a fortnight. But you'd have about a minute before it went cold on you, and it's twenty minutes by the road. Sixty sunstones, if you can think of a quicker way.\""
	if s == 1 and hot > 0.0:
		return "Dilly Farrow: \"IS THAT - don't stand there showing it to me, put it IN! PUT IT IN!\""
	if s == 1:
		return "Dilly Farrow: \"A live clinker, from the top, inside a minute. I know. I know how it sounds. The Grice boy came down the Ash Run on a tray in under a quarter of that, but he wasn't carrying anything. Except the tray.\""
	return ""


func _enoch() -> String:
	match int(GameState.flags.get("py_tally", 0)):
		0:
			if not GameState.flag("py_met") and not warm:
				return ""
			GameState.flags["py_tally"] = 1
			g.errand("tally", 1, "Number Seventeen")
			return "Old Enoch: \"You're a goer-about. I can tell by the boots. Do something for me. See the board, by the pit-head? Forty hooks. You take your tally down with you and hang it up when you come out, and nobody's off shift till the board's full.\n\nIt's one short. Number Seventeen. That's my brother Amos. He came up by the wrong road in the dark, in a hurry to be married, and left his tally on a nail down there with his dinner. Forty-four years ago. Officially he's still on overtime.\""
		1:
			return "Old Enoch: \"Number Seventeen. It'll be on a nail, somewhere down in Number Two, wherever it was he sat for his dinner. In by the adit, on the road below the town. Take a light. But not into the blue air.\""
		2:
			return "Old Enoch: \"Is that - let me see that. Seventeen. Well, I'm not going to touch it. YOU go and hang it up. On its hook. I'll watch from here.\""
	return "Old Enoch: \"I've written to him. 'Dear Amos, you can knock off now.'\""


func hang_tally() -> String:
	GameState.flags["py_tally"] = 3
	_tally.visible = true
	Sfx.play("ring", -4.0, 1.3)
	g.errand("tally", 2, "Number Seventeen")
	get_tree().create_timer(0.1).timeout.connect(func() -> void:
		GameState.add_shard()
		GameState.save_game())
	return "You hang Number Seventeen on its hook. It swings for a bit, and stops.\n---\nBehind you, by the hearth, an old man takes off his hat. Then he puts it on again, because it is cold, and comes over and gives you something out of his waistcoat that he says he has been keeping for whoever it was." if not warm else "You hang Number Seventeen on its hook. It swings for a bit, and stops.\n---\nBehind you, by the hearth, an old man takes off his hat, and comes over, and gives you something out of his waistcoat that he says he has been keeping for whoever it was."


func _process(delta: float) -> void:
	if _hearth_t > 0.0:
		_hearth_t -= delta
		_hearth_light.light_energy = 3.0 * clampf(_hearth_t / 3.0, 0.0, 1.0)
		_hearth_fire.scale = Vector3.ONE * clampf(_hearth_t / 3.0, 0.05, 1.0)
		if _hearth_t <= 0.0:
			_hearth_fire.visible = false
	if hot > 0.0:
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		if GameState.message_text == "":
			hot -= delta
		GameState.set_banner("The clinker is hot: %d" % ceili(hot))
		var in_bath: bool = ember != null and ember.swimming and Vector2(ember.global_position.x, ember.global_position.z).distance_to(L.BATH) < L.BATH_R + 1.0
		if in_bath:
			_drop_clinker()
		elif hot <= 0.0 or (ember != null and ember.swimming):
			_lose_clinker()
			Sfx.play("pop", -6.0, 0.6)
			g.say("The clinker ticks twice and goes grey. It is a stone now. It was always a stone, really.\n---\nFlick: \"There's plenty more up there. It's the getting DOWN that wants thinking about.\"")


func _exit_tree() -> void:
	if hot > 0.0:
		GameState.set_banner("")
		if _clinker != null and is_instance_valid(_clinker):
			_clinker.queue_free()
