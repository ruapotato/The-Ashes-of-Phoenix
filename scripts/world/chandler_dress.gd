class_name ChandlerDress
extends RefCounted
## Everything about Wick that is not wax any more, or not yet: his coat, going under; the rack his candles stand in; his belt,
## with what a chandler needs on it; and a great many stubs, all out. (Only the six on his back are ever lit: they are counted.)
## Looks only. look() goes after he has been posed.

var _w: UnderStairChandler
var _skirt: Node3D
var _hung: Array = []             # [node, how far, phase]
var _t := 0.0
var _turned := 0.0


func _init(w: UnderStairChandler) -> void:
	_w = w
	BossHide.turn(w._wax, BossHide.WAX, {"albedo": Color(0.40, 0.28, 0.16), "albedo2": Color(0.62, 0.49, 0.31), "strands": 0.5, "stained": 0.55, "stain": Color(0.20, 0.12, 0.08), "spec": 0.32, "size": 1.0, "shade_soft": 0.22})
	var cloth: ShaderMaterial = (w._upper.get_child(0) as MeshInstance3D).material_override
	BossHide.turn(cloth, BossHide.CLOTH, {"strands": 0.9, "stained": 0.65, "stain": Color(0.10, 0.09, 0.15), "size": 1.0})
	BossHide.turn((w._upper.get_child(1) as MeshInstance3D).material_override, BossHide.CLOTH, {"strands": 0.7, "stained": 0.8, "stain": Color(0.20, 0.11, 0.07), "size": 1.3})
	var odds: ShaderMaterial = BossHide.make(BossHide.CLOTH, Color.WHITE, {"strands": 0.7, "stained": 0.5, "stain": Color(0.13, 0.10, 0.11), "size": 1.3}, 0.010)
	var brass: ShaderMaterial = _metal()
	# ---- below the waist (this sinks when he does)
	_skirt = Node3D.new()
	w._body.add_child(_skirt)
	FoeKit.part(_skirt, FoeKit.shape("wick_runs", _runs, 0.2, 2.0), w._wax)
	FoeKit.part(_skirt, FoeKit.shape("wick_tails", _tails, 0.3, 2.0), odds)
	FoeKit.part(_skirt, FoeKit.shape("wick_ends", _ends, 0.2, 3.0), odds)
	# ---- his coat, and what he carries
	FoeKit.part(w._upper, FoeKit.shape("wick_coat", _coat, 0.3, 2.0), odds)
	FoeKit.part(w._upper, FoeKit.shape("wick_brass", _brasses, 0.2, 3.0), brass)
	FoeKit.part(w._upper, FoeKit.shape("wick_drips", _drips, 0.2, 2.0), w._wax)
	for k in 3:
		var n: Node3D = FoeKit.pivot(w._upper, [Vector3(-0.44, 0.10, 0.20), Vector3(0.40, 0.10, 0.24), Vector3(0.50, 0.10, -0.06)][k])
		FoeKit.part(n, FoeKit.shape("wick_hung%d" % k, _hang.bind(k), 0.2, 3.0), brass if k == 1 else (w._wax if k == 0 else odds))
		if k == 0:
			FoeKit.part(n, FoeKit.shape("wick_hung_w", func() -> Array:
				var b: Array = []
				for i in 5:
					var x: float = (i - 2) * 0.085
					b.append(FoeKit.stick(Vector3(x * 0.3, 0, 0), Vector3(x, -0.17, 0.02 * (i % 2)), 0.009, 0.008, Color(0.86, 0.80, 0.68), Vector3.ZERO, 5))
				return b, 0.1), odds)
		_hung.append([n, 0.0, k * 1.9])
	# ---- his face, and his hat
	FoeKit.part(w._head, FoeKit.shape("wick_face", _face, 0.2, 3.0), w._wax)
	FoeKit.part(w._head, FoeKit.shape("wick_lines", _lines, 0.1, 3.0), odds)
	FoeKit.part(w._head, FoeKit.shape("wick_glasses", _glasses, 0.1, 3.0), brass)
	FoeKit.part(w._head, FoeKit.shape("wick_hat", _hat, 0.2, 3.0), w._wax)
	FoeKit.part(w._head, FoeKit.shape("wick_band", _band, 0.3, 3.0), odds)
	# ---- his sleeves
	for i in 2:
		var sx: float = -1.0 if i == 0 else 1.0
		FoeKit.part(w._arms[i], FoeKit.shape("wick_sleeve%d" % i, _sleeve.bind(sx), 0.3, 2.5), odds)
		FoeKit.part(w._arms[i], FoeKit.shape("wick_cuff%d" % i, _cuff.bind(sx), 0.2, 2.5), w._wax)


