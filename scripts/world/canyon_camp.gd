class_name CanyonCamp
extends Node3D
## The wind-people's camp, on the wide ledge over the Kettle: six of them, a fire, a great many kites, a hammock, a shop
## of sorts, and more instruments than anybody asked for.
##   Hettie   minds the fire and knows about the Kettle          Gil     sews, and sells
##   Barney   measures the wind (errand: three readings)         Nance   weaves sailcloth
##   Sukie    flies kites; has lost the oldest one (errand: it is up on the rim, and wants the updraft)
##   Old Fenn remembers things that happened to somebody else

const L := preload("res://scripts/world/canyon_land.gd")
const K := preload("res://scripts/world/canyon_kit.gd")
const SHARD_PRICE := 70
const TELL_PRICE := 40
const READING_PAY := 60
const READINGS: Dictionary = {"garden": ["garden", 3], "slot": ["slot", 0], "perch": ["perch", 9]}

var g: Node3D                       # Canyon
var folk: Dictionary = {}
var kites: Array[WorldSway] = []
var tells: Array = []               # [node, Callable: is it still to be found?]
var _up := 1.0                      # are the kites flying?
var _kite_base: Array[Basis] = []
var _old_kite: Node3D
var _tell_t := 0.0
var _vane: WorldSway
var _stall: StaticBody3D
var _greeted := 0


func _init(canyon: Node3D) -> void:
	g = canyon
	name = "CanyonCamp"
	_fire()
	_tents()
	_shop()
	_loom()
	_barney()
	_hammock()
	_kites()
	_wall_paintings()
	_people()
	_cups()
	_old()
	if GameState.flag("cn_bought_tell"):
		_tell_tales()


## A place on the camp's ledge: how far along (z), how far back from the lip (0..1).
static func at(z: float, t: float) -> Vector3:
	return L.bench(L.WEST, 0, z, t)


func _errand(id: String, state: int, title: String) -> void:
	if GameState.QUESTS.has(id):
		GameState.set_quest(id, state)
		return
	GameState.flags["q_" + id] = state
	GameState.toast(("New errand: " if state == 1 else "Errand done: ") + title)
	if state == 2:
		Sfx.play("quest", -8.0)


# ---------------------------------------------------------------- the place

func _fire() -> void:
	var p: Vector3 = at(35.0, 0.50)
	g.spots["fire"] = [p, 0.0]
	WorldProps.campfire(g, p.x, p.z)
	var b := WorldProps.body(g, p)
	for k in 3:
		var a: float = TAU * k / 3.0 + 0.4
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.95, -0.1, sin(a) * 0.95), Vector3(cos(a) * 0.1, 1.95, sin(a) * 0.1), Vector3(-cos(a) * 0.08, 2.2, -sin(a) * 0.08)]), [0.045, 0.035, 0.03], 6), WorldProps.mat("dark_wood"))
	K.rope(b, Vector3(0, 1.95, 0), Vector3(0, 1.45, 0), 0.0, 0.018)
	WorldProps.part(b, K.lathe([[0.0, 0.12], [0.07, 0.27], [0.24, 0.32], [0.38, 0.26], [0.42, 0.29], [0.40, 0.24], [0.36, 0.22]], 16), WorldProps.mat("iron"), Vector3(0, 1.0, 0))
	for k2 in 5:
		var a2: float = 0.5 + k2 * 1.15
		var q: Vector3 = p + Vector3(cos(a2), 0, sin(a2)) * 2.3
		if k2 % 2 == 0:
			q.y = g.height_at(q.x, q.z)
			KeepKit.stool(WorldProps.body(g, q), Vector3.ZERO, WorldProps.mat("pale_wood"))
		else:
			_cushion(q, k2)
	for e: Array in [[43.5, 0.36], [31.0, 0.22], [56.0, 0.40], [24.5, 0.72]]:
		_lamp(at(e[0], e[1]))


func _cushion(p: Vector3, k: int) -> void:
	p.y = g.height_at(p.x, p.z)
	var b := WorldProps.body(g, p, k * 1.1)
	WorldProps.part(b, WorldProps.mesh("cn_cushion", func() -> Mesh: return MeshKit.round_box(Vector3(0.72, 0.22, 0.66), 0.10, 0.03, 9)), WorldProps.cloth(K.DYES[k % 5]), Vector3(0, 0.11, 0))


## A pole with a cloth lantern on it.
func _lamp(p: Vector3) -> void:
	var b := WorldProps.body(g, p, p.z)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0.05, 1.6, 0), Vector3(0.16, 2.45, 0), Vector3(0.48, 2.62, 0)]), [0.065, 0.05, 0.04, 0.03], 7), WorldProps.mat("pale_wood"))
	WorldProps.cyl(b, 0.09, 2.3)
	# oiled cloth on five hoops: dark ribs, so that it is a lantern by day and not a blob
	var gem := Mats.toon(Color(0.86, 0.50, 0.24), {"color2": Color(0.98, 0.76, 0.42), "gradient": 1.0, "emission": Color(0.7, 0.3, 0.05), "outline": 0.006, "grain": 0.25, "grain_scale": 14.0})
	WorldProps.part(b, MeshKit.column([[0.0, 0.09, 0.09], [0.05, 0.15, 0.15], [0.20, 0.19, 0.19], [0.36, 0.14, 0.14], [0.41, 0.08, 0.08]], 14), gem, Vector3(0.48, 2.08, 0))
	for k in 6:
		var a: float = TAU * k / 6.0
		var o := Vector3(cos(a), 0, sin(a))
		var rib := PackedVector3Array()
		for e: Array in [[0.0, 0.09], [0.05, 0.155], [0.20, 0.195], [0.36, 0.145], [0.42, 0.08]]:
			rib.append(o * float(e[1]) + Vector3(0.48, 2.08 + float(e[0]), 0))
		WorldProps.part(b, MeshKit.tube(rib, [0.013, 0.013, 0.013, 0.013, 0.013], 4), WorldProps.mat("dark_wood"))
	for cap: Array in [[2.05, 0.10], [2.48, 0.09]]:
		WorldProps.part(b, MeshKit.column([[0.0, cap[1], cap[1]], [0.05, cap[1], cap[1]]], 12), WorldProps.mat("dark_wood"), Vector3(0.48, cap[0], 0))
	K.rope(b, Vector3(0.48, 2.5, 0), Vector3(0.48, 2.63, 0), 0.0, 0.012)
	g.lamp_light(b, Vector3(0.48, 2.3, 0), gem, 9.0)


