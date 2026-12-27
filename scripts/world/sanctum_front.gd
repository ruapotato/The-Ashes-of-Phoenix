class_name SanctumFront
extends RefCounted
## What can be seen of the Sanctum from Northvale: the west front of something enormous that was built into the
## mountain, or that the mountain came down over. The doors (Meadow._build_gate) stand in the porch in the middle of it.
## Behind the front there is only rock: Meadow.height_at brings the hill forward to it (see `mass`), so there is no
## round the back to go to.
## Everything is in the gate's own frame: x across, y up from the ground at the doors, the front looks along +z.

const Z := -34.0               # where the gate stands in Northvale
const WIDE := 33.0             # how far the rock reaches either side of the doors


## 0..1: how much of the mountain stands here (world x, z). 1 is up on top of it.
static func mass(x: float, z: float, n: FastNoiseLite) -> float:
	var ax: float = absf(x)
	var rough: float = n.get_noise_2d(x * 5.0, z * 5.0) * 4.0
	# the foot of the cliff: behind the building in the middle, and forward past its ends on both sides
	var front: float = -(z + 45.0) + 7.5 * smoothstep(22.0, 27.0, ax) + rough * smoothstep(20.0, 30.0, ax)
	var side: float = WIDE + (-z - 38.0) * 0.55 - ax + rough
	var s: float = minf(front, side)
	var t: float = clampf(s / 7.5, 0.0, 1.0)
	return 0.60 * smoothstep(0.0, 0.40, t) + 0.40 * smoothstep(0.55, 1.0, t)


## How high the top of it is.
static func top(x: float, z: float, n: FastNoiseLite) -> float:
	return 25.0 + n.get_noise_2d(x * 2.0 + 90.0, z * 2.0) * 9.0 + maxf(0.0, -z - 45.0) * 0.24


## True where nothing may grow or lie about: under the building and in the rock.
static func covers(x: float, z: float) -> bool:
	return z < -36.5 and absf(x) < WIDE + 4.0 + (-z - 38.0) * 0.55 or z < -31.5 and absf(x) < 24.0