func look(delta: float) -> void:
	_t += delta
	_skirt.scale.y = (_w._body.get_child(0) as Node3D).scale.y
	var spun: float = wrapf(_w._upper.global_rotation.y - _turned, -PI, PI)
	_turned = _w._upper.global_rotation.y
	for h: Array in _hung:
		h[1] = lerpf(float(h[1]), clampf(spun * 9.0, -0.9, 0.9), 1.0 - exp(-7.0 * delta))
		# they hang straight down whichever way he bends
		(h[0] as Node3D).rotation = Vector3(-_w._upper.rotation.x * 0.8 + 0.05 * sin(_t * 1.7 + float(h[2])), 0, float(h[1]) + 0.06 * sin(_t * 2.1 + float(h[2])))


static func _metal() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/boss_stone.gdshader")
	for e: Array in [["tint", Color(0.70, 0.47, 0.18)], ["size", 3.0], ["grain", 0.55], ["cracks", 0.0], ["chips", 0.5], ["bands", 0.0], ["wet", 0.8], ["grime", Color(0.13, 0.08, 0.05)], ["grime_amount", 0.6]]:
		m.set_shader_parameter(e[0], e[1])
	var o := ShaderMaterial.new()
	o.shader = load("res://shaders/outline.gdshader")
	o.set_shader_parameter("width", 0.007)
	m.next_pass = o
	return BossBody.skin(m)


static func _skirt_r(y: float) -> float:
	return lerpf(1.10, 0.50, pow(clampf(y / 1.5, 0.0, 1.0), 0.62))


## Thinner runs between the great ones, ledges where they set, and the edge of the pool, which is not round.
static func _runs() -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 12
	var b: Array = []
	var a_ := Color(0.92, 0.88, 0.84)
	for i in 46:
		var a: float = g.randf() * TAU
		var top: float = g.randf_range(0.55, 1.50)
		var ln: float = g.randf_range(0.25, 0.95)
		var o := Vector3(cos(a), 0, sin(a))
		var pts := PackedVector3Array()
		var end: float = maxf(0.05, top - ln)
		for j in 6:
			var y: float = lerpf(top, end, j / 5.0)
			pts.append(o * Vector3(1, 0, 0.93) * (_skirt_r(y) + 0.045 + 0.03 * sin(j * 1.3 + i)) + Vector3(0, y, 0))
		var r: float = g.randf_range(0.022, 0.050)
		b.append(FoeKit.bit(MeshKit.tube(pts, [r * 0.5, r * 0.8, r * 0.9, r, r * 1.35, r * 1.1], 7), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, a_ * g.randf_range(0.82, 1.12)))
	for i in 20:
		var a: float = TAU * i / 20.0 + g.randf_range(-0.12, 0.12)
		var far: float = g.randf_range(1.15, 1.62)
		b.append(FoeKit.lump(Vector3(cos(a) * far, 0.012, sin(a) * far * 0.94), Vector3(g.randf_range(0.18, 0.42), g.randf_range(0.025, 0.055), g.randf_range(0.14, 0.32)), a_ * g.randf_range(0.80, 1.05), Color(-1, 0, 0), 0.10, i, Vector3(0, -a + g.randf_range(-0.6, 0.6), 0)))
	# stubs that have been stood on him, and on the floor beside him, and have burnt down
	for e: Array in _stubs():
		var at: Vector3 = e[0]
		var h: float = e[1]
		var r: float = e[2]
		b.append(FoeKit.bit(MeshKit.column([[-0.10, r * 1.25, r * 1.25], [0.0, r * 1.15, r * 1.15], [h * 0.7, r, r], [h, r * 1.02, r * 0.98], [h * 0.97, r * 0.7, r * 0.7]], 10), at, Vector3.ONE, e[3], Color(1.12, 1.08, 1.02) if int(e[4]) % 3 else Color(1.10, 0.62, 0.46)))
		for q in 3:
			var a: float = q * 2.2 + h * 9.0
			b.append(FoeKit.stick(at + Vector3(cos(a) * r, h * 0.96, sin(a) * r), at + Vector3(cos(a) * r * 1.2, h * (0.2 + 0.2 * q), sin(a) * r * 1.2), 0.016, 0.026, Color(1.05, 1.0, 0.95), Vector3.ZERO, 6))
	return b


