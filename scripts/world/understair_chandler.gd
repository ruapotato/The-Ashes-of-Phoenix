class_name UnderStairChandler
extends CharacterBody3D
## WICK, THE CHANDLER - who was told to keep them lit till she came back, and has. He has made so many candles, and stood
## so near them, that there is not much of him now that is not wax. He is not angry. He is very tired, and he will not stop.
##
##   ONE. Cut him in front and the wax closes over it. The candles are on his back, six of them; and he turns to face her.
##     But whoever she has raised is one of his own dead, up and about when they ought to be lying down: he puts his pole
##     aside, and bends, and helps them back to bed. That is when she can get behind him.
##   TWO. He lights the four tall lamps, and as long as one of them burns he cannot be hurt: every cut closes. Her breath
##     puts a lamp out. So does whoever she raises, who will go and lean on one (somebody heavy only has to lean once).
##     He goes round lighting them again. When all four are out, he gutters, and his own flame comes down where she can reach. (Twice: the first
##     time he gets three of them going again.)
##   THREE. In the dark he has one candle left, a stub, in a dish: the first she ever gave him. He will not be cut and he
##     will not let go. He pinches her out with his fingers, very nearly (that is what a breath is for). Only if one of the
##     dead stands by him will he hold still; and then somebody has to breathe on it.

signal stage_changed(n: int)
signal slept

const REACH := 4.3
const ROOM := 13.8                    # how far from the middle he goes
const LONG_STRIDE := 1.6             # how much faster he comes when she is far away down the hall

## The music follows this, which is nobody's target: he himself is one only while there is something to be gained by it.
class Cue extends Node3D:
	var music_cue := "boss"

