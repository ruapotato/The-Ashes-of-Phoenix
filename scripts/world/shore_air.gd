class_name ShoreAir
extends Node3D
## Air that is let loose under water runs UP: along the underside of things, through channels cut in the ceiling, and
## into whatever is hanging mouth down to catch it. The sea cave's one idea, and these are its pieces:
##   run(points)            an upside-down gutter; air goes along it from first point to last, at a walking pace
##   plug(at, run)          a shell set in the floor; pull it, and air streams up into the start of that run
##   fork(at, a, b)         a fin where a run ends; turned one way it sends the air on along a, the other way along b
##   cup(at, seconds)       a bell hung mouth down: it fills, and rises; when nothing feeds it, it sinks in `seconds`
##   pocket(at, r, y)       a hollow in the roof: it fills with air to breathe, and keeps it
## Everything is a Dictionary; `to` says what a run feeds.

const PACE := 4.2

var runs: Array[Dictionary] = []
var forks: Array[Dictionary] = []
var cups: Array[Dictionary] = []
var pockets: Array[Dictionary] = []
var _mm: MultiMesh
var _t := 0.0
var _count := 0
var _stone: ShaderMaterial
var _hum := 0.0


func _init() -> void:
	name = "Air"
	_stone = Mats.toon(Color(0.80, 0.76, 0.66), {"outline": 0.012, "double_sided": true, "grain": 0.3, "grain_scale": 2.2, "shade_soft": 0.12})


func run(pts: PackedVector3Array, gutter: bool = true) -> Dictionary:
	var l := 0.0
	for i in pts.size() - 1:
		l += pts[i].distance_to(pts[i + 1])
	var r: Dictionary = {"pts": pts, "len": l, "front": 0.0, "tail": 0.0, "fed": false, "was": false, "to": null, "n": int(l * 6.0) + 4, "first": _count}
	_count += int(r["n"])
	runs.append(r)
	if gutter:
		_gutter(pts)
	return r


## An arch of stone run along the line, open side down.
func _gutter(pts: PackedVector3Array) -> void:
	var smooth := PackedVector3Array()
	for i in pts.size() - 1:
		var n: int = maxi(2, int(pts[i].distance_to(pts[i + 1]) / 0.6))
		for k in n:
			smooth.append(pts[i].lerp(pts[i + 1], float(k) / n))
	smooth.append(pts[pts.size() - 1])
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var per := 14
	for i2 in smooth.size():
		var d: Vector3 = (smooth[mini(i2 + 1, smooth.size() - 1)] - smooth[maxi(i2 - 1, 0)]).normalized()
		var side: Vector3 = d.cross(Vector3.UP).normalized()
		var up: Vector3 = side.cross(d).normalized()
		for k2 in per:
			var inner: bool = k2 >= 7
			var a: float = PI * (k2 if not inner else 13 - k2) / 6.0
			var r: float = 0.30 if inner else 0.42 + 0.02 * sin(i2 * 2.1 + k2)
			verts.append(smooth[i2] + side * cos(a) * r + up * (sin(a) * r * 0.9 + 0.02))
			uvs.append(Vector2(k2, i2))
	for i3 in smooth.size() - 1:
		for k3 in per:
			var a2: int = i3 * per + k3
			var b2: int = i3 * per + (k3 + 1) % per
			idx.append_array(PackedInt32Array([a2, a2 + per, b2, b2, a2 + per, b2 + per]))
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.build(verts, uvs, idx)
	mi.material_override = _stone
	add_child(mi)
	# hangers up into the roof
	for i4 in range(1, smooth.size() - 1, 5):
		WorldProps.part(self, MeshKit.column([[0.3, 0.16, 0.10], [0.8, 0.09, 0.07], [5.0, 0.16, 0.14]], 7), _stone, smooth[i4])


