class_name BurntKeepQuartermaster
extends CharacterBody3D
## THE QUARTERMASTER - every piece of armour in the drill cellar, wearing itself. There is one live coal in the
## middle of the heap, and the heap has the knack of falling apart and coming back together round it.
##
## It fights by throwing pieces of itself, one after another (the tell: the piece it means to throw lifts out and
## glows). A raised shield knocks them down; low ones can be jumped. Every piece it throws is a piece it is not
## wearing: when they are all gone there is only the coal on a stand, and the coal can be hit, with blade or bolt.
## Then it rattles, and calls everything back, and what is on its way home will go through anybody in between -
## except somebody who is ash, or behind a shield. Three times, and there is nothing left to call.

signal died

const MAX_HP := 9
const EACH := 3

class Plate extends RefCounted:
	var node: Node3D
	var home: Vector3            # where it is worn (in the body's space)
	var turn: Vector3
	var mode := "worn"           # worn, lift, fly, lie, home
	var vel := Vector3.ZERO
	var spin := Vector3.ZERO
	var t := 0.0
	var from := Vector3.ZERO
	var low := false

var hp: int = MAX_HP
var music_cue := "combat"
var arena := Vector3.ZERO
var state := "wait"              # wait, throw, bare, call, slam, dead
var volleys := 0                 # for tests
var _t := 0.0
var _timer := 1.6
var _hurt := 0.0
var _dealt := 0
var _bump := 0
var _hinted := false
var _slammed := 0.0
var _ring_r := -1.0
var _plates: Array[Plate] = []
var _next := 0
var _body: Node3D
var _spine: Node3D
var _coal: MeshInstance3D
var _coal_mat: ShaderMaterial
var _light: OmniLight3D
var _ring: MeshInstance3D
var _dust: CPUParticles3D
var _glow: ShaderMaterial
var _shape: CollisionShape3D


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 5
	var m: Dictionary = BurntKeepArmour.suit_mats(0.35, false)
	_glow = Mats.toon(Color(1.0, 0.6, 0.3), {"emission": Color(1.6, 0.6, 0.12), "outline": 0.01})
	_body = Node3D.new()
	add_child(_body)
	# the stand it all hangs on: a dummy such as recruits are taught to hit
	_spine = Node3D.new()
	_body.add_child(_spine)
	var wood := Mats.toon(Color(0.22, 0.13, 0.09), {"color2": Color(0.36, 0.22, 0.14), "gradient": 1.0, "outline": 0.014})
	_p(_spine, MeshKit.tube(PackedVector3Array([Vector3(0, 0.1, 0), Vector3(0.05, 1.0, 0), Vector3(-0.03, 2.1, 0), Vector3(0, 2.8, 0)]), [0.16, 0.12, 0.12, 0.08], 8), wood)
	_p(_spine, MeshKit.tube(PackedVector3Array([Vector3(-1.1, 2.0, 0.1), Vector3(0, 2.15, 0), Vector3(1.1, 1.95, 0.1)]), [0.08, 0.11, 0.08], 7), wood)
	for k in 4:
		var a: float = k * PI * 0.5 + 0.7
		_p(_spine, MeshKit.tube(PackedVector3Array([Vector3(0, 0.35, 0), Vector3(cos(a) * 0.5, 0.18, sin(a) * 0.5), Vector3(cos(a) * 0.95, 0.03, sin(a) * 0.95)]), [0.10, 0.09, 0.07], 6), wood)
	_coal_mat = Mats.toon(Color(1.0, 0.42, 0.10), {"emission": Color(2.2, 0.8, 0.12), "outline": 0.0})
	_coal = _p(_spine, MeshKit.blob(4, 0.3, 1.6), _coal_mat, Vector3(0, 1.55, 0.05), Vector3(0.34, 0.38, 0.32))
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.54, 0.2)
	_light.light_energy = 1.5
	_light.omni_range = 8.0
	_light.position = Vector3(0, 1.8, 0.9)
	_body.add_child(_light)
	# what it wears: [mesh maker, where, how turned, size]
	var tower := func(n: Node3D, s: float, c: Color) -> void:
		_p(n, MeshKit.shield_face(0.42, 0.46, 0.70, 0.10), Mats.toon(c, {"double_sided": true, "outline": 0.013, "color2": c.darkened(0.55), "gradient": 1.0}), Vector3(0, 0.1, 0) * s, Vector3.ONE * s)
		_p(n, MeshKit.shield_rim(0.42, 0.46, 0.70, 0.10, 0.03), m["steel"], Vector3(0, 0.1, 0) * s, Vector3.ONE * s)
	var helm := func(n: Node3D, s: float) -> void:
		for e: Array in BurntKeepArmour.pieces():
			if e[0] == "head":
				WorldProps.part(n, e[1], m[e[2]], ((e[3] as Vector3) - Vector3(0, 0.18, 0)) * s, Vector3.ONE * s * (e[5] as Vector3), e[4])
	var breast := func(n: Node3D, s: float) -> void:
		for e: Array in BurntKeepArmour.pieces():
			if e[0] == "torso":
				WorldProps.part(n, e[1], m[e[2]], ((e[3] as Vector3) - Vector3(0, 0.3, 0)) * s, Vector3.ONE * s * (e[5] as Vector3), e[4])
	var glove := func(n: Node3D, s: float) -> void:
		_p(n, MeshKit.column([[-0.35, 0.18, 0.18], [0.0, 0.13, 0.14], [0.05, 0.19, 0.19], [0.3, 0.16, 0.17], [0.42, 0.09, 0.1]], 11), m["steel"], Vector3.ZERO, Vector3.ONE * s)
		for k in 4:
			_p(n, MeshKit.tube(PackedVector3Array([Vector3(-0.13 + k * 0.085, 0.34, 0.06), Vector3(-0.15 + k * 0.10, 0.52, 0.10), Vector3(-0.14 + k * 0.095, 0.62, 0.24)]) , [0.05, 0.045, 0.03], 6), m["steel"], Vector3.ZERO, Vector3.ONE * s)
	var red := Color(0.56, 0.09, 0.08)
	var blue := Color(0.12, 0.22, 0.56)
	for e: Array in [
			[tower, Vector3(0.85, 0.95, 0.80), Vector3(-0.2, 0.6, 0.1), 1.0, red], [tower, Vector3(-0.85, 0.95, 0.80), Vector3(-0.2, -0.6, -0.1), 1.0, blue],
			[glove, Vector3(1.25, 1.75, 0.35), Vector3(1.2, 0, -0.4), 1.25, null], [glove, Vector3(-1.25, 1.75, 0.35), Vector3(1.2, 0, 0.4), 1.25, null],
			[tower, Vector3(0.0, 0.85, 1.02), Vector3(-0.25, 0, 0.0), 1.05, Color(0.72, 0.50, 0.16)], [helm, Vector3(0, 2.85, 0.05), Vector3(0.1, 0, 0), 2.0, null],
			[breast, Vector3(0, 1.80, 0.06), Vector3(0.12, 0, 0), 2.35, null]]:
		var pl := Plate.new()
		pl.node = Node3D.new()
		pl.home = e[1]
		pl.turn = e[2]
		if e[4] == null:
			(e[0] as Callable).call(pl.node, e[3])
		else:
			(e[0] as Callable).call(pl.node, e[3], e[4])
		pl.node.position = pl.home
		pl.node.rotation = pl.turn
		_body.add_child(pl.node)
		_plates.append(pl)
	_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.85
	cap.height = 2.8
	_shape.shape = cap
	_shape.position.y = 1.4
	add_child(_shape)
	_ring = _p(self, MeshKit.ring(1.0, 1.0, Vector2(0.05, 0.16), 44), Mats.toon(Color(1.0, 0.7, 0.4), {"emission": Color(1.2, 0.6, 0.2), "outline": 0.0}))
	_ring.top_level = true
	_ring.visible = false
	_dust = FoeKit.motes(Color(1.0, 0.62, 0.28), 40, 4.0, 0.14, 0.8)
	_dust.one_shot = true
	_dust.explosiveness = 0.95
	add_child(_dust)


