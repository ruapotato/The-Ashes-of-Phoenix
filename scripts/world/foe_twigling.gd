class_name FoeTwigling
extends FoeKit
## Twiglings: little people made of the sticks that fell out of old nests. One hot coal between three of
## them, and none of them can bear to hold it, so they stand round Ember and play catch with it over her
## head until somebody throws it at her. Watch the coal, not the crowd: hit whoever has it and it goes off
## in their own hands; or meet it with the shield, or knock it back with the sword.
## One left alone loses its nerve and runs about with its arms in the air.
## Make them with FoeTwigling.pack(area, where, how_many).

enum Job { NONE, HOLD, WIND, FETCH }

const RING := 4.4            # how far from her they stand


## What a pack shares: who is in it, and the coal.
class Pack extends RefCounted:
	var all: Array[FoeTwigling] = []
	var coal: Coal
	var turnabout := 0.0
	var passes := 0
	var hunting := false

	func living() -> Array[FoeTwigling]:
		var out: Array[FoeTwigling] = []
		for f: FoeTwigling in all:
			if is_instance_valid(f) and not f.dying:
				out.append(f)
		return out


## The coal. Solid to a sword and to a bolt, but it never gets in anybody's way.
class Coal extends StaticBody3D:
	var vel := Vector3.ZERO
	var mode := "ground"          # ground, held, pass (to a friend), shot (at her), back (knocked back)
	var to_who: FoeTwigling
	var thrower: FoeTwigling
	var life := 0.0
	var gang: Pack
	var resting := false          # lying on the ground, with nothing left to work out
	var _mat: ShaderMaterial
	var _light: OmniLight3D
	var _mesh: Node3D

	func _init() -> void:
		set_meta("loose", true)      # nothing to stand on
		_mat = Mats.toon(Color(1.0, 0.42, 0.10), {"emission": Color(1.8, 0.5, 0.06), "outline": 0.0})
		_mesh = Node3D.new()
		add_child(_mesh)
		WorldProps.part(_mesh, FoeKit.shape("coal", func() -> Array: return [FoeKit.lump(Vector3.ZERO, Vector3.ONE * 0.15, Color(1.0, 0.9, 0.7), Color(0.55, 0.25, 0.2), 0.3, 6)], 0.75, 9.0), _mat)
		var smoke: CPUParticles3D = FoeKit.motes(Color(1.0, 0.55, 0.2), 14, 0.5, 0.05, 0.6)
		smoke.gravity = Vector3(0, 1.4, 0)
		smoke.emission_sphere_radius = 0.09
		add_child(smoke)
		ready.connect(smoke.set_emitting.bind(true))
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.55, 0.2)
		_light.light_energy = 1.3
		_light.omni_range = 5.0
		_light.distance_fade_enabled = true
		_light.distance_fade_begin = 35.0
		add_child(_light)
		var cs := CollisionShape3D.new()
		cs.shape = FoeKit.ball_shape(0.24)
		add_child(cs)

	func heat(k: float) -> void:
		_mat.set_shader_parameter("emission", Color(1.8, 0.5, 0.06) * k)
		_light.light_energy = 1.3 * k

	## A sword or a bolt has met it. In the air it goes back where it came from.
	func take_hit(from: Node3D, _dmg: int) -> void:
		if mode == "ground" or mode == "back":
			return
		var mark: FoeTwigling = to_who if mode == "held" else thrower
		if mode == "held":
			if is_instance_valid(mark):
				mark.take_hit(from, 1)
			return
		mode = "back"
		life = 0.0
		Sfx.play("block", -6.0, 1.5)
		var way: Vector3 = from.global_basis.z
		if is_instance_valid(mark) and not mark.dying:
			var at: Vector3 = mark.global_position + Vector3(0, 0.6, 0) - global_position
			if way.dot(at.normalized()) > 0.1:
				way = at.normalized()
		vel = way * 14.0

	func lob(at: Vector3, time: float) -> void:
		vel = (at - global_position) / time + Vector3(0, 6.0 * time, 0)

	## It goes off: a small crack of sparks that only twigs mind.
	func crack() -> void:
		FoeKit.puff_in(get_parent(), global_position, Color(1.0, 0.6, 0.2), 24, 4.0, 0.12)
		Sfx.play("flame", -5.0, 1.4)
		for f: FoeTwigling in gang.living():
			if f.global_position.distance_to(global_position) < 1.7:
				f.singe(self)
		fall_down()

	func fall_down() -> void:
		mode = "ground"
		life = 0.0
		resting = false
		to_who = null
		vel = Vector3.ZERO

	func _physics_process(delta: float) -> void:
		if GameState.message_text != "":
			return
		var left: Array[FoeTwigling] = gang.living()
		if left.is_empty():
			FoeKit.puff_in(get_parent(), global_position, Color(0.5, 0.48, 0.48), 10, 1.0)
			queue_free()
			return
		life += delta
		_mesh.rotation += Vector3(7.0, 4.0, 0) * delta * (0.0 if mode == "ground" else 1.0)
		if mode == "held":
			return
		if mode == "ground" and resting:
			heat(maxf(0.45, 1.0 - life * 0.4))
			return
		var ember: EmberPlayer = get_tree().get_first_node_in_group("player") as EmberPlayer
		if mode == "pass" or mode == "ground":
			vel.y -= 12.0 * delta
		var step: Vector3 = vel * delta
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step + step.normalized() * 0.12, 1)
		var skip: Array[RID] = [get_rid()]
		for f: FoeTwigling in left:
			skip.append(f.get_rid())
		if ember:
			skip.append(ember.get_rid())
		q.exclude = skip
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q) if step.length() > 0.0001 else {}
		if mode == "ground":
			heat(maxf(0.45, 1.0 - life * 0.4))
			if hit.is_empty():
				global_position += step
			else:
				global_position = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * 0.13
				vel = Vector3.ZERO
				resting = life > 0.2
			if global_position.y < left[0].home.y - 12.0:      # down a hole: somebody always has another
				global_position = left[0].global_position + Vector3(0, 0.5, 0)
				vel = Vector3.ZERO
			return
		global_position += step
		heat(1.6)
		if mode == "shot" and ember and (ember.global_position + Vector3(0, 0.9, 0)).distance_to(global_position) < 0.65:
			var got: String = FoeKit.land_blow(ember, global_position - vel.normalized() * 0.8, 1)
			if got == "blocked" and ember.caught_in_time():
				MirrorPlate.flash(ember)          # (their own coal is worth more to them than a spark)
				take_hit(ember, 1)
				return
			if got != "":
				vel = -vel * 0.15 + Vector3(0, 2.5, 0)
				mode = "ground"
				life = 0.0
				resting = false
				return
		if mode == "back":
			for f: FoeTwigling in left:
				if (f.global_position + Vector3(0, 0.6, 0)).distance_to(global_position) < 0.75:
					crack()
					return
		if not hit.is_empty() or life > 1.6:
			fall_down()
			if not hit.is_empty():
				global_position = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * 0.14


