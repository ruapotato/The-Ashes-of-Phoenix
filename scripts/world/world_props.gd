class_name WorldProps
extends RefCounted
## Prop kit for the outdoor world: fences, carts, haystacks, laundry lines, market stalls, houses, ruins,
## standing stones. Everything is built from MeshKit shapes. `area` is any world node with height_at(x, z).

static var _mats: Dictionary = {}
static var _meshes: Dictionary = {}
static var _ball: SphereMesh


static func mat(id: String) -> ShaderMaterial:
	if _mats.has(id):
		return _mats[id]
	var m: ShaderMaterial
	match id:
		"wood":
			m = Mats.toon(Color(0.46, 0.31, 0.19), {"outline": 0.012, "grain": 0.35, "grain_scale": 6.0})
		"dark_wood":
			m = Mats.toon(Color(0.30, 0.19, 0.12), {"outline": 0.012, "grain": 0.35, "grain_scale": 7.0})
		"pale_wood":
			m = Mats.toon(Color(0.66, 0.50, 0.30), {"outline": 0.012, "grain": 0.35, "grain_scale": 7.0})
		"stone":
			m = Mats.toon(Color(0.63, 0.59, 0.55), {"outline": 0.02, "tile_size": 0.7, "grain": 0.28, "grain_scale": 2.0, "moss_amount": 0.8, "shade_soft": 0.06})
		"hearth_stone":        # indoors: nothing grows on it
			m = Mats.toon(Color(0.63, 0.59, 0.55), {"outline": 0.02, "tile_size": 0.7, "grain": 0.28, "grain_scale": 2.0, "shade_soft": 0.06})
		"old_stone":
			m = Mats.toon(Color(0.52, 0.52, 0.50), {"outline": 0.025, "grain": 0.34, "grain_scale": 1.5, "moss_amount": 1.0, "shade_soft": 0.06})
		"burnt":
			m = Mats.toon(Color(0.17, 0.14, 0.14), {"kind": "stone", "color2": Color(0.32, 0.26, 0.24), "gradient": 1.0, "outline": 0.025, "grain": 0.4, "grain_scale": 1.6, "shade_soft": 0.06})
		"plaster":
			m = Mats.toon(Color(0.93, 0.86, 0.72), {"kind": "plaster", "outline": 0.02, "grain": 0.16, "grain_scale": 3.0, "shade_soft": 0.08})
		"plaster_rose":
			m = Mats.toon(Color(0.90, 0.72, 0.62), {"kind": "plaster", "outline": 0.02, "grain": 0.16, "grain_scale": 3.0, "shade_soft": 0.08})
		"plaster_blue":
			m = Mats.toon(Color(0.74, 0.80, 0.82), {"kind": "plaster", "outline": 0.02, "grain": 0.16, "grain_scale": 3.0, "shade_soft": 0.08})
		"thatch":
			m = Mats.toon(Color(0.78, 0.60, 0.28), {"kind": "thatch", "color2": Color(0.52, 0.38, 0.18), "gradient": 1.0, "outline": 0.025, "grain": 0.45, "grain_scale": 5.0, "shade_soft": 0.1})
		"hay":
			m = Mats.toon(Color(0.90, 0.74, 0.30), {"kind": "straw", "color2": Color(0.66, 0.50, 0.20), "gradient": 1.0, "outline": 0.02, "grain": 0.5, "grain_scale": 7.0, "shade_soft": 0.1})
		"tile_red":
			m = Mats.toon(Color(0.72, 0.26, 0.18), {"kind": "roof", "color2": Color(0.46, 0.12, 0.10), "gradient": 1.0, "outline": 0.025, "grain": 0.4, "grain_scale": 4.0, "tile_size": 0.35})
		"tile_blue":
			m = Mats.toon(Color(0.28, 0.40, 0.56), {"kind": "roof", "color2": Color(0.16, 0.22, 0.36), "gradient": 1.0, "outline": 0.025, "grain": 0.4, "grain_scale": 4.0, "tile_size": 0.35})
		"tile_green":
			m = Mats.toon(Color(0.34, 0.50, 0.36), {"kind": "roof", "color2": Color(0.18, 0.30, 0.22), "gradient": 1.0, "outline": 0.025, "grain": 0.4, "grain_scale": 4.0, "tile_size": 0.35})
		"paint_red":          # the same three colours, on boards
			m = Mats.toon(Color(0.72, 0.26, 0.18), {"kind": "paint", "color2": Color(0.46, 0.12, 0.10), "gradient": 1.0, "outline": 0.012})
		"paint_blue":
			m = Mats.toon(Color(0.28, 0.40, 0.56), {"kind": "paint", "color2": Color(0.16, 0.22, 0.36), "gradient": 1.0, "outline": 0.012})
		"paint_green":
			m = Mats.toon(Color(0.34, 0.50, 0.36), {"kind": "paint", "color2": Color(0.18, 0.30, 0.22), "gradient": 1.0, "outline": 0.012})
		"iron":
			m = Mats.toon(Color(0.20, 0.18, 0.20), {"kind": "metal", "outline": 0.01, "spec": 0.6})
		"gold":
			m = Mats.toon(Color(1.0, 0.72, 0.2), {"kind": "metal", "relief": 0.6, "spec": 0.8, "emission": Color(0.3, 0.15, 0.0), "outline": 0.012})
		"glass":
			m = Mats.toon(Color(1.0, 0.82, 0.45), {"emission": Color(1.5, 0.95, 0.35), "outline": 0.0})
		"rope":
			m = Mats.toon(Color(0.75, 0.62, 0.40), {"kind": "rope", "outline": 0.008})
		"bramble":
			m = Mats.toon(Color(0.22, 0.24, 0.14), {"kind": "bark", "color2": Color(0.36, 0.20, 0.22), "gradient": 1.0, "outline": 0.02, "grain": 0.4, "grain_scale": 5.0})
		"sparrow":
			m = Mats.toon(Color(0.36, 0.30, 0.26), {"color2": Color(0.80, 0.70, 0.55), "gradient": 1.0, "outline": 0.0})
		"sparrow_wing":
			m = Mats.toon(Color(0.28, 0.24, 0.24), {"outline": 0.0, "double_sided": true})
		"nest":
			m = Mats.toon(Color(0.50, 0.36, 0.20), {"kind": "straw", "unit": 0.24, "outline": 0.02, "grain": 0.5, "grain_scale": 9.0})
		_:
			m = Mats.toon(Color.MAGENTA)
	_mats[id] = m
	return m