static func _stubs() -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 21
	var out: Array = []
	for i in 15:
		var a: float = i * 2.4 + 0.5
		var y: float = [0.02, 0.02, 0.42, 0.78, 0.30][i % 5]
		var far: float = g.randf_range(1.25, 1.65) if y < 0.1 else _skirt_r(y) + 0.10
		out.append([Vector3(cos(a) * far, y, sin(a) * far * 0.93), g.randf_range(0.10, 0.30), g.randf_range(0.045, 0.085), Vector3(g.randf_range(-0.14, 0.14), 0, g.randf_range(-0.14, 0.14)), i])
	return out


## The wicks of all those: black, curled over.
static func _ends() -> Array:
	var b: Array = []
	for e: Array in _stubs():
		var at: Vector3 = (e[0] as Vector3) + Basis.from_euler(e[3]) * Vector3(0, float(e[1]) * 0.95, 0)
		b.append(FoeKit.stick(at, at + Vector3(0.022, 0.065, 0.010), 0.010, 0.007, Color(0.07, 0.05, 0.05), Vector3(-0.015, 0.02, 0), 5))
	return b


## The tails of his coat: six strips of it, still showing, that go down into the wax.
static func _tails() -> Array:
	var b: Array = []
	for i in 7:
		var a: float = [0.95, 1.55, 2.25, 3.14, 4.05, 4.75, 5.35][i]
		var o := Vector3(sin(a), 0, cos(a))
		var end: float = [0.42, 0.20, 0.30, 0.12, 0.34, 0.16, 0.50][i]
		var pts := PackedVector3Array()
		for j in 8:
			var y: float = lerpf(1.62, end, j / 7.0)
			pts.append(o * (_skirt_r(y) + 0.075 + 0.035 * sin(j * 1.4 + i)) + Vector3(0.05 * sin(j * 0.9 + i * 2.0), y, 0))
		b.append(FoeKit.bit(MeshKit.tube(pts, [Vector2(0.17, 0.02), Vector2(0.20, 0.022), Vector2(0.22, 0.022), Vector2(0.235, 0.022), Vector2(0.24, 0.022), Vector2(0.23, 0.02), Vector2(0.18, 0.02), Vector2(0.07, 0.012)], 8, Vector3(cos(a), 0, -sin(a))), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.22, 0.24, 0.45), Color(0.13, 0.13, 0.24)))
	return b


