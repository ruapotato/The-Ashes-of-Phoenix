class_name GorgePlaces
extends Node3D
## What stands in the gorge that is neither the river nor the Trestles: the two stairs, the footbridge, the Old Man, the
## hanging garden, the caves, the light in the last fork, and the things put by for somebody who comes back with more in
## her hands (fire for the briar, ash for the culvert, rekindle for the garden's bridge, wingbeats for the shelf).

const L := preload("res://scripts/world/gorge_land.gd")
const K := preload("res://scripts/world/gorge_kit.gd")
const C := preload("res://scripts/world/canyon_kit.gd")

const FACE_Z := -11.0

var g: Gorge
var span: Broken                          # the garden's bridge
var bramble: WorldBramble
var shelf_at := Vector3.ZERO
var garden_top := Vector3.ZERO
var _shafts: Array = []                   # [mesh, strength by day, by night]
var _worms: Array[OmniLight3D] = []
var _lit := -1.0
var _t := 0.0


func _init(gorge: Gorge) -> void:
	g = gorge
	name = "GorgePlaces"
	_stairs()
	_footbridge()
	_old_man()
	_garden()
	_veil()
	_culvert()
	_briar()
	_shelf()
	_light_and_dark()
	_logs()
	_signs()


func work(p: Vector3, r: float) -> void:
	g.works.append([p, r])


# ---------------------------------------------------------------- the way up

func _stairs() -> void:
	# (each starts under the ground and comes up out of it, so that there is no edge to stub a toe on)
	var w0: float = L.height(L.on_wall(L.WEST, 60.0, 4.0, 1.6).x, 60.0)
	var west: PackedVector3Array = K.ledge(g, L.WEST, [[60.5, w0 - 0.7, 2.8], [58.5, w0 + 0.05, 2.8], [36.5, 14.0, 2.9], [34.0, 14.0, 4.4], [29.0, 14.0, 4.2]])
	K.treads(g, west, 1.9)
	var e0: float = L.height(L.on_wall(L.EAST, 36.0, 4.0, 1.6).x, 36.0)
	var east: PackedVector3Array = K.ledge(g, L.EAST, [[35.0, e0 - 0.7, 2.6], [37.0, e0 + 0.05, 2.6], [59.5, 14.0, 2.8], [62.0, 14.0, 4.4], [67.0, 14.0, 4.0]])
	K.treads(g, east, 1.8)
	for line: PackedVector3Array in [west, east]:
		for i in range(0, line.size(), 3):
			work(line[i], 2.0)
	for id: String in ["stair_w", "stair_e"]:
		var f: Transform3D = L.frame(id)
		var b := K.tunnel(g, f, PackedVector3Array([Vector3(0, 0, 0.3), Vector3(0, 0, -1.6), Vector3(0, 1.5, -4.4), Vector3(0, 3.7, -8.4), Vector3(0.4, 5.6, -12.0)]), [[1.5, 3.4], [1.5, 3.2], [1.5, 3.1], [1.5, 3.0], [1.4, 2.8]], "rock", 1.0, 0.25)
		for k in 14:
			var z: float = -1.9 - k * 0.72
			var y: float = 1.5 * clampf((-z - 1.6) / 2.8, 0.0, 1.0) + 2.2 * clampf((-z - 4.4) / 4.0, 0.0, 1.0) + 1.9 * clampf((-z - 8.4) / 3.6, 0.0, 1.0)
			WorldProps.part(b, WorldProps.mesh("gg_step%d" % (k % 3), func() -> Mesh: return MeshKit.round_box(Vector3(2.6, 0.34, 0.80), 0.05, 0.06, 70 + k % 3)), K.mat("wall_old"), Vector3(0, y - 0.10, z))
		K.light(g, f * Vector3(0.2, 6.6, -9.6), Color(1.0, 0.92, 0.74), 2.6, 9.0)
		K.lamp(g, f * Vector3(1.9, 3.9, 1.6), 0.5)
		var home: bool = id == "stair_w"
		g.add_way(f * Vector3(0, 3.2, -7.6), 1.7, "village" if home else "field")
		var yaw: float = f.basis.get_euler().y
		g.spots[id] = [f * Vector3(0, 0.25, 1.9), yaw]
		# (the board stands on the landing, to one side)
		_board(f * Vector3(2.9, -0.02, 1.7), yaw - 0.5, "UP: HEARTHVALE.\nDOWN: us.\n\nMind the edge. Mind the drips. Mind Clem, he worries." if home else "UP: SUNREACH FIELD.\nDOWN: us.\n\nThe bridge is CLOSED FOR REPAIRS.\n(The date on this has been changed a great many times.)", "West stair" if home else "East stair")


