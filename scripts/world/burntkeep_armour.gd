class_name BurntKeepArmour
extends Node3D
## A suit of plate, with or without anything in it. Everything in the keep that is made of armour is made of this:
## the empty suit in the armoury, the one that still walks its round on the roof, and the Captain.
## It stands on its origin, faces +Z, and is about 1.9 m tall before it is scaled.

const PIVOTS := {"hips": Vector3(0, 0.98, 0), "torso": Vector3(0, 1.02, 0), "head": Vector3(0, 1.60, 0.02), "arm_l": Vector3(0.36, 1.42, 0), "arm_r": Vector3(-0.36, 1.42, 0), "leg_l": Vector3(0.16, 0.96, 0), "leg_r": Vector3(-0.16, 0.96, 0)}

const KNEE := Vector3(0, -0.46, 0.0)   # from the hip

var at: Dictionary = {}              # pivot name -> Node3D ("shin_l" and "shin_r" hang from the legs)
var mats: Dictionary = {}
var eyes: ShaderMaterial
var stride := 0.0
var weapon: Node3D
var shield: Node3D


## The pieces of one suit: [pivot, mesh, material key, position, rotation, scale], in the pivot's own space.
static func pieces(captain: bool = false) -> Array:
	var p: Array = []
	var add := func(piv: String, m: Mesh, mat: String, pos: Vector3, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void: p.append([piv, m, mat, pos, rot, scl])
	# faulds and tassets
	add.call("hips", MeshKit.column([[-0.26, 0.31, 0.25], [-0.24, 0.32, 0.26], [-0.12, 0.28, 0.22], [-0.11, 0.30, 0.24], [0.02, 0.25, 0.20], [0.03, 0.27, 0.21], [0.12, 0.24, 0.18]], 16), "steel", Vector3.ZERO)
	add.call("hips", MeshKit.ring(0.26, 0.20, Vector2(0.03, 0.045), 20), "trim", Vector3(0, 0.11, 0))
	# breast and back, with a keel down the front
	add.call("torso", MeshKit.column([[0.02, 0.22, 0.17], [0.14, 0.27, 0.21], [0.30, 0.32, 0.25], [0.42, 0.33, 0.24], [0.50, 0.26, 0.19], [0.55, 0.15, 0.13]], 18), "steel", Vector3.ZERO)
	add.call("torso", MeshKit.tube(PackedVector3Array([Vector3(0, 0.06, 0.17), Vector3(0, 0.24, 0.245), Vector3(0, 0.40, 0.235), Vector3(0, 0.50, 0.17)]), [0.015, 0.035, 0.03, 0.012], 6), "steel", Vector3.ZERO)
	add.call("torso", MeshKit.column([[0.50, 0.17, 0.15], [0.56, 0.14, 0.13], [0.64, 0.13, 0.125], [0.66, 0.15, 0.145]], 14), "steel", Vector3.ZERO)
	add.call("torso", MeshKit.ring(0.325, 0.25, Vector2(0.018, 0.03), 22), "trim", Vector3(0, 0.33, 0))
	for sx: float in [1.0, -1.0]:
		var a: String = "arm_l" if sx > 0.0 else "arm_r"
		var l: String = "leg_l" if sx > 0.0 else "leg_r"
		for k in 3:      # lames of the shoulder
			add.call(a, WorldProps.ball(), "steel", Vector3(sx * (0.02 + 0.035 * k), 0.05 - 0.075 * k, 0), Vector3(0, 0, -sx * 0.5), Vector3(0.175 - 0.018 * k, 0.095, 0.165 - 0.014 * k))
		add.call(a, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.05, -0.08, 0), Vector3(sx * 0.07, -0.30, 0)]), [0.075, 0.07], 10), "mail", Vector3.ZERO)
		add.call(a, WorldProps.ball(), "steel", Vector3(sx * 0.075, -0.33, -0.01), Vector3.ZERO, Vector3(0.095, 0.085, 0.10))
		add.call(a, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.07, -0.36, 0.0), Vector3(sx * 0.065, -0.48, 0.03), Vector3(sx * 0.05, -0.62, 0.06)]), [0.07, 0.08, 0.055], 10), "steel", Vector3.ZERO)
		add.call(a, MeshKit.round_box(Vector3(0.11, 0.15, 0.13), 0.04, 0.02), "steel", Vector3(sx * 0.045, -0.70, 0.07))
		add.call(a, MeshKit.column([[-0.05, 0.10, 0.10], [0.02, 0.075, 0.075]], 10), "trim", Vector3(sx * 0.05, -0.58, 0.055))
		add.call(l, MeshKit.tube(PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0.0, -0.24, 0.02), Vector3(0, -0.42, 0.01)]), [0.12, 0.115, 0.085], 11), "steel", Vector3.ZERO)
		add.call(l, WorldProps.ball(), "steel", Vector3(0, -0.46, 0.03), Vector3.ZERO, Vector3(0.095, 0.085, 0.105))
		add.call(l, MeshKit.tube(PackedVector3Array([Vector3(0, -0.47, 0.0), Vector3(0, -0.64, -0.015), Vector3(0, -0.88, 0.0)]), [0.075, 0.088, 0.06], 11), "steel", Vector3.ZERO)
		(p[-1] as Array).append(true)          # below the knee: it hangs from the shin
		add.call(l, MeshKit.tube(PackedVector3Array([Vector3(0, -0.90, -0.08), Vector3(0, -0.88, 0.05), Vector3(0, -0.92, 0.22)]), [Vector2(0.06, 0.05), Vector2(0.075, 0.06), Vector2(0.03, 0.025)], 9), "steel", Vector3.ZERO)
		(p[-1] as Array).append(true)
	# the helm: a barrel with a beak to it, and nothing behind the slot but dark
	add.call("head", MeshKit.column([[0.0, 0.135, 0.14], [0.10, 0.150, 0.165], [0.22, 0.150, 0.165], [0.32, 0.115, 0.13], [0.38, 0.05, 0.06], [0.40, 0.01, 0.01]], 16), "steel", Vector3.ZERO)
	add.call("head", MeshKit.tube(PackedVector3Array([Vector3(0, 0.02, 0.10), Vector3(0, 0.10, 0.205), Vector3(0, 0.175, 0.16)]), [Vector2(0.10, 0.03), Vector2(0.085, 0.035), Vector2(0.11, 0.02)], 8), "steel", Vector3.ZERO)
	add.call("head", MeshKit.round_box(Vector3(0.245, 0.045, 0.05), 0.015), "dark", Vector3(0, 0.215, 0.140))
	add.call("head", MeshKit.tube(PackedVector3Array([Vector3(0, 0.24, 0.165), Vector3(0, 0.37, 0.09), Vector3(0, 0.39, -0.05), Vector3(0, 0.26, -0.165)]), [0.014, 0.022, 0.024, 0.012], 6), "trim", Vector3.ZERO)
	if captain:
		for k in 11:         # what is left of a plume
			var b: float = (k - 5) * 0.030
			var ln: float = 0.36 + 0.20 * absf(sin(k * 2.3))
			add.call("head", MeshKit.tube(MeshKit.bezier(Vector3(b * 0.3, 0.36, 0.02), Vector3(b * 0.8, 0.56, -0.02), Vector3(b * 1.6, 0.54, -0.24), Vector3(b * 2.4, 0.46 - ln * 0.8, -0.28 - ln * 0.35), 7), MeshKit.taper(8, Vector2(0.02, 0.012), Vector2(0.050, 0.014), 0.5), 5), "plume", Vector3.ZERO)
		for sx: float in [1.0, -1.0]:
			for k in 3:
				add.call("arm_l" if sx > 0.0 else "arm_r", MeshKit.gem(5, 0.5, 1.4, 0.2, 0.05), "trim", Vector3(sx * (0.06 + 0.07 * k), 0.13 - 0.05 * k, 0.0), Vector3(0, 0, -sx * (0.3 + 0.3 * k)), Vector3(0.05, 0.10, 0.05))
	return p


