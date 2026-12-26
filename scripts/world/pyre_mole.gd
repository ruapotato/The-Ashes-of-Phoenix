class_name PyreMole
extends CharacterBody3D
## The Knocker of Number Two: a mole the size of a cart, who has been trying to get some sleep. He goes about under the
## floor (a running heap of earth), stops under her (the heap swells and the pebbles jump: get off it), and comes up. The
## coal grown into his back turns any blade. But he always sits up for a while to sniff for her, and if there is blue air
## where he is sitting, and somebody sets it off, over he goes on his back with his feet in the air.
## Nine blows, three to a tumble. He is not killed. He has had enough, sneezes, and leaves through the wall.

signal beaten

const HP := 9
const PER_TUMBLE := 3
const UNDER := -3.1
const DIG := 4.5
const TELL := 0.85
const SIT := 3.3
const DAZE := 5.2

var music_cue := "combat"
var hp := HP
var state := "sleep"
var home := Vector3.ZERO
var ring := 9.0                      # how far from home he will go
var st := 0.0
var tumbles := 0
var _left := PER_TUMBLE
var _hurt := 0.0
var _hold: Node3D                    # all of him, that goes up and down through the floor
var _body: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _nose: Node3D
var _mound: Node3D
var _clods: Array[MeshInstance3D] = []
var _skin: ShaderMaterial
var _shape: CollisionShape3D
var _dirt: CPUParticles3D
var _t := 0.0
var _hit_done := false
var _exit := Vector3.ZERO