func plug(at: Vector3, r: Dictionary, act: Callable) -> Interactable:
	var b := Node3D.new()
	b.position = at
	add_child(b)
	var shell := Mats.toon(Color(0.96, 0.70, 0.56), {"color2": Color(0.98, 0.90, 0.78), "gradient": 1.0, "outline": 0.012, "double_sided": true, "emission": Color(0.12, 0.06, 0.04)})
	WorldProps.part(b, MeshKit.ring(0.62, 0.62, Vector2(0.16, 0.14), 22, 7), _stone, Vector3(0, 0.05, 0))
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.12, -0.55)
	b.add_child(lid)
	WorldProps.part(lid, _scallop(), shell, Vector3(0, 0, 0))
	var it := Interactable.new("Pull up the shell", 2.4, Callable())
	it.position = Vector3(0, 0.7, 0)
	it.set_meta("sunken", true)
	b.add_child(it)
	r["lid"] = lid
	it.action = func() -> void:
		it.enabled = false
		Sfx.play("pop", -3.0, 0.5)
		create_tween().tween_property(lid, "rotation:x", -1.9, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		act.call()
	r["plug"] = it
	return it


## Opens a plug at once, silently (a dungeon come back to).
func unplug(r: Dictionary) -> void:
	(r["plug"] as Interactable).enabled = false
	(r["lid"] as Node3D).rotation.x = -1.9
	r["fed"] = true


static func _scallop() -> Mesh:
	return WorldProps.mesh("shore_scallop", func() -> Mesh:
		var verts := PackedVector3Array([Vector3.ZERO])
		var uvs := PackedVector2Array([Vector2.ZERO])
		var idx := PackedInt32Array()
		var n := 36
		for j in range(1, 6):
			for i in n + 1:
				var a: float = lerpf(-1.35, 1.35, float(i) / n)
				var r: float = j / 5.0 * (1.12 + 0.05 * cos(a * 13.0))
				verts.append(Vector3(sin(a) * r * 0.72, 0.20 * sin(j / 5.0 * PI * 0.62) + 0.030 * cos(a * 13.0) * j / 5.0, cos(a) * r))
				uvs.append(Vector2(float(i) / n, j / 5.0))
		for i2 in n:
			idx.append_array(PackedInt32Array([0, i2 + 1, i2 + 2]))
		for j2 in 4:
			for i3 in n:
				var q: int = 1 + j2 * (n + 1) + i3
				idx.append_array(PackedInt32Array([q, q + n + 1, q + 1, q + 1, q + n + 1, q + n + 2]))
		return MeshKit.build(verts, uvs, idx))


func fork(at: Vector3, a: Dictionary, b: Dictionary, reach: float = 2.6) -> Dictionary:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var bronze := Mats.toon(Color(0.38, 0.62, 0.52), {"color2": Color(0.86, 0.64, 0.34), "gradient": 1.0, "outline": 0.012, "spec": 0.5, "double_sided": true})
	WorldProps.part(n, MeshKit.column([[-1.5, 0.05, 0.05], [0.5, 0.07, 0.07]], 8), bronze)
	WorldProps.part(n, MeshKit.ring(0.24, 0.24, Vector2(0.04, 0.04), 16, 6), bronze, Vector3(0, -1.5, 0))
	var fin := Node3D.new()
	n.add_child(fin)
	# a fish: its nose says which way the air is going
	WorldProps.part(fin, MeshKit.tube(PackedVector3Array([Vector3(0, -0.72, 0.72), Vector3(0, -0.70, 0.45), Vector3(0, -0.70, 0.05), Vector3(0, -0.70, -0.45)]), [Vector2(0.03, 0.04), Vector2(0.11, 0.21), Vector2(0.10, 0.23), Vector2(0.03, 0.05)], 10), bronze)
	WorldProps.part(fin, MeshKit.tube(PackedVector3Array([Vector3(0, -0.70, -0.42), Vector3(0, -0.70, -0.78)]), [Vector2(0.02, 0.05), Vector2(0.02, 0.27)], 7), bronze)
	for sx: float in [-1.0, 1.0]:
		WorldProps.part(fin, WorldProps.ball(), Mats.toon(Color(1.0, 0.86, 0.45), {"emission": Color(0.9, 0.6, 0.15), "outline": 0.0}), Vector3(sx * 0.09, -0.64, 0.50), Vector3.ONE * 0.045)
	var f: Dictionary = {"node": n, "fin": fin, "a": a, "b": b, "side": 0}
	var it := Interactable.new("Turn the bronze fish", reach, func() -> void:
		f["side"] = 1 - int(f["side"])
		Sfx.play("stone", -9.0, 1.7)
		_aim(f))
	it.position = Vector3(0, -1.0, 0)
	it.set_meta("sunken", true)
	n.add_child(it)
	f["it"] = it
	forks.append(f)
	_aim(f, true)
	return f


func _aim(f: Dictionary, now: bool = false) -> void:
	var r: Dictionary = f["a"] if int(f["side"]) == 0 else f["b"]
	var pts: PackedVector3Array = r["pts"]
	var d: Vector3 = pts[1] - pts[0]
	var yaw: float = atan2(d.x, d.z)
	var fin: Node3D = f["fin"]
	if now:
		fin.rotation.y = yaw
	else:
		create_tween().tween_property(fin, "rotation:y", fin.rotation.y + angle_difference(fin.rotation.y, yaw), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func cup(at: Vector3, seconds: float, rise: float = 1.7) -> Dictionary:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var bronze := Mats.toon(Color(0.80, 0.56, 0.30), {"color2": Color(0.36, 0.60, 0.50), "gradient": 1.0, "outline": 0.014, "spec": 0.5, "double_sided": true})
	WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(0, 1.30, 0), Vector3(0, 1.22, 0), Vector3(0, 0.90, 0), Vector3(0, 0.35, 0), Vector3(0, 0.0, 0), Vector3(0, -0.08, 0)]), [0.05, 0.36, 0.62, 0.74, 0.84, 0.92], 22, Vector3.RIGHT, true, false), bronze)
	WorldProps.part(n, MeshKit.ring(0.92, 0.92, Vector2(0.06, 0.07), 26, 6), bronze, Vector3(0, -0.06, 0))
	WorldProps.part(n, MeshKit.ring(0.72, 0.72, Vector2(0.03, 0.04), 24, 5), bronze, Vector3(0, 0.45, 0))
	var line := PackedVector3Array([Vector3(0, 1.3, 0), Vector3(0, 7.0, 0)])
	ShoreKit.chain(n, line, 0.12)
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.albedo_color = Color(0.80, 0.98, 1.0, 0.5)
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.cull_mode = BaseMaterial3D.CULL_DISABLED
	var disc: MeshInstance3D = WorldProps.part(n, WorldProps.mesh("shore_disc", func() -> Mesh: return MeshKit.column([[0.0, 1.0, 1.0], [0.01, 1.0, 1.0]], 24)), shine, Vector3(0, 0.0, 0), Vector3(0.7, 1, 0.7))
	var c: Dictionary = {"node": n, "y": at.y, "rise": rise, "level": 0.0, "drain": seconds, "fed": false, "disc": disc, "held": false}
	cups.append(c)
	return c


