class_name FoeGloam
extends FoeKit
## A gloam: a shadow with nobody attached. By night it slides flat along the ground, and a sword goes
## through it as through any shadow. It wants to be under Ember's feet; there it stops, and its hands come
## up. Something driven hard INTO the ground pins it, though - a jump strike - and so does the light of a
## burst of fire: either one drags it up out of the earth, and standing up it can be hurt like anyone.

const GRAB := 1.35

var always := false          # true: it walks by day too (indoors, underground)
var _flat: Node3D
var _up: Node3D
var _hood: Node3D
var _arms: Array[Node3D] = []
var _eyes: Node3D
var _eyes_up: Node3D
var _tendrils: Array[Node3D] = []
var _out := false            # about at all (it is night, or it never minds the day)
var _rise := 0.0
var _seep := 0.0             # 0 sunk into the ground, 1 spread out on it
var _grabbed := false
var _held := 1.6
var _shape: CollisionShape3D
var _normal := Vector3.UP
var _mist: CPUParticles3D


## p_always: true for places with no sky, where it is always dark enough.
func _init(p_always: bool = false) -> void:
	super()
	always = p_always
	hp = 3
	notice = 13.0
	leash = 24.0
	stones = Vector2i(2, 4)
	five_chance = 0.5
	skin = Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 1.4, "rim_color": Color(0.55, 0.50, 1.0), "shade_soft": 0.2})
	var night := Color(0.06, 0.05, 0.10)
	var edge := Color(0.16, 0.14, 0.24)
	_flat = pivot(body, Vector3.ZERO)
	part(_flat, shape("gloam_pool", func() -> Array:
		# the shape of someone lying down: a head, shoulders, and the rest run together
		return [lump(Vector3(0, 0, -0.10), Vector3(0.62, 0.035, 0.80), night, edge, 0.16, 5), lump(Vector3(0, 0.004, 0.66), Vector3(0.34, 0.034, 0.36), night, edge, 0.08, 7), lump(Vector3(0, 0, -0.62), Vector3(0.44, 0.03, 0.66), night, edge, 0.3, 9)], 0.1), skin)
	for i in 7:
		var a: float = [0.95, -0.95, 1.9, -1.9, 2.6, -2.6, PI][i]
		var td: Node3D = pivot(_flat, Vector3(sin(a) * 0.42, 0, cos(a) * 0.42 - 0.05))
		td.rotation.y = a
		var hand: bool = i < 2
		part(td, shape("gloam_hand" if hand else "gloam_run", func() -> Array:
			var b: Array = [blade(Vector3.ZERO, Vector3(0, 0, 0.95 if hand else 0.72), 0.13 if hand else 0.20, night, night, Vector3(0.10, 0, 0), Vector3.RIGHT, 0.022, 0.3)]
			if hand:
				b.append(lump(Vector3(0.0, 0, 0.88), Vector3(0.10, 0.022, 0.12), night))
				for f in 4:
					b.append(blade(Vector3((f - 1.5) * 0.05, 0, 0.92), Vector3((f - 1.5) * 0.15, 0, 1.28 - absf(f - 1.5) * 0.07), 0.032, night, night, Vector3((f - 1.5) * 0.03, 0, 0), Vector3.RIGHT, 0.018, 0.4))
			return b, 0.1), skin)
		_tendrils.append(td)
	var pale := Mats.toon(Color(0.80, 0.86, 1.0), {"emission": Color(1.1, 1.35, 2.0), "outline": 0.0})
	_eyes = pivot(_flat, Vector3(0, 0.035, 0.70))
	for sx: float in [1.0, -1.0]:
		part(_eyes, WorldProps.ball(), pale, Vector3(sx * 0.13, 0, 0), Vector3(0.055, 0.018, 0.085))
	# standing up: no legs, no face, far too much arm
	_up = pivot(body, Vector3.ZERO)
	part(_up, shape("gloam_robe", func() -> Array:
		var b: Array = [bit(MeshKit.column([[0.0, 0.62, 0.56], [0.10, 0.44, 0.40], [0.45, 0.28, 0.24], [0.95, 0.23, 0.18], [1.35, 0.28, 0.20], [1.55, 0.31, 0.20], [1.68, 0.16, 0.14]], 18), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, edge, night)]
		for i in 14:
			var a: float = TAU * i / 14.0
			b.append(blade(Vector3(sin(a) * 0.30, 0.55, cos(a) * 0.27), Vector3(sin(a) * (0.72 + 0.12 * sin(i * 2.6)), 0.0, cos(a) * (0.66 + 0.12 * cos(i * 3.1))), 0.12, night, edge, Vector3(-sin(a) * 0.10, -0.05, -cos(a) * 0.10), Vector3(cos(a), 0, -sin(a)), 0.03, 0.5))
		for i in 8:      # rags hanging from the shoulders
			var a: float = TAU * (i + 0.5) / 8.0
			b.append(blade(Vector3(sin(a) * 0.26, 1.52, cos(a) * 0.17), Vector3(sin(a) * 0.38, 0.85 + 0.12 * sin(i * 4.0), cos(a) * 0.30), 0.13, edge, night, Vector3(sin(a) * 0.07, 0, cos(a) * 0.07), Vector3(cos(a), 0, -sin(a)), 0.022, 0.4))
		return b, 0.15), skin)
	_hood = pivot(_up, Vector3(0, 1.62, 0.02))
	part(_hood, shape("gloam_hood", func() -> Array:
		var b: Array = [lump(Vector3(0, 0.20, 0), Vector3(0.23, 0.30, 0.24), edge, night, 0.07, 4), lump(Vector3(0, 0.17, 0.10), Vector3(0.165, 0.22, 0.165), Color(0.012, 0.01, 0.022))]
		b.append(stick(Vector3(0, 0.42, -0.06), Vector3(0.05, 0.62, -0.42), 0.13, 0.012, edge, Vector3(0, 0.10, 0), 8, night))
		return b, 0.15), skin)
	_eyes_up = pivot(_hood, Vector3(0, 0.19, 0.262))
	for sx: float in [1.0, -1.0]:
		part(_eyes_up, WorldProps.ball(), pale, Vector3(sx * 0.072, 0, 0), Vector3(0.030, 0.052, 0.016), Vector3(0, 0, sx * 0.25))
		var arm: Node3D = pivot(_up, Vector3(sx * 0.27, 1.48, 0))
		part(arm, shape("gloam_arm_%d" % int(sx), func() -> Array:
			var elbow := Vector3(sx * 0.16, -0.50, 0.02)
			var wrist := Vector3(sx * 0.14, -0.98, 0.26)
			var b: Array = [stick(Vector3.ZERO, elbow, 0.085, 0.052, edge, Vector3(sx * 0.05, 0, 0), 8, night), stick(elbow, wrist, 0.052, 0.040, night, Vector3(0, 0, -0.04), 8), lump(wrist, Vector3(0.07, 0.085, 0.045), night)]
			for i in 5:
				b.append(blade(elbow.lerp(Vector3.ZERO, i * 0.2), elbow.lerp(Vector3.ZERO, i * 0.2) + Vector3(0, -0.34, -0.06), 0.07, edge, night, Vector3(0, 0, -0.05), Vector3.RIGHT, 0.02))
			for f in 4:
				var root: Vector3 = wrist + Vector3((f - 1.5) * 0.035, -0.05, 0.02)
				b.append(stick(root, root + Vector3((f - 1.5) * 0.085, -0.34, 0.12), 0.021, 0.005, night, Vector3((f - 1.5) * 0.04, 0, 0.09), 5, edge))
			return b, 0.15), skin)
		_arms.append(arm)
	_mist = motes(Color(0.10, 0.08, 0.18), 16, 0.35, 0.26, 1.3)
	_mist.gravity = Vector3(0, 0.25, 0)
	_mist.emission_sphere_radius = 0.6
	add_child(_mist)
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.62
	cyl.height = 0.12
	_shape = collider(cyl, Vector3(0, 0.08, 0))
	body.visible = false


