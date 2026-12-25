class_name EmberPlayer
extends CharacterBody3D
## Player controller for Ember: camera-relative movement, sword, interaction, damage, gliding.

const SPEED := 5.5
const ACCEL := 32.0
const JUMP := 7.2
const GRAVITY := 21.0
const ATTACK_TIME := 0.42
const GLIDE_FALL := 1.6

signal blocked

var model: EmberModel
var frozen := false          # set during area transitions
var _coyote := 0.0
var _attack := -1.0          # seconds into the current swing, or < 0
var _struck: Array = []      # bodies already hit by this swing
var _invuln := 0.0
var _sword_area: Area3D
var _ignore_input := 0.0
var guarding := false
var _block_fx: CPUParticles3D
var _flare_fx: CPUParticles3D
var _flare_light: OmniLight3D
var _flare_cd := 0.0
var _charge := 0.0     # how long the wand button has been held
var _cast := -1.0     # seconds into the casting pose, or < 0


func _init() -> void:
	add_to_group("player")
	model = EmberModel.new()
	add_child(model)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.26
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)
	GameState.flick_spoke.connect(model.flick_pop)
	_sword_area = Area3D.new()
	var ss := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.0
	ss.shape = sph
	_sword_area.add_child(ss)
	_sword_area.position = Vector3(0, 0.9, 0.95)
	add_child(_sword_area)
	# a burst of sparks where a blow meets the shield
	_block_fx = CPUParticles3D.new()
	_block_fx.top_level = true
	_block_fx.emitting = false
	_block_fx.one_shot = true
	_block_fx.explosiveness = 1.0
	_block_fx.amount = 28
	_block_fx.lifetime = 0.35
	_block_fx.direction = Vector3.UP
	_block_fx.spread = 180.0
	_block_fx.initial_velocity_min = 1.5
	_block_fx.initial_velocity_max = 4.5
	_block_fx.gravity = Vector3(0, -9.0, 0)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
	ramp.set_color(1, Color(1.0, 0.4, 0.05, 0.0))
	_block_fx.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(0.03, 0.03)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.vertex_color_use_as_albedo = true
	sm.albedo_color = Color(3.0, 2.0, 0.8)
	quad.material = sm
	_block_fx.mesh = quad
	add_child(_block_fx)
	# the Flare: a ring of phoenix fire
	_flare_fx = _block_fx.duplicate()
	_flare_fx.amount = 160
	_flare_fx.lifetime = 0.6
	_flare_fx.spread = 6.0
	_flare_fx.direction = Vector3(1, 0.15, 0)
	_flare_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_flare_fx.emission_ring_axis = Vector3.UP
	_flare_fx.emission_ring_radius = 0.6
	_flare_fx.emission_ring_inner_radius = 0.4
	_flare_fx.emission_ring_height = 0.2
	_flare_fx.radial_accel_min = 22.0
	_flare_fx.radial_accel_max = 30.0
	_flare_fx.initial_velocity_min = 0.5
	_flare_fx.initial_velocity_max = 2.0
	_flare_fx.gravity = Vector3(0, 2.0, 0)
	_flare_fx.scale_amount_min = 3.0
	_flare_fx.scale_amount_max = 7.0
	add_child(_flare_fx)
	_flare_light = OmniLight3D.new()
	_flare_light.light_color = Color(1.0, 0.6, 0.2)
	_flare_light.light_energy = 0.0
	_flare_light.omni_range = 12.0
	_flare_light.position.y = 1.2
	add_child(_flare_light)


## Called by enemies. Knocks Ember back and grants a moment of invulnerability.
func hurt(amount: int, from: Vector3) -> void:
	if _invuln > 0.0 or frozen:
		return
	var toward: Vector3 = from - global_position
	toward.y = 0.0
	if guarding and toward.length() > 0.01 and global_basis.z.dot(toward.normalized()) > 0.15:
		# caught on the shield: no harm done, just a shove
		_invuln = 0.35
		velocity = -toward.normalized() * 3.0
		blocked.emit()
		Sfx.play("block", -4.0, randf_range(0.92, 1.08))
		_block_fx.global_position = global_position + Vector3(0, 1.05, 0) + global_basis.z * 0.5
		_block_fx.restart()
		return
	_invuln = 1.1
	GameState.damage(amount)
	var away: Vector3 = global_position - from
	away.y = 0.0
	velocity = away.normalized() * 6.0 + Vector3(0, 4.5, 0)
	if GameState.hearts <= 0:
		GameState.heal_full()
		GameState.show_message("Ember collapses... and rises again from the ashes.")
		get_tree().call_group("main", "respawn")


## Wand, held then released: a burst of fire all around Ember. Hurts enemies, and burns what is marked "flare_target".
func flare() -> void:
	if _flare_cd > 0.0 or not GameState.has_item("wand"):
		return
	_flare_cd = 2.5
	_cast = 0.0
	Sfx.play("flare", -3.0)
	_flare_fx.global_position = global_position + Vector3(0, 0.8, 0)
	_flare_fx.restart()
	_flare_light.light_energy = 8.0
	create_tween().tween_property(_flare_light, "light_energy", 0.0, 0.7)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node3D and e.global_position.distance_to(global_position) < 4.5 and e.has_method("take_hit"):
			e.take_hit(self, 2)
	get_tree().call_group("flare_target", "on_flare", global_position)