## Low tents of striped sail stretched over bent ribs, open at one end, their backs to the cliff and the weather.
func _tent(p: Vector3, yaw: float, ln: float, r: float, a: Color, b2: Color) -> void:
	var b := WorldProps.body(g, p, yaw)
	var c := CanyonKit.Cloth.new()
	var ribs := 6
	var prev := PackedVector3Array()
	for i in ribs:
		var f: float = float(i) / (ribs - 1)
		var rr: float = r * (1.0 - 0.42 * f * f) * (1.0 if i > 0 else 1.10)
		var row := PackedVector3Array()
		for k in 13:
			var t: float = PI * k / 12.0
			row.append(Vector3(-cos(t) * rr, pow(sin(t), 0.8) * rr * 1.06, -ln * f + (0.35 * sin(t) if i == 0 else 0.0)))
		if i > 0:
			for k2 in 12:
				var dye: Color = a if k2 % 2 == 0 else b2
				# sagging a little between the ribs
				c.strip(prev[k2], prev[k2 + 1], row[k2], row[k2 + 1], dye, 3, 0.05 * sin((k2 + 0.5) / 12.0 * PI), 0.0, 0.0)
		var fat: Array = []
		for k3 in 13:
			fat.append(0.045)
		WorldProps.part(b, MeshKit.tube(row, fat, 5), WorldProps.mat("pale_wood"))
		prev = row
	for k4 in 12:
		c.tri(prev[k4], prev[k4 + 1], Vector3(0, r * 0.25, -ln - 0.15), a if k4 % 2 == 0 else b2)
	# the flap, tied back
	c.strip(Vector3(-r * 0.98, r * 0.9, 0.30), Vector3(-r * 1.08, 0.12, 0.12), Vector3(-r * 1.42, r * 0.55, 0.75), Vector3(-r * 1.30, 0.10, 0.55), b2, 4, 0.0, 0.0, 0.3)
	K.hang(b, c, "sail")
	for side: float in [-1.0, 1.0]:
		for i2 in 3:
			var z: float = -ln * (0.1 + 0.4 * i2)
			K.rope(b, Vector3(side * r * 0.86, r * 0.62, z), Vector3(side * (r + 0.95), 0.02, z), 0.03, 0.014)
			WorldProps.part(b, MeshKit.column([[-0.1, 0.03, 0.03], [0.22, 0.035, 0.035]], 5), WorldProps.mat("wood"), Vector3(side * (r + 0.97), 0, z), Vector3.ONE, Vector3(0, 0, -side * 0.3))
	WorldProps.collider(b, Vector3(r * 1.75, r * 0.9, ln - 0.5), Vector3(0, r * 0.45, -ln * 0.5 - 0.35))
	WorldProps.part(b, WorldProps.mesh("cn_bedroll", func() -> Mesh: return MeshKit.round_box(Vector3(0.9, 0.24, 1.9), 0.11, 0.05, 12)), WorldProps.cloth(b2.darkened(0.2)), Vector3(0.1, 0.12, -1.0))
	WorldProps.part(b, WorldProps.mesh("cn_mat", func() -> Mesh: return MeshKit.round_box(Vector3(1.7, 0.05, 1.0), 0.02, 0.02, 13)), WorldProps.cloth(a.darkened(0.15)), Vector3(0, 0.03, 0.55))


func _tents() -> void:
	_tent(at(30.0, 0.80), PI * 0.5 + 0.2, 3.4, 1.65, K.DYES[2], K.DYES[0])
	_tent(at(44.5, 0.80), PI * 0.5 - 0.12, 3.2, 1.6, K.DYES[2], K.DYES[3])
	_tent(at(24.0, 0.86), PI * 0.5 - 0.35, 2.6, 1.35, K.DYES[1], K.DYES[0].darkened(0.2))
	for e: Array in [[41.6, 0.88], [47.6, 0.92]]:
		var p: Vector3 = at(e[0], e[1])
		WorldProps.crates(g, p.x, p.z, 3 if float(e[0]) < 45.0 else 2)
	var bp: Vector3 = at(33.0, 0.93)
	WorldProps.barrel(g, bp.x, bp.z)
	for k in 3:
		var pot := Pot.new()
		pot.position = at(21.8 + k * 0.9, 0.55 + 0.12 * k)
		g.add_child(pot)


