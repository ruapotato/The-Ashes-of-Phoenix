class_name WorldLife
extends Node3D
## The living layer of an outdoor area: butterflies by day and fireflies by night, little birds that scatter
## when Ember runs at them, fish jumping, drifting clouds and their shadows, rain, ash-fall near the mountain,
## and the things that only come out after dark. `area` is any world node with height_at(x, z).
##
## cfg keys (all optional):
##   butterflies: int, fireflies: int, clouds: int
##   flocks: [Vector2, ...]            where small ground birds gather
##   fish: [centre: Vector2, radius, surface y]
##   water: [[centre: Vector2, radius], ...]   for the sound of water when she is near
##   ash: [centre: Vector2, inner radius, outer radius]   ash drifts down inside this
##   night_foes: [[Vector2, "moth" | "wisp" | "cinder"], ...]

static var weather := "clear"       # "clear" or "rain"; carries from one area to the next
static var weather_left := 150.0

var area: Node3D
var cfg: Dictionary
var night_foes_out: Array[Node3D] = []
var flocks: Array = []              # each: {home: Vector2, birds: [Node3D], state, t, vel: [Vector3]}
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _bfly: MultiMesh
var _bfly_node: MultiMeshInstance3D
var _bfly_data: Array = []          # [anchor: Vector3, phase, colour]
var _ffly: MultiMesh
var _ffly_node: MultiMeshInstance3D
var _ffly_data: Array = []
var _clouds: Array[MultiMeshInstance3D] = []
var _cloud_mat: ShaderMaterial
var _shade_y := -1e9                 # the height the shade is worked out for: hers, slowly
var _shades: Array[Decal] = []      # the soft shade each cloud lays on the land (see _build_clouds)
var _shade_dark := -1.0
var _rain: CPUParticles3D
var _ash: CPUParticles3D
var _fish: Node3D
var _fish_t := -1.0
var _fish_wait := 3.0
var _fish_from := Vector3.ZERO
var _fish_dir := Vector3.ZERO
var _ripple: MeshInstance3D
var _ripple_mat: StandardMaterial3D
var _slow := 0.0
var _night_now := false
var _main: Node


func _init(p_area: Node3D, p_cfg: Dictionary = {}) -> void:
	area = p_area
	cfg = p_cfg
	_rng.seed = 991
	_build_flutter()
	_build_clouds(int(cfg.get("clouds", 7)))
	_build_weather()
	for home: Vector2 in cfg.get("flocks", []):
		_build_flock(home)
	if cfg.has("fish"):
		_build_fish()


func _ready() -> void:
	_main = get_tree().get_first_node_in_group("main")
	_night_now = GameState.is_night()
	if _night_now:
		_spawn_night.call_deferred()
	GameState.night_changed.connect(_on_night)


func _on_night(night: bool) -> void:
	if night == _night_now:
		return
	_night_now = night
	if night:
		_spawn_night()
	else:
		for f in night_foes_out:
			if is_instance_valid(f):
				var tw := f.create_tween()
				tw.tween_property(f, "scale", Vector3.ONE * 0.01, 0.8)
				tw.tween_callback(f.queue_free)
		night_foes_out.clear()


func _spawn_night() -> void:
	for e: Array in cfg.get("night_foes", []):
		var p: Vector2 = e[0]
		var foe: Node3D
		match str(e[1]):
			"moth":
				foe = Moth.new()
				foe.position = Vector3(p.x, area.height_at(p.x, p.y) + 3.2, p.y)
			"wisp":
				foe = WorldWisp.new()
				foe.position = Vector3(p.x, area.height_at(p.x, p.y) + 1.4, p.y)
			_:
				foe = Cinderling.new()
				foe.position = Vector3(p.x, area.height_at(p.x, p.y) + 0.3, p.y)
		if foe is Cinderling:
			(foe as Cinderling).died.connect(GameState.note_kill.bind("cinderling"))
		area.add_child(foe)
		night_foes_out.append(foe)


