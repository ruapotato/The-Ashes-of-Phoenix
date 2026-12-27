class_name TradePics
extends RefCounted
## The things that change hands in the long swap (scripts/world/trade.gd), built round the origin of the node they are given.


static func of(id: String) -> Callable:
	return {"scarf": scarf, "rope": rope, "hat": hat_alone, "spyglass": spyglass, "seaweed": seaweed, "leek": leek, "glue": glue, "honey": honey, "skystone": skystone, "bar": bar}[id]


static func _m(c: Color, opts: Dictionary = {}) -> ShaderMaterial:
	return ShopPics._m(c, opts)


static func _line(n: Node3D, pts: Array, r: Variant, mat: Material, sides: int = 8, up: Vector3 = Vector3.UP) -> MeshInstance3D:
	var list: Array = r if r is Array else ShopPics._same(float(r), pts.size())
	return WorldProps.part(n, MeshKit.tube(PackedVector3Array(pts), list, sides, up), mat)


const RED := Color(0.78, 0.20, 0.16)
const CREAM := Color(0.94, 0.86, 0.68)


## A flat knitted band along `pts`, in stripes, `w` wide and `t` thick, standing on its edge along `up`.
static func _band(n: Node3D, pts: Array, w: float, t: float, up: Vector3) -> void:
	var mats: Array = [_m(RED, {"grain": 0.55, "grain_scale": 30.0}), _m(CREAM, {"grain": 0.45, "grain_scale": 30.0})]
	var k := 0
	var i := 0
	while i < pts.size() - 1:
		var j: int = mini(i + 3, pts.size() - 1)
		var run: Array = pts.slice(i, j + 1)
		var size: Array = []
		for q in run.size():
			size.append(Vector2(t, w))   # (thickness first: the wide way lies across `up`)
		_line(n, run, size, mats[k % 2], 8, up)
		i = j
		k += 1


static func _fringe(n: Node3D, at: Vector3, across: Vector3, down: Vector3, w: float) -> void:
	for k in 5:
		var p: Vector3 = at - down * 0.045 + across * (k - 2) * w * 0.4
		_line(n, [p, p + down * 0.09 + across * 0.004, p + down * 0.14], [0.010, 0.009, 0.004], _m(CREAM if k % 2 == 0 else RED, {"outline": 0.003}), 5)


## Wound up in loops the way she would carry it, with both ends hanging.
static func scarf(n: Node3D) -> void:
	for turn in 4:
		var pts: Array = []
		for i in 31:
			var a: float = TAU * i / 30.0
			var r: float = 0.20 + 0.020 * sin(turn * 2.1)
			pts.append(Vector3(sin(a) * r, 0.62 + 0.62 * r * (1.0 + cos(a)) + 0.012 * sin(a * 3.0 + turn), 0.055 * (turn - 1.5) + 0.02 * sin(a * 2.0 + turn)))
		_band(n, pts, 0.060, 0.034, Vector3.BACK)
	# what holds the loops together, and what is left over
	_band(n, [Vector3(-0.10, 0.70, 0.14), Vector3(0.0, 0.715, 0.16), Vector3(0.10, 0.70, 0.14)], 0.075, 0.030, Vector3.UP)
	for sx: float in [-0.085, 0.09]:
		var hang: Array = []
		var low: float = 0.02 if sx < 0.0 else 0.16
		for i in 16:
			var t: float = i / 15.0
			hang.append(Vector3(sx * (1.0 + 0.5 * t) + 0.016 * sin(t * 7.0), lerpf(0.69, low, t), 0.12 + 0.02 * sin(t * 4.0)))
		_band(n, hang, 0.052, 0.016, Vector3.BACK)
		_fringe(n, hang[15], Vector3.RIGHT, Vector3.DOWN, 0.070)


