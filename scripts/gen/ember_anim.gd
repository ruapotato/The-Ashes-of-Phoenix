class_name EmberAnim
extends RefCounted
## All of Ember's motion. Nothing here is a baked clip: every frame a pose is built in layers
## (locomotion or idle -> air -> glide -> actions -> wand -> sword -> reactions), the feet are then
## planted with a small leg IK, and the spring bones (hair, chest, Flick) are fed the result.
##
## Pose conventions (she faces +Z, +X is her LEFT, arms[0] is the left / shield arm):
##   arm.x < 0 raises the arm forward (-PI/2 = level, -PI = straight up); arm.z abducts (+ for the
##   left arm, - for the right); arm.y swings a raised arm across the body (+ = toward her left).
##   elbow.x < 0 folds the forearm; elbow.y turns the plane it folds in.
##   torso.x > 0 leans forward, torso.y > 0 turns to her left, torso.z > 0 tips to her right.
##   sword.x is the wrist: 0 = blade square to the forearm, PI/2 = blade continuing the forearm.

const L_THIGH := 0.41 * 1.10
const SHIN := 0.476
const LEG_ROLL := 0.035
const GRIP := Vector3(0.004, -0.306, 0.014)
const ADD_KEYS: Array[String] = ["hp", "hr", "tr", "hd", "f0", "f1", "ey", "fk", "sp"]
## Whole-body moves: while one plays the run cycle is held off, so the move reads the same whether
## or not the controller is sliding her along the ground.
const ACRO: Array[String] = ["jump_attack", "jump_attack_land", "hop_left", "hop_right", "backflip"]
const RUN_BOB := 0.120                     # how far her hips rise and fall with each running step (m)
# A leg swinging through at a run, by its joints (rad), from the toe leaving the ground to just before the foot lands: the heel
# comes up behind her under a thigh that is still hanging, then the knee goes forward (never up to her waist) and the shin follows.
const RUN_THIGH: Array[float] = [-0.42, -0.30, 0.06, 0.46, 0.60, 0.44]
const RUN_KNEE: Array[float] = [0.36, 1.05, 1.72, 1.50, 0.80, 0.22]
const RUN_ANKLE: Array[float] = [0.62, 0.55, 0.40, 0.15, 0.0, -0.08]
# the foot: how far below the ankle joint the sole is, and where it rolls (heel behind, ball in front)
const ANKLE_Y := 0.078
const ANKLE_AT := 0.405
const HEEL := 0.050
const BALL := 0.105
# one swing of a leg, from the toe leaving the ground to the heel coming down again, in even steps
const LIFT_RUN: Array[float] = [0.0, 0.19, 0.36, 0.29, 0.12, 0.0]
const LIFT_WALK: Array[float] = [0.0, 0.055, 0.065, 0.035, 0.028, 0.0]
const PITCH_RUN: Array[float] = [0.95, 1.50, 1.40, 0.80, 0.12, -0.14]
const PITCH_WALK: Array[float] = [0.70, 0.85, 0.40, -0.02, -0.24, -0.28]
const CHAIN := 0.60                        # seconds after a cut in which the next press goes on to the next one of the three
const HOLD_E := -1.02                      # standing with the sword drawn: her elbow, and her wrist
const HOLD_W := 0.06
const FLIP_FROM := 0.12                    # the backflip's turn: when it starts and ends (s)
const FLIP_TO := 0.46
const ARM_KEYS: Array[String] = ["a0", "e0", "a1", "e1", "sw"]
const SIT_HOLD := 0.55                     # "sit": how long she takes to sit down (and the moment it is held at)
const FIDGET_GAP := Vector2(6.0, 8.5)      # seconds of standing still before she fidgets


## A damped scalar spring: used for everything that should overshoot and settle.
class Spr:
	var x := 0.0
	var v := 0.0

	func step(target: float, k: float, d: float, dt: float) -> float:
		dt = minf(dt, 0.05)
		var h: float = dt / 3.0
		for i in 3:
			v += ((target - x) * k - v * d) * h
			x += v * h
		return x


var m: EmberModel
var rng := RandomNumberGenerator.new()

# ---- working pose, rebuilt every frame
var hp := Vector3.ZERO           # hips offset from rest
var hr := Vector3.ZERO           # hips rotation
var tr := Vector3.ZERO           # torso rotation
var hd := Vector3.ZERO           # head rotation
var ar: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var el: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var lg: Array[float] = [0.0, 0.0]        # thigh pitch (FK)
var kn: Array[float] = [0.0, 0.0]        # knee bend (FK)
var st: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]   # stance: where each foot wants to be, relative to rest
var sw := Vector3.ZERO           # sword (wrist) rotation
var wd := Vector3.ZERO           # wand (wrist) rotation
var eye := Vector3.ZERO          # gaze offset
var toes: Array[float] = [0.0, 0.0]      # ankles while the legs are posed directly: + = toes pointed
var splay: Array[float] = [0.0, 0.0]     # ...and how far each shin leans aside at the knee
var fkw := 0.0                   # 1 = an action is posing the legs itself (keys "lg", "kn"): no foot planting

# ---- state
var time := 0.0
var phase := 0.0
var push := 0.0                # 1 while she has both hands on something heavy and is moving it
var push_w := 0.0
var step_yaw := 0.0            # which way she walks, measured from the way she faces (behind a raised shield they differ)
var _step := 0.0              # ...eased, as a turn of the hips
var _gait := 1.0              # 1 = the legs run forward, -1 = backward
var run := 0.0
var go := 0.0                 # 1 = her legs are walking or running, 0 = she stands
var air := 0.0
var _pace := 0.0              # her speed, a little smoothed: the stride is measured from it
var _lead := 0                # the leg whose knee goes up in a jump
var _air_vy := 0.0
var guard_w := 0.0
var _last_speed := 0.0
var _lean := Spr.new()
var _turn := 0.0
var _prev_yaw := 0.0
var _yaw_ok := false
var _was_air := false
var _hopped := false          # she left the ground by jumping, not by walking off an edge
var _lie := 0.0               # 1 = she is lying down (asleep, or waking)
var _air_t := 0.0
var _last_vy := 0.0
var _squash := Spr.new()
var _recoil := Spr.new()
var _flinch_x := Spr.new()
var _flinch_z := Spr.new()
var _exert := 0.0
var _breath_ph := 0.0
var _edge := Vector3.UP   # which way the blade's edge looks during a cut (model space)
var _cut_w := 0.0
var _roll := 0.0          # wrist roll that keeps the blade's edge leading through a swing
var _tip_was := Vector3.ZERO
var _tip_ok := false
var _tired := 0.0
var _idle_t := 0.0
var _next_fidget := 7.0
var _last_fidget := ""
var _shift := Spr.new()
var _shift_goal := 1.0
var _shift_timer := 3.0
var _look_x := Spr.new()
var _look_y := Spr.new()
var _look_goal := Vector2.ZERO
var _look_timer := 1.5
var _blink := 2.0
var _blink_again := false
var _lid := 1.0
var _rest_foot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _foot_lift: Array[float] = [0.0, 0.0]
var _flown: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]     # where each foot was while it was off the ground...
var _drift: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]     # ...and how far that still is from where it should stand
var _loose := 0.0                                             # 1 = her feet are off the ground
var _ik_w := 0.0
# sword
var _atk_w := 0.0
var _atk_p := 0.0
var _atk_on := false
var _bounced := false     # the cut struck something harder than the blade
var _atk_combo := 0
var _atk_end := -10.0
var _atk_keys: Array = []
var _atk_from: Dictionary = {}
var _atk_last: Dictionary = {}
# wand
var _wand := 0            # 0 none, 1 drawing / charging, 2 bolt, 3 flare, 4 back to the belt
var _wand_t := 0.0
var _wand_w := 0.0        # pose weight
var _wand_in := 0.0       # 1 = wand in her hand and the sword hung at her hip
var _wand_keys: Array = []
var _wand_from: Dictionary = {}
var _wand_last: Dictionary = {}
var _wand_fired := false
var _prev_cast := -1.0
var _glow: MeshInstance3D
var _glow_v := 0.0
# glide
var _gl := Spr.new()
var _gl_on := false
var _gl_t := 0.0
var _flare_t := 9.0
# ash
var _ash_mode := 0        # 1 dissolving, 2 re-forming
var _ash_t := 0.0
var _ash_slow := 1.0
var _ash_scale := Spr.new()
# one-shot / held actions
var _act := ""
var _act_keys: Array = []
var _act_t := 0.0
var _act_len := 0.0
var _act_hold := -1.0
var _act_w := 0.0
var _act_fade := 0.2
var _act_out := 0.3
var _act_cancel := false
var _act_fidget := false
var _act_released := false
var _act_blend := 0.28    # how long an action takes over from the one before it
var _act_flew := false    # she has been off the ground since it began
var _act_guard := false   # a hop begun behind the shield keeps the shield up, even while she is off the ground
var _act_ground := 0.0    # how long a held jump_attack has been standing on the ground
var _flip_t := -1.0       # the backflip's turn runs on its own clock, so nothing can stop it half way
var _act_from: Dictionary = {}
var _act_from_w := 0.0
var _act_last: Dictionary = {}
var _queued := ""
var _prop_gem: MeshInstance3D
var _prop_plume: MeshInstance3D
var _prop_own: Node3D         # a find that has a look of its own (the egg, the pearl)
var _prop_own_id := ""
var _prop_w := 0.0
var _stow := 0.0          # 1 = sword hung at her hip because her hand is busy
# riding (set every frame by the mount; see scripts/world/earwig.gd)
var ride_w := 0.0             # 0 = on foot, 1 = seated in the saddle
var ride_phase := 0.0         # the mount's stride (radians), so she moves with its gait
var ride_speed := 0.0         # 0 standing .. 1 cantering .. about 1.4 at a gallop
var ride_gallop := 0.0        # 0..1: crouched low over the neck
var ride_lean := 0.0          # the mount's roll into a turn (rad)
var ride_turn := 0.0          # how hard it is turning, -1..1 (+ = to her left)
var ride_snap := 0.0          # -1..1: she twists to watch the pincers strike on that side
var ride_reins: Array[Vector3] = []   # where her fists hold the reins (world), left then right
# the water: set through EmberModel.set_swim (EmberPlayer tips the whole model forward as she swims)
var hug := 0.0                # 1 while she has a bird in her arms (TruePhoenix sets it); eased in _hug
var _hug_w := 0.0
var swim_w := 0.0             # 0 = on land, 1 = swimming
var swim_go := 0.0            # 0 treading water .. 1 at full stretch
var _swim_ph := 0.0
var _ride_post := Spr.new()
var _ride_sway := Spr.new()
# Flick
var _flick_spring := Spring3.new(95.0, 7.0)
var _hop := 0.0
var _flick_rest := Vector3.ZERO
var _fk_mode := 0                   # 0 on her head, 1 in the air on his way back to it, 2 on the ground beside her while she sleeps
var _fk_off := Vector3.ZERO         # in the air: where he is, from his place on her head (world space, so her fall is not his)
var _fk_vel := Vector3.ZERO
var _fk_t := 0.0                    # how long he has been off her head
var _fk_tumble := false             # he fell off (and turns head over tail), rather than flew up from the ground
var _fk_calm := 1.0                 # how long he has sat on her head since he last landed there
var _fk_fall := 0.0                 # how long she has been coming down
var _fk_vy := 0.0
var _fk_land := 0.0                 # the little bob as he lands
var _fk_awake := 0.0                # beside her: 0 asleep, 1 up on his feet
var _fk_seat := Vector3.INF         # his place on her head last frame (world): a jump in it is a new place, not a flight
const FLICK_NAP := Vector3(-0.44, 0.0, 0.27)   # where he sleeps while she does, in her own space: by her face, in the curl of her
const FLICK_OFF_FALL := 0.25        # she must have been coming down this long (s) off a ledge before he is shaken off
var _ankles: Array[Node3D] = []


func _init(model: EmberModel) -> void:
	m = model
	rng.seed = 991
	_shift.x = 0.6
	_ash_scale.x = 1.0
	_flick_rest = m.flick.position
	# The model has no ankle: give each boot's foot a pivot of its own (same meshes, same place), so
	# the sole can stay flat on the ground when she crouches, lunges or braces.
	for i in 2:
		var knee: Node3D = m.knees[i]
		var ankle := Node3D.new()
		ankle.name = "Ankle%d" % i
		ankle.position = Vector3(0, -0.405, 0)
		var n: int = knee.get_child_count()
		var feet: Array[Node] = [knee.get_child(n - 2), knee.get_child(n - 1)]
		knee.add_child(ankle)
		for f in feet:
			knee.remove_child(f)
			ankle.add_child(f)
			(f as Node3D).position -= ankle.position
		_ankles.append(ankle)
	for i in 2:
		_rest_foot[i] = _fk_foot(i, Transform3D(Basis.IDENTITY, Vector3(0, EmberModel.HIP_Y, 0)))
		_rest_foot[i].y = 0.0
		_foot[i] = _rest_foot[i]
	# a soft ball of light on the wand's sunstone while she gathers fire
	_glow = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 16
	ball.rings = 8
	_glow.mesh = ball
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.albedo_color = Color(2.6, 1.3, 0.3, 0.55)
	_glow.material_override = gm
	_glow.position = Vector3(0, 0, 0.30)
	_glow.visible = false
	m._wand_hand.add_child(_glow)
	# what she holds up when she finds something
	_prop_gem = MeshInstance3D.new()
	_prop_gem.mesh = MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08)
	_prop_gem.material_override = Mats.toon(Color(1.0, 0.62, 0.12), {"emission": Color(2.6, 1.1, 0.12), "spec": 1.0, "outline": 0.004})
	_prop_gem.visible = false
	m.elbows[1].add_child(_prop_gem)
	_prop_plume = MeshInstance3D.new()
	var pts := MeshKit.bezier(Vector3.ZERO, Vector3(0.02, -0.06, 0.0), Vector3(-0.03, -0.15, 0.01), Vector3(0.03, -0.26, 0.0), 8)
	_prop_plume.mesh = MeshKit.tube(pts, MeshKit.taper(9, Vector2(0.006, 0.004), Vector2(0.034, 0.007), 0.55), 8, Vector3.FORWARD)
	_prop_plume.material_override = Mats.flame(Color(0.95, 0.20, 0.03), Color(1.0, 0.80, 0.25), 2.0, 0.004)
	_prop_plume.visible = false
	m.elbows[1].add_child(_prop_plume)


## Makes the thing itself for her to hold up, once it is wanted.
func _own_prop(id: String) -> void:
	if _prop_own_id == id:
		return
	_prop_own_id = id
	if _prop_own != null:
		_prop_own.queue_free()
	_prop_own = Node3D.new()
	m.elbows[1].add_child(_prop_own)
	if id == "egg":
		var egg := Node3D.new()
		egg.scale = Vector3.ONE * 0.62
		_prop_own.add_child(egg)
		PhoenixEgg.dress(egg)
	else:
		var pearl := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.075
		ball.height = 0.15
		pearl.mesh = ball
		pearl.material_override = Mats.toon(Color(0.80, 0.93, 0.95), {"color2": Color(0.55, 0.78, 0.92), "gradient": 1.0, "emission": Color(0.10, 0.22, 0.26), "spec": 1.0, "rim": 0.9, "rim_color": Color(1.0, 0.86, 0.94), "outline": 0.004})
		pearl.position.y = 0.055
		_prop_own.add_child(pearl)


# ---------------------------------------------------------------- events

func play(action: String, dir: Vector3 = Vector3.ZERO) -> void:
	match action:
		"bolt":
			_wand_start(2)
		"flare":
			_wand_start(3)
		"block":
			_recoil.v += 10.0
			_hop = maxf(_hop, 0.35)
		"clang":
			_bounced = true
			_flinch_z.v -= 2.6
			_hop = maxf(_hop, 0.3)
		"hurt":
			var d := Vector2(dir.x, dir.z)
			if d.length() < 0.01:
				d = Vector2(0, 1)
			d = d.normalized()
			_flinch_x.v -= d.x * 9.0
			_flinch_z.v -= d.y * 9.0
			_hop = 0.5
			_blink = 0.0
			_cancel_act()
		"ash_out":
			_ash_mode = 1
			_ash_t = 0.0
			_cancel_act()
		"ash_in", "reborn":         # "reborn": slower, and grander, after her hearts ran out
			_ash_mode = 2
			_ash_t = 0.0
			_ash_slow = 1.0 if action == "ash_in" else 2.0
			_ash_scale.x = 0.7
			_ash_scale.v = 0.0
		_:
			_start_act(action)


func release() -> void:
	_act_released = true
	_queued = ""


## Lets go of a held pose at once (an edge she drops from).
func drop_act() -> void:
	_act_released = true
	_cancel_act()


func _cancel_act() -> void:
	if _act != "":
		_act_cancel = true
	_queued = ""


func _start_act(action: String) -> void:
	if (_act == "sleep" or _act == "wake" or _act == "sit") and not _act_cancel and action in ["talk", "read", "flicktalk", "look", "flick", "stretch", "blade", "hip", "item", "use"]:
		return                    # people can talk to her as much as they like
	if _act == "chest" and not _act_cancel and action in ["item", "talk", "read", "flicktalk"]:
		_queued = action
		return
	var keys: Array = _build(action)
	if keys.is_empty():
		return
	if _act != "" and _act_w > 0.05 and not _act_last.is_empty():
		_act_from = _act_last
		_act_from_w = 1.0
	else:
		_act_from_w = 0.0
		_act_w = 0.0
	_act = action
	_act_keys = keys
	_act_t = 0.0
	var last: Array = keys[keys.size() - 1]
	_act_len = float(last[0])
	_act_cancel = false
	_act_released = false
	_act_fidget = action in ["look", "flick", "stretch", "blade", "hip"]
	_act_hold = -1.0
	_act_fade = 0.25
	_act_out = 0.35
	_act_blend = 0.28
	_act_ground = 0.0
	_act_flew = false
	_act_guard = (action == "hop_left" or action == "hop_right") and guard_w > 0.4
	match action:
		"jump_attack":
			_act_hold = 0.18
			_act_fade = 0.07
			_act_out = 0.22
		"jump_attack_land":
			_act_fade = 0.05
			_act_out = 0.24
			_act_blend = 0.05
		"hop_left", "hop_right":
			_act_fade = 0.04
			_act_out = 0.16
			_act_blend = 0.08
		"sleep":
			_act_hold = 0.5
			_act_fade = 0.001         # she is lying there from the first frame
			_act_w = 1.0
			_lie = 1.0
			_fk_mode = 2              # and Flick sleeps beside her
			_fk_awake = 0.0
		"wake":
			_act_fade = 0.001
			_act_w = 1.0
			_act_out = 0.30
			_act_blend = 0.10
		"sit":
			_act_hold = SIT_HOLD      # she sits until release(), and then gets up
			_act_fade = 0.12
			_act_out = 0.22
		"ledge":
			_act_hold = 0.30          # she hangs there until release() (or drop_act())
			_act_fade = 0.05
			_act_out = 0.16
			_act_blend = 0.06
		"step_up":
			_act_fade = 0.04
			_act_out = 0.12
			_act_blend = 0.05
		"stab":
			_act_fade = 0.03
			_act_out = 0.14
			_act_blend = 0.04
		"collapse":
			_act_fade = 0.12
			_act_hold = 1.10
		"haul":
			_act_fade = 0.10
			_act_out = 0.30
		"backflip":
			_act_fade = 0.06
			_act_out = 0.09
			_act_blend = 0.08
			_flip_t = 0.0
		"item":
			_act_hold = 0.75
			_act_fade = 0.18
		"read", "talk", "flicktalk":
			_act_hold = 0.6
		"use":
			_act_fade = 0.08
			_act_out = 0.25
		"chest":
			_act_fade = 0.15
	if action == "flick" or action == "flicktalk":
		m.flick_pop()


# ---------------------------------------------------------------- key poses

static func V(x: float, y: float = 0.0, z: float = 0.0) -> Vector3:
	return Vector3(x, y, z)


func _rest_arms() -> Dictionary:
	var shield: bool = m._has_shield and m.shield.visible
	return {
		"a0": V(0.0, 0.0, 0.16) if shield else V(0.02, 0.10, 0.10),
		"e0": V(-0.18) if shield else V(-0.24),
		"a1": V(0.0, -0.22, -0.13),
		"e1": V(HOLD_E if m.sword.visible else -0.30),
		"sw": V(HOLD_W),
	}


