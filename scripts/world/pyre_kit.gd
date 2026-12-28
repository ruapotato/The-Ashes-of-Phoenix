class_name PyreKit
extends RefCounted
## What Mount Pyre and Cinderford are built from: dark lava and drystone, old timber, rust, slate, ice and smoke.

const L := preload("res://scripts/world/pyre_land.gd")

static var _mats: Dictionary = {}


static func mat(id: String) -> ShaderMaterial:
	if _mats.has(id):
		return _mats[id]
	var m: ShaderMaterial
	match id:
		"rock":
			m = _rock({"loose": 1.0}, 0.02)
		"rock_plain":
			m = _rock({"loose": 1.0})
		"rock_red":
			m = _rock({"loose": 1.0, "tint": Color(1.0, 0.84, 0.78)}, 0.02)
		"coals_black":
			m = _rock({"loose": 1.0, "tint": Color(0.42, 0.38, 0.40)})
		"mine":
			m = _rock({"loose": 1.0, "tint": Color(0.82, 0.92, 1.0)})
		"wall":
			m = KeepKit._stone({"stone_a": Color(0.50, 0.44, 0.42), "stone_b": Color(0.33, 0.28, 0.285), "soot": 0.16, "melt": 0.0, "ember": 0.0, "lichen_amount": 0.45, "course": 0.34})
		"wall_warm":
			m = KeepKit._stone({"stone_a": Color(0.60, 0.46, 0.38), "stone_b": Color(0.42, 0.31, 0.28), "soot": 0.14, "melt": 0.0, "ember": 0.0, "lichen_amount": 0.35, "course": 0.34})
		"wall_pale":
			m = KeepKit._stone({"stone_a": Color(0.72, 0.65, 0.57), "stone_b": Color(0.55, 0.49, 0.45), "soot": 0.14, "melt": 0.0, "ember": 0.0, "lichen_amount": 0.4, "course": 0.38})
		"block":
			m = KeepKit._stone({"stone_a": Color(0.50, 0.44, 0.42), "stone_b": Color(0.34, 0.29, 0.295), "soot": 0.2, "melt": 0.0, "ember": 0.0, "lichen_amount": 0.35, "by_world": 1.0, "course": 0.42}, 0.014)
		"flag":
			m = KeepKit._stone({"stone_a": Color(0.55, 0.49, 0.46), "stone_b": Color(0.41, 0.36, 0.36), "soot": 0.12, "melt": 0.0, "ember": 0.0, "lichen_amount": 0.2, "by_world": 1.0, "course": 0.8})
		"slab":
			m = KeepKit._stone({"stone_a": Color(0.52, 0.47, 0.45), "stone_b": Color(0.36, 0.32, 0.33), "soot": 0.16, "melt": 0.0, "ember": 0.0, "lichen_amount": 0.3, "course": 0.0}, 0.012)
		"pale_slab":
			m = KeepKit._stone({"stone_a": Color(0.74, 0.68, 0.60), "stone_b": Color(0.60, 0.55, 0.50), "soot": 0.10, "melt": 0.0, "ember": 0.0, "lichen_amount": 0.4, "course": 0.0}, 0.012)
		"slate":
			m = Mats.toon(Color(0.33, 0.35, 0.41), {"kind": "roof", "color2": Color(0.22, 0.22, 0.28), "gradient": 1.0, "outline": 0.022, "tile_size": 0.42, "grain": 0.4, "grain_scale": 3.0})
		"slate_red":
			m = Mats.toon(Color(0.50, 0.27, 0.22), {"kind": "roof", "color2": Color(0.32, 0.16, 0.16), "gradient": 1.0, "outline": 0.022, "tile_size": 0.42, "grain": 0.4, "grain_scale": 3.0})
		"slate_green":
			m = Mats.toon(Color(0.36, 0.41, 0.36), {"kind": "roof", "color2": Color(0.21, 0.26, 0.25), "gradient": 1.0, "outline": 0.022, "tile_size": 0.42, "grain": 0.4, "grain_scale": 3.0})
		"timber":
			m = Mats.toon(Color(0.36, 0.255, 0.18), {"kind": "wood", "outline": 0.014, "grain": 0.45, "grain_scale": 5.0})
		"grey_timber":
			m = Mats.toon(Color(0.47, 0.42, 0.375), {"kind": "wood", "outline": 0.012, "grain": 0.45, "grain_scale": 5.0})
		"new_timber":
			m = Mats.toon(Color(0.72, 0.52, 0.30), {"kind": "wood", "outline": 0.012, "grain": 0.35, "grain_scale": 6.0})
		"rust":
			m = Mats.toon(Color(0.44, 0.235, 0.155), {"kind": "metal", "outline": 0.010, "grain": 0.5, "grain_scale": 4.0, "spec": 0.15})
		"red_paint":
			m = Mats.toon(Color(0.62, 0.17, 0.12), {"kind": "paint", "outline": 0.012, "grain": 0.45, "grain_scale": 4.0})
		"iron":
			m = Mats.toon(Color(0.24, 0.225, 0.245), {"kind": "metal", "outline": 0.010, "grain": 0.35, "grain_scale": 5.0, "spec": 0.5})
		"iron_dull":
			m = Mats.toon(Color(0.20, 0.185, 0.205), {"kind": "metal", "outline": 0.012, "grain": 0.4, "grain_scale": 3.0, "rim": 0.1})
		"brass":
			m = Mats.toon(Color(0.82, 0.60, 0.26), {"kind": "metal", "outline": 0.008, "spec": 0.8, "grain": 0.25, "grain_scale": 5.0})
		"ice":
			m = Mats.toon(Color(0.72, 0.86, 0.95), {"color2": Color(0.90, 0.97, 1.0), "gradient": 1.0, "outline": 0.008, "outline_color": Color(0.30, 0.46, 0.60), "spec": 0.9, "rim": 0.8, "rim_color": Color(0.8, 0.95, 1.0), "emission": Color(0.05, 0.09, 0.12), "grain": 0.2, "grain_scale": 3.0})
		"pine":
			m = Mats.toon(Color(0.125, 0.215, 0.165), {"color2": Color(0.26, 0.36, 0.21), "gradient": 1.0, "outline": 0.03, "outline_color": Color(0.03, 0.06, 0.05), "rim": 0.2, "shade_soft": 0.15, "grain": 0.5, "grain_scale": 1.6, "double_sided": true})
		"bark":
			m = Mats.toon(Color(0.29, 0.205, 0.165), {"kind": "bark", "outline": 0.02, "grain": 0.5, "grain_scale": 3.0})
		"dead":
			m = Mats.toon(Color(0.21, 0.175, 0.175), {"kind": "bark", "color2": Color(0.40, 0.355, 0.34), "gradient": 1.0, "outline": 0.012, "grain": 0.5, "grain_scale": 3.0})
		"heather":
			m = Mats.toon(Color(0.24, 0.23, 0.13), {"color2": Color(0.58, 0.30, 0.40), "gradient": 1.0, "outline": 0.0, "double_sided": true, "shade_soft": 0.3})
		"leek":
			m = Mats.toon(Color(0.86, 0.90, 0.76), {"color2": Color(0.24, 0.46, 0.22), "gradient": 1.0, "outline": 0.006, "double_sided": true})
		"dark":
			m = Mats.toon(Color(0.035, 0.028, 0.034), {"outline": 0.0, "rim": 0.0})
		"soil":
			m = Mats.toon(Color(0.22, 0.15, 0.115), {"kind": "earth", "outline": 0.0, "grain": 0.5, "grain_scale": 6.0})
		"glow":
			m = Mats.toon(Color(1.0, 0.42, 0.08), {"emission": Color(2.4, 0.72, 0.08), "outline": 0.0, "grain": 0.5, "grain_scale": 2.0})
		"window":
			m = Mats.toon(Color(1.0, 0.80, 0.45), {"emission": Color(0.75, 0.45, 0.16), "outline": 0.0, "grain": 0.3, "grain_scale": 5.0})
		"chalk":
			m = Mats.toon(Color(0.88, 0.86, 0.80), {"outline": 0.0, "emission": Color(0.10, 0.10, 0.09)})
		_:
			m = WorldProps.mat(id)
	_mats[id] = m
	return m