func settle() -> void:
	var ember: EmberPlayer = who()
	if ember:
		add_collision_exception_with(ember)       # she can walk over it, and it under her
	_come_out(always or GameState.is_night())


## By day it is not there at all: nothing to hit, nothing to see.
func _come_out(yes: bool) -> void:
	_out = yes
	body.visible = yes
	collision_layer = 1 if yes else 0
	if yes and not is_in_group("enemy"):
		add_to_group("enemy")
	elif not yes and is_in_group("enemy"):
		remove_from_group("enemy")
	if not yes:
		go("idle")
		_seep = 0.0


func standing() -> bool:
	return state == "up" or state == "pinned" or state == "rise"


func armour(_from: Node3D, dmg: int) -> int:
	if standing():
		return dmg
	return 1 if dmg >= 2 else 0


func turned(_from: Node3D) -> void:
	Sfx.play("wisp", -12.0, 0.6)


func felt(from: Node3D, _dmg: int) -> void:
	Sfx.play("wisp", -5.0, 0.8)
	if not standing():
		go("pinned")
		_grabbed = true
		puff(global_position + Vector3(0, 0.4, 0), Color(0.13, 0.10, 0.24), 26, 3.2, 0.3)
	else:
		shove(from, 2.6, 0.0)


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	var dark: bool = always or GameState.is_night()
	if dark != _out and (dark or state == "idle" or state == "slide" or state == "home"):
		if dark:
			_come_out(true)
		else:
			_seep = move_toward(_seep, 0.0, delta * 1.5)
			stand(delta)
			fall(delta)
			if _seep <= 0.0:
				_come_out(false)
				global_position = home
			return
	if not _out:
		return
	var hit: Dictionary = floor_at(global_position)
	if not hit.is_empty():
		# (its flat disc of a body bridges a slope; the shadow itself lies on the ground)
		body.position.y = near_to(body.position.y, (hit["position"] as Vector3).y - global_position.y, 25.0, delta)
		_normal = _normal.lerp(hit["normal"], 1.0 - exp(-10.0 * delta)).normalized()
	match state:
		"idle":
			_seep = move_toward(_seep, 0.75, delta)
			stand(delta)
			if wants(ember, dist):
				go("slide")
				Sfx.play("wisp", -9.0, 0.45)
		"slide":
			_seep = move_toward(_seep, 1.0, delta * 2.0)
			if not wants(ember, dist, true):
				go("home")
			else:
				# in long pulls, like something dragging itself by the hands
				walk(to, 4.1 * (0.72 + 0.42 * sin(st * 4.5)), delta, 14.0)
				turn(to, 5.0, delta)
				if dist < 0.55 and st > 0.4:
					go("tell")
					Sfx.play("wisp", -5.0, 1.5)
		"tell":
			stand(delta, 30.0)
			if st > 0.75:
				go("rise")
				_grabbed = false
				Sfx.play("swing", -5.0, 0.5)
		"rise":
			stand(delta)
			if st > 0.12 and not _grabbed:
				_grabbed = true
				if dist < GRAB and absf(ember.global_position.y - global_position.y) < 1.5:
					strike(ember, global_position)
			if st > 0.3:
				go("up")
				_held = 1.7
		"pinned":
			stand(delta)
			if st > 2.3 and _hurt <= 0.0:
				go("sink")
		"up":
			stand(delta)
			turn(to, 2.5, delta)
			if st > _held and _hurt <= 0.0:
				go("sink")
		"sink":
			stand(delta)
			if st > 0.45:
				go("slide")
		"home":
			if wants(ember, dist):
				go("slide")
			elif walk_home(3.0, delta):
				go("idle")
	_mist.emitting = _out and state != "idle"
	fall(delta)


