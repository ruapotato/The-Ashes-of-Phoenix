class_name AshlandsGate
extends Node3D
## The way into the Ashlands, against the hills in the south-west of Sunreach Field, below Kite Downs. Two leaning stones and a
## third across them. Until the Aerie is done the doorway is choked: ash leans on it from the other side as hard as a wall.
## When the great wind is loose again it blows the gate clear. (Nothing opens it: how it stands is read from "aerie_done" each
## time the field is built.) Once she has been in, a tongue of ash lies down through it, as far as where she first stood.
##
## One line puts it in the field, after the merging:     f.add_child(AshlandsGate.new(f))
## Field.spawn_for("ashlands") should return AshlandsGate.way_out(self).

const AT := Vector2(-471.0, 300.0)          # the middle of the doorway; it looks east

var f: Node3D
var open := false
var _going := false


static func way_out(field: Node3D) -> Array:
	var x: float = AT.x + 8.0
	return [Vector3(x, float(field.call("height_at", x, AT.y)) + 0.4, AT.y), PI * 0.5]


func _init(field: Node3D) -> void:
	f = field
	name = "AshlandsGate"
	open = GameState.flag("aerie_done")
	var foot := _on(AT.x, AT.y)
	foot.y = minf(foot.y, _on(AT.x + 3.0, AT.y).y)
	arch(self, foot, PI * 0.5, false)
	if open:
		_beyond(foot)
	else:
		_choked(foot)
	# what has got out already
	for e: Array in [[4.6, -5.2, 1.9], [3.6, 5.6, 2.3], [6.6, 2.6, 1.0], [8.0, -2.4, 0.8]]:
		_heap(Vector2(AT.x + float(e[0]), AT.y + float(e[1])), float(e[2]))
	var sign_at := _on(AT.x + 9.5, AT.y + 4.6)
	var s := WorldProps.body(self, sign_at, PI * 0.5 + 0.3)
	WorldProps.part(s, MeshKit.column([[-0.3, 0.08, 0.08], [1.5, 0.06, 0.06]], 8), WorldProps.mat("wood"))
	WorldProps.box(s, Vector3(1.15, 0.48, 0.07), Vector3(0, 1.28, 0.06), WorldProps.mat("pale_wood"), Vector3(0, 0, 0.05), false)
	WorldProps.cyl(s, 0.12, 1.5)
	WorldProps.plaque(s, Vector3(0, 1.0, 0.4), "Read the sign", func() -> String:
		return "THE ASHLANDS\n\nThere is nothing in there.\n\nUnderneath, smaller, by somebody else: THEN WHO KEEPS SWEEPING THE STEP" + ("" if open else "\n---\nThe doorway is packed with ash from top to bottom. You can see the grain of it, pressed flat, like a face against a window.\n---\nFlick: \"It wants to come OUT. It'd take a proper wind to shift that. There used to be one.\""), 2.4)


func height_at(x: float, z: float) -> float:
	return f.height_at(x, z)


func _on(x: float, z: float) -> Vector3:
	return Vector3(x, f.height_at(x, z), z)