func pocket(at: Vector3, r: float, y: float, seconds: float = 4.0) -> Dictionary:
	var shine := StandardMaterial3D.new()
	shine.albedo_color = Color(0.72, 0.95, 1.0, 0.40)
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.emission_enabled = true
	shine.emission = Color(0.20, 0.45, 0.48)
	shine.roughness = 0.1
	shine.cull_mode = BaseMaterial3D.CULL_DISABLED
	var disc: MeshInstance3D = WorldProps.part(self, WorldProps.mesh("shore_disc", func() -> Mesh: return MeshKit.column([[0.0, 1.0, 1.0], [0.01, 1.0, 1.0]], 24)), shine, Vector3(at.x, y, at.z), Vector3(r + 2.0, 1, r + 2.0))
	disc.visible = false
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.position = Vector3(at.x, y + 0.6, at.z)
	light.light_color = Color(0.6, 1.0, 0.95)
	light.omni_range = 7.0
	light.light_energy = 0.0
	add_child(light)
	var p: Dictionary = {"at": at, "r": r, "y": y, "level": 0.0, "fill": seconds, "fed": false, "disc": disc, "light": light}
	pockets.append(p)
	return p


## What a fork is sending its air along just now.
func _next(to: Variant) -> void:
	if to == null:
		return
	var d: Dictionary = to
	if d.has("side"):
		var r: Dictionary = d["a"] if int(d["side"]) == 0 else d["b"]
		r["now"] = true
	else:
		d["fed"] = true


func settled() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = WorldProps.mesh("shore_bubble", func() -> Mesh:
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 8
		s.rings = 4
		return s)
	_mm.instance_count = maxi(1, _count)
	for i in _mm.instance_count:
		_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -90, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = Mats.toon(Color(0.86, 0.98, 1.0), {"emission": Color(0.30, 0.55, 0.60), "rim": 1.0, "rim_color": Color.WHITE, "outline": 0.0, "spec": 1.0})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 200.0
	add_child(mi)


