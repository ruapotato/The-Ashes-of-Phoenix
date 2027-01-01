class_name SunreachRoom
extends Interior
## The insides of four houses in Sunreach, entered from the city (SunreachCity.DOORS) and left onto the same step.
##   sr_star      Isolde's round tower: the telescope, a map of the sky on the floor. By night it shows what is still hidden
##   sr_inn       the Long Table's front room: Bettina, soup, and a bed until evening or morning
##   sr_foundry   Greta's hall: a pit with a mould in it, a crucible, bells in a row that can be rung
##   sr_dyer      Sella's mother Ines, among yarn, who tells about the red
## The door is in the +Z wall. Unlike a Hearthvale hut each has a shape of its own: `_size` for the square ones.

const SIZES := {"sr_inn": Vector3(9.6, 3.2, 7.4), "sr_foundry": Vector3(12.0, 5.6, 9.0), "sr_dyer": Vector3(7.0, 2.9, 6.2), "sr_star": Vector3(8.4, 4.6, 8.4)}

var _size: Vector3
var _soup_said := false


func _init(p_id: String) -> void:
	_size = SIZES[p_id]
	super(p_id)
	set_meta("music", "town")
	match p_id:
		"sr_star":
			_star()
		"sr_inn":
			_inn()
		"sr_foundry":
			_foundry()
		"sr_dyer":
			_dyer()


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.15, _size.z * 0.5 - 1.5), PI]