func _init() -> void:
	add_to_group("enemy")
	collision_layer = 1
	collision_mask = 1
	_skin = Mats.toon(Color.WHITE, {"outline": 0.018, "rim": 0.3, "shade_soft": 0.1})
	_hold = Node3D.new()
	add_child(_hold)
	_body = FoeKit.pivot(_hold, Vector3(0, 0.95, 0))
	var fur := Color(0.21, 0.185, 0.22)
	var fur2 := Color(0.34, 0.29, 0.31)
	var coal := Color(0.10, 0.095, 0.115)
	var pink := Color(0.90, 0.56, 0.52)
	var claw := Color(0.92, 0.86, 0.72)
	FoeKit.part(_body, FoeKit.shape("py_mole_body", func() -> Array:
		var b: Array = []
		b.append(FoeKit.lump(Vector3(0, 0.15, 0), Vector3(1.20, 1.42, 1.12), fur, fur2, 0.05, 4))
		b.append(FoeKit.lump(Vector3(0, -0.45, 0.05), Vector3(1.38, 0.86, 1.25), fur, fur, 0.05, 6))
		b.append(FoeKit.lump(Vector3(0, -0.05, 0.62), Vector3(0.82, 1.0, 0.62), fur2, Color(0.50, 0.42, 0.40), 0.04, 5))
		# coal and clinker, grown into his back like slates on a roof
		for i in 26:
			var a: float = PI + (fposmod(i * 0.382, 1.0) - 0.5) * 3.3
			var h: float = -0.7 + 2.0 * float(i) / 26.0
			var r: float = 1.16 * sqrt(maxf(0.05, 1.0 - pow((h - 0.05) / 1.62, 2.0))) + 0.05
			var s: float = 0.25 + 0.13 * sin(i * 2.7)
			b.append(FoeKit.bit(MeshKit.gem(5, 0.5, 0.42, 0.4, 0.2), Vector3(sin(a) * r, h, cos(a) * r * 0.95), Vector3(s * 1.7, s, s * 1.7), Vector3(0.9 * cos(a), a, -0.9 * sin(a)), coal, Color(0.22, 0.20, 0.24)))
		for i2 in 22:                     # tufts, so that he is not an egg
			var a2: float = i2 * 2.4
			var y2: float = -0.8 + 1.7 * i2 / 22.0
			var o := Vector3(sin(a2) * 1.14, y2, cos(a2) * 1.08) * (1.0 - 0.10 * absf(y2))
			b.append(FoeKit.blade(o, o * 1.14 + Vector3(0, -0.24, 0), 0.10, fur, fur2, Vector3(0, -0.02, 0), Vector3(cos(a2), 0, -sin(a2)), 0.03))
		return b), _skin)
	_head = FoeKit.pivot(_body, Vector3(0, 1.02, 0.42))
	FoeKit.part(_head, FoeKit.shape("py_mole_head", func() -> Array:
		var b: Array = []
		b.append(FoeKit.lump(Vector3(0, 0.10, 0.05), Vector3(0.72, 0.62, 0.70), fur, fur2, 0.04, 8))
		b.append(FoeKit.lump(Vector3(0, -0.02, 0.60), Vector3(0.40, 0.36, 0.52), fur2, Color(0.46, 0.37, 0.36), 0.03, 9))
		b.append(FoeKit.lump(Vector3(0, -0.28, 0.52), Vector3(0.26, 0.10, 0.36), Color(0.62, 0.34, 0.34), pink, 0.02, 9))
		for sx: float in [-1.0, 1.0]:
			# eyes screwed shut, and eyebrows about it
			b.append(FoeKit.stick(Vector3(sx * 0.24, 0.27, 0.60), Vector3(sx * 0.42, 0.24, 0.50), 0.022, 0.018, Color(0.05, 0.04, 0.05), Vector3(0, -0.035, 0.02), 5))
			b.append(FoeKit.blade(Vector3(sx * 0.20, 0.40, 0.58), Vector3(sx * 0.50, 0.44, 0.42), 0.06, Color(0.62, 0.58, 0.56), Color(0.80, 0.77, 0.74), Vector3(0, 0.05, 0.02), Vector3.UP, 0.025))
			b.append(FoeKit.lump(Vector3(sx * 0.62, 0.22, -0.02), Vector3(0.10, 0.13, 0.08), pink, fur, 0.05, 3))
			for k in 4:                    # whiskers
				b.append(FoeKit.stick(Vector3(sx * 0.26, -0.06 + 0.05 * k, 0.88), Vector3(sx * (0.72 + 0.05 * k), -0.16 + 0.13 * k, 1.02), 0.009, 0.004, Color(0.86, 0.84, 0.82), Vector3(0, 0.04, 0.03), 4))
		return b), _skin)
	_nose = FoeKit.pivot(_head, Vector3(0, 0.0, 1.10))
	FoeKit.part(_nose, FoeKit.shape("py_mole_nose", func() -> Array:
		var b: Array = [FoeKit.lump(Vector3.ZERO, Vector3(0.17, 0.15, 0.12), pink, pink.lightened(0.2), 0.03, 2)]
		for k in 12:                       # the star
			var a: float = TAU * k / 12.0
			var o := Vector3(cos(a), sin(a), 0)
			b.append(FoeKit.stick(o * 0.12 + Vector3(0, 0, 0.03), o * (0.30 + 0.04 * (k % 2)) + Vector3(0, 0, 0.12), 0.040, 0.024, pink, o * 0.03, 6, pink.lightened(0.25)))
		for sx: float in [-0.06, 0.06]:
			b.append(FoeKit.lump(Vector3(sx, 0.01, 0.115), Vector3(0.030, 0.038, 0.02), Color(0.25, 0.08, 0.09)))
		return b), _skin)
	# somebody's tin hat, a long time ago
	var hat := FoeKit.pivot(_head, Vector3(0.10, 0.60, -0.02))
	hat.rotation = Vector3(-0.12, 0.3, -0.22)
	hat.scale = Vector3.ONE * 1.25
	PyreTown.hat_mesh(hat)
	for sx2: float in [-1.0, 1.0]:
		var arm := FoeKit.pivot(_body, Vector3(sx2 * 0.98, 0.30, 0.42))
		FoeKit.part(arm, FoeKit.shape("py_mole_arm%d" % int(sx2), func() -> Array:
			var b: Array = []
			b.append(FoeKit.stick(Vector3.ZERO, Vector3(sx2 * 0.42, -0.10, 0.34), 0.34, 0.25, fur, Vector3(sx2 * 0.08, 0.04, 0), 9, fur2))
			b.append(FoeKit.lump(Vector3(sx2 * 0.62, -0.10, 0.52), Vector3(0.40, 0.17, 0.42), pink, pink.darkened(0.1), 0.05, 5, Vector3(0.35, 0, -sx2 * 0.5)))
			for k in 5:
				var f: float = (k - 2) * 0.17
				var root := Vector3(sx2 * (0.74 + 0.05 * absf(k - 2.0)), -0.12, 0.62 + f)
				b.append(FoeKit.stick(root, root + Vector3(sx2 * 0.42, -0.16, 0.20 + f * 0.7), 0.075, 0.012, claw, Vector3(0, 0.07, 0), 6, claw.darkened(0.3)))
			return b), _skin)
		_arms.append(arm)
		var foot := FoeKit.pivot(_body, Vector3(sx2 * 0.62, -0.82, 0.75))
		FoeKit.part(foot, FoeKit.shape("py_mole_foot%d" % int(sx2), func() -> Array:
			var b: Array = [FoeKit.lump(Vector3(0, 0, 0.22), Vector3(0.25, 0.15, 0.40), pink, pink.lightened(0.1), 0.04, 5)]
			for k in 4:
				var x: float = (k - 1.5) * 0.11
				b.append(FoeKit.stick(Vector3(x, 0.0, 0.54), Vector3(x * 1.3, -0.05, 0.76), 0.042, 0.010, claw, Vector3(0, 0.03, 0), 5))
			return b), _skin)
		_feet.append(foot)
	# the running heap
	_mound = Node3D.new()
	add_child(_mound)
	FoeKit.part(_mound, WorldProps.mesh("py_molehill", func() -> Mesh: return MeshKit.blob(14, 0.26, 2.6, 0.8)), PyreKit.mat("soil"), Vector3.ZERO, Vector3(1.35, 0.52, 1.35))
	for k2 in 14:
		var a4: float = k2 * 2.4
		_clods.append(FoeKit.part(_mound, PyreKit._stone_mesh(k2), PyreKit.mat("rock_plain" if k2 % 3 else "soil"), Vector3(cos(a4), 0, sin(a4)) * (0.75 + 0.07 * k2) + Vector3(0, 0.10, 0), Vector3.ONE * (0.12 + 0.07 * PyreKit.rnd(k2)), Vector3(k2, a4, 0)))
	_dirt = PyreKit.motes(Color(0.34, 0.26, 0.22), 40, 4.0, 0.34, 0.8)
	_dirt.gravity = Vector3(0, -9.0, 0)
	_dirt.emission_sphere_radius = 0.9
	add_child(_dirt)
	_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 1.05
	cap.height = 2.7
	_shape.shape = cap
	_shape.position.y = 1.25
	add_child(_shape)
	_go("sleep")