func force_weather(w: String, seconds: float = 60.0) -> void:
	weather = w
	weather_left = seconds


# ---------------------------------------------------------------- butterflies and fireflies

func _build_flutter() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx: float in [1.0, -1.0]:
		for v: Vector3 in [Vector3(0, 0, 0.05), Vector3(sx * 0.13, 0, 0.11), Vector3(sx * 0.11, 0, -0.03), Vector3(0, 0, 0.05), Vector3(sx * 0.11, 0, -0.03), Vector3(sx * 0.07, 0, -0.10)]:
			st.set_normal(Vector3.UP)
			st.set_color(Color.WHITE)
			st.add_vertex(v)
	var wing_mat := StandardMaterial3D.new()
	wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wing_mat.vertex_color_use_as_albedo = true
	wing_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bfly = MultiMesh.new()
	_bfly.transform_format = MultiMesh.TRANSFORM_3D
	_bfly.use_colors = true
	_bfly.mesh = st.commit()
	_bfly.instance_count = int(cfg.get("butterflies", 22))
	var cols: Array[Color] = [Color(1.0, 0.75, 0.15), Color(1.0, 0.45, 0.15), Color(0.95, 0.95, 0.90), Color(0.55, 0.75, 1.0), Color(0.95, 0.55, 0.80)]
	for i in _bfly.instance_count:
		_bfly_data.append([Vector3(0, -500, 0), _rng.randf() * 20.0, cols[i % cols.size()]])
		_bfly.set_instance_color(i, cols[i % cols.size()])
		_bfly.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -500, 0)))
	_bfly_node = MultiMeshInstance3D.new()
	_bfly_node.multimesh = _bfly
	_bfly_node.material_override = wing_mat
	_bfly_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bfly_node.extra_cull_margin = 16000.0
	add_child(_bfly_node)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.22)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.billboard_keep_scale = true
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.vertex_color_use_as_albedo = true
	glow.albedo_color = Color(2.6, 2.4, 0.9)
	var dot_grad := Gradient.new()
	dot_grad.set_color(0, Color(1, 1, 1, 1))
	dot_grad.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = dot_grad
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.width = 32
	dot.height = 32
	glow.albedo_texture = dot
	_ffly = MultiMesh.new()
	_ffly.transform_format = MultiMesh.TRANSFORM_3D
	_ffly.use_colors = true
	_ffly.mesh = quad
	_ffly.instance_count = int(cfg.get("fireflies", 46))
	for i in _ffly.instance_count:
		_ffly_data.append([Vector3(0, -500, 0), _rng.randf() * 20.0])
		_ffly.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -500, 0)))
		_ffly.set_instance_color(i, Color(1, 1, 1, 0))
	_ffly_node = MultiMeshInstance3D.new()
	_ffly_node.multimesh = _ffly
	_ffly_node.material_override = glow
	_ffly_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ffly_node.extra_cull_margin = 16000.0
	add_child(_ffly_node)


func _anchor_near(ep: Vector3, min_d: float, max_d: float, lift: float) -> Vector3:
	var a: float = _rng.randf() * TAU
	var d: float = _rng.randf_range(min_d, max_d)
	var x: float = ep.x + sin(a) * d
	var z: float = ep.z + cos(a) * d
	return Vector3(x, area.height_at(x, z) + lift, z)


