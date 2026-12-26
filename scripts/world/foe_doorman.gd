class_name FoeDoorman
extends FoeKit
## A doorman: somebody who stood behind a door while a house burned, and has gone on standing behind it.
## Nothing gets through the door, and he keeps it between himself and Ember; but he is slow to turn. Go
## round him. Or stay in front until he heaves it up and lets it fall: the door lies flat for a while after
## that, and he is bent double over it, trying to pick it up.

const FALL_LONG := 2.9
const FALL_WIDE := 1.0

var _door: Node3D           # hinged at the foot
var _man: Node3D
var _hatch: Node3D
var _peep: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _ring: Node3D
var _stride := 0.0
var _knock := 0.0
var _peek := 0.0
var _struck := false
var _tilt := 0.0


func _init() -> void:
	super()
	hp = 4
	notice = 11.0
	leash = 20.0
	stones = Vector2i(2, 4)
	five_chance = 0.5
	var char_ := Color(0.23, 0.19, 0.18)
	var plank := Color(0.42, 0.30, 0.22)
	var iron := Color(0.36, 0.35, 0.40)
	var ash := Color(0.60, 0.57, 0.58)
	var soot := Color(0.30, 0.28, 0.31)
	_door = pivot(body, Vector3(0, 0.06, 0.42))
	part(_door, shape("doorman_door", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 8
		var b: Array = []
		# five warped planks, burnt away unevenly along the top, never quite the same length
		for i in 5:
			var x: float = (i - 2) * 0.262
			var top: float = 2.15 + 0.20 * cos((i - 2) * 0.75) + g.randf_range(-0.10, 0.06) - (0.34 if i == 4 else 0.0)
			var low: float = g.randf_range(-0.03, 0.05)
			for half in 2:
				# the peephole plank is in two parts, with a gap where the hatch goes
				var y0: float = low if half == 0 else (1.62 if i == 2 else 1.2)
				var y1: float = (1.36 if i == 2 else 1.2) if half == 0 else top
				var m: ArrayMesh = MeshKit.round_box(Vector3(0.25, y1 - y0, 0.11), 0.03, 0.022, 60 + i * 2 + half)
				b.append(bit(m, Vector3(x, (y0 + y1) * 0.5, g.randf_range(-0.012, 0.012)), Vector3.ONE, Vector3(0, 0, g.randf_range(-0.012, 0.012)), plank.lerp(char_, 0.25 + 0.5 * g.randf()) if half == 0 else char_.lerp(plank, 0.12 + g.randf() * 0.2)))
			for c in 3:     # splits in the grain
				var cx: float = x + g.randf_range(-0.08, 0.08)
				var cy: float = g.randf_range(0.2, 1.0)
				b.append(stick(Vector3(cx, cy, 0.052), Vector3(cx + g.randf_range(-0.03, 0.03), cy + g.randf_range(0.18, 0.4), 0.052), 0.009, 0.004, Color(0.10, 0.07, 0.07), Vector3(0.012, 0, 0), 4))
			b.append(blade(Vector3(x - 0.05, top - 0.08, 0), Vector3(x + g.randf_range(-0.06, 0.06), top + g.randf_range(0.10, 0.22), 0), 0.07, char_, Color(0.12, 0.10, 0.10), Vector3(0.02, 0, 0), Vector3.RIGHT, 0.04, 0.2))
		for y: float in [0.34, 1.14, 1.88]:
			b.append(bit(MeshKit.round_box(Vector3(1.32 if y < 1.8 else 1.10, 0.13, 0.05), 0.02, 0.012, 7), Vector3(0.0 if y < 1.8 else -0.10, y, 0.075), Vector3.ONE, Vector3(0, 0, 0.012), iron))
			for i in 5:
				b.append(lump(Vector3((i - 2) * 0.262 - (0.05 if y > 1.8 else 0.0), y, 0.105), Vector3(0.034, 0.034, 0.022), iron.lightened(0.2)))
			b.append(stick(Vector3(-0.66, y, 0.06), Vector3(-0.80, y, -0.06), 0.045, 0.045, iron.darkened(0.2)))
		b.append(bit(MeshKit.round_box(Vector3(0.17, 0.27, 0.04), 0.02, 0.0, 9), Vector3(0.46, 0.86, 0.075), Vector3.ONE, Vector3.ZERO, iron))
		b.append(lump(Vector3(0.46, 0.89, 0.098), Vector3(0.026, 0.026, 0.012), Color(0.03, 0.02, 0.03)))
		b.append(stick(Vector3(0.46, 0.87, 0.098), Vector3(0.46, 0.79, 0.098), 0.014, 0.018, Color(0.03, 0.02, 0.03), Vector3.ZERO, 4))
		b.append(lump(Vector3(0, 0.98, 0.10), Vector3(0.10, 0.10, 0.05), iron))
		# the frame's stub of threshold
		b.append(bit(MeshKit.round_box(Vector3(1.42, 0.09, 0.22), 0.03, 0.02, 15), Vector3(0, 0.0, 0), Vector3.ONE, Vector3.ZERO, char_))
		return b), skin)
	_ring = pivot(_door, Vector3(0, 0.96, 0.15))
	part(_ring, shape("doorman_ring", func() -> Array: return [bit(MeshKit.ring(0.13, 0.13, Vector2(0.022, 0.022), 18, 6), Vector3(0, -0.12, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0), iron.lightened(0.25))]), skin)
	# the hatch he looks through, and what looks through it
	_peep = pivot(_door, Vector3(0, 1.49, 0.0))
	part(_peep, shape("doorman_dark", func() -> Array: return [bit(MeshKit.round_box(Vector3(0.25, 0.25, 0.04), 0.01, 0.0, 2), Vector3(0, 0, -0.03), Vector3.ONE, Vector3.ZERO, Color(0.02, 0.015, 0.02))], 0.0), skin)
	var eye := Mats.toon(Color(1.0, 0.75, 0.4), {"emission": Color(1.9, 0.8, 0.18), "outline": 0.0})
	for sx: float in [1.0, -1.0]:
		part(_peep, WorldProps.ball(), eye, Vector3(sx * 0.052, 0.01, 0.0), Vector3(0.026, 0.036, 0.02))
	_hatch = pivot(_door, Vector3(0, 1.62, 0.062))
	part(_hatch, shape("doorman_hatch", func() -> Array: return [bit(MeshKit.round_box(Vector3(0.27, 0.27, 0.035), 0.02, 0.01, 3), Vector3(0, -0.135, 0), Vector3.ONE, Vector3.ZERO, plank.lerp(char_, 0.5)), lump(Vector3(0, -0.20, 0.03), Vector3.ONE * 0.022, iron.lightened(0.2))]), skin)
	# the man: a drift of ash in the shape of a stooping one, in what is left of his coat
	_man = pivot(body, Vector3(0, 0, -0.02))
	part(_man, shape("doorman_man", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 77
		var b: Array = [bit(MeshKit.column([[0.52, 0.30, 0.22], [0.72, 0.31, 0.24], [1.0, 0.27, 0.22], [1.25, 0.33, 0.24], [1.42, 0.30, 0.22], [1.52, 0.14, 0.14]], 14), Vector3.ZERO, Vector3.ONE, Vector3(0.10, 0, 0), soot, ash)]
		b.append(lump(Vector3(0, 1.38, -0.12), Vector3(0.36, 0.20, 0.26), soot.lightened(0.05), soot, 0.14))
		for i in 13:       # coat tails
			var a: float = TAU * i / 13.0
			b.append(blade(Vector3(sin(a) * 0.28, 0.98, cos(a) * 0.20), Vector3(sin(a) * 0.40, 0.30 + g.randf_range(-0.10, 0.14), cos(a) * 0.33 - 0.05), 0.12, soot, soot.darkened(0.4), Vector3(sin(a) * 0.05, 0, cos(a) * 0.05), Vector3(cos(a), 0, -sin(a)), 0.025, 0.7))
		for i in 4:
			b.append(lump(Vector3(0.0, 0.80 + i * 0.16, 0.245 + 0.015 * i), Vector3.ONE * 0.024, Color(0.78, 0.62, 0.30)))
		return b), skin)
	var head: Node3D = pivot(_man, Vector3(0, 1.54, 0.03))
	part(head, shape("doorman_head", func() -> Array:
		var b: Array = [lump(Vector3(0, 0.14, 0), Vector3(0.17, 0.21, 0.18), ash.lightened(0.12), ash.darkened(0.1), 0.12, 5)]
		for sx: float in [1.0, -1.0]:
			b.append(lump(Vector3(sx * 0.07, 0.16, 0.145), Vector3(0.050, 0.060, 0.04), Color(0.05, 0.03, 0.04)))
			b.append(blade(Vector3(sx * 0.03, 0.02, 0.17), Vector3(sx * 0.17, -0.04, 0.13), 0.035, ash.lightened(0.2), ash, Vector3(0, 0.03, 0.02), Vector3.UP, 0.02))     # what a moustache leaves
		b.append(lump(Vector3(0, 0.08, 0.18), Vector3(0.035, 0.055, 0.05), ash))
		# a flat cap with a brass badge
		b.append(bit(MeshKit.column([[0.0, 0.18, 0.19], [0.05, 0.19, 0.20], [0.09, 0.235, 0.245], [0.14, 0.22, 0.23], [0.16, 0.10, 0.10]], 16), Vector3(0, 0.25, -0.01), Vector3.ONE, Vector3(-0.08, 0, 0.05), Color(0.30, 0.14, 0.13), Color(0.46, 0.20, 0.17)))
		b.append(blade(Vector3(0, 0.27, 0.12), Vector3(0, 0.23, 0.34), 0.17, Color(0.12, 0.09, 0.10), Color(0.08, 0.06, 0.07), Vector3(0, 0.02, 0)))
		b.append(lump(Vector3(0.01, 0.32, 0.20), Vector3(0.038, 0.038, 0.018), Color(0.92, 0.72, 0.30)))
		return b), skin)
	for sx: float in [1.0, -1.0]:
		part(head, WorldProps.ball(), eye, Vector3(sx * 0.07, 0.165, 0.178), Vector3(0.020, 0.024, 0.012))
		var arm: Node3D = pivot(_man, Vector3(sx * 0.32, 1.34, -0.02))
		part(arm, shape("doorman_arm_%d" % int(sx), func() -> Array:
			var elbow := Vector3(sx * 0.22, -0.30, 0.02)
			var hand := Vector3(sx * 0.325, -0.34, 0.48)
			var b: Array = [stick(Vector3.ZERO, elbow, 0.105, 0.085, soot, Vector3(sx * 0.04, 0.02, 0), 9), stick(elbow, hand, 0.085, 0.060, soot, Vector3(sx * 0.03, 0, 0), 9, ash), lump(elbow, Vector3.ONE * 0.088, soot)]
			b.append(bit(MeshKit.ring(0.07, 0.07, Vector2(0.03, 0.02), 12, 5), hand - Vector3(0, 0, 0.05), Vector3.ONE, Vector3(PI * 0.5, 0, 0), Color(0.46, 0.20, 0.17)))
			for f in 4:     # fingers, hooked round the edge of the door
				var y: float = 0.09 - f * 0.06
				b.append(stick(hand + Vector3(0, y, -0.02), hand + Vector3(-sx * 0.02, y, 0.12), 0.030, 0.027, ash, Vector3.ZERO, 6))
				b.append(stick(hand + Vector3(-sx * 0.02, y, 0.12), hand + Vector3(-sx * 0.15, y - 0.01, 0.135), 0.027, 0.018, ash.lightened(0.1), Vector3(0, 0, 0.012), 6))
			return b), skin)
		_arms.append(arm)
		var leg: Node3D = pivot(_man, Vector3(sx * 0.15, 0.60, 0))
		part(leg, shape("doorman_leg_%d" % int(sx), func() -> Array: return [stick(Vector3.ZERO, Vector3(sx * 0.02, -0.50, 0.0), 0.11, 0.075, soot, Vector3(0, 0, 0.04), 9), lump(Vector3(sx * 0.03, -0.54, 0.08), Vector3(0.10, 0.07, 0.19), Color(0.14, 0.11, 0.12), Color(0.08, 0.06, 0.07))]), skin)
		_legs.append(leg)
	collider(capsule_shape(0.46, 1.9), Vector3(0, 0.95, 0.10))