## Four turns of it round an old man's neck.
static func worn_scarf(n: Node3D) -> void:
	var g := Node3D.new()
	n.add_child(g)
	for turn in 4:
		var pts: Array = []
		for i in 25:
			var a: float = TAU * i / 24.0
			var r: float = 0.155 + 0.018 * sin(turn * 2.1) + 0.012 * (3 - turn)
			pts.append(Vector3(sin(a) * r, 0.885 + turn * 0.040 + 0.010 * sin(a * 2.0 + turn), cos(a) * r * 0.92))
		_band(g, pts, 0.034, 0.030, Vector3.UP)
	# both ends down his front
	for sx: float in [-0.075, 0.07]:
		var hang: Array = []
		var low: float = 0.36 if sx < 0.0 else 0.50
		for i in 13:
			var t: float = i / 12.0
			hang.append(Vector3(sx + 0.012 * sin(t * 5.0), lerpf(0.93, low, t), 0.185 + 0.075 * sin(minf(t * 1.9, 1.57)) + 0.02 * t))
		_band(g, hang, 0.040, 0.014, Vector3.BACK)
		_fringe(g, hang[12], Vector3.RIGHT, Vector3.DOWN, 0.056)


## A coil of heavy rope, one end cut off clean and the other whipped with red.
static func rope(n: Node3D) -> void:
	var hemp := _m(Color(0.76, 0.60, 0.36), {"color2": Color(0.50, 0.36, 0.20), "gradient": 1.0, "grain": 0.3, "grain_scale": 34.0})
	for turn in 4:
		var pts: Array = []
		var y: float = 0.045 + turn * 0.068
		for i in 33:
			var a: float = TAU * i / 32.0
			var r: float = 0.27 + 0.014 * sin(turn * 2.7 + 1.0)
			pts.append(Vector3(cos(a) * r, y + 0.008 * sin(a * 3.0 + turn), sin(a) * r))
		_line(n, pts, 0.040, hemp, 8)
		# the lay of the strands
		for k in 34:
			var b: float = TAU * k / 34.0
			var o := Vector3(cos(b), 0, sin(b))
			var side := Vector3(-sin(b), 0, cos(b))
			_line(n, [o * 0.300 + side * -0.022 + Vector3(0, y - 0.026, 0), o * 0.316 + Vector3(0, y, 0), o * 0.300 + side * 0.022 + Vector3(0, y + 0.026, 0)], 0.0075, _m(Color(0.86, 0.72, 0.48), {"outline": 0.0}), 4)
	# two lashings, and the cut end
	for a2: float in [0.6, 3.6]:
		var o2 := Vector3(cos(a2), 0, sin(a2))
		_line(n, [o2 * 0.22, o2 * 0.212 + Vector3(0, 0.15, 0), o2 * 0.22 + Vector3(0, 0.305, 0), o2 * 0.325 + Vector3(0, 0.30, 0), o2 * 0.335 + Vector3(0, 0.15, 0), o2 * 0.325 + Vector3(0, 0.0, 0), o2 * 0.22], 0.016, _m(RED), 6)
	_line(n, [Vector3(0.0, 0.25, 0.27), Vector3(0.14, 0.27, 0.32), Vector3(0.26, 0.20, 0.40), Vector3(0.33, 0.06, 0.45)], 0.040, hemp, 8)
	WorldProps.part(n, MeshKit.column([[0.0, 0.040, 0.040], [0.012, 0.038, 0.038]], 12), _m(Color(0.95, 0.86, 0.64), {"outline": 0.0}), Vector3(0.332, 0.055, 0.452), Vector3.ONE, Vector3(PI - 0.5, 0, -0.4))


## A surveyor's straw hat with a green band and a string for under the chin: on a head, or by itself.
static func hat(n: Node3D) -> void:
	var straw := _m(Color(0.88, 0.75, 0.45), {"color2": Color(0.66, 0.48, 0.24), "gradient": 1.0, "grain": 0.25, "grain_scale": 34.0, "outline": 0.010})
	WorldProps.part(n, MeshKit.column([[0.100, 0.34, 0.36], [0.108, 0.37, 0.39], [0.118, 0.35, 0.37], [0.130, 0.222, 0.222], [0.215, 0.205, 0.205], [0.285, 0.175, 0.175], [0.300, 0.09, 0.10], [0.292, 0.0, 0.0]], 26), straw)
	WorldProps.part(n, MeshKit.column([[0.132, 0.228, 0.228], [0.175, 0.220, 0.220]], 26), _m(Color(0.18, 0.40, 0.28)))
	for k in 3:
		WorldProps.part(n, MeshKit.ring(0.262 + 0.034 * k, 0.262 + 0.034 * k, Vector2(0.004, 0.004), 26), _m(Color(0.62, 0.45, 0.22), {"outline": 0.0}), Vector3(0, 0.124 - 0.002 * k, 0))
	for sx: float in [-1.0, 1.0]:
		_line(n, [Vector3(sx * 0.215, 0.11, 0.0), Vector3(sx * 0.205, -0.05, 0.05), Vector3(sx * 0.12, -0.20, 0.10), Vector3(0.0, -0.245, 0.12)], 0.006, _m(Color(0.35, 0.22, 0.12), {"outline": 0.0}), 5)


