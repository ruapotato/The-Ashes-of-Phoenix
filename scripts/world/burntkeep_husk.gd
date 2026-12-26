class_name BurntKeepHusk
extends CharacterBody3D
## THE ROUND - a suit of armour with nobody in it that is still walking the roof, because nobody told it to stop.
## Nothing she has will hurt it, and it does not hurry. It goes from one end of its round to the other over the
## stone bridge, for as long as there is a bridge. It looks straight ahead. It does not look down.

signal fell(where: Vector3)

var path: Array[Vector3] = []        # its round, from end to end
var gap := Vector2i(1, 2)            # the leg of it that is a bridge
var bridge: Broken
var state := "walk"                  # walk, wait, bash, fall
var speed := 1.7
var on_bridge := false
var _i := 0
var _dir := 1
var _t := 0.0
var _st := 0.0
var _hit := false
var _suit: BurntKeepArmour


func _init() -> void:
	add_to_group("enemy")
	collision_layer = 1
	collision_mask = 5
	_suit = BurntKeepArmour.new(0.55, true)
	_suit.give_shield(Color(0.30, 0.30, 0.34), Color(0.62, 0.56, 0.46))
	_suit.give_halberd()
	_suit.scale = Vector3.ONE * 1.12
	add_child(_suit)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.6, 0.3)
	lamp.light_energy = 1.3
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 1.9, 0.6)
	add_child(lamp)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 2.1
	cs.shape = cap
	cs.position.y = 1.05
	add_child(cs)


func take_hit(_from: Node3D, _dmg: int) -> void:
	Sfx.play("block", -6.0, 0.6)


## Which leg of its round it is on.
func leg() -> int:
	return _i if _dir > 0 else _i - 1


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return
	_t += delta
	_st += delta
	var ember: EmberPlayer = get_tree().get_first_node_in_group("player") as EmberPlayer
	if state == "fall":
		velocity.y -= 19.0 * delta
		rotation.x += 2.1 * delta
		global_position += velocity * delta
		_suit.walk(delta, 5.0)
		return
	if ember == null or path.size() < 2:
		return
	var goal: Vector3 = path[_i + _dir] if _i + _dir >= 0 and _i + _dir < path.size() else path[_i]
	on_bridge = leg() == gap.x and flat(goal - global_position).length() > 0.9 and flat(path[_i] - global_position).length() > 0.9
	if on_bridge and not bridge.on:
		state = "fall"
		remove_from_group("enemy")
		collision_layer = 0
		velocity = global_basis.z * 0.8 + Vector3(0, -1.0, 0)
		Sfx.play("swing", 0.0, 0.4)
		fell.emit(global_position)
		return
	var to: Vector3 = flat(ember.global_position - global_position)
	var level: bool = absf(ember.global_position.y - global_position.y) < 1.5
	match state:
		"walk":
			if level and to.length() < 2.3 and global_basis.z.dot(to.normalized()) > 0.0:
				state = "bash"
				_st = 0.0
				_hit = false
				return
			var step: Vector3 = flat(goal - global_position)
			# at the lip, with no bridge there, it stands to attention
			if leg() == gap.x and not on_bridge and (not bridge.on or bridge.busy):
				_suit.walk(delta, 0.0)
				_turn(step, delta)
				return
			if step.length() < 0.12:
				_i += _dir
				if _i + _dir < 0 or _i + _dir >= path.size():
					_dir = -_dir
					state = "wait"
					_st = 0.0
				return
			_turn(step, delta)
			if absf(angle_difference(rotation.y, atan2(step.x, step.z))) < 0.35:
				global_position += step.normalized() * minf(speed * delta, step.length())
				_suit.walk(delta, speed)
			else:
				_suit.walk(delta, 0.4)
		"wait":
			_suit.walk(delta, 0.0)
			if _st > 1.4:
				state = "walk"
		"bash":
			_turn(to, delta)
			_suit.walk(delta, 0.0, clampf(_st / 0.6, 0.0, 1.0) if _st < 0.7 else 0.0, 1.0)
			if _st > 0.72 and not _hit:
				_hit = true
				Sfx.play("swing", -2.0, 0.5)
				if level and to.length() < 2.7 and global_basis.z.dot(to.normalized()) > 0.2:
					ember.hurt(1, global_position)
			if _st > 1.5:
				state = "walk"


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


func _turn(to: Vector3, delta: float) -> void:
	if to.length() > 0.05:
		rotation.y = rotate_toward(rotation.y, atan2(to.x, to.z), 2.6 * delta)
