class_name HollowOther
extends HollowGirl
## THE OTHER ONE. She fights the way Ember did on the first day: sword, shield, a hop to the side, a leap with the blade
## out, and (later) a pair of wings. She keeps her shield up, and knows every cut that comes at it; a shield turns hers.
## And she copies. Whatever Ember does with the egg, she does a moment after, with a grey one of her own: sets it down,
## takes it up - and when Ember burns and is born out of hers, she burns too, and comes out of her own grey egg.
## Unless it is not there any more. Break her egg first, then be born out of yours: she goes up in the same grey fire,
## and there is nothing for her to come out of. She lies in a heap of ash, pulling herself together, and can be cut.
## Twelve blows, in three parts. Whoever loses to her begins again at the part she had got to.

signal died

const MAX_HP := 12
const EACH := 4                 # blows to an opening
const COPY := 0.6               # how long after Ember she does the same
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
var grey: GreyEgg = null        # her copy of Ember's egg
var _heap: Node3D
var broken := 0                 # her eggs broken (for tests)
var ashen_n := 0                # times she has burned with nothing to come out of (for tests)
var _copy := ""                 # what she is about to copy
var _copy_t := 0.0


func _init() -> void:
	super()
	add_to_group("enemy")
	model.set_grip(true, true)
	# what she is for a while when she has burned with nothing to come out of: a heap of grey ash, with her sword in it
	_heap = Node3D.new()
	_heap.visible = false
	add_child(_heap)
	var ash := Mats.toon(Color(0.58, 0.60, 0.66), {"outline": 0.01, "grain": 0.5})
	WorldProps.part(_heap, WorldProps.mesh("other_heap", func() -> Mesh: return MeshKit.blob(31, 0.5, 2.2, 0.35)), ash, Vector3(0, 0.18, 0), Vector3(0.75, 0.42, 0.7))
	WorldProps.part(_heap, WorldProps.mesh("other_heap2", func() -> Mesh: return MeshKit.blob(37, 0.5, 2.0, 0.4)), ash, Vector3(0.25, 0.36, -0.1), Vector3(0.38, 0.3, 0.36))
	WorldProps.part(_heap, MeshKit.round_box(Vector3(0.05, 0.9, 0.012), 0.01, 0.01, 3), Mats.toon(Color(0.70, 0.72, 0.78), {"outline": 0.01, "spec": 0.8}), Vector3(-0.2, 0.55, 0.15), Vector3.ONE, Vector3(0.3, 0, -0.25))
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
	_copy = ""
	if grey != null and is_instance_valid(grey):
		grey.queue_free()
	grey = null
	_heap.visible = false
	model.visible = true
	model.release()
	global_position = home + Vector3(0, 0.02, 0)
	velocity = Vector3.ZERO
	rotation.y = PI * 0.5
	state = "sleep"


func _go(s: String, t: float) -> void:
	state = s
	_timer = t


func open_() -> bool:
	return state == "ashen"


func _least() -> int:
	return PARTS[stage] if stage < 3 else 0


func take_hit(from: Node3D, dmg: int) -> void:
	if hp <= 0 or state in ["sleep", "over"] or _hurt > 0.0:
		return
	var to: Vector3 = flat(from.global_position - global_position) if from != null else Vector3.ZERO
	_hurt = 0.22
	if not open_():
		if state in ["air", "dive", "gone"]:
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


func _over() -> void:
	state = "over"
	_timer = 3.4
	remove_from_group("enemy")
	collision_layer = 0
	_mark.visible = false
	model.release()
	model.tired = true
	_heap.visible = false
	model.visible = true
	died.emit()


## One of her cuts caught on a shield: she takes a step back, and that is all.
func _on_blocked() -> void:
	if state == "swing":
		parried += 1
		velocity -= global_basis.z * 3.0


## Ember has done something with her egg: in a moment, so will she.
func _on_egg(what: String) -> void:
	if state in ["sleep", "over"]:
		return
	_copy = what
	_copy_t = COPY


