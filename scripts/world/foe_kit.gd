class_name FoeKit
extends CharacterBody3D
## What the wandering foes (foe_*.gd) have in common: noticing Ember and giving up on her, walking without
## stepping off ledges or into deep water, taking a blow, dying, dropping things, and sleeping while she is
## far away. A foe overrides think() (what it does) and pose() (how it looks doing it).
## Also the sculpting helpers they are all modelled with: many small pieces, each with its own colour,
## fused into one mesh, so a foe of a hundred twigs or feathers is a handful of draws.
## Every foe faces +Z, stands with its origin on the ground, and calls the spot it was put its home.

signal died

const ASLEEP_BEYOND := 48.0

var hp := 3
var damage := 1
var music_cue := ""
var notice := 12.0            # how near she must come before it takes an interest
var leash := 20.0             # how far from its home it will bother with her
var stones := Vector2i(1, 3)  # sunstones dropped
var five_chance := 0.0        # the chance that one of them is worth five
var heart_chance := 0.3
var state := "idle"
var st := 0.0                 # seconds in this state
var t := 0.0
var home := Vector3.INF
var dying := false
var last_blow: Node3D        # whoever struck it last
var death := ""              # one of FoeDeath's ways to go; "" plays its own die_pose() (the elites)
var fall_time := 0.75         # seconds from its last blow until nothing is left of it
var body: Node3D              # everything that is posed hangs from this
var skin: ShaderMaterial
var rng := RandomNumberGenerator.new()
var glow := Color(0, 0, 0)    # the skin's own light, when not flashing from a blow
var dormant := false          # there, in its room, idle, before she comes in: nothing in it stirs but its breath (hold())

var _hurt := 0.0
var _flash := 0.0
var _nap := 0.04             # (the first moment too: the floor has to exist before anyone feels for it)
var _dead_t := 0.0
var _blow_t := 9.0             # since it was last struck
var _footing := Vector3.ZERO   # where it last stood with floor under the middle of it
var _way := Vector3.ZERO
var _way_t := 0.0
var _side := 1.0
var _lit := Color(-1, 0, 0)

static var _shapes: Dictionary = {}
static var _pack_read := false

## The shapes of the ordinary foes come ready made (tools/bake_foes.gd writes them, with a mark of the code they came
## from: after a change to any of PACKED they are made afresh, as they are without the file, until it is run again).
const PACK := "res://assets/foe_parts.res"
const PACKED: Array[String] = ["res://scripts/world/foe_kit.gd", "res://scripts/gen/mesh_kit.gd", "res://scripts/world/foe_doorman.gd",
	"res://scripts/world/foe_huffer.gd", "res://scripts/world/foe_hark.gd", "res://scripts/world/foe_gloam.gd", "res://scripts/world/foe_sinker.gd",
	"res://scripts/world/foe_dropnest.gd", "res://scripts/world/foe_twigling.gd", "res://scripts/world/foe_skimmer.gd",
	"res://scripts/world/shore_foe_lodger.gd"]
static var _puff_mat: StandardMaterial3D
static var _blot_mesh: QuadMesh


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 5
	rng.randomize()
	t = rng.randf() * 10.0
	_side = 1.0 if rng.randf() < 0.5 else -1.0
	skin = Mats.toon(Color.WHITE, {"outline": 0.013, "rim": 0.35, "shade_soft": 0.09})
	body = Node3D.new()
	add_child(body)


func _ready() -> void:
	WorldProps.cull_beyond(self, 95.0)


# ---------------------------------------------------------------- to override

## What it does this frame. `to` points at her along the ground, `dist` is how far that is.
func think(_delta: float, _ember: EmberPlayer, _to: Vector3, _dist: float) -> void:
	pass


func pose(_delta: float) -> void:
	pass


## How much of a blow it feels: 0 means the blow was turned.
func armour(_from: Node3D, dmg: int) -> int:
	return dmg


## After a blow that was felt / that was not.
func felt(_from: Node3D, _dmg: int) -> void:
	pass


func turned(_from: Node3D) -> void:
	Sfx.play("block", -9.0, 0.7)


## First frame in the world, once it knows where home is.
func settle() -> void:
	pass


