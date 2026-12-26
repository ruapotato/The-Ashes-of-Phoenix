class_name Mats
extends RefCounted
## Material factory. All materials are generated from shader code at runtime.

static var _shaders: Dictionary = {}


static func _toon_shader(double_sided: bool) -> Shader:
	var key: String = "toon_ds" if double_sided else "toon"
	if not _shaders.has(key):
		var src: Shader = load("res://shaders/toon.gdshader")
		if double_sided:
			var s := Shader.new()
			s.code = src.code.replace("//RENDER_MODE", "render_mode cull_disabled;")
			_shaders[key] = s
		else:
			_shaders[key] = src
	return _shaders[key]


## opts: color2, gradient, grad_pow, emission, emission_grad, rim, rim_color,
##       spec, outline (width, 0 = none), outline_color, double_sided
static func toon(color: Color, opts: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _toon_shader(opts.get("double_sided", false))
	m.set_shader_parameter("albedo", color)
	if opts.has("color2"):
		m.set_shader_parameter("albedo2", opts["color2"])
		m.set_shader_parameter("gradient", opts.get("gradient", 1.0))
	for k: String in ["grad_pow", "emission", "emission_grad", "rim", "rim_color", "spec", "shade_soft", "under_shade", "tile_size", "grain", "grain_scale", "moss", "moss_amount"]:
		if opts.has(k):
			m.set_shader_parameter(k, opts[k])
	var w: float = opts.get("outline", 0.006)
	if w > 0.0:
		var o := ShaderMaterial.new()
		o.shader = load("res://shaders/outline.gdshader")
		o.set_shader_parameter("width", w)
		o.set_shader_parameter("color", opts.get("outline_color", Color(0.13, 0.04, 0.03)))
		m.next_pass = o
	return m


## Lava and slag: crust drifting on the glow (shaders/molten.gdshader). `flow` is the way it runs, metres a second.
static func molten(flow: Vector2 = Vector2(0.05, 0.11), size: float = 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/molten.gdshader")
	m.set_shader_parameter("flow", flow)
	m.set_shader_parameter("size", size)
	return m


static func is_fire(m: Material) -> bool:
	return m is ShaderMaterial and (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader.resource_path == "res://shaders/fire.gdshader"


static func eye(side: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/eye.gdshader")
	m.set_shader_parameter("side", side)
	return m


## Flame palette shared by hair, feathers and the true phoenixes. With no outline it is not a likeness of fire
## but fire itself: it burns (shaders/fire.gdshader), and Ember can warm herself in it (EmberPlayer.in_fire).
static func flame(root: Color, tip: Color, glow: float = 1.6, outline: float = 0.006) -> ShaderMaterial:
	if outline <= 0.0:
		var f := ShaderMaterial.new()
		f.shader = load("res://shaders/fire.gdshader")
		f.set_shader_parameter("albedo", root)
		f.set_shader_parameter("albedo2", tip)
		f.set_shader_parameter("glow", glow)
		return f
	return toon(root, {
		"color2": tip, "gradient": 1.0, "grad_pow": 1.4,
		"emission": Color(tip.r * glow, tip.g * glow, tip.b * glow), "emission_grad": 1.0,
		"rim": 0.5, "rim_color": Color(1.0, 0.7, 0.3), "outline": outline,
		"outline_color": Color(0.30, 0.03, 0.02),
	})
