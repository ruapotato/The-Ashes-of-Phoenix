class_name FoeElite
extends FoeKit
## The signature foes, one to a dungeon (elite_*.gd). What they share: they are met one at a time, they cannot simply be
## cut down, and they say what they are about to do. Every state a foe can be in is one of these:
##   a tell      - something is coming: `tells` says what answers it ("shield", "dodge" or "jump")
##   an opening  - it can be cut, from anywhere, and sparks go round its head while that lasts
##   neither     - it is on its guard, and a blade is turned (unless the foe says otherwise in armour())
## An elite overrides wake(), stalk() (on its guard, choosing), act() (every state of its own) and sculpt().
##
## It never leaves the ring of floor it was put in (`roam` metres round its home), whatever it is in the middle of.

const APART := 50              # frames between two elites beginning a blow: never both at once

## It has got up: the moment for somebody to say something.
signal woke

static var _last_blow := -1000
static var debug := OS.get_environment("ELITE_DEBUG") != ""       # each change of state, blow and wound printed (for the bots)

var roam := 8.0
var head_y := 2.1              # where the sparks go round
var thick := 0.5               # half its width, for whoever wants to stand clear of it
var chips := Color(0.6, 0.5, 0.45)
var tells: Dictionary = {}
var openings: Array[String] = []
var open_cuts := 3             # so many cuts and it has pulled itself together
var after := "recover"         # what it does when an opening is over
var rest := 1.0                # until it will begin another blow
var wake_time := 0.9
var turn_rate := 3.0

var _after_them: Array = []    # it lets these go first, and gets up when no more than one of them is left
var _cuts := 0
var _struck := false           # this blow has landed, one way or another
var _jolt := 0.0
var _jolt_to := Vector3.ZERO
var _stars: Node3D
var _around := 0.0
var _seen: EmberPlayer


func _init() -> void:
	super()
	notice = 13.0
	leash = 13.0
	stones = Vector2i(4, 6)
	five_chance = 0.6
	heart_chance = 1.0
	fall_time = 1.15
	add_to_group("flare_target")
	sculpt()
	_stars = Node3D.new()
	_stars.visible = false
	add_child(_stars)
	var gold := Mats.toon(Color(1.0, 0.86, 0.4), {"emission": Color(2.2, 1.5, 0.4), "outline": 0.0})
	var star: Mesh = WorldProps.mesh("elite_star", func() -> Mesh: return MeshKit.gem(4, 0.5, 1.0, 1.0, 0.05))
	for k in 4:
		var a: float = TAU * k / 4.0
		part(_stars, star, gold, Vector3(cos(a) * 0.46, 0.05 * (k % 2), sin(a) * 0.46), Vector3.ONE * 0.085)


# ---------------------------------------------------------------- to override

func sculpt() -> void:
	pass


## It has just noticed her.
func wake() -> void:
	pass


func stalk(_delta: float, _ember: EmberPlayer, _to: Vector3, _dist: float) -> void:
	pass


func act(_delta: float, _ember: EmberPlayer, _to: Vector3, _dist: float) -> void:
	pass


func stance(_delta: float) -> void:
	pass


## Fire has reached it (a bolt, a burst, or the egg hatching close by).
func scorched() -> void:
	pass


# ---------------------------------------------------------------- what can be seen of it (the tests and the bots ask)

## What answers the blow that is on its way: "shield", "dodge", "jump", or "" when none is.
func coming() -> String:
	return "" if dying else str(tells.get(state, ""))


func is_open(_ember: EmberPlayer) -> bool:
	return not dying and state in openings


func soft_spot() -> Vector3:
	return global_position


func blow_from() -> Vector3:
	return global_position


func girth() -> float:
	return thick


func wants_leap() -> bool:
	return false


## Which way is out from under a blow no shield will stop.
func way_out(ember: EmberPlayer) -> Vector3:
	var off: Vector3 = ember.global_position - global_position
	off.y = 0.0
	return off.cross(Vector3.UP).normalized() * _side


# ---------------------------------------------------------------- the frame

func go(next: String) -> void:
	if debug and next != state:
		print("   [elite] %s: %s -> %s" % [get_script().get_global_name(), state, next])
	super(next)
	_struck = false
	_cuts = 0


## It sits there and lets the small ones go first. (She can always go up to it and start.)
func hold_back(others: Array) -> void:
	_after_them = others


func _their_turn_over() -> bool:
	return _after_them.filter(func(e: Variant) -> bool: return FoeKit.on_its_feet(e)).size() <= 1


func rouse() -> void:
	_after_them = []
	go("wake")
	wake()
	woke.emit()


## Begins a blow, unless another of the great ones has only just begun one. False if it has to wait.
func begin(blow: String) -> bool:
	var now: int = Engine.get_physics_frames()
	if now - _last_blow < APART and now >= _last_blow:
		return false
	_last_blow = now
	go(blow)
	return true


