class_name HushDress
extends RefCounted
## What the Hush is made of, close to: felted lint with a nap on it, and everything that has ever blown up the Windpipe.
## Looks only. Whatever is put on hangs on the wad it belongs to, so it goes when the wind takes that wad.

const DYES: Array[Color] = [Color(0.68, 0.30, 0.26), Color(0.26, 0.46, 0.54), Color(0.78, 0.60, 0.28), Color(0.40, 0.50, 0.34), Color(0.90, 0.86, 0.78)]


static func on(b: AerieHush) -> void:
	BossHide.turn(b._skin, BossHide.LINT, {"strands": 0.62, "threads": 0.85, "stain": Color(0.24, 0.21, 0.25), "stained": 0.55, "size": 0.9, "shade_soft": 0.30})
	# (its face has no nap: it has to be able to look at you)
	var bare: ShaderMaterial = b._skin.duplicate()
	bare.set_shader_parameter("threads", 0.0)
	bare.set_shader_parameter("size", 2.2)
	bare.set_shader_parameter("strands", 0.35)
	BossBody.skin(bare)
	for n: MeshInstance3D in (b._smile.get_parent().find_children("*", "MeshInstance3D", true, false) + b._mouth.find_children("*", "MeshInstance3D", true, false)):
		if n.material_override == b._skin:
			n.material_override = bare
	BossHide.fuzz(b._skin, 0.060, 27.0)
	var odds: ShaderMaterial = BossHide.make(BossHide.CLOTH, Color.WHITE, {"size": 1.6, "stained": 0.35, "strands": 0.8}, 0.010)
	for k in 5:
		FoeKit.part(b._pieces[k], FoeKit.shape("hush_tangle_%d" % k, _tangle.bind(k), 0.2, 1.4), b._skin)
		FoeKit.part(b._pieces[k], FoeKit.shape("hush_finds_%d" % k, _finds.bind(k), 0.22, 1.6), odds)
	FoeKit.part(b._head, FoeKit.shape("hush_brows", _brows, 0.2, 1.4), b._skin)
	FoeKit.part(b._head, FoeKit.shape("hush_caught", _caught, 0.2, 1.4), odds)
	for i in 2:
		FoeKit.part(b._mitts[i], FoeKit.shape("hush_paw_%d" % i, _paw.bind(-1.0 if i == 0 else 1.0), 0.2, 1.4), b._skin)


static func _wad(k: int) -> Array:
	return [[Vector3(0, 1.0, 0), Vector3(-1.75, 1.0, 0), Vector3(1.75, 1.0, 0), Vector3(0, 0.95, -1.75), Vector3(0, 2.45, 0.35)][k], [Vector3(2.5, 1.5, 2.5), Vector3(1.6, 1.15, 2.1), Vector3(1.6, 1.15, 2.1), Vector3(2.2, 1.1, 1.6), Vector3(1.95, 1.15, 1.75)][k]]


## Some way out of a wad, never where the thin place is.
static func _way(g: RandomNumberGenerator, k: int) -> Vector3:
	var dir := Vector3.UP
	for i in 20:
		dir = Vector3(g.randfn(), absf(g.randfn()) * 0.8, g.randfn()).normalized()
		if dir.y < (0.72 if k == 4 else 0.80):
			break
	return dir


## Locks of it that have come loose and curl, by the dozen.
static func _tangle(k: int) -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 900 + k
	var w: Array = _wad(k)
	var c: Vector3 = w[0]
	var s: Vector3 = w[1]
	var b: Array = []
	for i in 46:
		var dir: Vector3 = _way(g, k)
		var a: Vector3 = c + dir * s * 1.02
		a.y = maxf(a.y, 0.12)
		var across: Vector3 = dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.95 else Vector3.RIGHT
		var turn_: float = g.randf_range(-1.0, 1.0)
		var ln: float = g.randf_range(0.45, 1.05)
		var tip: Vector3 = a + dir * ln * 0.55 + across * turn_ * ln * 0.7 + Vector3(0, -ln * 0.25, 0)
		var pts: PackedVector3Array = MeshKit.bezier(a, a + dir * ln * 0.55, tip + dir * 0.18, tip, 7)
		var r: float = g.randf_range(0.05, 0.11)
		var v: float = g.randf_range(0.46, 0.78)
		b.append(FoeKit.bit(MeshKit.tube(pts, MeshKit.taper(8, Vector2(r, r), Vector2(r * 1.2, r * 0.9), 0.35), 6), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(v, v * 0.985, v * 1.05), Color(v, v, v * 1.03).lightened(0.25)))
	return b