func _go(next: String) -> void:
	state = next
	st = 0.0
	_hit_done = false
	var out: bool = next in ["up", "sit", "daze", "roll", "sneeze"]
	_shape.set_deferred("disabled", not out)
	collision_layer = 1 if out else 0


## What her blade and bolts do: nothing, unless he is on his back.
func take_hit(_from: Node3D, dmg: int) -> void:
	if _hurt > 0.0 or hp <= 0:
		return
	if state != "daze":
		if state == "sit" or state == "up":
			Sfx.play("block", -6.0, 0.6)
			_hurt = 0.2
		return
	var n: int = mini(dmg, _left)
	hp -= n
	_left -= n
	_hurt = 0.32
	Sfx.play("hit", -4.0, 0.7)
	if hp <= 0:
		_go("sneeze")
		Sfx.play("quest", -8.0, 0.8)
	elif _left <= 0:
		_go("roll")


## Blue air went off at `at`: is he in it?
func blast(at: Vector3, reach: float) -> bool:
	var d: Vector3 = at - global_position
	if not state in ["up", "sit"] or Vector2(d.x, d.z).length() > reach + 1.2:
		return false
	tumbles += 1
	_left = PER_TUMBLE
	_go("daze")
	Sfx.play("stone", -3.0, 0.6)
	return true


