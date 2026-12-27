class_name BroodlessDress
extends RefCounted
## The Broodless's plumage: every feather with its barbs, burnt at the end and not quite out; feathers where there were none
## (its neck, its face, the arms of its wings); and in its breast, bits of the shells of all the eggs that it pushed out.
## Looks only.


static func on(b: HeartwoodBroodless) -> void:
	BossHide.turn(b._ash, BossHide.FEATHER, {"strands": 0.60, "stained": 0.80, "stain": Color(0.10, 0.075, 0.085), "embers": 0.9, "size": 0.8, "shade_soft": 0.12})
	BossHide.turn(b._pale, BossHide.FEATHER, {"strands": 0.55, "stained": 0.55, "stain": Color(0.24, 0.17, 0.17), "embers": 0.35, "size": 0.8, "shade_soft": 0.12})
	var down: ShaderMaterial = BossHide.make(BossHide.LINT, Color(0.36, 0.34, 0.37), {"strands": 0.8, "stained": 0.6, "stain": Color(0.10, 0.08, 0.10), "size": 1.1, "rim": 0.5, "rim_color": Color(1.0, 0.72, 0.52)}, 0.022)
	var grey: ShaderMaterial = BossHide.make(BossHide.FEATHER, Color(0.44, 0.42, 0.45), {"albedo2": Color(0.68, 0.65, 0.66), "gradient": 1.0, "strands": 0.6, "stained": 0.7, "stain": Color(0.12, 0.09, 0.10), "embers": 0.6, "rim": 0.5, "rim_color": Color(1.0, 0.72, 0.52)}, 0.012)
	(b._body.get_child(0) as MeshInstance3D).material_override = down
	(b._head.get_child(0) as MeshInstance3D).material_override = down
	for i in b._neck.size():
		b._neck[i].material_override = down
		FoeKit.part(b._neck[i], FoeKit.shape("brood_ruff%d" % (i % 3), _ruff.bind(i % 3), 0.3, 2.0), grey)
	FoeKit.part(b._head, FoeKit.shape("brood_face", _face, 0.3, 2.0), grey)
	FoeKit.part(b._body, FoeKit.shape("brood_shoulders", _shoulders, 0.3, 1.0), grey)
	for i in 2:
		FoeKit.part(b._wings[i], FoeKit.shape("brood_covert%d" % i, _coverts.bind(1.0 if i == 0 else -1.0), 0.3, 1.0), grey)
	var horn: ShaderMaterial = BossBody.skin(_horn())
	FoeKit.part(b._head, FoeKit.shape("brood_beak", _beak, 0.3, 3.0), horn)
	for l in b._legs:
		FoeKit.part(l, FoeKit.shape("brood_shank", _shank, 0.3, 3.0), horn)
	var shell: ShaderMaterial = Mats.toon(Color.WHITE, {"outline": 0.010, "spec": 0.4})
	FoeKit.part(b._body, FoeKit.shape("brood_shells", _shells, 0.25, 3.0), shell)
	var black: ShaderMaterial = Mats.toon(Color(0.03, 0.02, 0.03), {"outline": 0.0, "spec": 0.9})
	for sx: float in [1.0, -1.0]:
		FoeKit.part(b._head, WorldProps.ball(), black, Vector3(sx * 0.635, 0.155, 0.425), Vector3(0.050, 0.062, 0.058))


static func _horn() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/boss_stone.gdshader")
	for e: Array in [["tint", Color(0.34, 0.30, 0.31)], ["size", 1.6], ["cracks", 0.30], ["chips", 0.6], ["bands", 0.25], ["wet", 0.4], ["grime_amount", 0.5]]:
		m.set_shader_parameter(e[0], e[1])
	return m


## A ring of feathers for one of the balls its neck is made of (which is 1 across before it is sized).
static func _ruff(k: int) -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 40 + k
	var b: Array = []
	for row in 2:
		for i in 15:
			var a: float = TAU * (i + 0.5 * row + 0.33 * k) / 15.0
			var out := Vector3(sin(a), 0, cos(a))
			var from: Vector3 = out * [0.86, 0.98][row] + Vector3(0, [0.48, 0.05][row], 0)
			var v: float = g.randf_range(0.80, 1.10)
			b.append(FoeKit.blade(from, from + out * g.randf_range(0.16, 0.34) + Vector3(0, -g.randf_range(0.62, 0.86), 0), 0.24, Color(v, v, v), Color(v, v, v), out * 0.15, Vector3(cos(a), 0, -sin(a)), 0.03, 0.55))
	return b


