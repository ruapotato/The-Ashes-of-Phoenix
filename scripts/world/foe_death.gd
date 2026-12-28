class_name FoeDeath
extends Node3D
## The end of a foe, for everything that has no death of its own. The foe hands its body over and is gone at once - so
## the doors open, the count is kept, nothing can be struck or be hurt by it, and nobody trips over it - while what it
## looked like takes the last blow and goes to ash.
##   FoeDeath.fall(self, from, "tumble")      in place of queue_free(); `from` is whoever struck it (or null)
## An ordinary foe is thrown back for a quarter of a second (JOLT), and then the whole of it is one soft burst of ash
## that the air takes away. Nothing is left lying about, and nothing happens twice. The style is only how it takes the blow:
##   tumble   knocked head over heels         (cinders)        keel     thrown up on its back     (beasts)
##   flutter  flung up and round              (moths)          crumple  doubled up                (who stood up straight)
##   gutter   leans like a flame in a draught (wisps)          topple   rocks on its foot         (stone and iron)
##   burst    swells                          (mostly air)     drain    pulled up thin            (shadows)
## The great ones (the elites, the keepers) take longer over it, and burn where they come down:
##   topple   goes over like a chimney        crumple  knees, then face        still    it lies as it lay, and lets go
##   kneel    down on its knees, the head goes forward, the light goes out     shatter  a shiver, and it is gone in its own fire
## It belongs to the place the foe was in, and goes with it. While it lasts it is in the group "falling": the heap of
## ash she can raise (Remains) waits for it to finish, and lies where it came to rest.

const GRAVITY := 17.0
const LASTS := {"topple": 1.25, "crumple": 1.2, "kneel": 1.9, "shatter": 0.46, "still": 0.55}
const JOLT := 0.24               # how long an ordinary foe takes the blow
const ASHES := 0.34              # ...and how long the ash of it takes to go
const BURN := 0.42               # the last of it: how long the ash takes to go

var style := "crumple"
var tall := 1.2
var wide := 0.5
var col := Color(0.55, 0.52, 0.52)
var _t := 0.0
var _long := 1.2
var _great := false              # an elite or a keeper: it goes in its own time
var _vel := Vector3.ZERO
var _way := Vector3.BACK         # the way the blow sent it
var _axis := Vector3.RIGHT       # what it goes over
var _limp: Node3D                # turned about the middle of it, or about its foot
var _skin: Node3D                # the foe's own parts, as they were
var _floor := -INF
var _heft := GRAVITY
var _landed := 0
var _heart := Vector3.ZERO       # the middle of what is seen of it, from where it stood
var _burning := false
var _burn_t := 0.0
var _meshes: Array[MeshInstance3D] = []
var _lights: Array[Light3D] = []
var _glows: Array = []           # [material, its emission]
var _rng := RandomNumberGenerator.new()


## Takes over the body of a foe, and frees the foe.
static func fall(foe: Node3D, from: Node3D, p_style: String, p_col: Color = Color(0.55, 0.52, 0.52)) -> FoeDeath:
	if not foe.is_inside_tree() or foe.is_queued_for_deletion():
		return null
	var d := FoeDeath.new()
	d.style = p_style
	d.col = p_col
	d._great = foe is FoeElite or p_style in ["kneel", "still", "shatter"]
	d._long = float(LASTS.get(p_style, 1.2)) if d._great else JOLT
	foe.get_parent().add_child(d)
	d.global_transform = Transform3D(Basis.IDENTITY, foe.global_position)
	d._take(foe)
	if from != null and is_instance_valid(from):
		var away: Vector3 = foe.global_position - from.global_position
		away.y = 0.0
		if away.length() > 0.05:
			d._way = away.normalized()
	d._begin()
	for g: StringName in [&"enemy", &"flare_target"]:
		if foe.is_in_group(g):
			foe.remove_from_group(g)
	if foe is CollisionObject3D:
		(foe as CollisionObject3D).collision_layer = 0
	foe.queue_free()
	return d