func pose(delta: float) -> void:
	if not _out:
		return
	var want := 0.0
	var arm := Vector3(0.0, 0.15, 0.0)
	var lean := 0.0
	var quick := 12.0
	match state:
		"tell":
			want = 0.0
		"rise":
			want = 1.12
			quick = 26.0
			arm = Vector3(-2.7, 0.35, 0)
		"up":
			want = 1.0
			arm = Vector3(-1.5 + sin(t * 2.0) * 0.12, 0.2, 0) if st < 0.5 else Vector3(-0.5 + sin(t * 1.7) * 0.15, 0.25, 0)
			lean = 0.22 if st < 0.5 else 0.08
		"pinned":
			want = 0.94 + sin(t * 30.0) * 0.02
			arm = Vector3(-0.2 + sin(t * 17.0) * 0.3, 0.9, 0)
			lean = -0.35
			quick = 20.0
	_rise = near_to(_rise, want, quick, delta)
	_up.visible = _rise > 0.03
	_up.scale = Vector3(1.0 + (1.0 - minf(_rise, 1.0)) * 0.5, maxf(0.02, _rise), 1.0 + (1.0 - minf(_rise, 1.0)) * 0.5)
	_up.rotation = Vector3(near_to(_up.rotation.x, lean, 9.0, delta), 0, sin(t * 1.6) * 0.05 + (sin(t * 50.0) * 0.08 if _hurt > 0.0 else 0.0))
	_hood.rotation = Vector3(sin(t * 1.2) * 0.08 + lean * 0.5, 0, sin(t * 0.9) * 0.14)
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		_arms[i].rotation.x = near_to(_arms[i].rotation.x, arm.x, 15.0, delta)
		_arms[i].rotation.z = near_to(_arms[i].rotation.z, sx * arm.y, 12.0, delta)
	# flat on the ground, and lying to the slope of it
	var side: Vector3 = _normal.cross(global_basis.z).normalized()
	if side.length() > 0.5:
		_flat.global_basis = Basis(side, _normal, side.cross(_normal))
	var s: float = _seep * (1.0 - 0.45 * clampf(_rise, 0.0, 1.0))
	var pull: float = 0.0
	if state == "slide":
		pull = sin(st * 4.5)
	if state == "tell":
		s *= 1.0 + 0.45 * smoothstep(0.0, 0.7, st) + sin(t * 40.0) * 0.02
	_flat.scale = Vector3(s * (1.0 - pull * 0.10), 1.0, s * (1.0 + pull * 0.14)) if s > 0.02 else Vector3.ONE * 0.02
	_flat.position.y = 0.05
	for i in _tendrils.size():
		var td: Node3D = _tendrils[i]
		var reach_: float = 0.75 + 0.25 * sin(t * 2.2 + i * 1.7)
		if i < 2:
			reach_ = 0.85 + 0.35 * maxf(0.0, pull * (1.0 if i == 0 else 0.6))
			if state == "tell":
				reach_ = 1.15
				td.position.y = 0.25 * smoothstep(0.2, 0.7, st)      # the hands come up first
				td.rotation.x = -0.9 * smoothstep(0.2, 0.7, st)
			else:
				td.position.y = near_to(td.position.y, 0.0, 10.0, delta)
				td.rotation.x = near_to(td.rotation.x, 0.0, 10.0, delta)
		td.scale = Vector3(1.0, 1.0, reach_)
	_eyes.visible = _rise < 0.2
	_eyes.scale = Vector3(1.0, 1.0, 0.1 if fmod(t, 4.3) < 0.12 else (1.5 if state == "tell" else 1.0))
	_eyes_up.scale.y = 0.35 if state == "pinned" else 1.0


func die_pose(k: float) -> void:
	_flat.scale = Vector3.ONE * maxf(0.02, 1.0 - k * 1.6)
	_up.visible = true
	_up.scale = Vector3(maxf(0.02, 1.0 - k), 1.0 + k * 1.1, maxf(0.02, 1.0 - k))      # drawn up into nothing, like smoke
	_up.position.y = k * 0.8