var cue: Cue
var arena := Vector3.ZERO
var stands: Array = []                # the four tall lamps (UnderStairKit.Lamp)
var state := "wait"                   # wait, walk, raise, sweep, stuck, shed, tend, light, gutter, flinch, clutch, open, pinch, hush, sleep
var st := 0.0
var stage := 1
var wicks := 6
var flame_hp := 4
var rounds := 0                       # how often he has guttered and got up
var tends := 0
var relit := 0
var pinched := 0
var guttered := 0
var _t := 0.0
var _cd := 0.0
var _tend_cd := 0.0
var _shed_cd := 7.0
var _light_cd := 14.0
var _soft_t := 0.0                    # after a child: he has not the heart to swing
var _struck := false
var _target: Node3D = null
var _tend_for := 3.4
var _stand: Node3D = null
var _marks: Array = []
var _flash := 0.0
var _body: Node3D
var _upper: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _pole: Node3D
var _stub: Node3D
var _candles: Array[Node3D] = []
var _flame: Node3D
var _wax: ShaderMaterial
var _light: OmniLight3D
var _shape: CollisionShape3D
var _sway := 0.0
var _dress: ChandlerDress             # (looks only)


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 5
	cue = Cue.new()
	cue.add_to_group("enemy")
	add_child(cue)
	_wax = Mats.toon(Color(0.50, 0.37, 0.22), {"color2": Color(0.78, 0.66, 0.46), "gradient": 1.0, "outline": 0.012, "spec": 0.35, "shade_soft": 0.25, "rim": 0.3, "rim_color": Color(1.0, 0.80, 0.50), "grain": 0.22, "grain_scale": 2.6})
	var dark := Mats.toon(Color(0.16, 0.09, 0.08), {"outline": 0.0, "rim": 0.0})
	var cloth := Mats.toon(Color(0.20, 0.22, 0.42), {"color2": Color(0.30, 0.34, 0.58), "gradient": 1.0, "outline": 0.012, "grain": 0.3, "grain_scale": 5.0})
	var gilt := Mats.toon(Color(0.80, 0.58, 0.24), {"outline": 0.010, "spec": 0.8})
	var fire := Mats.flame(Color(1.0, 0.45, 0.08), Color(1.0, 0.92, 0.55), 2.0, 0.0)
	_body = Node3D.new()
	add_child(_body)
	# below the waist he has run, and set, and run again
	_p(_body, MeshKit.column([[0.0, 1.35, 1.25], [0.05, 1.28, 1.18], [0.16, 1.02, 0.95], [0.5, 0.80, 0.74], [1.0, 0.64, 0.58], [1.45, 0.52, 0.46], [1.62, 0.44, 0.38]], 22), _wax, Vector3.ZERO)
	var runs: Array = []
	for k in 17:
		var a: float = TAU * k / 17.0
		var o := Vector3(cos(a), 0, sin(a))
		var top: float = 1.0 + 0.45 * absf(sin(k * 2.3))
		var end: float = 0.08 if k % 3 != 0 else 0.45
		var out: float = 1.08 if end < 0.2 else 0.86
		runs.append([MeshKit.tube(MeshKit.bezier(o * 0.50 + Vector3(0, top + 0.3, 0), o * 0.66 + Vector3(0, top * 0.75, 0), o * (out - 0.16) + Vector3(0, end + 0.35, 0), o * out + Vector3(0, end, 0), 11), [0.02, 0.045, 0.06, 0.07, 0.08, 0.085, 0.09, 0.10, 0.115, 0.13, 0.12, 0.08], 9), Transform3D.IDENTITY])
	for k in 14:
		var a: float = k * 0.449 + 0.3
		var far: float = 1.16 + 0.16 * absf(sin(k * 2.1))
		runs.append([WorldProps.ball(), Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(0.40 + 0.10 * absf(sin(k * 3.0)), 0.055, 0.26)), Vector3(cos(a) * far, 0.015, sin(a) * far * 0.93))])
	_p(_body, BurntKeepKit.bunch(runs), _wax, Vector3.ZERO)
	_upper = Node3D.new()
	_upper.position.y = 1.55
	_body.add_child(_upper)
	_p(_upper, MeshKit.column([[-0.08, 0.46, 0.40], [0.2, 0.42, 0.34], [0.6, 0.50, 0.36], [0.95, 0.58, 0.38], [1.12, 0.44, 0.32], [1.22, 0.18, 0.18]], 20), cloth, Vector3.ZERO)
	_p(_upper, MeshKit.shield_face(0.36, 0.42, 0.62, 0.06), Mats.toon(Color(0.52, 0.34, 0.20), {"outline": 0.010, "grain": 0.3, "grain_scale": 6.0}), Vector3(0, 0.42, 0.35))
	for k in 5:
		_p(_upper, WorldProps.ball(), gilt, Vector3(0, 0.12 + k * 0.17, 0.41 - 0.012 * absf(k - 3.0)), Vector3.ONE * 0.032)
	# wax over the shoulders like a cape
	var cape: Array = []
	for k in 15:
		var a: float = TAU * k / 15.0
		var o := Vector3(cos(a) * 0.52, 0, sin(a) * 0.36)
		var ln: float = 0.30 + 0.34 * absf(sin(k * 1.9))
		cape.append([MeshKit.tube(MeshKit.bezier(o * 0.45 + Vector3(0, 1.17, 0), o * 1.05 + Vector3(0, 1.16, 0), o * 1.16 + Vector3(0, 0.95 - ln * 0.4, 0), o * 1.12 + Vector3(0, 0.95 - ln, 0), 9), [0.09, 0.11, 0.115, 0.11, 0.095, 0.08, 0.07, 0.07, 0.075, 0.04], 9), Transform3D.IDENTITY])
	_p(_upper, BurntKeepKit.bunch(cape), _wax, Vector3.ZERO)
	# his head: a face the wax has nearly let go of, under a wide hat that has melted at the brim
	_head = Node3D.new()
	_head.position = Vector3(0, 1.30, 0.06)
	_upper.add_child(_head)
	_p(_head, MeshKit.column([[-0.12, 0.13, 0.13], [0.0, 0.20, 0.21], [0.18, 0.235, 0.24], [0.36, 0.21, 0.22], [0.46, 0.14, 0.14]], 18), _wax, Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:
		_p(_head, WorldProps.ball(), dark, Vector3(sx * 0.090, 0.235, 0.200), Vector3(0.050, 0.036, 0.03))
		_p(_head, WorldProps.ball(), Mats.toon(Color(1.0, 0.8, 0.4), {"emission": Color(1.6, 0.9, 0.3), "outline": 0.0}), Vector3(sx * 0.088, 0.226, 0.226), Vector3(0.017, 0.017, 0.012))
		_p(_head, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.02, 0.315, 0.225), Vector3(sx * 0.10, 0.300, 0.225), Vector3(sx * 0.18, 0.235, 0.175)]), [0.024, 0.034, 0.018], 7), _wax, Vector3.ZERO)
		_p(_head, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.02, 0.105, 0.235), Vector3(sx * 0.09, 0.075, 0.24), Vector3(sx * 0.13, -0.06, 0.22), Vector3(sx * 0.12, -0.20, 0.20)]), [0.036, 0.046, 0.034, 0.012], 8), _wax, Vector3.ZERO)
		_p(_head, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.13, 0.20, 0.20), Vector3(sx * 0.145, 0.10, 0.20), Vector3(sx * 0.14, 0.03, 0.18)]), [0.012, 0.018, 0.022], 6), _wax, Vector3.ZERO)
	_p(_head, MeshKit.tube(PackedVector3Array([Vector3(0, 0.25, 0.225), Vector3(0, 0.17, 0.285), Vector3(0, 0.115, 0.265)]), [0.026, 0.042, 0.030], 8), _wax, Vector3.ZERO)
	_p(_head, MeshKit.tube(PackedVector3Array([Vector3(-0.05, 0.045, 0.215), Vector3(0, 0.055, 0.225), Vector3(0.05, 0.045, 0.215)]), [0.008, 0.012, 0.008], 5), dark, Vector3.ZERO)
	_p(_head, MeshKit.column([[0.37, 0.46, 0.48], [0.40, 0.47, 0.49], [0.44, 0.27, 0.28], [0.72, 0.23, 0.24], [0.80, 0.16, 0.17], [0.81, 0.01, 0.01]], 22), cloth, Vector3.ZERO)
	var brim: Array = []
	brim.append([MeshKit.ring(0.46, 0.48, Vector2(0.045, 0.035), 30, 7), Transform3D(Basis.IDENTITY, Vector3(0, 0.40, 0))])
	for k in 13:
		var a: float = TAU * k / 13.0 + 0.2
		var o := Vector3(cos(a) * 0.47, 0, sin(a) * 0.49)
		var ln: float = 0.05 + 0.13 * absf(sin(k * 1.7))
		if sin(a) > 0.75:
			ln = 0.04                 # not in front of his face
		brim.append([MeshKit.tube(PackedVector3Array([o + Vector3(0, 0.42, 0), o * 1.02 + Vector3(0, 0.38, 0), o * 1.02 + Vector3(0, 0.38 - ln * 0.7, 0), o * 1.02 + Vector3(0, 0.38 - ln, 0)]), [0.030, 0.034, 0.026, 0.030], 7), Transform3D.IDENTITY])
	_p(_head, BurntKeepKit.bunch(brim), _wax, Vector3.ZERO)
	_p(_head, MeshKit.column([[0.78, 0.13, 0.13], [0.98, 0.10, 0.10], [1.0, 0.07, 0.07], [0.97, 0.02, 0.02]], 14), _wax, Vector3.ZERO)
	_flame = _fire(_head, Vector3(0, 0.98, 0), 0.52, fire)
	# the candles on his back, in two rows
	for k in 6:
		var hold := Node3D.new()
		hold.position = Vector3((-0.32 + 0.32 * (k % 3)) * (1.0 if k < 3 else 0.82), 0.98 - 0.34 * int(k / 3), -0.36 - 0.05 * int(k / 3))
		hold.rotation = Vector3(-0.55, 0, 0.18 * (1 - k % 3))
		_upper.add_child(hold)
		_p(hold, MeshKit.column([[-0.12, 0.115, 0.115], [0.0, 0.10, 0.10], [0.42 + 0.08 * (k % 2), 0.075, 0.075], [0.44 + 0.08 * (k % 2), 0.05, 0.05]], 10), _wax, Vector3.ZERO)
		_candles.append(_fire(hold, Vector3(0, 0.45 + 0.08 * (k % 2), 0), 0.26, fire))
	for sx: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(sx * 0.54, 0.96, 0.02)
		_upper.add_child(arm)
		_arms.append(arm)
		_p(arm, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(sx * 0.16, -0.36, 0.06), Vector3(sx * 0.10, -0.74, 0.34)]), [0.15, 0.12, 0.10], 10), cloth, Vector3.ZERO)
		_p(arm, MeshKit.ring(0.115, 0.115, Vector2(0.03, 0.03), 14, 6), gilt, Vector3(sx * 0.11, -0.70, 0.31)).rotation.x = 0.9
		_p(arm, WorldProps.ball(), _wax, Vector3(sx * 0.10, -0.80, 0.42), Vector3(0.10, 0.085, 0.12))
		for f in 4:
			var root := Vector3(sx * 0.10 + (f - 1.5) * 0.045, -0.81, 0.50)
			_p(arm, MeshKit.tube(PackedVector3Array([root, root + Vector3((f - 1.5) * 0.02, 0.0, 0.13), root + Vector3((f - 1.5) * 0.02, -0.08, 0.22)]), [0.032, 0.028, 0.012], 6), _wax, Vector3.ZERO)
	# the pole: a hook, and a light on the end of it
	_pole = Node3D.new()
	_pole.position = Vector3(0.10, -0.80, 0.46)
	_arms[1].add_child(_pole)
	_p(_pole, MeshKit.tube(PackedVector3Array([Vector3(0, -1.35, 0), Vector3(0, 0.6, 0), Vector3(0, 2.6, 0)]), [0.045, 0.045, 0.035], 8), Mats.toon(Color(0.30, 0.19, 0.12), {"outline": 0.010}), Vector3.ZERO)
	_p(_pole, MeshKit.tube(MeshKit.bezier(Vector3(0, 2.5, 0), Vector3(0, 3.0, 0), Vector3(0, 3.0, 0.45), Vector3(0, 2.62, 0.42), 8), [0.035, 0.035, 0.035, 0.035, 0.035, 0.03, 0.025, 0.018, 0.008], 7), gilt, Vector3.ZERO)
	_fire(_pole, Vector3(0, 2.62, 0), 0.22, fire)
	# and the stub, in its dish
	_stub = Node3D.new()
	_stub.position = Vector3(-0.10, -0.74, 0.56)
	_stub.visible = false
	_arms[0].add_child(_stub)
	_p(_stub, MeshKit.column([[0.0, 0.10, 0.10], [0.02, 0.20, 0.20], [0.06, 0.22, 0.22], [0.04, 0.17, 0.17]], 16), gilt, Vector3.ZERO)
	_p(_stub, MeshKit.column([[0.03, 0.10, 0.10], [0.13, 0.08, 0.08], [0.15, 0.03, 0.03]], 10), Mats.toon(Color(0.90, 0.34, 0.16), {"outline": 0.008}), Vector3.ZERO)
	_fire(_stub, Vector3(0, 0.15, 0), 0.30, fire)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.78, 0.44)
	_light.light_energy = 2.4
	_light.omni_range = 9.0
	_light.position = Vector3(0, 3.6, 0.9)
	add_child(_light)
	_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.85
	cap.height = 3.1
	_shape.shape = cap
	_shape.position.y = 1.55
	add_child(_shape)
	_dress = ChandlerDress.new(self)