## Dyed cloth in any colour (awnings, laundry, flags). Double sided.
static func cloth(c: Color, stripe: Color = Color(-1, 0, 0)) -> ShaderMaterial:
	var key: String = "cloth_%s_%s" % [c.to_html(), stripe.to_html()]
	if not _mats.has(key):
		var opts: Dictionary = {"kind": "cloth", "outline": 0.012, "double_sided": true, "grain": 0.2, "grain_scale": 9.0, "shade_soft": 0.2}
		if stripe.r >= 0.0:
			opts["color2"] = stripe
			opts["gradient"] = 1.0
		_mats[key] = Mats.toon(c, opts)
	return _mats[key]


static func ball() -> SphereMesh:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radius = 1.0
		_ball.height = 2.0
		_ball.radial_segments = 14
		_ball.rings = 7
	return _ball


static func mesh(id: String, make: Callable) -> Mesh:
	if not _meshes.has(id):
		_meshes[id] = make.call()
	return _meshes[id]


static func gnd(area: Node3D, x: float, z: float) -> Vector3:
	return Vector3(x, area.height_at(x, z), z)


static func part(parent: Node3D, m: Mesh, material: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = material
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func box(parent: Node3D, bsize: Vector3, pos: Vector3, material: Material, rot: Vector3 = Vector3.ZERO, collide: bool = true, rough: float = 0.04) -> MeshInstance3D:
	var mi := part(parent, MeshKit.round_box(bsize, minf(0.12, minf(bsize.x, minf(bsize.y, bsize.z)) * 0.3), rough, int(bsize.x * 13.0 + bsize.y * 7.0 + bsize.z * 3.0)), material, pos, Vector3.ONE, rot)
	if collide:
		collider(parent, bsize, pos, rot)
	return mi


static func collider(parent: Node3D, bsize: Vector3, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = bsize
	cs.shape = sh
	cs.position = pos
	cs.rotation = rot
	parent.add_child(cs)
	return cs


static func cyl(parent: Node3D, radius: float, height: float, pos: Vector3 = Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = height
	cs.shape = c
	cs.position = pos + Vector3(0, height * 0.5, 0)
	parent.add_child(cs)


static func body(area: Node3D, pos: Vector3, yaw: float = 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation.y = yaw
	area.add_child(b)
	return b


## Something to read or look at.
static func plaque(parent: Node3D, pos: Vector3, prompt: String, text: Variant, reach: float = 2.4) -> Interactable:
	var it := Interactable.new(prompt, reach, func() -> void:
		var t: String = text.call() if text is Callable else str(text)
		for chunk: String in t.split("\n---\n"):
			GameState.show_message(chunk))
	it.position = pos
	parent.add_child(it)
	return it


## A picture that shows what its words say: `scene` and `hand` as shaders/story_picture.gdshader lists them. Faces +Z.
static func story(parent: Node3D, pos: Vector3, size: Vector2, scene: int, hand: int, ground: Color, age: float = 0.6, extra: bool = false) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://shaders/story_picture.gdshader")
	paint.set_shader_parameter("scene", scene)
	paint.set_shader_parameter("hand", hand)
	paint.set_shader_parameter("size", size)
	paint.set_shader_parameter("ground", ground)
	paint.set_shader_parameter("age", age)
	paint.set_shader_parameter("seed_", fposmod(pos.x * 3.1 + size.x * 7.7 + scene * 5.0, 40.0))
	paint.set_shader_parameter("extra", extra)
	var q := QuadMesh.new()
	q.size = size
	var mi := part(parent, q, paint, pos)
	mi.set_meta("nobake", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The red-haired girl, painted on something flat (shaders/mural.gdshader says what each `thing` is). Faces +Z.
static func painting(parent: Node3D, pos: Vector3, size: Vector2, robe: Color, thing: int, grey: bool = false, age: float = 0.7) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://shaders/mural.gdshader")
	paint.set_shader_parameter("robe", robe)
	paint.set_shader_parameter("grey", grey)
	paint.set_shader_parameter("thing", thing)
	paint.set_shader_parameter("age", age)
	paint.set_shader_parameter("seed_", fposmod(pos.x * 3.1 + size.x * 7.7 + thing * 5.0, 40.0))
	var q := QuadMesh.new()
	q.size = size
	var mi := part(parent, q, paint, pos)
	mi.set_meta("nobake", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ---------------------------------------------------------------- country props

## A post-and-rail fence along a run of points. `solid` gives it a collider (keeps birds in a pen).
static func fence(area: Node3D, pts: Array, solid: bool = false, rails: Array = [0.50, 0.96]) -> void:
	var rail: ShaderMaterial = mat("pale_wood")
	var post: Mesh = mesh("fence_post", func() -> Mesh: return MeshKit.column([[-0.2, 0.08, 0.08], [1.12, 0.065, 0.07]], 6))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf((pts[0] as Vector2).x * 31.0 + (pts[0] as Vector2).y * 7.0)) + pts.size()
	var run := FenceRun.new(rail, solid)
	area.add_child(run)
	var top: float = float(rails.max()) + 0.09
	for s in pts.size() - 1:
		var a: Vector2 = pts[s]
		var b: Vector2 = pts[s + 1]
		var n: int = maxi(1, int(round(a.distance_to(b) / 2.1)))
		var prev := Vector3.ZERO
		var pieces: Array = []
		for k in n + 1:
			var q: Vector2 = a.lerp(b, float(k) / n)
			var g: Vector3 = gnd(area, q.x, q.y)
			if k > 0 or s == 0:
				pieces.append([post, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.06, 0.06), rng.randf() * 3.0, rng.randf_range(-0.06, 0.06))), g)])
			if k > 0:
				for hgt: float in rails:
					pieces.append([MeshKit.tube(PackedVector3Array([prev + Vector3(0, hgt + rng.randf_range(-0.04, 0.04), 0), g + Vector3(0, hgt + rng.randf_range(-0.04, 0.04), 0)]), [0.045, 0.04], 5), Transform3D.IDENTITY])
				# every fence stops her (she can hop it); a `solid` one is taller than it looks, to pen birds in
				var mid: Vector3 = (prev + g) * 0.5
				var yaw := Vector3(0, atan2(g.x - prev.x, g.z - prev.z), 0)
				if solid:
					collider(run, Vector3(0.16, 1.6, prev.distance_to(g) + 0.1), mid + Vector3(0, 0.6, 0), yaw)
				else:
					collider(run, Vector3(0.14, top + 0.2, prev.distance_to(g) + 0.1), mid + Vector3(0, (top - 0.2) * 0.5, 0), yaw)
				run.section(prev, g, pieces, run.get_child(run.get_child_count() - 1))
				pieces = []
			prev = g
	run.rebuild()


static func haystack(area: Node3D, x: float, z: float, s: float = 1.0) -> void:
	var b := body(area, gnd(area, x, z) - Vector3(0, 0.1, 0), x * 1.7)
	part(b, mesh("hay", func() -> Mesh: return MeshKit.blob(21, 0.12, 2.2, 0.5)), mat("hay"), Vector3(0, 0.55 * s, 0), Vector3(1.25, 1.35, 1.25) * s)
	part(b, mesh("hay_cap", func() -> Mesh: return MeshKit.column([[0.0, 0.9, 0.9], [0.5, 0.45, 0.45], [0.8, 0.05, 0.05]], 10)), mat("thatch"), Vector3(0, 1.35 * s, 0), Vector3.ONE * s)
	part(b, mesh("hay_pole", func() -> Mesh: return MeshKit.column([[0.0, 0.04, 0.04], [2.6, 0.03, 0.03]], 5)), mat("wood"), Vector3.ZERO, Vector3.ONE * s)
	cyl(b, 1.1 * s, 1.75 * s)


## A barrel. Two blows of the sword break it (Breakable).
static func barrel(area: Node3D, x: float, z: float) -> void:
	var b := Breakable.stand(area, gnd(area, x, z), 0.0, "barrel", Vector3(0.8, 0.92, 0.8))
	part(b, mesh("tall_barrel", func() -> Mesh: return MeshKit.column([[0.0, 0.33, 0.33], [0.46, 0.41, 0.41], [0.92, 0.33, 0.33]], 12)), mat("wood"))
	part(b, mesh("tall_barrel_hoop", func() -> Mesh: return MeshKit.ring(0.40, 0.40, Vector2(0.025, 0.02), 16)), mat("iron"), Vector3(0, 0.46, 0))
	cyl(b, 0.39, 0.92)


## A small stack of crates, which the sword breaks all together (Breakable).
static func crates(area: Node3D, x: float, z: float, n: int = 2) -> void:
	var b := Breakable.stand(area, gnd(area, x, z), x + z, "crate", Vector3(0.9 if n < 3 else 1.5, 1.2, 0.8))
	for k in n:
		var sz: float = 0.7 - k * 0.12
		box(b, Vector3(sz, sz, sz), Vector3(k * 0.08, sz * 0.5 + (0.0 if k == 0 else 0.7), k * 0.06), mat("pale_wood" if k % 2 == 0 else "wood"), Vector3(0, k * 0.5, 0))
	if n > 2:
		box(b, Vector3(0.55, 0.55, 0.55), Vector3(0.75, 0.27, 0.1), mat("wood"), Vector3(0, 0.3, 0))
	bake(b)          # (a stack is one or two draws, not four)


static func bench(area: Node3D, x: float, z: float, yaw: float) -> void:
	var b := body(area, gnd(area, x, z), yaw)
	box(b, Vector3(1.6, 0.09, 0.42), Vector3(0, 0.42, 0), mat("pale_wood"))
	for sx: float in [-0.65, 0.65]:
		box(b, Vector3(0.1, 0.42, 0.36), Vector3(sx, 0.20, 0), mat("wood"), Vector3.ZERO, false)


## A two-wheeled hand cart, optionally loaded with sacks and crates.
static func cart(area: Node3D, x: float, z: float, yaw: float, loaded: bool = true) -> void:
	var b := body(area, gnd(area, x, z), yaw)
	var wood: ShaderMaterial = mat("wood")
	box(b, Vector3(1.5, 0.12, 2.3), Vector3(0, 0.78, 0), wood)
	for sx: float in [-0.75, 0.75]:
		box(b, Vector3(0.08, 0.38, 2.3), Vector3(sx, 1.0, 0), mat("pale_wood"), Vector3.ZERO, false)
		part(b, mesh("cart_wheel", func() -> Mesh: return MeshKit.ring(0.52, 0.52, Vector2(0.07, 0.06), 18)), mat("dark_wood"), Vector3(sx * 1.14, 0.56, 0.1), Vector3.ONE, Vector3(0, 0, PI / 2.0))
		for k in 3:
			part(b, mesh("cart_spoke", func() -> Mesh: return MeshKit.column([[-0.5, 0.03, 0.03], [0.5, 0.03, 0.03]], 5)), mat("pale_wood"), Vector3(sx * 1.14, 0.56, 0.1), Vector3.ONE, Vector3(k * PI / 3.0, 0, 0))
		part(b, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.6, 0.8, 1.1), Vector3(sx * 0.6, 0.62, 2.0), Vector3(sx * 0.6, 0.2, 2.7)]), [0.05, 0.045, 0.04], 6), wood)
	box(b, Vector3(1.5, 0.38, 0.08), Vector3(0, 1.0, -1.15), mat("pale_wood"), Vector3.ZERO, false)
	if loaded:
		part(b, mesh("sack", func() -> Mesh: return MeshKit.blob(5, 0.16, 1.6, 0.4)), cloth(Color(0.80, 0.70, 0.50)), Vector3(-0.3, 1.05, -0.5), Vector3(0.4, 0.34, 0.5))
		part(b, mesh("sack", func() -> Mesh: return MeshKit.blob(5, 0.16, 1.6, 0.4)), cloth(Color(0.72, 0.62, 0.44)), Vector3(0.3, 1.08, -0.2), Vector3(0.42, 0.38, 0.42), Vector3(0, 1.0, 0))
		box(b, Vector3(0.6, 0.5, 0.6), Vector3(0.1, 1.1, 0.6), mat("pale_wood"), Vector3(0, 0.3, 0), false)
	collider(b, Vector3(1.6, 1.2, 2.4), Vector3(0, 0.7, 0))


