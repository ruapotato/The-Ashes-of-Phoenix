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
const ADD_KEYS: Array[String] = ["hp", "hr", "tr", "hd", "f0", "f1", "ey", "fk"]
## Whole-body moves: while one plays the run cycle is held off, so the move reads the same whether
## or not the controller is sliding her along the ground.
const ACRO: Array[String] = ["jump_attack", "jump_attack_land", "hop_left", "hop_right", "backflip"]
const RUN_BOB := 0.078                     # how far her hips rise and fall with each running step (m)
const FLIP_FROM := 0.12                    # the backflip's turn: when it starts and ends (s)
const FLIP_TO := 0.46
const ARM_KEYS: Array[String] = ["a0", "e0", "a1", "e1", "sw"]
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
var air := 0.0
var guard_w := 0.0
var _last_speed := 0.0
var _lean := Spr.new()
var _turn := 0.0
var _prev_yaw := 0.0
var _yaw_ok := false
var _was_air := false
var _air_t := 0.0
var _last_vy := 0.0
var _squash := Spr.new()
var _recoil := Spr.new()
var _flinch_x := Spr.new()
var _flinch_z := Spr.new()
var _exert := 0.0
var _breath_ph := 0.0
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
var _ik_w := 0.0
# sword
var _atk_w := 0.0
var _atk_p := 0.0
var _atk_on := false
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
var _act_guard := false   # a hop begun behind the shield keeps the shield up, even while she is off the ground
var _act_ground := 0.0    # how long a held jump_attack has been standing on the ground
var _flip_t := -1.0       # the backflip's turn runs on its own clock, so nothing can stop it half way
var _act_from: Dictionary = {}
var _act_from_w := 0.0
var _act_last: Dictionary = {}
var _queued := ""
var _prop_gem: MeshInstance3D
var _prop_plume: MeshInstance3D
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
var swim_w := 0.0             # 0 = on land, 1 = swimming
var swim_go := 0.0            # 0 treading water .. 1 at full stretch
var _swim_ph := 0.0
var _ride_post := Spr.new()
var _ride_sway := Spr.new()
# Flick
var _flick_spring := Spring3.new(95.0, 7.0)
var _hop := 0.0
var _flick_rest := Vector3.ZERO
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
		"ash_in":
			_ash_mode = 2
			_ash_t = 0.0
			_ash_scale.x = 0.2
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
			_act_fade = 0.05
			_act_out = 0.10
			_act_blend = 0.08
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
		"e1": V(-0.30),
		"sw": V(1.08),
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
		"hop_left", "hop_right":    # a leap to the side: she coils, throws herself over off the far leg, knees up, and lands low.
			# The arms are left alone, so the guard stays up all the way.
			var sd: float = 1.0 if action == "hop_left" else -1.0     # +X is her left
			var lead: String = "f0" if sd > 0.0 else "f1"
			var near_leg := V(-1.20, -0.55) if sd > 0.0 else V(-0.55, -1.20)
			var near_knee := V(1.55, 1.05) if sd > 0.0 else V(1.05, 1.55)
			return _fill([
				[0.0, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1)}],
				[0.05, {"hp": V(-sd * 0.06, -0.16, 0.0), "hr": V(0.0, 0.0, -sd * 0.12), "tr": V(0.12, 0.0, -sd * 0.18), "hd": V(0.0, sd * 0.22, sd * 0.10), "lg": V(-0.45, -0.45), "kn": V(0.9, 0.9)}, "out"],
				[0.15, {"hp": V(sd * 0.05, 0.10, 0.0), "hr": V(0.0, 0.0, sd * 0.42), "tr": V(0.05, 0.0, sd * 0.22), "hd": V(0.0, sd * 0.25, -sd * 0.30), "fk": V(1.0), "lg": near_leg, "kn": near_knee}, "out"],
				[0.30, {"hp": V(sd * 0.04, 0.06, 0.0), "hr": V(0.0, 0.0, sd * 0.24), "tr": V(0.08, 0.0, sd * 0.12), "hd": V(0.0, sd * 0.20, -sd * 0.18), "fk": V(1.0), "lg": V(-0.75, -0.70), "kn": V(1.05, 1.00)}],
				[0.42, {"hp": V(sd * 0.03, -0.24, 0.0), "hr": V(0.0, 0.0, -sd * 0.08), "tr": V(0.20, 0.0, -sd * 0.10), "hd": V(-0.05, sd * 0.10, sd * 0.04), lead: V(sd * 0.12, 0.0, 0.0), "lg": V(-0.6, -0.6), "kn": V(1.2, 1.2)}, "in"],
				[0.56, {"lg": V(0.0, 0.0), "kn": V(0.1, 0.1)}],
			], false)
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
				[0.70, {"tr": V(0.30, 0.0, 0.03), "hd": V(0.25, 0.0, 0.05), "hp": V(0, -0.50, -0.05), "fk": V(1.0), "lg": V(-0.30, -0.20), "kn": V(1.90, 1.80)}.merged(limp)],
				[1.10, {"tr": V(0.74, 0.0, 0.05), "hd": V(0.62, 0.0, 0.08), "hp": V(0, -0.58, -0.12), "fk": V(1.0), "lg": V(-0.62, -0.55), "kn": V(2.20, 2.12)}.merged(limp)],
				[1.60, {"tr": V(0.74, 0.0, 0.05), "hd": V(0.62, 0.0, 0.08), "hp": V(0, -0.58, -0.12), "fk": V(1.0), "lg": V(-0.62, -0.55), "kn": V(2.20, 2.12)}.merged(limp)],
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


