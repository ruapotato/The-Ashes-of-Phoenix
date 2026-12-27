class_name ShrineWarden
extends Warden
## The Stillwater Warden as it stands in the Mirrormere Shrine. Wet stone turns sword and fire alike.
## But when it rears up to strike, and for a breath after the blow, its chest stands open on the cold
## light inside: a bolt of fire put INTO the open core sets it burning once the blow has landed, and
## while it burns the blade bites. Three blows and the pool in it puts the fire out again.
## Every blow of its fists also heaves a ring of water across the floor a moment later. A shield is no
## use against the floor: the ring has to be jumped.

const BURN_TIME := 4.5
const HITS_PER_BURN := 3
const WAVE_SPEED := 7.5
const WAVE_REACH := 27.0         # a ring runs on until it has crossed the hall, wherever she has gone
const LONG_STRIDE := 2.4          # how much faster it comes when she keeps far away from it
const OPEN_AFTER_BLOW := 1.0      # how long the chest stays open once the fists are down

var burning := 0.0
var kindled := false              # fire is in the core, waiting for the blow to land
var hint_given := false
var wave_hint_given := false
var _burn_hits := 0
var _wasted := 0                  # blows that slid off - after a few, Flick shouts the answer
var _soaked := 0                  # rings that caught her on the floor
var _shut := false                # its fire has just been put out: closed tight until it moves again
var _prev := "chase"
var _waves: Array = []            # [MeshInstance3D, radius, seconds until it starts]
var _wave_mat: ShaderMaterial
var body: StillwaterBody          # everything there is to see of it


func _init() -> void:
	super(Color(0.36, 0.50, 0.52), Color(0.4, 0.85, 1.0))
	hp = 12
	music_cue = "boss"
	add_to_group("flare_target")
	_wave_mat = Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.10, 0.42, 0.55), "outline": 0.0})


func _build_look(_stone: Color) -> void:
	_bare_arms()
	body = StillwaterBody.new()
	body.host = self
	add_child(body)


## Its body stays behind and ends in its own way; there is nobody in it to be fought any more.
func _go_down(from: Node3D) -> void:
	var push: Vector3 = global_position - from.global_position if from != null else -global_basis.z
	body.reparent(get_parent(), true)
	body.perish(push)
	remove_from_group("enemy")
	collision_layer = 0
	queue_free()


func core_open() -> bool:
	if burning > 0.0 or kindled or _shut:
		return false
	return _state == "windup" or _state == "slam" or (_state == "recover" and _timer > 2.0 - OPEN_AFTER_BLOW)


## Fire landed at `at` (a bolt's impact, or the centre of a burst).
func on_flare(at: Vector3) -> void:
	if hp <= 0 or burning > 0.0 or kindled or at.distance_to(global_position + Vector3(0, 1.8, 0)) > 2.7:
		return
	if not core_open():
		Sfx.play("block", -6.0, 0.5)
		return
	Sfx.play("flame", -2.0, 0.7)
	if _state == "recover":
		_ignite()
	else:
		kindled = true      # it is already swinging: the blow still comes, and then it burns


func _ignite() -> void:
	kindled = false
	burning = BURN_TIME
	_burn_hits = 0
	_state = "recover"
	_timer = BURN_TIME


func take_hit(from: Node3D, _dmg: int) -> void:
	if _hurt > 0.0 or hp <= 0:
		return
	_hurt = 0.25
	if burning <= 0.0:
		Sfx.play("block", -8.0, 0.6)
		_wasted += 1
		return
	hp -= 1
	_burn_hits += 1
	if hp <= 0:
		burning = 0.0
		for w: Array in _waves:
			(w[0] as Node).queue_free()
		_waves.clear()
		died.emit()
		_go_down(from)
	elif _burn_hits >= HITS_PER_BURN:
		# the pool in it puts the fire out - and it heaves the water off itself, twice (three times once it is hurt)
		burning = 0.0
		_shut = true
		_state = "recover"
		_timer = 3.4 if hp <= 6 else 2.6
		_send_wave(0.6)
		_send_wave(1.6)
		if hp <= 6:
			_send_wave(2.6)
		Sfx.play("stone", -6.0, 1.3)
		Sfx.play("flame", -6.0, 0.4)


