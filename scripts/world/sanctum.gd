class_name Sanctum
extends Node3D
## The Emberdeep Sanctum - the first dungeon. Three chambers on a line running toward -Z:
##   1. Hall of the Cycle  - a riddle: wake four braziers in the order of a phoenix's life.
##   2. Hall of Cinders    - the doors seal until every cinderling is put out.
##   3. Vault of the Plume - the reward: the Phoenix Plume (gliding).

const H := 6.0
const RIDDLE := "Born of what remains when fire dies,\nI sleep in a shell beneath the skies.\nOn golden wings I greet the sun,\nthen burn - and end where I'd begun.\n\nWake the four braziers in the order of my life."
const ORDER: Array[String] = ["ash", "egg", "wing", "flame"]

var mood := "dungeon"
var _stone: ShaderMaterial
var _stone_dark: ShaderMaterial
var _trim: ShaderMaterial
var _gold: ShaderMaterial
var _flame_mat: ShaderMaterial
var _ball: SphereMesh
var _rng := RandomNumberGenerator.new()
var _braziers: Dictionary = {}
var _progress: int = 0
var _door_riddle: StaticBody3D
var _door_trial_in: StaticBody3D
var _door_trial_out: StaticBody3D
var _trial_state: int = 0      # 0 waiting, 1 fighting, 2 cleared
var _foes: Array = []
var _chest_lid: Node3D
var _chest: Interactable


func _init() -> void:
	_rng.seed = 99
	_stone = Mats.toon(Color(0.60, 0.52, 0.47), {"outline": 0.0, "shade_soft": 0.06, "tile_size": 2.0, "rim": 0.0, "grain": 0.15, "grain_scale": 1.4})
	_trim = Mats.toon(Color(0.50, 0.45, 0.47), {"outline": 0.012, "shade_soft": 0.06, "grain": 0.16, "grain_scale": 2.2, "moss_amount": 0.4})
	_stone_dark = Mats.toon(Color(0.38, 0.35, 0.42), {"outline": 0.0, "shade_soft": 0.06, "tile_size": 1.6, "rim": 0.0, "grain": 0.16, "grain_scale": 1.4, "moss_amount": 0.5})
	_gold = Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.3, 0.15, 0.0), "outline": 0.012})
	_flame_mat = Mats.flame(Color(1.0, 0.25, 0.03), Color(1.0, 0.85, 0.3), 2.2, 0.0)
	_ball = SphereMesh.new()
	_ball.radius = 1.0
	_ball.height = 2.0
	_ball.radial_segments = 16
	_ball.rings = 8

	# chambers and corridors
	_room(2.0, -16.0, 16.0, false, true)
	_room(-16.0, -22.0, 4.0, true, true, true)
	_room(-22.0, -38.0, 16.0, true, true)
	_room(-38.0, -42.0, 4.0, true, true, true)
	_room(-42.0, -54.0, 12.0, true, false)
	_door_riddle = _door(-16.5, true)
	_door_trial_in = _door(-21.5, false)
	_door_trial_out = _door(-38.5, true)
	for z: float in [-2.0, -12.0, -26.0, -34.0, -46.0, -52.0]:
		var half: float = 5.4 if z < -42.0 else 7.4
		_torch(Vector3(-half, 3.0, z))
		_torch(Vector3(half, 3.0, z))
	for p: Vector3 in [Vector3(-6, 0, 0), Vector3(6, 0, 0), Vector3(-6, 0, -14), Vector3(6, 0, -14), Vector3(-6, 0, -24), Vector3(6, 0, -24), Vector3(-6, 0, -36), Vector3(6, 0, -36)]:
		_pillar(p)

	# 1. the riddle
	var tablet := _block(Vector3(1.6, 2.0, 0.35), Vector3(0, 1.0, -4.0), _stone_dark)
	_block(Vector3(1.3, 0.12, 0.05), Vector3(0, 1.55, -3.80), _gold, false)
	_block(Vector3(1.3, 0.12, 0.05), Vector3(0, 1.25, -3.80), _gold, false)
	_block(Vector3(1.0, 0.12, 0.05), Vector3(0, 0.95, -3.80), _gold, false)
	var read := Interactable.new("Read the tablet", 2.4, func() -> void: GameState.show_message(RIDDLE))
	read.position = Vector3(0, 1.0, -3.4)
	add_child(read)
	tablet.name = "Tablet"
	_brazier("flame", Vector3(-5, 0, -7), 1.0)
	_brazier("egg", Vector3(5, 0, -7), -1.0)
	_brazier("wing", Vector3(-5, 0, -12), 1.0)
	_brazier("ash", Vector3(5, 0, -12), -1.0)

	# 3. the vault
	_block(Vector3(5, 0.4, 5), Vector3(0, 0.2, -50), _stone_dark)
	_build_chest(Vector3(0, 0.4, -50))
	_sigil(Vector3(0, 3.6, -53.9))

	_decorate()

	var leave := Interactable.new("Leave the Sanctum", 2.6, func() -> void: get_tree().call_group("main", "goto", "hollow"))
	leave.position = Vector3(0, 1.0, 1.6)
	add_child(leave)
	_block(Vector3(4.0, 4.0, 0.3), Vector3(0, 2.0, 2.2), Mats.toon(Color(0.9, 0.75, 0.5), {"emission": Color(1.2, 0.9, 0.5), "outline": 0.0}), false)


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.1, 0.2), PI]