func _board(at: Vector3, yaw: float, text: String, _title: String = "") -> void:
	var b := WorldProps.body(g, at, yaw)
	K.pole(b, Vector3(0, -0.3, 0), Vector3(0.02, 1.7, 0), 0.06, "prop")
	WorldProps.part(b, MeshKit.round_box(Vector3(0.98, 0.30, 0.05), 0.03, 0.03, 7), K.mat("plank"), Vector3(0.02, 1.42, 0.07), Vector3.ONE, Vector3(0, 0, 0.05))
	WorldProps.part(b, MeshKit.round_box(Vector3(0.80, 0.24, 0.05), 0.03, 0.03, 8), K.mat("grey_plank"), Vector3(-0.04, 1.10, 0.07), Vector3.ONE, Vector3(0, 0, -0.04))
	for k in 5:                          # lettering, as far as anyone can tell from here
		WorldProps.part(b, WorldProps.mesh("gg_letters%d" % (k % 3), func() -> Mesh: return MeshKit.round_box(Vector3([0.16, 0.10, 0.21][k % 3], 0.035, 0.01), 0.004)), K.mat("cream"), Vector3(-0.30 + k * 0.155, 1.44 + 0.05 * (k * 0.155 - 0.3), 0.099), Vector3.ONE, Vector3(0, 0, 0.05))
	WorldProps.cyl(b, 0.10, 1.6)
	WorldProps.plaque(b, Vector3(0, 1.0, 0.3), "Read the board", text, 2.2)


func _footbridge() -> void:
	var z := 66.0
	var lv: float = L.level(L.centre(z), z)
	var a := Vector3(L.centre(z) - 6.2, lv + 3.3, z)
	var b := Vector3(L.centre(z) + 6.2, lv + 3.3, z)
	var c: Vector3 = L.ground(-9.0, 56.5) - Vector3(0, 0.02, 0)
	var d: Vector3 = L.ground(8.6, 75.0) - Vector3(0, 0.02, 0)
	C.bridge(g, a, b, -0.25)
	C.bridge(g, c, a + Vector3(-1.1, 0, -1.45), 0.0)
	C.bridge(g, d, b + Vector3(1.1, 0, 1.45), 0.0)
	var hold := WorldProps.body(g, Vector3.ZERO)
	for p: Vector3 in [a, b]:
		var sg: float = signf(p.x - L.centre(z))
		# the pier: what is left of a footing, and four legs on it
		var foot: Vector3 = L.ground(sg * 6.6, z)
		var q := Vector3(p.x + sg * 1.05, p.y, z)
		for dx: float in [-0.95, 0.95]:
			for dz: float in [-1.35, 1.35]:
				# (the two on the outside, away from the ramp, stand up as a corner rail)
				var tall: bool = dx * sg > 0.0 or dz * sg < 0.0
				K.pole(hold, Vector3(q.x + dx * 1.15, L.height(q.x + dx * 1.15, z + dz * 1.12) - 0.5, z + dz * 1.12), Vector3(q.x + dx, q.y + (1.0 if tall else -0.06), z + dz), 0.11, "prop", true)
		C.rope(hold, q + Vector3(sg * 0.95, 0.92, 1.35), q + Vector3(sg * 0.95, 0.92, -1.35), 0.10)
		C.rope(hold, q + Vector3(sg * 0.95, 0.92, -1.35 * sg), q + Vector3(-sg * 0.95, 0.92, -1.35 * sg), 0.10)
		WorldProps.collider(hold, Vector3(0.1, 1.0, 2.7), q + Vector3(sg * 1.0, 0.45, 0))
		WorldProps.collider(hold, Vector3(1.9, 1.0, 0.1), q + Vector3(0, 0.45, -1.4 * sg))
		for k0 in 7:
			K.plank(hold, q + Vector3(-1.15 + k0 * 0.385, -0.05, -1.5), q + Vector3(-1.15 + k0 * 0.385, -0.05, 1.5), 0.36, 0.09, "plank" if k0 % 3 else "grey_plank")
		WorldProps.collider(hold, Vector3(2.5, 0.12, 3.0), q - Vector3(0, 0.08, 0))
		K.pole(hold, Vector3(q.x - 0.95, p.y - 0.4, z - 1.35), Vector3(q.x + 0.95, foot.y + 0.6, z - 1.45), 0.07)
		K.pole(hold, Vector3(q.x + 0.95, p.y - 0.4, z + 1.35), Vector3(q.x - 0.95, foot.y + 0.6, z + 1.45), 0.07)
		work(foot, 2.6)
	for k in 5:
		work(c.lerp(a, k / 4.0) * Vector3(1, 0, 1) + Vector3(0, c.y, 0), 1.3)
		work(d.lerp(b, k / 4.0) * Vector3(1, 0, 1) + Vector3(0, d.y, 0), 1.3)
	g.surface_zones.append([Vector2(L.centre(z), z), 9.0, "wood", lv + 3.3])


# ---------------------------------------------------------------- the Old Man

## The frame of the face: the middle of its mouth on the water, +z looking upriver.
func face() -> Transform3D:
	var m: Vector3 = L.midstream("oldman", FACE_Z)
	return Transform3D(Basis(Vector3.UP, PI + 0.05), m)