## Where the things a foe leaves behind go: on the floor under it, for it is often struck in the air. Over deep water, a pit
## or nothing at all, by whoever struck it.
static func floor_under(foe: CollisionObject3D, from: Node3D) -> Vector3:
	var at: Vector3 = foe.global_position
	var hit: Dictionary = _ground(foe, at + Vector3(0, 0.4, 0), 8.4)
	var wet: float = float(from.call("water_here", at)) if from != null and from.has_method("water_here") else -INF
	if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.4 and wet < (hit["position"] as Vector3).y + 0.6:
		return hit["position"]
	if from == null or not is_instance_valid(from):
		return at
	hit = _ground(foe, from.global_position + Vector3(0, 0.4, 0), 8.4)
	return hit["position"] if not hit.is_empty() else from.global_position


## A place within `reach` of `at` (itself from floor_under) for one of them: not through a wall, nor over an edge.
static func beside(foe: CollisionObject3D, at: Vector3, reach: float) -> Vector3:
	var mid: Vector3 = at + Vector3(0, 0.45, 0)
	for i in 6:
		var p: Vector3 = mid + Vector3(randf_range(-reach, reach), 0.0, randf_range(-reach, reach))
		if not _ray(foe, mid, p + (p - mid).normalized() * 0.2).is_empty():
			continue
		var hit: Dictionary = _ground(foe, p, 0.95)
		if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.4:
			return hit["position"]
	return at


static func _ground(foe: CollisionObject3D, from: Vector3, deep: float) -> Dictionary:
	return _ray(foe, from, from - Vector3(0, deep, 0))


## (creatures are neither floor nor wall)
static func _ray(foe: CollisionObject3D, a: Vector3, b: Vector3) -> Dictionary:
	var skip: Array[RID] = [foe.get_rid()]
	for i in 6:
		var hit: Dictionary = foe.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 5, skip))
		if hit.is_empty() or not hit["collider"] is CharacterBody3D:
			return hit
		skip.append(hit["rid"])
	return {}


func _init() -> void:
	add_to_group("falling")
	_rng.randomize()
	_limp = Node3D.new()
	add_child(_limp)
	_skin = Node3D.new()
	_limp.add_child(_skin)


func _take(foe: Node3D) -> void:
	_skin.global_transform = foe.global_transform
	var box := AABB(Vector3.ZERO, Vector3.ZERO)
	var any := false
	for e: Array in Remains.likeness(foe):
		var b: AABB = (e[1] as Transform3D) * (e[0] as Mesh).get_aabb()
		box = box.merge(b) if any else b
		any = true
	_heart = foe.global_basis * box.get_center()
	tall = clampf(box.end.y, 0.3, 5.0)
	wide = clampf(maxf(box.size.x, box.size.z) * 0.5, 0.2, 2.5)
	for c in foe.get_children():
		if c is CollisionShape3D or c is CPUParticles3D or not c is Node3D or (c as Node3D).top_level or not (c as Node3D).visible:
			continue
		c.reparent(_skin, true)
	for n: Node in _skin.find_children("*", "", true, false):
		if n is MeshInstance3D:
			_meshes.append(n as MeshInstance3D)
			var m := (n as MeshInstance3D).material_override as ShaderMaterial
			if m != null and not _glows.any(func(g: Array) -> bool: return g[0] == m):
				var e: Variant = m.get_shader_parameter("emission")
				if typeof(e) == TYPE_COLOR and not (e as Color).is_equal_approx(Color.BLACK):
					_glows.append([m, e])
		elif n is Light3D:
			_lights.append(n as Light3D)
		elif n is CPUParticles3D:
			(n as CPUParticles3D).emitting = false


## Sets the middle that it turns about, without moving it.
func _hinge(at: Vector3) -> void:
	_limp.position = at
	_skin.global_position -= at


func _begin() -> void:
	_axis = Vector3.UP.cross(_way).normalized()
	_floor = _under(global_position)
	# (materials may be shared by others of its kind: this one dims its own)
	for g: Array in _glows:
		var mine: ShaderMaterial = (g[0] as ShaderMaterial).duplicate() as ShaderMaterial
		for mi in _meshes:
			if mi.material_override == g[0]:
				mi.material_override = mine
		g[0] = mine
	if not _great:
		if style != "topple":
			_hinge(_heart)
		_vel = _way * (0.9 if style == "topple" else 1.8 if style in ["gutter", "burst", "drain"] else 4.4) + Vector3(0, 0.0 if style in ["topple", "gutter", "drain"] else 3.4 if style in ["keel", "flutter"] else 2.4, 0)
		_heft = 0.0 if style in ["gutter", "burst", "drain"] else 9.0 if style == "flutter" else GRAVITY
		Sfx.play("hit", -4.0, 0.55)
		return
	match style:
		"crumple":
			_vel = _way * 3.2
		"topple":
			# it goes over on the edge of its foot, not through the middle of it
			_hinge(_way * minf(wide, 0.9) * 0.55)
			_vel = _way * 0.8
		"kneel":
			_way = _skin.global_basis.z          # forward, whichever way it was struck
			_way.y = 0.0
			_way = _way.normalized()
			_axis = Vector3.UP.cross(_way).normalized()
	Sfx.play("hit", -4.0, 0.55)