var pack_: Pack
var job := Job.NONE
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _head: Node3D
var _job_t := 0.0
var _hold := 0.9
var _stride := 0.0
var _trip := 0.0


## A pack of them round their coal. Returns the twiglings; connect to their `died` as with any foe.
static func pack(area: Node3D, at: Vector3, many: int = 3) -> Array[FoeTwigling]:
	var g := Pack.new()
	g.coal = Coal.new()
	g.coal.gang = g
	area.add_child(g.coal)
	g.coal.position = at + Vector3(0, 0.3, 0)
	for i in many:
		var f := FoeTwigling.new(i)
		f.pack_ = g
		g.all.append(f)
		var a: float = TAU * i / many
		area.add_child(f)
		f.position = at + Vector3(sin(a) * 1.25, 0.1, cos(a) * 1.25)
		if area.has_method("height_at"):
			# each on its own bit of ground (unless the lot of them were put up on something built)
			var h: float = float(area.call("height_at", f.position.x, f.position.z))
			if h > f.position.y or f.position.y - h < 2.2:
				f.position.y = h + 0.04
		f.rotation.y = a + PI
		g.coal.add_collision_exception_with(f)
		f.add_collision_exception_with(g.coal)
	return g.all


## look: 0, 1, 2... varies the bark, the hair and the height.
func _init(look: int = 0) -> void:
	super()
	hp = 2
	notice = 13.0
	leash = 24.0
	stones = Vector2i(1, 2)
	heart_chance = 0.2
	var kind: int = look % 3
	var bark: Color = [Color(0.56, 0.38, 0.24), Color(0.44, 0.33, 0.27), Color(0.64, 0.50, 0.34)][kind]
	var deep: Color = bark.darkened(0.45)
	var tuft: Color = [Color(0.86, 0.42, 0.12), Color(0.44, 0.52, 0.18), Color(0.80, 0.64, 0.18)][kind]
	body.scale = Vector3.ONE * [1.0, 1.12, 0.9][kind]
	part(body, shape("twigling_%d" % kind, func() -> Array:
		var b: Array = []
		var g := RandomNumberGenerator.new()
		g.seed = 20 + kind
		# a faggot of sticks tied at the waist with grass, bulging above and below the knot
		for i in 9:
			var a: float = TAU * i / 9.0
			var low := Vector3(sin(a) * 0.12, 0.36 + g.randf_range(-0.05, 0.03), cos(a) * 0.09)
			var high := Vector3(sin(a + 0.5) * 0.16, 0.78 + g.randf_range(-0.04, 0.14), cos(a + 0.5) * 0.12)
			b.append(stick(low, high, 0.045, 0.034, bark.lerp(deep, g.randf() * 0.7), Vector3(-sin(a), 0, -cos(a)) * 0.06, 5))
			b.append(lump(high, Vector3(0.036, 0.014, 0.036), Color(0.86, 0.74, 0.52)))      # pale cut ends
		for k in 3:
			b.append(bit(MeshKit.ring(0.125, 0.105, Vector2(0.022, 0.018), 14, 5), Vector3(0, 0.54 + k * 0.028, 0), Vector3.ONE, Vector3(0.06 * (k - 1), 0, 0.09 * (k - 1)), Color(0.66, 0.66, 0.30)))
		b.append(stick(Vector3(0.08, 0.56, 0.10), Vector3(0.17, 0.40, 0.16), 0.012, 0.006, Color(0.66, 0.66, 0.30), Vector3(0.03, 0, 0.02), 4))
		b.append(stick(Vector3(0.08, 0.56, 0.10), Vector3(0.05, 0.38, 0.17), 0.012, 0.006, Color(0.66, 0.66, 0.30), Vector3(0, 0, 0.03), 4))
		return b), skin)
	_head = pivot(body, Vector3(0, 0.90, 0.02))
	part(_head, shape("twigling_head_%d" % kind, func() -> Array:
		var b: Array = []
		# a knot of wood for a face: long, lopsided, two rot-holes and a split for a mouth
		b.append(lump(Vector3(0, 0.15, 0), Vector3(0.20, 0.23, 0.18), bark.lightened(0.14), bark, 0.13, 30 + kind))
		b.append(stick(Vector3(0, 0.15, 0.15), Vector3(0.03, 0.12, 0.36), 0.040, 0.016, bark, Vector3(0, 0.035, 0)))
		for sx: float in [1.0, -1.0]:
			b.append(bit(MeshKit.ring(0.064, 0.074, Vector2(0.016, 0.018), 12, 5), Vector3(sx * 0.085, 0.20, 0.155), Vector3.ONE, Vector3(PI * 0.5 - 0.1, 0, -sx * 0.35), deep))
			b.append(lump(Vector3(sx * 0.085, 0.20, 0.145), Vector3(0.058, 0.066, 0.03), Color(0.05, 0.03, 0.03)))
		b.append(blade(Vector3(-0.09, 0.035, 0.145), Vector3(0.10, 0.055, 0.145), 0.022, Color(0.06, 0.03, 0.03), Color(0.06, 0.03, 0.03), Vector3(0, -0.02, 0.022), Vector3.UP, 0.012))
		var g := RandomNumberGenerator.new()
		g.seed = 50 + kind
		for i in 12:
			var a: float = i * 2.4
			var r: float = 0.05 + 0.10 * (i / 12.0)
			var root := Vector3(sin(a) * r, 0.34 - r * 0.45, cos(a) * r - 0.02)
			b.append(blade(root, root + Vector3(sin(a) * 0.17, g.randf_range(0.14, 0.30), cos(a) * 0.17 - 0.05), 0.048, tuft, tuft.darkened(0.25).lerp(Color(0.5, 0.2, 0.1), 0.3), Vector3(0, 0.05, 0), Vector3(cos(a), 0, -sin(a))))
		return b), skin)
	var spark := Mats.toon(Color(1.0, 0.8, 0.4), {"emission": Color(1.7, 1.0, 0.3), "outline": 0.0})
	for sx: float in [1.0, -1.0]:
		part(_head, WorldProps.ball(), spark, Vector3(sx * 0.08, 0.20, 0.170), Vector3(0.024, 0.030, 0.014))
		var arm: Node3D = pivot(body, Vector3(sx * 0.17, 0.80, 0))
		part(arm, shape("twigling_arm_%d_%d" % [kind, int(sx)], func() -> Array:
			var hand := Vector3(sx * 0.07, -0.44, 0.10)
			var b: Array = [stick(Vector3.ZERO, Vector3(sx * 0.09, -0.21, 0), 0.034, 0.028, bark, Vector3(sx * 0.02, 0, 0), 5), stick(Vector3(sx * 0.09, -0.21, 0), hand, 0.030, 0.020, bark.lerp(deep, 0.4), Vector3(sx * 0.02, 0, 0), 5), lump(Vector3(sx * 0.09, -0.21, 0), Vector3.ONE * 0.038, deep)]
			for f in 3:
				b.append(stick(hand, hand + Vector3(sx * (f - 1) * 0.06, -0.12, 0.04 + 0.02 * f), 0.014, 0.006, bark.lightened(0.1), Vector3(sx * (f - 1) * 0.02, 0, 0.01), 4))
			return b), skin)
		_arms.append(arm)
		var leg: Node3D = pivot(body, Vector3(sx * 0.09, 0.40, 0))
		part(leg, shape("twigling_leg_%d_%d" % [kind, int(sx)], func() -> Array:
			var foot := Vector3(sx * 0.05, -0.37, 0.02)
			return [stick(Vector3.ZERO, Vector3(sx * 0.05, -0.18, 0.05), 0.040, 0.032, deep, Vector3.ZERO, 5), stick(Vector3(sx * 0.05, -0.18, 0.05), foot, 0.034, 0.026, bark, Vector3.ZERO, 5),
				stick(foot, foot + Vector3(sx * 0.03, -0.01, 0.16), 0.028, 0.010, bark, Vector3.ZERO, 4), stick(foot, foot + Vector3(sx * 0.10, -0.01, 0.10), 0.022, 0.008, bark, Vector3.ZERO, 4), stick(foot, foot + Vector3(-sx * 0.02, -0.01, -0.09), 0.022, 0.008, deep, Vector3.ZERO, 4)]), skin)
		_legs.append(leg)
	collider(capsule_shape(0.30, 1.15), Vector3(0, 0.60, 0))