## `rust` takes the shine off it; `lit` puts something behind the slot.
static func suit_mats(rust: float = 0.0, lit: bool = false, captain: bool = false) -> Dictionary:
	var c := Color(0.30, 0.33, 0.41).lerp(Color(0.34, 0.24, 0.20), rust)
	var c2 := Color(0.52, 0.57, 0.67).lerp(Color(0.52, 0.40, 0.34), rust)
	return {
		"steel": Mats.toon(c, {"color2": c2, "gradient": 1.0, "outline": 0.013, "spec": 0.7 - rust * 0.4, "rim": 0.45, "rim_color": Color(1.0, 0.62, 0.36)}),
		"trim": Mats.toon(Color(0.70, 0.44, 0.16), {"color2": Color(0.96, 0.72, 0.30), "gradient": 1.0, "outline": 0.008, "spec": 0.8}),
		"mail": Mats.toon(Color(0.20, 0.20, 0.23), {"outline": 0.008, "spec": 0.5}),
		"dark": Mats.toon(Color(0.02, 0.015, 0.02), {"outline": 0.0, "rim": 0.0, "emission": Color(1.6, 0.55, 0.10) if lit else Color(0, 0, 0)}),
		"plume": Mats.toon(Color(0.34, 0.05, 0.05), {"color2": Color(0.10, 0.06, 0.07), "gradient": 1.0, "outline": 0.008}),
		"captain": captain,
	}


