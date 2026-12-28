class_name GorgeStair
extends Node3D
## The way down to the gorge floor: a stairhead the Trestles have put together out of stones of the old bridge, with a
## lamp, a notice, and a basket on a rope. One by the broken bridge in Hearthvale, one at the west end of Sunreach Field.
##
## One line puts it in either:     add_child(GorgeStair.new(self))      (after any merging: it does its own)
## and spawn_for("gorge") there should return GorgeStair.way_out(self).
## Until she has the phoenix plume (some of what is down there wants wings) its door is barred from the inside; after that the
## raftmen leave it standing open.

const K := preload("res://scripts/world/gorge_kit.gd")
const C := preload("res://scripts/world/canyon_kit.gd")

## Where it stands and which way its door looks: [x, z, facing].
const VILLAGE: Array = [32.0, -5.6, 0.25]
const FIELD: Array = [-444.4, 19.2, 2.75]

var f: Node3D
var _going := false
var _shine: OmniLight3D             # what comes up out of the open way
var _shut := false                   # the door is barred, and the bar is on the inside
var _turn: WorldSway


static func spot(area: Node3D) -> Array:
	return VILLAGE if area is Village else FIELD


static func way_out(area: Node3D) -> Array:
	var s: Array = spot(area)
	var x: float = float(s[0]) + sin(float(s[2])) * 3.4
	var z: float = float(s[1]) + cos(float(s[2])) * 3.4
	return [Vector3(x, float(area.call("height_at", x, z)) + 0.3, z), float(s[2])]


func _init(area: Node3D) -> void:
	f = area
	name = "GorgeStair"
	var s: Array = spot(area)
	var x: float = s[0]
	var z: float = s[1]
	var yaw: float = s[2]
	# sat on the lowest ground anywhere under it
	var y: float = f.height_at(x + sin(yaw) * 1.4, z + cos(yaw) * 1.4)
	position = Vector3(x, y, z)
	rotation.y = yaw
	_head()
	_door(not GameState.has_item("phoenix_plume"))
	_dressing()


func _low(l: Vector3) -> float:
	var p: Vector3 = transform * l
	return f.height_at(p.x, p.z) - position.y


func _head() -> void:
	var b := StaticBody3D.new()
	b.set_meta("nobake", true)
	add_child(b)
	# a crooked arch, two courses deep, with a back of rubble and turf thrown over the lot
	var ring := StaticBody3D.new()
	ring.position = Vector3(0, 1.12, 0)
	ring.rotation.z = 0.03
	b.add_child(ring)
	K.voussoirs(ring, 1.14, 0.60, 1.0, -0.08, PI + 0.08, 2)
	for sx: float in [-1.0, 1.0]:
		for k in 4:
			var at := Vector3(sx * (1.60 + 0.02 * k), -0.62 + k * 0.51, 0.02 * k)
			WorldProps.box(b, Vector3(0.86, 0.50, 1.15), at, K.mat("old"), Vector3(0, 0.05 * sin(k * 2.0 + sx), 0), true, 0.08)
	var turf := C.weathered(MeshKit.tube(PackedVector3Array([Vector3(0, 0.55, -0.80), Vector3(0, 0.60, -1.35), Vector3(0, 0.25, -2.3), Vector3(0, -0.55, -3.6), Vector3(0, -1.5, -4.8)]), [Vector2(2.05, 2.15), Vector2(2.35, 2.35), Vector2(2.25, 2.15), Vector2(1.75, 1.6), Vector2(0.7, 0.7)], 20), 0.16, position)
	C.stand(b, turf, K.mat("lip"))
	# the dark, and three steps going down into it
	WorldProps.part(b, MeshKit.round_box(Vector3(2.4, 3.8, 0.10), 0.03), K.mat("dark"), Vector3(0, 0.6, -0.46))
	for k2 in 2:
		WorldProps.part(b, MeshKit.round_box(Vector3(2.0, 0.22, 0.52), 0.05, 0.04, 6 + k2), K.mat("old"), Vector3(0, -0.02 - 0.09 * k2, 0.72 - 0.44 * k2), Vector3.ONE, Vector3(0.02, 0.03, 0.0))
	# stones it has shed
	for e: Array in [[2.7, 0.8, 0.34], [-2.6, 1.1, 0.26], [2.5, -1.6, 0.42], [-2.75, -1.2, 0.46], [-2.2, 2.0, 0.16]]:
		var p := Vector3(e[0], 0, e[1])
		p.y = _low(p)
		var r := WorldProps.part(b, WorldProps.mesh("gg_shed%d" % int(float(e[2]) * 100.0), func() -> Mesh: return MeshKit.round_box(Vector3(1.9, 1.2, 1.4), 0.22, 0.2, int(float(e[2]) * 100.0))), K.mat("old"), p + Vector3(0, float(e[2]) * 0.42, 0), Vector3.ONE * float(e[2]), Vector3(0.1, float(e[0]) * 2.0, 0.12))
		if float(e[2]) > 0.3:
			WorldProps.collider(b, Vector3(1.8, 1.2, 1.3) * float(e[2]), r.position, r.rotation)
	# ferns, that do not grow anywhere else up here
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = C.plant("gg_fern", 15, 0.72, 0.075, 0.80)
	mm.instance_count = 16
	for i in 16:
		var sd: float = 1.0 if i % 2 else -1.0
		var q := Vector3(sd * (1.75 + 0.7 * absf(sin(i * 1.9))), 0, 1.0 - 3.6 * absf(sin(i * 2.7)))
		q.y = _low(q) - 0.04
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * (0.6 + 0.5 * absf(sin(i * 3.3)))), q))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = K.mat("fern")
	mmi.visibility_range_end = 70.0
	add_child(mmi)
	_shine = K.light(self, Vector3(0, 1.0, 0.55), Color(0.55, 0.95, 0.85), 0.9, 3.2)
	_shine.distance_fade_begin = 40.0