static func _rock(opts: Dictionary, outline: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pyre_ground.gdshader")
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	if outline > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://shaders/outline.gdshader")
		o.set_shader_parameter("width", outline)
		o.set_shader_parameter("color", Color(0.08, 0.05, 0.06))
		m.next_pass = o
	return m


static func rnd(k: float) -> float:
	return fposmod(sin(k * 12.9898 + 4.1) * 43758.5453, 1.0)


# ---------------------------------------------------------------- rock

static func _stone_mesh(k: int) -> Mesh:
	return WorldProps.mesh("py_stone%d" % (k % 6), func() -> Mesh: return CanyonKit.weathered(MeshKit.round_box(Vector3(2.0, 1.5, 1.7), 0.42, 0.34, 50 + k % 6), 0.24, Vector3(k % 6 * 7.0, 0, 0), 2.2))


## A boulder, sat a little into the ground.
static func boulder(area: Node3D, p: Vector3, s: float, material: String = "rock", solid: bool = true) -> void:
	var b := WorldProps.body(area, p, p.x * 3.0 + p.z)
	var tilt := Vector3(rnd(p.x) * 0.5 - 0.25, 0, rnd(p.z) * 0.5 - 0.25)
	WorldProps.part(b, _stone_mesh(int(absf(p.x * 7.0 + p.z * 3.0))), mat(material), Vector3(0, s * 0.42, 0), Vector3(s, s * 0.9, s), tilt)
	if solid:
		WorldProps.collider(b, Vector3(1.75, 1.3, 1.5) * s, Vector3(0, s * 0.40, 0), tilt)


## A spike or a stump of old lava: columns leaning together, broken off at different heights.
static func crag(area: Node3D, p: Vector3, h: float, r: float, solid: bool = true, material: String = "rock_plain") -> void:
	var b := WorldProps.body(area, p - Vector3(0, 1.2, 0), p.x)
	var n: int = 5 + int(r * 2.0)
	for i in n:
		var a: float = i * 2.4 + p.z
		var f: float = sqrt(float(i) / n)
		var o := Vector3(cos(a), 0, sin(a)) * r * f * 0.8
		var tall: float = (h + 1.2) * (1.0 - f * 0.62) * (0.82 + 0.3 * rnd(i * 3.0 + p.x))
		var w: float = r * lerpf(0.50, 0.34, f)
		var lean: Vector3 = -o * 0.16 + Vector3(rnd(i + p.x) - 0.5, 0, rnd(i + p.z) - 0.5) * r * 0.25
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([o, o + lean * 0.5 + Vector3(0, tall * 0.55, 0), o + lean + Vector3(0, tall * 0.96, 0), o + lean + Vector3(0.05, tall, 0.04)]), [w * 1.18, w, w * 0.86, w * 0.5], 6), mat(material))
	if solid:
		WorldProps.cyl(b, r * 0.86, (h + 1.2) * 0.72)


