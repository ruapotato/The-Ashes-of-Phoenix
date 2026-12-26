class_name PyreRoad
extends Node3D
## Everything on Mount Pyre that is not Cinderford or its water: the way in, the old workings with the adit of Number Two,
## the high road with its vents and falling rocks, the crater, the court in front of the Forge, two quick ways down (the
## ropeway from the town to the foot, the Ash Run from the top to the town) and the hidden things.
##
## Hidden:  the crater's bowl       a caged true phoenix (on foot, past what is down there)          freed_pyre_crater
##          the tank-house          egg: set it in the running launder and let it ride in            cache_py_tank
##          the powder store        ash: through the bars                                            py_s_powder0..2
##          the look-out            rekindle: its stair                                              cache_py_lookout
##          over the Forge's door   updraft: three wingbeats and a jump                              py_s_lintel
##          the Thumb, the two stools of rock    a long glide from the road above                    py_s_...

const L := preload("res://scripts/world/pyre_land.gd")
const K := preload("res://scripts/world/pyre_kit.gd")

var g: MountPyre
var vents: Array[PyreVent] = []
var falls: Array = []
var ropeway: PyreRide
var board: PyreRide
var stair: Broken
var lookout := Vector3.ZERO
var lintel := Vector3.ZERO
var tank_door: Node3D
var _tank_shape: CollisionShape3D
var _tank_bar: Interactable
var _bucket: Node3D
var _tray: Node3D
var _door_glow: ShaderMaterial
var _leaves: Array = []           # the Forge's doors, for Threshold
var _door_at: Node3D
var _said := {}
var _look_t := 0.0


func _init(area: MountPyre) -> void:
	g = area
	name = "Road"
	_foot()
	_workings()
	_high_road()
	_crater()
	_court()
	_look_out()
	_tank_house()
	_ropeway()
	_ash_run()
	_stones()


## (WorldProps asks whatever it is building in.)
func height_at(x: float, z: float) -> float:
	return L.height(x, z)


func _part(parent: Node3D, m: Mesh, id: String, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return WorldProps.part(parent, m, K.mat(id), pos, scl, rot)


## A board on two posts, to read.
func _sign(x: float, z: float, yaw: float, prompt: String, text: Variant, tall: float = 1.35) -> void:
	var b := WorldProps.body(self, L.ground(x, z), yaw)
	for sx: float in [-0.5, 0.5]:
		K.beam(b, Vector3(sx, -0.3, 0), Vector3(sx * 0.98, tall + 0.35, 0), 0.06)
	WorldProps.box(b, Vector3(1.35, 0.72, 0.07), Vector3(0, tall, 0.05), K.mat("grey_timber"), Vector3(-0.04, 0, 0.025), true, 0.03)
	for k in 4:
		WorldProps.box(b, Vector3(0.98 - (k % 3) * 0.2, 0.04, 0.012), Vector3(-0.02, tall + 0.2 - k * 0.14, 0.092), K.mat("chalk"), Vector3(-0.04, 0, 0.025), false, 0.0)
	WorldProps.plaque(b, Vector3(0, 1.0, 0.7), prompt, text, 2.0)


func _milestone(s: float, side: float, text: String, line: int = 0) -> void:
	var e: Array = L.on_line(line, s, side)
	var way: Vector3 = e[1]
	var b := WorldProps.body(self, e[0], atan2(way.x, way.z) + PI)
	_part(b, CanyonKit.weathered(MeshKit.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0, 0.5, 0), Vector3(0, 0.86, 0), Vector3(0, 1.0, 0)]), [Vector2(0.27, 0.17), Vector2(0.25, 0.15), Vector2(0.21, 0.13), Vector2(0.07, 0.05)], 10), 0.03, e[0], 3.0), "pale_slab")
	WorldProps.cyl(b, 0.24, 1.0)
	WorldProps.plaque(b, Vector3(0, 0.7, 0.2), "Read the milestone", text, 1.7)


# ---------------------------------------------------------------- the foot of it

func _foot() -> void:
	_sign(12.4, 108.0, -0.5, "Read the board", "MOUNT PYRE\n\nCINDERFORD - up. Beds, baths, pasties.\nTHE PYRE FORGE - up, and then up.\nThis road is mended by the people who use it. If you see a hole, that means you.")
	_milestone(38.0, 4.3, "CINDERFORD 3/4\n\nSomebody has scratched an arrow under it, pointing up, in case.")
	_milestone(118.0, -4.3, "CINDERFORD 1/2\n\nUnder it: \"WHOSE HALF?\"")
	_milestone(228.0, -4.3, "CINDERFORD 1/4\n\nUnder it: \"LIAR.\"")
	for s: float in [22.0, 62.0, 100.0, 150.0, 190.0, 252.0, 292.0, 326.0]:
		var side: float = 4.1 if int(s) % 4 == 0 else -4.1
		var e: Array = L.on_line(0, s, side)
		var way: Vector3 = e[1]
		K.lamp(g, (e[0] as Vector3).x, (e[0] as Vector3).z, atan2(-way.z, way.x) + (PI * 0.5 if side > 0.0 else -PI * 0.5) + PI * 0.5)
	# a carter's shelter by the first bend: a fire ring, a bench, a broken cart that was mended with another broken cart
	WorldProps.cart(self, -52.0, 77.0, 2.2, false)
	WorldProps.bench(self, -47.0, 77.6, 0.2)
	var ring := WorldProps.body(self, L.ground(-49.2, 74.2))
	for k in 8:
		_part(ring, K._stone_mesh(k), "rock_plain", Vector3(cos(k * 0.785) * 0.62, 0.05, sin(k * 0.785) * 0.62), Vector3.ONE * 0.19, Vector3(k, k * 2.0, 0))
	_part(ring, MeshKit.column([[-0.1, 0.6, 0.6], [0.03, 0.45, 0.45]], 12), "coals_black")
	# a low wall where the road runs along a drop
	for run: Array in [[90.0, 118.0, 3.6], [246.0, 288.0, 3.7], [292.0, 316.0, 3.8]]:
		var pts: Array = []
		var s2: float = run[0]
		while s2 <= float(run[1]):
			var p: Vector3 = L.on_line(0, s2, float(run[2]) if s2 > 200.0 else -float(run[2]))[0]
			pts.append(Vector2(p.x, p.z))
			s2 += 7.0
		var pl: Array = KeepKit.along(g, pts, 0.5)
		var b := WorldProps.body(self, Vector3.ZERO)
		KeepKit.stand(b, KeepKit.panel(pl[0], pl[1], KeepKit.crest(1.05, 0.16, s2, [[float(pl[1]) * 0.6, 2.2, 0.7]]), 0.5, [], 0.08, 0.12), K.mat("wall"))


# ---------------------------------------------------------------- the old workings

