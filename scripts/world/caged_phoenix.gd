class_name CagedPhoenix
extends StaticBody3D
## A true phoenix trapped in a cinder-forged cage. Two or three good blows break it: the blade, the leap with the blade, or
## fire. Every one of them shakes it and bends its bars; the last one bursts it, and what is left of it goes to ash. Then
## the bird stretches its wings and is off. An ember shard is left lying where it sat, and Flick says thank you.

const THANKS: Array[String] = [
	"Flick: \"You saved my friend! That's Bramble. Thank you, thank you, thank you!\"",
	"Flick: \"That's another one of my friends! They'll be so happy at the Roost. Thanks, Ember!\"",
	"Flick: \"Thanks for saving my friends, Ember. You always help us.\"",
	"Flick: \"That's four of my friends now! You're really good at this. I hope we find the rest.\"",
]

const ALL_FREE := "Flick: \"Ember, that was the last cage! They're all free now! Let's go home to Hearthvale. I bet everybody is there already!\""

const STRENGTH := 3            # what it takes: a swing is one, a leap or a burst of fire two
const BARS := 10
const LIFTS := 1.75            # seconds after the last blow until the bird leaves the ground
const THANKS_WAIT := 2.9       # it is well away before anybody says anything about it

static var _iron: ShaderMaterial
static var _mark: ImageTexture
static var _bits: Array = []           # what flies when it bursts (see CageWreck), the same for every cage

var id: String
var hp := STRENGTH
var _cage: Node3D                      # everything that is iron
var _bars: Array[MeshInstance3D] = []
var _dents: Array[Vector2] = []        # how far each bar is bent: in (or out), and aside
var _door: Node3D
var _bird: PhoenixModel
var _inter: Interactable
var _shape: CollisionShape3D
var _t := 0.0
var _far := false
var _look := 0.0
var _wait := 0.0                       # no two blows in the same instant (a bolt is also a burst where it lands)
var _shake := 0.0
var _shake_way := Vector3.ZERO
var _fright := 0.0
var _out := -1.0                       # seconds since it was freed, or < 0
var _thanked := true
var _journey: Dictionary
var _from_y := 0.0
var _hop_to := Vector3.ZERO
var _away := Vector3.ZERO
var _roofed := false


func _init(p_id: String) -> void:
	id = p_id
	if GameState.flags.get("freed_" + id, false):
		if GameState.flags.get("left_" + id, false):
			_leave_shard()           # she never picked it up
		return
	add_to_group("flare_target")
	if _iron == null:
		_iron = Mats.toon(Color(0.23, 0.20, 0.21), {"color2": Color(0.36, 0.27, 0.25), "gradient": 0.8, "outline": 0.008, "spec": 0.7, "emission": Color(0.12, 0.03, 0.0), "rim": 0.5, "rim_color": Color(1.0, 0.55, 0.25)})
	_cage = Node3D.new()
	add_child(_cage)
	_put(_cage, _foot_mesh())
	_put(_cage, _hoops_mesh())
	for k in BARS:
		var bar := _put(_cage, bar_mesh(Vector2.ZERO))
		bar.rotation.y = _bar_yaw(k)
		_bars.append(bar)
		_dents.append(Vector2.ZERO)
	_door = Node3D.new()
	_cage.add_child(_door)
	_put(_door, _door_mesh())
	_bird = PhoenixModel.new()
	_bird.scale = Vector3.ONE * 0.9
	_bird.position.y = 0.12
	add_child(_bird)
	_shape = CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.75
	cyl.height = 1.5
	_shape.shape = cyl
	_shape.position.y = 0.75
	add_child(_shape)
	# by hand there is nothing to be done about it
	_inter = Interactable.new("Look at the cage", 2.6, func() -> void:
		GameState.show_message("The bars are too strong to bend with your hands."))
	_inter.position.y = 0.9
	_inter.enabled = not _armed()
	add_child(_inter)


static func _armed() -> bool:
	return GameState.has_item("emberblade") or GameState.has_item("wand")