# ---------------------------------------------------------------- timber and iron

static func beam(parent: Node3D, a: Vector3, b: Vector3, r: float = 0.12, material: String = "timber", solid: bool = false) -> void:
	WorldProps.part(parent, MeshKit.tube(PackedVector3Array([a, a.lerp(b, 0.5), b]), [Vector2(r, r * 0.86), Vector2(r * 0.94, r * 0.8), Vector2(r, r * 0.86)], 6), mat(material))
	if solid:
		Outdoor.limb_collider(parent, a, b, r)


## A squared baulk from a to b.
static func baulk(parent: Node3D, a: Vector3, b: Vector3, wide: float, tall: float, material: String = "timber", solid: bool = false) -> void:
	var d: Vector3 = b - a
	var yaw: float = atan2(d.x, d.z)
	var pitch: float = -atan2(d.y, Vector2(d.x, d.z).length())
	WorldProps.box(parent, Vector3(wide, tall, d.length()), (a + b) * 0.5, mat(material), Vector3(pitch, yaw, 0), solid, 0.03)


static func rope(parent: Node3D, a: Vector3, b: Vector3, sag: float = 0.0, r: float = 0.025, material: String = "iron") -> MeshInstance3D:
	var pts := PackedVector3Array()
	var radii: Array = []
	for i in 9:
		var f: float = i / 8.0
		pts.append(a.lerp(b, f) - Vector3(0, sin(f * PI) * sag, 0))
		radii.append(r)
	var mi := WorldProps.part(parent, MeshKit.tube(pts, radii, 5), mat(material))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Planks laid side by side from a to b, each a little its own way.
static func planking(parent: Node3D, a: Vector3, b: Vector3, wide: float, material: String = "grey_timber", solid: bool = true) -> void:
	var d: Vector3 = b - a
	var flat := Vector3(d.x, 0, d.z)
	var yaw: float = atan2(d.x, d.z)
	var pitch: float = -atan2(d.y, flat.length())
	var n: int = maxi(1, int(flat.length() / 0.36))
	for i in n:
		var p: Vector3 = a.lerp(b, (i + 0.5) / n)
		var w: float = wide + (rnd(i * 3.0 + a.x) - 0.5) * 0.24
		WorldProps.box(parent, Vector3(w, 0.10, d.length() / n * 0.94), p - Vector3(0, 0.05, 0), mat(material if i % 5 != 2 else "timber"), Vector3(pitch, yaw + (rnd(i * 5.0) - 0.5) * 0.05, (rnd(i * 7.0) - 0.5) * 0.02), false, 0.03)
	if solid:
		WorldProps.collider(parent, Vector3(wide, 0.24, d.length() + 0.1), (a + b) * 0.5 - Vector3(0, 0.12, 0), Vector3(pitch, yaw, 0))


## Rails on sleepers along points in the world.
static func track(area: Node3D, pts: PackedVector3Array) -> void:
	var b := WorldProps.body(area, Vector3.ZERO)
	var rails: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var fat: Array = []
	for i in pts.size():
		var d: Vector3 = pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]
		d.y = 0
		d = d.normalized()
		var side := Vector3(-d.z, 0, d.x)
		rails[0].append(pts[i] + side * 0.42 + Vector3(0, 0.13, 0))
		rails[1].append(pts[i] - side * 0.42 + Vector3(0, 0.13, 0))
		fat.append(Vector2(0.035, 0.045))
		WorldProps.box(b, Vector3(1.3 + rnd(i * 3.0) * 0.2, 0.11, 0.2), pts[i] + Vector3(0, 0.035, 0), mat("timber"), Vector3(0, atan2(d.x, d.z) + (rnd(i * 9.0) - 0.5) * 0.1, 0), false)
	for r in rails:
		WorldProps.part(b, MeshKit.tube(r, fat, 5), mat("rust"))