## Fills in the arm joints a key pose leaves out, so every key of a track drives the same joints.
func _fill(keys: Array, arms: bool = true, wand: bool = false) -> Array:
	var rest: Dictionary = _rest_arms()
	for key: Array in keys:
		var p: Dictionary = key[1]
		if arms:
			for j: String in ARM_KEYS:
				if not p.has(j):
					p[j] = rest[j]
		if wand and not p.has("wd"):
			p["wd"] = V(0.6)
	return keys


func _build(action: String) -> Array:
	var shield: bool = m._has_shield and m.shield.visible
	var blade: bool = m.sword.visible
	match action:
		"look":       # a long look over each shoulder
			return _fill([
				[0.0, {}],
				[0.55, {"hd": V(0.0, 0.50, 0.05), "tr": V(0.0, 0.20, 0.0), "hr": V(0, 0.07, 0), "ey": V(0.10, 0.0)}],
				[1.6, {"hd": V(-0.05, 0.58, 0.07), "tr": V(-0.02, 0.24, 0.0), "hr": V(0, 0.08, 0), "ey": V(0.04, 0.03)}],
				[2.25, {"hd": V(0.04, -0.48, -0.05), "tr": V(0.0, -0.20, 0.0), "hr": V(0, -0.07, 0), "ey": V(-0.10, 0.0)}],
				[3.2, {"hd": V(0.0, -0.56, -0.06), "tr": V(0.0, -0.24, 0.0), "hr": V(0, -0.08, 0), "ey": V(-0.04, 0.0)}],
				[3.9, {}],
			], false)
		"flick":      # Flick pops out of her hair; she rolls her eyes up at him
			return _fill([
				[0.0, {}],
				[0.5, {"hd": V(-0.34, 0.26, -0.12), "tr": V(-0.05, 0.08, 0.0), "ey": V(0.05, 0.13)}],
				[1.3, {"hd": V(-0.40, 0.34, -0.15), "tr": V(-0.06, 0.10, 0.0), "ey": V(0.07, 0.14)}],
				[1.9, {"hd": V(-0.30, 0.20, 0.10), "tr": V(-0.04, 0.05, 0.0), "ey": V(0.02, 0.13)}],
				[2.6, {"hd": V(0.06, 0.0, 0.0), "tr": V(0.02, 0.0, 0.0)}],
				[3.0, {}],
			], false)
		"stretch":    # arms up, back arched, then a loose drop
			if shield:    # the shield arm only rolls out to the side: overhead it would hide her face
				return _fill([
					[0.0, {}],
					[0.45, {"a0": V(-0.2, 0, 0.40), "e0": V(-0.6), "a1": V(-0.5, 0, -0.55), "e1": V(-0.9), "sw": V(0.9), "tr": V(0.06, 0, 0), "hd": V(0.10, 0, 0), "hp": V(0, -0.012, 0)}],
					[1.15, {"a0": V(0.25, 0, 0.75), "e0": V(-0.45), "a1": V(-2.80, 0, -0.50), "e1": V(-0.40), "sw": V(0.75), "tr": V(-0.20, 0.10, -0.06), "hd": V(-0.30, 0, 0), "hp": V(0, 0.0, -0.012)}],
					[2.1, {"a0": V(0.40, 0, 0.92), "e0": V(-0.25), "a1": V(-3.0, 0, -0.60), "e1": V(-0.18), "sw": V(0.60), "tr": V(-0.27, 0.16, -0.10), "hd": V(-0.38, 0.06, 0.04), "hp": V(0, 0.0, -0.02)}],
					[2.75, {"a0": V(0.1, 0, 0.45), "e0": V(-0.4), "a1": V(-0.30, -0.2, -0.60), "e1": V(-0.55), "sw": V(1.0), "tr": V(0.09, 0, 0), "hd": V(0.12, 0, 0), "hp": V(0, -0.02, 0)}, "in"],
					[3.5, {}],
				])
			return _fill([
				[0.0, {}],
				[0.45, {"a0": V(-0.5, 0, 0.5), "e0": V(-0.9), "a1": V(-0.5, 0, -0.55), "e1": V(-0.9), "sw": V(0.9), "tr": V(0.06, 0, 0), "hd": V(0.10, 0, 0), "hp": V(0, -0.012, 0)}],
				[1.15, {"a0": V(-2.75, 0, 0.42), "e0": V(-0.55), "a1": V(-2.80, 0, -0.50), "e1": V(-0.40), "sw": V(0.75), "tr": V(-0.20, 0.03, 0.0), "hd": V(-0.30, 0, 0), "hp": V(0, 0.0, -0.012)}],
				[2.1, {"a0": V(-2.95, 0, 0.58), "e0": V(-0.22), "a1": V(-3.0, 0, -0.66), "e1": V(-0.18), "sw": V(0.60), "tr": V(-0.27, 0.06, 0.05), "hd": V(-0.38, 0.06, 0.04), "hp": V(0, 0.0, -0.02)}],
				[2.75, {"a0": V(-0.45, 0, 0.62), "e0": V(-0.55), "a1": V(-0.30, -0.2, -0.60), "e1": V(-0.55), "sw": V(1.0), "tr": V(0.09, 0, 0), "hd": V(0.12, 0, 0), "hp": V(0, -0.02, 0)}, "in"],
				[3.5, {}],
			])
		"blade":      # brings the Emberblade up and turns it in the light
			if not blade:
				return []
			return _fill([
				[0.0, {}],
				[0.65, {"a1": V(-0.72, 0.32, -0.14), "e1": V(-1.32), "sw": V(0.32, 0, 0.0), "hd": V(0.16, -0.20, 0.04), "tr": V(0.03, -0.08, 0)}],
				[1.35, {"a1": V(-0.76, 0.34, -0.14), "e1": V(-1.36), "sw": V(0.26, 0, 1.0), "hd": V(0.14, -0.22, 0.06), "tr": V(0.03, -0.09, 0)}],
				[2.1, {"a1": V(-0.70, 0.30, -0.14), "e1": V(-1.28), "sw": V(0.36, 0, -0.8), "hd": V(0.18, -0.16, 0.0), "tr": V(0.03, -0.07, 0)}],
				[2.6, {"a1": V(-0.60, 0.2, -0.18), "e1": V(-1.2), "sw": V(0.5, 0, 0.0), "hd": V(0.10, -0.1, 0.0), "tr": V(0.02, -0.04, 0)}],
				[3.3, {}],
			])
		"hip":        # free hand on her hip
			if shield:
				return []
			return _fill([
				[0.0, {}],
				[0.6, {"a0": V(0.30, 0.0, 0.72), "e0": V(-1.28, -1.35, 0), "tr": V(0.0, -0.10, -0.03), "hd": V(0.0, 0.18, 0.04)}],
				[3.4, {"a0": V(0.32, 0.0, 0.74), "e0": V(-1.30, -1.35, 0), "tr": V(0.0, -0.12, -0.035), "hd": V(-0.03, -0.25, 0.05)}],
				[4.1, {}],
			])
		"use":        # a quick reach for a lever, a door, a brazier
			if shield:    # a lower push, so the shield stays upright on her arm
				return _fill([
					[0.0, {"a0": V(-0.3, 0, 0.16), "e0": V(-0.4)}],
					[0.16, {"a0": V(-0.80, 0.0, 0.20), "e0": V(-0.30), "tr": V(0.13, -0.22, 0), "hp": V(0, -0.012, 0.025), "hd": V(0.06, 0.14, 0)}, "out"],
					[0.34, {"a0": V(-0.72, 0.0, 0.20), "e0": V(-0.40), "tr": V(0.10, -0.18, 0), "hp": V(0, -0.01, 0.02), "hd": V(0.06, 0.12, 0)}],
					[0.62, {}],
				])
			return _fill([
				[0.0, {"a0": V(-0.5, 0, 0.12), "e0": V(-0.7)}],
				[0.16, {"a0": V(-1.18, -0.05, 0.10), "e0": V(-0.40), "tr": V(0.13, -0.20, 0), "hp": V(0, -0.012, 0.025), "hd": V(0.06, 0.12, 0)}, "out"],
				[0.34, {"a0": V(-1.10, -0.05, 0.10), "e0": V(-0.55), "tr": V(0.10, -0.16, 0), "hp": V(0, -0.01, 0.02), "hd": V(0.06, 0.1, 0)}],
				[0.62, {}],
			])
		"chest":      # sword hung at her hip; bend, lift the lid, reach in
			var back: Dictionary = {"a0": V(0.35, 0, 0.30), "e0": V(-0.45)}
			return _fill([
				[0.0, {}],
				[0.28, {"tr": V(0.50, 0.12, 0), "hp": V(0, -0.11, -0.06), "hd": V(-0.18, -0.08, 0), "a1": V(-0.90, 0.08, -0.05), "e1": V(-0.55), "f1": V(0, 0, 0.07)}.merged(back)],
				[0.72, {"tr": V(0.26, 0.14, 0), "hp": V(0, -0.06, -0.04), "hd": V(0.05, -0.08, 0), "a1": V(-1.60, 0.08, -0.05), "e1": V(-0.70), "f1": V(0, 0, 0.07)}.merged(back)],
				[1.05, {"tr": V(0.56, 0.05, 0), "hp": V(0, -0.13, -0.07), "hd": V(0.16, 0.0, 0), "a1": V(-0.92, 0.12, 0.0), "e1": V(-0.28), "f1": V(0, 0, 0.07)}.merged(back)],
				[1.22, {"tr": V(0.52, 0.05, 0), "hp": V(0, -0.12, -0.07), "hd": V(0.14, 0.0, 0), "a1": V(-0.98, 0.12, 0.0), "e1": V(-0.45), "f1": V(0, 0, 0.07)}.merged(back)],
				[1.5, {}],
			])
		"item":       # the find, held high (in her sword hand; the blade waits at her hip)
			var up: Dictionary
			var settle: Dictionary
			if m.held_item == "wingshield":
				up = {"a0": V(-3.06, 0, 0.18), "e0": V(-0.08), "a1": V(0.18, -0.3, -0.48), "e1": V(-0.40), "sw": V(1.2), "tr": V(-0.17, 0.10, -0.03), "hd": V(-0.46, 0.16, 0), "hp": V(0, 0.0, -0.015), "ey": V(0.04, 0.12), "f1": V(0, 0, 0.05)}
				settle = {"a0": V(-2.96, 0, 0.20), "e0": V(-0.14), "a1": V(0.14, -0.3, -0.40), "e1": V(-0.36), "sw": V(1.2), "tr": V(-0.12, 0.08, -0.02), "hd": V(-0.40, 0.14, 0), "hp": V(0, -0.006, -0.01), "ey": V(0.04, 0.12), "f1": V(0, 0, 0.05)}
			else:
				var other: Dictionary = {"a0": V(0.10, 0, 0.30), "e0": V(-0.45)} if shield else {"a0": V(0.30, 0.0, 0.72), "e0": V(-1.28, -1.35, 0)}
				up = {"a1": V(-3.08, 0, -0.16), "e1": V(-0.06), "sw": V(1.52), "tr": V(-0.17, -0.10, 0.03), "hd": V(-0.46, -0.16, 0), "hp": V(0, 0.0, -0.015), "ey": V(-0.04, 0.12), "f0": V(0, 0, 0.05)}.merged(other)
				settle = {"a1": V(-2.98, 0, -0.18), "e1": V(-0.12), "sw": V(1.50), "tr": V(-0.12, -0.08, 0.02), "hd": V(-0.40, -0.14, 0), "hp": V(0, -0.006, -0.01), "ey": V(-0.04, 0.12), "f0": V(0, 0, 0.05)}.merged(other)
			return _fill([
				[0.0, {"hp": V(0, -0.05, 0), "tr": V(0.12, 0, 0)}],
				[0.16, {"hp": V(0, -0.07, 0), "tr": V(0.16, 0, 0), "a0": V(-0.2, 0, 0.2), "e0": V(-0.6), "a1": V(-0.5, -0.1, -0.2), "e1": V(-1.3)}],
				[0.5, up, "out"],
				[0.75, settle],
				[1.2, {}],
			])
		"read":       # leans in to read
			var pose: Dictionary = {"tr": V(0.22, 0.06, 0.0), "hd": V(0.04, -0.05, 0.13), "hp": V(0, -0.02, 0.035), "f0": V(0, 0, 0.05)}
			if not shield:
				pose["a0"] = V(-0.62, -0.25, 0.10)
				pose["e0"] = V(-2.15, -0.25, 0)
			return _fill([[0.0, {}], [0.6, pose], [1.1, {}]], not shield)
		"talk":
			return _fill([[0.0, {}], [0.6, {"hd": V(-0.02, 0.0, 0.07), "tr": V(0.03, 0.0, 0.0)}], [1.1, {}]], false)
		"whistle":    # two fingers to her lips, to call the earwig
			return _fill([
				[0.0, {}],
				[0.16, {"a1": V(-1.02, 0.66, -0.04), "e1": V(-2.30), "hd": V(-0.10, 0.0, 0.0), "tr": V(-0.05, 0.0, 0.0), "hp": V(0, 0.0, -0.01)}, "out"],
				[0.66, {"a1": V(-1.06, 0.66, -0.04), "e1": V(-2.34), "hd": V(-0.20, 0.0, 0.0), "tr": V(-0.10, 0.0, 0.0), "hp": V(0, 0.004, -0.015)}],
				[1.0, {}],
			])
		"drink":      # the flask from her belt to her mouth, head back, and down again (Flask.TIME long)
			var sip: Dictionary = {"a1": V(-0.80, 0.52, -0.20), "e1": V(-2.04), "hd": V(-0.34, -0.03, 0.03), "tr": V(-0.13, 0.05, 0.0), "hp": V(0, 0.0, -0.015), "wd": V(0.0)}
			return _fill([
				[0.0, {}],
				[0.20, {"a1": V(-0.35, 0.10, -0.12), "e1": V(-1.25), "hd": V(0.12, -0.12, 0.0), "tr": V(0.06, -0.05, 0.0)}],
				[0.42, sip, "out"],
				[0.62, sip.merged({"hd": V(-0.42, -0.03, 0.03), "a1": V(-0.86, 0.52, -0.20)}, true)],
				[0.86, sip],
				[1.02, {"a1": V(-0.45, 0.12, -0.14), "e1": V(-1.20), "hd": V(0.05, -0.05, 0.0)}],
				[1.25, {}],
			])
		"flicktalk":
			return _fill([[0.0, {}], [0.6, {"hd": V(-0.30, 0.24, -0.11), "tr": V(-0.04, 0.06, 0.0), "ey": V(0.06, 0.13)}], [1.1, {}]], false)
		"jump_attack":    # in the air: blade swept up over her head, knees tucked. Holds at 0.18 s until
			# play("jump_attack_land") (or release(), which just lowers the sword again)
			return _fill([
				[0.0, {"a1": V(-1.5, 0.0, -0.28), "e1": V(-1.0), "sw": V(1.1), "lg": V(0.0, 0.0), "kn": V(0.2, 0.2)}],
				[0.18, _jump_raised(), "out"],
				[0.50, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1)}],
			])
		"jump_attack_land":    # the blade comes down hard in front of her as she lands in a low lunge
			var hit: Dictionary = {"a1": V(-1.62, 0.16, -0.08), "e1": V(-0.10), "sw": V(1.50), "a0": V(-1.20, -0.42, 0.10), "e0": V(-0.30),
				"tr": V(0.50, 0.06, 0.0), "hr": V(0.05, 0.03, 0.0), "hd": V(-0.34, -0.04, 0.0), "hp": V(0.0, -0.27, 0.10),
				"f0": V(0.03, 0.0, 0.36), "f1": V(-0.04, 0.0, -0.30), "lg": V(-0.9, 0.3), "kn": V(1.2, 0.9)}
			var deep: Dictionary = {"a1": V(-1.52, 0.18, -0.08), "e1": V(-0.06), "sw": V(1.56), "a0": V(-1.10, -0.44, 0.10), "e0": V(-0.26),
				"tr": V(0.58, 0.07, 0.0), "hr": V(0.06, 0.03, 0.0), "hd": V(-0.40, -0.05, 0.0), "hp": V(0.0, -0.38, 0.12),
				"f0": V(0.03, 0.0, 0.40), "f1": V(-0.04, 0.0, -0.32), "lg": V(-0.9, 0.3), "kn": V(1.2, 0.9)}
			var held: Dictionary = {"a1": V(-1.56, 0.16, -0.08), "e1": V(-0.14), "sw": V(1.50), "a0": V(-1.12, -0.42, 0.10), "e0": V(-0.32),
				"tr": V(0.50, 0.06, 0.0), "hr": V(0.05, 0.03, 0.0), "hd": V(-0.33, -0.04, 0.0), "hp": V(0.0, -0.33, 0.11),
				"f0": V(0.03, 0.0, 0.40), "f1": V(-0.04, 0.0, -0.32), "lg": V(-0.9, 0.3), "kn": V(1.2, 0.9)}
			if shield:    # the shield arm reaches forward beside the blade, not across it
				hit.merge({"a0": V(-0.95, 0.30, 0.42), "e0": V(-0.40)}, true)
				deep.merge({"a0": V(-0.88, 0.32, 0.44), "e0": V(-0.36)}, true)
				held.merge({"a0": V(-0.90, 0.30, 0.42), "e0": V(-0.42)}, true)
			return _fill([
				[0.0, _jump_raised()],
				[0.09, hit, "in"],
				[0.15, deep, "out"],
				[0.36, held],
				[0.62, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1)}],
			])
		"hop_left", "hop_right":    # a leap to the side: her hips turn the way she goes and she bounds, one leg reaching, the other
			# driving off behind; chest, shield and eyes stay on what she faces. She lands on the leading foot and the other follows.
			var sd: float = 1.0 if action == "hop_left" else -1.0     # +X is her left
			var a: int = 0 if sd > 0.0 else 1                         # the leading leg
			var near: String = "f%d" % a
			var far: String = "f%d" % (1 - a)
			var two := func(lead: float, trail: float) -> Vector3:
				return V(lead, trail) if a == 0 else V(trail, lead)
			return _fill([
				[0.0, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1), "to": V(0.0, 0.0)}],
				[0.04, {"hp": V(sd * 0.03, -0.17, 0.0), "hr": V(0.16, sd * 0.62, 0.0), "tr": V(0.06, -sd * 0.60, sd * 0.03), "hd": V(0.0, sd * 0.05, 0.0), "fk": V(1.0), "lg": two.call(-0.98, 0.30), "kn": two.call(1.50, 0.95), "to": two.call(0.0, 0.0)}, "out"],
				[0.12, {"hp": V(sd * 0.05, 0.06, 0.0), "hr": V(0.36, sd * 1.12, 0.0), "tr": V(-0.02, -sd * 1.02, sd * 0.10), "hd": V(0.0, sd * 0.06, -sd * 0.20), "fk": V(1.0), "lg": two.call(-1.42, 0.62), "kn": two.call(1.20, 0.12), "to": two.call(0.20, 0.70)}, "out"],
				[0.26, {"hp": V(sd * 0.04, 0.06, 0.0), "hr": V(0.24, sd * 1.08, 0.0), "tr": V(0.02, -sd * 0.98, sd * 0.06), "hd": V(0.0, sd * 0.06, -sd * 0.14), "fk": V(1.0), "lg": two.call(-1.12, 0.12), "kn": two.call(0.72, 1.45), "to": two.call(0.10, 0.55)}],
				[0.39, {"hp": V(0.0, -0.02, 0.0), "hr": V(-0.04, sd * 0.92, 0.0), "tr": V(0.08, -sd * 0.86, 0.0), "hd": V(0.0, sd * 0.05, 0.0), "fk": V(1.0), "lg": two.call(-0.56, -0.10), "kn": two.call(0.24, 1.10), "to": two.call(-0.05, 0.40)}],
				[0.445, {"hp": V(sd * 0.03, -0.04, 0.0), "hr": V(0.0, sd * 0.80, 0.0), "tr": V(0.10, -sd * 0.75, 0.0), "hd": V(0.0, sd * 0.03, 0.0), "fk": V(1.0), "lg": two.call(-0.52, -0.16), "kn": two.call(0.34, 1.10), "to": two.call(0.0, 0.35)}],
				[0.51, {"hp": V(sd * 0.10, -0.15, 0.0), "hr": V(0.10, sd * 0.62, 0.0), "tr": V(0.14, -sd * 0.58, 0.0), "hd": V(-0.06, sd * 0.02, 0.0), near: V(sd * 0.22, 0.0, 0.03), far: V(-sd * 0.05, 0.10, -0.06), "lg": two.call(-0.8, -0.3), "kn": two.call(1.1, 1.2), "to": V(0.0, 0.0)}, "out"],
				[0.60, {"hp": V(sd * 0.07, -0.10, 0.0), "hr": V(0.05, sd * 0.28, 0.0), "tr": V(0.10, -sd * 0.26, 0.0), near: V(sd * 0.16, 0.0, 0.02), far: V(sd * 0.05, 0.03, -0.02), "lg": two.call(-0.5, -0.3), "kn": two.call(0.8, 0.8), "to": V(0.0, 0.0)}],
				[0.72, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1), "to": V(0.0, 0.0)}],
			], false)
		"sleep":          # curled on her right side, head on her arm; held until play("wake")
			var abed: Dictionary = _abed()
			return _fill([[0.0, abed], [0.5, abed], [1.0, abed]])
		"wake":           # stirs, pushes herself up to sit, rubs an eye, gets her feet under her and stands
			var limp2: Dictionary = {"a0": V(0.02, 0.0, 0.14), "e0": V(-0.25), "a1": V(0.02, 0.0, -0.14), "e1": V(-0.25)}
			return _fill([
				[0.0, _abed()],
				[0.30, _abed().merged({"hd": V(0.10, 0.10, -0.30), "tr": V(0.36, 0.05, -0.16), "a0": V(-1.25, -0.10, -0.45), "e0": V(-0.75)}, true)],
				[0.62, {"hp": V(0.10, -0.85, -0.28), "hr": V(0.0, 0.10, 0.95), "tr": V(0.30, 0.10, -0.10), "hd": V(0.15, 0.0, -0.35), "fk": V(1.0), "lg": V(-1.45, -1.50), "kn": V(1.75, 1.85), "to": V(0.3, 0.3),
					"a0": V(-1.05, 0.0, 0.12), "e0": V(-0.55), "a1": V(-0.45, 0.0, -0.55), "e1": V(-0.60)}],
				[0.95, {"hp": V(0.0, -0.868, -0.40), "hr": V(-0.12, 0.0, 0.0), "tr": V(0.42, 0.0, -0.05), "hd": V(0.18, 0.05, 0.06), "lg": V(-1.9, -1.9), "kn": V(1.9, 1.9), "to": V(0.0, 0.0),
					"a0": V(-0.80, 0.0, 0.16), "e0": V(-0.70), "a1": V(0.35, 0.0, -0.40), "e1": V(-0.20), "f0": V(0.02, 0, 0.06), "f1": V(-0.02, 0, 0.04)}, "out"],
				[1.18, {"hp": V(0.0, -0.868, -0.40), "hr": V(-0.10, 0.0, 0.0), "tr": V(0.30, 0.0, 0.0), "hd": V(0.10, 0.0, 0.10), "lg": V(-1.9, -1.9), "kn": V(1.9, 1.9), "to": V(0.0, 0.0),
					"a0": V(-1.02, -0.50, 0.10), "e0": V(-2.25), "a1": V(0.35, 0.0, -0.40), "e1": V(-0.20), "f0": V(0.02, 0, 0.06), "f1": V(-0.02, 0, 0.04)}],
				[1.55, {"hp": V(0.0, -0.868, -0.39), "hr": V(-0.08, 0.0, 0.0), "tr": V(0.26, 0.0, 0.0), "hd": V(0.06, 0.05, 0.12), "lg": V(-1.9, -1.9), "kn": V(1.9, 1.9), "to": V(0.0, 0.0),
					"a0": V(-1.06, -0.50, 0.10), "e0": V(-2.30), "a1": V(0.35, 0.0, -0.40), "e1": V(-0.20), "f0": V(0.02, 0, 0.06), "f1": V(-0.02, 0, 0.04)}],
				[1.90, {"hp": V(0.0, -0.60, -0.16), "hr": V(0.30, 0.0, 0.0), "tr": V(0.55, 0.0, 0.0), "hd": V(-0.25, 0.0, 0.0), "lg": V(-1.6, -1.6), "kn": V(2.0, 2.0), "to": V(0.0, 0.0),
					"a0": V(-0.75, 0.0, 0.14), "e0": V(-0.55), "a1": V(-0.70, 0.0, -0.14), "e1": V(-0.50)}, "in"],
				[2.25, {"hp": V(0.0, -0.12, -0.01), "hr": V(0.05, 0.0, 0.0), "tr": V(0.14, 0.0, 0.0), "hd": V(-0.06, 0.0, 0.0), "lg": V(-0.3, -0.3), "kn": V(0.5, 0.5), "to": V(0.0, 0.0)}.merged(limp2), "out"],
				[2.55, {"lg": V(0.0, 0.0), "kn": V(0.0, 0.0), "to": V(0.0, 0.0)}],
			])
		"sit":            # down onto a bench behind her, hands on her knees; held until release(), then up again (Seat)
			var seated: Dictionary = _seated()
			return _fill([
				[0.0, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1)}],
				[0.24, {"hp": V(0.0, -0.26, -0.14), "tr": V(0.34, 0.0, 0.0), "hd": V(-0.14, 0.0, 0.0), "fk": V(1.0), "lg": V(-0.95, -0.90), "kn": V(1.25, 1.20), "to": V(0.0, 0.0),
					"a0": V(-0.45, 0.0, 0.30), "e0": V(-0.55), "a1": V(-0.45, 0.0, -0.30), "e1": V(-0.55)}, "out"],
				[SIT_HOLD, seated, "in"],
				[SIT_HOLD + 0.05, seated],
				[SIT_HOLD + 0.33, {"hp": V(0.0, -0.24, -0.08), "tr": V(0.42, 0.0, 0.0), "hd": V(-0.18, 0.0, 0.0), "fk": V(1.0), "lg": V(-0.90, -0.95), "kn": V(1.25, 1.30), "to": V(0.0, 0.0),
					"a0": V(-0.50, 0.0, 0.24), "e0": V(-0.70), "a1": V(-0.50, 0.0, -0.24), "e1": V(-0.70)}, "out"],
				[SIT_HOLD + 0.62, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1)}],
			])
		"step_up":        # an edge no higher than her shins: one knee up, and over
			return _fill([
				[0.0, {"lg": V(-0.3, 0.1), "kn": V(0.5, 0.4)}],
				[0.09, {"tr": V(0.26, 0, 0), "hd": V(0.10, 0, 0), "fk": V(1.0), "lg": V(-1.35, 0.25), "kn": V(1.55, 0.35)}, "out"],
				[0.20, {"tr": V(0.20, 0, 0), "hp": V(0, -0.06, 0), "fk": V(0.6), "lg": V(-0.55, 0.10), "kn": V(0.75, 0.70)}],
				[0.34, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1)}],
			], false)
		"stab":           # past the edge of the shield: drawn back at the hip, then straight out from the shoulder
			return _fill([
				[0.0, {"a1": V(0.30, -0.45, -0.20), "e1": V(-1.30), "sw": V(1.45)}],
				[0.06, {"a1": V(0.55, -0.20, -0.26), "e1": V(-1.75), "sw": V(1.50), "tr": V(0.02, -0.22, 0), "hp": V(0, -0.02, -0.05)}, "out"],
				[0.14, {"a1": V(-1.42, 0.10, -0.12), "e1": V(-0.04), "sw": V(1.57), "tr": V(0.20, 0.42, 0), "hr": V(0, 0.16, 0), "hp": V(0, -0.07, 0.13), "hd": V(-0.08, -0.26, 0)}, "in"],
				[0.21, {"a1": V(-1.36, 0.10, -0.12), "e1": V(-0.12), "sw": V(1.57), "tr": V(0.18, 0.36, 0), "hr": V(0, 0.14, 0), "hp": V(0, -0.06, 0.11), "hd": V(-0.06, -0.22, 0)}],
				[0.40, {"a1": V(0.20, -0.85, -0.05), "e1": V(-0.6), "sw": V(1.2)}],
			], false)
		"collapse":       # her knees go, then her arms, then her head: kneeling, bowed, she stays so until the ash takes her
			var limp: Dictionary = {"a0": V(0.05, 0.0, 0.14), "e0": V(-0.12), "a1": V(0.05, 0.0, -0.14), "e1": V(-0.12), "sw": V(0.9)}
			return _fill([
				[0.0, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1)}],
				[0.16, {"tr": V(-0.22, 0.10, 0.06), "hd": V(-0.30, 0.0, 0.10), "hp": V(0, -0.05, -0.06), "a0": V(-0.5, 0, 0.5), "e0": V(-0.7), "a1": V(-0.4, 0, -0.55), "e1": V(-0.6), "sw": V(1.0), "lg": V(-0.2, -0.1), "kn": V(0.4, 0.3)}, "out"],
				[0.52, {"tr": V(0.16, 0.0, 0.0), "hd": V(0.10, 0.0, 0.0), "hp": V(0, -0.45, 0.0), "fk": V(1.0), "lg": V(-0.10, 0.04), "kn": V(1.62, 1.50)}.merged(limp), "in"],
				[0.70, {"tr": V(0.36, 0.0, 0.03), "hd": V(0.14, 0.0, 0.05), "hp": V(0, -0.50, -0.05), "fk": V(1.0), "lg": V(-0.30, -0.20), "kn": V(1.90, 1.80)}.merged(limp)],
				# (her back bows, her head hardly more: her hair goes where her head goes, and with the head hung it stood out behind her like a board)
				[1.10, {"tr": V(0.86, 0.0, 0.05), "hd": V(0.16, 0.0, 0.08), "hp": V(0, -0.58, -0.12), "fk": V(1.0), "lg": V(-0.62, -0.55), "kn": V(2.20, 2.12)}.merged(limp)],
				[1.60, {"tr": V(0.86, 0.0, 0.05), "hd": V(0.16, 0.0, 0.08), "hp": V(0, -0.58, -0.12), "fk": V(1.0), "lg": V(-0.62, -0.55), "kn": V(2.20, 2.12)}.merged(limp)],
			])
		"ledge":          # hands catch the edge, she swings in under it, hauls up, a knee over, and stands (EmberPlayer._grab_tick)
			return _fill([
				# (her feet hang EmberPlayer.HANG below the edge; with the shins folded back she sinks the rest of an arm's length)
				[0.0, {"a0": V(-2.6, 0.0, 0.16), "e0": V(-0.30), "a1": V(-2.6, 0.0, -0.16), "e1": V(-0.30), "hp": V(0, -0.10, 0), "fk": V(1.0), "lg": V(-0.1, 0.1), "kn": V(0.6, 0.5)}],
				[0.14, {"a0": V(-3.02, 0.0, 0.12), "e0": V(-0.08), "a1": V(-3.02, 0.0, -0.12), "e1": V(-0.08), "tr": V(-0.08, 0, 0), "hd": V(-0.42, 0, 0), "hp": V(0, -0.40, -0.02), "fk": V(1.0), "lg": V(0.0, 0.16), "kn": V(1.35, 1.10)}, "out"],
				[0.32, {"a0": V(-2.96, 0.0, 0.12), "e0": V(-0.16), "a1": V(-2.96, 0.0, -0.12), "e1": V(-0.16), "tr": V(-0.02, 0, 0), "hd": V(-0.40, 0, 0), "hp": V(0, -0.38, -0.02), "fk": V(1.0), "lg": V(0.10, 0.0), "kn": V(1.20, 1.35)}],
				[0.41, {"a0": V(-2.15, 0.0, 0.26), "e0": V(-1.45), "a1": V(-2.15, 0.0, -0.26), "e1": V(-1.45), "tr": V(0.14, 0, 0), "hd": V(-0.25, 0, 0), "hp": V(0, -0.26, 0), "fk": V(1.0), "lg": V(0.0, 0.10), "kn": V(1.10, 0.90)}],
				[0.48, {"a0": V(-0.95, 0.0, 0.34), "e0": V(-1.05), "a1": V(-0.95, 0.0, -0.34), "e1": V(-1.05), "tr": V(0.42, 0, 0), "hd": V(-0.22, 0, 0), "hp": V(0, -0.12, 0), "fk": V(1.0), "lg": V(-0.30, 0.10), "kn": V(0.90, 0.60)}],
				[0.56, {"a0": V(-0.70, 0.0, 0.24), "e0": V(-0.12), "a1": V(-0.70, 0.0, -0.24), "e1": V(-0.12), "tr": V(0.66, 0, 0), "hd": V(-0.28, 0, 0), "hp": V(0, -0.06, 0), "fk": V(1.0), "lg": V(-1.10, 0.20), "kn": V(1.50, 0.50)}],
				[0.66, {"a0": V(-0.45, 0.0, 0.26), "e0": V(-0.30), "a1": V(-0.45, 0.0, -0.26), "e1": V(-0.30), "tr": V(0.62, 0, 0), "hd": V(-0.25, 0, 0), "fk": V(1.0), "lg": V(-1.55, 0.20), "kn": V(1.75, 0.60)}],
				[0.80, {"tr": V(0.36, 0, 0), "hp": V(0, -0.14, 0), "fk": V(0.4), "lg": V(-0.9, -0.2), "kn": V(1.1, 0.6)}],
				[1.0, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1)}],
			])
		"haul":           # both hands on something overhead, and all her weight on it
			var grip: Dictionary = {"a0": V(-2.75, -0.05, -0.04), "e0": V(-0.25), "a1": V(-2.75, 0.05, 0.04), "e1": V(-0.25)}
			return _fill([
				[0.0, {}],
				[0.35, {"tr": V(-0.10, 0, 0), "hd": V(-0.45, 0, 0), "hp": V(0, 0.02, 0)}.merged(grip), "out"],
				[0.60, {"tr": V(-0.06, 0, 0), "hd": V(-0.35, 0, 0), "hp": V(0, 0.0, -0.02)}.merged(grip)],
				[1.10, {"tr": V(0.30, 0, 0), "hd": V(-0.10, 0, 0), "hp": V(0, -0.30, -0.12), "a0": V(-1.95, -0.05, -0.02), "e0": V(-0.70), "a1": V(-1.95, 0.05, 0.02), "e1": V(-0.70)}, "in"],
				[1.45, {"tr": V(0.36, 0, 0), "hd": V(-0.05, 0, 0), "hp": V(0, -0.36, -0.14), "a0": V(-1.80, -0.05, -0.02), "e0": V(-0.75), "a1": V(-1.80, 0.05, 0.02), "e1": V(-0.75)}],
				[2.0, {}],
			])
		"backflip":       # crouch, throw the arms up and back, tuck through the turn, land low
			var a_back: Dictionary = {"a0": V(0.45, 0.0, 0.30), "e0": V(-0.5), "a1": V(0.50, 0.0, -0.30), "e1": V(-0.5), "sw": V(1.0)}
			var a_up: Dictionary = {"a0": V(-2.30, 0.0, 0.40), "e0": V(-0.45), "a1": V(-2.40, 0.0, -0.45), "e1": V(-0.40), "sw": V(1.0)}
			var a_tuck: Dictionary = {"a0": V(-0.90, 0.0, 0.30), "e0": V(-1.30), "a1": V(-0.85, 0.0, -0.35), "e1": V(-1.20), "sw": V(0.5)}
			var a_open: Dictionary = {"a0": V(-0.70, 0.0, 0.50), "e0": V(-1.00), "a1": V(-0.70, 0.0, -0.55), "e1": V(-1.25), "sw": V(0.35)}
			var a_land: Dictionary = {"a0": V(-0.30, 0.0, 0.55), "e0": V(-0.6), "a1": V(-0.25, 0.0, -0.60), "e1": V(-0.6), "sw": V(1.0)}
			return _fill([
				[0.0, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1)}],
				[0.09, {"hp": V(0.0, -0.15, -0.03), "tr": V(0.26, 0.0, 0.0), "hd": V(0.05, 0.0, 0.0), "lg": V(-0.62, -0.62), "kn": V(1.15, 1.15)}.merged(a_back), "out"],
				[0.17, {"hp": V(0.0, 0.10, -0.02), "tr": V(-0.28, 0.0, 0.0), "hd": V(-0.34, 0.0, 0.0), "fk": V(1.0), "lg": V(0.10, 0.05), "kn": V(0.15, 0.25)}.merged(a_up), "in"],
				[0.29, {"hp": V(0.0, 0.30, 0.0), "tr": V(0.34, 0.0, 0.0), "hd": V(0.10, 0.0, 0.0), "fk": V(1.0), "lg": V(-1.65, -1.50), "kn": V(1.95, 1.80)}.merged(a_tuck), "out"],
				[0.40, {"hp": V(0.0, 0.16, 0.0), "tr": V(0.20, 0.0, 0.0), "hd": V(-0.05, 0.0, 0.0), "fk": V(1.0), "lg": V(-0.75, -0.60), "kn": V(0.95, 0.80)}.merged(a_open)],
				[0.47, {"hp": V(0.0, -0.13, 0.0), "tr": V(0.30, 0.0, 0.0), "hd": V(-0.10, 0.0, 0.0), "lg": V(-0.66, -0.60), "kn": V(1.20, 1.10)}.merged(a_land), "in"],
				[0.55, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1)}],
			])
	return []


