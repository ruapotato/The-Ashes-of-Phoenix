class_name EliteVane
extends FoeElite
## THE WEATHERCOCK (the Aerie) - it stood on the topmost roof and said where the wind was, until there was none. Now it goes
## where it points. An iron cock on an arrow, on a spindle, on one round stone foot, with N, E, S and W on long arms.
##   Its arrow creaks round until it is on her, and then the whole thing goes down that line like a dart. Or it sinks on its
##   spindle, winds itself up, and comes on spinning, letters first. A shield stops either. From far off it only crows, and
##   what it has left of the wind pushes her about: a raised shield holds her ground.
##   While its arms go round nothing gets in from any side. But it remembers the roof: now and then it stands and spins
##   up the last of its wind, straight up round itself, and whoever opens her wings in that goes up with it. There is
##   nothing at all above it. Come down on the spindle, sword first, and it jams.

const TOP := 2.3               # from its foot to the top of the spindle, near enough
const GUST := 4.2              # how long it blows up

var _foot: Node3D
var _post: Node3D
var _arms: Node3D
var _cock: Node3D
var _beak: Node3D
var _spin := 1.0
var _hop := 0.0
var _ran := Vector3.ZERO
var _long := 2.0
var _tick := 0.0
var _creak := 0.0
var _wind: CPUParticles3D
var _column: Wind
var _since := 3.0


func _init() -> void:
	super()
	death = "topple"
	hp = 8
	thick = 0.5
	head_y = 2.95
	open_cuts = 3
	chips = Color(0.75, 0.62, 0.35)
	turn_rate = 2.2
	tells = {"point": "shield", "dart": "shield", "wind_up": "shield", "whirl": "shield", "gust": "shield"}
	openings = ["jammed"]
	collider(capsule_shape(0.44, 2.2), Vector3(0, 1.1, 0))
	_column = Wind.new(Vector3(4.6, 5.6, 4.6), Vector3(0, 8.0, 0))
	_column.position = Vector3(0, 2.8, 0)
	_column.on = false
	add_child(_column)