func _under(at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at - Vector3(0, 9.0, 0), 1)
	var skip: Array[RID] = []
	var hit: Dictionary = {}
	for i in 6:
		q.exclude = skip
		hit = get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return -INF
		if not hit["collider"] is CharacterBody3D:
			return (hit["position"] as Vector3).y
		skip.append((hit["collider"] as CollisionObject3D).get_rid())
	return -INF


## Moves by its own speed: not through walls, and down to the floor. True when it comes to the floor.
func _carry(delta: float, bounce: float, drag: float = 0.0, fall_: float = GRAVITY) -> bool:
	_vel.y -= fall_ * delta
	_vel -= _vel * minf(1.0, drag * delta)
	var step := Vector3(_vel.x, 0, _vel.z) * delta
	if step.length() > 0.0001:
		var from: Vector3 = global_position + Vector3(0, 0.45, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + step + step.normalized() * minf(wide, 0.7), 1)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and not hit["collider"] is CharacterBody3D:
			var n: Vector3 = hit["normal"]
			n.y = 0.0
			_vel = _vel.bounce(n.normalized()) * 0.35 if n.length() > 0.3 else _vel
			step = Vector3.ZERO
		global_position += step
		_floor = _under(global_position)
	global_position.y += _vel.y * delta
	if _floor != -INF and global_position.y <= _floor and _vel.y <= 0.0:
		global_position.y = _floor
		var hard: bool = _vel.y < -2.0
		_vel = Vector3(_vel.x * 0.55, -_vel.y * bounce if hard else 0.0, _vel.z * 0.55)
		if hard:
			_landed += 1
		return hard
	return false