## Gil's: a plank on two barrels under half a sail, and kites hung wherever there is a nail.
func _shop() -> void:
	var p: Vector3 = at(57.5, 0.62)
	var yaw := PI * 0.5
	g.spots["shop"] = [p, yaw]
	var b := WorldProps.body(g, p, yaw)
	for sx: float in [-1.05, 1.05]:
		WorldProps.part(b, WorldProps.mesh("barrel", func() -> Mesh: return MeshKit.column([[0.0, 0.30, 0.30], [0.4, 0.38, 0.38], [0.8, 0.30, 0.30]], 12)), WorldProps.mat("wood"), Vector3(sx, 0, 0))
		for y: float in [0.16, 0.62]:
			WorldProps.part(b, WorldProps.mesh("cn_hoop", func() -> Mesh: return MeshKit.ring(0.35, 0.35, Vector2(0.025, 0.02), 16)), WorldProps.mat("iron"), Vector3(sx, y, 0))
	for k in 3:
		WorldProps.part(b, WorldProps.mesh("cn_plank%d" % k, func() -> Mesh: return MeshKit.round_box(Vector3(3.1, 0.08, 0.27), 0.03, 0.02, 60 + k)), WorldProps.mat("pale_wood"), Vector3(sin(k * 2.0) * 0.06, 0.85, -0.28 + k * 0.28))
	WorldProps.collider(b, Vector3(3.1, 0.9, 0.85), Vector3(0, 0.45, 0))
	# the awning: a patched half-sail between four poles
	var c := CanyonKit.Cloth.new()
	for k2 in 5:
		var x0: float = -1.9 + k2 * 0.76
		c.strip(Vector3(x0, 2.75 - 0.04 * k2, -1.9), Vector3(x0 + 0.76, 2.72 - 0.04 * k2, -1.9), Vector3(x0, 2.25, 0.95), Vector3(x0 + 0.76, 2.25, 0.95), [K.DYES[2], K.DYES[1], K.DYES[2], K.DYES[0], K.DYES[2]][k2], 5, 0.16, 0.0, 0.5)
		c.strip(Vector3(x0, 2.25, 0.95), Vector3(x0 + 0.76, 2.25, 0.95), Vector3(x0 + 0.1, 1.95, 1.0), Vector3(x0 + 0.66, 1.95, 1.0), [K.DYES[0], K.DYES[2], K.DYES[3], K.DYES[2], K.DYES[1]][k2], 2, 0.0, 0.2, 1.0)
	K.hang(b, c, "sail")
	for e: Array in [[-1.9, -1.9, 2.8], [1.9, -1.9, 2.6], [-1.9, 0.95, 2.3], [1.9, 0.95, 2.3]]:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(e[0], -0.3, e[1]), Vector3(float(e[0]) + 0.03, 1.2, e[1]), Vector3(e[0], e[2], e[1])]), [0.065, 0.055, 0.045], 6), WorldProps.mat("dark_wood"))
		WorldProps.cyl(b, 0.08, 2.2, Vector3(e[0], 0, e[1]))
	# on the counter
	for k3 in 4:
		WorldProps.part(b, WorldProps.mesh("cn_spool", func() -> Mesh: return MeshKit.column([[0.0, 0.11, 0.11], [0.03, 0.11, 0.11], [0.035, 0.07, 0.07], [0.19, 0.07, 0.07], [0.195, 0.11, 0.11], [0.225, 0.11, 0.11]], 12)), WorldProps.cloth(K.DYES[[0, 1, 3, 4][k3]]), Vector3(-1.25 + k3 * 0.27, 0.89, -0.12 + 0.1 * (k3 % 2)))
	WorldProps.part(b, MeshKit.round_box(Vector3(0.5, 0.05, 0.36), 0.02), WorldProps.cloth(K.DYES[1]), Vector3(0.35, 0.915, -0.05), Vector3.ONE, Vector3(0, 0.25, 0))
	WorldProps.part(b, MeshKit.round_box(Vector3(0.5, 0.05, 0.36), 0.02), WorldProps.cloth(K.DYES[3]), Vector3(0.38, 0.965, -0.05), Vector3.ONE, Vector3(0, 0.05, 0))
	# kites for sale, hung along the back
	for k4 in 4:
		var h := Node3D.new()
		h.position = Vector3(-1.35 + k4 * 0.9, 1.72 + 0.12 * (k4 % 2), -1.78)
		h.rotation.z = 0.16 * sin(k4 * 2.0)
		b.add_child(h)
		var few := CanyonKit.kite_mesh(0.62, [1, 0, 3, 4][k4])
		var mi := K.hang(h, few, "cloth_still")
		mi.extra_cull_margin = 0.2
		K.kite_frame(h, 0.62)
	K.rope(b, Vector3(-1.9, 2.32, -1.82), Vector3(1.9, 2.28, -1.82), 0.10, 0.02)
	# number nine, on the counter's end
	var nine := Node3D.new()
	nine.position = Vector3(1.15, 1.42, 0.10)
	nine.rotation = Vector3(-0.12, 0, 0)
	b.add_child(nine)
	K.hang(nine, _short_kite(0.55), "cloth_still")
	K.kite_frame(nine, 0.55)
	WorldProps.part(nine, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), Mats.toon(Color(1.0, 0.45, 0.12), {"emission": Color(1.8, 0.6, 0.08), "outline": 0.004}), Vector3(0, 0.09, 0.075), Vector3.ONE * 0.10)
	nine.visible = not GameState.flag("cn_bought_shard")
	b.set_meta("nine", nine)
	g.spots["counter"] = [p + Vector3(1.5, 0, 0), -PI * 0.5]
	var it := Interactable.new("See what Gil sells", 2.1, open_shop)
	it.position = Vector3(0.1, 1.0, 1.0)
	it.enabled = not _sold_out()
	b.add_child(it)
	b.set_meta("counter", it)
	_stall = b
	b.name = "GilsStall"


static func _short_kite(s: float) -> CanyonKit.Cloth:
	var c := CanyonKit.Cloth.new()
	c.tri(Vector3(0, 0.62, 0) * s, Vector3(0, 0.16, 0.10) * s, Vector3(-0.56, 0.16, 0) * s, K.DYES[0])
	c.tri(Vector3(0, 0.16, 0.10) * s, Vector3(0, 0.62, 0) * s, Vector3(0.56, 0.16, 0) * s, K.DYES[1])
	c.tri(Vector3(0, 0.16, 0.10) * s, Vector3(0, -0.88, 0) * s, Vector3(-0.56, 0.16, 0) * s, K.DYES[1])
	c.tri(Vector3(0, -0.88, 0) * s, Vector3(0, 0.16, 0.10) * s, Vector3(0.56, 0.16, 0) * s, K.DYES[0])
	return c


func _sold_out() -> bool:
	return GameState.flag("cn_bought_shard") and GameState.flag("cn_bought_tell")


