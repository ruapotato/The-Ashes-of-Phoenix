class_name HollowOther
extends HollowGirl
## THE OTHER ONE. She fights the way Ember did on the first day: sword, shield, a hop to the side, a leap with the blade
## out, and (later) a pair of wings. Everything she does Ember has done, so everything she does can be read:
##   - she keeps her shield up, and knows every ordinary cut that comes at it;
##   - a cut of hers that is caught on a shield throws her arm wide, and she is open;
##   - a leap that misses sticks her sword in the floor;
##   - and she has never seen the wand, or the ash, or the egg. Each of them fools her (for a while each time).
## Twelve blows, in three parts. Whoever loses to her begins again at the part she had got to.

signal died

const MAX_HP := 12
const EACH := 3                 # blows to an opening
const PARTS: Array[int] = [12, 8, 4]
const ARENA := 13.9                 # (she can stand as far out as 15 m: at 12.6 nothing of the Other's reached her by the wall)

var hp: int = MAX_HP
var music_cue := "boss"
var home := Vector3.ZERO
var state := "sleep"
var stage := 1
var fooled: Dictionary = {}     # which strange things have worked, and how often (for tests)
var parried := 0
var stuck_n := 0
var _t := 0.0
var _timer := 0.0
var _hurt := 0.0
var _dealt := 0
var _cuts := 0
var _side := 1.0
var _hit := false
var _next := 0
var _cd: Dictionary = {}
var _hints: Dictionary = {}
var _bumps := 0
var _swing := -1.0
var _mark: MeshInstance3D
var _heard: EmberPlayer
var _goal := Vector3.ZERO
var _lure := Vector3.INF
var _glide := 0.0


func _init() -> void:
	super()
	add_to_group("enemy")
	model.set_grip(true, true)
	_mark = FoeKit.blot(Color(0.6, 0.72, 1.0, 0.5))
	_mark.visible = false
	add_child(_mark)
	var l := OmniLight3D.new()
	l.light_color = Color(0.72, 0.82, 1.0)
	l.light_energy = 0.9
	l.omni_range = 4.5
	l.position = Vector3(0, 1.8, 0.8)
	add_child(l)


func wake() -> void:
	_go("stand", 1.2)


## Back to the middle of the floor. She keeps what she has lost: nobody has to do the whole of it twice.
func reset() -> void:
	hp = PARTS[stage - 1]
	_dealt = 0
	_mark.visible = false
	_lure = Vector3.INF
	model.release()
	global_position = home + Vector3(0, 0.02, 0)
	velocity = Vector3.ZERO
	rotation.y = PI * 0.5
	state = "sleep"


func _go(s: String, t: float) -> void:
	state = s
	_timer = t


func open_() -> bool:
	return state in ["spent", "stuck", "reel", "lost", "startled"]


func _least() -> int:
	return PARTS[stage] if stage < 3 else 0


func take_hit(from: Node3D, dmg: int) -> void:
	if hp <= 0 or state in ["sleep", "over"] or _hurt > 0.0:
		return
	var to: Vector3 = flat(from.global_position - global_position) if from != null else Vector3.ZERO
	var far: bool = to.length() > 2.7 and from is EmberPlayer
	_hurt = 0.22
	if not open_():
		if far and not _cd.has("wand") and state in ["stand", "swing_up", "leap_up", "hop"]:
			_fool("wand", "startled", 2.0, 7.0, "She looks at the smoke on her sleeve. She has never seen that move before.")
		elif state in ["air", "dive"]:
			return
		else:
			Sfx.play("block", -4.0, 0.9)
			model.play("block")
			_bumps += 1
			if to.length() < 2.7 and _bumps % 3 == 0 and from is EmberPlayer:
				(from as EmberPlayer).velocity = to.normalized() * 6.0 + Vector3(0, 2.0, 0)
			if _bumps >= 3 and not _hints.has("known"):
				_hints["known"] = true
				GameState.show_message("Flick: \"She knows that move! She knows everything you could do on your first day.\"")
			return
	var was: int = hp
	hp = maxi(hp - dmg, maxi(_least(), hp - maxi(0, EACH - _dealt)))
	_dealt += was - hp
	model.play("hurt", Vector3.BACK)
	Sfx.play("hit", -3.0, 0.9)
	FoeKit.puff_in(get_parent(), global_position + Vector3(0, 1.1, 0), Color(0.66, 0.68, 0.74), 18, 2.6, 0.2)
	if hp <= 0:
		_over()
	elif hp <= _least() or _dealt >= EACH:
		_timer = minf(_timer, 0.3)


func _fool(what: String, s: String, t: float, again: float, says: String) -> void:
	_cd[what] = again
	fooled[what] = int(fooled.get(what, 0)) + 1
	_dealt = 0
	_mark.visible = false
	model.release()
	_go(s, t)
	if not _hints.has(what):
		_hints[what] = true
		GameState.show_message(says)


func _over() -> void:
	state = "over"
	_timer = 3.4
	remove_from_group("enemy")
	collision_layer = 0
	_mark.visible = false
	model.release()
	model.tired = true
	died.emit()


