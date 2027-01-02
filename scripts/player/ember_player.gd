class_name EmberPlayer
extends CharacterBody3D
## Player controller for Ember: camera-relative movement, sword, interaction, damage, gliding.

const WORLD_END := 1 << 11          # the collision layer of what shuts the sky at the edge of a place: ash does not pass that
const SPEED := 5.5
const ACCEL := 32.0
const JUMP := 7.2
const GRAVITY := 21.0
const KNOCK := Vector2(7.2, 3.8)      # a blow that lands: speed away from it, speed up
const SHOVE := 3.2                    # a blow on the shield
# edges. One she all but cleared (shin height) she simply steps up onto; one at the height of her hands she hangs from,
# until jump (up she goes) or anything else (she lets go). Never an edge more than GRAB_RISE above the ground she left.
const WALK_UP := 0.40           # a kerb this high she takes in her stride, on foot
const STEP_LOW := 0.05          # (a hand's breadth of kerb used to stop her dead: too high to walk over, too low to step up)
const STEP_HIGH := 0.55
const STEP_TIME := 0.22
const GRAB_RISE := 1.75
const GRAB_REACH := 1.75              # how far above her feet her hands can take hold
const HANG := 1.55                    # how far below the edge her feet hang
const GRAB_CATCH := 0.16              # seconds to swing in under it...
const GRAB_PULL := 0.48               # ...and to pull herself up
# behind the shield
const STAB_TIME := 0.34
const LUNGE_UP := 5.4
const HANG_TIP := "{jump}  climb up        back, or any other button  let go"
const DIE_FALL := 1.05                # seconds to go down, and to blow away
const DIE_BLOW := 1.25
# gliding: she steers like something with wings, not like something with feet
const GLIDE_TURN := 2.7               # radians a second
const GLIDE_SPEED_UP := 11.2
const GLIDE_HOVER := 2.8              # below this speed she is quick and direct...
const GLIDE_NIMBLE := 11.2            # ...and picks up speed at this rate
const GLIDE_BRAKE := 11.2              # pulling back against the way she flies
const GLIDE_DRIFT := 11.2              # nothing held: she comes to a stop within a couple of metres, over what she means to land on
const FIRE_REACH := 0.95              # how near the middle of a fire counts as standing in it
const FIRE_MEND := 0.8                # seconds to a quarter of a heart
const ATTACK_TIME := 0.42
const GLIDE_FALL := 1.6
# updraft: a second tap of jump with the wings open is a wingbeat. So many to a flight; the ground, or any wind, gives them back
const BEATS := 3
const BEAT_UP := 10.6        # about 2.7 m of climb
const BEAT_AGAIN := 0.28
const ASH_TIME := 1.7
const ASH_SPEED := 1.4       # how much faster she drifts than she runs
# the sword strikes everything in a tall half round before her, as far as its point is seen to go (1.4 to 1.6 m ahead, 1.2 to
# either side: tools/probe_player.tscn -- play reach), from below her feet to over her head, so pots, small foes and low
# switches are cut as surely as tall ones, uphill and down
const SWORD_TIP := 1.62
const SWORD_SIDE := 1.18
const SWORD_BACK := 0.12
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
# Shield up she keeps the facing she raised it with, and walks backward or sideways behind it; to aim it
# elsewhere she lowers it and raises it again. Which hop a jump gives is judged against that facing (as it was
# this long ago, so that raising the shield and hopping in one movement still goes by where she was looking).
const FACE_MEMORY := 0.3
# swimming (areas answer water_level(point), see Outdoor)
const SWIM_SPEED := 3.6
const DIVE_SPEED := 3.1
const DIVE_RISE := 2.6
const FLOAT_DEPTH := 1.42    # how far her feet hang below the surface when she floats
const SWIM_IN := 1.36        # out of her depth: she swims
const SWIM_OUT := 1.20       # her feet find the bottom: she wades
const CLIMB_MAX := 0.5       # the highest edge above the water she can pull herself up onto
const CLIMB_CATCH := 0.26    # out of the water: her hands go up onto the edge, still floating...
const CLIMB_TIME := 0.5      # ...and she hauls herself up and over it
const BREATH := 22.0         # seconds under water

signal blocked
signal egg_moved(what: String)      # "set", "taken" or "hatched"

var model: EmberModel
var frozen := false          # set during area transitions
var _coyote := 0.0
const JUMP_EARLY := 0.1      # a press of jump this long before she lands still counts
var _jump_t := 0.0           # what is left of that, after a press
var _attack := -1.0          # seconds into the current swing, or < 0
var _wall_was := Vector3.ZERO  # the wall she slid along a frame ago (see _slid_wall)
var _jarred := 0.0            # the blade is still ringing: no new cut yet
var _attack_next := false    # the button was pressed again before the swing was over: the next cut follows straight on
var _struck: Array = []      # bodies already hit by this swing
var _invuln := 0.0            # nothing touches her (and she blinks) after a real hit
var _guard_t := 0.0           # nothing touches her after a blow on the shield either, but that does not show
var _grab_t := -1.0          # seconds into stepping up, hanging or climbing, or < 0
var _grab_mode := ""         # "step", "hang" or "climb"
var _floor_y := 0.0          # how high the ground was that she last stood on
var _flew := false           # her wings have been open since then
var _hang_said := false
var _drink := -1.0           # seconds into drinking from a flask, or < 0
var _guard_up := 0.0         # how long the shield has been up
var _caught := -1            # the frame in which something was caught on a shield only just raised
## The mended Emberblade does twice the harm. While a blow of the sword is being dealt this is 2 (else 1): foes that ask how
## HEAVY a blow is (FoeKit.armour, AshBake) are told the plain one, and only then does it count double.
static var keen := 1
var _stab := -1.0            # seconds into a thrust past the shield, or < 0
var pushing := Vector3.ZERO  # whatever she is pushing sets this, every frame she pushes it: the way it goes
var _push_t := 0.0
## The automated players and tests rise at once: they are about other things. (tools/test_moves tries the real thing in every area.)
static var quick_death: bool = OS.get_cmdline_user_args().has("play") or OS.get_cmdline_user_args().has("world")
static var falls := 0          # how many times her hearts have run out (nothing is written when they do: tests count this)
var dying := false           # her hearts are out: she is falling to ash (nothing can be done to her or by her)
var _grab_from := Vector3.ZERO
var _grab_hang := Vector3.ZERO
var _grab_to := Vector3.ZERO
var _grab_wait := 0.0
var _bank := 0.0              # how far she leans into a turn on the wing
var _reel := 0.0              # knocked back: her feet are not her own
var in_fire := false          # standing in the flames: they mend her
var _fires: Array = []        # every fire of this area: [its tongues, where, how far it reaches]
var _fires_of: Node = null
var _flicker: Array = []      # firelight: [the light, how bright it is, its own time]
var _light_t := 0.0
var _fire_t := 0.0
var _fire_wait := 0.0
var _fire_fx: CPUParticles3D
var _clang: MeshInstance3D
var _sword_area: Area3D
var _ignore_input := 0.0
var guarding := false
var _block_fx: CPUParticles3D
var _flare_fx: CPUParticles3D
var _flare_light: OmniLight3D
var _flare_cd := 0.0
var _ash := 0.0        # seconds of ash form left
var _ash_cd := 0.0
var _ash_free := Vector3.ZERO      # the last spot, as ash, where she was not in among bars
var _ash_fx: CPUParticles3D
var hatching := false        # burning up on the way to the egg
var _egg_hold := 0.0
var gliding := false         # her wings are open
var _wedged := 0.0           # how long she has been stuck fast in mid-air (see _wedge_tick)
var _shut_t := 0.0           # how long she has been dropping with her wings shut
var _windborne := false      # on a wind, last time she looked
var _on_wing := false        # ...and were, last frame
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
var carried: TruePhoenix = null      # the bird in her arms (see TruePhoenix: lift_up, in_hand, let_go)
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
var _arcs: Dictionary = {}    # what a blow takes in, for each depth below her feet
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
var _tick_at := Vector3.INF  # where she was when the last physics step began (see _physics_process)


func _init() -> void:
	add_to_group("player")
	# She moves sixty times a second but is drawn as often as the screen is: she is drawn where she is between two steps,
	# not where the last step left her (else, running across the camera, she shakes on any screen faster or slower
	# than sixty). The camera follows where she is drawn (FollowCamera._process). main.gd turns this off for the rest.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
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
	ss.shape = _arc(0.0)
	_sword_area.add_child(ss)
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
	_ash_fx.visible = false          # (an emitter that has never run still draws a speck where it hangs)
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


## True while nothing can touch her: just hit, just blocked, or a cloud of ash.
func untouchable() -> bool:
	return _invuln > 0.0 or _guard_t > 0.0 or _ash > 0.0 or frozen


## Whether the blow just caught came as the shield went up, with the mirror plate on it (asked by whatever was thrown).
func caught_in_time() -> bool:
	return _caught == Engine.get_physics_frames()


