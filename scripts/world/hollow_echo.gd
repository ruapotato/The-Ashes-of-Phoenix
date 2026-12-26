class_name HollowEcho
extends HollowGirl
## The other one again, on the far side of the bars, with nothing against anybody. She does whatever Ember does, the
## other way about, and as well as she can: walls stop her as they would anybody. But she only knows what Ember knew on
## the first day. When Ember goes to ash she stands and waits, and when Ember burns up she stands and waits.

var mirror_z := 0.0
var home := Vector3.ZERO
var awake := false
var _last := Vector3.INF


func _init() -> void:
	super()
	model.sword.visible = false
	model.shield.visible = false
	model.set_grip(false, false)


func _physics_process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	var go := Vector3.ZERO
	var held: bool = ember._ash > 0.0 or ember.hatching or ember.frozen or GameState.message_text != ""
	if awake and not held and _last != Vector3.INF:
		var step: Vector3 = ember.global_position - _last
		if HollowGirl.flat(step).length() < 0.4:       # (not if she has been put somewhere)
			go = Vector3(step.x, 0, -step.z) / maxf(delta, 0.001)
			if is_on_floor() and ember.velocity.y > 5.0:
				velocity.y = 6.0
	_last = ember.global_position
	velocity.x = go.x
	velocity.z = go.z
	velocity.y = velocity.y - 21.0 * delta if not is_on_floor() or velocity.y > 0.0 else -0.5
	move_and_slide()
	if go.length() > 0.4:
		rotation.y = lerp_angle(rotation.y, atan2(go.x, go.z), 1.0 - exp(-14.0 * delta))
	elif awake and not held:
		rotation.y = lerp_angle(rotation.y, PI - ember.rotation.y, 1.0 - exp(-6.0 * delta))
	model.animate(delta, HollowGirl.flat(get_real_velocity()).length() if is_on_floor() else 0.0, not is_on_floor(), velocity.y)
