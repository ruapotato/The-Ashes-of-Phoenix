class_name ShrineDress
extends RefCounted
## What stands about in the big halls of the Mirrormere Shrine: roofs, hanging lights, stone keepers, reed beds, basins and
## the patterns in the floors. (shrine.gd and shrine_deeps.gd say where.) Everything solid keeps to the walls.

var sh: Shrine
var cold: ShaderMaterial          # the light the keepers kept
var wet: ShaderMaterial           # water a finger deep (a fire's glint on it stays faint: strong, it made a cream-coloured paper of it)
var pale: ShaderMaterial          # the lighter stone of the floors' patterns
var reed: ShaderMaterial
var wood: ShaderMaterial


func _init(shrine: Shrine) -> void:
	sh = shrine
	cold = Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.6, 1.5, 2.0), "outline": 0.0})
	wet = Mats.toon(Color(0.14, 0.40, 0.48), {"emission": Color(0.02, 0.14, 0.18), "outline": 0.0, "spec": 0.3})
	pale = Mats.toon(Color(0.52, 0.64, 0.63), {"outline": 0.0, "rim": 0.0, "grain": 0.25, "grain_scale": 1.8, "tile_size": 1.3})
	reed = Mats.toon(Color(0.30, 0.52, 0.30), {"color2": Color(0.62, 0.58, 0.30), "gradient": 1.0, "outline": 0.008})
	wood = Mats.toon(Color(0.36, 0.26, 0.17), {"outline": 0.012, "grain": 0.4, "grain_scale": 6.0})


func part(mesh: Mesh, mat: Material, at: Vector3, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return sh._part(sh._root, mesh, mat, at, scl)


func solid(at: Vector3, r: float, h: float) -> void:
	var body := StaticBody3D.new()
	body.position = at + Vector3(0, h * 0.5, 0)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = h
	cs.shape = cyl
	body.add_child(cs)
	sh._root.add_child(body)


# ------------------------------------------------------------------ overhead

## Beams from wall to wall under a flat roof, each on a pair of brackets. along_x: the beams run east-west.
func beams(x0: float, x1: float, zs: float, zn: float, h: float, along_x: bool) -> void:
	var long: float = zs - zn if along_x else x1 - x0
	var span: float = x1 - x0 if along_x else zs - zn
	var n: int = maxi(2, int(round(long / 5.2)))
	for i in range(1, n):
		var o: float = long * i / n
		var mid := Vector3((x0 + x1) * 0.5, h - 0.32, zs - o) if along_x else Vector3(x0 + o, h - 0.32, (zs + zn) * 0.5)
		sh._block(Vector3(span, 0.6, 0.55) if along_x else Vector3(0.55, 0.6, span), mid, sh._trim, false)
		for s: float in [-1.0, 1.0]:
			var side := Vector3(s, 0, 0) if along_x else Vector3(0, 0, s)
			var wall: Vector3 = mid + side * span * 0.5
			part(MeshKit.tube(PackedVector3Array([wall + Vector3(0, -2.1, 0), wall - side * 0.35 + Vector3(0, -1.2, 0), wall - side * 1.7 + Vector3(0, -0.1, 0)]), [0.16, 0.22, 0.26], 7, Vector3.BACK if along_x else Vector3.RIGHT), sh._trim, Vector3.ZERO)


## Pointed ribs across the hall, wall to wall, under a roof `rise` higher than the walls' cornice.
func ribs(x0: float, x1: float, zs: float, zn: float, h: float, rise: float) -> void:
	var n: int = maxi(2, int(round((zs - zn) / 5.6)))
	var cx: float = (x0 + x1) * 0.5
	var half: float = (x1 - x0) * 0.5
	for i in range(1, n):
		var z: float = zs - (zs - zn) * i / n
		for s: float in [-1.0, 1.0]:
			part(MeshKit.tube(MeshKit.bezier(Vector3(cx + s * (half - 0.1), h - 2.4, z), Vector3(cx + s * (half - 0.4), h, z), Vector3(cx + s * half * 0.6, h + rise * 0.8, z), Vector3(cx, h + rise - 0.2, z), 10), [0.24, 0.26, 0.27, 0.27, 0.27, 0.27, 0.27, 0.27, 0.27, 0.27, 0.27], 7, Vector3.BACK), sh._trim, Vector3.ZERO)
		part(MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), sh._gold, Vector3(cx, h + rise - 0.55, z), Vector3(0.55, 0.6, 0.55))
	sh._block(Vector3(0.4, 0.4, zs - zn), Vector3(cx, h + rise - 0.1, (zs + zn) * 0.5), sh._trim, false)