## Called by enemies. Knocks Ember back and grants a moment of invulnerability. A raised shield stops it if it comes from in
## front of her; not if there is no shutting it out (`plain`: a floor of fire, icy water, a hammer from above).
func hurt(amount: int, from: Vector3, plain: bool = false) -> void:
	if dying or _invuln > 0.0 or _guard_t > 0.0 or frozen or _ash > 0.0:
		return
	_fire_wait = 2.0
	var toward: Vector3 = from - global_position
	toward.y = 0.0
	if is_mounted():
		# in the saddle: she takes the blow but keeps her seat (unless it is the last of her)
		_invuln = 1.1
		model.play("hurt", global_basis.inverse() * (toward.normalized() if toward.length() > 0.01 else global_basis.z))
		GameState.damage(amount)
		if GameState.hearts <= 0:
			mount.call("eject")
		_check_alive()
		return
	if guarding and not plain and toward.length() > 0.01 and global_basis.z.dot(toward.normalized()) > 0.15:
		# caught on the shield: no harm done, just a shove
		_caught = Engine.get_physics_frames() if _guard_up <= MirrorPlate.IN_TIME and GameState.has_item("mirror") else -1
		_guard_t = 0.35
		_reel = 0.12
		velocity = -toward.normalized() * SHOVE
		# and whatever struck it is thrown back off it (a boss stands its ground: she gives way further instead)
		var foe: CharacterBody3D = ShieldBounce.striker(self, from)
		if foe != null and not ShieldBounce.stays(foe):
			ShieldBounce.throw(foe, foe.global_position - global_position, 1.6 if foe is FoeElite or (foe is Cinderling and (foe as Cinderling).size > 1.5) else 1.0)
		elif foe != null and ShieldBounce.big(foe):
			velocity = -toward.normalized() * SHOVE * 1.6
			_reel = 0.18
		blocked.emit()
		model.play("block")
		Sfx.play("block", -4.0, randf_range(0.92, 1.08))
		_block_fx.global_position = global_position + Vector3(0, 1.05, 0) + global_basis.z * 0.5
		_block_fx.restart()
		_ring_out()
		GameState.rumble(0.35, 0.1, 0.1)
		return
	_invuln = 1.1
	_end_moves()
	model.play("hurt", global_basis.inverse() * (toward.normalized() if toward.length() > 0.01 else global_basis.z))
	GameState.damage(amount)
	var away: Vector3 = global_position - from
	away.y = 0.0
	velocity = away.normalized() * KNOCK.x + Vector3(0, KNOCK.y, 0)
	_lift = 0.1
	_reel = 0.34
	_check_alive()


func _check_alive() -> void:
	if GameState.hearts <= 0:
		_die()


## Her hearts are out. She goes down, falls to ash, and the wind takes it; and where she is to begin again
## (the area says where: Main.respawn) the ash finds itself.
## No words: the fall, the ash and the sound say it all.
func _die(_words: String = "") -> void:
	if dying:
		return
	falls += 1
	if quick_death:
		_end_moves()
		_reel = 0.0
		breath = lungs()
		_stop_swimming()
		GameState.heal_full()
		get_tree().call_group("main", "respawn")
		return
	dying = true
	frozen = true
	in_fire = false
	_whole()
	_end_moves()
	_reel = 0.0
	_charge = 0.0
	guarding = false
	GameState.set_prompt("")
	collision_mask = 5
	_ash = 0.0
	model.visible = true
	model.play("collapse")
	Sfx.play("hurt", -7.0, 0.7)
	await get_tree().create_timer(DIE_FALL, false).timeout
	Sfx.play("flame", -9.0, 0.5)
	Sfx.play("rustle", -6.0, 0.8)
	_blow_away()
	var was: Array = _to_ash()
	var going := create_tween()
	going.tween_method(func(h: float) -> void:
		for e: Array in was:
			(e[0] as MeshInstance3D).set_instance_shader_parameter("hold", h), 1.0, 0.0, DIE_BLOW)
	await going.finished
	model.visible = false
	for e: Array in was:
		(e[0] as MeshInstance3D).material_override = e[1]
	model.anim.drop_act()
	await get_tree().create_timer(0.45, false).timeout
	var main: Node = get_tree().get_first_node_in_group("main")
	var screen: Control = main.get("hud") if main != null and is_instance_valid(main.get("hud")) else null
	if screen != null:
		await create_tween().tween_property(screen, "fade", 1.0, 0.35).finished
	GameState.heal_full()
	breath = lungs()
	_stop_swimming()
	get_tree().call_group("main", "respawn")
	await get_tree().physics_frame
	while main != null and is_instance_valid(main) and bool(main.get("_busy")):
		await get_tree().physics_frame          # (she is being taken somewhere else altogether)
	velocity = Vector3.ZERO
	_floor_y = global_position.y
	if screen != null:
		create_tween().tween_property(screen, "fade", 0.0, 0.45)
	await get_tree().create_timer(0.15, false).timeout
	_gather(global_position, 0.75, true)
	Sfx.play("rustle", -8.0, 1.2)
	await get_tree().create_timer(0.60, false).timeout
	_flare_fx.global_position = global_position + Vector3(0, 0.6, 0)
	_flare_fx.restart()
	_light_up(2.6, 1.3)
	Sfx.play("flare", -7.0, 0.8)
	_be_reborn(true)
	Sfx.play("chirp", -8.0, 0.7)
	await get_tree().create_timer(0.75, false).timeout
	_guard_t = 1.5            # (a moment's grace; she does not blink through it: she has only just come out of the fire)
	frozen = false
	dying = false
	GameState.flags["rose_again"] = true


func _light_up(energy: float, fade: float) -> void:
	_flare_light.light_energy = energy
	create_tween().tween_property(_flare_light, "light_energy", 0.0, fade)


var _coming: Array = []        # while she takes shape out of the fire: what each part of her is really made of
var _coming_t: Tween

