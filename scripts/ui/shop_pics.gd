class_name ShopPics
extends RefCounted
## The things shops sell, built small for the pictures in ShopMenu (and stood on counters by whoever likes).
## Each builds itself round the origin of the node it is given.

static func _m(c: Color, opts: Dictionary = {}) -> ShaderMaterial:
	var o: Dictionary = {"outline": 0.005, "grain": 0.22, "grain_scale": 9.0}
	o.merge(opts, true)
	return Mats.toon(c, o)


static func shield(n: Node3D) -> void:
	var em := EmberModel.new()
	em.build_shield(n)
	em.free()


## A mug of forge-tea with steam curling off it.
static func forge_tea(n: Node3D) -> void:
	_mug(n, Color(0.36, 0.35, 0.40), Color(0.52, 0.22, 0.06))
	for y: float in [0.10, 0.30]:
		WorldProps.part(n, MeshKit.ring(0.185, 0.185, Vector2(0.012, 0.016), 22), _m(Color(0.62, 0.44, 0.22), {"spec": 0.7}), Vector3(0, y, 0))


## The same comfort in a painted Sunreach cup, with a saucer.
static func ember_tea(n: Node3D) -> void:
	_mug(n, Color(0.94, 0.88, 0.76), Color(0.86, 0.36, 0.08))
	WorldProps.part(n, MeshKit.ring(0.176, 0.176, Vector2(0.02, 0.022), 22), _m(Color(0.84, 0.30, 0.12)), Vector3(0, 0.27, 0))
	WorldProps.part(n, MeshKit.column([[-0.03, 0.16, 0.16], [0.0, 0.30, 0.30], [0.02, 0.32, 0.32], [0.005, 0.20, 0.20]], 24), _m(Color(0.94, 0.88, 0.76)))


static func _mug(n: Node3D, clay: Color, tea: Color) -> void:
	WorldProps.part(n, MeshKit.column([[0.0, 0.13, 0.13], [0.03, 0.165, 0.165], [0.2, 0.18, 0.18], [0.38, 0.17, 0.17], [0.40, 0.165, 0.165]], 24, true, false), _m(clay, {"double_sided": true, "spec": 0.4}))
	WorldProps.part(n, MeshKit.column([[0.34, 0.155, 0.155], [0.345, 0.15, 0.15]], 24), _m(tea, {"outline": 0.0, "emission": tea * 0.35}))
	WorldProps.part(n, MeshKit.tube(MeshKit.bezier(Vector3(0.16, 0.32, 0), Vector3(0.34, 0.36, 0), Vector3(0.32, 0.08, 0), Vector3(0.16, 0.10, 0), 10), _same(0.024, 11), 8), _m(clay, {"spec": 0.4}))
	for k in 3:
		var x: float = -0.07 + k * 0.07
		var hgt: float = [0.24, 0.34, 0.20][k]
		WorldProps.part(n, MeshKit.tube(MeshKit.bezier(Vector3(x, 0.42, 0), Vector3(x + 0.06, 0.42 + hgt * 0.35, 0), Vector3(x - 0.07, 0.42 + hgt * 0.7, 0), Vector3(x + 0.02, 0.42 + hgt, 0), 9), MeshKit.taper(10, Vector2(0.008, 0.006), Vector2(0.017, 0.012), 0.45), 6), _m(Color(1.0, 0.98, 0.94), {"outline": 0.0, "emission": Color(0.25, 0.24, 0.22)}))