## A tub for ore. full: heaped with it.
static func tub(area: Node3D, p: Vector3, yaw: float, full: bool = true, tilt: float = 0.0) -> StaticBody3D:
	var b := WorldProps.body(area, p, yaw)
	b.rotation.z = tilt
	var shell: Mesh = WorldProps.mesh("py_tub", func() -> Mesh: return CanyonKit.lathe([[0.42, 0.02], [0.42, 0.44], [0.56, 0.56], [1.12, 0.70], [1.18, 0.73], [1.18, 0.66], [0.62, 0.50]], 8))
	WorldProps.part(b, shell, mat("rust"), Vector3.ZERO, Vector3(0.92, 1, 1.25), Vector3(0, 0, 0))
	for z: float in [-0.42, 0.42]:
		beam(b, Vector3(-0.5, 0.24, z), Vector3(0.5, 0.24, z), 0.04, "iron")
		for sx: float in [-1.0, 1.0]:
			WorldProps.part(b, WorldProps.mesh("py_tubwheel", func() -> Mesh: return MeshKit.column([[-0.05, 0.20, 0.20], [-0.03, 0.23, 0.23], [0.03, 0.23, 0.23], [0.05, 0.20, 0.20]], 14)), mat("iron"), Vector3(sx * 0.44, 0.24, z), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	WorldProps.box(b, Vector3(0.5, 0.14, 1.5), Vector3(0, 0.38, 0), mat("iron"), Vector3.ZERO, false)
	if full:
		for k in 9:
			var a: float = k * 2.4
			WorldProps.part(b, _stone_mesh(k), mat("rock_red" if k % 3 == 0 else "rock_plain"), Vector3(cos(a) * 0.32 * sqrt(k / 9.0), 1.12 + 0.14 * (1.0 - k / 9.0), sin(a) * 0.5 * sqrt(k / 9.0)), Vector3.ONE * (0.17 + 0.05 * rnd(k)), Vector3(k, a, 0))
	WorldProps.collider(b, Vector3(1.2, 1.2, 1.7), Vector3(0, 0.6, 0))
	return b


## A miner's lamp on an iron crook, lit at dusk (or always, `burning`).
static func lamp(area: Outdoor, x: float, z: float, yaw: float = 0.0, y: float = INF) -> void:
	var p := L.ground(x, z)
	if y != INF:
		p.y = y
	var b := WorldProps.body(area, p, yaw)
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0.02, 1.2, 0), Vector3(0, 2.3, 0), Vector3(0.12, 2.62, 0), Vector3(0.38, 2.66, 0), Vector3(0.52, 2.5, 0)]), [0.06, 0.05, 0.045, 0.04, 0.035, 0.03], 7), mat("iron"))
	WorldProps.part(b, MeshKit.column([[0.0, 0.17, 0.17], [0.14, 0.11, 0.11], [0.2, 0.06, 0.06]], 9), mat("block"))
	var at := Vector3(0.52, 2.16, 0)
	WorldProps.part(b, WorldProps.mesh("py_lamp", func() -> Mesh: return CanyonKit.lathe([[-0.17, 0.02], [-0.17, 0.12], [-0.12, 0.125], [-0.12, 0.09]], 10)), mat("brass"), at)
	WorldProps.part(b, WorldProps.mesh("py_lamptop", func() -> Mesh: return MeshKit.column([[0.12, 0.13, 0.13], [0.16, 0.12, 0.12], [0.27, 0.04, 0.04], [0.34, 0.02, 0.02]], 10)), mat("brass"), at)
	for k in 4:
		var a: float = TAU * k / 4.0 + 0.4
		beam(b, at + Vector3(cos(a) * 0.105, -0.13, sin(a) * 0.105), at + Vector3(cos(a) * 0.105, 0.13, sin(a) * 0.105), 0.010, "brass")
	var glass := Mats.toon(Color(1.0, 0.66, 0.26), {"emission": Color(0.7, 0.3, 0.05), "outline": 0.0})
	WorldProps.part(b, WorldProps.mesh("py_lampglass", func() -> Mesh: return MeshKit.column([[-0.12, 0.075, 0.075], [-0.02, 0.09, 0.09], [0.12, 0.06, 0.06]], 9)), glass, at)
	WorldProps.cyl(b, 0.09, 2.3)
	area.lamp_light(b, at + Vector3(0, -0.05, 0), glass, 8.5)


## Motes that are not drawn until they are wanted. (Particles that have never been started show as a black dot.)
static func wake(p: CPUParticles3D, on: bool) -> void:
	if on:
		p.visible = true
	if p.emitting != on:
		p.emitting = on


static func motes(col: Color, amount: int, speed: float, size: float, life: float) -> CPUParticles3D:
	var p: CPUParticles3D = FoeKit.motes(col, amount, speed, size, life)
	(p.mesh as QuadMesh).material = soft()
	p.visible = false
	return p


static var _soft: StandardMaterial3D