## A great stone head bent down to the river with the water going in at its mouth. Whoever carved it only helped: most of
## it was there. The front is drawn as a relief - how far out the stone stands at every point - and so is the back.
func _old_man() -> void:
	var f: Transform3D = face()
	var b := StaticBody3D.new()
	b.transform = f
	b.set_meta("nobake", true)
	g.add_child(b)
	var nx := 84
	var ny := 84
	var wide := 7.6
	var low := -3.2
	var high := 13.6
	var mouth := func(x: float) -> float: return 3.0 * pow(maxf(0.0, 1.0 - pow(absf(x) / 4.5, 2.4)), 0.55)
	var gauss := func(x: float, y: float, cx: float, cy: float, sx: float, sy: float) -> float: return exp(-(pow((x - cx) / sx, 2.0) + pow((y - cy) / sy, 2.0)))
	# half width of the head at a height, and how far out its front stands
	var half := func(y: float) -> float: return wide * pow(maxf(0.0, 1.0 - pow(maxf(0.0, (y - 4.0) / 9.7), 2.6)), 0.5) * (1.0 - 0.06 * smoothstep(3.5, 7.0, y) * smoothstep(9.0, 7.0, y))
	var front := func(x: float, y: float) -> float:
		var h: float = half.call(y)
		var t: float = clampf(absf(x) / maxf(h, 0.01), 0.0, 1.0)
		var ax: float = absf(x)
		var o: float = 3.0 * pow(1.0 - pow(t, 2.8), 0.5)
		# a long nose, broad at the end, and its wings
		o += (1.3 + 1.7 * smoothstep(8.6, 4.9, y)) * exp(-pow(x / lerpf(0.72, 1.15, smoothstep(7.5, 4.8, y)), 2.0)) * smoothstep(9.2, 8.2, y) * smoothstep(3.75, 4.35, y)
		o += 1.1 * gauss.call(ax, y, 1.45, 4.75, 0.62, 0.55)
		# brows like two logs, and the sockets under them
		o += 2.3 * exp(-pow((y - 9.0 + 0.16 * ax) / 0.62, 2.0)) * smoothstep(0.3, 1.1, ax) * smoothstep(6.0, 4.6, ax)
		o -= 2.2 * gauss.call(ax, y, 2.75, 7.35, 1.35, 0.85)
		# the lids, shut, each a half ball with a slit under it
		o += 1.75 * pow(maxf(0.0, 1.0 - pow((ax - 2.75) / 1.12, 2.0) - pow((y - 7.35) / 0.78, 2.0)), 0.5)
		o -= 0.55 * exp(-pow((y - 6.98 - 0.10 * pow(ax - 2.75, 2.0)) / 0.10, 2.0)) * smoothstep(1.15, 0.9, absf(ax - 2.75))
		# cheeks, and a crease from the nose down past the mouth
		o += 1.25 * gauss.call(ax, y, 4.0, 5.6, 1.35, 1.05)
		o -= 0.95 * exp(-pow((ax - 2.45 - 0.55 * (5.3 - y)) / 0.30, 2.0)) * smoothstep(3.2, 4.0, y) * smoothstep(5.9, 5.2, y)
		o += 0.95 * exp(-pow((y - 3.45 + 0.05 * ax * ax * 0.6) / 0.42, 2.0)) * smoothstep(4.8, 3.6, ax)
		# three lines across his forehead
		for q in 3:
			o -= 0.55 * exp(-pow((y - 10.2 - q * 0.72 + 0.10 * cos(x * 0.9 + q)) / 0.13, 2.0)) * smoothstep(4.6, 3.2, ax)
		return o
	# how much light gets in: the dark is painted, for down here there is not enough sun to do it
	var shade := func(x: float, y: float) -> float:
		var ax: float = absf(x)
		var o: float = 1.0
		o -= 0.62 * gauss.call(ax, y, 2.75, 7.9, 1.5, 0.75)
		o -= 0.40 * gauss.call(ax, y, 1.5, 6.9, 0.45, 1.2)
		o -= 0.75 * exp(-pow((y - 6.96 - 0.10 * pow(ax - 2.75, 2.0)) / 0.13, 2.0)) * smoothstep(1.25, 0.9, absf(ax - 2.75))
		o -= 0.65 * exp(-pow((ax - 2.45 - 0.55 * (5.3 - y)) / 0.26, 2.0)) * smoothstep(3.2, 4.0, y) * smoothstep(5.9, 5.2, y)
		o -= 0.70 * gauss.call(ax, y, 0.62, 4.12, 0.34, 0.26)
		o -= 0.45 * gauss.call(x, y, 0.0, 3.95, 2.0, 0.18)
		for q in 3:
			o -= 0.5 * exp(-pow((y - 10.2 - q * 0.72 + 0.10 * cos(x * 0.9 + q)) / 0.15, 2.0)) * smoothstep(4.6, 3.2, ax)
		o += 0.30 * exp(-pow(x / 0.5, 2.0)) * smoothstep(8.6, 7.5, y) * smoothstep(4.2, 4.8, y)
		o += 0.28 * gauss.call(ax, y, 2.75, 7.45, 0.7, 0.28) + 0.25 * gauss.call(ax, y, 4.0, 5.9, 1.0, 0.5) + 0.25 * exp(-pow((y - 9.2 + 0.16 * ax) / 0.35, 2.0)) * smoothstep(5.6, 4.6, ax)
		return clampf(o * 1.25, 0.10, 1.6)
	for back in 2:
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		var col := PackedColorArray()
		for j in ny + 1:
			var y: float = lerpf(low, high, float(j) / ny)
			for i in nx + 1:
				var t2: float = float(i) / nx * 2.0 - 1.0
				var x: float = t2 * float(half.call(y))
				var w: Vector3 = f * Vector3(x, y, 0)
				var o2: float
				if back == 0:
					o2 = front.call(x, y) + 0.22 * K.rnd(w.x * 2.0, w.y * 2.2, 4.0) * (1.0 - pow(absf(t2), 4.0))
				else:
					o2 = -3.4 * pow(1.0 - pow(absf(t2), 2.6), 0.5) - 0.7 * K.rnd(w.x * 1.2, w.y * 1.4, 9.0) * (1.0 - pow(absf(t2), 4.0))
				v.append(Vector3(x, y, o2))
				var lit: float = shade.call(x, y) if back == 0 else 0.9
				col.append(Color(lit, lit, lit))
				uv.append(Vector2(0.5, 0.5))
		for j2 in ny:
			for i2 in nx:
				var a: int = j2 * (nx + 1) + i2
				var mid: Vector3 = (v[a] + v[a + nx + 2]) * 0.5
				if mid.y < float(mouth.call(mid.x)) and absf(mid.x) < 4.5:
					continue
				if back == 0:
					idx.append_array(PackedInt32Array([a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2]))
				else:
					idx.append_array(PackedInt32Array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]))
		C.stand(b, MeshKit.build(v, uv, idx, col), K.mat("face"))
	# the throat of it, and a rounded lip front and back that hides where they were cut
	var sh := KeepKit.Sheet.new()
	var rows := 9
	var prev: Array = []
	for r in rows:
		var z: float = lerpf(3.6, -3.6, float(r) / (rows - 1))
		var row: Array = []
		for k in 25:
			var u: float = -4.5 + 9.0 * k / 24.0
			var yy: float = maxf(low, float(mouth.call(u)) if absf(u) < 4.49 else low)
			var p := Vector3(u, yy + (0.30 * K.rnd(u * 2.0, z * 2.0, 60.0) if yy > 0.2 else 0.0), z)
			row.append([p, (Vector3(0, 0.5, z) - p).normalized()])
		if r > 0:
			for k2 in 24:
				sh.quad(prev[k2][0], row[k2][0], row[k2 + 1][0], prev[k2 + 1][0], prev[k2][1], row[k2][1], Vector2.ZERO, Vector2.ONE)
		prev = row
	KeepKit.stand(b, sh, K.mat("cave"))
	for end: float in [1.0, -1.0]:
		var pts := PackedVector3Array()
		var fat: Array = []
		for k3 in 25:
			var x3: float = -4.62 + 9.24 * k3 / 24.0
			var y3: float = float(mouth.call(clampf(x3, -4.48, 4.48)))
			if k3 == 0 or k3 == 24:
				y3 = -2.4
			pts.append(Vector3(x3, y3 + 0.22, (float(front.call(x3, y3 + 0.4)) - 0.35) if end > 0.0 else -2.9 * pow(1.0 - pow(absf(x3) / 7.6, 2.6), 0.5)))
			fat.append(0.55 + 0.10 * K.rnd(k3 * 2.0, end * 5.0))
		C.stand(b, C.weathered(MeshKit.tube(pts, fat, 10, Vector3(0, 0, 1)), 0.12, f.origin), K.mat("face"))
	# two teeth, worn
	for tx: float in [-1.5, 0.9]:
		WorldProps.part(b, C.weathered(MeshKit.round_box(Vector3(0.95, 1.0, 0.7), 0.24, 0.1, 6), 0.08), K.mat("old"), Vector3(tx, float(mouth.call(tx)) - 0.12, float(front.call(tx, 3.4)) - 0.75), Vector3.ONE, Vector3(0.1, 0, 0.06 * tx))
	# hair, eyebrows and a beard, all of it growing
	var green: Array = []
	for k4 in 70:
		var a4: float = PI * (k4 + 0.5) / 70.0
		var y4: float = 9.6 + 3.9 * sin(a4)
		var x4: float = -cos(a4) * float(half.call(y4)) * 0.92
		green.append(Transform3D(Basis(Vector3.UP, k4 * 2.4).scaled(Vector3.ONE * (1.3 + 0.7 * absf(sin(k4 * 1.9)))), f * Vector3(x4, y4 - 0.1, 1.2 * sin(k4 * 5.0))))
	for sx: float in [-1.0, 1.0]:
		for k5 in 9:
			var x5: float = sx * (1.4 + k5 * 0.36)
			green.append(Transform3D(Basis(Vector3.UP, k5 * 1.9).scaled(Vector3.ONE * 0.85), f * Vector3(x5, 9.30 - 0.16 * absf(x5), float(front.call(x5, 9.1)) - 0.35)))
	g.batch(C.plant("gg_fern", 15, 0.72, 0.075, 0.80), K.mat("fern"), green, 110.0)
	var beard: Array = []
	for k6 in 15:
		var x6: float = -4.3 + k6 * 0.61 + 0.1 * sin(k6 * 3.0)
		beard.append(Transform3D(Basis(Vector3.UP, k6 * 2.0).scaled(Vector3(1.0, 0.52 + 0.12 * sin(k6 * 2.7), 1.0)), f * Vector3(x6, float(mouth.call(x6)) + 0.55, float(front.call(x6, 3.6)) - 0.1)))
	g.batch(K.vine(0, 3.5), K.mat("vine"), beard, 110.0)
	for k7 in 5:                      # and trees, like a hat
		var p7: Vector3 = f * Vector3(-3.2 + k7 * 1.6, 12.6 - 0.35 * absf(k7 - 2.0) * absf(k7 - 2.0), -0.3 + 0.6 * sin(k7 * 2.0))
		g._rim_tree(p7 + Vector3(0, 1.0, 0), 0.55 + 0.15 * absf(sin(k7 * 2.0)))
	work(f.origin + Vector3(0, 1.0, 0), 8.0)
	VillageBuild.kept_stone(g, "gg_s_eye", 20, f * Vector3(0.0, 13.0, 0.4))
	WorldProps.plaque(g, L.ground(-1.6, -19.0) + Vector3(0, 1.0, 0), "Look at the old man", "A stone head as big as a barn, bent down to the river with its eyes shut. Half the water goes in at its mouth and does not seem to make it any happier.\n\nSomebody has cut the lips a little finer than the river would have bothered to. The rest was like that already.\n---\nFlick: \"Sixty years of drinking and he's STILL thirsty. ...Longer than that, look at him. Six hundred.\"", 3.0)
	work(L.ground(-1.6, -19.0), 1.4)


