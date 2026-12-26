class_name KeepYards
extends RefCounted
## Everything round the inner ward: the outer ward, the barracks, the stable yard, the dead garden, the kitchen yard
## and washhouse, the back lane, and the graveyard with its chapel and the one person who still lives here.

const L := preload("res://scripts/world/keep_land.gd")
const K := preload("res://scripts/world/keep_kit.gd")
const COTTAGE := Vector2(52.5, -27.0)
const HOME_YAW := 1.25                    # Agnes's door looks a little south of east
const WASH := Vector2(-39.0, -86.0)

var g: KeepGrounds
var agnes: Villager
var window: Broken
var stone: Broken
var board: Broken
var wash: KeepDrain
var slab_it: Interactable
var glow: MeshInstance3D                  # the window's light on the floor
var moon_mat: ShaderMaterial
var _blooms: Array = []
var _twigs: Array = []


func _init(grounds: KeepGrounds) -> void:
	g = grounds
	_outer_ward()
	_barracks()
	_stables()
	g.lap("wards")
	_garden()
	g.lap("garden")
	_kitchen()
	_lane()
	g.lap("kitchen")
	_graveyard()
	g.lap("graves")
	_chapel()
	_home()
	g.lap("chapel")
	_dead_trees()


static func at_curve(run: Array, near: Vector2) -> float:
	return (run[2] as Curve2D).get_closest_offset(near)


## A low wall across the country between two places, with archways where paths go through.
func _garden_wall(pts: Array, h: float, arches: Array, dips: Array = [], material: String = "wall") -> void:
	var run: Array = K.along(g, pts, 1.0)
	var holes: Array = []
	for a: Vector2 in arches:
		holes.append([at_curve(run, a), 1.55, 0.0, 1.0 + 2.0, 1.1])
	var top := func(s: float) -> float:
		var y: float = (K.crest(h + 1.0, 0.6, float((pts[0] as Vector2).x), dips) as Callable).call(s)
		for o: Array in holes:
			y = maxf(y, 5.2 - maxf(0.0, absf(s - float(o[0])) - 1.9) * 2.2)
		return y
	var b := WorldProps.body(g, Vector3.ZERO)
	K.stand(b, K.panel(run[0], run[1], top, 0.85, holes, 0.12, 0.25), K.mat(material))


# ---------------------------------------------------------------- the outer ward

func _outer_ward() -> void:
	# a wagon that was being loaded, and what it was being loaded with
	WorldProps.cart(g, 17.0, 72.0, 0.9, false)
	var b := WorldProps.body(g, WorldProps.gnd(g, 20.0, 74.5), 0.4)
	for k in 5:
		WorldProps.box(b, Vector3(0.8, 0.55, 0.6), Vector3(K.rnd(k * 9.0) * 3.0, 0.26, k * 0.95 - 1.6), K.mat("char"), Vector3(0, k * 1.3, 0.1 * (k % 2)))
	WorldProps.plaque(b, Vector3(0, 0.8, 0), "Look in the boxes", "Blankets, folded. Candles, run together. A wooden horse, a cheese, somebody's good shoes.\n\nIt is what you would grab if you were told to take what you could carry, and you had about a minute.", 2.4)
	# the well in the middle of the ward: a ring of stone and half a roof
	var w := WorldProps.body(g, WorldProps.gnd(g, -15.0, 66.0) - Vector3(0, 0.3, 0), 0.3)
	K.stand(w, K.panel(K.circle(1.35), TAU * 1.35, K.crest(1.25, 0.12, 2.0), 0.45, [], 0.06), K.mat("wall"))
	WorldProps.part(w, MeshKit.column([[0.55, 1.15, 1.15], [0.56, 1.1, 1.1]], 16), K.mat("dark"))
	WorldProps.cyl(w, 1.5, 1.1)
	K.beam(w, Vector3(-1.5, 0, 0), Vector3(-1.4, 3.1, 0.1), 0.13)
	K.beam(w, Vector3(1.5, 0, 0), Vector3(1.5, 2.2, -0.1), 0.13)
	K.beam(w, Vector3(-1.6, 3.0, 0.1), Vector3(1.9, 1.9, -0.2), 0.10, false)
	WorldProps.plaque(w, Vector3(0, 1.3, 0), "Look down the well", "Ash, to within an arm's length of the top. A rope goes down into it, and it is still tight.\n---\nFlick: \"Don't pull it. ...I'm just saying, in the whole history of ropes that go into holes, name one that was good news.\"", 2.4)
	# where the way in comes out: a plan of the place, dropped and smashed
	board = Broken.new("kg_plan")
	board.position = WorldProps.gnd(g, 7.4, 88.0)
	board.rotation.y = -2.5
	WorldProps.part(board.ruin, MeshKit.column([[-0.4, 0.62, 0.42], [0.35, 0.55, 0.36], [0.42, 0.45, 0.28]], 10), K.mat("grave"))
	for k2 in 6:
		WorldProps.box(board.ruin, Vector3(0.62, 0.12, 0.5), Vector3(cos(k2 * 1.9) * 1.1, 0.06, 0.5 + sin(k2 * 1.9) * 0.8), K.mat("grave"), Vector3(0.1 * sin(k2 * 2.0), k2, 0.1), false, 0.08)
	WorldProps.part(board.whole, MeshKit.column([[-0.4, 0.62, 0.42], [0.35, 0.55, 0.36], [0.42, 0.45, 0.28]], 10), K.mat("grave"))
	for k3 in 6:
		WorldProps.box(board.whole, Vector3(0.70, 0.76, 0.16), Vector3((k3 % 3 - 1) * 0.70, 0.86 + (k3 / 3) * 0.75, 0), K.mat("grave"), Vector3(-0.08, 0, 0), false, 0.03)
	for k4 in 9:
		var q: Vector2 = [Vector2(0, 0.5), Vector2(0, 0.1), Vector2(0.65, 0.35), Vector2(0.75, 0.0), Vector2(0.4, -0.4), Vector2(-0.4, -0.4), Vector2(-0.6, 0.1), Vector2(-0.45, 0.45), Vector2(0, -0.5)][k4]
		WorldProps.part(board.whole, WorldProps.ball(), K.mat("soot"), Vector3(q.x, 1.24 + q.y, 0.10 - q.y * 0.08), Vector3(0.12, 0.10, 0.02) * (1.6 if k4 == 0 else 1.0))
	WorldProps.collider(board.whole, Vector3(2.1, 1.7, 0.3), Vector3(0, 1.1, 0))
	WorldProps.cyl(board.ruin, 0.5, 0.5)
	board.centre = Vector3(0, 0.9, 0)
	g.add_child(board)
	WorldProps.plaque(board, Vector3(0, 0.9, 0.6), "Look at the stone", func() -> String:
		if board.on:
			return "A plan of the keep, cut in slate for visitors:\n\nHALL to the north, up the ramp and through the drop-gate. BARRACKS east about. STABLES west about, and the GARDEN beyond them, and the KITCHENS beyond that. GRAVES and CHAPEL behind the hall.\n---\nLow down in one corner, scratched with a knife-point: \"When the sun comes through the rose it lies on the stone Brother Odo doesn't want you to ask about.\""
		return "It was a slab of slate as big as a door, with something cut in it. Now it is a great many slabs. You can make out HALL, and STAB, and YOU ARE.\n---\nFlick: \"'You are.' Well. It's got that right.\"", 2.4)
	for h: Array in [[-24.0, 84.0, 2.2, 1.3], [30.0, 78.0, 1.7, 1.0], [40.0, 34.0, 2.0, 1.1], [-30.0, 30.0, 1.9, 1.1], [26.0, 20.0, 1.5, 0.9], [84.0, 48.0, 2.1, 1.2], [-46.0, 78.0, 1.8, 1.0], [82.0, -4.0, 1.6, 0.9]]:
		K.heap(g, h[0], h[1], h[2], h[3])
	for k5 in 34:
		var a: float = k5 * 2.399
		var r: float = 52.0 + fposmod(k5 * 13.7, 44.0)
		var p := Vector2(sin(a), cos(a)) * r
		if L.path(p.x, p.y) > 0.3 or L.beyond_inner(p.x, p.y) < 5.0 or not g.free_of_works(p, 2.0):
			continue
		K.drift(g, p.x, p.y, 1.8 + fposmod(k5 * 0.7, 1.9), 0.30 + fposmod(k5 * 0.13, 0.28), a)
	# what a garrison leaves out overnight: racks, butts, barrels, a trough, cold braziers
	for e: Array in [[34.0, 56.0, 0.3], [70.0, 50.0, -0.9], [-20.0, 47.0, 0.2]]:
		var rack := WorldProps.body(g, WorldProps.gnd(g, e[0], e[1]), e[2])
		for sx: float in [-1.1, 1.1]:
			K.beam(rack, Vector3(sx, -0.1, -0.35), Vector3(sx, 1.35, 0.1), 0.06, false)
			K.beam(rack, Vector3(sx, -0.1, 0.45), Vector3(sx, 1.35, 0.0), 0.06, false)
		K.beam(rack, Vector3(-1.25, 1.25, 0.05), Vector3(1.3, 1.25, 0.05), 0.055, false)
		WorldProps.collider(rack, Vector3(2.5, 1.3, 0.6), Vector3(0, 0.65, 0))
		for m in 5:
			if (m + int(absf(e[0]))) % 4 == 0:
				continue
			WorldProps.part(rack, MeshKit.tube(PackedVector3Array([Vector3(-0.9 + m * 0.45, 0, 0.45), Vector3(-0.9 + m * 0.45 + 0.03, 1.2, 0.12), Vector3(-0.9 + m * 0.45 + (0.28 if m == 3 else 0.05), 2.1, -0.1)]), [0.025, 0.025, 0.022], 5), K.mat("char"))
			WorldProps.part(rack, MeshKit.gem(4, 0.5, 2.0, 0.6, 0.05), K.mat("rust"), Vector3(-0.9 + m * 0.45 + (0.28 if m == 3 else 0.05), 2.2, -0.1), Vector3(0.10, 0.11, 0.04))
	for e2: Array in [[24.0, 41.0, -0.5], [28.5, 42.5, -0.5]]:
		var butt := WorldProps.body(g, WorldProps.gnd(g, e2[0], e2[1]), e2[2])
		WorldProps.part(butt, MeshKit.tube(PackedVector3Array([Vector3(0, 1.15, -0.16), Vector3(0, 1.17, 0.16)]), [0.78, 0.74], 18), K.mat("hedge"), Vector3.ZERO, Vector3.ONE, Vector3(-0.08, 0, 0))
		for m2 in 2:
			WorldProps.part(butt, MeshKit.ring(0.26 + m2 * 0.24, 0.26 + m2 * 0.24, Vector2(0.03, 0.012), 22, 5), K.mat("ash"), Vector3(0, 1.17, 0.18), Vector3.ONE, Vector3(PI * 0.5 - 0.08, 0, 0))
		for sx3: float in [-0.5, 0.5]:
			K.beam(butt, Vector3(sx3, -0.1, 0.25), Vector3(sx3 * 0.8, 1.9, -0.22), 0.06, false)
		WorldProps.collider(butt, Vector3(1.4, 1.9, 0.5), Vector3(0, 0.95, 0))
		for m3 in 3:
			var hit := Vector3(K.rnd(m3 * 9.0, float(e2[0])) * 0.8, 1.17 + K.rnd(m3 * 9.0, 4.0 + float(e2[0])) * 0.8, 0.1)
			WorldProps.part(butt, MeshKit.tube(PackedVector3Array([hit, hit + Vector3(0.05, 0.10, 0.62)]), [0.012, 0.012], 4), K.mat("char"))
	for br: Array in [[-10.0, 40.0], [10.0, 40.0], [-9.0, 82.0], [88.0, 20.0], [8.5, -50.0], [-8.5, -50.0]]:
		var cold := WorldProps.body(g, WorldProps.gnd(g, br[0], br[1]))
		cold.rotation.z = K.rnd(float(br[0]) * 5.0, float(br[1])) * 0.25
		WorldProps.part(cold, MeshKit.column([[0.0, 0.34, 0.34], [0.12, 0.20, 0.20], [0.9, 0.16, 0.16], [1.0, 0.46, 0.46], [1.25, 0.58, 0.58], [1.22, 0.5, 0.5], [1.10, 0.4, 0.4]], 12), K.mat("rust"))
		WorldProps.part(cold, WorldProps.ball(), K.mat("ash"), Vector3(0, 1.14, 0), Vector3(0.45, 0.12, 0.45))
		WorldProps.cyl(cold, 0.5, 1.3)
	for bb: Array in [[22.0, 66.0], [23.0, 67.1], [-44.0, 60.0], [47.0, 70.5], [-56.0, 47.5]]:
		WorldProps.barrel(g, bb[0], bb[1])
	# banner poles down the way to the gate, one with a rag of its banner left
	for k6 in 4:
		var side: float = -1.0 if k6 % 2 == 0 else 1.0
		var z: float = 46.0 - (k6 / 2) * 11.0
		var pole := WorldProps.body(g, WorldProps.gnd(g, side * 7.6, z), side)
		pole.rotation.z = [0.06, -0.16, 0.03, 0.22][k6]
		WorldProps.part(pole, MeshKit.column([[-0.3, 0.14, 0.14], [0.2, 0.10, 0.10], [[5.4, 3.1, 6.0, 4.2][k6], 0.05, 0.05]], 7), K.mat("char"))
		WorldProps.cyl(pole, 0.12, 3.0)
		if k6 == 2 or k6 == 0:
			var flap := WorldSway.new()
			flap.position = Vector3(0, 5.2, 0)
			flap.axis = Vector3.UP
			flap.amount = 0.3
			pole.add_child(flap)
			WorldProps.part(flap, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.5, -0.2, 0.05), Vector3(1.0, -0.6, 0), Vector3(1.3, -1.3, 0.05)]), [Vector2(0.012, 0.55), Vector2(0.012, 0.50), Vector2(0.012, 0.32), Vector2(0.012, 0.04)], 6, Vector3.BACK), WorldProps.cloth(Color(0.42, 0.13, 0.11), Color(0.16, 0.10, 0.10)))