## Out of the ash: she burns into shape from the feet up, with her wings open, and the fire goes out and leaves her.
## `grand` when she had run out of hearts; else it is over in a moment and never holds her up.
func _be_reborn(grand: bool) -> void:
	_whole()
	model.visible = true
	model.play("reborn" if grand else "ash_in")
	_coming = _to_ash(true)
	if not grand:
		_gather(global_position, 0.22, false)
	_coming_t = create_tween()
	_coming_t.tween_method(func(h: float) -> void:
		var bend: Variant = model._m_lower.get_shader_parameter("hip_angle")
		for e: Array in _coming:
			if is_instance_valid(e[0]):
				(e[0] as MeshInstance3D).set_instance_shader_parameter("hold", h)
				((e[0] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("hip_angle", bend)
				((e[0] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("floor_y", global_position.y), 0.0, 1.0, 0.85 if grand else 0.30)
	_coming_t.tween_callback(_whole)


## She is herself again, whatever was going on.
func _whole() -> void:
	if _coming_t != null:
		_coming_t.kill()
		_coming_t = null
	for e: Array in _coming:
		if is_instance_valid(e[0]):
			(e[0] as MeshInstance3D).material_override = e[1]
	_coming.clear()


## Ash and sparks winding in from all round to where she is about to be, and up; then, if it is `grand`, feathers of fire let go.
func _gather(at: Vector3, time: float, grand: bool) -> void:
	for k in 2:
		var p: CPUParticles3D = _ash_fx.duplicate()
		p.top_level = true
		p.visible = true
		p.one_shot = true
		p.explosiveness = 0.55
		p.amount = (260 if k == 0 else 110) if grand else (70 if k == 0 else 50)
		p.lifetime = time
		var points := PackedVector3Array()
		var goes := PackedVector3Array()
		for i in 160:
			var a: float = randf() * TAU
			var r: float = randf_range(0.9, 1.9) if grand else randf_range(0.5, 1.0)
			points.append(Vector3(cos(a) * r, 6.0 + randf_range(0.0, 0.35), sin(a) * r))      # (6 m: see _blow_away)
			# in toward the middle on a curve, and rising
			goes.append(Vector3(-cos(a) - sin(a) * 0.9, 0.55 + randf() * 0.7, -sin(a) + cos(a) * 0.9).normalized())
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
		p.emission_points = points
		p.emission_normals = goes
		p.spread = 0.0
		var pace: float = (1.9 if grand else 1.1) / time
		p.initial_velocity_min = pace * 0.7
		p.initial_velocity_max = pace
		p.damping_min = pace / time * 0.25
		p.damping_max = pace / time * 0.5
		p.gravity = Vector3(0, 1.2 / time, 0)
		p.scale_amount_min = 0.8
		p.scale_amount_max = 2.2
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.24, 0.22, 0.22, 0.0) if k == 0 else Color(1.0, 0.40, 0.08, 0.0))
		ramp.add_point(0.25, Color(0.24, 0.21, 0.21, 0.95) if k == 0 else Color(1.0, 0.45, 0.10, 1.0))
		ramp.add_point(0.75, Color(0.95, 0.30, 0.06, 1.0) if k == 0 else Color(1.0, 0.75, 0.30, 1.0))
		ramp.set_color(ramp.get_point_count() - 1, Color(1.0, 0.82, 0.40, 0.0))
		p.color_ramp = ramp
		var flake: QuadMesh = (_ash_fx.mesh as QuadMesh).duplicate()
		flake.size = Vector2(0.065, 0.065) if k == 0 else Vector2(0.035, 0.035)
		p.mesh = flake
		get_parent().add_child(p)
		p.global_position = at - Vector3(0, 6.0, 0)
		p.emitting = true
		get_tree().create_timer(time * 2.0 + 0.3, false).timeout.connect(p.queue_free)
	if not grand:
		return
	var f := CPUParticles3D.new()
	f.top_level = true
	f.one_shot = true
	f.emitting = false
	f.explosiveness = 0.9
	f.amount = 16
	f.lifetime = 2.2
	f.direction = Vector3.UP
	f.spread = 70.0
	f.initial_velocity_min = 2.0
	f.initial_velocity_max = 3.6
	f.gravity = Vector3(0, -2.2, 0)
	f.damping_min = 0.8
	f.damping_max = 1.6
	f.angle_max = 360.0
	f.angular_velocity_min = -160.0
	f.angular_velocity_max = 160.0
	var quill := MeshKit.tube(MeshKit.bezier(Vector3(0, -0.13, 0), Vector3(0.02, -0.04, 0), Vector3(-0.02, 0.05, 0), Vector3(0.03, 0.14, 0), 6), MeshKit.taper(7, Vector2(0.006, 0.003), Vector2(0.030, 0.004), 0.55), 6, Vector3.RIGHT)
	f.mesh = quill
	f.material_override = Mats.toon(Color(0.95, 0.22, 0.03), {"color2": Color(1.0, 0.75, 0.25), "gradient": 1.0, "emission": Color(1.3, 0.45, 0.08), "outline": 0.0, "double_sided": true})
	var small := Curve.new()
	small.add_point(Vector2(0.0, 1.0))
	small.add_point(Vector2(0.6, 0.9))
	small.add_point(Vector2(1.0, 0.0))
	f.scale_amount_curve = small
	get_parent().add_child(f)
	f.global_position = at + Vector3(0, 1.1, 0)
	get_tree().create_timer(time, false).timeout.connect(func() -> void:
		if is_instance_valid(f):
			f.emitting = true)
	get_tree().create_timer(time + 2.6, false).timeout.connect(f.queue_free)


## Everything she is made of turns to hot ash (or, `born`, to new flame). Returns what each part was before.
func _to_ash(born: bool = false) -> Array:
	var was: Array = []
	var shader: Shader = load("res://shaders/ember_ash.gdshader")
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var ash := ShaderMaterial.new()
		ash.shader = shader
		ash.set_shader_parameter("floor_y", global_position.y)
		ash.set_shader_parameter("born", 1.0 if born else 0.0)
		var old := mi.material_override as ShaderMaterial
		if old != null:
			for k: String in ["hip_skin", "hip_angle", "hip_joint"]:
				var v: Variant = old.get_shader_parameter(k)
				if v != null:
					ash.set_shader_parameter(k, v)
		was.append([mi, mi.material_override])
		mi.material_override = ash
		mi.set_instance_shader_parameter("hold", 0.0 if born else 1.0)
	return was


## What is left of her, on the wind.
func _blow_away() -> void:
	var gust := Vector3(1.0, 0.0, 0.4).rotated(Vector3.UP, rotation.y)
	for k in 2:
		var p: CPUParticles3D = _ash_fx.duplicate()
		p.top_level = true
		p.visible = true
		p.one_shot = false
		p.explosiveness = 0.0
		p.amount = 620 if k == 0 else 90
		p.lifetime = 1.5
		# (flakes that have yet to fly are drawn in a clump at the emitter's own middle: that is put well under the floor,
		# and they set out from points about where she kneels)
		var points := PackedVector3Array()
		for i in 160:
			points.append(Vector3(randf_range(-0.28, 0.28), 6.0 + randf_range(-0.40, 0.45), randf_range(-0.28, 0.28)))
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		p.emission_points = points
		p.direction = (gust + Vector3(0, 0.45, 0)).normalized()
		p.spread = 26.0
		p.initial_velocity_min = 0.2
		p.initial_velocity_max = 1.4
		p.gravity = gust * 3.4 + Vector3(0, 1.0, 0)
		p.scale_amount_min = 0.7 if k == 0 else 1.2
		p.scale_amount_max = 2.4 if k == 0 else 3.0
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.20, 0.18, 0.18, 1.0) if k == 0 else Color(1.0, 0.62, 0.2, 1.0))
		ramp.add_point(0.6, Color(0.17, 0.16, 0.165, 0.85) if k == 0 else Color(1.0, 0.35, 0.06, 0.8))
		ramp.set_color(2, Color(0.22, 0.21, 0.22, 0.0))
		p.color_ramp = ramp
		var flake: QuadMesh = (_ash_fx.mesh as QuadMesh).duplicate()
		flake.size = Vector2(0.075, 0.075) if k == 0 else Vector2(0.03, 0.03)
		p.mesh = flake
		get_parent().add_child(p)
		p.global_position = global_position + Vector3(0, 0.55 - 6.0, 0) + global_basis.z * 0.12
		p.emitting = true
		get_tree().create_timer(DIE_BLOW * 0.85, false).timeout.connect(func() -> void:
			if is_instance_valid(p):
				p.emitting = false)
		get_tree().create_timer(DIE_BLOW + 2.0, false).timeout.connect(p.queue_free)


## She fell, and has just been put back on safe ground (Main.fell, Dungeon): a heart gone, and a moment's grace.
func fall_hurt() -> void:
	if dying:
		return
	_end_moves()
	_reel = 0.0
	_fire_wait = 2.0
	_invuln = 1.6
	velocity = Vector3.ZERO
	model.play("hurt", Vector3.BACK)
	GameState.damage(1)
	_check_alive()


## Something sharp that she walked into: quarters of a heart, and a small push along `away`.
func prick(quarters: int, away: Vector3) -> void:
	if _invuln > 0.0 or _guard_t > 0.0 or frozen or _ash > 0.0 or is_mounted() or GameState.message_text != "":
		return
	_end_moves()
	_invuln = 0.7
	_fire_wait = 2.0
	_reel = 0.16
	velocity = Vector3(away.x, 0.0, away.z).normalized() * 4.6 + Vector3(0, 1.6, 0)
	_lift = 0.1
	model.play("hurt", global_basis.inverse() * -away)
	GameState.chip(quarters)
	_check_alive()


## A ring of light that jumps off the face of the shield where a blow landed.
func _ring_out() -> void:
	if _clang == null:
		_clang = MeshInstance3D.new()
		_clang.mesh = MeshKit.ring(0.34, 0.34, Vector2(0.012, 0.012), 36)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_clang.material_override = m
		_clang.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_clang.rotation.x = PI / 2.0
		add_child(_clang)
	var mat := _clang.material_override as StandardMaterial3D
	_clang.visible = true
	_clang.position = Vector3(0, 1.05, 0.55)
	_clang.scale = Vector3.ONE * 0.5
	mat.albedo_color = Color(1.0, 0.74, 0.34, 0.85)
	var tw := create_tween().set_parallel()
	tw.tween_property(_clang, "scale", Vector3.ONE * 1.35, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.14)
	tw.chain().tween_callback(func() -> void: _clang.visible = false)


# ---------------------------------------------------------------- standing in the fire

## Every fire of the area she is in, tongues that burn together counted as one. (Fires that walk are foes, not hearths.)
func _find_fires(area: Node) -> void:
	_fires.clear()
	_flicker.clear()
	for l in get_tree().get_nodes_in_group("flicker"):
		_flicker.append([l, (l as OmniLight3D).light_energy, randf() * 100.0])
	for n in area.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not Mats.is_fire(mi.material_override) or mi.mesh == null:
			continue
		var up: Node = mi.get_parent()
		while up != area and up != null and not up is CharacterBody3D and not up.is_in_group("enemy"):
			up = up.get_parent()
		if up != area:
			continue
		var at: Vector3 = mi.global_transform * mi.mesh.get_aabb().get_center()
		at.y = mi.global_position.y
		var known := false
		for f: Array in _fires:
			if (f[1] as Vector3).distance_to(at) < 0.7:
				(f[0] as Array).append(mi)
				known = true
				break
		if not known:
			_fires.append([[mi], at])
	for b in get_tree().get_nodes_in_group("campfire"):
		add_collision_exception_with(b)


