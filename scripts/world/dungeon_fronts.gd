class_name DungeonFronts
extends RefCounted
## The buildings two dungeon doors belong to, so that there is something behind the door from every side:
## the temple on Mirrormere's island over the Shrine's stair, and the old mausoleum in Sunreach over the Under-Stair.
## (The Sanctum's front is SanctumFront. The other doors are in cliffs, trees and a ruin.)


## The lake temple. `door` is the stair-house on the island, whose doors look along its own -z.
static func lake(door: Node3D, area: Node3D) -> StaticBody3D:
	var K := Masonry
	var p := StaticBody3D.new()
	p.name = "LakeTemple"
	p.position = door.position
	p.rotation.y = door.rotation.y + PI        # from here on +z is out of the door
	area.add_child(p)
	var m: ShaderMaterial = K.mat("lake")
	var t: ShaderMaterial = K.mat("lake_trim")
	var gold: ShaderMaterial = WorldProps.mat("gold")
	var c := Vector3(0, 0, -4.3)               # the middle of the round of it
	var r := 4.0
	# the drum, on a stepped base
	K.put(p, MeshKit.column([[-1.2, r + 1.35, r + 1.35], [0.16, r + 1.25, r + 1.25], [0.24, r + 1.15, r + 1.15]], 28), t, c)
	K.put(p, MeshKit.column([[0.0, r + 0.75, r + 0.75], [0.46, r + 0.68, r + 0.68], [0.54, r + 0.58, r + 0.58]], 28), m, c)
	K.put(p, MeshKit.column([[0.3, r + 0.12, r + 0.12], [1.2, r, r], [6.0, r - 0.06, r - 0.06]], 32), m, c)
	WorldProps.cyl(p, r + 0.05, 6.4, c)
	WorldProps.cyl(p, r + 0.70, 0.52, c)
	for y: float in [1.35, 5.1]:
		K.put(p, MeshKit.ring(r + 0.02, r + 0.02, Vector2(0.14, 0.13), 36), t, c + Vector3(0, y, 0))
	K.put(p, MeshKit.column([[5.72, r + 0.10, r + 0.10], [5.86, r + 0.46, r + 0.46], [6.12, r + 0.52, r + 0.52], [6.24, r + 0.30, r + 0.30]], 32), t, c)
	for k in 28:                               # a course of waves under the cornice
		var a0: float = TAU * k / 28.0
		K.put(p, MeshKit.tube(PackedVector3Array([Vector3(-0.40, -0.10, 0), Vector3(-0.14, 0.12, 0.04), Vector3(0.10, 0.10, 0.05), Vector3(0.16, -0.06, 0.04), Vector3(0.40, -0.10, 0)]), [0.035, 0.05, 0.045, 0.03, 0.035], 6), t, c + K.dir(a0) * (r + 0.02) + Vector3(0, 5.48, 0), Vector3(0, a0, 0))
	# pilasters, and between them windows with water-light in them
	for k2 in 9:
		var a: float = 0.86 + (TAU - 1.72) * k2 / 8.0
		K.buttress(p, c + K.dir(a) * (r - 0.05), a, 5.0, 0.75, 0.72, m, t, Color(0.58, 0.70, 0.69))
		if k2 < 8:
			var b: float = a + (TAU - 1.72) / 16.0
			K.window(p, c + K.dir(b) * (r - 0.02) + Vector3(0, 1.95, 0), b, 0.78, 2.5, t, "lit_blue")
	# the dome, scaled like a fish, with ribs, and a lantern on top of it that never went out
	var dome: Array = [[6.15, r + 0.42], [6.9, r + 0.12], [7.8, r - 0.55], [8.75, r - 1.65], [9.35, r - 2.75]]
	var paint := func(row: int, n: int, rng: RandomNumberGenerator) -> Color:
		var green: Color = Color(0.20, 0.47, 0.44).lerp(Color(0.44, 0.70, 0.60), rng.randf())
		return Color(0.52, 0.36, 0.24).lerp(green, 0.35) if rng.randf() < 0.13 else green.darkened(0.06 * ((row + n) % 2))
	K.put(p, VillageHomes.shingles(dome, 11, 0.56, paint, 19, true), K.mat("slate"), c)
	var under: Array = []
	for e: Array in dome:
		under.append([float(e[0]) - 0.05, float(e[1]) - 0.05, float(e[1]) - 0.05])
	K.put(p, MeshKit.column(under, 28), K.mat("173a38"), c)
	for k3 in 8:
		var a3: float = TAU * (k3 + 0.5) / 8.0
		var rib := PackedVector3Array()
		var fat: Array = []
		for e2: Array in dome:
			rib.append(K.dir(a3) * (float(e2[1]) + 0.08) + Vector3(0, float(e2[0]) + 0.04, 0))
			fat.append(0.10)
		K.put(p, MeshKit.tube(rib, fat, 7), t, c)
		K.put(p, WorldProps.ball(), gold, c + K.dir(a3) * (r + 0.44) + Vector3(0, 6.36, 0), Vector3.ZERO, Vector3(0.15, 0.18, 0.15))
	for i in dome.size() - 1:                  # (solid in bands, as it is drawn)
		var pts := PackedVector3Array()
		for e3: Array in [dome[i], dome[i + 1]]:
			for k4 in 14:
				pts.append(K.dir(TAU * k4 / 14.0) * float(e3[1]) + Vector3(0, e3[0], 0))
		K.hull(p, pts, c)
	K.put(p, MeshKit.column([[9.2, 1.42, 1.42], [9.5, 1.48, 1.48], [9.62, 1.25, 1.25]], 20), t, c)
	for k5 in 7:
		K.put(p, MeshKit.column([[0.0, 0.13, 0.13], [0.12, 0.09, 0.09], [1.15, 0.08, 0.08], [1.3, 0.13, 0.13]], 8), t, c + K.dir(TAU * k5 / 7.0) * 0.98 + Vector3(0, 9.55, 0))
	K.put(p, MeshKit.gem(6, 0.5, 0.95, 0.95, 0.10), Mats.toon(Color(0.4, 0.85, 1.0), {"emission": Color(0.6, 1.8, 2.6), "outline": 0.0}), c + Vector3(0, 10.2, 0), Vector3.ZERO, Vector3(0.95, 0.60, 0.95))
	K.put(p, VillageHomes.shingles([[10.82, 1.35], [11.5, 0.72], [12.5, 0.05]], 5, 0.36, paint, 23, true), K.mat("slate"), c)
	K.put(p, MeshKit.column([[10.78, 1.30, 1.30], [11.45, 0.68, 0.68], [12.4, 0.03, 0.03]], 18), K.mat("173a38"), c)
	K.put(p, WorldProps.ball(), gold, c + Vector3(0, 12.6, 0), Vector3.ZERO, Vector3.ONE * 0.16)
	WorldProps.cyl(p, 1.3, 3.0, c + Vector3(0, 9.4, 0))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.45, 0.85, 1.0)
	lamp.light_energy = 1.6
	lamp.omni_range = 12.0
	lamp.position = c + Vector3(0, 10.2, 0)
	p.add_child(lamp)
	# the porch that joins the doors to it
	K.gable(p, Vector3(0, 4.92, 0.95), 5.7, 1.9, 2.6, m, t, Color(0.20, 0.47, 0.44), Color(0.42, 0.66, 0.58))
	for sx: float in [-1.0, 1.0]:
		K.put(p, MeshKit.column([[0.0, 0.44, 0.44], [0.25, 0.42, 0.42], [0.36, 0.29, 0.29], [3.75, 0.25, 0.25], [3.95, 0.42, 0.42], [4.2, 0.44, 0.44]], 14), t, Vector3(sx * 2.45, 0, 1.35))
		WorldProps.cyl(p, 0.36, 4.2, Vector3(sx * 2.45, 0, 1.35))
		K.block(p, Vector3(1.0, 0.45, 1.2), Vector3(sx * 2.45, 4.42, 1.2), t)
		K.rubble(p, Vector3(sx * 5.0, 0.0, -1.0), Vector3(sx * 4.6, 0.0, -8.0), 0.55, 6, 50 + int(sx), m)
	K.ivy(p, c + K.dir(2.3) * (r + 0.02), 2.3, 3.0, 5.2, 14, 220)
	K.ivy(p, c + K.dir(-1.9) * (r + 0.02), -1.9, 2.6, 4.4, 15, 180)
	K.settle(p)
	return p


