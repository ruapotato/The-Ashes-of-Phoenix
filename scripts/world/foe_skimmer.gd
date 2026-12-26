class_name FoeSkimmer
extends FoeKit
## A skimmer: it lives on top of the water and has never been into it. It lines itself up on whoever is
## swimming, draws in its legs, and comes across the surface like a thrown plate. It cannot reach a hand's
## breadth down: dive, and it goes over. Its own speed is the trouble with it. Stand at the water's edge
## and it will run itself aground, or raise a shield in the shallows and it goes over on its back; and a
## skimmer on dry land, or upside down, is a poor thing.

const DASH := 9.5
const STOP := 1.6            # how far up a bank it ploughs before it sticks

var roam := 7.0
var _surface := -INF
var _hull: Node3D
var _legs: Array[Node3D] = []
var _feet: Array[MeshInstance3D] = []
var _head: Node3D
var _feelers: Array[Node3D] = []
var _dir := Vector3.ZERO
var _speed := 0.0
var _hit_her := false
var _aground := 0.0
var _over := 0.0
var _tick := 0.0
var _stroke := 0.0
var _wake: CPUParticles3D
var _dry_y := 0.0


func _init() -> void:
	super()
	hp = 3
	notice = 14.0
	leash = 26.0
	collision_mask = 0            # it minds the banks for itself
	stones = Vector2i(2, 4)
	five_chance = 0.4
	var shell := Color(0.17, 0.42, 0.47)
	var gloss := Color(0.48, 0.80, 0.74)
	var belly := Color(0.88, 0.80, 0.58)
	var joint := Color(0.42, 0.22, 0.22)
	skin = Mats.toon(Color.WHITE, {"outline": 0.013, "rim": 0.8, "rim_color": Color(0.8, 1.0, 1.0), "spec": 0.7, "shade_soft": 0.07})
	_hull = pivot(body, Vector3(0, 0.40, 0))
	part(_hull, shape("skimmer_hull", func() -> Array:
		# long and low like a punt: a keel of belly, and a back made of lapped plates
		var b: Array = [bit(MeshKit.column([[-0.95, 0.03, 0.03], [-0.80, 0.13, 0.09], [-0.45, 0.25, 0.14], [0.0, 0.31, 0.16], [0.40, 0.27, 0.15], [0.66, 0.15, 0.10]], 16), Vector3(0, -0.03, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0), belly.darkened(0.15), belly)]
		for i in 6:
			var k: float = i / 5.0
			var w: float = [0.17, 0.27, 0.33, 0.34, 0.30, 0.21][i]
			b.append(lump(Vector3(0, 0.05 + 0.012 * i, -0.72 + k * 1.18), Vector3(w, 0.13 + 0.02 * sin(k * PI), 0.235), shell.lerp(gloss, 0.10 + 0.25 * (i % 2)), shell.darkened(0.35), 0.05, 40 + i, Vector3(0.14, 0, 0)))
			b.append(blade(Vector3(-w * 0.8, 0.10 + 0.012 * i, -0.60 + k * 1.18), Vector3(w * 0.8, 0.10 + 0.012 * i, -0.60 + k * 1.18), 0.022, gloss, gloss, Vector3(0, 0.085, 0.03), Vector3(0, 0, 1), 0.012, 0.5))
		for s: float in [1.0, -1.0]:     # two eyespots, to look bigger from above than it is
			b.append(lump(Vector3(s * 0.15, 0.175, 0.02), Vector3(0.085, 0.045, 0.105), Color(0.92, 0.70, 0.28)))
			b.append(lump(Vector3(s * 0.155, 0.198, 0.03), Vector3(0.046, 0.036, 0.060), Color(0.10, 0.09, 0.14)))
			b.append(stick(Vector3(s * 0.05, 0.02, -0.88), Vector3(s * 0.20, 0.20, -1.45), 0.022, 0.004, joint, Vector3(0, 0.06, 0), 5))
		return b), skin)
	_head = pivot(_hull, Vector3(0, 0.05, 0.70))
	part(_head, shape("skimmer_head", func() -> Array:
		var b: Array = [lump(Vector3(0, 0, 0.06), Vector3(0.17, 0.12, 0.17), shell, shell.darkened(0.3), 0.05, 4), stick(Vector3(0, -0.04, 0.18), Vector3(0, -0.10, 0.74), 0.050, 0.010, joint, Vector3(0, 0.06, 0), 8, Color(0.94, 0.78, 0.48))]
		for s: float in [1.0, -1.0]:
			b.append(stick(Vector3(s * 0.08, -0.06, 0.17), Vector3(s * 0.10, -0.12, 0.40), 0.026, 0.006, joint, Vector3(s * 0.05, 0, 0), 5))
		return b), skin)
	var eye := Mats.toon(Color(0.95, 0.36, 0.20), {"emission": Color(0.55, 0.12, 0.04), "outline": 0.008, "spec": 1.0})
	for sx: float in [1.0, -1.0]:
		part(_head, WorldProps.ball(), eye, Vector3(sx * 0.145, 0.06, 0.11), Vector3(0.082, 0.090, 0.095))
		part(_head, WorldProps.ball(), Mats.toon(Color(0.07, 0.03, 0.05), {"outline": 0.0}), Vector3(sx * 0.180, 0.075, 0.185), Vector3(0.026, 0.034, 0.022))
		var fe: Node3D = pivot(_head, Vector3(sx * 0.07, 0.10, 0.14))
		part(fe, shape("skimmer_feeler_%d" % int(sx), func() -> Array: return [stick(Vector3.ZERO, Vector3(sx * 0.26, 0.34, 0.34), 0.014, 0.008, joint, Vector3(0, 0.12, 0), 4), lump(Vector3(sx * 0.26, 0.34, 0.34), Vector3.ONE * 0.028, Color(0.94, 0.70, 0.32))]), skin)
		_feelers.append(fe)
		for k in 3:
			var leg: Node3D = pivot(_hull, Vector3(sx * 0.24, 0.0, 0.42 - k * 0.42))
			leg.rotation.y = -sx * [0.55, -0.05, -0.65][k]
			var in_: Node3D = pivot(leg, Vector3.ZERO)
			part(in_, shape("skimmer_leg_%d" % int(sx), func() -> Array:
				var knee := Vector3(sx * 0.55, 0.36, 0)
				var foot := Vector3(sx * 1.18, -0.37, 0)
				var b: Array = [stick(Vector3.ZERO, knee, 0.042, 0.030, joint, Vector3(0, 0.05, 0), 7), lump(knee, Vector3.ONE * 0.040, Color(0.94, 0.70, 0.32)), stick(knee, foot, 0.028, 0.012, joint, Vector3(sx * 0.10, 0.04, 0), 6, joint.darkened(0.3))]
				b.append(lump(foot + Vector3(sx * 0.03, 0, 0), Vector3(0.10, 0.020, 0.065), Color(0.80, 0.62, 0.40), joint))
				return b), skin)
			_legs.append(in_)
			# the dimple each foot presses in the water
			var ring: MeshInstance3D = part(in_, shape("skimmer_dimple", func() -> Array: return [bit(MeshKit.ring(0.17, 0.14, Vector2(0.016, 0.006), 16, 4), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.82, 0.95, 0.98))], 0.0), Mats.toon(Color.WHITE, {"outline": 0.0, "emission": Color(0.25, 0.32, 0.34)}), Vector3(sx * 1.2, -0.375, 0))
			_feet.append(ring)
	_wake = motes(Color(0.88, 0.96, 1.0), 40, 2.6, 0.14, 0.55)
	_wake.gravity = Vector3(0, -7.0, 0)
	_wake.spread = 55.0
	_wake.emission_sphere_radius = 0.5
	_wake.position.y = 0.05
	add_child(_wake)
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 0.75, 1.9)
	collider(box, Vector3(0, 0.42, 0.05))