## Gil's shop: from the front of the plank or from Gil.
func open_shop() -> void:
	_greeted += 1
	ShopMenu.open_shop(self, {"title": "GIL'S KITES", "greet": ["Gil: \"Kites, mostly. Sailcloth if you've a ship. Prices are what they are. It's not as if I get a lot of passing trade. It passes, but it's generally about forty feet up.\"",
			"Gil: \"I sold a kite to a mule once. Long story. Short mule.\""][(_greeted - 1) % 2],
		"wares": [
			{"id": "tells", "name": "Tell-tale kites", "price": TELL_PRICE, "pic": ShopPics.tell_tales, "closes": true, "what": "Little yellow ones, the set. One goes up over anything in this canyon that is hidden or stuck.",
				"sold": func() -> bool: return GameState.flag("cn_bought_tell"),
				"gone": "Gil: \"They're up. Look for the little yellow ones.\"",
				"poor": "Gil: \"Tell-tales. Little yellow ones. I put one up over anything in this canyon that's hidden or stuck or that nobody's got round to, and it stays up till somebody has. Forty the set. It's the climbing you're paying for.\"",
				"buy": _sell_tells},
			{"id": "nine", "name": "Kite Number Nine", "price": SHARD_PRICE, "pic": ShopPics.kite_nine, "closes": true, "what": "Never came down on its own. There is something warm in the middle, where the sticks cross.",
				"sold": func() -> bool: return GameState.flag("cn_bought_shard"),
				"gone": "Gil: \"There was only the one Number Nine. That's how the numbers work.\"",
				"poor": "Gil: \"Number Nine. Never came down on its own, that one; I had to go and get it. There's something in the middle of it, where the sticks cross. It's warm. I don't like to pick at it. Seventy. ...No, you've not got seventy, have you.\"",
				"buy": _sell_nine, "then": func() -> void:
					GameState.add_shard()
					GameState.save_game()},
		]})


func _sell_nine() -> String:
	GameState.flags["cn_bought_shard"] = true
	(_stall.get_meta("nine") as Node3D).visible = false
	(_stall.get_meta("counter") as Interactable).enabled = not _sold_out()
	return "Gil: \"Sold. Mind the - oh, it's come apart in your hand. It does that. Kites are ninety parts opinion.\"\n---\nIn among the sticks and the string is a warm red coal the size of a plum stone."


func _sell_tells() -> String:
	GameState.flags["cn_bought_tell"] = true
	(_stall.get_meta("counter") as Interactable).enabled = not _sold_out()
	_tell_tales()
	GameState.save_game()
	return "Gil: \"Done. ...What? I'm QUICK. Look up: anywhere there's a little yellow kite, there's something under it, or behind it, or stuck to it. When it comes down, you've had it.\""


## Nance's frame: a great striped sail half made, and the bales of what it is made of.
func _loom() -> void:
	var p: Vector3 = at(27.0, 0.34)
	g.spots["loom"] = [p, PI]
	var b := WorldProps.body(g, p, 0.5)
	for sx: float in [-1.6, 1.6]:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(sx, -0.3, -0.35), Vector3(sx * 0.98, 1.4, 0), Vector3(sx * 0.96, 2.7, 0.12)]), [0.10, 0.085, 0.07], 7), WorldProps.mat("dark_wood"))
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(sx, -0.3, 0.7), Vector3(sx * 0.98, 1.5, 0.05)]), [0.08, 0.065], 6), WorldProps.mat("dark_wood"))
		WorldProps.cyl(b, 0.12, 2.4, Vector3(sx, 0, 0))
	for y: float in [0.45, 2.55]:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-1.85, y, 0.06), Vector3(0, y - 0.03, 0.06), Vector3(1.85, y, 0.06)]), [0.075, 0.08, 0.075], 8), WorldProps.mat("pale_wood"))
	var c := CanyonKit.Cloth.new()
	for k in 8:
		var x0: float = -1.4 + k * 0.35
		var bottom: float = 0.55 + 0.75 * smoothstep(0.35, 1.0, k / 7.0)
		c.strip(Vector3(x0, 2.48, 0.10), Vector3(x0 + 0.35, 2.48, 0.10), Vector3(x0, bottom, 0.12), Vector3(x0 + 0.35, bottom + 0.10, 0.12), [K.DYES[2], K.DYES[0], K.DYES[2], K.DYES[3], K.DYES[2], K.DYES[1], K.DYES[2], K.DYES[4]][k], 4, 0.0, 0.0, 0.25)
	K.hang(b, c, "sail")
	for k2 in 15:                     # the threads it is still going to be
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-1.4 + k2 * 0.2, 0.48, 0.10), Vector3(-1.4 + k2 * 0.2, 2.5, 0.10)]), [0.008, 0.008], 3), K.mat("line"))
	WorldProps.collider(b, Vector3(3.2, 2.2, 0.3), Vector3(0, 1.4, 0.05))
	for k3 in 3:
		var q: Vector3 = at(24.4 + k3 * 0.15, 0.30 + k3 * 0.075)
		var bb := WorldProps.body(g, q, 0.3 + k3)
		WorldProps.part(bb, WorldProps.mesh("cn_bolt", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(-0.55, 0.22, 0), Vector3(-0.5, 0.22, 0), Vector3(0.5, 0.22, 0), Vector3(0.55, 0.22, 0)]), [0.14, 0.23, 0.23, 0.14], 12)), WorldProps.cloth(K.DYES[[0, 2, 3][k3]]))
		WorldProps.collider(bb, Vector3(1.05, 0.42, 0.42), Vector3(0, 0.21, 0))