# ---------------------------------------------------------------- the hanging garden

func _garden() -> void:
	var b0: float = L.base(L.EAST, -88.0)
	var g0: float = L.height(L.on_wall(L.EAST, -65.5, b0 - 1.5, 1.4).x, -65.5)
	var y1: float = b0 + 6.2
	var y2: float = y1 + 4.2
	var low: PackedVector3Array = K.ledge(g, L.EAST, [[-62.5, g0 - 0.8, 2.3], [-65.5, g0 + 0.03, 2.5], [-86.0, y1, 2.7], [-90.0, y1, 4.6], [-97.0, y1, 4.4]])
	K.treads(g, low, 1.7)
	var top: PackedVector3Array = K.ledge(g, L.EAST, [[-105.5, y2, 3.6], [-109.0, y2, 5.0], [-115.0, y2, 4.6]])
	for line: PackedVector3Array in [low, top]:
		for i in range(0, line.size(), 4):
			work(line[i], 1.3)
	# what crossed from the one to the other
	span = Broken.new("gg_garden_bridge")
	var a: Vector3 = low[low.size() - 1] + Vector3(-0.4, -0.02, 0.5)
	var b: Vector3 = top[0] + Vector3(-0.3, -0.02, -0.5)
	span.position = a
	span.centre = (b - a) * 0.4 + Vector3(0, 0.6, 0)
	span.reach = 11.0
	C.bridge(g, a, b, 0.25, null, span.whole)
	for e: Array in [[Vector3(0.95, 0, 0), 0], [Vector3(-0.95, 0, 0), 0], [b - a + Vector3(0.95, 0, 0), 1], [b - a + Vector3(-0.95, 0, 0), 1]]:
		K.pole(span.ruin, (e[0] as Vector3) - Vector3(0, 0.4, 0), (e[0] as Vector3) + Vector3(0, 1.15 - 0.3 * int(e[1]), 0.06), 0.09)
	for k in 4:
		K.plank(span.ruin, Vector3(-0.7, 0.05 + 0.05 * k, 0.5 + k * 0.12), Vector3(0.75, 0.05 + 0.04 * k, 0.7 - k * 0.2), 0.3)
	g.add_child(span)
	# flowers. All of them.
	var beds: Dictionary = {"petal_pink": [], "petal_white": [], "petal_blue": [], "fern_pale": []}
	for i2 in 150:
		var line2: PackedVector3Array = low if i2 % 3 else top
		var p: Vector3 = line2[(line2.size() - 1 - (i2 * 7) % 14) if i2 % 3 else (i2 * 5) % line2.size()]
		var off: float = 0.7 + 1.0 * L.hash1(i2 * 1.3)
		var q: Vector3 = p + Vector3(off * (1.0 if i2 % 4 else -1.05), -0.03, 0.6 * sin(i2 * 2.1))
		var id: String = ["petal_pink", "petal_white", "petal_blue", "fern_pale"][(i2 / 6) % 4]
		(beds[id] as Array).append(Transform3D(Basis(Vector3.UP, i2 * 2.4).scaled(Vector3.ONE * (0.6 + 0.5 * L.hash1(i2 * 3.3))), q))
	for id2: String in beds:
		g.batch(K.spire(1) if id2.begins_with("petal") else C.plant("gg_fern2", 12, 0.95, 0.060, 0.62), K.mat(id2), beds[id2])
	var hang: Array = []
	for i3 in 40:
		var line3: PackedVector3Array = low if i3 % 3 else top
		var p3: Vector3 = line3[int(L.hash1(i3 * 2.7) * (line3.size() - 1)) if i3 % 3 == 0 else line3.size() - 1 - int(L.hash1(i3 * 2.7) * 16.0)]
		hang.append(Transform3D(Basis(Vector3.UP, i3 * 1.7), p3 + Vector3(-1.9 - 0.4 * L.hash1(i3), -0.15, 0.4 * sin(i3 * 4.0))))
	g.batch(K.vine(1, 5.5), K.mat("vine"), hang.slice(0, 26), 110.0)
	g.batch(K.vine(0, 3.5), K.mat("vine_red"), hang.slice(26), 110.0)
	garden_top = top[top.size() - 4]
	var cache := WorldCache.new("gg_garden", true, 0, "Bedded in the flowers, where nobody has been to pick any of them. The lid says, in the same tall letters as everything else down here: FOR WHOEVER PUTS IT BACK.")
	cache.position = garden_top + Vector3(0.7, 0.0, 0)
	cache.rotation.y = -PI * 0.5
	g.add_child(cache)
	VillageBuild.kept_stone(g, "gg_s_gard1", 5, low[low.size() - 5] + Vector3(-0.6, 0.02, 0))
	VillageBuild.kept_stone(g, "gg_s_gard2", 5, top[5] + Vector3(-0.8, 0.02, 0))
	WorldProps.plaque(g, a + Vector3(0.9, 0.9, 1.0), "Look at the posts", func() -> String:
		if span.on:
			return "A little rope bridge, every knot of it new. It goes up to the top terrace, where the flowers are."
		return "Two posts here, and two more on the terrace beyond, and four rotten planks. There was a bridge between them once, just wide enough for somebody with a watering can.\n---\nFlick: \"%s\"" % ("You know what to do with THOSE." if GameState.has_item("rekindle") else "Everything round here is a bridge that isn't."), 2.4)