# ---------------------------------------------------------------- the barracks: eight beds and no roof

func _barracks() -> void:
	var yaw: float = -2.42
	var y: float = g.height_at(L.BARRACKS.x, L.BARRACKS.y)
	var b := WorldProps.body(g, Vector3(L.BARRACKS.x, y - 1.0, L.BARRACKS.y), yaw)
	var ln := 19.0
	var dp := 8.4
	var win := func(xs: Array) -> Array:
		var out: Array = []
		for x: float in xs:
			out.append([x, 0.55, 2.3, 3.5, 0.5])
		return out
	K.stand(b, K.panel(KeepDrain._line(Vector3(-ln * 0.5, 0, dp * 0.5), Vector3(ln * 0.5, 0, dp * 0.5)), ln, K.crest(4.4, 0.7, 11.0, [[15.5, 2.6, 2.2]]), 0.8, [[8.0, 1.35, 0.0, 3.3, 0.9]] + win.call([2.4, 4.8, 11.6]), 0.10, 0.25), K.mat("wall"))
	K.stand(b, K.panel(KeepDrain._line(Vector3(ln * 0.5, 0, -dp * 0.5), Vector3(-ln * 0.5, 0, -dp * 0.5)), ln, K.crest(5.0, 0.7, 12.0, [[6.0, 3.4, 2.0]]), 0.8, win.call([2.6, 9.4, 13.0, 16.4]), 0.10, 0.25), K.mat("wall_dark"))
	for sx: float in [-1.0, 1.0]:
		K.stand(b, K.panel(KeepDrain._line(Vector3(sx * ln * 0.5, 0, -sx * dp * 0.5), Vector3(sx * ln * 0.5, 0, sx * dp * 0.5)), dp, func(s: float) -> float: return 4.6 + 2.6 * (1.0 - absf(s / dp * 2.0 - 1.0)) * (1.0 if sx < 0.0 else 0.35) + K.rnd(s * 4.0, sx * 9.0) * 0.8, 0.8, [], 0.10, 0.25), K.mat("wall"))
	WorldProps.part(b, MeshKit.round_box(Vector3(ln - 0.6, 0.3, dp - 0.6), 0.05, 0.02), K.mat("flag"), Vector3(0, 0.95, 0))
	WorldProps.collider(b, Vector3(ln - 0.6, 0.3, dp - 0.6), Vector3(0, 0.95, 0))
	WorldProps.box(b, Vector3(3.0, 0.4, 1.8), Vector3(-1.5, 0.84, dp * 0.5 + 0.6), K.mat("flag"), Vector3(0.05, 0, 0), true, 0.06)
	# rafters: two still up, the rest where they fell
	for k in 6:
		var x2: float = -8.0 + k * 3.2
		if k == 0 or k == 1:
			K.beam(b, Vector3(x2, 4.8, -dp * 0.5), Vector3(x2, 6.7, 0), 0.17, false)
			K.beam(b, Vector3(x2, 6.7, 0), Vector3(x2, 4.6, dp * 0.5), 0.17, false)
		elif k > 3:
			K.beam(b, Vector3(x2, 5.2, -dp * 0.5), Vector3(x2 + 0.8, 1.2, 2.4 - k * 0.3), 0.18)
	# beds, both sides, made; blankets gone to ash with the folds still in
	for k2 in 8:
		var bx: float = [-7.6, -4.9, 2.4, 5.2][k2 % 4]
		var side: float = -1.0 if k2 < 4 else 1.0
		if side > 0.0 and (k2 % 4) == 1:
			continue
		var tipped: bool = k2 == 3
		var bed := Node3D.new()
		bed.position = Vector3(bx, 1.1, side * 2.45)
		bed.rotation = Vector3(0, K.rnd(k2 * 8.0) * 0.2 + (0.0 if side < 0.0 else PI), 1.4 if tipped else 0.0)
		b.add_child(bed)
		for px: float in [-0.5, 0.5]:
			for pz: float in [-1.0, 1.0]:
				WorldProps.part(bed, MeshKit.column([[0.0, 0.05, 0.05], [0.95 if pz < 0.0 else 0.62, 0.04, 0.04]], 6), K.mat("rust"), Vector3(px, 0, pz))
			WorldProps.box(bed, Vector3(0.05, 0.06, 2.0), Vector3(px, 0.42, 0), K.mat("rust"), Vector3.ZERO, false, 0.0)
		for r in 3:
			WorldProps.part(bed, MeshKit.tube(PackedVector3Array([Vector3(-0.5, 0.60 + r * 0.14, -1.0), Vector3(0.5, 0.60 + r * 0.14, -1.0)]), [0.02, 0.02], 5), K.mat("rust"))
		if not tipped:
			WorldProps.part(bed, MeshKit.round_box(Vector3(0.98, 0.18, 1.95), 0.08, 0.10, k2), K.mat("ash"), Vector3(0, 0.50, 0))
			WorldProps.part(bed, MeshKit.round_box(Vector3(0.62, 0.16, 0.36), 0.07, 0.06, k2 + 9), K.mat("ash"), Vector3(0, 0.65, -0.74))
		WorldProps.collider(b, Vector3(1.05, 0.6, 2.1), bed.position + Vector3(0, 0.3, 0))
	# Tam's, by the door
	var seat: Vector3 = b.transform * Vector3(-4.9, 1.12, -1.32)
	g.spots["Tam"] = [seat, yaw]
	# the board, outside by the door, under what is left of its little roof
	var face: Vector3 = Vector3(1.9, 1.0, dp * 0.5 + 0.62)
	WorldProps.box(b, Vector3(1.9, 1.5, 0.12), face + Vector3(0, 1.35, -0.10), K.mat("char"), Vector3.ZERO, false, 0.05)
	WorldProps.box(b, Vector3(1.6, 1.16, 0.04), face + Vector3(-0.05, 1.33, -0.02), Mats.toon(Color(0.72, 0.62, 0.44), {"color2": Color(0.34, 0.22, 0.14), "gradient": 1.0, "outline": 0.0, "grain": 0.4, "grain_scale": 4.0}), Vector3(0, 0, 0.02), false, 0.04)
	for k3 in 7:
		WorldProps.box(b, Vector3(1.15 - (k3 * 37 % 5) * 0.13, 0.035, 0.02), face + Vector3(-0.18 - (k3 % 2) * 0.05, 1.76 - k3 * 0.14, 0.01), K.mat("soot"), Vector3(0, 0, 0.02), false, 0.0)
	K.beam(b, face + Vector3(-1.1, 2.35, -0.3), face + Vector3(1.2, 2.2, 0.1), 0.09, false)
	WorldProps.plaque(b, face + Vector3(0, 1.0, 0.5), "Read the watch board", KeepWatch.BOARD, 2.3)
	g.spots["board"] = [b.transform * (face + Vector3(0, 0, 1.2)), yaw + PI]
	WorldProps.plaque(b, Vector3(6.6, 1.9, 1.2), "Look at the bed", "It is made. They are all made. Corners you could cut yourself on.\n\nThere is one more bed than there are names on the board, at the end, by the draught, with somebody else's spare mail folded on it.", 2.0)


# ---------------------------------------------------------------- the stable yard

func _stables() -> void:
	var yaw: float = 2.40
	var y: float = g.height_at(L.STABLES.x, L.STABLES.y)
	var b := WorldProps.body(g, Vector3(L.STABLES.x, y - 1.0, L.STABLES.y), yaw)
	var ln := 23.0
	# a long bowed back wall, and four stalls open to the yard under a roof that is mostly ribs
	K.stand(b, K.panel(K.bowed(ln, -2.0), ln, K.crest(4.6, 0.8, 21.0, [[17.0, 3.0, 2.0]]), 0.85, [[4.0, 0.5, 2.4, 3.6, 0.4], [9.5, 0.5, 2.4, 3.6, 0.4], [14.0, 0.5, 2.4, 3.6, 0.4]], 0.12, 0.25), K.mat("wall_dark"))
	for k in 5:
		var x: float = -10.6 + k * 5.3
		var z0: float = -2.0 * (1.0 - pow(x / (ln * 0.5), 2.0))
		K.stand(b, K.panel(KeepDrain._line(Vector3(x, 0, z0), Vector3(x + 0.2, 0, 4.6)), 4.8, K.crest(2.7 + (1.4 if k == 0 or k == 4 else 0.0), 0.5, k * 4.0), 0.5, [], 0.08, 0.1), K.mat("wall"))
		WorldProps.part(b, MeshKit.column([[0.6, 0.30, 0.30], [1.1, 0.22, 0.22], [4.0, 0.18, 0.18], [4.3, 0.3, 0.3]], 9), K.mat("char"), Vector3(x + 0.2, 0, 4.7))
		WorldProps.cyl(b, 0.25, 4.0, Vector3(x + 0.2, 0, 4.7))
		if k < 4:
			for r in 3:
				var rx: float = x + 0.8 + r * 1.75
				if (k * 3 + r) % 5 == 3:
					K.beam(b, Vector3(rx, 4.6, z0), Vector3(rx + 0.5, 1.2, 4.0), 0.13, false)
				else:
					K.beam(b, Vector3(rx, 4.9, z0), Vector3(rx + 0.1, 4.2, 5.4), 0.13, false)
	K.beam(b, Vector3(-10.6, 4.35, 4.7), Vector3(-0.2, 4.3, 4.7), 0.2, false)
	K.beam(b, Vector3(0.4, 4.3, 4.7), Vector3(9.0, 1.4, 5.0), 0.2)
	# Button, who is made of ash, and Wat, who is telling him it's nothing
	var horse := MeshInstance3D.new()
	horse.mesh = _horse()
	horse.material_override = KeepEcho._mat if KeepEcho._mat != null else _ash_mat()
	horse.position = b.transform * Vector3(-2.6, 1.05, 1.6)
	horse.rotation.y = yaw + 0.25
	if not GameState.flag("keep_done"):
		g.add_child(horse)
	g.spots["Wat"] = [b.transform * Vector3(-2.2, 1.05, 4.0), yaw + PI + 0.15]
	WorldProps.box(b, Vector3(2.4, 0.7, 0.9), Vector3(5.2, 1.3, 6.8), K.mat("block"), Vector3(0, 0.2, 0))
	# the kennel: a run with iron bars, and a very old smell of dog
	var kp := Vector2(-80.0, 33.0)
	var kb := WorldProps.body(g, WorldProps.gnd(g, kp.x, kp.y) - Vector3(0, 0.6, 0), 1.75)
	K.stand(kb, K.panel(KeepDrain._line(Vector3(-2.4, 0, -2.0), Vector3(2.4, 0, -2.0)), 4.8, K.crest(3.3, 0.25, 31.0), 0.6, [], 0.08, 0.15), K.mat("wall"))
	for sx: float in [-1.0, 1.0]:
		K.stand(kb, K.panel(KeepDrain._line(Vector3(sx * 2.1, 0, -2.0), Vector3(sx * 2.1, 0, 2.2)), 4.2, K.crest(3.0, 0.2, sx), 0.6, [], 0.08, 0.15), K.mat("wall"))
		WorldProps.box(kb, Vector3(0.9, 3.0, 0.6), Vector3(sx * 1.55, 1.5, 2.0), K.mat("block"))
	WorldProps.box(kb, Vector3(5.0, 0.35, 4.9), Vector3(0, 3.1, 0.0), K.mat("glaze"), Vector3(0.05, 0, 0.04), true, 0.14)
	var bars := WorldBars.new(2.3, 2.4)
	bars.position = Vector3(0, 0.6, 2.0)
	kb.add_child(bars)
	WorldProps.box(kb, Vector3(1.9, 0.5, 0.08), Vector3(0, 2.95, 2.36), K.mat("char"), Vector3(0, 0, 0.05), false)
	WorldProps.plaque(kb, Vector3(0, 1.4, 2.9), "Look through the bars", func() -> String:
		if GameState.flag("kg_boot"):
			return "The kennel. The dog has put his chin back down on his paws. He looks as though he feels much better."
		return "Over the bars, in white paint: SERGEANT. (It is the dog's name. There is a food bowl, and it says SERGEANT too.)\n---\nIn the back, an ash dog is lying curled round something, very pleased with himself. It has laces.\n---\nFlick: \"That's a boot. That's a BOOT. ...Those bars are for keeping dogs in. I don't think anyone thought about ash.\"", 2.2)
	var at: Vector3 = kb.transform * Vector3(0.25, 0.62, -0.75)
	g.spots["boot"] = [at, 1.75]
	g.spots["kennel"] = [kb.transform * Vector3(0, 0.6, 3.6), 1.75 + PI]
	var dog := MeshInstance3D.new()
	dog.mesh = _hound()
	dog.material_override = _ash_mat()
	dog.position = at + Vector3(0, 0.02, 0)
	dog.rotation.y = 2.2
	if not GameState.flag("keep_done"):
		g.add_child(dog)
	_garden_wall([L.on_curtain(-1.45, 2.0), Vector2(-88, 13), Vector2(-70, 11), Vector2(-54, 10), Vector2(-42, 1), L.on_inner(-0.93, -1.0)], 2.7, [Vector2(-70.5, 11)], [[8.0, 3.0, 1.0]])


