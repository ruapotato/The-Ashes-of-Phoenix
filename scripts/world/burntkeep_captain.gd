class_name BurntKeepCaptain
extends CharacterBody3D
## THE CAPTAIN OF THE GATE - Aldous Vane, a suit of plate with ash in it, held together by nothing but his orders.
## He was told to keep the gate until he was relieved, and nobody has relieved him.
##
##   First he walks his beat, from the great door to the gate and back, straight through the fallen arch in the
##   middle of the court. No blade gets through him. But if the arch is whole when he walks under it, and then is
##   not, he goes down under it, and his helm comes loose.
##   Then he gives up his beat and comes for her behind his shield, and never takes his eyes off her: there is no
##   getting behind him on foot. Someone who burns up in front of him and is born behind him he cannot follow, and
##   for a few seconds he stands looking at the place where she was.
##   Last he puts his back to the gate and drops a ring of bars about himself. Ash goes through bars.
## Every one of these goes on working to the end. Out of blows, he kneels: but he does not fall. He has to be told.

signal died
signal kneeling

const MAX_HP := 18
const EACH := 3                      # blows he feels at one opening: two openings to a phase
const BIG := 1.55
const ARENA := 15.4
const BEAT := 12.2                  # how far his beat goes each way from the arch
const CAGE := 3.0

var hp: int = MAX_HP
var music_cue := "boss"
var home := Vector3.ZERO            # the middle of the court, which is the middle of the arch
var state := "sleep"
var stage := 1
var arch: Broken
var falls := 0                      # for tests
var losts := 0
var cages := 0
var _t := 0.0
var _timer := 0.0
var _hurt := 0.0
var _dealt := 0
var _end := 1                       # which end of the beat he is making for (1 = the gate)
var _seen := Vector3.ZERO           # where he last saw her
var _wise := 0.0                    # a while after the trick with the egg, he looks over both shoulders
var _in := 0.0
var _hit := false
var _next := 0
var _hints: Dictionary = {}
var _bump := 0
var _ring_r := -1.0
var _heard: EmberPlayer
var _dir := Vector3.BACK
var _suit: BurntKeepArmour
var _shape: CollisionShape3D
var _light: OmniLight3D
var _coal: MeshInstance3D
var _cage: StaticBody3D
var _cage_up := 0.0
var _ring: MeshInstance3D
var _ash: CPUParticles3D
var _dust: CPUParticles3D
var _mark: MeshInstance3D
var _round := 0.0                   # a while yet of walking round something that stands between them
var _round_side := 1.0
var _knee := 0.0                  # 0 standing, 1 down on one knee
var _cloak: MeshInstance3D


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 5
	_suit = BurntKeepArmour.new(0.12, true, true)
	_suit.scale = Vector3.ONE * BIG
	_suit.give_halberd()
	_suit.give_shield()
	add_child(_suit)
	_cloak = WorldProps.part(_suit.at["torso"], BurntKeepKit.rag_mesh(0.66, 1.36, Color(0.40, 0.05, 0.05), Color(0.76, 0.52, 0.18), 5, "tower"), Mats.toon(Color.WHITE, {"outline": 0.0, "double_sided": true}), Vector3(0, 0.47, -0.23))
	_cloak.rotation = Vector3(-0.12, PI, 0)
	# what is in the helm when the helm is off: a coal, and a good deal of ash
	_coal = WorldProps.part(_suit.at["torso"], MeshKit.blob(3, 0.3, 1.5), Mats.toon(Color(1.0, 0.44, 0.12), {"emission": Color(2.6, 0.95, 0.16), "outline": 0.0}), Vector3(0, 0.60, 0.0), Vector3.ONE * 0.12)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.56, 0.24)
	_light.light_energy = 1.2
	_light.omni_range = 9.0
	_light.position = Vector3(0, 2.6, 1.0)
	add_child(_light)
	_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.62
	cap.height = 2.9
	_shape.shape = cap
	_shape.position.y = 1.45
	add_child(_shape)
	_ash = FoeKit.motes(Color(0.60, 0.56, 0.56, 0.8), 24, 0.5, 0.10, 1.8)
	_ash.position.y = 1.7
	_ash.emission_sphere_radius = 0.6
	_ash.ready.connect(func() -> void: _ash.emitting = true)
	add_child(_ash)
	_dust = FoeKit.motes(Color(0.66, 0.60, 0.56), 60, 5.0, 0.28, 0.9)
	_dust.one_shot = true
	_dust.explosiveness = 0.95
	_dust.emission_sphere_radius = 1.2
	add_child(_dust)
	_ring = MeshInstance3D.new()
	_ring.mesh = MeshKit.ring(1.0, 1.0, Vector2(0.05, 0.18), 48)
	_ring.material_override = Mats.toon(Color(1.0, 0.7, 0.42), {"emission": Color(1.3, 0.6, 0.2), "outline": 0.0})
	_ring.top_level = true
	_ring.visible = false
	add_child(_ring)
	_mark = FoeKit.blot(Color(1.0, 0.36, 0.10, 0.55))
	_mark.top_level = true
	_mark.visible = false
	add_child(_mark)
	_cage = StaticBody3D.new()
	_cage.collision_layer = 0
	_cage.collision_mask = 0
	_cage.top_level = true
	add_child(_cage)
	var iron := Mats.toon(Color(0.20, 0.18, 0.21), {"color2": Color(0.42, 0.36, 0.36), "gradient": 1.0, "outline": 0.012, "spec": 0.7})
	var bars: Array = []
	for i in 26:
		var a: float = TAU * i / 26.0
		var o := Vector3(cos(a), 0, sin(a)) * CAGE
		bars.append([MeshKit.tube(PackedVector3Array([o, o + Vector3(0.03 * sin(i * 2.0), 1.7, 0), o + Vector3(0, 3.3, 0), o * 0.97 + Vector3(0, 3.6 + 0.2 * (i % 2), 0)]), [0.06, 0.055, 0.06, 0.01], 6), Transform3D.IDENTITY])
	for y: float in [0.5, 1.8, 3.0]:
		bars.append([MeshKit.ring(CAGE, CAGE, Vector2(0.05, 0.07), 44, 5), Transform3D(Basis.IDENTITY, Vector3(0, y, 0))])
	WorldProps.part(_cage, BurntKeepKit.bunch(bars), iron)
	for i in 20:
		var a: float = TAU * i / 20.0
		WorldProps.collider(_cage, Vector3(0.16, 3.6, 1.0), Vector3(cos(a) * CAGE, 1.8, sin(a) * CAGE), Vector3(0, -a, 0))
	_cage.visible = false