func _p(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return WorldProps.part(parent, mesh, mat, pos, scl)


func open_() -> bool:
	return state == "bare"


func round_() -> int:
	return clampi((MAX_HP - hp) / EACH, 0, 2)


func take_hit(from: Node3D, dmg: int) -> void:
	if hp <= 0 or _hurt > 0.0:
		return
	_hurt = 0.26
	if not open_():
		Sfx.play("block", -6.0, 0.7)
		_bump += 1
		if _bump >= 3 and not _hinted:
			_hinted = true
			GameState.show_message("Flick: \"He's wearing all the armor in the whole castle! Let him throw it all at us, and then hit him!\"")
		return
	var floor_: int = MAX_HP - EACH * (round_() + 1)
	hp = maxi(hp - dmg, floor_)
	Sfx.play("hit", -3.0, 0.8)
	_burst(global_position + Vector3(0, 1.5, 0))
	if hp <= 0:
		state = "dead"
		_timer = 1.6
		remove_from_group("enemy")
		died.emit()
	elif hp <= floor_:
		_timer = minf(_timer, 0.2)
	if from != null and is_instance_valid(from):
		pass


func _burst(at: Vector3) -> void:
	_dust.global_position = at
	_dust.restart()


func _physics_process(delta: float) -> void:
	if GameState.message_text != "" and state != "dead":
		return
	_t += delta
	_hurt = maxf(0.0, _hurt - delta)
	var ember: EmberPlayer = get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	_timer -= delta
	var to: Vector3 = ember.global_position - global_position
	to.y = 0.0
	velocity = Vector3(0, -4.0, 0)
	match state:
		"wait":
			_face(to, 3.2, delta)
			_stroll(to, 1.5)
			if _timer <= 0.0:
				if to.length() < 3.0 and _slammed <= 0.0:
					state = "slam"
					_timer = 1.0
				else:
					state = "throw"
					_next = 0
					_timer = 0.3
					volleys += 1
		"slam":
			# the whole heap goes up on its toes, and comes down
			if _timer <= 0.0:
				_slammed = 4.0
				_ring_r = 0.8
				Sfx.play("stone", 0.0, 0.6)
				if to.length() < 2.3:
					ember.hurt(1, global_position)
				state = "wait"
				_timer = 0.9
		"throw":
			_face(to, 4.0, delta)
			if _next >= _plates.size():
				if _timer <= 0.0:
					state = "bare"
					_dealt = 0
					_timer = 5.5
					Sfx.play("wisp", -6.0, 1.3)
			else:
				var pl: Plate = _plates[_next]
				if pl.mode == "worn" and _timer <= 0.0:
					pl.mode = "lift"
					pl.t = 0.0
					Sfx.play("ring", -12.0, 0.8 + 0.06 * _next)
					_paint(pl, true)
				elif pl.mode == "lift" and pl.t > [0.76, 0.65, 0.56][round_()]:
					_hurl(pl, ember)
					_next += 1
					_timer = [0.50, 0.38, 0.32][round_()]
					if _next == _plates.size():
						_timer = 0.9
		"bare":
			# nothing on but a coal and an embarrassed look: it hops backwards, away from her
			_face(to, 2.0, delta)
			if to.length() < 4.0 and _hurt <= 0.0:
				var back: Vector3 = global_position - to.normalized() * 1.0 - arena
				back.y = 0.0
				if back.length() < 7.5:
					velocity += -to.normalized() * 1.0
			if _timer <= 0.0:
				state = "call"
				_timer = 1.2            # (it rattles for a good while: time to get out of the way, or behind the shield)
				Sfx.play("ring", -4.0, 0.5)
		"call":
			if _timer <= 0.0:
				var all := true
				for pl in _plates:
					if pl.mode == "lie" or pl.mode == "fly":
						pl.mode = "home"
						pl.t = 0.0
						pl.from = pl.node.global_position
						_paint(pl, true)
					all = all and pl.mode == "worn"
				if all:
					state = "wait"
					_timer = 1.5
					Sfx.play("hit", -2.0, 0.5)
					_burst(global_position + Vector3(0, 1.6, 0))
		"dead":
			velocity = Vector3.ZERO
			_coal.scale = Vector3(0.34, 0.38, 0.32) * maxf(0.02, _timer / 1.6)
			_light.light_energy = maxf(0.0, _timer)
			_spine.rotation.x = lerpf(_spine.rotation.x, -1.45, 1.0 - exp(-3.0 * delta))
			for pl in _plates:
				if pl.mode != "lie":
					_fall(pl)
			_plates_move(ember, delta)
			if _timer <= -2.0:
				_shape.disabled = true
				set_physics_process(false)
			return
	_slammed = maxf(0.0, _slammed - delta)
	move_and_slide()
	_plates_move(ember, delta)
	_wave(ember, delta)
	_pose(delta, to)


func _stroll(to: Vector3, pace: float) -> void:
	if to.length() > 5.5:
		velocity += to.normalized() * pace


func _face(to: Vector3, rate: float, delta: float) -> void:
	if to.length() > 0.1:
		rotation.y = rotate_toward(rotation.y, atan2(to.x, to.z), rate * delta)


func _paint(pl: Plate, on: bool) -> void:
	for c in pl.node.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).material_overlay = _overlay() if on else null