## A washing line between two posts, with the washing pegged along the middle of it (WorldWash). Only the posts are
## solid: by either post she walks under the bare rope, and in the middle the cloth lies over her and lets her by.
static func laundry(area: Node3D, a: Vector2, b: Vector2) -> Array[WorldWash]:
	var out: Array[WorldWash] = []
	var ga: Vector3 = gnd(area, a.x, a.y)
	var gb: Vector3 = gnd(area, b.x, b.y)
	var yaw: float = atan2(gb.x - ga.x, gb.z - ga.z)
	for g: Vector3 in [ga, gb]:
		var pb := body(area, g, yaw)
		part(pb, mesh("wash_post2", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(0, -0.25, 0), Vector3(0.02, 0.9, 0), Vector3(-0.01, 2.0, 0), Vector3(0, 2.32, 0)]), [0.075, 0.06, 0.05, 0.045], 8)), mat("wood"))
		part(pb, mesh("wash_arm", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(-0.34, 2.17, 0), Vector3(0, 2.2, 0), Vector3(0.34, 2.17, 0)]), [0.03, 0.04, 0.03], 6)), mat("pale_wood"))
		part(pb, mesh("wash_knot", func() -> Mesh: return MeshKit.ring(0.06, 0.06, Vector2(0.018, 0.03), 12)), mat("rope"), Vector3(0, 2.1, 0))
		cyl(pb, 0.08, 2.2)
	var top_a: Vector3 = ga + Vector3(0, 2.1, 0)
	var top_b: Vector3 = gb + Vector3(0, 2.1, 0)
	var mid: Vector3 = (top_a + top_b) * 0.5 - Vector3(0, 0.30, 0)
	var line: PackedVector3Array = MeshKit.bezier(top_a, top_a.lerp(mid, 0.66), top_b.lerp(mid, 0.66), top_b, 24)
	var thick: Array = []
	for k in line.size():
		thick.append(0.013)
	part(area, MeshKit.tube(line, thick, 5), mat("rope"))
	# she must have a clear way under the rope beside each post: nothing is pegged within a metre and a bit of one
	var far: float = a.distance_to(b)
	var cols: Array[Color] = [Color(0.95, 0.94, 0.88), Color(0.78, 0.30, 0.26), Color(0.36, 0.52, 0.70), Color(0.92, 0.80, 0.42), Color(0.95, 0.94, 0.88), Color(0.50, 0.66, 0.42)]
	var kinds: Array[String] = ["sheet", "shirt", "trousers", "towel", "sheet", "sock", "shirt", "sock"]
	var along: float = 1.35
	var n: int = int(absf(a.x * 3.0 + a.y))
	while true:
		var kind: String = kinds[n % kinds.size()]
		var w: float = {"sheet": 1.0, "shirt": 0.78, "trousers": 0.52, "towel": 0.46, "sock": 0.24}[kind]
		if along + w > far - 1.35:
			break
		var h: float = {"sheet": 0.92, "shirt": 0.70, "trousers": 0.86, "towel": 0.60, "sock": 0.36}[kind]
		var u: float = (along + w * 0.5) / far * (line.size() - 1)
		var i: int = mini(int(u), line.size() - 2)
		out.append(WorldWash.hang(area, line[i].lerp(line[i + 1], u - i), yaw, kind, w, h, cols[n % cols.size()], n))
		along += w + 0.16
		n += 1
	return out