# ---------------------------------------------------------------- waking, resting, being struck

func wake() -> void:
	state = "walk"
	_timer = 0.0
	_end = 1


func reset() -> void:
	hp = MAX_HP
	stage = 1
	state = "sleep"
	_dealt = 0
	_next = 0
	_wise = 0.0
	_ring_r = -1.0
	_ring.visible = false
	_mark.visible = false
	_set_cage(false)
	global_position = home + Vector3(0, 0, -BEAT)
	rotation = Vector3.ZERO


## Open to a blade.
func open_() -> bool:
	return state == "down" or state == "lost" or (state == "cage" and _in > 0.0)


func _floor_hp() -> int:
	return [12, 6, 0][stage - 1]


func take_hit(_from: Node3D, dmg: int) -> void:
	if hp <= 0 or state in ["sleep", "kneel", "gone"] or _hurt > 0.0:
		return
	_hurt = 0.24
	if not open_():
		Sfx.play("block", -3.0, 0.62)
		_bump += 1
		if _bump >= 2 and not _hints.has("steel"):
			_hints["steel"] = true
			GameState.show_message("Your sword just bounces off his armor.")
			GameState.show_message("Flick: \"Your sword can't get through that armor! But look, he always walks under that broken arch, and he never looks up.\"")
		return
	var least: int = maxi(_floor_hp(), hp - maxi(0, EACH - _dealt))
	var was: int = hp
	hp = maxi(hp - dmg, least)
	_dealt += was - hp
	Sfx.play("hit", -2.0, 0.7)
	_puff(global_position + Vector3(0, 2.2, 0), 0.7)
	if hp <= 0:
		_kneel()
	elif hp <= _floor_hp() or _dealt >= EACH:
		_timer = minf(_timer, 0.25)


