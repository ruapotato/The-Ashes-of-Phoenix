class_name FoeDropnest
extends FoeKit
## A dropnest: an empty nest hanging high on a thread, except that it is not empty. It slides along overhead
## until it is above something warm that has stopped moving; its shadow tightens, it rustles, and down it
## comes. No shield helps against a thing from straight above: keep moving, then hit it while it sits
## there with its legs in a tangle, before it winds itself back up.

const REACH := 1.2           # how wide it lands
const TELL := 0.8

var height := 7.0            # how far up it hangs, above where it was placed
var roam := 7.0              # how far along the branches it will slide from there
var _hang := 0.0             # its height above home right now
var _ground := 0.0
var _speed := 0.0
var _legs: Array[Node3D] = []
var _lids: Node3D
var _eye_mat: ShaderMaterial
var _thread: MeshInstance3D
var _shadow: MeshInstance3D
var _anchor := 0.0
var _splay := 0.0
var _hit_her := false
var _bottomless := false


## p_height: how high it hangs above the ground it is placed on (less, if there is a ceiling in the way).
func _init(p_height: float = 7.0) -> void:
	super()
	height = p_height
	death = "keel"
	hp = 3
	notice = 8.0
	stones = Vector2i(2, 4)
	var straw := Color(0.76, 0.58, 0.34)
	var dark := Color(0.40, 0.27, 0.18)
	part(body, shape("dropnest", func() -> Array:
		var b: Array = woven(0.74, 0.62, 17, 5, straw, dark, 0.05)
		b.append_array(woven(0.66, 0.52, 9, 8, dark, straw.darkened(0.2), 0.06))
		b.append(lump(Vector3(0, 0.40, 0), Vector3(0.62, 0.40, 0.60), Color(0.07, 0.05, 0.06), Color(0.16, 0.11, 0.09), 0.1))
		# the lid: a second nest upside down on the first, tipped back so that the dark shows between them
		for w: Array in woven(0.70, 0.42, 13, 11, straw.lightened(0.08), dark, 0.05):
			w[1] = Transform3D(Basis(Vector3.RIGHT, PI - 0.34), Vector3(0, 1.30, -0.12)) * (w[1] as Transform3D)
			b.append(w)
		b.append(lump(Vector3(0, 1.00, -0.12), Vector3(0.56, 0.30, 0.52), Color(0.34, 0.24, 0.15), Color(0.07, 0.05, 0.06), 0.16, 9))
		# last year's leaves, caught in it, and one feather that was somebody's
		var g := RandomNumberGenerator.new()
		g.seed = 4
		for i in 16:
			var a: float = i * 2.4
			if cos(a) > 0.55:
				continue         # not in front of its eyes
			var at := Vector3(sin(a) * 0.68, g.randf_range(0.2, 0.62), cos(a) * 0.68)
			b.append(blade(at, at + Vector3(sin(a) * 0.22, g.randf_range(-0.22, 0.05), cos(a) * 0.22), 0.09, Color(0.72, 0.34, 0.12), Color(0.42, 0.46, 0.18), Vector3(0, 0.07, 0), Vector3(cos(a), 0, -sin(a))))
		b.append(blade(Vector3(0.3, 1.22, 0.1), Vector3(0.52, 1.70, -0.12), 0.07, Color(0.86, 0.84, 0.80), Color(0.45, 0.45, 0.50), Vector3(-0.05, 0.05, 0), Vector3.FORWARD))
		return b), skin)
	_eye_mat = Mats.toon(Color(1.0, 0.93, 0.62), {"emission": Color(1.5, 1.2, 0.45), "outline": 0.0})
	_lids = pivot(body, Vector3(0, 0.80, 0.50))
	for e: Array in [[-0.21, 0.0, 0.085], [0.05, 0.035, 0.115], [0.27, -0.02, 0.065]]:
		part(_lids, WorldProps.ball(), _eye_mat, Vector3(e[0], e[1], 0.02), Vector3(e[2], float(e[2]) * 0.9, 0.05))
		part(_lids, WorldProps.ball(), Mats.toon(Color(0.05, 0.03, 0.04), {"outline": 0.0}), Vector3(e[0], e[1], 0.062), Vector3(0.022, float(e[2]) * 0.6, 0.016))
	var leg_mesh: Mesh = shape("dropnest_leg", func() -> Array:
		return [stick(Vector3.ZERO, Vector3(0, 0.30, 0.50), 0.05, 0.04, dark, Vector3(0, 0.06, 0)),
			stick(Vector3(0, 0.30, 0.50), Vector3(0, -0.36, 0.80), 0.042, 0.022, dark.lightened(0.12), Vector3(0, 0.05, 0.08)),
			lump(Vector3(0, 0.30, 0.50), Vector3.ONE * 0.06, dark.lightened(0.1)),
			stick(Vector3(0, -0.34, 0.79), Vector3(0.10, -0.42, 0.92), 0.022, 0.008, dark),
			stick(Vector3(0, -0.34, 0.79), Vector3(-0.10, -0.42, 0.90), 0.022, 0.008, dark)])
	for k in 6:
		var leg: Node3D = pivot(body, Vector3.ZERO)
		var a: float = TAU * (k + 0.5) / 6.0
		leg.position = Vector3(sin(a) * 0.45, 0.24, cos(a) * 0.45)
		leg.rotation.y = a
		part(pivot(leg, Vector3.ZERO), leg_mesh, skin)
		_legs.append(leg.get_child(0) as Node3D)
	_thread = part(self, shape("dropnest_thread", func() -> Array: return [bit(MeshKit.column([[0.0, 0.016, 0.016], [1.0, 0.012, 0.012]], 5), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.86, 0.84, 0.78))]), Mats.toon(Color.WHITE, {"outline": 0.0, "emission": Color(0.12, 0.12, 0.11)}))
	_shadow = blot(Color(0.02, 0.01, 0.04, 0.5))
	add_child(_shadow)
	collider(ball_shape(0.66), Vector3(0, 0.62, 0))