## Sitting on a seat SIT_SEAT high whose front edge is at her toes' line less a little: hips down and back over it, thighs
## level, shins straight down to the ground, hands resting on her knees.
func _seated() -> Dictionary:
	return {"hp": V(0.0, -0.44, -0.33), "tr": V(0.08, 0.0, 0.0), "hd": V(0.02, 0.0, 0.0), "fk": V(1.0), "lg": V(-1.50, -1.44), "kn": V(1.50, 1.40), "to": V(0.0, 0.0),
		"a0": V(-0.36, 0.0, 0.12), "e0": V(-0.62), "a1": V(-0.36, 0.0, -0.12), "e1": V(-0.62), "sw": V(0.9)}


func _abed() -> Dictionary:
	return {"hp": V(0.22, -0.842, -0.15), "hr": V(0.0, 0.0, PI * 0.5), "tr": V(0.42, 0.0, -0.18), "hd": V(0.30, 0.0, 0.22), "fk": V(1.0), "lg": V(-1.30, -1.50), "kn": V(1.70, 1.75), "to": V(0.45, 0.45), "sp": V(-0.20, 0.0),
		"a0": V(-1.05, 0.0, -0.98), "e0": V(-1.05, 0.35, 0.0), "a1": V(-1.75, 0.0, 0.02), "e1": V(-2.05), "sw": V(1.08)}


## The top of the jump strike: both hands going up to the hilt behind her head, back arched, knees tucked.
func _jump_raised() -> Dictionary:
	var shield: bool = m._has_shield and m.shield.visible
	# with the shield on, that arm is thrown out to the side instead: overhead it would hide her face
	return {"a1": V(-2.92, 0.0, -0.24), "e1": V(-0.95), "sw": V(1.20),
		"a0": V(-0.55, 0.0, 0.95) if shield else V(-2.55, -0.30, 0.22), "e0": V(-0.80) if shield else V(-0.90),
		"tr": V(-0.28, 0.0, 0.0), "hr": V(-0.06, 0.0, 0.0), "hd": V(0.14, 0.0, 0.0), "lg": V(0.30, -0.70), "kn": V(1.55, 1.30)}