static func along(pts: PackedVector3Array, d: float) -> Vector3:
	for i in pts.size() - 1:
		var l: float = pts[i].distance_to(pts[i + 1])
		if d <= l:
			return pts[i].lerp(pts[i + 1], d / maxf(l, 0.001))
		d -= l
	return pts[pts.size() - 1]


func _physics_process(delta: float) -> void:
	for c: Dictionary in cups:
		c["fed"] = false
	for p: Dictionary in pockets:
		p["fed"] = false
	for r: Dictionary in runs:
		r["on"] = bool(r["fed"]) or bool(r.get("now", false))
		r["now"] = false
	for r2: Dictionary in runs:
		if r2["on"]:
			if not r2["was"]:
				r2["front"] = 0.0
			r2["tail"] = 0.0
			r2["front"] = minf(float(r2["len"]), float(r2["front"]) + PACE * delta)
		else:
			# cut off: what is in it runs on and out
			r2["tail"] = minf(float(r2["len"]), float(r2["tail"]) + PACE * delta)
			r2["front"] = minf(float(r2["len"]), float(r2["front"]) + PACE * delta) if float(r2["front"]) > 0.0 else 0.0
			if float(r2["tail"]) >= float(r2["front"]):
				r2["front"] = 0.0
				r2["tail"] = 0.0
		r2["was"] = r2["on"]
		if float(r2["front"]) >= float(r2["len"]) and float(r2["tail"]) < float(r2["len"]):
			_next(r2["to"])
	for c2: Dictionary in cups:
		var lv: float = float(c2["level"])
		if c2["held"]:
			lv = 1.0
		elif c2["fed"]:
			lv = minf(1.0, lv + delta / 2.6)
		else:
			lv = maxf(0.0, lv - delta / float(c2["drain"]))
		if lv >= 1.0 and float(c2["level"]) < 1.0 and is_inside_tree():
			Sfx.play("ring", -6.0, 0.8)
		c2["level"] = lv
		(c2["node"] as Node3D).position.y = float(c2["y"]) + float(c2["rise"]) * smoothstep(0.0, 1.0, lv)
		(c2["disc"] as Node3D).position.y = lerpf(1.0, 0.02, lv)
		(c2["disc"] as Node3D).visible = lv > 0.02
	for p2: Dictionary in pockets:
		if (p2["fed"] or p2.get("always", false)) and float(p2["level"]) < 1.0:
			p2["level"] = minf(1.0, float(p2["level"]) + delta / float(p2["fill"]))
		(p2["disc"] as Node3D).visible = float(p2["level"]) > 0.0
		(p2["disc"] as Node3D).position.y = float(p2["y"]) + 1.6 * (1.0 - float(p2["level"]))
		(p2["light"] as OmniLight3D).light_energy = 1.8 * float(p2["level"])


func _process(delta: float) -> void:
	_t += delta
	if _mm == null:
		return
	var near := 99.0
	var ember := get_tree().get_first_node_in_group("player") as Node3D
	for r: Dictionary in runs:
		var n: int = r["n"]
		var first: int = r["first"]
		var front: float = r["front"]
		if front <= 0.0:
			if r.get("shown", true):
				r["shown"] = false
				for i in n:
					_mm.set_instance_transform(first + i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -90, 0)))
			continue
		r["shown"] = true
		var l: float = r["len"]
		var pts: PackedVector3Array = r["pts"]
		if ember != null:
			near = minf(near, ember.global_position.distance_to(global_position + pts[0]))
		for i2 in n:
			var d: float = fposmod(l * i2 / n + _t * PACE * (0.85 + 0.3 * float((i2 * 7) % 5) / 5.0), l)
			var ok: bool = d < front and d > float(r["tail"])
			var p: Vector3 = along(pts, d)
			var ph: float = i2 * 2.4
			p += Vector3(sin(_t * 5.0 + ph) * 0.13, 0.08 + sin(ph * 1.7) * 0.07, cos(_t * 4.3 + ph) * 0.13)
			var sc: float = (0.09 + 0.10 * absf(sin(ph * 3.1))) if ok else 0.001
			_mm.set_instance_transform(first + i2, Transform3D(Basis.IDENTITY.scaled(Vector3(sc * 1.2, sc * 0.85, sc * 1.2)), p))
	_hum -= delta
	if near < 14.0 and _hum <= 0.0:
		_hum = randf_range(0.25, 0.6)
		Sfx.play("pop", lerpf(-19.0, -30.0, near / 14.0), randf_range(0.6, 1.3))
