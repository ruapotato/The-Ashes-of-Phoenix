class_name EmberPlayer
extends CharacterBody3D
## Player controller for Ember: camera-relative movement, sword, interaction, damage, gliding.

const SPEED := 5.5
const ACCEL := 32.0
const JUMP := 7.2
const GRAVITY := 21.0
const ATTACK_TIME := 0.42
const GLIDE_FALL := 1.6
# updraft: a second tap of jump with the wings open is a wingbeat. So many to a flight; the ground, or any wind, gives them back
const BEATS := 3
const BEAT_UP := 10.6        # about 2.7 m of climb
const BEAT_AGAIN := 0.28
const ASH_TIME := 1.7
const ASH_SPEED := 1.4       # how much faster she drifts than she runs
# the sword strikes everything in a tall drum in front of her, from below her feet to over her head,
# so pots, small foes and low switches are cut as surely as tall ones, uphill and down
const SWORD_REACH := 0.95    # how far in front of her the drum is centred
const SWORD_RADIUS := 1.1
const SWORD_LOW := -0.7
const SWORD_HIGH := 2.3
# jump strike
const JUMP_ATK_DAMAGE := 2
const JUMP_ATK_SPEED := 6.5
const JUMP_ATK_GRAVITY := 1.5
const JUMP_ATK_RECOVER := 0.32
# shield hops
const HOP_SIDE := Vector2(7.0, 4.6)      # speed along the ground, speed up
const HOP_BACK := Vector2(5.5, 6.6)
# Shield up she still turns the way she walks (that is how the shield is aimed). So which hop a jump
# gives is judged against where she was facing a moment ago: push the stick aside or back and jump
# within this long, and she hops that way still looking where she was; later, it is a leap forward.
const FACE_MEMORY := 0.3
# swimming (areas answer water_level(point), see Outdoor)
const SWIM_SPEED := 3.6
const DIVE_SPEED := 3.1
const DIVE_RISE := 2.6
const FLOAT_DEPTH := 1.42    # how far her feet hang below the surface when she floats
const SWIM_IN := 1.36        # out of her depth: she swims
const SWIM_OUT := 1.20       # her feet find the bottom: she wades
const CLIMB_MAX := 0.5       # the highest edge above the water she can pull herself up onto
const CLIMB_TIME := 0.5
const BREATH := 22.0         # seconds under water

signal blocked
signal egg_moved(what: String)      # "set", "taken" or "hatched"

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
var _ash := 0.0        # seconds of ash form left
var _ash_cd := 0.0
var _ash_fx: CPUParticles3D
var hatching := false        # burning up on the way to the egg
var _egg_hold := 0.0
var gliding := false         # her wings are open
var beats := BEATS
var breath_left := 1.0       # the Second Breath: 1 is a whole one. A foe put down is a third of one
var raised: Raised = null    # whoever is up again on her account
var _breath_hold := 0.0
var _known: Dictionary = {}  # foes seen near her: instance id -> [the foe, its likeness, where it last stood, whether it flies]
var _known_t := 0.0
var _known_area: Node = null
var _wings_t := 9.0          # since they last were
var _beat_t := 9.0
var _open_t := 0.0           # how long they have been open this flight
var _charge := 0.0     # how long the wand button has been held
var _cast := -1.0     # seconds into the casting pose, or < 0
# animation hooks: what she has, so a new find can be held up; what she last used; whom she faces
var _item_count := -1
var _shard_count := 0
var _key_count := 0
var _msg_seen := ""
var _posed := false
var _used_prompt := ""
var _used_t := 0.0
var _face_yaw := 0.0
var _face_t := 0.0
var mount: Node3D = null     # the earwig she is riding, vaulting onto or climbing off (scripts/world/earwig.gd)
var _body_shape: CollisionShape3D
var hop := ""                # "hop_left", "hop_right" or "backflip" while she is in the air from one
var jump_attack := 0         # 0 = no, 1 = coming down with the blade out, 2 = the landing
var _jump_atk_t := 0.0
var _hop_vel := Vector3.ZERO
var _hop_t := 0.0
var _yaw_was: Array[float] = []      # her facing over the last FACE_MEMORY seconds, oldest first
var _hop_yaw := 0.0
var _lift := 0.0             # just after take-off: the floor does not get to claim her back for a moment
var _hit_shape: CylinderShape3D
var swimming := false
var diving := false          # she went down on purpose, and stays down until she comes up
var under := false           # her head is below the surface
var breath := BREATH
var _surface := -INF         # the water's level where she is
var _gasp := false           # out of air: up she goes, whatever she would rather do
var _swim_tilt := 0.0
var _climb_t := -1.0
var _climb_from := Vector3.ZERO
var _climb_to := Vector3.ZERO
var _swim_fx: SwimFx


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
	_body_shape = cs
	Earwig.setup_input()
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)
	GameState.flick_spoke.connect(model.flick_pop)
	_sword_area = Area3D.new()
	var ss := CollisionShape3D.new()
	var drum := CylinderShape3D.new()
	drum.radius = SWORD_RADIUS
	drum.height = SWORD_HIGH - SWORD_LOW
	ss.shape = drum
	_sword_area.add_child(ss)
	_sword_area.position = Vector3(0, (SWORD_HIGH + SWORD_LOW) * 0.5, SWORD_REACH)
	add_child(_sword_area)
	_hit_shape = CylinderShape3D.new()
	_hit_shape.radius = SWORD_RADIUS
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
	# soft round motes that shrink as they die, rather than square flecks
	var dot_ramp := Gradient.new()
	dot_ramp.set_color(0, Color(1, 1, 1, 1))
	dot_ramp.add_point(0.45, Color(1, 1, 1, 0.55))
	dot_ramp.set_color(2, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = dot_ramp
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 32
	dot.height = 32
	sm.albedo_texture = dot
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(0.5, 0.75))
	shrink.add_point(Vector2(1, 0))
	_block_fx.scale_amount_curve = shrink
	quad.material = sm
	_block_fx.mesh = quad
	add_child(_block_fx)
	# ash form: a drifting cloud of grey ash shot through with sparks
	_ash_fx = _block_fx.duplicate()
	_ash_fx.top_level = false
	_ash_fx.one_shot = false
	_ash_fx.explosiveness = 0.0
	_ash_fx.amount = 220
	_ash_fx.lifetime = 0.7
	_ash_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_ash_fx.emission_sphere_radius = 0.45
	_ash_fx.spread = 180.0
	_ash_fx.initial_velocity_min = 0.2
	_ash_fx.initial_velocity_max = 1.2
	_ash_fx.gravity = Vector3(0, 0.6, 0)
	_ash_fx.scale_amount_min = 1.2
	_ash_fx.scale_amount_max = 3.2
	_ash_fx.position.y = 0.95
	var ash_ramp := Gradient.new()
	ash_ramp.set_color(0, Color(1.0, 0.6, 0.25, 0.9))
	ash_ramp.add_point(0.3, Color(0.55, 0.52, 0.52, 0.8))
	ash_ramp.set_color(2, Color(0.3, 0.28, 0.28, 0.0))
	_ash_fx.color_ramp = ash_ramp
	var ash_quad := QuadMesh.new()
	ash_quad.size = Vector2(0.03, 0.03)
	var ash_mat := StandardMaterial3D.new()
	ash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ash_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	ash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ash_mat.vertex_color_use_as_albedo = true
	ash_mat.albedo_texture = dot
	ash_quad.material = ash_mat
	_ash_fx.mesh = ash_quad
	_ash_fx.local_coords = false
	add_child(_ash_fx)
	collision_mask = 5      # the world, and iron bars (layer 3)
	_swim_fx = SwimFx.new()
	add_child(_swim_fx)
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
	_flare_fx.scale_amount_min = 2.2
	_flare_fx.scale_amount_max = 5.0
	add_child(_flare_fx)
	_flare_light = OmniLight3D.new()
	_flare_light.light_color = Color(1.0, 0.6, 0.2)
	_flare_light.light_energy = 0.0
	_flare_light.omni_range = 12.0
	_flare_light.position.y = 1.2
	add_child(_flare_light)