## Three cuts that always come in the same order: across from her right, back again, and one straight down from over her
## head with a lunge behind it. The arm follows the hilt (see _cut): "hand" = the hilt's bearing round her (0 = straight ahead,
## + = to her left), its height and how far out it is; "bld" = the blade's bearing and how far its point is raised.
## The hilt leads and the blade comes after it. Times are the swing's progress (the blade is live from 0.22 to 0.70).
func _attack_keys(n: int) -> Array:
	match n:
		1:
			return [
				[0.0, {"hand": V(0.75, 1.02, 0.36), "bld": V(1.7, -0.05), "a0": V(0.40, 0, 0.36), "e0": V(-0.6)}],
				[0.20, {"hand": V(1.00, 1.12, 0.34), "bld": V(2.35, 0.10), "tr": V(0.10, 0.52, 0.0), "hr": V(0, 0.24, 0), "hd": V(0, -0.60, 0), "a0": V(0.50, 0, 0.42), "e0": V(-0.7), "hp": V(0.03, -0.06, -0.02), "f1": V(0, 0, -0.04)}, "out"],
				[0.42, {"hand": V(0.02, 1.15, 0.54), "bld": V(0.25, 0.03), "tr": V(0.10, 0.02, 0.0), "hr": V(0, 0.0, 0), "hd": V(-0.02, 0.0, 0), "a0": V(0.25, 0, 0.42), "e0": V(-0.6), "hp": V(0.0, -0.08, 0.06), "f1": V(0, 0, 0.16)}, "in"],
				[0.56, {"hand": V(-0.90, 1.14, 0.56), "bld": V(-1.30, 0.02), "tr": V(0.06, -0.44, 0.0), "hr": V(0, -0.22, 0), "hd": V(0, 0.52, 0), "a0": V(0.10, 0, 0.50), "e0": V(-0.6), "hp": V(-0.03, -0.09, 0.10), "f1": V(0, 0, 0.24)}, "lin"],
				[0.76, {"hand": V(-1.20, 1.08, 0.52), "bld": V(-2.05, -0.10), "tr": V(0.04, -0.58, 0.0), "hr": V(0, -0.28, 0), "hd": V(0, 0.68, 0), "a0": V(0.04, 0, 0.52), "e0": V(-0.65), "hp": V(-0.03, -0.08, 0.10), "f1": V(0, 0, 0.24)}, "out"],
				[1.0, {"hand": V(-1.15, 0.98, 0.46), "bld": V(-1.90, -0.45), "tr": V(0.04, -0.36, 0.0), "hr": V(0, -0.18, 0), "hd": V(0, 0.42, 0), "a0": V(0.04, 0, 0.36), "e0": V(-0.5), "hp": V(-0.01, -0.05, 0.05), "f1": V(0, 0, 0.18)}],
			]
		2:      # (the blade's point goes up and over: past PI/2 it hangs behind her)
			return [
				[0.0, {"hand": V(-0.85, 1.22, 0.38), "bld": V(-0.35, 1.00), "a0": V(-0.1, 0, 0.30), "e0": V(-0.6)}],
				[0.24, {"hand": V(-0.80, 1.74, 0.24), "bld": V(-0.12, 2.35), "tr": V(-0.20, -0.22, 0.0), "hr": V(0, -0.10, 0), "hd": V(0.06, 0.26, 0), "a0": V(-0.70, 0, 0.42), "e0": V(-0.7), "hp": V(-0.01, 0.0, -0.05), "f0": V(0, 0, 0.06)}, "out"],
				[0.40, {"hand": V(-0.18, 1.56, 0.50), "bld": V(0.0, 0.72), "tr": V(0.12, 0.0, 0.0), "hd": V(-0.02, 0.0, 0), "a0": V(0.10, 0, 0.40), "e0": V(-0.6), "hp": V(0.0, -0.08, 0.08), "f0": V(0.01, 0, 0.26)}, "in"],
				[0.54, {"hand": V(0.02, 1.02, 0.60), "bld": V(0.03, -0.30), "tr": V(0.38, 0.14, 0.0), "hr": V(0.05, 0.08, 0), "hd": V(-0.26, -0.16, 0), "a0": V(0.55, 0, 0.44), "e0": V(-0.7), "hp": V(0.01, -0.20, 0.16), "f0": V(0.01, 0, 0.40), "f1": V(0, 0, -0.06)}, "lin"],
				[0.70, {"hand": V(0.06, 0.82, 0.54), "bld": V(0.05, -0.62), "tr": V(0.44, 0.18, 0.0), "hr": V(0.05, 0.10, 0), "hd": V(-0.30, -0.22, 0), "a0": V(0.65, 0, 0.46), "e0": V(-0.75), "hp": V(0.01, -0.23, 0.17), "f0": V(0.01, 0, 0.40), "f1": V(0, 0, -0.06)}, "out"],
				[1.0, {"hand": V(-0.25, 0.92, 0.44), "bld": V(-0.05, 0.10), "tr": V(0.24, 0.06, 0.0), "hr": V(0.03, 0.04, 0), "hd": V(-0.14, -0.08, 0), "a0": V(0.35, 0, 0.34), "e0": V(-0.6), "hp": V(0.0, -0.13, 0.09), "f0": V(0.01, 0, 0.30), "f1": V(0, 0, -0.04)}],
			]
	return [
		[0.0, {"hand": V(-1.25, 0.98, 0.42), "bld": V(-1.6, -0.25), "a0": V(-0.1, 0, 0.24), "e0": V(-0.5)}],
		[0.20, {"hand": V(-1.80, 1.16, 0.42), "bld": V(-2.60, 0.08), "tr": V(0.02, -0.52, 0.0), "hr": V(0, -0.26, 0), "hd": V(0.0, 0.66, 0), "a0": V(-0.45, 0, 0.28), "e0": V(-0.6), "hp": V(-0.03, -0.045, -0.04), "f0": V(0, 0, 0.05)}, "out"],
		[0.42, {"hand": V(-0.25, 1.17, 0.56), "bld": V(-0.30, 0.03), "tr": V(0.11, 0.04, 0.0), "hr": V(0, 0.02, 0), "hd": V(-0.03, -0.05, 0), "a0": V(0.10, 0, 0.34), "e0": V(-0.55), "hp": V(0.0, -0.08, 0.06), "f0": V(0, 0, 0.18)}, "in"],
		[0.56, {"hand": V(0.70, 1.08, 0.46), "bld": V(1.25, -0.04), "tr": V(0.13, 0.48, 0.0), "hr": V(0, 0.22, 0), "hd": V(-0.05, -0.58, 0), "a0": V(0.50, 0, 0.36), "e0": V(-0.7), "hp": V(0.025, -0.10, 0.10), "f0": V(0, 0, 0.26)}, "lin"],
		[0.76, {"hand": V(0.98, 1.02, 0.40), "bld": V(2.05, -0.10), "tr": V(0.13, 0.60, 0.0), "hr": V(0, 0.27, 0), "hd": V(-0.05, -0.72, 0), "a0": V(0.58, 0, 0.38), "e0": V(-0.75), "hp": V(0.03, -0.095, 0.10), "f0": V(0, 0, 0.26)}, "out"],
		[1.0, {"hand": V(0.70, 0.94, 0.40), "bld": V(1.55, -0.40), "tr": V(0.09, 0.38, 0.0), "hr": V(0, 0.17, 0), "hd": V(-0.03, -0.45, 0), "a0": V(0.35, 0, 0.30), "e0": V(-0.6), "hp": V(0.01, -0.06, 0.05), "f0": V(0, 0, 0.19)}],
	]


func _wand_keys_for(state: int) -> Array:
	var belt: Dictionary = {"a1": V(0.70, 0, -0.12), "e1": V(-1.70), "tr": V(0.02, -0.12, 0), "hd": V(0.10, -0.20, 0), "wd": V(0.3)}
	match state:
		1:    # draw from the belt, then raise it and gather
			return _fill([
				[0.0, {"a1": V(0.3, -0.1, -0.15), "e1": V(-0.9)}],
				[0.11, belt, "out"],
				[0.20, {"a1": V(0.25, 0, -0.28), "e1": V(-1.45), "wd": V(0.5), "tr": V(0.0, -0.14, 0), "hd": V(0.05, -0.1, 0)}],
				[0.50, {"a1": V(-2.45, 0, -0.45), "e1": V(-0.75), "wd": V(1.9), "tr": V(-0.14, -0.30, 0), "hr": V(0, -0.10, 0), "hd": V(-0.18, 0.22, 0), "hp": V(0, -0.035, -0.02),
					"a0": V(-0.40, 0, 0.42), "e0": V(-0.6), "f1": V(0, 0, -0.10), "f0": V(0, 0, 0.05), "ey": V(-0.05, 0.08)}],
			], true, true)
		2:    # the bolt: cocked at her shoulder, then snapped out at the target
			return _fill([
				[0.0, {"a1": V(-0.95, 0, -0.38), "e1": V(-2.0), "wd": V(0.7), "tr": V(-0.06, -0.36, 0), "hr": V(0, -0.10, 0), "hd": V(0, 0.28, 0)}],
				[0.05, {"a1": V(-1.0, 0, -0.40), "e1": V(-2.05), "wd": V(0.6), "tr": V(-0.08, -0.40, 0), "hr": V(0, -0.12, 0), "hd": V(0, 0.30, 0)}],
				[0.12, {"a1": V(-1.50, -0.12, -0.30), "e1": V(-0.08), "wd": V(1.66), "tr": V(0.19, 0.44, 0), "hr": V(0, 0.14, 0), "hd": V(-0.05, -0.36, 0), "hp": V(0, -0.035, 0.06), "a0": V(0.50, 0, 0.36), "e0": V(-0.6), "f1": V(0, 0, -0.07), "f0": V(0, 0, 0.08)}, "in"],
				[0.22, {"a1": V(-1.66, -0.08, -0.28), "e1": V(-0.32), "wd": V(1.25), "tr": V(0.12, 0.34, 0), "hr": V(0, 0.11, 0), "hd": V(-0.04, -0.28, 0), "hp": V(0, -0.025, 0.045), "a0": V(0.40, 0, 0.32), "e0": V(-0.55), "f1": V(0, 0, -0.07), "f0": V(0, 0, 0.08)}, "out"],
				[0.46, {"a1": V(-1.0, 0.0, -0.18), "e1": V(-1.0), "wd": V(0.9), "tr": V(0.03, 0.05, 0), "hd": V(0, -0.05, 0)}],
				[0.60, belt],
				[0.78, {"a1": V(0.2, -0.2, -0.15), "e1": V(-0.6), "wd": V(0.3)}],
			], true, true)
		3:    # the flare: stretch up, then drive the fire down and out
			return _fill([
				[0.0, {"a1": V(-2.45, 0, -0.45), "e1": V(-0.75), "wd": V(1.9), "tr": V(-0.14, -0.30, 0), "hr": V(0, -0.10, 0), "hd": V(-0.18, 0.22, 0), "hp": V(0, -0.035, -0.02), "a0": V(-0.40, 0, 0.42), "e0": V(-0.6), "f1": V(0, 0, -0.10), "f0": V(0, 0, 0.05)}],
				[0.07, {"a1": V(-2.90, 0, -0.36), "e1": V(-0.28), "wd": V(1.9), "tr": V(-0.25, -0.22, 0), "hr": V(0, -0.08, 0), "hd": V(-0.30, 0.12, 0), "hp": V(0, 0.0, -0.03), "a0": V(-0.65, 0, 0.55), "e0": V(-0.5), "f1": V(0, 0, -0.10), "f0": V(0, 0, 0.05)}, "out"],
				[0.19, {"a1": V(-0.85, 0.25, -0.15), "e1": V(-0.45), "wd": V(1.9), "tr": V(0.50, 0.25, 0), "hr": V(0.05, 0.10, 0), "hd": V(-0.25, -0.20, 0), "hp": V(0, -0.20, 0.05), "a0": V(0.50, 0, 0.90), "e0": V(-0.4), "f0": V(0, 0, 0.13), "f1": V(0, 0, -0.13)}, "in"],
				[0.30, {"a1": V(-0.78, 0.25, -0.15), "e1": V(-0.52), "wd": V(1.85), "tr": V(0.55, 0.27, 0), "hr": V(0.05, 0.10, 0), "hd": V(-0.28, -0.20, 0), "hp": V(0, -0.23, 0.05), "a0": V(0.58, 0, 0.98), "e0": V(-0.45), "f0": V(0, 0, 0.13), "f1": V(0, 0, -0.13)}, "out"],
				[0.55, {"a1": V(-0.82, 0.22, -0.15), "e1": V(-0.50), "wd": V(1.85), "tr": V(0.46, 0.24, 0), "hr": V(0.04, 0.09, 0), "hd": V(-0.22, -0.18, 0), "hp": V(0, -0.19, 0.05), "a0": V(0.45, 0, 0.80), "e0": V(-0.45), "f0": V(0, 0, 0.13), "f1": V(0, 0, -0.13)}],
				[0.92, {"a1": V(-0.6, 0, -0.2), "e1": V(-1.0), "wd": V(1.0), "tr": V(0.05, 0, 0), "hp": V(0, -0.02, 0)}],
				[1.06, belt],
				[1.24, {"a1": V(0.2, -0.2, -0.15), "e1": V(-0.6), "wd": V(0.3)}],
			], true, true)
	return []


# ---------------------------------------------------------------- key interpolation

func _mix(a: Dictionary, b: Dictionary, u: float) -> Dictionary:
	var out: Dictionary = {}
	for key: String in b:
		var vb: Vector3 = b[key]
		var va: Vector3 = vb
		if a.has(key):
			va = a[key]
		elif key in ADD_KEYS:
			va = Vector3.ZERO
		out[key] = va.lerp(vb, u)
	for key: String in a:
		if not b.has(key):
			var va: Vector3 = a[key]
			if key in ADD_KEYS:
				out[key] = va * (1.0 - u)
			elif u < 0.999:
				out[key] = va
	return out


func _sample(keys: Array, t: float) -> Dictionary:
	var first: Array = keys[0]
	if t <= float(first[0]):
		return first[1]
	for i in range(1, keys.size()):
		var b: Array = keys[i]
		if t <= float(b[0]):
			var a: Array = keys[i - 1]
			var u: float = (t - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001)
			var mode: String = b[2] if b.size() > 2 else "s"
			match mode:
				"s":
					u = u * u * (3.0 - 2.0 * u)
				"in":
					u = u * u
				"out":
					u = 1.0 - (1.0 - u) * (1.0 - u)
			return _mix(a[1], b[1], u)
	var last: Array = keys[keys.size() - 1]
	return last[1]


func _apply(p: Dictionary, w: float) -> void:
	if w <= 0.001:
		return
	for key: String in p:
		var v: Vector3 = p[key]
		match key:
			"hp":
				hp += v * w
			"hr":
				hr += v * w
			"tr":
				tr += v * w
			"hd":
				hd += v * w
			"f0":
				st[0] += v * w
			"f1":
				st[1] += v * w
			"ey":
				eye += v * w
			"a0":
				ar[0] = ar[0].lerp(v, w)
			"a1":
				ar[1] = ar[1].lerp(v, w)
			"e0":
				el[0] = el[0].lerp(v, w)
			"e1":
				el[1] = el[1].lerp(v, w)
			"sw":
				sw = sw.lerp(v, w)
			"wd":
				wd = wd.lerp(v, w)
			"lg":
				lg[0] = lerpf(lg[0], v.x, w)
				lg[1] = lerpf(lg[1], v.y, w)
			"kn":
				kn[0] = lerpf(kn[0], v.x, w)
				kn[1] = lerpf(kn[1], v.y, w)
			"fk":
				fkw += v.x * w
			"to":
				toes[0] = lerpf(toes[0], v.x, w)
				toes[1] = lerpf(toes[1], v.y, w)
			"sp":
				splay[0] += v.x * w
				splay[1] += v.y * w


static func _ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


# ---------------------------------------------------------------- legs

func _hips_xf() -> Transform3D:
	return Transform3D(Basis.from_euler(hr), Vector3(0, EmberModel.HIP_Y, 0) + hp)


## Where the sole of a foot is (model space) for the FK angles in lg / kn.
func _fk_foot(i: int, hips_xf: Transform3D) -> Vector3:
	var sx: float = 1.0 if i == 0 else -1.0
	var leg_b: Basis = Basis.from_euler(Vector3(lg[i], 0.0, -sx * LEG_ROLL)) * Basis.from_scale(Vector3(1.0, 1.10, 1.0))
	var knee_b: Basis = Basis.from_euler(Vector3(kn[i], 0.0, sx * LEG_ROLL))
	var p: Vector3 = m.legs[i].position + leg_b * (Vector3(0, -0.41, 0) + knee_b * Vector3(0, -SHIN, 0))
	return hips_xf * p


## Two-bone solve in the leg's own plane. The thigh may only pitch (its mesh is skinned for that),
## so sideways reach comes from the shin leaning at the knee. Returns (thigh pitch, knee bend,
## knee lean, shin angle from vertical).
func _leg_ik(i: int, target: Vector3, hips_xf: Transform3D) -> Array[float]:
	var sx: float = 1.0 if i == 0 else -1.0
	var t: Vector3 = hips_xf.affine_inverse() * target
	var hip: Vector3 = m.legs[i].position
	var knee_x: float = hip.x - sx * sin(LEG_ROLL) * L_THIGH
	var dx: float = clampf(t.x - knee_x, -0.13, 0.13)
	var vy: float = t.y - hip.y
	var vz: float = t.z - hip.z
	var l1: float = L_THIGH * cos(LEG_ROLL)
	var k: float = 0.3
	var kp: float = 0.3
	var thigh: float = 0.0
	for it in 3:
		var l2: float = ANKLE_AT * sqrt(1.21 * cos(k) * cos(k) + sin(k) * sin(k))
		var l2s: float = sqrt(maxf(l2 * l2 - dx * dx, 0.01))
		var d: float = clampf(sqrt(vy * vy + vz * vz), 0.24, l1 + l2s - 0.0006)
		var ck: float = clampf((d * d - l1 * l1 - l2s * l2s) / (2.0 * l1 * l2s), -1.0, 1.0)
		kp = acos(ck)
		thigh = atan2(vz, -vy) + atan2(l2s * sin(kp), l1 + l2s * cos(kp))
		k = atan2(1.10 * sin(kp), cos(kp))
	return [-thigh, k, sx * LEG_ROLL + asin(clampf(dx / ANKLE_AT, -0.35, 0.35)), thigh - kp]


## Where the ankle is, measured from the spot it stands over when the foot is flat, once the foot has
## rolled up onto its ball (pitch > 0) or back onto its heel (pitch < 0). Returns (height, forward).
static func _ankle_off(pitch: float) -> Vector2:
	if pitch >= 0.0:
		return Vector2(ANKLE_Y * cos(pitch) + BALL * sin(pitch), BALL + ANKLE_Y * sin(pitch) - BALL * cos(pitch))
	return Vector2(ANKLE_Y * cos(pitch) - HEEL * sin(pitch), -HEEL + ANKLE_Y * sin(pitch) + HEEL * cos(pitch))


## Puts a foot on a spot: `at` is where it stands (its height = how far it is off the ground), `pitch` how
## far it is rolled onto the ball or heel, `toe` which way it points. Returns (thigh, knee, lean, ankle).
func _place_foot(i: int, at: Vector3, pitch: float, toe: float, hips_xf: Transform3D) -> Array[float]:
	var sol: Array[float] = []
	var ankle: float = 0.0
	for it in 2:
		var o: Vector2 = _ankle_off(pitch)
		sol = _leg_ik(i, at + Vector3(sin(toe) * o.y, o.x, cos(toe) * o.y), hips_xf)
		ankle = sol[3] - hr.x + pitch
		var can: float = clampf(ankle, -0.55, 0.80)
		if absf(can - ankle) < 0.001:
			break
		pitch += can - ankle          # past what the ankle can bend, the heel (or the toe) comes off the ground
		ankle = can
	sol[3] = ankle
	return sol


## Getting up, she draws her legs under her: a shin that would dip into the ground leans out of it instead.
func _off_ground(i: int, thigh: float, knee: float, lean: float, hx: Transform3D) -> float:
	var sx: float = 1.0 if i == 0 else -1.0
	var leg: Transform3D = hx * Transform3D(Basis.from_euler(Vector3(thigh, 0.0, -sx * LEG_ROLL)) * Basis.from_scale(Vector3(1.0, 1.10, 1.0)), m.legs[i].position)
	var out := lean
	for k in 12:
		if (leg * (Vector3(0, -0.41, 0) + Basis.from_euler(Vector3(knee, 0.0, out)) * Vector3(0, -SHIN, 0))).y > 0.045:
			break
		out = lean + (k + 1) * 0.11
	return out


## ...and a hand she leans on stays on top of the ground.
func _hand_up(i: int, chest: Transform3D) -> void:
	var arm: Transform3D = chest * m.arms[i].transform
	for k in 14:
		if (arm * (m.elbows[i].position + m.elbows[i].basis * Vector3(0, -0.40, 0))).y > 0.012:
			return
		m.elbows[i].rotation.x -= 0.09


static func _curve(c: Array[float], u: float) -> float:
	var n: int = c.size() - 1
	var x: float = clampf(u, 0.0, 1.0) * n
	var i: int = mini(int(x), n - 1)
	var a: float = c[i]
	var b: float = c[i + 1]
	return cubic_interpolate(a, b, c[i - 1] if i > 0 else 2.0 * a - b, c[i + 2] if i < n - 1 else 2.0 * b - a, x - i)


## Steps per second (a pair of them) at a speed, and the share of it each foot spends on the ground.
static func _cadence(v: float) -> float:
	return lerpf(0.75 + 0.36 * v, 1.16 + 0.082 * v, _ss(2.0, 4.0, v))


static func _duty(v: float) -> float:
	return lerpf(lerpf(0.62, 0.53, _ss(0.6, 2.2, v)), 0.225, _ss(2.2, 5.2, v))