## A door of old planks on two iron straps, as wide as the arch: shut, or swung back against the stones.
func _door(shut: bool) -> void:
	_shut = shut
	_shine.visible = not shut
	var leaf := StaticBody3D.new()
	leaf.name = "Door"
	leaf.position = Vector3(-1.08, 0, 0.44)
	leaf.rotation.y = 0.0 if shut else -2.05
	add_child(leaf)
	for k in 6:
		var x: float = 0.19 + k * 0.355
		# each plank is cut to the curve of the arch
		var top: float = 1.12 + sqrt(maxf(0.05, 1.10 * 1.10 - pow(x - 1.08, 2.0)))
		var tall: float = top + 0.30 - 0.03 * (k % 3)
		WorldProps.part(leaf, WorldProps.mesh("gg_door%d" % k, func() -> Mesh: return MeshKit.round_box(Vector3(0.335, tall, 0.09), 0.02, 0.015, 40 + k)), WorldProps.mat("dark_wood" if k % 2 else "wood"), Vector3(x, tall * 0.5 - 0.28, 0.012 * (k % 2)))
	for y: float in [0.35, 1.35]:
		WorldProps.part(leaf, WorldProps.mesh("gg_strap", func() -> Mesh: return MeshKit.round_box(Vector3(1.95, 0.13, 0.03), 0.01)), K.mat("rust"), Vector3(1.04, y, 0.075))
		for k in 5:
			WorldProps.part(leaf, WorldProps.ball(), K.mat("rust"), Vector3(0.22 + k * 0.40, y, 0.095), Vector3(0.035, 0.035, 0.022))
	if not shut:
		return
	WorldProps.collider(leaf, Vector3(2.16, 2.6, 0.16), Vector3(1.08, 1.0, 0.0))
	var it := Interactable.new("Try the door", 2.0, func() -> void:
		Sfx.play("block", -14.0, 0.6)
		GameState.show_message("It won't open."))
	it.position = Vector3(1.08, 0.9, 0.5)
	leaf.add_child(it)