static func hat_alone(n: Node3D) -> void:
	hat(n)
	# a ruler in the band, as they do
	WorldProps.part(n, MeshKit.round_box(Vector3(0.035, 0.20, 0.008), 0.004), _m(Color(0.96, 0.90, 0.72)), Vector3(0.205, 0.24, 0.08), Vector3.ONE, Vector3(0, 1.2, -0.25))


static func spyglass(n: Node3D) -> void:
	var g := Node3D.new()
	g.rotation = Vector3(0, 0, 0.42)
	g.position = Vector3(0, 0.26, 0)
	n.add_child(g)
	var brass := _m(Color(0.95, 0.70, 0.26), {"color2": Color(0.60, 0.36, 0.10), "gradient": 1.0, "spec": 1.0, "rim": 0.6, "grain": 0.1})
	var hide := _m(Color(0.42, 0.20, 0.12), {"grain": 0.5, "grain_scale": 24.0})
	var turn := Vector3(0, 0, PI / 2.0)
	WorldProps.part(g, MeshKit.column([[-0.36, 0.094, 0.094], [-0.32, 0.100, 0.100], [-0.30, 0.088, 0.088], [-0.02, 0.084, 0.084], [0.0, 0.094, 0.094], [0.03, 0.090, 0.090]], 22), hide, Vector3.ZERO, Vector3.ONE, turn)
	for x: float in [-0.35, -0.29, 0.0]:
		WorldProps.part(g, MeshKit.ring(0.094, 0.094, Vector2(0.014, 0.018), 22), brass, Vector3(-x, 0, 0), Vector3.ONE, turn)
	WorldProps.part(g, MeshKit.column([[0.0, 0.070, 0.070], [0.19, 0.068, 0.068], [0.20, 0.077, 0.077], [0.225, 0.077, 0.077]], 20), brass, Vector3.ZERO, Vector3.ONE, turn)
	WorldProps.part(g, MeshKit.column([[0.22, 0.054, 0.054], [0.37, 0.052, 0.052], [0.385, 0.072, 0.072], [0.42, 0.060, 0.060]], 20), brass, Vector3.ZERO, Vector3.ONE, turn)
	WorldProps.part(g, WorldProps.ball(), _m(Color(0.62, 0.86, 0.95), {"spec": 1.0, "emission": Color(0.10, 0.20, 0.25), "grain": 0.0}), Vector3(0.352, 0, 0), Vector3(0.016, 0.084, 0.084))


## A wet sack with more in it than it will hold.
static func seaweed(n: Node3D) -> void:
	WorldProps.part(n, MeshKit.column([[0.0, 0.20, 0.17], [0.06, 0.27, 0.23], [0.24, 0.26, 0.22], [0.40, 0.17, 0.15], [0.45, 0.15, 0.13], [0.50, 0.21, 0.18]], 20, true, false), _m(Color(0.62, 0.52, 0.36), {"color2": Color(0.34, 0.30, 0.24), "gradient": 1.0, "grain": 0.28, "grain_scale": 34.0, "double_sided": true}))
	WorldProps.part(n, MeshKit.ring(0.162, 0.142, Vector2(0.014, 0.014), 20), _m(Color(0.86, 0.76, 0.52)), Vector3(0, 0.435, 0))
	var greens: Array = [_m(Color(0.16, 0.42, 0.26), {"spec": 0.8, "double_sided": true}), _m(Color(0.34, 0.46, 0.14), {"spec": 0.8, "double_sided": true}), _m(Color(0.44, 0.22, 0.20), {"spec": 0.8, "double_sided": true})]
	WorldProps.part(n, MeshKit.blob(9, 0.25, 1.7), greens[0], Vector3(0, 0.48, 0), Vector3(0.18, 0.09, 0.16))
	for k in 13:
		var a: float = k * 2.399
		var o := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * (0.05 if k % 2 == 0 else -0.05)
		var far: float = 0.24 + 0.05 * (k % 3)
		var down: float = 0.10 + 0.07 * (k % 4)
		var pts := MeshKit.bezier(o * 0.06 + Vector3(0, 0.50, 0), o * 0.15 + Vector3(0, 0.68 + 0.03 * (k % 3), 0) + side, o * far + Vector3(0, 0.58, 0) - side, o * (far + 0.03) + Vector3(0, 0.50 - down, 0) + side, 9)
		_line(n, Array(pts), MeshKit.taper(10, Vector2(0.012, 0.004), Vector2(0.040, 0.005), 0.6), greens[k % 3], 6)
		if k % 3 == 1:
			for q: int in [4, 6]:
				WorldProps.part(n, WorldProps.ball(), greens[1], pts[q], Vector3.ONE * 0.022)