## Where a foot is in the stride. u: 0 = it touches the ground, then it travels back exactly as fast as she
## goes forward (so it never slides) until `duty`, and swings through for the rest.
## Returns (forward of the hips, height, roll).
func _stride_at(u: float, v: float) -> Vector3:
	var d: float = _duty(v)
	var rn: float = _ss(1.9, 4.4, v)
	var reach: float = d * v / _cadence(v)
	var mid: float = lerpf(-0.01, -0.11, rn)
	if u < d:
		var k: float = u / d
		var toe: float = lerpf(-0.28, -0.14, rn) * (1.0 - _ss(0.0, lerpf(0.26, 0.20, rn), k))
		var heel: float = lerpf(0.70, 0.95, rn) * pow(clampf((k - lerpf(0.52, 0.40, rn)) / lerpf(0.48, 0.60, rn), 0.0, 1.0), 1.7)
		return Vector3(mid + reach * (0.5 - k), 0.0, (toe + heel) * _ss(0.2, 1.2, v))
	var w: float = (u - d) / (1.0 - d)
	var back: float = -reach / d * (1.0 - d)
	var w2: float = w * w
	var w3: float = w2 * w
	var z: float = (2.0 * w3 - 3.0 * w2 + 1.0) * (mid - reach * 0.5) + (w3 - 2.0 * w2 + w) * back * lerpf(0.30, 0.42, rn) \
		+ (3.0 * w2 - 2.0 * w3) * (mid + reach * 0.5) + (w3 - w2) * back * lerpf(0.25, 0.36, rn)
	return Vector3(z, lerpf(_curve(LIFT_WALK, w), _curve(LIFT_RUN, w), rn), lerpf(_curve(PITCH_WALK, w), _curve(PITCH_RUN, w), rn) * _ss(0.2, 1.2, v))


# ---------------------------------------------------------------- wand

func _wand_start(state: int) -> void:
	_wand_from = _wand_last if _wand != 0 else {}
	_wand = state
	_wand_t = 0.0
	_wand_keys = _wand_keys_for(state)
	_wand_fired = true


# ---------------------------------------------------------------- the frame

