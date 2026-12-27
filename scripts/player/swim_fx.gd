class_name SwimFx
extends Node3D
## What the water shows of Ember: a wake behind her, a ripple when she stays put, spray on the surface, steam off her burning hair, bubbles
## below, and the murk that closes in when the camera itself goes under.

const RINGS := 8

var _rings: Array[MeshInstance3D] = []
var _age: Array[float] = []
var _n := 0
var _next := 0.0
var _spray: CPUParticles3D
var _steam: CPUParticles3D
var _bubbles: CPUParticles3D
var _murk: MeshInstance3D
var _murk_mat: ShaderMaterial
var murk := 0.0


func _init() -> void:
	top_level = true
	var ring_mesh: ArrayMesh = MeshKit.ring(1.0, 1.0, Vector2(0.01, 0.05), 28)
	for k in RINGS:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.9, 0.97, 1.0, 0.0)
		m.render_priority = 1
		var mi := MeshInstance3D.new()
		mi.mesh = ring_mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_rings.append(mi)
		_age.append(9.0)
	_spray = _puffs(Color(0.92, 0.98, 1.0, 0.9), 0.07, 46, 0.6)
	_spray.one_shot = true
	_spray.explosiveness = 0.95
	_spray.spread = 38.0
	_spray.initial_velocity_min = 1.5
	_spray.initial_velocity_max = 4.2
	_spray.gravity = Vector3(0, -11.0, 0)
	_spray.emission_sphere_radius = 0.3
	_steam = _puffs(Color(0.95, 0.96, 1.0, 0.20), 0.24, 14, 1.4)
	_steam.gravity = Vector3(0, 0.5, 0)
	_steam.initial_velocity_max = 0.4
	_steam.emission_sphere_radius = 0.12
	_bubbles = _puffs(Color(0.85, 0.97, 1.0, 0.75), 0.05, 26, 1.3)
	_bubbles.gravity = Vector3(0, 1.8, 0)
	_bubbles.initial_velocity_max = 0.5
	_bubbles.emission_sphere_radius = 0.18
	# the murk: a screen-filling pane that thickens with distance (render priority: over the water sheet)
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 tint : source_color = vec3(0.05, 0.26, 0.33);
uniform float amount = 0.0;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float dist = length(v.xyz / v.w);
	ALBEDO = tint;
	ALPHA = clamp(1.0 - exp(-dist * 0.075), 0.0, 0.95) * amount;
}"""
	_murk_mat = ShaderMaterial.new()
	_murk_mat.shader = sh
	_murk_mat.render_priority = 100
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_murk = MeshInstance3D.new()
	_murk.mesh = quad
	_murk.material_override = _murk_mat
	_murk.extra_cull_margin = 16384.0
	_murk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_murk.visible = false
	add_child(_murk)


func _puffs(col: Color, size: float, count: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.local_coords = false
	p.amount = count
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = 60.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, col)
	fade.set_color(1, Color(col.r, col.g, col.b, 0.0))
	p.color_ramp = fade
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = g
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 32
	dot.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = dot
	m.render_priority = 2
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = m
	p.mesh = q
	add_child(p)
	return p


const TRAIL := 44
const WAKE_LIFE := 2.2

var _trail: Array = []                  # where she has been: [where, which way she went, seconds ago, how fast]
var _wake_mesh := ImmediateMesh.new()
var _wake_look: MeshInstance3D
var _was_at := Vector3.INF

## Two lines of broken water that open out behind her from her shoulders, and the churned strip her feet leave between them.
func _wake(delta: float, on: bool, moving: float, at: Vector3) -> void:
	if _wake_look == null:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/wake.gdshader")
		m.render_priority = 1
		_wake_look = MeshInstance3D.new()
		_wake_look.mesh = _wake_mesh
		_wake_look.material_override = m
		_wake_look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wake_look.top_level = true
		add_child(_wake_look)
	for e: Array in _trail:
		e[2] = float(e[2]) + delta
	while not _trail.is_empty() and float((_trail[0] as Array)[2]) > WAKE_LIFE:
		_trail.pop_front()
	if on and _was_at != Vector3.INF and _was_at.distance_to(at) > 3.0:
		_trail.clear()
	if on and moving > 0.2:
		var step: Vector3 = at - _was_at if _was_at != Vector3.INF else Vector3.ZERO
		step.y = 0.0
		if (_trail.is_empty() or (at - ((_trail[-1] as Array)[0] as Vector3)).length() > 0.12) and step.length() > 0.0005:
			_trail.append([at, step.normalized(), 0.0, clampf(moving, 0.0, 1.0)])
			if _trail.size() > TRAIL:
				_trail.pop_front()
	_was_at = at if on else Vector3.INF
	_wake_mesh.clear_surfaces()
	_wake_look.visible = _trail.size() > 2
	if not _wake_look.visible:
		return
	_wake_look.global_transform = Transform3D(Basis.IDENTITY, (_trail[-1] as Array)[0])
	var o: Vector3 = _wake_look.global_position
	# [side, inner and outer edge from the middle at birth, how far each moves out, how white]
	for arm: Array in [[1.0, 0.17, 0.27, 0.50, 0.66, 0.62], [-1.0, 0.17, 0.27, 0.50, 0.66, 0.62], [0.0, -0.12, 0.12, -0.14, 0.14, 0.36]]:
		_wake_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for e: Array in _trail:
			var way: Vector3 = e[1]
			var side: Vector3 = Vector3(way.z, 0, -way.x) * (float(arm[0]) if float(arm[0]) != 0.0 else 1.0)
			var age: float = e[2]
			var fade: float = float(arm[5]) * float(e[3]) * pow(1.0 - age / WAKE_LIFE, 1.3) * smoothstep(0.0, 0.25, age + 0.06)
			var out: float = 1.0 - exp(-age * 0.9)          # (it slows as it spreads)
			for edge in 2:
				_wake_mesh.surface_set_color(Color(1, 1, 1, clampf(fade, 0.0, 1.0)))
				_wake_mesh.surface_set_uv(Vector2(edge, 0.0))
				_wake_mesh.surface_add_vertex((e[0] as Vector3) - o + side * (float(arm[1 + edge]) + float(arm[3 + edge]) * out))
		_wake_mesh.surface_end()


func ring(at: Vector3) -> void:
	var k: int = _n % RINGS
	_n += 1
	_age[k] = 0.0
	_rings[k].global_position = at


## She breaks the surface, going in or coming out; hard is 0..1.
func splash(at: Vector3, hard: float) -> void:
	_spray.global_position = at
	_spray.initial_velocity_max = 2.4 + 3.0 * hard
	_spray.restart()
	ring(at + Vector3(0, 0.02, 0))
	Sfx.play("splash", lerpf(-15.0, -5.0, hard), lerpf(1.25, 0.85, hard))


## Every frame. surface is the water's level here, or -INF on dry land; head is where her hair burns.
func tick(delta: float, swimming: bool, under: bool, moving: float, surface: float, head: Vector3, cam: Camera3D, cam_wet: bool) -> void:
	for i in RINGS:
		if _age[i] < 1.5:
			_age[i] += delta
			var t: float = _age[i] / 1.5
			_rings[i].scale = Vector3.ONE * lerpf(0.35, 1.35, t)
			(_rings[i].material_override as StandardMaterial3D).albedo_color.a = 0.32 * maxf(0.0, 1.0 - t)
			_rings[i].visible = t < 1.0
	_wake(delta, swimming and not under and surface > -INF, moving, Vector3(head.x, surface + 0.025, head.z))
	_next -= delta
	if swimming and not under and moving <= 0.2 and _next <= 0.0 and surface > -INF:      # keeping her place: a ripple now and then
		_next = 1.6
		ring(Vector3(head.x, surface + 0.02, head.z))
	_steam.emitting = swimming and not under
	_steam.global_position = head + Vector3(0, 0.15, 0)
	_bubbles.emitting = swimming and under
	_bubbles.global_position = head
	murk = move_toward(murk, 1.0 if cam_wet else 0.0, delta * 9.0)
	_murk.visible = murk > 0.01
	_murk_mat.set_shader_parameter("amount", murk)
	if cam:
		_murk.global_position = cam.global_position