## The mausoleum over the Under-Stair. `v` is the barred mouth itself (its front looks along +z); this is everything
## round it: walls, a pitched roof of stone, a round end with a half cone, a bell that is not there any more, graves.
static func crypt(v: Node3D, area: Node3D) -> StaticBody3D:
	var K := Masonry
	var p := StaticBody3D.new()
	p.name = "Mausoleum"
	p.position = v.position
	p.rotation.y = v.rotation.y
	area.add_child(p)
	var m: ShaderMaterial = K.mat("crypt")
	var t: ShaderMaterial = K.mat("crypt_trim")
	var low := Color(0.27, 0.27, 0.33)
	var high := Color(0.42, 0.41, 0.46)
	# the long walls, with their buttresses and blind windows
	for sx: float in [-1.0, 1.0]:
		K.block(p, Vector3(0.62, 4.1 + 1.0, 6.4), Vector3(sx * 2.46, 1.55, -0.9), m)
		WorldProps.collider(p, Vector3(0.62, 5.1, 6.4), Vector3(sx * 2.46, 1.55, -0.9))
		K.block(p, Vector3(0.90, 1.6, 6.7), Vector3(sx * 2.50, -0.18, -0.9), m)
		K.block(p, Vector3(0.96, 0.16, 6.8), Vector3(sx * 2.50, 0.66, -0.9), t)
		K.block(p, Vector3(0.90, 0.24, 6.7), Vector3(sx * 2.50, 3.98, -0.9), t)
		for z: float in [1.75, -0.55, -3.3]:
			K.buttress(p, Vector3(sx * 2.74, 0, z), sx * PI * 0.5, 3.3, 0.72, 0.62, m, null, Color(0.62, 0.60, 0.63))
		for z2: float in [0.60, -1.9]:
			K.window(p, Vector3(sx * 2.78, 1.35, z2), sx * PI * 0.5, 0.66, 1.9, t, "dark")
		# the front either side of the mouth
		K.block(p, Vector3(0.95, 5.1, 0.55), Vector3(sx * 2.32, 1.55, 2.45), m)
		K.quoins(p, sx * 2.82, 2.76, 0.0, 4.0, sx, t)
		# somebody stone, asleep on her feet, each side of the way down
		_mourner(p, Vector3(sx * 1.92, 0.0, 3.05), sx, t)
		K.put(p, MeshKit.column([[0.0, 0.42, 0.36], [0.75, 0.36, 0.30], [0.85, 0.42, 0.36]], 8), m, Vector3(sx * 1.92, -0.35, 3.05))
	# the arch over it, and the end wall above, with a round hole where a bell hung
	var arch := PackedVector3Array()
	var fat: Array = []
	for k in 13:
		var a: float = PI * k / 12.0
		arch.append(Vector3(cos(a) * 1.34, 2.55 + sin(a) * 0.95, 2.62))
		fat.append(Vector2(0.20, 0.24))
	arch.insert(0, Vector3(1.34, -0.2, 2.62))
	arch.append(Vector3(-1.34, -0.2, 2.62))
	fat.append_array([Vector2(0.20, 0.24), Vector2(0.20, 0.24)])
	K.put(p, MeshKit.tube(arch, fat, 7, Vector3.BACK), t)
	K.block(p, Vector3(3.9, 0.95, 0.5), Vector3(0, 3.75, 2.42), m)
	for k2 in 3:                                # what is cut over the door: a lamp, held up
		K.put(p, MeshKit.tube(MeshKit.bezier(Vector3((k2 - 1) * 0.05, 0, 0), Vector3((k2 - 1) * 0.16, 0.14, 0.02), Vector3((k2 - 1) * 0.05, 0.28, 0.02), Vector3((k2 - 1) * 0.06, 0.50 - 0.14 * absf(k2 - 1.0), 0), 6), MeshKit.taper(7, Vector2(0.03, 0.02), Vector2(0.075, 0.03), 0.4), 6), WorldProps.mat("gold"), Vector3(0, 3.82, 2.70))
	K.put(p, MeshKit.column([[0.0, 0.05, 0.05], [0.04, 0.24, 0.12], [0.14, 0.30, 0.14]], 14), t, Vector3(0, 3.70, 2.72))
	K.gable(p, Vector3(0, 4.10, 2.72), 5.5, 2.7, 6.9, m, t, low, high, true)
	K.put(p, MeshKit.ring(0.42, 0.42, Vector2(0.10, 0.12), 24), t, Vector3(0, 5.15, 2.78), Vector3(PI * 0.5, 0, 0))
	K.put(p, MeshKit.column([[0.0, 0.40, 0.40], [0.03, 0.39, 0.39]], 20), K.mat("dark"), Vector3(0, 5.15, 2.74), Vector3(PI * 0.5, 0, 0))
	# the round end
	var c := Vector3(0, 0, -4.1)
	K.put(p, MeshKit.column([[-1.0, 2.62, 2.62], [0.55, 2.52, 2.52], [0.72, 2.36, 2.36], [3.55, 2.32, 2.32], [3.65, 2.50, 2.50], [3.86, 2.52, 2.52]], 22), m, c)
	WorldProps.cyl(p, 2.4, 4.8, c - Vector3(0, 1.0, 0))
	var paint := func(_row: int, _n: int, rng: RandomNumberGenerator) -> Color: return low.lerp(high, rng.randf())
	var cone: Array = [[3.78, 2.86], [4.7, 1.75], [5.9, 0.25]]
	K.put(p, VillageHomes.shingles(cone, 6, 0.50, paint, 8, false), K.mat("slate"), c)
	K.put(p, MeshKit.column([[3.74, 2.80, 2.80], [4.65, 1.70, 1.70], [5.85, 0.2, 0.2]], 20), K.mat("1a1a20"), c)
	var pts := PackedVector3Array()
	for e: Array in cone:
		for k3 in 10:
			pts.append(K.dir(TAU * k3 / 10.0) * float(e[1]) + Vector3(0, e[0], 0))
	K.hull(p, pts, c)
	for a2: float in [PI, PI - 0.85, PI + 0.85]:
		K.window(p, c + K.dir(a2) * 2.36 + Vector3(0, 1.35, 0), a2, 0.55, 1.7, t, "dark")
	# graves, older than the town
	var i := 0
	for e2: Array in [[4.7, 0.6, 0.2], [5.6, -1.4, -0.3], [4.6, -3.2, 0.1], [-4.8, -1.2, 0.3], [-5.7, -3.0, -0.2], [-4.6, -4.6, 0.15], [1.6, -8.0, 0.2], [-1.4, -7.8, -0.25]]:
		_grave(p, area, Vector3(e2[0], 0, e2[1]), e2[2], i, t)
		i += 1
	K.ivy(p, Vector3(2.80, 0, -2.4), PI * 0.5, 2.6, 3.9, 31, 240)
	K.ivy(p, Vector3(-2.80, 0, 0.3), -PI * 0.5, 2.0, 3.4, 32, 170)
	K.ivy(p, c + K.dir(PI + 0.4) * 2.38, PI + 0.4, 2.4, 3.6, 33, 190)
	K.settle(p)
	return p