static func _same(r: float, n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(r)
	return out


## Griddle cakes: a leaning stack, scorched on the top, with honey going over the edge.
static func griddle_cakes(n: Node3D) -> void:
	WorldProps.part(n, MeshKit.column([[-0.03, 0.22, 0.22], [0.0, 0.34, 0.34], [0.02, 0.35, 0.35]], 24), _m(Color(0.44, 0.30, 0.18)))
	for k in 4:
		var r: float = 0.27 - 0.012 * k
		WorldProps.part(n, MeshKit.column([[0.0, r * 0.88, r * 0.88], [0.02, r, r], [0.055, r, r], [0.08, r * 0.9, r * 0.9]], 22), _m(Color(0.88, 0.62, 0.30), {"color2": Color(0.60, 0.32, 0.12), "gradient": 1.0, "grain": 0.4}), Vector3(sin(k * 2.2) * 0.02, 0.03 + k * 0.078, cos(k * 1.7) * 0.02), Vector3.ONE, Vector3(0.03 * sin(k * 3.0), k, 0.03 * cos(k * 2.0)))
	var honey := _m(Color(0.98, 0.62, 0.10), {"spec": 0.9, "emission": Color(0.25, 0.12, 0.0), "grain": 0.0})
	WorldProps.part(n, MeshKit.blob(8, 0.22, 1.3), honey, Vector3(0, 0.35, 0), Vector3(0.19, 0.022, 0.17))
	for e: Array in [[0.6, 0.18], [2.3, 0.11], [4.1, 0.22]]:
		var o := Vector3(sin(e[0]), 0, cos(e[0]))
		WorldProps.part(n, MeshKit.tube(PackedVector3Array([o * 0.14 + Vector3(0, 0.355, 0), o * 0.255 + Vector3(0, 0.335, 0), o * 0.282 + Vector3(0, 0.33 - float(e[1]) * 0.5, 0), o * 0.285 + Vector3(0, 0.33 - float(e[1]), 0)]), [0.03, 0.028, 0.022, 0.03], 8), honey)


## A sunbun: a round loaf scored like the sun.
static func sunbun(n: Node3D) -> void:
	WorldProps.part(n, MeshKit.blob(17, 0.05, 1.4, 0.5), _m(Color(0.93, 0.66, 0.28), {"color2": Color(0.66, 0.34, 0.12), "gradient": 1.0, "grain": 0.35}), Vector3.ZERO, Vector3(0.32, 0.19, 0.32))
	for k in 8:
		var a: float = TAU * k / 8.0
		var o := Vector3(sin(a), 0, cos(a))
		WorldProps.part(n, MeshKit.tube(PackedVector3Array([o * 0.07 + Vector3(0, 0.188, 0), o * 0.17 + Vector3(0, 0.165, 0), o * 0.27 + Vector3(0, 0.095, 0)]), [0.010, 0.016, 0.004], 6), _m(Color(1.0, 0.90, 0.62), {"outline": 0.0}))
	WorldProps.part(n, WorldProps.ball(), _m(Color(0.99, 0.80, 0.30), {"spec": 0.6}), Vector3(0, 0.185, 0), Vector3(0.05, 0.02, 0.05))


## A tied bag of phoenix feed, and what has got out of it.
static func feed(n: Node3D) -> void:
	WorldProps.part(n, MeshKit.column([[0.0, 0.17, 0.15], [0.05, 0.23, 0.20], [0.20, 0.24, 0.21], [0.34, 0.15, 0.13], [0.39, 0.06, 0.06], [0.44, 0.10, 0.09], [0.49, 0.14, 0.11]], 16), _m(Color(0.80, 0.66, 0.42), {"grain": 0.45, "grain_scale": 16.0}))
	WorldProps.part(n, MeshKit.ring(0.068, 0.068, Vector2(0.016, 0.018), 14), _m(Color(0.72, 0.16, 0.10)), Vector3(0, 0.39, 0))
	WorldProps.part(n, MeshKit.tube(MeshKit.bezier(Vector3(-0.07, 0.10, 0.215), Vector3(-0.05, 0.20, 0.225), Vector3(0.05, 0.21, 0.225), Vector3(0.07, 0.13, 0.215), 8), MeshKit.taper(9, Vector2(0.008, 0.004), Vector2(0.024, 0.008), 0.4), 6), _m(Color(0.86, 0.32, 0.08), {"outline": 0.0}))
	var grain := _m(Color(0.98, 0.76, 0.26), {"outline": 0.003})
	for k in 13:
		var a: float = k * 2.4
		WorldProps.part(n, WorldProps.ball(), grain, Vector3(0.24 + sin(a) * 0.012 * k, 0.012, 0.13 + cos(a) * 0.012 * k), Vector3(0.016, 0.011, 0.024), Vector3(0, a, 0))


## Something warm that nobody can account for: a shard, in the cloth it came in.
static func warm_stone(n: Node3D) -> void:
	WorldProps.part(n, MeshKit.blob(31, 0.30, 2.2, 0.6), _m(Color(0.34, 0.40, 0.52), {"grain": 0.35}), Vector3(0, -0.02, 0), Vector3(0.34, 0.09, 0.32))
	WorldProps.part(n, MeshKit.gem(6, 0.5, 1.0, 0.8, 0.12), Mats.toon(Color(1.0, 0.48, 0.12), {"emission": Color(1.5, 0.52, 0.08), "spec": 1.0, "outline": 0.005}), Vector3(0, 0.20, 0), Vector3.ONE * 0.24, Vector3(0.12, 0.3, 0.2))


static func tin_hat(n: Node3D) -> void:
	(load("res://scripts/world/pyre_town.gd") as GDScript).call("hat_mesh", n)          # (not by its name: that would bring all of Cinderford into the start of the game)


static func pasties(n: Node3D) -> void:
	for k in 2:
		var at := Vector3(-0.12 + k * 0.24, k * 0.05, -0.05 + k * 0.10)
		var crust := _m(Color(0.88, 0.62, 0.28), {"color2": Color(0.62, 0.34, 0.13), "gradient": 1.0, "grain": 0.4})
		WorldProps.part(n, MeshKit.blob(17, 0.06, 1.6, 0.6), crust, at, Vector3(0.24, 0.11, 0.14), Vector3(0, 0.4 + k * 0.8, 0.0))
		for j in 9:                         # the crimped seam along the top
			var f: float = (j - 4) / 4.0
			var o := Vector3(f * 0.21, 0.115 - f * f * 0.07, 0).rotated(Vector3.UP, 0.4 + k * 0.8)
			WorldProps.part(n, WorldProps.ball(), crust, at + o, Vector3(0.030, 0.024, 0.040), Vector3(0, 0.6 + k * 0.8, 0))


## Kite Number Nine: a coal where the sticks cross.
static func kite_nine(n: Node3D) -> void:
	CanyonKit.hang(n, (load("res://scripts/world/canyon_camp.gd") as GDScript).call("_short_kite", 0.55), "cloth_still")
	CanyonKit.kite_frame(n, 0.55)
	WorldProps.part(n, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), Mats.toon(Color(1.0, 0.45, 0.12), {"emission": Color(1.8, 0.6, 0.08), "outline": 0.004}), Vector3(0, 0.09, 0.075), Vector3.ONE * 0.10)