func update(delta: float, speed: float, airborne: bool, vel_y: float, attack: float, glide: float, guard: float) -> void:
	time += delta
	var dt: float = maxf(delta, 0.0001)
	var shield: bool = m._has_shield and m.shield.visible
	var blade: bool = m.sword.visible

	# ---- how she is moving
	var accel: float = (speed - _last_speed) / maxf(delta, 0.001)
	_last_speed = speed
	_lean.step(clampf(accel * 0.011, -0.22, 0.22), 62.0, 9.5, delta)
	push_w = move_toward(push_w, push, delta * 6.0)
	run = lerpf(run, clampf(speed / 5.5, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	air = lerpf(air, 1.0 if airborne else 0.0, 1.0 - exp(-(26.0 if airborne else 20.0) * delta))
	_air_vy = vel_y if airborne else lerpf(_air_vy, 0.0, 1.0 - exp(-6.0 * delta))
	_pace = lerpf(_pace, speed, 1.0 - exp(-30.0 * delta))
	var back: bool = absf(step_yaw) > 1.75
	_gait = -1.0 if back else 1.0
	_step = lerp_angle(_step, wrapf(step_yaw - (PI if back else 0.0), -PI, PI), 1.0 - exp(-12.0 * delta))
	var went: bool = go > 0.05
	go = lerpf(go, _ss(0.12, 0.7, speed), 1.0 - exp(-(16.0 if speed > 0.4 else 11.0) * delta))
	if not went and go > 0.05 and not airborne:
		phase = TAU * (_duty(speed) + 0.02) if _gait > 0.0 else TAU * 0.98      # off on the left foot
	phase = fposmod(phase + delta * TAU * _cadence(_pace) * _ss(0.05, 0.4, _pace) * _gait, TAU * 64.0)
	# a hop, a flip or a jump strike takes the legs over: the run cycle stands down while it plays
	var acro: float = _ss(0.0, 1.0, _act_w) if (_act in ACRO and not _act_cancel) else 0.0
	var stride: float = go * (1.0 - acro)
	var g: float = stride * (1.0 - air)
	if _act == "sleep" and not _act_cancel:
		_lie = 1.0
	elif _act == "wake" and not _act_cancel:
		_lie = minf(_lie, 1.0 - _ss(1.5, 2.4, _act_t))
	else:
		_lie = minf(_lie, _act_w)
	var idle: float = (1.0 - stride) * (1.0 - air) * (1.0 - _lie)
	var rn: float = _ss(1.9, 4.4, _pace)      # 0 = a walk, 1 = a run
	fkw = 0.0
	toes[0] = 0.0
	toes[1] = 0.0
	splay[0] = 0.0
	splay[1] = 0.0
	if m.is_inside_tree():
		# (tipped flat in the water her own yaw is meaningless: take her parent's)
		var yaw: float = (m.get_parent() as Node3D).global_rotation.y if swim_w > 0.0 and m.get_parent() is Node3D else m.global_rotation.y
		if _yaw_ok:
			_turn = lerpf(_turn, clampf(angle_difference(_prev_yaw, yaw) / dt, -8.0, 8.0), 1.0 - exp(-9.0 * delta))
		_prev_yaw = yaw
		_yaw_ok = true
	_exert = clampf(_exert + (run * 0.34 - 0.20) * delta, 0.0, 1.0)      # 7 s of running to fill, 5 s to fade
	_tired = lerpf(_tired, 1.0 if m.tired else 0.0, 1.0 - exp(-2.5 * delta))

	# ---- take-off and landing
	if airborne:
		_air_t += delta
		_last_vy = vel_y
		if not _was_air:
			# the leg that is swinging through goes on up; the one on the ground does the pushing
			_lead = (0 if fposmod(phase / TAU, 1.0) > 0.5 else 1) if go > 0.3 else 0
			_hopped = vel_y > 2.0
	elif _was_air:
		if _air_t > 0.12:
			_squash.v += clampf(-_last_vy * 0.62, 1.2, 6.5) * lerpf(1.0, 0.62, rn * go)
			if go > 0.3:              # she comes down on the leg that was reaching, and runs on from it
				phase = TAU * ((0.03 if _lead == 0 else 0.53) if _gait > 0.0 else (0.03 + _duty(_pace)))
			if _last_vy < -6.0:
				_hop = maxf(_hop, 0.4)
		_air_t = 0.0
	_was_air = airborne
	_squash.step(0.0, 120.0, 13.0, delta)
	_recoil.step(0.0, 150.0, 12.0, delta)
	_flinch_x.step(0.0, 85.0, 9.0, delta)
	_flinch_z.step(0.0, 85.0, 9.0, delta)
	var sq: float = _squash.x
	if _act_guard:
		if (_act == "hop_left" or _act == "hop_right") and not _act_cancel:
			guard = 1.0
		else:
			_act_guard = false
	var guard_was: float = guard_w
	guard_w = lerpf(guard_w, guard, 1.0 - exp(-(16.0 if guard > guard_w else 10.0) * delta))
	if guard > 0.5 and guard_was < 0.02 and guard_w >= 0.02:
		_squash.v += 1.3              # drops into the brace

	# ---- idle bookkeeping: weight shifts, glances, fidgets
	var busy: bool = _lie > 0.0 or ride_w > 0.01 or swim_w > 0.01 or speed > 0.4 or airborne or attack >= 0.0 or guard > 0.5 or _wand != 0 or m.charge > 0.0 or _ash_mode != 0 or absf(_flinch_x.x) + absf(_flinch_z.x) > 0.05
	if busy:
		_idle_t = 0.0
		if _act_fidget and _act != "":
			_act_cancel = true
	elif _act == "":
		_idle_t += delta
		if _idle_t > _next_fidget:
			_idle_t = 0.0
			_next_fidget = rng.randf_range(FIDGET_GAP.x, FIDGET_GAP.y)
			var pool: Array[String] = ["look", "flick", "stretch"]
			if blade:
				pool.append("blade")
			if not shield:
				pool.append("hip")
			pool.erase(_last_fidget)
			var pick: String = pool[rng.randi() % pool.size()]
			_last_fidget = pick
			_start_act(pick)
	_shift_timer -= delta * idle
	if _shift_timer < 0.0:
		_shift_timer = rng.randf_range(4.0, 7.5)
		_shift_goal = -signf(_shift_goal) * rng.randf_range(0.7, 1.0)
	_shift.step(_shift_goal, 9.0, 5.2, delta)
	var sh: float = _shift.x
	_look_timer -= delta
	if _look_timer < 0.0:
		_look_timer = rng.randf_range(1.6, 4.2)
		if rng.randf() < 0.3:
			_look_goal = Vector2(rng.randf_range(-0.55, 0.55), rng.randf_range(-0.12, 0.10))
			_blink = minf(_blink, 0.05)       # people blink as they turn to look
		else:
			_look_goal = Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.06, 0.06))
	_look_x.step(_look_goal.x, 38.0, 9.5, delta)
	_look_y.step(_look_goal.y, 38.0, 9.5, delta)

	# breathing: about 12 breaths a minute at rest; a run only makes it a little quicker and deeper
	# for a few seconds. The phase is accumulated, so a changing rate can never make it race.
	var winded: float = _exert * _exert * (3.0 - 2.0 * _exert)
	var breath_rate: float = 1.28 + 0.42 * winded + 1.0 * _tired - 0.30 * _lie
	var breath_amp: float = 1.0 + 0.40 * winded + 1.8 * _tired + 2.2 * _lie
	_breath_ph = fposmod(_breath_ph + breath_rate * delta, TAU)
	var breath: float = sin(_breath_ph) * breath_amp
	var drift: float = sin(time * 0.37 + 1.3)

	# ---- base: the walk and the run, fading into a standing pose
	# Everything hangs on one clock: `tread` is 1 as the left foot comes down in front and -1 as the right does,
	# `over` is 1 while she stands on the left leg and -1 on the right.
	var duty: float = _duty(_pace)
	var u0: float = phase / TAU
	var tread: float = cos(phase)
	var over: float = cos(TAU * (u0 - duty * 0.5))
	var dip: float = cos(TAU * 2.0 * (u0 - duty * 0.5))         # 1 in the middle of each stance
	var nod: float = cos(TAU * 2.0 * (u0 - duty * 0.5) - 0.9)
	var amble: float = _ss(0.0, 1.6, _pace)
	var reach: float = duty * _pace / _cadence(_pace) * 0.5
	var low: float = 0.975 - (sqrt(maxf(0.8965 * 0.8965 - reach * reach, 0.1)) + 0.095)      # the hips sink as far as the stride needs
	# walking she vaults over the standing leg; running she sinks onto it and is thrown up off it, and between steps both feet are in the air
	hp = Vector3(over * lerpf(0.026, 0.016, rn) * amble, lerpf(0.006 - maxf(low, 0.0), -0.030, rn) - dip * lerpf(-0.013, RUN_BOB * 0.5, rn) * amble, 0.0) * g
	# the hip of the leg that reaches goes with it, and the hip of the leg in the air drops
	hr = Vector3(lerpf(0.02, 0.09, rn), -tread * lerpf(0.13, 0.20, rn) * amble, over * lerpf(0.055, 0.065, rn) * amble) * g
	# the shoulders go the other way
	var twist: float = lerpf(0.10, 0.20, rn) * amble
	tr = Vector3(lerpf(0.02, 0.13, rn) - nod * lerpf(0.008, 0.022, rn), tread * twist - hr.y, -over * lerpf(0.085, 0.10, rn) * amble) * g
	tr.x += _lean.x + breath * 0.010
	hp.z += _lean.x * 0.10 * g
	# her head stays level and looks where she goes, whatever the rest of her does
	hd = Vector3(-(hr.x + tr.x) * 0.72 + nod * 0.020 * rn * g - breath * 0.006, -(hr.y + tr.y) * 0.92, -(hr.z + tr.z) * 0.85)
	hr.y += _step * 0.76 * g             # her hips go where she is going; chest, shield and eyes stay on what she faces
	tr.y -= _step * 0.70 * g
	eye = Vector3.ZERO
	sw = Vector3(HOLD_W, 0.0, 0.0)
	wd = Vector3(0.6, 0.0, 0.0)
	st[0] = Vector3(0.012, 0.0, 0.022)
	st[1] = Vector3(-0.012, 0.0, -0.022)
	for i in 2:
		var sg: float = 1.0 if i == 0 else -1.0
		lg[i] = 0.0
		kn[i] = 0.0
		# arms hang with a slow sway when she stands; walking, each swings against its own leg, the forearm a little late
		var ph: float = phase + (0.0 if i == 0 else PI)
		var fore: float = -cos(ph - 0.25)
		var late: float = -cos(ph - 0.85)
		var hang := Vector3(0.02 + sin(time * 0.9 + i * 2.0) * 0.025 - sh * sg * 0.02, 0.10 if i == 0 else -0.22, sg * (0.10 + maxf(0.0, sh * sg) * 0.035))
		var stroll := Vector3(0.04 - fore * 0.34 * amble, -sg * 0.10, sg * 0.13)
		var stroll_e: float = -0.30 - (0.5 + 0.5 * late) * 0.38 * amble
		var pump := Vector3(0.22 - fore * 0.72, -sg * (0.16 + 0.22 * maxf(fore, 0.0)), sg * (0.20 - 0.05 * fore))
		var pump_e: float = -1.42 - 0.30 * late
		if i == 1 and blade:
			# the sword arm stays bent and swings shorter: her fist is round the grip, and the blade stands up out of it
			stroll = Vector3(0.10 - fore * 0.16 * amble, -0.30, -0.20)
			stroll_e = -1.12 - (0.5 + 0.5 * late) * 0.14 * amble
			pump = Vector3(0.20 - fore * 0.30, -0.34, -0.26)
			pump_e = -1.44 - 0.12 * late
			# (her wrist gives a little, so that the blade stays up while her arm swings under it)
			sw.x = lerpf(sw.x, lerpf(clampf(-1.10 - stroll.x - stroll_e, -0.30, 0.30), clampf(-1.22 - pump.x - pump_e, -0.35, 0.30), rn), g)
		elif i == 0 and shield:
			# the shield weighs on the other one
			stroll = Vector3(0.02 - fore * 0.15 * amble, 0.0, 0.16)
			stroll_e = -0.22 - (0.5 + 0.5 * late) * 0.12 * amble
			pump = Vector3(0.16 - fore * 0.36, -0.05, 0.24)
			pump_e = -0.62 - 0.20 * late
		ar[i] = hang.lerp(stroll.lerp(pump, rn), g)
		ar[i].z += sg * breath * 0.010
		el[i] = Vector3(lerpf(-0.24 if i == 0 else (HOLD_E if blade else -0.30), lerpf(stroll_e, pump_e, rn), g), 0.0, 0.0)

	# standing: weight on one leg, hips and shoulders tilted against each other, head drifting
	hp += Vector3(sh * 0.020, -0.0035 - absf(sh) * 0.0025, 0.0) * idle
	hr += Vector3(0.0, sh * 0.05, sh * 0.026) * idle
	tr += Vector3(0.0, -sh * 0.045 + drift * 0.03, -sh * 0.045) * idle
	hd += Vector3(_look_y.x + sin(time * 0.8) * 0.015, _look_x.x, sh * 0.022) * idle
	tr.y += _look_x.x * 0.18 * idle
	eye += Vector3((_look_goal.x - _look_x.x) * 0.28, -(_look_goal.y - _look_y.x) * 0.3, 0.0) * idle
	# turning: lean into it and look where she is going
	var bank: float = clampf(_turn * 0.040, -0.22, 0.22) * g * lerpf(0.4, 1.0, rn)
	hr.z -= bank
	hp.x += bank * 0.35
	tr.z -= bank * 0.45
	hd.z += bank * 0.9
	hd.y += clampf(_turn * 0.06, -0.35, 0.35) * (0.3 + 0.7 * g)
	# worn out: slumped, head low, shoulders heaving
	if _tired > 0.01:
		var tw: float = _tired * (1.0 - air)
		tr.x += (0.24 + breath * 0.014) * tw * (1.0 - 0.5 * g)
		hd.x += 0.20 * tw * (1.0 - 0.5 * g)
		hp += Vector3(0.0, -0.022, -0.02) * tw * idle
		sw.x += 0.80 * tw * idle
		for i in 2:
			ar[i].x -= 0.07 * tw * idle
			el[i].x += 0.08 * tw * idle

	# ---- in the air: off one leg with the other knee up, gathered at the top, then the legs reach for the ground
	if air > 0.001:
		var spring: float = (1.0 - _ss(0.02, 0.12, _air_t)) if _hopped and airborne else 0.0
		var top: float = _ss(5.6, 1.2, _air_vy)          # 0 rising .. 1 at the top
		var down: float = _ss(-0.8, -5.0, _air_vy)       # 0 at the top .. 1 dropping
		var long: float = _ss(-7.4, -11.0, _air_vy)      # a long way down: arms and legs paddle
		var flutter: float = sin(time * 13.0) * 0.10 * long
		for i in 2:
			var sg: float = 1.0 if i == 0 else -1.0
			var lead: bool = i == _lead
			var a_lg: float = lerpf(lerpf(-1.28, -1.12, top), -0.46, down) if lead else lerpf(lerpf(0.46, -0.34, top), -0.08, down)
			var a_kn: float = lerpf(lerpf(1.50, 1.66, top), 0.34, down) if lead else lerpf(lerpf(0.22, 1.42, top), 0.40, down)
			if not lead:
				a_lg = lerpf(a_lg, 0.30, spring)
				a_kn = lerpf(a_kn, 0.02, spring)
			lg[i] = lerpf(lg[i], a_lg + flutter * sg, air)
			kn[i] = lerpf(kn[i], a_kn + absf(flutter), air)
			toes[i] = lerpf(lerpf(0.55, 0.42, top), 0.10, down) * air * (1.0 - acro)
			# the arm across from the rising knee is thrown up in front, the other opens; both spread as she comes over
			var up_a := Vector3(-1.75, -sg * 0.10, sg * 0.36) if not lead else Vector3(0.10, 0.0, sg * 0.62)
			var a_ar: Vector3 = up_a.lerp(Vector3(-0.42, 0.0, sg * 1.12), top).lerp(Vector3(-0.38 + flutter * sg, 0.0, sg * (0.86 + 0.35 * long)), down)
			var a_el: float = lerpf(lerpf(-0.80, -0.62, top), -0.72, down)
			if i == 0 and shield:         # the shield never comes up across her face
				a_ar = Vector3(maxf(a_ar.x, -0.95), 0.0, minf(a_ar.z, 0.66))
				a_el = lerpf(-0.95, -0.80, down)
			elif i == 1 and blade:        # and the blade stays up, clear of her
				a_ar.x = clampf(a_ar.x, -0.45, 0.10)
				a_el = -1.15
			ar[i] = ar[i].lerp(a_ar, air)
			el[i] = el[i].lerp(Vector3(a_el, 0, 0), air)
		var own: float = air * (1.0 - acro)      # (a hop or a flip brings its own back and hips)
		tr += Vector3(lerpf(lerpf(-0.05, 0.20, top), 0.12, down), (0.16 if _lead == 0 else -0.16) * (1.0 - top), 0.0) * own
		hr.x += lerpf(0.02, 0.06, top) * own
		hd.x += lerpf(lerpf(-0.12, -0.10, top), 0.10, down) * own
		var fall: float = _ss(2.5, -3.0, vel_y)
		tr.x += lerpf(-0.10, 0.10, fall) * (air - own)
		hd.x += lerpf(-0.10, 0.14, fall) * (air - own)
		if _hopped and airborne:
			hp.y -= 0.13 * sin(clampf(_air_t / 0.13, 0.0, 1.0) * PI) * (1.0 - acro)      # she comes up out of a crouch; the jump itself does not wait
		sw.x = lerpf(sw.x, lerpf(0.20, 0.8, acro), air)

	# ---- landing squash, push-off stretch
	hp.y -= maxf(sq, -0.10) * 0.62 * (1.0 - air)
	hp.z -= maxf(sq, 0.0) * 0.16 * (1.0 - air) * (1.0 - go)
	tr.x += sq * 0.62
	hd.x -= sq * 0.22
	for i in 2:
		var sg: float = 1.0 if i == 0 else -1.0
		ar[i].z += sg * maxf(sq, 0.0) * 0.55
		ar[i].x -= maxf(sq, 0.0) * 0.25
		el[i].x -= maxf(sq, 0.0) * 0.5
		lg[i] -= maxf(sq, 0.0) * 0.55 * (1.0 - air)
		kn[i] += maxf(sq, 0.0) * 1.1 * (1.0 - air)

	# ---- gliding on wings of flame
	_gl.step(glide, 75.0, 10.5, delta)
	if glide > 0.5 and not _gl_on:
		_gl_on = true
		_gl_t = 0.0
	elif glide < 0.5 and _gl_on:
		_gl_on = false
		if _gl_t > 0.25:
			_flare_t = 0.0
	_gl_t += delta
	_flare_t += delta
	var gw: float = clampf(_gl.x, 0.0, 1.25)
	var gp: float = minf(gw, 1.0)
	var fl: float = sin(clampf(_flare_t / 0.38, 0.0, 1.0) * PI)       # flaring the wings to land
	if gp > 0.01 or fl > 0.01:
		var beat: float = sin(time * 4.2)
		for i in 2:
			var sg: float = 1.0 if i == 0 else -1.0
			# arms out and trailing; the shield is held before her, clear of the wing behind it (swept back, the feathers came through it)
			var held: bool = i == 0 and shield
			ar[i] = ar[i].lerp(Vector3((-0.42 if held else 0.22) + beat * 0.04, 0.0, sg * ((0.42 if held else 0.86) - beat * 0.05)), gp)
			el[i] = el[i].lerp(Vector3((-0.60 if held else -0.22) - beat * 0.05, 0, 0), gp)
			lg[i] = lerpf(lg[i], 0.40 + sg * 0.11 + sin(time * 2.6 + i * 2.2) * 0.05, gp)
			kn[i] = lerpf(kn[i], 0.30 + sg * 0.08 + sin(time * 2.6 + i * 2.2 + 1.0) * 0.07, gp)
			# flare: arms sweep forward, legs swing down under her
			ar[i].x -= 1.0 * fl
			lg[i] -= 0.75 * fl * air
			kn[i] += 0.35 * fl * air
		tr.x = lerpf(tr.x, 0.50 - beat * 0.03, gp) - 0.50 * fl * air
		hd.x = lerpf(hd.x, -0.38, gp) + 0.25 * fl * air
		hp.y += beat * 0.022 * gp
		hr.z -= clampf(_turn * 0.10, -0.35, 0.35) * gp
		tr.z -= clampf(_turn * 0.06, -0.2, 0.2) * gp
		sw.x = lerpf(sw.x, 1.30, gp)
	var wing_size: float = clampf(maxf(gw, fl * 0.95), 0.0, 1.25)
	# out of the ash she comes with her wings open, and they burn away
	var hatch: float = _ss(0.02, 0.22, _ash_t) * (1.0 - _ss(0.42, 0.88, _ash_t)) if _ash_mode == 2 else 0.0
	wing_size = maxf(wing_size, hatch * (1.0 if _ash_slow == 1.0 else 1.55))
	var burst: float = exp(-_gl_t * 5.5) * cos(_gl_t * 13.0) * gp
	for i in 2:
		var sg: float = 1.0 if i == 0 else -1.0
		var w: Node3D = m.wings[i]
		w.visible = wing_size > 0.02
		w.scale = Vector3.ONE * wing_size
		w.rotation = Vector3(
			0.55 * fl,
			sg * (lerpf(1.25, 0.0, _ss(0.0, 0.9, maxf(gw, hatch))) * (1.0 - fl) - 0.55 * fl),
			sg * (sin(time * 4.2 + 0.6) * 0.11 + burst * 0.55 - 0.25 * fl + hatch * 0.35))

	# ---- pushing: all her weight behind both hands, low, leaning in, driving off the back foot
	if push_w > 0.01:
		var pw: float = _ss(0.0, 1.0, push_w)
		var heave: float = sin(phase * 2.0) * 0.035 * go
		tr.x = lerpf(tr.x, 0.60 + heave, pw)
		tr.y *= 1.0 - 0.7 * pw
		hd.x = lerpf(hd.x, -0.40, pw)
		hp += Vector3(0.0, -0.12 + heave * 0.4, -0.10) * pw
		for i in 2:
			var sgp: float = 1.0 if i == 0 else -1.0
			ar[i] = ar[i].lerp(Vector3(-1.95 - heave, sgp * -0.08, sgp * 0.10), pw)
			el[i] = el[i].lerp(Vector3(-0.28 + heave * 2.0, 0, 0), pw)
			kn[i] += 0.28 * pw
			lg[i] -= 0.10 * pw
	# ---- guard: braced behind the shield, weight low, left foot forward
	if guard_w > 0.01:
		var rc: float = _recoil.x
		tr += Vector3(0.14 - rc * 0.26, -0.10 + rc * 0.06, 0.0) * guard_w
		hr.y -= 0.12 * guard_w
		hd += Vector3(-0.06 + maxf(rc, 0.0) * 0.20, 0.20, 0.0) * guard_w
		hp += Vector3(0.0, -0.055 - maxf(rc, 0.0) * 0.03, -rc * 0.10) * guard_w
		st[0] += Vector3(0.035, 0.0, 0.15) * guard_w
		st[1] += Vector3(-0.05, 0.0, -0.14) * guard_w
		for i in 2:
			kn[i] += 0.22 * guard_w
			lg[i] -= 0.12 * guard_w
		# sword held ready beside her
		var ready: float = guard_w * (1.0 - _atk_w)
		ar[1] = ar[1].lerp(Vector3(0.20 + rc * 0.25, -0.85, -0.05 - maxf(rc, 0.0) * 0.3), ready)
		el[1] = el[1].lerp(Vector3(-1.40, 0, 0), ready)
		sw.x = lerpf(sw.x, 0.25, ready)

	# ---- one-shot and held actions (interaction, finds, fidgets)
	if _act != "":
		var holding: bool = _act_hold >= 0.0 and not _act_released and not _act_cancel
		if _act in ["item", "read", "talk", "flicktalk", "chest", "use"] and (speed > 0.6 or attack >= 0.0):
			_act_cancel = true
		_act_t += delta
		if holding and _act_t > _act_hold:
			_act_t = _act_hold
		if _act == "jump_attack" and holding:
			# never left frozen with the sword up: if nobody calls the landing, lower it after a moment
			_act_ground = 0.0 if airborne else _act_ground + delta
			if _act_ground > 0.4:
				_act_released = true
		if _act == "chest" and _queued != "" and _act_t >= _act_len - 0.30:
			var nxt: String = _queued
			_queued = ""
			_act = "chest_done"
			_start_act(nxt)
		_act_flew = _act_flew or airborne
		if _act_flew and not airborne and _act.begins_with("hop") and _act_t > 0.54 and speed > 0.5:
			_act_cancel = true        # she walks on out of the landing
		var want: float = 0.0 if (_act_cancel or _act_t > _act_len - _act_out) else 1.0
		_act_w = move_toward(_act_w, want, delta / (_act_fade if want > 0.5 else _act_out))
		var pose: Dictionary = _sample(_act_keys, minf(_act_t, _act_len))
		if _act_from_w > 0.0:
			_act_from_w = maxf(0.0, _act_from_w - delta / _act_blend)
			pose = _mix(_act_from, pose, _ss(0.0, 1.0, 1.0 - _act_from_w))
		_act_last = pose
		if air > 0.001 and _act in ACRO and pose.has("hp"):
			# the lift is only for a move played on the ground: in a real jump the controller supplies it
			var lifted: Vector3 = pose["hp"]
			if lifted.y > 0.0:
				pose = pose.duplicate()
				pose["hp"] = Vector3(lifted.x, lifted.y * (1.0 - air), lifted.z)
		var aw: float = _ss(0.0, 1.0, _act_w)
		# her own glances stay out of the way of a posed head
		hd -= Vector3(_look_y.x, _look_x.x, 0.0) * idle * aw * 0.8
		_apply(pose, aw)
		if _act == "talk":
			hd.x += sin(time * 2.4) * 0.03 * aw
		if _act == "stretch":
			hp.y += sin(time * 23.0) * 0.0015 * aw * _ss(1.2, 2.0, _act_t) * (1.0 - _ss(2.1, 2.5, _act_t))
		if (_act_cancel and _act_w <= 0.0) or _act_t >= _act_len:
			_act = ""
			_act_w = 0.0
			_act_last = {}
			_idle_t = 0.0
	# the backflip: one full turn backward about her hips
	if _flip_t >= 0.0:
		_flip_t += delta
		var fu: float = clampf((_flip_t - FLIP_FROM) / (FLIP_TO - FLIP_FROM), 0.0, 1.0)
		hr.x -= TAU * fu * fu * (3.0 - 2.0 * fu)
		if fu >= 1.0:
			_flip_t = -1.0
	var hand_busy: bool = hug > 0.5 or ride_w > 0.3 or swim_w > 0.3 or (not _act_cancel and (push_w > 0.3 or _act in ["chest", "whistle", "drink", "ledge", "haul", "collapse", "sleep", "wake"] or (_act == "item" and not (m.held_item in ["emberblade", "wingshield"]))))
	m.flask.visible = _act == "drink" and not _act_cancel and _act_t > 0.10 and _act_t < 1.10
	_stow = move_toward(_stow, 1.0 if hand_busy else 0.0, delta / 0.10)
	var show_prop: bool = _act == "item" and _act_t > 0.3 and not _act_cancel and not (m.held_item in ["emberblade", "wand", "wingshield"])
	_prop_w = move_toward(_prop_w, 1.0 if show_prop else 0.0, delta * 5.0)
	var plume: bool = m.held_item == "phoenix_plume"
	var own: bool = m.held_item in ["egg", "tide_pearl"]
	if show_prop and own:
		_own_prop(m.held_item)
	if _prop_own != null:
		_prop_own.visible = _prop_w > 0.01 and own
		_prop_own.position = Vector3(0.0, -0.345, 0.012)
		_prop_own.rotation = Vector3(PI, time * 0.8, 0.0)
		_prop_own.scale = Vector3.ONE * _prop_w
	_prop_gem.visible = _prop_w > 0.01 and not plume and not own
	_prop_plume.visible = _prop_w > 0.01 and plume
	if _prop_w > 0.01:
		var bob: float = sin(time * 3.0) * 0.008
		_prop_gem.position = Vector3(0.0, -0.42 + bob, 0.012)
		_prop_gem.rotation = Vector3(PI, time * 2.2, 0.0)
		_prop_gem.scale = Vector3(0.075, 0.085, 0.075) * _prop_w
		_prop_plume.position = Vector3(0.0, -0.31, 0.012)
		_prop_plume.rotation = Vector3(0.0, sin(time * 1.7) * 0.4, 0.0)
		_prop_plume.scale = Vector3.ONE * _prop_w

	# ---- the Sunstone Wand
	if m.cast >= 0.0 and _prev_cast < 0.0 and not _wand_fired and _wand != 2 and _wand != 3:
		_wand_start(2)                # older callers only set `cast`
	_prev_cast = m.cast
	_wand_fired = false
	var wand_ok: bool = m._has_wand
	if attack >= 0.0 and _wand != 0:
		_wand = 0                     # a sword swing takes her hand back at once
	if _wand == 0 and m.charge > 0.0 and wand_ok:
		_wand_start(1)
	if _wand == 4 and m.charge > 0.0 and wand_ok:
		_wand_start(1)
		_wand_t = 0.16
	var wand_hold: bool = (_act == "item" and m.held_item == "wand" and not _act_cancel)
	if _wand != 0:
		_wand_t += delta
		var w_len: float = float((_wand_keys[_wand_keys.size() - 1] as Array)[0])
		if _wand == 1:
			_wand_t = minf(_wand_t, w_len)
			if m.charge <= 0.0 and _wand_t > 0.05:
				_wand_start(4)        # let go without casting: put it away
				_wand_keys = [[0.0, {}], [0.14, _wand_keys_for(2)[5][1]], [0.32, {"a1": V(0.2, -0.2, -0.15), "e1": V(-0.6), "wd": V(0.3)}]]
				_fill(_wand_keys, true, true)
		elif _wand_t >= w_len:
			_wand = 0
		elif (_wand == 2 or _wand == 3) and m.charge > 0.0 and _wand_t > w_len - 0.36:
			_wand_start(1)            # casting again straight away: no need to put it away
			_wand_t = 0.16
	var w_want: float = 1.0 if _wand != 0 else 0.0
	_wand_w = move_toward(_wand_w, w_want, delta / (0.05 if w_want > 0.5 else 0.16))
	var in_hand: bool = wand_hold
	if _wand == 1:
		in_hand = _wand_t > 0.10
	elif _wand == 2:
		in_hand = _wand_t < 0.62
	elif _wand == 3:
		in_hand = _wand_t < 1.08
	elif _wand == 4:
		in_hand = _wand_t < 0.14
	_wand_in = move_toward(_wand_in, 1.0 if in_hand else 0.0, delta / 0.055)
	var glow: float = 0.0
	if _wand != 0 and _wand_w > 0.0:
		var wp: Dictionary = _sample(_wand_keys, _wand_t)
		if not _wand_from.is_empty():
			var bt: float = 0.05 if _wand == 2 else 0.10
			if _wand_t < bt:
				wp = _mix(_wand_from, wp, _ss(0.0, bt, _wand_t))
		_wand_last = wp
		_apply(wp, _ss(0.0, 1.0, _wand_w))
		if _wand == 1:
			var full: float = _ss(0.30, 0.50, m.charge)
			glow = pow(clampf((m.charge - 0.12) / 0.38, 0.0, 1.0), 1.6) * (1.0 + 0.25 * sin(time * 26.0) * full)
			# the fire fights her once it is gathered
			ar[1] += Vector3(sin(time * 41.0), 0.0, sin(time * 33.0)) * 0.014 * full
			tr.y += sin(time * 37.0) * 0.006 * full
			hp.y -= 0.015 * full
		elif _wand == 2:
			glow = 1.3 * (1.0 - _ss(0.05, 0.3, _wand_t))
		elif _wand == 3:
			glow = lerpf(1.2, 2.6, _ss(0.0, 0.19, _wand_t)) * (1.0 - _ss(0.22, 0.6, _wand_t))
	if wand_hold:
		wd = V(1.52)
		glow = 0.8 + 0.2 * sin(time * 5.0)
	_glow_v = lerpf(_glow_v, glow, 1.0 - exp(-30.0 * delta))
	_glow.visible = _glow_v > 0.02
	_glow.scale = Vector3.ONE * (0.03 + 0.055 * _glow_v)

	# ---- the Emberblade
	if attack >= 0.0:
		if _atk_on and attack < _atk_p - 0.3:      # one cut has run straight into the next
			_atk_on = false
			_atk_end = time
		if not _atk_on:
			_atk_on = true
			_bounced = false
			_atk_combo = (_atk_combo + 1) % 3 if time - _atk_end < CHAIN else 0
			_atk_keys = _attack_keys(_atk_combo)
			_atk_from = _atk_last if _atk_w > 0.3 else {}
		_atk_p = attack
		_atk_w = move_toward(_atk_w, 1.0, delta / 0.05)
	else:
		if _atk_on:
			_atk_on = false
			_atk_end = time
		_atk_p = maxf(0.16, _atk_p - delta / 0.20) if _bounced else _atk_p + delta / 0.42      # (off stone, the blade is thrown back the way it came)
		_atk_w = move_toward(_atk_w, 0.0, delta / 0.30)
	var strike: float = _ss(0.0, 1.0, _act_w) if (_act == "jump_attack" or _act == "jump_attack_land") else 0.0
	if _atk_w > 0.0 and not _atk_keys.is_empty():
		var ap: Dictionary = _sample(_atk_keys, minf(_atk_p, 1.0))
		if not _atk_from.is_empty() and _atk_p < 0.16:
			ap = _mix(_atk_from, ap, _ss(0.0, 0.16, _atk_p))
		_atk_last = ap
		# the jump strike is a swing of its own: the three-cut chain stays out of its way
		_cut_w = _ss(0.0, 1.0, _atk_w) * (1.0 - strike)
		_apply(ap, _cut_w)
	else:
		_cut_w = 0.0

	# ---- riding: seated on the saddle, knees over the mount's neck, hands on the reins
	var rw: float = _ss(0.0, 1.0, ride_w)
	var ride_knee: float = 0.0
	if rw > 0.001:
		var mv: float = clampf(ride_speed * 2.0, 0.0, 1.0)
		var rs: float = clampf(ride_speed, 0.0, 1.5)
		var gal: float = clampf(ride_gallop, 0.0, 1.0)
		# she rises and settles with the stride, a beat behind the saddle
		var post: float = _ride_post.step(sin(ride_phase * 2.0 - 0.9) * mv * (0.5 + 0.5 * rs), 140.0, 14.0, delta)
		var sway: float = _ride_sway.step(sin(ride_phase - 0.6) * mv, 90.0, 12.0, delta)
		var rest: float = 1.0 - mv
		var snap: float = clampf(ride_snap, -1.0, 1.0)
		hp = hp.lerp(Vector3(sway * 0.008, post * 0.014 + gal * 0.012 - maxf(sq, 0.0) * 0.03, -gal * 0.03), rw)
		hr = hr.lerp(Vector3(-0.10 + gal * 0.10, 0.0, -sway * 0.03), rw)
		tr = tr.lerp(Vector3(0.17 + rs * 0.07 + gal * 0.30 + _lean.x * 0.5 - post * 0.035 + breath * 0.010 + maxf(sq, 0.0) * 0.4,
			sway * 0.05 + ride_turn * 0.16 + snap * 0.50 + _look_x.x * 0.12 * rest,
			sway * 0.045 + ride_lean * 0.55), rw)
		hd = hd.lerp(Vector3(-0.10 - rs * 0.04 - gal * 0.22 + post * 0.03 + _look_y.x * rest,
			ride_turn * 0.34 + snap * 0.62 + _look_x.x * 0.8 * rest - sway * 0.03,
			-ride_lean * 0.75 - sway * 0.03), rw)
		eye = eye.lerp(Vector3(ride_turn * 0.08 + snap * 0.10, 0.0, 0.0), rw)
		for i in 2:
			var sg: float = 1.0 if i == 0 else -1.0
			lg[i] = lerpf(lg[i], -1.30 - gal * 0.10 + post * 0.02 + sg * 0.012, rw)
			kn[i] = lerpf(kn[i], 1.40 + gal * 0.22 + sway * sg * 0.03 + maxf(sq, 0.0) * 0.2, rw)
			# a fallback for the arms; the rein IK below takes over when the mount says where the reins are
			ar[i] = ar[i].lerp(Vector3(-0.62, 0.0, sg * 0.10), rw)
			el[i] = el[i].lerp(Vector3(-1.15, 0.0, 0.0), rw)
		sw = sw.lerp(Vector3(1.0, 0.0, 0.0), rw)
		ride_knee = 0.50 - gal * 0.06

	# ---- swimming: under way a head-up crawl, one arm after the other, with the legs kicking; when she stays put
	# she treads water, hands sculling and legs pedalling round one after the other
	var wet: float = _ss(0.0, 1.0, swim_w)
	var frog: float = 0.0
	if wet > 0.001:
		_swim_ph = fposmod(_swim_ph + delta * lerpf(0.50, 0.72, swim_go), 1.0)
		var go: float = _ss(0.15, 0.7, swim_go)
		# her body rolls toward the arm that pulls, so the other shoulder comes up out of the water with its arm
		var roll: float = sin(TAU * (_swim_ph - 0.22)) * 0.30
		var scull: float = sin(time * 3.6)
		for i in 2:
			var sg: float = 1.0 if i == 0 else -1.0
			var stroke: Vector4 = _crawl_arm(fposmod(_swim_ph + (0.0 if i == 0 else 0.5), 1.0))
			# (the pull and the recovery are one turn of the shoulder: arm.x goes on round past the hip and over)
			var crawl_a := Vector3(stroke.x, 0.0, sg * stroke.y)
			var tread_a := Vector3(-0.50 + scull * sg * 0.10, sg * scull * 0.45, sg * 0.80)
			ar[i] = ar[i].lerp(_wrap_near(tread_a.lerp(crawl_a, go) if go < 0.999 else crawl_a, ar[i]), wet)
			el[i] = el[i].lerp(Vector3(lerpf(-0.75 - scull * sg * 0.20, stroke.z, go), stroke.w * sg * go, 0.0), wet)
			# legs: a quick flutter from the hip under way (six beats to a stroke), a slow pedalling round when she stays put
			var kick: float = TAU * 3.0 * _swim_ph + (0.0 if i == 0 else PI)
			var pedal: float = time * 3.4 + (0.0 if i == 0 else PI)
			var f_thigh: float = 0.10 + sin(kick) * 0.30
			var f_knee: float = 0.22 + (0.5 + 0.5 * sin(kick + 1.3)) * 0.42
			var t_thigh: float = -0.62 + sin(pedal) * 0.42
			var t_knee: float = 1.05 - cos(pedal) * 0.55
			lg[i] = lerpf(lg[i], lerpf(t_thigh, f_thigh, go), wet)
			kn[i] = lerpf(kn[i], lerpf(t_knee, f_knee, go), wet)
		frog = lerpf(0.30, 0.04, go)
		hp = hp.lerp(Vector3(0.0, sin(time * 1.7) * 0.025 * (1.0 - go), 0.0), wet)
		hr = hr.lerp(Vector3(0.0, roll * 0.55 * go, 0.0), wet)
		tr = tr.lerp(Vector3(lerpf(0.05, -0.32, go), roll * 0.45 * go, 0.0), wet)
		# the head stays up and looks ahead, whatever her shoulders do
		hd = hd.lerp(Vector3(lerpf(-0.06, -0.62, go), _look_x.x * 0.6 * (1.0 - go) - roll * go, 0.0), wet)

	# ---- struck: the body is thrown away from the blow, arms flung wide
	var fx: float = _flinch_x.x
	var fz: float = _flinch_z.x
	var fm: float = minf(sqrt(fx * fx + fz * fz), 1.2)
	if fm > 0.003:
		tr.x += fz * 0.55
		tr.z -= fx * 0.55
		tr.y += fx * 0.30
		hr.z -= fx * 0.18
		hr.x += fz * 0.12
		hd.x -= fz * 0.40          # the head is left behind for a moment
		hd.z += fx * 0.35
		hp += Vector3(fx, -fm * 0.25, fz) * 0.07 * (1.0 - air)
		for i in 2:
			var sg: float = 1.0 if i == 0 else -1.0
			ar[i].z += sg * fm * (0.75 if i == 1 or not shield else 0.35)
			ar[i].x += fz * 0.6 - fm * 0.25
			el[i].x -= fm * 0.55
			kn[i] += fm * 0.35
			lg[i] -= fm * 0.2 + fz * sg * 0.25
		sw.x = lerpf(sw.x, 0.5, minf(fm, 1.0))

	# ---- ash form: curl up and scatter; burst back into shape
	var ash_s: float = 1.0
	if _ash_mode == 1:
		_ash_t += delta
		var k: float = _ss(0.0, 0.14, _ash_t)
		ash_s = 1.0 - 0.85 * k * k
		_ash_scale.x = ash_s
		_ash_scale.v = 0.0
		_tuck(k)
		hr.y += k * k * 2.2
		if _ash_t > 1.0:
			_ash_mode = 0
	elif _ash_mode == 2:
		_ash_t += delta / _ash_slow
		ash_s = _ash_scale.step(1.0, 210.0, 15.0, delta) if _ash_slow == 1.0 else 1.0
		var k2: float = 1.0 - _ss(0.0, 0.20, _ash_t)
		_tuck(k2)
		hr.y -= k2 * k2 * 2.2 / _ash_slow
		var open: float = sin(clampf(_ash_t / 0.55, 0.0, 1.0) * PI) * _ss(0.05, 0.2, _ash_t)
		tr.x -= 0.24 * open
		hd.x -= 0.26 * open
		hp.y += 0.05 * open * (_ash_slow - 1.0)
		for i in 2:
			var sg: float = 1.0 if i == 0 else -1.0
			ar[i] = ar[i].lerp(Vector3(0.10 if i == 0 else -0.25, 0.0, sg * (0.60 if (i == 0 and shield) else 0.90)).lerp(Vector3(0.25, 0.0, sg * (1.0 if (i == 0 and shield) else 1.75)), clampf(_ash_slow - 1.0, 0.0, 1.0)), open)
			el[i] = el[i].lerp(Vector3(-0.65, 0, 0), open)
		if _ash_t > 0.9:
			_ash_mode = 0
			_ash_scale.x = 1.0

	# ---- write the pose
	m.hips.position = Vector3(0, EmberModel.HIP_Y, 0) + hp
	m.hips.rotation = hr
	m.hips.scale = Vector3.ONE * maxf(ash_s, 0.02)
	m.torso.rotation = tr
	m.torso.position = Vector3(0.0, breath * 0.0022, 0.0)
	m.torso.scale = Vector3(1.0 + breath * 0.005, 1.0, 1.0 + breath * 0.011)
	m.head.rotation = hd
	for i in 2:
		var sg: float = 1.0 if i == 0 else -1.0
		# (an arm put up over her head takes the shoulder up with it, and draws her side out under it; without that the
		# shoulder stood out below the sleeve like a second elbow)
		var shrug: float = _ss(0.0, 0.85, (Basis.from_euler(ar[i]) * Vector3.DOWN).y)
		m.arms[i].position = Vector3(sg * EmberModel.SHOULDER.x, EmberModel.SHOULDER.y + breath * 0.0035 + maxf(sq, 0.0) * 0.01 + shrug * 0.012, 0.0)
		m.flanks[i].visible = shrug > 0.02
		m.flanks[i].position = Vector3(sg * -0.055, -0.02, 0.0) * (1.0 - shrug)
		m.arms[i].rotation = ar[i]
		# all three axes every frame: the guard IK writes a full orientation here and must not linger
		m.elbows[i].rotation = el[i]

	# ---- plant the feet
	# (her feet are on the ground the moment she is, whatever the rest of her is still doing)
	var down_now: bool = not airborne and _loose > 0.0
	_loose = air if airborne else 0.0
	if _act.begins_with("hop") and _act_flew and not airborne:
		fkw = 0.0
	var ik_goal: float = (1.0 - _loose) * (1.0 if ash_s > 0.98 else 0.0) * (1.0 - rw) * (1.0 - wet) * (1.0 - clampf(fkw, 0.0, 1.0))
	_ik_w = ik_goal
	var hx: Transform3D = _hips_xf()
	var hip_angles := Vector2.ZERO
	var heading: float = _step * g                 # the way her feet point and travel, from the way she faces
	var aside := Vector3(cos(heading), 0.0, -sin(heading))
	for i in 2:
		var sg: float = 1.0 if i == 0 else -1.0
		var goal: Vector3 = _rest_foot[i] + st[i]
		if _ik_w < 0.03:
			# airborne: remember where the foot is, so it steps to its place from there
			var f: Vector3 = _fk_foot(i, hx)
			_foot[i] = Vector3(f.x, 0.0, f.z)
			_foot_lift[i] = 0.0
		else:
			var prev: Vector3 = _foot[i]
			_foot[i] = prev.lerp(goal, 1.0 - exp(-13.0 * delta))
			var v: float = prev.distance_to(_foot[i]) / dt
			_foot_lift[i] = lerpf(_foot_lift[i], clampf((v - 0.15) * 0.07, 0.0, 0.050), 1.0 - exp(-22.0 * delta))
		if airborne:
			_flown[i] = _fk_foot(i, hx)
		var fk_leg: float = lg[i]
		var fk_knee: float = kn[i]
		var knee_z: float = sg * LEG_ROLL + splay[i]
		var turn_out: float = 0.0          # the foot turns at the ankle: at a bent knee it would swing the whole shin
		var ankle_x: float = toes[i]
		if _ik_w > 0.0:
			var at: Vector3 = _foot[i] + Vector3(0, _foot_lift[i] + st[i].y, 0)
			var pitch: float = 0.0
			if stride > 0.002:
				# walking: the foot is where the stride has it, close to the line she walks on
				var sp: Vector3 = _stride_at(fposmod(u0 + (0.0 if i == 0 else 0.5), 1.0), _pace)
				var pad: Vector3 = aside * (_rest_foot[i].x * lerpf(0.80, 0.58, rn)) + Vector3(sin(heading), 0.0, cos(heading)) * sp.x + Vector3(0.0, sp.y, 0.0)
				at = at.lerp(pad, stride)
				pitch = sp.z * stride
				_foot[i] = _foot[i].lerp(Vector3(pad.x, 0.0, pad.z), stride)       # it stops from where it was
				_foot_lift[i] = lerpf(_foot_lift[i], minf(pad.y, 0.12), stride)
			if down_now:
				if stride <= 0.002:
					_foot[i] = goal
					at = goal
				_drift[i] = (_flown[i] - at).limit_length(0.5)
			_drift[i] *= exp(-20.0 * delta)
			at += _drift[i] * (1.0 - _loose)
			at.y = maxf(at.y, 0.0)
			var sol: Array[float] = _place_foot(i, at, pitch, heading, hx)
			ankle_x = lerpf(ankle_x, sol[3], _ik_w)
			fk_leg = lerpf(fk_leg, sol[0], _ik_w)
			fk_knee = lerpf(fk_knee, sol[1], _ik_w)
			knee_z = lerpf(knee_z, sol[2], _ik_w)
			if stride > 0.002 and rn > 0.0:
				var su: float = (fposmod(u0 + (0.0 if i == 0 else 0.5), 1.0) - duty) / (1.0 - duty)
				var by_joint: float = _ss(0.0, 0.16, su) * (1.0 - _ss(0.80, 1.0, su)) * rn * stride * _ik_w * (1.0 - guard_w)
				if by_joint > 0.0:
					fk_leg = lerpf(fk_leg, -_curve(RUN_THIGH, su) - hr.x, by_joint)
					fk_knee = lerpf(fk_knee, _curve(RUN_KNEE, su), by_joint)
					ankle_x = lerpf(ankle_x, _curve(RUN_ANKLE, su), by_joint)
			turn_out = -clampf(hr.y - heading, -0.7, 0.7) * _ik_w
		if _act == "wake" and _ik_w < 1.0:
			knee_z = _off_ground(i, fk_leg, fk_knee, knee_z, hx)
		if rw > 0.0:
			# astride: the shins splay out round the mount's neck, toes a little up in the stirrups
			knee_z = lerpf(knee_z, sg * ride_knee, rw)
			ankle_x = lerpf(ankle_x, -0.20, rw)
		if wet > 0.0:
			knee_z = lerpf(knee_z, sg * frog, wet)
			ankle_x = lerpf(ankle_x, 0.55, wet)          # toes pointed
		m.legs[i].rotation.x = fk_leg
		m.knees[i].rotation = Vector3(fk_knee, 0.0, knee_z)
		_ankles[i].rotation = Vector3(ankle_x, turn_out, 0.0)
		hip_angles[i] = fk_leg
	m._m_lower.set_shader_parameter("hip_angle", hip_angles)
	(m._m_lower.next_pass as ShaderMaterial).set_shader_parameter("hip_angle", hip_angles)

	# ---- guard arm: the shield goes to a fixed, upright spot in front of her chest and the arm is
	# solved (two-bone IK) to reach it, so it is always centred and never passes through her body.
	m.shield.transform = m._shield_rest
	m._shield_fittings.visible = m.shield.visible
	if guard_w > 0.01:
		var rc: float = _recoil.x
		var gpos: Vector3 = EmberModel.GUARD_POS + Vector3(0.0, maxf(rc, 0.0) * 0.02, -rc * 0.075)
		var shoulder: Vector3 = m.arms[0].position
		var wrist: Vector3 = gpos + Vector3(-(EmberModel.FOREARM - EmberModel.SHIELD_MOUNT.y), 0.0, -EmberModel.SHIELD_MOUNT.x)
		var to: Vector3 = wrist - shoulder
		var d: float = minf(to.length(), EmberModel.UPPER_ARM + EmberModel.FOREARM - 0.01)
		var dir: Vector3 = to.normalized()
		var along: float = (EmberModel.UPPER_ARM * EmberModel.UPPER_ARM - EmberModel.FOREARM * EmberModel.FOREARM + d * d) / (2.0 * d)
		var out: float = sqrt(maxf(0.0, EmberModel.UPPER_ARM * EmberModel.UPPER_ARM - along * along))
		# the elbow goes where it must for the forearm to run level across the back of the shield
		var pole: Vector3 = gpos + Vector3(EmberModel.SHIELD_MOUNT.y, -0.04, -EmberModel.SHIELD_MOUNT.x) - shoulder
		pole = (pole - dir * pole.dot(dir)).normalized()
		var elbow_pos: Vector3 = shoulder + dir * along + pole * out
		var upper: Basis = m._aim_basis(elbow_pos - shoulder, Vector3.RIGHT)
		var fore: Basis = m._aim_basis(shoulder + dir * d - elbow_pos, Vector3.BACK)   # knuckles forward, into the shield
		m.arms[0].basis = Basis(m.arms[0].basis.get_rotation_quaternion().slerp(upper.get_rotation_quaternion(), guard_w))
		var fore_local: Basis = upper.inverse() * fore
		m.elbows[0].basis = Basis(m.elbows[0].basis.get_rotation_quaternion().slerp(fore_local.get_rotation_quaternion(), guard_w))
		# shield: blend from riding the forearm to its fixed guard position (given in torso space)
		var held := Transform3D(Basis.from_euler(Vector3(-0.08 - rc * 0.16, 0.10, 0.0)).scaled(Vector3.ONE * 0.80), gpos)
		var in_elbow: Transform3D = (m.arms[0].transform * m.elbows[0].transform).affine_inverse() * held
		m.shield.transform = m._shield_rest.interpolate_with(in_elbow, _ss(0.0, 1.0, guard_w))

	# ---- reins: each fist goes to its rein (two-bone IK from the shoulder), elbows low and close
	if rw > 0.001 and ride_reins.size() == 2 and m.torso.is_inside_tree():
		var torso_inv: Transform3D = m.torso.global_transform.affine_inverse()
		var fore_len: float = -GRIP.y
		for i in 2:
			var sg: float = 1.0 if i == 0 else -1.0
			var shoulder: Vector3 = m.arms[i].position
			var to: Vector3 = torso_inv * ride_reins[i] - shoulder
			var d: float = clampf(to.length(), 0.12, EmberModel.UPPER_ARM + fore_len - 0.012)
			var dir: Vector3 = to.normalized()
			var along: float = (EmberModel.UPPER_ARM * EmberModel.UPPER_ARM - fore_len * fore_len + d * d) / (2.0 * d)
			var out: float = sqrt(maxf(0.0, EmberModel.UPPER_ARM * EmberModel.UPPER_ARM - along * along))
			var pole := Vector3(sg * 0.45, -1.0, -0.55)
			pole = (pole - dir * pole.dot(dir)).normalized()
			var elbow_pos: Vector3 = shoulder + dir * along + pole * out
			var upper: Basis = m._aim_basis(elbow_pos - shoulder, Vector3.RIGHT)
			var fore: Basis = m._aim_basis(shoulder + dir * d - elbow_pos, Vector3(1.0, 0.0, 0.0) + Vector3(0, 0.5, 0) * sg)
			m.arms[i].basis = Basis(m.arms[i].basis.get_rotation_quaternion().slerp(upper.get_rotation_quaternion(), rw))
			m.elbows[i].basis = Basis(m.elbows[i].basis.get_rotation_quaternion().slerp((upper.inverse() * fore).get_rotation_quaternion(), rw))

	_hug(delta)

	# ---- in the saddle, or in the water, the shield is slung on her back, out of the way of the reins
	var bw: float = maxf(rw, wet)
	var slung_w: float = maxf(bw, _ss(0.0, 1.0, _hug_w))
	if slung_w > 0.001 and m.shield.visible:
		var slung := Transform3D(Basis.from_euler(Vector3(0.10, PI, 0.22)).scaled(Vector3.ONE * 0.80), Vector3(0.012, 0.300, -0.155))
		var in_elbow0: Transform3D = (m.arms[0].transform * m.elbows[0].transform).affine_inverse() * slung
		m.shield.transform = m.shield.transform.interpolate_with(in_elbow0, slung_w)
		m._shield_fittings.visible = slung_w < 0.5

	if _act == "wake" or _act == "sleep":
		for i in 2:
			_hand_up(i, hx * m.torso.transform)
	# ---- a cut: the arm goes where the hilt goes (two-bone IK from the shoulder)
	var cut_blade := Vector3.ZERO
	if _cut_w > 0.001:
		var hv: Vector3 = _atk_last["hand"]
		var bv: Vector3 = _atk_last["bld"]
		var chest_xf: Transform3D = hx * Transform3D(Basis.from_euler(tr), Vector3.ZERO)
		var chest_inv: Transform3D = chest_xf.affine_inverse()
		var shoulder: Vector3 = m.arms[1].position
		var to: Vector3 = chest_inv * (Vector3(sin(hv.x) * hv.z, hv.y + hp.y * 0.6, cos(hv.x) * hv.z) + Vector3(hp.x, 0.0, hp.z)) - shoulder
		var fore_len: float = -GRIP.y
		var d: float = clampf(to.length(), 0.16, EmberModel.UPPER_ARM + fore_len - 0.012)
		var dir: Vector3 = to.normalized()
		var along: float = (EmberModel.UPPER_ARM * EmberModel.UPPER_ARM - fore_len * fore_len + d * d) / (2.0 * d)
		var out: float = sqrt(maxf(0.0, EmberModel.UPPER_ARM * EmberModel.UPPER_ARM - along * along))
		var pole := Vector3(-0.45, -1.0, -0.25)
		pole = (pole - dir * pole.dot(dir)).normalized()
		var elbow_pos: Vector3 = shoulder + dir * along + pole * out
		cut_blade = Vector3(sin(bv.x) * cos(bv.y), sin(bv.y), cos(bv.x) * cos(bv.y))
		var upper: Basis = m._aim_basis(elbow_pos - shoulder, Vector3.RIGHT)
		var fore: Basis = m._aim_basis(shoulder + dir * d - elbow_pos, (chest_inv.basis * cut_blade).cross(dir))
		m.arms[1].basis = Basis(m.arms[1].basis.get_rotation_quaternion().slerp(upper.get_rotation_quaternion(), _cut_w))
		m.elbows[1].basis = Basis(m.elbows[1].basis.get_rotation_quaternion().slerp((upper.inverse() * fore).get_rotation_quaternion(), _cut_w))

	# ---- empty hands close when she runs
	for i in 2:
		if m._hands_loose[i]:
			var shut_hand: bool = rn * g > 0.5
			m._hands_fist[i].visible = shut_hand
			m._hands_open[i].visible = not shut_hand

	# ---- sword in her hand, or hung at her hip while the wand is out (across her back in the saddle)
	var in_w: float = _ss(0.0, 1.0, _wand_in) if wand_ok else 0.0
	# ---- edge alignment: the blade is flat (its edges are the sword's own +-Y, its flats +-X). While
	# she swings, her wrist rolls it about its length so an edge always faces the way the tip is going.
	var swinging: float = strike
	if swinging > 0.001 and m.elbows[1].is_inside_tree():
		var flat := Transform3D(Basis.from_euler(Vector3(sw.x, sw.y, 0.0)), GRIP)
		var held_xf: Transform3D = m.global_transform.affine_inverse() * m.elbows[1].global_transform * flat
		var tip: Vector3 = held_xf * Vector3(0.0, 0.0, 0.80)
		if _tip_ok:
			var bz: Vector3 = held_xf.basis.z.normalized()
			var tv: Vector3 = (tip - _tip_was) / dt
			tv -= bz * tv.dot(bz)
			var fast: float = _ss(0.6, 5.0, tv.length()) * swinging
			if fast > 0.0:
				var want_roll: float = atan2(-tv.dot(held_xf.basis.x.normalized()), tv.dot(held_xf.basis.y.normalized()))
				# either edge will do: take whichever is the smaller turn of the wrist
				_roll += wrapf(want_roll - _roll, -PI * 0.5, PI * 0.5) * (1.0 - exp(-140.0 * fast * delta))
		_tip_was = tip
		_tip_ok = true
	elif _cut_w <= 0.001:
		_tip_ok = false
	if swinging < 0.5:
		# at rest the blade lies as it always did (half a turn round looks the same)
		var home: float = roundf(_roll / PI) * PI
		_roll = lerpf(_roll, home, 1.0 - exp(-9.0 * (1.0 - swinging * 2.0) * delta))
	sw.z += _roll
	var hand_xf := Transform3D(Basis.from_euler(sw), GRIP)
	if _cut_w > 0.001:
		var hand_b: Basis = hx.basis * Basis.from_euler(tr) * m.arms[1].basis * m.elbows[1].basis
		var tip: Vector3 = (hx * Transform3D(Basis.from_euler(tr), Vector3.ZERO) * m.arms[1].transform * m.elbows[1].transform) * GRIP + cut_blade * 0.8
		if _tip_ok:
			var tv: Vector3 = (tip - _tip_was) / dt
			tv -= cut_blade * tv.dot(cut_blade)
			if tv.length() > 0.6:
				_edge = tv.normalized()
		else:
			_edge = Vector3.UP
		_tip_was = tip
		_tip_ok = true
		var ey: Vector3 = (_edge - cut_blade * _edge.dot(cut_blade)).normalized()
		var cut_b: Basis = hand_b.inverse() * Basis(ey.cross(cut_blade), ey, cut_blade)
		if cut_b.y.dot(hand_xf.basis.y) < 0.0:      # either edge will do
			cut_b = Basis(-cut_b.x, -cut_b.y, cut_b.z)
		hand_xf.basis = Basis(hand_xf.basis.get_rotation_quaternion().slerp(cut_b.orthonormalized().get_rotation_quaternion(), _cut_w))
	var stow_w: float = maxf(in_w, _ss(0.0, 1.0, _stow))
	if stow_w > 0.001:
		var zdir: Vector3 = Vector3(-0.07, -0.93, -0.36).normalized()
		var ydir: Vector3 = Vector3(0.0, 0.36, -0.93)
		ydir = (ydir - zdir * ydir.dot(zdir)).normalized()
		var stow := Transform3D(Basis(ydir.cross(zdir), ydir, zdir), Vector3(-0.172, 0.085, -0.045))
		if bw > 0.001:
			var bz: Vector3 = Vector3(0.52, -0.84, -0.10).normalized()
			var by: Vector3 = Vector3(0.0, 0.0, -1.0)
			by = (by - bz * by.dot(bz)).normalized()
			var on_back: Transform3D = Transform3D(Basis.from_euler(tr), Vector3.ZERO) * Transform3D(Basis(by.cross(bz), by, bz), Vector3(-0.150, 0.470, -0.118))
			stow = stow.interpolate_with(on_back, bw)
		var in_elbow1: Transform3D = (m.torso.transform * m.arms[1].transform * m.elbows[1].transform).affine_inverse() * stow
		m.sword.transform = hand_xf.interpolate_with(in_elbow1, stow_w)
	else:
		m.sword.transform = hand_xf
	if bw > 0.001:
		# the blade goes away behind the shield on her back
		m.sword.transform = m.sword.transform.scaled_local(Vector3.ONE * maxf(1.0 - bw, 0.001))
	m._wand_hand.rotation = wd
	m._wand_hand.visible = wand_ok and in_w > 0.5
	m._wand_belt.visible = wand_ok and in_w <= 0.5

	_flick(delta, airborne, vel_y, glide, attack, g)

	m._tick_hair(delta)
	# ---- hair: three spring bones of different stiffness hang off the head; each lock follows one
	var lift: float = clampf(-vel_y * 0.04, -0.4, 0.6) * air
	var stir: float = lerpf(0.010, 0.030, m.blaze)      # the slow stir of it when nothing moves
	var stream: float = rw * clampf(ride_speed * 1.15, 0.0, 1.7)      # hair streaming behind her in the saddle
	var swing: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	if m.head.is_inside_tree():
		var head_inv: Basis = m.head.global_basis.inverse()
		var anchor: Vector3 = m.head.global_transform * Vector3(0, 0.05, -0.05)
		for k in 3:
			swing[k] = (head_inv * m._hair_springs[k].step(anchor, delta)).limit_length(0.22) * m.hair_swing()
	var thrown: float = clampf(-hd.x, 0.0, 0.7)       # her head thrown back: it goes on hanging down (it used to swing in through her back and out in front)
	for i in m.hair_back.size():
		var ph: float = float(i) * 1.7
		var sp: Vector3 = swing[i % 3]
		var out: Vector3 = m._hair_back_out[i]
		var d := Vector2(sp.x + stir * sin(time * 1.3 + ph * 0.7) + ride_turn * 0.10 * rw, sp.z - 0.30 * maxf(g, stream) - lift - thrown * 0.95 - stir * sin(time * 1.6 + ph) - stream * 0.05 * sin(time * 9.0 + ph * 2.3))
		d += Vector2(out.x, out.z) * maxf(0.0, sp.y) * 0.7
		m._swing_lock(m.hair_back[i], out, d)
	for i in m.hair_front.size():
		var sp: Vector3 = swing[i % 3] * 0.6