func _kneel() -> void:
	state = "kneel"
	remove_from_group("enemy")
	_set_cage(false)
	_ring_r = -1.0
	_ring.visible = false
	_mark.visible = false
	_puff(global_position + Vector3(0, 1.6, 0), 1.6)
	Sfx.play("stone", 0.0, 0.5)
	kneeling.emit()


## Somebody has told him. He gets up, puts his heels together, and there is only armour.
func relieve() -> void:
	state = "gone"
	_timer = 3.2
	died.emit()


## The arch has come down. Was he under it?
func stones() -> void:
	if state in ["sleep", "kneel", "gone", "down", "cage"] or hp <= 0:
		return
	var d: Vector3 = global_position - home
	if absf(d.x) > 1.9 or absf(d.z) > 1.9:
		return
	falls += 1
	state = "down"
	_dealt = 0
	_timer = 5.6
	_mark.visible = false
	Sfx.play("shatter", 0.0, 0.5)
	Sfx.play("stone", 0.0, 0.6)
	_puff(global_position + Vector3(0, 2.4, 0), 2.0)
	if not _hints.has("down"):
		_hints["down"] = true
		GameState.show_message("Flick: \"It fell right on his head! His helmet is off! Hit him now!\"")


func _on_egg(what: String) -> void:
	if what != "hatched" or stage < 2 or not state in ["hunt", "thrust_up", "thrust", "rush_up", "rush", "sweep_up", "sweep"]:
		return
	if _wise > 0.0:
		if not _hints.has("wise"):
			_hints["wise"] = true
			GameState.show_message("He knows that trick now. Wait a little, until he forgets it.")
		return
	losts += 1
	state = "lost"
	_dealt = 0
	_timer = 4.6
	_mark.visible = false
	if not _hints.has("lost"):
		_hints["lost"] = true
		GameState.show_message("Flick: \"He can't find you! He's still looking at the place where you were! Hit him now!\"")


func _puff(at: Vector3, k: float) -> void:
	_dust.global_position = at
	_dust.scale_amount_max = 1.4 * k + 0.3
	_dust.restart()


# ---------------------------------------------------------------- the fight

