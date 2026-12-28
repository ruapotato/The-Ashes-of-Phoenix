class_name HeartwoodProps
extends RefCounted
## The things in the Heartwood that do something when they are struck, burnt or hatched beside.


## A plug of dead nests jammed in a way: any fire takes it, for good.
class DeadNest extends StaticBody3D:
	signal burnt

	var _gone := false
	var half: Vector3

	func _init(size: Vector3) -> void:
		half = size * 0.5
		add_to_group("flare_target")
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		cs.position.y = size.y * 0.5
		add_child(cs)
		var g := RandomNumberGenerator.new()
		g.seed = 12
		var straw: ShaderMaterial = HeartwoodKit._no_near_line(WorldProps.mat("nest").duplicate())      # (they stick out past the box, and the camera gets in among them)
		for i in 11:
			var mi := MeshInstance3D.new()
			mi.mesh = HeartwoodKit._nest_mesh()
			mi.material_override = straw
			mi.position = Vector3(g.randf_range(-0.8, 0.8) * half.x, size.y * (i + 0.3) / 12.0, g.randf_range(-0.5, 0.5) * half.z)
			mi.scale = Vector3.ONE * g.randf_range(0.8, 1.35)
			mi.rotation = Vector3(g.randf_range(-1.2, 1.2), g.randf() * TAU, g.randf_range(-1.2, 1.2))
			add_child(mi)

	func on_flare(at: Vector3) -> void:
		var l: Vector3 = (to_local(at) - Vector3(0, half.y, 0)).abs()
		if _gone or l.x > half.x + 1.6 or l.y > half.y + 1.4 or l.z > half.z + 1.6:
			return
		_gone = true
		remove_from_group("flare_target")
		Sfx.play("flame", -2.0, 0.8)
		var fire := OmniLight3D.new()
		fire.light_color = Color(1.0, 0.55, 0.2)
		fire.light_energy = 5.0
		fire.omni_range = 9.0
		fire.position = Vector3(0, half.y, 0.6)
		add_child(fire)
		var puff: CPUParticles3D = FoeKit.motes(Color(1.0, 0.6, 0.25), 60, 3.0, 0.16, 0.9)
		puff.position.y = half.y
		puff.emission_sphere_radius = half.x
		add_child(puff)
		puff.emitting = true
		var tw := create_tween()
		for c in get_children():
			if c is MeshInstance3D:
				tw.parallel().tween_property(c, "scale", Vector3.ONE * 0.02, 0.7).set_delay(randf() * 0.4)
		tw.tween_callback(func() -> void:
			burnt.emit()
			queue_free())

	func clear() -> void:
		_gone = true
		queue_free()


## A night-lamp of the old birds, cold. A hatching anywhere near it wakes it, and so does any other fire.
class ColdLamp extends StaticBody3D:
	signal woke

	var lit := false
	var reach := 4.2
	var _glass: ShaderMaterial
	var _light: OmniLight3D

	func _init(p_reach: float = 4.2) -> void:
		reach = p_reach
		add_to_group("flare_target")
		var stem := Mats.toon(Color(0.24, 0.22, 0.24), {"outline": 0.012, "grain": 0.4, "grain_scale": 5.0})
		_glass = Mats.toon(Color(0.42, 0.50, 0.56), {"emission": Color(0.02, 0.04, 0.06), "outline": 0.010, "spec": 0.8})
		WorldProps.part(self, MeshKit.column([[0.0, 0.42, 0.42], [0.10, 0.26, 0.26], [0.5, 0.12, 0.12], [1.05, 0.10, 0.10], [1.20, 0.26, 0.26]], 11), stem)
		WorldProps.part(self, MeshKit.column([[1.18, 0.10, 0.10], [1.28, 0.27, 0.27], [1.50, 0.34, 0.34], [1.74, 0.27, 0.27], [1.95, 0.12, 0.12], [2.02, 0.02, 0.02]], 14), _glass)
		for k in 5:
			var a: float = TAU * k / 5.0
			var o := Vector3(cos(a), 0, sin(a))
			WorldProps.part(self, MeshKit.tube(PackedVector3Array([o * 0.24 + Vector3(0, 1.16, 0), o * 0.38 + Vector3(0, 1.5, 0), o * 0.27 + Vector3(0, 1.8, 0), Vector3(0, 2.1, 0)]), [0.03, 0.028, 0.024, 0.03], 5), stem)
		WorldProps.cyl(self, 0.34, 2.0)
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.76, 0.42)
		_light.light_energy = 0.0
		_light.omni_range = 11.0
		_light.position.y = 1.6
		add_child(_light)

	func on_flare(at: Vector3) -> void:
		if not lit and at.distance_to(global_position + Vector3(0, 1.0, 0)) < reach:
			light_up(false)
			woke.emit()

	func light_up(quiet: bool) -> void:
		lit = true
		_glass.set_shader_parameter("emission", Color(2.4, 1.4, 0.5))
		_glass.set_shader_parameter("albedo", Color(1.0, 0.8, 0.5))
		if quiet:
			_light.light_energy = 2.6
		else:
			Sfx.play("ring", -10.0, 0.7)
			create_tween().tween_property(_light, "light_energy", 2.6, 0.8)