func sculpt() -> void:
	var iron := Color(0.26, 0.28, 0.33)
	var dark := Color(0.13, 0.14, 0.17)
	var gilt := Color(0.86, 0.64, 0.24)
	var red := Color(0.66, 0.20, 0.13)
	var cream := Color(0.90, 0.82, 0.62)
	var stone := Color(0.52, 0.50, 0.50)
	_foot = pivot(body, Vector3.ZERO)
	part(_foot, shape("vane_foot", func() -> Array:
		var b: Array = [lump(Vector3(0, 0.30, 0), Vector3(0.36, 0.30, 0.36), stone, stone.darkened(0.35), 0.06, 6)]
		b.append(bit(MeshKit.column([[0.40, 0.30, 0.30], [0.47, 0.31, 0.31], [0.55, 0.20, 0.20], [0.66, 0.13, 0.13], [0.72, 0.16, 0.16], [0.76, 0.10, 0.10]], 18), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, dark, iron))
		for i in 4:        # iron straps, and a slate or two that came down with it
			var a: float = TAU * i / 4.0 + 0.4
			b.append(bit(MeshKit.tube(MeshKit.bezier(Vector3(sin(a) * 0.14, 0.62, cos(a) * 0.14), Vector3(sin(a) * 0.38, 0.58, cos(a) * 0.38), Vector3(sin(a) * 0.44, 0.25, cos(a) * 0.44), Vector3(sin(a) * 0.24, 0.05, cos(a) * 0.24), 8), FoeElite.radii(8, 0.028, 0.032, 0.02), 6), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, iron, dark))
			b.append(lump(Vector3(sin(a) * 0.385, 0.36, cos(a) * 0.385), Vector3.ONE * 0.036, gilt))
		for i in 5:
			var a: float = TAU * i / 5.0
			b.append(bit(MeshKit.round_box(Vector3(0.20, 0.03, 0.17), 0.012, 0.012, 20 + i), Vector3(sin(a) * 0.29, 0.44 + 0.02 * (i % 2), cos(a) * 0.29), Vector3.ONE, Vector3(0.45, a, 0), Color(0.34, 0.38, 0.46), Color(0.25, 0.27, 0.34)))
		return b), skin)
	_post = pivot(body, Vector3(0, 0.70, 0))
	part(_post, shape("vane_post", func() -> Array:
		var b: Array = [stick(Vector3(0, -0.06, 0), Vector3(0, 1.36, 0), 0.050, 0.032, iron, Vector3.ZERO, 9, dark)]
		for e: Array in [[0.16, 0.10], [0.56, 0.115], [1.02, 0.09]]:
			b.append(lump(Vector3(0, e[0], 0), Vector3(e[1], e[1] * 0.9, e[1]), gilt, gilt.darkened(0.4), 0.02))
			b.append(bit(MeshKit.ring(e[1], e[1], Vector2(0.014, 0.018), 16, 5), Vector3(0, e[0], 0), Vector3.ONE, Vector3.ZERO, dark))
		return b), skin)
	_arms = pivot(_post, Vector3(0, 0.56, 0))
	part(_arms, shape("vane_arms", func() -> Array:
		var b: Array = []
		var strokes: Array = [
			[[Vector2(-0.09, -0.13), Vector2(-0.09, 0.13)], [Vector2(-0.09, 0.13), Vector2(0.09, -0.13)], [Vector2(0.09, -0.13), Vector2(0.09, 0.13)]],
			[[Vector2(-0.07, -0.13), Vector2(-0.07, 0.13)], [Vector2(-0.07, 0.13), Vector2(0.10, 0.13)], [Vector2(-0.07, 0.0), Vector2(0.07, 0.0)], [Vector2(-0.07, -0.13), Vector2(0.10, -0.13)]],
			[[Vector2(0.09, 0.12), Vector2(-0.05, 0.13)], [Vector2(-0.05, 0.13), Vector2(-0.08, 0.05)], [Vector2(-0.08, 0.05), Vector2(0.08, -0.05)], [Vector2(0.08, -0.05), Vector2(0.05, -0.13)], [Vector2(0.05, -0.13), Vector2(-0.09, -0.12)]],
			[[Vector2(-0.12, 0.13), Vector2(-0.06, -0.13)], [Vector2(-0.06, -0.13), Vector2(0.0, 0.07)], [Vector2(0.0, 0.07), Vector2(0.06, -0.13)], [Vector2(0.06, -0.13), Vector2(0.12, 0.13)]]]
		for i in 4:
			var turn_ := Basis(Vector3.UP, TAU * i / 4.0)
			b.append(stick(turn_ * Vector3(0, 0, 0.06), turn_ * Vector3(0, 0, 0.86), 0.030, 0.022, iron, Vector3.ZERO, 7, dark))
			# a scroll under each arm
			b.append(bit(MeshKit.tube(MeshKit.bezier(Vector3(0, -0.20, 0.05), Vector3(0, -0.22, 0.30), Vector3(0, 0.0, 0.34), Vector3(0, -0.02, 0.56), 9), FoeElite.radii(9, 0.018, 0.018, 0.014), 5), Vector3.ZERO, Vector3.ONE, turn_.get_euler(), dark, gilt))
			for s: Array in strokes[i]:
				var p0: Vector2 = s[0]
				var p1: Vector2 = s[1]
				b.append(stick(turn_ * Vector3(p0.x * 1.15, p0.y * 1.15 + 0.02, 0.98), turn_ * Vector3(p1.x * 1.15, p1.y * 1.15 + 0.02, 0.98), 0.032, 0.032, gilt, Vector3.ZERO, 6))
			b.append(stick(turn_ * Vector3(0, 0, 0.84), turn_ * Vector3(0, 0, 0.98), 0.024, 0.024, iron))
		return b), skin)
	_cock = pivot(_post, Vector3(0, 1.26, 0))
	part(_cock, shape("vane_cock", func() -> Array:
		var g := RandomNumberGenerator.new()
		g.seed = 14
		# the arrow
		var b: Array = [stick(Vector3(0, 0, -0.78), Vector3(0, 0, 0.92), 0.030, 0.030, iron, Vector3.ZERO, 8, dark)]
		b.append(blade(Vector3(0, 0, 0.82), Vector3(0, 0, 1.26), 0.15, gilt, gilt.lightened(0.2), Vector3.ZERO, Vector3.UP, 0.035, 0.12))
		for k in 4:
			for s: float in [1.0, -1.0]:
				b.append(blade(Vector3(0, 0, -0.42 - k * 0.09), Vector3(0, s * 0.17, -0.60 - k * 0.09), 0.036, gilt, red, Vector3.ZERO, Vector3.BACK, 0.014, 0.4))
		# the cock: sheet iron, cut and beaten, with more swagger than thickness
		b.append(lump(Vector3(0, 0.36, 0.06), Vector3(0.10, 0.22, 0.29), red, red.darkened(0.45), 0.04, 4, Vector3(-0.35, 0, 0)))
		b.append(bit(MeshKit.tube(PackedVector3Array([Vector3(0, 0.42, 0.20), Vector3(0, 0.60, 0.29), Vector3(0, 0.76, 0.27)]), [Vector2(0.095, 0.15), Vector2(0.075, 0.10), Vector2(0.062, 0.075)], 11), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, red, gilt))
		b.append(lump(Vector3(0, 0.80, 0.30), Vector3(0.070, 0.080, 0.095), gilt, red, 0.04))
		for i in 9:       # hackles
			var a: float = (i - 4) * 0.22
			b.append(blade(Vector3(sin(a) * 0.07, 0.70, 0.25 + cos(a) * 0.05), Vector3(sin(a) * 0.16, 0.43, 0.20 + cos(a) * 0.17), 0.036, gilt, cream, Vector3(sin(a) * 0.05, 0.03, 0.05), Vector3.RIGHT, 0.010, 0.5))
		for i in 4:       # comb
			b.append(blade(Vector3(0, 0.86, 0.37 - i * 0.055), Vector3(0, 1.00 - absf(i - 1.4) * 0.025, 0.38 - i * 0.075), 0.034, red.lightened(0.15), red, Vector3.ZERO, Vector3.BACK, 0.020, 0.55))
		b.append(blade(Vector3(0, 0.75, 0.36), Vector3(0, 0.62, 0.38), 0.035, red.lightened(0.15), red, Vector3(0, 0, 0.02), Vector3.BACK, 0.022, 0.6))
		for i in 9:       # and the tail
			var k: float = i / 8.0
			var c: Color = [iron, red, gilt][i % 3]
			b.append(blade(Vector3(0, 0.36 + k * 0.08, -0.14), Vector3((i % 3 - 1) * 0.06, 0.24 + k * 0.78, -0.72 + 0.34 * k * k), 0.075, c, c.lightened(0.2), Vector3(0, 0.12 + 0.16 * k, -0.10 + 0.02 * i), Vector3.BACK, 0.016, 0.6))
		for sx: float in [1.0, -1.0]:
			for i in 6:
				b.append(blade(Vector3(sx * 0.09, 0.47 - i * 0.03, 0.13 - i * 0.03), Vector3(sx * 0.12, 0.33 - i * 0.012, -0.22 + i * 0.018), 0.050, iron.lerp(red, g.randf()), gilt.lerp(dark, 0.5 * (i % 2)), Vector3(sx * 0.05, 0.04, 0), Vector3.UP, 0.012, 0.6))
			b.append(stick(Vector3(sx * 0.05, 0.20, 0.03), Vector3(sx * 0.03, 0.02, 0.05), 0.024, 0.018, gilt, Vector3(0, 0, -0.03), 6))
			b.append(lump(Vector3(sx * 0.066, 0.815, 0.335), Vector3(0.016, 0.022, 0.022), dark))
		return b), skin)
	_beak = pivot(_cock, Vector3(0, 0.80, 0.38))
	part(_beak, shape("vane_beak", func() -> Array: return [blade(Vector3(0, 0.02, -0.02), Vector3(0, 0.0, 0.15), 0.042, gilt, cream, Vector3(0, 0.02, 0), Vector3.RIGHT, 0.034, 0.2), blade(Vector3(0, -0.02, -0.02), Vector3(0, -0.045, 0.11), 0.034, gilt.darkened(0.2), cream, Vector3.ZERO, Vector3.RIGHT, 0.022, 0.2)]), skin)
	var eye := Mats.toon(Color(0.7, 0.95, 1.0), {"emission": Color(0.5, 1.3, 1.7), "outline": 0.0})
	for sx: float in [1.0, -1.0]:
		part(_cock, WorldProps.ball(), eye, Vector3(sx * 0.076, 0.818, 0.34), Vector3(0.010, 0.014, 0.014))
	_wind = motes(Color(0.92, 0.95, 1.0), 46, 9.0, 0.30, 0.8)
	_wind.direction = Vector3(0, 0, 1)
	_wind.spread = 24.0
	_wind.gravity = Vector3.ZERO
	_wind.position = Vector3(0, 1.3, 0.6)
	_wind.emission_sphere_radius = 0.7
	body.add_child(_wind)