func _dressing() -> void:
	var b := StaticBody3D.new()
	add_child(b)
	# a lamp on a bent pole
	var foot := Vector3(-2.15, 0, 1.25)
	foot.y = _low(foot)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([foot - Vector3(0, 0.3, 0), foot + Vector3(0.02, 1.4, 0), foot + Vector3(0.12, 2.35, 0.05), foot + Vector3(0.45, 2.62, 0.12), foot + Vector3(0.72, 2.55, 0.16)]), [0.07, 0.06, 0.05, 0.045, 0.035], 7), K.mat("prop"))
	WorldProps.cyl(b, 0.09, 2.2, foot)
	var g := Mats.toon(Color(1.0, 0.72, 0.30), {"emission": Color(0.9, 0.45, 0.08), "outline": 0.0})
	var c: Vector3 = foot + Vector3(0.72, 2.22, 0.16)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([c + Vector3(0, 0.33, 0), c + Vector3(0, 0.14, 0)]), [0.012, 0.012], 4), WorldProps.mat("rope"))
	WorldProps.part(b, WorldProps.ball(), g, c, Vector3(0.075, 0.115, 0.075))
	for y: float in [0.14, -0.14]:
		WorldProps.part(b, MeshKit.ring(0.09, 0.09, Vector2(0.018, 0.018), 12, 5), K.mat("rust"), c + Vector3(0, y, 0))
	f.call("lamp_light", b, c, g, 7.0)
	# the notice
	var n := Vector3(2.35, 0, 1.55)
	n.y = _low(n)
	K.pole(b, n - Vector3(0, 0.35, 0), n + Vector3(0.03, 1.75, 0), 0.06, "prop")
	WorldProps.cyl(b, 0.10, 1.7, n)
	WorldProps.part(b, MeshKit.round_box(Vector3(1.05, 0.34, 0.05), 0.03, 0.03, 7), K.mat("cream"), n + Vector3(0.0, 1.45, 0.07), Vector3.ONE, Vector3(0, -0.25, 0.05))
	WorldProps.part(b, MeshKit.round_box(Vector3(0.82, 0.24, 0.05), 0.03, 0.03, 8), K.mat("grey_plank"), n + Vector3(-0.05, 1.10, 0.07), Vector3.ONE, Vector3(0, -0.25, -0.05))
	for k in 5:
		WorldProps.part(b, WorldProps.mesh("gg_letters%d" % (k % 3), func() -> Mesh: return MeshKit.round_box(Vector3([0.16, 0.10, 0.21][k % 3], 0.035, 0.01), 0.004)), K.mat("dark"), n + Basis(Vector3.UP, -0.25) * Vector3(-0.34 + k * 0.17, 1.45 + 0.05 * (k * 0.17 - 0.34), 0.10), Vector3(1.0, 1.8, 1.0), Vector3(0, -0.25, 0.05))
	WorldProps.plaque(b, n + Vector3(0, 1.1, 0.3), "Read the notice", "BRIDGE DOWN\n\nAwaiting repairs.", 2.2)
	# and a basket on a rope, for things that need to go down in a hurry
	_turn = WorldSway.new()
	_turn.position = Vector3(1.75, 1.95, 0.75)
	_turn.amount = 0.09
	_turn.rate = 1.2
	add_child(_turn)
	WorldProps.part(_turn, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.75, 0)]), [0.014, 0.014], 4), WorldProps.mat("rope"))
	WorldProps.part(_turn, WorldProps.mesh("gg_pot", func() -> Mesh: return C.lathe([[0.0, 0.02], [0.0, 0.15], [0.24, 0.19], [0.26, 0.19], [0.24, 0.17], [0.05, 0.13], [0.05, 0.02]], 12)), K.mat("red"), Vector3(0, -1.0, 0))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(1.05, 1.55, 0.35), Vector3(1.4, 1.98, 0.6), Vector3(1.8, 1.98, 0.78)]), [0.05, 0.045, 0.035], 6), K.mat("rust"))
	WorldProps.bake(b)


func _physics_process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or ember.frozen or _going:
		return
	if _shut and GameState.has_item("phoenix_plume"):
		var old := get_node("Door")
		remove_child(old)
		old.queue_free()
		_door(false)
	var l: Vector3 = to_local(ember.global_position)
	if absf(l.x) > 1.0 or l.z > 0.75 or l.z < -1.5 or absf(l.y) > 1.8:
		return
	if _shut:
		return
	_going = true
	get_tree().call_group("main", "goto", "gorge")
