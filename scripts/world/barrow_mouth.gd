class_name BarrowMouth
extends Node3D
## The way out of the barrow, in the flank of Hearthvale's shrine hill: a turfed mound with a dry-stone face, a
## doorway of three great stones, a passage going back into the dark, and a slab across it that only opens from
## inside. When Ember comes out (Village.arrival == "barrow_door") she is seen to: the slab grinds aside into the
## wall, she walks out past it, and it closes behind her for good.
##
## The mound is a skin of its own laid over the hill, with the hill cut down to the passage floor underneath it
## (`cut`, which Village.land_at asks). In this file `a` is how far into the hill, `b` how far along its face.

const FLOOR := 2.40            # the passage floor, above the village's zero
const HIGH := 2.15             # the doorway
const HALF := 0.98
const SHUT_TEXT := "It won't open."
const PACE := 2.7
const STEPS_FOOT := 5.66       # how far out the front of the last step is (the line of the step tops is FLOOR + 0.7265 - 0.5 * that)

var v: Village
var slab: StaticBody3D
var out := Vector3.ZERO        # which way is out
var showing := false           # she is being walked out
var opened := 0.0              # 0 shut .. 1 aside
var _t := 0.0
var _ember: EmberPlayer
var _main: Node
var _held := false
var _cam: Camera3D
var _said := 0
var _glow: OmniLight3D
var _step := 0.0


static func facing() -> Vector2:
	return (VillageBuild.BARROW_DOOR - Village.SHRINE).normalized()


## World (x, z) as [a, b].
static func into(x: float, z: float) -> Vector2:
	var d := Vector2(x, z) - VillageBuild.BARROW_DOOR
	var f: Vector2 = facing()
	return Vector2(-d.dot(f), d.dot(Vector2(f.y, -f.x)))


static func from(a: float, b: float) -> Vector2:
	var f: Vector2 = facing()
	return VillageBuild.BARROW_DOOR - f * a + Vector2(f.y, -f.x) * b


## The hill as it would be, `h`, cut down to a level floor where the passage and its doorstep are.
static func cut(x: float, z: float, h: float) -> float:
	var q: Vector2 = into(x, z)
	if q.x < -6.2 or q.x > 6.0 or absf(q.y) > 5.0:
		return h
	# level inside; under the steps it follows them down a little below their tops, and at the foot of the last one
	# it is up level with it and then lets go, so the last step runs out onto the grass without a lip or a hole
	var s: float = -q.x                                   # how far out from the door
	var k: float = (1.0 - smoothstep(3.6, 4.7, q.x)) * (1.0 - smoothstep(1.7, 3.1, absf(q.y))) * (1.0 - smoothstep(STEPS_FOOT - 0.1, STEPS_FOOT + 0.45, s))
	var under: float = FLOOR + 0.7265 - 0.5 * s - 0.35 * (1.0 - smoothstep(STEPS_FOOT - 0.75, STEPS_FOOT, s))
	var floor_: float = minf(FLOOR - 0.10, under)
	return lerpf(h, minf(h, floor_), k)


## Nothing grows on the doorstep or in the passage.
static func clear(x: float, z: float) -> bool:
	var q: Vector2 = into(x, z)
	return not (q.x > -STEPS_FOOT - 0.1 and q.x < 4.6 and absf(q.y) < 2.5)


## The turf over it: how high it stands at (a, b).
static func turf(vil: Village, a: float, b: float) -> float:
	var p: Vector2 = from(a, b)
	var hill: float = vil.land_base(p.x, p.y) - 0.10
	var dome: float = FLOOR + 3.45 * (1.0 - pow(absf(b) / 4.7, 2.3)) + 0.10 * sin(a * 1.9 + b * 1.3) - 0.5 * smoothstep(4.0, 9.0, a)
	var d: float = clampf(0.5 + 0.5 * (dome - hill) / 0.9, 0.0, 1.0)      # (the two run into one another)
	return lerpf(hill, dome, d) + 0.9 * d * (1.0 - d) * 0.5


func _init(village: Village) -> void:
	v = village
	name = "BarrowDoor"
	var f: Vector2 = facing()
	out = Vector3(f.x, 0, f.y)
	position = Vector3(VillageBuild.BARROW_DOOR.x, FLOOR, VillageBuild.BARROW_DOOR.y)
	rotation.y = atan2(f.x, f.y)           # local +z is out, local +x is b
	_mound()
	_face()
	_passage()
	for n: String in ["Face", "Passage", "Slab"]:
		Masonry.settle(get_node(n) as Node3D)
	WorldProps.plaque(self, Vector3(0, 1.1, 0.75), "Try the stone door", func() -> String:
		return SHUT_TEXT, 2.2)