func settle() -> void:
	var q := PhysicsRayQueryParameters3D.create(home + Vector3(0, 1.0, 0), home + Vector3(0, height + 1.6, 0), 1)
	q.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		height = maxf(3.2, (hit["position"] as Vector3).y - home.y - 1.5)
	_hang = height
	_anchor = home.y + height + 2.5
	global_position.y = home.y + _hang
	reset_physics_interpolation()


func up_there() -> bool:
	return state == "idle" or state == "stalk" or state == "tell"


func felt(_from: Node3D, _dmg: int) -> void:
	Sfx.play("rustle", -4.0, 0.8)
	puff(global_position + Vector3(0, 0.7, 0), Color(0.62, 0.48, 0.28), 10, 2.4, 0.09)


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	var hit: Dictionary = floor_at(Vector3(global_position.x, home.y, global_position.z), 2.0, 6.0) if up_there() or _ground == 0.0 else {}
	if up_there():
		_bottomless = hit.is_empty()
		if not hit.is_empty():
			_ground = (hit["position"] as Vector3).y
			lay(_shadow, hit, 0.62 if state != "tell" else lerpf(0.75, 1.25, st / TELL), 0.06)
	_shadow.visible = up_there() and not hit.is_empty()
	var off: Vector3 = ember.global_position - home
	var level: bool = absf(off.y) < 3.0
	off.y = 0.0
	var goal: Vector3 = home
	var pace := 1.6
	match state:
		"idle":
			if dist < notice and level and off.length() < roam + 3.0:
				go("stalk")
				Sfx.play("rustle", -12.0, 0.7)
		"stalk":
			goal = home + off.limit_length(roam)
			pace = 4.0
			if off.length() > roam + 4.0 or not level:
				go("idle")
			elif dist < 0.55 and st > 0.5 and not _bottomless and ember.is_on_floor():
				go("tell")
				Sfx.play("rustle", -3.0, 1.5)
		"tell":
			# it follows for the first instant only: whoever keeps moving is gone by the time it lets go
			goal = home + off.limit_length(roam) if st < 0.3 else global_position
			pace = 2.2
			if st > TELL:
				go("drop")
				_speed = 2.0
				_hit_her = false
				Sfx.play("swing", -5.0, 0.5)
		"drop":
			goal = global_position
			_speed += 42.0 * delta
			global_position.y -= _speed * delta
			if not _hit_her and dist < REACH and ember.global_position.y + 1.7 > global_position.y and ember.global_position.y < global_position.y + 0.8:
				_hit_her = true
				strike(ember, ember.global_position)      # from right above: from no side a shield could face
			if global_position.y <= _ground:
				global_position.y = _ground
				go("dazed")
				Sfx.play("hit", -3.0, 0.5)
				puff(global_position + Vector3(0, 0.15, 0), Color(0.55, 0.46, 0.34), 18, 3.4, 0.16)
		"dazed":
			goal = global_position
			if st > 2.3:
				go("climb")
				Sfx.play("rustle", -8.0, 1.2)
		"climb":
			goal = global_position
			global_position.y = minf(home.y + height, global_position.y + minf(st * 3.0, 4.5) * delta)
			if global_position.y >= home.y + height:
				go("idle" if dist > notice * 1.4 else "stalk")
	if up_there():
		global_position.y = move_toward(global_position.y, home.y + height, 3.0 * delta)
		var slide: Vector3 = goal - global_position
		slide.y = 0.0
		velocity = velocity.move_toward(slide.limit_length(1.0) * pace, 9.0 * delta)
		velocity.y = 0.0
		var step: Vector3 = velocity * delta
		if step.length() > 0.0001 and not test_move(global_transform, step):
			global_position += step
		turn(to, 3.0, delta)
	else:
		velocity = Vector3.ZERO