## One of the five wooden songbirds in the Choir: strike it, or put any fire to it, and it sings its note.
class SongBird extends StaticBody3D:
	signal sang(which: int)

	const PITCH: Array[float] = [0.50, 0.595, 0.707, 0.841, 1.0]

	var which: int
	var _mat: ShaderMaterial
	var _halo: ShaderMaterial
	var _light: OmniLight3D
	var _body: Node3D
	var _busy := 0.0

	func _init(p_which: int, tall: float) -> void:
		which = p_which
		add_to_group("flare_target")
		var hue: Color = Color.from_hsv(0.02 + 0.115 * which, 0.62, 0.95)
		var post := Mats.toon(Color(0.36, 0.22, 0.13), {"outline": 0.012, "grain": 0.45, "grain_scale": 5.0})
		_mat = Mats.toon(hue.lerp(Color(0.55, 0.38, 0.24), 0.45), {"outline": 0.012, "grain": 0.35, "grain_scale": 9.0})
		_halo = Mats.toon(hue, {"emission": hue * 0.10, "outline": 0.0})
		WorldProps.part(self, MeshKit.column([[0.0, 0.50, 0.50], [0.16, 0.34, 0.34], [tall * 0.6, 0.24, 0.24], [tall - 0.1, 0.22, 0.22], [tall, 0.36, 0.36]], 12), post)
		for k in which + 1:
			WorldProps.part(self, MeshKit.ring(0.27, 0.27, Vector2(0.035, 0.03), 18, 6), _halo, Vector3(0, tall - 0.32 - 0.15 * k, 0))
		_body = Node3D.new()
		_body.position.y = tall
		add_child(_body)
		WorldProps.part(_body, WorldProps.ball(), _mat, Vector3(0, 0.30, -0.02), Vector3(0.23, 0.26, 0.34))
		WorldProps.part(_body, WorldProps.ball(), _mat, Vector3(0, 0.60, 0.20), Vector3(0.17, 0.17, 0.18))
		WorldProps.part(_body, MeshKit.gem(4, 0.5, 1.3, 0.2, 0.05), WorldProps.mat("gold"), Vector3(0, 0.58, 0.38), Vector3(0.10, 0.17, 0.10), Vector3(PI * 0.5, 0, 0))
		WorldProps.part(_body, MeshKit.tube(PackedVector3Array([Vector3(0, 0.34, -0.26), Vector3(0, 0.44, -0.52), Vector3(0, 0.62, -0.78)]), [Vector2(0.14, 0.05), Vector2(0.12, 0.03), Vector2(0.17, 0.015)], 7), _mat)
		for sx: float in [-1.0, 1.0]:
			WorldProps.part(_body, WorldProps.ball(), Mats.toon(Color(0.05, 0.03, 0.03), {"outline": 0.0, "spec": 1.0}), Vector3(sx * 0.13, 0.64, 0.29), Vector3(0.03, 0.035, 0.03))
			WorldProps.part(_body, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.18, 0.40, 0.10), Vector3(sx * 0.26, 0.34, -0.14), Vector3(sx * 0.17, 0.36, -0.42)]), [Vector2(0.03, 0.08), Vector2(0.035, 0.13), Vector2(0.01, 0.02)], 7, Vector3.RIGHT), _mat)
		WorldProps.cyl(self, 0.42, tall + 0.7)
		_light = OmniLight3D.new()
		_light.light_color = hue
		_light.light_energy = 0.0
		_light.omni_range = 6.0
		_light.position = Vector3(0, tall + 0.9, 0.5)
		add_child(_light)

	func take_hit(_from: Node3D, _dmg: int) -> void:
		_tap()

	func on_flare(at: Vector3) -> void:
		if at.distance_to(global_position + Vector3(0, 1.0, 0)) < 1.3:
			_tap()

	func _tap() -> void:
		if _busy <= 0.0:
			sang.emit(which)

	## The note, and the light that goes with it.
	func sing(sour: bool = false) -> void:
		_busy = 0.35
		Sfx.play("ring", -4.0, PITCH[which] * (0.94 if sour else 1.0))
		var tw := create_tween()
		_light.light_energy = 4.0
		_halo.set_shader_parameter("emission", _light.light_color * 3.0)
		_mat.set_shader_parameter("emission", _light.light_color * 0.9)
		tw.tween_property(_light, "light_energy", 0.0, 0.55)
		tw.parallel().tween_property(_body, "rotation:x", -0.35, 0.1)
		tw.tween_property(_body, "rotation:x", 0.0, 0.18)
		tw.tween_callback(func() -> void:
			_halo.set_shader_parameter("emission", _light.light_color * 0.10)
			_mat.set_shader_parameter("emission", Color(0, 0, 0)))

	func _process(delta: float) -> void:
		_busy = maxf(0.0, _busy - delta)


