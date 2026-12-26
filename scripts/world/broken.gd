class_name Broken
extends Node3D
## Something that was whole once: a bridge, a stair, a bell, a letter. Ember can rekindle it - it flies together
## out of its own ashes and is what it was. She can hold only one such thing at a time: mending a second lets
## the first fall apart again. (`keeps` = true: this one stays mended by itself and does not count.)
##
## To build one:  var b := Broken.new("moat_bridge")
##   put meshes (MeshInstance3D, direct children) and CollisionShape3Ds of the whole thing into b.whole,
##   and those of what is left of it into b.ruin; then add b to the world. `mended(on)` tells you when it changes.
##   b.centre is where she must look (local), b.reach how far off she may stand.
##   b.set_whole(true) puts it together at once and silently (restoring a save).

signal mended(on: bool)

const TIME := 0.9

static var held: Broken = null       # the one she is holding whole

var id: String
var keeps := false
var whole := StaticBody3D.new()
var ruin := StaticBody3D.new()
var centre := Vector3(0, 1.0, 0)
var reach := 10.0
var on := false
var busy := false
var enabled := true
var refuse := ""                     # if set, she is told this instead (a thing that must not be mended yet)
var _parts: Array = []               # [mesh instance, its place in the whole, where it lies fallen]
var _ghost := 0.0
var _ghost_want := 0.0
var _ghosts: Array[MeshInstance3D] = []
var _tween: Tween

static var _ghost_mat: ShaderMaterial


func _init(p_id: String = "", p_keeps: bool = false) -> void:
	id = p_id
	keeps = p_keeps
	add_to_group("broken")
	add_child(ruin)
	add_child(whole)
	whole.collision_layer = 0
	whole.set_meta("nobake", true)
	ruin.set_meta("nobake", true)


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	if _ghost_mat == null:
		_ghost_mat = ShaderMaterial.new()
		_ghost_mat.shader = load("res://shaders/rekindle_ghost.gdshader")
	for c in whole.get_children():
		if not c is MeshInstance3D:
			continue
		var mi := c as MeshInstance3D
		var home: Transform3D = mi.transform
		var down := Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3.ONE * 0.25), home.origin * Vector3(0.75, 0.0, 0.75) + Vector3(rng.randf_range(-0.8, 0.8), 0.1, rng.randf_range(-0.8, 0.8)))
		_parts.append([mi, home, down])
		var g := MeshInstance3D.new()
		g.mesh = mi.mesh
		g.transform = home
		g.material_override = _ghost_mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.visible = false
		add_child(g)
		_ghosts.append(g)
	_place(1.0 if on else 0.0)
	_settle()


func _exit_tree() -> void:
	if held == self:
		held = null


## Together (k = 1) or in pieces (k = 0). Pieces from low down go first, as if it were being built.
func _place(k: float) -> void:
	var n: int = maxi(1, _parts.size())
	for i in _parts.size():
		var e: Array = _parts[i]
		var late: float = 0.45 * i / n
		var f: float = smoothstep(0.0, 1.0, clampf((k - late) / 0.55, 0.0, 1.0))
		var a: Transform3D = e[2]
		var b: Transform3D = e[1]
		var mi: MeshInstance3D = e[0]
		var arc := Vector3(0, sin(f * PI) * 0.9, 0)
		mi.visible = k > 0.0 and f > 0.02
		mi.transform = Transform3D(a.basis.orthonormalized().slerp(b.basis.orthonormalized(), f).scaled_local(a.basis.get_scale().lerp(b.basis.get_scale(), f)), a.origin.lerp(b.origin, f) + arc) if f < 1.0 else b


func _settle() -> void:
	whole.collision_layer = 1 if on else 0
	ruin.collision_layer = 0 if on else 1
	ruin.visible = not on


func set_whole(v: bool) -> void:
	if _tween:
		_tween.kill()
	busy = false
	on = v
	if is_inside_tree():
		_place(1.0 if on else 0.0)
	_settle()
	if v and not keeps:
		if held != null and held != self and is_instance_valid(held):
			held.crumble()
		held = self