func _physics_process(delta: float) -> void:
	_t += delta
	var ember: EmberPlayer = get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember != null and _heard != ember:
		_heard = ember
		ember.egg_moved.connect(_on_egg)
	if state == "gone":
		_going(delta)
		return
	if ember == null or (GameState.message_text != "" and state != "sleep" and state != "kneel"):
		return
	_hurt = maxf(0.0, _hurt - delta)
	_wise = maxf(0.0, _wise - delta)
	_timer -= delta
	if not ember.hatching and state != "lost":
		_seen = ember.global_position
	var to: Vector3 = ember.global_position - global_position
	to.y = 0.0
	velocity = Vector3(0, -4.0, 0)
	var pace := 0.0
	var lift := 0.0
	var guard := 0.0
	match state:
		"walk":
			var goal: Vector3 = home + Vector3(0, 0, -BEAT if _end == 1 else BEAT)
			var step: Vector3 = goal - global_position
			step.y = 0.0
			if step.length() < 0.3:
				_end = 1 - _end
				state = "stamp"
				_timer = 1.1
			else:
				_turn(step, 3.0, delta)
				pace = 3.4
				if absf(angle_difference(rotation.y, atan2(step.x, step.z))) < 0.5:
					velocity += step.normalized() * pace
				# straight down the middle, always
				velocity.x += clampf(home.x - global_position.x, -0.5, 0.5) * 2.0
				if to.length() < 3.7 and absf(ember.global_position.y - global_position.y) < 2.0:
					state = "sweep_up"
					_timer = 0.8
		"stamp":
			# he grounds the halberd at the end of his beat, and the court feels it
			lift = 0.75 * smoothstep(1.1, 0.5, _timer)
			if _timer <= 0.0:
				_ring_r = 1.0
				Sfx.play("stone", 0.0, 0.7)
				_puff(global_position + Vector3(0, 0.2, 0), 0.9)
				state = "walk" if stage == 1 else "hunt"
				_timer = 1.6
		"sweep_up":
			_turn(to, 4.0, delta)
			lift = 0.9
			_show_mark(3.9, 1.0 - _timer / 0.8)
			if _timer <= 0.0:
				state = "sweep"
				_timer = 0.55
				_hit = false
				Sfx.play("swing", 0.0, 0.42)
		"sweep":
			lift = 0.35
			if not _hit and _timer < 0.45:
				_hit = true
				if to.length() < 3.9 and global_basis.z.dot(to.normalized()) > -0.1 and ember.global_position.y < global_position.y + 2.2:
					ember.hurt(1, global_position)
			if _timer <= 0.0:
				_mark.visible = false
				state = "walk" if stage == 1 else "hunt"
				_timer = 1.4
		"hunt":
			guard = 1.0
			_turn(to, 9.0, delta)
			pace = 2.8
			if to.length() > 2.6:
				var way: Vector3 = to.normalized()
				# (the stones of the arch, or a stump: he goes round it, and does not march on the spot)
				if _round > 0.0:
					_round -= delta
					way = way.rotated(Vector3.UP, _round_side * 1.25)
				elif is_on_wall() and get_wall_normal().dot(way) < -0.4:
					_round = 0.9
					_round_side = signf(get_wall_normal().cross(way).y + 0.001)
				velocity += way * pace
			_keep_in()
			if _timer <= 0.0:
				_next += 1
				if stage == 3 and _next % 3 == 1:
					_go_cage()
				elif to.length() > 5.5:
					state = "rush_up"
					_timer = 0.85
				else:
					state = "sweep_up"
					_timer = 0.8
		"rush_up":
			guard = 1.0
			_turn(to, 6.0, delta)
			_dir = global_basis.z
			velocity += -_dir * 0.7
			if _timer <= 0.0:
				state = "rush"
				_timer = 1.2
				_hit = false
				Sfx.play("swing", 0.0, 0.36)
		"rush":
			guard = 1.0
			pace = 4.0
			velocity += _dir * 10.5
			_keep_in()
			if not _hit and to.length() < 1.7 and absf(ember.global_position.y - global_position.y) < 2.0:
				_hit = true
				ember.hurt(1, global_position)
			if _timer <= 0.0:
				state = "hunt"
				_timer = 1.7
		"lost":
			guard = 0.4
			_turn(_seen - global_position, 5.0, delta)
			if _timer <= 0.0:
				_up_again(ember, to)
		"down":
			if _timer <= 0.0:
				_up_again(ember, to)
		"back":
			var goal: Vector3 = home + Vector3(0, 0, -10.8)
			var step: Vector3 = goal - global_position
			step.y = 0.0
			guard = 1.0
			pace = 4.0
			_turn(to, 6.0, delta)
			velocity += step.normalized() * minf(7.0, step.length() * 4.0)
			if step.length() < 0.4 or _timer <= 0.0:
				_drop_cage()
		"cage":
			guard = 1.0
			_turn(to, 2.2, delta)
			var inside: bool = to.length() < CAGE - 0.25 and absf(ember.global_position.y - global_position.y) < 2.5
			if inside and ember._ash <= 0.0:
				guard = 0.0
				_in += delta
				if _in > 2.4:
					_timer = minf(_timer, 0.0)
			elif _in > 0.0 and not inside:
				_in = 0.0
			elif fmod(_t, 3.0) < delta:
				_ring_r = CAGE + 0.2
				Sfx.play("ring", -2.0, 0.45)
			if _timer <= 0.0:
				# he throws the whole ring of bars off him
				_set_cage(false)
				_puff(global_position + Vector3(0, 1.0, 0), 1.6)
				Sfx.play("ring", 0.0, 0.6)
				if to.length() < CAGE + 0.6:
					var push: Vector3 = to.normalized() if to.length() > 0.2 else global_basis.z
					ember.velocity = push * 8.0 + Vector3(0, 4.0, 0)
					if _dealt < EACH:
						ember.hurt(1, global_position)
				state = "hunt"
				_timer = 2.4
				_in = 0.0
	if state != "kneel" and state != "sleep":
		move_and_slide()
	_cage_move(delta)
	_wave(ember, delta)
	_pose(delta, pace, lift, guard)