## Called by enemies. Knocks Ember back and grants a moment of invulnerability.
func hurt(amount: int, from: Vector3) -> void:
	if _invuln > 0.0 or frozen or _ash > 0.0:
		return
	var toward: Vector3 = from - global_position
	toward.y = 0.0
	if is_mounted():
		# in the saddle: she takes the blow but keeps her seat (unless it is the last of her)
		_invuln = 1.1
		model.play("hurt", global_basis.inverse() * (toward.normalized() if toward.length() > 0.01 else global_basis.z))
		GameState.damage(amount)
		if GameState.hearts <= 0:
			mount.call("eject")
			GameState.heal_full()
			GameState.show_message("Ember collapses... and rises again from the ashes.")
			get_tree().call_group("main", "respawn")
		return
	if guarding and toward.length() > 0.01 and global_basis.z.dot(toward.normalized()) > 0.15:
		# caught on the shield: no harm done, just a shove
		_invuln = 0.35
		velocity = -toward.normalized() * 3.0
		blocked.emit()
		model.play("block")
		Sfx.play("block", -4.0, randf_range(0.92, 1.08))
		_block_fx.global_position = global_position + Vector3(0, 1.05, 0) + global_basis.z * 0.5
		_block_fx.restart()
		return
	_invuln = 1.1
	_end_moves()
	model.play("hurt", global_basis.inverse() * (toward.normalized() if toward.length() > 0.01 else global_basis.z))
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
	model.play("flare")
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
	model.play("bolt")
	Sfx.play("flare", -9.0, 1.9)
	var b := FireBolt.new()
	b.dir = global_basis.z.normalized()
	b.caster = self
	get_parent().add_child(b)
	b.global_position = global_position + Vector3(0, 1.15, 0) + b.dir * 0.7


## Ash form: for a breath she is a cloud of ash. Untouchable, unbarred, and light enough to ride hot air.
func ash_form() -> void:
	if _ash > 0.0 or _ash_cd > 0.0 or not GameState.has_item("ashform"):
		return
	_ash = ASH_TIME
	_end_moves()
	model.play("ash_out")
	collision_mask = 1
	Sfx.play("flame", -8.0, 0.6)


## The broken thing she is looking at and could mend (or let go of) from here, or null. It is judged by the
## camera, so that a thing across a gap can be picked out by looking at it.
func broken_ahead() -> Broken:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return null
	var best: Broken = null
	var best_s := 0.55
	var chest: Vector3 = global_position + Vector3(0, 1.0, 0)
	var look: Vector3 = -cam.global_basis.z
	for n in get_tree().get_nodes_in_group("broken"):
		var b := n as Broken
		if b == null or not b.in_reach(chest) or (b.on and b.keeps):
			continue
		var at: Vector3 = b.to_global(b.centre)
		var d: Vector3 = at - chest
		var score: float = look.dot((at - cam.global_position).normalized()) - d.length() * 0.012
		if d.length() < 2.2:
			score = maxf(score, 0.75)          # right beside it, she need not aim
		if b.on:
			score -= 0.05
		if score > best_s:
			best = b
			best_s = score
	return best