## Fire does not burn a phoenix. Standing in one, she is mended slowly: a quarter of a heart at a time.
func _fire_tick(delta: float) -> void:
	var area: Variant = get_parent().get("area")
	if is_instance_valid(area) and area is Node and area != _fires_of and (area as Node).is_inside_tree():
		_fires_of = area
		_find_fires(_fires_of)
	_light_t += delta
	for e: Array in _flicker:
		if is_instance_valid(e[0]) and (e[0] as Node3D).global_position.distance_squared_to(global_position) < 900.0:
			var ft: float = _light_t + float(e[2])
			(e[0] as OmniLight3D).light_energy = float(e[1]) * (1.0 + 0.10 * sin(ft * 9.0) + 0.07 * sin(ft * 14.3) + 0.05 * sin(ft * 23.0))
	_fire_wait = maxf(0.0, _fire_wait - delta)
	var was: bool = in_fire
	in_fire = false
	if not swimming and _ash <= 0.0:
		for f: Array in _fires:
			var d: Vector3 = (f[1] as Vector3) - global_position
			if d.x * d.x + d.z * d.z > FIRE_REACH * FIRE_REACH or d.y < -0.7 or d.y > 1.35:
				continue
			for t: Variant in f[0]:
				if is_instance_valid(t) and (t as Node3D).is_visible_in_tree():
					in_fire = true
					break
			if in_fire:
				break
	model.in_fire = in_fire
	if _fire_fx == null and in_fire:
		_fire_fx = FoeKit.motes(Color(1.0, 0.62, 0.2), 26, 1.1, 0.10, 1.0)
		_fire_fx.position.y = 0.3
		add_child(_fire_fx)
	if _fire_fx != null:
		_fire_fx.emitting = in_fire and not GameState.whole()
	if in_fire and not was and not GameState.whole():
		Sfx.play("flame", -12.0, 1.3)
	if not in_fire or _fire_wait > 0.0 or frozen or GameState.message_text != "":
		_fire_t = 0.0
		return
	_fire_t += delta
	if _fire_t >= FIRE_MEND:
		_fire_t = 0.0
		if GameState.mend():
			Sfx.play("pickup", -20.0, 0.55 if GameState.chips > 0 else 0.8)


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
	# (it leaves her hand a step in front of her: with her nose to a wall or a shut door that was the far side of it)
	var hand: Vector3 = global_position + Vector3(0, 1.15, 0)
	var shut: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(hand, hand + b.dir * 0.75, 1, [get_rid()]))
	b.global_position = hand + b.dir * (0.7 if shut.is_empty() else maxf(0.0, hand.distance_to(shut["position"]) - 0.12))


## Ash form: for a breath she is a cloud of ash. Untouchable, unbarred, and light enough to ride hot air.
func ash_form() -> void:
	if _ash > 0.0 or _ash_cd > 0.0 or not GameState.has_item("ashform"):
		return
	_ash = ASH_TIME
	_ash_free = global_position
	_whole()
	_end_moves()
	model.play("ash_out")
	collision_mask = 1 | WORLD_END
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
	var look: Vector3 = FollowCamera.looking(cam)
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
	if GameState.whole():
		GameState.toast("Nothing hurts")
		return
	breath_left = 0.0
	for k in 12:
		GameState.mend()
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
	var up: Vector3 = _room_to_stand(at)
	if up == Vector3.INF:
		# it is somewhere she could not so much as stand up: the fire goes back the way it came, and the egg stays where it is
		Sfx.play("pop", -12.0, 0.6)
		_be_reborn(false)
		frozen = false
		hatching = false
		return
	egg.remove_from_group("egg")
	egg.queue_free()
	global_position = up
	_flare_fx.global_position = at + Vector3(0, 0.6, 0)
	_flare_fx.restart()
	_light_up(4.0, 0.7)
	Sfx.play("flame", -3.0, 1.2)
	Sfx.play("chirp", -8.0, 0.7)
	_invuln = 1.0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node3D and (e as Node3D).global_position.distance_to(at) < 3.5 and e.has_method("take_hit"):
			e.take_hit(self, 2)
	get_tree().call_group("flare_target", "on_flare", at + Vector3(0, 0.8, 0))
	_be_reborn(false)
	frozen = false
	hatching = false
	egg_moved.emit("hatched")


## Where she can stand up out of an egg lying at `at`: right there, or else the nearest floor with room for her that is to
## be had from there without going through a wall, a gate or bars. (An egg gets into places she does not fit in.)
## Vector3.INF if there is none.
func _room_to_stand(at: Vector3) -> Vector3:
	# (a creature is no wall: some of them swallow eggs, and she comes out of them, on the ground or in the air)
	var skip: Array[RID] = [get_rid()]
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node3D and (e as Node3D).global_position.distance_to(at) < 12.0:
			for b: Node in [e] + e.find_children("*", "CollisionObject3D", true, false):
				if b is CollisionObject3D:
					skip.append((b as CollisionObject3D).get_rid())
	if _fits(at, 5, 0.28, skip):
		return at + Vector3(0, 0.05, 0)
	var space := get_world_3d().direct_space_state
	var roll := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.12
	roll.shape = ball
	roll.collision_mask = 5
	roll.exclude = skip
	roll.transform = Transform3D(Basis.IDENTITY, at + Vector3(0, 0.30, 0))
	var wet: float = water_here(at)
	for r: float in [0.3, 0.6, 0.9, 1.3, 1.7, 2.2, 2.7, 3.3, 4.0]:
		for k in 16:
			var p: Vector3 = at + Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0)) * r
			roll.motion = p - at
			if space.cast_motion(roll)[0] < 1.0:
				continue
			var on: Vector3 = _stand_at(p, 1.2)
			if on != Vector3.INF:
				return on
			if wet > at.y - 0.2 and is_equal_approx(water_here(p), wet) and _fits(p):
				return p + Vector3(0, 0.05, 0)       # afloat: she comes up in the water beside it
	return Vector3.INF


## Flick, asked the way: what comes next and then, now and again, what else she is carrying about.
func _ask_flick() -> void:
	GameState.show_message(GameState.hint())
	var also: String = Trade.flick()
	if also != "":
		GameState.show_message(also)


# ---------------------------------------------------------------- the flask

func start_drink() -> void:
	if _drink >= 0.0 or not is_on_floor() or jump_attack != 0 or hop != "" or _stab >= 0.0 or _attack >= 0.0 or _ash > 0.0 or _charge > 0.0 or _reel > 0.0 or not Flask.ready_to_drink():
		return
	_drink = 0.0
	guarding = false
	model.play("drink")
	Sfx.play("pop", -12.0, 0.8)


func _stop_drinking() -> void:
	if _drink >= 0.0:
		_drink = -1.0
		model.anim.drop_act()


## She walks slowly and does nothing else until it is down. Anything that stops her before the gulp costs her nothing.
func _drink_tick(delta: float) -> void:
	if _drink < 0.0:
		return
	if frozen or swimming or _grab_t >= 0.0 or _ash > 0.0 or GameState.message_text != "" or (not is_on_floor() and _coyote <= 0.0):
		_stop_drinking()
		return
	var before: float = _drink
	_drink += delta
	_ignore_input = maxf(_ignore_input, 0.03)
	if before < Flask.GULP and _drink >= Flask.GULP:
		Flask.swallow()
		Sfx.play("splash", -20.0, 2.0)
		Sfx.play("item", -12.0, 1.4)
		_flare_fx.global_position = global_position + Vector3(0, 0.6, 0)
		_flare_fx.restart()
	if _drink >= Flask.TIME:
		_drink = -1.0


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
				model.held_item = str({"brightblade": "emberblade", "mirror": "wingshield"}.get(found, found))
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
	if swimming:
		_floor_y = global_position.y
		_flew = false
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
				_be_reborn(false)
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
			_die()
	# how she lies in the water: upright when she treads it, nearly flat when she swims
	var sp: float = Vector2(velocity.x, velocity.z).length()
	var tilt := 0.0
	if swimming and _climb_t < 0.0:
		tilt = lerpf(0.10, 1.22, smoothstep(0.3, 2.2, sp))
		if under:
			tilt = clampf(atan2(maxf(sp, 0.35), velocity.y), 0.15, 2.5) if velocity.length() > 0.6 else 0.5
	_swim_tilt = lerpf(_swim_tilt, tilt, 1.0 - exp(-(6.0 if swimming and _climb_t < 0.0 else 14.0) * delta))
	if absf(_swim_tilt) < 0.002:
		_swim_tilt = 0.0
	if swimming or is_on_floor():
		_bank = lerpf(_bank, 0.0, 1.0 - exp(-12.0 * delta))
	var lie := Basis(Vector3.BACK, _bank) * Basis(Vector3.RIGHT, _swim_tilt)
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
		# Out over an edge as she gets up onto a ledge (the "ledge" pose, EmberAnim): hands up onto it while she still
		# floats and drifts in against it, then a haul, a knee over, and up. (Lifted straight up out of the water
		# standing, as she was, she looked like something on a string.)
		var was: float = _climb_t
		_climb_t += delta
		var near: Vector3 = _climb_from.lerp(Vector3(_climb_to.x, _climb_from.y, _climb_to.z), 0.3)
		var into := Vector3(_climb_to.x - _climb_from.x, 0.0, _climb_to.z - _climb_from.z)
		if into.length() > 0.05:
			rotation.y = lerp_angle(rotation.y, atan2(into.x, into.z), 1.0 - exp(-14.0 * delta))      # square on to the edge
		if _climb_t < CLIMB_CATCH:
			var c: float = smoothstep(0.0, 1.0, _climb_t / CLIMB_CATCH)
			global_position = _climb_from.lerp(near, c) + Vector3(0, 0.08 * c, 0)
		else:
			if was < CLIMB_CATCH:
				model.release()
				Sfx.play("swing", -18.0, 0.7)
			var u: float = clampf((_climb_t - CLIMB_CATCH) / CLIMB_TIME, 0.0, 1.0)
			var low: Vector3 = near + Vector3(0, 0.08, 0)
			var flat: Vector3 = low.lerp(_climb_to, smoothstep(0.45, 1.0, u))
			global_position = Vector3(flat.x, lerpf(low.y, _climb_to.y, smoothstep(0.0, 0.78, u)), flat.z)
			if u >= 1.0:
				_stop_swimming()
				_coyote = 0.1
		velocity = Vector3.ZERO
		model.animate(delta, 0.0, true, 0.0)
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
				_ask_flick()
		var iv: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam and iv.length() > 0.01:
			var f: Vector3 = -FollowCamera.steering(cam).z
			f.y = 0.0
			var r: Vector3 = FollowCamera.steering(cam).x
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
	# out over an edge she swims at; or, facing one, at a press of Jump (which is what somebody presses to get out)
	var out_way: Vector3 = dir.normalized() if dir.length() > 0.4 else Vector3.ZERO
	if out_way == Vector3.ZERO and not reading and _ignore_input <= 0.0 and Input.is_action_just_pressed("jump"):
		out_way = Vector3(global_basis.z.x, 0.0, global_basis.z.z).normalized()
	if not under and not diving and out_way != Vector3.ZERO and _surface - global_position.y < FLOAT_DEPTH + 0.15:
		var bank: Vector3 = _bank_ahead(out_way)
		if bank != Vector3.INF:
			_climb_t = 0.0
			_climb_from = global_position
			_climb_to = bank
			model.play("ledge")
			_swim_fx.splash(Vector3(global_position.x, _surface, global_position.z), 0.1)