# ---------------------------------------------------------------- the caves

func _veil() -> void:
	var f: Transform3D = L.frame("veil")
	K.tunnel(g, f, PackedVector3Array([Vector3(0, 0, 0.3), Vector3(0, 0.02, -1.8), Vector3(0.5, 0.05, -4.4), Vector3(0.7, 0.05, -7.2), Vector3(0.4, 0.05, -9.4)]), [[1.9, 3.6], [1.8, 3.2], [3.0, 3.9], [3.4, 4.2], [2.4, 3.4]], "cave", 1.1, 0.4)
	var c := WorldCache.new("gg_veil", false, 30, "Behind the water, dry as a cupboard. Whoever hid this liked being able to hear that nobody was coming.")
	c.position = f * Vector3(0.6, 0.05, -7.9)
	c.basis = f.basis
	g.add_child(c)
	# the first bridge, being begun: she is laying a stone
	var pic := WorldProps.painting(g, f * Vector3(2.80, 1.42, -5.8), Vector2(1.95, 1.72), Color(0.24, 0.42, 0.30), 0, false, 0.9)
	pic.basis = f.basis * Basis(Vector3.UP, -PI * 0.5 - 0.08)
	var slab := WorldProps.body(g, f * Vector3(2.97, 0.0, -5.8), f.basis.get_euler().y - PI * 0.5 - 0.08)
	WorldProps.part(slab, C.weathered(MeshKit.round_box(Vector3(2.35, 2.55, 0.24), 0.08, 0.05, 4), 0.02), K.mat("block"), Vector3(0, 1.22, -0.0))
	WorldProps.plaque(g, f * Vector3(2.3, 1.1, -5.2), "Look at the painting", "Under the drips, on a slab somebody has set up to keep it dry: a girl with red hair, in a green dress of no fashion anybody remembers, holding out both her hands. Behind her, faint, the first six stones of an arch.\n\nUnderneath, in letters so old they have gone round at the corners: SHE HELD THE FIRST ONE TILL THE OTHERS CAME.\n---\nFlick: \"That's the OLD bridge. The stone one. That's hundreds of years ago. ...She's got your ears.\"", 1.9)
	K.light(g, f * Vector3(0.6, 2.4, -5.4), Color(0.62, 0.95, 0.90), 1.1, 7.0)
	# the veil itself comes straight down from the rim, well out from the rock
	var z := 27.0
	var r: Vector3 = L.on_wall(L.EAST, z, L.RIM - 0.8, 0.3)
	var foot: Vector3 = L.ground(L.tow_u(z) - 0.4, z)
	var x: float = minf(r.x, foot.x)
	g.river.fall(PackedVector3Array([r + Vector3(1.2, 0.4, 0), r, Vector3(lerpf(r.x, x, 0.6), 36.0, z), Vector3(x, 24.0, z), Vector3(x, 12.0, z), Vector3(x, foot.y + 0.05, z)]), Vector3(0, 0, 1), [1.2, 1.4, 1.9, 2.6, 3.2, 3.8], 2.2)
	g.river.spray(Vector3(x, foot.y + 0.15, z), 1.6, 3.6, 40, 1.7)
	work(Vector3(x, foot.y, z), 2.2)