static func leek(n: Node3D) -> void:
	var g := Node3D.new()
	g.rotation = Vector3(0.0, 0.0, -0.10)
	n.add_child(g)
	WorldProps.part(g, MeshKit.column([[0.05, 0.030, 0.030], [0.07, 0.088, 0.088], [0.11, 0.105, 0.105], [0.20, 0.088, 0.088], [0.55, 0.082, 0.082], [0.70, 0.092, 0.092]], 18), _m(Color(0.74, 0.88, 0.52), {"color2": Color(0.98, 0.97, 0.88), "gradient": 1.0, "grain": 0.25, "grain_scale": 14.0}))
	for k in 16:
		var a: float = k * 2.4
		_line(g, [Vector3(cos(a) * 0.05, 0.07, sin(a) * 0.05), Vector3(cos(a) * 0.08, 0.02, sin(a) * 0.08), Vector3(cos(a + 0.4) * (0.10 + 0.02 * (k % 3)), -0.04 - 0.012 * (k % 4), sin(a + 0.4) * 0.10)], [0.006, 0.004, 0.0015], _m(Color(0.92, 0.88, 0.74), {"outline": 0.0}), 4)
	for k2 in 9:
		var left: bool = k2 % 2 == 0
		var row: int = k2 / 2
		var sx: float = -1.0 if left else 1.0
		var c := Color(0.22, 0.52, 0.24).lerp(Color(0.44, 0.68, 0.30), row / 4.0)
		var top: float = 1.12 + row * 0.07
		var pts := MeshKit.bezier(Vector3(sx * 0.045, 0.60, (row - 1.5) * 0.016), Vector3(sx * 0.09, 0.86, (row - 1.5) * 0.02), Vector3(sx * (0.30 - row * 0.055), top, (row - 1.5) * 0.05), Vector3(sx * (0.46 - row * 0.10), top - 0.20 + row * 0.075, (row - 1.5) * 0.09), 10)
		_line(g, Array(pts), MeshKit.taper(11, Vector2(0.014, 0.060), Vector2(0.012, 0.078), 0.4), _m(c, {"color2": c.lightened(0.25), "gradient": 1.0, "grain": 0.3, "double_sided": true}), 8, Vector3.BACK)


static func _jar(n: Node3D, inside: Color, glow: float) -> void:
	WorldProps.part(n, MeshKit.column([[0.0, 0.16, 0.16], [0.03, 0.195, 0.195], [0.26, 0.20, 0.20], [0.33, 0.15, 0.15], [0.35, 0.145, 0.145]], 24), _m(inside, {"color2": inside.darkened(0.35), "gradient": 1.0, "spec": 0.9, "rim": 0.8, "grain": 0.1, "emission": inside * glow}))
	WorldProps.part(n, MeshKit.ring(0.152, 0.152, Vector2(0.018, 0.022), 24), _m(Color(0.86, 0.92, 0.90), {"spec": 1.0}), Vector3(0, 0.355, 0))
	# the light on the glass
	for e: Array in [[-0.5, 0.05, 0.24, 0.012], [-0.32, 0.10, 0.20, 0.006]]:
		var a: float = e[0]
		_line(n, [Vector3(sin(a) * 0.200, e[1], cos(a) * 0.200), Vector3(sin(a) * 0.206, (float(e[1]) + float(e[2])) * 0.5, cos(a) * 0.206), Vector3(sin(a) * 0.202, e[2], cos(a) * 0.202)], [0.003, e[3], 0.003], Mats.toon(Color(1, 1, 1), {"outline": 0.0, "emission": Color(0.5, 0.5, 0.5)}), 6)