## A tap in the heart of the tree: a great wooden wheel on a spout. `turn()` lets the sap go.
static func tap_wheel(host: HeartwoodKit, pos: Vector3, yaw: float) -> Node3D:
	var n := StaticBody3D.new()
	n.position = pos
	n.rotation.y = yaw
	host._root.add_child(n)
	var w: ShaderMaterial = host.wood("sap")
	WorldProps.part(n, MeshKit.column([[0.0, 0.95, 0.80], [0.3, 0.66, 0.60], [1.3, 0.52, 0.50], [2.2, 0.62, 0.56], [2.6, 0.30, 0.30]], 14), w)
	WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(0, 1.7, 0.2), Vector3(0, 1.75, 0.9), Vector3(0, 1.5, 1.35)]), [0.24, 0.20, 0.17], 10), w)
	var wheel := Node3D.new()
	wheel.name = "Wheel"
	wheel.position = Vector3(0, 2.35, 0.72)
	n.add_child(wheel)
	WorldProps.part(wheel, MeshKit.ring(0.62, 0.62, Vector2(0.075, 0.075), 24), WorldProps.mat("gold"), Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for k in 3:
		WorldProps.part(wheel, MeshKit.tube(PackedVector3Array([Vector3(-0.62, 0, 0), Vector3(0.62, 0, 0)]), [0.05, 0.05], 7), w, Vector3.ZERO, Vector3.ONE, Vector3(0, 0, k * PI / 3.0))
	WorldProps.cyl(n, 0.8, 2.6)
	return n


## Sap running from a tap's spout, once it is open.
static func tap_stream(n: Node3D) -> void:
	var m := Mats.toon(Color(1.0, 0.58, 0.14), {"color2": Color(1.0, 0.78, 0.30), "gradient": 1.0, "emission": Color(1.6, 0.62, 0.08), "outline": 0.0, "spec": 1.0})
	WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(0, 1.5, 1.3), Vector3(0, 1.3, 1.55), Vector3(0, 0.6, 1.66), Vector3(0, 0.02, 1.68)]), [0.15, 0.13, 0.11, 0.20], 9), m)
	WorldProps.part(n, MeshKit.column([[0.0, 0.62, 0.55], [0.03, 0.50, 0.44], [0.05, 0.2, 0.2]], 16), m, Vector3(0, 0.0, 1.68))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.22)
	l.light_energy = 2.2
	l.omni_range = 9.0
	l.position = Vector3(0, 1.4, 1.9)
	n.add_child(l)


## An amber boulder with something in it that was alive when the sap reached it.
static func amber(host: HeartwoodKit, pos: Vector3, s: float, what: String, yaw: float = 0.0) -> void:
	var n := StaticBody3D.new()
	n.position = pos
	n.rotation.y = yaw
	host._root.add_child(n)
	var gum := StandardMaterial3D.new()
	gum.albedo_color = Color(1.0, 0.56, 0.12, 0.42)
	gum.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gum.emission_enabled = true
	gum.emission = Color(0.55, 0.22, 0.02)
	gum.roughness = 0.08
	WorldProps.part(n, MeshKit.blob(int(pos.x * 7.0) + 3, 0.16, 1.1, 0.25), gum, Vector3(0, s * 0.72, 0), Vector3(s * 0.9, s, s * 0.8))
	var dark := Mats.toon(Color(0.20, 0.08, 0.04), {"outline": 0.0})
	match what:
		"feather":
			WorldProps.part(n, MeshKit.tube(MeshKit.bezier(Vector3(-0.2, 0.25, 0) * s, Vector3(-0.1, 0.6, 0.05) * s, Vector3(0.05, 0.95, 0.05) * s, Vector3(0.25, 1.35, 0) * s, 9), [Vector2(0.01, 0.01), Vector2(0.04, 0.01), Vector2(0.09, 0.01), Vector2(0.12, 0.01), Vector2(0.13, 0.01), Vector2(0.12, 0.01), Vector2(0.09, 0.01), Vector2(0.05, 0.01), Vector2(0.03, 0.01), Vector2(0.005, 0.005)], 6), Mats.toon(Color(0.95, 0.22, 0.04), {"emission": Color(0.9, 0.2, 0.02), "outline": 0.0}))
		"beetle":
			WorldProps.part(n, WorldProps.ball(), dark, Vector3(0, 0.75, 0) * s, Vector3(0.22, 0.14, 0.32) * s)
			for k in 6:
				var sx: float = -1.0 if k < 3 else 1.0
				WorldProps.part(n, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.18, 0.75, (k % 3 - 1) * 0.16) * s, Vector3(sx * 0.36, 0.86, (k % 3 - 1) * 0.22) * s, Vector3(sx * 0.44, 0.62, (k % 3 - 1) * 0.28) * s]), [0.02, 0.018, 0.01], 4), dark)
		_:
			WorldProps.part(n, HeartwoodKit._nest_mesh(), dark, Vector3(0, 0.5, 0) * s, Vector3.ONE * 0.45 * s)
	WorldProps.cyl(n, s * 0.8, s * 1.7)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.2)
	l.light_energy = 1.1
	l.omni_range = 5.0
	l.position = Vector3(0, s * 1.2, s)
	n.add_child(l)