func _show_mark(rad: float, k: float) -> void:
	_mark.visible = true
	_mark.global_position = Vector3(global_position.x, home.y + 0.10, global_position.z) + global_basis.z * 0.8
	_mark.scale = Vector3.ONE * rad * lerpf(0.5, 1.0, clampf(k, 0.0, 1.0))


func _keep_in() -> void:
	var o: Vector3 = global_position + velocity * 0.05 - home
	o.y = 0.0
	if o.length() > ARENA:
		velocity -= o.normalized() * maxf(0.0, velocity.dot(o.normalized()))


func _up_again(ember: EmberPlayer, to: Vector3) -> void:
	if state == "lost":
		_wise = 5.0
	var spent: bool = hp <= _floor_hp()
	if spent and stage < 3:
		stage += 1
		_next = 0
		if stage == 2:
			GameState.show_message("He gets up and puts his helmet back on.\n\nFor the first time in a hundred years, he walks away from the gate and comes toward you.")
			GameState.show_message("Flick: \"He's watching you all the time now! He won't look away!\"")
		else:
			GameState.show_message("He walks backward, step by step, until he is standing right in front of the gate.\n\n\"Nobody,\" says the armor, \"gets through here.\"")
			GameState.show_message("Flick: \"He's locked himself in behind the bars!\"")
	if to.length() < 4.0:
		ember.velocity = to.normalized() * 7.0 + Vector3(0, 3.0, 0)
	Sfx.play("ring", -2.0, 0.7)
	state = "hunt" if stage > 1 else "walk"
	_timer = 2.0
	if spent and stage == 3:
		_go_cage()


func _go_cage() -> void:
	state = "back"
	_timer = 3.6


func _drop_cage() -> void:
	cages += 1
	state = "cage"
	_timer = 13.0
	_dealt = 0
	_in = 0.0
	_set_cage(true)
	_cage.global_position = Vector3(global_position.x, home.y - 3.7, global_position.z)
	Sfx.play("stone", 0.0, 0.8)


func _set_cage(on: bool) -> void:
	_cage_up = 1.0 if on else 0.0
	_cage.collision_layer = 4 if on else 0


func _cage_move(delta: float) -> void:
	var want: float = home.y if _cage_up > 0.0 else home.y - 3.9
	_cage.global_position.y = move_toward(_cage.global_position.y, want, delta * 11.0)
	_cage.visible = _cage.global_position.y > home.y - 3.8


func _turn(to: Vector3, rate: float, delta: float) -> void:
	if Vector2(to.x, to.z).length() > 0.1:
		rotation.y = rotate_toward(rotation.y, atan2(to.x, to.z), rate * delta)


func _wave(ember: EmberPlayer, delta: float) -> void:
	if _ring_r < 0.0:
		return
	var before: float = _ring_r
	_ring_r += 9.6 * delta
	_ring.visible = true
	_ring.global_position = Vector3(global_position.x, home.y + 0.14, global_position.z)
	_ring.scale = Vector3(_ring_r, 1.0, _ring_r)
	var d: Vector3 = ember.global_position - global_position
	d.y = 0.0
	if d.length() >= before and d.length() < _ring_r and ember.is_on_floor():
		ember.hurt(1, global_position)
	if _ring_r > 18.0:
		_ring_r = -1.0
		_ring.visible = false


# ---------------------------------------------------------------- how he moves