static var _over: StandardMaterial3D


static func _overlay() -> StandardMaterial3D:
	if _over == null:
		_over = StandardMaterial3D.new()
		_over.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_over.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_over.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_over.albedo_color = Color(1.0, 0.42, 0.10, 0.55)
	return _over


func _hurl(pl: Plate, ember: EmberPlayer) -> void:
	var at: Vector3 = pl.node.global_position
	var bs: Basis = pl.node.global_basis
	pl.node.top_level = true
	pl.node.global_transform = Transform3D(bs, at)
	pl.low = round_() >= 1 and _next % 3 == 2
	var aim: Vector3 = ember.global_position + Vector3(ember.velocity.x, 0, ember.velocity.z) * (0.10 * round_()) + Vector3(0, 0.45 if pl.low else 1.15, 0)
	if pl.low:
		pl.node.global_position.y = arena.y + 0.5
		at = pl.node.global_position
	pl.vel = (aim - at).normalized() * (11.0 + 1.2 * round_())
	pl.spin = Vector3(0, 13.0, 0) if pl.low else Vector3(9.0, 5.0, 0)
	pl.mode = "fly"
	pl.t = 0.0
	Sfx.play("swing", -3.0, 0.7)


func _fall(pl: Plate) -> void:
	if not pl.node.top_level:
		var tf: Transform3D = pl.node.global_transform
		pl.node.top_level = true
		pl.node.global_transform = tf
	pl.mode = "lie"
	pl.t = 0.0
	_paint(pl, false)