func _room() -> void:
	if id == "sr_star":
		_round_room()
		return
	var w: float = _size.x
	var h: float = _size.y
	var d: float = _size.z
	var wall_mat: ShaderMaterial = {"sr_inn": Mats.toon(Color(0.95, 0.86, 0.68), {"kind": "plaster", "outline": 0.0, "grain": 0.18, "grain_scale": 3.0, "shade_soft": 0.12}), "sr_foundry": SunreachBuild.mat("soot"), "sr_dyer": Mats.toon(Color(0.90, 0.72, 0.64), {"kind": "plaster", "outline": 0.0, "grain": 0.18, "grain_scale": 3.0, "shade_soft": 0.12})}[id]
	var floor_mat: ShaderMaterial = Mats.toon(Color(0.50, 0.46, 0.44), {"kind": "flags", "outline": 0.0, "tile_size": 0.9, "grain": 0.35, "grain_scale": 2.0}) if id == "sr_foundry" else Mats.toon(Color(0.54, 0.37, 0.23), {"kind": "wood", "unit": 0.27, "outline": 0.0})
	var b := body(Vector3.ZERO)
	WorldProps.part(b, MeshKit.round_box(Vector3(w + 1.0, 0.4, d + 1.0), 0.02), floor_mat, Vector3(0, -0.2, 0))
	WorldProps.collider(b, Vector3(w + 1.0, 0.4, d + 1.0), Vector3(0, -0.2, 0))
	for s: Array in [[Vector3(w + 1.0, h, 0.5), Vector3(0, h * 0.5, -d * 0.5 - 0.25)], [Vector3(w + 1.0, h, 0.5), Vector3(0, h * 0.5, d * 0.5 + 0.25)], [Vector3(0.5, h, d), Vector3(-w * 0.5 - 0.25, h * 0.5, 0)], [Vector3(0.5, h, d), Vector3(w * 0.5 + 0.25, h * 0.5, 0)]]:
		WorldProps.part(b, MeshKit.round_box(s[0], 0.02, 0.0), wall_mat, s[1]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		WorldProps.collider(b, (s[0] as Vector3) + Vector3(0, 3.0, 0), (s[1] as Vector3) + Vector3(0, 1.5, 0))
	# posts, a skirting, the beams and the boards they carry
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 0.0, 1.0]:
			SunreachBuild.bx(b, Vector3(0.26, h, 0.26), Vector3(sx * (w * 0.5 - 0.08), h * 0.5, sz * (d * 0.5 - 0.08)), _wood)
		SunreachBuild.bx(b, Vector3(0.1, 0.22, d), Vector3(sx * (w * 0.5 - 0.03), 0.11, 0), _dark)
	SunreachBuild.bx(b, Vector3(w, 0.22, 0.1), Vector3(0, 0.11, -d * 0.5 + 0.03), _dark)
	var beams: int = int(w / 1.9)
	for k in beams:
		SunreachBuild.bx(b, Vector3(0.24, 0.28, d), Vector3(((k + 0.5) / beams - 0.5) * w, h - 0.1, 0), _wood)
	WorldProps.part(b, MeshKit.round_box(Vector3(w + 0.6, 0.12, d + 0.6), 0.01), _dark, Vector3(0, h + 0.1, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lid(b, h)
	_front_door(d * 0.5)
	for sx2: float in [-1.0, 1.0]:
		_pane(b, Vector3(sx2 * (w * 0.5 - 0.02), 1.6, d * 0.12), -sx2 * PI * 0.5)
	_pane(b, Vector3(w * 0.32, 1.6, d * 0.5 - 0.02), PI)
	_lamps_up(h)


func _round_room() -> void:
	var r: float = _size.x * 0.5
	var h: float = 3.4
	var b := body(Vector3.ZERO)
	WorldProps.part(b, MeshKit.column([[-0.3, r + 0.5, r + 0.5], [0.0, r + 0.5, r + 0.5]], 32), Mats.toon(Color(0.24, 0.28, 0.42), {"kind": "paint", "outline": 0.0, "grain": 0.3, "grain_scale": 3.0}))
	WorldProps.cyl(b, r + 0.5, 0.3, Vector3(0, -0.3, 0))
	var white := Mats.toon(Color(0.80, 0.82, 0.90), {"kind": "plaster", "outline": 0.0, "grain": 0.16, "grain_scale": 3.0, "shade_soft": 0.12})
	var n := 18
	var wide: float = 2.0 * (r + 0.25) * tan(PI / n) + 0.12
	for k in n:
		var a: float = TAU * k / n
		WorldProps.part(b, MeshKit.round_box(Vector3(wide, h + 0.4, 0.5), 0.03, 0.0, 2), white, Vector3(sin(a) * (r + 0.25), h * 0.5, cos(a) * (r + 0.25)), Vector3.ONE, Vector3(0, a, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		WorldProps.collider(b, Vector3(wide, h + 5.0, 0.5), Vector3(sin(a) * (r + 0.25), h * 0.5 + 2.0, cos(a) * (r + 0.25)), Vector3(0, a, 0))
	WorldProps.part(b, MeshKit.ring(r - 0.04, r - 0.04, Vector2(0.14, 0.14), 36), _gold, Vector3(0, h, 0))
	WorldProps.part(b, MeshKit.ring(r - 0.03, r - 0.03, Vector2(0.12, 0.08), 36), _dark, Vector3(0, 0.12, 0))
	# the dome from inside: night blue, with stars nailed to it
	var prof: Array = []
	for k2 in 9:
		var t: float = PI * 0.5 * k2 / 8.0
		prof.append([h + sin(t) * 3.4, maxf(0.05, cos(t) * (r + 0.2))])
	WorldProps.part(b, VillageBuild.shell(prof, 28), Mats.toon(Color(0.12, 0.16, 0.34), {"kind": "plaster", "color2": Color(0.06, 0.07, 0.20), "gradient": 1.0, "outline": 0.0, "rim": 0.0, "grain": 0.2, "grain_scale": 2.0})).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spark := Mats.toon(Color(1.0, 0.86, 0.5), {"emission": Color(1.2, 0.9, 0.4), "outline": 0.0})
	for k3 in 60:
		var a3: float = k3 * 2.399
		var t3: float = 0.12 + 1.2 * fposmod(k3 * 0.618, 1.0)
		var p := Vector3(sin(a3) * cos(t3) * (r + 0.05), h + sin(t3) * 3.3, cos(a3) * cos(t3) * (r + 0.05))
		WorldProps.part(b, WorldProps.mesh("sr_gem", func() -> Mesh: return MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2)), spark, p, Vector3.ONE * (0.05 + 0.05 * float(k3 % 5 == 0)))
	_lid(b, h + 3.4)
	_front_door(r)
	for a4: float in [1.3, -1.3]:
		_pane(b, Vector3(sin(a4) * (r - 0.02), 1.6, cos(a4) * (r - 0.02)), a4 + PI)


## Nothing of the sun or the moon comes in through the roof.
func _lid(_b: Node3D, h: float) -> void:
	var lid := WorldProps.part(self, MeshKit.round_box(Vector3(_size.x + 2.6, h + 1.2, _size.z + 2.6), 0.02), _dark, Vector3(0, h * 0.5, 0))
	lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	lid.set_meta("nobake", true)


func _front_door(z: float) -> void:
	var d := body(Vector3(0, 0, z), PI)
	SunreachBuild.door(d, Vector3(0, 0, 0.06), {"sr_star": "28456b", "sr_inn": "3a6b5c", "sr_foundry": "4a2a1c", "sr_dyer": "a3282a"}[id], _wood)
	_rug(Vector3(0, 0, z - 1.1), 0.8, 0.5, Color(0.55, 0.42, 0.30))
	var out := Interactable.new("Go outside", 1.7, func() -> void:
		Sfx.play("stone", -12.0, 1.8)
		get_tree().call_group("main", "goto", "town"))
	out.position = Vector3(0, 1.1, 0.5)
	d.add_child(out)


func _pane(b: Node3D, p: Vector3, yaw: float) -> void:
	var night: bool = GameState.is_night()
	var glass := Mats.toon(Color(0.10, 0.14, 0.30) if night else Color(0.95, 0.95, 0.85), {"emission": Color(0.05, 0.08, 0.22) if night else Color(1.5, 1.4, 1.1), "outline": 0.0, "rim": 0.0})
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	b.add_child(n)
	WorldProps.part(n, MeshKit.round_box(Vector3(0.9, 1.1, 0.06), 0.01), glass)
	for q: Array in [[Vector3(0.06, 1.1, 0.1), Vector3.ZERO], [Vector3(0.9, 0.06, 0.1), Vector3(0, 0.1, 0)], [Vector3(1.14, 0.14, 0.16), Vector3(0, 0.6, 0)], [Vector3(1.24, 0.12, 0.3), Vector3(0, -0.6, 0.08)], [Vector3(0.12, 1.2, 0.14), Vector3(0.5, 0, 0)], [Vector3(0.12, 1.2, 0.14), Vector3(-0.5, 0, 0)]]:
		SunreachBuild.bx(n, q[0], q[1], _wood)
	if not night:
		var day := OmniLight3D.new()
		day.light_color = Color(1.0, 0.96, 0.86)
		day.light_energy = 0.8
		day.omni_range = 5.5
		day.position = Vector3(0, 0.1, 0.9)
		n.add_child(day)


func _lamps_up(h: float) -> void:
	var gem := Mats.toon(Color(1.0, 0.6, 0.15), {"emission": Color(2.4, 1.1, 0.25), "outline": 0.006})
	for sx: float in ([-1.0, 1.0] if _size.x > 8.0 else [0.0]):
		var p := Vector3(sx * _size.x * 0.24, h - 0.95, 0)
		WorldProps.part(self, MeshKit.tube(PackedVector3Array([p + Vector3(0, 0.85, 0), p + Vector3(0, 0.15, 0)]), [0.012, 0.012], 4), _iron)
		WorldProps.part(self, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2), gem, p, Vector3.ONE * 0.26)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.4)
		l.light_energy = 1.3
		l.omni_range = 8.5
		l.position = p - Vector3(0, 0.25, 0)
		add_child(l)


## A fireplace on the wall at x, z, looking along `yaw`.
func _fireplace(pos: Vector3, yaw: float, wide: float, high: float) -> StaticBody3D:
	var h := body(pos, yaw)
	SunreachBuild.bx(h, Vector3(2.0 * wide, 0.14, 1.4), Vector3(0, 0.07, 0.5), _stone)
	for sx: float in [-1.0, 1.0]:
		SunreachBuild.bx(h, Vector3(0.4, 1.3, 0.8), Vector3(sx * 0.8 * wide, 0.65, 0.35), _stone)
	SunreachBuild.bx(h, Vector3(2.2 * wide, 0.24, 1.0), Vector3(0, 1.42, 0.38), _stone)
	SunreachBuild.bx(h, Vector3(1.4 * wide, high - 1.4, 0.6), Vector3(0, 1.4 + (high - 1.4) * 0.5, 0.25), _stone)
	SunreachBuild.bx(h, Vector3(1.6 * wide, 1.3, 0.1), Vector3(0, 0.65, 0.05), Masonry.mat("dark"))
	WorldProps.collider(h, Vector3(2.2 * wide, 1.5, 0.95), Vector3(0, 0.75, 0.4))
	for k in 3:
		WorldProps.part(h, MeshKit.column([[-0.4, 0.09, 0.09], [0.4, 0.08, 0.08]], 6), _dark, Vector3(-0.2 + k * 0.2, 0.2 + (k % 2) * 0.12, 0.4), Vector3.ONE, Vector3(0.2 * k, 0.5 * k, PI / 2.0))
	_flames(h, Vector3(0, 0.22, 0.4), 0.6)
	_fire = OmniLight3D.new()
	_fire.light_color = Color(1.0, 0.58, 0.25)
	_fire.light_energy = 2.3
	_fire.omni_range = 9.0
	_fire.position = Vector3(0, 0.9, 1.2)
	h.add_child(_fire)
	return h


## A picture in a frame: `dots` = a chart of stars, otherwise a little landscape.
func _picture(pos: Vector3, yaw: float, size: Vector2, dots: bool, seed_: int) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	SunreachBuild.bx(n, Vector3(size.x + 0.14, size.y + 0.14, 0.05), Vector3.ZERO, _wood)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	if dots:
		SunreachBuild.bx(n, Vector3(size.x, size.y, 0.07), Vector3.ZERO, SunreachBuild.mat("1c2550"), Vector3.ZERO, 0.0)
		var last := Vector3.INF
		for k in 11:
			var p := Vector3(rng.randf_range(-0.42, 0.42) * size.x, rng.randf_range(-0.42, 0.42) * size.y, 0.045)
			WorldProps.part(n, WorldProps.mesh("sr_gem", func() -> Mesh: return MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2)), SunreachBuild.mat("f2dc90"), p, Vector3(0.05, 0.05, 0.02) * (1.0 + float(k % 3) * 0.5))
			if last != Vector3.INF and k % 4 != 0:
				WorldProps.part(n, MeshKit.tube(PackedVector3Array([last, p]), [0.007, 0.007], 4), SunreachBuild.mat("f2dc90"))
			last = p
	else:
		SunreachBuild.bx(n, Vector3(size.x, size.y, 0.07), Vector3.ZERO, SunreachBuild.mat("a8cfe0"), Vector3.ZERO, 0.0)
		WorldProps.part(n, WorldProps.ball(), SunreachBuild.mat("f2c23a"), Vector3(size.x * 0.22, size.y * 0.2, 0.035), Vector3(0.09, 0.09, 0.01))
		for k2 in 3:
			SunreachBuild.bx(n, Vector3(size.x * 0.98, size.y * (0.42 - k2 * 0.12), 0.02), Vector3(0, -size.y * (0.29 + k2 * 0.06), 0.035 + k2 * 0.008), SunreachBuild.mat(["6f9a78", "7da04e", "c9a04a"][(k2 + seed_) % 3]), Vector3.ZERO, 0.0)