func _pose(delta: float, pace: float, lift: float, guard: float) -> void:
	_suit.walk(delta, pace, lift, guard)
	var k: float = 1.0 - exp(-8.0 * delta)
	var head: Node3D = _suit.at["head"]
	var torso: Node3D = _suit.at["torso"]
	var down := 0.0
	var bow := 0.0
	var off := 0.0
	match state:
		"down":
			down = 1.0
			bow = 0.62
			off = 1.0
		"kneel":
			down = 1.0
			bow = 0.24
		"sleep":
			bow = 0.10
		"lost":
			bow = 0.12
		"sweep":
			torso.rotation.y = lerpf(torso.rotation.y, 1.1, 1.0 - exp(-20.0 * delta))
		"sweep_up":
			torso.rotation.y = lerpf(torso.rotation.y, -0.9, k)
	if _hurt > 0.0 and open_():
		bow += 0.1 * sin(_t * 60.0)
	_knee = lerpf(_knee, down, k)
	_suit.kneel(_knee)
	_cloak.scale.y = lerpf(1.0, 0.72, _knee)          # it pools on the flags behind him
	torso.rotation.x = lerpf(torso.rotation.x, bow, k)
	head.position = head.position.lerp(Vector3(0, 1.60 - bow * 0.16, 0.02 + bow * 0.42) if off == 0.0 else Vector3(0.92, 0.56, 0.70), k)      # (knocked off, it lies on its side by his foot)
	head.rotation.x = lerpf(head.rotation.x, bow * 0.8 * (1.0 - off), k)
	head.rotation.z = lerpf(head.rotation.z, -1.45 * off, k)
	head.rotation.y = lerpf(head.rotation.y, sin(_t * 5.0) * 0.9 if _wise > 0.0 and state == "hunt" else (sin(_t * 2.4) * 0.5 if state == "lost" else 0.0), k)
	for n: String in ["arm_l", "arm_r"]:
		(_suit.at[n] as Node3D).position = (BurntKeepArmour.PIVOTS[n] as Vector3) + Vector3(0, -bow * 0.10, bow * 0.34)
	var glow: float = (2.6 if state == "down" else 1.6) if open_() else 0.9
	_light.light_energy = lerpf(_light.light_energy, glow + 0.2 * sin(_t * 6.0), k)
	_coal.scale = _coal.scale.lerp(Vector3.ONE * (0.20 if off > 0.0 else 0.11), k)
	_suit.eyes.set_shader_parameter("emission", Color(3.4, 2.2, 1.2) if _hurt > 0.0 and open_() else Color(1.7, 0.6, 0.12) * (0.35 if state == "sleep" else 1.0))


func _going(delta: float) -> void:
	_timer -= delta
	var k: float = 1.0 - exp(-4.0 * delta)
	(_suit.at["torso"] as Node3D).rotation = (_suit.at["torso"] as Node3D).rotation.lerp(Vector3.ZERO, k)
	_suit.walk(delta, 0.0, 0.42 if _timer > 1.4 else 0.0)
	_knee = lerpf(_knee, 0.0, k)
	_suit.kneel(_knee)
	_cloak.scale.y = lerpf(1.0, 0.72, _knee)
	for n: String in ["head", "arm_l", "arm_r"]:
		(_suit.at[n] as Node3D).position = (_suit.at[n] as Node3D).position.lerp(BurntKeepArmour.PIVOTS[n], k)
	(_suit.at["head"] as Node3D).rotation = (_suit.at["head"] as Node3D).rotation.lerp(Vector3.ZERO, k)
	_light.light_energy = maxf(0.0, _timer * 0.6)
	_suit.eyes.set_shader_parameter("emission", Color(1.7, 0.6, 0.12) * clampf(_timer - 0.8, 0.0, 1.0))
	_coal.visible = _timer > 0.9
	if _timer <= 0.0:
		# it goes on standing there. It is only that nobody is keeping it up any more.
		_ash.emitting = false
		_puff(global_position + Vector3(0, 1.4, 0), 1.4)
		_shape.disabled = false
		_cage.queue_free()
		set_physics_process(false)