## Grey, thick, and with a wooden spoon in it that is not coming out.
static func glue(n: Node3D) -> void:
	_jar(n, Color(0.72, 0.64, 0.52), 0.05)
	WorldProps.part(n, MeshKit.blob(4, 0.12, 1.8), _m(Color(0.80, 0.73, 0.60), {"spec": 0.9}), Vector3(0, 0.355, 0), Vector3(0.135, 0.030, 0.135))
	var wood := _m(Color(0.62, 0.40, 0.22), {"grain": 0.5, "grain_scale": 12.0})
	_line(n, [Vector3(0.02, 0.30, 0.0), Vector3(0.10, 0.52, 0.02), Vector3(0.165, 0.70, 0.03)], [0.018, 0.016, 0.022], wood, 8)
	for e: Array in [[0.7, 0.10], [2.6, 0.16], [4.4, 0.08]]:
		var o := Vector3(sin(e[0]), 0, cos(e[0]))
		_line(n, [o * 0.13 + Vector3(0, 0.375, 0), o * 0.178 + Vector3(0, 0.365, 0), o * 0.190 + Vector3(0, 0.33 - float(e[1]) * 0.6, 0), o * 0.205 + Vector3(0, 0.33 - float(e[1]), 0)], [0.018, 0.020, 0.014, 0.020], _m(Color(0.80, 0.73, 0.60), {"spec": 0.9, "outline": 0.003}), 7)
	# what it was made of, on the label
	WorldProps.part(n, MeshKit.round_box(Vector3(0.17, 0.13, 0.012), 0.004), _m(CREAM), Vector3(0, 0.15, 0.200))
	WorldProps.part(n, MeshKit.column([[0.0, 0.016, 0.006], [0.045, 0.012, 0.006]], 8), _m(Color(0.70, 0.60, 0.48), {"outline": 0.0}), Vector3(0, 0.105, 0.209))
	WorldProps.part(n, WorldProps.ball(), _m(RED, {"outline": 0.0}), Vector3(0, 0.155, 0.208), Vector3(0.042, 0.026, 0.006))