## A tall case of books against a wall.
func _books(pos: Vector3, yaw: float, wide: float) -> void:
	var b := body(pos, yaw)
	SunreachBuild.bx(b, Vector3(wide, 2.1, 0.08), Vector3(0, 1.05, -0.14), _dark)
	for sx: float in [-1.0, 1.0]:
		SunreachBuild.bx(b, Vector3(0.08, 2.1, 0.36), Vector3(sx * wide * 0.5, 1.05, 0), _wood)
	for y in 4:
		SunreachBuild.bx(b, Vector3(wide, 0.06, 0.34), Vector3(0, 0.1 + y * 0.62, 0), _wood)
		if y == 3:
			break
		var x: float = -wide * 0.5 + 0.12
		var k := 0
		while x < wide * 0.5 - 0.1:
			if (k * 5 + y * 3) % 11 == 7:
				WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(x + 0.1, 0.2 + y * 0.62, -0.08), Vector3(x + 0.1, 0.2 + y * 0.62, 0.14)]), [0.06, 0.06], 8), SunreachBuild.mat("f4efe2"))
				x += 0.22
			else:
				SunreachBuild.bx(b, Vector3(0.08, 0.32 + 0.04 * (k % 4), 0.22), Vector3(x, 0.30 + 0.02 * (k % 4) + y * 0.62, 0.0), SunreachBuild.mat(["9c2f26", "35556e", "4f7a45", "b5852f", "5b3f70"][(k * 3 + y) % 5]), Vector3(0, 0, 0.12 if k % 6 == 5 else 0.0), 0.0)
				x += 0.105
			k += 1
	WorldProps.collider(b, Vector3(wide, 2.1, 0.4), Vector3(0, 1.05, 0))