static func build(gate: Node3D, area: Node3D) -> StaticBody3D:
	var p := StaticBody3D.new()
	p.name = "SanctumFront"
	p.position = gate.position
	area.add_child(p)
	var K := Masonry
	var m: ShaderMaterial = K.mat("warm")
	var d: ShaderMaterial = K.mat("warm_dark")
	var t: ShaderMaterial = K.mat("warm_trim")
	var gold: ShaderMaterial = WorldProps.mat("gold")
	# the porch over the doors gets a roof of its own, that runs back to the nave
	K.gable(p, Vector3(0, 9.3, -0.35), 12.6, 3.5, 5.2, d, t)
	K.block(p, Vector3(13.6, 0.55, 1.7), Vector3(0, 9.25, -1.0), t)
	for sx: float in [-1.0, 1.0]:
		K.quoins(p, sx * 6.52, -1.62, 0.6, 9.0, sx, t)
		for k in 3:                                   # blind arches up the jambs
			K.window(p, Vector3(sx * 5.45, 1.5 + k * 2.6, -1.72), 0.0, 0.75, 2.0, t, "dark")
	put_bird(p, Vector3(0, 10.75, -0.22), 1.35, gold)
	# the nave
	K.wall(p, Vector3(0, 0, -4.7), 16.4, 20.0, 12.0, m, t, [13.6, 19.7])
	K.gable(p, Vector3(0, 20.0, -4.6), 16.4, 9.4, 16.0, m, t)
	K.rose(p, Vector3(0, 17.35, -4.62), 2.35, t, gold)
	K.window(p, Vector3(0, 22.2, -4.55), 0.0, 1.2, 3.6, t)
	for sx2: float in [-1.0, 1.0]:
		K.quoins(p, sx2 * 8.24, -4.62, 1.2, 19.4, sx2, t)
		K.buttress(p, Vector3(sx2 * 7.5, 0, -4.7), 0.0, 17.5, 1.9, 1.5, d, t)
		K.window(p, Vector3(sx2 * 4.9, 14.6, -4.6), 0.0, 1.15, 4.2, t)
		K.window(p, Vector3(sx2 * 2.9, 21.0, -4.55), 0.0, 0.85, 2.6, t)
		# the aisles
		var ax: float = sx2 * 12.2
		K.wall(p, Vector3(ax, 0, -6.2), 8.4, 12.4, 9.0, m, t, [5.0, 12.2])
		K.crenels(p, Vector3(ax - 4.1, 12.4, -6.5), Vector3(ax + 4.1, 12.4, -6.5), m, t)
		for x: float in [10.6, 13.7]:
			K.window(p, Vector3(sx2 * x, 5.9, -6.12), 0.0, 1.35, 4.9, t)
			K.window(p, Vector3(sx2 * x, 1.6, -6.12), 0.0, 1.1, 2.7, t, "dark")
		for x2: float in [12.15, 15.6]:
			K.buttress(p, Vector3(sx2 * x2, 0, -6.2), 0.0, 10.8, 1.7, 1.1, d, t)
		K.flyer(p, Vector3(sx2 * 15.2, 12.6, -9.0), Vector3(sx2 * 8.1, 18.4, -9.0), m, t)
		K.block(p, Vector3(1.1, 3.4, 1.3), Vector3(sx2 * 15.6, 13.4, -9.0), d)
		K.put(p, MeshKit.gem(4, 0.5, 1.6, 0.3, 0.2), t, Vector3(sx2 * 15.6, 15.6, -9.0), Vector3.ZERO, Vector3(1.4, 1.2, 1.4))
		# the outer wall, that runs off into the rock
		K.wall(p, Vector3(sx2 * 24.6, 0, -5.4), 7.6, 8.6, 5.0, d, t, [8.4])
		K.crenels(p, Vector3(sx2 * 24.6 - 3.7, 8.6, -5.7), Vector3(sx2 * 24.6 + 3.7, 8.6, -5.7), d, t)
		K.window(p, Vector3(sx2 * 23.8, 3.2, -5.32), 0.0, 0.8, 2.6, t)
		_crags(p, area, sx2)
	# two towers: one whole, one that came down in some old war and was never put back
	var ring := func(n: int, y0: float, dy: float) -> Array:
		var out: Array = []
		for k in n:
			out.append([[-0.55, 0.35, -0.05, 0.75][k % 4], y0 + k * dy])
		return out
	K.tower(p, Vector3(18.9, 0, -7.0), 3.9, 21.5, 10.5, m, t, ring.call(4, 4.0, 4.6))
	K.tower(p, Vector3(-18.9, 0, -7.0), 3.9, 15.6, -1.0, m, t, [[0.45, 4.2], [-0.35, 9.4]])
	K.rubble(p, Vector3(-22.4, -0.1, -2.6), Vector3(-15.2, -0.1, -1.6), 0.95, 9, 77, m)
	K.banner(p, Vector3(18.9, 15.4, -3.1), 0.0, 1.9, 7.4, Color(0.66, 0.12, 0.10), Color(0.95, 0.72, 0.26))
	# further back and higher up, standing out of the mountain: the rest of it
	K.wall(p, Vector3(0, 21.0, -21.0), 13.0, 15.0, 9.0, m, t, [7.4, 14.7])
	K.gable(p, Vector3(0, 36.0, -20.9), 13.0, 8.0, 12.0, m, t)
	for x3: float in [-3.9, 0.0, 3.9]:
		K.window(p, Vector3(x3, 29.6 + (0.8 if x3 == 0.0 else 0.0), -20.95), 0.0, 1.3, 4.6, t)
	for e: Array in [[8.6, -20.5, 2.3, 21.5, 9.5], [-8.6, -20.5, 2.3, 17.0, 8.5], [-15.5, -26.0, 3.0, 14.0, 9.0], [21.0, -24.0, 2.6, 11.0, 7.5]]:
		var foot := 19.0                          # let into the lowest of the rock it stands on
		for k5 in 8:
			var o: Vector3 = K.dir(TAU * k5 / 8.0) * float(e[2]) * 1.2
			foot = minf(foot, float(area.call("height_at", float(e[0]) + o.x, Z + float(e[1]) + o.z)) - p.position.y)
		var tall: float = float(e[3]) + 19.0 - foot
		K.tower(p, Vector3(e[0], foot, e[1]), e[2], tall, e[4], m, t, [[0.1, tall - 5.4], [-0.5, tall - 10.0]] if float(e[3]) > 13.0 else [[0.2, tall - 4.4]])
	K.wall(p, Vector3(14.6, 18.0, -22.5), 11.0, 10.0, 5.0, d, t, [9.8])
	K.crenels(p, Vector3(9.6, 28.0, -22.8), Vector3(19.6, 28.0, -22.8), d, t, 1.1, false)
	# what the years have done
	K.ivy(p, Vector3(-11.9, 0, -6.02), 0.0, 5.0, 10.5, 5, 420)
	K.ivy(p, Vector3(-18.6, 0, -2.55), 0.0, 4.2, 11.0, 6, 380)
	K.ivy(p, Vector3(24.4, 0, -5.2), 0.0, 5.0, 7.6, 7, 340)
	K.ivy(p, Vector3(7.5, 0, -2.6), 0.0, 1.6, 7.0, 8, 170)
	K.ivy(p, Vector3(-24.0, 0, -5.2), 0.0, 5.0, 6.6, 9, 260)
	K.rubble(p, Vector3(9.5, -0.15, -5.0), Vector3(15.0, -0.15, -4.6), 0.55, 6, 12, m)
	for x4: float in [-9.6, 9.6]:                    # light that falls out of the lower windows on to the grass
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.60, 0.26)
		l.light_energy = 1.1
		l.omni_range = 9.0
		l.position = Vector3(x4 * 1.25, 6.5, -4.0)
		p.add_child(l)
	K.settle(p)
	return p