static func _coat() -> Array:
	var b: Array = []
	var blue := Color(0.27, 0.30, 0.54)
	var hide := Color(0.36, 0.21, 0.13)
	# a collar turned up on either side, lapels
	for sx: float in [1.0, -1.0]:
		b.append(FoeKit.bit(BossBody.cut(PackedVector2Array([Vector2(0.16, -0.10), Vector2(0.20, 0.10), Vector2(0.08, 0.20), Vector2(-0.14, 0.14), Vector2(-0.17, -0.08)]), 0.035, 0.15, 0.03), Vector3(sx * 0.25, 1.22, -0.02), Vector3.ONE, Vector3(0.1, sx * PI * 0.5, sx * 0.30), blue.lightened(0.10)))
		b.append(FoeKit.blade(Vector3(sx * 0.25, 1.08, 0.30), Vector3(sx * 0.33, 0.12, 0.33), 0.085, blue.lightened(0.14), blue, Vector3(sx * 0.04, 0, 0.08), Vector3(1, 0, -sx * 0.4), 0.022, 0.35))
	# patches, and the stitches round them
	for e: Array in [[Vector3(-0.42, 0.36, 0.20), -0.95, Color(0.52, 0.28, 0.24)], [Vector3(0.40, 0.62, -0.26), 2.2, Color(0.30, 0.42, 0.36)], [Vector3(-0.22, 0.42, -0.36), 3.6, Color(0.55, 0.45, 0.26)]]:
		var face := Basis(Vector3.UP, e[1])
		b.append(FoeKit.bit(BossBody.cut(PackedVector2Array([Vector2(0.10, -0.09), Vector2(0.09, 0.10), Vector2(-0.10, 0.09), Vector2(-0.09, -0.10)]), 0.022, 0.12), e[0], Vector3.ONE, face.get_euler(), e[2]))
		for j in 10:
			var q: float = TAU * j / 10.0
			var at := Vector3(cos(q), sin(q), 0) * 0.112 + Vector3(0, 0, 0.012)
			b.append(FoeKit.stick((e[0] as Vector3) + face * at * 0.85, (e[0] as Vector3) + face * at * 1.12, 0.006, 0.006, Color(0.86, 0.80, 0.66), Vector3.ZERO, 4))
	# the belt, and the strap that carries the rack
	b.append(FoeKit.bit(MeshKit.ring(0.440, 0.375, Vector2(0.026, 0.058), 30, 6), Vector3(0, 0.10, 0), Vector3.ONE, Vector3(0.03, 0, 0.03), hide))
	for sx: float in [1.0, -1.0]:
		b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([Vector3(sx * 0.30, 0.12, 0.34), Vector3(sx * 0.36, 0.55, 0.385), Vector3(sx * 0.37, 0.95, 0.33), Vector3(sx * 0.34, 1.15, 0.06), Vector3(sx * 0.31, 1.06, -0.30)]), [Vector2(0.040, 0.016), Vector2(0.045, 0.018), Vector2(0.045, 0.018), Vector2(0.045, 0.018), Vector2(0.040, 0.016)], 7, Vector3.RIGHT), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, hide.lightened(0.05)))
	# the rack: two boards with a lip, and the uprights
	var wood := Color(0.40, 0.25, 0.15)
	for row in 2:
		var y: float = 0.88 - 0.34 * row
		b.append(FoeKit.bit(MeshKit.round_box(Vector3(1.02 - 0.14 * row, 0.05, 0.24), 0.014, 0.02, row), Vector3(0, y, -0.40 - 0.05 * row), Vector3.ONE, Vector3(-0.35, 0, 0), wood, wood.lightened(0.12)))
		b.append(FoeKit.bit(MeshKit.round_box(Vector3(1.04 - 0.14 * row, 0.085, 0.03), 0.010, 0.02, row + 4), Vector3(0, y + 0.075, -0.51 - 0.05 * row), Vector3.ONE, Vector3(-0.35, 0, 0), wood.lightened(0.05)))
	for sx: float in [1.0, -1.0]:
		b.append(FoeKit.stick(Vector3(sx * 0.42, 0.22, -0.36), Vector3(sx * 0.50, 1.16, -0.38), 0.030, 0.024, wood.darkened(0.15), Vector3(0, 0, -0.03)))
	# a rag for his hands
	b.append(FoeKit.blade(Vector3(-0.16, 0.12, 0.39), Vector3(-0.20, -0.32, 0.47), 0.10, Color(0.72, 0.66, 0.56), Color(0.50, 0.40, 0.32), Vector3(0.03, 0, 0.03), Vector3.RIGHT, 0.018, 0.6))
	return b