func _p(parent: Node3D, m: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return WorldProps.part(parent, m, mat, pos, scl)


func _fire(parent: Node3D, pos: Vector3, size: float, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	for k in 3:
		var f := _p(n, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.08, 0.3, 0), Vector3(-0.05, 0.6, 0.03), Vector3(0.03 * (k - 1), 1.0, 0), 7), MeshKit.taper(8, Vector2(0.12, 0.12), Vector2(0.20, 0.20), 0.25), 8), mat, Vector3.ZERO)
		f.rotation.y = k * 2.1
		f.scale = Vector3.ONE * size
	return n


# ---------------------------------------------------------------- waking, resting, being struck

func wake() -> void:
	go("walk")


## Everything as it was, for another try.
func reset() -> void:
	stage = 1
	wicks = 6
	flame_hp = 4
	rounds = 0
	_shed_cd = 7.0
	_light_cd = 14.0
	_tend_cd = 0.0
	_soft_t = 0.0
	_target = null
	_wipe_marks()
	global_position = arena + Vector3(0, 0.05, -8.4)
	rotation.y = 0.0
	velocity = Vector3.ZERO
	_stub.visible = false
	_pole.visible = true
	if not is_in_group("enemy"):
		add_to_group("enemy")
	for s: Node3D in stands:
		s.call("set_lit", false, true)
	go("wait")