func _init(rust: float = 0.0, lit: bool = true, captain: bool = false) -> void:
	mats = suit_mats(rust, lit, captain)
	eyes = mats["dark"]
	for k: String in PIVOTS:
		var n := Node3D.new()
		n.position = PIVOTS[k]
		add_child(n)
		at[k] = n
	for side: String in ["l", "r"]:
		var shin := Node3D.new()
		shin.position = KNEE
		(at["leg_" + side] as Node3D).add_child(shin)
		at["shin_" + side] = shin
	for e: Array in pieces(captain):
		var low: bool = e.size() > 6
		WorldProps.part(at[str(e[0]).replace("leg", "shin") if low else e[0]], e[1], mats[e[2]], (e[3] as Vector3) - (KNEE if low else Vector3.ZERO), e[5], e[4])


## Puts the same pieces, standing at rest, straight into a broken thing.
static func into(b: Broken, rust: float = 0.2) -> void:
	var m: Dictionary = suit_mats(rust, false)
	for e: Array in pieces():
		WorldProps.part(b.whole, e[1], m[e[2]], (PIVOTS[e[0]] as Vector3) + (e[3] as Vector3), e[5], e[4])


## A halberd in the right hand (or, planted = true, standing beside it).
func give_halberd() -> void:
	weapon = Node3D.new()
	weapon.position = Vector3(-0.045, -0.70, 0.10)
	(at["arm_r"] as Node3D).add_child(weapon)
	var wood_ := Mats.toon(Color(0.24, 0.14, 0.10), {"color2": Color(0.34, 0.21, 0.14), "gradient": 1.0, "outline": 0.01})
	WorldProps.part(weapon, MeshKit.tube(PackedVector3Array([Vector3(0, -0.70, 0), Vector3(0, 0.4, 0), Vector3(0, 1.55, 0)]), [0.032, 0.030, 0.026], 8), wood_)
	WorldProps.part(weapon, MeshKit.tube(PackedVector3Array([Vector3(0, 1.45, 0), Vector3(0, 1.75, 0), Vector3(0, 2.15, 0)]), [Vector2(0.03, 0.02), Vector2(0.06, 0.02), Vector2(0.004, 0.004)], 6), mats["steel"])
	WorldProps.part(weapon, MeshKit.tube(PackedVector3Array([Vector3(0, 1.52, 0.02), Vector3(0, 1.54, 0.18), Vector3(0, 1.52, 0.36)]), [Vector2(0.018, 0.10), Vector2(0.018, 0.17), Vector2(0.004, 0.26)], 8, Vector3.RIGHT), mats["steel"])
	WorldProps.part(weapon, MeshKit.tube(PackedVector3Array([Vector3(0, 1.56, 0), Vector3(0, 1.55, -0.16), Vector3(0, 1.44, -0.28)]), [0.03, 0.028, 0.004], 6), mats["steel"])


