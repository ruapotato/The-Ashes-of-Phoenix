class_name ShrineWarden
extends Warden
## The Stillwater Warden as it stands in the Mirrormere Shrine. Wet stone turns sword and fire alike.
## But when it rears up to strike, and for a breath after the blow, its chest stands open on the cold
## light inside: a bolt of fire put INTO the open core sets it burning, and while it burns the blade bites.
## Three blows and the pool in it puts the fire out again.

const BURN_TIME := 4.5

var burning := 0.0
var _burn_hits := 0
var _wasted := 0          # blows that slid off - after a few, Flick shouts the answer
var hint_given := false


func _init() -> void:
	super(Color(0.36, 0.50, 0.52), Color(0.4, 0.85, 1.0))
	hp = 9
	add_to_group("flare_target")


func core_open() -> bool:
	return _state == "windup" or _state == "slam" or _state == "recover"


## Fire landed at `at` (a bolt's impact, or the centre of a burst).
func on_flare(at: Vector3) -> void:
	if hp <= 0 or burning > 0.0 or at.distance_to(global_position + Vector3(0, 1.8, 0)) > 2.7:
		return
	if not core_open():
		Sfx.play("block", -6.0, 0.5)
		return
	burning = BURN_TIME
	_burn_hits = 0
	_state = "recover"
	_timer = BURN_TIME
	Sfx.play("flame", -2.0, 0.7)


func take_hit(_from: Node3D, _dmg: int) -> void:
	if _hurt > 0.0 or hp <= 0:
		return
	_hurt = 0.25
	if burning <= 0.0:
		Sfx.play("block", -8.0, 0.6)
		_wasted += 1
		return
	hp -= 1
	_burn_hits += 1
	if hp <= 4:
		shockwave = true
	if hp <= 0:
		burning = 0.0
		died.emit()
		var tw := create_tween()
		tw.tween_property(_body, "scale", Vector3(1.2, 0.05, 1.2), 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)
	elif _burn_hits >= 3:
		burning = 0.0
		_timer = 0.5
		Sfx.play("stone", -6.0, 1.3)


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return                      # it waits while she reads
	if burning > 0.0:
		burning = maxf(0.0, burning - delta)
	super(delta)
	if hp <= 0:
		return
	if not hint_given and _wasted >= 4:
		hint_given = true
		GameState.show_message("Flick: \"It's WET, Ember, you can't just hit it! Wait till its chest opens - and put FIRE in it!\"")
	if _hurt > 0.0:
		return
	if burning > 0.0:
		var f: float = 0.75 + 0.25 * sin(_t * 30.0)
		_core_mat.set_shader_parameter("emission", Color(4.0, 1.3, 0.2) * f)
	elif core_open():
		_core_mat.set_shader_parameter("emission", Color(2.2, 3.4, 4.0))
	else:
		_core_mat.set_shader_parameter("emission", _core * 0.9)