static func _ash_mat() -> ShaderMaterial:
	if KeepEcho._mat == null:
		KeepEcho._mat = ShaderMaterial.new()
		KeepEcho._mat.shader = load("res://shaders/keep_ash.gdshader")
	return KeepEcho._mat


static func _horse() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(pts: Array, r: Array, n: int = 10) -> void:
		st.append_from(MeshKit.tube(PackedVector3Array(pts), r, n), 0, Transform3D.IDENTITY)
	add.call([Vector3(0, 1.12, -0.85), Vector3(0, 1.18, -0.55), Vector3(0, 1.10, 0.0), Vector3(0, 1.14, 0.5), Vector3(0, 1.22, 0.78)], [Vector2(0.14, 0.16), Vector2(0.31, 0.33), Vector2(0.30, 0.31), Vector2(0.28, 0.32), Vector2(0.16, 0.2)], 12)
	add.call([Vector3(0, 1.18, 0.62), Vector3(0, 1.52, 0.92), Vector3(0, 1.82, 1.08), Vector3(0, 1.92, 1.16)], [Vector2(0.17, 0.25), Vector2(0.12, 0.19), Vector2(0.10, 0.15), Vector2(0.08, 0.10)])
	add.call([Vector3(0, 1.93, 1.06), Vector3(0, 1.84, 1.28), Vector3(0, 1.68, 1.50), Vector3(0, 1.60, 1.60)], [Vector2(0.09, 0.11), Vector2(0.10, 0.12), Vector2(0.07, 0.08), Vector2(0.06, 0.06)])
	for sx: float in [-1.0, 1.0]:
		add.call([Vector3(sx * 0.07, 1.98, 1.09), Vector3(sx * 0.09, 2.14, 1.10)], [0.035, 0.008], 5)
		for z: float in [-0.62, 0.58]:
			add.call([Vector3(sx * 0.17, 1.0, z), Vector3(sx * 0.17, 0.55, z + 0.05), Vector3(sx * 0.17, 0.12, z), Vector3(sx * 0.17, 0.02, z + 0.04)], [0.13, 0.065, 0.05, 0.075], 7)
	add.call([Vector3(0, 1.25, -0.84), Vector3(0, 1.05, -1.06), Vector3(0, 0.62, -1.08)], [0.06, 0.08, 0.02], 6)
	for k in 5:
		add.call([Vector3(0, 1.40 + k * 0.13, 0.74 + k * 0.075), Vector3(0.05, 1.32 + k * 0.13, 0.62 + k * 0.06)], [Vector2(0.03, 0.09), Vector2(0.01, 0.05)], 5)
	return st.commit()


static func _hound() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector3Array()
	var r: Array = []
	for k in 10:
		var a: float = k * 0.46 - 0.4
		pts.append(Vector3(cos(a) * 0.42, 0.20 + sin(k * 0.35) * 0.03, sin(a) * 0.42))
		r.append([0.05, 0.14, 0.20, 0.21, 0.19, 0.19, 0.18, 0.13, 0.11, 0.05][k])
	st.append_from(MeshKit.tube(pts, r, 10, Vector3.UP), 0, Transform3D.IDENTITY)
	var h: Vector3 = pts[8]
	st.append_from(WorldProps.ball(), 0, Transform3D(Basis.from_scale(Vector3(0.13, 0.11, 0.14)), h + Vector3(0.10, 0.06, 0)))
	st.append_from(MeshKit.tube(PackedVector3Array([h + Vector3(0.12, 0.04, 0.04), h + Vector3(0.24, 0.0, 0.14)]), [0.07, 0.045], 7), 0, Transform3D.IDENTITY)
	for s: float in [-1.0, 1.0]:
		st.append_from(MeshKit.tube(PackedVector3Array([h + Vector3(0.05, 0.13, s * 0.08), h + Vector3(0.06, 0.08, s * 0.17), h + Vector3(0.09, -0.01, s * 0.18)]), [Vector2(0.03, 0.02), Vector2(0.05, 0.02), Vector2(0.02, 0.01)], 5), 0, Transform3D.IDENTITY)
	return st.commit()


# ---------------------------------------------------------------- the dead garden

func _garden() -> void:
	var c := L.GARDEN
	var y: float = g.height_at(c.x, c.y)
	# the fountain, three basins, dry; and in the top one, out of a crack, the only green thing in the place
	var b := WorldProps.body(g, Vector3(c.x, y - 0.5, c.y), 0.3)
	K.stand(b, K.panel(K.circle(3.4), TAU * 3.4, func(s: float) -> float: return 1.25 + 0.10 * sin(s * 3.0) - 0.5 * (1.0 - smoothstep(0.0, 1.6, absf(s - 8.0))), 0.5, [], 0.05, 0.15), K.mat("wall_pale"))
	WorldProps.part(b, MeshKit.column([[0.62, 3.2, 3.2], [0.66, 3.1, 3.1]], 26), K.mat("ash"))
	WorldProps.cyl(b, 3.2, 0.62)
	WorldProps.part(b, MeshKit.column([[0.4, 0.95, 0.95], [0.9, 0.55, 0.55], [1.7, 0.42, 0.42], [2.0, 0.62, 0.62], [2.12, 1.55, 1.55], [2.40, 1.75, 1.75], [2.36, 1.55, 1.55], [2.2, 1.2, 1.2]], 24), K.mat("wall_pale"))
	WorldProps.cyl(b, 1.0, 2.2)
	WorldProps.part(b, MeshKit.column([[2.1, 0.40, 0.40], [2.9, 0.26, 0.26], [3.2, 0.30, 0.30], [3.3, 0.80, 0.80], [3.48, 0.92, 0.92], [3.44, 0.78, 0.78], [3.34, 0.5, 0.5]], 20), K.mat("wall_pale"))
	for k in 6:
		K.run(b, KeepWards.dir(k * 1.05 + 0.4) * 1.62 + Vector3(0, 2.36, 0), KeepWards.dir(k * 1.05 + 0.4), 0.7 + 0.5 * absf(sin(k * 2.0)), 0.14, k)
	if g.peace:
		g.water(Vector3(c.x, y + 0.42, c.y), 3.15)
	var tree := Node3D.new()
	tree.position = Vector3(0.12, 3.40, 0.05)
	b.add_child(tree)
	WorldProps.part(tree, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.05, 0.35, 0.02), Vector3(-0.03, 0.75, 0.0), Vector3(0.04, 1.15, 0.03)]), [0.05, 0.04, 0.032, 0.015], 7), WorldProps.mat("wood"))
	var leaf := WorldProps.mesh("keep_leaf", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.05, 0.10), Vector3(0, 0.03, 0.24)]), [Vector2(0.01, 0.006), Vector2(0.065, 0.008), Vector2(0.004, 0.004)], 6))
	for k2 in 26:
		var f: float = 0.25 + 0.75 * k2 / 25.0
		var o: Vector3 = KeepWards.dir(k2 * 2.4)
		WorldProps.part(tree, leaf, K.mat("green"), Vector3(0, f * 1.12, 0) + o * 0.05, Vector3.ONE * (1.25 - f * 0.4), Vector3(-0.3 - f * 0.3, k2 * 2.4, 0))
	for k3 in 3:
		WorldProps.part(tree, WorldProps.ball(), Mats.toon(Color(1.0, 0.90, 0.88), {"outline": 0.006, "emission": Color(0.25, 0.18, 0.18)}), Vector3(cos(k3 * 2.1) * 0.13, 0.75 + k3 * 0.2, sin(k3 * 2.1) * 0.13), Vector3(0.05, 0.035, 0.05))
	WorldProps.plaque(b, Vector3(-3.4, 1.5, 0.3), "Look at the fountain", func() -> String:
		if GameState.flag("keep_done"):
			return "There is water in it. Not a lot, and nobody knows where it's coming from. The little apple tree is leaning over to look at itself."
		return "Dry for a hundred years, and full of ash to the brim.\n\nBut in the very top bowl, out of a crack no wider than your finger, there is an apple tree. It is as high as your knee. It has twenty-six leaves and three flowers, and it does not appear to have been told.\n---\nFlick: \"...Nobody breathe on it.\"", 2.6)
	# the hedge walk: box, clipped for four hundred years and burnt where it stood
	for e: Array in [[8.0, [[0.25, 1.75], [2.25, 3.95], [4.45, 5.95]]], [13.0, [[-0.55, 0.95], [1.30, 2.85], [3.45, 4.55], [4.85, 5.40]]]]:
		for arc: Array in e[1]:
			_hedge(c, float(e[0]), arc[0], arc[1])
	for a: float in [1.12, 4.70]:
		var q: Vector2 = c + Vector2(sin(a), cos(a)) * 10.5
		WorldProps.bench(g, q.x, q.y, a)
	# arches of burnt trellis over the ways in, urns run out of shape, a statue nobody can name now
	for ga: float in [0.0, 2.02, 3.15, 4.2]:
		var q2: Vector2 = c + Vector2(sin(ga), cos(ga)) * 8.1
		var t := WorldProps.body(g, WorldProps.gnd(g, q2.x, q2.y) - Vector3(0, 0.2, 0), ga)
		for z: float in [-0.35, 0.35]:
			var arch := PackedVector3Array()
			var r: Array = []
			for m in 13:
				var u: float = m / 12.0 * 2.0 - 1.0
				arch.append(Vector3(u * 1.75, 3.0 * pow(1.0 - pow(absf(u), 2.6), 0.6) + (0.12 * sin(u * 9.0 + ga)), z))
				r.append(0.055)
			WorldProps.part(t, MeshKit.tube(arch, r, 6), K.mat("char"))
		for m2 in 7:
			var u2: float = m2 / 6.0 * 1.8 - 0.9
			WorldProps.part(t, MeshKit.tube(PackedVector3Array([Vector3(u2 * 1.75, 3.0 * pow(1.0 - pow(absf(u2), 2.6), 0.6), -0.4), Vector3(u2 * 1.75, 3.0 * pow(1.0 - pow(absf(u2), 2.6), 0.6) + 0.05, 0.4)]), [0.04, 0.035], 5), K.mat("char"))
	for k4 in 8:
		var a2: float = k4 * PI / 4.0 + 0.39
		var q3: Vector2 = c + Vector2(sin(a2), cos(a2)) * 5.4
		var u3 := WorldProps.body(g, WorldProps.gnd(g, q3.x, q3.y), k4)
		u3.rotation.z = K.rnd(k4 * 11.0) * 0.4
		WorldProps.part(u3, MeshKit.column([[-0.1, 0.34, 0.34], [0.12, 0.30, 0.30], [0.3, 0.15, 0.15], [0.5, 0.36, 0.34], [0.85, 0.42 + 0.12 * absf(sin(k4 * 2.0)), 0.38], [0.92, 0.46, 0.40], [0.86, 0.3, 0.28]], 14), K.mat("wall_pale" if k4 % 3 else "glaze"))
		WorldProps.cyl(u3, 0.38, 0.9)
	var sp := WorldProps.body(g, WorldProps.gnd(g, c.x - 18.5, c.y - 6.0), 1.2)
	WorldProps.box(sp, Vector3(1.3, 1.1, 1.3), Vector3(0, 0.4, 0), K.mat("block"))
	WorldProps.part(sp, MeshKit.tube(PackedVector3Array([Vector3(0, 0.9, 0), Vector3(0.05, 1.6, 0.05), Vector3(-0.05, 2.2, 0.12), Vector3(0.1, 2.65, 0.32), Vector3(0.12, 2.75, 0.5)]), [Vector2(0.42, 0.36), Vector2(0.30, 0.26), Vector2(0.36, 0.26), Vector2(0.18, 0.18), Vector2(0.10, 0.12)], 12), K.mat("glaze"))
	WorldProps.cyl(sp, 0.5, 2.8)
	WorldProps.plaque(sp, Vector3(0, 1.4, 0.8), "Look at the statue", "It was somebody. It has bowed its head, and kept on bowing.\n\nOn the plinth: \"...WHO PLANTED THIS GARDEN, AND SAID IT WOULD BE NOTHING FOR THE FIRST HUNDRED YEARS.\"", 2.2)
	# the people in it
	g.spots["Lottie"] = [WorldProps.gnd(g, c.x + 1.6, c.y + 4.45), 0.35 + PI]
	var hide: Vector2 = c + Vector2(sin(5.15), cos(5.15)) * 11.0
	g.spots["Jem"] = [WorldProps.gnd(g, hide.x, hide.y), 5.15 + 0.8]
	var clip: Vector2 = c + Vector2(sin(1.75), cos(1.75)) * 14.6
	g.spots["Ives"] = [WorldProps.gnd(g, clip.x, clip.y), 1.75 + PI]
	_garden_wall([L.on_inner(-2.02, -1.0), Vector2(-52, -47), Vector2(-67, -44), Vector2(-84, -45), L.on_curtain(-2.05, 2.0)], 2.6, [Vector2(-68, -44)], [[24.0, 3.0, 1.2]])