# ------------------------------------------------------------------ construction

func _block(size: Vector3, pos: Vector3, mat: Material, collide: bool = true) -> Node3D:
	var mi := MeshInstance3D.new()
	if maxf(size.x, maxf(size.y, size.z)) <= 6.0:
		mi.mesh = MeshKit.round_box(size, 0.07, 0.03, int(size.x * 11.0 + size.z * 5.0 + pos.z))
	else:
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
	mi.material_override = mat
	if not collide:
		mi.position = pos
		add_child(mi)
		return mi
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.add_child(mi)
	add_child(body)
	return body


## A chamber from z_front (toward the entrance) to z_back. Gaps are 4 m doorways.
func _room(z_front: float, z_back: float, width: float, gap_front: bool, gap_back: bool, corridor: bool = false) -> void:
	var length: float = z_front - z_back
	var zc: float = (z_front + z_back) * 0.5
	_block(Vector3(width, 1.0, length), Vector3(0, -0.5, zc), _stone_dark if corridor else _stone)
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(1.0, H, length), Vector3(sx * (width * 0.5 + 0.5), H * 0.5, zc), _stone_dark)
	if corridor:
		return
	for end: Array in [[z_front + 0.5, gap_front], [z_back - 0.5, gap_back]]:
		var z: float = end[0]
		if end[1]:
			var seg: float = (width - 4.0) * 0.5
			for sx: float in [-1.0, 1.0]:
				_block(Vector3(seg + 1.0, H, 1.0), Vector3(sx * (2.0 + (seg + 1.0) * 0.5), H * 0.5, z), _stone_dark)
			_block(Vector3(4.0, H - 3.6, 1.0), Vector3(0, 3.6 + (H - 3.6) * 0.5, z), _stone_dark)
			_block(Vector3(4.4, 0.3, 1.2), Vector3(0, 3.6, z), _gold, false)
		else:
			_block(Vector3(width + 2.0, H, 1.0), Vector3(0, H * 0.5, z), _stone_dark)


func _door(z: float, closed: bool) -> StaticBody3D:
	var d: StaticBody3D = _block(Vector3(4.0, 3.6, 0.6), Vector3(0, 1.8 if closed else -2.2, z), Mats.toon(Color(0.20, 0.12, 0.13), {"outline": 0.0}))
	var band := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(4.02, 0.25, 0.66)
	band.mesh = bm
	band.material_override = _gold
	band.position.y = 0.6
	d.add_child(band)
	return d


func _move_door(d: StaticBody3D, open: bool) -> void:
	Sfx.play("stone", -6.0)
	create_tween().tween_property(d, "position:y", -2.2 if open else 1.8, 0.9).set_trans(Tween.TRANS_SINE)


func _flames(parent: Node3D, scale_by: float) -> Node3D:
	var n := Node3D.new()
	for k in 4:
		var tip := Vector3(_rng.randf_range(-0.15, 0.15), 0.9 + _rng.randf() * 0.5, _rng.randf_range(-0.15, 0.15))
		var f := MeshInstance3D.new()
		f.mesh = MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.15, 0.3, 0), Vector3(-0.1, 0.6, 0.05), tip, 7), MeshKit.taper(8, Vector2(0.2, 0.2), Vector2(0.24, 0.24), 0.25), 8)
		f.material_override = _flame_mat
		f.rotation.y = k * 1.6
		n.add_child(f)
	n.scale = Vector3.ONE * scale_by
	parent.add_child(n)
	return n