static func _put(to: Node3D, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _iron
	to.add_child(mi)
	return mi


# ---------------------------------------------------------------- the iron

## (the bars leave a gap at the front, where the door is)
static func _bar_yaw(k: int) -> float:
	return 0.36 + (TAU - 0.72) * k / (BARS - 1)


## Where a bar's middle runs: `t` from its foot to the crown, bent by `dent` about the height of a blow.
static func _bar_at(t: float, dent: Vector2 = Vector2.ZERO) -> Vector3:
	var a: Vector3 = Vector3(0, 0.08, 0.66).lerp(Vector3(0, 0.62, 0.74), t)
	var b: Vector3 = Vector3(0, 0.62, 0.74).lerp(Vector3(0, 1.30, 0.62), t)
	var c: Vector3 = Vector3(0, 1.30, 0.62).lerp(Vector3(0, 1.50, 0.03), t)
	var p: Vector3 = a.lerp(b, t).lerp(b.lerp(c, t), t)
	var g: float = exp(-pow((t - 0.42) / 0.17, 2.0))
	return p + Vector3(dent.y * g, 0, dent.x * g)


static func bar_mesh(dent: Vector2) -> Mesh:
	var make := func() -> Mesh:
		var pts := PackedVector3Array()
		var radii: Array = []
		for i in 15:
			var t: float = i / 14.0
			pts.append(_bar_at(t, dent))
			radii.append(0.030 - 0.008 * t + (0.012 if i == 0 else 0.0) + 0.003 * sin(i * 2.4))
		return MeshKit.tube(pts, radii, 7)
	return WorldProps.mesh("cage_bar", make) if dent == Vector2.ZERO else make.call()


static func _merge(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in parts:
		st.append_from(e[0], 0, e[1] if e.size() > 1 else Transform3D.IDENTITY)
	return st.commit()


static func _foot_mesh() -> Mesh:
	return WorldProps.mesh("cage_foot", func() -> Mesh:
		var parts: Array = [[MeshKit.column([[-0.35, 0.60, 0.60], [0.0, 0.76, 0.76], [0.05, 0.79, 0.79], [0.10, 0.75, 0.75], [0.11, 0.62, 0.62], [0.085, 0.58, 0.58]], 28)]]
		for k in 14:
			var a: float = TAU * (k + 0.5) / 14.0
			parts.append([MeshKit.blob(5, 0.12, 1.5), Transform3D(Basis.from_scale(Vector3(0.034, 0.024, 0.034)), Vector3(sin(a) * 0.70, 0.105, cos(a) * 0.70))])
		return _merge(parts))


static func _hoops_mesh() -> Mesh:
	return WorldProps.mesh("cage_hoops", func() -> Mesh:
		var parts: Array = []
		for t: float in [0.36, 0.74]:
			var p: Vector3 = _bar_at(t)
			parts.append([MeshKit.ring(p.z + 0.012, p.z + 0.012, Vector2(0.020, 0.032), 36, 7), Transform3D(Basis.IDENTITY, Vector3(0, p.y, 0))])
			for k in BARS:
				var yaw: float = _bar_yaw(k)
				parts.append([MeshKit.blob(5, 0.12, 1.5), Transform3D(Basis.from_scale(Vector3(0.046, 0.046, 0.046)), Vector3(sin(yaw) * (p.z + 0.012), p.y, cos(yaw) * (p.z + 0.012)))])
		# the crown, and the ring it was carried by
		parts.append([MeshKit.column([[1.44, 0.05, 0.05], [1.47, 0.15, 0.15], [1.51, 0.13, 0.13], [1.55, 0.055, 0.055], [1.60, 0.065, 0.065], [1.63, 0.03, 0.03]], 14)])
		parts.append([MeshKit.ring(0.105, 0.105, Vector2(0.020, 0.020), 20, 7), Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.BACK, 0.3), Vector3(0, 1.72, 0))])
		return _merge(parts))


