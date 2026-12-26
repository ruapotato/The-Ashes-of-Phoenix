class_name FoeSitter
extends FoeKit
## An old sitter: a mountain of grey feathers that has been on the same nest since the forest emptied, and
## will not hear that nothing is going to hatch. She lobs her cold eggs at anyone who comes near; each lies
## where it fell, rocking and glowing, and then bursts. Swords only sink into the feathers. But an egg on
## the ground can be struck, and it rolls hard the way it is hit - straight back at her, if Ember stands on
## the right side of it. That knocks the wind out of her: her neck comes down, and then the sword bites.

const FLIGHT := 1.15
const PECK := 2.9


## One of her eggs.
class Egg extends StaticBody3D:
	const FUSE := 2.4
	const BLAST := 1.9
	var sitter: FoeSitter
	var mode := "fly"         # fly, lie, roll
	var vel := Vector3.ZERO
	var goal := Vector3.ZERO
	var up := Vector3.UP
	var age := 0.0
	var _mark: MeshInstance3D
	var _mat: ShaderMaterial
	var _shell: Node3D
	var _by: Node3D

	func _init() -> void:
		add_to_group("sitter_egg")
		set_meta("loose", true)      # nothing to stand on
		_mat = Mats.toon(Color.WHITE, {"outline": 0.012, "rim": 0.5})
		_shell = Node3D.new()
		_shell.position.y = 0.32
		add_child(_shell)
		WorldProps.part(_shell, FoeKit.shape("sitter_egg", func() -> Array:
			var g := RandomNumberGenerator.new()
			g.seed = 3
			var b: Array = [FoeKit.bit(MeshKit.column([[-0.34, 0.02, 0.02], [-0.31, 0.13, 0.13], [-0.2, 0.235, 0.235], [-0.04, 0.28, 0.28], [0.12, 0.25, 0.25], [0.26, 0.17, 0.17], [0.35, 0.08, 0.08], [0.38, 0.01, 0.01]], 16), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, Color(0.72, 0.73, 0.76), Color(0.90, 0.88, 0.84))]
			for i in 16:
				var y: float = g.randf_range(-0.22, 0.26)
				var a: float = g.randf() * TAU
				var r: float = 0.276 - y * y * 2.0 - maxf(0.0, y) * 0.22
				b.append(FoeKit.lump(Vector3(sin(a) * r, y, cos(a) * r), Vector3(0.035, 0.03, 0.035) * g.randf_range(0.5, 1.4), Color(0.36, 0.33, 0.40)))
			return b, 0.22, 7.0), _mat)
		_mark = FoeKit.blot(Color(0.9, 0.25, 0.05, 0.55))
		add_child(_mark)
		var cs := CollisionShape3D.new()
		cs.shape = FoeKit.ball_shape(0.34)
		cs.position.y = 0.32
		add_child(cs)

	func throw_to(at: Vector3, normal: Vector3, time: float) -> void:
		goal = at
		up = normal
		vel = (at - global_position) / time + Vector3(0, 7.0 * time, 0)
		FoeKit.lay(_mark, {"position": at, "normal": normal}, 0.2, 0.06)

	## Struck: away it goes, the way she is facing - to the sitter, if that is anywhere near where she aimed.
	func take_hit(from: Node3D, _dmg: int) -> void:
		if mode == "fly":
			return
		var way: Vector3 = from.global_basis.z
		way.y = 0.0
		way = way.normalized()
		if is_instance_valid(sitter) and not sitter.dying:
			var home_: Vector3 = sitter.global_position - global_position
			home_.y = 0.0
			if way.dot(home_.normalized()) > 0.78:
				way = home_.normalized()
		mode = "roll"
		_by = from
		age = 0.0
		vel = way * 13.0 + Vector3(0, 1.5, 0)
		_mark.visible = false
		Sfx.play("pop", -2.0, 0.6)

	func _physics_process(delta: float) -> void:
		if GameState.message_text != "":
			return
		age += delta
		var ember: EmberPlayer = get_tree().get_first_node_in_group("player") as EmberPlayer
		match mode:
			"fly":
				vel.y -= 14.0 * delta
				global_position += vel * delta
				_shell.rotation += Vector3(6.0, 1.0, 3.0) * delta
				var k: float = clampf(age / FoeSitter.FLIGHT, 0.0, 1.0)
				FoeKit.lay(_mark, {"position": goal, "normal": up}, 0.3 + 0.75 * k, 0.06)
				if ember and age > 0.4 and (ember.global_position + Vector3(0, 0.9, 0)).distance_to(global_position + Vector3(0, 0.3, 0)) < 0.75:
					FoeKit.land_blow(ember, global_position - Vector3(vel.x, 0, vel.z).normalized() * 0.6, 1)
					burst(false)
				elif age >= FoeSitter.FLIGHT:
					global_position = goal
					mode = "lie"
					age = 0.0
					Sfx.play("step_stone", -2.0, 0.7)
					_shell.rotation = Vector3(0, age, 0)
			"lie":
				# it rocks harder and glows brighter until it goes
				var k: float = age / FUSE
				_shell.rotation.z = sin(age * lerpf(9.0, 38.0, k * k)) * (0.12 + 0.2 * k)
				_shell.scale = Vector3.ONE * (1.0 + 0.12 * k * absf(sin(age * 12.0)))
				_mat.set_shader_parameter("emission", Color(1.5, 0.42, 0.08) * k * (0.6 + 0.4 * sin(age * lerpf(6.0, 34.0, k))))
				FoeKit.lay(_mark, {"position": goal, "normal": up}, BLAST * (0.55 + 0.45 * k), 0.06)
				if age > FUSE:
					burst(true)
			"roll":
				_shell.rotation.x += 16.0 * delta
				vel.y -= 14.0 * delta
				var step: Vector3 = vel * delta
				var a: Vector3 = global_position + Vector3(0, 0.34, 0)
				var skip: Array[RID] = [get_rid()]
				if ember:
					skip.append(ember.get_rid())
				var flat := Vector3(step.x, 0, step.z)
				var q := PhysicsRayQueryParameters3D.create(a, a + flat + flat.normalized() * 0.34, 1)
				q.exclude = skip
				var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
				if not hit.is_empty() and (hit["normal"] as Vector3).y < 0.6:
					var who_: Object = hit["collider"]
					if who_ is FoeSitter:
						(who_ as FoeSitter).winded()
					elif who_ is Node3D and (who_ as Node3D).is_in_group("enemy") and who_.has_method("take_hit"):
						who_.call("take_hit", _by if is_instance_valid(_by) else self, 2)
					burst(false)
					return
				global_position += step
				var q2 := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.8, 0), global_position - Vector3(0, 0.05, 0), 1)
				q2.exclude = skip
				var under: Dictionary = get_world_3d().direct_space_state.intersect_ray(q2)
				if not under.is_empty():
					global_position.y = (under["position"] as Vector3).y
					vel.y = 0.0
				if age > 1.3:
					burst(false)

	func burst(hurts: bool) -> void:
		var ember: EmberPlayer = get_tree().get_first_node_in_group("player") as EmberPlayer
		FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.3, 0), Color(1.0, 0.62, 0.25), 20, 5.0, 0.16)
		FoeKit.puff_in(get_parent(), global_position + Vector3(0, 0.3, 0), Color(0.6, 0.58, 0.58), 22, 3.0, 0.3)
		Sfx.play("shatter", -5.0, 0.8)
		if hurts and ember:
			var d: Vector3 = ember.global_position - global_position
			if Vector2(d.x, d.z).length() < BLAST and absf(d.y) < 1.8:
				FoeKit.land_blow(ember, global_position, 1)
		queue_free()