func _flutter(ep: Vector3) -> void:
	var day: float = GameState.daylight()
	var raining: bool = weather == "rain"
	_bfly_node.visible = day > 0.5 and not raining
	if _bfly_node.visible:
		for i in _bfly_data.size():
			var d: Array = _bfly_data[i]
			var anchor: Vector3 = d[0]
			var ph: float = d[1]
			if Vector2(anchor.x - ep.x, anchor.z - ep.z).length() > 30.0 or anchor.y < -100.0:
				anchor = _anchor_near(ep, 5.0, 26.0, 0.7)
				if anchor.y < -0.2 and cfg.has("fish"):
					anchor.y = 0.6          # over water they skim the surface
				d[0] = anchor
			var t: float = _t + ph
			var off := Vector3(sin(t * 0.7) * 1.6 + sin(t * 1.9) * 0.4, sin(t * 1.3) * 0.35 + 0.3, cos(t * 0.6) * 1.6 + cos(t * 2.3) * 0.4)
			var heading: float = atan2(cos(t * 0.7) * 1.1, -sin(t * 0.6))
			var fold: float = 0.25 + 0.75 * absf(sin(t * 17.0))
			var b := Basis(Vector3.UP, heading) * Basis.from_scale(Vector3(fold, 1.0, 1.0))
			_bfly.set_instance_transform(i, Transform3D(b, anchor + off + Vector3(0, (1.0 - fold) * 0.06, 0)))
	_ffly_node.visible = day < 0.35 and not raining
	if _ffly_node.visible:
		for i in _ffly_data.size():
			var d2: Array = _ffly_data[i]
			var anchor2: Vector3 = d2[0]
			var ph2: float = d2[1]
			if Vector2(anchor2.x - ep.x, anchor2.z - ep.z).length() > 26.0 or anchor2.y < -100.0:
				anchor2 = _anchor_near(ep, 3.0, 22.0, 0.9)
				d2[0] = anchor2
			var t2: float = _t * 0.6 + ph2
			var off2 := Vector3(sin(t2 * 0.9) * 1.2, sin(t2 * 1.7) * 0.5 + 0.3, cos(t2 * 0.7) * 1.2)
			_ffly.set_instance_transform(i, Transform3D(Basis.IDENTITY, anchor2 + off2))
			_ffly.set_instance_color(i, Color(1, 1, 1, clampf(sin(t2 * 2.4 + ph2) * 0.8 + 0.35, 0.0, 1.0) * (1.0 - smoothstep(0.1, 0.35, day))))


# ---------------------------------------------------------------- small birds

func _build_flock(home: Vector2) -> void:
	var body_mat: ShaderMaterial = WorldProps.mat("sparrow")
	var body: Mesh = WorldProps.mesh("sparrow_body", func() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		MeshKit.add(st, WorldProps.ball(), Transform3D(Basis.from_scale(Vector3(0.065, 0.07, 0.10)), Vector3(0, 0.09, 0)))
		MeshKit.add(st, WorldProps.ball(), Transform3D(Basis.from_scale(Vector3(0.045, 0.045, 0.05)), Vector3(0, 0.16, 0.08)))
		MeshKit.add(st, WorldProps.ball(), Transform3D(Basis.from_scale(Vector3(0.012, 0.012, 0.03)), Vector3(0, 0.155, 0.13)))
		return st.commit())
	var wing_mat: ShaderMaterial = WorldProps.mat("sparrow_wing")
	var wing: Mesh = WorldProps.mesh("sparrow_wing", func() -> Mesh:
		return MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.12, 0, -0.02), Vector3(0.24, 0, -0.06)]), [Vector2(0.06, 0.008), Vector2(0.055, 0.008), Vector2(0.01, 0.004)], 6, Vector3.BACK))
	var fl: Dictionary = {"home": home, "birds": [], "state": "ground", "t": 0.0, "vel": [], "hop": []}
	for k in _rng.randi_range(4, 6):
		var b := Node3D.new()
		var a: float = _rng.randf() * TAU
		var r: float = _rng.randf_range(0.3, 2.2)
		var x: float = home.x + sin(a) * r
		var z: float = home.y + cos(a) * r
		b.position = Vector3(x, area.height_at(x, z), z)
		b.rotation.y = _rng.randf() * TAU
		var bm := WorldProps.part(b, body, body_mat)
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bm.visibility_range_end = 48.0
		for sx: float in [1.0, -1.0]:
			var w := WorldProps.part(b, wing, wing_mat, Vector3(sx * 0.04, 0.12, 0), Vector3(sx, 1, 1))
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			w.visibility_range_end = 48.0
		add_child(b)
		(fl["birds"] as Array).append(b)
		(fl["vel"] as Array).append(Vector3.ZERO)
		(fl["hop"] as Array).append(_rng.randf() * 2.0)
	flocks.append(fl)