## The door stops everything that comes from in front of him, while it is up.
func armour(from: Node3D, dmg: int) -> int:
	if state == "heave":
		return dmg
	var side: Vector3 = from.global_position - global_position
	side.y = 0.0
	return 0 if in_front(side, 0.12) else dmg


func turned(from: Node3D) -> void:
	Sfx.play("step_wood", 0.0, 0.55)
	Sfx.play("block", -14.0, 0.5)
	_knock = 1.0
	_peek = 1.1           # somebody at the door?
	var ember: EmberPlayer = from as EmberPlayer
	if ember and ember.global_position.distance_to(global_position) < 2.4:
		var away: Vector3 = ember.global_position - global_position
		away.y = 0.0
		ember.velocity += away.normalized() * 4.0
	if state == "idle":
		go("come")


func felt(from: Node3D, _dmg: int) -> void:
	Sfx.play("hurt", -14.0, 0.6)
	if state != "heave":
		shove(from, 4.0, 2.0)
		if state != "come":
			go("come")


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	var level: bool = absf(ember.global_position.y - global_position.y) < 1.6
	_peek = maxf(0.0, _peek - delta)
	match state:
		"idle":
			stand(delta)
			if wants(ember, dist):
				go("come")
				_peek = 1.4
				Sfx.play("step_wood", -4.0, 0.7)
		"come":
			if not wants(ember, dist, true):
				go("home")
			elif _hurt > 0.0:
				stand(delta, 8.0)
			else:
				turn(to, 1.35, delta)
				walk(to, 1.9 if dist > 1.7 and in_front(to, 0.3) else 0.0, delta)
				if dist < 2.3 and level and in_front(to, 0.82) and st > 0.7:
					go("rear")
					_struck = false
					Sfx.play("stone", -12.0, 1.5)
		"rear":
			stand(delta)
			if st < 0.45:
				turn(to, 0.9, delta)
			if st > 0.85:
				go("fall")
				Sfx.play("swing", -5.0, 0.45)
		"fall":
			stand(delta)
			if st > 0.14 and not _struck:
				_struck = true
				Sfx.play("stone", -4.0, 1.9)
				Sfx.play("step_wood", 0.0, 0.4)
				for i in 3:
					puff(global_position + global_basis.z * (0.9 + i * 0.7) + Vector3(0, 0.1, 0), Color(0.55, 0.52, 0.5), 9, 2.6, 0.2)
				var there: Vector3 = global_transform.affine_inverse() * ember.global_position
				if absf(there.x) < FALL_WIDE and there.z > -0.2 and there.z < FALL_LONG and absf(there.y) < 1.4:
					strike(ember, global_position)
			if st > 0.3:
				go("heave")
		"heave":
			stand(delta)
			if st > 2.0:
				go("come")
				Sfx.play("step_wood", -4.0, 0.8)
		"home":
			if wants(ember, dist):
				go("come")
			elif walk_home(1.9, delta):
				go("idle")
	fall(delta)


