class_name FoeHark
extends FoeKit
## A hark: something that has lived so long in the dark that it has let its eyes go, and put everything into
## its ears. It cannot see Ember at all. It hears running feet, a landing, a sword cut, a burst of fire, and
## it goes to where the sound was, very fast. Someone who creeps - shield up, or barely leaning on the stick
## - can walk right up to it, and a blow it did not hear coming finishes it. A bolt of fire that cracks
## against a far wall will send it off to look there instead.

const QUIET := 2.3           # slower than this along the ground makes no sound
const HEARS_STEPS := 10.0
const HEARS_NOISE := 14.0
const HEARS_FIRE := 20.0

var roam := 3.5              # how far it shuffles about its home while it listens
var _ears: Array[Node3D] = []
var _head: Node3D
var _jaw: Node3D
var _spine: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _heard := Vector3.ZERO
var _sure := 0.0             # seconds since it last heard anything
var _was_up := false
var _stride := 0.0
var _clawed := false
var _roam_to := Vector3.INF
var _wait := 1.0
var _fresh := false


func _init() -> void:
	super()
	death = "crumple"
	hp = 4
	notice = 16.0
	leash = 26.0
	stones = Vector2i(2, 4)
	five_chance = 0.5
	heart_chance = 0.4
	add_to_group("flare_target")
	var pale := Color(0.78, 0.72, 0.68)
	var shade := Color(0.50, 0.42, 0.45)
	var pink := Color(0.80, 0.50, 0.46)
	var wrap := Color(0.70, 0.62, 0.46)
	_spine = pivot(body, Vector3(0, 0.62, -0.22))
	part(_spine, shape("hark_body", func() -> Array:
		# hunched: hips low behind, a ridge of backbone, shoulders forward over the hands
		var pts: PackedVector3Array = MeshKit.bezier(Vector3(0, -0.10, -0.12), Vector3(0, 0.26, -0.20), Vector3(0, 0.50, 0.14), Vector3(0, 0.36, 0.48), 8)
		var b: Array = [bit(MeshKit.tube(pts, [Vector2(0.17, 0.17), Vector2(0.21, 0.19), Vector2(0.20, 0.17), Vector2(0.185, 0.16), Vector2(0.20, 0.18), Vector2(0.24, 0.21), Vector2(0.27, 0.22), Vector2(0.22, 0.19), Vector2(0.12, 0.12)], 14), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, shade, pale)]
		for i in range(1, 8):
			var up: Vector3 = (pts[i + 1] - pts[i - 1]).cross(Vector3.RIGHT).normalized() if i < 8 else Vector3.UP
			up = up if up.y > 0.0 or up.z < 0.0 else -up
			b.append(lump(pts[i] + up * 0.185, Vector3(0.036, 0.05, 0.05), pale.lightened(0.15), shade))
		for sx: float in [1.0, -1.0]:
			for i in 4:
				var p: Vector3 = pts[4 + i % 4]
				b.append(stick(p + Vector3(sx * 0.10, 0.12, -0.02), p + Vector3(sx * 0.17, -0.14, 0.05), 0.022, 0.012, pale.lightened(0.1), Vector3(sx * 0.10, 0, 0), 5))
		# grave linen, what there is left of it
		for i in 5:
			b.append(bit(MeshKit.ring(0.205, 0.185, Vector2(0.034, 0.014), 18, 5), pts[1].lerp(pts[3], i * 0.24), Vector3.ONE, Vector3(0.35 + 0.1 * sin(i * 2.0), 0, 0.12 * cos(i * 3.0)), wrap))
		for i in 6:
			var a: float = TAU * i / 6.0
			b.append(blade(Vector3(sin(a) * 0.17, -0.06, -0.12 + cos(a) * 0.16), Vector3(sin(a) * 0.24, -0.42 - 0.06 * sin(i * 2.7), -0.16 + cos(a) * 0.22), 0.075, wrap, wrap.darkened(0.4), Vector3(sin(a) * 0.04, 0, cos(a) * 0.03), Vector3(cos(a), 0, -sin(a)), 0.014, 0.6))
		return b), skin)
	_head = pivot(_spine, Vector3(0, 0.40, 0.52))
	part(_head, shape("hark_head", func() -> Array:
		var b: Array = [lump(Vector3(0, 0.07, 0.06), Vector3(0.165, 0.155, 0.21), pale, shade, 0.07, 6), lump(Vector3(0, 0.01, 0.23), Vector3(0.095, 0.075, 0.11), pale, shade)]
		for sx: float in [1.0, -1.0]:
			# where the eyes were: two soft folds
			b.append(blade(Vector3(sx * 0.035, 0.095, 0.245), Vector3(sx * 0.135, 0.085, 0.165), 0.030, shade.darkened(0.2), shade, Vector3(0, -0.022, 0.02), Vector3.UP, 0.02))
			b.append(blade(Vector3(sx * 0.02, 0.135, 0.235), Vector3(sx * 0.15, 0.15, 0.13), 0.036, pale.lightened(0.1), pale, Vector3(0, 0.03, 0.02), Vector3.UP, 0.035))
			b.append(lump(Vector3(sx * 0.028, 0.035, 0.335), Vector3(0.016, 0.011, 0.014), Color(0.16, 0.08, 0.09)))
			for i in 3:
				b.append(stick(Vector3(sx * 0.06, 0.0, 0.29), Vector3(sx * (0.24 + 0.03 * i), 0.05 - 0.07 * i, 0.34), 0.006, 0.002, Color(0.90, 0.88, 0.84), Vector3(0, 0.02, 0.02), 3))
		for i in 6:
			b.append(blade(Vector3((i - 2.5) * 0.03, 0.21, 0.02), Vector3((i - 2.5) * 0.08, 0.30 + 0.03 * sin(i * 3.0), -0.12), 0.012, wrap, Color(0.9, 0.88, 0.84), Vector3(0, 0.05, 0)))
		return b), skin)
	_jaw = pivot(_head, Vector3(0, -0.03, 0.14))
	part(_jaw, shape("hark_jaw", func() -> Array:
		var b: Array = [lump(Vector3(0, -0.015, 0.09), Vector3(0.075, 0.035, 0.12), shade, shade.darkened(0.2)), lump(Vector3(0, 0.008, 0.09), Vector3(0.055, 0.022, 0.10), Color(0.30, 0.08, 0.10))]
		for i in 5:
			b.append(lump(Vector3((i - 2) * 0.024, 0.026, 0.185 - absf(i - 2.0) * 0.016), Vector3(0.010, 0.020, 0.010), Color(0.95, 0.91, 0.78)))
		return b), skin)
	for sx: float in [1.0, -1.0]:
		var ear: Node3D = pivot(_head, Vector3(sx * 0.12, 0.13, 0.0))
		part(ear, shape("hark_ear_%d" % int(sx), func() -> Array:
			# a great ribbed funnel of an ear, open to the front
			var root := Vector3.ZERO
			var tip := Vector3(sx * 0.40, 0.86, -0.10)
			var b: Array = [blade(root, tip, 0.235, pale, shade, Vector3(sx * 0.06, 0.03, -0.05), Vector3(1, -0.45 * sx, 0.12 * sx), 0.030, 0.46), blade(root + Vector3(0, 0.04, 0.024), tip * 0.93 + Vector3(0, 0, 0.030), 0.180, pink.darkened(0.25), pink, Vector3(sx * 0.06, 0.03, -0.045), Vector3(1, -0.45 * sx, 0.12 * sx), 0.020, 0.46)]
			for i in 5:
				var k: float = (i - 2) * 0.30
				b.append(stick(Vector3(0, 0.05, 0.045), (tip * 0.82).rotated(Vector3.BACK, -k * 0.36) * (1.0 - absf(k) * 0.32) + Vector3(0, 0, 0.055), 0.013, 0.005, pink.darkened(0.4), Vector3(0, 0, -0.045), 4))
			b.append(lump(Vector3(sx * 0.02, 0.07, 0.03), Vector3(0.07, 0.10, 0.055), pink.darkened(0.5)))
			for i in 4:     # nicks and tufts along the edge
				b.append(blade(Vector3(sx * (0.24 + 0.05 * i), 0.36 + 0.10 * i, -0.05), Vector3(sx * (0.34 + 0.05 * i), 0.38 + 0.11 * i, -0.08), 0.022, wrap, Color(0.9, 0.88, 0.82), Vector3.ZERO, Vector3.UP, 0.01))
			return b), skin)
		_ears.append(ear)
		var arm: Node3D = pivot(_spine, Vector3(sx * 0.23, 0.36, 0.34))
		part(arm, shape("hark_arm_%d" % int(sx), func() -> Array:
			var elbow := Vector3(sx * 0.20, -0.44, -0.10)
			var wrist := Vector3(sx * 0.12, -0.88, 0.10)
			var b: Array = [stick(Vector3.ZERO, elbow, 0.075, 0.048, pale, Vector3(sx * 0.05, 0, 0), 9, shade), lump(elbow, Vector3.ONE * 0.060, pale), stick(elbow, wrist, 0.050, 0.038, pale, Vector3(sx * 0.02, 0, -0.03), 9, shade), lump(wrist + Vector3(0, -0.02, 0.05), Vector3(0.062, 0.042, 0.085), shade)]
			for i in 3:
				b.append(bit(MeshKit.ring(0.056, 0.056, Vector2(0.026, 0.010), 12, 4), elbow.lerp(wrist, 0.30 + i * 0.16), Vector3.ONE, Vector3(0.2, 0, 0.15 * (i - 1)), wrap))
			for f in 4:
				var root: Vector3 = wrist + Vector3((f - 1.5) * 0.030, -0.02, 0.10)
				b.append(stick(root, root + Vector3((f - 1.5) * 0.045, -0.015, 0.15), 0.019, 0.015, shade, Vector3(0, 0.05, 0), 5))
				b.append(stick(root + Vector3((f - 1.5) * 0.045, -0.015, 0.15), root + Vector3((f - 1.5) * 0.055, -0.05, 0.25), 0.014, 0.003, Color(0.28, 0.22, 0.22), Vector3(0, 0.015, 0), 4))
			return b), skin)
		_arms.append(arm)
		var leg: Node3D = pivot(_spine, Vector3(sx * 0.14, -0.08, -0.14))
		part(leg, shape("hark_leg_%d" % int(sx), func() -> Array:
			var knee := Vector3(sx * 0.15, -0.16, 0.30)
			var heel := Vector3(sx * 0.12, -0.45, 0.02)
			return [stick(Vector3.ZERO, knee, 0.100, 0.064, shade, Vector3(0, 0.05, 0), 9, pale), lump(knee, Vector3.ONE * 0.068, pale), stick(knee, heel, 0.058, 0.038, pale, Vector3.ZERO, 8, shade), stick(heel, heel + Vector3(sx * 0.03, -0.055, 0.28), 0.045, 0.030, shade, Vector3(0, 0.03, 0), 7)]), skin)
		_legs.append(leg)
	collider(capsule_shape(0.42, 1.3), Vector3(0, 0.66, 0.05))