func wake() -> void:
	if state == "sleep" and hp > 0:
		_go("dig")


## She has gone: he goes back to where he was, and starts again.
func settle() -> void:
	if hp > 0 and state != "sleep":
		hp = HP
		global_position = home
		_go("sleep")


func leave_by(p: Vector3) -> void:
	_exit = p


func _physics_process(delta: float) -> void:
	if GameState.message_text != "" and state != "sleep":
		return
	_t += delta
	st += delta
	_hurt = maxf(0.0, _hurt - delta)
	_skin.set_shader_parameter("emission", Color(0.9, 0.5, 0.3) if _hurt > 0.12 and state in ["daze", "roll", "sneeze"] else Color.BLACK)
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	var to: Vector3 = ember.global_position - global_position
	to.y = 0.0
	var dist: float = to.length()
	var up := UNDER                       # how far out of the ground he is
	var heap := 0.0
	var tip := 0.0                        # over on his back
	match state:
		"sleep":
			heap = 0.55 + 0.05 * sin(_t * 1.6)
			PyreKit.wake(_dirt, false)
		"dig":
			heap = 0.85 + 0.12 * sin(_t * 17.0)
			PyreKit.wake(_dirt, true)
			var want: Vector3 = ember.global_position
			var off: Vector3 = want - home
			off.y = 0
			if off.length() > ring:
				want = home + off.normalized() * ring
			var way: Vector3 = want - global_position
			way.y = 0
			var step: float = DIG * delta * clampf(st * 1.6, 0.15, 1.0)
			if way.length() > 0.05:
				global_position += way.normalized() * minf(step, way.length())
				rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), 1.0 - exp(-6.0 * delta))
			if fmod(st, 0.42) < delta:
				Sfx.play("stone", -16.0, 1.6)
			if (st > 1.5 and way.length() < 0.35) or st > 5.5:
				_go("tell")
				Sfx.play("stone", -5.0, 0.55)
		"tell":
			heap = lerpf(1.0, 1.75, st / TELL) + 0.10 * sin(_t * 44.0)
			for i in _clods.size():
				_clods[i].position.y = 0.10 + absf(sin(_t * 23.0 + i * 1.7)) * 0.4 * st / TELL
			if st >= TELL:
				_go("up")
				Sfx.play("shatter", -5.0, 0.5)
		"up":
			var k: float = clampf(st / 0.34, 0.0, 1.0)
			up = lerpf(UNDER, 0.0, 1.0 - pow(1.0 - k, 3.0)) + sin(k * PI) * 0.45
			heap = 1.5
			if not _hit_done and st > 0.05:
				_hit_done = true
				FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.36, 0.28, 0.24), 34, 5.0, 0.5)
				if dist < 2.15:
					ember.hurt(1, global_position)
			if st > 0.45:
				_go("sit")
		"sit":
			up = 0.0
			heap = 1.4
			PyreKit.wake(_dirt, false)
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z) + sin(_t * 1.9) * 0.5, 1.0 - exp(-2.2 * delta))
			if st > SIT:
				_go("down")
		"daze":
			up = 0.0
			heap = 1.2
			tip = clampf(st / 0.4, 0.0, 1.0) * clampf((DAZE + 0.4 - st) / 0.4, 0.0, 1.0)
			if st > DAZE:
				_go("roll")
		"roll":
			up = 0.0
			heap = 1.3
			tip = clampf(1.0 - st / 0.5, 0.0, 1.0)
			if st > 0.6:
				_go("down")
		"down":
			up = lerpf(0.0, UNDER, clampf(st / 0.6, 0.0, 1.0))
			heap = 1.4
			PyreKit.wake(_dirt, true)
			if st > 0.9:
				_go("dig")
		"sneeze":
			heap = 1.2
			tip = clampf(1.0 - st / 0.6, 0.0, 1.0)
			up = 0.0
			if st > 1.3 and not _hit_done:
				_hit_done = true
				Sfx.play("wisp", -2.0, 1.7)
				Sfx.play("pop", -2.0, 0.5)
				FoeKit.puff_in(get_parent(), _nose.global_position, Color(0.8, 0.85, 0.9), 26, 5.0, 0.2)
			if st > 2.3:
				_go("leave")
		"leave":
			var k2: float = clampf(st / 0.6, 0.0, 1.0)
			up = lerpf(0.0, UNDER, k2)
			heap = 0.95 + 0.1 * sin(_t * 17.0)
			PyreKit.wake(_dirt, true)
			if st > 0.6:
				var w: Vector3 = _exit - global_position
				w.y = 0
				global_position += w.normalized() * minf(7.0 * delta, w.length())
				if w.length() < 0.4:
					_go("gone")
					visible = false
					remove_from_group("enemy")
					PyreKit.wake(_dirt, false)
					beaten.emit()
		"gone":
			return
	_hold.position.y = up
	_hold.visible = up > UNDER + 0.05
	_mound.scale = Vector3.ONE * maxf(heap, 0.01) if state != "gone" else Vector3.ONE * 0.01
	_pose(delta, tip)