## Makes the broken thing ahead of her whole; or, if it is whole already, lets it go.
func rekindle() -> void:
	var b: Broken = broken_ahead()
	if b == null:
		Sfx.play("pop", -12.0, 0.6)
		return
	var to: Vector3 = b.to_global(b.centre) - global_position
	if Vector2(to.x, to.z).length() > 0.3:
		_face_yaw = atan2(to.x, to.z)
		_face_t = 0.35
	_cast = 0.0
	model.play("bolt")
	if b.on:
		b.crumble()
	else:
		b.mend()


## The Second Breath. Watches who falls near her, so that they leave something to be raised; fills up as she wins
## (and slowly by itself); and tells a tap (heal) from a hold (raise, or stay / come along).
func _breath_tick(delta: float) -> void:
	if not GameState.has_item("breath"):
		return
	breath_left = minf(1.0, breath_left + delta / 75.0)
	_known_t -= delta
	if _known_t <= 0.0:
		_known_t = 0.15
		_watch_fallen()
	if _breath_hold > 0.0:
		if Input.is_action_pressed("breath"):
			_breath_hold += delta
			if _breath_hold > 0.4:
				_breath_hold = 0.0
				_raise_fallen()
		else:
			_breath_hold = 0.0
			_heal_self()


func _watch_fallen() -> void:
	var home: Variant = get_parent().get("area")
	if home != _known_area:
		_known.clear()
		_known_area = home as Node
	for key: int in _known.keys():
		var e: Array = _known[key]
		var gone: bool = not is_instance_valid(e[0])
		if not gone:
			var foe: Node3D = e[0]
			gone = foe.is_queued_for_deletion() or int(foe.get("hp")) <= 0
			if not gone:
				e[2] = foe.global_position
				if foe.global_position.distance_to(global_position) > 24.0:
					_known.erase(key)
				continue
		_known.erase(key)
		if (e[2] as Vector3).distance_to(global_position) < 22.0 and _known_area != null and is_instance_valid(_known_area):
			breath_left = minf(1.0, breath_left + 0.34)
			var r := Remains.new(e[1])
			r.flies = e[3]
			_known_area.add_child(r)
			var under := PhysicsRayQueryParameters3D.create((e[2] as Vector3) + Vector3(0, 0.6, 0), (e[2] as Vector3) - Vector3(0, 6.0, 0), 1)
			var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(under)
			r.global_position = hit["position"] if not hit.is_empty() else e[2]
	for n in get_tree().get_nodes_in_group("enemy"):
		var foe := n as Node3D
		if foe == null or _known.has(foe.get_instance_id()) or typeof(foe.get("hp")) != TYPE_INT or int(foe.get("hp")) <= 0 or int(foe.get("hp")) > 8:
			continue
		if str(foe.get("music_cue")) == "boss" or foe.global_position.distance_to(global_position) > 15.0:
			continue
		_known[foe.get_instance_id()] = [foe, Remains.likeness(foe), foe.global_position, foe is Moth or foe is WorldWisp]


func _heal_self() -> void:
	if breath_left < 1.0:
		Sfx.play("pop", -12.0, 0.6)
		return
	if GameState.hearts >= GameState.max_hearts:
		GameState.toast("Nothing hurts")
		return
	breath_left = 0.0
	GameState.hearts = mini(GameState.max_hearts, GameState.hearts + 3)
	GameState.changed.emit()
	_cast = 0.0
	model.play("flare")
	Sfx.play("item", -9.0, 1.3)
	Sfx.play("chirp", -10.0, 0.8)
	var motes_: CPUParticles3D = FoeKit.motes(Color(0.55, 0.85, 1.0), 40, 2.2, 0.14, 1.0)
	motes_.one_shot = true
	motes_.position.y = 0.6
	add_child(motes_)
	motes_.restart()
	get_tree().create_timer(2.0).timeout.connect(motes_.queue_free)


func _raise_fallen() -> void:
	if raised != null and is_instance_valid(raised) and raised.is_in_group("raised"):
		raised.staying = not raised.staying
		GameState.toast("It stays" if raised.staying else "It comes along")
		Sfx.play("pop", -9.0, 0.8 if raised.staying else 1.2)
		return
	var best: Remains = null
	var best_d := 5.5
	for n in get_tree().get_nodes_in_group("remains"):
		var r := n as Remains
		if r != null and r.can_rise() and r.global_position.distance_to(global_position) < best_d:
			best = r
			best_d = r.global_position.distance_to(global_position)
	if best == null:
		GameState.toast("Nobody here to raise")
		return
	if breath_left < 1.0:
		GameState.toast("Not enough breath yet")
		return
	breath_left = 0.0
	var to: Vector3 = best.global_position - global_position
	if Vector2(to.x, to.z).length() > 0.2:
		_face_yaw = atan2(to.x, to.z)
		_face_t = 0.4
	_cast = 0.0
	model.play("bolt")
	raised = best.raise()


## One press of the egg button: set it down, pick it up if it is at her feet, or go to it.
func use_egg() -> void:
	if hatching or _ash > 0.0 or not GameState.has_item("egg"):
		return
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg == null:
		if not is_on_floor():
			return
		var at: Vector3 = global_position + global_basis.z * 0.62
		# set it in front of her if there is room and a floor there, else at her own feet
		var space := get_world_3d().direct_space_state
		var eye: Vector3 = global_position + Vector3(0, 0.6, 0)
		var wall := PhysicsRayQueryParameters3D.create(eye, at + global_basis.z * 0.3 + Vector3(0, 0.6, 0), 5)
		wall.exclude = [get_rid()]
		var under := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at - Vector3(0, 0.9, 0), 5)
		under.exclude = [get_rid()]
		var hit: Dictionary = space.intersect_ray(under)
		var wet: float = water_here(at)
		if not space.intersect_ray(wall).is_empty():
			at = global_position
		elif not hit.is_empty():
			at = hit["position"]
		elif wet > at.y - 1.2:
			at.y = wet                      # over the edge of a bank: it is lowered into the water
		else:
			at = global_position
		egg = PhoenixEgg.new()
		var host: Node = get_parent()
		var place: Variant = host.get("area")
		egg.position = at + Vector3(0, 0.03, 0)
		((place as Node) if place is Node else host).add_child(egg)
		model.play("use")
		Sfx.play("pickup", -8.0, 1.4)
		egg_moved.emit("set")
	elif egg.global_position.distance_to(global_position) < 1.5:
		egg.take_back()
		model.play("use")
		egg_moved.emit("taken")
	else:
		_burn_to(egg)