## A market stall: counter, posts, a striped awning and goods. Faces local +Z. Returns the body.
static func stall(area: Node3D, x: float, z: float, yaw: float, awning: Color, goods: String = "fruit") -> StaticBody3D:
	var b := body(area, gnd(area, x, z), yaw)
	var wood: ShaderMaterial = mat("wood")
	box(b, Vector3(2.6, 0.9, 1.0), Vector3(0, 0.45, 0), wood)
	box(b, Vector3(2.8, 0.08, 1.2), Vector3(0, 0.93, 0), mat("pale_wood"), Vector3.ZERO, false)
	for sx: float in [-1.25, 1.25]:
		part(b, mesh("stall_post", func() -> Mesh: return MeshKit.column([[0.0, 0.07, 0.07], [2.88, 0.06, 0.06]], 6)), wood, Vector3(sx, 0, -0.5))
		part(b, mesh("stall_post2", func() -> Mesh: return MeshKit.column([[0.9, 0.05, 0.05], [2.43, 0.045, 0.045]], 6)), wood, Vector3(sx, 0, 0.55))
	# the awning sags in the middle and has a scalloped front edge
	var aw: ShaderMaterial = cloth(awning, Color(0.96, 0.92, 0.80))
	part(b, MeshKit.tube(PackedVector3Array([Vector3(0, 2.90, -0.6), Vector3(0, 2.62, 0.2), Vector3(0, 2.44, 1.0)]), [Vector2(1.5, 0.03), Vector2(1.52, 0.03), Vector2(1.55, 0.03)], 8, Vector3.RIGHT), aw)
	for k in 6:
		part(b, mesh("scallop", func() -> Mesh: return MeshKit.column([[-0.22, 0.02, 0.01], [-0.12, 0.2, 0.012], [0.0, 0.26, 0.012]], 8)), aw, Vector3(-1.29 + k * 0.516, 2.42, 1.02))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x * 13.0 + z * 5.0)
	match goods:
		"fruit":
			for k in 14:
				var c: Color = [Color(0.90, 0.25, 0.15), Color(0.98, 0.70, 0.15), Color(0.50, 0.70, 0.25)][k % 3]
				part(b, ball(), Mats.toon(c, {"outline": 0.006}), Vector3(-1.0 + (k % 7) * 0.33, 1.04 + (0.1 if k > 6 else 0.0), -0.15 + (k / 7) * 0.3 + rng.randf_range(-0.05, 0.05)), Vector3.ONE * 0.11)
		"cloth":
			for k in 5:
				var c2: Color = [Color(0.78, 0.30, 0.26), Color(0.36, 0.52, 0.70), Color(0.92, 0.80, 0.42), Color(0.55, 0.40, 0.66), Color(0.50, 0.66, 0.42)][k]
				box(b, Vector3(0.42, 0.10 + k * 0.02, 0.7), Vector3(-1.0 + k * 0.5, 1.03, 0), cloth(c2), Vector3(0, rng.randf_range(-0.2, 0.2), 0), false)
		"pots":
			for k in 5:
				part(b, mesh("jug", func() -> Mesh: return MeshKit.column([[0.0, 0.08, 0.08], [0.14, 0.15, 0.15], [0.26, 0.09, 0.09], [0.34, 0.11, 0.11]], 10)), Mats.toon(Color(0.70, 0.40, 0.24).lerp(Color(0.3, 0.5, 0.6), k * 0.2), {"outline": 0.008}), Vector3(-1.0 + k * 0.5, 0.97, rng.randf_range(-0.2, 0.2)))
		"fish":
			for k in 6:
				part(b, ball(), Mats.toon(Color(0.60, 0.72, 0.80), {"outline": 0.006, "spec": 0.8}), Vector3(-0.9 + k * 0.36, 1.0, rng.randf_range(-0.15, 0.15)), Vector3(0.07, 0.05, 0.2), Vector3(0, rng.randf_range(-0.5, 0.5), 0))
		"bread":
			for k in 7:
				part(b, ball(), Mats.toon(Color(0.80, 0.56, 0.26), {"outline": 0.006}), Vector3(-0.95 + k * 0.32, 1.02, rng.randf_range(-0.2, 0.2)), Vector3(0.10, 0.07, 0.17), Vector3(0, rng.randf_range(-0.6, 0.6), 0))
		"gems":
			for k in 6:
				var gc: Color = [Color(1.0, 0.72, 0.12), Color(1.0, 0.30, 0.10), Color(0.55, 0.85, 1.0)][k % 3]
				part(b, mesh("stall_gem", func() -> Mesh: return MeshKit.gem(6, 0.5, 1.0, 0.6, 0.1)), Mats.toon(gc, {"emission": gc * 0.9, "spec": 1.0, "outline": 0.006}), Vector3(-0.9 + k * 0.36, 1.08, 0.1), Vector3.ONE * 0.13)
	return b