func think(delta: float, ember: EmberPlayer, to: Vector3, dist: float) -> void:
	_seen = ember
	rest = maxf(0.0, rest - delta)
	match state:
		"idle":
			stand(delta)
			if wants(ember, dist) and (dist < 2.0 or _their_turn_over()):
				rouse()
		"wake":
			stand(delta)
			turn(to, turn_rate, delta)
			if st > wake_time:
				go("stalk")
		"home":
			if wants(ember, dist):
				go("stalk")
			elif walk_home(2.4, delta):
				go("idle")
		"stalk":
			if not wants(ember, dist, true):
				go("home")
			else:
				stalk(delta, ember, to, dist)
		"recover":
			stand(delta)
			if st > 0.7:
				go("stalk")
		_:
			act(delta, ember, to, dist)
			if st > 9.0:
				go("stalk")          # nothing it does takes so long
	fall(delta)


## Keeps about `near` metres off her, going round her a step at a time.
func prowl(to: Vector3, dist: float, near: float, speed: float, delta: float) -> void:
	turn(to, turn_rate, delta)
	_around -= delta
	if _around <= 0.0:
		_around = rng.randf_range(1.6, 3.2)
		if rng.randf() < 0.5:
			_side = -_side
	if dist > near + 0.25:
		walk(to, speed, delta)
	elif dist < near - 0.9:
		walk(-to, speed * 0.7, delta)
	else:
		walk(to.cross(Vector3.UP) * _side, speed * 0.45, delta)


## Whatever it is doing, its ring is as far as it goes.
func fall(delta: float) -> void:
	if home != Vector3.INF:
		var off := Vector3(global_position.x - home.x, 0, global_position.z - home.z)
		if off.length() > roam:
			var out: Vector3 = off.normalized()
			var going: float = velocity.dot(out)
			if going > 0.0:
				velocity -= out * going
	super(delta)


func at_edge() -> bool:
	var off := Vector2(global_position.x - home.x, global_position.z - home.z)
	return is_on_wall() or off.length() > roam - 0.1


func pose(delta: float) -> void:
	stance(delta)
	_jolt = maxf(0.0, _jolt - delta * 4.0)
	var k: float = _jolt * _jolt
	body.position.x = _jolt_to.x * k * 0.22
	body.position.z = _jolt_to.z * k * 0.22
	body.rotation.x = _jolt_to.z * k * 0.28 + sin(_jolt * 34.0) * k * 0.05
	body.rotation.z = -_jolt_to.x * k * 0.28
	var open: bool = state in openings
	_stars.visible = open
	if open:
		_stars.position = Vector3(0, head_y + sin(t * 3.0) * 0.04, 0)
		_stars.rotation.y = t * 4.5


## Thicknesses for a bent bar drawn along MeshKit.bezier(..., n): which gives n + 1 points.
static func radii(n: int, a: float, b: float, c: float) -> Array:
	var out: Array = []
	for i in n + 1:
		var k: float = float(i) / n
		out.append(lerpf(a, b, k * 2.0) if k < 0.5 else lerpf(b, c, k * 2.0 - 1.0))
	return out


## Eases a joint towards a pose.
static func bend(n: Node3D, to: Vector3, rate: float, delta: float) -> void:
	n.rotation = n.rotation.lerp(to, 1.0 - exp(-rate * delta))


static func slide(n: Node3D, to: Vector3, rate: float, delta: float) -> void:
	n.position = n.position.lerp(to, 1.0 - exp(-rate * delta))


# ---------------------------------------------------------------- blows

## Whether something within `reach` in front of it would be touched.
func can_touch(ember: EmberPlayer, reach: float, cos_limit: float = 0.5, high: float = 1.5) -> bool:
	var to: Vector3 = ember.global_position - global_position
	var up: float = to.y
	to.y = 0.0
	return absf(up) < high and to.length() < reach and in_front(to, cos_limit)


## A blow at whatever is in reach, once per state: "hit", "blocked", or "" for a miss.
func blow(ember: EmberPlayer, reach: float, amount: int, cos_limit: float = 0.5, high: float = 1.5) -> String:
	if _struck:
		return ""
	if not can_touch(ember, reach, cos_limit, high):
		return ""
	_struck = true
	var got: String = strike(ember, global_position, amount)
	if got == "hit" and debug:
		print("   [elite] %s hit her in %s at %.2f" % [get_script().get_global_name(), state, st])
	return got


func is_behind(from: Node3D, cos_limit: float = -0.25) -> bool:
	var side: Vector3 = from.global_position - global_position
	side.y = 0.0
	return side.length() > 0.05 and global_basis.z.dot(side.normalized()) < cos_limit


func armour(_from: Node3D, dmg: int) -> int:
	return dmg if state in openings else 0


func turned(from: Node3D) -> void:
	Sfx.play("block", -8.0, 0.62)
	_recoil(from, 0.45)
	spark(from, Color(1.0, 0.85, 0.5), 7)