func go(s: String) -> void:
	state = s
	st = 0.0
	_struck = false


func behind(from: Node3D) -> bool:
	var d: Vector3 = (from.global_position - global_position) * Vector3(1, 0, 1)
	return d.length() > 0.05 and global_basis.z.dot(d.normalized()) < -0.15


func lit_stands() -> int:
	var n := 0
	for s: Node3D in stands:
		n += 1 if bool(s.get("lit")) else 0
	return n


func take_hit(from: Node3D, _dmg: int) -> void:
	if state in ["wait", "sleep", "hush"] or _cd > 0.0:
		return
	if from is Raised:
		_cd = 0.2
		return                           # he hardly feels it. But he knows who it is
	if stage == 1 and behind(from):
		_cd = 0.42
		_flash = 0.15
		wicks -= 1
		Sfx.play("hurt", -6.0, 0.55)
		if wicks <= 0:
			_second()
		elif state in ["walk", "stuck"]:
			go("flinch")
		return
	if stage == 2 and state == "gutter":
		_cd = 0.42
		_flash = 0.15
		flame_hp -= 1
		Sfx.play("hurt", -5.0, 0.5)
		if flame_hp <= 0:
			if rounds == 0:
				# the first time he only comes apart a little; he gets three of them lit again, and himself
				rounds = 1
				flame_hp = 4
				var n := 0
				for s: Node3D in stands:
					if n < 3:
						s.call("set_lit", true)
						n += 1
				_light_cd = 13.0
				Sfx.play("flare", -4.0, 0.7)
				go("flinch")
			else:
				_third()
		return
	_cd = 0.3
	Sfx.play("pop", -6.0, 0.5)
	if stage == 2 and behind(from) and state in ["walk", "light"]:
		go("flinch")