func _torch(pos: Vector3) -> void:
	var t := Node3D.new()
	t.position = pos
	add_child(t)
	var cup := MeshInstance3D.new()
	cup.mesh = MeshKit.column([[-0.25, 0.05, 0.05], [0.0, 0.16, 0.16], [0.08, 0.20, 0.20]], 8)
	cup.material_override = _gold
	t.add_child(cup)
	_flames(t, 0.45).position.y = 0.05
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.3)
	light.light_energy = 3.2
	light.omni_range = 12.0
	light.position.y = 0.5
	t.add_child(light)


func _pillar(pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.column([[0.0, 0.62, 0.62], [0.35, 0.50, 0.50], [H - 0.5, 0.44, 0.44], [H, 0.62, 0.62]], 10)
	mi.material_override = _stone
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.5
	cyl.height = H
	cs.shape = cyl
	cs.position.y = H * 0.5
	body.add_child(cs)
	add_child(body)


func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi


## A brazier with a carved emblem beside it showing which stage of the cycle it stands for.
func _brazier(id: String, pos: Vector3, inward: float) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	add_child(b)
	_part(b, MeshKit.column([[0.0, 0.34, 0.34], [0.12, 0.20, 0.20], [0.9, 0.16, 0.16], [1.0, 0.46, 0.46], [1.25, 0.58, 0.58]], 12), _gold, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.5
	cyl.height = 1.3
	cs.shape = cyl
	cs.position.y = 0.65
	b.add_child(cs)
	var fl: Node3D = _flames(b, 1.0)
	fl.position.y = 1.2
	fl.visible = false
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 0.0
	light.omni_range = 10.0
	light.position.y = 2.0
	b.add_child(light)
	# emblem on a plinth, on the side facing the middle of the hall
	var plinth := _block(Vector3(0.8, 0.9, 0.8), pos + Vector3(inward * 1.5, 0.45, 0), _stone_dark)
	var top := Vector3(0, 0.45, 0)
	match id:
		"ash":
			var m_ash := Mats.toon(Color(0.55, 0.53, 0.52), {"outline": 0.01})
			_part(plinth, _ball, m_ash, top + Vector3(0, 0.05, 0), Vector3(0.30, 0.12, 0.30))
			_part(plinth, _ball, m_ash, top + Vector3(0.05, 0.14, 0.02), Vector3(0.18, 0.09, 0.18))
			_part(plinth, _ball, Mats.toon(Color(0.3, 0.28, 0.28), {"outline": 0.0}), top + Vector3(-0.12, 0.08, 0.1), Vector3(0.08, 0.05, 0.08))
		"egg":
			_part(plinth, _ball, Mats.toon(Color(0.98, 0.92, 0.80), {"outline": 0.012, "spec": 0.5}), top + Vector3(0, 0.30, 0), Vector3(0.22, 0.30, 0.22))
			_part(plinth, MeshKit.ring(0.21, 0.21, Vector2(0.025, 0.012), 20), _gold, top + Vector3(0, 0.26, 0))
		"wing":
			var m_feather := Mats.flame(Color(0.95, 0.35, 0.05), Color(1.0, 0.85, 0.3), 1.2, 0.006)
			for k in 5:
				var a: float = (k - 2) * 0.38
				var tip := Vector3(sin(a) * 0.38, 0.55 - absf(a) * 0.18, 0)
				_part(plinth, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, tip * 0.3, tip * 0.7, tip, 6), MeshKit.taper(7, Vector2(0.02, 0.01), Vector2(0.07, 0.012), 0.5), 6, Vector3.BACK), m_feather, top)
		"flame":
			_flames(plinth, 0.42).position = top
	var inter := Interactable.new("Kindle the brazier", 2.3, func() -> void: _kindle(id))
	inter.position = pos + Vector3(0, 1.0, 0)
	add_child(inter)
	_braziers[id] = {"flames": fl, "light": light, "inter": inter, "lit": false}