## The gate itself, the same on both sides: its doorway looks along local +z. `inside`: the ash has settled on it.
static func arch(parent: Node3D, foot: Vector3, yaw: float, inside: bool) -> StaticBody3D:
	var b := WorldProps.body(parent, foot, yaw)
	b.set_meta("nobake", true)
	var m: ShaderMaterial = AshKit.dust(Color(0.50, 0.48, 0.48), Color(0.33, 0.31, 0.32), 0, {"dust": 1.0 if inside else 0.75, "outline": 0.03, "scale": 0.7})
	for sx: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var fat: Array = []
		for k in 11:
			var t: float = k / 10.0
			pts.append(Vector3(sx * (3.7 - 0.75 * t + 0.10 * sin(t * 7.0 + sx)), -2.4 + 10.6 * t, 0.12 * sin(t * 5.0 + sx)))
			fat.append(Vector2(1.45 - 0.42 * t, 1.25 - 0.30 * t) * (1.0 + 0.05 * sin(t * 17.0 + sx * 2.0)))
		AshKit.stand(b, CanyonKit.weathered(MeshKit.tube(pts, fat, 14), 0.20, foot + Vector3(sx * 9.0, 0, 0), 1.1), m)
		for k2 in 4:                                # rings cut in the stone, filled with something that was gold
			var t2: float = 0.42 + 0.13 * k2
			var i: int = int(t2 * 10.0)
			var c: Vector3 = pts[i].lerp(pts[i + 1], t2 * 10.0 - i)
			var r: Vector2 = (fat[i] as Vector2).lerp(fat[i + 1], t2 * 10.0 - i)
			WorldProps.part(b, MeshKit.ring(r.x * 1.03, r.y * 1.03, Vector2(0.05, 0.08), 26, 6), AshKit.mat("brass"), c)
		# stones wedged against the feet of it
		for e: Array in [[1.7, 1.1, 0.8], [1.2, -1.2, 0.65], [-0.2, 1.5, 0.45]]:
			var q := Vector3(sx * (3.7 + float(e[0])), 0.0, float(e[1]))
			WorldProps.part(b, AshKit.litter(int(float(e[2]) * 10.0) % 3), m, q, Vector3.ONE * float(e[2]), Vector3(0.2, float(e[1]) * 2.0, 0.15 * sx))
			WorldProps.collider(b, Vector3(1.7, 1.1, 1.3) * float(e[2]), q)
	var lin := PackedVector3Array()
	var lf: Array = []
	for k3 in 11:
		var t3: float = k3 / 10.0 * 2.0 - 1.0
		lin.append(Vector3(t3 * 4.7, 8.35 + 0.35 * (1.0 - t3 * t3) + 0.16 * t3, 0.0))
		lf.append(Vector2(0.95 + 0.10 * sin(k3 * 2.0), 1.15) * (1.0 if absf(t3) < 0.95 else 0.72))
	AshKit.stand(b, CanyonKit.weathered(MeshKit.tube(lin, lf, 12, Vector3.UP), 0.16, foot, 1.3), m)
	# a sun on the lintel, half worn away, and a row of small bells with no tongues
	WorldProps.part(b, MeshKit.ring(0.52, 0.52, Vector2(0.06, 0.06), 24, 6), AshKit.mat("brass"), Vector3(0, 8.62, 1.16), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for k4 in 9:
		var t4: float = PI * k4 / 8.0
		WorldProps.part(b, AshKit.tube(Vector3(cos(t4) * 0.66, 8.62 + sin(t4) * 0.66, 1.10), Vector3(cos(t4) * 0.98, 8.62 + sin(t4) * 0.98, 1.04), 0.045, 0.015, 5), AshKit.mat("brass"))
	for k5 in 7:
		var x: float = (k5 - 3) * 0.72
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(x, 7.7, 0.35), Vector3(x, 6.95 - 0.12 * (k5 % 2), 0.35)]), [0.012, 0.012], 4), AshKit.mat("iron"))
		WorldProps.part(b, CanyonKit.lathe([[0.0, 0.17], [0.05, 0.14], [0.18, 0.10], [0.25, 0.04], [0.26, 0.0]], 12), AshKit.mat("brass"), Vector3(x, 6.70 - 0.12 * (k5 % 2), 0.35))
	return b


func _heap(p: Vector2, s: float) -> void:
	_drape([p - Vector2(0.4, 0.9) * s, p + Vector2(0.4, 0.9) * s], [1.25 * s, 1.0 * s], 0.42 * s)
	var b := WorldProps.body(self, _on(p.x, p.y))
	Outdoor.dome_collider(b, 1.2 * s, 0.36 * s)


## A drift of ash lying on the ground, along a line, as wide as `wide` says at each point, feathering out to nothing.
func _drape(line: Array, wide: Array, tall: float) -> void:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var n: int = maxi(20, line.size() * 8)
	var m := 12
	var o := _on((line[0] as Vector2).x, (line[0] as Vector2).y)
	for i in n + 1:
		var f: float = float(i) / n * (line.size() - 1)
		var k: int = mini(int(f), line.size() - 2)
		var c: Vector2 = (line[k] as Vector2).lerp(line[k + 1], f - k)
		var way: Vector2 = ((line[k + 1] as Vector2) - (line[k] as Vector2)).normalized()
		var w: float = lerpf(wide[k], wide[k + 1], f - k) * sqrt(maxf(0.02, 1.0 - pow(absf(float(i) / n * 2.0 - 1.0), 4.0)))
		for j in m + 1:
			var u: float = float(j) / m * 2.0 - 1.0
			var edge: float = w * (1.0 + 0.16 * sin(f * 3.1 + signf(u) * 2.0) + 0.07 * sin(f * 7.3 + signf(u)))
			var q: Vector2 = c + Vector2(-way.y, way.x) * u * edge
			var end: float = smoothstep(0.0, 0.16, float(i) / n) * smoothstep(1.0, 0.80, float(i) / n)
			var h: float = tall * pow(maxf(0.0, 1.0 - u * u), 1.3) * end * (1.0 + 0.07 * sin(f * 9.0 + u * 5.0)) - 0.05
			v.append(_on(q.x, q.y) + Vector3(0, h, 0) - o)
			uv.append(Vector2(float(j) / m, float(i) / n))
	for i2 in n:
		for j2 in m:
			var a: int = i2 * (m + 1) + j2
			idx.append_array(PackedInt32Array([a, a + m + 1, a + 1, a + 1, a + m + 1, a + m + 2]))
	var mesh: ArrayMesh = MeshKit.build(v, uv, idx)
	var up: Vector3 = (mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL] as PackedVector3Array)[(m + 1) * (n / 2) + m / 2]
	if up.y < 0.0:
		var flip := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			flip.append_array(PackedInt32Array([idx[t], idx[t + 2], idx[t + 1]]))
		mesh = MeshKit.build(v, uv, flip)
	var mi := WorldProps.part(self, mesh, AshKit.mat("packed"), o)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _choked(foot: Vector3) -> void:
	var b := WorldProps.body(self, foot, PI * 0.5)
	b.set_meta("nobake", true)
	AshKit.stand(b, CanyonKit.weathered(MeshKit.round_box(Vector3(6.4, 11.0, 2.2), 0.5, 0.25, 3), 0.18, foot, 1.4), AshKit.mat("packed"), Vector3(0, 3.2, -1.5))
	for k in 4:
		WorldProps.part(b, WorldProps.mesh("al_heap", func() -> Mesh: return MeshKit.blob(23, 0.10, 1.3, 0.6)), AshKit.mat("packed"), Vector3(-2.2 + k * 1.5, 0.1, 0.2 + 0.3 * (k % 2)), Vector3(1.5, 0.9 + 0.3 * (k % 2), 1.1))