var _neck: Array[Node3D] = []        # a chain of three, then the head
var _head: Node3D
var _beak: Node3D
var _lids: Array[Node3D] = []
var _down: Node3D                    # the heap of feathers, that breathes
var _wings: Array[Node3D] = []
var _wait := 1.0
var _pecked := false
var _duds := 0                       # blows lost in the feathers


func _init() -> void:
	super()
	hp = 6
	notice = 16.0
	leash = 26.0
	stones = Vector2i(4, 6)
	five_chance = 1.0
	heart_chance = 0.7
	var grey := Color(0.56, 0.54, 0.60)
	var dusk := Color(0.27, 0.25, 0.33)
	var pale := Color(0.86, 0.83, 0.80)
	part(self, shape("sitter_nest", func() -> Array:
		var b: Array = woven(1.62, 0.55, 26, 31, Color(0.70, 0.52, 0.30), Color(0.32, 0.22, 0.15), 0.05)
		b.append_array(woven(1.52, 0.46, 13, 33, Color(0.44, 0.32, 0.21), Color(0.76, 0.60, 0.36), 0.045))
		b.append(lump(Vector3(0, 0.12, 0), Vector3(1.35, 0.30, 1.35), Color(0.20, 0.14, 0.11)))
		for i in 9:
			var a: float = i * 2.4 + 0.3
			var at := Vector3(sin(a) * 1.5, 0.35, cos(a) * 1.5)
			b.append(blade(at, at + Vector3(sin(a) * 0.35, -0.15, cos(a) * 0.35), 0.12, Color(0.72, 0.36, 0.12), Color(0.45, 0.26, 0.12), Vector3(0, 0.1, 0), Vector3(cos(a), 0, -sin(a))))
		return b), skin)
	_down = pivot(body, Vector3(0, 0.35, 0))
	part(_down, shape("sitter_down", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 12
		var b: Array = [lump(Vector3(0, 0.62, -0.05), Vector3(1.10, 0.92, 1.18), grey, dusk, 0.10)]
		# feathers in courses like slates, each course over the one below
		for row in 8:
			var k: float = row / 7.0
			var phi: float = lerpf(-0.10, 1.28, k)
			var n: int = int(lerpf(19.0, 6.0, k))
			for i in n:
				var a: float = TAU * (i + 0.5 * (row % 2)) / n + g.randf_range(-0.06, 0.06)
				var out := Vector3(sin(a) * cos(phi) * 1.12, sin(phi) * 0.94, cos(a) * cos(phi) * 1.20)
				var at: Vector3 = Vector3(0, 0.62, -0.05) + out * 0.97
				var hang: Vector3 = Vector3(sin(a) * 0.17, -0.52 + 0.14 * k, cos(a) * 0.17) * g.randf_range(0.85, 1.2) + out * 0.08
				b.append(blade(at, at + hang, 0.17, grey.lerp(pale, 0.30 * k + g.randf() * 0.12), dusk.lerp(grey, g.randf() * 0.35), out.normalized() * 0.11, Vector3(cos(a), 0, -sin(a)), 0.022, 0.62))
		# a ragged tail
		for i in 7:
			var s: float = (i - 3) * 0.16
			b.append(blade(Vector3(s, 0.75, -0.95), Vector3(s * 2.6, 1.05 + 0.12 * cos(i * 2.0), -1.95), 0.13, dusk, grey.lerp(dusk, 0.5), Vector3(0, 0.22, 0)))
		return b), skin)
	for sx: float in [1.0, -1.0]:
		var w: Node3D = pivot(_down, Vector3(sx * 0.92, 0.95, 0.10))
		part(w, shape("sitter_wing_%d" % int(sx), func() -> Array:
			var b: Array = [lump(Vector3(sx * 0.10, -0.08, -0.12), Vector3(0.17, 0.30, 0.52), grey, dusk, 0.1)]
			for i in 8:
				var k: float = i / 7.0
				b.append(blade(Vector3(sx * 0.18, 0.12 - k * 0.12, 0.28 - k * 0.62), Vector3(sx * (0.26 + 0.10 * k), -0.62 + 0.16 * k, 0.12 - k * 1.12), 0.12, grey.lerp(pale, 0.35), dusk, Vector3(sx * 0.12, 0, 0), Vector3(0, 0.3, 1), 0.02, 0.6))
			return b), skin)
		_wings.append(w)
	# the neck: bald, wrinkled, and longer than it has any business being
	var bald := Color(0.74, 0.58, 0.56)
	var joint: Node3D = pivot(_down, Vector3(0, 1.10, 0.62))
	for k in 3:
		part(joint, shape("sitter_neck_%d" % k, func() -> Array:
			var r: float = 0.20 - k * 0.028
			var b: Array = [stick(Vector3.ZERO, Vector3(0, 0.50, 0), r, r - 0.026, bald, Vector3(0, 0, 0.03), 12, bald.darkened(0.12))]
			for i in 4:
				b.append(bit(MeshKit.ring(r + 0.004, r + 0.004, Vector2(0.026, 0.024), 14, 5), Vector3(0, 0.06 + i * 0.12, 0.012), Vector3.ONE * (1.0 - i * 0.02), Vector3(0.16 * sin(i * 3.0), 0, 0.12 * cos(i * 2.0)), bald.darkened(0.16)))
			if k == 0:
				for i in 13:
					var a: float = TAU * i / 13.0
					b.append(blade(Vector3(sin(a) * 0.16, 0.12, cos(a) * 0.16), Vector3(sin(a) * 0.46, -0.10, cos(a) * 0.46), 0.10, pale, pale.darkened(0.2), Vector3(0, 0.12, 0), Vector3(cos(a), 0, -sin(a)), 0.03))
			return b), skin)
		_neck.append(joint)
		joint = pivot(joint, Vector3(0, 0.46, 0))
	_head = joint
	part(_head, shape("sitter_head", func() -> Array:
		var b: Array = [lump(Vector3(0, 0.10, 0.04), Vector3(0.21, 0.20, 0.25), bald, bald.darkened(0.15), 0.08)]
		b.append(stick(Vector3(0, 0.12, 0.20), Vector3(0, -0.02, 0.78), 0.125, 0.020, Color(0.42, 0.38, 0.34), Vector3(0, 0.09, 0), 9, Color(0.70, 0.62, 0.46)))
		for i in 7:       # three hairs, more or less
			b.append(blade(Vector3((i - 3) * 0.03, 0.27, -0.04), Vector3((i - 3) * 0.11, 0.50 + 0.07 * sin(i * 2.3), -0.22), 0.022, pale, grey, Vector3(0, 0.06, -0.02)))
		for sx: float in [1.0, -1.0]:
			b.append(bit(MeshKit.ring(0.078, 0.078, Vector2(0.026, 0.03), 14, 5), Vector3(sx * 0.165, 0.16, 0.13), Vector3.ONE, Vector3(PI * 0.5, sx * 0.95, 0), bald.darkened(0.3)))
		return b), skin)
	_beak = pivot(_head, Vector3(0, 0.03, 0.18))
	part(_beak, shape("sitter_beak", func() -> Array: return [stick(Vector3.ZERO, Vector3(0, -0.07, 0.48), 0.09, 0.016, Color(0.38, 0.34, 0.30), Vector3(0, 0.02, 0), 8, Color(0.60, 0.52, 0.38))]), skin)
	var eye := Mats.toon(Color(1.0, 0.86, 0.45), {"emission": Color(0.75, 0.52, 0.12), "outline": 0.0})
	var black := Mats.toon(Color(0.06, 0.04, 0.05), {"outline": 0.0})
	for sx: float in [1.0, -1.0]:
		var e: Node3D = pivot(_head, Vector3(sx * 0.165, 0.16, 0.13))
		e.rotation.y = sx * 0.95
		part(e, WorldProps.ball(), eye, Vector3.ZERO, Vector3(0.076, 0.076, 0.05))
		part(e, WorldProps.ball(), black, Vector3(-sx * 0.012, 0, 0.042), Vector3(0.026, 0.026, 0.014))
		var lid: Node3D = pivot(e, Vector3.ZERO)
		part(lid, shape("sitter_lid", func() -> Array: return [lump(Vector3(0, 0.05, 0.008), Vector3(0.09, 0.055, 0.066), Color(0.62, 0.46, 0.46), Color(0.50, 0.36, 0.38))]), skin)
		_lids.append(lid)
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.25
	cyl.height = 2.0
	collider(cyl, Vector3(0, 1.0, 0))