## What Ember did with the egg, done again by her, with her own.
func _do_copy(ember: EmberPlayer) -> void:
	var what: String = _copy
	_copy = ""
	match what:
		"set":
			if grey != null and is_instance_valid(grey):
				return
			grey = GreyEgg.new()
			grey.other = self
			get_parent().add_child(grey)
			var f: Vector3 = global_basis.z
			f.y = 0.0
			grey.global_position = Vector3(global_position.x, home.y, global_position.z) + f.normalized() * 0.62 + Vector3(0, 0.03, 0)
			model.play("use")
			Sfx.play("pickup", -10.0, 1.1)
		"taken":
			if grey != null and is_instance_valid(grey):
				grey.queue_free()
			grey = null
			model.play("use")
		"hatched":
			# the same grey fire, where she stands
			FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.9, 0), Color(0.70, 0.74, 0.82), 30, 3.6, 0.2)
			Sfx.play("flare", -6.0, 0.55)
			model.release()
			_mark.visible = false
			if grey != null and is_instance_valid(grey):
				# out of her own egg, with a gust of grey that pushes whoever is close away
				var at: Vector3 = grey.global_position
				grey.queue_free()
				grey = null
				global_position = at + Vector3(0, 0.02, 0)
				velocity = Vector3.ZERO
				FoeKit.puff_in(get_parent(), at + Vector3(0, 0.6, 0), Color(0.70, 0.74, 0.82), 30, 3.6, 0.2)
				Sfx.play("flame", -6.0, 0.7)
				var off: Vector3 = flat(ember.global_position - at)
				if off.length() < 2.6 and not ember.untouchable():
					ember.velocity = off.normalized() * 7.0 + Vector3(0, 3.0, 0)
				_go("stand", 0.9)
			else:
				# nothing to come out of: she falls in, a heap of grey ash, and has to gather herself
				ashen_n += 1
				_dealt = 0
				_go("ashen", 3.8)
				Sfx.play("rustle", -2.0, 0.5)
				Sfx.play("stone", -8.0, 0.6)


func _egg_broken() -> void:
	broken += 1
	grey = null
	# she feels it
	if state in ["stand", "hop"]:
		turn(flat(global_position - home), 3.0, 0.1)
	Sfx.play("wisp", -6.0, 1.3)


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
	if _copy != "":
		_copy_t -= delta
		# (a copy waits until she has her feet under her, and is not down in ash)
		if _copy_t <= 0.0 and (is_on_floor() or _copy == "hatched") and state != "ashen":
			_do_copy(ember)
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
				if not _hit:
					_hints["stuck"] = true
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
		"ashen":
			# a heap of grey ash on the black floor, drawing itself back up into her shape
			model.tired = true
			go = Vector3.ZERO
			if _timer <= 0.0:
				FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.8, 0), Color(0.66, 0.68, 0.74), 18, 2.0, 0.24)
				_up(ember, to)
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
	if not state in ["leap_up", "spent", "stuck", "startled", "reel", "ashen"]:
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
	# down in ash she is a low grey heap that rises back into her shape at the end
	var low: float = 0.0
	if state == "ashen":
		low = minf(smoothstep(0.0, 0.35, 3.8 - _timer), smoothstep(0.0, 0.9, _timer))
	model.visible = low < 0.5
	_heap.visible = low > 0.02
	_heap.scale = Vector3(1.0, maxf(0.05, low), 1.0) * (0.4 + 0.6 * low)
	if low > 0.5 and fmod(_t, 0.25) < delta:
		FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.25, 0), Color(0.62, 0.64, 0.70), 4, 0.8, 0.18)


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



## Her copy of Ember's egg: grey, and it breaks.
class GreyEgg extends StaticBody3D:
	var other: HollowOther

	func _init() -> void:
		add_to_group("grey_egg")
		var shell := Mats.toon(Color(0.62, 0.64, 0.70), {"outline": 0.012, "spec": 0.6, "emission": Color(0.10, 0.11, 0.14)})
		WorldProps.part(self, WorldProps.ball(), shell, Vector3(0, 0.21, 0), Vector3(0.17, 0.22, 0.17))
		var dark := Mats.toon(Color(0.30, 0.32, 0.38), {"outline": 0.0})
		for k in 3:
			WorldProps.part(self, MeshKit.ring(0.16 - 0.03 * absf(k - 1), 0.16 - 0.03 * absf(k - 1), Vector2(0.008, 0.01), 20, 4), dark, Vector3(0, 0.13 + k * 0.08, 0))
		var l := OmniLight3D.new()
		l.light_color = Color(0.72, 0.80, 1.0)
		l.light_energy = 0.6
		l.omni_range = 2.0
		l.position.y = 0.3
		add_child(l)
		var cs := CollisionShape3D.new()
		var sp := SphereShape3D.new()
		sp.radius = 0.26
		cs.shape = sp
		cs.position.y = 0.22
		add_child(cs)

	func take_hit(_from: Node3D, _dmg: int) -> void:
		if is_queued_for_deletion():
			return
		Sfx.play("shatter", -4.0, 1.4)
		Sfx.play("hit", -6.0, 1.2)
		FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.25, 0), Color(0.70, 0.72, 0.78), 22, 2.6, 0.12)
		if other != null and is_instance_valid(other):
			other._egg_broken()
		queue_free()