## Could she mend it from here, now?
func in_reach(from: Vector3) -> bool:
	return enabled and not busy and is_visible_in_tree() and from.distance_to(to_global(centre)) < reach


func mend() -> void:
	if on or busy:
		return
	if refuse != "":
		GameState.show_message(refuse)
		return
	if not keeps:
		if held != null and held != self and is_instance_valid(held):
			held.crumble()
		held = self
	busy = true
	on = true
	_fx(true)
	Sfx.play("flame", -5.0, 1.25)
	Sfx.play("stone", -9.0, 1.4)
	_tween = create_tween()
	_tween.tween_method(_place, 0.02, 1.0, TIME)
	# it can bear weight a little before the last piece is home
	_tween.parallel().tween_callback(func() -> void:
		_settle()
		_step_clear()).set_delay(TIME * 0.7)
	_tween.tween_callback(func() -> void:
		busy = false
		Sfx.play("block", -9.0, 0.8)
		mended.emit(true))


## If it has come together round her, she is set down beside it (or on top of it), never walled up in it.
func _step_clear() -> void:
	await get_tree().physics_frame
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or not on or ember.is_mounted():
		return
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.24
	cap.height = 1.4
	q.shape = cap
	q.exclude = [ember.get_rid()]
	var space := get_world_3d().direct_space_state
	var from: Vector3 = ember.global_position
	var mine := func(p: Vector3) -> bool:
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.82, 0))
		q.collision_mask = 1
		return space.intersect_shape(q, 8).any(func(h: Dictionary) -> bool: return h["collider"] == whole)
	if not mine.call(from):
		return
	for r: float in [0.5, 0.8, 1.2, 1.7, 2.3]:
		for lift: float in [0.0, 0.7]:
			for k in 12:
				var p: Vector3 = from + Vector3(cos(k * TAU / 12.0) * r, lift, sin(k * TAU / 12.0) * r)
				q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.82, 0))
				q.collision_mask = 5
				if not space.intersect_shape(q, 1).is_empty():
					continue
				# not through a wall, and not over a drop
				var way := PhysicsRayQueryParameters3D.create(from + Vector3(0, 1.0, 0), p + Vector3(0, 1.0, 0), 5)
				way.exclude = [ember.get_rid(), whole.get_rid()]
				var under := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p - Vector3(0, 1.4, 0), 5)
				under.exclude = [ember.get_rid()]
				if space.intersect_ray(way).is_empty() and not space.intersect_ray(under).is_empty():
					ember.global_position = p + Vector3(0, 0.03, 0)
					ember.velocity = Vector3.ZERO
					return


func crumble() -> void:
	if not on:
		return
	if _tween:
		_tween.kill()
	on = false
	busy = true
	if held == self:
		held = null
	_settle()
	_fx(false)
	Sfx.play("shatter", -6.0, 0.7)
	_tween = create_tween()
	_tween.tween_method(_place, 1.0, 0.0, TIME * 0.6)
	_tween.tween_callback(func() -> void: busy = false)
	mended.emit(false)


## The shape of what it was, faint, while she looks at it and could mend it. Asked for every frame she does.
func show_ghost() -> void:
	_ghost_want = 1.0


func _process(delta: float) -> void:
	var want: float = _ghost_want if not on and not busy else 0.0
	_ghost_want = 0.0
	if _ghost == want:
		return
	_ghost = move_toward(_ghost, want, delta * 4.0)
	for g in _ghosts:
		g.visible = _ghost > 0.01
		g.set_instance_shader_parameter("strength", _ghost)


func _fx(up: bool) -> void:
	var p: CPUParticles3D = FoeKit.motes(Color(1.0, 0.55, 0.18) if up else Color(0.46, 0.44, 0.44), 46, 2.6 if up else 1.4, 0.16, 1.1)
	p.position = centre
	p.one_shot = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.4
	add_child(p)
	p.restart()
	get_tree().create_timer(2.5).timeout.connect(p.queue_free)
	if up:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.58, 0.22)
		l.light_energy = 6.0
		l.omni_range = 9.0
		l.position = centre
		add_child(l)
		var tw := create_tween()
		tw.tween_property(l, "light_energy", 0.0, 1.3)
		tw.tween_callback(l.queue_free)