## Clear: grey light, and a floor of ash going back into it.
func _beyond(foot: Vector3) -> void:
	var b := WorldProps.body(self, foot, PI * 0.5)
	b.set_meta("nobake", true)
	var pale := StandardMaterial3D.new()
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pale.albedo_color = Color(0.56, 0.55, 0.555)
	pale.disable_fog = true
	WorldProps.box(b, Vector3(6.2, 10.6, 0.4), Vector3(0, 3.6, -3.4), pale, Vector3.ZERO, true, 0.0)
	# the sides and the roof of it, going back into the hill
	for sx: float in [-1.0, 1.0]:
		var rock := WorldProps.part(b, AshKit.litter(1 if sx > 0.0 else 2), AshKit.mat("smooth"), Vector3(sx * 4.9, 2.4, -2.9), Vector3(2.4, 9.6, 3.0), Vector3(0, sx * 0.4, sx * -0.06))
		rock.set_meta("nobake", true)
		WorldProps.collider(b, Vector3(2.4, 9.0, 3.6), Vector3(sx * 4.5, 3.6, -2.8))
	WorldProps.part(b, AshKit.litter(0), AshKit.mat("smooth"), Vector3(0, 8.7, -2.7), Vector3(5.0, 2.2, 2.7), Vector3(0, 0.1, 0.03))
	WorldProps.collider(b, Vector3(9.0, 2.0, 3.4), Vector3(0, 8.9, -2.8))
	for k in 3:                                     # veils of it, one in front of another
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ashlands_fall.gdshader")
		m.set_shader_parameter("rate", -0.35 - 0.2 * k)
		m.set_shader_parameter("thick", 0.55 - 0.12 * k)
		m.set_shader_parameter("tint", Color(0.80, 0.78, 0.77) if k % 2 == 0 else Color(0.50, 0.50, 0.53))
		var v := WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, -0.4, -2.3 + k * 0.7), Vector3(0, 4.0, -2.3 + k * 0.7), Vector3(0, 8.4, -2.3 + k * 0.7)]), [Vector2(3.2, 0.3), Vector2(3.0, 0.3), Vector2(2.7, 0.3)], 24, Vector3.RIGHT, false, false), m)
		v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drape([Vector2(AT.x - 6.0, AT.y), Vector2(AT.x - 2.0, AT.y), Vector2(AT.x + 2.6, AT.y + 0.2)], [3.6, 3.4, 2.6], 0.55)
	if GameState.flag("al_arrived"):
		# it followed her out
		_drape([Vector2(AT.x - 2.0, AT.y), Vector2(AT.x + 3.0, AT.y + 0.3), Vector2(AT.x + 6.0, AT.y + 0.9), Vector2(AT.x + 9.0, AT.y + 0.5), Vector2(AT.x + 12.0, AT.y + 0.2)], [2.9, 2.7, 1.9, 1.1, 0.35], 0.24)
		WorldProps.plaque(self, _on(AT.x + 11.6, AT.y + 0.4) + Vector3(0, 0.6, 0), "Look at the ash", "A tongue of ash has come down through the gate and out on to the grass. It stops here: just here, at the place where you stood to look back.\n---\nFlick: \"It's only a bit. ...It's only a BIT, Ember.\"", 1.8)


func _physics_process(_delta: float) -> void:
	if not open or _going:
		return
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or ember.frozen:
		return
	var p: Vector3 = ember.global_position
	if absf(p.z - AT.y) < 2.6 and p.x < AT.x + 0.6 and p.x > AT.x - 4.0 and absf(p.y - f.height_at(AT.x, AT.y)) < 4.0:
		_going = true
		get_tree().call_group("main", "goto", "ashlands")