func _birds(delta: float, ember: CharacterBody3D) -> void:
	var ep: Vector3 = ember.global_position
	var run: float = Vector2(ember.velocity.x, ember.velocity.z).length()
	var night: bool = GameState.daylight() < 0.3
	for fl: Dictionary in flocks:
		var home: Vector2 = fl["home"]
		var birds: Array = fl["birds"]
		var vel: Array = fl["vel"]
		var hop: Array = fl["hop"]
		var dist: float = Vector2(ep.x - home.x, ep.z - home.y).length()
		fl["t"] = float(fl["t"]) + delta
		match str(fl["state"]):
			"ground":
				if night:
					fl["state"] = "gone"
					for b: Node3D in birds:
						b.visible = false
					continue
				if dist > 60.0:
					continue
				if (dist < 6.5 and run > 2.5) or dist < 2.5:
					fl["state"] = "fly"
					fl["t"] = 0.0
					if dist < 30.0:
						Sfx.play("swing", -16.0, 1.6)
					for i in birds.size():
						var bp: Vector3 = (birds[i] as Node3D).position
						var away := Vector3(bp.x - ep.x, 0, bp.z - ep.z).normalized().rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6))
						vel[i] = away * _rng.randf_range(6.0, 9.0) + Vector3(0, _rng.randf_range(4.0, 6.5), 0)
					continue
				for i in birds.size():
					var b2: Node3D = birds[i]
					hop[i] = float(hop[i]) - delta
					if float(hop[i]) <= 0.0:
						hop[i] = _rng.randf_range(0.4, 2.4)
						b2.rotation.y += _rng.randf_range(-1.2, 1.2)
						var f: Vector3 = b2.basis.z * 0.25
						var nx: float = b2.position.x + f.x
						var nz: float = b2.position.z + f.z
						if Vector2(nx - home.x, nz - home.y).length() < 3.0:
							b2.position = Vector3(nx, area.height_at(nx, nz), nz)
					# peck: dip forward now and then
					b2.rotation.x = maxf(0.0, sin(_t * 9.0 + i * 1.7) - 0.6) * 1.6 if float(hop[i]) > 1.0 else 0.0
					(b2.get_child(1) as Node3D).rotation.z = 1.3
					(b2.get_child(2) as Node3D).rotation.z = 1.3
			"fly":
				var tt: float = fl["t"]
				for i in birds.size():
					var b3: Node3D = birds[i]
					var v: Vector3 = vel[i]
					b3.position += v * delta
					v.y = move_toward(v.y, 1.2, 4.0 * delta)
					vel[i] = v
					b3.rotation = Vector3(-0.3, atan2(v.x, v.z), 0)
					var flap: float = sin(_t * 38.0 + i) * 0.9
					(b3.get_child(1) as Node3D).rotation.z = flap
					(b3.get_child(2) as Node3D).rotation.z = flap
				if tt > 5.0:
					fl["state"] = "gone"
					fl["t"] = 0.0
					for b4: Node3D in birds:
						b4.visible = false
			"gone":
				if not night and float(fl["t"]) > 9.0 and dist > 16.0:
					fl["state"] = "ground"
					for i in birds.size():
						var b5: Node3D = birds[i]
						var a: float = _rng.randf() * TAU
						var r: float = _rng.randf_range(0.3, 2.2)
						var x: float = home.x + sin(a) * r
						var z: float = home.y + cos(a) * r
						b5.position = Vector3(x, area.height_at(x, z), z)
						b5.rotation = Vector3(0, _rng.randf() * TAU, 0)
						b5.visible = true