# ---------------------------------------------------------------- the frame

## Whether it is still somebody to be fought. (What has been put down may lie about for a moment yet: no door waits for it.)
static func on_its_feet(e: Variant) -> bool:
	if not is_instance_valid(e) or (e as Node).is_queued_for_deletion() or e is FoeKit and (e as FoeKit).dying:
		return false
	var left: Variant = (e as Node).get("hp")
	return typeof(left) != TYPE_INT or int(left) > 0


## Holds a foe (of any kind) as it is, there in its room before she comes in, or lets it go. Those that know how
## (`dormant`) stay posed and breathing; anything else simply stands still.
static func hold(e: Variant, on: bool) -> void:
	if not is_instance_valid(e) or (e as Node).is_queued_for_deletion():
		return
	var n := e as Node
	n.set_meta("held", on)        # (no fight music for one that has not stirred)
	if "dormant" in n:
		n.set("dormant", on)
	else:
		n.set_physics_process(not on)
	if n is FoeKit and n.is_inside_tree():
		# one still waiting in its room is only drawn from the next room or so, and casts no shadow yet: a dungeon's
		# worth of them, each of a few dozen pieces, would be drawn from everywhere else too, and into every lamp's shadow
		WorldProps.cull_beyond(n, 40.0 if on else 95.0)
		_shadows(n, not on)


static func _shadows(n: Node, on: bool) -> void:
	if n is GeometryInstance3D:
		var g := n as GeometryInstance3D
		if not on:
			if not g.has_meta("cast"):
				g.set_meta("cast", g.cast_shadow)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif g.has_meta("cast"):
			g.cast_shadow = g.get_meta("cast")
			g.remove_meta("cast")
	for c in n.get_children():
		_shadows(c, on)


func who() -> EmberPlayer:
	return get_tree().get_first_node_in_group("player") as EmberPlayer


func go(next: String) -> void:
	state = next
	st = 0.0


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return      # the world holds its breath while she reads
	if _nap > 0.0:
		_nap -= delta
		return
	if home == Vector3.INF:
		_make_room()
		home = global_position
		_footing = home
		settle()
		if dormant:
			# put down a hand's breadth above its floor: it stands on it (those that hang or hover are left be)
			var under: Dictionary = floor_at(global_position, 0.2, 0.6)
			if not under.is_empty() and global_position.y - (under["position"] as Vector3).y < 0.55:
				global_position.y = (under["position"] as Vector3).y + 0.02
				reset_physics_interpolation()
	t += delta
	if dormant and not dying:
		pose(delta)
		_shine()
		return
	if dying:
		_dead_t += delta
		die_pose(minf(_dead_t / fall_time, 1.0))
		_shine()
		if _dead_t >= fall_time:
			queue_free()
		return
	var ember: EmberPlayer = who()
	if ember == null:
		return
	var to: Vector3 = ember.global_position - global_position
	if to.length() > ASLEEP_BEYOND:
		_nap = 0.4 + rng.randf() * 0.2
		return
	st += delta
	_hurt = maxf(0.0, _hurt - delta)
	_blow_t += delta
	_flash = maxf(0.0, _flash - delta)
	if global_position.y < home.y - 25.0:
		global_position = home
		velocity = Vector3.ZERO
		go("idle")
		reset_physics_interpolation()
	to.y = 0.0
	think(delta, ember, to, to.length())
	pose(delta)
	_shine()


## Put down inside something (a rock that grew where nobody looked): it begins beside it instead.
func _make_room() -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball_shape(0.42)
	q.collision_mask = 1
	var skip: Array[RID] = [get_rid()]
	if who() != null:
		skip.append(who().get_rid())
	q.exclude = skip
	for ring_ in 7:
		for i in (1 if ring_ == 0 else 8):
			var p: Vector3 = global_position + Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0)) * ring_ * 0.8
			if ring_ > 0:
				var under: Dictionary = floor_at(p, 1.6, 2.0)
				if under.is_empty():
					continue
				p = under["position"]
			var full := false
			for h: float in [0.75, 1.4]:
				q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, h, 0))
				for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 4):
					full = full or not hit["collider"] is CharacterBody3D
			if not full:
				if ring_ > 0:
					global_position = p + Vector3(0, 0.05, 0)
					reset_physics_interpolation()
				return