func alone() -> bool:
	return pack_ == null or pack_.living().size() < 2


func give(j: Job) -> void:
	job = j
	_job_t = 0.0


func hands() -> Vector3:
	return body.global_transform * Vector3(0, 1.0 if job != Job.WIND else 1.55, 0.36 if job != Job.WIND else -0.05)


func singe(from: Node3D) -> void:
	_hurt = 0.0          # however recently it was hit: fire is fire
	take_hit(from, 1)
	if not dying:
		glow = Color(0.5, 0.16, 0.0)


func felt(from: Node3D, _dmg: int) -> void:
	shove(from, 6.0, 3.0)
	Sfx.play("step_wood", -2.0, 1.3)
	puff(global_position + Vector3(0, 0.6, 0), Color(0.6, 0.45, 0.3), 9, 3.0, 0.07)
	if pack_ and is_instance_valid(pack_.coal) and pack_.coal.mode == "held" and pack_.coal.to_who == self:
		give(Job.NONE)
		pack_.coal.global_position = hands()
		pack_.coal.fall_down()
		pack_.coal.crack.call_deferred()      # in his own hands: whatever is left of him, and his neighbours, catch it


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	_job_t += delta
	glow = glow.lerp(Color(0, 0, 0), 1.0 - exp(-1.5 * delta))
	var on: bool = wants(ember, dist, state != "idle")
	if pack_:
		if on:
			pack_.hunting = true
		elif pack_.hunting and pack_.living()[0] == self:
			pack_.hunting = false
			for f: FoeTwigling in pack_.living():
				if f.wants(ember, f.global_position.distance_to(ember.global_position), true):
					pack_.hunting = true
		on = pack_.hunting
	var coal: Coal = pack_.coal if pack_ and is_instance_valid(pack_.coal) else null
	match state:
		"idle":
			stand(delta)
			if on:
				go("jump")
				Sfx.play("step_wood", -4.0, 1.7)
				if is_on_floor():
					velocity.y = 3.2       # they all start up at once
		"jump":
			turn(to, 9.0, delta)
			stand(delta)
			if st > 0.45:
				go("ring")
		"ring":
			if not on:
				_give_up(coal)
			elif alone():
				go("panic")
				_trip = rng.randf_range(2.0, 3.2)
				Sfx.play("chirp", -8.0, 0.55)
				if coal and coal.mode == "held":
					coal.fall_down()
				give(Job.NONE)
			elif _hurt <= 0.0:
				_play(coal, ember, to, dist, delta)
		"panic":
			glow = Color(0, 0, 0)
			if not wants(ember, dist, true):
				_give_up(coal)
			elif st > _trip:
				go("tripped")
				Sfx.play("step_wood", -4.0, 0.8)
			else:
				var away: Vector3 = (-to).normalized().rotated(Vector3.UP, sin(t * 2.7) * 0.9)
				walk(away, 4.3, delta)
				turn(Vector3(velocity.x, 0, velocity.z), 10.0, delta)
		"tripped":
			stand(delta, 7.0)
			if st > 1.5:
				go("panic")
				_trip = rng.randf_range(2.0, 3.2)
		"home":
			if on and not alone():
				go("ring")
			elif walk_home(2.6, delta):
				go("idle")
				if coal and coal.mode == "ground" and pack_.living()[0] == self:
					coal.global_position = global_position + global_basis.z * 1.2 + Vector3(0, 0.3, 0)
					coal.fall_down()
	fall(delta)