## A hooded figure with its head bowed over a lamp.
static func _mourner(p: Node3D, at: Vector3, sx: float, m: Material) -> void:
	var n := Node3D.new()
	n.position = at + Vector3(0, 0.50, 0)
	n.rotation.y = -sx * 0.35
	p.add_child(n)
	WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.35, 0.0), Vector3(0, 0.85, -0.02), Vector3(0, 1.22, 0.0), Vector3(0, 1.42, 0.05)]), [Vector2(0.30, 0.24), Vector2(0.25, 0.20), Vector2(0.21, 0.17), Vector2(0.23, 0.16), Vector2(0.10, 0.10)], 12), m)
	WorldProps.part(n, MeshKit.blob(11, 0.08, 1.2), m, Vector3(0, 1.52, 0.07), Vector3(0.17, 0.20, 0.18), Vector3(0.45, 0, 0))
	WorldProps.part(n, WorldProps.ball(), Masonry.mat("dark"), Vector3(0, 1.49, 0.185), Vector3(0.09, 0.115, 0.06), Vector3(0.45, 0, 0))
	for s: float in [-1.0, 1.0]:
		WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(s * 0.20, 1.18, 0.02), Vector3(s * 0.24, 0.92, 0.14), Vector3(s * 0.06, 0.88, 0.27)]), [0.085, 0.08, 0.05], 8), m)
	WorldProps.part(n, MeshKit.column([[0.0, 0.07, 0.07], [0.05, 0.10, 0.10], [0.16, 0.09, 0.09], [0.24, 0.02, 0.02]], 10), WorldProps.mat("gold"), Vector3(0, 0.84, 0.31))
	WorldProps.cyl(p, 0.36, 1.9, at)