## How far off she can be heard right now, going by what she is doing.
func loudness(ember: EmberPlayer) -> float:
	if ember._ash > 0.0 or ember.frozen:
		return 0.0
	var loud := 0.9          # breathing
	var up: bool = not ember.is_on_floor()
	if _was_up and not up:
		loud = HEARS_STEPS
	_was_up = up
	var v: float = Vector2(ember.velocity.x, ember.velocity.z).length()
	if ember.is_mounted():
		return HEARS_NOISE
	if not up and v > QUIET:
		loud = maxf(loud, HEARS_STEPS * clampf(v / EmberPlayer.SPEED, 0.4, 1.0))
	if ember._attack >= 0.0:
		loud = maxf(loud, HEARS_NOISE * 0.6)
	return loud


## Something burned or burst over there.
func on_flare(at: Vector3) -> void:
	if not dying and at.distance_to(global_position) < HEARS_FIRE:
		_hear(at)


func _hear(at: Vector3) -> void:
	_heard = at
	_sure = 0.0
	_fresh = true


func unaware() -> bool:
	return state == "idle" or state == "puzzled" or state == "home" or (state == "prick" and st < 0.3)


## (Close to, that is: a bolt hisses the whole way there, and only stings.)
func armour(from: Node3D, dmg: int) -> int:
	return maxi(dmg, hp) if unaware() and from.global_position.distance_to(global_position) < 2.8 else dmg