func _hedge(c: Vector2, r: float, a0: float, a1: float) -> void:
	var b := WorldProps.body(g, Vector3.ZERO)
	var n: int = maxi(3, int((a1 - a0) * r / 1.0))
	var pts := PackedVector3Array()
	var tall := PackedFloat32Array()
	for k in n + 1:
		var a: float = lerpf(a0, a1, float(k) / n)
		var q: Vector2 = c + Vector2(sin(a), cos(a)) * (r + K.rnd(a * 40.0, r) * 0.2)
		pts.append(WorldProps.gnd(g, q.x, q.y))
		tall.append(clampf(1.95 + K.rnd(a * 34.0, r * 3.0) * 1.5, 1.0, 2.3))
	for k3 in n:
		var m: Vector3 = (pts[k3] + pts[k3 + 1]) * 0.5
		var d: Vector3 = pts[k3 + 1] - pts[k3]
		var h: float = (tall[k3] + tall[k3 + 1]) * 0.5
		# stems, and what they carry: a box of twigs, still square where the shears went
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([m + Vector3(0, -0.2, 0), m + Vector3(0.05, 0.5, 0.04), m + Vector3(-0.06, h * 0.8, 0)]), [0.13, 0.09, 0.05], 6), K.mat("char"))
		WorldProps.part(b, MeshKit.round_box(Vector3(0.40, h * 0.66, d.length() + 0.1), 0.18, 0.2, k3 + int(r)), K.mat("hedge"), m + Vector3(0, h * 0.52, 0), Vector3.ONE, Vector3(0, atan2(d.x, d.z), 0))
		WorldProps.collider(b, Vector3(0.75, 2.2, d.length() + 0.15), m + Vector3(0, 1.0, 0), Vector3(0, atan2(d.x, d.z), 0))
	var count: int = int((a1 - a0) * r * 84.0)
	for k2 in count:
		var f: float = float(k2) / count
		var i: int = mini(n - 1, int(f * n))
		var at: Vector3 = pts[i].lerp(pts[i + 1], fposmod(f * n, 1.0))
		var h2: float = lerpf(tall[i], tall[i + 1], fposmod(f * n, 1.0))
		var o: Vector3 = KeepWards.dir(lerpf(a0, a1, f))
		var u: float = fposmod(k2 * 0.61803, 1.0)
		var side: float = 1.0 if k2 % 2 == 0 else -1.0
		var y: float = lerpf(0.18, h2, sqrt(u))
		var x: float = 0.30
		var out: Vector3 = o * side
		if k2 % 5 == 0:
			y = h2 - 0.05
			x = fposmod(k2 * 0.377, 0.34)
			out = (o * side * 0.3 + Vector3.UP).normalized()
		var s: float = 0.75 + fposmod(k2 * 0.37, 0.7)
		_twigs.append(Transform3D(Basis(Quaternion(Vector3.UP, out)) * Basis(Vector3.UP, k2 * 1.7) * Basis.from_scale(Vector3.ONE * s), at + o * side * x + Vector3(0, y, 0)))


static func _twig() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		var a: float = k * 2.4
		var o := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.016
		var tip: Vector3 = o * (0.10 + 0.05 * (k % 3)) + Vector3(0, 0.26 - 0.03 * (k % 4), 0)
		for v: Array in [[-side, 0.0], [side, 0.0], [tip, 1.0], [tip * 0.5 - side * 0.5, 0.4], [tip * 0.5 + side * 0.5, 0.4], [tip * 0.62 + side * 7.0 + Vector3(0, 0.07, 0), 1.0]]:
			st.set_normal((Vector3.UP + o).normalized())
			st.set_uv(Vector2(0.5, v[1]))
			st.add_vertex(v[0])
	return st.commit()


# ---------------------------------------------------------------- the kitchen yard, and the washhouse

func _kitchen() -> void:
	var c := L.KITCHEN
	var yaw: float = 0.75
	var y: float = g.height_at(c.x - 8.0, c.y - 2.0)
	var b := WorldProps.body(g, Vector3(c.x - 8.0, y - 1.0, c.y - 2.0), yaw)
	# the great kitchen: three walls, a hearth you could stable a horse in, and a chimney that never came down
	K.stand(b, K.panel(KeepDrain._line(Vector3(-6.5, 0, -4.2), Vector3(6.5, 0, -4.2)), 13.0, K.crest(5.0, 0.9, 41.0), 1.1, [[6.5, 2.1, 1.0, 2.4, 1.0]], 0.12, 0.3), K.mat("wall_dark"))
	K.stand(b, K.panel(KeepDrain._line(Vector3(-6.5, 0, 4.0), Vector3(-6.5, 0, -4.2)), 8.2, K.crest(4.4, 0.9, 42.0, [[1.0, 2.6, 2.2]]), 0.8, [[4.4, 0.6, 2.2, 3.2, 0.5]], 0.12, 0.3), K.mat("wall"))
	K.stand(b, K.panel(KeepDrain._line(Vector3(6.5, 0, -4.2), Vector3(6.5, 0, 1.6)), 5.8, K.crest(3.6, 0.9, 43.0, [[5.6, 2.4, 2.0]]), 0.8, [], 0.12, 0.3), K.mat("wall"))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, 0.6, -5.7), Vector3(0, 3.8, -5.7), Vector3(0.1, 5.6, -5.6), Vector3(0.35, 10.0, -5.5), Vector3(0.55, 14.5, -5.5), Vector3(0.6, 14.9, -5.5)]), [Vector2(2.9, 1.3), Vector2(2.7, 1.25), Vector2(1.5, 1.05), Vector2(1.2, 0.9), Vector2(1.25, 0.95), Vector2(0.9, 0.7)], 12), K.mat("wall_dark"))
	WorldProps.collider(b, Vector3(5.2, 6.0, 2.2), Vector3(0, 3.0, -5.8))
	WorldProps.part(b, MeshKit.round_box(Vector3(4.6, 3.0, 0.2), 0.05), K.mat("dark"), Vector3(0, 2.2, -4.85))
	K.beam(b, Vector3(-2.6, 3.55, -3.55), Vector3(2.6, 3.5, -3.5), 0.22, false)
	# the crane and the pot
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-1.7, 1.0, -3.7), Vector3(-1.7, 2.9, -3.7), Vector3(-0.2, 3.0, -3.1)]), [0.05, 0.05, 0.04], 6), K.mat("rust"))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-0.2, 3.0, -3.1), Vector3(-0.2, 2.15, -3.1)]), [0.02, 0.02], 5), K.mat("rust"))
	WorldProps.part(b, MeshKit.column([[0.0, 0.25, 0.25], [0.15, 0.50, 0.50], [0.55, 0.56, 0.56], [0.75, 0.46, 0.46], [0.82, 0.52, 0.52], [0.78, 0.42, 0.42]], 16), K.mat("rust"), Vector3(-0.2, 1.4, -3.1))
	WorldProps.cyl(b, 0.6, 1.2, Vector3(-0.2, 1.0, -3.1))
	WorldProps.plaque(b, Vector3(0.6, 1.8, -2.6), "Look in the pot", "Ash. But it has been stirred.", 1.5)
	g.spots["Cook"] = [_on_floor(b, Vector3(-0.1, 0, -2.05)), yaw + PI]
	WorldProps.box(b, Vector3(3.4, 0.16, 1.2), Vector3(3.4, 1.85, -0.6), K.mat("char"), Vector3(0, 0.1, 0.02))
	for sx: float in [2.2, 4.6]:
		WorldProps.box(b, Vector3(0.18, 0.9, 1.0), Vector3(sx, 1.35, -0.6), K.mat("char"), Vector3.ZERO, false)
	for k in 4:
		WorldProps.part(b, MeshKit.column([[0.0, 0.10, 0.10], [0.05 + k * 0.06, 0.16, 0.16], [0.10 + k * 0.10, 0.12, 0.12]], 10), WorldProps.mat("tile_red" if k % 2 else "old_stone"), Vector3(2.2 + k * 0.75, 1.93, -0.6 + sin(k * 3.0) * 0.3))
	# hens, eleven, ash, and Nan
	var hen := _hen()
	var pen := c + Vector2(9.0, 5.0)
	if not GameState.flag("keep_done"):
		for k2 in 11:
			var a: float = k2 * 2.4
			var q: Vector2 = pen + Vector2(sin(a), cos(a)) * (0.7 + k2 * 0.17)
			var h := MeshInstance3D.new()
			h.mesh = hen
			h.material_override = _ash_mat()
			h.position = WorldProps.gnd(g, q.x, q.y)
			h.rotation.y = a * 1.7
			h.scale = Vector3.ONE * (1.25 if k2 == 4 else 1.0)
			g.add_child(h)
	g.spots["Nan"] = [WorldProps.gnd(g, pen.x + 2.4, pen.y + 0.6), -PI * 0.5]
	WorldProps.fence(g, [pen + Vector2(-3.4, -3.0), pen + Vector2(-3.8, 2.2), pen + Vector2(-0.4, 3.8)])
	# the washhouse: the same trick of water, and a door barred by whoever was last in
	wash = KeepDrain.new("kg_wash", false)
	wash.position = WorldProps.gnd(g, WASH.x, WASH.y) + Vector3(0, 0.12, 0)
	wash.rotation.y = -0.62
	g.add_child(wash)
	var tub := WorldProps.body(wash, Vector3(0.4, 0, -4.1))
	WorldProps.part(tub, MeshKit.column([[0.0, 0.55, 0.40], [0.5, 0.75, 0.55], [0.55, 0.80, 0.60], [0.5, 0.66, 0.46], [0.12, 0.5, 0.35]], 18), Mats.toon(Color(0.70, 0.40, 0.24), {"color2": Color(0.32, 0.50, 0.42), "gradient": 1.0, "outline": 0.012, "spec": 0.5, "grain": 0.3}))
	WorldProps.collider(tub, Vector3(1.4, 0.55, 1.1), Vector3(0, 0.27, 0))
	var cache := WorldCache.new("kg_wash", true, 0, "Under the washing, dry as the day it was put there. A cook's cat's collar, a laundress's thimble, and somebody's whole savings in one warm lump.")
	cache.position = Vector3(2.4, 0, -4.3)
	cache.rotation.y = -0.3
	wash.add_child(cache)


