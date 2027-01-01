class_name Chest
extends StaticBody3D
## A treasure chest that grants an item once and stays open afterwards.
## It is a real box: four boards and a floor around a dark, lined hollow, with an arched lid that swings
## back on its hinge. No two faces share a plane, so nothing flickers.

signal opened

const W := 1.1
const H := 0.55
const D := 0.7
const T := 0.07          # board thickness
const OPEN_ANGLE := -1.9

static var _lid_mesh: ArrayMesh
static var _lining_mesh: ArrayMesh
static var _strap_mesh: ArrayMesh

var item: String
var text: String
var taken := false      # opened and emptied, now or on an earlier visit
var _lid: Node3D
var _inter: Interactable


func _init(p_item: String, p_text: String) -> void:
	item = p_item
	text = p_text
	var wood := Mats.toon(Color(0.45, 0.24, 0.12), {"outline": 0.012, "grain": 0.35, "grain_scale": 7.0})
	var gold := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.3, 0.15, 0.0), "outline": 0.012})
	# the box: front and back boards run the full width, the end boards sit between them, a touch lower and
	# a touch inset, and the floor is tucked inside all four
	for sz: float in [-1.0, 1.0]:
		_m(self, MeshKit.round_box(Vector3(W, H, T), 0.02, 0.01, 3), wood, Vector3(0, H * 0.5, sz * (D - T) * 0.5))
	for sx: float in [-1.0, 1.0]:
		_m(self, MeshKit.round_box(Vector3(T, H - 0.005, D - 0.02), 0.02, 0.01, 5), wood, Vector3(sx * (W * 0.5 - T * 0.5 - 0.012), (H - 0.005) * 0.5, 0))
	_m(self, MeshKit.round_box(Vector3(W - 0.1, 0.05, D - 0.1), 0.015), wood, Vector3(0, 0.045, 0))
	# the hollow is lined with something dark that drinks the light
	if _lining_mesh == null:
		_lining_mesh = _lining()
		_lid_mesh = _arch()
		var pts := PackedVector3Array()
		var radii: Array = []
		for i in 11:
			var a: float = PI * i / 10.0
			pts.append(Vector3(0, -0.004 + sin(a) * 0.274, D * 0.5 - cos(a) * 0.374))
			radii.append(Vector2(0.045, 0.012))
		_strap_mesh = MeshKit.tube(pts, radii, 6, Vector3.RIGHT)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.vertex_color_use_as_albedo = true
	dark.vertex_color_is_srgb = true
	_m(self, _lining_mesh, dark, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a gilt band under the rim, and the lock plate
	for sz: float in [-1.0, 1.0]:
		_m(self, MeshKit.round_box(Vector3(W + 0.05, 0.07, 0.025), 0.01), gold, Vector3(0, 0.44, sz * (D * 0.5 + 0.0075)))
	for sx: float in [-1.0, 1.0]:
		_m(self, MeshKit.round_box(Vector3(0.025, 0.07, D + 0.02), 0.01), gold, Vector3(sx * (W * 0.5 + 0.003), 0.44, 0))
	_m(self, MeshKit.round_box(Vector3(0.17, 0.2, 0.03), 0.012), gold, Vector3(0, 0.42, D * 0.5 + 0.016))
	# the lid hangs from the back edge
	_lid = Node3D.new()
	_lid.position = Vector3(0, H, -D * 0.5)
	add_child(_lid)
	_m(_lid, _lid_mesh, wood, Vector3.ZERO)
	for sx: float in [-0.36, 0.36]:
		_m(_lid, _strap_mesh, gold, Vector3(sx, 0, 0))
	_m(_lid, MeshKit.gem(6, 0.5, 0.6, 0.6, 0.1), Mats.toon(Color(1.0, 0.55, 0.1), {"emission": Color(1.6, 0.6, 0.05), "outline": 0.004}), Vector3(0, 0.05, 0.725)).scale = Vector3(0.12, 0.12, 0.05)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(W, 0.8, D)
	cs.shape = sh
	cs.position.y = 0.4
	add_child(cs)
	_inter = Interactable.new("Open the chest", 2.4, open)
	_inter.position = Vector3(0, 0.6, 0.6)
	add_child(_inter)
	if item != "" and GameState.has_item(item):
		set_opened()


func _m(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## Adds a triangle wound so that it faces `out`.
static func _tri(idx: PackedInt32Array, verts: PackedVector3Array, a: int, b: int, c: int, out: Vector3) -> void:
	if (verts[c] - verts[a]).cross(verts[b] - verts[a]).dot(out) < 0.0:
		idx.append_array(PackedInt32Array([a, c, b]))
	else:
		idx.append_array(PackedInt32Array([a, b, c]))


## The inside of the box: five faces looking inward, a hair inside the boards, darkest at the bottom.
static func _lining() -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var hx: float = W * 0.5 - T - 0.025
	var hz: float = D * 0.5 - T - 0.012
	var y0 := 0.085
	var y1: float = H - 0.015
	var top := Color(0.085, 0.05, 0.035)
	var deep := Color(0.012, 0.008, 0.008)
	var corners: Array[Vector2] = [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]
	for k in 4:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		var inward := Vector3(-(a.x + b.x), 0, -(a.y + b.y)).normalized()
		var base: int = verts.size()
		# a lip at the top runs out into the boards, so no gap shows between lining and wood
		var lip_a := Vector3(a.x + signf(a.x) * 0.03, y1, a.y + signf(a.y) * 0.03)
		var lip_b := Vector3(b.x + signf(b.x) * 0.03, y1, b.y + signf(b.y) * 0.03)
		for v: Vector3 in [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), lip_a, lip_b]:
			verts.append(v)
			uvs.append(Vector2(v.x, v.y))
			cols.append(deep if v.y < 0.2 else top)
		_tri(idx, verts, base, base + 1, base + 2, inward)
		_tri(idx, verts, base + 1, base + 3, base + 2, inward)
		_tri(idx, verts, base + 2, base + 3, base + 4, Vector3.UP)
		_tri(idx, verts, base + 3, base + 5, base + 4, Vector3.UP)
	var fb: int = verts.size()
	for c: Vector2 in corners:
		verts.append(Vector3(c.x, y0, c.y))
		uvs.append(c)
		cols.append(deep)
	_tri(idx, verts, fb, fb + 1, fb + 2, Vector3.UP)
	_tri(idx, verts, fb, fb + 2, fb + 3, Vector3.UP)
	return MeshKit.build(verts, uvs, idx, cols)


## The lid: an arched shell with a board closing each end. Origin on the hinge, the arch runs toward +Z.
## It is a little wider and deeper than the box and sits a few millimetres over the rim.
static func _arch() -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var n := 12
	var base := -0.004
	var mid: float = D * 0.5
	var xo: float = W * 0.5 + 0.012        # outer half-length
	var xi: float = xo - 0.06              # inside face of the end boards
	var ro := Vector2(0.372, 0.272)        # outer half-depth, height
	var ri := Vector2(0.30, 0.205)
	var shade := Color(0.34, 0.30, 0.28)   # the underside, out of the light
	# outer skin
	var o0: int = verts.size()
	for i in n + 1:
		var a: float = PI * i / n
		for x: float in [-xo, xo]:
			verts.append(Vector3(x, base + sin(a) * ro.y, mid - cos(a) * ro.x))
			uvs.append(Vector2(x, float(i) / n))
			cols.append(Color.WHITE)
	for i in n:
		var a2: float = PI * (i + 0.5) / n
		var out := Vector3(0, sin(a2), -cos(a2))
		_tri(idx, verts, o0 + i * 2, o0 + i * 2 + 1, o0 + i * 2 + 2, out)
		_tri(idx, verts, o0 + i * 2 + 1, o0 + i * 2 + 3, o0 + i * 2 + 2, out)
	# inner skin
	var i0: int = verts.size()
	for i in n + 1:
		var a: float = PI * i / n
		for x: float in [-xi, xi]:
			verts.append(Vector3(x, base + sin(a) * ri.y, mid - cos(a) * ri.x))
			uvs.append(Vector2(x, float(i) / n))
			cols.append(shade)
	for i in n:
		var a2: float = PI * (i + 0.5) / n
		var inw := Vector3(0, -sin(a2), cos(a2))
		_tri(idx, verts, i0 + i * 2, i0 + i * 2 + 1, i0 + i * 2 + 2, inw)
		_tri(idx, verts, i0 + i * 2 + 1, i0 + i * 2 + 3, i0 + i * 2 + 2, inw)
	# the two edges it rests on (back and front), and the underside of each end board
	for e: Array in [[mid - ro.x, mid - ri.x, -xo, xo], [mid + ri.x, mid + ro.x, -xo, xo], [mid - ri.x, mid + ri.x, -xo, -xi], [mid - ri.x, mid + ri.x, xi, xo]]:
		var b0: int = verts.size()
		for q: Vector2 in [Vector2(e[2], e[0]), Vector2(e[3], e[0]), Vector2(e[2], e[1]), Vector2(e[3], e[1])]:
			verts.append(Vector3(q.x, base, q.y))
			uvs.append(q)
			cols.append(Color(0.7, 0.66, 0.62))
		_tri(idx, verts, b0, b0 + 1, b0 + 2, Vector3.DOWN)
		_tri(idx, verts, b0 + 1, b0 + 3, b0 + 2, Vector3.DOWN)
	# end boards: the outside face follows the outer arch, the inside face the inner one
	for side: Array in [[-xo, ro, Vector3.LEFT, Color.WHITE], [xo, ro, Vector3.RIGHT, Color.WHITE], [-xi, ri, Vector3.RIGHT, shade], [xi, ri, Vector3.LEFT, shade]]:
		var r: Vector2 = side[1]
		var c0: int = verts.size()
		verts.append(Vector3(side[0], base, mid))
		uvs.append(Vector2(0.5, 0.0))
		cols.append(side[3])
		for i in n + 1:
			var a: float = PI * i / n
			verts.append(Vector3(side[0], base + sin(a) * r.y, mid - cos(a) * r.x))
			uvs.append(Vector2(float(i) / n, 1.0))
			cols.append(side[3])
		for i in n:
			_tri(idx, verts, c0, c0 + 1 + i, c0 + 2 + i, side[2])
	return MeshKit.build(verts, uvs, idx, cols)


## Shows the chest as it was left on an earlier visit: open and empty. Gives nothing, says nothing.
func set_opened() -> void:
	taken = true
	_inter.enabled = false
	_lid.rotation.x = OPEN_ANGLE


func open() -> void:
	if taken:
		return
	taken = true
	_inter.enabled = false
	create_tween().tween_property(_lid, "rotation:x", OPEN_ANGLE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_glow()
	if item != "":
		GameState.give_item(item)
	else:
		Sfx.play("pickup", -6.0, 0.8)
	GameState.found(text)          # (a short popup, not read out; "" shows nothing, for a chest whose gift has its own)
	opened.emit()


## Light spills out of the hollow as the lid goes up, then dies away.
func _glow() -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.78, 0.35)
	light.light_energy = 0.0
	light.omni_range = 3.5
	light.position = Vector3(0, 0.45, 0)
	add_child(light)
	var tw := create_tween()
	tw.tween_property(light, "light_energy", 2.6, 0.35)
	tw.tween_property(light, "light_energy", 0.0, 1.6)
	tw.tween_callback(light.queue_free)
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.amount = 18
	sparks.lifetime = 1.1
	sparks.explosiveness = 0.75
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(0.38, 0.05, 0.2)
	sparks.direction = Vector3.UP
	sparks.spread = 18.0
	sparks.initial_velocity_min = 1.0
	sparks.initial_velocity_max = 2.4
	sparks.gravity = Vector3(0, -1.2, 0)
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.0
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color(1.0, 0.85, 0.4)
	sm.emission_enabled = true
	sm.emission = Color(1.0, 0.7, 0.2)
	sm.emission_energy_multiplier = 2.0
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = sm
	sparks.mesh = q
	sparks.position = Vector3(0, 0.4, 0)
	add_child(sparks)
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)