# (they lie before her shoulders: the wind of a run may stir them, but not press them back into her chest)
		m._swing_lock(m.hair_front[i], m._hair_front_out[i], Vector2(sp.x, maxf(sp.z - 0.10 * stream - lift * 0.5 - thrown * 0.18, -0.02 - thrown * 0.18) + 0.09 * g * (1.0 - air) - stir * sin(time * 1.7 + i)))

	m._jiggle(m._m_torso, m.torso, EmberModel.BUST_CENTER, m._bust_springs, EmberModel.BUST_LIMIT, delta)

	# ---- eyes: blinks (sometimes two together) and a gaze that leads the head
	_blink -= delta
	if _blink < -0.13:
		if _blink_again:
			_blink_again = false
			_blink = 0.16
		else:
			_blink = rng.randf_range(1.8, 4.6) * (1.0 - 0.4 * _tired)
			_blink_again = rng.randf() < 0.18
	var shut: float = 1.0 - 0.16 * _tired
	if _lie > 0.0 or _act == "wake":       # asleep; then heavy-eyed, and screwed up while she rubs one
		shut = 0.05 if _act != "wake" or _act_t < 0.45 or (_act_t > 1.05 and _act_t < 1.6) else 0.55 + 0.45 * _ss(1.6, 2.2, _act_t)
	_lid = lerpf(_lid, minf(shut, 0.10) if _blink < 0.0 else shut, 1.0 - exp(-(55.0 if _blink < 0.0 else (26.0 if _act != "wake" else 12.0)) * delta))
	if _act == "sleep":
		_lid = 0.05
	for i in m.eyes.size():
		var e: MeshInstance3D = m.eyes[i]
		e.scale.y = EmberModel.EYE_H * _lid
		var side: float = 1.0 if i == 0 else -1.0
		var mat := e.material_override as ShaderMaterial
		if mat:
			mat.set_shader_parameter("look", Vector2(-0.06 + clampf(eye.x, -0.16, 0.16) * side, 0.04 + clampf(eye.y, -0.12, 0.16)))