static func honey(n: Node3D) -> void:
	_jar(n, Color(1.0, 0.62, 0.10), 0.35)
	# a cloth over the top, tied down
	var cloth := _m(Color(0.36, 0.58, 0.74), {"grain": 0.45, "grain_scale": 24.0, "double_sided": true})
	WorldProps.part(n, MeshKit.column([[0.300, 0.225, 0.225], [0.325, 0.190, 0.190], [0.352, 0.172, 0.172], [0.385, 0.165, 0.165], [0.402, 0.10, 0.10], [0.404, 0.0, 0.0]], 24, false, true), cloth)
	for k in 12:
		var a: float = TAU * k / 12.0
		_line(n, [Vector3(cos(a) * 0.176, 0.352, sin(a) * 0.176), Vector3(cos(a) * 0.206, 0.318, sin(a) * 0.206), Vector3(cos(a) * 0.236, 0.292, sin(a) * 0.236)], [0.008, 0.014, 0.018], cloth, 6)
	WorldProps.part(n, MeshKit.ring(0.178, 0.178, Vector2(0.010, 0.010), 24), _m(RED), Vector3(0, 0.352, 0))
	# a piece of the comb inside, and one bee who has come along
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 0.87), Vector2(-0.5, 0.87)]:
		WorldProps.part(n, MeshKit.ring(0.026, 0.026, Vector2(0.007, 0.010), 6), _m(Color(1.0, 0.84, 0.36), {"outline": 0.0, "emission": Color(0.4, 0.26, 0.04)}), Vector3(-0.02 + q.x * 0.052, 0.10 + q.y * 0.052, 0.196), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	var bee := Node3D.new()
	bee.position = Vector3(0.11, 0.425, 0.06)
	bee.rotation = Vector3(0, 0.7, 0)
	n.add_child(bee)
	for k2 in 4:
		WorldProps.part(bee, WorldProps.ball(), _m(Color(1.0, 0.76, 0.16) if k2 % 2 == 0 else Color(0.16, 0.10, 0.08), {"outline": 0.002}), Vector3(-0.030 + k2 * 0.018, 0.016, 0), Vector3(0.015, 0.020 - absf(k2 - 1.5) * 0.004, 0.019))
	for sz: float in [-1.0, 1.0]:
		WorldProps.part(bee, WorldProps.ball(), _m(Color(0.92, 0.96, 1.0), {"outline": 0.002}), Vector3(-0.004, 0.042, sz * 0.022), Vector3(0.016, 0.004, 0.026), Vector3(sz * -0.5, 0, 0))


## Black, pitted, and a little too heavy for its size; where it broke, it shines.
static func skystone(n: Node3D) -> void:
	var skin := _m(Color(0.17, 0.17, 0.22), {"color2": Color(0.07, 0.06, 0.09), "gradient": 1.0, "spec": 0.0, "rim": 0.7, "rim_color": Color(0.55, 0.65, 1.0), "grain": 0.4, "grain_scale": 8.0})
	WorldProps.part(n, MeshKit.blob(23, 0.11, 1.9, 0.5), skin, Vector3(0, 0.25, 0), Vector3(0.33, 0.27, 0.29))
	for k in 11:
		var a: float = k * 2.4
		var h: float = 0.12 + 0.026 * k
		var r: float = 0.315 * sqrt(maxf(0.05, 1.0 - pow((h - 0.25) / 0.30, 2.0)))
		var o := Vector3(cos(a), 0, sin(a))
		WorldProps.part(n, WorldProps.ball(), _m(Color(0.05, 0.05, 0.07), {"outline": 0.0, "grain": 0.0}), o * r * Vector3(1, 0, 0.88) + Vector3(0, h, 0), Vector3(0.040, 0.034, 0.040) * (0.7 + 0.18 * (k % 3)))
	for e: Array in [[0.9, 0.36, 0.09], [2.1, 0.20, 0.06], [1.5, 0.15, 0.05], [5.0, 0.30, 0.07]]:
		var o2 := Vector3(sin(e[0]), 0, cos(e[0]))
		WorldProps.part(n, MeshKit.gem(5, 0.5, 0.7, 0.7, 0.1), Mats.toon(Color(0.80, 0.88, 1.0), {"spec": 1.0, "emission": Color(0.22, 0.32, 0.55), "outline": 0.003}), o2 * 0.27 + Vector3(0, e[1], 0), Vector3.ONE * float(e[2]), Vector3(0.6, float(e[0]) * 2.0, 0.4))


static func bar(n: Node3D) -> void:
	var iron := _m(Color(0.80, 0.86, 0.98), {"color2": Color(0.40, 0.46, 0.66), "gradient": 1.0, "spec": 1.0, "rim": 0.8, "grain": 0.25, "grain_scale": 5.0, "emission": Color(0.05, 0.08, 0.16)})
	var g := Node3D.new()
	g.rotation = Vector3(0.0, 0.25, 0.30)
	g.position = Vector3(0, 0.20, 0)
	n.add_child(g)
	WorldProps.part(g, MeshKit.round_box(Vector3(0.80, 0.11, 0.17), 0.03), iron)
	WorldProps.part(g, MeshKit.round_box(Vector3(0.70, 0.03, 0.10), 0.012), _m(Color(0.93, 0.97, 1.0), {"spec": 1.0, "outline": 0.0, "grain": 0.2}), Vector3(0, 0.055, 0))
	# the wavy grain that iron from the sky has, and the smith's stamp
	for k in 4:
		var pts: Array = []
		for i in 15:
			var t: float = i / 14.0
			pts.append(Vector3(-0.36 + 0.72 * t, -0.032 + k * 0.021 + 0.008 * sin(t * 13.0 + k * 1.3), 0.0862))
		_line(g, pts, 0.0032, _m(Color(0.36, 0.44, 0.70), {"outline": 0.0}), 4)
	WorldProps.part(g, MeshKit.ring(0.032, 0.032, Vector2(0.006, 0.006), 16), _m(Color(0.30, 0.36, 0.56), {"outline": 0.0}), Vector3(0.26, 0.072, 0))