func _give_up(coal: Coal) -> void:
	if coal and coal.mode == "held" and coal.to_who == self:
		coal.fall_down()
	give(Job.NONE)
	go("home")


## Round her in a ring, and the game with the coal.
func _play(coal: Coal, ember: EmberPlayer, to: Vector3, dist: float, delta: float) -> void:
	var left: Array[FoeTwigling] = pack_.living()
	var mine: int = left.find(self)
	# places on the ring are shared out evenly, and the whole ring drifts round
	var a: float = TAU * mine / left.size() + pack_.turnabout
	if mine == 0:
		pack_.turnabout += delta * 0.35
	var place: Vector3 = ember.global_position + Vector3(sin(a), 0, cos(a)) * RING - global_position
	place.y = 0.0
	if coal == null:
		return
	if coal.mode == "ground" and coal.life > 0.5 and not left.any(func(f: FoeTwigling) -> bool: return f.job == Job.FETCH):
		var best: FoeTwigling = self
		for f: FoeTwigling in left:
			if f.global_position.distance_to(coal.global_position) < best.global_position.distance_to(coal.global_position):
				best = f
		best.give(Job.FETCH)
	match job:
		Job.FETCH:
			var get_it: Vector3 = coal.global_position - global_position
			var up: float = get_it.y
			get_it.y = 0.0
			if coal.mode != "ground":
				give(Job.NONE)
			elif get_it.length() < 0.75 and absf(up) < 1.6:
				_take(coal)
				pack_.passes = 0
			elif not walk(get_it, 4.6, delta) or _job_t > 4.0:
				if _job_t > 2.0:
					coal.global_position = global_position + global_basis.z * 0.6 + Vector3(0, 0.4, 0)
					coal.fall_down()
			turn(get_it, 9.0, delta)
		Job.HOLD:
			walk(place, 1.6 if place.length() > 1.0 else 0.0, delta)
			turn(to, 7.0, delta)
			coal.heat(1.2 + 0.4 * sin(t * 20.0))
			if _job_t > _hold:
				var far: bool = dist > 9.5
				if (pack_.passes >= 2 and rng.randf() < 0.65 or pack_.passes >= 4) and not far:
					give(Job.WIND)
					Sfx.play("chirp", -7.0, 0.7)
				else:
					var mates: Array[FoeTwigling] = left.filter(func(f: FoeTwigling) -> bool: return f != self and f.state == "ring" and f.global_position.distance_to(global_position) < 12.0)
					if mates.is_empty():
						_job_t = 0.0
					else:
						_toss(coal, mates[rng.randi() % mates.size()])
		Job.WIND:
			stand(delta)
			turn(to, 6.0, delta)
			coal.heat(1.6 + _job_t * 4.0)
			if _job_t > 0.65:
				give(Job.NONE)
				coal.mode = "shot"
				coal.life = 0.0
				coal.thrower = self
				coal.vel = (ember.global_position + Vector3(0, 0.9, 0) - coal.global_position).normalized() * 11.0
				pack_.passes = 0
				Sfx.play("swing", -5.0, 1.3)
		Job.NONE:
			var pace: float = 0.0 if place.length() < 0.5 else (3.6 if place.length() > 2.0 else 1.8)
			if dist < 2.4:
				walk(-to, 3.4, delta)       # not that close
			else:
				walk(place, pace, delta)
			turn(coal.global_position - global_position if coal.mode == "pass" else to, 8.0, delta)
			if coal.mode == "pass" and coal.to_who == self and coal.life > 0.3 and coal.global_position.distance_to(hands()) < 0.7:
				_take(coal)
	if coal.mode == "held" and coal.to_who == self:
		coal.global_position = hands() + Vector3(sin(t * 15.0) * 0.13, absf(cos(t * 15.0)) * 0.14, 0) if job == Job.HOLD else hands()


