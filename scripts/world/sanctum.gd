class_name Sanctum
extends Dungeon
## The Sanctum - the first dungeon. Three chambers on a line running toward -Z:
##   1. Hall of the Cycle  - a riddle: wake four braziers in the order of a phoenix's life.
##   2. Hall of Cinders    - the doors seal until every cinderling is put out.
##   3. Vault of the Plume - the reward: the Phoenix Plume (gliding).

const RIDDLE := "Born of what remains when fire dies,\nI sleep in a shell beneath the skies.\nOn golden wings I greet the sun,\nthen burn - and end where I'd begun.\n\nWake the four braziers in the order of my life."
const ORDER: Array[String] = ["ash", "egg", "wing", "flame"]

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
	setup(99, Color(0.60, 0.52, 0.47), Color(0.38, 0.35, 0.42), Color(0.50, 0.45, 0.47))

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
	mural(Vector3(5.85, 1.9, -47.0), -PI / 2.0, "A mural, older than the stone it is painted on. A girl with hair like a brushfire stands exactly where you are standing, one hand on this same chest.\n\nThe paint has been restored many times. The girl has not changed.", Color(0.72, 0.10, 0.10))

	var leave := Interactable.new("Leave the Sanctum", 2.6, func() -> void: get_tree().call_group("main", "goto", "hollow"))
	leave.position = Vector3(0, 1.0, 1.6)
	add_child(leave)
	_block(Vector3(4.0, 4.0, 0.3), Vector3(0, 2.0, 2.2), Mats.toon(Color(0.9, 0.75, 0.5), {"emission": Color(1.2, 0.9, 0.5), "outline": 0.0}), false)


func _ready() -> void:
	if not GameState.has_item("phoenix_plume"):
		GameState.set_objective("Solve the riddle of the Sanctum")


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


# ------------------------------------------------------------------ dressing

func _decorate() -> void:
	dress([[2.0, -16.0, 16.0], [-22.0, -38.0, 16.0], [-42.0, -54.0, 12.0]], [-16.5, -21.5, -38.5, -41.5])
	var cloth := Mats.toon(Color(0.72, 0.10, 0.10), {"color2": Color(0.40, 0.04, 0.08), "gradient": 1.0, "outline": 0.01})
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

func _process(delta: float) -> void:
	super(delta)
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	if _trial_state == 0 and ember.global_position.z < -24.5:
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
	GameState.show_message("Flick: \"Wings! Well - borrowed ones. Hold jump when you're falling and try not to scream. Also: that girl in the painting has your nose.\"")