## Barney's mast: cups that go round, a vane that points, a board he writes it all down on, and a bell on a string for
## when it does something interesting.
func _barney() -> void:
	var p: Vector3 = at(47.0, 0.16)
	g.spots["mast"] = [p, 0.0]
	var b := WorldProps.body(g, p)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.04, 2.6, 0), Vector3(0, 5.2, 0)]), [0.12, 0.095, 0.06], 8), WorldProps.mat("dark_wood"))
	WorldProps.cyl(b, 0.14, 4.0)
	for k in 3:
		var a: float = TAU * k / 3.0
		K.rope(b, Vector3(0, 3.6, 0), Vector3(cos(a) * 2.0, 0.0, sin(a) * 2.0), 0.05, 0.014)
	_vane = _cup_wheel(b, Vector3(0, 5.25, 0), 0.62, 0.0)
	var arrow := WorldSway.new()
	arrow.position = Vector3(0, 4.35, 0)
	arrow.axis = Vector3.UP
	arrow.amount = 0.3
	arrow.rate = 0.9
	b.add_child(arrow)
	WorldProps.part(arrow, MeshKit.tube(PackedVector3Array([Vector3(0, 0, -0.9), Vector3(0, 0, 0.75)]), [0.03, 0.03], 5), K.mat("bronze"))
	WorldProps.part(arrow, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0.6), Vector3(0, 0, 1.0)]), [Vector2(0.02, 0.17), Vector2(0.01, 0.01)], 6), K.mat("bronze"))
	WorldProps.part(arrow, MeshKit.tube(PackedVector3Array([Vector3(0, 0.02, -1.15), Vector3(0, 0.02, -0.95), Vector3(0, 0, -0.6)]), [Vector2(0.015, 0.26), Vector2(0.015, 0.24), Vector2(0.012, 0.03)], 6), K.mat("red"))
	var q: Vector3 = at(50.6, 0.16)
	var bb := WorldProps.body(g, q, PI * 0.5 + 0.35)
	for sx: float in [-0.55, 0.55]:
		WorldProps.part(bb, MeshKit.tube(PackedVector3Array([Vector3(sx, -0.2, 0.25), Vector3(sx * 0.9, 1.75, -0.08)]), [0.05, 0.04], 6), WorldProps.mat("dark_wood"))
	WorldProps.part(bb, MeshKit.tube(PackedVector3Array([Vector3(0, -0.2, -0.75), Vector3(0, 1.6, -0.10)]), [0.045, 0.04], 6), WorldProps.mat("dark_wood"))
	WorldProps.box(bb, Vector3(1.35, 0.95, 0.06), Vector3(0, 1.15, 0.06), WorldProps.mat("dark_wood"), Vector3(-0.17, 0, 0), true, 0.01)
	for k2 in 9:
		WorldProps.box(bb, Vector3(0.10, 0.10 + 0.55 * absf(sin(k2 * 0.9)) , 0.02), Vector3(-0.52 + k2 * 0.13, 0.80 + 0.27 * absf(sin(k2 * 0.9)), 0.15 - 0.27 * absf(sin(k2 * 0.9)) * 0.17), K.mat("white"), Vector3(-0.17, 0, 0), false, 0.0)
	g.spots["chart"] = [q + Vector3(1.5, 0, 0.4), -PI * 0.5]
	WorldProps.plaque(bb, Vector3(0, 1.2, 0.8), "Read Barney's board", func() -> String:
		return "WIND, by B. Tull. DAY 2,914.\n\nMORNING: windy.\nNOON: windy.\nEVENING: windy (more).\n---\nLower down, underlined twice:\n\nTHE KETTLE + THE REED + GRANDFATHER + THE CROWN = THE SAME EVERY TIME.\nShut one, and the next one up gets EXACTLY what it had. There is only ONE LOT of wind. It is just very keen to leave.", 2.2)


func _cup_wheel(parent: Node3D, p: Vector3, r: float, spin: float) -> WorldSway:
	var w := WorldSway.new()
	w.position = p
	w.axis = Vector3.UP
	w.amount = 0.0
	w.spin = spin
	parent.add_child(w)
	WorldProps.part(w, WorldProps.ball(), K.mat("bronze"), Vector3.ZERO, Vector3.ONE * r * 0.13)
	for k in 4:
		var a: float = TAU * k / 4.0
		var o := Vector3(cos(a), 0, sin(a))
		WorldProps.part(w, MeshKit.tube(PackedVector3Array([Vector3.ZERO, o * r]), [0.022, 0.018], 5), K.mat("bronze"))
		WorldProps.part(w, WorldProps.mesh("cn_cup", func() -> Mesh: return K.lathe([[0.0, 0.02], [0.05, 0.10], [0.13, 0.15], [0.20, 0.16], [0.20, 0.13], [0.10, 0.09]], 12)), K.mat("red" if k % 2 == 0 else "white"), o * r - Vector3(-o.z, 0, o.x) * 0.10, Vector3.ONE * (r / 0.62), Vector3(0, -a, 0) + Vector3(PI * 0.5, 0, 0))
	return w


func _hammock() -> void:
	var a: Vector3 = at(38.6, 0.72)
	var c: Vector3 = at(41.8, 0.62)
	for p: Vector3 in [a, c]:
		var pb := WorldProps.body(g, p)
		WorldProps.part(pb, MeshKit.tube(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.04, 1.0, 0), Vector3(0, 2.0, 0)]), [0.11, 0.09, 0.07], 7), WorldProps.mat("dark_wood"))
		WorldProps.cyl(pb, 0.12, 1.9)
	var b := WorldProps.body(g, a)
	var d: Vector3 = c - a
	var side: Vector3 = Vector3(d.z, 0, -d.x).normalized()
	var cl := CanyonKit.Cloth.new()
	var p0: Vector3 = d * 0.16 + Vector3(0, 1.28, 0)
	var p1: Vector3 = d * 0.84 + Vector3(0, 1.28, 0)
	for k in 5:
		var s0: float = -0.5 + k * 0.2
		var lift0: float = 0.22 * pow(s0 * 2.0, 2.0)
		var lift1: float = 0.22 * pow((s0 + 0.2) * 2.0, 2.0)
		cl.strip(p0 + side * s0 * 0.9 + Vector3(0, lift0, 0), p0 + side * (s0 + 0.2) * 0.9 + Vector3(0, lift1, 0), p1 + side * s0 * 0.9 + Vector3(0, lift0, 0), p1 + side * (s0 + 0.2) * 0.9 + Vector3(0, lift1, 0), [K.DYES[1], K.DYES[2], K.DYES[0], K.DYES[2], K.DYES[1]][k], 9, 0.55, 0.0, 0.0)
	K.hang(b, cl, "sail")
	for k2 in 5:
		var s: float = (-0.5 + k2 * 0.25) * 0.9
		var up: float = 0.22 * pow(s / 0.45, 2.0)
		K.rope(b, Vector3(0, 1.7, 0), p0 + side * s + Vector3(0, up, 0), 0.0, 0.012)
		K.rope(b, d + Vector3(0, 1.7, 0), p1 + side * s + Vector3(0, up, 0), 0.0, 0.012)
	var mid: Vector3 = d * 0.5
	g.spots["hammock"] = [a + mid + side * 1.1, atan2(-side.x, -side.z)]
	WorldProps.plaque(b, mid + Vector3(0, 0.9, 0), "Lie in the hammock", func() -> String:
		GameState.heal_full()
		if GameState.is_night() or GameState.time_of_day < 6.0:
			GameState.set_time(6.5)
			return "It takes three goes to get in, and one of them is over the other side.\n\nThen it is morning. Somebody has put a blanket over you. Your hearts are whole."
		GameState.set_time(20.2)
		return "You shut your eyes, just to see what it is like.\n\nIt is evening. Your hearts are whole.\n---\nFlick: \"It SWINGS. Nobody told me it swings. I have been sick in your hood. You're welcome.\"", 1.7)