func felt(from: Node3D, dmg: int) -> void:
	if debug:
		print("   [elite] %s felt %d in %s (hp %d)" % [get_script().get_global_name(), dmg, state, hp])
	Sfx.play("hit", -2.0, 0.62)
	_recoil(from, 1.0)
	spark(from, chips, 12 + dmg * 5)
	if state in openings:
		_cuts += 1
		if _cuts >= open_cuts and hp > 0:
			go(after)


func _recoil(from: Node3D, k: float) -> void:
	var away: Vector3 = global_position - from.global_position
	away.y = 0.0
	_jolt_to = global_basis.inverse() * (away.normalized() if away.length() > 0.05 else -global_basis.z)
	_jolt = maxf(_jolt, k)


func spark(from: Node3D, col: Color, n: int) -> void:
	var side: Vector3 = from.global_position - global_position
	side.y = 0.0
	puff(global_position + side.normalized() * thick + Vector3(0, 1.1, 0), col, n, 3.4, 0.12)


func on_flare(at: Vector3) -> void:
	if not dying and state != "idle" and at.distance_to(global_position + Vector3(0, 1.0, 0)) < 4.4:
		# (the hatching of an egg and a burst reach four metres; a bolt has to land on it)
		var bolt: bool = _seen == null or _seen._flare_cd < 1.0 and at.distance_to(_seen.global_position) > 1.2
		if not bolt or at.distance_to(global_position + Vector3(0, 1.0, 0)) < 1.6:
			scorched()


## Beaten, there and then, whatever it is in the middle of.
func put_down(by: Node3D) -> void:
	if not dying:
		hp = 0
		last_blow = by
		die()


func die() -> void:
	_stars.visible = false
	super()
	Sfx.play("stone", -5.0, 1.6)
	Sfx.play("hit", -1.0, 0.4)


## It stands and shakes, and then it all comes down at once.
func die_pose(k: float) -> void:
	var shake: float = 1.0 - smoothstep(0.3, 0.5, k)
	body.position = Vector3(sin(k * 90.0) * 0.05 * shake, 0, cos(k * 70.0) * 0.04 * shake)
	var f: float = smoothstep(0.42, 0.95, k)
	body.scale = Vector3(1.0 + f * 0.4, maxf(0.03, 1.0 - f), 1.0 + f * 0.4)
	if k > 0.45 and not _struck:
		_struck = true
		Sfx.play("stone", -3.0, 2.2)
		Sfx.play("rustle", -4.0, 0.5)
		puff(global_position + Vector3(0, 0.8, 0), chips, 30, 4.0, 0.22)
		puff(global_position + Vector3(0, 0.3, 0), Color(0.6, 0.57, 0.56), 26, 2.4, 0.34)


# ---------------------------------------------------------------- something thrown

## Throws a lump of something in a straight line at her chest. A raised shield breaks it.
func throw(ember: EmberPlayer, from: Vector3, speed: float, col: Color, light: Color, size: float = 0.2) -> Shot:
	var s := Shot.new(col, light, size)
	get_parent().add_child(s)
	s.global_position = from
	s.vel = (ember.global_position + Vector3(0, 0.95, 0) - from).normalized() * speed
	s.owner_ = self
	s.damage = damage
	return s


class Shot extends Node3D:
	var vel := Vector3.ZERO
	var owner_: FoeElite
	var damage := 1
	var col: Color
	var _life := 2.6
	var _ball: MeshInstance3D

	func _init(c: Color, light: Color, size: float) -> void:
		col = c
		add_to_group("elite_shot")
		_ball = WorldProps.part(self, WorldProps.mesh("elite_shot", func() -> Mesh: return MeshKit.blob(17, 0.35, 1.9)), Mats.toon(c, {"emission": light, "outline": 0.012, "rim": 0.6}), Vector3.ZERO, Vector3.ONE * size)
		if light.r + light.g + light.b > 0.3:
			var l := OmniLight3D.new()
			l.light_color = light
			l.light_energy = 1.4
			l.omni_range = 3.5
			add_child(l)

	func _physics_process(delta: float) -> void:
		if GameState.message_text != "":
			return
		_life -= delta
		_ball.rotation += Vector3(9.0, 5.0, 0) * delta
		var step: Vector3 = vel * delta
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		var done: bool = _life <= 0.0
		if ember and (ember.global_position + Vector3(0, 0.9, 0)).distance_to(global_position + step) < 0.65 and ember._ash <= 0.0:
			if FoeKit.land_blow(ember, global_position - vel.normalized(), damage) == "blocked":
				MirrorPlate.turn(ember, owner_, global_position)
			done = true
		else:
			var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step * 1.5, 1)
			var skip: Array[RID] = []
			if ember:
				skip.append(ember.get_rid())
			if owner_ and is_instance_valid(owner_):
				skip.append(owner_.get_rid())
			q.exclude = skip
			done = done or not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
		if done:
			FoeKit.puff_in(get_parent(), global_position, col, 14, 3.0, 0.14)
			Sfx.play("hit", -11.0, 0.8)
			queue_free()
			return
		global_position += step
