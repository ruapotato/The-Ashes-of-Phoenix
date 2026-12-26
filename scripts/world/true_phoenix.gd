class_name TruePhoenix
extends CharacterBody3D
## Wandering true phoenix. It pecks about, keeps loosely with its flock, scurries from running feet and
## roosts at night. Harmless... as long as you leave them alone. They keep count: the third blow in a
## short while brings the whole flock down on you - and a few more out of the sky besides.

const STRIKES_TO_ANGER := 3
const FORGIVE_AFTER := 45.0     # seconds without a blow before the count is forgotten

static var strikes := 0         # blows the flock is holding against Ember
static var _last_strike_ms := 0
static var retaliations := 0    # how many times the flock has come for her (for Flick's remarks)

var model: PhoenixModel
var chick := false              # small, cheeping, never angry
var avenger := false            # came out of the sky to join a retaliation; leaves when it is over
var herd := false               # part of the herding game: shies from Ember from further away
var roam := 6.0                 # how far it strays from where it was put
var _dir := Vector3.ZERO
var _timer := 0.0
var _home := Vector3.ZERO
var _flap := 0.0
var _angry := 0.0
var _peck := 0.0
var _pecking := 0.0             # > 0 while head-down pecking at the ground
var _scare := 0.0
var _far := false
var _far_check := 0.0               # > 0 while fleeing after being struck


func _ready() -> void:
	add_to_group("phoenix")
	collision_mask = 5
	model = PhoenixModel.new()
	if chick:
		model.scale = Vector3.ONE * 0.5
	add_child(model)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.25 if not chick else 0.14
	cs.shape = sh
	cs.position.y = 0.27 if not chick else 0.15
	add_child(cs)
	_home = global_position
	_timer = randf() * 2.0
	rotation.y = randf() * TAU
	if avenger:
		_angry = 12.0


## Strike a true phoenix and every one of them nearby remembers it.
func take_hit(_from: Node3D, _dmg: int) -> void:
	velocity.y = 5.0
	if chick or _angry > 0.0:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_strike_ms > int(FORGIVE_AFTER * 1000.0):
		strikes = 0
	_last_strike_ms = now
	strikes += 1
	Sfx.play("cluck", -8.0, randf_range(0.9, 1.15))
	if strikes >= STRIKES_TO_ANGER:
		strikes = 0
		retaliate()
		return
	_scare = 2.5
	get_tree().call_group("phoenix", "startle", global_position)
	if strikes == 1:
		GameState.show_message("Flick: \"Don't. DON'T. They keep count, Ember. Everybody knows they keep count.\"")
	else:
		GameState.show_message("Flick: \"That's twice. I'm not in your hair. I was never in your hair. I don't know you.\"")


## The whole flock turns on Ember, and reinforcements drop out of the sky.
func retaliate() -> void:
	retaliations += 1
	get_tree().call_group("phoenix", "enrage", 12.0)
	var target: Node3D = get_tree().get_first_node_in_group("player")
	var host: Node = get_parent()
	if target and host:
		for k in 7:
			var b := TruePhoenix.new()
			b.avenger = true
			var a: float = TAU * k / 7.0 + randf()
			host.add_child(b)
			b.global_position = target.global_position + Vector3(sin(a) * randf_range(5.0, 9.0), randf_range(7.0, 11.0), cos(a) * randf_range(5.0, 9.0))
	Sfx.play("cluck", -4.0, 0.7)
	GameState.show_message("Every true phoenix in earshot lifts its head at once.\n\nThen the sky is full of wings.")


func enrage(seconds: float) -> void:
	if not chick:
		_angry = seconds


## She went down (Main.respawn): honour is satisfied, and it stops there and then.
func forgive() -> void:
	strikes = 0
	if _angry <= 0.0:
		return
	if avenger:
		_angry = 0.001           # its next step takes it back into the sky
	else:
		_angry = 0.0
		_peck = 0.0
		velocity = Vector3.ZERO
		_timer = 0.0


## A flockmate was struck nearby: scatter.
func startle(from: Vector3) -> void:
	if _angry <= 0.0 and global_position.distance_to(from) < 9.0:
		_scare = maxf(_scare, 1.6)


func is_angry() -> bool:
	return _angry > 0.0