## Paintings on the cliff at the back of the camp, some much older than others.
func _wall_paintings() -> void:
	for e: Array in [[37.4, 18.0, 3.0, 1.9, 2]]:
		var f: Vector3 = L.face(L.WEST, e[0], e[1], 0.05)[0]
		var d: Vector3 = (L.face(L.WEST, float(e[0]) + 1.4, e[1])[0] as Vector3) - (L.face(L.WEST, float(e[0]) - 1.4, e[1])[0] as Vector3)
		var slab := WorldProps.body(g, Vector3(f.x, 16.3, f.z), atan2(d.z, -d.x))
		K.painting(slab, Vector3(0, float(e[1]) - 16.3, 0), 0.0, Vector2(e[2], e[3]), e[4], -atan(L.BATTER))
		WorldProps.plaque(slab, Vector3(0, 1.4, 0.9), "Look at the painted hands", "Hands, dozens of them, in chalk and red and soot. Everybody who has ever camped here has put one up. There are very small ones, low down.\n\nOne of the red ones, near the top, is so faint it is mostly a warm patch.\n---\nYou hold yours up beside it. It is a good fit.\n---\nFlick: \"Lots of people have hands that size.\"", 2.2)


# ---------------------------------------------------------------- kites

func _kites() -> void:
	var n := 0
	for e: Array in [[26.0, 0.02, 15.0, 0], [31.0, 0.03, 19.0, 1], [44.0, 0.02, 17.0, 3], [48.5, 0.03, 23.0, 2], [53.5, 0.02, 16.0, 4]]:
		var peg: Vector3 = at(e[0], e[1])
		var pb := WorldProps.body(g, peg)
		WorldProps.part(pb, MeshKit.column([[-0.2, 0.05, 0.05], [0.5, 0.045, 0.045], [0.56, 0.07, 0.07]], 7), WorldProps.mat("dark_wood"))
		WorldProps.part(pb, MeshKit.ring(0.075, 0.075, Vector2(0.02, 0.05), 10, 5), WorldProps.mat("rope"), Vector3(0, 0.36, 0))
		var kt: WorldSway = K.kite(g, peg + Vector3(0, 0.42, 0), e[2], Vector3(0.9, 0, 0.35 + 0.25 * sin(n * 2.0)), int(e[3]), 1.5)
		kites.append(kt)
		_kite_base.append(kt.basis)
		n += 1


## The oldest one, with a girl sewn on it, caught on a hoodoo up on the rim where everybody can see it.
func _old() -> void:
	if int(GameState.flags.get("cn_kite", 0)) >= 2:
		return
	var p: Vector3 = g.spots["old_kite"][0]
	p.y = g.height_at(p.x, p.z)
	_old_kite = Node3D.new()
	_old_kite.position = p
	g.add_child(_old_kite)
	var b := WorldProps.body(_old_kite, Vector3.ZERO)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.15, 1.2, 0.05), Vector3(-0.1, 2.3, 0), Vector3(0.2, 3.0, 0.1)]), [0.12, 0.09, 0.06, 0.03], 7), WorldProps.mat("dark_wood"))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0.0, 1.5, 0), Vector3(-0.6, 2.0, -0.35), Vector3(-0.9, 2.8, -0.5)]), [0.05, 0.035, 0.015], 5), WorldProps.mat("dark_wood"))
	WorldProps.cyl(b, 0.14, 2.4)
	var k := Node3D.new()
	k.position = Vector3(0.50, 2.35, 0.62)
	k.rotation = Vector3(-0.12, 0.85, 0.35)
	_old_kite.add_child(k)
	K.hang(k, K.kite_mesh(1.35, 9), "tail")
	K.kite_frame(k, 1.35)
	var it := Interactable.new("Untangle the old kite", 2.6, _take_kite)
	it.position = Vector3(0.2, 1.3, 0.3)
	_old_kite.add_child(it)


func _take_kite() -> void:
	GameState.flags["cn_kite"] = 2
	_old_kite.queue_free()
	_old_kite = null
	Sfx.play("pickup", -5.0)
	g.say("It comes off the thorn without so much as a tear. The cloth is as soft as skin, and the sticks are newer than the sail, and the sail is older than anybody.\n\nThere is a girl sewn on it, with her arms out. Somebody unpicked an entire red coat to do the hair.\n---\nFlick: \"It wants to go. Feel that? You'd better hold on to it. I mean you'd better hold on to ME.\"")
	GameState.save_game()


# ---------------------------------------------------------------- the three cup-wheels

func _cups() -> void:
	var gf: Transform3D = CanyonPlaces.frame("garden")
	var sf: Transform3D = CanyonPlaces.frame("slot")
	var where: Dictionary = {"garden": gf * Vector3(6.2, 0, 2.6), "slot": sf * Vector3(-0.9, 0.74, -21.6), "perch": L.bench(L.WEST, 0, -36.0, 0.5)}
	for id: String in where:
		var p: Vector3 = where[id]
		if id != "slot":
			p.y = g.height_at(p.x, p.z)
		var b := WorldProps.body(g, p, 0.3)
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0, 1.5, 0)]), [0.055, 0.045], 7), WorldProps.mat("pale_wood"))
		WorldProps.cyl(b, 0.09, 1.4)
		_cup_wheel(b, Vector3(0, 1.55, 0), 0.40, {"garden": 1.1, "slot": 0.0, "perch": 9.0}[id])
		WorldProps.box(b, Vector3(0.30, 0.22, 0.05), Vector3(0, 1.05, 0.07), K.mat("white"), Vector3(-0.1, 0, 0), false, 0.0)
		g.spots["cups_" + id] = [p + Vector3(0, 0.05, 0.9) if id != "slot" else p + sf.basis.z * 0.9, PI]
		WorldProps.plaque(b, Vector3(0, 1.1, 0.25), "Read the cup-wheel", func() -> String: return _reading(id), 1.8)