func _on_floor(b: Node3D, at: Vector3) -> Vector3:
	var p: Vector3 = b.transform * at
	p.y = g.height_at(p.x, p.z)
	return p


static func _hen() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(MeshKit.tube(PackedVector3Array([Vector3(0, 0.34, -0.26), Vector3(0, 0.24, -0.12), Vector3(0, 0.21, 0.04), Vector3(0, 0.27, 0.14), Vector3(0, 0.38, 0.19), Vector3(0, 0.43, 0.20)]), [Vector2(0.03, 0.09), Vector2(0.10, 0.11), Vector2(0.13, 0.13), Vector2(0.09, 0.09), Vector2(0.05, 0.05), Vector2(0.03, 0.03)], 9), 0, Transform3D.IDENTITY)
	st.append_from(MeshKit.tube(PackedVector3Array([Vector3(0, 0.40, 0.22), Vector3(0, 0.38, 0.30)]), [0.025, 0.004], 5), 0, Transform3D.IDENTITY)
	for sx: float in [-1.0, 1.0]:
		st.append_from(MeshKit.tube(PackedVector3Array([Vector3(sx * 0.05, 0.14, 0.02), Vector3(sx * 0.05, 0.0, 0.03)]), [0.012, 0.012], 4), 0, Transform3D.IDENTITY)
	return st.commit()


# ---------------------------------------------------------------- the back lane

func _lane() -> void:
	# behind the hall there is a round place where the ash will not come down
	var at := WorldProps.gnd(g, L.COLD.x, L.COLD.y)
	var b := WorldProps.body(g, at)
	var bare := Mats.toon(Color(0.40, 0.44, 0.52), {"color2": Color(0.20, 0.22, 0.29), "gradient": 1.0, "outline": 0.0, "grain": 0.25, "grain_scale": 1.2, "rim": 0.5, "rim_color": Color(0.6, 0.7, 1.0), "spec": 0.5})
	WorldProps.part(b, MeshKit.column([[-0.3, 3.3, 3.1], [0.03, 3.2, 3.0], [0.035, 0.05, 0.05]], 36), bare)
	for k in 14:
		var a: float = TAU * k / 14.0
		var q: Vector2 = L.COLD + Vector2(sin(a), cos(a)) * (3.7 + 0.3 * sin(k * 2.2))
		K.drift(g, q.x, q.y, 1.0 + 0.3 * sin(k * 1.7), 0.24 + 0.1 * sin(k * 3.1), a)
	WorldProps.plaque(b, Vector3(0, 0.8, 0), "Look at the bare ground", "Ash comes down on everything here. It comes down on you. It does not come down on this. Every flake that gets near turns aside, politely, and lands somewhere else.\n---\nIt is cold, too: not like weather. Like the bottom of a well.\n---\nFlick, very small: \"Something stood here. While all that was burning, something stood here and watched, and it wasn't even WARM. Can we go? I'd like to go.\"", 2.8)
	for h: Array in [[-22.0, -95.0, 1.6, 0.9], [27.0, -92.0, 1.9, 1.1]]:
		K.heap(g, h[0], h[1], h[2], h[3])


# ---------------------------------------------------------------- the graveyard

func _slab(k: int) -> Mesh:
	return WorldProps.mesh("keep_grave%d" % (k % 5), func() -> Mesh:
		match k % 5:
			0:
				return K.panel(K.straight(0.8), 0.8, func(s: float) -> float: return 0.85 + 0.38 * sqrt(maxf(0.0, 1.0 - pow(s / 0.4 - 1.0, 2.0))), 0.16, [], 0.015).mesh()
			1:
				return K.panel(K.straight(0.7), 0.7, func(s: float) -> float: return 1.35 - 0.5 * absf(s / 0.35 - 1.0), 0.18, [], 0.015).mesh()
			2:
				return MeshKit.round_box(Vector3(0.85, 0.75, 0.20), 0.06, 0.05, 7)
			3:
				# a ring-headed stone
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				st.append_from(MeshKit.column([[-0.1, 0.22, 0.12], [0.85, 0.13, 0.09]], 8), 0, Transform3D.IDENTITY)
				st.append_from(MeshKit.ring(0.27, 0.27, Vector2(0.075, 0.07), 20, 6), 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.10, 0)))
				return st.commit()
		return MeshKit.round_box(Vector3(0.72, 0.30, 1.7), 0.10, 0.05, 9))


func _graveyard() -> void:
	# a low wall with a coping, broken where something came through it in a hurry
	var run: Array = K.along(g, [L.on_inner(1.03, -1.2), Vector2(52, -15.5), L.LYCH, Vector2(82, -17), L.on_curtain(1.83, 1.4)], 0.8)
	var mid: float = at_curve(run, L.LYCH)
	var b := WorldProps.body(g, Vector3.ZERO)
	K.stand(b, K.panel(run[0], run[1], func(s: float) -> float: return 2.45 + K.rnd(s * 5.0, 3.0) * 0.5 if absf(s - mid) > 2.0 else 0.3, 0.6, [], 0.08, 0.15), K.mat("wall_pale"))
	# the lychgate: a roof on four posts, for setting down what you were carrying
	var ly := WorldProps.body(g, WorldProps.gnd(g, L.LYCH.x, L.LYCH.y) - Vector3(0, 0.1, 0), 0.05)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			K.beam(ly, Vector3(sx * 1.9, -0.2, sz * 1.1), Vector3(sx * 1.85, 2.7, sz * 1.05), 0.15)
		K.beam(ly, Vector3(sx * 1.85, 2.65, -1.7), Vector3(sx * 1.85, 2.7, 1.7), 0.13, false)
	WorldProps.part(ly, WorldProps.mesh("keep_lych", func() -> Mesh: return WorldProps.roof_mesh(5.2, 1.9, 1.5)), WorldProps.mat("tile_blue"), Vector3(0, 2.7, 0), Vector3.ONE, Vector3(0.02, 0, 0.05))
	WorldProps.collider(ly, Vector3(5.0, 0.3, 3.6), Vector3(0, 3.2, 0))
	WorldProps.plaque(ly, Vector3(1.9, 1.5, 1.4), "Read the lychgate", "Along the beam, in brass letters, polished:\n\nALL PRESENT.\n\nUnder that, on a bit of slate, in chalk: \"Wipe your feet. - A. Dole.\"", 1.9)
	g.spots["Dunstan"] = [WorldProps.gnd(g, L.LYCH.x - 4.6, L.LYCH.y + 4.6), 0.9]
	g.spots["brazier"] = [WorldProps.gnd(g, L.LYCH.x - 3.75, L.LYCH.y + 5.35), 0.0]
	# the stones, in rows that follow the ground
	var rows := WorldProps.body(g, Vector3.ZERO)
	var made := 0
	for r in 13:
		for k in 16:
			var q := Vector2(54.0 + k * 2.6 + sin(r * 2.0) * 0.8, -20.5 - r * 3.3 + sin(k * 0.6 + r) * 0.8)
			if L.outside(q.x, q.y) > -6.0 or L.beyond_inner(q.x, q.y) < 8.0 or L.path(q.x, q.y) > 0.25 or not g.free_of_works(q, 0.4) or (k * 7 + r * 5) % 11 == 0:
				continue
			made += 1
			var newer: bool = r < 4                            # the forty that nobody lies under
			var kind: int = 2 if newer else (k * 3 + r * 7) % 5
			var at := WorldProps.gnd(g, q.x, q.y)
			var lean := Vector3(K.rnd(q.x * 5.0, q.y) * (0.12 if newer else 0.42), K.rnd(q.x, q.y * 5.0) * 0.5 + 0.1, K.rnd(q.x * 5.0, q.y * 5.0) * (0.08 if newer else 0.34))
			WorldProps.part(rows, _slab(kind), K.mat("grave"), at + Vector3(0, 0.30 if kind == 2 else (0.12 if kind == 4 else -0.08), 0), Vector3.ONE * (0.92 + absf(K.rnd(k * 9.0, r)) * 0.5), lean)
			WorldProps.collider(rows, Vector3(0.8, 0.5, 1.7) if kind == 4 else Vector3(0.75, 1.9, 0.25), at + Vector3(0, 0.0 if kind == 4 else 0.2, 0), lean)
			WorldProps.part(rows, WorldProps.mesh("keep_mound", func() -> Mesh: return MeshKit.blob(12, 0.08, 1.0, 0.9)), g.turf, at + Vector3(0, -0.04, 1.05), Vector3(0.55, 0.22, 1.05), Vector3(0, lean.y, 0))
			_flowers_at(q, 5 if (k + r) % 3 == 0 else 2)
	g.graves = made
	for e: Array in [[Vector2(66.0, -25.5), "HOB TANNER. ARCHER.\nHE SAID IT WAS NOTHING."], [Vector2(75.5, -37.0), "SERGEANT ALICE WREN.\n\"FORM A LINE.\""], [Vector2(83.0, -29.5), "A HORSE.\n(He was better company than the captain.)\nThe captain is over there."], [Vector2(55.0, -37.0), "Forty stones, all alike, in three straight rows. Names on every one: COBB. HOLLIS. MARL. RUDGE. Nothing else, not even a date. The turf in front of them has never been dug."]]:
		var q4: Vector2 = e[0]
		WorldProps.plaque(g, WorldProps.gnd(g, q4.x, q4.y) + Vector3(0, 0.7, 0), "Read the stone", e[1], 1.8)
	_crypts()
	_unnamed()


func _flowers_at(q: Vector2, n: int) -> void:
	for k in n:
		var p: Vector2 = q + Vector2(K.rnd(q.x * 9.0, k * 11.0) * 3.4, K.rnd(q.y * 9.0, k * 11.0 + 5.0) * 3.4)
		_blooms.append(Transform3D(Basis(Vector3.UP, k * 2.0 + q.x) * Basis.from_scale(Vector3.ONE * (0.8 + absf(K.rnd(k * 7.0, q.x)) * 1.2)), WorldProps.gnd(g, p.x, p.y)))


static func _moonflower() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		var a: float = TAU * k / 6.0
		var o := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-sin(a), 0, cos(a))
		var c := Vector3(0, 0.30, 0)
		for v: Array in [[c, 0.9], [c + o * 0.10 + s * 0.055 + Vector3(0, 0.05, 0), 1.0], [c + o * 0.17 + Vector3(0, 0.02, 0), 1.0], [c, 0.9], [c + o * 0.17 + Vector3(0, 0.02, 0), 1.0], [c + o * 0.10 - s * 0.055 + Vector3(0, 0.05, 0), 1.0]]:
			st.set_normal((Vector3.UP + o * 0.3).normalized())
			st.set_uv(Vector2(0.5, v[1]))
			st.add_vertex(v[0])
	for k2 in 3:
		var a2: float = TAU * k2 / 3.0 + 0.4
		var o2 := Vector3(cos(a2), 0, sin(a2))
		var s2 := Vector3(-sin(a2), 0, cos(a2)) * 0.035
		for v2: Array in [[Vector3.ZERO, 0.0], [o2 * 0.13 + s2 + Vector3(0, 0.12, 0), 0.1], [o2 * 0.24 + Vector3(0, 0.10, 0), 0.1], [Vector3.ZERO, 0.0], [o2 * 0.24 + Vector3(0, 0.10, 0), 0.1], [o2 * 0.13 - s2 + Vector3(0, 0.12, 0), 0.1]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5, v2[1]))
			st.add_vertex(v2[0])
	return st.commit()