func felt(from: Node3D, _dmg: int) -> void:
	Sfx.play("cluck", -5.0, 1.7)
	if hp > 0:
		shove(from, 5.0, 2.5)
		_hear(from.global_position)
		if state != "rush" and state != "claw":
			go("prick")


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	_sure += delta
	var near_home: bool = Vector2(ember.global_position.x - home.x, ember.global_position.z - home.z).length() < leash and absf(to.y) < 5.0
	if near_home and dist < loudness(ember) and absf(ember.global_position.y - global_position.y) < 4.0:
		_hear(ember.global_position)
	var at: Vector3 = _heard - global_position
	at.y = 0.0
	match state:
		"idle":
			_wait -= delta
			if _fresh:
				go("prick")
				Sfx.play("cluck", -8.0, 2.1)
			elif _wait <= 0.0:
				if _roam_to == Vector3.INF:
					_roam_to = home + Vector3(rng.randf_range(-roam, roam), 0, rng.randf_range(-roam, roam))
				var there: Vector3 = _roam_to - global_position
				there.y = 0.0
				if there.length() < 0.5 or not walk(there, 1.1, delta) or _wait < -5.0:
					_roam_to = Vector3.INF
					_wait = rng.randf_range(1.5, 3.5)
				turn(there, 2.0, delta)
			else:
				stand(delta)
		"prick":
			_fresh = false
			stand(delta)
			turn(at, 9.0, delta)
			if st > 0.55:
				go("rush")
				Sfx.play("cluck", -3.0, 1.35)
		"rush":
			_fresh = false
			if dist < 1.7 and _sure < 0.5 and absf(ember.global_position.y - global_position.y) < 1.6:
				go("claw")
				_clawed = false
			elif at.length() < 0.8 or st > 5.0 or not walk(at, 7.2, delta, 26.0):
				go("puzzled")
			turn(at, 9.0, delta)
		"claw":
			if st < 0.34 and dist > 0.9:
				walk(to, 8.0, delta, 30.0)       # the last of the rush is a spring: running on does not save her
				turn(to, 8.0, delta)
			else:
				stand(delta, 24.0)
			if st > 0.34 and not _clawed:
				_clawed = true
				Sfx.play("swing", -4.0, 1.2)
				if dist < 2.0 and in_front(to, 0.45) and absf(ember.global_position.y - global_position.y) < 1.6:
					strike(ember, global_position)
			if st > 0.95:
				_fresh = false
				go("rush" if _sure < 0.4 else "puzzled")
		"puzzled":
			stand(delta)
			if _fresh and st > 0.35:
				go("prick")
			elif st > 2.8:
				go("home")
		"home":
			if _fresh:
				go("prick")
			elif walk_home(1.5, delta):
				go("idle")
				_wait = 1.0
	fall(delta)