## A bronze hoop of cold lights on three chains, so that the middle of a big hall is not its darkest place.
func hoop(at: Vector3, r: float, roof: float, energy: float = 2.4) -> void:
	var gilt: Array = [_one(MeshKit.ring(r, r, Vector2(0.09, 0.12), 36)), _one(MeshKit.ring(r * 0.62, r * 0.62, Vector2(0.05, 0.05), 28))]
	var up: float = minf(2.2, (roof - at.y) * 0.8)
	for k in 3:
		var a: float = k * TAU / 3.0 + 0.4
		var out := Vector3(cos(a), 0, sin(a))
		gilt.append(_one(MeshKit.tube(PackedVector3Array([out * r, Vector3(0, up, 0)]), [0.035, 0.035], 5)))
		gilt.append(_one(MeshKit.tube(PackedVector3Array([out * r * 0.62, -out * r * 0.62]), [0.04, 0.04], 5, Vector3.UP)))
	gilt.append(_one(MeshKit.column([[up, 0.05, 0.05], [roof - at.y, 0.05, 0.05]], 6)))
	var lights: Array = []
	for k in 8:
		var a: float = k * TAU / 8.0
		var o: Vector3 = Vector3(cos(a), 0, sin(a)) * r
		gilt.append(_one(MeshKit.column([[0.04, 0.05, 0.05], [0.16, 0.15, 0.15], [0.22, 0.17, 0.17]], 8), o))
		lights.append([MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), Transform3D(Basis.from_scale(Vector3(0.17, 0.26, 0.17)), o + Vector3(0, 0.36, 0))])
	part(BurntKeepKit.bunch(gilt), sh._gold, at)
	part(BurntKeepKit.bunch(lights), cold, at)
	var l := OmniLight3D.new()
	l.light_color = Color(0.62, 0.90, 1.0)
	l.light_energy = energy
	l.omni_range = at.y + 9.0
	l.omni_attenuation = 0.8
	l.position = at + Vector3(0, 0.3, 0)
	sh._root.add_child(l)


func _one(m: Mesh, at: Vector3 = Vector3.ZERO) -> Array:
	return [m, Transform3D(Basis.IDENTITY, at)]


# ------------------------------------------------------------------ underfoot

## A round pattern laid into the floor.
func roundel(at: Vector3, r: float, water: bool = false) -> void:
	part(MeshKit.column([[0.0, r, r], [0.012, r, r]], 44), wet if water else pale, at)
	part(MeshKit.ring(r, r, Vector2(0.018, 0.10), 48), sh._gold if water else sh._trim, at + Vector3(0, 0.012, 0))
	if not water:
		part(MeshKit.ring(r * 0.55, r * 0.55, Vector2(0.012, 0.08), 36), sh._trim, at + Vector3(0, 0.014, 0))
		for k in 8:
			var a: float = k * TAU / 8.0
			var out := Vector3(cos(a), 0, sin(a))
			part(MeshKit.tube(PackedVector3Array([at + out * r * 0.55 + Vector3(0, 0.014, 0), at + out * r + Vector3(0, 0.014, 0)]), [Vector2(0.010, 0.05), Vector2(0.010, 0.10)], 5, Vector3.UP), sh._trim, Vector3.ZERO)


## A border of paler flags round a room, `inset` in from its walls.
func border(x0: float, x1: float, zs: float, zn: float, inset: float, wide: float = 0.7, y: float = 0.0) -> void:
	var cx: float = (x0 + x1) * 0.5
	var cz: float = (zs + zn) * 0.5
	for s: float in [-1.0, 1.0]:
		sh._block(Vector3(x1 - x0 - 2.0 * inset, 0.012, wide), Vector3(cx, y + 0.006, cz + s * ((zs - zn) * 0.5 - inset - wide * 0.5)), pale, false)
		sh._block(Vector3(wide, 0.012, zs - zn - 2.0 * inset - 2.0 * wide), Vector3(cx + s * ((x1 - x0) * 0.5 - inset - wide * 0.5), y + 0.006, cz), pale, false)


## Water that has run together on the flags.
func puddle(at: Vector3, r: float) -> void:
	part(MeshKit.column([[0.0, r, r * 0.72], [0.008, r, r * 0.72]], 22), wet, at)
	part(MeshKit.column([[0.0, r * 0.5, r * 0.6], [0.0085, r * 0.5, r * 0.6]], 18), wet, at + Vector3(r * 0.7, 0, r * 0.3))