func _plates_move(ember: EmberPlayer, delta: float) -> void:
	for i in _plates.size():
		var pl: Plate = _plates[i]
		pl.t += delta
		var n: Node3D = pl.node
		var chest: Vector3 = ember.global_position + Vector3(0, 0.9, 0)
		match pl.mode:
			"lift":
				n.position = pl.home + Vector3(0, 0.55, 0.35) * smoothstep(0.0, 0.4, pl.t) + Vector3(sin(_t * 60.0) * 0.02, 0, 0)
			"fly":
				n.global_position += pl.vel * delta
				n.rotate_y(pl.spin.y * delta)
				if not pl.low:
					n.rotate_object_local(Vector3.RIGHT, pl.spin.x * delta)
				var d: Vector3 = n.global_position - chest
				var near: bool = Vector2(d.x, d.z).length() < 0.75 and (d.y < 1.2 and d.y > -1.1 if not pl.low else ember.global_position.y < arena.y + 0.75)
				if near and ember._ash <= 0.0:
					var before: int = GameState.hearts
					# (it comes from HIM, wherever it left his shoulder: close up, a piece starts beside her, and a shield held
					# square to him was no use against it)
					ember.hurt(1, global_position)
					MirrorPlate.turn(ember, self, n.global_position)
					pl.vel = -pl.vel * 0.25 + Vector3(0, 2.0, 0)
					if GameState.hearts == before:
						_burst(n.global_position)
					_fall(pl)
				elif Vector2(n.global_position.x - arena.x, n.global_position.z - arena.z).length() > 11.0 or n.global_position.y < arena.y + 0.05 or pl.t > 2.4:
					Sfx.play("block", -10.0, 0.6)
					_fall(pl)
			"lie":
				var rest: float = arena.y + 0.18
				pl.vel.y -= 18.0 * delta
				pl.vel.x = move_toward(pl.vel.x, 0.0, 8.0 * delta)
				pl.vel.z = move_toward(pl.vel.z, 0.0, 8.0 * delta)
				if n.global_position.y > rest or pl.vel.y > 0.0:
					n.global_position += pl.vel * delta
				else:
					n.global_position.y = rest
					pl.vel = Vector3.ZERO
				if state == "call":
					n.global_position += Vector3(sin(_t * 70.0 + i), 0, cos(_t * 63.0 + i)) * 0.015
			"home":
				var u: float = smoothstep(0.0, 1.0, minf(1.0, pl.t / (0.55 + 0.05 * i)))
				var goal: Vector3 = _body.to_global(pl.home)
				n.global_position = pl.from.lerp(goal, u) + Vector3(0, sin(u * PI) * 0.8, 0)
				n.rotate_y(9.0 * delta)
				var d: Vector3 = n.global_position - chest
				if d.length() < 0.75 and u < 0.9 and ember._ash <= 0.0:
					ember.hurt(1, n.global_position)
				if u >= 1.0:
					n.top_level = false
					n.position = pl.home
					n.rotation = pl.turn
					n.scale = Vector3.ONE
					pl.mode = "worn"
					_paint(pl, false)
					Sfx.play("block", -14.0, 1.1 + 0.05 * i)