func _workings() -> void:
	# the adit of Number Two: a timbered mouth in the cliff under the town
	var m := L.ground(L.MINE.x, L.MINE.y + 1.6)
	var b := WorldProps.body(self, m)
	for sx: float in [-1.0, 1.0]:
		K.baulk(b, Vector3(sx * 1.75, -0.5, 0), Vector3(sx * 1.55, 3.0, 0.001), 0.42, 0.42, "timber", true)
		K.baulk(b, Vector3(sx * 1.75, -0.5, -1.5), Vector3(sx * 1.55, 3.0, -1.499), 0.36, 0.36)
		for k in 4:
			_part(b, K._stone_mesh(k), "rock", Vector3(sx * (2.3 + 0.25 * k), 0.25 + 0.75 * k, -0.5 - 0.2 * k), Vector3.ONE * (0.72 - 0.05 * k), Vector3(k, k * 1.4, sx))
	K.baulk(b, Vector3(-2.25, 3.15, 0), Vector3(2.25, 3.22, 0), 0.44, 0.44)
	K.baulk(b, Vector3(-2.1, 3.1, -1.5), Vector3(2.1, 3.1, -1.5), 0.36, 0.36)
	for k2 in 5:
		_part(b, K._stone_mesh(k2 + 2), "rock", Vector3(-2.0 + k2, 3.85 + 0.2 * sin(k2 * 2.0), -0.6), Vector3.ONE * (0.72 + 0.1 * sin(k2 * 3.0)), Vector3(k2, k2 * 1.7, 0))
	WorldProps.collider(b, Vector3(7.0, 6.0, 1.6), Vector3(0, 3.0, -2.6))
	WorldProps.box(b, Vector3(3.2, 3.1, 0.2), Vector3(0, 1.5, -1.75), K.mat("dark"), Vector3.ZERO, false, 0.0)
	WorldProps.box(b, Vector3(1.7, 0.55, 0.07), Vector3(0, 3.2, 0.28), K.mat("grey_timber"), Vector3(0, 0, -0.04), false, 0.02)
	var lb := Label3D.new()
	lb.text = "No 2"
	lb.font_size = 72
	lb.pixel_size = 0.0058
	lb.outline_size = 0
	lb.modulate = Color(0.13, 0.09, 0.08)
	lb.position = Vector3(0, 3.2, 0.325)
	lb.rotation.z = -0.04
	b.add_child(lb)
	var go := Interactable.new("Go down into Number Two", 2.3, func() -> void:
		PyreMine.enter_by_shaft = false
		get_tree().call_group("main", "goto", "mine"))
	go.position = Vector3(0, 1.1, -0.2)
	b.add_child(go)
	g.spots["adit"] = [m + Vector3(0, 0.1, 1.2), PI]
	var line := PackedVector3Array()
	for k3 in 26:
		var f: float = k3 / 25.0
		var x: float = L.MINE.x + 15.0 * smoothstep(0.25, 1.0, f)
		line.append(L.ground(x, m.z - 0.8 + 6.6 * f - 1.2 * f * f))
	K.track(self, line)
	K.tub(self, line[17] + Vector3(0, 0.12, 0), atan2(line[18].x - line[16].x, line[18].z - line[16].z), true)
	K.tub(self, L.ground(-18.0, 36.4) + Vector3(0, 0.25, 0), 0.7, false, 0.42)
	_sign(-26.2, 37.0, -0.35, "Read the notice", "NUMBER TWO. CLOSED.\n\nReason for closing: KNOCKING.\nNature of knocking: \"Polite.\"\n---\nUnderneath, in a different hand: \"BLUE AIR IS FIREDAMP. A flame will set it off. Be a long way away from it, or be sorry. - A. No. 17\"")
	# spoil heaps, a shed with half a roof, picks somebody meant to come back for
	for e: Array in [[4.0, 36.5, 3.2, 1.9], [9.5, 35.8, 2.4, 1.3], [-50.0, 39.5, 2.8, 1.6]]:
		var h := WorldProps.body(self, L.ground(e[0], e[1]) - Vector3(0, 0.3, 0), float(e[0]))
		_part(h, MeshKit.blob(12 + int(e[0]) % 3, 0.22, 2.4, 0.6), "rock_red", Vector3.ZERO, Vector3(e[2], e[3], float(e[2]) * 0.8))
		Outdoor.dome_collider(h, float(e[2]) * 0.86, float(e[3]) * 0.96)
	K.cottage(self, L.ground(20.0, 38.4) + Vector3(0, 0.05, 0), 0.1, 4.4, 3.6, {"roof": "slate", "chimney": 0, "high": 2.3, "door_x": 0.4})
	WorldProps.crates(self, 23.4, 39.6, 2)
	# the powder store: drystone, an iron grille, and nobody has the key
	var ps := L.ground(-57.0, 41.6)
	var pb := WorldProps.body(self, ps, 0.25)
	for side: Array in [[Vector3(-1.9, -0.4, -1.4), PI * 0.5, 3.6], [Vector3(1.9, -0.4, -1.4), PI * 0.5, 3.6], [Vector3(0, -0.4, -3.1), 0.0, 3.8]]:
		var w := StaticBody3D.new()
		w.position = ps + (side[0] as Vector3).rotated(Vector3.UP, 0.25)
		w.rotation.y = float(side[1]) + 0.25
		add_child(w)
		KeepKit.stand(w, KeepKit.panel(KeepKit.straight(side[2]), side[2], func(s: float) -> float: return 3.0 + 0.05 * sin(s * 4.0), 0.55, [], 0.08, 0.14), K.mat("wall"))
	_part(pb, WorldProps.roof_mesh(4.9, 2.4, 1.1), "slate", Vector3(0, 2.52, -1.35))
	WorldProps.collider(pb, Vector3(4.6, 0.4, 4.2), Vector3(0, 2.95, -1.35))
	WorldProps.box(pb, Vector3(4.4, 0.5, 0.6), Vector3(0, 2.45, 0.42), K.mat("block"), Vector3.ZERO, true, 0.06)
	WorldProps.box(pb, Vector3(3.6, 0.16, 3.9), Vector3(0, 0.02, -1.3), K.mat("flag"), Vector3.ZERO, true, 0.03)
	var bars := StaticBody3D.new()
	bars.collision_layer = 4                 # solid to her, but not to ash
	bars.collision_mask = 0
	bars.position = ps + Vector3(0, 1.15, 0.42).rotated(Vector3.UP, 0.25)
	bars.rotation.y = 0.25
	add_child(bars)
	WorldProps.collider(bars, Vector3(3.5, 2.5, 0.18), Vector3.ZERO)
	for k4 in 12:
		K.beam(bars, Vector3(-1.6 + k4 * 0.29, -1.1, 0), Vector3(-1.6 + k4 * 0.29, 1.1, 0), 0.035, "iron")
	for y: float in [-0.8, 0.0, 0.8]:
		K.beam(bars, Vector3(-1.7, y, 0.02), Vector3(1.7, y, 0.02), 0.045, "iron")
	for e2: Array in [[-1.1, -2.2], [-0.4, -2.45], [1.1, -2.2], [1.2, -1.4]]:
		_part(pb, WorldProps.mesh("barrel", func() -> Mesh: return MeshKit.column([[0.0, 0.30, 0.30], [0.4, 0.38, 0.38], [0.8, 0.30, 0.30]], 12)), "red_paint", Vector3(e2[0], 0.1, e2[1]), Vector3.ONE * 0.85)
		WorldProps.cyl(pb, 0.30, 0.7, Vector3(e2[0], 0.1, e2[1]))
	WorldProps.plaque(pb, Vector3(0, 1.0, 1.3), "Look through the bars", "The powder store. The powder went years ago; what is left is the bit nobody could reach. Something in there is glinting.\n---\nThe padlock is the size of your head. There is no key. There was never a key. There was only a man called Keith, and he has retired.", 1.7)
	g.spots["powder"] = [ps + Vector3(0, 0.2, 1.9).rotated(Vector3.UP, 0.25), PI + 0.25]
	g.spots["powder_in"] = [ps + Vector3(0, 0.2, -1.0).rotated(Vector3.UP, 0.25), 0.25]
	for k5 in 3:
		VillageBuild.kept_stone(self, "py_s_powder%d" % k5, [20, 20, 5][k5], ps + Vector3(-0.5 + k5 * 0.55, 0.12, -1.5 + 0.35 * (k5 % 2)).rotated(Vector3.UP, 0.25))