func give_shield(c1: Color = Color(0.52, 0.09, 0.08), c2: Color = Color(0.90, 0.66, 0.24)) -> void:
	shield = Node3D.new()
	shield.position = Vector3(0.07, -0.56, 0.16)
	(at["arm_l"] as Node3D).add_child(shield)
	WorldProps.part(shield, MeshKit.shield_face(0.36, 0.40, 0.62, 0.09), Mats.toon(c1, {"double_sided": true, "outline": 0.012, "color2": c1.darkened(0.5), "gradient": 1.0}))
	WorldProps.part(shield, MeshKit.shield_rim(0.36, 0.40, 0.62, 0.09, 0.024), mats["steel"])
	WorldProps.part(shield, BurntKeepKit.mosaic(9, 9, 0.044, func(x: int, y: int) -> Color: return c2 if BurntKeepKit.dot("tower", x, y) else Color(0, 0, 0, 0), Vector2i.ZERO, Vector2i(-1, -1), 0.0), Mats.toon(Color.WHITE, {"outline": 0.0, "double_sided": true}), Vector3(0, 0.05, 0.115))


## An ordinary walk: `speed` in metres a second, `lift` how far the right arm carries the weapon up (0 to 1).
func walk(delta: float, speed: float, lift: float = 0.0, guard: float = 0.0) -> void:
	stride += delta * speed * 2.6
	var k: float = 1.0 - exp(-10.0 * delta)
	var sw: float = sin(stride) * minf(1.0, speed * 0.5)
	var get_ := func(n: String) -> Node3D: return at[n]
	(get_.call("leg_l") as Node3D).rotation.x = lerpf((get_.call("leg_l") as Node3D).rotation.x, sw * 0.55, k)
	(get_.call("leg_r") as Node3D).rotation.x = lerpf((get_.call("leg_r") as Node3D).rotation.x, -sw * 0.55, k)
	(get_.call("arm_l") as Node3D).rotation.x = lerpf((get_.call("arm_l") as Node3D).rotation.x, -sw * 0.35 - guard * 0.95, k)
	(get_.call("arm_l") as Node3D).rotation.y = lerpf((get_.call("arm_l") as Node3D).rotation.y, -guard * 0.55, k)
	(get_.call("arm_r") as Node3D).rotation.x = lerpf((get_.call("arm_r") as Node3D).rotation.x, sw * 0.30 - 0.15 - lift * 2.3, 1.0 - exp(-14.0 * delta))
	(get_.call("torso") as Node3D).rotation.y = lerpf((get_.call("torso") as Node3D).rotation.y, sw * 0.10, k)
	position.y = absf(cos(stride)) * 0.035 * minf(1.0, speed)
	for side: String in ["l", "r"]:            # the knee gives as the leg comes through
		var shin: Node3D = at["shin_" + side]
		shin.rotation.x = lerpf(shin.rotation.x, maxf(0.0, cos(stride) * (-1.0 if side == "l" else 1.0)) * 0.7 * minf(1.0, speed * 0.5), k)


## Down on his right knee, w = 0 (standing) to 1 (kneeling): the left foot flat in front of him, the shield grounded
## at his side, the halberd upright in his fist. Call it after walk(), every frame. It lowers the suit just as far
## as the bent legs reach, so nothing goes into the floor.
func kneel(w: float) -> void:
	if w < 0.001:
		return
	position.y -= 0.405 * w * scale.y
	var put := func(n: String, x: float) -> void:
		var j: Node3D = at[n]
		j.rotation.x = lerpf(j.rotation.x, x, w)
	put.call("leg_l", -1.44)
	put.call("shin_l", 1.44)
	put.call("leg_r", 0.04)
	put.call("shin_r", 1.50)
	put.call("arm_l", -0.95)
	put.call("arm_r", -1.12)
	(at["arm_l"] as Node3D).rotation.y = lerpf((at["arm_l"] as Node3D).rotation.y, 0.35, w)
	if weapon:
		weapon.rotation.x = 1.12 * w
	if shield:
		shield.rotation.x = 0.95 * w
		shield.position = Vector3(0.07, -0.56, 0.16).lerp(Vector3(0.10, -0.88, 0.10), w)      # out in front of the fist