## A buckle, a cup under every candle, and the chain of a watch that stopped.
static func _brasses() -> Array:
	var b: Array = []
	var c := Color.WHITE
	b.append(FoeKit.bit(MeshKit.ring(0.066, 0.056, Vector2(0.014, 0.014), 4, 5), Vector3(0.02, 0.10, 0.405), Vector3.ONE, Vector3(PI * 0.5, 0, 0), c))
	for k in 6:
		var rot := Basis.from_euler(Vector3(-0.55, 0, 0.18 * (1 - k % 3)))
		var at := Vector3((-0.32 + 0.32 * (k % 3)) * (1.0 if k < 3 else 0.82), 0.98 - 0.34 * int(k / 3), -0.36 - 0.05 * int(k / 3))
		b.append(FoeKit.bit(MeshKit.column([[-0.13, 0.05, 0.05], [-0.11, 0.125, 0.125], [0.02, 0.135, 0.135], [0.035, 0.15, 0.15], [0.02, 0.105, 0.105]], 14), at, Vector3.ONE, rot.get_euler(), c))
	for i in 12:
		var u: float = i / 11.0
		b.append(FoeKit.bit(MeshKit.ring(0.017, 0.024, Vector2(0.006, 0.006), 8, 4), Vector3(lerpf(0.03, 0.30, u), 0.44 - 0.12 * sin(u * PI), 0.435 - 0.08 * u), Vector3.ONE, Vector3(PI * 0.5 * (i % 2), 0, 1.2 - 2.4 * u), c))
	b.append(FoeKit.bit(BossBody.cut(BossBody.disc(0.060, 16), 0.030, 0.3, 0.01), Vector3(0.31, 0.40, 0.375), Vector3.ONE, Vector3(0, 0.6, 0), c))
	return b


static func _hang(k: int) -> Array:
	var b: Array = []
	match k:
		0:                            # new candles, tied by their wicks, two and two
			for i in 5:
				var x: float = (i - 2) * 0.085
				b.append(FoeKit.bit(MeshKit.column([[-0.36, 0.034, 0.034], [-0.34, 0.042, 0.042], [-0.05, 0.030, 0.030], [0.0, 0.010, 0.010]], 9), Vector3(x, -0.17, 0.02 * (i % 2)), Vector3.ONE, Vector3(0, 0, x * 0.5), Color(1.15, 1.1, 1.0) if i % 2 == 0 else Color(1.10, 0.60, 0.44)))
		1:                            # his scissors for the wicks, and a snuffer
			for sx: float in [1.0, -1.0]:
				b.append(FoeKit.bit(MeshKit.ring(0.036, 0.046, Vector2(0.010, 0.010), 12, 5), Vector3(sx * 0.045, -0.07, 0), Vector3.ONE, Vector3(PI * 0.5, 0, sx * 0.3), Color.WHITE))
				b.append(FoeKit.blade(Vector3(sx * 0.030, -0.11, 0.008 * sx), Vector3(-sx * 0.030, -0.40, 0.008 * sx), 0.028, Color(0.85, 0.85, 0.9), Color(0.95, 0.95, 1.0), Vector3.ZERO, Vector3.RIGHT, 0.008, 0.4))
			b.append(FoeKit.bit(MeshKit.column([[-0.34, 0.060, 0.060], [-0.33, 0.058, 0.058], [-0.22, 0.012, 0.012]], 12), Vector3(0.13, 0, 0.02), Vector3.ONE, Vector3(0, 0, 0.12), Color.WHITE))
			b.append(FoeKit.stick(Vector3(0.13, 0, 0.02), Vector3(0.155, -0.24, 0.02), 0.009, 0.009, Color.WHITE, Vector3.ZERO, 5))
		2:                            # a reel of wick, running out
			var pale := Color(0.88, 0.82, 0.70)
			b.append(FoeKit.stick(Vector3.ZERO, Vector3(0, -0.12, 0), 0.010, 0.010, Color(0.36, 0.21, 0.13), Vector3.ZERO, 5))
			for q: float in [-1.0, 1.0]:
				b.append(FoeKit.bit(BossBody.cut(BossBody.disc(0.105, 16), 0.022, 0.2), Vector3(q * 0.085, -0.22, 0), Vector3.ONE, Vector3(0, PI * 0.5, 0), Color(0.44, 0.28, 0.17)))
			for i in 6:
				b.append(FoeKit.bit(MeshKit.ring(0.072, 0.072, Vector2(0.015, 0.014), 14, 5), Vector3(-0.062 + 0.025 * i, -0.22, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5), pale))
			b.append(FoeKit.stick(Vector3(0.02, -0.24, 0.075), Vector3(0.05, -0.72, 0.09), 0.011, 0.008, pale, Vector3(0.05, 0, 0.03), 5))
	return b