# ---------------------------------------------------------------- catching an edge

## An edge in front of her that she can get up onto, or Vector3.INF: a real top with room to stand on it, between `low`
## and `high` above her feet, on something solid. A body with the meta "no_grab" cannot be caught.
func _edge_ahead(dir: Vector3, low: float, high: float) -> Vector3:
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [get_rid()]
	for shin: float in [0.06, 0.45, 0.85, 1.25, 1.6]:
		if shin > high:
			break
		var from: Vector3 = global_position + Vector3(0, shin, 0)
		var face: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * 0.62, 1, skip))
		if face.is_empty() or absf((face["normal"] as Vector3).y) > 0.35:
			continue
		var body: Object = face["collider"]
		# (nor does she hang from what moves: it would go on without her)
		if not body is StaticBody3D or (body is AnimatableBody3D and high > STEP_HIGH) or body.has_meta("no_grab") or dir.dot(-(face["normal"] as Vector3)) < 0.5:
			continue
		var into: Vector3 = -(face["normal"] as Vector3)
		into.y = 0.0
		into = into.normalized()
		var at: Vector3 = (face["position"] as Vector3) + into * 0.30
		var top: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, global_position.y + high + 0.02, at.z), Vector3(at.x, global_position.y + maxf(low, shin), at.z), 1, skip))
		if top.is_empty() or (top["normal"] as Vector3).y < 0.8 or (top["collider"] as Object).has_meta("no_grab"):
			continue
		var stand: Vector3 = top["position"]
		var room := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.24
		cap.height = 1.6
		room.shape = cap
		room.transform = Transform3D(Basis.IDENTITY, stand + Vector3(0, 0.90, 0))
		room.collision_mask = collision_mask
		room.exclude = skip
		if not space.intersect_shape(room, 1).is_empty():
			continue
		_grab_hang = (face["position"] as Vector3) - into * 0.30
		_grab_hang.y = stand.y - HANG
		# (never down through the ground, if there is some close under her)
		var under: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.3, 0), Vector3(global_position.x, _grab_hang.y, global_position.z), 1, skip))
		if not under.is_empty():
			_grab_hang.y = maxf(_grab_hang.y, (under["position"] as Vector3).y + 0.02)
		_face_yaw = atan2(into.x, into.z)
		return stand + Vector3(0, 0.02, 0)
	return Vector3.INF


func _try_grab(dir: Vector3) -> bool:
	var afoot: bool = is_on_floor()
	if afoot and not is_on_wall():
		return false
	# (a kerb is walked up at a stroll too; an edge overhead is only caught by somebody who means it)
	if (_coyote > 0.0 and not afoot) or _grab_wait > 0.0 or _reel > 0.0 or dir.length() < (0.12 if afoot else 0.4) or velocity.y > 1.2 or hop != "" or jump_attack != 0 or _attack >= 0.0 or _ignore_input > 0.0:
		return false
	var way: Vector3 = dir.normalized()
	var edge: Vector3 = _edge_ahead(way, STEP_LOW, WALK_UP if afoot else STEP_HIGH)
	var mode := "step"
	if edge == Vector3.INF and velocity.y < 0.0 and not _flew and not afoot:
		# out of a jump or a fall, not out of the air on wings: those she must land with
		mode = "hang"
		edge = _edge_ahead(way, STEP_HIGH, GRAB_REACH)
	if edge == Vector3.INF or (not afoot and edge.y > _floor_y + GRAB_RISE):
		return false
	_grab_t = 0.0
	_grab_mode = mode
	_grab_from = global_position
	_grab_to = edge
	gliding = false
	guarding = false
	_charge = 0.0
	if mode == "step":
		_grab_hang = Vector3(velocity.x, 0.0, velocity.z)      # (what speed she had, to run on with)
		model.play("step_up")
	else:
		model.play("ledge")
		Sfx.play("hit", -16.0, 1.5)
	velocity = Vector3.ZERO
	return true


## Which way the one long wall faces that she is sliding along on level ground, or zero. Only that: at a corner, square or round,
## between two walls, or with a stair or a slope under her or before her, her speed along what she touches would throw her off
## her line, and she goes on as if there were nothing to it.
func _slid_wall() -> Vector3:
	var was: Vector3 = _wall_was
	_wall_was = Vector3.ZERO
	if not is_on_wall() or not is_on_floor() or get_floor_normal().y < 0.995:
		return Vector3.ZERO
	var wall: Vector3 = get_wall_normal()
	if absf(wall.y) > 0.1:
		return Vector3.ZERO
	wall.y = 0.0
	wall = wall.normalized()
	for i in get_slide_collision_count():
		var c: KinematicCollision3D = get_slide_collision(i)
		for k in c.get_collision_count():
			var n: Vector3 = c.get_normal(k)
			if n.y < 0.995 and n.dot(wall) < 0.995:
				return Vector3.ZERO
	_wall_was = wall
	return wall if was.dot(wall) > 0.99999 else Vector3.ZERO


## Caught between two steep faces, or in something, she neither stands nor falls. There she has footing enough to
## jump, and if that does not get her out she is set down on the nearest free floor, or failing that on the last good
## ground, at no cost: it was not her doing.
func _wedge_tick(moved: float, due: float, delta: float) -> void:
	if is_on_floor() or gliding or swimming or _windborne or velocity.y > 0.5 or moved > 0.1 * due:
		_wedged = 0.0 if is_on_floor() else maxf(0.0, _wedged - delta * 0.5)
		return
	_wedged += delta
	if _wedged < 0.2:
		return
	velocity = Vector3.ZERO
	_coyote = 0.1
	if jump_attack != 0 or hop != "":
		jump_attack = 0
		hop = ""
		model.anim.drop_act()
	if _wedged > 1.5:
		_wedged = 0.0
		var beside: Vector3 = _nearest_footing()
		if beside != Vector3.INF:
			global_position = beside
		else:
			get_tree().call_group("main", "respawn")


## A free place to stand within a few steps, on the level she last stood on, with no wall between.
func _nearest_footing() -> Vector3:
	if absf(global_position.y - _floor_y) > 3.0:
		return Vector3.INF
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [get_rid()]
	var room := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.6
	room.shape = cap
	room.collision_mask = collision_mask
	room.exclude = skip
	var here := Vector3(global_position.x, _floor_y + 1.2, global_position.z)
	for far: float in [0.5, 0.9, 1.4, 2.0, 2.7, 3.5]:
		for k in 12:
			var there: Vector3 = here + Vector3(sin(TAU * k / 12.0), 0, cos(TAU * k / 12.0)) * far
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(here, there, 5, skip)).is_empty():
				continue
			var ground: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(there, there + Vector3(0, -2.2, 0), 1, skip))
			if ground.is_empty() or (ground["normal"] as Vector3).y < 0.75:
				continue
			var stand: Vector3 = (ground["position"] as Vector3) + Vector3(0, 0.05, 0)
			room.transform = Transform3D(Basis.IDENTITY, stand + Vector3(0, 0.88, 0))
			if space.intersect_shape(room, 1).is_empty():
				return stand
	return Vector3.INF


func _let_go() -> void:
	_grab_t = -1.0
	_grab_mode = ""
	_grab_wait = 0.55
	_floor_y = global_position.y          # what she lets go of, she cannot catch again a moment later further down than this allows
	velocity = Vector3.ZERO
	model.anim.drop_act()
	if GameState.banner == HANG_TIP:
		GameState.banner = ""
		GameState.changed.emit()