# ---------------------------------------------------------------- the star house

func _star() -> void:
	# rings of brass let into the floor: the roads the planets take
	var f := body(Vector3.ZERO)
	for k in 4:
		WorldProps.part(f, MeshKit.ring(0.8 + k * 0.72, 0.8 + k * 0.72, Vector2(0.03, 0.012), 40), _gold, Vector3(0, 0.005, 0))
		WorldProps.part(f, WorldProps.ball(), SunreachBuild.mat(["d9a531", "b0452e", "4f8a4a", "3f6fa0"][k]), Vector3(cos(k * 2.0) * (0.8 + k * 0.72), 0.01, sin(k * 2.0) * (0.8 + k * 0.72)), Vector3(0.12, 0.02, 0.12))
	# the great telescope, on its iron foot
	var t := body(Vector3(0, 0, -0.5))
	WorldProps.part(t, MeshKit.column([[0.0, 0.7, 0.7], [0.14, 0.66, 0.66], [0.2, 0.2, 0.2], [1.5, 0.14, 0.14], [1.7, 0.24, 0.24]], 14), _iron)
	WorldProps.cyl(t, 0.5, 1.8)
	var g := Node3D.new()
	g.position = Vector3(0, 1.9, 0)
	g.rotation = Vector3(-0.72, PI + 0.2, 0)
	t.add_child(g)
	WorldProps.part(g, MeshKit.column([[-1.35, 0.07, 0.07], [-1.3, 0.12, 0.12], [-1.0, 0.13, 0.13], [-0.98, 0.21, 0.21], [0.6, 0.21, 0.21], [0.62, 0.30, 0.30], [2.5, 0.31, 0.31], [2.52, 0.38, 0.38], [2.75, 0.38, 0.38]], 18), _gold, Vector3.ZERO, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for y: float in [-0.5, 0.2, 1.6]:
		WorldProps.part(g, MeshKit.ring(0.24 if y < 0.6 else 0.33, 0.24 if y < 0.6 else 0.33, Vector2(0.03, 0.05), 18), _dark, Vector3(0, 0, y), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	SunreachBuild.bx(t, Vector3(1.0, 0.4, 0.8), Vector3(0.1, 0.2, 1.15), _wood)
	WorldProps.collider(t, Vector3(1.0, 0.4, 0.8), Vector3(0.1, 0.2, 1.15))
	var eye := WorldProps.plaque(t, Vector3(0.1, 1.3, 1.0), "Look through the telescope", func() -> String:
		if not GameState.is_night():
			return "You look through the telescope, but all you can see is bright blue sky. You need to come back at night."
		return SunreachSky.look(), 2.2)
	eye.name = "Telescope"
	_desk(Vector3(2.6, 0, -2.0), -0.9)
	var away: bool = SunreachFolk.supper()
	if not away:
		keeper = _person(Vector3(-1.9, 0, -0.9), 0.9, {"robe": Color(0.18, 0.22, 0.44), "hair": Color(0.88, 0.86, 0.94)}, [
			Villager.by_story([["night", "Isolde: \"You came at the right time! Go on, have a look. Sometimes I see little lights down on the ground, too, and I don't know what they are.\""], ["flag:sr_l_isolde", "Isolde: \"There's one star that comes back every hundred years. The old charts call it the Girl. It's due any day now.\""], ["", "Isolde: \"Oh, a visitor. What time is it? I work at night, so I'm usually asleep now. The telescope is no use until it gets dark.\""]]),
		])
		keeper.lead = func() -> String:
			return SunreachFolk.deliver("isolde", "Isolde: \"'To the lady who sleeps all day.' That's very funny, and it's true. Abel is ninety? Then I'll get up early for once.\"")
	_books(Vector3(0.7, 0, -3.85), 0.0, 1.9)
	for c: Array in [[2.2, 1.9], [2.55, 2.0], [-2.55, 1.85], [-2.0, 1.95], [0.75, 1.8]]:
		_picture(Vector3(sin(c[0]) * 4.02, c[1], cos(c[0]) * 4.02), float(c[0]) + PI, Vector2(0.85, 1.05), true, int(float(c[0]) * 100.0) + 500)
	var bed := _bed(Vector3(-2.9, 0, 1.3), 0.35, Color(0.22, 0.28, 0.56))
	bed.name = "Bed"


func _desk(p: Vector3, yaw: float) -> void:
	var d := body(p, yaw)
	SunreachBuild.bx(d, Vector3(1.8, 0.08, 0.85), Vector3(0, 0.8, 0), _pale)
	for sx: float in [-0.8, 0.8]:
		SunreachBuild.bx(d, Vector3(0.1, 0.78, 0.7), Vector3(sx, 0.39, 0), _wood)
	WorldProps.collider(d, Vector3(1.8, 0.86, 0.85), Vector3(0, 0.43, 0))
	for k in 4:
		SunreachBuild.bx(d, Vector3(0.5, 0.02, 0.38), Vector3(-0.5 + k * 0.3, 0.85 + k * 0.008, 0.05 * sin(k * 2.0)), SunreachBuild.mat("f4efe2"), Vector3(0, k * 0.7, 0), 0.0)
	WorldProps.part(d, MeshKit.ring(0.16, 0.16, Vector2(0.015, 0.02), 16), _gold, Vector3(0.62, 1.04, -0.1), Vector3.ONE, Vector3(1.2, 0.4, 0))
	WorldProps.part(d, WorldProps.ball(), SunreachBuild.mat("3f6fa0"), Vector3(0.62, 1.04, -0.1), Vector3.ONE * 0.11)
	WorldProps.plaque(d, Vector3(0, 1.0, 0.5), "Read Isolde's notes", func() -> String:
		var n: int = SunreachSky.left().size()
		return "Isolde has drawn a map of the whole country and marked the little lights she sees from here.\n\n" + ("You count %d that are still shining." % n if n > 0 else "Every one of them has been crossed out."), 1.9)


# ---------------------------------------------------------------- the inn

func _inn() -> void:
	_fireplace(Vector3(-_size.x * 0.5, 0, -0.6), PI * 0.5, 1.0, _size.y)
	_rug(Vector3(-2.2, 0, -0.6), 1.5, 1.2, Color(0.66, 0.20, 0.14))
	# the counter, kegs behind it, mugs on a shelf
	var c := body(Vector3(2.6, 0, -1.7))
	SunreachBuild.bx(c, Vector3(3.6, 1.0, 0.7), Vector3(0, 0.5, 0), _wood)
	SunreachBuild.bx(c, Vector3(3.8, 0.1, 0.9), Vector3(0, 1.04, 0), _pale)
	WorldProps.collider(c, Vector3(3.8, 1.1, 0.9), Vector3(0, 0.55, 0))
	for k in 4:
		WorldProps.part(c, MeshKit.column([[1.09, 0.07, 0.07], [1.24, 0.08, 0.08]], 9), SunreachBuild.mat("pot"), Vector3(-1.4 + k * 0.3, 0, 0.1 * sin(k * 2.0)))
	for k2 in 3:
		var keg := Node3D.new()
		keg.position = Vector3(1.4 + k2 * 0.95, 1.0, -3.15)
		keg.rotation.x = PI * 0.5
		add_child(keg)
		WorldProps.part(keg, WorldProps.mesh("barrel", func() -> Mesh: return MeshKit.column([[0.0, 0.30, 0.30], [0.4, 0.38, 0.38], [0.8, 0.30, 0.30]], 12)), _wood)
		WorldProps.part(keg, MeshKit.ring(0.37, 0.37, Vector2(0.025, 0.02), 16), _iron, Vector3(0, 0.4, 0))
	var rack := body(Vector3(2.35, 0, -3.1))
	SunreachBuild.bx(rack, Vector3(3.2, 0.6, 0.8), Vector3(0, 0.3, 0), _dark)
	WorldProps.collider(rack, Vector3(3.2, 1.5, 0.8), Vector3(0, 0.75, 0))
	for t: Vector3 in [Vector3(-1.4, 0, 1.9), Vector3(3.2, 0, 1.0)]:
		var tb := _table(t, 0.8)
		WorldProps.part(tb, MeshKit.column([[0.82, 0.16, 0.16], [0.9, 0.2, 0.2]], 12), SunreachBuild.mat("f4efe2"), Vector3(0.1, 0, 0.1))
		for a: float in [0.4, 2.5, 4.4]:
			_stool(t + Vector3(sin(a) * 1.25, 0, cos(a) * 1.25))
	for y: float in [1.95, 2.4]:
		# (a shelf the sword breaks with what is on it; each mug and plate by itself as well)
		var sh := Breakable.stand(self, Vector3(2.6, y - 0.03, -3.5), 0.0, "shelf", Vector3(3.4, 0.45, 0.3))
		sh.finds = false
		SunreachBuild.bx(sh, Vector3(3.4, 0.06, 0.3), Vector3(0, 0.03, 0), _wood)
		WorldProps.collider(sh, Vector3(3.4, 0.06, 0.3), Vector3(0, 0.03, 0))
		for k5 in 8:
			var cup := Breakable.stand(self, Vector3(1.1 + k5 * 0.42, y + 0.03, -3.48 if y < 2.0 else -3.56), 0.0, "pot", Vector3(0.16, 0.16, 0.16) if y < 2.0 else Vector3(0.36, 0.4, 0.1))
			cup.finds = false
			if y < 2.0:
				WorldProps.part(cup, MeshKit.column([[0.0, 0.07, 0.07], [0.16, 0.08, 0.08]], 9), SunreachBuild.mat("pot" if k5 % 3 else "3f6fa0"))
				WorldProps.cyl(cup, 0.08, 0.16)
			else:
				WorldProps.part(cup, MeshKit.column([[0.0, 0.17, 0.17], [0.02, 0.18, 0.18]], 14), SunreachBuild.mat("f4efe2" if k5 % 2 else "7fb0c8"), Vector3(0, 0.17, 0), Vector3.ONE, Vector3(PI * 0.44, 0, 0))
				WorldProps.collider(cup, Vector3(0.36, 0.36, 0.08), Vector3(0, 0.18, 0))
	_picture(Vector3(-0.4, 1.9, -3.67), 0.0, Vector2(1.0, 0.7), false, 1)
	_picture(Vector3(4.77, 1.8, -1.2), -PI * 0.5, Vector2(0.8, 0.6), false, 2)
	_picture(Vector3(-1.8, 1.7, 3.67), PI, Vector2(1.2, 0.8), false, 3)
	keeper = _person(Vector3(2.6, 0, -2.4), 0.0, {"robe": Color(0.24, 0.44, 0.38), "hair": Color(0.78, 0.40, 0.16), "apron": true, "scale": 1.06}, [
		Villager.by_story([["night", "Bettina: \"It's late, and you look tired. We have a bed upstairs, and it's free for travelers. Just use the stairs over there.\""], ["", "Bettina: \"Welcome to the Long Table! There's a bed upstairs if you're tired. You can sleep until this evening or until tomorrow.\""]]),
	])
	keeper.lead = func() -> String:
		if GameState.quest("letters") == 1 and not GameState.flag("sr_l_magda") and not has_meta("said"):
			set_meta("said", true)
			return "Bettina: \"'The woman with the cleanest hands in the city'? That sounds like Magda. She does everyone's washing. You'll find her on the grass, where all the sheets are hanging.\""
		return ""
	# the pot over the fire, and the stair
	WorldProps.plaque(self, Vector3(-3.3, 0.9, -0.6), "Eat some soup", func() -> String:
		if GameState.whole():
			return "The soup smells good, but you are not hungry right now."
		GameState.heal_full()
		return "You eat a bowl of hot soup. All your hearts are full again.", 1.7)
	WorldProps.part(self, MeshKit.column([[0.72, 0.2, 0.2], [0.85, 0.3, 0.3], [1.1, 0.27, 0.27], [1.14, 0.3, 0.3]], 14), _iron, Vector3(-_size.x * 0.5 + 0.55, 0, -0.6))
	var st := body(Vector3(-2.9, 0, -3.2), PI * 0.5)
	for k3 in 8:
		SunreachBuild.bx(st, Vector3(1.0, 0.36 * (k3 + 1), 0.36), Vector3(0, 0.18 * (k3 + 1), 1.4 - k3 * 0.36), _wood)
	WorldProps.collider(st, Vector3(1.0, 3.0, 2.9), Vector3(0, 1.5, 0.1))
	for k4 in 5:
		SunreachBuild.bx(st, Vector3(0.08, 0.9, 0.08), Vector3(-0.5, 0.8 + k4 * 0.62, 1.3 - k4 * 0.62), _dark)
	WorldProps.plaque(self, Vector3(-1.1, 1.0, -2.9), "Go up to bed", func() -> String:
		GameState.heal_full()
		if GameState.is_night() or GameState.time_of_day < 6.0:
			GameState.set_time(6.5)
			return "You sleep until the sun comes up. All your hearts are full again."
		GameState.set_time(20.2 if GameState.quest("letters") != 2 or GameState.flag("sr_party") else 18.0)
		return "You lie down and fall asleep. When you wake up it is evening, and all your hearts are full again.", 1.8)
	_pots([Vector3(4.2, 0, 3.0), Vector3(-4.2, 0, 2.9)])


# ---------------------------------------------------------------- the foundry

func _foundry() -> void:
	# the pit, with a mould standing in it, and the crucible over it on a chain
	var p := body(Vector3(-2.2, 0, -1.4))
	WorldProps.part(p, MeshKit.column([[0.0, 1.78, 1.78], [0.30, 1.74, 1.74], [0.36, 1.66, 1.66]], 26), SunreachBuild.mat("brick"))
	WorldProps.part(p, MeshKit.column([[0.30, 1.42, 1.42], [0.375, 1.40, 1.40]], 26), SunreachBuild.mat("soil"))
	WorldProps.part(p, SunreachCity._bell_mesh(), VillageHomes.mat("clay"), Vector3(0, 1.42, 0), Vector3.ONE * 0.9)
	WorldProps.cyl(p, 1.7, 0.36)
	WorldProps.cyl(p, 0.85, 1.6)
	var cr := WorldSway.new()
	cr.position = Vector3(-2.2, _size.y - 0.3, -1.4)
	cr.amount = 0.02
	cr.rate = 0.5
	add_child(cr)
	for a: float in [0.0, 2.1, 4.2]:
		WorldProps.part(cr, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(cos(a) * 0.42, -2.35, sin(a) * 0.42)]), [0.03, 0.03], 5), _iron)
	WorldProps.part(cr, MeshKit.column([[-3.1, 0.26, 0.26], [-2.9, 0.44, 0.44], [-2.35, 0.5, 0.5], [-2.3, 0.56, 0.56]], 16), _iron)
	WorldProps.part(cr, MeshKit.column([[-2.36, 0.46, 0.46], [-2.33, 0.46, 0.46]], 16), Mats.toon(Color(1.0, 0.55, 0.15), {"emission": Color(2.6, 1.0, 0.15), "outline": 0.0}))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.55, 0.2)
	glow.light_energy = 1.6
	glow.omni_range = 6.0
	glow.position = Vector3(-2.2, 3.9, -1.4)
	add_child(glow)
	_fireplace(Vector3(-1.0, 0, -_size.z * 0.5), 0.0, 1.8, _size.y)
	# four bells on a beam: small to large, and each has its own note
	var b := body(Vector3(3.4, 0, -2.6))
	for sx: float in [-2.1, 2.1]:
		SunreachBuild.bx(b, Vector3(0.26, 2.9, 0.26), Vector3(sx, 1.45, 0), _dark)
		WorldProps.collider(b, Vector3(0.28, 2.9, 0.28), Vector3(sx, 1.45, 0))
	SunreachBuild.bx(b, Vector3(4.6, 0.28, 0.3), Vector3(0, 2.8, 0), _dark)
	for k in 4:
		var s: float = 0.62 - k * 0.09
		var x: float = -1.45 + k * 0.98
		WorldProps.part(b, SunreachCity._bell_mesh(), _gold, Vector3(x, 2.66, 0), Vector3.ONE * s)
		var it := Interactable.new("Ring this bell", 1.1, func() -> void: Sfx.play("bell", -9.0, [1.0, 1.12, 1.26, 1.5][k]))
		it.position = Vector3(x, 1.2, 0.7)
		b.add_child(it)
	if not SunreachFolk.supper():
		keeper = _person(Vector3(1.0, 0, 0.6), 0.3, {"robe": Color(0.50, 0.26, 0.18), "hair": Color(0.30, 0.16, 0.10), "apron": true, "scale": 1.12}, [
			Villager.by_story([["flag:understair_done", "Greta: \"The knocking under the city has stopped! I felt it in my feet for months, and now it's gone.\""], ["flag:sr_l_greta", "Greta: \"My great-great-grandmother mended the Dawnbell once. She said it was already old when the city was new, and it was warm when she touched it.\""], ["", "Greta: \"SORRY, WHAT? Oh, I'm shouting again. I've been ringing bells since I was ten. I don't hear so well now.\""]]),
		])
		keeper.lead = func() -> String:
			return SunreachFolk.deliver("greta", "Greta: \"WHAT DOES IT SAY? 'To the loudest woman in Sunreach.' HA! That's me! Abel is having a birthday? I'LL BE THERE!\"")
	_barrel(Vector3(-5.3, 0, 3.4))
	_barrel(Vector3(-4.5, 0, 3.8))
	_pots([Vector3(5.3, 0, 3.6), Vector3(5.2, 0, 2.8)])