## Threads, buttons, pegs, a sock, dead leaves, seeds.
static func _finds(k: int) -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 960 + k
	var w: Array = _wad(k)
	var c: Vector3 = w[0]
	var s: Vector3 = w[1]
	var b: Array = []
	for i in 22:
		var dir: Vector3 = _way(g, k)
		var a: Vector3 = c + dir * s * 1.12
		a.y = maxf(a.y, 0.2)
		var across: Vector3 = dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.95 else Vector3.RIGHT
		var dye: Color = DYES[g.randi() % DYES.size()]
		var face: Basis = Basis.looking_at(-dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.BACK, g.randf() * TAU)
		match i % 6:
			0, 1:                     # a length of thread, in and out
				var p := PackedVector3Array()
				var ln: float = g.randf_range(0.7, 1.4)
				for j in 11:
					var u: float = j / 10.0
					p.append(a + across * (u - 0.5) * ln + Vector3(0, 0.16 * sin(u * 9.0 + i), 0) + dir * (0.10 + 0.12 * sin(u * 14.0 + k)))
				b.append(FoeKit.bit(MeshKit.tube(p, FoeElite.radii(10, 0.020, 0.024, 0.014), 5), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, dye))
			2:                        # a button
				b.append(FoeKit.bit(BossBody.cut(BossBody.disc(0.13, 14), 0.045, 0.3, 0.02), a + dir * 0.14, Vector3.ONE, face.get_euler(), dye.lightened(0.15)))
				for q: float in [-1.0, 1.0]:
					b.append(FoeKit.lump(a + dir * 0.18 + face * Vector3(q * 0.035, 0, 0), Vector3.ONE * 0.018, Color(0.12, 0.09, 0.10)))
			3:                        # a dead leaf
				b.append(FoeKit.bit(BossBody.cut(BossBody.leaf(0.46, 0.24, 0.05), 0.018, 0.15, 0.04), a + dir * 0.08, Vector3.ONE, (face * Basis(Vector3.RIGHT, 0.7)).get_euler(), Color(0.62, 0.40, 0.20), Color(0.74, 0.54, 0.26)))
			4:                        # a peg off somebody's line
				b.append(FoeKit.stick(a, a + dir * 0.36 + across * 0.05, 0.030, 0.022, Color(0.72, 0.54, 0.34)))
				b.append(FoeKit.stick(a + across * 0.05, a + dir * 0.36 + across * 0.10, 0.030, 0.022, Color(0.66, 0.48, 0.30)))
			5:                        # a rag
				b.append(FoeKit.blade(a, a + across * 0.55 + dir * 0.18 + Vector3(0, -0.25, 0), 0.17, dye.darkened(0.1), dye.lightened(0.1), dir * 0.22, dir.cross(across), 0.018, 0.4))
	if k == 1:                         # one sock, striped
		for j in 7:
			b.append(FoeKit.lump(c + Vector3(-1.45 - 0.05 * j, 0.95 - 0.13 * j, 0.95), Vector3(0.15, 0.09, 0.13), DYES[0] if j % 2 == 0 else DYES[4]))
		b.append(FoeKit.lump(c + Vector3(-1.82, 0.10, 1.10), Vector3(0.14, 0.12, 0.26), DYES[0]))
	if k == 3:                         # the tail of a kite
		var p := MeshKit.bezier(c + Vector3(-1.3, 0.95, -0.9), c + Vector3(-0.4, 1.5, -1.5), c + Vector3(0.7, 0.6, -2.1), c + Vector3(1.5, -0.3, -1.5), 14)
		b.append(FoeKit.bit(MeshKit.tube(p, FoeElite.radii(14, 0.018, 0.018, 0.014), 5), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, DYES[4]))
		for j in range(1, 14, 2):
			for q: float in [-1.0, 1.0]:
				b.append(FoeKit.blade(p[j], p[j] + Vector3(q * 0.24, 0.10 * q, -0.10), 0.11, DYES[j % 4], DYES[j % 4].lightened(0.2), Vector3.ZERO, Vector3.UP, 0.014, 0.75))
	return b