static func _door_mesh() -> Mesh:
	return WorldProps.mesh("cage_door", func() -> Mesh:
		var parts: Array = []
		for sx: float in [-1.0, 0.0, 1.0]:
			var pts := PackedVector3Array()
			for i in 9:
				var p: Vector3 = _bar_at(0.05 + 0.67 * i / 8.0)
				pts.append(Vector3(sx * 0.135, p.y, sqrt(maxf(0.01, p.z * p.z - sx * sx * 0.018)) + 0.022))
			parts.append([MeshKit.tube(pts, [0.021, 0.021, 0.021, 0.021, 0.021, 0.021, 0.021, 0.021, 0.021], 6)])
		for t: float in [0.06, 0.40, 0.71]:
			var q: Vector3 = _bar_at(t)
			parts.append([MeshKit.tube(PackedVector3Array([Vector3(-0.19, q.y, q.z), Vector3(-0.07, q.y, q.z + 0.022), Vector3(0.07, q.y, q.z + 0.022), Vector3(0.19, q.y, q.z)]), [Vector2(0.034, 0.017), Vector2(0.034, 0.017), Vector2(0.034, 0.017), Vector2(0.034, 0.017)], 8, Vector3.UP)])
		# the lock
		parts.append([MeshKit.round_box(Vector3(0.17, 0.19, 0.08), 0.03, 0.01, 3), Transform3D(Basis.IDENTITY, Vector3(0.10, 0.50, 0.80))])
		parts.append([MeshKit.ring(0.055, 0.075, Vector2(0.015, 0.015), 16, 6), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.10, 0.62, 0.79))])
		return _merge(parts))


## Everything it breaks into: [mesh about its own middle, where that is, long side, flat side, half its thickness, basis].
static func _pieces() -> Array:
	if not _bits.is_empty():
		return _bits
	for k in BARS:
		var cuts: Array = [0.02, 0.40 + 0.05 * sin(k * 2.1), 0.99] if k % 3 == 0 else [0.02, 0.27 + 0.05 * sin(k * 1.7), 0.60 + 0.06 * cos(k * 2.9), 0.99]
		for c in cuts.size() - 1:
			var pts := PackedVector3Array()
			var mid := Vector3.ZERO
			for i in 6:
				var t: float = lerpf(cuts[c], cuts[c + 1], i / 5.0)
				# (torn ends curl)
				var p: Vector3 = _bar_at(t, Vector2(-0.10 + 0.05 * (k % 4), 0.07 * sin(k * 1.3)))
				pts.append(p)
				mid += p / 6.0
			for i in 6:
				pts[i] -= mid
			var turn := Basis(Vector3.UP, _bar_yaw(k))
			_bits.append([MeshKit.tube(pts, [0.014, 0.030, 0.028, 0.027, 0.028, 0.012], 6), turn * mid, (pts[5] - pts[0]).normalized(), Vector3.ZERO, 0.028, turn])
	for h: Array in [[0.36, 5, 0.020], [0.74, 4, 0.020], [-1.0, 7, 0.050]]:
		var r: float = 0.74 if float(h[0]) < 0.0 else _bar_at(h[0]).z
		var y: float = 0.05 if float(h[0]) < 0.0 else _bar_at(h[0]).y
		for k in int(h[1]):
			var a0: float = TAU * k / float(h[1]) + 0.2
			var a1: float = a0 + TAU / float(h[1]) - 0.06
			var arc := PackedVector3Array()
			var am: float = (a0 + a1) * 0.5
			var mid2 := Vector3(sin(am) * r * 0.93, 0, cos(am) * r * 0.93)
			for i in 7:
				var a: float = lerpf(a0, a1, i / 6.0)
				arc.append(Vector3(sin(a) * r, 0.015 * sin(i * 2.0), cos(a) * r) - mid2)
			var th: float = h[2]
			_bits.append([MeshKit.tube(arc, [th * 0.5, th, th, th, th, th, th * 0.4], 7, Vector3.UP), mid2 + Vector3(0, y, 0), Vector3.ZERO, Vector3.UP, th, Basis.IDENTITY])
	# the crown with its ring, and the door, whole
	for e: Array in [[_merge([[MeshKit.column([[-0.05, 0.05, 0.05], [-0.02, 0.15, 0.15], [0.02, 0.13, 0.13], [0.06, 0.055, 0.055], [0.11, 0.065, 0.065], [0.14, 0.03, 0.03]], 14)], [MeshKit.ring(0.105, 0.105, Vector2(0.020, 0.020), 20, 7), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.23, 0))]]), Vector3(0, 1.49, 0), Vector3.UP, Vector3.ZERO, 0.05]]:
		_bits.append(e + [Basis.IDENTITY])
	var d: Mesh = _door_mesh()
	var c2: Vector3 = d.get_aabb().get_center()
	_bits.append([_merge([[d, Transform3D(Basis.IDENTITY, -c2)]]), c2, Vector3.ZERO, Vector3.BACK, 0.05, Basis.IDENTITY])
	return _bits