# ---------------------------------------------------------------- what it is built of

func _mound() -> void:
	var na := 34
	var nb := 40
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var tones: Array[Color] = v.grass_tones()
	for i in na + 1:
		var a: float = -0.22 + 10.2 * i / na if i > 0 else -0.30
		for j in nb + 1:
			var b: float = -6.2 + 12.4 * j / nb
			var y: float = turf(v, maxf(a, 0.0), b) - FLOOR
			if i == 0:
				y -= 0.34 + 0.10 * sin(b * 7.0)            # the turf hangs over the top of the stones a little
			verts.append(Vector3(b, y, -a))
			uvs.append(Vector2(j, i))
			var w: Vector2 = from(a, b)
			var c: Color = tones[0].lerp(tones[1], v.noise.get_noise_2d(w.x * 2.5 + 200.0, w.y * 2.5) * 0.5 + 0.5)
			if i < 2:
				c = c.lerp(Color(0.36, 0.26, 0.16), 0.6)
			cols.append(c.srgb_to_linear())
	for i2 in na:
		for j2 in nb:
			var k: int = i2 * (nb + 1) + j2
			idx.append_array(PackedInt32Array([k, k + nb + 1, k + 1, k + 1, k + nb + 1, k + nb + 2]))
	var mesh: ArrayMesh = MeshKit.build(verts, uvs, idx, cols)
	var body := StaticBody3D.new()
	body.name = "Mound"
	add_child(body)
	WorldProps.part(body, mesh, Mats.toon(Color.WHITE, {"outline": 0.0, "rim": 0.0, "shade_soft": 0.35, "grain": 0.22, "grain_scale": 0.55, "double_sided": true}))
	var cs := CollisionShape3D.new()
	cs.shape = MeshKit.trimesh(mesh)
	body.add_child(cs)
	# grass and a few flowers on it, the same as on the hill
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var xf: Array[Transform3D] = []
	while xf.size() < 620:
		var a2: float = rng.randf_range(-0.12, 9.0)
		var b2: float = rng.randf_range(-5.0, 5.0)
		var y2: float = turf(v, maxf(a2, 0.0), b2)
		var p: Vector2 = from(a2, b2)
		if y2 - v.land_base(p.x, p.y) < 0.12:
			xf.append(Transform3D(Basis(), Vector3(0, -50, 0)))          # (the hill's own grass is there)
			continue
		var s: float = rng.randf_range(0.7, 1.4)
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(b2, y2 - FLOOR - 0.02, -a2)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = MeshKit.grass_clump()
	mm.instance_count = xf.size()
	for i3 in xf.size():
		mm.set_instance_transform(i3, xf[i3])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = v._grass_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 80.0
	mmi.extra_cull_margin = 2.0
	mmi.add_to_group("grass")
	Settings.thin(mmi)
	add_child(mmi)