## Swept back from its beak over its crown, and a ruff round its cheeks.
static func _face() -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 52
	var b: Array = []
	for row in 6:
		var z: float = 0.52 - row * 0.20
		var n: int = 5 + row * 2
		for i in n:
			var a: float = lerpf(-1.75, 1.75, (i + 0.5) / n)
			if absf(a) > 0.85 and absf(a) < 1.55 and z > 0.05:
				continue               # (its eyes)
			var r: float = sqrt(maxf(0.05, 1.0 - pow((z + 0.05) / 0.86, 2.0)))
			var from := Vector3(sin(a) * 0.70 * r, 0.05 + cos(a) * 0.64 * r, z)
			var out := Vector3(sin(a), cos(a), 0)
			var v: float = g.randf_range(0.80, 1.12)
			b.append(FoeKit.blade(from, from + out * g.randf_range(0.05, 0.12) + Vector3(0, -0.05, -g.randf_range(0.34, 0.50)), 0.115, Color(v, v, v), Color(v, v, v), out * 0.07, Vector3(cos(a), -sin(a), 0), 0.02, 0.5))
	for sx: float in [1.0, -1.0]:
		for i in 9:
			var u: float = i / 8.0
			var from := Vector3(sx * lerpf(0.60, 0.40, u), lerpf(0.02, -0.50, u), lerpf(0.10, 0.26, u))
			b.append(FoeKit.blade(from, from + Vector3(sx * 0.26, -0.24, -0.30), 0.10, Color.WHITE, Color(1.1, 1.1, 1.1), Vector3(sx * 0.12, 0.02, 0), Vector3(0, 0.6, -0.6), 0.02, 0.5))
	return b


## Between its bib and its wings, where it was bare.
static func _shoulders() -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 63
	var b: Array = []
	for sx: float in [1.0, -1.0]:
		for row in 5:
			for i in 6:
				var a: float = 0.62 + 0.22 * i + 0.11 * (row % 2)          # round from the front towards the side
				var y: float = 3.05 - row * 0.42
				var r := Vector2(1.72 + 0.10 * row, 1.55 + 0.14 * row)
				var out := Vector3(sx * sin(a), 0, cos(a))
				var from := Vector3(out.x * r.x, y, out.z * r.y + 0.42)
				var v: float = g.randf_range(0.80, 1.08)
				b.append(FoeKit.blade(from, from + out * g.randf_range(0.18, 0.32) + Vector3(0, -g.randf_range(0.72, 0.98), -0.18), 0.23, Color(v, v, v), Color(v, v, v), out * 0.17, Vector3(cos(a), 0, -sx * sin(a)), 0.03, 0.55))
	return b


## Over the arm of the wing, two rows deep, and a thumb of three.
static func _coverts(sx: float) -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 74
	var b: Array = []
	for row in 3:
		for i in 15:
			var u: float = (i + 0.5 * (row % 2)) / 14.5
			var thick: float = lerpf(0.36, 0.07, u * u)
			var spine := Vector3(sx * 3.6 * u, 0.24 * sin(u * 2.6) - 0.10 * u, 0.14 * sin(u * 3.0) - 0.60 * u * u)
			var from: Vector3 = spine + Vector3(0, thick * [0.55, 0.95, 0.55][row], [0.32, 0.02, -0.22][row] * (1.0 - 0.5 * u))
			var v: float = g.randf_range(0.80, 1.10)
			var ln: float = lerpf(0.95, 0.60, u)
			b.append(FoeKit.blade(from, from + Vector3(sx * (0.10 + 0.40 * u), [-0.10, -0.02, -0.12][row], -ln), 0.21, Color(v, v, v), Color(v, v, v), Vector3(0, 0.13, 0), Vector3.RIGHT, 0.025, 0.55))
		for i in 12:                   # underneath, for when it beats them
			var u: float = (i + 0.5 * (row % 2)) / 11.5
			var from := Vector3(sx * 3.5 * u, -lerpf(0.30, 0.08, u) - 0.02 * row, 0.22 - 0.24 * row - 0.60 * u * u)
			b.append(FoeKit.blade(from, from + Vector3(sx * (0.08 + 0.35 * u), -0.05, -0.72), 0.20, Color(0.7, 0.7, 0.7), Color(0.9, 0.9, 0.9), Vector3(0, -0.10, 0), Vector3.RIGHT, 0.025, 0.55))
	for row in 2:                      # down over the front edge of it
		for i in 17:
			var u: float = (i + 0.5 * row) / 17.0
			var thick: float = lerpf(0.34, 0.06, u * u)
			var from := Vector3(sx * 3.5 * u, 0.24 * sin(u * 2.6) - 0.10 * u + thick * (0.55 - 0.75 * row), 0.14 * sin(u * 3.0) - 0.60 * u * u + thick * (0.70 + 0.28 * row))
			var v: float = g.randf_range(0.82, 1.10)
			b.append(FoeKit.blade(from, from + Vector3(sx * 0.42, -0.10 - thick * 0.9, 0.03 - 0.10 * u), 0.15, Color(v, v, v), Color(v, v, v), Vector3(0, 0.03, 0.10), Vector3(0, 1, 0.3), 0.022, 0.5))
	for i in 3:
		b.append(FoeKit.blade(Vector3(sx * 2.35, 0.14, 0.02), Vector3(sx * (2.85 + 0.12 * i), 0.24 - 0.05 * i, 0.30 - 0.20 * i), 0.13, Color.WHITE, Color.WHITE, Vector3(0, 0.08, 0.05), Vector3.UP, 0.025, 0.5))
	return b