## Moonflowers: grey-green by day, and after dusk the graveyard is the brightest place in the keep.
func plant_blooms() -> void:
	moon_mat = Mats.toon(Color(0.26, 0.38, 0.30), {"color2": Color(0.86, 0.92, 1.0), "gradient": 1.0, "grad_pow": 3.0, "emission": Color(0.06, 0.08, 0.10), "emission_grad": 1.0, "outline": 0.0, "double_sided": true, "shade_soft": 0.3})
	g.batch(_moonflower(), moon_mat, _blooms, 70.0)
	g.batch(_twig(), Mats.toon(Color(0.15, 0.125, 0.12), {"color2": Color(0.40, 0.33, 0.29), "gradient": 1.0, "outline": 0.0, "double_sided": true, "shade_soft": 0.3}), _twigs, 60.0)


## Three small houses for people who could afford one. One is locked with bars, on somebody's instructions.
func _crypts() -> void:
	for e: Array in [[Vector2(84.0, -42.0), -1.3, true], [Vector2(74.0, -57.5), -0.5, false], [Vector2(88.0, -28.0), -1.6, false]]:
		var q: Vector2 = e[0]
		var b := WorldProps.body(g, WorldProps.gnd(g, q.x, q.y) - Vector3(0, 0.9, 0), e[1])
		var open: bool = e[2]
		K.stand(b, K.panel(K.straight(4.4), 4.4, func(s: float) -> float: return 3.6 + 1.5 * (1.0 - absf(s / 2.2 - 1.0)), 0.5, [[2.2, 0.95, 0.9, 2.7, 0.5]], 0.05, 0.12), K.mat("wall_pale"))
		for sx: float in [-1.0, 1.0]:
			WorldProps.box(b, Vector3(0.5, 3.6, 4.0), Vector3(sx * 1.95, 1.8, -2.1), K.mat("block"))
			WorldProps.part(b, MeshKit.column([[0.8, 0.34, 0.34], [1.0, 0.24, 0.24], [3.0, 0.20, 0.20], [3.25, 0.34, 0.34]], 12), K.mat("grave"), Vector3(sx * 1.5, 0, 0.75))
			WorldProps.cyl(b, 0.25, 3.3, Vector3(sx * 1.5, 0, 0.75))
		WorldProps.box(b, Vector3(4.4, 3.6, 0.5), Vector3(0, 1.8, -4.1), K.mat("block"))
		WorldProps.part(b, WorldProps.mesh("keep_crypt_roof", func() -> Mesh: return WorldProps.roof_mesh(5.6, 2.7, 1.7)), K.mat("block"), Vector3(0, 3.5, -1.7), Vector3.ONE, Vector3(0, PI * 0.5, 0.02))
		WorldProps.collider(b, Vector3(4.8, 0.6, 5.2), Vector3(0, 3.8, -1.7))
		WorldProps.box(b, Vector3(3.9, 0.3, 4.6), Vector3(0, 0.78, -1.8), K.mat("flag"))
		WorldProps.box(b, Vector3(2.4, 0.3, 0.9), Vector3(0, 0.62, 1.1), K.mat("flag"))
		if not open:
			WorldProps.box(b, Vector3(1.9, 2.6, 0.2), Vector3(0, 2.1, -0.2), K.mat("bronze"))
			WorldProps.plaque(b, Vector3(0, 1.9, 0.9), "Read the lintel", "THE WREN FAMILY. NO CALLERS." if q.x < 80.0 else "CAPTAIN SIR EDRIC FELL.\nHe asked for something tasteful.\n\n(He did not get it. There is a stone eagle, and the eagle has been given his ears.)", 1.9)
			continue
		var bars := WorldBars.new(1.9, 2.5)
		bars.position = Vector3(0, 0.9, 0.0)
		b.add_child(bars)
		var glint := OmniLight3D.new()
		glint.light_color = Color(0.62, 0.76, 1.0)
		glint.light_energy = 1.1
		glint.omni_range = 4.0
		glint.position = Vector3(0, 2.3, -2.4)
		b.add_child(glint)
		WorldProps.box(b, Vector3(1.0, 0.8, 2.0), Vector3(-0.95, 1.3, -2.6), K.mat("grave"))
		var c := WorldCache.new("kg_crypt", false, 50, "On the lid, under a glove: the garrison's burial money, for all of them, paid in every quarter-day for six hundred years. It was never spent. There was never anybody to bury.")
		c.position = Vector3(0.85, 0.93, -3.0)
		b.add_child(c)
		g.spots["crypt"] = [b.transform * Vector3(0, 0.95, 2.6), float(e[1]) + PI]
		g.spots["crypt_in"] = [b.transform * Vector3(0.3, 0.95, -1.6), float(e[1]) + PI]
		WorldProps.plaque(b, Vector3(0.95, 1.9, 0.9), "Read the lintel", "FOR WHOEVER IS LEFT.\n\nThe bars are padlocked, and the padlock has been filled with lead by somebody careful.", 1.6)


## The last stone, for the one who had no name to put on it. It cracked across the night it was set up.
func _unnamed() -> void:
	var q := Vector2(66.5, -40.5)
	stone = Broken.new("kg_stone", true)
	stone.position = WorldProps.gnd(g, q.x, q.y)
	stone.rotation.y = 0.25
	WorldProps.part(stone.ruin, MeshKit.column([[-0.3, 0.62, 0.20], [0.22, 0.60, 0.17], [0.30, 0.42, 0.12]], 10), K.mat("grave"))
	for k in 5:
		WorldProps.box(stone.ruin, Vector3(0.42, 0.10, 0.34), Vector3(-0.7 + k * 0.36, 0.06, 0.55 + sin(k * 2.0) * 0.25), K.mat("grave"), Vector3(0.05, k * 0.9, 0), false, 0.05)
	WorldProps.cyl(stone.ruin, 0.4, 0.4)
	for k2 in 8:
		var row: int = k2 / 2
		WorldProps.box(stone.whole, Vector3(0.62, 0.46, 0.20), Vector3((k2 % 2 - 0.5) * 0.60, 0.20 + row * 0.44, 0), K.mat("grave"), Vector3.ZERO, false, 0.02)
	WorldProps.part(stone.whole, MeshKit.column([[0.0, 0.60, 0.10], [0.16, 0.46, 0.10], [0.28, 0.10, 0.08]], 14), K.mat("grave"), Vector3(0, 1.72, 0))
	WorldProps.collider(stone.whole, Vector3(1.2, 1.9, 0.24), Vector3(0, 0.95, 0))
	stone.centre = Vector3(0, 0.8, 0)
	stone.reach = 7.0
	g.add_child(stone)
	if GameState.flag("kg_stone"):
		stone.on = true
	stone.mended.connect(func(on: bool) -> void:
		if on and not GameState.flag("kg_stone"):
			GameState.flags["kg_stone"] = true
			g.say("The pieces go up one on another like somebody getting out of bed. You can read it now.\n---\nKEPT FOR THE GIRL ON THE GATE.\nWE DON'T KNOW WHERE YOU GOT TO.\nCOME IN WHEN YOU'RE DONE.\n---\nFlick does not say anything for quite a long time.\n---\nFlick: \"That's a nice thing. To leave out for somebody. ...We should tell Agnes it's mended.\"")
			GameState.save_game())
	WorldProps.plaque(stone, Vector3(0, 0.9, 0.6), "Read the stone", func() -> String:
		if stone.on:
			return "KEPT FOR THE GIRL ON THE GATE.\nWE DON'T KNOW WHERE YOU GOT TO.\nCOME IN WHEN YOU'RE DONE."
		return "The last of the new stones, a little apart. It is in nine pieces. Someone has tried to mend it with lime, and then with pitch, and then, it looks like, with jam.\n\nYou can read KEPT FOR THE, and COME IN.", 2.2)


# ---------------------------------------------------------------- the chapel