static func _grave(p: Node3D, area: Node3D, at: Vector3, lean: float, n: int, m: Material) -> void:
	var g: Vector3 = p.transform * at
	at.y = float(area.call("height_at", g.x, g.z)) - p.position.y
	var h := Node3D.new()
	h.position = at
	h.rotation = Vector3(0.08 * sin(n * 2.0), lean, 0.10 * sin(n * 1.4))
	p.add_child(h)
	var tall: float = 0.85 + 0.30 * absf(sin(n * 1.9))
	match n % 3:
		0:
			var f := VillageHomes.Faces.new()
			var arch := Masonry._pointed(0.72, tall)
			for s: float in [-1.0, 1.0]:
				for k in arch.size() - 1:
					f.poly([Vector3(0, tall * 0.4, s * 0.09), arch[k] + Vector3(0, 0, s * 0.09), arch[k + 1] + Vector3(0, 0, s * 0.09)], Vector3(0, 0, s), Color.WHITE)
			for k2 in arch.size() - 1:
				f.poly([arch[k2] + Vector3(0, 0, 0.09), arch[k2 + 1] + Vector3(0, 0, 0.09), arch[k2 + 1] - Vector3(0, 0, 0.09), arch[k2] - Vector3(0, 0, 0.09)], arch[k2] + arch[k2 + 1] - Vector3(0, tall * 0.8, 0), Color.WHITE)
			WorldProps.part(h, f.plain(), m, Vector3(0, -0.02, 0))
			WorldProps.part(h, MeshKit.round_box(Vector3(0.72, 0.5, 0.18), 0.03, 0.02, n), m, Vector3(0, -0.2, 0))
		1:
			WorldProps.part(h, MeshKit.round_box(Vector3(0.20, tall + 0.7, 0.16), 0.04, 0.03, n), m, Vector3(0, tall * 0.5 - 0.15, 0))
			WorldProps.part(h, MeshKit.round_box(Vector3(0.66, 0.19, 0.15), 0.04, 0.03, n + 1), m, Vector3(0, tall * 0.70, 0))
		2:
			WorldProps.part(h, MeshKit.round_box(Vector3(0.95, 0.75, 1.85), 0.08, 0.05, n), m, Vector3(0, 0.05, 0))
			WorldProps.part(h, MeshKit.round_box(Vector3(1.12, 0.16, 2.02), 0.05, 0.04, n + 1), m, Vector3(0.03, 0.48, 0.02), Vector3.ONE, Vector3(0, 0.05, 0))
	WorldProps.collider(p, Vector3(1.0, 1.1, 1.9) if n % 3 == 2 else Vector3(0.7, tall * 2.0, 0.25), at, Vector3(0, lean, 0))