# ---------------------------------------------------------------- the high road

func _high_road() -> void:
	var top := L.ground(-1.0, -27.6)
	_sign(top.x - 6.4, top.z + 0.6, 0.35, "Read the board", "THE HIGH ROAD\n\nTo the FORGE. This road breathes.\nQUIET - MUTTER - ROAR. Cross on the QUIET.\nPEBBLES mean a big one. Do not stand and look for it.\n- S. Grice, Lamps")
	_milestone(20.0, -4.2, "THE FORGE 1/4\n\nUnder it: \"QUARTER OF WHAT\"", 2)
	# vents, one after another, each a little out of step with the last, now on this side of the road and now on that
	var k := 0
	for e: Array in [[29.0, 1.5], [43.0, -1.6], [55.0, 1.4], [67.0, -1.5], [80.0, 0.0]]:
		var v := PyreVent.new(2.3, k * 1.45)
		v.position = (L.on_line(2, e[0], e[1])[0] as Vector3) - Vector3(0, 0.05, 0)
		add_child(v)
		vents.append(v)
		k += 1
	# and some that are only there to be looked at
	for q: Vector2 in [Vector2(40, -44), Vector2(18, -44), Vector2(70, -47), Vector2(-26, -44)]:
		var p := L.ground(q.x, q.y)
		var cone := WorldProps.body(self, p, q.x)
		_part(cone, WorldProps.mesh("py_cone", func() -> Mesh: return CanyonKit.weathered(CanyonKit.lathe([[-0.8, 3.0], [0.3, 1.9], [1.3, 1.05], [1.9, 0.72], [1.8, 0.5], [1.0, 0.4]], 16), 0.24, Vector3(5, 0, 2), 1.6)), "rock_red", Vector3.ZERO, Vector3.ONE * (0.8 + 0.3 * K.rnd(q.x)))
		_part(cone, MeshKit.column([[1.1, 0.42, 0.42], [1.2, 0.36, 0.36]], 10), "glow", Vector3.ZERO, Vector3.ONE * (0.8 + 0.3 * K.rnd(q.x)))
		WorldProps.cyl(cone, 1.2, 1.5)
		K.smoke(self, p + Vector3(0, 1.8, 0), 1.9, Color(0.62, 0.58, 0.57, 0.38), 1.4, 12, 5.0)
	# an old steady breath of hot air under the cliff: as ash, she can go up it and miss out a bend
	var d := Draft.new(Vector3(3.2, 13.0, 3.2), Vector3(0, 24, 0))
	var dp := L.ground(60.5, -58.6)
	d.position = dp + Vector3(0, 6.3, 0)
	add_child(d)
	g.spots["draft"] = [dp + Vector3(0, 0.2, 0), PI]
	# rocks, off the crags over the second leg
	var n := 0
	for s: float in [138.0, 150.0, 163.0, 176.0]:
		var e2: Array = L.on_line(2, s)
		var on: Vector3 = e2[0]
		var way: Vector3 = e2[1]
		var up := Vector3(-way.z, 0, way.x)                      # which side the crag is on
		if up.z > 0.0:
			up = -up
		var from: Vector3 = on + up * 7.0
		from.y = maxf(L.height(from.x, from.z) + 0.6, on.y + 6.0)
		var to: Vector3 = on - up * 10.0
		to.y = L.height(to.x, to.z)
		var f := PyreVent.Falls.new(from, on, to, 2.3, n * 1.35)
		add_child(f)
		falls.append(f)
		n += 1
		for j in 5:                                                # what has come down before lies about under it
			var r: Vector3 = on - up * (3.4 + 0.7 * j) + way * (j - 2.0) * 0.8
			K.boulder(self, L.ground(r.x, r.z), 0.22 + 0.10 * (j % 3), "rock_red", false)
	_milestone(127.0, -4.0, "THE FORGE 1/8\n\nThe rest of it has been knocked off by something big.", 2)
	for s2: float in [104.0, 196.0, 222.0]:
		var e3: Array = L.on_line(2, s2, 3.7)
		K.lamp(g, (e3[0] as Vector3).x, (e3[0] as Vector3).z, 0.6)


# ---------------------------------------------------------------- the crater

func _crater() -> void:
	var c := Vector3(L.CRATER.x, 0, L.CRATER.y)
	c.y = L.COURT_Y - 11.0
	var b := WorldProps.body(self, c)
	# a lid of clinker plates; while the mountain is cold there is only a dull line between them
	var lava := K.mat("glow") if g.warm else Mats.toon(Color(0.30, 0.09, 0.05), {"emission": Color(0.42, 0.07, 0.01), "outline": 0.0, "grain": 0.5, "grain_scale": 1.5})
	WorldProps.part(b, CanyonKit.lathe([[0.18, 8.6], [0.30, 7.6], [0.34, 0.0]], 26), lava, Vector3(0, 0.12, 0))
	for k in 34:
		var f: float = sqrt((k + 0.4) / 34.0)
		var a: float = k * 2.4
		_part(b, WorldProps.mesh("py_plate%d" % (k % 4), func() -> Mesh: return CanyonKit.weathered(MeshKit.round_box(Vector3(2.2, 0.34, 1.9), 0.10, 0.5, 70 + k % 4), 0.12, Vector3(k % 4 * 5.0, 0, 0), 1.4)), "coals_black", Vector3(cos(a) * 7.9 * f, 0.46, sin(a) * 7.9 * f), Vector3(0.95, 1.0, 0.95) * (0.82 + 0.25 * K.rnd(k)), Vector3(0.05 * sin(k), a, 0.05 * cos(k * 2.0)))
	WorldProps.cyl(b, 8.3, 0.62)
	if g.warm:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.45, 0.15)
		l.light_energy = 5.0
		l.omni_range = 26.0
		l.position = c + Vector3(0, 6.0, 0)
		add_child(l)
	K.smoke(self, c + Vector3(-2, 1.0, 1), 9.0 if g.warm else 5.0, Color(0.36, 0.32, 0.33, 0.55 if g.warm else 0.30), 3.4, 20, 10.0).emission_sphere_radius = 4.0
	var cage := CagedPhoenix.new("pyre_crater")
	cage.position = c + Vector3(-2.4, 0.63, -1.8)
	add_child(cage)
	for q: Vector2 in [Vector2(1.4, -5.0), Vector2(-3.9, 3.1)]:
		var sp := ForgeSpitter.new()
		sp.position = c + Vector3(q.x, 0.64, q.y)
		sp.reach = 13.0
		add_child(sp)
	_sign(-46.4, -88.4, -1.2, "Read the board", func() -> String:
		return "THE CRATER\n\nPlease do not throw things in.\nPlease do not climb in after things you have thrown in." + ("" if GameState.flag("freed_pyre_crater") else "\n---\nFlick: \"Shh. Listen. Down there. That's - somebody's CHEEPING.\""))
	g.spots["crater"] = [c + Vector3(3.0, 0.9, 1.0), 0.0]


# ---------------------------------------------------------------- the court, and the door of the Forge