func _pose(delta: float, tip: float) -> void:
	var soft: float = 1.0 - exp(-10.0 * delta)
	# over backwards, and sunk a little less, so that he lies on the floor and not in it
	_hold.rotation.x = -tip * 1.42
	_hold.position.y += tip * 0.98
	_hold.position.z = tip * 1.15
	var sniff: float = sin(_t * 15.0) * 0.09 if state == "sit" else 0.0
	var head := Vector3(-0.28 if state == "sit" else (0.35 if state == "dig" else 0.0), sin(_t * 1.9) * 0.35 if state == "sit" else 0.0, 0.0)
	if state == "daze":
		head = Vector3(-0.2, sin(_t * 6.0) * 0.25, sin(_t * 4.0) * 0.2)
	elif state == "sneeze":
		head = Vector3(-0.75 if st < 1.25 else 0.55, 0, 0)
	_head.rotation = _head.rotation.lerp(head, soft)
	_nose.scale = Vector3.ONE * (1.0 + sniff)
	_nose.rotation.z = sin(_t * 9.0) * 0.15 if state == "sit" else 0.0
	for i in 2:
		var s: float = -1.0 if i == 0 else 1.0
		var a := Vector3(0.25, 0, 0)
		var f := 0.0
		match state:
			"up":
				a = Vector3(-1.5, 0, s * 0.5)
			"sit":
				a = Vector3(0.45 + 0.10 * sin(_t * 3.0 + i), s * -0.35, -s * 0.15)
			"daze":
				a = Vector3(-1.0 + 0.45 * sin(_t * 11.0 + i * 2.4), 0, s * (0.35 + 0.25 * cos(_t * 9.0 + i)))
				f = -0.6 + 0.6 * sin(_t * 12.0 + i * PI)
			"sneeze":
				a = Vector3(-0.9 if st < 1.25 else 0.7, 0, 0)
			"down", "leave":
				a = Vector3(1.0 + 0.8 * sin(_t * 24.0 + i * PI), 0, 0)
		_arms[i].rotation = _arms[i].rotation.lerp(a, soft)
		_feet[i].rotation.x = lerpf(_feet[i].rotation.x, f, soft)