## She goes up in flame where she stands, and is born out of the egg.
func _burn_to(egg: PhoenixEgg) -> void:
	hatching = true
	frozen = true
	_end_moves()
	_charge = 0.0
	velocity = Vector3.ZERO
	Sfx.play("flare", -5.0, 0.8)
	_flare_fx.global_position = global_position + Vector3(0, 0.8, 0)
	_flare_fx.restart()
	model.play("ash_out")
	await get_tree().create_timer(0.16).timeout
	model.visible = false
	await get_tree().create_timer(0.24).timeout
	if not is_instance_valid(egg) or egg.is_queued_for_deletion():
		model.visible = true         # it was taken away while she burned: she is still where she was
		frozen = false
		hatching = false
		return
	var at: Vector3 = egg.global_position
	egg.remove_from_group("egg")
	egg.queue_free()
	global_position = _room_to_stand(at)
	_flare_fx.global_position = at + Vector3(0, 0.6, 0)
	_flare_fx.restart()
	_flare_light.light_energy = 8.0
	create_tween().tween_property(_flare_light, "light_energy", 0.0, 0.7)
	Sfx.play("flame", -3.0, 1.2)
	Sfx.play("chirp", -8.0, 0.7)
	_invuln = 1.0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node3D and (e as Node3D).global_position.distance_to(at) < 3.5 and e.has_method("take_hit"):
			e.take_hit(self, 2)
	get_tree().call_group("flare_target", "on_flare", at + Vector3(0, 0.8, 0))
	model.visible = true
	model.play("ash_in")
	frozen = false
	hatching = false
	egg_moved.emit("hatched")


## Where she can stand up out of an egg lying at `at`: right there, or a step to the side if a wall is close.
func _room_to_stand(at: Vector3) -> Vector3:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.5
	q.shape = cap
	q.collision_mask = 5
	q.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	for r: float in [0.0, 0.3, 0.6]:
		for k in (1 if r == 0.0 else 8):
			var p: Vector3 = at + Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * r
			q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.88, 0))
			if space.intersect_shape(q, 1).is_empty():
				return p + Vector3(0, 0.05, 0)
	return at + Vector3(0, 0.05, 0)


## Watches the story for things worth a pose - a find to hold up, a sign to read, someone speaking -
## without the world having to tell her.
func _watch_story(delta: float) -> void:
	_used_t = maxf(0.0, _used_t - delta)
	var msg: String = GameState.message_text
	var n_items: int = GameState.items.size()
	var found := ""
	if _item_count >= 0 and msg != "" and msg != _msg_seen and not frozen:
		if n_items == _item_count + 1:
			var ids: Array = GameState.items.keys()      # the newest key is the one just given
			found = str(ids[ids.size() - 1])
		elif GameState.shards > _shard_count or GameState.keys > _key_count:
			found = "treasure"
	_item_count = n_items
	_shard_count = GameState.shards
	_key_count = GameState.keys
	if msg != _msg_seen:
		_msg_seen = msg
		if msg == "":
			if _posed:
				model.release()
				_posed = false
		elif not frozen:
			_posed = true
			if found != "":
				model.held_item = found
				model.play("item")
			elif msg.begins_with("Flick"):
				model.play("flicktalk")
			elif _used_t > 0.0 and (_used_prompt.begins_with("Read") or _used_prompt.begins_with("Look")):
				model.play("read")
			elif _used_t > 0.0:
				model.play("talk")
			else:
				model.release()
				_posed = false


# ---------------------------------------------------------------- swimming

## The level of the water at this spot, or -INF where there is none she can swim in.
func water_here(p: Vector3) -> float:
	var y := -INF
	for a in get_tree().get_nodes_in_group("swim_area"):
		if not a.is_queued_for_deletion():
			y = maxf(y, float(a.call("water_level", p)))
	return y


func _stop_swimming() -> void:
	swimming = false
	diving = false
	under = false
	_gasp = false
	_climb_t = -1.0


## How long she can stay under, in seconds: twice as long with the Tide Pearl from the sea cave.
static func lungs() -> float:
	return BREATH * (2.0 if GameState.has_item("tide_pearl") else 1.0)