func _chapel() -> void:
	var c := L.CHAPEL
	var y: float = g.height_at(c.x, c.y)
	var yaw := 0.12
	# local +Z is the west door's end... which here faces south; the rose is over the altar, at -Z
	var b := WorldProps.body(g, Vector3(c.x, y - 1.2, c.y), yaw)
	var up := 1.2
	var hw := 4.3
	var hl := 7.4
	K.stand(b, K.panel(KeepDrain._line(Vector3(-hw, 0, hl), Vector3(hw, 0, hl)), hw * 2.0, func(s: float) -> float: return 6.0 + 3.8 * (1.0 - absf(s / hw - 1.0)) + K.rnd(s * 4.0, 71.0) * 1.0, 0.9, [[hw, 1.35, 0.0, up + 2.5, 1.4]], 0.10, 0.3), K.mat("wall_pale"))
	for sx: float in [-1.0, 1.0]:
		var holes: Array = []
		for k in 3:
			holes.append([2.9 + k * 4.6, 0.62, up + 1.5, up + 3.4, 1.1])
		var dips: Array = [[11.5, 3.0, 2.4]] if sx > 0.0 else [[3.0, 2.8, 1.4]]
		K.stand(b, K.panel(KeepDrain._line(Vector3(sx * hw, 0, hl * sx), Vector3(sx * hw, 0, -hl * sx)), hl * 2.0, K.crest(6.4, 0.6, 70.0 + sx, dips), 0.9, holes, 0.10, 0.3), K.mat("wall_pale"))
		# coloured glass, what stayed in the leads
		for k2 in 3:
			var z: float = (hl - (2.9 + k2 * 4.6)) if sx > 0.0 else (-hl + 2.9 + k2 * 4.6)
			_glass(b, Vector3(sx * hw, up + 1.55, z), PI * 0.5, 1.15, 2.75, k2 + (3 if sx > 0.0 else 0))
		for k3 in 4:
			WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * (hw + 1.1), 0, -5.4 + k3 * 4.1 - 0.6), Vector3(sx * (hw + 0.8), 2.4, -5.4 + k3 * 4.1 - 0.6), Vector3(sx * (hw + 0.45), 5.0, -5.4 + k3 * 4.1 - 0.6)]), [Vector2(0.5, 0.6), Vector2(0.42, 0.45), Vector2(0.3, 0.2)], 8), K.mat("block"))
			WorldProps.collider(b, Vector3(1.2, 4.0, 0.9), Vector3(sx * (hw + 0.7), 2.0, -6.0 + k3 * 4.1))
	# the altar end, with the hole where the rose was
	K.stand(b, K.panel(KeepDrain._line(Vector3(hw, 0, -hl), Vector3(-hw, 0, -hl)), hw * 2.0, func(s: float) -> float: return 6.4 + 4.0 * (1.0 - absf(s / hw - 1.0)) + K.rnd(s * 4.0, 72.0) * 0.7, 0.9, [], 0.10, 0.3), K.mat("wall_pale"))
	WorldProps.part(b, MeshKit.round_box(Vector3(hw * 2.0 - 0.4, 0.4, hl * 2.0 - 0.4), 0.05, 0.02), K.mat("flag"), Vector3(0, up - 0.12, 0))
	WorldProps.collider(b, Vector3(hw * 2.0 - 0.4, 0.4, hl * 2.0 - 0.4), Vector3(0, up - 0.12, 0))
	WorldProps.box(b, Vector3(3.2, 0.5, 2.4), Vector3(0, up - 0.27, hl + 0.8), K.mat("flag"), Vector3(0.07, 0, 0), true, 0.05)
	WorldProps.box(b, Vector3(2.6, 1.0, 1.0), Vector3(0, up + 0.55, -5.6), K.mat("grave"))
	for k4 in 6:
		var pz: float = -2.4 + (k4 / 2) * 2.4
		WorldProps.box(b, Vector3(2.4, 0.12, 0.42), Vector3((k4 % 2 - 0.5) * 4.4, up + 0.52, pz), K.mat("char"), Vector3(0, K.rnd(k4 * 9.0) * 0.16, 0.25 if k4 == 3 else 0.0))
		WorldProps.box(b, Vector3(2.3, 0.5, 0.08), Vector3((k4 % 2 - 0.5) * 4.4, up + 0.85, pz + 0.22), K.mat("char"), Vector3(0.1, K.rnd(k4 * 9.0) * 0.16, 0.25 if k4 == 3 else 0.0), false)
	for k5 in 4:
		K.beam(b, Vector3(-hw, 6.6, -5.0 + k5 * 3.6), Vector3(-0.2, 9.2, -5.0 + k5 * 3.6), 0.15, false)
		if k5 != 2:
			K.beam(b, Vector3(-0.2, 9.2, -5.0 + k5 * 3.6), Vector3(hw, 6.6, -5.0 + k5 * 3.6), 0.15, false)
	K.beam(b, Vector3(-0.2, 9.3, -6.6), Vector3(-0.2, 9.1, 6.4), 0.17, false)
	g.spots["Odo"] = [b.transform * Vector3(0, up + 0.08, -4.1), yaw + PI]
	# the rose: broken, and one of the things she can hold whole
	window = Broken.new("kg_rose")
	window.position = b.transform * Vector3(0, up + 5.4, -hl + 0.55)
	window.rotation.y = yaw
	WorldProps.part(b, MeshKit.ring(1.75, 1.75, Vector2(0.2, 0.2), 32, 8), K.mat("block"), Vector3(0, up + 5.4, -hl + 0.55), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.part(b, MeshKit.column([[0.0, 1.68, 1.68], [0.02, 1.68, 1.68]], 30), K.mat("dark"), Vector3(0, up + 5.4, -hl + 0.47), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	var hues: Array[Color] = [Color(0.95, 0.42, 0.10), Color(0.95, 0.72, 0.18), Color(0.80, 0.14, 0.12), Color(0.28, 0.46, 0.80)]
	for k6 in 12:
		var a: float = TAU * k6 / 12.0
		var petal := MeshKit.tube(PackedVector3Array([Vector3(0, 0.42, 0), Vector3(0, 1.05, 0.02), Vector3(0, 1.62, 0)]), [Vector2(0.09, 0.03), Vector2(0.27, 0.035), Vector2(0.36, 0.03)], 7)
		WorldProps.part(window.whole, petal, _pane(hues[k6 % 4], 1.6), Vector3.ZERO, Vector3.ONE, Vector3(0, 0, a))
	WorldProps.part(window.whole, WorldProps.ball(), _pane(Color(1.0, 0.86, 0.5), 2.0), Vector3.ZERO, Vector3(0.40, 0.40, 0.06))
	for k7 in 7:
		var a2: float = PI + 0.5 + k7 * 0.36
		WorldProps.part(window.ruin, MeshKit.tube(PackedVector3Array([Vector3(cos(a2) * 1.6, sin(a2) * 1.6, 0), Vector3(cos(a2) * (1.25 - (k7 % 3) * 0.2), sin(a2) * (1.25 - (k7 % 3) * 0.2), 0)]), [Vector2(0.24, 0.02), Vector2(0.03, 0.015)], 6), _pane(hues[k7 % 4], 0.5))
	window.reach = 15.0
	window.centre = Vector3.ZERO
	g.add_child(window)
	WorldProps.plaque(b, Vector3(1.6, up + 1.2, -4.9), "Look at the window", func() -> String:
		return "Orange, gold, red, one blue: a bird going up, if you let your eyes go soft." if window.on else "There was a rose window over the altar. There are seven bits of it left, along the bottom, like teeth.\n\nThe rest is underfoot. You have been crunching on it.", 2.0)
	# where its light would fall
	glow = MeshInstance3D.new()
	var disc := SurfaceTool.new()
	disc.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k8 in 12:
		var a3: float = TAU * k8 / 12.0
		var a4: float = TAU * (k8 + 1) / 12.0
		var col: Color = hues[k8 % 4]
		for v: Vector3 in [Vector3.ZERO, Vector3(sin(a3) * 0.95, 0, cos(a3) * 1.35), Vector3(sin(a4) * 0.95, 0, cos(a4) * 1.35)]:
			disc.set_color(Color(col, 0.75 if v != Vector3.ZERO else 0.95))
			disc.set_normal(Vector3.UP)
			disc.add_vertex(v)
	glow.mesh = disc.commit()
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.vertex_color_use_as_albedo = true
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.material_override = gm
	glow.position = b.transform * Vector3(-1.0, up + 0.20, 4.0)
	glow.rotation.y = yaw
	glow.visible = false
	g.add_child(glow)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.66, 0.34)
	lamp.light_energy = 1.4
	lamp.omni_range = 5.0
	lamp.position.y = 1.2
	glow.add_child(lamp)
	var lid := WorldProps.box(b, Vector3(1.3, 0.12, 1.7), Vector3(-1.0, up + 0.10, 4.0), K.mat("grave"), Vector3.ZERO, false, 0.03)
	lid.set_meta("nobake", true)
	slab_it = Interactable.new("Lift the slab", 2.0)
	slab_it.position = b.transform * Vector3(-1.0, up + 0.7, 4.0)
	slab_it.enabled = false
	g.add_child(slab_it)
	slab_it.action = func() -> void:
		GameState.flags["kg_slab"] = true
		slab_it.enabled = false
		Sfx.play("stone", -6.0, 1.2)
		g.create_tween().tween_property(lid, "position:x", lid.position.x - 1.35, 0.8)
		g.say("The light lies on one slab and no other. It has a finger-hole in it, worn smooth.\n---\nUnder it, in a biscuit tin: 80 SUNSTONES, and the chapel accounts. \"ROOF FUND. Do not tell the captain. Do not tell the king's man. DO NOT TELL COOK. - O.\"")
		GameState.add_sunstones(80)
		GameState.save_game()
	if GameState.flag("kg_slab"):
		lid.position.x -= 1.35
	WorldProps.part(b, MeshKit.round_box(Vector3(1.2, 0.02, 1.6), 0.01), K.mat("dark"), Vector3(-1.0, up + 0.09, 4.0))
	window.mended.connect(_window_mended)
	g.spots["altar"] = [b.transform * Vector3(0, up + 0.1, 0.4), yaw + PI]
	g.spots["slab"] = [b.transform * Vector3(-1.0, up + 0.1, 5.4), yaw + PI]


func _window_mended(on: bool) -> void:
	glow.visible = on
	slab_it.enabled = on and not GameState.flag("kg_slab")
	if on and not GameState.flag("kg_rose_seen"):
		GameState.flags["kg_rose_seen"] = true
		g.say("The glass gets up off the floor, all of it, tinkling, and remembers where it went.\n---\nColour comes down the nave behind you and lies on the floor, in one place, as neat as a rug.")


func _pane(c: Color, k: float) -> ShaderMaterial:
	return Mats.toon(c, {"outline": 0.008, "emission": Color(c.r * k * 0.5, c.g * k * 0.5, c.b * k * 0.5), "spec": 0.8, "grain": 0.0, "double_sided": true})


## Leaded glass in a pointed light: lozenges, with some of them out.
func _glass(b: Node3D, at: Vector3, yaw: float, w: float, h: float, seed_: int) -> void:
	var hues: Array[Color] = [Color(0.86, 0.30, 0.12), Color(0.94, 0.70, 0.22), Color(0.22, 0.44, 0.70), Color(0.30, 0.55, 0.34), Color(0.62, 0.22, 0.44)]
	var turn := Basis(Vector3.UP, yaw)
	var cols := 3
	var rows := 7
	for r in rows:
		for c in cols + (r % 2):
			var x: float = (c - (cols - 1 + r % 2) * 0.5) * w / cols
			var y: float = (r + 0.5) * h / rows
			var room: float = w * 0.5 * (1.0 if y < h * 0.62 else pow(maxf(0.0, 1.0 - (y - h * 0.62) / (h * 0.42)), 0.6))
			if absf(x) > room - 0.06 or (r * 5 + c * 3 + seed_ * 7) % 9 < (2 if r < 5 else 4):
				continue
			var key: String = "keep_pane_%d" % ((r + c * 2 + seed_) % hues.size())
			if not WorldProps._mats.has(key):
				WorldProps._mats[key] = _pane(hues[(r + c * 2 + seed_) % hues.size()], 0.75)
			WorldProps.part(b, WorldProps.mesh("keep_lozenge", func() -> Mesh: return MeshKit.gem(4, 0.5, 0.012, 0.012, 0.012)), WorldProps._mats[key], at + turn * Vector3(x, y, 0), Vector3(w / cols * 1.02, 1.0, h / rows * 1.9), Vector3(PI * 0.5, yaw, 0))
	for sx: float in [-1.0, 0.0, 1.0]:
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([at + turn * Vector3(sx * w * 0.24, 0, 0), at + turn * Vector3(sx * w * 0.24, h * (0.96 if sx == 0.0 else 0.80), 0)]), [0.022, 0.018], 5), K.mat("rust"))


# ---------------------------------------------------------------- the one lit window

