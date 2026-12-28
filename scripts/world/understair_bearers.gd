class_name UnderStairBearers
extends CharacterBody3D
## THE BEARERS - four strong men engaged by the day to carry a stone coffin to where it is going. Nobody told them where.
##
##   They walk round after Ember with it, and then the front pair dip and stamp (the tell), and they RUN at her with it,
##   like a ram. They cannot turn while they run, and they cannot stop: they stop at the wall, and stand there seeing stars.
##   In front there is only coffin, and it turns a blade. The men are at the corners.
##   With two of them gone the back end drags, and they swing the whole thing round on it: jump.
##   With none of them left the coffin gets up by itself. It hops. When it has hopped three times it has to open its lid
##   for a breath, and a bolt of fire, or a blade, will go in.

signal done_

const WIDE := 1.35             # half its width, and room for her beside it
const LONG := 1.55                    # from the middle to the front of the coffin
const RUN := 10.5
const EDGE := 13.0                     # where the wall stops them (there is no standing clear of them against it)

var music_cue := "combat"
var arena := Vector3.ZERO
var state := "walk"                   # walk, dip, run, stars, creak, swing, stand, hop, land, gasp, over
var st := 0.0
var men: Array = []                   # {node, hp, off, down}
var inside := 5                       # what is left of the Alderman's temper
var runs := 0
var hits := 0
var _box: Node3D
var _lid: Node3D
var _all: Node3D
var _dark: MeshInstance3D
var _t := 0.0
var _cd := 0.0
var _flash := 0.0
var _hops := 0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _struck := false
var _skin: ShaderMaterial
var _shape: CollisionShape3D


func _init() -> void:
	add_to_group("enemy")
	collision_layer = 1
	collision_mask = 5
	_all = Node3D.new()
	add_child(_all)
	_box = Node3D.new()
	_box.position.y = 1.72
	_all.add_child(_box)
	_skin = Mats.toon(Color(0.52, 0.50, 0.58), {"color2": Color(0.70, 0.67, 0.72), "gradient": 1.0, "outline": 0.013, "grain": 0.3, "grain_scale": 4.0, "shade_soft": 0.1})
	var trim := Mats.toon(Color(0.78, 0.60, 0.30), {"outline": 0.008, "spec": 0.7})
	# a coffin, shouldered: wide a third of the way down, and narrower to the feet
	_part(_box, _slab_mesh([[-1.55, 0.36], [-0.9, 0.44], [0.75, 0.60], [1.55, 0.42]], 0.0, 0.62), _skin, Vector3.ZERO)
	for y: float in [0.05, 0.56]:
		_part(_box, _slab_mesh([[-1.62, 0.41], [-0.9, 0.49], [0.75, 0.65], [1.62, 0.47]], y - 0.05, y + 0.05), _skin, Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:
		_part(_box, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.52, -0.08, -1.9), Vector3(sx * 0.52, -0.08, 1.9)]), [0.07, 0.07], 7), Mats.toon(Color(0.26, 0.17, 0.11), {"outline": 0.01}), Vector3.ZERO)
		for z: float in [-0.9, 0.1, 0.95]:
			_part(_box, MeshKit.ring(0.12, 0.12, Vector2(0.022, 0.022), 14, 5), trim, Vector3(sx * (0.50 if z < 0.0 else 0.62), 0.28, z)).rotation.z = PI * 0.5
	_dark = _part(_box, _slab_mesh([[-1.40, 0.28], [-0.9, 0.35], [0.75, 0.50], [1.40, 0.33]], 0.60, 0.615), Mats.toon(Color(0.02, 0.01, 0.03), {"outline": 0.0, "rim": 0.0}), Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:
		_part(_box, WorldProps.ball(), Mats.toon(Color(0.8, 0.9, 1.0), {"emission": Color(0.7, 1.2, 1.9), "outline": 0.0}), Vector3(sx * 0.15, 0.625, 0.95), Vector3(0.07, 0.03, 0.05))
	_lid = Node3D.new()
	_lid.position = Vector3(-0.55, 0.62, 0)
	_box.add_child(_lid)
	_part(_lid, _slab_mesh([[-1.64, 0.43], [-0.9, 0.51], [0.75, 0.67], [1.64, 0.49]], 0.0, 0.14), _skin, Vector3(0.55, 0, 0))
	_part(_lid, _slab_mesh([[-1.30, 0.22], [-0.9, 0.28], [0.75, 0.42], [1.30, 0.26]], 0.14, 0.20), _skin, Vector3(0.55, 0, 0))
	# the Alderman himself, in relief, with his chain of office
	var who := UnderStairFolk.new("baker", 0.95, true)
	who.rotation = Vector3(PI * 0.5, 0, 0)
	who.position = Vector3(0.55, 0.19, -0.80)
	who.scale = Vector3(0.75, 1.0, 0.35)
	_lid.add_child(who)
	for e: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var m := UnderStairFolk.new("bearer", 0.35)
		m.position = Vector3(e.x * 0.62, 0, e.y * 1.30)
		_all.add_child(m)
		men.append({"node": m, "hp": 4, "off": Vector3(e.x * 0.62, 0, e.y * 1.30), "down": false})
	_shape = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.5, 2.0, 3.0)
	_shape.shape = b
	_shape.position.y = 1.05
	add_child(_shape)
	var l := OmniLight3D.new()
	l.light_color = Color(0.90, 0.80, 1.0)
	l.light_energy = 1.3
	l.omni_range = 6.0
	l.position.y = 3.2
	add_child(l)