func _second() -> void:
	stage = 2
	remove_from_group("enemy")            # from here on whoever she raises goes for the lamps, and not for him
	flame_hp = 4
	for s: Node3D in stands:
		s.call("set_lit", true)
	rounds = 0
	_light_cd = 13.0
	Sfx.play("flare", -2.0, 0.6)
	go("flinch")
	stage_changed.emit(2)


func _third() -> void:
	stage = 3
	_wipe_marks()
	_stub.visible = true
	_pole.visible = false
	go("clutch")
	stage_changed.emit(3)


## Her breath, close by. True if that is the end of it.
func breathed_on(ally_: Raised) -> bool:
	if stage != 3 or state == "sleep":
		return false
	# (while he holds still for somebody, that somebody is near enough: he lets them drift to 6 m before he moves again)
	if ally_ == null or state != "hush" and ally_.global_position.distance_to(global_position) > 5.0:
		Sfx.play("flame", -8.0, 1.6)
		return false
	go("sleep")
	collision_layer = 0
	cue.music_cue = ""
	Sfx.play("wisp", -2.0, 0.6)
	return true


# ---------------------------------------------------------------- the frame

func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return
	_t += delta
	st += delta
	_cd = maxf(0.0, _cd - delta)
	_tend_cd = maxf(0.0, _tend_cd - delta)
	_soft_t = maxf(0.0, _soft_t - delta)
	_flash = maxf(0.0, _flash - delta)
	_wax.set_shader_parameter("emission", Color(0.7, 0.4, 0.2) if _flash > 0.0 else Color(0.06, 0.04, 0.02))
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	var to: Vector3 = (ember.global_position - global_position) * Vector3(1, 0, 1)
	var dist: float = to.length()
	var up: Raised = null
	for r in get_tree().get_nodes_in_group("raised"):
		if (r as Node3D).global_position.distance_to(arena) < 18.0:
			up = r as Raised
	var v := Vector3.ZERO
	_tick_marks(delta, ember)
	match state:
		"walk":
			_shed_cd -= delta
			if stage == 2:
				_light_cd -= delta
				if lit_stands() == 0:
					go("gutter")
					guttered += 1
					Sfx.play("wisp", 0.0, 0.4)
				elif _light_cd <= 0.0 and lit_stands() < 4:
					_stand = _dark_stand()
					go("light")
			if state == "walk" and stage == 1 and up != null and _tend_cd <= 0.0:
				_target = up
				var tt: Vector3 = (up.global_position - global_position) * Vector3(1, 0, 1)
				_turn(tt, 3.2, delta)
				v = tt.normalized() * 4.0 if tt.length() > 1.9 else Vector3.ZERO
				if tt.length() <= 2.0:
					go("tend")
					tends += 1
					# (a big man takes longer to put to bed; a child is quick, but he is not himself afterwards)
					_tend_for = 4.8 if up._tall > 2.2 else (3.0 if up._tall < 1.3 else 3.6)
					if up._tall < 1.3:
						_soft_t = 9.0
					up.life = minf(up.life, _tend_for)
					up.staying = true
			elif state == "walk":
				_turn(to, 1.45 + 0.2 * stage, delta)
				if dist > 2.6:
					v = global_basis.z * (1.7 + 0.35 * stage + LONG_STRIDE * smoothstep(5.0, 11.0, dist))
				if dist < 3.7 and st > 0.9 and global_basis.z.dot(to.normalized()) > 0.6 and _soft_t <= 0.0:
					go("raise")
					Sfx.play("stone", -12.0, 1.8)
				elif _shed_cd <= 0.0:
					_shed_cd = 13.0
					go("shed")
					_drop_marks(ember)
		"raise":
			_turn(to, 0.9, delta)
			if st > 1.25:
				go("sweep")
				Sfx.play("swing", 0.0, 0.5)
		"sweep":
			if st > 0.10 and st < 0.34 and not _struck and dist < REACH and global_basis.z.dot(to.normalized()) > 0.15 and ember.global_position.y < global_position.y + 1.6:
				if FoeKit.land_blow(ember, global_position, 1) != "":
					_struck = true
			if st > 0.42:
				go("stuck")
		"stuck":
			if st > (2.2 if stage == 1 else 1.9):
				go("walk")
		"shed":
			if st > 1.0:
				go("walk")
		"tend":
			if is_instance_valid(_target):
				_turn((_target.global_position - global_position) * Vector3(1, 0, 1), 3.0, delta)
			if st > _tend_for:
				_tend_cd = 3.0
				go("walk")
		"light":
			if _stand == null or bool(_stand.get("lit")):
				_light_cd = 9.0
				go("walk")
			else:
				var ts: Vector3 = (_stand.global_position - global_position) * Vector3(1, 0, 1)
				_turn(ts, 2.6, delta)
				if ts.length() > 2.5:
					v = ts.normalized() * 3.4
					st = minf(st, 0.0) if ts.length() > 2.7 else st
				elif st > 1.7:
					_stand.call("set_lit", true)
					relit += 1
					_light_cd = 17.0
					go("walk")
		"flinch":
			if st > 0.75:
				_light_cd = maxf(_light_cd, 5.0)
				go("walk")
		"gutter":
			if st > 10.0:
				# he gets his breath, and two of them lit
				var n := 0
				for s: Node3D in stands:
					if n < 2:
						s.call("set_lit", true)
						n += 1
				flame_hp = 4
				_light_cd = 15.0
				go("walk")
		"clutch":
			if up != null and up.global_position.distance_to(global_position) < 5.0:
				go("hush")
			else:
				_turn(to, 1.8, delta)
				v = -to.normalized() * 1.2 if dist < 4.0 and st < 3.0 else Vector3.ZERO
				if st > 3.4 and dist < 5.0:
					go("open")
				elif st > 3.4:
					v = global_basis.z * (2.2 + LONG_STRIDE * smoothstep(5.0, 11.0, dist))
		"open":
			_turn(to, 2.2, delta)
			if st > 1.5:
				go("pinch")
				Sfx.play("swing", -2.0, 0.7)
		"pinch":
			if st < 0.30 and dist > 1.6:
				v = global_basis.z * 9.0
			if not _struck and dist < 2.4 and global_basis.z.dot(to.normalized()) > 0.3:
				_struck = true
				_pinch(ember)
			if st > 1.0:
				go("clutch")
		"hush":
			if up == null or up.global_position.distance_to(global_position) > 6.0:
				go("clutch")
			else:
				_turn((up.global_position - global_position) * Vector3(1, 0, 1), 1.6, delta)
		"sleep":
			if st > 4.2 and not _struck:
				_struck = true
				slept.emit()
	var o: Vector3 = (global_position - arena) * Vector3(1, 0, 1)
	if o.length() > ROOM and v.dot(o) > 0.0:
		v -= o.normalized() * v.dot(o.normalized())
	velocity.x = move_toward(velocity.x, v.x, 14.0 * delta if state != "pinch" else 60.0 * delta)
	velocity.z = move_toward(velocity.z, v.z, 14.0 * delta if state != "pinch" else 60.0 * delta)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 20.0 * delta
	move_and_slide()
	_pose(delta)