## Watches the water every frame: whether she is in it, out of her depth, or out of air.
func _watch_water(delta: float) -> void:
	_surface = water_here(global_position) if mount == null else -INF
	var depth: float = _surface - global_position.y
	if mount != null:
		_stop_swimming()
	elif not swimming:
		if depth > SWIM_IN and not frozen:
			swimming = true
			diving = false
			_end_moves()
			guarding = false
			_charge = 0.0
			if _ash > 0.0:
				_ash = 0.0           # wet ash does not drift
				collision_mask = 5
				_ash_cd = 0.9
				model.play("ash_in")
			_swim_fx.splash(Vector3(global_position.x, _surface, global_position.z), clampf(-velocity.y / 12.0, 0.1, 1.0))
	elif _climb_t < 0.0 and depth < SWIM_OUT and (is_on_floor() or depth < 0.9):
		_stop_swimming()
	var was_under: bool = under
	under = swimming and depth > FLOAT_DEPTH + 0.3
	if was_under and not under and swimming:
		_swim_fx.splash(Vector3(global_position.x, _surface, global_position.z), 0.15)
	if under:
		if GameState.message_text == "" and not frozen:
			breath = maxf(0.0, breath - delta)
	else:
		breath = minf(lungs(), breath + delta * lungs() / 1.6)
		_gasp = false
	if breath <= 0.0 and not _gasp:
		_gasp = true
		diving = false
		model.play("hurt", Vector3.BACK)
		GameState.damage(1)
		if GameState.hearts <= 0:
			GameState.heal_full()
			breath = lungs()
			_stop_swimming()
			GameState.show_message("The last of her fire goes out in the dark water... and somewhere on the bank, a coal takes light.")
			get_tree().call_group("main", "respawn")
	# how she lies in the water: upright when she treads it, nearly flat when she swims
	var sp: float = Vector2(velocity.x, velocity.z).length()
	var tilt := 0.0
	if swimming and _climb_t < 0.0:
		tilt = lerpf(0.10, 1.22, smoothstep(0.3, 2.2, sp))
		if under:
			tilt = clampf(atan2(maxf(sp, 0.35), velocity.y), 0.15, 2.5) if velocity.length() > 0.6 else 0.5
	_swim_tilt = lerpf(_swim_tilt, tilt, 1.0 - exp(-(6.0 if swimming else 14.0) * delta))
	if absf(_swim_tilt) < 0.002:
		_swim_tilt = 0.0
	var lie := Basis(Vector3.RIGHT, _swim_tilt)
	var pivot := Vector3(0, 1.2, 0)
	model.basis = lie
	model.position = pivot - lie * pivot
	model.set_swim(delta, swimming and _climb_t < 0.0, clampf(maxf(sp, absf(velocity.y) if under else 0.0) / SWIM_SPEED, 0.0, 1.0))
	var cam: Camera3D = get_viewport().get_camera_3d()
	var cam_wet := false
	if cam and (swimming or _swim_fx.murk > 0.0):
		cam_wet = cam.global_position.y < water_here(cam.global_position)
	_swim_fx.tick(delta, swimming, under, sp, _surface, model.head.global_position, cam, cam_wet)


## An edge in front of her that she can pull herself out onto, or Vector3.INF.
func _bank_ahead(dir: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	for reach: float in [0.5, 0.75, 1.0]:
		var at: Vector3 = global_position + dir * reach
		var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, _surface + CLIMB_MAX + 0.9, at.z), Vector3(at.x, _surface - 0.5, at.z), collision_mask, [get_rid()])
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
			continue
		var top: Vector3 = hit["position"]
		if top.y > _surface + CLIMB_MAX + 0.02:
			continue
		var room := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.24
		cap.height = 1.6
		room.shape = cap
		room.transform = Transform3D(Basis.IDENTITY, top + Vector3(0, 0.95, 0))
		room.collision_mask = collision_mask
		room.exclude = [get_rid()]
		if space.intersect_shape(room, 1).is_empty():
			return top + Vector3(0, 0.03, 0)
	return Vector3.INF


func _swim_tick(delta: float) -> void:
	var reading: bool = GameState.message_text != ""
	if _climb_t >= 0.0:
		_climb_t += delta
		var u: float = clampf(_climb_t / CLIMB_TIME, 0.0, 1.0)
		var flat: Vector3 = _climb_from.lerp(_climb_to, smoothstep(0.35, 1.0, u))
		global_position = Vector3(flat.x, lerpf(_climb_from.y, _climb_to.y, smoothstep(0.0, 0.75, u)), flat.z)
		velocity = Vector3.ZERO
		model.animate(delta, 0.0)
		if u >= 1.0:
			_stop_swimming()
			_coyote = 0.1
		return
	var dir := Vector3.ZERO
	var rise := 0.0
	if reading:
		GameState.set_prompt("")
		if _ignore_input <= 0.0 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump")):
			GameState.clear_message()
			_ignore_input = 0.2
	else:
		# in the water her hands are busy: she can only take hold of what lies in it
		var near: Interactable = _nearest_interactable()
		if near and not near.has_meta("sunken"):
			near = null
		GameState.set_prompt(near.prompt if near else "")
		if _ignore_input <= 0.0:
			if near and Input.is_action_just_pressed("interact"):
				_ignore_input = 0.25
				near.action.call()
			elif Input.is_action_just_pressed("hint"):
				GameState.show_message(GameState.hint())
		var iv: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam and iv.length() > 0.01:
			var f: Vector3 = -cam.global_basis.z
			f.y = 0.0
			var r: Vector3 = cam.global_basis.x
			r.y = 0.0
			dir = r.normalized() * iv.x - f.normalized() * iv.y
		if not _gasp:
			if Input.is_action_pressed("block"):
				diving = true
				rise -= 1.0
			if Input.is_action_pressed("jump") and under:
				rise += 1.0
	if diving and rise >= 0.0 and not under:
		diving = false
	var speed: float = DIVE_SPEED if under else SWIM_SPEED
	var want: Vector3 = dir * speed
	for a in get_tree().get_nodes_in_group("swim_area"):
		if a.has_method("current_at"):
			want += a.call("current_at", global_position) as Vector3
	velocity.x = move_toward(velocity.x, want.x, 9.0 * delta)
	velocity.z = move_toward(velocity.z, want.z, 9.0 * delta)
	var up: float
	if diving:
		up = rise * DIVE_RISE
	else:
		up = clampf((_surface - FLOAT_DEPTH - global_position.y) * 5.0, -3.0, 4.0 if _gasp else 3.0)
	velocity.y = move_toward(velocity.y, up, (40.0 if velocity.y < -4.0 else 14.0) * delta)
	move_and_slide()
	if dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-7.0 * delta))
	model.animate(delta, 0.0)
	if not under and not diving and dir.length() > 0.4 and _surface - global_position.y < FLOAT_DEPTH + 0.15:
		var bank: Vector3 = _bank_ahead(dir.normalized())
		if bank != Vector3.INF:
			_climb_t = 0.0
			_climb_from = global_position
			_climb_to = bank
			_swim_fx.splash(Vector3(global_position.x, _surface, global_position.z), 0.1)