func _shine() -> void:
	var c: Color = Color(0.9, 0.75, 0.6) if _flash > 0.0 else glow
	if c != _lit:
		_lit = c
		skin.set_shader_parameter("emission", c)


## Whether she is worth its trouble: near enough, on about its level, and not too far from its home.
## Once it is after her it holds on somewhat longer than it took to notice her.
func wants(ember: EmberPlayer, dist: float, already: bool = false) -> bool:
	var off: Vector3 = ember.global_position - home
	return dist < notice * (1.5 if already else 1.0) and absf(off.y) < 5.0 and Vector2(off.x, off.z).length() < leash


# ---------------------------------------------------------------- getting about

func turn(to: Vector3, rate: float, delta: float) -> void:
	if to.length() > 0.05:
		rotation.y = rotate_toward(rotation.y, atan2(to.x, to.z), rate * delta)


## The floor under a point (within a step up and a small drop down), or {} if there is none.
func floor_at(p: Vector3, up: float = 1.2, down: float = 1.6) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, up, 0), p - Vector3(0, down, 0), 1)
	var skip: Array[RID] = [get_rid()]
	var ember: EmberPlayer = who()
	if ember:
		skip.append(ember.get_rid())
	var hit: Dictionary = {}
	for i in 5:
		q.exclude = skip
		hit = get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty() or not (hit["collider"] is CharacterBody3D or (hit["collider"] as Node).has_meta("loose")):
			return hit
		skip.append((hit["collider"] as CollisionObject3D).get_rid())      # a fellow foe's back is not a floor
	return {}


## Whether it could stand there: floor within a step, and not deep water.
func safe(p: Vector3) -> bool:
	var hit: Dictionary = floor_at(p)
	if hit.is_empty():
		return false
	var at: Vector3 = hit["position"]
	if absf(at.y - global_position.y) > 0.9:
		return false
	var ember: EmberPlayer = who()
	return ember == null or ember.water_here(at) < at.y + 0.45


func _clear(dir: Vector3) -> bool:
	if not safe(global_position + dir * 0.9):
		return false
	var a: Vector3 = global_position + Vector3(0, 0.55, 0)
	var q := PhysicsRayQueryParameters3D.create(a, a + dir * 1.3, 5)
	var skip: Array[RID] = [get_rid()]
	var ember: EmberPlayer = who()
	if ember:
		skip.append(ember.get_rid())
	q.exclude = skip
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit["normal"] as Vector3).y > 0.55


## Walks that way, or as near to that way as it can without walking into a wall, off a ledge or into deep
## water. False when there is nowhere to go (it stops).
func walk(dir: Vector3, speed: float, delta: float, accel: float = 16.0) -> bool:
	dir.y = 0.0
	var want := Vector3.ZERO
	if dir.length() > 0.01 and speed > 0.0:
		dir = dir.normalized()
		_way_t -= delta
		if _way_t <= 0.0 or _way == Vector3.ZERO or not safe(global_position + _way * 0.7):
			_way_t = 0.18
			_way = Vector3.ZERO
			for a: float in [0.0, 0.6 * _side, -0.6 * _side, 1.25 * _side, -1.25 * _side]:
				var d: Vector3 = dir.rotated(Vector3.UP, a)
				if _clear(d):
					_way = d
					if a != 0.0:
						_side = signf(a)
					break
		want = _way * speed
	velocity.x = move_toward(velocity.x, want.x, accel * delta)
	velocity.z = move_toward(velocity.z, want.z, accel * delta)
	return want != Vector3.ZERO


func stand(delta: float, accel: float = 20.0) -> void:
	walk(Vector3.ZERO, 0.0, delta, accel)