func wake() -> void:
	Sfx.play("chirp", -2.0, 0.34)
	Sfx.play("block", -8.0, 1.5)


## The arms go round, and what comes in from any side meets one. What comes down on top of it does not.
func armour(_from: Node3D, dmg: int) -> int:
	return dmg if state in openings else 0


func _jam(secs: float) -> void:
	_long = secs
	_wind.emitting = false
	_column.on = false
	go("jammed")
	Sfx.play("block", 0.0, 0.5)
	Sfx.play("step_wood", -2.0, 1.8)


func turned(from: Node3D) -> void:
	super(from)
	_spin = maxf(_spin, 7.0)


## Whether its wind is blowing up round it now.
func blowing_up() -> bool:
	return state == "gust" and _column.strength > 0.6


## She is coming down on it, sword first.
func _plunge(ember: EmberPlayer) -> bool:
	if ember.jump_attack <= 0 or state == "jammed" or dying:
		return false
	var d: Vector3 = ember.global_position - global_position
	return d.y > TOP - 0.3 and d.y < TOP + 3.5 and Vector2(d.x, d.z).length() < 1.35


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	super(delta, ember, to, dist)
	if state != "idle" and state != "gust":
		_since += delta
	var d: Vector3 = ember.global_position - global_position
	var flat_d := Vector2(d.x, d.z)
	if blowing_up() and ember.gliding and flat_d.length() < 2.5 and d.y < TOP + 3.2:
		# its own wind has hold of her: up, and in towards the spindle, whatever else is blowing in the room
		ember.velocity.y = maxf(ember.velocity.y, 7.5)
		var inward: Vector2 = -flat_d * 1.6
		ember.velocity.x = move_toward(ember.velocity.x, inward.x, 18.0 * delta)
		ember.velocity.z = move_toward(ember.velocity.z, inward.y, 18.0 * delta)
	if ember.is_on_floor() and d.y > 1.2 and flat_d.length() < 1.1 and state != "idle":
		# she has come down standing on its head: the arrow swings round and knocks her off
		var off: Vector2 = flat_d.normalized() if flat_d.length() > 0.05 else Vector2(1, 0)
		carry(ember, Vector3(off.x, 0, off.y) * 6.0 * delta)
		if _spin < 8.0:
			Sfx.play("swing", -6.0, 0.9)
		_spin = maxf(_spin, 9.0)
	if state != "idle" and _plunge(ember):
		_jam(3.0)
		take_hit(ember, EmberPlayer.JUMP_ATK_DAMAGE)
		var off: Vector3 = ember.global_position - global_position
		off.y = 0.0
		ember.velocity = (off.normalized() if off.length() > 0.05 else -global_basis.z) * 3.5 + Vector3(0, 3.0, 0)
		Sfx.play("hit", 0.0, 0.5)
		puff(global_position + Vector3(0, TOP, 0), Color(1.0, 0.9, 0.6), 18, 3.4, 0.1)