func _turn(to: Vector3, rate: float, delta: float) -> void:
	if to.length() > 0.05:
		rotation.y = rotate_toward(rotation.y, atan2(to.x, to.z), rate * delta)


func _dark_stand() -> Node3D:
	var best: Node3D = null
	for s: Node3D in stands:
		if not bool(s.get("lit")) and (best == null or s.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = s
	return best


## Two wet fingers, and the flame that is Ember goes down to nearly nothing. Never quite to nothing.
func _pinch(ember: EmberPlayer) -> void:
	if ember.untouchable():
		return
	pinched += 1
	var take: int = clampi(GameState.hearts - 1, 0, 2)
	if take > 0:
		ember.hurt(take, global_position)
	else:
		ember._invuln = 1.0
		ember.velocity = (ember.global_position - global_position).normalized() * 6.0 + Vector3(0, 3.0, 0)


# ---------------------------------------------------------------- hot wax

func _drop_marks(ember: EmberPlayer) -> void:
	for k in 3:
		var at: Vector3 = ember.global_position + Vector3(ember.velocity.x, 0, ember.velocity.z) * 0.35 * k
		if k > 0:
			at += Vector3(cos(k * 2.4 + _t), 0, sin(k * 2.4 + _t)) * 1.7
		at.y = arena.y + 0.03
		var m: MeshInstance3D = FoeKit.blot(Color(1.0, 0.55, 0.15, 0.6))
		get_parent().add_child(m)
		m.global_position = at
		m.scale = Vector3.ONE * 1.3
		var b := _p(self, WorldProps.ball(), _wax, Vector3.ZERO)
		b.top_level = true
		b.scale = Vector3(0.22, 0.34, 0.22)
		b.global_position = global_position + Vector3(0, 3.2, 0)
		_marks.append({"m": m, "b": b, "t": -0.18 * k, "at": at, "from": global_position + Vector3(0, 3.2, 0), "hit": false})
	Sfx.play("pop", -4.0, 0.6)


func _tick_marks(delta: float, ember: EmberPlayer) -> void:
	for e: Dictionary in _marks.duplicate():
		e["t"] = float(e["t"]) + delta
		var u: float = clampf(float(e["t"]) / 1.5, 0.0, 1.0)
		(e["b"] as Node3D).global_position = (e["from"] as Vector3).lerp(e["at"], u) + Vector3(0, sin(u * PI) * 3.0, 0)
		if u >= 1.0 and not e["hit"]:
			e["hit"] = true
			Sfx.play("pop", -3.0, 0.8)
			(e["b"] as Node3D).scale = Vector3(1.0, 0.05, 1.0)
			var d: Vector3 = ember.global_position - (e["at"] as Vector3)
			if Vector2(d.x, d.z).length() < 1.05 and d.y < 1.0:
				FoeKit.land_blow(ember, e["at"], 1)
		if float(e["t"]) > 2.75:
			(e["m"] as Node).queue_free()
			(e["b"] as Node).queue_free()
			_marks.erase(e)


func _wipe_marks() -> void:
	for e: Dictionary in _marks:
		(e["m"] as Node).queue_free()
		(e["b"] as Node).queue_free()
	_marks.clear()


# ---------------------------------------------------------------- how he looks doing it

func _pose(delta: float) -> void:
	var q: float = 1.0 - exp(-9.0 * delta)
	var bend := 0.10
	var twist := 0.0
	var nod := 0.05
	var right := Vector3(-0.25, 0, 0.10)       # the pole arm
	var left := Vector3(-0.1, 0, -0.10)
	var sink := 0.0
	var pole := Vector3(0.15, 0, 0)
	var burn := 1.0
	_sway += Vector2(velocity.x, velocity.z).length() * delta * 2.2
	match state:
		"wait":
			bend = 0.35
			nod = 0.4
		"raise":
			var k: float = smoothstep(0.0, 0.6, st)
			twist = -0.9 * k
			right = Vector3(-1.5 * k, 0, 0.7 * k)
			pole = Vector3(0.9 * k, 0, -0.4 * k)
			bend = -0.12
			burn = 1.3
		"sweep":
			q = 1.0 - exp(-24.0 * delta)
			twist = 1.0
			right = Vector3(-1.5, 0, -0.3)
			pole = Vector3(1.45, 0, 0)
			bend = 0.28
		"stuck":
			twist = 0.9
			right = Vector3(-1.1, 0, -0.2)
			pole = Vector3(1.55, 0, 0)
			bend = 0.40
			nod = 0.3
		"shed":
			bend = -0.35 if st < 0.5 else 0.15
			left = Vector3(-2.4, 0, -0.3)
			right = Vector3(-1.2, 0, 0.5)
		"tend":
			bend = 1.05
			nod = 0.35
			left = Vector3(-1.0 + 0.12 * sin(st * 5.0), 0, 0.15)
			right = Vector3(-0.9 + 0.12 * sin(st * 5.0 + 1.0), 0, 0.5)
			pole = Vector3(-0.9, 0, 0.9)
		"light":
			bend = -0.10
			right = Vector3(-1.7, 0, 0) if velocity.length() < 0.5 else Vector3(-0.5, 0, 0.1)
			pole = Vector3(1.0, 0, 0) if velocity.length() < 0.5 else Vector3(0.2, 0, 0)
		"flinch":
			bend = -0.45 * (1.0 - smoothstep(0.3, 0.75, st))
			left = Vector3(-0.8, 0, -0.9)
			right = Vector3(-0.6, 0, 0.9)
			nod = -0.3
		"gutter":
			bend = 0.95
			sink = 0.55
			nod = 0.5
			left = Vector3(-1.3, 0, 0.1)
			right = Vector3(-0.5, 0, 0.4)
			burn = 0.45 + 0.15 * sin(st * 17.0)
		"clutch":
			bend = 0.42
			sink = 0.35
			left = Vector3(-0.75, 0, 0.45)
			right = Vector3(-0.85, 0, -0.55)
			burn = 0.25
		"open":
			var k: float = smoothstep(0.0, 0.5, st)
			bend = 0.05
			sink = 0.25
			left = Vector3(-0.5, 0, -0.5)
			right = Vector3(-2.3 * k, 0, 0.3 * k)
			burn = 0.4
		"pinch":
			q = 1.0 - exp(-24.0 * delta)
			bend = 0.75
			sink = 0.35
			left = Vector3(-0.3, 0, -0.6)
			right = Vector3(-1.35, 0, -0.35)
			burn = 0.4
		"hush":
			bend = 0.30
			sink = 0.45
			nod = -0.15
			left = Vector3(-1.05, 0, 0.35)
			right = Vector3(-0.5, 0, -0.2)
			burn = 0.2
		"sleep":
			var k: float = smoothstep(0.6, 3.6, st)
			bend = lerpf(0.30, 0.85, k)
			sink = lerpf(0.45, 1.05, k)
			nod = lerpf(-0.1, 0.65, k)
			left = Vector3(-0.9, 0, 0.35)
			right = Vector3(-0.8, 0, -0.45)
			burn = 0.0
	_upper.rotation.x = lerpf(_upper.rotation.x, bend + 0.02 * sin(_t * 1.3), q)
	_upper.rotation.y = lerpf(_upper.rotation.y, twist, q)
	_upper.rotation.z = 0.05 * sin(_sway)
	_head.rotation.x = lerpf(_head.rotation.x, nod - bend * 0.35, q)
	_head.rotation.z = 0.05 * sin(_t * 0.9)
	_arms[1].rotation = _arms[1].rotation.lerp(right, q)
	_arms[0].rotation = _arms[0].rotation.lerp(left, q)
	_pole.rotation = _pole.rotation.lerp(pole - Vector3(_arms[1].rotation.x + _upper.rotation.x, 0, 0) * (1.0 if state not in ["sweep", "stuck", "tend"] else 0.0) - (Vector3(_arms[1].rotation.x, 0, 0) if state in ["sweep", "stuck"] else Vector3.ZERO), q)
	_body.position.y = lerpf(_body.position.y, 0.0, q)
	_upper.position.y = lerpf(_upper.position.y, 1.55 - sink, 1.0 - exp(-4.0 * delta))
	_body.scale = Vector3(1.0 + sink * 0.10, 1.0, 1.0 + sink * 0.10)
	(_body.get_child(0) as Node3D).scale.y = (1.55 - sink) / 1.55 * 1.0
	(_body.get_child(1) as Node3D).scale.y = (1.55 - sink) / 1.55 * 1.0
	for k in 6:
		var on: bool = k < wicks if stage == 1 else (stage == 2 and state != "gutter")
		var c: Node3D = _candles[k]
		c.visible = on
		c.scale = Vector3.ONE * (0.9 + 0.12 * sin(_t * 9.0 + k * 2.0))
	_flame.visible = burn > 0.02
	_flame.scale = Vector3(burn, burn * (1.0 + 0.12 * sin(_t * 8.0)), burn)
	(_stub.get_child(2) as Node3D).visible = state != "sleep"
	(_stub.get_child(2) as Node3D).scale = Vector3.ONE * (1.0 + 0.15 * sin(_t * 10.0))
	_light.light_energy = lerpf(_light.light_energy, 0.0 if state == "sleep" else (1.1 if stage == 3 else 1.2 + 1.4 * burn), q)
	_dress.look(delta)