func readings() -> int:
	var n := 0
	for id: String in READINGS:
		if GameState.flag("cn_read_" + id):
			n += 1
	return n


func _reading(id: String) -> String:
	var t: String = {
		"garden": "Four little cups on a stick, going round about as fast as somebody stirring tea. The dial underneath says 3.",
		"slot": "Four little cups on a stick, not moving at all. The dial underneath says 0. Somebody has pencilled beside it: \"Suspicious.\"",
		"perch": "Four little cups going round so fast that they are mostly a hum. The dial says 9, and is trying to say something else."}[id]
	if int(GameState.flags.get("cn_vanes", 0)) == 0:
		return t + "\n---\nThere is a tag on it: \"PROPERTY OF B. TULL, WHO WILL WANT TO KNOW.\""
	if not GameState.flag("cn_read_" + id):
		GameState.flags["cn_read_" + id] = true
		var left: int = 3 - readings()
		GameState.save_game()
		return t + "\n---\n" + ("You write it on your hand. That is all three. Barney will be beside himself." if left == 0 else "You write it on your hand. %s to go." % ["", "One", "Two"][left])
	return t


# ---------------------------------------------------------------- who lives here

func _person(id: String, z: float, t: float, yaw: float, look: Dictionary, lines: Array) -> Villager:
	var p: Vector3 = at(z, t)
	var v: Villager = g.villager(p.x, p.z, yaw, look, lines)
	folk[id] = v
	g.spots[id] = [p, yaw]
	return v


func _met(text: String) -> Callable:
	return func() -> String:
		if not GameState.flag("cn_met"):
			GameState.flags["cn_met"] = true
			g.goal.call_deferred()
		return text


func _people() -> void:
	var hettie := _person("hettie", 37.6, 0.44, 2.6, {"robe": Color(0.62, 0.26, 0.18), "hair": Color(0.82, 0.80, 0.76), "apron": true, "scale": 1.0}, [
		Villager.by_story([
			["flag:aerie_done", "Hettie: \"Hear that? All four. My gran used to hum that, doing the pots. I thought she'd made it up.\""],
			["flag:cn_door", "Hettie: \"You've had the door open. Well, sit down, have some soup, and then go BACK up there and find out what's in it, because I'm seventy-one and I would like to know.\""],
			["", _hettie_first()]]),
		Villager.by_story([
			["flag:aerie_done", "Hettie: \"The soup keeps blowing out of the bowl. I've never been so pleased about anything.\""],
			["", "Hettie: \"One breath, this canyon has, and it goes out by the first door it finds open. That's cut on every one of those stone mouths, in case anybody should forget, and we forgot.\n\nThe first door's the Kettle, right down there under us. It had a lid. It broke in my gran's day - so the wind gets out at the Kettle, and it's NEVER got any further since.\""]]),
		"Hettie: \"There's four of them, going up. The Kettle; the Reed, across the water; Grandfather; and the Crown, right under that door. Shut one, and it'll look for the next. We like the Kettle open, mind. It does the kites. But I'd put up with a week without, to see that door move.\"",
	])
	hettie.lead = func() -> String:
		if not GameState.flag("cn_met") and not GameState.flag("cn_door"):
			GameState.flags["cn_met"] = true
			g.goal.call_deferred()
		return ""
	_person("gil", 57.6, 0.80, PI * 0.5, {"robe": Color(0.22, 0.44, 0.50), "hair": Color(0.18, 0.13, 0.11), "hat": "cap", "scale": 1.05}, [
		func() -> String:
			if _sold_out():
				return "Gil: \"You've cleaned me out. I shall have to make something. I hate that.\""
			open_shop()
			return ""])
	(folk["gil"] as Villager).prompt("See what Gil sells")
	_person("nance", 28.4, 0.50, 2.4, {"robe": Color(0.80, 0.58, 0.24), "hair": Color(0.40, 0.18, 0.10), "scale": 0.98}, [
		"Nance: \"Sailcloth. Forty threads to the inch, waxed twice. There isn't a sea for two hundred miles. People do ask.\"",
		Villager.by_story([
			["flag:aerie_done", "Nance: \"I've had to put weights on the loom. WEIGHTS. It tried to leave.\""],
			["", "Nance: \"If you go across on the bridge: left takes you down to the garden, behind the water. Right's the slot. Don't run, in the slot. Don't so much as hum.\""]]),
		"Nance: \"The pattern? It's always been the pattern. A girl with her arms out. You sew it, you don't ask it questions.\""])
	var barney := _person("barney", 48.6, 0.30, 1.2, {"robe": Color(0.40, 0.42, 0.30), "hair": Color(0.70, 0.52, 0.30), "hat": "straw", "scale": 1.08}, [
		"Barney: \"Two thousand nine hundred and fourteen days I've been measuring it. Nobody's asked me to stop, so I take it it's useful.\"",
		Villager.by_story([
			["flag:aerie_done", "Barney: \"It's gone up to a TEN. I hadn't put a ten on the dial! I've had to draw one on!\""],
			["flag:cn_said_1", "Barney: \"When you put the lid on the Kettle, mine dropped to nothing, and the Reed's went to seven. Exactly seven. It's the same wind, you see. It's just MOVED.\""],
			["", "Barney: \"The Kettle's a seven. Always a seven. I've a theory that if you put your hand over it, something else would be a seven instead. I haven't got a big enough hand.\""]])])
	barney.lead = _barney_says
	var sukie := _person("sukie", 44.4, 0.24, 1.6, {"robe": Color(0.92, 0.72, 0.28), "hair": Color(0.16, 0.10, 0.08), "scale": 0.72}, [
		Villager.by_story([
			["flag:aerie_done", "Sukie: \"There's PHOENIXES on it! On the WIND! They're not even flapping! They're just lying there!\""],
			["", "Sukie: \"That one's called Gravy. That one's called Mister Tibbs. That one's just called Kite.\""]])])
	sukie.lead = _sukie_says
	_person("fenn", 40.6, 0.86, 1.3, {"robe": Color(0.46, 0.34, 0.44), "hair": Color(0.90, 0.88, 0.84), "beard": true, "staff": false, "scale": 0.95}, [
		"Old Fenn: \"There was a girl flew in this canyon once. Not on a kite. AS a kite. She'd sewn herself wings out of a tent, and she went off that ledge there with her hair coming out behind her like a house on fire, and she never came down.\n\nMy grandfather saw it. Well. His grandfather.\"",
		"Old Fenn: \"She came back, mind. They do say that. Every so often. Same hair. Never so much as a good morning.\"",
		Villager.by_story([
			["flag:aerie_done", "Old Fenn: \"I'm not saying anything. I'm just LOOKING at you, that's all. It's a free ledge.\"\n---\nFlick: \"Don't look back at him. It encourages them.\""],
			["", "Old Fenn: \"There's a hole down by the far end, river side, where the wind won't go. Don't you go either. My knees ache if I so much as point at it.\""]])])