## Two-point roof: a ridge along local X that sags a little, with the eaves kicked out. Sits with its eaves at y = 0.
static func roof_mesh(length: float, half_depth: float, height: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var uv2 := PackedVector2Array()          # (its frame: up the slope, and along the ridge: MeshKit)
	var tan := PackedFloat32Array()
	var slope: float = Vector2(half_depth, height).length()
	var mine: Vector2 = MeshKit._code(MeshKit.FLAT, 0, length, slope)
	var n: int = 5
	for i in n:
		var f: float = i / float(n - 1)
		var x: float = lerpf(-length * 0.5, length * 0.5, f)
		var sag: float = sin(f * PI) * height * 0.08
		var flare: float = half_depth * (1.0 + absf(f - 0.5) * 0.08)
		# left eave, ridge, right eave, and a shallow underside so the roof has thickness
		for q: Vector3 in [Vector3(x, 0.0, -flare), Vector3(x, height - sag, 0.0), Vector3(x, 0.0, flare), Vector3(x, -0.22, 0.0)]:
			verts.append(q)
		uvs.append_array(PackedVector2Array([Vector2(f * length, 0.0), Vector2(f * length, 1.0), Vector2(f * length, 0.0), Vector2(f * length, 0.0)]))
		for u: float in [0.0, 1.0, 0.0, 0.0]:
			uv2.append(mine + MeshKit._in(u, f))
	for i in n - 1:
		for k in 4:
			var a0: int = i * 4 + k
			var a1: int = i * 4 + (k + 1) % 4
			var b0: int = a0 + 4
			var b1: int = a1 + 4
			idx.append_array(PackedInt32Array([a0, b0, a1, b0, b1, a1]))
	for cap: int in [0, n - 1]:          # (the gable ends are pieces of their own: what is drawn on them must not be smeared)
		var c: int = verts.size()
		verts.append(Vector3(verts[cap * 4].x, height * 0.3, 0.0))
		uvs.append(Vector2(0.5, 0.5))
		var end: Vector2 = MeshKit._code(MeshKit.FLAT, 1, half_depth * 2.2, height)
		uv2.append(end + MeshKit._in(0.3, 0.5))
		for k in 4:
			var q2: Vector3 = verts[cap * 4 + k]
			verts.append(q2)
			uvs.append(uvs[cap * 4 + k])
			uv2.append(end + MeshKit._in(q2.y / height, q2.z / (half_depth * 2.2) + 0.5))
		for k in 4:
			var p0: int = c + 1 + k
			var p1: int = c + 1 + (k + 1) % 4
			idx.append_array(PackedInt32Array([c, p0, p1] if cap == 0 else [c, p1, p0]))
	for i in verts.size():
		tan.append_array([0.0, 1.0, 0.0, 1.0])
	return MeshKit.build(verts, uvs, idx, PackedColorArray(), uv2, tan)


## A timber-framed town house: stone ground floor, an overhanging plastered upper floor, a steep sagging roof.
## The door is on local +Z. `w` along X, `d` along Z. Nothing about it is quite square.
static func house(area: Node3D, x: float, z: float, yaw: float, w: float = 6.0, d: float = 5.0, floors: int = 2, roof: String = "tile_red", wall: String = "plaster") -> StaticBody3D:
	var b := body(area, gnd(area, x, z) - Vector3(0, 0.2, 0), yaw)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x * 17.0 + z * 29.0)
	var timber: ShaderMaterial = mat("dark_wood")
	var lean := Vector3(rng.randf_range(-0.02, 0.02), 0, rng.randf_range(-0.025, 0.025))
	box(b, Vector3(w, 2.8, d), Vector3(0, 1.4, 0), mat("stone"), Vector3.ZERO, false, 0.07)
	var top: float = 2.7
	if floors > 1:
		box(b, Vector3(w + 0.5, 2.5, d + 0.6), Vector3(0, top + 1.25, 0), mat(wall), lean, false, 0.05)
		# the frame: corner posts, a belt beam, braces
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				box(b, Vector3(0.22, 2.6, 0.22), Vector3(sx * (w * 0.5 + 0.2), top + 1.25, sz * (d * 0.5 + 0.25)), timber, lean, false)
			box(b, Vector3(0.16, 0.2, d + 0.75), Vector3(sx * (w * 0.5 + 0.22), top + 0.05, 0), timber, lean, false)
			box(b, Vector3(0.14, 2.2, 0.16), Vector3(sx * w * 0.2, top + 1.25, d * 0.5 + 0.3), timber, lean + Vector3(0, 0, sx * 0.5), false)
		for sz: float in [-1.0, 1.0]:
			box(b, Vector3(w + 0.65, 0.22, 0.2), Vector3(0, top + 0.05, sz * (d * 0.5 + 0.28)), timber, lean, false)
		top += 2.45
	part(b, roof_mesh(w + 1.3, d * 0.5 + 0.75, d * 0.62), mat(roof), Vector3(0, top, 0), Vector3.ONE, lean * 1.5)
	# gable infill under the roof at both ends
	for sx2: float in [-1.0, 1.0]:
		part(b, mesh("gable_%d" % int(d * 10.0), func() -> Mesh: return MeshKit.column([[0.0, 0.12, d * 0.5 + 0.2], [d * 0.56, 0.12, 0.05]], 4)), mat(wall), Vector3(sx2 * (w * 0.5 + 0.12), top - 0.05, 0), Vector3.ONE, Vector3(0, PI / 4.0 * 0.0, 0))
	# door, step, lamp-lit windows with shutters
	var door_x: float = rng.randf_range(-w * 0.2, w * 0.2)
	box(b, Vector3(1.05, 2.12, 0.16), Vector3(door_x, 1.26, d * 0.5 + 0.02), mat("wood"), Vector3.ZERO, false)
	box(b, Vector3(1.35, 0.18, 0.25), Vector3(door_x, 2.40, d * 0.5 + 0.05), timber, Vector3.ZERO, false)
	box(b, Vector3(1.5, 0.2, 0.7), Vector3(door_x, 0.25, d * 0.5 + 0.35), mat("stone"), Vector3.ZERO, false)
	part(b, ball(), mat("gold"), Vector3(door_x + 0.34, 1.15, d * 0.5 + 0.12), Vector3.ONE * 0.05)
	var shutter: ShaderMaterial = mat(["paint_green", "paint_blue", "paint_red"][rng.randi() % 3])
	var wins: Array = []
	for sx3: float in [-1.0, 1.0]:
		if absf(sx3 * w * 0.3 - door_x) > 1.1:
			wins.append(Vector3(sx3 * w * 0.3, 1.7, d * 0.5 + 0.03))
		if floors > 1:
			wins.append(Vector3(sx3 * w * 0.24, 4.0, d * 0.5 + 0.33))
	if floors > 1:
		wins.append(Vector3(0.0, 4.0, -d * 0.5 - 0.33))
	for wp: Vector3 in wins:
		box(b, Vector3(0.7, 0.8, 0.08), wp, mat("glass"), Vector3.ZERO, false, 0.0)
		box(b, Vector3(0.08, 0.8, 0.1), wp + Vector3(0, 0, 0.02), timber, Vector3.ZERO, false)
		box(b, Vector3(0.9, 0.1, 0.2), wp + Vector3(0, -0.46, 0.05 * signf(wp.z)), timber, Vector3.ZERO, false)
		for ss: float in [-1.0, 1.0]:
			box(b, Vector3(0.3, 0.8, 0.06), wp + Vector3(ss * 0.52, 0, 0.03 * signf(wp.z)), shutter, Vector3(0, ss * 0.3 * signf(wp.z), 0), false)
	# chimney
	box(b, Vector3(0.7, 2.4, 0.7), Vector3(w * 0.28, top + d * 0.3, -d * 0.15), mat("stone"), Vector3.ZERO, false)
	collider(b, Vector3(w + 0.3, top + 0.3, d + 0.3), Vector3(0, (top + 0.3) * 0.5, 0))
	# the roof can be stood on: one slab under each pitch
	var hd: float = d * 0.5 + 0.75
	var rise: float = d * 0.62
	var pitch: float = atan2(rise, hd)
	for sz2: float in [-1.0, 1.0]:
		collider(b, Vector3(w + 1.3, 0.3, sqrt(hd * hd + rise * rise)), Vector3(0, top + rise * 0.5 - cos(pitch) * 0.2, sz2 * (hd * 0.5 - sin(pitch) * 0.2)), Vector3(-sz2 * pitch, 0, 0))
	return b