func _set_lit(id: String, lit: bool) -> void:
	var b: Dictionary = _braziers[id]
	b["lit"] = lit
	(b["flames"] as Node3D).visible = lit
	(b["light"] as OmniLight3D).light_energy = 3.0 if lit else 0.0
	(b["inter"] as Interactable).enabled = not lit


func _kindle(id: String) -> void:
	if ORDER[_progress] == id:
		_set_lit(id, true)
		Sfx.play("flame", -4.0)
		_progress += 1
		if _progress == ORDER.size():
			_move_door(_door_riddle, true)
			GameState.show_message("The four flames burn as one. Stone grinds, and the way forward opens.")
	else:
		for k: String in _braziers:
			_set_lit(k, false)
		_progress = 0
		GameState.show_message("The flame gutters and every brazier goes dark. That was not the order of a phoenix's life.")


# ------------------------------------------------------------------ architecture and dressing

func _decorate() -> void:
	var rooms: Array = [[2.0, -16.0, 16.0], [-22.0, -38.0, 16.0], [-42.0, -54.0, 12.0]]
	var roof := Mats.toon(Color(0.10, 0.08, 0.11), {"outline": 0.0, "rim": 0.0})
	var cloth := Mats.toon(Color(0.72, 0.10, 0.10), {"color2": Color(0.40, 0.04, 0.08), "gradient": 1.0, "outline": 0.01, "grain": 0.25, "grain_scale": 6.0})
	var m_pot := Mats.toon(Color(0.70, 0.40, 0.24), {"color2": Color(0.45, 0.22, 0.14), "gradient": 1.0, "outline": 0.012, "grain": 0.3, "grain_scale": 5.0})
	var pot_meshes: Array[ArrayMesh] = [
		MeshKit.column([[0.0, 0.16, 0.16], [0.06, 0.24, 0.24], [0.35, 0.34, 0.34], [0.62, 0.26, 0.26], [0.74, 0.15, 0.15], [0.82, 0.20, 0.20], [0.84, 0.17, 0.17]], 12),
		MeshKit.column([[0.0, 0.12, 0.12], [0.20, 0.24, 0.24], [0.42, 0.17, 0.17], [0.50, 0.11, 0.11], [0.56, 0.15, 0.15]], 12),
		MeshKit.column([[0.0, 0.20, 0.20], [0.10, 0.30, 0.30], [0.30, 0.33, 0.33], [0.46, 0.22, 0.22], [0.50, 0.25, 0.25]], 12)]
	var rubble: Array[ArrayMesh] = [MeshKit.blob(5, 0.25, 1.4, 0.5), MeshKit.blob(6, 0.25, 1.4, 0.5)]

	for r: Array in rooms:
		var zf: float = r[0]
		var zb: float = r[1]
		var w: float = r[2]
		var length: float = zf - zb
		var zc: float = (zf + zb) * 0.5
		var half: float = w * 0.5
		# dark vault overhead, carried on stone ribs that spring from wall buttresses
		_block(Vector3(w + 2.0, 0.4, length + 2.0), Vector3(0, H + 2.7, zc), roof, false)
		var bays: int = int(round(length / 4.0))
		for i in bays + 1:
			var z: float = zf - length * i / bays
			var inset: float = 0.45 if (i == 0 or i == bays) else 0.0
			z += inset if i == bays else -inset
			var rib := PackedVector3Array()
			for k in 13:
				var a: float = PI * k / 12.0
				rib.append(Vector3(-cos(a) * half, H - 0.6 + sin(a) * 3.0, z))
			_part(self, MeshKit.tube(rib, [0.30, 0.28, 0.27, 0.26, 0.25, 0.25, 0.25, 0.25, 0.25, 0.26, 0.27, 0.28, 0.30], 8, Vector3.BACK), _trim, Vector3.ZERO)
			for sx: float in [-1.0, 1.0]:
				var x: float = sx * (half - 0.18)
				_block(Vector3(0.75, H - 0.6, 0.95), Vector3(x, (H - 0.6) * 0.5, z), _trim)
				_block(Vector3(1.0, 0.45, 1.2), Vector3(x, 0.22, z), _trim, false)
				_block(Vector3(1.0, 0.35, 1.2), Vector3(x, H - 0.7, z), _trim, false)
		# base course and cornice along the side walls
		for sx: float in [-1.0, 1.0]:
			_block(Vector3(0.36, 0.5, length), Vector3(sx * (half - 0.1), 0.25, zc), _trim, false)
			_block(Vector3(0.40, 0.4, length), Vector3(sx * (half - 0.1), H - 1.2, zc), _trim, false)
		# banners hang in the bays between buttresses
		for i in bays:
			var z: float = zf - length * (i + 0.5) / bays
			if i % 2 == 1 and bays > 3:
				continue
			for sx: float in [-1.0, 1.0]:
				var x: float = sx * (half - 0.12)
				var pts := PackedVector3Array([Vector3(x, 4.7, z), Vector3(x - sx * 0.05, 3.6, z), Vector3(x - sx * 0.02, 2.5, z), Vector3(x - sx * 0.06, 1.9, z)])
				_part(self, MeshKit.tube(pts, [Vector2(0.55, 0.02), Vector2(0.55, 0.02), Vector2(0.50, 0.02), Vector2(0.02, 0.01)], 8, Vector3.BACK), cloth, Vector3.ZERO)
				_part(self, MeshKit.tube(PackedVector3Array([Vector3(x, 4.72, z - 0.7), Vector3(x, 4.72, z + 0.7)]), [0.045, 0.045], 8), _gold, Vector3.ZERO)
				_part(self, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _gold, Vector3(x - sx * 0.06, 3.7, z), Vector3(0.05, 0.34, 0.34))
		# pots and rubble gathered in the corners
		for sx: float in [-1.0, 1.0]:
			for sz: float in [1.0, -1.0]:
				var corner := Vector3(sx * (half - 1.3), 0, zc + sz * (length * 0.5 - 1.4))
				for k in _rng.randi_range(2, 4):
					var p: Vector3 = corner + Vector3(_rng.randf_range(-0.7, 0.7), 0, _rng.randf_range(-0.7, 0.7))
					var body := StaticBody3D.new()
					body.position = p
					var sc: float = _rng.randf_range(0.8, 1.25)
					_part(body, pot_meshes[_rng.randi() % 3], m_pot, Vector3.ZERO, Vector3.ONE * sc)
					var cs := CollisionShape3D.new()
					var cyl := CylinderShape3D.new()
					cyl.radius = 0.28 * sc
					cyl.height = 0.7 * sc
					cs.shape = cyl
					cs.position.y = 0.35 * sc
					body.add_child(cs)
					add_child(body)
				for k in 3:
					var p: Vector3 = corner + Vector3(_rng.randf_range(-1.6, 1.6) - sx * 0.8, 0.05, _rng.randf_range(-1.6, 1.6) - sz * 0.8)
					var sc: float = _rng.randf_range(0.12, 0.34)
					_part(self, rubble[_rng.randi() % 2], _trim, p, Vector3(sc * 1.3, sc * 0.8, sc)).rotation.y = _rng.randf() * TAU

	# every doorway gets a proper arch with jamb columns
	for z: float in [-16.5, -21.5, -38.5, -41.5]:
		for side: float in [0.66, -0.66]:
			var az: float = z + side
			for sx: float in [-1.0, 1.0]:
				_part(self, MeshKit.column([[0.0, 0.34, 0.34], [0.25, 0.26, 0.26], [3.05, 0.24, 0.24], [3.3, 0.33, 0.33]], 10), _trim, Vector3(sx * 2.25, 0, az))
			var arch := PackedVector3Array()
			var radii: Array = []
			for k in 11:
				var a: float = PI * k / 10.0
				arch.append(Vector3(-cos(a) * 2.25, 3.3 + sin(a) * 1.15, az))
				radii.append(0.27)
			_part(self, MeshKit.tube(arch, radii, 8, Vector3.BACK), _trim, Vector3.ZERO)
			_part(self, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), _gold, Vector3(0, 4.48, az), Vector3(0.5, 0.6, 0.3))

	# floor inlays: the ring of the cycle in the riddle hall, a carpet leading to the vault's dais
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_part(self, MeshKit.ring(3.4, 3.4, Vector2(0.10, 0.02), 48), inlay, Vector3(0, 0.02, -9.5))
	_part(self, MeshKit.ring(1.3, 1.3, Vector2(0.08, 0.02), 32), inlay, Vector3(0, 0.02, -9.5))
	for k in 8:
		var a: float = TAU * k / 8.0 + PI / 8.0
		_part(self, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 1.4, 0.02, -9.5 + sin(a) * 1.4), Vector3(cos(a) * 3.3, 0.02, -9.5 + sin(a) * 3.3)]), [Vector2(0.10, 0.02), Vector2(0.02, 0.02)], 6, Vector3.UP), inlay, Vector3.ZERO)
	_block(Vector3(2.6, 0.04, 6.0), Vector3(0, 0.02, -45.3), cloth, false)
	_block(Vector3(2.9, 0.03, 6.3), Vector3(0, 0.012, -45.3), inlay, false)


