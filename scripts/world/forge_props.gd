class_name ForgeProps
extends RefCounted
## Smith's furniture for the Pyre Forge: tools, anvils, bellows and troughs, all built from MeshKit.


static func iron() -> ShaderMaterial:
	return Mats.toon(Color(0.17, 0.15, 0.16), {"outline": 0.01, "spec": 0.6})


static func steel() -> ShaderMaterial:
	return Mats.toon(Color(0.78, 0.80, 0.86), {"outline": 0.012, "spec": 1.0, "emission": Color(0.10, 0.10, 0.12)})


static func wood() -> ShaderMaterial:
	return Mats.toon(Color(0.80, 0.62, 0.38), {"outline": 0.012, "grain": 0.3, "grain_scale": 7.0})


static func rust() -> ShaderMaterial:
	return Mats.toon(Color(0.62, 0.26, 0.12), {"outline": 0.012, "spec": 0.4, "emission": Color(0.10, 0.03, 0.0)})


static func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


## A smith's hammer, standing head-up, about a metre tall. Origin at the foot of the handle.
static func hammer() -> Node3D:
	var n := Node3D.new()
	_mi(n, MeshKit.column([[0.0, 0.045, 0.045], [0.86, 0.04, 0.04]], 8), wood())
	_mi(n, MeshKit.round_box(Vector3(0.50, 0.24, 0.24), 0.04), iron(), Vector3(0, 0.88, 0))
	return n


## Tongs: two crossed bars with a rivet. Origin at the bottom.
static func tongs() -> Node3D:
	var n := Node3D.new()
	var m := rust()
	for sx: float in [1.0, -1.0]:
		var pts := PackedVector3Array([Vector3(sx * 0.20, 0.0, 0), Vector3(sx * 0.10, 0.35, 0), Vector3(-sx * 0.05, 0.62, 0), Vector3(-sx * 0.16, 0.85, 0), Vector3(-sx * 0.04, 1.0, 0)])
		_mi(n, MeshKit.tube(pts, [0.04, 0.04, 0.04, 0.04, 0.04], 6, Vector3.BACK), m)
	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	_mi(n, ball, iron(), Vector3(0, 0.50, 0.04))
	return n


## A horseshoe, open end down. Origin at the bottom.
static func shoe() -> Node3D:
	var n := Node3D.new()
	var pts := PackedVector3Array()
	var radii: Array = []
	for i in 13:
		var a: float = deg_to_rad(-140.0 + 280.0 * i / 12.0)
		pts.append(Vector3(sin(a) * 0.30, 0.42 + cos(a) * 0.34, 0))
		radii.append(0.06)
	_mi(n, MeshKit.tube(pts, radii, 6, Vector3.BACK), steel())
	return n


static func tool(kind: String) -> Node3D:
	match kind:
		"hammer":
			return hammer()
		"tongs":
			return tongs()
	return shoe()


## An anvil with horn, face and heel. `s` scales it; origin on the floor.
static func anvil(s: float = 1.0) -> Node3D:
	var n := Node3D.new()
	var m := iron()
	_mi(n, MeshKit.round_box(Vector3(1.0, 0.25, 0.7), 0.05), m, Vector3(0, 0.125, 0))
	_mi(n, MeshKit.round_box(Vector3(0.55, 0.40, 0.45), 0.06), m, Vector3(0, 0.45, 0))
	_mi(n, MeshKit.round_box(Vector3(1.25, 0.32, 0.62), 0.05), m, Vector3(0.05, 0.80, 0))
	# the horn
	_mi(n, MeshKit.column([[0.0, 0.16, 0.16], [0.7, 0.02, 0.02]], 10), m, Vector3(-0.55, 0.82, 0), Vector3(0, 0, PI / 2.0))
	_mi(n, MeshKit.round_box(Vector3(1.0, 0.04, 0.5), 0.015), steel(), Vector3(0.12, 0.965, 0))
	n.scale = Vector3.ONE * s
	return n


## A great bellows: two boards, a leather lung and an iron nozzle pointing along -Z.
static func bellows(s: float = 1.0) -> Node3D:
	var n := Node3D.new()
	var leather := Mats.toon(Color(0.42, 0.24, 0.14), {"outline": 0.012, "grain": 0.3, "grain_scale": 4.0})
	_mi(n, MeshKit.round_box(Vector3(1.4, 0.10, 1.8), 0.04), wood(), Vector3(0, 0.25, 0))
	_mi(n, MeshKit.round_box(Vector3(1.4, 0.10, 1.8), 0.04), wood(), Vector3(0, 0.95, 0.12), Vector3(-0.28, 0, 0))
	_mi(n, MeshKit.blob(4, 0.12, 2.0), leather, Vector3(0, 0.60, 0.15), Vector3.ZERO, Vector3(0.62, 0.36, 0.85))
	_mi(n, MeshKit.column([[0.0, 0.16, 0.16], [0.9, 0.07, 0.07]], 10), iron(), Vector3(0, 0.40, -0.85), Vector3(-PI / 2.0, 0, 0))
	_mi(n, MeshKit.column([[0.0, 0.04, 0.04], [0.9, 0.04, 0.04]], 6), wood(), Vector3(0, 1.20, 1.0), Vector3(1.2, 0, 0))
	n.scale = Vector3.ONE * s
	return n


## A quenching trough: an iron-bound tub with something in it.
static func tub(liquid: Color, glow: Color, s: float = 1.0) -> Node3D:
	var n := Node3D.new()
	var staves := Mats.toon(Color(0.36, 0.22, 0.13), {"outline": 0.012, "grain": 0.35, "grain_scale": 6.0})
	_mi(n, MeshKit.column([[0.0, 0.50, 0.50], [0.35, 0.58, 0.58], [0.80, 0.55, 0.55]], 14), staves)
	_mi(n, MeshKit.ring(0.57, 0.57, Vector2(0.03, 0.05), 20), iron(), Vector3(0, 0.25, 0))
	_mi(n, MeshKit.ring(0.57, 0.57, Vector2(0.03, 0.05), 20), iron(), Vector3(0, 0.66, 0))
	_mi(n, MeshKit.column([[0.0, 0.50, 0.50], [0.02, 0.50, 0.50]], 14), Mats.toon(liquid, {"outline": 0.0, "spec": 1.0, "emission": glow}), Vector3(0, 0.79, 0))
	n.scale = Vector3.ONE * s
	return n