func _hettie_first() -> String:
	return "Hettie: \"You came in through the MOUTH? On your feet? Nobody's done that since the pedlar, and he came in backwards.\n\nSit down. That door, is it? Up in the head wall? It's the Aerie. It opens when the wind knocks. And the wind can't get up there to knock, because of the Kettle.\""


func _barney_says() -> String:
	match int(GameState.flags.get("cn_vanes", 0)):
		0:
			GameState.flags["cn_vanes"] = 1
			_errand("vanes", 1, "Three Readings")
			return "Barney: \"You go about, don't you? You look like somebody who goes about. I've got three cup-wheels out and I can't get to a single one of them.\n\nOne's behind the fall, in the garden. One's in the slot. One's on Wilf's perch, and Wilf's bridge has been down since Wilf. Read me the dials and there's sixty sunstones in it. I've nothing to spend them ON.\""
		1:
			if readings() >= 3:
				GameState.flags["cn_vanes"] = 2
				_errand("vanes", 2, "Three Readings")
				GameState.add_sunstones(READING_PAY)
				GameState.save_game()
				return "Barney: \"Three. Nought. NINE. Oh, that's beautiful. That's - do you know what this means?\"\n\nHe looks at his board for a long time.\n\nBarney: \"Nor do I. But I've got it WRITTEN DOWN.\"\n\nYou were given 60 SUNSTONES."
			if readings() > 0:
				return "Barney: \"%s, so far? Don't tell me. Tell me when you've got all three. I like to have it all at once.\"" % ["", "One", "Two"][readings()]
	return ""


func _sukie_says() -> String:
	match int(GameState.flags.get("cn_kite", 0)):
		0:
			GameState.flags["cn_kite"] = 1
			_errand("oldkite", 1, "The Old Lady")
			return "Sukie: \"I lost the Old Lady. I wasn't even supposed to be FLYING her. She's a hundred years old, or a thousand. She's got a girl sewn on.\n\nThat's her. Up on the rim, on the thorn, by the big stone with the hat. You can see her from here. Everybody can see her from here. EVERYBODY KEEPS LOOKING.\"\n\n" + ("Sukie: \"You can go UP? On your OWN? The swallows go up those shelves. Would you?\"" if GameState.has_item("updraft") else "Sukie: \"You've got wings but you only go down. I watched you. You'd need the sort that goes up.\"")
		1:
			return "Sukie: \"She's still up there. I've stopped looking. I look every five minutes to check I've stopped.\"" if not GameState.has_item("updraft") else "Sukie: \"The swallows go up those shelves behind the tents, one, two, three, four, five, six. If you can go up now. CAN you?\""
		2:
			GameState.flags["cn_kite"] = 3
			_errand("oldkite", 2, "The Old Lady")
			g.say("Sukie does not say anything. She puts her whole face in the kite.\n---\nSukie: \"She smells the SAME.\"\n---\nSukie: \"There was a thing in her pocket. She's got a pocket, see, behind the hair. I was minding it. You have it. It's hot, and Nance says I'm not to have hot things.\"")
			GameState.add_shard()
			GameState.save_game()
			return " "
	return ""


# ---------------------------------------------------------------- tell-tales

func _tell_tales() -> void:
	var gf: Transform3D = CanyonPlaces.frame("gallery")
	var sf: Transform3D = CanyonPlaces.frame("slot")
	var c: Vector3 = g.places_.candle
	var w: Vector3 = g.spots["winch"][0]
	var list: Array = [
		[gf * Vector3(-2.6, 0, 2.2), func() -> bool: return GameState.flag("freed_canyon_gallery")],
		[sf * Vector3(2.8, 0, 3.0), func() -> bool: return GameState.flag("cache_cn_slot")],
		[c + Vector3(1.2, -0.1, 0.8), func() -> bool: return GameState.flag("cache_cn_candle")],
		[g.places_.arch_top + Vector3(0, 0.0, 0.9), func() -> bool: return GameState.flag("cn_arch")],
		[w + Vector3(0.4, -0.15, -0.6), func() -> bool: return GameState.flag("cn_lift")],
		[g.spots["old_kite"][0] + Vector3(1.6, 0, 0.8), func() -> bool: return int(GameState.flags.get("cn_kite", 0)) >= 2],
	]
	for e: Array in list:
		var kt: WorldSway = K.kite(g, e[0], 6.5, Vector3(0.5, 0, 0.6), 1, 0.85)
		WorldProps.part(kt, WorldProps.ball(), K.mat("bronze"), Vector3.ZERO, Vector3.ONE * 0.10)
		kt.visible = not (e[1] as Callable).call()
		tells.append([kt, e[1]])


func _process(delta: float) -> void:
	_tell_t -= delta
	if _tell_t <= 0.0:
		_tell_t = 0.6
		for e: Array in tells:
			(e[0] as Node3D).visible = not (e[1] as Callable).call()
	# the kites live on the Kettle's wind
	var k: float = g.breath.columns[0].strength
	_up = move_toward(_up, k, delta * 0.35)
	_vane._base = _vane._base.rotated(Vector3.UP, delta * 5.5 * _up)
	for i in kites.size():
		var limp: float = 1.0 - smoothstep(0.0, 1.0, _up)
		kites[i]._base = _kite_base[i] * Basis(kites[i].axis, -limp * 2.35)