func fall(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 20.0 * delta
		# crowded off an edge, not knocked off it: it catches hold and scrambles back up
		var drop_: float = _footing.y - global_position.y
		if _blow_t > 1.2 and velocity.y < -2.0 and drop_ > 0.3 and drop_ < 1.5 and floor_at(global_position, 0.0, 1.6).is_empty():
			var up_to: Vector3 = _footing - global_position
			up_to.y = 0.0
			velocity = up_to.normalized() * 3.0 + Vector3(0, sqrt(40.0 * (drop_ + 0.45)), 0)
	elif velocity.y <= 0.0:
		velocity.y = -0.5
		# whatever speed it had, it stops at a brink (only a blow can send it over)
		var on := Vector3(velocity.x, 0, velocity.z)
		if on.length() > 0.2 and _hurt <= 0.0 and not safe(global_position + on.normalized() * (0.45 + on.length() * delta)):
			velocity.x = 0.0
			velocity.z = 0.0
			_way_t = 0.0
		# jostled out over the edge by its fellows, with only its rim still on the floor: it steps back in
		if _hurt <= 0.0 and floor_at(global_position, 0.6, 1.0).is_empty():
			var back: Vector3 = home - global_position
			back.y = 0.0
			velocity = back.normalized() * 2.5 + Vector3(0, -0.5, 0)
		elif _hurt <= 0.0:
			_footing = global_position
	move_and_slide()
	# never come to rest on her head, or on a fellow's back: slide off
	for i in get_slide_collision_count():
		var c: KinematicCollision3D = get_slide_collision(i)
		if c.get_normal().y > 0.35 and c.get_collider() is CharacterBody3D:
			var off: Vector3 = global_position - (c.get_collider() as Node3D).global_position
			off.y = 0.0
			if off.length() < 0.05:
				off = Vector3(_side, 0, 0.3)
			if not safe(global_position + off.normalized() * 1.2):
				off = home - global_position       # the near side is a drop
				off.y = 0.0
			velocity = off.normalized() * 3.5 + Vector3(0, 2.0, 0)


## True once it is back where it started.
func walk_home(speed: float, delta: float) -> bool:
	var back: Vector3 = home - global_position
	back.y = 0.0
	if back.length() < 0.7:
		stand(delta)
		return true
	if not walk(back, speed, delta) and st > 6.0:
		home = global_position       # cannot get back: this will do
	turn(back, 5.0, delta)
	return false


# ---------------------------------------------------------------- blows given and taken

## Strikes her. "hit", "blocked" (the shield caught it) or "" (she could not be touched just then).
func strike(ember: EmberPlayer, from: Vector3, amount: int = -1) -> String:
	return land_blow(ember, from, damage if amount < 0 else amount)


static func land_blow(ember: EmberPlayer, from: Vector3, amount: int) -> String:
	if ember.untouchable():
		return ""
	var caught: Array[bool] = [false]
	var on_shield := func() -> void: caught[0] = true
	ember.blocked.connect(on_shield)
	ember.hurt(amount, from)
	ember.blocked.disconnect(on_shield)
	return "blocked" if caught[0] else "hit"


## Moves her along with a wind or a current: over the ground, and never through a wall.
static func carry(ember: EmberPlayer, step: Vector3) -> void:
	# (tried a hand's breadth up, or the floor she stands on would count as the thing in the way)
	if not ember.test_move(ember.global_transform.translated(Vector3(0, 0.09, 0)), step):
		ember.global_position += step


func in_front(to: Vector3, cos_limit: float) -> bool:
	return to.length() < 0.05 or global_basis.z.dot(to.normalized()) > cos_limit


func take_hit(from: Node3D, dmg: int) -> void:
	if dying or _hurt > 0.0:
		return
	if dormant and from != null and absf(from.global_position.y - global_position.y) > 3.0:
		return          # a stray bolt from another floor: it sleeps on, unharmed, until she comes into its room
	dormant = false
	var d: int = armour(from, dmg)
	if d <= 0:
		_hurt = 0.2
		turned(from)
		return
	hp -= d * (EmberPlayer.keen if from is EmberPlayer else 1)
	last_blow = from
	_hurt = 0.28
	_blow_t = 0.0
	_flash = 0.14
	felt(from, d)
	if hp <= 0:
		die()


func shove(from: Node3D, speed: float, up: float = 2.5) -> void:
	var away: Vector3 = global_position - from.global_position
	away.y = 0.0
	if away.length() < 0.05:
		away = -global_basis.z
	velocity = away.normalized() * speed + Vector3(0, up, 0)


func die() -> void:
	dying = true
	_dead_t = 0.0
	remove_from_group("enemy")
	remove_from_group("flare_target")
	collision_layer = 0
	drop(global_position)
	if death == "" and not self is FoeElite:
		death = "crumple"
	if death == "":
		puff(global_position + Vector3(0, 0.6, 0), Color(0.55, 0.52, 0.52), 22, 1.8)
		Sfx.play("rustle", -5.0, 0.6)
	died.emit()
	if death != "":
		skin.set_shader_parameter("emission", glow)
		FoeDeath.fall(self, last_blow if is_instance_valid(last_blow) else null, death)


## k runs 0 to 1. By default: a last hop, then it falls in on itself as a heap of ash.
func die_pose(k: float) -> void:
	var fold: float = smoothstep(0.25, 1.0, k)
	body.scale = Vector3(1.0 + fold * 0.35, maxf(0.03, 1.0 - fold), 1.0 + fold * 0.35)
	body.position.y = sin(minf(k / 0.3, 1.0) * PI) * 0.25
	body.rotation.y += 0.12 * (1.0 - k)


func drop(at: Vector3) -> void:
	var hit: Dictionary = floor_at(at, 1.0, 12.0)
	var ember: EmberPlayer = who()
	if not hit.is_empty() and (ember == null or ember.water_here(at) < (hit["position"] as Vector3).y + 0.6):
		at = hit["position"]
	elif ember:
		at = FoeDeath.floor_under(ember, null)        # nothing is lost to the bottom of a lake, or of a pit
	else:
		at.y = home.y
	var n: int = rng.randi_range(stones.x, stones.y)
	for i in n:
		var s := Sunstone.new()
		s.value = 5 if (i == 0 and rng.randf() < five_chance) else 1
		get_parent().add_child(s)
		s.global_position = FoeDeath.beside(self, at, 0.7)
	if rng.randf() < heart_chance:
		var h := HeartPickup.new()
		get_parent().add_child(h)
		h.global_position = at


# ---------------------------------------------------------------- effects

static func _soft_dot() -> StandardMaterial3D:
	if _puff_mat == null:
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 1))
		ramp.add_point(0.5, Color(1, 1, 1, 0.7))
		ramp.set_color(2, Color(1, 1, 1, 0))
		var tex := GradientTexture2D.new()
		tex.gradient = ramp
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 32
		tex.height = 32
		_puff_mat = StandardMaterial3D.new()
		_puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_puff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_puff_mat.vertex_color_use_as_albedo = true
		_puff_mat.albedo_texture = tex
	return _puff_mat