func _part(p: Node3D, m: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	return WorldProps.part(p, m, mat, pos, scl)


## A flat shape given by its half-widths along z, between two heights.
static func _slab_mesh(prof: Array, y0: float, y1: float) -> ArrayMesh:
	var list: Array = []
	for i in prof.size() - 1:
		var a: Array = prof[i]
		var b: Array = prof[i + 1]
		var ps := PackedVector3Array()
		for e: Array in [a, b]:
			ps.append_array(PackedVector3Array([Vector3(-float(e[1]), y1, e[0]), Vector3(float(e[1]), y1, e[0]), Vector3(float(e[1]) * 0.96, y0, e[0]), Vector3(-float(e[1]) * 0.96, y0, e[0])]))
		var l: Array = BurntKeepKit.lump8(ps)
		list.append([l[0], Transform3D(Basis.IDENTITY, l[1])])
	return BurntKeepKit.bunch(list)


func up_men() -> int:
	var n := 0
	for m: Dictionary in men:
		n += 0 if m["down"] else 1
	return n


func go(s: String) -> void:
	state = s
	st = 0.0
	_struck = false


## A blow falls on whichever of them is nearest to it.
func take_hit(from: Node3D, dmg: int) -> void:
	if _cd > 0.0 or state == "over":
		return
	var l: Vector3 = to_local(from.global_position)
	if up_men() == 0:
		if state == "gasp":
			_cd = 0.35
			inside -= 1
			hits += 1
			_flash = 0.16
			Sfx.play("hurt", -8.0, 0.6)
			if inside <= 0:
				_finish()
		else:
			_cd = 0.25
			Sfx.play("block", -6.0, 0.7)
		return
	# head on there is nothing to hit but stone
	if state != "stars" and l.z > 1.7 and absf(l.x) < 0.9:
		_cd = 0.25
		Sfx.play("block", -6.0, 0.7)
		return
	var best: Dictionary = {}
	var bd := 3.4
	for m: Dictionary in men:
		if not m["down"]:
			var d: float = Vector2(l.x - (m["off"] as Vector3).x, l.z - (m["off"] as Vector3).z).length()
			if d < bd:
				bd = d
				best = m
	if best.is_empty():
		return
	_cd = 0.30
	_flash = 0.14
	hits += 1
	best["hp"] = int(best["hp"]) - (dmg + 1 if state == "stars" else dmg)
	Sfx.play("hurt", -12.0, 0.7)
	if int(best["hp"]) <= 0:
		_drop(best)


func _drop(m: Dictionary) -> void:
	m["down"] = true
	var n: Node3D = m["node"]
	Sfx.play("rustle", -4.0, 0.6)
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember and GameState.has_item("breath"):
		ember.breath_left = minf(1.0, ember.breath_left + 0.34)
	var tw := create_tween()
	# he lets go of his corner, sits down backwards, and is a heap of what he was
	tw.tween_property(n, "rotation:x", 0.35, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "rotation:x", -1.45, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Sfx.play("hit", -7.0, 0.5)
		FoeKit.puff_in(self, n.global_position + Vector3(0, 0.2, 0), Color(0.66, 0.64, 0.66), 22, 2.2, 0.26))
	tw.tween_interval(0.25)
	tw.tween_property(n, "scale", Vector3(1.25, 1.0, 0.05), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: n.visible = false)
	if up_men() == 2 or up_men() == 0:
		go("stand" if up_men() == 0 else "creak")
	if up_men() == 0:
		Sfx.play("stone", 0.0, 0.6)


## Coming down, it shoulders her out from under itself: it must never press her into the floor.
func _shoulder(ember: EmberPlayer, u: float, delta: float) -> void:
	if u >= 1.0:
		ember.remove_collision_exception_with(self)
	elif not ember.get_collision_exceptions().has(self):
		ember.add_collision_exception_with(self)
	var l: Vector3 = to_local(ember.global_position)
	if u < 0.45 or absf(l.x) > WIDE or absf(l.z) > LONG + 0.45 or ember.global_position.y > global_position.y + 1.1:
		return
	var side: float = 1.0 if l.x >= 0.0 else -1.0
	for s: float in [side, -side]:
		var way: Vector3 = global_basis.x * (s * WIDE - l.x)
		if u < 1.0:
			way = way.limit_length(9.0 * delta)
		if ember.move_and_collide(way, true) == null:
			ember.move_and_collide(way)
			return


func _finish() -> void:
	state = "over"
	st = 0.0
	remove_from_group("enemy")
	collision_layer = 0
	music_cue = ""
	Sfx.play("stone", 0.0, 0.5)


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return
	_t += delta
	st += delta
	_cd = maxf(0.0, _cd - delta)
	_flash = maxf(0.0, _flash - delta)
	_skin.set_shader_parameter("emission", Color(0.6, 0.5, 0.4) if _flash > 0.0 else Color(0, 0, 0))
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	var to: Vector3 = ember.global_position - global_position
	to.y = 0.0
	var out: Vector3 = (global_position - arena) * Vector3(1, 0, 1)
	var n: int = up_men()
	var go_v := Vector3.ZERO
	match state:
		"walk":
			_turn(to, 0.95 + 0.25 * (4 - n), delta)
			if to.length() > 3.4:
				go_v = global_basis.z * ((2.1 if n > 2 else 1.7) + 1.2 * smoothstep(6.0, 12.0, to.length()))
			if n <= 2 and st > 2.6 and to.length() < 4.6:
				go("creak")
			elif st > 2.4 and _ahead(to) > 0.95 and to.length() < 16.0:
				go("dip")
				Sfx.play("stone", -8.0, 1.3)
		"dip":
			if st < 0.55:
				_turn(to, 0.8, delta)
			if st > 1.0:
				go("run")
				runs += 1
				Sfx.play("swing", 0.0, 0.4)
		"run":
			go_v = global_basis.z * (RUN if n > 2 else 7.5)
			_ram(ember)
			var nose: Vector3 = out + global_basis.z * LONG
			if st > 0.15 and nose.length() > EDGE and nose.dot(global_basis.z) > 0.0 or st > 2.6:
				go("stars")
				Sfx.play("stone", 0.0, 0.7)
				_dust(global_position + global_basis.z * 1.8)
		"stars":
			if st > (3.0 if n > 2 else 2.4):
				go("walk")
		"creak":
			if st > 0.95:
				go("swing")
				Sfx.play("swing", 0.0, 0.35)
		"swing":
			rotation.y += delta * 5.2
			if ember.global_position.y < global_position.y + 0.55 and to.length() < 2.9 and not _struck:
				if FoeKit.land_blow(ember, global_position, 1) != "":
					_struck = true
			if st > 1.35:
				go("stars")
		"stand":
			if st > 1.6:
				_hops = 0
				go("hop")
				_leap(to)
		"hop":
			var u: float = minf(st / 0.75, 1.0)
			global_position = Vector3(lerpf(_from.x, _to.x, u), arena.y + 0.05 + sin(u * PI) * 1.7, lerpf(_from.z, _to.z, u))
			_turn(to, 2.6, delta)
			_shoulder(ember, u, delta)
			if u >= 1.0:
				go("land")
				Sfx.play("stone", -1.0, 0.8)
				_dust(global_position)
				if to.length() < 2.1 and ember.global_position.y < arena.y + 0.7:
					FoeKit.land_blow(ember, global_position, 1)
				_hops += 1
			return
		"land":
			_turn(to, 2.0, delta)
			if st > 0.65:
				if _hops >= 3:
					_hops = 0
					go("gasp")
					Sfx.play("wisp", -2.0, 0.5)
				else:
					go("hop")
					_leap(to)
		"gasp":
			_turn(to, 0.6, delta)
			if st > 3.4:
				go("land")
		"over":
			if st > 1.3 and not _struck:
				_struck = true
				done_.emit()
			velocity = Vector3.ZERO
			_pose(delta, n)
			return
	velocity.x = move_toward(velocity.x, go_v.x, (40.0 if state == "run" else 12.0) * delta)
	velocity.z = move_toward(velocity.z, go_v.z, (40.0 if state == "run" else 12.0) * delta)
	if state in ["stars", "land", "gasp"]:
		velocity.x = 0.0
		velocity.z = 0.0
	velocity.y = -0.5 if is_on_floor() else velocity.y - 20.0 * delta
	move_and_slide()
	if out.length() > EDGE + 1.0:
		global_position -= out.normalized() * delta * 2.0
	_pose(delta, n)


func _ahead(to: Vector3) -> float:
	return global_basis.z.dot(to.normalized())


func _turn(to: Vector3, rate: float, delta: float) -> void:
	if to.length() > 0.05:
		rotation.y = rotate_toward(rotation.y, atan2(to.x, to.z), rate * delta)


func _leap(to: Vector3) -> void:
	_from = global_position
	_to = global_position + to.limit_length(4.2)
	var o: Vector3 = (_to - arena) * Vector3(1, 0, 1)
	_to = arena + o.limit_length(12.2)


func _ram(ember: EmberPlayer) -> void:
	if _struck:
		return
	var l: Vector3 = to_local(ember.global_position)
	if absf(l.x) < 1.15 and l.z > -1.2 and l.z < 2.5 and l.y < 2.0:
		if FoeKit.land_blow(ember, global_position, 1) != "":
			_struck = true


func _dust(at: Vector3) -> void:
	var p: CPUParticles3D = FoeKit.motes(Color(0.66, 0.62, 0.68), 40, 4.0, 0.22, 0.8)
	p.one_shot = true
	p.emission_sphere_radius = 0.9
	get_parent().add_child(p)
	p.global_position = at + Vector3(0, 0.2, 0)
	p.restart()
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


func _pose(delta: float, n: int) -> void:
	var pitch := 0.0
	var high := 1.72
	var roll := 0.0
	var lid := 0.0
	var pace: float = Vector2(velocity.x, velocity.z).length()
	var step: float = sin(_t * (5.0 if state != "run" else 15.0)) * minf(1.0, pace)
	var stoop := 0.0
	match state:
		"dip":
			pitch = 0.20 * smoothstep(0.0, 0.3, st)
			stoop = 0.30
			high = 1.60 + 0.05 * sin(st * 34.0)
		"run":
			pitch = 0.10
			stoop = 0.35
		"stars":
			pitch = 0.05 * sin(st * 6.0)
			roll = 0.10 * sin(st * 4.0)
			high = 1.56
		"creak":
			roll = 0.16 * sin(st * 22.0) * st
	if n <= 2 and n > 0:
		# whoever is left is at one end or the other: the rest of it drags
		var z := 0.0
		for m: Dictionary in men:
			if not m["down"]:
				z += (m["off"] as Vector3).z
		if absf(z) > 0.1:
			pitch += -0.42 if z > 0.0 else 0.42
			high = 1.10
		else:
			roll += 0.30
			high = 1.45
	elif n == 0:
		# on its foot end, like a door, with the lid to the front
		_box.rotation.y = PI
		pitch = -PI * 0.5
		high = 1.62
		match state:
			"stand":
				var k: float = smoothstep(0.4, 1.3, st)
				pitch = lerpf(0.0, -PI * 0.5, k)
				high = lerpf(0.35, 1.62, k)
			"hop":
				roll = 0.10 * sin(_t * 9.0)
			"land":
				high = 1.62 - 0.10 * exp(-st * 8.0)
			"gasp":
				lid = 1.9 * smoothstep(0.0, 0.35, st) * (1.0 - smoothstep(3.0, 3.4, st))
				roll = 0.05 * sin(st * 9.0)
			"over":
				var k: float = smoothstep(0.0, 0.9, st)
				pitch = lerpf(-PI * 0.5, 0.0, k)
				high = lerpf(1.62, 0.12, k)
				roll = 0.35 * sin(k * PI)
	if n == 0:
		high = 1.64 * absf(sin(pitch)) + 0.16 * absf(cos(pitch)) - (0.10 * exp(-st * 8.0) if state == "land" else 0.0)
	var q: float = 1.0 - exp(-11.0 * delta)
	if state in ["stand", "over"]:
		q = 1.0
	_box.rotation.x = lerp_angle(_box.rotation.x, pitch, q)
	_box.rotation.z = lerp_angle(_box.rotation.z, roll, q)
	_box.position.y = lerpf(_box.position.y, high + absf(step) * 0.05, q)
	_lid.rotation.z = lerpf(_lid.rotation.z, lid, 1.0 - exp(-14.0 * delta))
	for m: Dictionary in men:
		if m["down"]:
			continue
		var b: Node3D = m["node"]
		var o: Vector3 = m["off"]
		b.position.y = absf(step) * 0.07 * (1.0 if o.x * o.z > 0.0 else 0.6)
		b.rotation.x = lerpf(b.rotation.x, stoop, q)
		b.rotation.z = roll * 0.6 + step * 0.05
		for k in 2:            # he leans; his boots do not
			(b.get_child(k) as Node3D).rotation.x = -b.rotation.x + (0.5 if k == 0 else -0.5) * step * 0.8