## Eyebrows it cannot see past, ears of a sort, a chin.
static func _brows() -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 31
	var b: Array = []
	for sx: float in [-1.0, 1.0]:
		for j in 9:
			var x: float = sx * (0.18 + 0.105 * j)
			var a := Vector3(x, 0.88 - 0.022 * j, 1.03 - 0.022 * j)
			b.append(FoeKit.blade(a, a + Vector3(sx * g.randf_range(0.12, 0.34), g.randf_range(0.02, 0.24) - 0.03 * j, g.randf_range(0.10, 0.22)), 0.055, Color(0.52, 0.51, 0.56), Color(0.90, 0.89, 0.93), Vector3(0, 0.12, 0.05), Vector3.RIGHT, 0.045, 0.3))
		for j in 12:                   # from under its jowls
			var a := Vector3(sx * (0.25 + 0.08 * j), -0.92 - 0.02 * (j % 3), 0.55 - 0.02 * j)
			b.append(FoeKit.blade(a, a + Vector3(sx * 0.08 + g.randf_range(-0.1, 0.1), -g.randf_range(0.20, 0.42), 0.06), 0.060, Color(0.44, 0.43, 0.48), Color(0.80, 0.79, 0.84), Vector3(0, 0, 0.10), Vector3.RIGHT, 0.045, 0.3))
		for j in 10:                   # ears: only two places where more of it stands up
			var a := Vector3(sx * (1.12 + 0.035 * j), 1.02 - 0.045 * j, -0.10)
			b.append(FoeKit.blade(a, a + Vector3(sx * g.randf_range(0.16, 0.46), g.randf_range(0.30, 0.62), g.randf_range(-0.15, 0.15)), 0.080, Color(0.46, 0.45, 0.50), Color(0.86, 0.85, 0.89), Vector3(-sx * 0.08, 0.10, 0), Vector3.BACK, 0.05, 0.35))
	return b


static func _caught() -> Array:
	var b: Array = [FoeKit.bit(BossBody.cut(BossBody.leaf(0.40, 0.20, 0.04), 0.018, 0.15, 0.03), Vector3(0.55, 1.12, 0.62), Vector3.ONE, Vector3(-0.8, 0.4, 0.9), Color(0.66, 0.42, 0.20), Color(0.78, 0.58, 0.28))]
	b.append(FoeKit.blade(Vector3(-0.92, 0.95, 0.55), Vector3(-1.45, 1.55, 0.45), 0.10, Color(0.90, 0.88, 0.86), Color(0.68, 0.40, 0.34), Vector3(0.1, 0.16, 0), Vector3.BACK))
	b.append(FoeKit.bit(BossBody.cut(BossBody.disc(0.10, 14), 0.04, 0.3, 0.02), Vector3(-1.10, -0.32, 0.72), Vector3.ONE, Vector3(0.1, -0.7, 0.3), Color(0.78, 0.58, 0.26)))
	return b


static func _paw(sx: float) -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 77
	var b: Array = []
	for i in 26:
		var u: float = g.randf()
		var a := Vector3(sx * 0.6 * u, -0.42 * u + 0.55, 1.5 * u + 0.1) + Vector3(g.randf_range(-0.55, 0.55), g.randf_range(-0.25, 0.08), 0)
		b.append(FoeKit.blade(a, a + Vector3(g.randf_range(-0.2, 0.2), g.randf_range(0.02, 0.18), g.randf_range(0.25, 0.5)), 0.075, Color(0.48, 0.47, 0.52), Color(0.86, 0.85, 0.89), Vector3(0, 0.14, 0), Vector3.RIGHT, 0.05, 0.35))
	for j in 3:                        # and it has claws, somewhere in there
		var x: float = sx * (0.25 + 0.40 * j)
		b.append(FoeKit.stick(Vector3(x, -0.60, 2.98), Vector3(x, -0.80, 3.24), 0.055, 0.010, Color(0.20, 0.17, 0.22), Vector3(0, 0.05, 0.04), 7))
	return b