func _in_bars() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var probe := SphereShape3D.new()
	probe.radius = 0.3
	q.shape = probe
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0, 0.9, 0))
	q.collision_mask = 4
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## True while she is on the earwig (or vaulting on or off it).
func is_mounted() -> bool:
	return mount != null and is_instance_valid(mount)


## Whether she may act this frame: nothing on screen to read, no transition, no input just used.
func input_ready() -> bool:
	return _ignore_input <= 0.0 and not frozen and GameState.message_text == ""


## The mount calls these as she gets on and off: her own collider is off while she rides.
func set_mount(m: Node3D) -> void:
	mount = m
	_body_shape.disabled = m != null
	_end_moves()
	_charge = 0.0
	guarding = false
	if m == null:
		rotation.x = 0.0
		rotation.z = 0.0
		velocity = Vector3.ZERO
		_coyote = 0.0
		_ignore_input = maxf(_ignore_input, 0.2)


## One frame in the saddle. The earwig moves her, poses her and reads the riding inputs; all that is
## left for her to do is keep her own timers running and close any message on screen.
func _ride_tick(delta: float) -> void:
	_invuln = maxf(0.0, _invuln - delta)
	_flare_cd = maxf(0.0, _flare_cd - delta)
	_ash_cd = maxf(0.0, _ash_cd - delta)
	_ignore_input = maxf(0.0, _ignore_input - delta)
	_ash_fx.emitting = false
	model.visible = _invuln <= 0.0 or fmod(_invuln, 0.14) > 0.06
	model.sword.visible = GameState.has_item("emberblade")
	model.shield.visible = GameState.has_item("wingshield")
	model.set_grip(true, true, GameState.has_item("wand"))
	model.tired = GameState.hearts <= 1 and GameState.max_hearts > 1
	model.charge = 0.0
	model.cast = -1.0
	_watch_story(delta)
	velocity = Vector3.ZERO
	if GameState.message_text != "":
		GameState.set_prompt("")
		if _ignore_input <= 0.0 and not frozen and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump")):
			GameState.clear_message()
			_ignore_input = 0.2


func start_attack() -> void:
	if _attack < 0.0 and GameState.has_item("emberblade"):
		_attack = 0.0
		Sfx.play("swing", -9.0, randf_range(0.9, 1.1))
		_struck.clear()


## The jump strike: in the air, she turns the fall into a lunge and comes down blade first. Twice the
## damage of a swing, to whatever is in front of her on the way down and where she lands.
func start_jump_attack() -> void:
	if jump_attack != 0 or hop != "" or is_on_floor() or not GameState.has_item("emberblade"):
		return
	jump_attack = 1
	_attack = 0.0            # a swing cannot start until this is over (and the bots read it as "busy")
	_struck.clear()
	var f: Vector3 = global_basis.z
	f.y = 0.0
	f = f.normalized()
	velocity.x = f.x * JUMP_ATK_SPEED
	velocity.z = f.z * JUMP_ATK_SPEED
	velocity.y = minf(velocity.y, 1.5)       # down, not further: this never carries her over a gap a jump would not
	model.play("jump_attack")
	Sfx.play("swing", -7.0, 0.8)


## Everything the blade can reach right now takes a blow (once per swing). drop stretches the reach
## further below her feet, for a strike made while she is still coming down. Returns how many were hit.
func strike(dmg: int, drop: float = 0.0) -> int:
	if not is_inside_tree():
		return 0
	var f: Vector3 = global_basis.z
	f.y = 0.0
	f = f.normalized()
	_hit_shape.height = SWORD_HIGH - SWORD_LOW + drop
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _hit_shape
	q.transform = Transform3D(Basis.IDENTITY, global_position + f * SWORD_REACH + Vector3(0, (SWORD_HIGH + SWORD_LOW - drop) * 0.5, 0))
	q.collision_mask = _sword_area.collision_mask
	q.exclude = [get_rid()]
	var n := 0
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 24):
		var b: Object = hit["collider"]
		if b == null or b == self or _struck.has(b) or not b.has_method("take_hit"):
			continue
		_struck.append(b)
		b.call("take_hit", self, dmg)
		Sfx.play("hit", -5.0, randf_range(0.9, 1.1) * (0.8 if dmg > 1 else 1.0))
		n += 1
	return n


