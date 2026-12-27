class_name AshBake
extends StaticBody3D
## Packed ash, stopping something up. It cannot be dug: it runs back. But a breath of fire turns it to glass, and glass will let
## light through, and can be looked through, and can be broken - by coming down hard on it.
##
##   AshBake.new(id, mesh, shape)   what it looks like and what it is to bump into; add it where it goes
##   b.runs = true                  broken, it fills up again (there is more ash behind it)
##   changed(state)                 ASH, GLASS or OPEN

signal changed(state: int)

enum { ASH, GLASS, OPEN }

const HEAR := 3.4                      # how near the fire has to be

var id: String
var state := ASH
var runs := false
var centre := Vector3.ZERO
var hear := HEAR
var _ash: MeshInstance3D
var _glass: MeshInstance3D
var _mat: ShaderMaterial
var _shape: CollisionShape3D
var _knocks := 0
var _refill := 0.0
var _said := 0.0
var _crumbs: CPUParticles3D


func _init(p_id: String, mesh: Mesh, shape: CollisionShape3D, p_centre: Vector3 = Vector3.ZERO) -> void:
	id = p_id
	centre = p_centre
	add_to_group("flare_target")
	set_meta("nobake", true)
	_ash = WorldProps.part(self, mesh, AshKit.mat("packed"))
	_mat = AshKit.glass(0.36)
	_glass = WorldProps.part(self, mesh, _mat)
	_glass.visible = false
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shape = shape
	add_child(shape)
	_crumbs = FoeKit.motes(Color(0.70, 0.68, 0.67), 14, 0.5, 0.06, 1.5)
	_crumbs.position = centre
	_crumbs.emission_sphere_radius = 0.9
	_crumbs.visibility_range_end = 22.0
	add_child(_crumbs)


func _ready() -> void:
	_crumbs.emitting = state == ASH


func become(s: int, quiet: bool = false) -> void:
	state = s
	_ash.visible = s == ASH
	_glass.visible = s == GLASS
	_shape.set_deferred("disabled", s == OPEN)
	_knocks = 0
	_mat.set_shader_parameter("cracked", 0.0)
	if is_inside_tree():
		_crumbs.emitting = s == ASH
	if not quiet:
		changed.emit(s)


func on_flare(at: Vector3) -> void:
	if state != ASH or at.distance_to(to_global(centre)) > hear:
		return
	become(GLASS)
	Sfx.play("flare", -8.0, 0.7)
	Sfx.play("ring", -10.0, 1.6)
	_mat.set_shader_parameter("heat", 1.0)
	create_tween().tween_method(func(h: float) -> void: _mat.set_shader_parameter("heat", h), 1.0, 0.0, 2.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


func take_hit(from: Node3D, dmg: int) -> void:
	if state == ASH:
		if from != null and from.global_position.distance_to(to_global(centre)) < 4.0:
			FoeKit.puff_in(self, to_global(centre), Color(0.66, 0.64, 0.63), 14, 1.6)
			Sfx.play("rustle", -8.0, 0.7)
			if _said <= 0.0 and not GameState.flag("al_dig_told"):
				_said = 20.0
				GameState.flags["al_dig_told"] = true
				GameState.show_message("You put your sword into the ash, but when you pull it out, the hole closes again.\n\nFlick: \"Digging doesn't work. The ash just comes back.\"")
		return
	if state != GLASS:
		return
	if dmg >= 2:
		shatter()
		return
	_knocks += 1
	Sfx.play("ring", -12.0, 2.0 + 0.1 * _knocks)
	_mat.set_shader_parameter("cracked", minf(1.0, 0.35 * _knocks))
	if _knocks == 3 and not GameState.flag("al_knock_told"):
		GameState.flags["al_knock_told"] = true
		GameState.show_message("You hit the glass, but it does not break.\n\nFlick: \"Hit it harder! Jump, and come down on it!\"\n\n(In mid-air, press {attack}.)")


func shatter() -> void:
	Sfx.play("shatter", -2.0, 0.9)
	Sfx.play("ring", -9.0, 0.7)
	for k in 2:
		FoeKit.puff_in(get_parent(), to_global(centre) + Vector3(0, 0.4 * k, 0), Color(0.74, 0.90, 0.86), 26, 3.6, 0.10)
	if runs:
		_refill = 2.6
	become(OPEN)


func _process(delta: float) -> void:
	_said = maxf(0.0, _said - delta)
	if _refill > 0.0:
		_refill -= delta
		if _refill <= 0.0:
			become(ASH)
			Sfx.play("rustle", -7.0, 0.5)