func _physics_process(delta: float) -> void:
	# far from Ember they neither move nor draw (the field has a lot of them)
	_far_check -= delta
	if _far_check <= 0.0:
		_far_check = 0.5
		var who: Node3D = get_tree().get_first_node_in_group("player")
		_far = who != null and _angry <= 0.0 and who.global_position.distance_to(global_position) > 75.0
		model.visible = not _far
	if _far:
		return
	if _angry > 0.0:
		_angry -= delta
		_peck = maxf(0.0, _peck - delta)
		model.rotation.x = 0.0
		var target: Node3D = get_tree().get_first_node_in_group("player")
		if target:
			var to: Vector3 = target.global_position - global_position
			var dist: float = to.length()
			to.y = 0.0
			var chase: Vector3 = to.normalized() * 6.2
			velocity.x = move_toward(velocity.x, chase.x, 30.0 * delta)
			velocity.z = move_toward(velocity.z, chase.z, 30.0 * delta)
			if is_on_floor():
				velocity.y = 3.5
			else:
				velocity.y -= (5.0 if avenger and global_position.y > target.global_position.y + 2.0 else 14.0) * delta
			move_and_slide()
			rotation.y = lerp_angle(rotation.y, atan2(velocity.x, velocity.z), 1.0 - exp(-12.0 * delta))
			if _angry > 0.0 and dist < 0.9 and _peck <= 0.0 and target.has_method("hurt"):
				_peck = 0.9
				target.hurt(1, global_position)
		model.animate(delta, 3.0, 1.0)
		if _angry <= 0.0 and avenger:
			# honour is satisfied: back into the sky
			set_physics_process(false)
			var tw := create_tween()
			tw.tween_property(self, "position", position + Vector3(randf_range(-6, 6), 14.0, randf_range(-6, 6)), 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(model, "scale", Vector3.ONE * 0.2, 1.8)
			tw.tween_callback(queue_free)
		return
	_scare = maxf(0.0, _scare - delta)
	var night: bool = GameState.is_night()
	_timer -= delta
	if _timer <= 0.0:
		_timer = randf_range(1.0, 3.5)
		_pecking = 0.0
		var r: float = randf()
		if night or r < 0.30:
			_dir = Vector3.ZERO                 # at night they roost where they stand
		elif r < 0.55:
			_dir = Vector3.ZERO
			_pecking = _timer
		else:
			var a: float = randf() * TAU
			_dir = Vector3(sin(a), 0, cos(a))
			# keep loosely with the flock: drift toward the nearest flockmate if it has wandered off
			var mate: Node3D = _nearest_mate()
			if mate and randf() < 0.6:
				var tm: Vector3 = mate.global_position - global_position
				tm.y = 0.0
				if tm.length() > 3.0:
					_dir = tm.normalized()
			if not herd and global_position.distance_to(_home) > roam:
				_dir = (_home - global_position).normalized()
				_dir.y = 0
	# scurry away from Ember when she runs close
	var flee := false
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember:
		var away: Vector3 = global_position - ember.global_position
		var reach: float = 3.2 if herd else (4.5 if _scare > 0.0 else 1.6)
		if absf(away.y) < 3.0:
			away.y = 0
			if away.length() < reach:
				_dir = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
				_timer = 0.8
				_pecking = 0.0
				flee = true
	var spd: float = 3.2 if flee else 1.1
	if chick:
		spd *= 0.7
	velocity.x = move_toward(velocity.x, _dir.x * spd, 12.0 * delta)
	velocity.z = move_toward(velocity.z, _dir.z * spd, 12.0 * delta)
	velocity.y = velocity.y - 20.0 * delta if not is_on_floor() else -0.5
	move_and_slide()
	var hs: float = Vector2(velocity.x, velocity.z).length()
	if hs > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(velocity.x, velocity.z), 1.0 - exp(-10.0 * delta))
	_flap = lerpf(_flap, 1.0 if flee or not is_on_floor() else 0.0, 1.0 - exp(-10.0 * delta))
	model.animate(delta, hs, _flap)
	# head down, tail up, quick jabs at the ground
	var tip: float = 0.0
	if _pecking > 0.0 and hs < 0.2:
		_pecking -= delta
		tip = 0.45 + maxf(0.0, sin(_pecking * 11.0)) * 0.35
	elif night and hs < 0.1:
		tip = 0.12
	model.rotation.x = lerpf(model.rotation.x, tip, 1.0 - exp(-14.0 * delta))


func _nearest_mate() -> Node3D:
	var best: Node3D = null
	var best_d: float = 14.0
	for n in get_tree().get_nodes_in_group("phoenix"):
		if n == self or not n is Node3D:
			continue
		var d: float = (n as Node3D).global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = n
	return best