func _send_wave(wait: float) -> void:
	var ring := MeshInstance3D.new()
	ring.mesh = MeshKit.ring(1.0, 1.0, Vector2(0.03, 0.18), 64)
	ring.material_override = _wave_mat
	ring.top_level = true
	add_child(ring)
	# it gathers at the Warden's feet first, where she can see it coming
	ring.global_position = Vector3(global_position.x, 0.14, global_position.z)
	ring.scale = Vector3(1.5, 0.6, 1.5)
	var curls: MultiMeshInstance3D = BossBody.crest(_wave_mat, "curl")
	ring.add_child(curls)
	curls.global_position = Vector3(global_position.x, 0.02, global_position.z)
	BossBody.run_crest(curls, 1.5, WAVE_REACH)
	_waves.append([ring, 1.5, wait])


## The rings of water: each starts a beat after the fists land, and anyone standing on the floor as it
## passes is knocked off her feet. No shield turns it.
func _run_waves(delta: float, ember: Node3D) -> void:
	var dist: float = Vector2(ember.global_position.x - global_position.x, ember.global_position.z - global_position.z).length()
	for w: Array in _waves.duplicate():
		var ring: MeshInstance3D = w[0]
		if float(w[2]) > 0.0:
			w[2] = float(w[2]) - delta
			ring.global_position = Vector3(global_position.x, 0.14, global_position.z)
			ring.scale = Vector3(1.5, 0.6 + 0.4 * sin(_t * 30.0), 1.5)
			(ring.get_child(0) as Node3D).global_position = Vector3(global_position.x, 0.02, global_position.z)
			if float(w[2]) <= 0.0:
				Sfx.play("stone", -8.0, 0.7)
			continue
		var before: float = w[1]
		w[1] = before + WAVE_SPEED * delta
		ring.scale = Vector3(float(w[1]), 1.0, float(w[1]))
		BossBody.run_crest(ring.get_child(0) as MultiMeshInstance3D, float(w[1]), WAVE_REACH)
		if dist >= before and dist < float(w[1]) and (ember as CharacterBody3D).is_on_floor() and absf(ember.global_position.y) < 0.6 and ember.has_method("hurt"):
			var h0: int = GameState.hearts
			ember.hurt(1, ember.global_position)        # from under her own feet: nothing to raise a shield against
			if GameState.hearts < h0:
				_soaked += 1
		if float(w[1]) > WAVE_REACH:
			ring.queue_free()
			_waves.erase(w)


func wave_due(dist: float) -> bool:
	for w: Array in _waves:
		if float(w[2]) <= 0.0 and float(w[1]) < dist and dist - float(w[1]) < 1.4:
			return true
	return false


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return                      # it waits while she reads
	if burning > 0.0:
		burning = maxf(0.0, burning - delta)
	super(delta)
	if hp <= 0:
		return
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	if _state != _prev:
		if _state == "slam":
			_send_wave(0.45)
			if hp <= 6:
				_send_wave(1.25)    # hurt, it heaves the pool twice
		elif _state == "recover" and kindled:
			_ignite()
		elif _state == "chase":
			_shut = false
		_prev = _state
	_run_waves(delta, ember)
	if _state == "chase":
		# hurt, it comes on faster; and it does not let her keep the whole length of the hall between them
		var to: Vector3 = ember.global_position - global_position
		to.y = 0.0
		var more: float = (1.2 if hp <= 6 else 0.0) + LONG_STRIDE * smoothstep(5.0, 11.0, to.length())
		if more > 0.0:
			velocity = to.normalized() * more
			move_and_slide()
	if not hint_given and _wasted >= 4:
		hint_given = true
		GameState.show_message("Flick: \"Your sword doesn't do anything! It's all wet stone. But did you see its chest? It opened for a moment!\"")
	if not wave_hint_given and _soaked >= 2:
		wave_hint_given = true
		GameState.show_message("Flick: \"Watch out for the wave! Your shield can't stop it!\"")
	if _hurt > 0.0:
		return
	if burning > 0.0:
		var f: float = 0.75 + 0.25 * sin(_t * 30.0)
		_core_mat.set_shader_parameter("emission", Color(4.0, 1.3, 0.2) * f)
	elif kindled:
		_core_mat.set_shader_parameter("emission", Color(3.0, 1.6, 0.6))
	elif core_open():
		_core_mat.set_shader_parameter("emission", Color(2.2, 3.4, 4.0))
	else:
		_core_mat.set_shader_parameter("emission", _core * 0.9)