# ---------------------------------------------------------------- blows

func take_hit(from: Node3D, dmg: int) -> void:
	var at: Vector3 = from.global_position if from != null and is_instance_valid(from) else global_position + global_basis.z
	_blow(at, dmg)


## Fire: a bolt that strikes close by, or a burst let go beside it.
func on_flare(at: Vector3) -> void:
	if at.distance_to(global_position + Vector3(0, 0.7, 0)) < 3.0:
		_blow(at, 2)


func _blow(at: Vector3, dmg: int) -> void:
	if hp <= 0 or _wait > 0.0 or _barred(at):
		return
	hp -= dmg
	_wait = 0.22
	var side: Vector3 = at - global_position
	side.y = 0.0
	side = side.normalized() if side.length() > 0.05 else global_basis.z
	_sparks(global_position + side * 0.72 + Vector3(0, 0.75, 0))
	if hp <= 0:
		_free(at)
		return
	Sfx.play("block", -3.0, randf_range(0.66, 0.74))
	Sfx.play("stone", -12.0, 2.4)
	Sfx.play("cluck", -9.0, randf_range(1.2, 1.4))
	GameState.rumble(0.25, 0.15, 0.1)
	_shake = 1.0
	_shake_way = global_basis.inverse() * -side
	_fright = 1.1
	# the bars on that side give way, the nearest most
	var yaw: float = atan2(-_shake_way.x, -_shake_way.z)
	for k in BARS:
		var off: float = absf(angle_difference(_bar_yaw(k), yaw))
		if off < 1.25:
			var deep: float = (1.0 - off / 1.25) * (0.15 + 0.05 * dmg)
			_dents[k] += Vector2(-deep * randf_range(0.7, 1.15), randf_range(-0.09, 0.09) * (1.2 - off))
			_bars[k].mesh = bar_mesh(_dents[k])
	if absf(angle_difference(0.0, yaw)) < 1.0:
		_door.rotation = Vector3(-0.05, 0.10, 0.07)
		_door.position = Vector3(-0.04, 0.0, 0.0)