# ---------------------------------------------------------------- fish

func _build_fish() -> void:
	_fish = Node3D.new()
	_fish.visible = false
	var silver := Mats.toon(Color(0.62, 0.74, 0.82), {"color2": Color(0.95, 0.80, 0.45), "gradient": 1.0, "spec": 0.9, "outline": 0.01})
	WorldProps.part(_fish, WorldProps.ball(), silver, Vector3.ZERO, Vector3(0.09, 0.14, 0.34))
	WorldProps.part(_fish, MeshKit.column([[0.0, 0.02, 0.02], [0.18, 0.02, 0.16]], 6), silver, Vector3(0, 0, -0.3), Vector3.ONE, Vector3(-PI / 2.0, 0, 0))
	add_child(_fish)
	_ripple_mat = StandardMaterial3D.new()
	_ripple_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ripple_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ripple_mat.albedo_color = Color(1, 1, 1, 0)
	_ripple = WorldProps.part(self, MeshKit.ring(1.0, 1.0, Vector2(0.06, 0.01), 28, 4), _ripple_mat)
	_ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _fish_jump(delta: float, ep: Vector3) -> void:
	var f: Array = cfg["fish"]
	var c: Vector2 = f[0]
	var y: float = f[2]
	if _fish_t < 0.0:
		_fish_wait -= delta
		if _fish_wait <= 0.0 and GameState.daylight() > 0.1:
			_fish_wait = _rng.randf_range(2.5, 7.0)
			# jump somewhere she can see: toward her side of the water
			var best := Vector3.ZERO
			var best_d: float = 1e9
			for k in 5:
				var a: float = _rng.randf() * TAU
				var r: float = sqrt(_rng.randf()) * (float(f[1]) - 6.0)
				var p := Vector3(c.x + sin(a) * r, y, c.y + cos(a) * r)
				if area.height_at(p.x, p.z) > y - 0.6:
					continue
				var d: float = p.distance_to(ep)
				if d < best_d and d > 5.0:
					best_d = d
					best = p
			if best_d < 1e8:
				_fish_from = best
				var a2: float = _rng.randf() * TAU
				_fish_dir = Vector3(sin(a2), 0, cos(a2))
				_fish_t = 0.0
				_fish.visible = true
				_splash(best, best_d)
		return
	_fish_t += delta
	var u: float = _fish_t / 0.9
	_fish.position = _fish_from + _fish_dir * u * 1.6 + Vector3(0, sin(u * PI) * 1.1, 0)
	_fish.rotation = Vector3(-cos(u * PI) * 1.1, atan2(_fish_dir.x, _fish_dir.z), 0)
	if u >= 1.0:
		_fish_t = -1.0
		_fish.visible = false
		_splash(_fish.position, _fish.position.distance_to(ep))


func _splash(at: Vector3, dist: float) -> void:
	if dist < 45.0:
		Sfx.play("splash", lerpf(-12.0, -30.0, dist / 45.0), _rng.randf_range(0.9, 1.2))
	_ripple.position = at + Vector3(0, 0.03, 0)
	_ripple.scale = Vector3(0.2, 1.0, 0.2)
	_ripple_mat.albedo_color = Color(1, 1, 1, 0.7)
	var tw := create_tween().set_parallel()
	tw.tween_property(_ripple, "scale", Vector3(1.8, 1.0, 1.8), 1.2)
	tw.tween_property(_ripple_mat, "albedo_color", Color(1, 1, 1, 0), 1.2)


# ---------------------------------------------------------------- sky: clouds, rain, ash