# ------------------------------------------------------------------ along the walls

## One of the shrine's keepers in stone, hooded, holding a bowl of light before him. yaw 0 looks south (+Z).
func keeper(at: Vector3, yaw: float, s: float = 1.0, lit: bool = true) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	sh._root.add_child(n)
	sh._part(n, MeshKit.round_box(Vector3(1.5, 0.5, 1.4), 0.07), sh._stone_dark, Vector3(0, 0.25, 0))
	sh._part(n, MeshKit.round_box(Vector3(1.3, 0.14, 1.2), 0.04), sh._trim, Vector3(0, 0.56, 0))
	sh._part(n, MeshKit.column([[0.6, 0.52, 0.44], [1.4, 0.42, 0.36], [2.2, 0.40, 0.30], [2.55, 0.44, 0.27], [2.72, 0.20, 0.18]], 14), sh._trim, Vector3.ZERO)
	sh._part(n, sh._ball, sh._trim, Vector3(0, 2.95, 0.03), Vector3(0.20, 0.26, 0.22))
	sh._part(n, MeshKit.column([[2.42, 0.36, 0.28], [2.75, 0.27, 0.24], [3.0, 0.28, 0.27], [3.2, 0.21, 0.21], [3.34, 0.04, 0.04]], 12), sh._stone_dark, Vector3(0, 0, -0.07))
	for sx: float in [-1.0, 1.0]:
		sh._part(n, MeshKit.tube(MeshKit.bezier(Vector3(sx * 0.42, 2.45, 0.0), Vector3(sx * 0.62, 2.0, 0.05), Vector3(sx * 0.5, 1.72, 0.3), Vector3(sx * 0.14, 1.78, 0.55), 6), [0.15, 0.15, 0.15, 0.16, 0.17, 0.17, 0.12], 8), sh._trim, Vector3.ZERO)
	sh._part(n, MeshKit.column([[1.74, 0.10, 0.10], [1.84, 0.26, 0.26], [1.96, 0.31, 0.31]], 12), sh._gold, Vector3(0, 0, 0.62))
	if lit:
		sh._part(n, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), cold, Vector3(0, 2.1, 0.62), Vector3(0.24, 0.32, 0.24))
		var l := OmniLight3D.new()
		l.light_color = Color(0.5, 0.88, 1.0)
		l.light_energy = 1.5
		l.omni_range = 6.5
		l.position = Vector3(0, 2.4, 0.9)
		n.add_child(l)
	solid(at, 0.72 * s, 3.2 * s)