## Iron bars between her and it keep a blow (and fire) off: those cages want her on the inside.
func _barred(at: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var who: Node3D = get_tree().get_first_node_in_group("player")
	var from: Vector3 = who.global_position if who != null and who.global_position.distance_to(at) > 0.5 and who.global_position.distance_to(global_position) < 30.0 else at
	var q := PhysicsRayQueryParameters3D.create(Vector3(from.x, maxf(from.y, global_position.y) + 0.9, from.z), global_position + Vector3(0, 0.9, 0), 4)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _sparks(at: Vector3) -> void:
	FoeKit.puff_in(get_parent(), at, Color(1.0, 0.60, 0.12), 40, 6.0, 0.06)
	FoeKit.puff_in(get_parent(), at, Color(0.75, 0.42, 0.28), 6, 1.2, 0.20)


## The last blow. The iron is gone from underfoot at once; the bird takes a moment; then the shard, and the thanks.
func _free(at: Vector3 = Vector3.INF) -> void:
	if _out >= 0.0:
		return
	hp = 0
	_out = 0.0
	_thanked = false
	_journey = GameState.flags
	_inter.enabled = false
	collision_layer = 0
	_shape.queue_free()
	_shape = null
	remove_from_group("flare_target")
	var from: Vector3 = at if at != Vector3.INF else global_position + global_basis.z
	Sfx.play("block", -2.0, 0.5)
	Sfx.play("shatter", -5.0, 0.55)
	Sfx.play("stone", -7.0, 1.7)
	GameState.rumble(0.5, 0.4, 0.18)
	_sparks(global_position + Vector3(0, 0.8, 0))
	CageWreck.burst(self, global_transform, _pieces(), _iron, from)
	_cage.queue_free()
	_scorch()
	var toward: Vector3 = from - global_position
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.05 else global_basis.z
	_from_y = _bird.position.y
	_hop_to = global_basis.inverse() * (toward * 0.42)
	_find_way(toward)


## What is left: a mark on the ground where it stood.
func _scorch() -> void:
	var d := Decal.new()
	if _mark == null:
		var im := Image.create(96, 96, false, Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96:
				var v := Vector2(x - 47.5, y - 47.5) / 47.5
				var r: float = v.length() + 0.035 * sin(v.angle() * 9.0) + 0.02 * sin(v.angle() * 23.0)
				im.set_pixel(x, y, Color(0.07, 0.045, 0.035, 0.30 * (1.0 - smoothstep(0.62, 0.78, r)) + 0.72 * smoothstep(0.58, 0.72, r) * (1.0 - smoothstep(0.76, 0.96, r))))
		im.generate_mipmaps()
		_mark = ImageTexture.create_from_image(im)
	d.texture_albedo = _mark
	d.size = Vector3(1.9, 1.2, 1.9)
	add_child(d)


## Up and away; or, with a roof over it, along whatever way is open.
func _find_way(toward: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var eye: Vector3 = global_position + Vector3(0, 1.0, 0)
	_roofed = not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + Vector3(0, 9.0, 0), 1)).is_empty()
	var best := -1.0
	for k in 12:
		var way: Vector3 = (-toward).rotated(Vector3.UP, TAU * k / 12.0)
		var end: Vector3 = eye + way * 9.0
		if not _roofed:
			end.y += 7.0
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, end, 1))
		var clear: float = 9.0 if hit.is_empty() else eye.distance_to(hit["position"])
		if clear > best + 0.5:
			best = clear
			_away = global_basis.inverse() * way


var shard: ShardPickup

## Where it sat for so long there is something small and warm.
func _leave_shard() -> void:
	shard = ShardPickup.new(id)
	add_child(shard)


func _thank() -> void:
	if _thanked:
		return
	_thanked = true
	GameState.flags["freed_" + id] = true
	var count: int = 0
	for k: String in GameState.flags:
		if k.begins_with("freed_"):
			count += 1
	GameState.show_message(THANKS[count - 1] if count <= THANKS.size() else (ALL_FREE if count == GameState.CAGES else THANKS[1 + count % 2]))


## (she may be gone from here before a word is said: it counts all the same - unless it is another journey by now)
func _exit_tree() -> void:
	if is_same(GameState.flags, _journey):
		if shard == null:
			GameState.flags["left_" + id] = true      # (it will be lying there when she comes back)
		_thank()


# ---------------------------------------------------------------- the bird