## The clouds themselves cast nothing into the sun's shadow map: a thing forty metres wide in there put half the country
## in black, hard-edged night, and took every other shadow with it. Their shade is a wide soft stain laid from above.
func _build_clouds(n: int) -> void:
	_cloud_mat = ShaderMaterial.new()
	_cloud_mat.shader = load("res://shaders/cloud.gdshader")
	_cloud_mat.set_shader_parameter("puff", _puff_tex())
	var ball := QuadMesh.new()
	ball.size = Vector2(2.0, 2.0)
	for k in n:
		var c := MultiMeshInstance3D.new()
		var w: float = _rng.randf_range(24.0, 42.0)
		c.multimesh = _heap(ball, w)
		c.material_override = _cloud_mat
		c.position = Vector3(_rng.randf_range(-230.0, 230.0), _rng.randf_range(62.0, 92.0), _rng.randf_range(-230.0, 230.0))
		c.rotation.y = _rng.randf() * TAU
		c.extra_cull_margin = 14.0
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
		_clouds.append(c)
		var d := Decal.new()
		d.texture_albedo = _shade_tex()
		d.size = Vector3(w * 2.6, 130.0, w * 1.9)
		d.rotation.y = c.rotation.y
		d.upper_fade = 0.02
		d.lower_fade = 0.02
		d.distance_fade_enabled = true
		d.distance_fade_begin = 130.0
		d.distance_fade_length = 60.0
		d.visible = false
		add_child(d)
		_shades.append(d)


## A heap of round puffs on a level foot, highest somewhere near the middle: big ones first, small ones round the edge and on top.
func _heap(ball: Mesh, w: float) -> MultiMesh:
	var spots: Array = []            # [where, how big]
	var peaks := [Vector2(_rng.randf_range(-0.25, 0.25), 1.0), Vector2(_rng.randf_range(0.3, 0.6) * (1.0 if _rng.randf() < 0.5 else -1.0), _rng.randf_range(0.45, 0.75))]
	for i in 26:
		var x: float = _rng.randf_range(-1.0, 1.0)
		var tall := 0.10
		for pk: Vector2 in peaks:
			tall = maxf(tall, pk.y * exp(-pow((x - pk.x) / 0.36, 2.0)))
		var r: float = w * lerpf(0.13, 0.25, tall) * _rng.randf_range(0.8, 1.15)
		var y: float = r * 0.55 + _rng.randf() * tall * w * 0.30
		spots.append([Vector3(x * w * 0.52, y, _rng.randf_range(-0.34, 0.34) * w * (1.0 - absf(x) * 0.6)), r])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = ball
	mm.instance_count = spots.size()
	for i in spots.size():
		var at: Vector3 = spots[i][0]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(spots[i][1])), at))
		mm.set_instance_custom_data(i, Color(_rng.randf(), clampf(at.y / (w * 0.36), 0.0, 1.0), 0.0, 0.0))
	return mm


static var _puff_image: ImageTexture

## One puff: thick in the middle, crumbling away to nothing round the edge.
static func _puff_tex() -> ImageTexture:
	if _puff_image == null:
		var n := FastNoiseLite.new()
		n.seed = 31
		n.frequency = 0.022
		n.fractal_octaves = 2
		var im := Image.create(128, 128, false, Image.FORMAT_L8)
		for y in 128:
			for x in 128:
				var r: float = Vector2(x - 63.5, y - 63.5).length() / 63.5
				var a: float = 1.0 - smoothstep(0.30, 0.94, r + n.get_noise_2d(x, y) * 0.22)
				im.set_pixel(x, y, Color.from_hsv(0.0, 0.0, a * (1.0 - smoothstep(0.90, 0.99, r))))
		im.generate_mipmaps()
		_puff_image = ImageTexture.create_from_image(im)
	return _puff_image


static var _shade_image: ImageTexture