## The dry-stone face, the three great stones of the doorway, and the arms of wall that hold the bank off the step.
func _face() -> void:
	var w := StaticBody3D.new()
	w.name = "Face"
	add_child(w)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	var stone: ShaderMaterial = Mats.toon(Color(0.60, 0.55, 0.50), {"outline": 0.016, "grain": 0.36, "grain_scale": 2.2, "moss_amount": 0.0, "shade_soft": 0.06})
	var mossy: ShaderMaterial = Mats.toon(Color(0.50, 0.50, 0.42), {"outline": 0.016, "grain": 0.42, "grain_scale": 2.8, "shade_soft": 0.06})
	var great: ShaderMaterial = Mats.toon(Color(0.68, 0.62, 0.56), {"outline": 0.024, "grain": 0.40, "grain_scale": 1.5, "shade_soft": 0.06})
	var earth: ShaderMaterial = Mats.toon(Color(0.20, 0.15, 0.11), {"outline": 0.0, "rim": 0.0})
	var top := func(b: float) -> float: return turf(v, 0.0, b) - FLOOR - 0.12
	# courses, laid by eye
	var y: float = -1.3
	var row := 0
	while y < 3.4:
		var h: float = rng.randf_range(0.24, 0.40)
		var b: float = -4.9 + rng.randf() * 0.4
		while b < 4.9:
			var wide: float = rng.randf_range(0.42, 0.95)
			var mid: float = b + wide * 0.5
			b += wide
			if y + h * 0.6 > float(top.call(mid)) or absf(mid) < HALF + 0.44 + wide * 0.10 and y < HIGH + 0.30 and y > -0.4:
				continue
			var bow: float = 0.16 - 0.05 * (y + 1.3) + 0.012 * mid * mid        # it leans back, and curves away at the ends
			WorldProps.part(w, MeshKit.round_box(Vector3(wide - 0.035, h - 0.03, 0.62), 0.09, 0.07, row * 17 + int(b * 9.0) + 60), mossy if rng.randf() < 0.3 else stone, Vector3(mid, y + h * 0.5, bow - 0.10 + rng.randf_range(-0.05, 0.05)), Vector3.ONE, Vector3(rng.randf_range(-0.04, 0.04), rng.randf_range(-0.05, 0.05), rng.randf_range(-0.03, 0.03)))
		y += h
		row += 1
	# behind them, earth: no chink shows daylight
	for sx: float in [-1.0, 1.0]:
		for e: Array in [[1.5, 0.8], [2.2, 0.7], [2.85, 0.6], [3.4, 0.5], [3.85, 0.4], [4.25, 0.4]]:
			var hh: float = float(top.call(sx * (float(e[0]) + float(e[1]) * 0.5))) - 0.25
			if hh < -0.6:
				continue
			WorldProps.box(w, Vector3(float(e[1]), hh + 1.4, 0.5), Vector3(sx * float(e[0]), (hh - 1.4) * 0.5, -0.14), earth, Vector3.ZERO, true, 0.0)
		# the two uprights
		WorldProps.part(w, MeshKit.tube(PackedVector3Array([Vector3(sx * 1.36, -0.9, 0.12), Vector3(sx * 1.32, 0.1, 0.16), Vector3(sx * 1.30, 1.3, 0.12), Vector3(sx * 1.27, 2.22, 0.08)]), [Vector2(0.40, 0.50), Vector2(0.37, 0.46), Vector2(0.33, 0.42), Vector2(0.30, 0.38)], 7), great)
		WorldProps.collider(w, Vector3(0.66, 3.2, 0.85), Vector3(sx * 1.31, 0.6, 0.12))
		# the arms, stepping down beside the doorstep
		for k in 9:
			var z: float = 0.75 + k * 0.56
			var tall: float = 1.25 - k * 0.12
			for c in 3:
				if c * 0.42 > tall:
					break
				WorldProps.part(w, MeshKit.round_box(Vector3(0.62, 0.46, 0.66), 0.11, 0.09, k * 7 + c * 3 + int(sx) + 90), stone if (k + c) % 3 else mossy, Vector3(sx * (2.02 + 0.07 * k + 0.05 * sin(c * 3.0 + k)), -0.30 - k * 0.25 + c * 0.42, z), Vector3.ONE, Vector3(0.05 * sin(k), 0.12 * sin(k * 2.0 + c), 0.05 * sin(c * 2.0)))
			WorldProps.collider(w, Vector3(0.60, tall + 0.7, 0.62), Vector3(sx * (2.02 + 0.07 * k), tall * 0.5 - 0.50 - k * 0.25, z))
	# the lintel, and smaller stones packed over it up to the turf
	WorldProps.part(w, MeshKit.tube(PackedVector3Array([Vector3(-1.98, 2.43, 0.10), Vector3(-1.2, 2.45, 0.15), Vector3(0.1, 2.50, 0.18), Vector3(1.2, 2.46, 0.14), Vector3(1.92, 2.41, 0.10)]), [Vector2(0.22, 0.38), Vector2(0.28, 0.46), Vector2(0.31, 0.50), Vector2(0.29, 0.46), Vector2(0.20, 0.36)], 7, Vector3.UP), great)
	WorldProps.collider(w, Vector3(3.7, 1.2, 0.9), Vector3(0, 2.80, -0.02))
	WorldProps.part(w, MeshKit.ring(0.20, 0.20, Vector2(0.035, 0.035), 18), v._gold, Vector3(0, 2.49, 0.70), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	# the doorstep: flags, and steps down to the grass
	for e2: Array in [[2.8, 1.5, 0.0, 0.62], [3.3, 0.70, -0.30, 1.65], [3.35, 0.70, -0.60, 2.25], [3.4, 0.70, -0.90, 2.85], [3.45, 0.70, -1.20, 3.45], [3.5, 0.70, -1.50, 4.05], [3.6, 0.74, -1.80, 4.65], [3.8, 0.76, -2.08, 5.28]]:
		var wide2: float = e2[0]
		for n in 3:
			WorldProps.part(w, MeshKit.round_box(Vector3(wide2 / 3.0 - 0.03, 0.92, e2[1]), 0.07, 0.05, n + int(float(e2[3]) * 10.0)), stone if n != 1 else great, Vector3((n - 1) * wide2 / 3.0, float(e2[2]) - 0.42, e2[3]), Vector3.ONE, Vector3(0.015 * sin(n * 2.0), 0.02 * sin(n * 3.0), 0))
	WorldProps.collider(w, Vector3(2.8, 0.6, 1.5), Vector3(0, -0.29, 0.62))
	WorldProps.collider(w, Vector3(3.4, 0.4, 6.4), Vector3(0, -1.655, 4.315), Vector3(atan2(0.30, 0.60), 0, 0))      # (one slope to walk on, under the steps)
	for sx2: float in [-1.0, 1.0]:
		Masonry.rubble(w, Vector3(sx2 * 2.7, -0.55, 0.9), Vector3(sx2 * 4.9, -0.75, 0.5), 0.42, 6, 30 + int(sx2), stone)


func _passage() -> void:
	var w := StaticBody3D.new()
	w.name = "Passage"
	w.set_meta("nobake", true)
	add_child(w)
	var stone: ShaderMaterial = Mats.toon(Color(0.42, 0.39, 0.38), {"color2": Color(0.10, 0.09, 0.10), "gradient": 0.0, "outline": 0.010, "tile_size": 0.55, "grain": 0.35, "grain_scale": 2.4})
	WorldProps.box(w, Vector3(2.2, 0.4, 4.0), Vector3(0, -0.17, -1.75), stone, Vector3.ZERO, true, 0.02)
	for sx: float in [-1.0, 1.0]:                     # the walls lean in as they rise
		WorldProps.box(w, Vector3(0.5, 2.7, 2.6), Vector3(sx * 1.24, 1.15, -2.35), stone, Vector3(0, 0, sx * 0.05), true, 0.04)
	for k in 3:
		WorldProps.box(w, Vector3(2.7, 0.36, 0.95), Vector3(0, HIGH + 0.24 - 0.03 * k, -0.85 - k * 0.93), stone, Vector3(0, 0.03 * k, 0), k == 0, 0.05)
	WorldProps.box(w, Vector3(2.4, 2.7, 0.3), Vector3(0, 1.15, -3.55), Mats.toon(Color(0.02, 0.02, 0.03), {"outline": 0.0, "rim": 0.0}), Vector3.ZERO, true, 0.0)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.72, 0.42)
	_glow.light_energy = 0.0
	_glow.omni_range = 5.0
	_glow.position = Vector3(0, 1.6, -2.4)
	w.add_child(_glow)
	# the slab. It runs in a slot behind the face, to the right as one looks at it
	slab = StaticBody3D.new()
	slab.name = "Slab"
	slab.set_meta("nobake", true)
	slab.position = Vector3(0, 0, -0.42)
	add_child(slab)
	var m: ShaderMaterial = Mats.toon(Color(0.47, 0.43, 0.42), {"outline": 0.016, "grain": 0.40, "grain_scale": 2.0, "shade_soft": 0.06})
	var worn: ShaderMaterial = Mats.toon(Color(0.60, 0.55, 0.51), {"outline": 0.008, "grain": 0.34, "grain_scale": 3.0})
	WorldProps.part(slab, MeshKit.round_box(Vector3(HALF * 2.0 + 0.24, HIGH + 0.12, 0.26), 0.05, 0.05, 8), m, Vector3(0, HIGH * 0.5, 0))
	WorldProps.collider(slab, Vector3(HALF * 2.0 + 0.24, HIGH + 0.12, 0.26), Vector3(0, HIGH * 0.5, 0))
	# what is cut in it: a ring, and wings, nearly rubbed away
	WorldProps.part(slab, MeshKit.ring(0.27, 0.27, Vector2(0.04, 0.035), 22), worn, Vector3(0, 1.22, 0.14), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for sx2: float in [-1.0, 1.0]:
		for k2 in 4:
			var tip := Vector3(sx2 * (0.82 - 0.07 * k2), 1.62 - 0.21 * k2, 0.13)
			WorldProps.part(slab, MeshKit.tube(MeshKit.bezier(Vector3(sx2 * 0.29, 1.24 - 0.05 * k2, 0.14), Vector3(sx2 * 0.46, 1.32 - 0.07 * k2, 0.15), tip - Vector3(0, 0.12, 0), tip, 6), MeshKit.taper(7, Vector2(0.015, 0.015), Vector2(0.045, 0.02), 0.5), 6, Vector3.UP), worn)
	for k3 in 3:
		WorldProps.part(slab, MeshKit.tube(MeshKit.bezier(Vector3(0, 0.95, 0.14), Vector3((k3 - 1) * 0.05, 0.75, 0.15), Vector3((k3 - 1) * 0.16, 0.55, 0.15), Vector3((k3 - 1) * 0.24, 0.36, 0.13), 6), MeshKit.taper(7, Vector2(0.015, 0.015), Vector2(0.04, 0.02), 0.5), 6), worn)


# ---------------------------------------------------------------- coming out

## Called as the village is entered by this door: [where she stands, which way she looks].
func expect() -> Array:
	showing = true
	_t = -1.0
	return [to_global(Vector3(0, 0.12, -1.9)) if is_inside_tree() else transform * Vector3(0, 0.12, -1.9), atan2(out.x, out.z)]


func _exit_tree() -> void:
	_hand_back()


func _hand_back() -> void:
	if _held and is_instance_valid(_ember):
		_ember.frozen = false
		_ember.set_physics_process(true)
	_held = false
	if is_instance_valid(_cam):
		_cam.queue_free()
		_cam = null
		var rig: FollowCamera = _main.get("rig") if is_instance_valid(_main) else null
		if rig != null:
			rig.yaw = atan2(out.x, out.z) + PI
			rig.pitch = -0.15
			rig.camera.make_current()


func _slide(u: float) -> void:
	opened = u
	slab.position.x = 2.02 * u
	slab.position.y = 0.012 * sin(u * 60.0) * (1.0 if u > 0.0 and u < 1.0 else 0.0)
	_glow.light_energy = 1.6 * u


func _say(n: int, when: float, sound: String, db: float, pitch: float) -> void:
	if _said & (1 << n) == 0 and _t >= when:
		_said |= 1 << n
		Sfx.play(sound, db, pitch)


func _physics_process(delta: float) -> void:
	if not showing:
		return
	if _t < 0.0:
		_ember = get_tree().get_first_node_in_group("player") as EmberPlayer
		_main = get_tree().get_first_node_in_group("main")
		if _ember == null or _ember.frozen:
			return                                      # main.goto has not let go of her yet
		_t = 0.0
		_held = true
		_ember.frozen = true
		_ember.velocity = Vector3.ZERO
		_ember.set_physics_process(false)
		GameState.set_prompt("")
		_cam = Camera3D.new()
		_cam.fov = 52.0
		add_child(_cam)
		_cam.look_at_from_position(to_global(Vector3(2.7, 0.9, 9.0)), to_global(Vector3(0.1, 0.45, 1.0)), Vector3.UP)
		_cam.make_current()
		var dust: CPUParticles3D = FoeKit.motes(Color(0.75, 0.66, 0.55), 40, 1.6, 0.10, 0.9)
		dust.direction = Vector3(0, -0.3, 1)
		dust.gravity = Vector3(0, -0.5, 0)
		dust.emission_sphere_radius = 1.0
		add_child(dust)
		dust.position = Vector3(0, 1.4, 0.1)
		dust.emitting = true
	_t += delta
	_say(0, 0.35, "block", -10.0, 0.5)
	_say(1, 0.40, "stone", -3.0, 0.72)
	_say(2, 3.35, "stone", -4.0, 0.66)
	_say(3, 4.30, "block", -5.0, 0.42)
	var u: float = smoothstep(0.4, 1.65, _t) if _t < 3.0 else 1.0 - smoothstep(3.3, 4.35, _t)
	_slide(u)
	if _held:
		_walk(delta)
	if _t > 4.9:
		_slide(0.0)
		showing = false
		_hand_back()


func _walk(delta: float) -> void:
	var goal: Vector3 = to_global(Vector3(0, -1.9, 6.1))
	var to: Vector3 = goal - _ember.global_position
	to.y = 0.0
	var go: bool = _t > 1.35 and to.length() > 0.15
	var want: Vector3 = to.normalized() * PACE if go else Vector3.ZERO
	var vel := Vector3(_ember.velocity.x, 0, _ember.velocity.z).move_toward(want, 14.0 * delta)
	_ember.velocity = Vector3(vel.x, maxf(_ember.velocity.y - 22.0 * delta, -12.0) if not _ember.is_on_floor() else -1.0, vel.z)
	_ember.move_and_slide()
	var speed: float = Vector2(_ember.velocity.x, _ember.velocity.z).length()
	_ember.model.animate(delta, speed, not _ember.is_on_floor(), _ember.velocity.y)
	_step += speed * delta
	if _step > 1.15:
		_step = 0.0
		Sfx.play("step_stone", -18.0, randf_range(0.9, 1.1))