func _grab_tick(delta: float) -> void:
	_grab_t += delta
	GameState.set_prompt("")
	velocity = Vector3.ZERO
	rotation.y = lerp_angle(rotation.y, _face_yaw, 1.0 - exp(-18.0 * delta))
	match _grab_mode:
		"step":
			# up and over in one movement, never down first
			var k: float = clampf(_grab_t / STEP_TIME, 0.0, 1.0)
			var on: Vector3 = _grab_from.lerp(_grab_to, smoothstep(0.15, 1.0, k))
			global_position = Vector3(on.x, lerpf(_grab_from.y, _grab_to.y, smoothstep(0.0, 0.7, k)), on.z)
			model.animate(delta, 2.0, false, 0.0)
			if k >= 1.0:
				_grab_t = -1.0
				_grab_mode = ""
				_coyote = 0.1
				velocity = _grab_hang.limit_length(SPEED)
			return
		"hang":
			global_position = _grab_from.lerp(_grab_hang, smoothstep(0.0, GRAB_CATCH, _grab_t))
			model.animate(delta, 0.0, true, 0.0)
			if _grab_t < GRAB_CATCH:
				return
			if GameState.banner == "" and not _hang_said:
				_hang_said = true
				GameState.banner = HANG_TIP
				GameState.changed.emit()
			if Input.is_action_just_pressed("jump"):
				_grab_mode = "climb"
				_grab_t = 0.0
				model.release()
				Sfx.play("swing", -18.0, 0.7)
				if GameState.banner == HANG_TIP:
					GameState.banner = ""
					GameState.changed.emit()
				return
			var iv: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
			var cam: Camera3D = get_viewport().get_camera_3d()
			var away := false
			if cam and iv.length() > 0.5:
				var push: Vector3 = FollowCamera.steering(cam).x * iv.x + FollowCamera.steering(cam).z * iv.y
				push.y = 0.0
				away = push.normalized().dot(Vector3(sin(_face_yaw), 0, cos(_face_yaw))) < -0.5
			var other := false
			for act: String in ["attack", "block", "interact", "ash", "flare", "egg", "rekindle", "breath", "whistle"]:
				if Input.is_action_just_pressed(act):
					other = true
			if away or other:
				_ignore_input = 0.12
				_let_go()
		"climb":
			var u: float = clampf(_grab_t / GRAB_PULL, 0.0, 1.0)
			var flat: Vector3 = _grab_hang.lerp(_grab_to, smoothstep(0.50, 1.0, u))
			global_position = Vector3(flat.x, lerpf(_grab_hang.y, _grab_to.y, smoothstep(0.0, 0.78, u)), flat.z)
			model.animate(delta, 0.0, true, 0.0)
			if u >= 1.0:
				_grab_t = -1.0
				_grab_mode = ""
				_coyote = 0.1


## Steering on the wing: she comes round in a curve and leans into it; pulled straight back, she slows first.
func _glide_steer(want: Vector3, delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed: float = flat.length()
	var turn := 0.0
	if want.length() < 0.3:
		if not _windborne:                # (a wind may carry her as it likes)
			flat = flat.move_toward(Vector3.ZERO, GLIDE_DRIFT * delta)
	elif speed < GLIDE_HOVER:
		flat = flat.move_toward(want, GLIDE_NIMBLE * delta)      # all but hovering: she goes where she is pointed at once
	else:
		var off: float = flat.signed_angle_to(want, Vector3.UP)
		if absf(off) > 2.3:
			flat = flat.move_toward(Vector3.ZERO, GLIDE_BRAKE * delta)
		else:
			# (the slower she flies the tighter she can turn, and a hard turn slows her: or she would circle what she aims at)
			var most: float = GLIDE_TURN * clampf(SPEED / maxf(speed, 1.0), 1.0, 2.0)
			turn = clampf(off * 4.0, -most, most)
			flat = flat.rotated(Vector3.UP, turn * delta)
			var pace: float = want.length() * (1.0 - 0.5 * smoothstep(0.7, 1.9, absf(off)))
			flat = flat.normalized() * move_toward(speed, pace, GLIDE_SPEED_UP * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	_bank = lerpf(_bank, -turn / GLIDE_TURN * 0.42, 1.0 - exp(-6.0 * delta))


## Whether any part of her is in among iron bars, or would be if she were whole here.
func _in_bars() -> bool:
	return not _fits(global_position, 4, 0.25)


## Whether her body has room at `p` (its feet), as far as what is on these layers goes.
func _fits(p: Vector3, layers: int = 5, wide: float = 0.28, skip: Array[RID] = []) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = wide
	cap.height = 1.5
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.88, 0))
	q.collision_mask = layers
	q.exclude = skip if not skip.is_empty() else ([get_rid()] as Array[RID])
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## The floor she could stand on at `p`, from a step above it to `down` below, if there is room for her there; else Vector3.INF.
func _stand_at(p: Vector3, down: float) -> Vector3:
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), p - Vector3(0, down, 0), 5, [get_rid()]))
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
		return Vector3.INF
	var on: Vector3 = (hit["position"] as Vector3) + Vector3(0, 0.05, 0)
	return on if _fits(on) else Vector3.INF


## Her time as ash is up and she is in among bars: she comes out on the nearer side of them, if there is floor there and
## no wall or door between; failing that, or if there is nothing in it, on the side she went in by.
func _out_of_bars() -> void:
	var space := get_world_3d().direct_space_state
	var back: float = global_position.distance_to(_ash_free)
	var far := 0.1
	while far < minf(back - 0.15, 2.5):
		for k in 16:
			var p: Vector3 = global_position + Vector3(sin(TAU * k / 16.0), 0, cos(TAU * k / 16.0)) * far
			var on: Vector3 = _stand_at(p, 1.2)
			if on == Vector3.INF:
				continue
			var shut := false
			for y: float in [0.4, 0.9, 1.4]:
				if not space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, y, 0), on + Vector3(0, y, 0), 1, [get_rid()])).is_empty():
					shut = true
			if not shut:
				global_position = on
				velocity = Vector3.ZERO
				return
		far += 0.1
	global_position = _ash_free
	velocity = Vector3.ZERO


## True while she is on the earwig (or vaulting on or off it).
func is_mounted() -> bool:
	return mount != null and is_instance_valid(mount)


## Whether she may act this frame: nothing on screen to read, no transition, no input just used.
func input_ready() -> bool:
	return _ignore_input <= 0.0 and not frozen and GameState.message_text == ""


## The mount calls these as she gets on and off: her own collider is off while she rides.
func set_mount(m: Node3D) -> void:
	mount = m
	if m != null:
		# the mount carries her from its own physics step: drawn between steps as she is, or she would shake in the saddle
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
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
	_jarred = maxf(0.0, _jarred - delta)
	_flare_cd = maxf(0.0, _flare_cd - delta)
	_ash_cd = maxf(0.0, _ash_cd - delta)
	_ignore_input = maxf(0.0, _ignore_input - delta)
	_ash_fx.emitting = false
	model.visible = _invuln <= 0.0 or fmod(_invuln, 0.14) > 0.06
	model.sword.visible = GameState.has_item("emberblade")
	model.shield.visible = GameState.has_item("wingshield")
	model.set_upgrades(GameState.has_item("brightblade"), GameState.has_item("mirror"))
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
	if _attack < 0.0 and _jarred <= 0.0 and GameState.has_item("emberblade"):
		_attack = 0.0
		Sfx.play("swing", -9.0, randf_range(0.9, 1.1))
		_struck.clear()


## The way the stick is pushed, on the ground plane, by the camera.
func _stick() -> Vector3:
	var iv: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or iv.length() < 0.05:
		return Vector3.ZERO
	var f: Vector3 = -FollowCamera.steering(cam).z
	f.y = 0.0
	var r: Vector3 = FollowCamera.steering(cam).x
	r.y = 0.0
	return r.normalized() * iv.x - f.normalized() * iv.y


## Shield up, a thrust past the side of it. The shield stays where it is.
func start_stab() -> void:
	if _stab >= 0.0 or not GameState.has_item("emberblade"):
		return
	_stab = 0.0
	_struck.clear()
	model.play("stab")
	Sfx.play("swing", -10.0, 1.5)


## Shield up and pressing forward: she leaps at what is in front of her and brings the blade down on it.
func start_lunge() -> void:
	if jump_attack != 0 or _stab >= 0.0 or not GameState.has_item("emberblade"):
		return
	jump_attack = 1
	_attack = 0.0
	_struck.clear()
	_coyote = 0.0
	_lift = 0.12
	guarding = false
	var f: Vector3 = global_basis.z
	f.y = 0.0
	f = f.normalized()
	velocity = f * JUMP_ATK_SPEED + Vector3(0, LUNGE_UP, 0)
	model.play("jump_attack")
	Sfx.play("swing", -7.0, 0.8)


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


## The half round the blade sweeps, standing on her feet and facing +Z, and `drop` further down.
func _arc(drop: float) -> ConvexPolygonShape3D:
	if not _arcs.has(drop):
		var pts := PackedVector3Array()
		for y: float in [SWORD_LOW - drop, SWORD_HIGH]:
			for k in 11:
				var a: float = PI * k / 10.0
				pts.append(Vector3(cos(a) * SWORD_SIDE, y, sin(a) * SWORD_TIP))
			pts.append(Vector3(SWORD_SIDE * 0.9, y, -SWORD_BACK))
			pts.append(Vector3(-SWORD_SIDE * 0.9, y, -SWORD_BACK))
		var s := ConvexPolygonShape3D.new()
		s.points = pts
		_arcs[drop] = s
	return _arcs[drop]