func _on_blocked() -> void:
	if state == "swing":
		parried += 1
		_dealt = 0
		_go("reel", 1.9)
		Sfx.play("ring", -4.0, 0.9)
		if not _hints.has("reel"):
			_hints["reel"] = true
			GameState.show_message("Flick: \"She missed! Hit her now!\"")


func _on_egg(what: String) -> void:
	if what == "hatched" and state in ["stand", "hop", "swing_up", "swing", "leap_up"] and not _cd.has("egg"):
		_lure = _goal
		_fool("egg", "lost", 3.4, 8.0, "She is still looking at the copy you left behind. She walks around it and pokes it with her sword.")


func _physics_process(delta: float) -> void:
	_t += delta
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember != null and _heard != ember:
		_heard = ember
		ember.blocked.connect(_on_blocked)
		ember.egg_moved.connect(_on_egg)
	if state == "over":
		_timer -= delta
		model.animate(delta, 0.0)
		if _timer < 1.6:
			position.y -= delta * 1.3
			if _timer > 1.4:
				FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.6, 0.62, 0.68), 14, 1.6, 0.3)
		if _timer <= 0.0:
			queue_free()
		return
	if ember == null or state == "sleep" or GameState.message_text != "":
		model.animate(delta, 0.0)
		return
	_hurt = maxf(0.0, _hurt - delta)
	for k: String in _cd.keys():
		_cd[k] = float(_cd[k]) - delta
		if float(_cd[k]) <= 0.0:
			_cd.erase(k)
	_timer -= delta
	var to: Vector3 = flat(ember.global_position - global_position)
	if not ember.hatching:
		_goal = ember.global_position
	var go := Vector3.ZERO
	var guard := 0.0
	var grav := 21.0
	# she cannot follow somebody who comes apart
	if ember._ash > 0.0 and state in ["stand", "swing_up", "swing", "leap_up"] and to.length() < 3.4 and not _cd.has("ash"):
		_lure = global_position + (global_position - ember.global_position)
		_fool("ash", "lost", 2.4, 6.0, "Flick: \"She's looking for you down there! She thinks you fell off! Hit her now!\"")
	match state:
		"stand":
			guard = 1.0
			turn(to, 9.0, delta)
			if to.length() > 3.4:
				go = to.normalized() * (3.0 + 0.5 * stage + (1.4 if to.length() > 7.0 else 0.0))
			elif to.length() < 2.0:
				go = -to.normalized() * 2.4
			else:
				go = to.normalized().cross(Vector3.UP) * _side * 1.7
			if _timer <= 0.0 and is_on_floor():
				_next += 1
				_cuts = 0
				if stage >= 2 and _next % 3 == 0:
					_go("air", 1.5)
					velocity.y = 9.6
					Sfx.play("flame", -8.0, 0.6)
				elif to.length() > 4.2 or _next % 3 == 2:
					_go("leap_up", 0.55)
				elif stage == 3 and _next % 2 == 0:
					_side = -_side
					_go("hop", 0.42)
					velocity = to.normalized().cross(Vector3.UP) * _side * 7.0 + Vector3(0, 4.4, 0)
					model.play("hop_left" if _side < 0.0 else "hop_right")
				else:
					_go("swing_up", 0.62)
		"hop":
			go = flat(velocity)
			turn(to, 9.0, delta)
			if _timer <= 0.0:
				_go("swing_up", 0.45)
		"swing_up":
			# the blade goes back, and she leans: that is the time to put a shield up
			turn(to, 7.0, delta)
			go = to.normalized() * (1.6 if to.length() > 1.8 else 0.0)
			_swing = 0.10
			if _timer <= 0.0:
				_go("swing", 0.42)
				_hit = false
				_cuts += 1
				Sfx.play("swing", -5.0, 0.85)
		"swing":
			var u: float = 1.0 - _timer / 0.42
			_swing = clampf(0.12 + u * 0.9, 0.0, 1.0)
			go = global_basis.z * (5.4 if u < 0.55 else 0.6)
			if not _hit and u > 0.26 and u < 0.75 and to.length() < 1.75 and global_basis.z.dot(to.normalized()) > 0.25 and absf(ember.global_position.y - global_position.y) < 1.5:
				_hit = true
				ember.hurt(1, global_position)
			if _timer <= 0.0 and state == "swing":
				_swing = -1.0
				if _cuts < mini(stage, 2) + (1 if stage == 3 else 0) and to.length() < 3.2:
					_go("swing_up", 0.30)
				else:
					_dealt = 0
					_go("spent", 1.05)
		"leap_up":
			turn(to, 8.0, delta)
			model.tired = true
			_show_mark(_goal, 1.0, 1.0 - _timer / 0.55)
			if _timer <= 0.0:
				_lure = _goal
				var d: Vector3 = flat(_goal - global_position)
				velocity = d.normalized() * minf(d.length() / 0.62, 12.5) + Vector3(0, 6.5, 0)
				_go("leap", 1.4)
				_hit = false
				model.play("jump_attack")
				Sfx.play("swing", -4.0, 0.7)
		"leap":
			go = flat(velocity)
			if not _hit and velocity.y < 0.0 and to.length() < 1.3 and absf(ember.global_position.y - global_position.y) < 1.6:
				_hit = true
				ember.hurt(1, global_position)
			if is_on_floor() and _timer < 1.2:
				model.play("jump_attack_land")
				Sfx.play("hit", -4.0, 0.5)
				FoeKit.puff_in(get_parent(), global_position + global_basis.z * 0.8, Color(0.5, 0.52, 0.58), 16, 2.0, 0.24)
				_mark.visible = false
				_dealt = 0
				stuck_n += 1
				_go("stuck", 1.7)
				if not _hints.has("stuck") and not _hit:
					_hints["stuck"] = true
					GameState.show_message("Her sword is stuck in the floor, and she is trying to pull it out.")
		"air":
			# up on a pair of grey wings, and then straight down
			_glide = 1.0
			grav = 21.0 if velocity.y > 0.0 else 0.0
			velocity.y = maxf(velocity.y, 0.0) if velocity.y > 0.0 else 0.0
			go = to.normalized() * minf(5.2, to.length() * 3.0)
			turn(to, 8.0, delta)
			_show_mark(_goal, 1.2, 1.0 - _timer / 1.5)
			if _timer <= 0.0:
				_lure = Vector3(_goal.x, 0, _goal.z)
				_go("dive_up", 0.45)
		"dive_up":
			_glide = 1.0
			grav = 0.0
			velocity.y = 0.6
			_show_mark(_lure + Vector3(0, home.y, 0), 1.2, 1.0)
			if _timer <= 0.0:
				_hit = false
				_go("dive", 1.2)
				model.play("jump_attack")
		"dive":
			var d: Vector3 = flat(_lure - global_position)
			go = d * 6.0
			velocity.y = -15.0
			if not _hit and to.length() < 1.4 and absf(ember.global_position.y - global_position.y) < 1.8:
				_hit = true
				ember.hurt(1, global_position)
			if is_on_floor() or _timer <= 0.0:
				model.play("jump_attack_land")
				Sfx.play("hit", -2.0, 0.5)
				FoeKit.puff_in(get_parent(), global_position, Color(0.5, 0.52, 0.58), 26, 3.0, 0.28)
				_mark.visible = false
				_dealt = 0
				stuck_n += 1
				_go("stuck", 1.9)
		"spent", "stuck", "startled", "reel":
			model.tired = true
			if state == "stuck" and _timer > 0.3:
				# (still down over it, both hands on the hilt)
				model.anim._act_t = minf(model.anim._act_t, 0.34 + 0.02 * sin(_t * 30.0))
			if state == "startled":
				turn(to, 1.0, delta)
			if _timer <= 0.0:
				_up(ember, to)
		"lost":
			model.tired = false
			if _lure != Vector3.INF:
				var d: Vector3 = flat(_lure - global_position)
				turn(d, 7.0, delta)
				if d.length() > 1.3:
					go = d.normalized() * 2.0
				else:
					_swing = fmod(_t * 0.8, 1.0) * 0.6
			if _timer <= 0.0:
				_up(ember, to)
	if not state in ["swing_up", "swing", "lost"]:
		_swing = -1.0
	if not state in ["leap_up", "spent", "stuck", "startled", "reel"]:
		model.tired = false
	if not state in ["air", "dive_up"]:
		_glide = move_toward(_glide, 0.0, delta * 5.0)
	var o: Vector3 = flat(global_position + go * 0.1 - home)
	if o.length() > ARENA and go.dot(o) > 0.0:
		go -= o.normalized() * go.dot(o.normalized())
	velocity.x = go.x if state in ["leap", "hop"] else move_toward(velocity.x, go.x, 30.0 * delta)
	velocity.z = go.z if state in ["leap", "hop"] else move_toward(velocity.z, go.z, 30.0 * delta)
	velocity.y = velocity.y - grav * delta if not is_on_floor() or velocity.y > 0.0 else -0.5
	move_and_slide()
	var sp: float = flat(velocity).length()
	model.animate(delta, sp if is_on_floor() else 0.0, not is_on_floor(), velocity.y, _swing, _glide, guard)


func _show_mark(at: Vector3, rad: float, k: float) -> void:
	_mark.visible = true
	_mark.global_position = Vector3(at.x, home.y + 0.05, at.z)
	_mark.scale = Vector3.ONE * rad * lerpf(0.4, 1.0, clampf(k, 0.0, 1.0))


func _up(ember: EmberPlayer, to: Vector3) -> void:
	_lure = Vector3.INF
	model.release()
	if hp <= _least() and stage < 3:
		stage += 1
		_next = 0
		if to.length() < 3.0:
			ember.velocity = to.normalized() * 6.0 + Vector3(0, 2.5, 0)
		if stage == 2:
			GameState.show_message("She looks over her shoulder, as if something was missing there. Then two grey wings open on her back.\n---\nFlick: \"That's not fair!\"".split("\n---\n")[0])
			GameState.show_message("Flick: \"She has wings now! She's remembered how to fly! That's not fair!\"")
		else:
			GameState.show_message("She is not looking at your sword anymore. She is looking at your face.")
	_go("stand", 1.5 - 0.25 * stage)