static func motes(col: Color, amount: int, speed: float, size: float = 0.12, life: float = 0.7) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -1.5, 0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0, Color(col, 0.85))
	fade.set_color(1, Color(col.darkened(0.2), 0.0))
	p.color_ramp = fade
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _soft_dot()
	p.mesh = q
	p.emitting = false
	return p


func puff(at: Vector3, col: Color, amount: int = 16, speed: float = 2.0, size: float = 0.2) -> void:
	puff_in(get_parent(), at, col, amount, speed, size)


static func puff_in(where: Node, at: Vector3, col: Color, amount: int = 16, speed: float = 2.0, size: float = 0.2) -> void:
	var p: CPUParticles3D = motes(col, amount, speed, size)
	p.one_shot = true
	p.explosiveness = 0.9
	where.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.emitting = true


## A soft round mark on the ground (a shadow, or where something is about to land). Scale it to size it.
static func blot(col: Color) -> MeshInstance3D:
	if _blot_mesh == null:
		_blot_mesh = QuadMesh.new()
		_blot_mesh.size = Vector2(2, 2)
		_blot_mesh.orientation = PlaneMesh.FACE_Y
	var m: StandardMaterial3D = _soft_dot().duplicate() as StandardMaterial3D
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.vertex_color_use_as_albedo = false
	m.albedo_color = col
	var mi := MeshInstance3D.new()
	mi.mesh = _blot_mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	return mi


## Lays something flat on a floor found by floor_at().
static func lay(n: Node3D, hit: Dictionary, size: float, lift: float = 0.05) -> void:
	var up: Vector3 = hit["normal"]
	var side: Vector3 = up.cross(Vector3.FORWARD).normalized()
	n.global_transform = Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3.ONE * size), (hit["position"] as Vector3) + up * lift)