func eggs() -> int:
	return get_tree().get_nodes_in_group("sitter_egg").filter(func(n: Node) -> bool: return (n as Egg).sitter == self and not n.is_queued_for_deletion()).size()


func armour(_from: Node3D, dmg: int) -> int:
	return dmg if state == "winded" else 0


func turned(_from: Node3D) -> void:
	Sfx.play("rustle", -4.0, 0.5)
	puff(global_position + Vector3(0, 1.2, 0) + global_basis.z * 0.9, Color(0.75, 0.73, 0.78), 9, 2.2, 0.14)
	_duds += 1
	if state == "idle":
		go("wake")


func felt(_from: Node3D, _dmg: int) -> void:
	Sfx.play("cluck", -3.0, 0.45)
	puff(global_position + Vector3(0, 1.0, 0) + global_basis.z, Color(0.75, 0.73, 0.78), 12, 3.0, 0.14)


## One of her own eggs has come back to her.
func winded() -> void:
	if dying:
		return
	if state != "winded":
		_hurt = 0.0
	go("winded")
	take_hit(self, 1)


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	fall(delta)
	match state:
		"idle":
			if wants(ember, dist):
				go("wake")
				Sfx.play("cluck", -5.0, 0.4)
		"wake":
			turn(to, 2.0, delta)
			if st > 0.8:
				go("watch")
				_wait = 0.4
		"watch":
			turn(to, 1.9, delta)
			_wait -= delta
			if not wants(ember, dist, true):
				go("idle")
			elif dist < PECK and in_front(to, 0.8) and absf(ember.global_position.y - global_position.y) < 1.6 and st > 0.5:
				go("peck")
				_pecked = false
				Sfx.play("cluck", -8.0, 0.6)
			elif _wait <= 0.0 and dist > PECK + 0.4 and eggs() < 3 and in_front(to, 0.7):
				go("strain")
				Sfx.play("cluck", -7.0, 0.32)
		"strain":
			turn(to, 1.0, delta)
			if st > 0.85:
				_lob(ember)
				go("watch")
				_wait = rng.randf_range(1.5, 2.2)
		"peck":
			if st < 0.4:
				turn(to, 2.5, delta)
			elif st > 0.55 and not _pecked:
				_pecked = true
				Sfx.play("swing", -5.0, 0.8)
				if dist < PECK + 0.2 and in_front(to, 0.75) and absf(ember.global_position.y - global_position.y) < 1.6:
					strike(ember, global_position)
			if st > 1.15:
				go("watch")
		"winded":
			if st > 3.2:
				go("watch")
				_wait = 0.6