## One arm's crawl stroke at u (0..1): (arm pitch, how far out from her side, elbow, the turn of the forearm's fold:
## PI while she pulls, so the forearm hangs down in the water under an arm held out in front). At 0 the arm has just gone in,
## straight out in front of her head; it pulls down under her chest with the elbow high, pushes past the hip, comes out
## and swings forward again out to the side and above the water, elbow first. The pitch goes on round a whole turn.
const CRAWL: Array = [
	[0.00, -2.80, 0.24, -0.15, PI],
	[0.14, -2.45, 0.16, -0.75, PI],
	[0.30, -1.85, 0.04, -1.20, PI],
	[0.45, -0.75, 0.06, -0.60, PI],
	[0.55, 0.20, 0.30, -0.22, 1.2],
	[0.62, 0.75, 0.70, -0.90, 0.0],
	[0.70, 1.35, 1.00, -1.45, 0.0],
	[0.82, 2.25, 1.10, -0.70, 0.0],
	[0.92, 2.90, 0.62, -0.22, 1.6],
]


func _crawl_arm(u: float) -> Vector4:
	var n: int = CRAWL.size()
	var k := 0
	while k < n - 1 and u >= float(CRAWL[k + 1][0]):
		k += 1
	var key := func(j: int) -> Array:
		# the keys go round: one past the last is the first again, a turn further on
		var turns: int = floori(float(j) / n)
		var c: Array = CRAWL[posmod(j, n)]
		return [float(c[0]) + turns, float(c[1]) + TAU * turns, float(c[2]), float(c[3]), float(c[4])]
	var a: Array = key.call(k - 1)
	var b: Array = key.call(k)
	var c2: Array = key.call(k + 1)
	var d: Array = key.call(k + 2)
	var w: float = (u - float(b[0])) / (float(c2[0]) - float(b[0]))
	var out := Vector4.ZERO
	for j in 4:
		out[j] = cubic_interpolate_in_time(float(b[j + 1]), float(c2[j + 1]), float(a[j + 1]), float(d[j + 1]), w,
			float(c2[0]) - float(b[0]), float(a[0]) - float(b[0]), float(d[0]) - float(b[0]))
	out.x = wrapf(out.x, -PI, PI)
	return out


## The same turn of a joint, taken the short way round from `ref`.
static func _wrap_near(v: Vector3, ref: Vector3) -> Vector3:
	return Vector3(ref.x + wrapf(v.x - ref.x, -PI, PI), v.y, v.z)


# ---------------------------------------------------------------- Flick

## Flick rides in her hair, jostled by whatever she does, and hops up when he talks or is startled. When she comes down
## from a jump (or off a ledge) he is shaken off, turns head over tail, and flaps back. While she sleeps he sleeps on the
## ground by her face; when she sits up he flutters up onto her head.
func _flick(delta: float, airborne: bool, vel_y: float, glide: float, attack: float, g: float) -> void:
	m._flick_pop = maxf(0.0, m._flick_pop - delta)
	_hop = maxf(0.0, _hop - delta)
	_fk_land = maxf(0.0, _fk_land - delta)
	var up: float = maxf(sin(clampf(m._flick_pop / 1.6, 0.0, 1.0) * PI), sin(clampf(_hop / 0.5, 0.0, 1.0) * PI) * 0.6)
	var jostle := Vector3.ZERO
	var inside: bool = m.head.is_inside_tree()
	if inside:
		jostle = (m.head.global_basis.inverse() * _flick_spring.step(m.head.global_transform * _flick_rest, delta)).limit_length(0.035)
	var bob: float = sin(clampf(_fk_land / 0.3, 0.0, 1.0) * PI)
	var seat_pos: Vector3 = _flick_rest + Vector3(jostle.x * 0.6, up * 0.10 + absf(sin(time * 9.0)) * 0.03 * up + maxf(jostle.y, -0.01) - 0.012 * g - bob * 0.012, jostle.z * 0.6)
	var seat_rot := Vector3(-jostle.z * 6.0 + bob * 0.35, 0.3 + sin(time * 1.1) * 0.5, jostle.x * 6.0)
	var flap: float = maxf(up, clampf(absf(jostle.y) * 30.0 - 0.3, 0.0, 0.7))
	if not inside:
		m.flick.position = seat_pos
		m.flick.rotation = seat_rot
		m.flick.animate(delta, 0.0, flap)
		m.flick.rest(0.0)
		return
	var seat: Vector3 = m.head.global_transform * _flick_rest
	var moved: bool = _fk_seat != Vector3.INF and seat.distance_to(_fk_seat) > 2.5      # she was put somewhere else
	_fk_seat = seat
	var acting: bool = _act != "" and not _act_cancel
	var asleep: bool = acting and (_act == "sleep" or _act == "wake")
	# he is wanted on her head at once: she is burning to ash or out of it, or in the saddle, or somewhere new
	if _fk_mode == 2 and asleep and _ash_mode == 0 and ride_w <= 0.01:
		pass                           # (put down somewhere to sleep: he sleeps there with her)
	elif moved or _ash_mode != 0 or ride_w > 0.01 or _fk_mode == 2:
		if _fk_mode == 2 and not moved and _ash_mode == 0 and ride_w <= 0.01:
			_fk_lift(seat)             # (woken some other way: he flies up all the same)
		else:
			_fk_mode = 0
			_fk_calm = 1.0

	# ---- when she starts to come down from a jump, or has been falling a moment off an edge, he is shaken off
	_fk_fall = _fk_fall + delta if airborne and vel_y < 0.0 else 0.0
	var apex: bool = airborne and _hopped and vel_y <= 0.0 and _fk_vy > 0.0
	_fk_vy = vel_y if airborne else 0.0
	var free_fall: bool = airborne and glide < 0.5 and swim_w < 0.01 and attack < 0.0 and not (acting and _act in ["ledge", "jump_attack", "jump_attack_land", "hop_left", "hop_right", "backflip", "collapse", "step_up", "haul"])
	if _fk_mode == 0:
		_fk_calm += delta
		if free_fall and _fk_calm > 0.35 and (apex or _fk_fall > FLICK_OFF_FALL):
			_fk_mode = 1
			_fk_tumble = true
			_fk_t = 0.0
			_fk_off = Vector3.ZERO
			# she drops away under him: he is left floating up off her head, and a little behind it
			var back: Vector3 = -m.global_basis.z
			back.y = 0.0
			back = back.normalized() * 0.8 if back.length() > 0.01 else Vector3.ZERO
			_fk_vel = Vector3(0.0, 1.8, 0.0) + back + m.global_basis.x * rng.randf_range(-0.35, 0.35)

	if _fk_mode == 2:
		# ---- asleep on the ground by her face; up on his feet once he has something to say
		if m._flick_pop > 0.0 or (_act == "wake" and acting):
			_fk_awake = 1.0
		if _act == "wake" and acting and _act_t > 0.85:       # she is sitting up: up he goes
			_fk_lift(seat)
		else:
			var nap: float = 1.0 - _fk_awake
			var hopping: float = up * _fk_awake
			var spot: Vector3 = FLICK_NAP + Vector3(0.0, absf(sin(time * 8.0)) * 0.05 * hopping, 0.0)
			var face := Basis(Vector3.UP, -PI * 0.5 + sin(time * 1.3) * 0.25 * _fk_awake)
			var sc: float = m.flick.scale.x
			m.flick.global_transform = m.global_transform * Transform3D(face.scaled(Vector3.ONE * sc), spot)
			m.flick.scale = Vector3.ONE * sc
			m.flick.animate(delta, 0.0, hopping * 0.8)
			m.flick.rest(nap)
			return

	if _fk_mode == 1:
		_fk_t += delta
		# home he comes, quicker if he is wanted (she is talking, in the water, gliding, or he is slow about it)
		var hurry: bool = swim_w > 0.01 or glide > 0.5 or m._flick_pop > 0.0 or acting and _act in ["item", "talk", "read", "flicktalk"] or _fk_t > 1.4
		var drift: float = 0.22 if _fk_tumble else 0.0                # a moment of flailing before he gets his wings going
		var k: float = 0.0 if _fk_t < drift else lerpf(20.0 if _fk_tumble else 4.0, 140.0, _ss(drift, drift + (0.25 if _fk_tumble else 0.45), _fk_t))
		if hurry:
			k = maxf(k, 160.0)
		var damp: float = 2.0 * sqrt(maxf(k, 1.0)) if _fk_t >= drift else 4.0
		var h: float = minf(delta, 0.05) / 3.0
		# (up from the ground he rises beside her first and only then comes in over her head, clear of her shoulder)
		var side: float = 1.0 if _fk_tumble else lerpf(0.12, 1.0, _ss(0.15, 0.55, _fk_t))
		var pull := Vector3(_fk_off.x * side, _fk_off.y, _fk_off.z * side)
		for i in 3:
			_fk_vel += (-pull * k - _fk_vel * damp) * h
			_fk_off += _fk_vel * h
			pull = Vector3(_fk_off.x * side, _fk_off.y, _fk_off.z * side)
		if _fk_tumble:
			_fk_off = _fk_off.limit_length(0.6)
			# above his place and never down into her head, and never through a wall
			_fk_off.y = maxf(_fk_off.y, -0.02)
			_fk_off = _fk_clear(seat, _fk_off)
		if _fk_off.length() < 0.025 and _fk_vel.length() < 1.0 and _fk_t > 0.25 or _fk_t > 2.2:
			_fk_mode = 0
			_fk_calm = 0.0
			_fk_land = 0.3
		else:
			var spin: float = -TAU * _ss(0.02, 0.5, _fk_t) if _fk_tumble else 0.0
			var wobble: float = sin(_fk_t * 17.0) * 0.25 * (1.0 - _ss(0.3, 0.6, _fk_t))
			m.flick.position = seat_pos + m.head.global_basis.inverse() * _fk_off
			m.flick.rotation = seat_rot
			m.flick.rotate_object_local(Vector3.RIGHT, spin)
			m.flick.rotate_object_local(Vector3.BACK, wobble)
			var near: float = _ss(0.02, 0.12, _fk_off.length())
			m.flick.animate(delta, 0.0, maxf(1.0 if _fk_t > 0.06 else 0.4, near))
			m.flick.rest(0.0)
			return

	m.flick.position = seat_pos
	m.flick.rotation = seat_rot
	m.flick.animate(delta, 0.0, flap)
	m.flick.rest(0.0)


## Off the ground by her and up to her head.
func _fk_lift(seat: Vector3) -> void:
	_fk_off = m.flick.global_position - seat
	_fk_mode = 1
	_fk_tumble = false
	_fk_t = 0.0
	_fk_vel = Vector3(0.0, 2.9, 0.0) - m.global_basis.x * 0.5     # up first, and out to the side away from her knees


## The offset pulled back short of anything solid between his place on her head and where it would put him.
func _fk_clear(seat: Vector3, off: Vector3) -> Vector3:
	if off.length() < 0.03:
		return off
	var space: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	if space == null:
		return off
	var dir: Vector3 = off.normalized()
	var q := PhysicsRayQueryParameters3D.create(seat, seat + off + dir * 0.08, 1)
	var n: Node = m.get_parent()
	while n != null and not (n is CollisionObject3D):
		n = n.get_parent()
	if n != null:
		q.exclude = [(n as CollisionObject3D).get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return off
	var room: float = maxf(0.0, seat.distance_to(hit["position"]) - 0.08)
	_fk_vel -= dir * maxf(_fk_vel.dot(dir), 0.0)
	return dir * minf(off.length(), room)


## Curled up small: knees to chest, arms crossed, head down.
func _tuck(k: float) -> void:
	tr.x += 0.55 * k
	hd.x += 0.45 * k
	ar[0] = ar[0].lerp(Vector3(-0.95, -0.75, 0.10), k)
	ar[1] = ar[1].lerp(Vector3(-0.95, 0.75, -0.10), k)
	for i in 2:
		el[i] = el[i].lerp(Vector3(-1.9, 0, 0), k)
		lg[i] = lerpf(lg[i], -1.05, k)
		kn[i] = lerpf(kn[i], 1.75, k)
	sw.x = lerpf(sw.x, 0.3, k)


# ---------------------------------------------------------------- a bird in her arms

## Where the bird's feet would be, in torso space, and where her hands go: one under it, one round the front of it.
const HUG_BIRD := Vector3(0.0, -0.095, 0.315)
const HUG_HANDS: Array[Vector3] = [Vector3(0.115, 0.105, 0.435), Vector3(-0.055, 0.035, 0.375)]

## Both arms round what she carries (two-bone IK from the shoulder), whatever the rest of her is doing.
func _hug(delta: float) -> void:
	_hug_w = move_toward(_hug_w, hug, delta / 0.16)
	if _hug_w <= 0.001:
		return
	var w: float = _ss(0.0, 1.0, _hug_w)
	var fore_len: float = -GRIP.y
	for i in 2:
		var sg: float = 1.0 if i == 0 else -1.0
		var shoulder: Vector3 = m.arms[i].position
		var to: Vector3 = HUG_HANDS[i] + Vector3(0, sin(time * 1.6) * 0.004, 0) - shoulder
		var d: float = clampf(to.length(), 0.12, EmberModel.UPPER_ARM + fore_len - 0.012)
		var dir: Vector3 = to.normalized()
		var along: float = (EmberModel.UPPER_ARM * EmberModel.UPPER_ARM - fore_len * fore_len + d * d) / (2.0 * d)
		var out: float = sqrt(maxf(0.0, EmberModel.UPPER_ARM * EmberModel.UPPER_ARM - along * along))
		var pole := Vector3(sg * 0.85, -0.75, -0.25)
		pole = (pole - dir * pole.dot(dir)).normalized()
		var elbow_pos: Vector3 = shoulder + dir * along + pole * out
		var upper: Basis = m._aim_basis(elbow_pos - shoulder, Vector3.RIGHT)
		var fore: Basis = m._aim_basis(shoulder + dir * d - elbow_pos, Vector3(0.0, -0.4, 1.0) * sg)
		m.arms[i].basis = Basis(m.arms[i].basis.get_rotation_quaternion().slerp(upper.get_rotation_quaternion(), w))
		m.elbows[i].basis = Basis(m.elbows[i].basis.get_rotation_quaternion().slerp((upper.inverse() * fore).get_rotation_quaternion(), w))
