class_name Mats
extends RefCounted
## Material factory. All materials are generated from shader code at runtime.

static var _shaders: Dictionary = {}


## What a thing can be made of: the surfaces drawn in shaders/surface.gdshaderinc, by the numbers they have there.
const KINDS: Dictionary = {
	"none": 0, "wood": 1, "paint": 2, "stone": 3, "masonry": 4, "flags": 5, "plaster": 6, "roof": 7, "slate": 8, "thatch": 9, "straw": 10,
	"cloth": 11, "rug": 12, "wicker": 13, "rope": 14, "leather": 15, "metal": 16, "pottery": 17, "earth": 18, "sand": 19, "turf": 20,
	"bark": 21, "net": 22, "char": 23, "ground": 24}


static func _toon_shader(double_sided: bool, kind: int = 0) -> Shader:
	var key: String = "toon%d%s" % [kind, "_ds" if double_sided else ""]
	if not _shaders.has(key):
		var src: Shader = load("res://shaders/toon.gdshader")
		if double_sided or kind > 0:
			var s := Shader.new()
			var code: String = src.code
			if double_sided:
				code = code.replace("//RENDER_MODE", "render_mode cull_disabled;")
			if kind > 0:
				code = code.replace("//KIND", "#define KIND %d //" % kind)
			s.code = code
			_shaders[key] = s
		else:
			_shaders[key] = src
	return _shaders[key]


## What something is made of when nobody has said ("kind" in opts): most of the game was painted with one noise and told apart by
## its colour alone, and by its colour we can still tell. Whatever glows, is painted by its vertices or is a leaf stays plain.
static func _guess(c: Color, opts: Dictionary) -> String:
	var tile: float = opts.get("tile_size", 0.0)
	var grain: float = opts.get("grain", 0.0)
	var e: Color = opts.get("emission", Color.BLACK)
	if (grain <= 0.0 and tile <= 0.0) or maxf(e.r, maxf(e.g, e.b)) > 0.3 or c.is_equal_approx(Color.WHITE) or opts.has("outline_color"):
		return "none"
	if tile > 0.0:
		return "masonry"
	var fine: float = opts.get("grain_scale", 2.0)
	var line: float = opts.get("outline", 0.006)
	var hue: float = c.h * 360.0
	if float(opts.get("spec", 0.0)) >= 0.3:
		return "metal"
	if bool(opts.get("double_sided", false)) or (is_equal_approx(line, 0.01) and is_equal_approx(grain, 0.25) and is_equal_approx(fine, 6.0)):
		return "cloth"
	if maxf(c.r, maxf(c.g, c.b)) < 0.12:
		return "none"
	if c.s < 0.36:
		return "stone" if fine < 9.0 else "none"
	if hue < 13.0 or hue > 52.0:
		return "none" if hue > 52.0 and hue < 170.0 else "paint"
	if fine >= 12.0:
		return "rope" if hue > 28.0 else "none"
	if hue < 24.0 and c.v > 0.62:
		return "pottery"
	if hue > 35.0 and c.s > 0.55 and c.v > 0.74:
		return "straw"
	return "bark" if line >= 0.02 and fine <= 4.0 and c.v < 0.6 else "wood"


## opts: color2, gradient, grad_pow, emission, emission_grad, rim, rim_color,
##       spec, outline (width, 0 = none), outline_color, double_sided,
##       kind (one of KINDS: what it is made of), unit (metres: how wide a board is, how tall two courses are, a tile, a layer of
##       thatch; -1 for a beam that is all one piece), relief (how strongly it is drawn, 1 = usual)
static func toon(color: Color, opts: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var made_of: String = opts["kind"] if opts.has("kind") else _guess(color, opts)
	m.shader = _toon_shader(opts.get("double_sided", false), KINDS[made_of])
	m.set_meta("made_of", made_of)          # (what a blade hears when it meets it: HitSurface)
	m.set_shader_parameter("albedo", color)
	if made_of != "none":
		m.set_shader_parameter("unit", opts.get("unit", opts.get("tile_size", 0.0)))
		m.set_shader_parameter("relief", opts.get("relief", 1.0))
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