## Over the cape: thinner runs, of every length, so that it does not hang like fingers.
static func _drips() -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 33
	var b: Array = []
	for i in 34:
		var a: float = g.randf() * TAU
		if sin(a) < -0.30 and absf(cos(a)) < 0.8:
			continue                  # (behind, where the rack is)
		var o := Vector3(cos(a) * 0.60, 0, sin(a) * 0.42)
		var top: float = g.randf_range(0.80, 1.14)
		var ln: float = g.randf_range(0.18, 0.75)
		var r: float = g.randf_range(0.018, 0.042)
		b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([o * 0.86 + Vector3(0, top, 0), o * 1.10 + Vector3(0, top - ln * 0.3, 0), o * 1.12 + Vector3(0, top - ln * 0.8, 0), o * 1.11 + Vector3(0, top - ln, 0)]), [r * 0.7, r, r * 1.05, r * 1.3], 7), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.96, 0.92, 0.88) * g.randf_range(0.82, 1.14)))
	return b


## Ears, lids that are too heavy, cheeks that have slipped, and a beard in more and thinner strands.
static func _face() -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 44
	var b: Array = []
	var c := Color(1.02, 0.98, 0.94)
	for sx: float in [1.0, -1.0]:
		b.append(FoeKit.bit(MeshKit.ring(0.045, 0.070, Vector2(0.018, 0.020), 12, 6), Vector3(sx * 0.235, 0.16, 0.02), Vector3.ONE, Vector3(PI * 0.5, sx * 1.1, 0), c * 0.95))
		b.append(FoeKit.stick(Vector3(sx * 0.235, 0.10, 0.03), Vector3(sx * 0.245, -0.10, 0.05), 0.026, 0.018, c, Vector3(sx * 0.01, 0, 0), 6))
		b.append(FoeKit.lump(Vector3(sx * 0.092, 0.262, 0.212), Vector3(0.058, 0.020, 0.032), c * 0.94, Color(-1, 0, 0), 0.05, 3, Vector3(0.25, sx * 0.35, -sx * 0.28)))
		b.append(FoeKit.lump(Vector3(sx * 0.098, 0.196, 0.214), Vector3(0.052, 0.013, 0.024), c * 0.86, Color(-1, 0, 0), 0.05, 5, Vector3(0, sx * 0.35, -sx * 0.18)))
		b.append(FoeKit.lump(Vector3(sx * 0.130, 0.125, 0.185), Vector3(0.050, 0.045, 0.036), c * 1.06, Color(-1, 0, 0), 0.06, 6))
		for i in 5:                    # his eyebrows, which were hair once
			b.append(FoeKit.stick(Vector3(sx * (0.035 + 0.032 * i), 0.325 - 0.006 * i, 0.238 - 0.012 * i), Vector3(sx * (0.075 + 0.045 * i), 0.352 - 0.030 * i, 0.272 - 0.014 * i), 0.016, 0.004, c * 1.12, Vector3(0, 0.012, 0.012), 6))
	for i in 17:
		var u: float = (i - 8) / 8.0
		var from := Vector3(u * 0.165, 0.025 - 0.03 * absf(u) + 0.05 * u * u, 0.222 - 0.070 * u * u)
		var ln: float = (0.52 - 0.22 * absf(u)) * g.randf_range(0.75, 1.12)
		b.append(FoeKit.stick(from, from + Vector3(u * 0.06 + g.randf_range(-0.02, 0.02), -ln, 0.085 - 0.03 * absf(u)), 0.026, g.randf_range(0.006, 0.020), c * g.randf_range(0.90, 1.16), Vector3(0.012 * sin(i * 2.0), 0, 0.045), 6))
	return b