func _end_moves() -> void:
	if jump_attack != 0:
		model.release()
	_attack = -1.0
	jump_attack = 0
	hop = ""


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
	Earwig.watch(self)            # her earwig turns up in every outdoor area she enters, once it is hers
	_watch_water(delta)
	if is_mounted():
		_ride_tick(delta)
		return
	if _body_shape.disabled:
		set_mount(null)           # the area it lived in has gone (a freed mount already reads as null, so ask the collider)
	_invuln = maxf(0.0, _invuln - delta)
	_flare_cd = maxf(0.0, _flare_cd - delta)
	_ash_cd = maxf(0.0, _ash_cd - delta)
	_ash_fx.emitting = _ash > 0.0
	if _ash > 0.0 and not frozen:
		_ash -= delta
		if _ash <= 0.0 and _in_bars():
			_ash = 0.08                     # never re-form inside a grate
		if _ash <= 0.0:
			collision_mask = 5
			_ash_cd = 0.9
			model.play("ash_in")
		# she is seen curling into ash for the first instant, then only the cloud
		model.visible = _ash > ASH_TIME - 0.14
		if model.visible:
			model.animate(delta, Vector2(velocity.x, velocity.z).length(), not is_on_floor(), velocity.y)
		var drift: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var cam3: Camera3D = get_viewport().get_camera_3d()
		var want := Vector3.ZERO
		if cam3 and drift.length() > 0.01:
			var f3: Vector3 = -cam3.global_basis.z
			f3.y = 0.0
			var r3: Vector3 = cam3.global_basis.x
			r3.y = 0.0
			want = (r3.normalized() * drift.x - f3.normalized() * drift.y) * SPEED * ASH_SPEED
		velocity.x = move_toward(velocity.x, want.x, ACCEL * delta)
		velocity.z = move_toward(velocity.z, want.z, ACCEL * delta)
		velocity.y = maxf(velocity.y - 7.0 * delta, -2.6)      # ash sinks slowly
		for d in get_tree().get_nodes_in_group("draft"):
			if (d as Draft).contains(global_position + Vector3(0, 0.9, 0)):
				velocity += (d as Draft).push * delta
				velocity.y = minf(velocity.y, 6.0)
		move_and_slide()
		GameState.set_prompt("")
		return
	_ignore_input = maxf(0.0, _ignore_input - delta)
	model.visible = _invuln <= 0.0 or fmod(_invuln, 0.14) > 0.06
	model.sword.visible = GameState.has_item("emberblade")
	model.shield.visible = GameState.has_item("wingshield")
	model.set_grip(GameState.has_item("wingshield"), GameState.has_item("emberblade"), GameState.has_item("wand"))
	model.tired = GameState.hearts <= 1 and GameState.max_hearts > 1
	model.charge = _charge
	_watch_story(delta)
	if frozen:
		velocity = Vector3.ZERO
		model.animate(delta, 0.0)
		return

	if swimming:
		_coyote = 0.0
		_swim_tick(delta)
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
		if _face_t > 0.0:
			_face_t -= delta
			rotation.y = lerp_angle(rotation.y, _face_yaw, 1.0 - exp(-12.0 * delta))
		move_and_slide()
		model.animate(delta, 0.0, not is_on_floor(), velocity.y)
		return

	var near: Interactable = _nearest_interactable()
	GameState.set_prompt(near.prompt if near else "")
	if _ignore_input <= 0.0:
		if near and Input.is_action_just_pressed("interact"):
			_ignore_input = 0.25
			_used_prompt = near.prompt
			_used_t = 0.4
			if near.get_parent() is Chest:
				var to_chest: Vector3 = (near.get_parent() as Node3D).global_position - global_position
				_face_yaw = atan2(to_chest.x, to_chest.z)
				_face_t = 0.5
				model.play("chest")
			else:
				model.play("use")
			near.action.call()
		elif Input.is_action_just_pressed("whistle"):
			Earwig.whistle(self)
		elif Input.is_action_just_pressed("ash"):
			ash_form()
		elif Input.is_action_just_pressed("egg") and GameState.has_item("egg"):
			_egg_hold = 0.001
		elif Input.is_action_just_pressed("rekindle") and GameState.has_item("rekindle"):
			rekindle()
		elif Input.is_action_just_pressed("breath") and GameState.has_item("breath"):
			_breath_hold = 0.001
		elif Input.is_action_just_pressed("hint"):
			GameState.show_message(GameState.hint())
		elif Input.is_action_just_pressed("attack") and not Input.is_action_pressed("block"):
			if not is_on_floor() and _coyote <= 0.0:
				start_jump_attack()
			elif jump_attack == 0:
				start_attack()

	if GameState.has_item("rekindle") and _ash <= 0.0:
		var was: Broken = broken_ahead()
		if was != null:
			was.show_ghost()

	_breath_tick(delta)

	# the egg: a tap sets it down, or burns her up to it; held, it comes back to her hand unhatched
	if _egg_hold > 0.0:
		if Input.is_action_pressed("egg"):
			_egg_hold += delta
			if _egg_hold > 0.55:
				_egg_hold = 0.0
				var far_egg: PhoenixEgg = PhoenixEgg.out(get_tree())
				if far_egg != null:
					far_egg.take_back()
					egg_moved.emit("taken")
		else:
			_egg_hold = 0.0
			use_egg()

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
	_yaw_was.append(rotation.y)
	while _yaw_was.size() > int(FACE_MEMORY / maxf(delta, 0.001)) + 1:
		_yaw_was.pop_front()
	var face := Vector3(sin(_yaw_was[0]), 0.0, cos(_yaw_was[0]))
	var swinging: bool = _attack >= 0.0
	guarding = GameState.has_item("wingshield") and Input.is_action_pressed("block") and is_on_floor() and not swinging
	var pace: float = 0.35 if (swinging or guarding) else 1.0
	var target: Vector3 = dir * SPEED * pace
	var accel: float = ACCEL if is_on_floor() else ACCEL * 0.35
	if jump_attack == 2:
		target = Vector3.ZERO             # planted, for the moment the blade is in the ground
	if hop != "":
		velocity.x = _hop_vel.x           # a hop is committed: no steering until she lands
		velocity.z = _hop_vel.z
	elif jump_attack == 1:
		pass                              # so is the lunge
	elif _invuln < 0.8:
		velocity.x = move_toward(velocity.x, target.x, accel * delta)
		velocity.z = move_toward(velocity.z, target.z, accel * delta)

	gliding = false
	_wings_t += delta
	_beat_t += delta
	# (a capsule resting on the ground now and then sits a few millimetres into it; lifting off on such
	# a frame still reports the floor, and without this the jump was swallowed)
	_lift = maxf(0.0, _lift - delta)
	if is_on_floor() and _lift <= 0.0:
		_coyote = 0.12
		velocity.y = -0.5
		beats = BEATS
		_wings_t = 9.0
	else:
		_coyote -= delta
		velocity.y -= GRAVITY * delta * (JUMP_ATK_GRAVITY if jump_attack == 1 else 1.0)
		# (the press that opens her wings is not also a wingbeat: they must have been open a moment)
		_open_t = _open_t + delta if _wings_t < 0.7 else 0.0
		var were_open: bool = _open_t > 0.1
		# Phoenix Plume: hold jump while falling to spread wings of flame.
		if GameState.has_item("phoenix_plume") and Input.is_action_pressed("jump") and velocity.y < 0.0 and _coyote <= 0.0 and jump_attack == 0 and hop == "":
			velocity.y = maxf(velocity.y, -GLIDE_FALL)
			gliding = true
		elif GameState.has_item("phoenix_plume") and Input.is_action_pressed("jump") and _wings_t < 0.7 and _coyote <= 0.0 and jump_attack == 0 and hop == "":
			gliding = true               # climbing, on a wingbeat or on the wind, with the wings still open
		if gliding:
			var air: Vector3 = Wind.at(get_tree(), global_position + Vector3(0, 0.9, 0))
			if air != Vector3.ZERO:
				_wings_t = 0.0
				beats = BEATS
				if air.y > 0.5:
					velocity.y = move_toward(velocity.y, maxf(air.y, velocity.y), (GRAVITY + 20.0) * delta)
				velocity.x += clampf(target.x + air.x - velocity.x, -22.0 * delta, 22.0 * delta)
				velocity.z += clampf(target.z + air.z - velocity.z, -22.0 * delta, 22.0 * delta)
			if velocity.y < 0.0:
				_wings_t = 0.0
		if Input.is_action_just_pressed("jump") and GameState.has_item("updraft") and beats > 0 and were_open and _beat_t > BEAT_AGAIN and _coyote <= 0.0 and _ignore_input <= 0.0 and jump_attack == 0 and hop == "":
			beats -= 1
			_beat_t = 0.0
			_wings_t = 0.0
			velocity.y = BEAT_UP
			Sfx.play("flame", -7.0, 1.5)
			Sfx.play("swing", -6.0, 0.6)
			_flare_fx.global_position = global_position + Vector3(0, 0.5, 0)
			_flare_fx.restart()
	if Input.is_action_just_pressed("jump") and _coyote > 0.0 and _ignore_input <= 0.0 and jump_attack == 0 and hop == "":
		_coyote = 0.0
		_lift = 0.1
		# shield up, a jump goes the way she is walking: a hop to either side, a flip back, a leap
		# forward. Standing still it is the ordinary jump.
		var way := ""
		if guarding and dir.length() > 0.3:
			var along: float = face.dot(dir)
			var across: float = Vector3(-face.z, 0.0, face.x).dot(dir)      # + is to her right
			if absf(across) > absf(along):
				way = "hop_right" if across > 0.0 else "hop_left"
			elif along < 0.0:
				way = "backflip"
			else:
				# forward: the ordinary jump, at a run rather than at a shield-walk
				velocity.x = dir.x * SPEED
				velocity.z = dir.z * SPEED
		if way == "":
			velocity.y = JUMP
		else:
			var push: Vector2 = HOP_BACK if way == "backflip" else HOP_SIDE
			hop = way
			_hop_yaw = _yaw_was[0]
			_hop_t = 0.0
			_hop_vel = dir.normalized() * push.x
			velocity = Vector3(_hop_vel.x, push.y, _hop_vel.z)
			_attack = -1.0
			swinging = false
			model.play(way)
			Sfx.play("swing", -14.0, 1.4)
	move_and_slide()
	if hop != "":
		_hop_t += delta
		if _hop_t > 0.1 and is_on_floor():
			hop = ""

	# Sword: the blade is live through the middle of the swing.
	var attack_p: float = -1.0
	if jump_attack == 1:
		# the jump strike: live all the way down, and it ends in the ground
		if velocity.y < 0.0 or is_on_floor():
			strike(JUMP_ATK_DAMAGE, 1.5)
		if is_on_floor():
			jump_attack = 2
			_jump_atk_t = 0.0
			velocity.x = 0.0
			velocity.z = 0.0
			model.play("jump_attack_land")
			Sfx.play("hit", -9.0, 0.6)
	elif jump_attack == 2:
		_jump_atk_t += delta
		if _jump_atk_t < 0.12:
			strike(JUMP_ATK_DAMAGE)
		if _jump_atk_t >= JUMP_ATK_RECOVER:
			jump_attack = 0
			_attack = -1.0
	elif swinging:
		_attack += delta
		attack_p = _attack / ATTACK_TIME
		if attack_p > 0.22 and attack_p < 0.70:
			strike(1)
		if _attack >= ATTACK_TIME:
			_attack = -1.0

	var hs: float = Vector2(velocity.x, velocity.z).length()
	if hop != "":
		rotation.y = lerp_angle(rotation.y, _hop_yaw, 1.0 - exp(-24.0 * delta))      # a hop keeps her eyes where they were
	elif dir.length() > 0.1 and jump_attack == 0:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-14.0 * delta))
	model.animate(delta, hs, not is_on_floor() and _coyote <= 0.0, velocity.y, attack_p, 1.0 if gliding else 0.0, 1.0 if guarding else 0.0)
	if global_position.y < -30.0:
		get_tree().call_group("main", "respawn")
