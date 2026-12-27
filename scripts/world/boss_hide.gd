class_name BossHide
extends RefCounted
## The skins of the softer great ones (shaders/boss_hide.gdshader): lint, feathers, wax, cloth.

enum { LINT, FEATHER, WAX, CLOTH }


static func make(kind: int, col: Color, opts: Dictionary = {}, outline: float = 0.012) -> ShaderMaterial:
	var m: ShaderMaterial = Mats.toon(col, {"outline": outline})
	return turn(m, kind, opts)


## Gives a toon material one of these skins instead, wherever it is worn already. Its colours and its outline stay.
static func turn(m: ShaderMaterial, kind: int, opts: Dictionary = {}) -> ShaderMaterial:
	m.shader = load("res://shaders/boss_hide.gdshader")
	m.set_shader_parameter("kind", kind)
	for k: String in opts:
		m.set_shader_parameter(k, opts[k])
	return BossBody.skin(m)


## A nap standing off it, `far` metres deep.
static func fuzz(m: ShaderMaterial, far: float, density: float = 16.0) -> void:
	var on: ShaderMaterial = m
	for k in 3:
		var f := ShaderMaterial.new()
		f.shader = load("res://shaders/boss_fuzz.gdshader")
		f.set_shader_parameter("far", far * (k + 1) / 3.0)
		f.set_shader_parameter("thin", 0.42 + 0.14 * k)
		f.set_shader_parameter("density", density)
		on.next_pass = BossBody.skin(f)
		on = f