static func _lines() -> Array:
	var b: Array = []
	var dark := Color(0.30, 0.19, 0.12)
	for sx: float in [1.0, -1.0]:
		for i in 3:
			b.append(FoeKit.stick(Vector3(sx * 0.150, 0.228 - 0.012 * i, 0.196), Vector3(sx * 0.185, 0.246 - 0.030 * i, 0.158), 0.0045, 0.002, dark, Vector3.ZERO, 4))
	for i in 2:
		b.append(FoeKit.stick(Vector3(-0.085, 0.352 + 0.020 * i, 0.216 - 0.006 * i), Vector3(0.085, 0.350 + 0.020 * i, 0.216 - 0.006 * i), 0.004, 0.003, dark, Vector3(0, 0.010, 0.012), 4))
	return b


## Half-moons, low on his nose: he has been doing close work.
static func _glasses() -> Array:
	var b: Array = []
	for sx: float in [1.0, -1.0]:
		var p := PackedVector3Array()
		for i in 12:
			var a: float = PI + PI * i / 11.0
			p.append(Vector3(sx * 0.082 + cos(a) * 0.052, 0.182 + sin(a) * 0.050, 0.272 - 0.05 * absf(cos(a) * 0.052 + sx * sx * 0.03)))
		p.append(p[0])
		b.append(FoeKit.bit(MeshKit.tube(p, FoeElite.radii(12, 0.0065, 0.0065, 0.0065), 5), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color.WHITE))
		b.append(FoeKit.stick(Vector3(sx * 0.134, 0.182, 0.268), Vector3(sx * 0.236, 0.205, 0.03), 0.006, 0.005, Color.WHITE, Vector3(sx * 0.02, 0, 0), 5))
	b.append(FoeKit.stick(Vector3(-0.030, 0.182, 0.270), Vector3(0.030, 0.182, 0.270), 0.006, 0.006, Color.WHITE, Vector3(0, 0.022, 0.022), 5))
	return b


## His hat has been a candlestick for years.
static func _hat() -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 55
	var b: Array = []
	for i in 7:
		var a: float = 0.55 + i * 0.90
		var o := Vector3(sin(a) * 0.365, 0.42, cos(a) * 0.375)
		var h: float = g.randf_range(0.06, 0.20)
		var r: float = g.randf_range(0.034, 0.055)
		b.append(FoeKit.bit(MeshKit.column([[-0.02, r * 1.7, r * 1.7], [0.012, r * 1.2, r * 1.2], [h, r, r], [h * 0.96, r * 0.6, r * 0.6]], 10), o, Vector3.ONE, Vector3(g.randf_range(-0.12, 0.12), 0, g.randf_range(-0.12, 0.12)), Color(1.1, 1.05, 1.0) if i % 3 else Color(1.08, 0.62, 0.46)))
		b.append(FoeKit.lump(o + Vector3(0.02, 0.0, 0.01), Vector3(r * 2.3, 0.018, r * 2.0), Color(0.96, 0.92, 0.88), Color(-1, 0, 0), 0.1, i))
	for i in 15:                       # down the crown of it, from the one that is lit
		var a: float = g.randf() * TAU
		var o := Vector3(sin(a), 0, cos(a))
		var ln: float = g.randf_range(0.08, 0.30)
		b.append(FoeKit.bit(MeshKit.tube(PackedVector3Array([o * 0.12 + Vector3(0, 0.815, 0), o * 0.185 + Vector3(0, 0.80, 0), o * 0.225 + Vector3(0, 0.76 - ln * 0.5, 0), o * 0.245 + Vector3(0, 0.76 - ln, 0)]), [0.03, 0.030, 0.024, 0.032], 7), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(1.0, 0.96, 0.92)))
	return b