## Everything the blade can reach right now takes a blow (once per swing). drop stretches the reach
## further below her feet, for a strike made while she is still coming down. Returns how many were hit.
func strike(dmg: int, drop: float = 0.0) -> int:
	if not is_inside_tree():
		return 0
	var f: Vector3 = global_basis.z
	f.y = 0.0
	f = f.normalized()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _arc(drop)
	q.transform = Transform3D(Basis(Vector3.UP.cross(f), Vector3.UP, f), global_position)
	q.collision_mask = _sword_area.collision_mask
	q.exclude = [get_rid()]
	var n := 0
	var keen_edge: bool = GameState.has_item("brightblade")
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 24):
		var b: Object = hit["collider"]
		if b == null or b == self or _struck.has(b) or not b.has_method("take_hit") or _walled_off(b):
			continue
		_struck.append(b)
		if keen_edge and (b.has_method("armour") or b is AshBake):
			keen = 2
			b.call("take_hit", self, dmg)
			keen = 1
		else:
			b.call("take_hit", self, dmg * (2 if keen_edge else 1))
		Sfx.play("hit", -5.0, randf_range(0.9, 1.1) * (0.8 if dmg > 1 else 1.0))
		n += 1
	return n


## Whether a wall stands between her and something the blade's reach takes in: it is not to be cut through stone,
## or through a shut door. Two lines are tried, one to it and one level with her chest (over a low wall she can reach,
## and down off a ledge); only a still, solid thing that is no part of a foe counts, and only well short of the mark
## (a switch may be set into its wall).
func _walled_off(b: Object) -> bool:
	var it := b as Node3D
	if it == null:
		return false
	var chest: Vector3 = global_position + Vector3(0, 1.05, 0)
	var at: Vector3 = it.global_position
	var flat: float = Vector2(at.x - chest.x, at.z - chest.z).length()
	if flat < 0.6 or flat > SWORD_TIP + 1.0:
		return false                  # (on top of her; or a long thing whose middle is somewhere else)
	var space := get_world_3d().direct_space_state
	for aim: Vector3 in [at + Vector3(0, 0.35, 0), Vector3(at.x, chest.y, at.z)]:
		var skip: Array[RID] = [get_rid()]
		var shut := false
		for tries in 6:
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, aim, 1, skip))
			if hit.is_empty():
				break
			var c: Object = hit["collider"]
			var solid: bool = c is StaticBody3D and not c is AnimatableBody3D and c != b and (hit["position"] as Vector3).distance_to(aim) > 0.5
			var up: Node = c as Node
			while solid and up != null:
				if up == it or up.has_method("take_hit") or up.is_in_group("enemy"):
					solid = false
				up = up.get_parent()
			if solid:
				shut = true
				break
			skip.append(hit["rid"])
		if not shut:
			return false
	return true


## The blade has met nothing that gives. If it is about to go into a wall or a rock, it rings, throws sparks and springs back.
func _against_stone() -> bool:
	var f: Vector3 = global_basis.z
	f.y = 0.0
	f = f.normalized()
	var space := get_world_3d().direct_space_state
	for a: float in [0.0, 0.45, -0.45]:
		var from: Vector3 = global_position + Vector3(0, 1.05, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + f.rotated(Vector3.UP, a) * 1.30, 1, [get_rid()])
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty() or (hit["normal"] as Vector3).y > 0.6 or not (hit["collider"] is StaticBody3D) or (hit["collider"] as Object).has_method("take_hit"):
			continue
		var at: Vector3 = hit["position"]
		_attack = -1.0
		_attack_next = false
		_jarred = 0.24
		var made: String = HitSurface.at(hit["collider"], at, hit["normal"])
		HitSurface.sound(made)
		if HitSurface.rings(made):
			_block_fx.global_position = at + (hit["normal"] as Vector3) * 0.05
			_block_fx.restart()
		if HitSurface.rings(made) or made == "wood":
			GameState.rumble(0.35, 0.10, 0.10)
			model.play("clang")
		else:                    # (earth, leaves and cloth take the blade softly: no bounce, no sparks)
			GameState.rumble(0.15, 0.06, 0.08)
		return true
	return false


func _end_moves() -> void:
	if carried != null:
		carried.let_go()
	_stab = -1.0
	_stop_drinking()
	if _grab_t >= 0.0:
		_let_go()
	if jump_attack != 0:
		model.release()
	_attack = -1.0
	_attack_next = false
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
		if d < it.reach and it.has_meta("least"):
			d += 3.0            # (anything else in reach comes before a bird underfoot)
			if d < best_d:
				best = it
				best_d = d
		elif d < it.reach and d < best_d:
			best = it
			best_d = d
	return best