func _court() -> void:
	var y: float = L.COURT_Y
	var d := WorldProps.body(self, Vector3(L.DOOR.x, y, L.DOOR.y + 3.1))
	# two great leaning pillars of columned lava, a lintel, and the door standing between them: iron, in two halves, ajar
	for sx: float in [-1.0, 1.0]:
		for k in 5:
			var x: float = sx * (3.0 + 0.62 * k)
			var tall: float = 7.6 - 0.75 * k + 0.4 * sin(k * 3.0)
			_part(d, MeshKit.tube(PackedVector3Array([Vector3(x, -1.0, 0.5 - 0.15 * k), Vector3(x - sx * 0.12, tall * 0.5, 0.2), Vector3(x - sx * 0.35, tall, 0.0), Vector3(x - sx * 0.35, tall + 0.12, 0.0)]), [0.66, 0.56, 0.52, 0.34], 6), "rock_plain")
		WorldProps.collider(d, Vector3(3.6, 7.0, 1.6), Vector3(sx * 4.4, 3.2, 0.1))
		# braziers on plinths, for show
		WorldProps.box(d, Vector3(1.1, 0.9, 1.1), Vector3(sx * 4.6, 0.35, 3.2), K.mat("block"), Vector3(0, 0.1 * sx, 0), true, 0.06)
		_part(d, WorldProps.mesh("py_basket", func() -> Mesh: return CanyonKit.lathe([[0.55, 0.05], [0.55, 0.50], [0.7, 0.72], [1.15, 0.92], [1.2, 0.95], [1.2, 0.88], [0.72, 0.62]], 12)), "iron", Vector3(sx * 4.6, 0.45, 3.2), Vector3.ONE * 0.62)
		if g.warm:
			g.town._fire(d, Vector3(sx * 4.6, 1.0, 3.2), 1.0, true)
	WorldProps.box(d, Vector3(7.4, 1.25, 1.7), Vector3(0, 6.35, 0.2), K.mat("block"), Vector3(0, 0, 0.012), true, 0.12)
	WorldProps.box(d, Vector3(8.4, 0.45, 2.1), Vector3(0, 7.15, 0.2), K.mat("block"), Vector3(0, 0, -0.008), true, 0.08)
	lintel = Vector3(L.DOOR.x, y + 7.42, L.DOOR.y + 3.5)
	WorldProps.collider(d, Vector3(9.0, 9.0, 1.0), Vector3(0, 4.0, -1.6))
	for k0 in 16:                                 # the mountain, coming forward to hold it
		var side0: float = -1.0 if k0 % 2 == 0 else 1.0
		var up0: float = float(k0 / 2)
		_part(d, K._stone_mesh(k0), "rock_plain", Vector3(side0 * (4.9 + 0.5 * sin(k0 * 2.0)), 0.6 + up0 * 1.05, -1.7 - 0.1 * up0), Vector3(1.9, 1.5, 1.9) * (1.05 + 0.15 * sin(k0 * 3.0)), Vector3(k0, k0 * 1.3, 0))
	for k00 in 6:
		_part(d, K._stone_mesh(k00 + 1), "rock_plain", Vector3(-4.0 + k00 * 1.6, 8.0 + 0.4 * sin(k00 * 2.0), -1.6), Vector3(1.7, 1.2, 1.7), Vector3(k00, k00 * 2.1, 0))
	_door_glow = Mats.toon(Color(0.10, 0.04, 0.03), {"emission": Color(2.2, 0.75, 0.14) if g.warm else Color(0.20, 0.045, 0.01), "outline": 0.0, "rim": 0.0, "grain": 0.4, "grain_scale": 0.8})
	WorldProps.part(d, MeshKit.round_box(Vector3(4.8, 6.0, 0.1), 0.02), _door_glow, Vector3(0, 2.8, -0.75))
	for sx2: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(sx2 * 2.35, 0, 0.0)
		leaf.rotation.y = sx2 * 0.62
		leaf.set_meta("nobake", true)
		d.add_child(leaf)
		_leaves.append([leaf, sx2 * 0.95])          # (ajar; they are hauled wide when she goes in)
		WorldProps.box(leaf, Vector3(2.05, 5.75, 0.2), Vector3(-sx2 * 1.03, 2.88, 0), K.mat("iron_dull"), Vector3.ZERO, false, 0.03)
		for ky in 5:
			WorldProps.box(leaf, Vector3(2.1, 0.2, 0.28), Vector3(-sx2 * 1.03, 0.45 + ky * 1.22, 0), K.mat("rust"), Vector3.ZERO, false, 0.02)
			for kx in 4:
				_part(leaf, WorldProps.ball(), "brass", Vector3(-sx2 * (0.3 + kx * 0.48), 0.45 + ky * 1.22, 0.16), Vector3.ONE * 0.06)
		_part(leaf, MeshKit.ring(0.26, 0.26, Vector2(0.045, 0.045), 18, 6), "brass", Vector3(-sx2 * 1.7, 2.6, 0.24), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	# over it, in iron: a hammer, and a flame standing up out of it
	_part(d, MeshKit.tube(PackedVector3Array([Vector3(0, 5.95, 1.34), Vector3(0, 6.75, 1.34)]), [0.075, 0.07], 7), "brass")
	WorldProps.box(d, Vector3(0.85, 0.34, 0.24), Vector3(0, 6.05, 1.36), K.mat("iron"), Vector3.ZERO, false, 0.04)
	for k2 in 3:
		_part(d, MeshKit.tube(MeshKit.bezier(Vector3(0, 6.7, 1.36), Vector3(0.15 - 0.15 * k2, 6.9, 1.36), Vector3(-0.1 + 0.1 * k2, 7.05, 1.36), Vector3((k2 - 1) * 0.28, 7.35 - absf(k2 - 1.0) * 0.18, 1.36), 6), MeshKit.taper(7, Vector2(0.03, 0.02), Vector2(0.13, 0.03), 0.35), 6), "brass")
	var go := Interactable.new("Go into the Pyre Forge", 2.7, _go_in)
	go.position = Vector3(0, 1.2, 1.3)
	d.add_child(go)
	_door_at = d
	g.spots["door"] = [Vector3(L.DOOR.x, y + 0.2, L.DOOR.y + 5.6), PI]
	# the yard: flagstones, an anvil outside for travellers, a trough, a horseshoe heap, the live clinkers
	for i in 24:
		var a: float = i * 2.4
		var r: float = 1.4 + 1.25 * sqrt(i)
		var q := Vector2(L.COURT.x + cos(a) * r, L.COURT.y + 0.5 + sin(a) * r * 0.75)
		var fl := WorldProps.body(self, L.ground(q.x, q.y), a)
		WorldProps.box(fl, Vector3(1.35 + 0.4 * K.rnd(i), 0.20, 1.1 + 0.3 * K.rnd(i + 40.0)), Vector3(0, -0.01, 0), K.mat("slab"), Vector3(0.01 * sin(i), 0, 0.01), false, 0.05)
	var an := ForgeProps.anvil(1.15)
	an.position = L.ground(-6.4, -93.6) + Vector3(0, 0.55, 0)
	an.rotation.y = 0.7
	add_child(an)
	var stump := WorldProps.body(self, L.ground(-6.4, -93.6))
	_part(stump, MeshKit.column([[-0.2, 0.62, 0.62], [0.1, 0.54, 0.54], [0.56, 0.50, 0.50]], 12), "bark")
	WorldProps.cyl(stump, 0.62, 1.4)
	WorldProps.plaque(stump, Vector3(0.2, 1.1, 0.9), "Look at the anvil", "An anvil on a stump, out in the open, for anybody who had walked up all this way with a loose shoe.\n---\nThere is a mark on its face, worn in by a great many years of somebody resting a hand there while they talked. Your hand goes into it.\n---\nFlick: \"Common size. Hands.\"", 1.8)
	# a painted stone: the girl, in the dress of another age, walking down away from the door
	var slab := WorldProps.body(self, L.ground(8.6, -101.4) - Vector3(0, 0.2, 0), -0.5)
	_part(slab, CanyonKit.weathered(MeshKit.round_box(Vector3(2.5, 3.3, 0.55), 0.2, 0.14, 21), 0.08, Vector3(3, 1, 4)), "pale_slab", Vector3(0, 1.4, 0))
	WorldProps.collider(slab, Vector3(2.5, 3.2, 0.55), Vector3(0, 1.4, 0))
	WorldProps.painting(slab, Vector3(0, 1.62, 0.335), Vector2(2.2, 2.2), Color(0.42, 0.26, 0.16), 3, false, 0.8)
	WorldProps.plaque(slab, Vector3(0, 1.3, 0.9), "Look at the painted stone", "A young woman in a blue smock and a leather apron, a hammer hanging from one hand, coming away from a dark door. Red hair, all the way out behind her. She has just finished something, and she is not looking back at it.\n---\nIn the door, where the paint has gone thin, there is a grey patch, taller than she is. It might be damp.\n---\nFlick: \"It's damp. Let's say it's damp.\"", 2.2)
	# the live clinkers: a crack that has not gone out
	var cp := L.ground(12.6, -91.2)
	var heap := WorldProps.body(self, cp)
	for k4 in 15:
		var a4: float = k4 * 2.4
		var r4: float = 0.85 * sqrt(k4 / 15.0)
		_part(heap, K._stone_mesh(k4), "glow" if k4 % 3 == 0 else "coals_black", Vector3(cos(a4) * r4, 0.10 + 0.22 * (1.0 - r4), sin(a4) * r4), Vector3.ONE * (0.16 + 0.06 * K.rnd(k4)), Vector3(k4, a4, 0))
	WorldProps.cyl(heap, 0.6, 0.35)
	var hl := OmniLight3D.new()
	hl.light_color = Color(1.0, 0.45, 0.12)
	hl.light_energy = 1.6
	hl.omni_range = 5.0
	hl.position = cp + Vector3(0, 0.9, 0)
	add_child(hl)
	var pick := Interactable.new("Pick up a live clinker", 1.8, func() -> void: g.town.take_clinker())
	pick.position = cp + Vector3(0, 0.6, 0)
	add_child(pick)
	g.spots["clinker"] = [cp + Vector3(-1.0, 0.15, 0.9), 2.2]


func _go_in() -> void:
	Threshold.enter(self, "forge", {"at": _door_at.global_position + Vector3(0, 0.1, 0.6), "way": -_door_at.global_basis.z, "leaves": _leaves, "warm": [[_door_glow, Color(0.95, 0.27, 0.04)]], "glow": Color(1.0, 0.50, 0.16), "deep": 1.0, "stand": 1.7,
		"sounds": [[0.0, "block", -9.0, 0.38], [0.05, "stone", -4.0, 0.6], [0.45, "block", -14.0, 0.55], [0.4, "flare", -10.0, 0.6]]})


# ---------------------------------------------------------------- the look-out (rekindle)

func _look_out() -> void:
	var base := L.ground(-13.6, -88.8) - Vector3(0, 0.4, 0)
	var tall := 8.4
	var b := WorldProps.body(self, base)
	_part(b, CanyonKit.weathered(MeshKit.column([[0.0, 2.5, 2.5], [0.8, 2.15, 2.15], [tall - 0.5, 1.95, 1.95], [tall - 0.3, 2.35, 2.35], [tall, 2.35, 2.35]], 18), 0.06, base, 2.0), "block")
	WorldProps.cyl(b, 2.1, tall - 0.3)
	WorldProps.cyl(b, 2.35, 0.35, Vector3(0, tall - 0.35, 0))
	for k in 7:
		var a: float = TAU * k / 9.0 + 4.30
		WorldProps.box(b, Vector3(0.95, 0.55, 0.34), Vector3(cos(a) * 2.15, tall + 0.25, sin(a) * 2.15), K.mat("block"), Vector3(0, -a + PI * 0.5, 0), true, 0.06)
	lookout = base + Vector3(0, tall, 0)
	# the stair winds round it once; most of it has gone
	stair = Broken.new("py_lookout")
	stair.position = base
	stair.centre = Vector3(0.6, 2.6, 3.2)
	stair.reach = 11.0
	add_child(stair)
	var pts := PackedVector3Array()
	var sides := PackedVector3Array()
	var n := 26
	var a0 := 2.6
	var a1 := -2.75
	for i in n + 1:
		var f: float = float(i) / n
		var a2: float = lerpf(a0, a1, f)
		var o := Vector3(cos(a2), 0, sin(a2))
		var gy: float = L.height(base.x + o.x * 3.1, base.z + o.z * 3.1) - base.y
		pts.append(o * 3.05 + Vector3(0, lerpf(gy, tall + 0.02, minf(1.0, f * 1.06)), 0))
		sides.append(o)
	for i2 in n:
		var m: Vector3 = (pts[i2] + pts[i2 + 1]) * 0.5
		var a3: float = lerpf(a0, a1, (i2 + 0.5) / n)
		var st := MeshInstance3D.new()
		st.mesh = WorldProps.mesh("py_tread%d" % (i2 % 3), func() -> Mesh: return MeshKit.round_box(Vector3(1.7, 0.34, 0.78), 0.05, 0.04, 80 + i2 % 3))
		st.material_override = K.mat("block")
		st.position = m - Vector3(0, 0.15, 0)
		st.rotation.y = -a3
		stair.whole.add_child(st)
	stair.whole.add_child(NestwoodVillage.strip_shape(pts, sides, 0.85))
	for k2 in 9:
		var a4: float = lerpf(a0, a1, k2 / 9.0)
		K.boulder(self, L.ground(base.x + cos(a4) * (3.4 + 0.5 * sin(k2 * 2.0)), base.z + sin(a4) * (3.4 + 0.5 * sin(k2 * 2.0))), 0.20 + 0.07 * (k2 % 3), "rock", false)
	stair.mended.connect(func(on: bool) -> void:
		if on:
			GameState.flags["py_held"] = "lookout"
		elif GameState.flags.get("py_held", "") == "lookout":
			GameState.flags.erase("py_held"))
	if GameState.flags.get("py_held", "") == "lookout":
		stair.ready.connect(func() -> void: stair.set_whole(true))
	var c := WorldCache.new("py_lookout", false, 60, "Under the bench on the look-out: a tin of sunstones and a note. \"FOR THE LAMPS ON THE TOP ROAD. S.G. SENIOR.\" There are no lamps on the top road to speak of. He must have retired.")
	c.position = lookout + Vector3(-0.9, 0.0, 0.7)
	c.rotation.y = 2.2
	add_child(c)
	var post := WorldProps.body(self, lookout + Vector3(0.7, 0, 1.0))
	K.beam(post, Vector3(0, 0, 0), Vector3(0, 1.05, 0), 0.06, "iron")
	_part(post, MeshKit.tube(PackedVector3Array([Vector3(-0.05, 1.22, -0.42), Vector3(0, 1.16, 0), Vector3(0.05, 1.08, 0.42)]), [0.05, 0.065, 0.085], 10), "brass")
	WorldProps.plaque(post, Vector3(0, 1.1, -0.3), "Look through the glass", "The circle. The lake, and the tower beside it. The long wall of Sunreach, with the sun on it. A wood, a ruin, a crack in the hills with kites coming out of it.\n---\nYou swing it west. The Roost jumps up so close that you could count the leaves. All the lamps of Hearthvale are lit round its foot.\n---\nOne of them, right under the tree, is not a lamp. It is a place where there is not any light.\n---\nFlick: \"Smudge on the glass.\" He does not sound sure. \"It's a smudge.\"", 1.5)
	WorldProps.plaque(self, base + Vector3(3.6, 1.2, 1.6), "Look at the tower", "A look-out. There was a stair round it. There is a good deal of the stair still here, but it is mostly in the grass.", 2.0)
	g.spots["lookout"] = [L.ground(base.x + cos(a0 + 0.25) * 3.6, base.z + sin(a0 + 0.25) * 3.6) + Vector3(0, 0.3, 0), 0.0]


# ---------------------------------------------------------------- the tank-house (the egg)

## A stone box astride the launder on the Water Shelf. The water goes in by a hole, and out by a hole.
func _tank_house() -> void:
	var c := Vector3(-63.5, L.SHELF_Y, -21.9)
	var floor_y: float = L.SHELF_Y
	var w := 5.4
	var body := func(p: Vector3, yaw: float) -> StaticBody3D:
		var s := StaticBody3D.new()
		s.position = p
		s.rotation.y = yaw
		add_child(s)
		return s
	# front (south), with the door in it; back; and the ends, each with a hole for the water
	var fz: float = c.z + 2.15
	KeepKit.stand(body.call(Vector3(c.x, floor_y - 0.5, fz), 0.0), KeepKit.panel(KeepKit.straight(w), w, func(s: float) -> float: return 3.6, 0.4, [[w * 0.5 + 1.2, 0.55, 0.0, 2.2, 0.3]], 0.06, 0.08), K.mat("wall"))
	KeepKit.stand(body.call(Vector3(c.x, floor_y - 0.5, c.z - 1.55), PI), KeepKit.panel(KeepKit.straight(w), w, func(s: float) -> float: return 3.6, 0.4, [], 0.06, 0.08), K.mat("wall"))
	var deep := 3.7
	var trough_y := 46.23
	for sx: float in [-1.0, 1.0]:
		var e: StaticBody3D = body.call(Vector3(c.x + sx * (w * 0.5 - 0.2), floor_y - 0.5, c.z + 0.3), sx * PI * 0.5)
		# (along the end wall, the launder's middle is 0.7 north of the wall's own middle)
		var mid: float = deep * 0.5 + (0.7 if sx > 0.0 else -0.7)
		KeepKit.stand(e, KeepKit.panel(KeepKit.straight(deep), deep, func(s: float) -> float: return 3.6 + 1.1 * (1.0 - absf(s / deep * 2.0 - 1.0)), 0.4, [[mid, 0.60, trough_y - floor_y + 0.36, trough_y - floor_y + 1.12, 0.12]], 0.05, 0.08), K.mat("wall"))
	var b := WorldProps.body(self, Vector3(c.x, floor_y, c.z + 0.3))
	_part(b, WorldProps.roof_mesh(w + 0.7, deep * 0.5 + 0.45, 1.35), "slate_green", Vector3(0, 2.95, 0))
	WorldProps.collider(b, Vector3(w + 0.4, 0.3, deep + 0.4), Vector3(0, 3.25, 0))
	WorldProps.box(b, Vector3(w - 0.4, 0.2, 1.75), Vector3(0, 0.0, 0.8), K.mat("flag"), Vector3.ZERO, true, 0.03)
	var shelf_y := 0.10
	var ch := WorldCache.new("py_tank", false, 50, "The tank-man's own savings, in a tobacco tin, in a sock, in a box. He thought of everything except how anybody would get in.")
	ch.position = Vector3(c.x - 1.75, floor_y + shelf_y, c.z + 1.35)
	ch.rotation.y = PI * 0.5
	add_child(ch)
	var l := OmniLight3D.new()
	l.light_color = Color(0.7, 0.85, 1.0)
	l.light_energy = 0.9
	l.omni_range = 5.0
	l.position = c + Vector3(0, 2.3, 0.6)
	add_child(l)
	# the door, barred on the inside
	tank_door = Node3D.new()
	tank_door.position = Vector3(c.x + 1.2 - 0.52, floor_y, fz)
	add_child(tank_door)
	var dm := WorldProps.box(tank_door, Vector3(1.04, 2.0, 0.1), Vector3(0.52, 0.95, 0), K.mat("timber"), Vector3.ZERO, false, 0.02)
	dm.set_meta("nobake", true)
	for y: float in [0.4, 1.5]:
		WorldProps.box(tank_door, Vector3(0.95, 0.1, 0.14), Vector3(0.52, y, 0), K.mat("iron"), Vector3.ZERO, false, 0.01)
	var ds := StaticBody3D.new()
	tank_door.add_child(ds)
	_tank_shape = WorldProps.collider(ds, Vector3(1.1, 2.3, 0.14), Vector3(0.52, 1.1, 0))
	_tank_bar = Interactable.new("Lift the bar", 1.3, _open_tank)
	_tank_bar.position = Vector3(c.x + 1.2, floor_y + 0.9, fz - 0.75)
	add_child(_tank_bar)
	if GameState.flag("py_tank"):
		_tank_shape.disabled = true
		tank_door.rotation.y = -1.9
		_tank_bar.enabled = false
	WorldProps.plaque(self, Vector3(c.x - 0.6, floor_y + 1.0, fz + 0.7), "Read the door", func() -> String:
		return "TANK-HOUSE. PRIVATE.\n\nBarred on the inside. The launder goes in through a hole in one end and out through a hole in the other, and neither of them is any bigger than a loaf.\n---\nA note on the door: \"GONE TO DINNER. LET MYSELF OUT WITH THE WATER.\"", 1.5)
	g.spots["tank"] = [Vector3(c.x - 0.4, floor_y + 0.2, c.z + 1.1), 0.0]
	g.spots["tank_door"] = [Vector3(c.x + 1.2, floor_y + 0.2, fz + 1.2), PI]


func _open_tank() -> void:
	GameState.flags["py_tank"] = true
	_tank_bar.enabled = false
	_tank_shape.set_deferred("disabled", true)
	Sfx.play("stone", -7.0, 1.5)
	create_tween().tween_property(tank_door, "rotation:y", -1.9, 0.8).set_trans(Tween.TRANS_SINE)
	GameState.save_game()


# ---------------------------------------------------------------- the ropeway

func _bucket_mesh(n: Node3D) -> void:
	_part(n, WorldProps.mesh("py_bucket", func() -> Mesh: return CanyonKit.lathe([[-0.06, 0.05], [-0.06, 0.66], [0.1, 0.78], [0.72, 0.92], [0.78, 0.95], [0.78, 0.88], [0.12, 0.72], [0.0, 0.6], [0.0, 0.02]], 14)), "rust")
	for y: float in [0.2, 0.62]:
		_part(n, MeshKit.ring(0.82 + 0.12 * y, 0.82 + 0.12 * y, Vector2(0.025, 0.05), 20, 5), "iron", Vector3(0, y, 0))
	for sx: float in [-1.0, 1.0]:
		K.beam(n, Vector3(sx * 0.92, 0.6, 0), Vector3(sx * 0.86, 2.3, 0), 0.035, "iron")
	K.beam(n, Vector3(-0.86, 2.3, 0), Vector3(0.86, 2.3, 0), 0.04, "iron")
	K.beam(n, Vector3(0, 2.3, 0), Vector3(0, 3.2, 0), 0.035, "iron")
	_part(n, MeshKit.ring(0.17, 0.17, Vector2(0.04, 0.04), 14, 5), "iron", Vector3(0, 3.33, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	WorldProps.bake(n)


func _ropeway() -> void:
	var a := L.ground(8.0, 27.6) + Vector3(0, 0.95, 0)                   # where she stands in the bucket, at each end
	var z := L.ground(20.0, 98.5) + Vector3(0, 0.95, 0)
	var up := Vector3(0, 3.5, 0)
	for e: Array in [[a, 1.0], [z, -1.0]]:
		var p: Vector3 = e[0]
		var low := L.ground(p.x, p.z)
		var way: Vector3 = (z - a).normalized() * float(e[1])
		way.y = 0
		var yaw: float = atan2(way.x, way.z)
		var b := WorldProps.body(self, low, yaw)
		# a stage with three steps to it, and a gallows for the rope
		K.planking(b, Vector3(0, 0.9, -2.9), Vector3(0, 0.9, -1.05), 2.6)
		for sx: float in [-1.15, 1.15]:
			for sz: float in [-2.8, -1.2]:
				K.beam(b, Vector3(sx, -0.8, sz), Vector3(sx, 0.8, sz), 0.09)
			K.baulk(b, Vector3(sx * 1.35, -1.0, -0.6), Vector3(sx * 1.2, 5.1, -0.599), 0.24, 0.24, "timber", true)
			K.beam(b, Vector3(sx * 1.35, -0.6, -3.4), Vector3(sx * 1.2, 4.7, -0.7), 0.10)
		K.baulk(b, Vector3(-1.8, 5.1, -0.6), Vector3(1.8, 5.1, -0.6), 0.24, 0.28)
		var run := 4.0                                 # as long a flight as the ground asks for
		for tries in 4:
			run = 2.9 + maxf(0.6, 0.92 - (L.height(low.x - way.x * run, low.z - way.z * run) - low.y)) / 0.72
		var fl := PackedVector3Array()
		var y0: float = L.height(low.x - way.x * run, low.z - way.z * run) - low.y + 0.02
		var n0: int = maxi(3, int((0.92 - y0) / 0.3))
		for q0 in n0 + 1:
			fl.append(Vector3(0, lerpf(y0, 0.92, float(q0) / n0), lerpf(-run, -2.9, float(q0) / n0)))
		KeepKit.steps(b, fl, 1.7, y0 - 0.8, "block")
		var pull := Node3D.new()
		pull.position = low + Vector3(0, 4.55, 0)
		pull.rotation.y = yaw
		add_child(pull)
		_part(pull, MeshKit.ring(0.62, 0.62, Vector2(0.06, 0.07), 22, 6), "iron", Vector3(0, 0, -0.6), Vector3.ONE, Vector3(0, 0, 0))
		for k in 4:
			K.beam(pull, Vector3(0, 0, -0.6), Vector3(cos(k * PI * 0.5) * 0.6, 0, -0.6 + sin(k * PI * 0.5) * 0.6), 0.03, "iron")
		var it := Interactable.new("Climb in the bucket", 1.9, _ride_rope.bind(float(e[1]) < 0.0))
		it.position = low + Vector3(0, 1.7, 0) - way * 1.5
		add_child(it)
		g.spots["rope_top" if float(e[1]) > 0.0 else "rope_foot"] = [low - way * 1.9 + Vector3(0, 1.05, 0), yaw]
	# the pylon half-way
	var side := Vector3((z - a).z, 0, -(z - a).x).normalized()
	var f := 0.49
	var top: Vector3 = a.lerp(z, f) + up
	var foot := L.ground(top.x, top.z)
	var py := WorldProps.body(self, Vector3(foot.x, 0, foot.z) + side * 0.62, atan2(side.x, side.z) + PI * 0.5)
	for sx2: float in [-1.0, 1.0]:
		for sz2: float in [-1.0, 1.0]:
			K.baulk(py, Vector3(sx2 * 3.4, foot.y - 1.2, sz2 * 1.5), Vector3(sx2 * 2.5, top.y + 0.4, sz2 * 0.25 + 0.001), 0.24, 0.24, "timber", true)
		# (braced only as far up as the buckets do not go: they pass between the legs)
		var h: float = top.y - foot.y
		var free: float = (h - 4.6) / h
		for k2 in 4:
			var f0: float = free * k2 / 4.0
			var f1: float = free * (k2 + 1) / 4.0
			K.beam(py, Vector3(sx2 * lerpf(3.4, 2.5, f0), foot.y + h * f0, -lerpf(1.5, 0.25, f0)), Vector3(sx2 * lerpf(3.4, 2.5, f1), foot.y + h * f1, lerpf(1.5, 0.25, f1)), 0.08)
			K.beam(py, Vector3(-sx2 * lerpf(3.4, 2.5, f0), foot.y + h * f0, 0), Vector3(sx2 * lerpf(3.4, 2.5, f1), foot.y + h * f1, 0), 0.085)
			if sx2 > 0.0:
				K.beam(py, Vector3(-lerpf(3.4, 2.5, f1), foot.y + h * f1, 0), Vector3(lerpf(3.4, 2.5, f1), foot.y + h * f1, 0), 0.10)
	K.baulk(py, Vector3(-3.0, top.y + 0.45, 0), Vector3(3.0, top.y + 0.45, 0), 0.26, 0.28)
	for sr: float in [-0.62, 0.62]:
		_part(py, MeshKit.ring(0.20, 0.20, Vector2(0.05, 0.05), 14, 5), "iron", Vector3(sr, top.y + 0.22, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	var line := PackedVector3Array()
	for i in 25:
		var t: float = i / 24.0
		var sag: float = 1.5 * sin(fposmod(t / 0.49 if t < 0.49 else (t - 0.49) / 0.51, 1.0001) * PI)
		line.append(a.lerp(z, t) - Vector3(0, sag, 0))
	for s: float in [0.0, 1.24]:
		var rp := PackedVector3Array()
		var fat: Array = []
		for q in line:
			rp.append(q + up + side * s)
			fat.append(0.028)
		var cable := WorldProps.part(self, MeshKit.tube(rp, fat, 5), K.mat("iron"))
		cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bucket = Node3D.new()
	_bucket.position = a
	add_child(_bucket)
	_bucket_mesh(_bucket)
	for t2: float in [0.22, 0.63, 0.82]:              # others, hanging on the other rope
		var o := Node3D.new()
		o.position = a.lerp(z, t2) - Vector3(0, 1.5 * sin((t2 / 0.49 if t2 < 0.49 else (t2 - 0.49) / 0.51) * PI), 0) + side * 1.24
		add_child(o)
		_bucket_mesh(o)
	ropeway = PyreRide.new(line, 13.0, _bucket)
	add_child(ropeway)
	ropeway.arrived.connect(func() -> void:
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		var at: Array = g.spots["rope_top" if ropeway.back else "rope_foot"]
		ember.global_position = at[0]
		Sfx.play("block", -9.0, 0.6))


func _ride_rope(from_foot: bool) -> void:
	if not PyreWater.running():
		g.say("Ore went down in these, and dinners came up. The rope runs off the great wheel, and the great wheel is not going.")
		return
	if ropeway.going:
		return
	Sfx.play("ring", -8.0, 0.8)
	ropeway.start(from_foot)
	if not GameState.flag("py_said_rope"):
		GameState.flags["py_said_rope"] = true
		GameState.toast("Hold on to the sides")


# ---------------------------------------------------------------- the Ash Run

func _ash_run() -> void:
	# down the gully, over each lip in a hop, and out on to the grass at the edge of the town
	var ctl: Array[Vector3] = [Vector3(11.8, 0, -87.2), Vector3(17, 0, -86.4), Vector3(21, 0, -84), Vector3(27, 0, -80), Vector3(33.5, 0, -74.6), Vector3(38, 0, -68), Vector3(42, 0, -62), Vector3(49, 0, -54), Vector3(53, 0, -48), Vector3(56, 0, -41), Vector3(57, 0, -34), Vector3(56, 0, -24), Vector3(53, 0, -17.8), Vector3(51, 0, -11), Vector3(49, 0, -5.5)]
	var pts := L.smooth(ctl, 1.0)
	for i in pts.size():
		pts[i].y = L.height(pts[i].x, pts[i].z)
	# she cannot fall faster than she falls: where the ground drops away, the line sails out over it
	for i2 in range(1, pts.size()):
		var flat: float = Vector2(pts[i2].x - pts[i2 - 1].x, pts[i2].z - pts[i2 - 1].z).length()
		pts[i2].y = maxf(pts[i2].y, pts[i2 - 1].y - flat * 1.05)
	for pass_ in 4:
		for i3 in range(1, pts.size() - 1):
			pts[i3].y = maxf(L.height(pts[i3].x, pts[i3].z), (pts[i3 - 1].y + pts[i3].y + pts[i3 + 1].y) / 3.0)
	_tray = Node3D.new()
	add_child(_tray)
	_part(_tray, MeshKit.tube(PackedVector3Array([Vector3(0, 0.03, -0.85), Vector3(0, 0.02, -0.4), Vector3(0, 0.02, 0.45), Vector3(0, 0.12, 0.8), Vector3(0, 0.32, 0.98)]), [Vector2(0.26, 0.022), Vector2(0.32, 0.024), Vector2(0.32, 0.024), Vector2(0.27, 0.022), Vector2(0.12, 0.018)], 10), "red_paint")
	for z: float in [-0.35, 0.35]:
		WorldProps.box(_tray, Vector3(0.6, 0.04, 0.08), Vector3(0, 0.055, z), K.mat("iron"), Vector3.ZERO, false, 0.0)
	WorldProps.bake(_tray)
	var home: Vector3 = pts[0]
	var way: Vector3 = (pts[2] - pts[0]).normalized()
	_tray.position = home
	_tray.rotation.y = atan2(way.x, way.z)
	board = PyreRide.new(pts, 12.5, _tray)
	board.ease_ends = false
	board.tilts = true
	add_child(board)
	var dust: CPUParticles3D = K.motes(Color(0.50, 0.46, 0.47), 60, 2.6, 0.5, 1.1)
	dust.position = Vector3(0, 0.1, -0.7)
	_tray.add_child(dust)
	board.dust = dust
	board.arrived.connect(func() -> void:
		Sfx.play("rustle", -4.0, 0.6)
		get_tree().create_timer(1.2).timeout.connect(func() -> void:
			if not board.going:
				_tray.global_position = home
				_tray.rotation = Vector3(0, atan2(way.x, way.z), 0)))
	var it := Interactable.new("Go down on the ash-board", 1.9, func() -> void:
		board.start()
		if not GameState.flag("py_said_run"):
			GameState.flags["py_said_run"] = true
			GameState.toast("Flick: \"WHAT ARE WE DOING\""))
	it.position = home + Vector3(0, 0.6, 0)
	add_child(it)
	g.spots["run"] = [home + Vector3(-0.7, 0.2, 0.9), 0.9]
	_sign(16.4, -93.0, -0.9, "Read the board", "THE ASH RUN\n\nOne way: DOWN. To Cinderford, quicker than you would like.\nThe board belongs to the Grice family. It finds its own way back up. Nobody asks how.")
	# marker poles down the gully, with rags on
	var cl := CanyonKit.Cloth.new()
	var b := WorldProps.body(self, Vector3.ZERO)
	for i4 in range(6, pts.size() - 16, 9):
		var d: Vector3 = (pts[i4 + 1] - pts[i4 - 1])
		d.y = 0
		d = d.normalized()
		for sx: float in [-1.0, 1.0]:
			var p: Vector3 = pts[i4] + Vector3(-d.z, 0, d.x) * sx * 2.7
			p.y = L.height(p.x, p.z)
			if L.lie(p.x, p.z).r > 0.2:
				continue
			K.beam(b, p - Vector3(0, 0.3, 0), p + Vector3(0.05, 1.7, 0), 0.035, "dead")
			cl.strip(p + Vector3(0.05, 1.65, 0), p + Vector3(0.05, 1.35, 0), p + Vector3(0.65, 1.5, 0.12), p + Vector3(0.6, 1.36, 0.12), Color(0.80, 0.24, 0.14) if sx > 0.0 else Color(0.93, 0.88, 0.76), 4)
	CanyonKit.hang(self, cl, "cloth", 90.0)


func _stones() -> void:
	VillageBuild.kept_stone(self, "py_s_lintel", 20, lintel + Vector3(0.6, 0.02, 0))
	VillageBuild.kept_stone(self, "py_s_thumb", 20, L.ground(L.THUMB.x, L.THUMB.y))
	K.crag(self, L.ground(L.THUMB.x - 2.0, L.THUMB.y + 1.6), 1.3, 0.6, false)
	WorldProps.plaque(self, lintel + Vector3(-1.2, 0.8, 0), "Look at what is scratched here", "Up on top of the lintel, where nobody could possibly read it, in a smith's square hand:\n\nMIND YOUR HEAD.\n---\nFlick: \"...How did she get UP here?\"", 1.8)


# ---------------------------------------------------------------- what is said on the way

func _process(delta: float) -> void:
	_look_t -= delta
	if _look_t > 0.0:
		return
	_look_t = 0.3
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or GameState.message_text != "" or ember.frozen or not ember.is_on_floor():
		return
	var p: Vector3 = ember.global_position
	if not GameState.flag("py_door") and p.y > 83.0 and Vector2(p.x, p.z).distance_to(L.DOOR) < 13.5 and not g.warm:
		GameState.flags["py_door"] = true
		g.say("It is not so much a door as a piece of the mountain that has been told to be one. It stands open by a hand's breadth. Out of the gap comes a very little warm air, and a smell of iron.\n---\nFlick: \"That's the last of it, that. That's all the warm there is. ...Somebody ought to go in and see to it.\"")
		g.goal()
		GameState.save_game()
	elif not GameState.flag("py_view") and p.y > 77.0 and p.x > -30.0:
		GameState.flags["py_view"] = true
		g.say("You make the mistake of looking back.\n---\nThe whole field is down there. All of it. Every road you have walked is a thread, and you could cover the stone circle with a fingernail.\n---\nFlick: \"We're UP. We're so UP. I've never been this up. ...I'm a BIRD.\"")
	elif not GameState.flag("py_vented") and p.y > 56.0 and p.y < 60.0 and p.x > 12.0 and not g.warm:
		GameState.flags["py_vented"] = true
		g.say("Flick: \"It's warm up here! It all comes out at the TOP. No wonder there's none left for - Ember. Ember, the ground just MUTTERED at us.\"")