func pose(delta: float) -> void:
	var run: float = Vector2(velocity.x, velocity.z).length()
	_stride += run * delta * (2.6 if run > 3.0 else 4.0)
	var amt: float = minf(1.0, run / 1.0)
	var sw: float = sin(_stride) * amt
	var bound: float = smoothstep(3.0, 6.0, run)
	var ear := [Vector3(sin(t * 0.9) * 0.18, sin(t * 0.7) * 0.6, 0.10), Vector3(sin(t * 0.8 + 2.0) * 0.18, sin(t * 0.55 + 1.0) * 0.6, 0.10)]
	var head := Vector3(0.12 + sin(t * 0.6) * 0.06, sin(t * 0.5) * 0.35, sin(t * 0.8) * 0.10)
	var back := 0.0
	var lift := 0.0
	var gape := 0.05
	var quick := 9.0
	var arm := Vector2.ZERO
	match state:
		"prick":
			var k: float = smoothstep(0.0, 0.12, st)
			ear = [Vector3(0.35, -0.25, -0.22), Vector3(0.35, 0.25, -0.22)]      # both of them, straight at the sound
			head = Vector3(-0.30, 0, sin(t * 30.0) * 0.03)
			back = -0.42 * k
			lift = 0.10 * k
			gape = 0.55
			quick = 26.0
			arm = Vector2(-0.5, -0.5)
		"rush":
			ear = [Vector3(-0.75, 0, 0.25), Vector3(-0.75, 0, 0.25)]
			head = Vector3(-0.35, 0, 0)
			back = 0.18 + sin(_stride * 2.0) * 0.16
			lift = absf(sin(_stride)) * 0.18
			gape = 0.35
			quick = 18.0
		"claw":
			gape = 0.6
			ear = [Vector3(-0.6, 0, 0.3), Vector3(-0.6, 0, 0.3)]
			quick = 24.0
			if st < 0.3:
				back = -0.55
				lift = 0.12
				arm = Vector2(-2.5, -2.1)
			elif st < 0.55:
				back = 0.45
				arm = Vector2(-0.5, -0.75)
			else:
				back = 0.20
		"puzzled":
			ear = [Vector3(sin(t * 5.0) * 0.4, sin(t * 3.1) * 0.9, 0), Vector3(cos(t * 4.4) * 0.4, cos(t * 2.7) * 0.9, 0)]
			head = Vector3(0.0, sin(t * 1.6) * 0.7, 0.45 * signf(sin(t * 1.6)))
			gape = 0.02
			back = -0.12
	if _hurt > 0.0:
		back = -0.5
		gape = 0.6
	_spine.rotation.x = near_to(_spine.rotation.x, back, quick, delta)
	_spine.rotation.z = sw * 0.07 * (1.0 - bound)
	_spine.position.y = near_to(_spine.position.y, 0.62 + lift + sin(t * 1.8) * 0.012, 16.0, delta)
	_head.rotation = _head.rotation.lerp(head - Vector3(_spine.rotation.x * 0.6, 0, 0), 1.0 - exp(-quick * delta))
	_jaw.rotation.x = near_to(_jaw.rotation.x, gape, 16.0, delta)
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var e: Vector3 = ear[i]
		_ears[i].rotation = _ears[i].rotation.lerp(Vector3(e.x, e.y, -sx * e.z), 1.0 - exp(-quick * 1.2 * delta))
		# a shuffle on the knuckles, or a bound: both hands, then both feet
		var step: float = lerpf(sw * sx * 0.45, sin(_stride) * 0.95, bound) * amt
		var hind: float = lerpf(-sw * sx * 0.45, sin(_stride + 2.2) * 0.9, bound) * amt
		var want: float = arm[i] if arm[i] != 0.0 else step
		_arms[i].rotation.x = near_to(_arms[i].rotation.x, want - _spine.rotation.x * (0.8 if arm[i] == 0.0 else 0.0), quick * 1.6, delta)
		_arms[i].rotation.z = near_to(_arms[i].rotation.z, sx * (0.35 if state == "claw" and st < 0.3 else 0.0), 14.0, delta)
		_legs[i].rotation.x = near_to(_legs[i].rotation.x, hind - _spine.rotation.x, 20.0, delta)