func _culvert() -> void:
	var f: Transform3D = L.frame("culvert")
	K.tunnel(g, f, PackedVector3Array([Vector3(0, 0, 0.3), Vector3(0, 0, -1.6), Vector3(0, 0.02, -3.6), Vector3(-0.3, 0.04, -6.2), Vector3(-0.3, 0.04, -8.0)]), [[1.5, 2.7], [1.45, 2.5], [1.9, 2.8], [2.5, 3.2], [1.9, 2.6]], "cave", 0.95, 0.3)
	var bars := WorldBars.new(3.2, 2.7)
	bars.transform = f.translated_local(Vector3(0, 0, -1.3))
	g.add_child(bars)
	var cage := CagedPhoenix.new("gg_culvert")
	cage.position = f * Vector3(-0.3, 0.05, -5.6)
	g.add_child(cage)
	K.light(g, f * Vector3(-0.3, 2.1, -4.6), Color(1.0, 0.62, 0.32), 1.0, 5.0)
	WorldProps.plaque(g, f * Vector3(0, 1.1, 0.2), "Look through the bars", func() -> String:
		if GameState.flag("freed_gg_culvert"):
			return "An iron grate, and nobody behind it."
		return "An old drain, with an iron grate across it, and behind the grate a cage, and in the cage two bright eyes that have seen people stop and look before.\n---\nFlick: \"That's THISTLE. No - that's her sister. HOLD ON! We'll be - we'll get - %s\"" % ("Ember, you can go through that. You can go through that like SMOKE." if GameState.has_item("ashform") else "we'll come BACK, all right? As soon as we're thinner!"), 1.9)