static func _band() -> Array:
	var b: Array = [FoeKit.bit(MeshKit.ring(0.272, 0.282, Vector2(0.012, 0.030), 26, 5), Vector3(0, 0.475, 0), Vector3.ONE, Vector3.ZERO, Color(0.48, 0.20, 0.16))]
	b.append(FoeKit.bit(BossBody.cut(PackedVector2Array([Vector2(0.08, -0.06), Vector2(0.075, 0.07), Vector2(-0.07, 0.065), Vector2(-0.075, -0.07)]), 0.018, 0.12), Vector3(0.19, 0.60, 0.165), Vector3.ONE, Vector3(-0.12, 0.85, 0.1), Color(0.55, 0.45, 0.26)))
	for i in 7:
		var a: float = 0.55 + i * 0.90
		var g := Vector3(sin(a) * 0.365, 0.52, cos(a) * 0.375)
		b.append(FoeKit.stick(g, g + Vector3(0.015, 0.12, 0.0), 0.007, 0.004, Color(0.07, 0.05, 0.05), Vector3(-0.01, 0, 0), 4))
	return b


static func _sleeve(sx: float) -> Array:
	var b: Array = []
	var blue := Color(0.29, 0.32, 0.56)
	for i in 5:                        # it is too long for him, and lies in folds
		var u: float = i / 4.0
		var at: Vector3 = Vector3(sx * 0.02, -0.06, 0.0).lerp(Vector3(sx * 0.155, -0.36, 0.06), minf(u * 1.6, 1.0)).lerp(Vector3(sx * 0.12, -0.64, 0.26), maxf(0.0, u * 1.6 - 0.6))
		b.append(FoeKit.bit(MeshKit.ring(0.142 - 0.022 * u, 0.142 - 0.022 * u, Vector2(0.024, 0.034), 14, 6), at, Vector3.ONE, Vector3(0.10 + 0.75 * u, 0, sx * (0.35 - 0.5 * u) + 0.10 * sin(i * 2.4)), blue * (0.92 + 0.10 * (i % 2))))
	b.append(FoeKit.bit(BossBody.cut(PackedVector2Array([Vector2(0.075, -0.09), Vector2(0.07, 0.09), Vector2(-0.07, 0.085), Vector2(-0.075, -0.08)]), 0.03, 0.15, 0.02), Vector3(sx * 0.24, -0.40, 0.0), Vector3.ONE, Vector3(0.2, sx * 1.75, 0), Color(0.42, 0.27, 0.17)))
	return b


static func _cuff(sx: float) -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 66
	var b: Array = []
	for i in 9:
		var a: float = TAU * i / 9.0
		var at := Vector3(sx * 0.10 + cos(a) * 0.10, -0.74, 0.34 + sin(a) * 0.09)
		b.append(FoeKit.stick(at, at + Vector3(0, -g.randf_range(0.07, 0.24), 0.02), 0.024, g.randf_range(0.010, 0.022), Color(1.0, 0.96, 0.92), Vector3.ZERO, 6))
	for f in 4:                        # knuckles
		b.append(FoeKit.lump(Vector3(sx * 0.10 + (f - 1.5) * 0.047, -0.795, 0.515), Vector3(0.028, 0.026, 0.030), Color(1.05, 1.0, 0.95)))
	return b