# ---------------------------------------------------------------- sculpting

static func near_to(a: float, b: float, rate: float, delta: float) -> float:
	return lerpf(a, b, 1.0 - exp(-rate * delta))


## One piece of a shape: a mesh, where it goes, and its colour (running to c2 along the piece).
static func bit(m: Mesh, pos: Vector3, scl: Vector3, rot: Vector3, c: Color, c2: Color = Color(-1, 0, 0)) -> Array:
	return [m, Transform3D(Basis.from_euler(rot) * Basis.from_scale(scl), pos), c, c if c2.r < 0.0 else c2]


## Fuses pieces into one mesh with their colours painted in: every piece a slightly different shade, and
## blotched all over, since the shader's own grain is pinned to the world and would crawl over a thing
## that moves. Made once per id.
static func shape(id: String, make: Callable, grime: float = 0.32, freq: float = 3.5) -> Mesh:
	if not _pack_read:
		_pack_read = true
		if ResourceLoader.exists(PACK):
			var pack: Resource = load(PACK)
			if pack_mark() in ["exported", pack.get_meta("mark", "")]:
				_shapes.merge(pack.get_meta("shapes", {}))
	if _shapes.has(id):
		return _shapes[id]
	var noise := FastNoiseLite.new()
	noise.seed = hash(id) % 10000
	noise.frequency = freq
	noise.fractal_octaves = 3
	var r := RandomNumberGenerator.new()
	r.seed = hash(id)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for b: Array in make.call():
		var m: Mesh = b[0]
		var xf: Transform3D = b[1]
		var nb: Basis = xf.basis.inverse().transposed()
		var flip: bool = xf.basis.determinant() < 0.0
		var shade: float = r.randf_range(0.82, 1.0)
		var c1: Color = (b[2] as Color).srgb_to_linear()
		var c2: Color = (b[3] as Color).srgb_to_linear()
		for s in m.get_surface_count():
			var arr: Array = MeshKit.arrays(m, s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var uv := PackedVector2Array()
			if arr[Mesh.ARRAY_TEX_UV] != null:
				uv = arr[Mesh.ARRAY_TEX_UV]
			var own := PackedColorArray()          # (a carved piece brings the shade of its own cuts)
			if arr[Mesh.ARRAY_COLOR] != null:
				own = arr[Mesh.ARRAY_COLOR]
			var base: int = verts.size()
			for i in v.size():
				var p: Vector3 = xf * v[i]
				verts.append(p)
				normals.append((nb * n[i]).normalized())
				var w: Vector2 = uv[i] if i < uv.size() else Vector2.ZERO
				uvs.append(w)
				var k: float = shade * (1.0 - grime * smoothstep(-0.12, 0.28, noise.get_noise_3dv(p)))
				var c: Color = c1.lerp(c2, clampf(w.y, 0.0, 1.0))
				if i < own.size():
					k *= own[i].r
				cols.append(Color(c.r * k, c.g * k, c.b * k))
			var ix := PackedInt32Array()
			if arr[Mesh.ARRAY_INDEX] != null:
				ix = arr[Mesh.ARRAY_INDEX]
			if ix.is_empty():
				for i in v.size():
					ix.append(i)
			for i in range(0, ix.size(), 3):
				idx.append(base + ix[i])
				idx.append(base + ix[i + (2 if flip else 1)])
				idx.append(base + ix[i + (1 if flip else 2)])
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_TEX_UV] = uvs
	out[Mesh.ARRAY_COLOR] = cols
	out[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	_shapes[id] = mesh
	return mesh


## What the ready-made shapes depend on.
static func pack_mark() -> String:
	var all := ""
	for f: String in PACKED:
		all += FileAccess.get_file_as_string(f)
	return "exported" if all == "" and OS.has_feature("template") else str(hash(all))


## A round lump, a little uneven.
static func lump(pos: Vector3, scl: Vector3, c: Color, c2: Color = Color(-1, 0, 0), rough: float = 0.06, seed_: int = 3, rot: Vector3 = Vector3.ZERO) -> Array:
	return bit(MeshKit.blob(seed_, rough, 1.6), pos, scl, rot, c, c2)


## A bent, slightly knuckled stick from a to b.
static func stick(a: Vector3, b: Vector3, r0: float, r1: float, c: Color, bend: Vector3 = Vector3.ZERO, segs: int = 6, c2: Color = Color(-1, 0, 0)) -> Array:
	var pts: PackedVector3Array = MeshKit.bezier(a, a.lerp(b, 0.33) + bend, a.lerp(b, 0.67) + bend, b, 7)
	var radii: Array = []
	for i in pts.size():
		var k: float = float(i) / float(pts.size() - 1)
		radii.append(lerpf(r0, r1, k) * (1.0 + 0.16 * sin(k * 17.0 + r0 * 90.0)))
	return bit(MeshKit.tube(pts, radii, segs), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c, c2)


## A flat blade from a to b (leaf, feather, fin): width across, curving by `curl`.
static func blade(a: Vector3, b: Vector3, width: float, c: Color, c2: Color, curl: Vector3 = Vector3.ZERO, across: Vector3 = Vector3.RIGHT, thick: float = 0.014, peak: float = 0.45) -> Array:
	var pts: PackedVector3Array = MeshKit.bezier(a, a.lerp(b, 0.33) + curl, a.lerp(b, 0.7) + curl, b, 7)
	return bit(MeshKit.tube(pts, MeshKit.taper(pts.size(), Vector2(width * 0.35, thick), Vector2(width, thick), peak), 6, across), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c, c2)


## A woven bowl of twigs: `r` across the brim, `h` high, open at the top, with ends sticking out.
static func woven(r: float, h: float, turns: int, seed_: int, c: Color, c2: Color, thick: float = 0.04) -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var out: Array = []
	for i in turns:
		var k: float = float(i) / float(turns - 1)
		var rr: float = r * (0.45 + 0.55 * sin(k * PI * 0.5)) * g.randf_range(0.94, 1.07)
		var y: float = h * k
		var pts := PackedVector3Array()
		var radii: Array = []
		var a0: float = g.randf() * TAU
		var arc: float = g.randf_range(0.6, 0.95) * TAU
		var tilt: float = g.randf_range(-0.13, 0.13)
		var ph: float = g.randf() * TAU
		for j in 19:
			var a: float = a0 + arc * j / 18.0
			var q: float = rr * (1.0 + 0.05 * sin(a * 3.0 + ph))
			pts.append(Vector3(sin(a) * q, y + sin(a + ph) * r * tilt + 0.02 * sin(a * 5.0 + ph), cos(a) * q))
			radii.append(thick * g.randf_range(0.7, 1.25) * (0.35 if j == 0 or j == 18 else 1.0))
		out.append(bit(MeshKit.tube(pts, radii, 5, Vector3.UP), Vector3.ZERO, Vector3.ONE, Vector3.ZERO, c.lerp(c2, g.randf())))
	for i in turns + turns / 2:
		var a: float = g.randf() * TAU
		var y: float = h * g.randf_range(0.15, 1.0)
		var from := Vector3(sin(a) * r * 0.75, y, cos(a) * r * 0.75)
		var way := Vector3(sin(a + g.randf_range(-1.1, 1.1)), g.randf_range(-0.2, 0.55), cos(a + g.randf_range(-1.1, 1.1)))
		out.append(stick(from, from + way * r * g.randf_range(0.25, 0.65), thick * g.randf_range(0.45, 0.8), thick * 0.2, c.lerp(c2, g.randf()), Vector3(g.randf_range(-0.05, 0.05), 0.04, g.randf_range(-0.05, 0.05)), 5))
	return out


static func part(parent: Node3D, m: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return WorldProps.part(parent, m, mat, pos, scl, rot)


static func pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func collider(sh: Shape3D, pos: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	cs.shape = sh
	cs.position = pos
	add_child(cs)
	return cs


static func ball_shape(r: float) -> SphereShape3D:
	var s := SphereShape3D.new()
	s.radius = r
	return s


static func capsule_shape(r: float, h: float) -> CapsuleShape3D:
	var s := CapsuleShape3D.new()
	s.radius = r
	s.height = h
	return s