## Ridges where it has grown, a nostril on either side, and a chip out of the edge.
static func _beak() -> Array:
	var b: Array = []
	for i in 4:
		var u: float = i / 3.0
		b.append(FoeKit.bit(MeshKit.ring(0.355 - 0.055 * u, 0.275 - 0.045 * u, Vector2(0.022, 0.030), 20, 5), Vector3(0, 0.135 + 0.03 * sin(u * 3.0), 0.52 + 0.24 * u), Vector3.ONE, Vector3(PI * 0.5 + 0.06, 0, 0), Color(0.9, 0.86, 0.86)))
	for sx: float in [1.0, -1.0]:
		b.append(FoeKit.lump(Vector3(sx * 0.17, 0.30, 0.60), Vector3(0.12, 0.09, 0.17), Color(1.15, 1.02, 0.98), Color(-1, 0, 0), 0.12, 7))
		b.append(FoeKit.lump(Vector3(sx * 0.225, 0.315, 0.68), Vector3(0.035, 0.030, 0.060), Color(0.10, 0.08, 0.09)))
	return b


static func _shank() -> Array:
	var b: Array = []
	for i in 6:
		var u: float = i / 5.0
		b.append(FoeKit.bit(MeshKit.ring(lerpf(0.235, 0.155, u), lerpf(0.235, 0.155, u), Vector2(0.030, 0.050), 12, 5), Vector3(0, -0.40 - 0.50 * u, 0.22 * (1.0 - u) + 0.02), Vector3.ONE, Vector3(-0.45, 0, 0), Color(1.0, 0.96, 0.96)))
	for k in 3:
		var a: float = (k - 1) * 0.6
		b.append(FoeKit.stick(Vector3(sin(a) * 0.90, -1.00, cos(a) * 0.90), Vector3(sin(a) * 1.18, -1.05, cos(a) * 1.18), 0.055, 0.008, Color(0.5, 0.45, 0.46), Vector3(0, 0.08, 0), 6))
	return b


## Pale blue, speckled, cream: caught in its breast, and it has never noticed.
static func _shells() -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 85
	var b: Array = []
	for i in 9:
		var a: float = lerpf(-1.05, 1.05, i / 8.0) + g.randf_range(-0.08, 0.08)
		var y: float = g.randf_range(1.15, 2.25)
		var out := Vector3(sin(a), 0, cos(a))
		var at: Vector3 = out * Vector3(2.12, 0, 1.98) + Vector3(0, y, 0.62)
		var pts := PackedVector2Array()
		var n: int = 7
		for j in n:
			var q: float = TAU * j / n
			pts.append(Vector2(cos(q), sin(q)) * 0.17 * g.randf_range(0.62, 1.15))
		var c: Color = [Color(0.56, 0.78, 0.84), Color(0.92, 0.86, 0.72), Color(0.74, 0.84, 0.72)][i % 3]
		b.append(FoeKit.bit(BossBody.cut(pts, 0.022, 0.12, 0.05), at, Vector3.ONE, (Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, g.randf_range(-0.3, 0.3))).get_euler(), c))
	return b