## Outcrops all along the foot of the mountain and part way up it, on one side.
static func _crags(p: StaticBody3D, area: Node3D, side: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60 + int(side)
	for k in 26:
		var u: float = k / 25.0
		var z: float = lerpf(-37.5, -76.0, maxf(0.0, u - 0.22) / 0.78)
		var x: float = side * (lerpf(27.5, WIDE, minf(1.0, u / 0.22)) + maxf(0.0, -z - 38.0) * 0.55 - rng.randf_range(-0.6, 3.2))
		var s: float = rng.randf_range(1.3, 3.4)
		var y: float = area.call("height_at", x, z)
		var scl := Vector3(s * rng.randf_range(0.8, 1.2), s * rng.randf_range(0.8, 1.7), s * rng.randf_range(0.8, 1.2))
		var at := Vector3(x, y - p.position.y - s * 0.2, z - p.position.z)
		Masonry.put(p, WorldProps.mesh("crag_%d" % (k % 5), func() -> Mesh: return MeshKit.blob(210 + k % 5, 0.42, 1.7, 0.2)), Masonry.mat("rock"), at, Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25)), scl)
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = (scl.x + scl.z) * 0.42
		cs.shape = sh
		cs.position = at
		p.add_child(cs)


## The phoenix on the porch: wings up, cast in gold.
static func put_bird(p: Node3D, pos: Vector3, s: float, gold: Material) -> void:
	for sx: float in [-1.0, 1.0]:
		for k in 5:
			var tip := Vector3(sx * (1.05 - 0.10 * k), 0.72 - 0.30 * k, 0.05) * s
			Masonry.put(p, MeshKit.tube(MeshKit.bezier(Vector3(sx * 0.10, 0.05 - k * 0.06, 0.10) * s, Vector3(sx * 0.40, 0.16 - k * 0.10, 0.14) * s, tip * Vector3(0.95, 0.6, 1), tip, 8), MeshKit.taper(9, Vector2(0.03, 0.03) * s, Vector2(0.10, 0.035) * s, 0.5), 7, Vector3.UP), gold, pos)
	Masonry.put(p, MeshKit.tube(PackedVector3Array([Vector3(0, -0.75, 0.06) * s, Vector3(0, -0.2, 0.12) * s, Vector3(0, 0.25, 0.14) * s, Vector3(0.03, 0.55, 0.12) * s, Vector3(0.14, 0.62, 0.12) * s]), [0.02 * s, 0.13 * s, 0.13 * s, 0.07 * s, 0.015 * s], 9), gold, pos)
	for k2 in 3:
		var tip2 := Vector3((k2 - 1) * 0.34, -1.05, 0.05) * s
		Masonry.put(p, MeshKit.tube(MeshKit.bezier(Vector3(0, -0.25, 0.10) * s, Vector3(0, -0.55, 0.10) * s, tip2 * Vector3(0.7, 0.8, 1), tip2, 6), MeshKit.taper(7, Vector2(0.02, 0.02) * s, Vector2(0.07, 0.02) * s, 0.6), 6), gold, pos)