func _process(delta: float) -> void:
	if _bird == null or not is_instance_valid(_bird):
		return
	_wait = maxf(0.0, _wait - delta)
	if _out >= 0.0:
		_leave(delta)
		return
	_t += delta
	# only fret when Ember is near enough to see it
	_look -= delta
	if _look <= 0.0:
		_look = 0.6
		var who: Node3D = get_tree().get_first_node_in_group("player")
		_far = who != null and who.global_position.distance_to(global_position) > 45.0
		_inter.enabled = not _armed()
	if _far:
		return
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 2.2)
		var s: float = _shake * _shake * sin(_shake * 34.0)
		_cage.rotation = Vector3(_shake_way.z, 0, -_shake_way.x) * s * 0.11
		_cage.position = _shake_way * absf(s) * 0.05
	_fright = maxf(0.0, _fright - delta)
	if _fright > 0.0:
		# it goes up against the far side of the cage in a flurry
		_bird.animate(delta, 1.6, 0.85)
		_bird.position = Vector3(_shake_way.x * 0.14, 0.12 + absf(sin(_fright * 11.0)) * 0.20 * _fright, _shake_way.z * 0.14)
		_bird.rotation.y = lerp_angle(_bird.rotation.y, atan2(-_shake_way.x, -_shake_way.z), 1.0 - exp(-12.0 * delta))
		return
	_bird.position = _bird.position.lerp(Vector3(0, 0.12, 0), 1.0 - exp(-6.0 * delta))
	_bird.animate(delta, 0.6 if sin(_t * 3.0) > 0.4 else 0.0, 0.3)
	_bird.rotation.y += delta * (1.5 if sin(_t * 1.3) > 0.0 else -1.5)


## Down on to the ground, out over what is left of the cage, a good stretch; and then the sky.
func _leave(delta: float) -> void:
	var was: float = _out
	_out += delta
	if was < THANKS_WAIT and _out >= THANKS_WAIT:
		_thank()
	if _out < 0.75:
		var k: float = clampf(_out / 0.55, 0.0, 1.0)
		_bird.position = Vector3(_hop_to.x * k, lerpf(_from_y, 0.0, k) + sin(k * PI) * 0.45, _hop_to.z * k)
		_bird.rotation.y = lerp_angle(_bird.rotation.y, atan2(_hop_to.x, _hop_to.z), 1.0 - exp(-10.0 * delta))
		_bird.animate(delta, 0.0, 0.8 if k < 1.0 else 0.1)
	elif _out < LIFTS:
		if was < 0.75:
			Sfx.play("chirp", -8.0, 1.1)
		# it looks at her, and tries its wings: how long since there was room for that
		var u: float = (_out - 0.75) / 1.0
		_bird.animate(delta, 0.0, 0.0)
		var open: float = sin(clampf(u * 1.15, 0.0, 1.0) * PI)
		_bird.wings[0].rotation.z = 0.05 + open * (1.35 + 0.22 * sin(u * 22.0))
		_bird.wings[1].rotation.z = -_bird.wings[0].rotation.z
		for w in _bird.wings:
			w.scale = Vector3.ONE * (1.0 + 0.7 * open)
		_bird.body.rotation.x = -0.32 * open
		_bird.scale = Vector3.ONE * 0.9 * Vector3(1.0, 1.0 + 0.07 * open, 1.0)
	else:
		if was < LIFTS:
			GameState.flags["left_" + id] = true
			_leave_shard()
			Sfx.play("swing", -13.0, 1.5)
			Sfx.play("chirp", -9.0, 1.35)
			_bird.body.rotation.x = 0.0
		var v: float = _out - LIFTS
		var long: float = 1.1 if _roofed else 2.3
		var out: float = v * v * (2.6 if _roofed else 1.9) + v * 0.7
		var up: float = 1.1 * smoothstep(0.0, 0.7, v) if _roofed else v * 2.0 + v * v * 1.5
		var sweep: Vector3 = _away.rotated(Vector3.UP, 0.0 if _roofed else 0.55 * v)
		_bird.position = Vector3(_hop_to.x + sweep.x * out, up, _hop_to.z + sweep.z * out)
		_bird.rotation.y = lerp_angle(_bird.rotation.y, atan2(sweep.x, sweep.z), 1.0 - exp(-7.0 * delta))
		_bird.rotation.x = -0.35 * smoothstep(0.0, 0.4, v)
		_bird.animate(delta, 0.0, 1.0)
		for w in _bird.wings:
			w.scale = Vector3.ONE * 1.5
		_bird.scale = Vector3.ONE * 0.9 * (1.0 - 0.95 * smoothstep(long * 0.62, long, v))
		if v >= long:
			_bird.queue_free()
			_bird = null
			_thank()              # (under a roof it is gone sooner)