func _physics_process(delta: float) -> void:
	if GameState.message_text != "" and _t > 0.0 and not _burning:
		return            # the world holds its breath while she reads
	_t += delta
	var k: float = _t / _long
	if not _great:
		_poof(k, delta)
		return
	match style:
		"topple":
			_carry(delta, 0.0, 3.0)
			var rock: float = 0.10 * sin(_t * 15.0) * maxf(0.0, 1.0 - _t * 2.6)
			var over: float = smoothstep(0.0, 1.0, clampf((_t - 0.22) / 0.50, 0.0, 1.0))
			over = over * over
			var after: float = maxf(0.0, _t - 0.72)
			var settle: float = 0.07 * exp(-after * 9.0) * absf(sin(after * 22.0)) if after > 0.0 else 0.0
			_limp.basis = Basis(_axis, rock + (PI * 0.5 - 0.03) * over - settle)
			_dim(1.0 - k * 1.3)
			if _t > 0.72 and _landed < 50:
				_landed = 50
				Sfx.play("stone", 0.0, 1.5)
				Sfx.play("hit", 0.0, 0.35)
				for i in 4:
					FoeKit.puff_in(get_parent(), global_position + _way * tall * (0.2 + i * 0.25) + Vector3(0, 0.15, 0), Color(0.6, 0.57, 0.55), 10, 2.8, 0.30)
			if k >= 0.92:
				_burn()
		"crumple":
			_carry(delta, 0.0, 4.0)
			# back on its heels, down on its knees, and then all the way
			var back: float = sin(clampf(_t / 0.26, 0.0, 1.0) * PI) * 0.26
			var knees: float = smoothstep(0.16, 0.42, _t)
			var down: float = pow(smoothstep(0.42, 0.78, _t), 1.6)
			_limp.basis = Basis(_axis, back + 0.10 * knees * (1.0 - down) + (PI * 0.5 - 0.05) * down)
			_limp.position.y = -0.24 * tall * knees * (1.0 - down) + 0.18 * wide * down
			if down >= 1.0 and _landed < 50:
				_landed = 50
				Sfx.play("rustle", -2.0, 0.55)
				Sfx.play("hit", -7.0, 0.5)
				FoeKit.puff_in(get_parent(), global_position + _way * tall * 0.5 + Vector3(0, 0.15, 0), Color(0.6, 0.57, 0.56), 16, 2.2, 0.26)
			_dim(1.0 - k)
			if k >= 0.85:
				_burn()
		"kneel":
			_carry(delta, 0.0, 6.0)
			var stagger: float = sin(clampf(_t / 0.4, 0.0, 1.0) * PI) * 0.12
			var go_down: float = smoothstep(0.30, 0.75, _t)
			var bow: float = smoothstep(0.70, 1.35, _t)
			_limp.basis = Basis(_axis, -stagger + 0.10 * go_down + 0.34 * bow)
			_limp.position = Vector3(0, -0.20 * tall * go_down, 0) - _way * 0.10 * tall * bow
			if go_down >= 1.0 and _landed < 50:
				_landed = 50
				Sfx.play("stone", -1.0, 1.3)
				Sfx.play("hit", -2.0, 0.35)
				for i in 5:
					FoeKit.puff_in(get_parent(), global_position + Vector3(cos(i * 1.26), 0.1, sin(i * 1.26)) * wide, Color(0.6, 0.57, 0.55), 9, 2.4, 0.3)
			_dim(1.0 - smoothstep(0.9, 1.7, _t))
			if k >= 0.95:
				_burn()
		"shatter":
			_limp.position = Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * 0.035
			_dim(1.0 + 1.6 * k)
			if k >= 1.0:
				Sfx.play("shatter", 0.0, 0.62)
				Sfx.play("flame", -5.0, 0.8)
				_burn()
		"still":
			_limp.position.y = 0.012 * sin(_t * 70.0) * (1.0 - k)
			_dim(1.0 - k)
			if k >= 1.0:
				_burn()
	if _burning:
		_burn_t += delta
		var h: float = 1.0 - _burn_t / BURN
		for m in _meshes:
			if is_instance_valid(m):
				m.set_instance_shader_parameter("hold", clampf(h, 0.0, 1.0))
		_dim(h)
		if h <= 0.0:
			queue_free()


## An ordinary foe: the blow, and then ash. `k` runs 0 to 1 over the blow.
func _poof(k: float, delta: float) -> void:
	_carry(delta, 0.0, 1.0 if not _burning else 5.0, _heft if not _burning else _heft * 0.3)
	var j: float = minf(k, 1.0)
	var out: float = 1.0 - (1.0 - j) * (1.0 - j)
	# struck flat for an instant, and stretched as it goes
	var sq: float = 0.24 * exp(-j * 5.0) * cos(j * 9.0)
	var size := Vector3(1.0 + sq, 1.0 - sq, 1.0 + sq)
	match style:
		"tumble":
			_limp.basis = Basis(_axis, 1.5 * out)
		"flutter":
			_limp.basis = Basis(_axis, 0.7 * out) * Basis(Vector3.UP, 2.6 * out)
		"keel":
			_limp.basis = Basis(_axis, 1.15 * out)
		"gutter":
			_limp.basis = Basis(_axis, 0.7 * out)
			size = Vector3(1.0 - 0.25 * out, 1.0 + 0.35 * out, 1.0 - 0.25 * out)
		"burst":
			size = Vector3.ONE * (1.0 + 0.32 * out)
		"drain":
			size = Vector3(1.0 - 0.30 * out, 1.0 + 0.40 * out, 1.0 - 0.30 * out)
		"topple":
			_limp.basis = Basis(_axis, 0.26 * out)
		_:
			_limp.basis = Basis(_axis, 0.62 * out)
	if _burning:
		_burn_t += delta
		var gone: float = _burn_t / ASHES
		size *= 1.0 + 0.22 * gone          # it loosens as it goes
		for m in _meshes:
			if is_instance_valid(m):
				m.set_instance_shader_parameter("hold", clampf(1.0 - gone, 0.0, 1.0))
		if gone >= 1.0:
			queue_free()
	_limp.basis = _limp.basis.orthonormalized() * Basis.from_scale(size)
	_dim(1.0 - (0.6 * j if not _burning else 0.6 + 0.4 * _burn_t / ASHES))
	if k >= 1.0 and not _burning:
		_burn()