func settle() -> void:
	var ember: EmberPlayer = who()
	if ember:
		add_collision_exception_with(ember)
		_surface = ember.water_here(home)
	if _surface > -INF:
		global_position.y = _surface
		home.y = _surface
		reset_physics_interpolation()


func helpless() -> bool:
	return state == "aground" or state == "flipped"


func felt(from: Node3D, _dmg: int) -> void:
	Sfx.play("block", -8.0, 1.6)
	if state == "dash" or state == "line":
		go("cruise")
	if not helpless():
		var away: Vector3 = global_position - from.global_position
		away.y = 0.0
		_dir = away.normalized()
		_speed = 4.0


## The ground here, and whether there is water enough over it to float a skimmer.
func _afloat(p: Vector3) -> bool:
	var ember: EmberPlayer = who()
	if ember == null or ember.water_here(p) == -INF:
		return false
	var hit: Dictionary = floor_at(Vector3(p.x, _surface, p.z), 3.0, 0.22)
	return hit.is_empty()


func _wall(dir: Vector3, far: float) -> bool:
	var a: Vector3 = global_position + Vector3(0, 0.75, 0)
	var q := PhysicsRayQueryParameters3D.create(a, a + dir * far, 1)
	q.exclude = [get_rid(), who().get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and (hit["normal"] as Vector3).y < 0.55


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	if _surface == -INF:
		_surface = ember.water_here(global_position)
		return
	var depth: float = _surface - ember.global_position.y          # how far her feet are under
	var wet: bool = ember.swimming or depth > 0.15
	var off := Vector2(ember.global_position.x - home.x, ember.global_position.z - home.z)
	# it can be bothered with her while she is on the water, in it to the knees, or close by the edge of it
	var sees: bool = dist < notice and off.length() < leash and not ember.under and depth > -2.2 and (wet or dist < 12.5)
	_stroke += delta * (2.0 + _speed * 1.6)
	match state:
		"idle":
			if sees:
				go("cruise")
				_tick = 0.5
			else:
				var ring_: Vector3 = home + Vector3(sin(t * 0.23) * roam, 0, cos(t * 0.31) * roam * 0.7) - global_position
				_glide_to(ring_, 1.5 * (0.5 + 0.5 * maxf(0.0, sin(_stroke * 0.7))), delta)
		"cruise":
			# round her, at a distance, until it has the line it wants
			_tick -= delta
			if not sees:
				if st > 2.5:
					go("idle")
				_glide_to(home - global_position, 1.6, delta)
			else:
				var way: Vector3 = to.normalized() * (dist - 6.0) * 0.5 + to.normalized().rotated(Vector3.UP, PI * 0.5) * _side * 1.4
				_glide_to(way, 2.8, delta)
				if _tick <= 0.0 and dist < 10.5 and _open_line(to, dist):
					go("line")
					_wake.emitting = false
					Sfx.play("cluck", -8.0, 2.4)
		"line":
			_speed = move_toward(_speed, 0.0, 12.0 * delta)
			if st < 0.65:
				turn(to, 5.0, delta)
				_dir = global_basis.z
			global_position -= _dir * 0.5 * delta        # it leans back for the start
			if st > 0.95:
				go("dash")
				_dir = global_basis.z
				_dir.y = 0.0
				_dir = _dir.normalized()
				_speed = 3.0
				_aground = 0.0
				_hit_her = false
				Sfx.play("splash", -7.0, 1.5)
		"dash":
			_dash(ember, to, dist, depth, delta)
		"aground":
			_speed = 0.0
			if st > 3.6:
				go("back")
		"flipped":
			_speed = move_toward(_speed, 0.0, 5.0 * delta)
			var on: Vector3 = global_position + _dir * _speed * delta
			if _afloat(on):
				global_position = on
			if st > 3.4:
				go("back")
		"back":
			# scrabbling backwards into the water
			var out: Vector3 = home - global_position
			out.y = 0.0
			global_position += out.normalized() * 2.0 * delta
			if (_afloat(global_position) and st > 0.6) or st > 6.0:
				go("cruise")
				_tick = 1.2
				_side = -_side
	_wake.emitting = state == "dash" and _aground == 0.0
	var dry: bool = state == "aground" or state == "back" or (state == "dash" and _aground > 0.0)
	var y: float = _surface
	if dry:
		var hit: Dictionary = floor_at(Vector3(global_position.x, _surface, global_position.z), 3.0, 0.4)
		if not hit.is_empty():
			y = maxf(_surface, (hit["position"] as Vector3).y)
	_dry_y = y
	global_position.y = near_to(global_position.y, y, 16.0, delta)


## Water all the way to her (or to the edge she stands on), and nothing solid between.
func _open_line(to: Vector3, dist: float) -> bool:
	var dir: Vector3 = to.normalized()
	return not _wall(dir, maxf(1.0, dist - 0.6)) and _afloat(global_position + dir * minf(0.9, dist * 0.4))


func _glide_to(way: Vector3, pace: float, delta: float) -> void:
	way.y = 0.0
	var want: Vector3 = way.normalized() if way.length() > 0.6 else Vector3.ZERO
	_dir = _dir.lerp(want, 1.0 - exp(-3.0 * delta))
	_speed = move_toward(_speed, pace if want != Vector3.ZERO else 0.0, 5.0 * delta)
	var step: Vector3 = _dir * _speed * delta
	if _dir.length() > 0.1:
		if _afloat(global_position + step + _dir.normalized() * 1.0) and not _wall(_dir.normalized(), 1.2):
			global_position += step
		else:
			_side = -_side
			_dir = (home - global_position).normalized() * 0.6
			_dir.y = 0.0
			var back: Vector3 = global_position + _dir * 1.5 * delta
			global_position = back if _afloat(back) or not _afloat(global_position) else global_position
		var ember: EmberPlayer = who()
		var face: Vector3 = ember.global_position - global_position if state == "cruise" and ember else _dir
		face.y = 0.0
		turn(face, 3.0, delta)


func _dash(ember: EmberPlayer, to: Vector3, dist: float, depth: float, delta: float) -> void:
	_speed = move_toward(_speed, DASH, 45.0 * delta)
	# her body must be up at the surface to be hit: under water she is safe
	if not _hit_her and dist < 1.25 and not ember.under and depth < 1.75 and depth > -1.3 and _dir.dot(to.normalized()) > -0.2:
		_hit_her = true
		var got: String = strike(ember, global_position)
		if got == "blocked":
			go("flipped")
			_dir = -_dir
			_speed = 5.0
			Sfx.play("splash", -4.0, 1.1)
			return
		if got == "hit":
			_speed *= 0.6
	if _wall(_dir, 1.3):
		go("flipped")
		_dir = -_dir
		_speed = 3.0
		Sfx.play("block", -4.0, 0.8)
		return
	var step: Vector3 = _dir * _speed * delta
	if _afloat(global_position + step + _dir * 0.4) and _aground == 0.0:
		global_position += step
		if st > 1.5:
			go("cruise")
			_tick = rng.randf_range(1.0, 1.8)
			_speed = 2.5
		return
	# up the bank it goes
	if _aground == 0.0:
		Sfx.play("stone", -6.0, 1.7)
	var next: Vector3 = global_position + step * (1.0 - 0.6 * _aground / STOP)
	var hit: Dictionary = floor_at(Vector3(next.x, _surface, next.z), 3.0, 0.4)
	_aground += step.length()
	var steep: bool = not hit.is_empty() and (hit["position"] as Vector3).y > _surface + 1.1
	if not steep:
		global_position = Vector3(next.x, global_position.y, next.z)
	if _aground >= STOP or steep:
		go("aground")
		puff(global_position + _dir * 0.8, Color(0.62, 0.52, 0.38), 14, 2.6, 0.18)


func pose(delta: float) -> void:
	var pitch := 0.0
	var draw := 0.0            # legs: 0 spread, 1 drawn back
	var flail := 0.0
	var tip := 0.0
	var lift: float = sin(t * 2.0) * 0.02
	match state:
		"line":
			var k: float = smoothstep(0.0, 0.7, st)
			pitch = -0.26 * k
			draw = -0.75 * k
			lift = -0.10 * k + sin(t * 42.0) * 0.010 * k
		"dash":
			pitch = 0.10
			draw = 1.0
			lift = 0.05
		"aground":
			pitch = -0.14
			flail = 1.0
			lift = -0.16
		"flipped":
			tip = 1.0
			flail = 1.0
			lift = -0.08
		"back":
			flail = 0.6
	if _hurt > 0.0:
		pitch -= 0.25
		lift += 0.08
	_over = near_to(_over, tip, 11.0, delta)
	_hull.rotation = Vector3(near_to(_hull.rotation.x, pitch, 10.0, delta), 0, _over * PI + sin(t * 9.0) * 0.06 * flail)
	_hull.position.y = near_to(_hull.position.y, 0.40 + lift, 14.0, delta)
	_head.rotation.x = near_to(_head.rotation.x, -0.25 if state == "line" else sin(t * 1.4) * 0.08, 9.0, delta)
	_head.rotation.y = sin(t * 0.9) * 0.18 * (1.0 - absf(draw))
	for i in 2:
		_feelers[i].rotation.x = sin(t * 3.0 + i) * 0.12 + (0.7 if state == "dash" else 0.0)
	var row: float = sin(_stroke) * minf(1.0, _speed / 1.5)
	for i in _legs.size():
		var sx: float = 1.0 if i < 3 else -1.0
		var k: int = i % 3
		var sweep: float = row * (0.42 if k == 1 else 0.12) + draw * (0.75 if k != 0 else 0.4)
		_legs[i].rotation.y = near_to(_legs[i].rotation.y, sx * sweep + sin(t * 15.0 + i * 2.1) * 0.45 * flail, 16.0, delta)
		_legs[i].rotation.z = near_to(_legs[i].rotation.z, sin(t * 13.0 + i * 1.7) * 0.40 * flail, 16.0, delta)
		_feet[i].visible = not helpless() and state != "back" and state != "dash" and _dry_y <= _surface + 0.02


func die() -> void:
	_wake.emitting = false
	super()


func die_pose(k: float) -> void:
	_over = lerpf(_over, 1.0, 0.2)
	_hull.rotation.z = _over * PI
	for i in _legs.size():
		_legs[i].rotation.z = (1.0 if i < 3 else -1.0) * k * 1.3      # they fold up, the way such legs do
		_feet[i].visible = false
	body.position.y = -maxf(0.0, k - 0.5) * 1.2
	body.scale = Vector3.ONE * (1.0 - maxf(0.0, k - 0.6) * 2.2)