func pose(delta: float) -> void:
	var sway: float = sin(t * 1.3) * 0.07
	var squash := 1.0
	var shake := 0.0
	var splay := 0.0       # legs: 0 folded up under it, 1 thrown wide
	var lift := 0.0
	match state:
		"tell":
			shake = sin(t * 46.0) * 0.07 * smoothstep(0.0, 0.3, st)
			lift = 0.45 * smoothstep(0.1, TELL * 0.8, st)       # it hauls itself up before it lets go
			squash = 1.0 - 0.15 * smoothstep(0.1, TELL, st)
			splay = -0.2
		"drop":
			squash = 1.2
			splay = 1.3
		"dazed":
			squash = 1.0 - 0.42 * exp(-st * 5.0) * cos(st * 21.0)
			sway = sin(t * 3.1) * 0.13
			splay = 0.75 + 0.12 * sin(t * 13.0)
		"climb":
			splay = 0.3 + 0.3 * sin(t * 15.0)
	if _hurt > 0.0:
		squash *= 1.0 - _hurt * 0.7
		sway += sin(t * 60.0) * _hurt * 0.5
	body.scale = body.scale.lerp(Vector3(2.0 - squash, squash, 2.0 - squash) if squash > 0.0 else Vector3.ONE, 1.0 - exp(-26.0 * delta))
	body.position = Vector3(shake, lift, 0)
	body.rotation = Vector3(sway * 0.6 - velocity.length() * 0.03, 0, sway + shake)
	_splay = near_to(_splay, splay, 14.0, delta)
	for i in _legs.size():
		var twitch: float = sin(t * (9.0 if state == "dazed" else 2.0) + i * 1.9) * (0.28 if state == "dazed" else 0.06)
		_legs[i].rotation.x = lerpf(1.15, -0.12, _splay) + twitch
	_lids.scale = Vector3(1.0, 0.12 if fmod(t, 3.7) < 0.12 else (1.35 if state == "tell" else 1.0), 1.0)
	_lids.rotation.z = sin(t * 9.0) * 0.3 if state == "dazed" else 0.0
	var top: float = _anchor - global_position.y
	_thread.visible = top > 1.2
	_thread.position = Vector3(body.position.x, 1.25 + lift, -0.1)
	_thread.scale = Vector3(1, maxf(0.1, top - 1.25 - lift), 1)


func die() -> void:
	_shadow.visible = false
	_thread.visible = false
	if up_there():
		global_position.y = _ground
	super()