## A colossus standing in deep water: `foot` is where its robe meets the bottom, `top` about where its hood ends.
func colossus(at: Vector3, foot: float, top: float, yaw: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(at.x, foot, at.z)
	n.rotation.y = yaw
	sh._root.add_child(n)
	var h: float = top - foot
	var w: float = h * 0.11
	sh._part(n, MeshKit.column([[0.0, w * 1.5, w * 1.35], [h * 0.3, w * 1.25, w * 1.1], [h * 0.62, w * 1.15, w * 0.95], [h * 0.76, w * 1.35, w * 0.85], [h * 0.83, w * 0.6, w * 0.5]], 18), sh._trim, Vector3.ZERO)
	sh._part(n, sh._ball, sh._trim, Vector3(0, h * 0.89, w * 0.12), Vector3(w * 0.55, w * 0.72, w * 0.6))
	sh._part(n, MeshKit.column([[h * 0.74, w * 1.02, w * 0.80], [h * 0.84, w * 0.78, w * 0.70], [h * 0.92, w * 0.80, w * 0.78], [h * 0.97, w * 0.58, w * 0.58], [h, w * 0.08, w * 0.08]], 16), sh._stone_dark, Vector3(0, 0, -w * 0.2))
	# the edge of the hood, a brow and a nose worn almost smooth
	var rim := PackedVector3Array()
	for k in 11:
		var a: float = PI * (k / 10.0 * 1.36 - 0.18)
		rim.append(Vector3(cos(a) * w * 0.70, h * 0.88 + sin(a) * w * 0.98, w * (0.30 - 0.10 * absf(cos(a)))))
	sh._part(n, MeshKit.tube(rim, [w * 0.10, w * 0.15, w * 0.17, w * 0.18, w * 0.18, w * 0.19, w * 0.18, w * 0.18, w * 0.17, w * 0.15, w * 0.10], 8, Vector3.BACK), sh._stone_dark, Vector3.ZERO)
	sh._part(n, MeshKit.round_box(Vector3(w * 0.74, w * 0.20, w * 0.30), w * 0.09), sh._trim, Vector3(0, h * 0.908, w * 0.50))
	sh._part(n, MeshKit.round_box(Vector3(w * 0.20, w * 0.46, w * 0.34), w * 0.09), sh._trim, Vector3(0, h * 0.882, w * 0.58))
	for y: float in [0.34, 0.52]:        # the tide's marks
		sh._part(n, MeshKit.ring(w * 1.26, w * 1.10, Vector2(0.07, 0.07), 26), sh._gold, Vector3(0, h * y, 0))
	for sx: float in [-1.0, 1.0]:
		sh._part(n, MeshKit.tube(MeshKit.bezier(Vector3(sx * w * 1.15, h * 0.75, 0), Vector3(sx * w * 1.7, h * 0.62, w * 0.2), Vector3(sx * w * 1.2, h * 0.55, w * 1.1), Vector3(sx * w * 0.2, h * 0.60, w * 1.35), 8), [w * 0.42, w * 0.42, w * 0.42, w * 0.42, w * 0.44, w * 0.46, w * 0.48, w * 0.44, w * 0.3], 9), sh._trim, Vector3.ZERO)
	solid(Vector3(at.x, foot, at.z), w * 1.35, h)


## A stone trough of reeds, `long` metres, against a wall.
func reeds(at: Vector3, long: float, along_x: bool, tall: float = 2.6) -> void:
	sh._block(Vector3(long, 0.55, 0.95) if along_x else Vector3(0.95, 0.55, long), at + Vector3(0, 0.275, 0), sh._trim)
	sh._block(Vector3(long - 0.24, 0.02, 0.70) if along_x else Vector3(0.70, 0.02, long - 0.24), at + Vector3(0, 0.556, 0), wet, false)
	var n: int = int(long / 0.30)
	var stalks: Array = []
	var heads: Array = []
	for k in n:
		var o: float = -long * 0.5 + 0.2 + (long - 0.4) * k / maxi(1, n - 1)
		var root := Vector3(o, 0.5, sh._rng.randf_range(-0.25, 0.25))
		var h: float = tall * sh._rng.randf_range(0.62, 1.0)
		var tip: Vector3 = root + Vector3(sh._rng.randf_range(-0.35, 0.35), h, sh._rng.randf_range(-0.12, 0.12))
		if not along_x:
			root = Vector3(root.z, root.y, root.x)
			tip = Vector3(root.x + sh._rng.randf_range(-0.12, 0.12), 0.5 + h, root.z + sh._rng.randf_range(-0.35, 0.35))
		stalks.append(_one(MeshKit.tube(MeshKit.bezier(root, root + Vector3(0, h * 0.35, 0), root.lerp(tip, 0.6) + Vector3(0, h * 0.12, 0), tip, 5), [0.04, 0.035, 0.032, 0.028, 0.02, 0.01], 5)))
		if k % 4 == 1:           # a bulrush head
			heads.append(_one(MeshKit.column([[-0.02, 0.02, 0.02], [0.03, 0.06, 0.06], [0.30, 0.06, 0.06], [0.35, 0.02, 0.02]], 7), tip + Vector3(0, -0.12, 0)))
	part(BurntKeepKit.bunch(stalks), reed, at)
	part(BurntKeepKit.bunch(heads), wood, at)


## A round basin on a foot, water to the brim, with a stone lily in it.
func basin(at: Vector3, s: float = 1.0) -> void:
	part(MeshKit.column([[0.0, 0.62 * s, 0.62 * s], [0.14, 0.42 * s, 0.42 * s], [0.52, 0.34 * s, 0.34 * s], [0.72, 0.86 * s, 0.86 * s], [0.95, 0.95 * s, 0.95 * s]], 20), sh._trim, at)
	part(MeshKit.ring(0.92 * s, 0.92 * s, Vector2(0.07, 0.06), 30), sh._gold, at + Vector3(0, 0.96, 0))
	part(MeshKit.column([[0.955, 0.86 * s, 0.86 * s], [0.965, 0.86 * s, 0.86 * s]], 24), wet, at)
	for k in 7:
		var a: float = k * TAU / 7.0
		var out := Vector3(cos(a), 0, sin(a)) * s
		part(MeshKit.tube(PackedVector3Array([at + out * 0.05 + Vector3(0, 0.97, 0), at + out * 0.26 + Vector3(0, 1.06, 0), at + out * 0.34 + Vector3(0, 1.22, 0)]), [Vector2(0.05, 0.03), Vector2(0.12, 0.025), Vector2(0.02, 0.01)], 6, Vector3(-out.z, 0, out.x)), pale, Vector3.ZERO)
	solid(at, 0.9 * s, 0.98)


## A column that came down long ago: its stump, two drums and what broke off them. It lies along `yaw`.
func fallen(at: Vector3, yaw: float) -> void:
	var out := Vector3(sin(yaw), 0, cos(yaw))
	part(MeshKit.column([[0.0, 0.62, 0.62], [0.35, 0.50, 0.50], [0.9, 0.48, 0.48], [1.05, 0.30, 0.38]], 10), sh._stone, at)
	solid(at, 0.55, 1.05)
	for k in 2:
		var mid: Vector3 = at + out * (1.75 + k * 1.75)
		var drum: MeshInstance3D = part(MeshKit.column([[-0.72, 0.42, 0.42], [-0.66, 0.47, 0.47], [0.62, 0.46, 0.46], [0.70, 0.40, 0.40]], 10), sh._stone, mid + Vector3(0, 0.45, 0))
		drum.rotation = Vector3(PI * 0.5, yaw + 0.13 * (1 - 2 * k), 0)
		solid(mid, 0.62, 0.9)
	for k in 4:
		part(MeshKit.blob(40 + k, 0.3, 1.5, 0.4), sh._stone, at + out * (0.9 + k * 0.95) + Vector3(out.z, 0, -out.x) * (0.75 if k % 2 == 0 else -0.7) + Vector3(0, 0.06, 0), Vector3.ONE * (0.16 + 0.05 * (k % 3)))


## Stones that have come down in a corner, with moss on them.
func rubble(at: Vector3, s: float = 1.0) -> void:
	for k in 7:
		var a: float = k * 2.4
		var r: float = 0.22 * k * s
		part(MeshKit.blob(60 + k, 0.3, 1.4, 0.45), sh._stone if k % 3 else sh._trim, at + Vector3(cos(a) * r, 0.05, sin(a) * r), Vector3.ONE * s * (0.42 - 0.04 * k))


## A row of steps up to nothing, or a bench: a long low ledge along a wall, with a lip.
func bench(at: Vector3, long: float, along_x: bool) -> void:
	sh._block(Vector3(long, 0.42, 0.7) if along_x else Vector3(0.7, 0.42, long), at + Vector3(0, 0.21, 0), sh._stone_dark)
	sh._block(Vector3(long + 0.12, 0.1, 0.84) if along_x else Vector3(0.84, 0.1, long + 0.12), at + Vector3(0, 0.45, 0), sh._trim, false)


## A tall slender pier, free-standing.
func pier(at: Vector3, h: float, r: float = 0.5) -> void:
	part(MeshKit.column([[0.0, r * 1.5, r * 1.5], [0.22, r * 1.5, r * 1.5], [0.4, r * 1.05, r * 1.05], [h * 0.5, r * 0.94, r * 0.94], [h - 1.3, r * 0.9, r * 0.9], [h - 1.1, r * 1.1, r * 1.1], [h - 0.9, r * 0.95, r * 0.95], [h - 0.1, r * 1.8, r * 1.8], [h, r * 1.8, r * 1.8]], 14), sh._stone, at)
	for y: float in [0.46, h - 1.1]:
		part(MeshKit.ring(r * 1.1, r * 1.1, Vector2(0.06, 0.06), 24), sh._gold, at + Vector3(0, y, 0))
	solid(at, r * 1.1, h)


## What is small and far away is behind three walls: nothing of it is drawn, and its light reaches nobody.
static func out_of_sight(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null and (c as MeshInstance3D).visibility_range_end == 0.0:
			var size: Vector3 = (c as MeshInstance3D).mesh.get_aabb().size * (c as MeshInstance3D).scale.abs()
			if size.length() < 9.0:
				(c as MeshInstance3D).visibility_range_end = 52.0
		elif c is OmniLight3D and not (c as OmniLight3D).distance_fade_enabled:
			(c as OmniLight3D).distance_fade_enabled = true
			(c as OmniLight3D).distance_fade_begin = 46.0
			(c as OmniLight3D).distance_fade_length = 10.0
		out_of_sight(c)