func _lob(ember: EmberPlayer) -> void:
	var e := Egg.new()
	e.sitter = self
	get_parent().add_child(e)
	e.global_position = global_position + Vector3(0, 2.0, 0) - global_basis.z * 0.9
	e.add_collision_exception_with(ember)       # it must not shove her about, nor be stood on
	var at: Vector3 = ember.global_position
	var away: Vector3 = at - global_position
	away.y = 0.0
	at = global_position + away.limit_length(notice * 1.2) + Vector3(0, at.y - global_position.y, 0)
	var hit: Dictionary = floor_at(at, 1.4, 6.0)
	if hit.is_empty():
		hit = {"position": at, "normal": Vector3.UP}
	e.throw_to(hit["position"], hit["normal"], FLIGHT)
	Sfx.play("pop", -1.0, 0.45)
	puff(global_position + Vector3(0, 1.6, 0) - global_basis.z * 0.9, Color(0.75, 0.73, 0.78), 7, 2.0, 0.14)


func pose(delta: float) -> void:
	var breath: float = sin(t * (1.1 if state == "idle" else 2.2))
	var squat := 1.0 + breath * 0.018
	var bend := Vector3(-0.25, 0.30, 0.45)        # pitch of the three neck joints
	var head := -0.45
	var look := sin(t * 0.8) * 0.18
	var lid := 0.35                               # 0 open, 1 shut
	var gape := 0.03
	var wing := 0.0
	var rate := 7.0
	match state:
		"idle":
			bend = Vector3(0.75, 1.0, 0.95) + Vector3.ONE * breath * 0.02
			head = -1.2
			lid = 1.0
			look = 0.35
		"wake":
			bend = Vector3(-0.35, 0.05, 0.1)
			head = 0.1 + sin(st * 28.0) * 0.05
			lid = 0.0
			gape = 0.4
			wing = 0.5
			rate = 14.0
		"strain":
			squat = 1.0 - 0.24 * smoothstep(0.0, 0.7, st) + sin(t * 44.0) * 0.012
			bend = Vector3(0.05, -0.15, -0.1)
			head = 0.12
			lid = 0.85
			wing = 0.28 + sin(t * 40.0) * 0.05
			look = sin(t * 40.0) * 0.03
		"peck":
			rate = 16.0
			lid = 0.0
			if st < 0.5:
				bend = Vector3(-0.75, -0.35, 0.75)       # drawn right back
				head = 0.2
			elif st < 0.8:
				bend = Vector3(1.05, 0.35, 0.15)
				head = -0.25
				rate = 40.0
				gape = 0.45
			else:
				bend = Vector3(0.7, 0.5, 0.3)
		"winded":
			bend = Vector3(1.35, 0.55, 0.30) + Vector3(0, 0, sin(t * 5.0) * 0.06)
			head = -0.9
			gape = 0.45 + sin(t * 7.0) * 0.12
			lid = 0.55
			look = sin(t * 4.0) * 0.3
			wing = 0.75
			squat = 0.90 + 0.06 * exp(-st * 4.0) * cos(st * 24.0)
	if state == "watch" and _wait < -0.0:
		lid = 0.2
	if _hurt > 0.0:
		wing += 0.4
		squat -= _hurt * 0.35
	for i in 3:
		_neck[i].rotation.x = near_to(_neck[i].rotation.x, bend[i], rate, delta)
		_neck[i].rotation.z = near_to(_neck[i].rotation.z, look * 0.4 * (1.0 if i != 1 else -1.0), rate, delta)
	_head.rotation.x = near_to(_head.rotation.x, head, rate, delta)
	_head.rotation.y = near_to(_head.rotation.y, look, rate, delta)
	_beak.rotation.x = near_to(_beak.rotation.x, gape, 14.0, delta)
	for l: Node3D in _lids:
		l.rotation.x = near_to(l.rotation.x, lerpf(-0.95, 0.35, 1.0 if fmod(t, 4.1) < 0.1 else lid), 18.0, delta)
	_down.scale = _down.scale.lerp(Vector3(2.0 - squat, squat, 2.0 - squat), 1.0 - exp(-20.0 * delta))
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		_wings[i].rotation.z = near_to(_wings[i].rotation.z, sx * wing + sx * (sin(t * 26.0) * 0.12 if state == "wake" else 0.0), 11.0, delta)


func die() -> void:
	for n: Node in get_tree().get_nodes_in_group("sitter_egg"):
		if (n as Egg).sitter == self:
			(n as Egg).burst(false)
	for i in 3:
		puff(global_position + Vector3(0, 0.6 + i * 0.5, 0), Color(0.78, 0.76, 0.82), 20, 4.5, 0.26)
	Sfx.play("cluck", -2.0, 0.35)
	super()


## She sighs flat into her own nest, and the nest is left.
func die_pose(k: float) -> void:
	var f: float = smoothstep(0.0, 0.9, k)
	_down.scale = Vector3(1.0 + f * 0.12, maxf(0.03, 1.0 - f), 1.0 + f * 0.12)
	_neck[0].rotation.x = lerpf(_neck[0].rotation.x, 1.6, 0.1)