## A stain with no edge to it anywhere, a little ragged, like the shade of something soft.
static func _shade_tex() -> ImageTexture:
	if _shade_image == null:
		var n := FastNoiseLite.new()
		n.seed = 12
		n.frequency = 0.028
		var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var r: float = Vector2(x - 63.5, y - 63.5).length() / 63.5 + n.get_noise_2d(x, y) * 0.30
				im.set_pixel(x, y, Color(0.05, 0.07, 0.16, (1.0 - smoothstep(0.15, 0.90, r)) * (1.0 - smoothstep(0.80, 0.98, Vector2(x - 63.5, y - 63.5).length() / 63.5))))
		im.generate_mipmaps()
		_shade_image = ImageTexture.create_from_image(im)
	return _shade_image


## Where the sun lays each cloud's shade on the land about her. It thins out toward evening, and there is none in rain.
func _shade(delta: float, ep: Vector3, day: float, raining: bool) -> void:
	var want: float = 0.0 if raining else 0.42 * smoothstep(0.55, 1.0, day)
	_shade_dark = want if _shade_dark < 0.0 else move_toward(_shade_dark, want, delta * 0.12)
	var sun: DirectionalLight3D = _main.get("_sun") as DirectionalLight3D if _main != null else null
	var up: Vector3 = sun.global_basis.z if sun != null else Vector3.UP
	# The light is turned only a few times a second, and a small turn of it moves a shade seventy metres below by half a
	# metre: so the way the sun stands is worked out afresh every frame (as long as it is the clock that turns it).
	if sun != null and _main.has_method("sun_turn"):
		var smooth: Vector3 = Basis.from_euler((_main.call("sun_turn", GameState.time_of_day) as Vector3) * (PI / 180.0)).z
		if smooth.dot(up) > 0.998:
			up = smooth
	# and it is laid at the height she has been at lately, not where she is: it is not to jump when she does
	_shade_y = ep.y if _shade_y < -1e8 else lerpf(_shade_y, ep.y, 1.0 - exp(-delta * 0.7))
	for i in _shades.size():
		var d: Decal = _shades[i]
		d.visible = _shade_dark > 0.005 and _clouds[i].visible
		if not d.visible:
			continue
		d.modulate.a = _shade_dark
		var c: Vector3 = _clouds[i].position
		var slant: Vector3 = up * ((c.y - _shade_y) / maxf(up.y, 0.35))
		# (it reaches well above and below her, but never up to the clouds)
		d.position = Vector3(c.x - slant.x, _shade_y - 10.0, c.z - slant.z)


func _build_weather() -> void:
	_rain = CPUParticles3D.new()
	_rain.emitting = false
	_rain.amount = 800
	_rain.lifetime = 0.75
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(13.0, 0.5, 13.0)
	_rain.direction = Vector3(0.12, -1, 0.04)
	_rain.spread = 2.0
	_rain.initial_velocity_min = 17.0
	_rain.initial_velocity_max = 21.0
	_rain.gravity = Vector3.ZERO
	var drop := QuadMesh.new()
	drop.size = Vector2(0.014, 0.42)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(0.80, 0.88, 1.0, 0.42)
	drop.material = dm
	_rain.mesh = drop
	_rain.local_coords = false
	add_child(_rain)
	_ash = CPUParticles3D.new()
	_ash.emitting = false
	_ash.amount = 260
	_ash.lifetime = 5.0
	_ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_ash.emission_box_extents = Vector3(16.0, 4.0, 16.0)
	_ash.direction = Vector3(0.3, -1, 0.1)
	_ash.spread = 25.0
	_ash.initial_velocity_min = 0.8
	_ash.initial_velocity_max = 1.8
	_ash.gravity = Vector3(0.3, -0.25, 0.1)
	var flake := QuadMesh.new()
	flake.size = Vector2(0.07, 0.07)
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.vertex_color_use_as_albedo = true
	flake.material = am
	_ash.mesh = flake
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.55, 0.2, 0.0))
	grad.add_point(0.12, Color(0.75, 0.70, 0.68, 0.85))
	grad.set_color(2, Color(0.5, 0.48, 0.48, 0.0))
	_ash.color_ramp = grad
	_ash.local_coords = false
	add_child(_ash)