func _physics_process(delta: float) -> void:
	# put somewhere else since the last step (a door, a respawn, a test): drawn there at once, not slid there
	if _tick_at != Vector3.INF and global_position.distance_to(_tick_at) > 1.5:
		reset_physics_interpolation()
	_tick_at = global_position
	if dying:
		if model.visible and not swimming:
			velocity.x = move_toward(velocity.x, 0.0, 9.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 9.0 * delta)
			velocity.y = -0.5 if is_on_floor() else velocity.y - GRAVITY * delta
			move_and_slide()
		model.animate(delta, 0.0)
		return
	_guard_t = maxf(0.0, _guard_t - delta)
	_jump_t = maxf(0.0, _jump_t - delta)
	_reel = maxf(0.0, _reel - delta)
	_fire_tick(delta)
	Earwig.watch(self)            # her earwig turns up in every outdoor area she enters, once it is hers
	_watch_water(delta)
	if is_mounted():
		_ride_tick(delta)
		return
	if _body_shape.disabled:
		set_mount(null)           # the area it lived in has gone (a freed mount already reads as null, so ask the collider)
	_invuln = maxf(0.0, _invuln - delta)
	_jarred = maxf(0.0, _jarred - delta)
	_flare_cd = maxf(0.0, _flare_cd - delta)
	_ash_cd = maxf(0.0, _ash_cd - delta)
	_ash_fx.emitting = _ash > 0.0
	if _ash > 0.0:
		_ash_fx.visible = true
	if _ash > 0.0 and not frozen:
		_ash -= delta
		if _fits(global_position, 4):
			_ash_free = global_position
		elif _ash <= 0.0:
			_out_of_bars()                  # never whole again inside a grate
		if _ash <= 0.0:
			collision_mask = 5
			_ash_cd = 0.9
			_be_reborn(false)
			_light_up(1.6, 0.45)
			Sfx.play("flame", -12.0, 1.5)
		# she is seen curling into ash for the first instant, then only the cloud
		model.visible = _ash > ASH_TIME - 0.14 or _ash <= 0.0
		if model.visible:
			model.animate(delta, Vector2(velocity.x, velocity.z).length(), not is_on_floor(), velocity.y)
		var drift: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var cam3: Camera3D = get_viewport().get_camera_3d()
		var want := Vector3.ZERO
		if cam3 and drift.length() > 0.01:
			var f3: Vector3 = -FollowCamera.steering(cam3).z
			f3.y = 0.0
			var r3: Vector3 = FollowCamera.steering(cam3).x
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
	model.set_grip(GameState.has_item("wingshield") and carried == null, GameState.has_item("emberblade") and carried == null, GameState.has_item("wand"))
	model.tired = GameState.hearts <= 1 and GameState.max_hearts > 1
	model.charge = _charge
	_watch_story(delta)
	Trade.catch_up()
	model.set_upgrades(GameState.has_item("brightblade"), GameState.has_item("mirror"))
	_drink_tick(delta)
	if frozen:
		velocity = Vector3.ZERO
		model.animate(delta, 0.0)
		return

	if swimming:
		_coyote = 0.0
		_swim_tick(delta)
		return

	if _grab_t >= 0.0:
		_grab_tick(delta)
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

	var near: Interactable = _nearest_interactable() if carried == null else null
	GameState.set_prompt(near.prompt if near else "")
	if carried != null:
		carried.in_hand()
	if _ignore_input <= 0.0 and carried == null:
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
		elif Input.is_action_just_pressed("drink"):
			start_drink()
		elif Input.is_action_just_pressed("hint"):
			_ask_flick()
		elif Input.is_action_just_pressed("attack"):
			if not is_on_floor() and _coyote <= 0.0:
				start_jump_attack()
			elif jump_attack == 0 and guarding:
				# from behind the shield: a leap with the blade overhead if she is pressing forward, else a quick thrust past its edge
				if _stick().dot(global_basis.z) > 0.45:
					start_lunge()
				else:
					start_stab()
			elif jump_attack == 0:
				if _attack > ATTACK_TIME * 0.35:
					_attack_next = true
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
	if GameState.has_item("wand") and _ignore_input <= 0.0 and carried == null:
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
		var f: Vector3 = -FollowCamera.steering(cam).z
		f.y = 0.0
		f = f.normalized()
		var r: Vector3 = FollowCamera.steering(cam).x
		r.y = 0.0
		r = r.normalized()
		dir = r * iv.x - f * iv.y
	_yaw_was.append(rotation.y)
	while _yaw_was.size() > int(FACE_MEMORY / maxf(delta, 0.001)) + 1:
		_yaw_was.pop_front()
	var face := Vector3(sin(_yaw_was[0]), 0.0, cos(_yaw_was[0]))
	var swinging: bool = _attack >= 0.0
	guarding = GameState.has_item("wingshield") and Input.is_action_pressed("block") and is_on_floor() and not swinging and _drink < 0.0 and carried == null
	_guard_up = _guard_up + delta if guarding else 0.0
	var pace: float = 0.35 if (swinging or guarding or _drink >= 0.0) else 1.0
	if carried != null:
		pace *= TruePhoenix.LOAD
	var target: Vector3 = dir * SPEED * pace
	var accel: float = ACCEL if is_on_floor() else ACCEL * 0.35
	if jump_attack == 2:
		target = Vector3.ZERO             # planted, for the moment the blade is in the ground
	if hop != "":
		velocity.x = _hop_vel.x           # a hop is committed: no steering until she lands
		velocity.z = _hop_vel.z
	elif jump_attack == 1:
		pass                              # so is the lunge
	elif _on_wing and not is_on_floor():
		_glide_steer(target, delta)
	elif _reel <= 0.0:
		var wall: Vector3 = _slid_wall()
		# (met all but head on she stops at it, as she always has)
		if wall != Vector3.ZERO and absf(wall.x) > 0.05 and absf(wall.z) > 0.05 and target.length() > 0.1 and target.normalized().dot(wall.normalized()) > -0.9:
			# against a wall that does not run north or east: along it and into it, not along the compass. (Taken by
			# the compass, what she gained along it each frame she lost again, and at anything like head on she crept.)
			var along := Vector3(-wall.z, 0.0, wall.x)
			var flat := Vector3(velocity.x, 0.0, velocity.z)
			flat = along * move_toward(flat.dot(along), target.dot(along), accel * delta) + wall * move_toward(flat.dot(wall), target.dot(wall), accel * delta)
			velocity.x = flat.x
			velocity.z = flat.z
		else:
			velocity.x = move_toward(velocity.x, target.x, accel * delta)
			velocity.z = move_toward(velocity.z, target.z, accel * delta)

	if not _on_wing:
		_bank = lerpf(_bank, 0.0, 1.0 - exp(-8.0 * delta))
	gliding = false
	_wings_t += delta
	_beat_t += delta
	# (a capsule resting on the ground now and then sits a few millimetres into it; lifting off on such
	# a frame still reports the floor, and without this the jump was swallowed)
	_lift = maxf(0.0, _lift - delta)
	if is_on_floor() and _lift <= 0.0:
		_floor_y = global_position.y
		_flew = false
		_coyote = 0.12
		velocity.y = -0.5
		beats = BEATS
		_wings_t = 9.0
	else:
		_coyote -= delta
		velocity.y -= GRAVITY * delta * (JUMP_ATK_GRAVITY if jump_attack == 1 else 1.0)
		# (the press that opens her wings is not also a wingbeat: they must have been open a moment)
		_open_t = _open_t + delta if _wings_t < 0.7 else 0.0
		# (nor is the one that opens them again after she has let herself drop: that spends nothing)
		var were_open: bool = _open_t > 0.1 and _shut_t < 0.3
		# Phoenix Plume: hold jump while falling to spread wings of flame.
		if GameState.has_item("phoenix_plume") and Input.is_action_pressed("jump") and velocity.y < 0.0 and _coyote <= 0.0 and jump_attack == 0 and hop == "" and carried == null:
			velocity.y = maxf(velocity.y, -GLIDE_FALL)
			gliding = true
		elif GameState.has_item("phoenix_plume") and Input.is_action_pressed("jump") and _wings_t < 0.7 and _coyote <= 0.0 and jump_attack == 0 and hop == "" and carried == null:
			gliding = true               # climbing, on a wingbeat or on the wind, with the wings still open
		if carried != null:
			velocity.y = carried.bear_up(velocity.y, delta)
		if gliding:
			var air: Vector3 = Wind.at(get_tree(), global_position + Vector3(0, 0.9, 0))
			_windborne = air != Vector3.ZERO
			if air != Vector3.ZERO:
				_wings_t = 0.0
				beats = BEATS
				if air.y > 0.5:
					velocity.y = move_toward(velocity.y, maxf(air.y, velocity.y), (GRAVITY + 20.0) * delta)
				velocity.x += clampf(target.x + air.x - velocity.x, -13.0 * delta, 13.0 * delta)
				velocity.z += clampf(target.z + air.z - velocity.z, -13.0 * delta, 13.0 * delta)
			if velocity.y < 0.0:
				_wings_t = 0.0
		if Input.is_action_just_pressed("jump") and GameState.has_item("updraft") and beats > 0 and were_open and _beat_t > BEAT_AGAIN and _coyote <= 0.0 and _ignore_input <= 0.0 and jump_attack == 0 and hop == "":
			beats -= 1
			_jump_t = -1.0
			_beat_t = 0.0
			_wings_t = 0.0
			velocity.y = BEAT_UP
			Sfx.play("flame", -7.0, 1.5)
			Sfx.play("swing", -6.0, 0.6)
			_flare_fx.global_position = global_position + Vector3(0, 0.5, 0)
			_flare_fx.restart()
	if Input.is_action_just_pressed("jump") and _ignore_input <= 0.0 and _jump_t >= 0.0:
		_jump_t = JUMP_EARLY
	if _jump_t > 0.0 and _coyote > 0.0 and _ignore_input <= 0.0 and jump_attack == 0 and hop == "":
		_jump_t = 0.0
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
	_on_wing = gliding
	_flew = _flew or gliding
	_shut_t = _shut_t + delta if not gliding and velocity.y < 0.0 and not is_on_floor() else 0.0
	_grab_wait = maxf(0.0, _grab_wait - delta)
	var before: Vector3 = global_position
	var due: float = velocity.length() * delta
	var meant: Vector3 = velocity
	move_and_slide()
	if is_on_floor() and is_on_wall() and velocity.x == 0.0 and velocity.z == 0.0 and Vector2(meant.x, meant.z).length() > 0.5 and Vector3(meant.x, 0.0, meant.z).normalized().dot(get_wall_normal()) > -0.9:
		# (sliding along a wall the engine now and then counts the same wall twice in one step, takes it for a corner and
		# stops her dead for a frame. If every wall she touched faces the same way it is no corner, and she keeps her pace.)
		var shut: Vector3 = get_wall_normal()
		shut.y = 0.0
		var one_wall: bool = shut.length() > 0.5
		for i in get_slide_collision_count():
			var c: KinematicCollision3D = get_slide_collision(i)
			for k in c.get_collision_count():
				if absf(c.get_normal(k).y) < 0.6 and c.get_normal(k).dot(shut.normalized()) < 0.98:
					one_wall = false
		if one_wall:
			var kept: Vector3 = Vector3(meant.x, 0.0, meant.z).slide(shut.normalized())
			velocity.x = kept.x
			velocity.z = kept.z
			# (and the step she was done out of: from a hair above the floor, for the same step has often pressed her a
			# hair into it, and a move along it from in there is stopped by the floor itself; then down onto it again)
			var lift: KinematicCollision3D = move_and_collide(Vector3(0, 0.02, 0))
			var rose: float = 0.02 if lift == null else lift.get_travel().y
			move_and_collide(kept * delta)
			move_and_collide(Vector3(0, -rose - 0.001, 0))
	_wedge_tick(global_position.distance_to(before), due, delta)
	if (carried == null or is_on_floor()) and _try_grab(dir):
		return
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
		if is_on_floor() and _lift <= 0.0:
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
		if attack_p > 0.40 and attack_p < 0.62 and _struck.is_empty() and _against_stone():
			attack_p = -1.0
		if _attack >= ATTACK_TIME:
			_attack = -1.0
			if _attack_next and is_on_floor():
				start_attack()
			_attack_next = false

	if _stab >= 0.0:
		_stab += delta
		if _stab > 0.09 and _stab < 0.22:
			strike(1)
		if _stab >= STAB_TIME:
			_stab = -1.0

	var hs: float = Vector2(velocity.x, velocity.z).length()
	if hop != "":
		rotation.y = lerp_angle(rotation.y, _hop_yaw, 1.0 - exp(-24.0 * delta))      # a hop keeps her eyes where they were
	elif gliding and hs > 0.8:
		rotation.y = lerp_angle(rotation.y, atan2(velocity.x, velocity.z), 1.0 - exp(-7.0 * delta))      # she looks where she flies
	elif guarding:
		pass                              # behind the shield she faces what she faces
	elif dir.length() > 0.1 and jump_attack == 0:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-14.0 * delta))
	_push_t = 0.12 if pushing != Vector3.ZERO else maxf(0.0, _push_t - delta)
	if pushing != Vector3.ZERO:
		rotation.y = lerp_angle(rotation.y, atan2(pushing.x, pushing.z), 1.0 - exp(-14.0 * delta))
		pushing = Vector3.ZERO
	model.anim.push = 1.0 if _push_t > 0.0 else 0.0
	model.anim.step_yaw = wrapf(atan2(velocity.x, velocity.z) - rotation.y, -PI, PI) if guarding and hs > 0.3 else 0.0
	model.animate(delta, hs, not is_on_floor() and _coyote <= 0.0, velocity.y, attack_p, 1.0 if gliding else 0.0, 1.0 if guarding else 0.0)
	if carried != null:
		carried.nestle(0.0)
	if global_position.y < -30.0:
		get_tree().call_group("main", "fell")