func _wave(ember: EmberPlayer, delta: float) -> void:
	if _ring_r < 0.0:
		return
	var before: float = _ring_r
	_ring_r += 7.6 * delta
	_ring.visible = true
	_ring.global_position = Vector3(global_position.x, arena.y + 0.14, global_position.z)
	_ring.scale = Vector3(_ring_r, 1.0, _ring_r)
	var d: Vector3 = ember.global_position - global_position
	d.y = 0.0
	if d.length() >= before and d.length() < _ring_r and ember.is_on_floor():
		ember.hurt(1, global_position)
	if _ring_r > 9.0:
		_ring_r = -1.0
		_ring.visible = false


func _pose(delta: float, _to: Vector3) -> void:
	var k: float = 1.0 - exp(-9.0 * delta)
	var up := 0.0
	if state == "slam":
		up = 0.9 * smoothstep(1.0, 0.3, _timer)
	elif state == "bare":
		up = 0.12 * absf(sin(_t * 9.0))
	else:
		up = 0.05 * absf(sin(_t * 5.0))
	_body.position.y = lerpf(_body.position.y, up, 1.0 - exp(-16.0 * delta))
	_body.rotation.z = lerpf(_body.rotation.z, sin(_t * 2.6) * 0.05, k)
	for pl in _plates:
		if pl.mode == "worn":
			pl.node.position = pl.home + Vector3(0, 0.03 * sin(_t * 5.0 + pl.home.x * 4.0), 0)
	var beat: float = 0.6 + 0.4 * sin(_t * (11.0 if open_() else 4.0))
	_coal_mat.set_shader_parameter("emission", Color(4.0, 3.0, 2.0) if _hurt > 0.0 and open_() else Color(2.4, 0.85, 0.12) * (0.7 + beat * (0.9 if open_() else 0.3)))
	_light.light_energy = (3.2 if open_() else 1.2) * (0.7 + 0.3 * beat)