func stalk(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	prowl(to, dist, 3.4, 3.2, delta)
	if rest > 0.0 or st < 0.3:
		return
	if _since > 4.5 and dist < 10.0:
		if begin("gust"):
			_since = 0.0
			Sfx.play("chirp", -4.0, 0.5)
			Sfx.play("step_wood", -5.0, 0.8)
	elif dist > 6.0 and rng.randf() < 0.03:
		if begin("crow"):
			Sfx.play("chirp", 0.0, 0.42)
	elif dist < 3.6 and rng.randf() < 0.06:
		if begin("wind_up"):
			Sfx.play("stone", -7.0, 1.4)
	elif dist < 7.0 and rng.randf() < 0.045:
		if begin("point"):
			_creak = 0.0


func act(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	match state:
		"point":
			stand(delta)
			if st < 0.72:
				turn(to, 5.0, delta)
			_creak -= delta
			if _creak <= 0.0 and st < 0.7:
				_creak = 0.17
				Sfx.play("step_wood", -4.0, 1.5 + st * 0.8)
			if st > 0.92:
				_ran = global_basis.z
				go("dart")
				Sfx.play("swing", 0.0, 0.8)
		"dart":
			velocity.x = _ran.x * 11.5
			velocity.z = _ran.z * 11.5
			var got: String = blow(ember, 1.45, damage + 1, 0.25)
			if got != "" or st > 0.12 and is_on_wall():
				# stopped dead, on a shield or a wall: it rocks on its foot, and that is all
				velocity = -_ran * (4.0 if got == "blocked" else 0.0)
				if got == "":
					puff(global_position + _ran * 0.7 + Vector3(0, 1.3, 0), chips, 16, 3.4, 0.14)
					Sfx.play("stone", -4.0, 1.8)
				rest = 1.2 if got == "hit" else 0.7
				go("recover")
			elif st > 0.85 or st > 0.12 and at_edge():
				velocity = Vector3.ZERO
				rest = 0.5
				go("recover")
		"wind_up":
			stand(delta)
			if st > 0.85:
				go("whirl")
				_tick = 0.0
		"whirl":
			walk(to, 3.4, delta, 10.0)
			_tick -= delta
			if _tick <= 0.0:
				_tick = 0.30
				Sfx.play("swing", -5.0, 0.9)
			_struck = false
			var got2: String = blow(ember, 1.75, damage, -1.0)
			if got2 != "":
				velocity = -to.normalized() * (4.0 if got2 == "blocked" else 0.0)
				rest = 1.2 if got2 == "hit" else 0.7
				go("recover")
			elif st > 2.0:
				rest = 0.6
				go("recover")
		"gust":
			# it plants its foot and blows what wind it has straight up: the arms go round too fast to see
			stand(delta)
			_column.on = st > 0.4 and st < GUST
			_tick -= delta
			if _tick <= 0.0:
				_tick = 0.22
				Sfx.play("swing", -10.0, 1.3)
			if _column.strength > 0.3 and fmod(st, 0.09) < delta:
				# dust and grit off the floor all round it, going up
				var a: float = rng.randf() * TAU
				var r: float = rng.randf_range(0.8, 2.2)
				puff(global_position + Vector3(cos(a) * r, 0.2 + rng.randf() * 2.5, sin(a) * r), Color(0.86, 0.84, 0.78), 5, 1.2, 0.16)
			# (only what is down among the arms is struck by them)
			if st > 0.5 and ember.global_position.y < global_position.y + 1.0:
				_struck = false
				blow(ember, 1.15, damage, -1.0)
			if st > GUST + 0.4:
				rest = 0.8
				go("stalk")
		"crow":
			stand(delta)
			turn(to, 4.0, delta)
			if st > 0.7:
				go("gale")
				Sfx.play("flare", -4.0, 0.42)
				_wind.emitting = true
		"gale":
			stand(delta)
			turn(to, 1.6, delta)
			if in_front(to, 0.7) and dist < 11.0 and not ember.guarding and not ember.untouchable():
				var push: Vector3 = to.normalized() * 4.4 * delta
				# (it pushes her about its own floor: never off the edge of it)
				if safe(ember.global_position + push.normalized() * 1.3):
					carry(ember, push)
			if st > 1.7:
				_wind.emitting = false
				rest = 0.3
				go("stalk")
		"jammed":
			stand(delta, 9.0)
			if st > _long:
				rest = 0.6
				go("recover")


func go(next: String) -> void:
	super(next)
	if next != "gust" and _column != null:
		_column.on = false


func die() -> void:
	super()
	_wind.emitting = false


func stance(delta: float) -> void:
	var pace: float = Vector2(velocity.x, velocity.z).length()
	var on: float = minf(1.0, pace * 0.6)
	_hop += delta * (5.0 + pace * 1.6)
	# it has one foot, so it hops
	var hop: float = absf(sin(_hop)) * on
	var y: float = hop * 0.17
	var tip := Vector3(0.10 * on * cos(_hop), 0, sin(_hop * 0.5) * 0.05 * on)
	var spin := 1.6
	var cock := Vector3(0, sin(t * 0.8) * 0.30, 0)
	var drop_ := 0.70
	var beak := 0.0
	var rate := 12.0
	match state:
		"idle":
			spin = 0.0
			cock = Vector3(0, 0.7, 0)
		"wake":
			spin = 9.0 * (1.0 - st)
			cock = Vector3(0, 0, 0)
			beak = 0.6
		"point":
			spin = 0.4
			cock = Vector3(0.02, 0.8 * maxf(0.0, 1.0 - st * 1.7) * cos(st * 22.0), 0)      # hunting, and settling
			tip = Vector3(-0.28 * smoothstep(0.35, 0.8, st), 0, 0)
			beak = 0.2
		"dart":
			tip = Vector3(0.72, 0, 0)
			spin = 1.0
			y = 0.12
			cock = Vector3(0.10, 0, 0)
			rate = 30.0
			beak = 0.6
		"wind_up":
			drop_ = lerpf(0.70, 0.44, smoothstep(0.0, 0.6, st))
			spin = -2.5 if st < 0.35 else lerpf(-2.5, 17.0, (st - 0.35) / 0.5)
			tip = Vector3(0, 0, sin(st * 34.0) * 0.03)
			beak = 0.3
		"whirl":
			drop_ = 0.52 + 0.05 * sin(st * 11.0)
			spin = 19.0
			tip = Vector3(0.10 * sin(st * 6.0), 0, 0.10 * cos(st * 6.0))
			rate = 18.0
			beak = 0.6
		"crow":
			tip = Vector3(-0.30 * smoothstep(0.0, 0.4, st), 0, 0)
			cock = Vector3(-0.35 * smoothstep(0.0, 0.4, st), 0, 0)
			beak = 0.9
		"gale":
			tip = Vector3(0.22, 0, 0)
			cock = Vector3(0.12, 0, sin(st * 30.0) * 0.03)
			spin = 11.0
			beak = 1.0
		"jammed":
			spin = 0.0
			drop_ = 0.55
			tip = Vector3(0.30 + 0.05 * sin(st * 9.0), 0, 0.34 + 0.07 * sin(st * 7.0))
			cock = Vector3(0.45, 0.5 * sin(st * 5.0), 0)
			beak = 0.5
			rate = 16.0
		"gust":
			var k: float = smoothstep(0.0, 0.45, st)
			drop_ = lerpf(0.70, 0.60, k)
			spin = lerpf(1.6, 26.0, k)
			cock = Vector3(-0.55 * k, 0, 0)
			beak = 0.9 * k
			tip = Vector3(0, 0, sin(st * 40.0) * 0.02)
	_spin = near_to(_spin, spin, 6.0, delta)
	_arms.rotation.y = fmod(_arms.rotation.y + _spin * delta, TAU)
	_foot.position.y = near_to(_foot.position.y, y, 22.0, delta)
	bend(_foot, tip * 0.45, rate, delta)
	_post.position.y = near_to(_post.position.y, drop_ + y, rate, delta)
	bend(_post, tip, rate, delta)
	if state == "whirl" or state == "gust":
		_cock.rotation.y += delta * (9.0 if state == "whirl" else 14.0)
	else:
		_cock.rotation.y = lerp_angle(_cock.rotation.y, cock.y, 1.0 - exp(-rate * delta))
	_cock.rotation.x = near_to(_cock.rotation.x, cock.x, rate, delta)
	_cock.rotation.z = near_to(_cock.rotation.z, cock.z, rate, delta)
	bend(_beak, Vector3(-beak * 0.5, 0, 0), 20.0, delta)