## The top of the jump strike: both hands going up to the hilt behind her head, back arched, knees tucked.
func _jump_raised() -> Dictionary:
	var shield: bool = m._has_shield and m.shield.visible
	# with the shield on, that arm is thrown out to the side instead: overhead it would hide her face
	return {"a1": V(-2.92, 0.0, -0.24), "e1": V(-0.95), "sw": V(1.20),
		"a0": V(-0.55, 0.0, 0.95) if shield else V(-2.55, -0.30, 0.22), "e0": V(-0.80) if shield else V(-0.90),
		"tr": V(-0.28, 0.0, 0.0), "hr": V(-0.06, 0.0, 0.0), "hd": V(0.14, 0.0, 0.0), "lg": V(0.30, -0.70), "kn": V(1.55, 1.30)}


## Three different cuts that chain: a diagonal cut, a backhand slash and an overhead finisher.
## Times are the swing's progress (the blade is live from 0.22 to 0.70).
func _attack_keys(n: int) -> Array:
	match n:
		1:
			return _fill([
				[0.0, {"a1": V(-1.1, 0.5, -0.1), "e1": V(-1.0, 0.8, 0), "sw": V(1.1)}],
				[0.20, {"a1": V(-1.25, 0.78, -0.05), "e1": V(-1.40, 1.3, 0), "sw": V(1.15), "tr": V(0.12, 0.62, 0), "hr": V(0, 0.20, 0), "hd": V(0, -0.46, 0), "a0": V(0.30, 0, 0.30), "e0": V(-0.5), "hp": V(0, -0.05, -0.01)}, "out"],
				[0.42, {"a1": V(-1.42, -0.15, -0.15), "e1": V(-0.30, 0.5, 0), "sw": V(1.28), "tr": V(0.08, -0.12, 0), "hr": V(0, -0.04, 0), "hd": V(0, 0.10, 0), "a0": V(0.15, 0, 0.40), "e0": V(-0.5), "hp": V(0, -0.05, 0.04), "f1": V(0, 0, 0.09)}, "in"],
				[0.56, {"a1": V(-1.36, -1.02, -0.20), "e1": V(-0.12), "sw": V(1.32), "tr": V(0.0, -0.60, 0), "hr": V(0, -0.22, 0), "hd": V(0, 0.46, 0), "a0": V(0.40, 0, 0.48), "e0": V(-0.5), "hp": V(0, -0.05, 0.05), "f1": V(0, 0, 0.12)}, "lin"],
				[0.76, {"a1": V(-1.22, -1.24, -0.25), "e1": V(-0.20), "sw": V(1.25), "tr": V(-0.03, -0.70, 0), "hr": V(0, -0.25, 0), "hd": V(0, 0.52, 0), "a0": V(0.48, 0, 0.52), "e0": V(-0.55), "hp": V(0, -0.045, 0.05), "f1": V(0, 0, 0.12)}, "out"],
				[1.0, {"a1": V(-1.05, -1.10, -0.25), "e1": V(-0.40), "sw": V(1.15), "tr": V(0.0, -0.58, 0), "hr": V(0, -0.20, 0), "hd": V(0, 0.44, 0), "a0": V(0.36, 0, 0.44), "e0": V(-0.5), "hp": V(0, -0.035, 0.04), "f1": V(0, 0, 0.12)}],
			])
		2:
			return _fill([
				[0.0, {"a1": V(-1.6, 0, -0.3), "e1": V(-0.8), "sw": V(1.1)}],
				[0.22, {"a1": V(-2.90, 0, -0.26), "e1": V(-0.95), "sw": V(1.25), "tr": V(-0.26, -0.18, 0), "hr": V(-0.04, -0.08, 0), "hd": V(0.16, 0.14, 0), "a0": V(-1.15, 0, 0.32), "e0": V(-0.5), "hp": V(0, 0.0, -0.05)}, "out"],
				[0.42, {"a1": V(-1.62, 0.05, -0.12), "e1": V(-0.25), "sw": V(1.05), "tr": V(0.24, 0.10, 0), "hr": V(0, 0.03, 0), "hd": V(-0.15, -0.08, 0), "a0": V(0.30, 0, 0.40), "e0": V(-0.6), "hp": V(0, -0.08, 0.06), "f0": V(0, 0, 0.15)}, "in"],
				[0.56, {"a1": V(-1.75, 0.10, -0.10), "e1": V(-0.14), "sw": V(1.60), "tr": V(0.55, 0.24, 0), "hr": V(0.04, 0.08, 0), "hd": V(-0.36, -0.16, 0), "a0": V(0.80, 0, 0.50), "e0": V(-0.8), "hp": V(0, -0.16, 0.09), "f0": V(0, 0, 0.20)}, "lin"],
				[0.76, {"a1": V(-1.58, 0.12, -0.10), "e1": V(-0.20), "sw": V(1.70), "tr": V(0.61, 0.27, 0), "hr": V(0.04, 0.09, 0), "hd": V(-0.40, -0.18, 0), "a0": V(0.88, 0, 0.54), "e0": V(-0.85), "hp": V(0, -0.18, 0.10), "f0": V(0, 0, 0.20)}, "out"],
				[1.0, {"a1": V(-1.64, 0.10, -0.12), "e1": V(-0.30), "sw": V(1.62), "tr": V(0.52, 0.22, 0), "hr": V(0.03, 0.07, 0), "hd": V(-0.34, -0.15, 0), "a0": V(0.70, 0, 0.48), "e0": V(-0.8), "hp": V(0, -0.15, 0.09), "f0": V(0, 0, 0.20)}],
			])
	# the opening cut: from high over her right shoulder down across to her left
	return _fill([
		[0.0, {"a1": V(-0.9, 0, -0.3), "e1": V(-1.0), "sw": V(1.0)}],
		[0.20, {"a1": V(-2.35, 0.0, -0.55), "e1": V(-1.25), "sw": V(1.0), "tr": V(-0.10, -0.50, 0.0), "hr": V(0, -0.18, 0), "hd": V(0.0, 0.36, 0), "a0": V(-0.22, 0, 0.30), "e0": V(-0.6), "hp": V(0, -0.01, -0.03)}, "out"],
		[0.40, {"a1": V(-1.45, 0.25, -0.25), "e1": V(-0.35), "sw": V(0.9), "tr": V(0.15, 0.10, 0), "hr": V(0, 0.05, 0), "hd": V(0, -0.06, 0), "a0": V(0.10, 0, 0.30), "e0": V(-0.5), "hp": V(0, -0.04, 0.04), "f0": V(0, 0, 0.09)}, "in"],
		[0.55, {"a1": V(-0.62, 0.95, -0.10), "e1": V(-0.30), "sw": V(1.12), "tr": V(0.30, 0.55, 0), "hr": V(0, 0.20, 0), "hd": V(-0.12, -0.40, 0), "a0": V(0.55, 0, 0.35), "e0": V(-0.7), "hp": V(0, -0.07, 0.06), "f0": V(0, 0, 0.12)}, "lin"],
		[0.75, {"a1": V(-0.50, 1.12, -0.08), "e1": V(-0.38), "sw": V(1.20), "tr": V(0.34, 0.64, 0), "hr": V(0, 0.23, 0), "hd": V(-0.14, -0.46, 0), "a0": V(0.62, 0, 0.38), "e0": V(-0.75), "hp": V(0, -0.075, 0.06), "f0": V(0, 0, 0.12)}, "out"],
		[1.0, {"a1": V(-0.56, 1.0, -0.10), "e1": V(-0.50), "sw": V(1.12), "tr": V(0.28, 0.54, 0), "hr": V(0, 0.19, 0), "hd": V(-0.11, -0.38, 0), "a0": V(0.48, 0, 0.34), "e0": V(-0.7), "hp": V(0, -0.06, 0.05), "f0": V(0, 0, 0.12)}],
	])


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
		var l2: float = SHIN * sqrt(1.21 * cos(k) * cos(k) + sin(k) * sin(k))
		var l2s: float = sqrt(maxf(l2 * l2 - dx * dx, 0.01))
		var d: float = clampf(sqrt(vy * vy + vz * vz), 0.30, l1 + l2s - 0.0006)
		var ck: float = clampf((d * d - l1 * l1 - l2s * l2s) / (2.0 * l1 * l2s), -1.0, 1.0)
		kp = acos(ck)
		thigh = atan2(vz, -vy) + atan2(l2s * sin(kp), l1 + l2s * cos(kp))
		k = atan2(1.10 * sin(kp), cos(kp))
	return [-thigh, k, sx * LEG_ROLL + asin(clampf(dx / SHIN, -0.3, 0.3)), thigh - kp]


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
	run = lerpf(run, clampf(speed / 5.5 * (1.0 + 1.2 * push_w), 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	air = lerpf(air, 1.0 if airborne else 0.0, 1.0 - exp(-12.0 * delta))
	var back: bool = absf(step_yaw) > 1.75
	_gait = move_toward(_gait, -1.0 if back else 1.0, delta * 9.0)
	_step = lerp_angle(_step, clampf(wrapf(step_yaw - (PI if back else 0.0), -PI, PI), -1.1, 1.1), 1.0 - exp(-12.0 * delta))
	phase = fposmod(phase + delta * 11.5 * run * _gait, TAU * 64.0)
	var s: float = sin(phase)
	var c: float = cos(phase)
	# a hop, a flip or a jump strike takes the legs over: the run cycle stands down while it plays
	var acro: float = _ss(0.0, 1.0, _act_w) if (_act in ACRO and not _act_cancel) else 0.0
	var stride: float = run * (1.0 - acro)
	var g: float = stride * (1.0 - air)
	var idle: float = (1.0 - stride) * (1.0 - air)
	fkw = 0.0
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
		if not _was_air and vel_y > 2.0:
			_squash.v -= 3.0          # the push off: a quick stretch
	elif _was_air:
		if _air_t > 0.12:
			_squash.v += clampf(-_last_vy * 0.55, 1.2, 6.5)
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
	var busy: bool = ride_w > 0.01 or swim_w > 0.01 or speed > 0.4 or airborne or attack >= 0.0 or guard > 0.5 or _wand != 0 or m.charge > 0.0 or _ash_mode != 0 or absf(_flinch_x.x) + absf(_flinch_z.x) > 0.05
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
	var breath_rate: float = 1.28 + 0.42 * winded + 1.0 * _tired
	var breath_amp: float = 1.0 + 0.40 * winded + 1.8 * _tired
	_breath_ph = fposmod(_breath_ph + breath_rate * delta, TAU)
	var breath: float = sin(_breath_ph) * breath_amp
	var drift: float = sin(time * 0.37 + 1.3)

	# ---- base: the run cycle, fading into a standing pose
	# each footfall the whole body sinks onto the leg and is thrown up again; the head rides it and
	# nods a little late, as a head does
	var step_up: float = 0.5 - 0.5 * cos(phase * 2.0)
	var nod: float = sin(phase * 2.0 - 0.9)
	hp = Vector3(s * 0.018 * g, step_up * RUN_BOB * g - 0.03 * g, 0.0)
	hr = Vector3(0.0, s * 0.16 * g, -s * 0.07 * g)
	tr = Vector3(0.14 * g + _lean.x + breath * 0.010 + nod * 0.016 * g, -s * 0.30 * g, s * 0.05 * g)
	hr.y += _step * 0.80 * g             # her hips go where she is going; chest, shield and eyes stay on what she faces
	tr.y -= _step * 0.72 * g
	hd = Vector3(-0.08 * g - _lean.x * 0.6 - breath * 0.006 + nod * 0.034 * g, s * 0.14 * g, -s * 0.03 * g)
	eye = Vector3.ZERO
	sw = Vector3(lerpf(1.08, 1.22, g), 0.0, 0.0)
	wd = Vector3(0.6, 0.0, 0.0)
	st[0] = Vector3(0.012, 0.0, 0.022)
	st[1] = Vector3(-0.012, 0.0, -0.022)
	for i in 2:
		var sg: float = 1.0 if i == 0 else -1.0
		var swg: float = s * sg
		lg[i] = -swg * 0.74 * g - 0.08 * g
		kn[i] = (0.14 + maxf(0.0, c * sg) * 1.35) * g
		# arms swing from the shoulder when she runs and hang with a slow sway when she stands
		var hang := Vector3(0.02 + sin(time * 0.9 + i * 2.0) * 0.025 - sh * sg * 0.02, 0.10 if i == 0 else -0.22, sg * (0.10 + maxf(0.0, sh * sg) * 0.035))
		var pump := Vector3(swg * 0.95, -sg * 0.14, sg * 0.12)
		var fold: float = 1.05 - 0.35 * swg
		if i == 1 and blade:
			# the sword arm swings shorter and lower, so the blade rides point-down beside her
			pump = Vector3(swg * 0.50 + 0.12, -0.32, -0.17)
			fold = 0.62 - 0.22 * swg
		ar[i] = hang.lerp(pump, g)
		ar[i].z += sg * breath * 0.010
		el[i] = Vector3(lerpf(-0.24 if i == 0 else -0.30, -fold, g), 0.0, 0.0)

	# standing: weight on one leg, hips and shoulders tilted against each other, head drifting
	hp += Vector3(sh * 0.020, -0.0035 - absf(sh) * 0.0025, 0.0) * idle
	hr += Vector3(0.0, sh * 0.05, sh * 0.026) * idle
	tr += Vector3(0.0, -sh * 0.045 + drift * 0.03, -sh * 0.045) * idle
	hd += Vector3(_look_y.x + sin(time * 0.8) * 0.015, _look_x.x, sh * 0.022) * idle
	tr.y += _look_x.x * 0.18 * idle
	eye += Vector3((_look_goal.x - _look_x.x) * 0.28, -(_look_goal.y - _look_y.x) * 0.3, 0.0) * idle
	# turning: lean into it and look where she is going
	hr.z -= clampf(_turn * 0.035, -0.20, 0.20) * g
	tr.z -= clampf(_turn * 0.020, -0.12, 0.12) * g
	hd.y += clampf(_turn * 0.06, -0.35, 0.35) * (0.3 + 0.7 * g)
	# worn out: slumped, head low, shoulders heaving
	if _tired > 0.01:
		var tw: float = _tired * (1.0 - air)
		tr.x += (0.24 + breath * 0.014) * tw * (1.0 - 0.5 * g)
		hd.x += 0.20 * tw * (1.0 - 0.5 * g)
		hp += Vector3(0.0, -0.022, -0.02) * tw * idle
		sw.x += 0.22 * tw * idle
		for i in 2:
			ar[i].x -= 0.07 * tw * idle
			el[i].x += 0.08 * tw * idle

	# ---- in the air: drive up off one leg, then reach for the ground
	if air > 0.001:
		var fall: float = _ss(2.5, -3.0, vel_y)
		var flutter: float = sin(time * 13.0) * 0.05 * fall
		var a_lg: Array[float] = [lerpf(-0.95, -0.42, fall), lerpf(0.32, 0.12, fall)]
		var a_kn: Array[float] = [lerpf(1.35, 0.60, fall), lerpf(0.38, 0.30, fall)]
		var a_ar: Array[Vector3] = [
			V(-1.0, 0.0, 0.32).lerp(V(-0.55 + flutter, 0.0, 0.50) if shield else V(-0.42 + flutter, 0.0, 0.95), fall),
			V(0.45, 0.0, -0.36).lerp(V(-0.22 - flutter, 0.0, -0.80), fall)]
		var a_el: Array[float] = [lerpf(-0.95, -0.95 if shield else -0.50, fall), lerpf(-0.40, -0.45, fall)]
		for i in 2:
			lg[i] = lerpf(lg[i], a_lg[i], air)
			kn[i] = lerpf(kn[i], a_kn[i], air)
			ar[i] = ar[i].lerp(a_ar[i], air)
			el[i] = el[i].lerp(Vector3(a_el[i], 0, 0), air)
		tr.x += lerpf(-0.10, 0.10, fall) * air
		hd.x += lerpf(-0.10, 0.14, fall) * air
		sw.x = lerpf(sw.x, 0.8, air)

	# ---- the shield rides on her forearm: that arm stays quieter
	if shield:
		var carry: float = 1.0 - air
		ar[0].x = lerpf(ar[0].x, ar[0].x * 0.30, carry)
		ar[0].y = lerpf(ar[0].y, 0.0, carry)
		ar[0].z = lerpf(ar[0].z, 0.16, carry)
		el[0].x = lerpf(el[0].x, -0.16 - 0.10 * g, carry)

	# ---- landing squash, push-off stretch
	hp.y -= maxf(sq, -0.15) * 0.42 * (1.0 - air)
	tr.x += sq * 0.50
	hd.x -= sq * 0.22
	for i in 2:
		var sg: float = 1.0 if i == 0 else -1.0
		ar[i].z += sg * maxf(sq, 0.0) * 0.55
		ar[i].x -= maxf(sq, 0.0) * 0.25
		el[i].x -= maxf(sq, 0.0) * 0.5
		lg[i] -= maxf(sq, 0.0) * 0.55 * (1.0 - air)
		kn[i] += maxf(sq, 0.0) * 1.1 * (1.0 - air)
		if air > 0.5 and sq < 0.0:
			kn[i] += sq * 0.8         # legs snap straight as she leaves the ground
			lg[i] *= 1.0 + sq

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
			# arms swept back and out like a diving swallow (the shield arm closer in, so it trails edge-on)
			var spread: float = 0.50 if (i == 0 and shield) else 0.82
			ar[i] = ar[i].lerp(Vector3(0.62 + beat * 0.05, 0.0, sg * (spread - beat * 0.05)), gp)
			el[i] = el[i].lerp(Vector3(-0.22 - beat * 0.05, 0, 0), gp)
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
	var burst: float = exp(-_gl_t * 5.5) * cos(_gl_t * 13.0) * gp
	for i in 2:
		var sg: float = 1.0 if i == 0 else -1.0
		var w: Node3D = m.wings[i]
		w.visible = wing_size > 0.02
		w.scale = Vector3.ONE * wing_size
		w.rotation = Vector3(
			0.55 * fl,
			sg * (lerpf(1.25, 0.0, _ss(0.0, 0.9, gw)) * (1.0 - fl) - 0.55 * fl),
			sg * (sin(time * 4.2 + 0.6) * 0.11 + burst * 0.55 - 0.25 * fl))

	# ---- pushing: all her weight behind both hands, low, leaning in, driving off the back foot
	if push_w > 0.01:
		var pw: float = _ss(0.0, 1.0, push_w)
		var heave: float = sin(phase * 2.0) * 0.035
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
	var hand_busy: bool = ride_w > 0.3 or swim_w > 0.3 or (not _act_cancel and (push_w > 0.3 or _act in ["chest", "whistle", "drink", "ledge", "haul", "collapse"] or (_act == "item" and not (m.held_item in ["emberblade", "wingshield"]))))
	m.flask.visible = _act == "drink" and not _act_cancel and _act_t > 0.10 and _act_t < 1.10
	_stow = move_toward(_stow, 1.0 if hand_busy else 0.0, delta / 0.10)
	var show_prop: bool = _act == "item" and _act_t > 0.3 and not _act_cancel and not (m.held_item in ["emberblade", "wand", "wingshield"])
	_prop_w = move_toward(_prop_w, 1.0 if show_prop else 0.0, delta * 5.0)
	var plume: bool = m.held_item == "phoenix_plume"
	_prop_gem.visible = _prop_w > 0.01 and not plume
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
		if not _atk_on:
			_atk_on = true
			_atk_combo = (_atk_combo + 1) % 3 if time - _atk_end < 0.45 else 0
			_atk_keys = _attack_keys(_atk_combo)
			_atk_from = _atk_last if _atk_w > 0.3 else {}
		_atk_p = attack
		_atk_w = move_toward(_atk_w, 1.0, delta / 0.05)
	else:
		if _atk_on:
			_atk_on = false
			_atk_end = time
		_atk_p += delta / 0.42
		_atk_w = move_toward(_atk_w, 0.0, delta / 0.30)
	var strike: float = _ss(0.0, 1.0, _act_w) if (_act == "jump_attack" or _act == "jump_attack_land") else 0.0
	if _atk_w > 0.0 and not _atk_keys.is_empty():
		var ap: Dictionary = _sample(_atk_keys, minf(_atk_p, 1.0))
		if not _atk_from.is_empty() and _atk_p < 0.16:
			ap = _mix(_atk_from, ap, _ss(0.0, 0.16, _atk_p))
		_atk_last = ap
		# the jump strike is a swing of its own: the three-cut chain stays out of its way
		_apply(ap, _ss(0.0, 1.0, _atk_w) * (1.0 - strike))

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

	# ---- swimming: a breaststroke under way, sculling hands and pedalling feet when she stays put
	var wet: float = _ss(0.0, 1.0, swim_w)
	var frog: float = 0.0
	if wet > 0.001:
		_swim_ph = fposmod(_swim_ph + delta * lerpf(0.55, 0.85, swim_go), 1.0)
		var u: float = _swim_ph
		var go: float = _ss(0.15, 0.7, swim_go)
		# [phase, arm pitch, arm spread, elbow, thigh, knee, frog spread]
		var keys: Array = [
			[0.00, -2.95, 0.06, -0.08, 0.10, 0.10, 0.00],
			[0.18, -2.90, 0.12, -0.10, 0.10, 0.10, 0.00],
			[0.40, -2.30, 1.05, -0.45, 0.12, 0.25, 0.05],
			[0.56, -1.25, 0.55, -1.75, -0.35, 1.25, 0.35],
			[0.68, -1.55, 0.12, -1.95, -0.62, 1.70, 0.55],
			[0.82, -2.60, 0.05, -0.75, -0.15, 0.70, 0.60],
			[0.92, -2.95, 0.05, -0.12, 0.12, 0.08, 0.15],
			[1.00, -2.95, 0.06, -0.08, 0.10, 0.10, 0.00]]
		var k := 0
		while k < keys.size() - 2 and u > float(keys[k + 1][0]):
			k += 1
		var ku: float = _ss(float(keys[k][0]), float(keys[k + 1][0]), u)
		var pose: Array[float] = []
		for c2 in range(1, 7):
			pose.append(lerpf(float(keys[k][c2]), float(keys[k + 1][c2]), ku))
		var pull: float = _ss(0.25, 0.55, u) * (1.0 - _ss(0.62, 0.85, u))      # her chest lifts as she pulls
		var scull: float = sin(time * 3.4)
		for i in 2:
			var sg: float = 1.0 if i == 0 else -1.0
			var pedal: float = sin(time * 3.0 + (0.0 if i == 0 else PI))
			ar[i] = ar[i].lerp(Vector3(-0.55 + scull * 0.14, sg * scull * 0.30, sg * 0.85).lerp(Vector3(pose[0], 0.0, sg * pose[1]), go), wet)
			el[i] = el[i].lerp(Vector3(lerpf(-0.70 - scull * 0.15, pose[2], go), 0.0, 0.0), wet)
			lg[i] = lerpf(lg[i], lerpf(-0.45 + pedal * 0.32, pose[3], go), wet)
			kn[i] = lerpf(kn[i], lerpf(0.75 - pedal * 0.35, pose[4], go), wet)
		frog = lerpf(0.18, pose[5], go)
		hp = hp.lerp(Vector3(0.0, sin(time * 1.7) * 0.025 * (1.0 - go), 0.0), wet)
		hr = hr.lerp(Vector3.ZERO, wet)
		tr = tr.lerp(Vector3(lerpf(0.05, -0.12 - pull * 0.22, go), 0.0, 0.0), wet)
		hd = hd.lerp(Vector3(lerpf(-0.06, -0.62 - pull * 0.18, go), _look_x.x * 0.6 * (1.0 - go), 0.0), wet)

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
		_ash_t += delta
		ash_s = _ash_scale.step(1.0, 210.0, 15.0, delta)
		var k2: float = 1.0 - _ss(0.0, 0.20, _ash_t)
		_tuck(k2)
		hr.y -= k2 * k2 * 2.2
		var open: float = sin(clampf(_ash_t / 0.55, 0.0, 1.0) * PI) * _ss(0.05, 0.2, _ash_t)
		tr.x -= 0.24 * open
		hd.x -= 0.26 * open
		for i in 2:
			var sg: float = 1.0 if i == 0 else -1.0
			ar[i] = ar[i].lerp(Vector3(0.10 if i == 0 else -0.25, 0.0, sg * (0.60 if (i == 0 and shield) else 0.90)), open)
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
		m.arms[i].position = Vector3(sg * 0.158, 0.425 + breath * 0.0035 + maxf(sq, 0.0) * 0.01, 0.0)
		m.arms[i].rotation = ar[i]
		# all three axes every frame: the guard IK writes a full orientation here and must not linger
		m.elbows[i].rotation = el[i]

	# ---- plant the feet
	var ik_goal: float = (1.0 - _ss(0.04, 0.55, stride)) * (1.0 - air) * (1.0 if ash_s > 0.98 else 0.0) * (1.0 - rw) * (1.0 - wet) * (1.0 - clampf(fkw, 0.0, 1.0))
	_ik_w = ik_goal
	var hx: Transform3D = _hips_xf()
	var hip_angles := Vector2.ZERO
	for i in 2:
		var sg: float = 1.0 if i == 0 else -1.0
		var goal: Vector3 = _rest_foot[i] + st[i]
		if _ik_w < 0.03:
			# running or airborne: remember where the foot is, so it steps to its place from there
			var f: Vector3 = _fk_foot(i, hx)
			_foot[i] = Vector3(f.x, 0.0, f.z)
			_foot_lift[i] = clampf(f.y, 0.0, 0.2)
		else:
			var prev: Vector3 = _foot[i]
			_foot[i] = prev.lerp(goal, 1.0 - exp(-13.0 * delta))
			var v: float = prev.distance_to(_foot[i]) / dt
			_foot_lift[i] = lerpf(_foot_lift[i], clampf((v - 0.08) * 0.07, 0.0, 0.055), 1.0 - exp(-22.0 * delta))
		var fk_leg: float = lg[i]
		var fk_knee: float = kn[i]
		var knee_z: float = sg * LEG_ROLL
		var knee_y: float = 0.0
		var ankle_x: float = 0.0
		if _ik_w > 0.0:
			var target: Vector3 = _foot[i] + Vector3(0, _foot_lift[i] + st[i].y, 0)
			var sol: Array[float] = _leg_ik(i, target, hx)
			# no ankle joint: when the shin tilts, lift the ankle so the toe (or heel) rests on the ground
			# the ankle levels the sole as far as it can; past that the heel (or toe) comes off the ground
			var tilt: float = sol[3] - hr.x
			var flex: float = clampf(tilt, -0.50, 0.62)
			var rest: float = tilt - flex
			target.y += (0.125 * sin(-rest) if rest < 0.0 else 0.05 * sin(rest))
			sol = _leg_ik(i, target, hx)
			ankle_x = clampf(sol[3] - hr.x, -0.50, 0.62) * _ik_w
			fk_leg = lerpf(fk_leg, sol[0], _ik_w)
			fk_knee = lerpf(fk_knee, sol[1], _ik_w)
			knee_z = lerpf(knee_z, sol[2], _ik_w)
			knee_y = -clampf(hr.y, -0.6, 0.6) * _ik_w
		if rw > 0.0:
			# astride: the shins splay out round the mount's neck, toes a little up in the stirrups
			knee_z = lerpf(knee_z, sg * ride_knee, rw)
			ankle_x = lerpf(ankle_x, -0.20, rw)
		if wet > 0.0:
			knee_z = lerpf(knee_z, sg * frog, wet)
			ankle_x = lerpf(ankle_x, 0.55, wet)          # toes pointed
		m.legs[i].rotation.x = fk_leg
		m.knees[i].rotation = Vector3(fk_knee, knee_y, knee_z)
		_ankles[i].rotation.x = ankle_x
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

	# ---- in the saddle, or in the water, the shield is slung on her back, out of the way of the reins
	var bw: float = maxf(rw, wet)
	if bw > 0.001 and m.shield.visible:
		var slung := Transform3D(Basis.from_euler(Vector3(0.10, PI, 0.22)).scaled(Vector3.ONE * 0.80), Vector3(0.012, 0.300, -0.155))
		var in_elbow0: Transform3D = (m.arms[0].transform * m.elbows[0].transform).affine_inverse() * slung
		m.shield.transform = m.shield.transform.interpolate_with(in_elbow0, bw)
		m._shield_fittings.visible = bw < 0.5

	# ---- sword in her hand, or hung at her hip while the wand is out (across her back in the saddle)
	var in_w: float = _ss(0.0, 1.0, _wand_in) if wand_ok else 0.0
	# ---- edge alignment: the blade is flat (its edges are the sword's own +-Y, its flats +-X). While
	# she swings, her wrist rolls it about its length so an edge always faces the way the tip is going.
	var swinging: float = maxf(_ss(0.0, 1.0, _atk_w) * (1.0 - strike), strike)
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
	else:
		_tip_ok = false
	if swinging < 0.5:
		# at rest the blade lies as it always did (half a turn round looks the same)
		var home: float = roundf(_roll / PI) * PI
		_roll = lerpf(_roll, home, 1.0 - exp(-9.0 * (1.0 - swinging * 2.0) * delta))
	sw.z += _roll
	var hand_xf := Transform3D(Basis.from_euler(sw), GRIP)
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

	# ---- Flick rides in her hair, jostled by whatever she does; he hops up when he talks or is startled
	m._flick_pop = maxf(0.0, m._flick_pop - delta)
	_hop = maxf(0.0, _hop - delta)
	var up: float = maxf(sin(clampf(m._flick_pop / 1.6, 0.0, 1.0) * PI), sin(clampf(_hop / 0.5, 0.0, 1.0) * PI) * 0.6)
	var jostle := Vector3.ZERO
	if m.head.is_inside_tree():
		jostle = (m.head.global_basis.inverse() * _flick_spring.step(m.head.global_transform * _flick_rest, delta)).limit_length(0.035)
	m.flick.position = _flick_rest + Vector3(jostle.x * 0.6, up * 0.10 + absf(sin(time * 9.0)) * 0.03 * up + maxf(jostle.y, -0.01) - 0.012 * g, jostle.z * 0.6)
	m.flick.rotation = Vector3(-jostle.z * 6.0, 0.3 + sin(time * 1.1) * 0.5, jostle.x * 6.0)
	m.flick.animate(delta, 0.0, maxf(up, clampf(absf(jostle.y) * 30.0 - 0.3, 0.0, 0.7)))

	m._tick_hair(delta)
	# ---- hair: three spring bones of different stiffness hang off the head; each lock follows one
	var lift: float = clampf(-vel_y * 0.04, -0.4, 0.6) * air
	var stream: float = rw * clampf(ride_speed * 1.15, 0.0, 1.7)      # hair streaming behind her in the saddle
	var swing: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	if m.head.is_inside_tree():
		var head_inv: Basis = m.head.global_basis.inverse()
		var anchor: Vector3 = m.head.global_transform * Vector3(0, 0.05, -0.05)
		for k in 3:
			swing[k] = (head_inv * m._hair_springs[k].step(anchor, delta)).limit_length(0.22) * EmberModel.HAIR_SWING
	for i in m.hair_back.size():
		var ph: float = float(i) * 1.7
		var sp: Vector3 = swing[i % 3]
		var out: Vector3 = m._hair_back_out[i]
		var d := Vector2(sp.x + 0.03 * sin(time * 1.3 + ph * 0.7) + ride_turn * 0.10 * rw, sp.z - 0.30 * maxf(g, stream) - lift - 0.03 * sin(time * 1.6 + ph) - stream * 0.05 * sin(time * 9.0 + ph * 2.3))
		d += Vector2(out.x, out.z) * maxf(0.0, sp.y) * 0.7
		m._swing_lock(m.hair_back[i], out, d)
	for i in m.hair_front.size():
		var sp: Vector3 = swing[i % 3] * 0.6
		m._swing_lock(m.hair_front[i], m._hair_front_out[i], Vector2(sp.x, sp.z - 0.10 * maxf(g, stream) - lift * 0.5 - 0.03 * sin(time * 1.7 + i)))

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
	_lid = lerpf(_lid, 0.10 if _blink < 0.0 else 1.0 - 0.16 * _tired, 1.0 - exp(-(55.0 if _blink < 0.0 else 26.0) * delta))
	for i in m.eyes.size():
		var e: MeshInstance3D = m.eyes[i]
		e.scale.y = EmberModel.EYE_H * _lid
		var side: float = 1.0 if i == 0 else -1.0
		var mat := e.material_override as ShaderMaterial
		if mat:
			mat.set_shader_parameter("look", Vector2(-0.06 + clampf(eye.x, -0.16, 0.16) * side, 0.04 + clampf(eye.y, -0.12, 0.16)))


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