func _briar() -> void:
	var f: Transform3D = L.frame("briar")
	K.tunnel(g, f, PackedVector3Array([Vector3(0, 0, 0.3), Vector3(0, 0, -1.8), Vector3(-0.4, 0.05, -4.2), Vector3(-0.4, 0.05, -6.4)]), [[1.7, 3.1], [1.6, 2.8], [2.3, 3.1], [1.8, 2.6]], "cave", 1.0, 0.35)
	bramble = WorldBramble.new("gg_briar", 3.4, 2.7, 1.2)
	bramble.transform = f.translated_local(Vector3(0, 0, 0.35))
	g.add_child(bramble)
	var c := WorldCache.new("gg_briar", true, 0, "The briar had grown right round it, as if it had been told to.")
	c.position = f * Vector3(-0.4, 0.05, -5.0)
	c.basis = f.basis
	g.add_child(c)
	K.light(g, f * Vector3(-0.4, 2.0, -3.6), Color(1.0, 0.70, 0.40), 0.9, 5.0)


## Two shelves up from the east landing. There is no way there but wingbeats.
func _shelf() -> void:
	var line: PackedVector3Array = K.ledge(g, L.EAST, [[43.0, 21.0, 2.4], [46.0, 21.0, 3.6], [51.0, 21.0, 2.6]])
	shelf_at = line[line.size() / 2]
	VillageBuild.kept_stone(g, "gg_s_shelf", 50, shelf_at + Vector3(0, 0.02, 0.8))
	for i in line.size():
		work(line[i], 1.6)
	var nest := WorldProps.part(WorldProps.body(g, shelf_at + Vector3(0.6, 0.12, -1.4)), WorldProps.mesh("big_nest", func() -> Mesh: return MeshKit.ring(1.0, 1.0, Vector2(0.34, 0.26), 16, 6)), WorldProps.mat("nest"), Vector3.ZERO, Vector3.ONE * 0.62)
	nest.set_meta("nobake", true)
	WorldProps.plaque(g, shelf_at + Vector3(0.6, 0.6, -1.0), "Look in the nest", "Swifts. Somebody has been leaving them ends of red thread, and they have used every one.\n---\nFlick: \"You can see the bridge from here. The UNDERNEATH of it. There's a chalk line all the way across the end, dead straight, and then it's just... cut.\"", 2.0)


# ---------------------------------------------------------------- light, dark, and what has washed up

func _light_and_dark() -> void:
	# the west arm of the last fork lies open to the sky, for as far as there is any
	for e: Array in [[78.0, 0.6, 2.1], [85.0, -0.8, 2.6], [93.0, 0.5, 3.0], [101.0, -0.4, 2.4]]:
		var p: Vector3 = L.midstream("light", e[0]) + Vector3(e[1], 0, 0)
		_shaft(p + Vector3(5.5, 39.0, -9.0), p - Vector3(0, 0.6, 0), 1.6, e[2], Color(1.0, 0.95, 0.68), 0.20, 0.045)
		var l := K.light(g, p + Vector3(0, 3.0, 0), Color(1.0, 0.94, 0.70), 1.6, 9.0)
		_worms.append(l)
	# elsewhere it gets down where it can
	for e2: Array in [[-132.0, 6.0, 2.4], [-88.0, 12.0, 2.6], [-78.0, 2.0, 1.8], [-48.0, 0.0, 1.5], [-12.0, 9.0, 2.2], [40.0, -13.0, 2.6], [52.0, 3.0, 2.2], [132.0, 5.0, 2.4]]:
		var q: Vector3 = L.ground(e2[1], e2[0])
		_shaft(q + Vector3(5.0, 38.0, -8.0), q, 1.3, e2[2], Color(0.98, 0.96, 0.76), 0.17, 0.022)
	# glow-worms, all along its wall: for whoever comes by night
	var worms: Array = []
	for k in 260:
		var z: float = 74.0 + 40.0 * L.hash1(k * 1.37)
		var y: float = L.level(L.centre(z) - 10.0, z) + 2.4 + 8.0 * L.hash1(k * 2.71)
		worms.append(Transform3D(Basis.from_scale(Vector3.ONE * (0.5 + L.hash1(k * 5.0))), L.on_wall(L.WEST, z, y, 0.10)))
	g.batch(WorldProps.mesh("gg_worm", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.01, -0.12, 0), Vector3(0, -0.24, 0.01)]), [0.012, 0.022, 0.016], 5)), K.mat("glow"), worms, 100.0)
	# the east arm goes under the rock
	var b := WorldProps.body(g, Vector3.ZERO)
	b.set_meta("nobake", true)
	var pts := PackedVector3Array()
	var fat: Array = []
	for i in 15:
		var z2: float = 80.0 + i * 1.75
		var f: float = i / 14.0
		var m: Vector3 = L.midstream("dark", z2)
		pts.append(Vector3(m.x + 0.6, L.midstream("dark", 84.0).y + 7.2 + 0.8 * sin(f * PI), z2))
		fat.append(Vector2(lerpf(5.4, 7.6, sin(f * PI)), lerpf(1.2, 2.5, pow(sin(f * PI), 0.6))))
	C.stand(b, C.weathered(MeshKit.tube(pts, fat, 22, Vector3.RIGHT), 0.55), K.mat("rock"))
	var hang: Array = []
	for k2 in 34:
		var f2: float = L.hash1(k2 * 1.9)
		var z3: float = 81.0 + (0.0 if k2 % 2 else 22.6) + 1.2 * f2
		hang.append(Transform3D(Basis(Vector3.UP, k2 * 1.3).scaled(Vector3(1, 0.6 + 0.4 * f2, 1)), L.midstream("dark", z3) + Vector3(-4.6 + 9.4 * L.hash1(k2 * 3.7), 6.9, 0)))
	g.batch(K.vine(1, 5.5), K.mat("vine"), hang, 110.0)