## How far the cloud has come over, 0..1.
func _gloom() -> float:
	return float(_main.weather_dim) if _main and "weather_dim" in _main else (1.0 if weather == "rain" else 0.0)


## The cloud gathers first: not a drop falls until it has closed over, and the last of the rain is gone before it breaks.
func is_raining() -> bool:
	return weather == "rain" and _gloom() > 0.88


func _sky(delta: float, ep: Vector3) -> void:
	var day: float = GameState.daylight()
	var raining: bool = weather == "rain"
	var gloom: float = _gloom()
	var lit: Color = Color(0.13, 0.16, 0.29).lerp(Color(1.0, 0.97, 0.93), day).lerp(Color(0.52, 0.54, 0.60) * (0.2 + 0.8 * day), gloom)
	_cloud_mat.set_shader_parameter("lit", lit)
	_cloud_mat.set_shader_parameter("dim", lit * Color(0.70, 0.74, 0.86).lerp(Color(0.74, 0.76, 0.80), gloom))
	_cloud_mat.set_shader_parameter("thick", 1.0 - 0.85 * smoothstep(0.55, 1.0, gloom))       # (by then there is a lid of it over everything)
	for c in _clouds:
		c.position.x += delta * 2.6
		c.position.z += delta * 0.9
		if c.position.x - ep.x > 240.0:
			c.position.x -= 480.0
		if c.position.z - ep.z > 240.0:
			c.position.z -= 480.0
	_shade(delta, ep, day, raining)
	# weather turns now and then
	weather_left -= delta
	if weather_left <= 0.0:
		if raining:
			weather = "clear"
			weather_left = _rng.randf_range(150.0, 260.0)
		else:
			weather = "rain" if _rng.randf() < 0.45 else "clear"
			weather_left = _rng.randf_range(45.0, 75.0) if weather == "rain" else _rng.randf_range(90.0, 160.0)
	# it does not rain underground (grottoes, dens)
	var covered: bool = ep.y < area.height_at(ep.x, ep.z) - 1.2
	_rain.emitting = is_raining() and not covered
	_rain.global_position = ep + Vector3(0, 11.0, 0)
	if _main and "weather_dim" in _main:
		_main.weather_dim = move_toward(float(_main.weather_dim), 1.0 if raining else 0.0, delta * (0.13 if raining else 0.09))
	var ash_on := false
	if cfg.has("ash"):
		var az: Array = cfg["ash"]
		var ac: Vector2 = az[0]
		var d: float = Vector2(ep.x - ac.x, ep.z - ac.y).length()
		ash_on = d < float(az[2])
	_ash.emitting = ash_on and not covered
	_ash.global_position = ep + Vector3(0, 6.0, 0)


func _sounds(ep: Vector3) -> void:
	var water_db: float = -80.0
	for w: Array in cfg.get("water", []):
		var c: Vector2 = w[0]
		var d: float = maxf(0.0, Vector2(ep.x - c.x, ep.z - c.y).length() - float(w[1]))
		water_db = maxf(water_db, lerpf(-17.0, -40.0, clampf(d / 30.0, 0.0, 1.0)) if d < 30.0 else -80.0)
	GameState.sfx("set_bed", ["water", water_db])
	GameState.sfx("set_bed", ["rain", -17.0 if is_raining() else -80.0])


func _process(delta: float) -> void:
	var ember: CharacterBody3D = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if ember == null:
		return
	_t += delta
	var ep: Vector3 = ember.global_position
	_flutter(ep)
	_birds(delta, ember)
	_sky(delta, ep)
	if _fish:
		_fish_jump(delta, ep)
	_slow -= delta
	if _slow <= 0.0:
		_slow = 0.5
		_sounds(ep)