## Agnes Dole's lean-to, against the inner wall where it holds the warmth: the only home in the keep.
func _home() -> void:
	var y: float = g.height_at(COTTAGE.x, COTTAGE.y)
	var b := WorldProps.body(g, Vector3(COTTAGE.x, y - 0.6, COTTAGE.y), HOME_YAW)
	K.stand(b, K.panel(K.bowed(6.0, 0.5), 6.0, func(s: float) -> float: return 2.95 + sin(s * 0.9) * 0.06, 0.5, [[2.0, 0.55, 0.0, 2.3, 0.35], [4.3, 0.48, 1.5, 2.1, 0.3]], 0.08, 0.12), WorldProps.mat("plaster"))
	for sx: float in [-1.0, 1.0]:
		K.stand(b, K.panel(KeepDrain._line(Vector3(sx * 3.0, 0, 0), Vector3(sx * 2.8, 0, -3.6)), 3.6, func(s: float) -> float: return 2.95 + s * 0.42, 0.5, [], 0.08, 0.12), WorldProps.mat("plaster"))
	WorldProps.collider(b, Vector3(5.6, 4.0, 3.2), Vector3(0, 2.0, -1.8))
	var roof := MeshKit.tube(PackedVector3Array([Vector3(0, 2.70, 1.15), Vector3(0, 3.0, 0.3), Vector3(0, 3.75, -1.6), Vector3(0, 4.55, -3.7)]), [Vector2(3.65, 0.14), Vector2(3.6, 0.20), Vector2(3.5, 0.20), Vector2(3.4, 0.12)], 10)
	WorldProps.part(b, roof, WorldProps.mat("thatch"))
	WorldProps.collider(b, Vector3(6.9, 0.3, 5.0), Vector3(0, 3.55, -1.2), Vector3(0.40, 0, 0))
	WorldProps.box(b, Vector3(1.1, 2.15, 0.12), Vector3(-1.02, 1.5, 0.45), WorldProps.mat("tile_green"), Vector3(0, 0.07, 0), false)
	WorldProps.part(b, WorldProps.ball(), WorldProps.mat("gold"), Vector3(-0.66, 1.5, 0.56), Vector3.ONE * 0.05)
	WorldProps.box(b, Vector3(0.98, 0.95, 0.06), Vector3(1.32, 1.95, 0.38), WorldProps.mat("glass"), Vector3(0, -0.1, 0), false, 0.0)
	WorldProps.box(b, Vector3(0.05, 0.95, 0.1), Vector3(1.32, 1.95, 0.42), WorldProps.mat("dark_wood"), Vector3(0, -0.1, 0), false)
	WorldProps.box(b, Vector3(1.4, 0.12, 0.34), Vector3(1.32, 1.42, 0.55), WorldProps.mat("wood"), Vector3(0, -0.1, 0), false)
	for k in 3:
		WorldProps.part(b, MeshKit.column([[0.0, 0.08, 0.08], [0.16, 0.11, 0.11]], 9), WorldProps.mat("tile_red"), Vector3(0.95 + k * 0.36, 1.48, 0.60))
		WorldProps.part(b, g._bush_meshes[k], K.mat("green"), Vector3(0.95 + k * 0.36, 1.72, 0.60), Vector3(0.13, 0.12, 0.13))
	# a chimney with smoke in it
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(2.3, 2.6, -2.6), Vector3(2.35, 4.6, -2.6), Vector3(2.3, 5.6, -2.55), Vector3(2.3, 5.8, -2.55)]), [0.5, 0.42, 0.38, 0.46], 9), WorldProps.mat("stone"))
	var smoke := CPUParticles3D.new()
	smoke.amount = 22
	smoke.lifetime = 7.0
	smoke.preprocess = 7.0
	smoke.direction = Vector3(0.2, 1, 0.1)
	smoke.spread = 8.0
	smoke.gravity = Vector3(0.12, 0.05, 0.05)
	smoke.initial_velocity_min = 0.9
	smoke.initial_velocity_max = 1.3
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.6
	var fat := Curve.new()
	fat.add_point(Vector2(0, 0.35))
	fat.add_point(Vector2(1, 1.0))
	smoke.scale_amount_curve = fat
	var fade := Gradient.new()
	fade.set_color(0, Color(0.86, 0.84, 0.86, 0.0))
	fade.add_point(0.12, Color(0.86, 0.84, 0.86, 0.42))
	fade.set_color(2, Color(0.7, 0.7, 0.76, 0.0))
	smoke.color_ramp = fade
	var sq := QuadMesh.new()
	sq.size = Vector2(1.5, 1.5)
	sq.material = FoeKit._soft_dot()
	smoke.mesh = sq
	smoke.position = Vector3(2.3, 5.9, -2.55)
	smoke.visibility_range_end = 150.0
	b.add_child(smoke)
	g.lamp_light(b, Vector3(1.2, 2.0, 1.6), null, 9.0)
	var warm := OmniLight3D.new()
	warm.light_color = Color(1.0, 0.66, 0.34)
	warm.light_energy = 1.3
	warm.omni_range = 6.5
	warm.position = Vector3(1.0, 1.9, 1.8)
	warm.distance_fade_enabled = true
	warm.distance_fade_begin = 60.0
	b.add_child(warm)
	var yard := func(at: Vector3) -> Vector2:
		var p: Vector3 = b.transform * at
		return Vector2(p.x, p.z)
	# out in front: a bench, a barrow, cabbages in a row, washing, and the ladder she pulls up after her
	var bench: Vector2 = yard.call(Vector3(-2.6, 0, 1.6))
	WorldProps.bench(g, bench.x, bench.y, HOME_YAW)
	var fire: Vector2 = yard.call(Vector3(1.8, 0, 4.6))
	WorldProps.campfire(g, fire.x, fire.y)
	var bed := WorldProps.body(g, WorldProps.gnd(g, (yard.call(Vector3(5.6, 0, 2.6)) as Vector2).x, (yard.call(Vector3(5.6, 0, 2.6)) as Vector2).y), HOME_YAW)
	WorldProps.part(bed, MeshKit.round_box(Vector3(2.0, 0.34, 4.4), 0.12, 0.10), Mats.toon(Color(0.24, 0.16, 0.11), {"outline": 0.012, "grain": 0.5, "grain_scale": 4.0}), Vector3(0, 0.05, 0))
	WorldProps.collider(bed, Vector3(2.0, 0.34, 4.4), Vector3(0, 0.05, 0))
	for k2 in 8:
		var at2 := Vector3((k2 % 2 - 0.5) * 0.95, 0.30, -1.6 + (k2 / 2) * 1.05)
		WorldProps.part(bed, g._bush_meshes[k2 % 3], K.mat("green"), at2, Vector3(0.26, 0.20, 0.26), Vector3(0, k2, 0))
		for m in 5:
			WorldProps.part(bed, WorldProps.mesh("keep_cabbage", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(0, -0.05, 0.08), Vector3(0, 0.10, 0.27), Vector3(0, 0.24, 0.32)]), [Vector2(0.09, 0.012), Vector2(0.19, 0.014), Vector2(0.09, 0.01)], 7)), K.mat("green"), at2, Vector3.ONE * (0.9 + (k2 % 3) * 0.12), Vector3(0, m * TAU / 5.0 + k2, 0))
	WorldProps.plaque(bed, Vector3(0, 0.7, 0), "Look at the cabbages", "Eight cabbages, in ground-up ash and forty years of tea leaves. They are enormous. There is a small sign: NOT YET.", 1.9)
	var wa: Vector2 = yard.call(Vector3(-6.0, 0, 3.4))
	var wb: Vector2 = yard.call(Vector3(-6.6, 0, -1.4))
	WorldProps.laundry(g, wa, wb)
	var lad := WorldProps.body(g, b.transform * Vector3(3.9, 0.6, -2.0), HOME_YAW)
	lad.rotation.x = -0.24
	for sx2: float in [-0.28, 0.28]:
		WorldProps.part(lad, MeshKit.tube(PackedVector3Array([Vector3(sx2, 0, 0), Vector3(sx2, 5.0, 0)]), [0.05, 0.04], 6), WorldProps.mat("pale_wood"))
	for k3 in 12:
		WorldProps.part(lad, MeshKit.tube(PackedVector3Array([Vector3(-0.3, 0.35 + k3 * 0.4, 0), Vector3(0.3, 0.35 + k3 * 0.4, 0)]), [0.028, 0.028], 5), WorldProps.mat("pale_wood"))
	WorldProps.barrel(g, (yard.call(Vector3(3.4, 0, 1.2)) as Vector2).x, (yard.call(Vector3(3.4, 0, 1.2)) as Vector2).y)
	var stand: Vector2 = yard.call(Vector3(-0.2, 0, 2.7))
	agnes = g.villager(stand.x, stand.y, HOME_YAW, {"robe": Color(0.33, 0.36, 0.50), "hair": Color(0.84, 0.82, 0.80), "apron": true, "hat": "straw", "scale": 0.96}, [
		_small_talk])
	agnes.lead = _agnes
	g.spots["agnes"] = [WorldProps.gnd(g, stand.x, stand.y), HOME_YAW]


## The keep's one resident. Forty years of talking mostly to stones.
func _agnes() -> String:
	var s: int = KeepWatch.step()
	if not GameState.flag("kg_met"):
		GameState.flags["kg_met"] = true
		g.say("Agnes Dole: \"Hello. You're not dead, are you? Only I've no room till Thursday.\"\n---\nAgnes Dole: \"Agnes. I do the graves. My great-grandmother did the laundry here. She got out by the little door that night, with a wet sheet over her head and Cook's cat under one arm. A girl held it open for them. Then the girl went back in, and shut it.\"\n---\nAgnes Dole: \"They cut forty stones, after, and dug nothing. There was nobody to put in. Not a button. I dust them anyway.\"\n---\nAgnes Dole: \"Those grey ones standing about aren't ghosts. Ghosts WANT something. That's only the evening. It got left out.\"")
		g.goal()
		return " "
	if GameState.flag("keep_done") and not GameState.flag("kg_agnes_peace"):
		GameState.flags["kg_agnes_peace"] = true
		return "Agnes Dole: \"It stopped. Forty years I've swept that path every morning and this morning there was nothing ON it. I didn't know what to do with my hands.\"\n\nShe looks at the sky for a bit, as if it had said something rude and she had rather liked it."
	if GameState.flag("kg_stone") and not GameState.flag("kg_stone_paid"):
		GameState.flags["kg_stone_paid"] = true
		g.say("Agnes Dole: \"You never. With what? I tried LIME. I tried PITCH.\"\n---\n(You do not ask about the jam.)\n---\nAgnes Dole: \"'Come in when you're done.' That was Gran's idea, the wording. She said you don't put 'rest in peace' on somebody who's only late.\"\n---\nAgnes Dole: \"She left this to go under it. Said it was dropped by the little door, that night, still hot. It's still hot. You'd better have it, love, it's never once been warm for me.\"")
		GameState.add_shard()
		GameState.save_game()
		return " "
	if GameState.has_item("rekindle") and not GameState.flag("kg_stone") and not GameState.flag("kg_stone_asked"):
		GameState.flags["kg_stone_asked"] = true
		return "Agnes Dole: \"You've a look about you like somebody who's learned to do something. Is it anything in the way of STONE?\"\n\nShe looks over at the last of the new graves, a little apart from the rest.\n\n\"That one went to bits the night it was put up. It's the only one I mind about.\""
	if not GameState.flag("kg_door"):
		match s:
			0:
				if GameState.flag("kg_boot"):
					return "Agnes Dole: \"Is that Cobb's boot? Well, don't show ME. He's in the barracks, sat on his bed, same as he has been.\""
				return "Agnes Dole: \"The great door? It's not locked. It's just that the watch is still on, and nothing opens till the watch is off. There's a board outside the barracks, south-east corner. It's young Cobb holding everything up, and he's only got one boot.\"\n\n\"I'd ask the dog.\" (She nods south-west, at the kennels.)"
			1:
				return "Agnes Dole: \"So you got Cobb up on the west wall. Forty years he's been looking for that boot. ...The one with the birds? That's Hollis. You can see the jackdaws from anywhere. It's getting UP there. There used to be a look-out in that oak, now that's taller than anything.\""
			2:
				return "Agnes Dole: \"Dunstan? He's just outside my gate, bless him, by the lychgate. He's been cold since before my mother was born. I did try lighting that brazier. It doesn't care for matches.\""
			3:
				if not GameState.flag("kg_brazier"):
					return "Agnes Dole: \"He won't hand it over cold. He's right, it's on the board. It wants something hotter than a match.\""
				return "Agnes Dole: \"That only leaves the gate, then. East side. Go and look at the wall by the windlass. I don't sweep there. It didn't seem my place.\""
			4:
				return "Agnes Dole: \"I heard a bell. There ISN'T a bell. ...I should go and look at the great door, if I were you. I'll be here. I'm always here, it's rather the point of me.\""
	return ""


func _small_talk() -> String:
	if GameState.flag("keep_done"):
		return "Agnes Dole: \"There's a thing growing by the step. I don't know what it is. I've put a sign on it that says NOT YET.\""
	if GameState.is_night():
		return "Agnes Dole: \"The moonflowers do that every night. I never planted them. Mind the far side after dark, there's shadows over there without anybody in them.\""
	return ["Agnes Dole: \"How do I get in and out? There's a ladder. I pull it up after me. I'm not daft.\"", "Agnes Dole: \"People say, isn't it lonely. I say, compared to what.\"", "Agnes Dole: \"The hall's got something in it. I don't go in the hall. I've put it on my list, and I've put it at the bottom.\""][Time.get_ticks_msec() / 1000 % 3]


# ---------------------------------------------------------------- trees that did not make it

func _dead_trees() -> void:
	var kinds: Array[ArrayMesh] = []
	for v in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tall: float = 5.0 + v * 1.1
		var lean := Vector3(0.5 - v * 0.4, 0, 0.3 * v)
		var trunk := MeshKit.bezier(Vector3(0, -0.4, 0), Vector3(0.15, tall * 0.35, 0), lean * 0.7 + Vector3(-0.2, tall * 0.7, 0), lean + Vector3(0, tall, 0), 7)
		st.append_from(MeshKit.tube(trunk, [0.46, 0.33, 0.28, 0.24, 0.20, 0.15, 0.10, 0.03], 8), 0, Transform3D.IDENTITY)
		for k in 7:
			var from: Vector3 = trunk[2 + k % 5]
			var o: Vector3 = KeepWards.dir(k * 2.4 + v)
			var ln: float = 1.9 - (k % 5) * 0.18
			var bough := MeshKit.bezier(from, from + o * ln * 0.4 + Vector3(0, 0.2, 0), from + o * ln * 0.8 + Vector3(0, 0.6, 0), from + o * ln + Vector3(0, 1.3, 0), 5)
			st.append_from(MeshKit.tube(bough, [0.13, 0.11, 0.085, 0.06, 0.04, 0.01], 5), 0, Transform3D.IDENTITY)
			for t in 2:
				st.append_from(MeshKit.tube(PackedVector3Array([bough[3], bough[3] + (o.rotated(Vector3.UP, 1.0 - t * 2.0) + Vector3(0, 0.6, 0)) * 0.8]), [0.05, 0.008], 4), 0, Transform3D.IDENTITY)
		kinds.append(st.commit())
	var xf: Array = [[], [], []]
	var body := WorldProps.body(g, Vector3.ZERO)
	var placed := 0
	for k2 in 400:
		if placed >= 46:
			break
		var a: float = k2 * 2.399 + 0.7
		var r: float = 50.0 + fposmod(k2 * 7.31, 46.0)
		var p := Vector2(sin(a), cos(a)) * r
		if L.path(p.x, p.y) > 0.02 or L.beyond_inner(p.x, p.y) < 6.0 or L.outside(p.x, p.y) > -7.5 or not g.free_of_works(p, 3.2) or p.distance_to(L.GARDEN) < 21.0:
			continue
		if p.distance_to(L.GRAVES) < 30.0 and k2 % 3 != 0:
			continue
		placed += 1
		var at := WorldProps.gnd(g, p.x, p.y)
		var s: float = 0.75 + fposmod(k2 * 0.37, 0.65)
		(xf[k2 % 3] as Array).append(Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * s), at))
		WorldProps.cyl(body, 0.32 * s, 4.5 * s, at)
	for v2 in 3:
		g.batch(kinds[v2], K.mat("oak"), xf[v2], 0.0)