func _shaft(top: Vector3, foot: Vector3, r0: float, r1: float, col: Color, day: float, night: float) -> void:
	var mi: MeshInstance3D = C.light_shaft(g, top, foot, r0, r1, col)
	mi.visibility_range_end = 130.0
	_shafts.append([mi, day, night])


func _logs() -> void:
	# whole trees the river has brought and not had a use for
	for e: Array in [[-128.0, -9.0, -120.0, -13.5, 0.42], [-63.0, 9.0, -57.0, 5.0, 0.34], [26.0, -9.5, 30.0, -4.5, 0.36], [78.0, -1.5, 85.0, 2.0, 0.40], [144.0, -7.0, 147.0, 6.0, 0.46], [118.0, 7.5, 126.0, 12.0, 0.38]]:
		var a: Vector3 = L.ground(e[1], e[0])
		var b2: Vector3 = L.ground(e[3], e[2])
		var r: float = e[4]
		a.y = maxf(a.y + r * 0.5, L.level(a.x, a.z) + 0.05)
		b2.y = maxf(b2.y + r * 0.6, L.level(b2.x, b2.z) + 0.10)
		var b := WorldProps.body(g, Vector3.ZERO)
		var mid: Vector3 = (a + b2) * 0.5
		mid.y = maxf(mid.y, L.height(mid.x, mid.z) + r * 0.6)
		K.lump(b, C.weathered(MeshKit.tube(MeshKit.bezier(a, a.lerp(mid, 0.66), b2.lerp(mid, 0.66), b2, 12), [r * 1.25, r * 1.1, r, r, r * 0.98, r * 0.95, r * 0.9, r * 0.88, r * 0.82, r * 0.78, r * 0.7, r * 0.6, r * 0.42], 10), 0.05, a, 3.0), "trunk")
		for k in 4:
			var p: Vector3 = a.lerp(b2, 0.55 + k * 0.12)
			var out := Vector3(sin(k * 2.0 + r * 9.0), 0.75, cos(k * 2.0 + r * 9.0)).normalized()
			K.pole(b, p, p + out * (0.9 + 0.5 * absf(sin(k * 3.0))), 0.07, "trunk")
	# the boom across the bottom: nothing gets as far as the Swallow
	var z := 147.6
	WorldProps.collider(WorldProps.body(g, Vector3(L.centre(z), 0, z + 0.6)), Vector3(22.0, 7.0, 0.5), Vector3(0, 0.4, 0))
	var s := WorldProps.body(g, L.ground(L.tow_u(141.0) + 0.8, 141.0), -PI * 0.5)
	WorldProps.plaque(s, Vector3(0, 0.9, 0), "Look at the end of the river", "The last pool goes quiet, and brown, and slides under the wall at the bottom without a sound. The raftmen called it the Swallow, and put a boom across it, and never mentioned it again.\n---\nFlick: \"Where does it come OUT?\"\n\nMirrormere, probably.\n\nFlick: \"PROBABLY?\"", 2.6)


func _signs() -> void:
	g.works.append([L.tow(-112.0), 1.2])
	_board(L.ground(L.tow_u(-113.0) + 1.3, -113.0), -1.9, "THE HEAD.\n\nRAFTS: put in here. Keep your line. Sing.\nEVERYBODY ELSE: the path goes back down the way you came. It is the only thing here that does.")
	_board(L.ground(L.tow_u(70.0) - 1.3, 71.0), -1.2, "UPSTREAM: the bridge pool, the stairs, the Head.\nDOWNSTREAM: the last pool.\n\nThe river goes one way. This path goes both. Think on.")
	_board(L.ground(L.tow_u(30.5) + 1.2, 31.5), -2.4, "STAIR, just here, up to Sunreach Field.\nFOOTBRIDGE, down a bit: the Trestles, and the stair to Hearthvale.\nUP THE PATH: the Old Man, the garden, the Head.")
	work(L.ground(L.tow_u(-113.0) + 1.3, -113.0), 0.9)
	work(L.ground(L.tow_u(70.0) - 1.3, 71.0), 0.9)
	work(L.ground(L.tow_u(30.5) + 1.2, 31.5), 0.9)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.3
	var day: float = GameState.daylight()
	if absf(day - _lit) < 0.01:
		return
	_lit = day
	for e: Array in _shafts:
		var m: ShaderMaterial = (e[0] as MeshInstance3D).material_override
		m.set_shader_parameter("strength", lerpf(e[2], e[1], day))
		m.set_shader_parameter("tint", Color(0.55, 0.72, 1.0).lerp(Color(1.0, 0.95, 0.70), day))
	for l in _worms:
		l.light_energy = lerpf(0.9, 1.7, day)
		l.light_color = Color(0.45, 0.95, 0.85).lerp(Color(1.0, 0.94, 0.70), day)