# ------------------------------------------------------------------ the trial

func _process(_delta: float) -> void:
	var nix: Node3D = get_tree().get_first_node_in_group("player")
	if nix == null:
		return
	if _trial_state == 0 and nix.global_position.z < -24.5:
		_trial_state = 1
		_move_door(_door_trial_in, false)
		for p: Vector3 in [Vector3(-4, 0.3, -31), Vector3(4, 0.3, -29), Vector3(0, 0.3, -35)]:
			var c := Cinderling.new()
			c.position = p
			add_child(c)
			_foes.append(c)
	elif _trial_state == 1:
		_foes = _foes.filter(func(f: Variant) -> bool: return is_instance_valid(f))
		if _foes.is_empty():
			_trial_state = 2
			_move_door(_door_trial_in, true)
			_move_door(_door_trial_out, true)


# ------------------------------------------------------------------ the vault

func _build_chest(pos: Vector3) -> void:
	var wood := Mats.toon(Color(0.45, 0.24, 0.12), {"outline": 0.012})
	var base := _block(Vector3(1.1, 0.55, 0.7), pos + Vector3(0, 0.275, 0), wood)
	_block(Vector3(1.14, 0.10, 0.74), pos + Vector3(0, 0.50, 0), _gold, false)
	_chest_lid = Node3D.new()
	_chest_lid.position = pos + Vector3(0, 0.55, -0.35)
	add_child(_chest_lid)
	_part(_chest_lid, MeshKit.column([[-0.55, 0.01, 0.01], [-0.549, 0.26, 0.35], [0.549, 0.26, 0.35], [0.55, 0.01, 0.01]], 12), wood, Vector3(0, 0.0, 0.35)).rotation.z = PI / 2.0
	_part(_chest_lid, MeshKit.gem(6, 0.5, 0.6, 0.6, 0.1), Mats.toon(Color(1.0, 0.55, 0.1), {"emission": Color(1.6, 0.6, 0.05), "outline": 0.004}), Vector3(0, 0.05, 0.72), Vector3(0.12, 0.12, 0.05))
	_chest = Interactable.new("Open the chest", 2.4, _open_chest)
	_chest.position = pos + Vector3(0, 0.6, 0.6)
	_chest.enabled = not GameState.has_item("phoenix_plume")
	add_child(_chest)
	if GameState.has_item("phoenix_plume"):
		_chest_lid.rotation.x = -1.9
	base.name = "Chest"


func _open_chest() -> void:
	_chest.enabled = false
	create_tween().tween_property(_chest_lid, "rotation:x", -1.9, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	GameState.give_item("phoenix_plume")
	GameState.flags["sanctum_cleared"] = true
	GameState.show_message("You found the PHOENIX PLUME!\n\nA single feather that never stops burning. Hold JUMP while falling to spread wings of flame and glide.")


func _sigil(pos: Vector3) -> void:
	var ring := MeshInstance3D.new()
	ring.mesh = MeshKit.ring(0.95, 0.95, Vector2(0.09, 0.09), 32)
	ring.material_override = _gold
	ring.position = pos
	ring.rotation.x = PI / 2.0
	add_child(ring)
	_part(self, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.08), Mats.toon(Color(1.0, 0.5, 0.1), {"emission": Color(2.4, 0.9, 0.1), "outline": 0.0}), pos, Vector3(1.0, 1.0, 0.4))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 3.0
	light.omni_range = 10.0
	light.position = pos + Vector3(0, 0, 1.0)
	add_child(light)