# ---------------------------------------------------------------- the dye house

func _dyer() -> void:
	_fireplace(Vector3(0.4, 0, -_size.z * 0.5), 0.0, 0.9, _size.y)
	_rug(Vector3(0.2, 0, -0.4), 1.7, 1.3, Color(0.62, 0.12, 0.10))
	# hanks of yarn along a rail under the beams, every colour but one
	var cols: Array[String] = ["3f6fa0", "7fb0c8", "d9a531", "f0d890", "4f8a4a", "a8c878", "6b3f78", "b890c4", "8a5a34", "e08a3a", "35556e"]
	for side: float in [-1.0, 1.0]:
		WorldProps.part(self, MeshKit.tube(PackedVector3Array([Vector3(side * 2.6, 2.45, -2.6), Vector3(side * 2.6, 2.45, 2.6)]), [0.03, 0.03], 6), _pale)
		for k in 11:
			var m: ShaderMaterial = SunreachBuild.mat(cols[(k + (4 if side > 0.0 else 0)) % cols.size()])
			WorldProps.part(self, WorldProps.mesh("sr_hank", func() -> Mesh: return MeshKit.tube(MeshKit.bezier(Vector3(0, 0, 0), Vector3(0.12, -0.3, 0), Vector3(0.1, -0.7, 0), Vector3(0, -0.8, 0), 8), MeshKit.taper(9, Vector2(0.05, 0.06), Vector2(0.10, 0.09), 0.6, 0.04), 8)), m, Vector3(side * 2.6, 2.47, -2.3 + k * 0.44), Vector3.ONE, Vector3(0, PI * 0.5 + 0.2 * sin(k), 0))
	var w := body(Vector3(-2.3, 0, -1.3), 0.9)                 # a spinning wheel
	WorldProps.part(w, MeshKit.ring(0.52, 0.52, Vector2(0.05, 0.05), 24), _wood, Vector3(0, 0.95, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	for k2 in 4:
		SunreachBuild.bx(w, Vector3(0.04, 1.0, 0.04), Vector3(0, 0.95, 0), _pale, Vector3(0, 0, k2 * PI / 4.0))
	SunreachBuild.bx(w, Vector3(1.4, 0.08, 0.26), Vector3(0.2, 0.42, 0), _wood, Vector3(0, 0, 0.12))
	for x: float in [-0.4, 0.8]:
		SunreachBuild.bx(w, Vector3(0.07, 0.5, 0.3), Vector3(x, 0.22, 0), _dark)
	WorldProps.collider(w, Vector3(1.4, 1.4, 0.4), Vector3(0.1, 0.7, 0))
	var tb := _table(Vector3(2.1, 0, 0.8), 0.7)
	for k3 in 3:
		WorldProps.part(tb, WorldProps.ball(), SunreachBuild.mat(cols[k3 * 3]), Vector3(-0.25 + k3 * 0.25, 0.94, 0.12 * sin(k3 * 2.0)), Vector3.ONE * 0.12)
	_stool(Vector3(1.3, 0, 1.7))
	WorldProps.painting(self, Vector3(-1.95, 1.65, -_size.z * 0.5 + 0.02), Vector2(0.9, 1.2), Color(0.70, 0.10, 0.07), 0)
	WorldProps.plaque(self, Vector3(-1.95, 1.4, -_size.z * 0.5 + 0.7), "Look at the picture", "This is an old picture of a girl trying on a long red coat. Two dyers are kneeling next to her and fixing the hem.\n---\nFlick: \"That coat would look really good on you.\"", 1.5)
	keeper = _person(Vector3(1.7, 0, -1.2), -0.3, {"robe": Color(0.50, 0.44, 0.56), "hair": Color(0.92, 0.90, 0.88), "scale": 0.9}, [
		Villager.by_story([["q:redcloth=2", "Granny Ines: \"So we dye one red cloth every year, and we never sell it. People think it's bad luck to wear that color. It isn't. It just belongs to someone.\""], ["q:redcloth=1", "Granny Ines: \"The first dyer in our family made a red coat for a girl. She wore it to light the Dawnbell, and then she went away. We promised to make her a new one when she came back.\""], ["", "Granny Ines: \"Sit down, dear. Let me look at your hair. My goodness. That's exactly the color. We've been trying to get that red right for nine hundred years.\""]]),
	])
	_pots([Vector3(-3.0, 0, 2.5), Vector3(3.0, 0, 2.6)])