# ---------------------------------------------------------------- old things

static func standing_stone(area: Node3D, x: float, z: float, hgt: float, lean: float = 0.1, material: String = "old_stone") -> StaticBody3D:
	var b := body(area, gnd(area, x, z) - Vector3(0, 0.4, 0), x * 0.7 + z)
	b.rotation.x = lean * sin(x)
	b.rotation.z = lean * cos(z * 1.3)
	# it goes down further than the ground falls away round it
	var foot: float = hgt * 0.15 + 0.35
	var deep := 0.0
	for k in 8:
		deep = maxf(deep, gnd(area, x, z).y - gnd(area, x + cos(k * PI / 4.0) * foot, z + sin(k * PI / 4.0) * foot).y)
	deep += lean * foot
	box(b, Vector3(hgt * 0.30 + 0.4, hgt + deep, hgt * 0.16 + 0.35), Vector3(0, (hgt - deep) * 0.5, 0), mat(material), Vector3.ZERO, true, 0.09)
	return b


## A run of broken wall between two points, tallest at `a`, crumbling toward `b`.
static func ruin_wall(area: Node3D, a: Vector2, b: Vector2, hgt: float, material: String = "old_stone", thick: float = 0.9) -> void:
	var n: int = maxi(1, int(a.distance_to(b) / 2.4))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.x * 3.0 + b.y * 11.0)
	var yaw: float = atan2(b.x - a.x, b.y - a.y)
	for k in n:
		var q: Vector2 = a.lerp(b, (k + 0.5) / n)
		var h: float = maxf(0.6, hgt * (1.0 - float(k) / n * 0.7) * rng.randf_range(0.7, 1.1))
		var seg := body(area, gnd(area, q.x, q.y) - Vector3(0, 0.3, 0), yaw + rng.randf_range(-0.05, 0.05))
		box(seg, Vector3(thick, h, a.distance_to(b) / n + 0.15), Vector3(0, h * 0.5, 0), mat(material), Vector3.ZERO, true, 0.1)
		if rng.randf() < 0.5:
			box(seg, Vector3(0.6, 0.4, 0.5), Vector3(rng.randf_range(0.8, 1.6) * (1.0 if rng.randf() < 0.5 else -1.0), 0.45, rng.randf_range(-0.8, 0.8)), mat(material), Vector3(0.3, rng.randf() * 3.0, 0.2), false, 0.1)


static func ruin_column(area: Node3D, x: float, z: float, hgt: float, material: String = "old_stone") -> void:
	var b := body(area, gnd(area, x, z) - Vector3(0, 0.1, 0), x)
	b.rotation.z = sin(x * 3.0) * 0.05
	part(b, MeshKit.column([[0.0, 0.52, 0.52], [0.25, 0.42, 0.42], [hgt - 0.15, 0.38, 0.38], [hgt, 0.30, 0.36]], 10), mat(material))
	cyl(b, 0.42, hgt)