## Wand, tapped: a bolt of fire in the direction she is facing.
func bolt() -> void:
	if _flare_cd > 0.0 or not GameState.has_item("wand"):
		return
	_flare_cd = 0.45
	_cast = 0.0
	Sfx.play("flare", -9.0, 1.9)
	var b := FireBolt.new()
	b.dir = global_basis.z.normalized()
	b.caster = self
	get_parent().add_child(b)
	b.global_position = global_position + Vector3(0, 1.15, 0) + b.dir * 0.7


func start_attack() -> void:
	if _attack < 0.0 and GameState.has_item("emberblade"):
		_attack = 0.0
		Sfx.play("swing", -9.0, randf_range(0.9, 1.1))
		_struck.clear()


func _nearest_interactable() -> Interactable:
	var best: Interactable = null
	var best_d: float = 1e9
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it == null or not it.enabled or not it.is_inside_tree():
			continue
		var d: float = it.global_position.distance_to(global_position + Vector3(0, 0.9, 0))
		if d < it.reach and d < best_d:
			best = it
			best_d = d
	return best


func _physics_process(delta: float) -> void:
	_invuln = maxf(0.0, _invuln - delta)
	_flare_cd = maxf(0.0, _flare_cd - delta)
	_ignore_input = maxf(0.0, _ignore_input - delta)
	model.visible = _invuln <= 0.0 or fmod(_invuln, 0.14) > 0.06
	model.sword.visible = GameState.has_item("emberblade")
	model.shield.visible = GameState.has_item("wingshield")
	model.set_grip(GameState.has_item("wingshield"), GameState.has_item("emberblade"), GameState.has_item("wand"))
	if frozen:
		velocity = Vector3.ZERO
		model.animate(delta, 0.0)
		return

	# A message on screen holds the game until it is dismissed.
	if GameState.message_text != "":
		GameState.set_prompt("")
		if _ignore_input <= 0.0 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump")):
			GameState.clear_message()
			_ignore_input = 0.2
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y = velocity.y - GRAVITY * delta if not is_on_floor() else -0.5
		move_and_slide()
		model.animate(delta, 0.0, not is_on_floor(), velocity.y)
		return

	var near: Interactable = _nearest_interactable()
	GameState.set_prompt(near.prompt if near else "")
	if _ignore_input <= 0.0:
		if near and Input.is_action_just_pressed("interact"):
			_ignore_input = 0.25
			near.action.call()
		elif Input.is_action_just_pressed("hint"):
			GameState.show_message(GameState.hint())
		elif Input.is_action_just_pressed("attack") and not Input.is_action_pressed("block"):
			start_attack()

	# wand: a tap throws a bolt, a hold-and-release lets go a burst
	if GameState.has_item("wand") and _ignore_input <= 0.0:
		if Input.is_action_just_pressed("flare"):
			_charge = 0.001
		elif _charge > 0.0:
			if Input.is_action_pressed("flare"):
				_charge += delta
			else:
				if _charge >= 0.45:
					flare()
				else:
					bolt()
				_charge = 0.0
	if _cast >= 0.0:
		_cast += delta
		if _cast > 0.4:
			_cast = -1.0
	model.cast = _cast / 0.4 if _cast >= 0.0 else -1.0

	var iv: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := Vector3.ZERO
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam and iv.length() > 0.01:
		var f: Vector3 = -cam.global_basis.z
		f.y = 0.0
		f = f.normalized()
		var r: Vector3 = cam.global_basis.x
		r.y = 0.0
		r = r.normalized()
		dir = r * iv.x - f * iv.y
	var swinging: bool = _attack >= 0.0
	guarding = GameState.has_item("wingshield") and Input.is_action_pressed("block") and is_on_floor() and not swinging
	var target: Vector3 = dir * SPEED * (0.35 if (swinging or guarding) else 1.0)
	var accel: float = ACCEL if is_on_floor() else ACCEL * 0.35
	if _invuln < 0.8:
		velocity.x = move_toward(velocity.x, target.x, accel * delta)
		velocity.z = move_toward(velocity.z, target.z, accel * delta)

	var gliding := false
	if is_on_floor():
		_coyote = 0.12
		velocity.y = -0.5
	else:
		_coyote -= delta
		velocity.y -= GRAVITY * delta
		# Phoenix Plume: hold jump while falling to spread wings of flame.
		if GameState.has_item("phoenix_plume") and Input.is_action_pressed("jump") and velocity.y < 0.0 and _coyote <= 0.0:
			velocity.y = maxf(velocity.y, -GLIDE_FALL)
			gliding = true
	if Input.is_action_just_pressed("jump") and _coyote > 0.0 and _ignore_input <= 0.0:
		velocity.y = JUMP
		_coyote = 0.0
	move_and_slide()

	# Sword: the blade is live through the middle of the swing.
	var attack_p: float = -1.0
	if swinging:
		_attack += delta
		attack_p = _attack / ATTACK_TIME
		if attack_p > 0.22 and attack_p < 0.70:
			for b in _sword_area.get_overlapping_bodies():
				if b != self and not _struck.has(b) and b.has_method("take_hit"):
					_struck.append(b)
					b.take_hit(self, 1)
					Sfx.play("hit", -5.0, randf_range(0.9, 1.1))
		if _attack >= ATTACK_TIME:
			_attack = -1.0

	var hs: float = Vector2(velocity.x, velocity.z).length()
	if dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-14.0 * delta))
	model.animate(delta, hs, not is_on_floor() and _coyote <= 0.0, velocity.y, attack_p, 1.0 if gliding else 0.0, 1.0 if guarding else 0.0)
	if global_position.y < -30.0:
		get_tree().call_group("main", "respawn")