## A puff with no edge to it. (Plain billboards, not particle ones: those show particles not yet born as a black dot.)
static func soft() -> StandardMaterial3D:
	if _soft == null:
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 0.95))
		for e: Array in [[0.25, 0.72], [0.5, 0.36], [0.75, 0.10]]:
			ramp.add_point(e[0], Color(1, 1, 1, e[1]))
		ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
		var tex := GradientTexture2D.new()
		tex.gradient = ramp
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 64
		tex.height = 64
		_soft = StandardMaterial3D.new()
		_soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_soft.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_soft.billboard_keep_scale = true
		_soft.vertex_color_use_as_albedo = true
		_soft.albedo_texture = tex
	return _soft


## Smoke (or steam) going up from a point.
static func smoke(parent: Node3D, at: Vector3, size: float, col: Color, rise: float = 1.3, amount: int = 14, life: float = 6.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.local_coords = true
	p.direction = Vector3(0.25, 1, 0.05)
	p.spread = 7.0
	p.initial_velocity_min = rise * 0.8
	p.initial_velocity_max = rise * 1.2
	p.gravity = Vector3(0.10, 0.03, 0.0)
	p.angular_velocity_min = -12.0
	p.angular_velocity_max = 12.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var c := Curve.new()
	c.add_point(Vector2(0, 0.22))
	c.add_point(Vector2(0.35, 0.6))
	c.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.0))
	g.add_point(0.10, Color(col, col.a))
	g.add_point(0.5, Color(col.lightened(0.12), col.a * 0.55))
	g.set_color(g.get_point_count() - 1, Color(col.lightened(0.2), 0.0))
	p.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = soft()
	p.mesh = q
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 170.0
	parent.add_child(p)
	return p


# ---------------------------------------------------------------- what grows

static func pine_mesh(v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 90 + v
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var tiers: int = 6 + v % 2
	for t in tiers:
		var f: float = float(t) / (tiers - 1)
		var y: float = lerpf(0.20, 0.86, f)
		var wide: float = lerpf(0.235, 0.05, pow(f, 0.85)) * r.randf_range(0.88, 1.1)
		var n := 16
		var base: int = verts.size()
		var lean := Vector3(r.randf_range(-0.02, 0.02), 0, r.randf_range(-0.02, 0.02))
		verts.append(lean + Vector3(0, y + lerpf(0.17, 0.14, f), 0))
		uvs.append(Vector2(0.5, 0.15))
		for k in n:
			var a: float = TAU * (k + r.randf_range(-0.25, 0.25)) / n + t
			var o: float = wide * (1.0 if k % 2 == 0 else 0.58) * r.randf_range(0.85, 1.12)
			verts.append(lean + Vector3(cos(a) * o, y - (0.035 if k % 2 == 0 else -0.012) * (1.3 - f), sin(a) * o))
			uvs.append(Vector2(0.5, 1.0 if k % 2 == 0 else 0.45))
		verts.append(lean + Vector3(0, y + 0.05, 0))
		uvs.append(Vector2(0.5, 0.0))
		for k2 in n:
			idx.append_array(PackedInt32Array([base, base + 1 + k2, base + 1 + (k2 + 1) % n, base + n + 1, base + 1 + (k2 + 1) % n, base + 1 + k2]))
	return MeshKit.build(verts, uvs, idx)


static func snag_mesh(v: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 40 + v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(MeshKit.tube(PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0.02, 0.4, 0.01), Vector3(-0.02, 0.75, 0.02), Vector3(0.05, 1.0, 0)]), [0.055, 0.040, 0.026, 0.004], 6), 0, Transform3D.IDENTITY)
	for k in 8:
		var y: float = r.randf_range(0.25, 0.88)
		var a: float = k * 2.4 + v
		var ln: float = (1.05 - y) * r.randf_range(0.22, 0.42)
		var o := Vector3(cos(a), 0, sin(a))
		st.append_from(MeshKit.tube(PackedVector3Array([Vector3(0, y, 0), o * ln * 0.6 + Vector3(0, y + 0.02, 0), o * ln + Vector3(0, y + r.randf_range(-0.05, 0.10), 0)]), [0.017, 0.011, 0.002], 4), 0, Transform3D.IDENTITY)
	return st.commit()


# ---------------------------------------------------------------- houses

## Two pitches of slate with some thickness to them, sagging a little along the ridge, open at the gable ends. Ridge along X,
## eaves at y = 0.
static func gable_roof(length: float, half: float, rise: float) -> ArrayMesh:
	var sh := KeepKit.Sheet.new()
	var n := 6
	var m := 4
	var at := func(f: float, g: float, side: float) -> Vector3:      # f along, g 0 eave .. 1 ridge
		var sag: float = sin(f * PI) * rise * 0.07 * (0.3 + 0.7 * g) + sin(g * PI) * 0.06
		return Vector3((f - 0.5) * length, rise * g - sag, side * half * (1.0 - g) * (1.0 + absf(f - 0.5) * 0.05))
	for side: float in [1.0, -1.0]:
		var out := Vector3(0, half, side * rise).normalized()
		var down := out * 0.13
		for i in n:
			var f0: float = float(i) / n
			var f1: float = float(i + 1) / n
			for j in m:
				var g0: float = float(j) / m
				var g1: float = float(j + 1) / m
				var a: Vector3 = at.call(f0, g0, side)
				var b: Vector3 = at.call(f1, g0, side)
				var c: Vector3 = at.call(f1, g1, side)
				var d: Vector3 = at.call(f0, g1, side)
				sh.quad(a, b, c, d, out, out, Vector2(f0, g0), Vector2(f1, g1))
				sh.quad(a - down, b - down, c - down, d - down, -out, -out, Vector2(f0, 0.9), Vector2(f1, 1.0))
				if j == 0:
					sh.quad(a - down, b - down, b, a, Vector3(0, 0, side), Vector3(0, 0, side), Vector2(f0, 0.9), Vector2(f1, 1.0))
	return sh.mesh()


