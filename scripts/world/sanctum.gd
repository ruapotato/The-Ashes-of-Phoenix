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
	super()
	if not GameState.has_item("phoenix_plume"):
		GameState.set_objective("Solve the riddle of the Sanctum")


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.1, 0.2), PI]


# ------------------------------------------------------------------ the riddle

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