func _take(coal: Coal) -> void:
	coal.mode = "held"
	coal.to_who = self
	coal.vel = Vector3.ZERO
	give(Job.HOLD)
	_hold = rng.randf_range(0.55, 0.95) * maxf(0.6, 1.0 - pack_.passes * 0.1)
	Sfx.play("pop", -10.0, 1.2)


func _toss(coal: Coal, mate: FoeTwigling) -> void:
	give(Job.NONE)
	pack_.passes += 1
	coal.mode = "pass"
	coal.life = 0.0
	coal.thrower = self
	coal.to_who = mate
	coal.lob(mate.hands(), 0.62)
	Sfx.play("swing", -13.0, 1.8)


func pose(delta: float) -> void:
	var run: float = Vector2(velocity.x, velocity.z).length()
	_stride += run * delta * 5.2
	var sw: float = sin(_stride) * minf(1.0, run / 2.0)
	var bob: float = absf(cos(_stride)) * 0.05 * minf(1.0, run / 2.0)
	var lean: float = clampf(run * 0.05, 0.0, 0.25)
	var arm := Vector2(-0.15, -0.15)         # pitch of each arm: negative reaches forward
	var wide := 0.12
	var head := Vector3(sin(t * 0.9) * 0.08, sin(t * 0.7) * 0.2, sin(t * 1.1) * 0.06)
	var quick := 12.0
	match state:
		"idle":
			arm = Vector2(-0.9 + sin(t * 1.5) * 0.08, -0.9 + sin(t * 1.5 + 1.0) * 0.08)    # warming their hands
			head = Vector3(0.3, sin(t * 0.5) * 0.25, sin(t * 0.8) * 0.08)
		"jump":
			arm = Vector2(-2.9, -2.9)
			wide = 0.5
		"panic":
			arm = Vector2(-2.8 + sin(t * 23.0) * 0.4, -2.8 - sin(t * 23.0) * 0.4)
			wide = 0.45
			head = Vector3(-0.25, sin(t * 11.0) * 0.5, 0)
		"tripped":
			lean = 1.45
			arm = Vector2(-2.6 + sin(t * 9.0) * 0.2, -2.6)
			bob = -0.24
		"ring", "home":
			arm = Vector2(sw * 0.7 - 0.2, -sw * 0.7 - 0.2)
			match job:
				Job.HOLD:
					var j: float = sin(t * 15.0)
					arm = Vector2(-1.45 + j * 0.3, -1.45 - j * 0.3)      # ow, ow, ow
					head = Vector3(0.15, j * 0.12, j * 0.1)
					bob += absf(j) * 0.04
				Job.WIND:
					arm = Vector2(-3.3, -3.3)
					wide = 0.05
					lean = -0.38 * smoothstep(0.0, 0.4, _job_t)
					head = Vector3(-0.1, 0, sin(t * 40.0) * 0.04)
				Job.FETCH:
					arm = Vector2(-1.2, -1.2)
				_:
					if pack_ and is_instance_valid(pack_.coal) and pack_.coal.mode == "shot" and pack_.coal.thrower == self:
						arm = Vector2(-0.6, -0.6)
						lean = 0.5
						quick = 30.0
					elif pack_ and is_instance_valid(pack_.coal) and pack_.coal.to_who == self:
						arm = Vector2(-2.3, -2.3)
						wide = 0.25
	if _hurt > 0.0:
		lean = -0.5
		wide = 0.9
	body.rotation.x = near_to(body.rotation.x, lean, quick, delta)
	body.rotation.z = near_to(body.rotation.z, sw * 0.08, quick, delta)
	body.position.y = near_to(body.position.y, bob + 0.05, 18.0, delta)
	_head.rotation = _head.rotation.lerp(head, 1.0 - exp(-10.0 * delta))
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		_arms[i].rotation.x = near_to(_arms[i].rotation.x, arm[i], quick * 1.4, delta)
		_arms[i].rotation.z = near_to(_arms[i].rotation.z, sx * wide, quick, delta)
		_legs[i].rotation.x = sw * sx * 0.75 if state != "tripped" else sin(t * 14.0 + i * PI) * 0.4


func die() -> void:
	if pack_ and is_instance_valid(pack_.coal) and pack_.coal.mode == "held" and pack_.coal.to_who == self:
		pack_.coal.fall_down()
	super()


## The knot comes undone and it is only sticks again.
func die_pose(k: float) -> void:
	var f: float = smoothstep(0.0, 0.6, k)
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		_arms[i].position += Vector3(sx * 0.02, -0.018, 0.01) * (1.0 - k)
		_arms[i].rotation.z += sx * 0.13 * (1.0 - k)
		_legs[i].rotation.x += sx * 0.1 * (1.0 - k)
	_head.position.y = lerpf(0.90, 0.10, f * f)
	_head.position.z = 0.02 + f * 0.35
	_head.rotation.x = f * 2.6
	body.scale.y = maxf(0.05, body.scale.y - 0.02 * f)
	if k > 0.7:
		body.scale = body.scale * 0.9