## Three little yellow tell-tales.
static func tell_tales(n: Node3D) -> void:
	for k in 3:
		var h := Node3D.new()
		h.position = Vector3(-0.42 + k * 0.42, 0.12 * sin(k * 2.6), 0.05 * k)
		h.rotation.z = -0.22 + k * 0.2
		n.add_child(h)
		CanyonKit.hang(h, CanyonKit.kite_mesh(0.30, 3), "cloth_still")
		CanyonKit.kite_frame(h, 0.30)


## The red sail, folded once over its spar.
static func red_sail(n: Node3D) -> void:
	WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(-0.85, 0.5, 0), Vector3(0.85, 0.5, 0)]), [0.035, 0.03], 8), WorldProps.mat("pale_wood"))
	for side: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var rad: Array = []
		for k in 8:
			var f: float = k / 7.0
			pts.append(Vector3(0.03 * sin(k * 1.4), 0.53 - f * (0.98 if side > 0.0 else 0.80), side * (0.045 + 0.05 * sin(f * PI) + 0.015 * sin(k * 2.1))))
			rad.append(Vector2(0.66 + 0.02 * sin(k * 2.0), 0.014))
		WorldProps.part(n, MeshKit.tube(pts, rad, 8, Vector3.RIGHT), _m(Color(0.76, 0.15, 0.10), {"double_sided": true, "grain": 0.3, "grain_scale": 5.0}))
	for y: float in [0.22, -0.08]:
		WorldProps.part(n, MeshKit.round_box(Vector3(1.28, 0.014, 0.012), 0.004), _m(Color(0.95, 0.84, 0.62), {"outline": 0.0}), Vector3(0, y, 0.118))


## A round leather flask with a brass neck, a strap to carry it by, and a curl of steam at the stopper.
static func flask(n: Node3D) -> void:
	flask_body(n)
	WorldProps.part(n, MeshKit.tube(MeshKit.bezier(Vector3(0.10, 0.36, 0), Vector3(0.40, 0.52, 0.02), Vector3(0.44, 0.06, 0.06), Vector3(0.24, 0.0, 0.12), 14), _same(0.014, 15), 6), _m(Color(0.40, 0.22, 0.12), {"grain": 0.4}))


static func flask_body(n: Node3D) -> void:
	var hide := _m(Color(0.70, 0.36, 0.16), {"color2": Color(0.40, 0.17, 0.08), "gradient": 1.0, "spec": 0.5, "grain": 0.4, "grain_scale": 14.0})
	var brass := _m(Color(0.96, 0.72, 0.28), {"spec": 1.0, "rim": 0.5, "grain": 0.1})
	WorldProps.part(n, WorldProps.ball(), hide, Vector3(0, 0.19, 0), Vector3(0.20, 0.20, 0.095))
	WorldProps.part(n, MeshKit.column([[0.355, 0.066, 0.060], [0.385, 0.052, 0.050], [0.44, 0.048, 0.048], [0.455, 0.058, 0.058], [0.475, 0.056, 0.056]], 16), brass)
	WorldProps.part(n, MeshKit.column([[0.475, 0.036, 0.036], [0.52, 0.044, 0.044], [0.535, 0.034, 0.034]], 12), _m(Color(0.80, 0.62, 0.40), {"grain": 0.5}))
	# stitched round the edge, and a small sun pressed into each side
	WorldProps.part(n, MeshKit.ring(0.200, 0.200, Vector2(0.010, 0.016), 30), _m(Color(0.34, 0.16, 0.08)), Vector3(0, 0.19, 0), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	for sz: float in [-1.0, 1.0]:
		WorldProps.part(n, WorldProps.ball(), brass, Vector3(0, 0.19, sz * 0.088), Vector3(0.050, 0.050, 0.014))
		for k in 8:
			var a: float = TAU * k / 8.0
			WorldProps.part(n, WorldProps.ball(), brass, Vector3(cos(a) * 0.088, 0.19 + sin(a) * 0.088, sz * 0.080), Vector3(0.024, 0.008, 0.008), Vector3(0, 0, a))


## The Wingshield with the mirror plate on it.
static func mirror(n: Node3D) -> void:
	var em := EmberModel.new()
	em.build_shield(n, true)
	em.free()