## A cottage of dark drystone, its gable ends built up into the roof, nothing about it quite straight. The door is on
## local +Z (`w` along X, `d` along Z). opts: wall, roof (materials), high (eaves), jetty (a timbered upper floor), porch,
## stilts (how far posts go down under the back), door ("" = none), windows, chimney (-1, 1 or 0), sign.
## Returns its body; the smoke pots are in meta "pots".
static func cottage(area: Node3D, at: Vector3, yaw: float, w: float, d: float, opts: Dictionary = {}) -> Node3D:
	var hold := Node3D.new()
	hold.position = at
	hold.rotation.y = yaw
	area.add_child(hold)
	var seed_: float = at.x * 0.7 + at.z
	var wall: Material = mat(opts.get("wall", "wall"))
	var high: float = opts.get("high", 2.7)
	var ridge: float = d * float(opts.get("pitch", 0.52))
	var thick := 0.42
	var body := func(p: Vector3, y: float) -> StaticBody3D:
		var b := StaticBody3D.new()
		b.position = p
		b.rotation.y = y
		hold.add_child(b)
		return b
	var door_x: float = float(opts.get("door_x", (rnd(seed_) - 0.5) * w * 0.3))
	var has_door: bool = opts.get("door", true)
	# front, back, gables
	var front: Array = []
	if has_door:
		front.append([w * 0.5 + door_x, 0.56, 0.0, 1.75, 0.36])
	for sx: float in [-1.0, 1.0]:
		var wx: float = sx * w * 0.31
		if not has_door or absf(wx - door_x) > 1.25:
			front.append([w * 0.5 + wx, 0.40, 0.95, 1.65, 0.24])
	for side: float in [1.0, -1.0]:
		var b: StaticBody3D = body.call(Vector3(0, -0.5, side * (d * 0.5 - thick * 0.5)), 0.0 if side > 0.0 else PI)
		var cuts: Array = []
		for o: Array in (front if side > 0.0 else [[w * 0.5 + 0.2, 0.36, 1.0, 1.6, 0.2]]):
			cuts.append([o[0], o[1], float(o[2]) + 0.5 if float(o[2]) > 0.0 else 0.0, float(o[3]) + 0.5, o[4]])
		var top := func(s: float) -> float: return high + 0.27 + 0.03 * sin(s * 2.0 + seed_)
		KeepKit.stand(b, KeepKit.panel(KeepKit.bowed(w, 0.06), w, top, thick, cuts, 0.07, 0.10), wall)
	for side2: float in [1.0, -1.0]:
		var g: StaticBody3D = body.call(Vector3(side2 * (w * 0.5 - thick * 0.5), -0.5, 0), side2 * PI * 0.5)
		var top2 := func(s: float) -> float: return high + 0.5 + ridge * (1.0 - absf(s / d * 2.0 - 1.0)) - 0.27
		var cut2: Array = [[d * 0.5 + 0.25 * side2, 0.34, high + 0.45, high + 0.95, 0.2]] if ridge > 1.9 else []
		KeepKit.stand(g, KeepKit.panel(KeepKit.straight(d - 0.1), d - 0.1, top2, thick, cut2, 0.07, 0.10), wall)
		if not cut2.is_empty():
			WorldProps.part(g, MeshKit.round_box(Vector3(0.7, 0.8, 0.06), 0.02), mat("window"), Vector3(0.25 * side2, high + 0.80, 0.02))
	var b2: StaticBody3D = body.call(Vector3.ZERO, 0.0)
	# roof, ridge, barge boards
	var lean := Vector3((rnd(seed_ + 3.0) - 0.5) * 0.04, 0, (rnd(seed_ + 5.0) - 0.5) * 0.05)
	var hd: float = d * 0.5 + 0.55
	var rise: float = ridge * hd / (d * 0.5) + 0.10
	var eave: float = high - ridge * 0.55 / (d * 0.5) + 0.06
	WorldProps.part(b2, gable_roof(w + 0.9, hd, rise), mat(opts.get("roof", "slate")), Vector3(0, eave, 0), Vector3.ONE, lean)
	var rp := PackedVector3Array()
	var rr: Array = []
	for i in 9:
		var f: float = i / 8.0
		rp.append(Vector3(lerpf(-w * 0.5 - 0.5, w * 0.5 + 0.5, f), eave + rise - sin(f * PI) * rise * 0.08 + 0.03, 0))
		rr.append(0.11 + 0.015 * (i % 2))
	WorldProps.part(b2, MeshKit.tube(rp, rr, 6), mat("slate"), Vector3.ZERO, Vector3.ONE, lean)
	for ex: float in [-1.0, 1.0]:
		for ez: float in [-1.0, 1.0]:
			baulk(b2, Vector3(ex * (w * 0.5 + 0.42), eave - 0.05, ez * hd), Vector3(ex * (w * 0.5 + 0.42), eave + rise - 0.02, 0), 0.07, 0.22)
	var pitch: float = atan2(rise, hd)
	for sz2: float in [-1.0, 1.0]:
		WorldProps.collider(b2, Vector3(w + 0.9, 0.24, sqrt(hd * hd + rise * rise)), Vector3(0, eave + rise * 0.5 - cos(pitch) * 0.13, sz2 * (hd * 0.5 - sin(pitch) * 0.13)), Vector3(sz2 * pitch, 0, 0))
	# door, windows
	var paint: Array[String] = ["red_paint", "paint_blue", "paint_green", "pale_wood"]
	if has_door:
		var dm: Material = mat(paint[int(rnd(seed_ + 9.0) * 3.99)])
		WorldProps.part(b2, MeshKit.round_box(Vector3(1.04, 2.06, 0.09), 0.03), dm, Vector3(door_x, 1.03, d * 0.5 - 0.24))
		WorldProps.part(b2, MeshKit.tube(PackedVector3Array([Vector3(door_x - 0.5, 1.94, d * 0.5 - 0.24), Vector3(door_x, 1.96, d * 0.5 - 0.24), Vector3(door_x + 0.5, 1.94, d * 0.5 - 0.24)]), [Vector2(0.045, 0.02), Vector2(0.045, 0.34), Vector2(0.045, 0.02)], 8, Vector3.BACK), dm)
		for px: float in [-0.26, 0.0, 0.26]:
			WorldProps.box(b2, Vector3(0.018, 1.92, 0.02), Vector3(door_x + px, 1.01, d * 0.5 - 0.19), mat("dark"), Vector3.ZERO, false, 0.0)
		for hy: float in [0.45, 1.6]:
			WorldProps.box(b2, Vector3(0.75, 0.07, 0.03), Vector3(door_x - 0.12, hy, d * 0.5 - 0.18), mat("iron"), Vector3.ZERO, false, 0.0)
		WorldProps.part(b2, WorldProps.ball(), mat("brass"), Vector3(door_x + 0.38, 0.95, d * 0.5 - 0.15), Vector3.ONE * 0.05)
		WorldProps.collider(b2, Vector3(1.1, 2.0, 0.12), Vector3(door_x, 1.0, d * 0.5 - 0.24))
		WorldProps.box(b2, Vector3(1.5, 0.22, 0.75), Vector3(door_x, 0.02, d * 0.5 + 0.30), mat("block"), Vector3(0, 0.05, 0), true, 0.05)
		beam(b2, Vector3(door_x - 0.85, 2.28, d * 0.5 + 0.02), Vector3(door_x + 0.85, 2.30, d * 0.5 + 0.02), 0.12)
	for o2: Array in front:
		if float(o2[2]) <= 0.0:
			continue
		var wx2: float = float(o2[0]) - w * 0.5
		WorldProps.part(b2, MeshKit.round_box(Vector3(0.86, 1.1, 0.05), 0.02), mat("window"), Vector3(wx2, 1.42, d * 0.5 - 0.26))
		WorldProps.box(b2, Vector3(0.06, 1.0, 0.05), Vector3(wx2, 1.42, d * 0.5 - 0.22), mat("timber"), Vector3.ZERO, false, 0.0)
		WorldProps.box(b2, Vector3(0.82, 0.05, 0.05), Vector3(wx2, 1.45, d * 0.5 - 0.22), mat("timber"), Vector3.ZERO, false, 0.0)
		WorldProps.box(b2, Vector3(1.05, 0.10, 0.28), Vector3(wx2, 0.90, d * 0.5 + 0.02), mat("block"), Vector3.ZERO, false, 0.03)
		for ss: float in [-1.0, 1.0]:
			WorldProps.box(b2, Vector3(0.36, 0.98, 0.05), Vector3(wx2 + ss * 0.62, 1.42, d * 0.5 + 0.10), mat(paint[int(rnd(seed_ + 9.0) * 3.99)]), Vector3(0, -ss * 0.22, 0), false, 0.02)
	# chimney: a crooked stack with two pots
	var pots: Array = []
	var cs: int = int(opts.get("chimney", 1))
	if cs != 0:
		var cx: float = cs * (w * 0.5 - 0.55)
		var y0: float = eave + rise * 0.35
		var ct: float = eave + rise + 0.95
		WorldProps.part(b2, MeshKit.tube(PackedVector3Array([Vector3(cx, y0, 0), Vector3(cx + 0.03, lerpf(y0, ct, 0.6), 0.02), Vector3(cx - 0.03, ct, 0)]), [Vector2(0.44, 0.50), Vector2(0.40, 0.46), Vector2(0.42, 0.48)], 8), mat("block"))
		WorldProps.box(b2, Vector3(1.05, 0.14, 1.12), Vector3(cx - 0.03, ct, 0), mat("block"), Vector3.ZERO, false, 0.04)
		for pz: float in [-0.24, 0.24]:
			WorldProps.part(b2, WorldProps.mesh("py_pot", func() -> Mesh: return CanyonKit.lathe([[0.0, 0.15], [0.12, 0.13], [0.42, 0.105], [0.46, 0.135], [0.52, 0.135], [0.52, 0.09], [0.2, 0.08]], 10)), mat("rust"), Vector3(cx - 0.03, ct + 0.05, pz))
			pots.append(Vector3(cx - 0.03, ct + 0.6, pz))
	# hung out over the edge of the terrace on posts
	var stilts: float = opts.get("stilts", 0.0)
	if stilts > 0.0:
		for i2 in 4:
			var x: float = lerpf(-w * 0.44, w * 0.44, i2 / 3.0)
			beam(b2, Vector3(x, -0.4, -d * 0.5 - 0.1), Vector3(x * 1.02, -stilts, -d * 0.5 + 0.5), 0.17)
			beam(b2, Vector3(x, -2.0, -d * 0.5 + 0.0), Vector3(x + (1.6 if i2 < 2 else -1.6), -0.35, -d * 0.5 - 0.1), 0.10)
		baulk(b2, Vector3(-w * 0.5 - 0.2, -0.32, -d * 0.5 - 0.1), Vector3(w * 0.5 + 0.2, -0.32, -d * 0.5 - 0.1), 0.26, 0.26)
	WorldProps.merge_static(hold, [], 0, -1, 400.0)
	hold.set_meta("pots", pots)
	hold.set_meta("front", at + Vector3(sin(yaw), 0, cos(yaw)) * (d * 0.5 + 1.4) + Vector3(cos(yaw), 0, -sin(yaw)) * door_x)
	return hold