func _dim(k: float) -> void:
	k = maxf(0.0, k)
	for l in _lights:
		if is_instance_valid(l):
			if not l.has_meta("was"):
				l.set_meta("was", l.light_energy)
			l.light_energy = float(l.get_meta("was")) * k
	if not _burning:
		for g: Array in _glows:
			(g[0] as ShaderMaterial).set_shader_parameter("emission", (g[1] as Color) * k)


## What is left of it catches, and is ash, and blows away along the floor.
func _burn() -> void:
	if _burning:
		return
	_burning = true
	Sfx.play("rustle", -3.0, 0.62)
	Sfx.play("flame", -11.0, 0.75)
	if _ash == null:
		_ash = ShaderMaterial.new()
		_ash.shader = load("res://shaders/foe_ash.gdshader")
	for m in _meshes:
		if is_instance_valid(m):
			m.material_override = _ash
			m.set_instance_shader_parameter("hold", 1.0)
	_cloud(_middle())


## The one burst: a cloud that swells to about the size it was and thins away on the air, ash in it, a few embers.
func _cloud(mid: Vector3) -> void:
	var bulk: float = clampf(sqrt(wide * tall), 0.3, 2.0)
	var drift: Vector3 = _way * 0.7 + Vector3(0.35, 0.55, 0.15)
	for kind in 3:
		var p: CPUParticles3D
		match kind:
			0:
				p = FoeKit.motes(Color(0.50, 0.475, 0.475), clampi(int(bulk * 40.0), 18, 60), 2.4 * bulk + 0.7, 0.62 * bulk + 0.12, 1.0)
				p.color_ramp = _cloud_ramp()
				p.scale_amount_curve = _swell()
				p.angular_velocity_max = 40.0
			1:
				p = FoeKit.motes(Color(0.035, 0.03, 0.03), clampi(int(bulk * 90.0), 36, 140), 4.4 * bulk + 1.2, 0.085, 1.3)
			_:
				p = FoeKit.motes(Color(1.0, 0.30, 0.03), clampi(int(bulk * 22.0), 10, 30), 4.0 * bulk + 1.2, 0.10, 1.1)
		p.spread = 180.0
		p.gravity = drift * (1.0 if kind == 0 else 1.7)
		p.damping_min = 2.2
		p.damping_max = 3.6
		p.one_shot = true
		p.explosiveness = 0.97
		# (it comes off the whole of it at once, not out of the middle)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(wide * 0.6, clampf(tall * 0.36, 0.1, 1.6), wide * 0.6)
		get_parent().add_child(p)
		p.global_position = mid
		p.finished.connect(p.queue_free)
		p.emitting = true


static var _ramp: Gradient
static var _grow: Curve

static func _cloud_ramp() -> Gradient:
	if _ramp == null:
		_ramp = Gradient.new()
		_ramp.offsets = PackedFloat32Array([0.0, 0.14, 0.5, 1.0])
		_ramp.colors = PackedColorArray([Color(0.24, 0.10, 0.05, 0.25), Color(0.115, 0.095, 0.092, 0.80), Color(0.13, 0.12, 0.125, 0.42), Color(0.20, 0.19, 0.20, 0.0)])
	return _ramp


static func _swell() -> Curve:
	if _grow == null:
		_grow = Curve.new()
		_grow.add_point(Vector2(0, 0.6))
		_grow.add_point(Vector2(0.25, 0.85))
		_grow.add_point(Vector2(1, 1.0))
	return _grow


## The floor under it, for the heap of ash it leaves; INF while it has none under it.
func lies() -> Vector3:
	if _floor == -INF:
		return Vector3.INF
	var at: Vector3 = _middle()
	return Vector3(at.x, _floor, at.z)


## Where the most of it is lying.
func _middle() -> Vector3:
	if not _great:
		return _limp.global_position + (_heart if style == "topple" else Vector3.ZERO)
	return _skin.global_position + (_limp.global_basis.orthonormalized() * Vector3(0, tall * 0.5, 0) if style in ["topple", "crumple"] else Vector3(0, tall * (0.45 if style == "shatter" else 0.2), 0))


static var _ash: ShaderMaterial