## A campfire with a warm light.
static func campfire(area: Node3D, x: float, z: float) -> void:
	var b := body(area, gnd(area, x, z))
	# a scorched bed, a ring of stones that do not match, and logs leaned together over it
	part(b, mesh("fire_bed", func() -> Mesh: return MeshKit.column([[-0.10, 0.56, 0.56], [0.015, 0.50, 0.50], [0.05, 0.22, 0.22]], 14)), mat("burnt"))
	for k in 9:
		var a: float = TAU * k / 9.0 + 0.1 * sin(k * 3.7)
		var s: float = 0.15 + 0.035 * sin(k * 2.3)
		part(b, mesh("fire_stone%d" % (k % 3), func() -> Mesh: return MeshKit.blob(60 + k % 3, 0.24, 1.5, 0.45)), mat("old_stone"), Vector3(cos(a) * 0.56, 0.05, sin(a) * 0.56), Vector3(s * 1.25, s * 0.95, s), Vector3(0, -a, 0.1))
	for k2 in 5:
		var a2: float = TAU * k2 / 5.0 + 0.4
		var o := Vector3(cos(a2), 0, sin(a2))
		part(b, MeshKit.tube(PackedVector3Array([o * 0.44 + Vector3(0, 0.05, 0), o * 0.18 + Vector3(0, 0.24, 0), -o * 0.06 + Vector3(0, 0.44 + 0.05 * (k2 % 2), 0)]), [0.066, 0.060, 0.035], 7), mat("dark_wood"))
	part(b, mesh("fire_coals", func() -> Mesh: return MeshKit.blob(12, 0.35, 2.4, 0.5)), _fire_mat("coals"), Vector3(0, 0.08, 0), Vector3(0.27, 0.10, 0.27))
	for k3 in 7:
		var a3: float = k3 * 2.4
		var tall: float = [0.92, 0.62, 0.74, 0.46, 0.56, 0.40, 0.34][k3]
		var from := Vector3(cos(a3), 0, sin(a3)) * (0.0 if k3 == 0 else 0.06 + 0.022 * k3)
		var lean := Vector3(cos(a3), 0, sin(a3)) * 0.10
		var tongue := part(b, MeshKit.tube(MeshKit.bezier(from, from + lean * 0.9 + Vector3(0, tall * 0.35, 0), from - lean * 0.7 + Vector3(0, tall * 0.7, 0), from * 0.4 + lean * 0.5 + Vector3(0, tall, 0), 7), MeshKit.taper(8, Vector2(0.05, 0.05), Vector2(0.115, 0.115) * (0.6 + tall * 0.6), 0.3), 7), _fire_mat("flame"), Vector3(0, 0.10, 0))
		tongue.set_meta("nobake", true)            # (each flickers by itself)
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tongue.set_instance_shader_parameter("fire_phase", k3 * 1.9)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.25)
	l.light_energy = 1.6
	l.omni_range = 8.0
	l.position.y = 1.0
	l.add_to_group("flicker")
	b.add_child(l)
	cyl(b, 0.55, 0.32)
	b.add_to_group("campfire")       # solid to everybody but Ember, who may walk right into it (EmberPlayer._find_fires)


static func _fire_mat(id: String) -> ShaderMaterial:
	if not _mats.has("fire_" + id):
		var m: ShaderMaterial
		if id == "coals":
			m = Mats.toon(Color(0.95, 0.26, 0.05), {"emission": Color(1.7, 0.42, 0.05), "outline": 0.0, "grain": 0.6, "grain_scale": 9.0})
		else:
			m = Mats.flame(Color(1.0, 0.24, 0.03), Color(1.0, 0.80, 0.28), 1.7, 0.0)
		_mats["fire_" + id] = m
	return _mats["fire_" + id]


## A scarecrow in somebody's old coat.
static func scarecrow(area: Node3D, x: float, z: float, yaw: float) -> void:
	var b := body(area, gnd(area, x, z), yaw)
	part(b, MeshKit.column([[-0.2, 0.05, 0.05], [2.0, 0.04, 0.04]], 6), mat("wood"))
	part(b, MeshKit.column([[-0.8, 0.035, 0.035], [0.8, 0.035, 0.035]], 6), mat("wood"), Vector3(0, 1.45, 0), Vector3.ONE, Vector3(0, 0, PI / 2.0))
	part(b, MeshKit.column([[0.0, 0.30, 0.16], [0.7, 0.20, 0.13]], 10), cloth(Color(0.42, 0.30, 0.55)), Vector3(0, 0.85, 0))
	part(b, ball(), cloth(Color(0.86, 0.76, 0.52)), Vector3(0, 1.85, 0), Vector3(0.2, 0.22, 0.2))
	part(b, MeshKit.column([[0.10, 0.36, 0.36], [0.14, 0.20, 0.20], [0.34, 0.03, 0.03]], 12), mat("hay"), Vector3(0, 1.85, 0))
	cyl(b, 0.1, 1.9)


## A tall pole with a long pennant that streams in the wind.
static func pennant(area: Node3D, x: float, z: float, col: Color, hgt: float = 6.0, base_y: float = -1000.0) -> void:
	var g: Vector3 = gnd(area, x, z)
	if base_y > -999.0:
		g.y = base_y
	var b := body(area, g)
	part(b, MeshKit.column([[0.0, 0.07, 0.07], [hgt, 0.04, 0.04]], 6), mat("wood"))
	cyl(b, 0.08, minf(hgt, 3.0))
	var flap := WorldSway.new()
	flap.position = Vector3(0, hgt - 0.5, 0)
	flap.axis = Vector3.UP
	flap.amount = 0.35
	flap.rate = 1.3
	b.add_child(flap)
	part(flap, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.9, -0.08, 0), Vector3(1.8, 0.05, 0), Vector3(2.6, -0.1, 0)]), [Vector2(0.012, 0.42), Vector2(0.012, 0.34), Vector2(0.012, 0.22), Vector2(0.012, 0.03)], 6, Vector3.BACK), cloth(col))


# ---------------------------------------------------------------- baking

## Adds a surface to a mesh being merged. SurfaceTool forgets any mesh without an index once another has one,
## so those are given one first. Always merge through this.
## With `tinted`, one that has no vertex colours is given white ones: SurfaceTool would fill them in as black.
static func append(st: SurfaceTool, m: Mesh, surface: int, xf: Transform3D, tinted: bool = false) -> void:
	if m is ArrayMesh and not xf.basis.get_scale().is_equal_approx(Vector3.ONE):
		m = _rescaled(m as ArrayMesh, surface, xf.basis)
		surface = 0
	if tinted and not _has_colours(m, surface):
		var a: Array = m.surface_get_arrays(surface)
		var white := PackedColorArray()
		white.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		white.fill(Color.WHITE)
		a[Mesh.ARRAY_COLOR] = white
		var w := ArrayMesh.new()
		w.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m = w
		surface = 0
	if m is ArrayMesh and ((m as ArrayMesh).surface_get_format(surface) & Mesh.ARRAY_FORMAT_INDEX) == 0:
		var t := SurfaceTool.new()
		t.create_from(m, surface)
		t.index()
		st.append_from(t.commit(), 0, xf)
	else:
		st.append_from(m, surface, xf)


## A piece carries its own length and width (MeshKit): where it is merged larger or smaller than it was made, so are they.
static func _rescaled(m: ArrayMesh, surface: int, b: Basis) -> ArrayMesh:
	var has: int = Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_TEX_UV2
	if (m.surface_get_format(surface) & has) != has or m.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
		return m if surface == 0 and m.get_surface_count() == 1 else _only(m, surface)
	var arr: Array = m.surface_get_arrays(surface)
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var tan: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var last := Vector3.INF
	var more := Vector2.ZERO
	for i in uv2.size():
		if uv2[i].x < 256.0:
			continue
		var t := Vector3(tan[i * 4], tan[i * 4 + 1], tan[i * 4 + 2])
		if t != last or i % 6 == 0:
			last = t
			var side: Vector3 = n[i].cross(t)
			var kx: float = (b * t).length()
			var ky: float = (b * side.normalized()).length() if side.length_squared() > 0.01 else kx
			more = Vector2(roundf(log(maxf(kx, 0.001)) / log(2.0) * 16.0), roundf(log(maxf(ky, 0.001)) / log(2.0) * 64.0))
		var w: Vector2 = uv2[i].floor()
		var at: Vector2 = uv2[i] - w
		w.x = floorf(w.x / 256.0) * 256.0 + clampf(fmod(w.x, 256.0) + more.x, 0.0, 255.0)
		w.y = floorf(w.y / 1024.0) * 1024.0 + clampf(fmod(w.y, 1024.0) + more.y, 0.0, 1023.0)
		uv2[i] = w + at
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