## A hanging board with a picture on it, over a door.
static func hanging_sign(parent: Node3D, at: Vector3, yaw: float, picture: String) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.06, 0.6), Vector3(0, 0, 1.15)]), [0.035, 0.03, 0.02], 6), mat("iron"))
	WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(0, -0.5, 0), Vector3(0, -0.2, 0.35), Vector3(0, 0.02, 0.55)]), [0.025, 0.02, 0.02], 6), mat("iron"))
	var s := WorldSway.new()
	s.position = Vector3(0, 0, 0.62)
	s.axis = Vector3(0, 0, 1)
	s.amount = 0.07
	s.rate = 1.1
	n.add_child(s)
	for sz: float in [-0.3, 0.3]:
		beam(s, Vector3(0, 0.0, sz), Vector3(0, -0.22, sz), 0.012, "iron")
	WorldProps.part(s, MeshKit.round_box(Vector3(0.07, 0.72, 0.92), 0.05, 0.03, 5), mat("timber"), Vector3(0, -0.58, 0))
	for sx: float in [-1.0, 1.0]:
		var p := Vector3(sx * 0.05, -0.58, 0)
		match picture:
			"flame":
				for k in 3:
					WorldProps.part(s, MeshKit.tube(MeshKit.bezier(Vector3(0, -0.2, 0), Vector3(0, 0, 0.12 - k * 0.12), Vector3(0, 0.08, -0.08 + k * 0.08), Vector3(0, 0.26 - absf(k - 1.0) * 0.1, (k - 1) * 0.14), 6), MeshKit.taper(7, Vector2(0.02, 0.05), Vector2(0.02, 0.10), 0.35), 6), mat("red_paint" if k != 1 else "brass"), p)
			"pick":
				WorldProps.part(s, MeshKit.tube(PackedVector3Array([Vector3(0, -0.24, 0.0), Vector3(0, 0.2, 0.0)]), [0.025, 0.025], 5), mat("pale_wood"), p)
				WorldProps.part(s, MeshKit.tube(PackedVector3Array([Vector3(0, 0.06, -0.30), Vector3(0, 0.2, 0), Vector3(0, 0.06, 0.30)]), [0.008, 0.035, 0.008], 5), mat("brass"), p)
			"wave":
				for k2 in 3:
					WorldProps.part(s, MeshKit.tube(PackedVector3Array([Vector3(0, -0.14 + k2 * 0.14, -0.3), Vector3(0, -0.07 + k2 * 0.14, -0.15), Vector3(0, -0.14 + k2 * 0.14, 0), Vector3(0, -0.07 + k2 * 0.14, 0.15), Vector3(0, -0.14 + k2 * 0.14, 0.3)]), [0.02, 0.022, 0.02, 0.022, 0.02], 5), mat("tile_blue" if k2 != 1 else "chalk"), p)