func pose(delta: float) -> void:
	var run: float = Vector2(velocity.x, velocity.z).length()
	_stride += run * delta * 4.6
	var sw: float = sin(_stride) * minf(1.0, run)
	var tilt: float = 0.05 + absf(sw) * 0.03         # of the door: 0 upright, PI/2 flat on its face
	var rate := 12.0
	var stoop := 0.12
	var drop_ := 0.0
	var arm := 0.0
	var back := 0.0
	match state:
		"rear":
			var k: float = smoothstep(0.0, 0.6, st)
			tilt = -0.42 * k
			stoop = -0.35 * k
			arm = -0.25 * k
			back = -0.34 * k
			drop_ = 0.10 * k + sin(t * 38.0) * 0.014 * k
		"fall":
			tilt = PI * 0.5 - 0.06
			rate = 32.0
			stoop = 0.7
			arm = -0.9
		"heave":
			var tug: float = maxf(0.0, sin(st * 7.0))
			tilt = PI * 0.5 - 0.06 - tug * 0.10
			if st > 1.6:
				tilt = lerpf(PI * 0.5 - 0.06, 0.05, smoothstep(1.6, 2.0, st))
				rate = 30.0
			stoop = 1.0 - tug * 0.16 if st < 1.7 else 0.3
			arm = -0.35
			drop_ = -0.10
	_tilt = near_to(_tilt, tilt, rate, delta)
	_knock = maxf(0.0, _knock - delta * 3.5)
	var jolt: float = sin(_knock * 30.0) * _knock
	_door.rotation = Vector3(_tilt - _knock * 0.09, 0, sw * 0.05 + jolt * 0.02)
	_door.position = Vector3(0, 0.06 + maxf(0.0, drop_) + absf(sw) * 0.06, 0.42)
	_ring.rotation.x = -_tilt * (1.0 if _tilt < 0.5 else 0.0) - absf(jolt) * 0.9 - absf(sw) * 0.15
	var shut: float = 1.0 if (_peek > 0.0 or state == "come" and fmod(t, 5.0) < 1.2) and state != "fall" and state != "heave" else 0.0
	_hatch.rotation.x = near_to(_hatch.rotation.x, -2.3 * shut, 16.0, delta)
	_peep.scale.y = 0.15 if fmod(t, 2.9) < 0.1 else 1.0
	_man.rotation.x = near_to(_man.rotation.x, stoop, rate, delta)
	_man.rotation.z = near_to(_man.rotation.z, -sw * 0.06, 12.0, delta)
	_man.position.y = near_to(_man.position.y, minf(drop_, 0.0) + absf(cos(_stride)) * 0.04 * minf(1.0, run), 14.0, delta)
	_man.position.z = near_to(_man.position.z, back - 0.02, rate, delta)
	if _hurt > 0.0:
		_man.rotation.x -= 0.09
		_man.position.y += 0.02
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		_arms[i].rotation.x = near_to(_arms[i].rotation.x, arm - _man.rotation.x * 0.8, rate, delta)
		_legs[i].rotation.x = sw * sx * 0.7 - _man.rotation.x


## He goes first. The door stands there a moment longer, and then it notices.
func die_pose(k: float) -> void:
	var f: float = smoothstep(0.0, 0.5, k)
	_man.scale = Vector3(1.0 + f * 0.3, maxf(0.02, 1.0 - f), 1.0 + f * 0.3)
	_door.rotation.x = lerpf(_door.rotation.x, PI * 0.5 - 0.03, 0.22 if k > 0.4 else 0.0)
	_door.rotation.z = 0.0
	_hatch.rotation.x = 0.0
	if k > 0.85:
		_door.scale *= 0.85