static func _only(m: ArrayMesh, surface: int) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(m.surface_get_primitive_type(surface), m.surface_get_arrays(surface))
	return out


static func _tinted(meshes: Array) -> bool:
	for m: Mesh in meshes:
		for s in m.get_surface_count():
			if _has_colours(m, s):
				return true
	return false


static func _has_colours(m: Mesh, surface: int) -> bool:
	return m is ArrayMesh and ((m as ArrayMesh).surface_get_format(surface) & Mesh.ARRAY_FORMAT_COLOR) != 0


## Merges the plain mesh children of `root` into one mesh per material, so a prop built from fifty parts
## costs a handful of draws (and a handful of the renderer's per-instance slots) instead of fifty.
## Plain Node3D pivots underneath are baked each on their own, so anything that turns or sways still can.
## Children with a script, with children of their own, or tagged meta "nobake" are left alone.
static func bake(root: Node3D) -> void:
	var groups: Dictionary = {}       # material -> [MeshInstance3D]
	for c in root.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if mi.mesh == null or mi.get_child_count() > 0 or mi.get_script() != null or mi.has_meta("nobake") or mi.material_override == null or not mi.visible or Mats.is_fire(mi.material_override):
				continue
			var key: Material = mi.material_override
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(mi)
		elif c.get_class() == "Node3D" and c.get_script() == null and not c.has_meta("nobake"):
			bake(c as Node3D)
	for key2: Material in groups:
		var list: Array = groups[key2]
		if list.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var shadows: int = (list[0] as MeshInstance3D).cast_shadow
		var tinted: bool = _tinted(list.map(func(m: MeshInstance3D) -> Mesh: return m.mesh))
		for mi2: MeshInstance3D in list:
			for s in mi2.mesh.get_surface_count():
				append(st, mi2.mesh, s, mi2.transform, tinted)
			root.remove_child(mi2)
			mi2.free()
		var merged := MeshInstance3D.new()
		merged.mesh = st.commit()
		merged.material_override = key2
		merged.cast_shadow = shadows as GeometryInstance3D.ShadowCastingSetting
		root.add_child(merged)


## A body with nothing of its own to do: no script, or only that of wood that takes a blow and stands (Timber).
static func _plain(b: Node) -> bool:
	return b.get_script() == null or (b is Timber and not (b is WoodTree))


## Bakes every plain StaticBody3D standing directly in an area (huts, trees, walls, carts...).
static func bake_area(area: Node3D) -> void:
	for c in area.get_children():
		if c is StaticBody3D and _plain(c) and not c.has_meta("nobake"):
			bake(c as Node3D)


static func _gather(n: Node3D, xf: Transform3D, out: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if mi.mesh != null and mi.get_child_count() == 0 and mi.get_script() == null and not mi.has_meta("nobake") and mi.material_override != null and mi.visible and not Mats.is_fire(mi.material_override):
				out.append([mi, xf * mi.transform])
		elif c.get_class() == "Node3D" and c.get_script() == null and not c.has_meta("nobake"):
			_gather(c as Node3D, xf * (c as Node3D).transform, out)


## Goes one step further than bake_area: the meshes of ALL the plain static bodies in an area (from child
## index `from` on) are merged into one mesh per material per map cell. A keep built from eighty blocks, or a
## street of houses, then costs a few draws. Bodies keep their colliders. Trees whose crowns sway in the wind
## (`keep_crowns`) are left as they are; anything scripted is never touched.
static func merge_static(area: Node3D, keep_crowns: Array = [], from: int = 0, to: int = -1, cell: float = 64.0) -> Node3D:
	var groups: Dictionary = {}
	var kids: Array = area.get_children()
	for i in range(from, kids.size() if to < 0 else to):
		var b: Node = kids[i]
		if not (b is StaticBody3D) or not _plain(b) or b.has_meta("nobake"):
			continue
		var sways := false
		for c in b.get_children():
			if keep_crowns.has(c):
				sways = true
				break
		if sways:
			bake(b as Node3D)
			continue
		var found: Array = []
		_gather(b as Node3D, (b as Node3D).transform, found)
		for e: Array in found:
			var mi: MeshInstance3D = e[0]
			var xf: Transform3D = e[1]
			var centre: Vector3 = xf * mi.mesh.get_aabb().get_center()
			var key: Array = [mi.material_override, int(floor(centre.x / cell)), int(floor(centre.z / cell)), mi.cast_shadow]
			if not groups.has(key):
				groups[key] = []
			(groups[key] as Array).append(e)
	var holder := Node3D.new()
	holder.name = "Merged"
	area.add_child(holder)
	for key2: Array in groups:
		var list: Array = groups[key2]
		if list.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tinted: bool = _tinted(list.map(func(e3: Array) -> Mesh: return (e3[0] as MeshInstance3D).mesh))
		for e2: Array in list:
			var mi2: MeshInstance3D = e2[0]
			for s in mi2.mesh.get_surface_count():
				append(st, mi2.mesh, s, e2[1], tinted)
			mi2.get_parent().remove_child(mi2)
			mi2.free()
		var merged := MeshInstance3D.new()
		merged.mesh = st.commit()
		merged.material_override = key2[0]
		merged.cast_shadow = int(key2[3]) as GeometryInstance3D.ShadowCastingSetting
		holder.add_child(merged)
	return holder


## Small things are not drawn at all beyond `dist` metres (nobody can see a pot from across the field).
static func cull_beyond(n: Node, dist: float) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).visibility_range_end = dist
		(n as GeometryInstance3D).visibility_range_end_margin = 4.0
	for c in n.get_children():
		cull_beyond(c, dist)


## Applies sensible draw distances to every small scripted thing standing in an area.
static func cull_small_things(area: Node3D) -> void:
	for c in area.get_children():
		if c is CagedPhoenix or c is WorldThornback or c is Pot or c is WorldCache or c is Chest:
			cull_beyond(c, 80.0)
		elif c is Breakable:
			cull_beyond(c, 110.0)
		elif c is Villager or c is WorldFishing:
			cull_beyond(c, 110.0)
		elif c is Cinderling or c is Moth:
			cull_beyond(c, 120.0)
