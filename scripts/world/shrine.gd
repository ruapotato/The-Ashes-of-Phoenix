class_name Shrine
extends Dungeon
## The Stillwater Shrine, under the island in Mirrormere - the second dungeon.
##   1. Hall of Four Watchers - turn four statues to face their vigils (a compass riddle).
##   2. The Sunken Span       - a flooded pit crossed by gliding from pillar to pillar.
##   3. The Warden's Pool     - the Stillwater Warden.
##   4. Vault of the Heartflame - the Flare, and the truth about the three embers.

const RIDDLE := "The heron wades to meet the rising sun.\nThe frog sings the sun down to its bed.\nThe fish goes where the river goes: south, to the sea.\nThe owl alone keeps watch on the star that never moves.\n\nTurn the four watchers to their vigils. The needle in the floor points north."
const LORE := "Carved in the vault wall:\n\nWHEN THE FIRST PHOENIX COULD BURN NO LONGER, IT DID NOT DIE. IT DIVIDED.\nONE EMBER UNDER THE MOUNTAIN. ONE UNDER THE WATER. ONE UNDER THE BELL.\nWHILE THE THREE ARE COLD, THE HOLLOW KING WALKS, AND ALL FIRE TURNS TO CINDER.\n\nYou have woken the ember under the water. Two remain."
# facing index: 0 south (+Z), 1 east (+X), 2 north (-Z), 3 west (-X)
const VIGIL := {"heron": 1, "frog": 3, "fish": 0, "owl": 2}
const DROP := 2.4

var _watchers: Dictionary = {}
var _door_watch: StaticBody3D
var _door_pool_in: StaticBody3D
var _door_pool_out: StaticBody3D
var _fight := 0         # 0 waiting, 1 fighting, 2 won
var _warden: Warden
var _chest: Chest


func _init() -> void:
	setup(404, Color(0.44, 0.56, 0.58), Color(0.27, 0.36, 0.44), Color(0.36, 0.46, 0.50), Color(0.20, 0.42, 0.34))
	banner_color = Color(0.12, 0.40, 0.55)
	kill_y = -7.5
	checkpoint = Vector3(0, 0.3, -25.5)

	# 1. the watchers
	_room(2.0, -18.0, 18.0, false, true)
	_room(-18.0, -24.0, 4.0, true, true, true)
	_door_watch = _door(-18.5, true)
	var tablet := _block(Vector3(1.6, 2.0, 0.35), Vector3(0, 1.0, -1.5), _stone_dark)
	tablet.name = "Tablet"
	for y: float in [1.55, 1.25, 0.95]:
		_block(Vector3(1.2, 0.12, 0.05), Vector3(0, y, -1.30), _gold, false)
	var read := Interactable.new("Read the tablet", 2.4, func() -> void: GameState.show_message(RIDDLE))
	read.position = Vector3(0, 1.0, -0.9)
	add_child(read)
	_compass(Vector3(0, 0.02, -9.0))
	_watcher("heron", Vector3(-5.5, 0, -5.0), 3)
	_watcher("frog", Vector3(5.5, 0, -5.0), 0)
	_watcher("fish", Vector3(-5.5, 0, -13.0), 2)
	_watcher("owl", Vector3(5.5, 0, -13.0), 1)

	# 2. the span: ledges at each end of a flooded pit, three pillars descending between them
	_span()

	# 3 and 4 sit lower, at the far side of the span
	begin_section(-DROP)
	_room(-58.0, -64.0, 4.0, true, true, true)
	_room(-64.0, -86.0, 20.0, true, true)
	_room(-86.0, -90.0, 4.0, true, true, true)
	_room(-90.0, -102.0, 12.0, true, false)
	_door_pool_in = _door(-63.5, false)
	_door_pool_out = _door(-86.5, true)
	for z: float in [-68.0, -82.0, -94.0]:
		var half: float = 5.4 if z < -90.0 else 9.4
		_torch(Vector3(-half, 3.0, z))
		_torch(Vector3(half, 3.0, z))
	_block(Vector3(5, 0.4, 5), Vector3(0, 0.2, -98), _stone_dark)
	_chest = Chest.new("heartflame", "You hold the HEARTFLAME!\n\nThe ember under the water wakes and settles behind your ribs. Press Q (or B) to release a FLARE: a ring of phoenix fire that scorches everything near you - and burns through what no forge could.")
	_chest.position = Vector3(0, 0.4, -98)
	_root.add_child(_chest)
	_sigil(Vector3(0, 3.6, -101.9))
	var lore := Interactable.new("Read the carving", 2.6, func() -> void:
		GameState.show_message(LORE)
		GameState.set_objective("Burn through the rockslide on the Pyre Pass, north of the Sunstone Circle"))
	lore.position = Vector3(-4.5, 1.2, -96.0)
	_root.add_child(lore)
	_block(Vector3(0.3, 2.4, 3.0), Vector3(-5.7, 1.6, -96.0), _gold, false)
	var out := Interactable.new("Step into the light", 2.6, func() -> void: get_tree().call_group("main", "goto", "field"))
	out.position = Vector3(4.5, 1.0, -96.0)
	_root.add_child(out)
	_block(Vector3(0.3, 3.6, 2.4), Vector3(5.8, 1.8, -96.0), Mats.toon(Color(0.7, 0.9, 1.0), {"emission": Color(0.8, 1.2, 1.6), "outline": 0.0}), false)
	dress([[-64.0, -86.0, 20.0], [-90.0, -102.0, 12.0]], [-63.5, -86.5, -89.5])

	_root = self
	dress([[2.0, -18.0, 18.0]], [-18.5])
	for z: float in [-3.0, -15.0, -26.0]:
		_torch(Vector3(-8.4 if z > -20.0 else -7.4, 3.0, z))
		_torch(Vector3(8.4 if z > -20.0 else 7.4, 3.0, z))
	var leave := Interactable.new("Climb back to the island", 2.6, func() -> void: get_tree().call_group("main", "goto", "field"))
	leave.position = Vector3(0, 1.0, 1.6)
	add_child(leave)
	_block(Vector3(4.0, 4.0, 0.3), Vector3(0, 2.0, 2.2), Mats.toon(Color(0.7, 0.9, 1.0), {"emission": Color(0.8, 1.2, 1.6), "outline": 0.0}), false)


func _ready() -> void:
	if not GameState.has_item("heartflame"):
		GameState.set_objective("Find the ember that sleeps under Mirrormere")


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.1, 0.2), PI]


# ------------------------------------------------------------------ 1. the watchers

func _compass(at: Vector3) -> void:
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_part(self, MeshKit.ring(3.0, 3.0, Vector2(0.10, 0.02), 48), inlay, at)
	for k in 4:
		var a: float = TAU * k / 4.0
		_part(self, MeshKit.tube(PackedVector3Array([at + Vector3(cos(a) * 0.4, 0, sin(a) * 0.4), at + Vector3(cos(a) * 2.9, 0, sin(a) * 2.9)]), [Vector2(0.16, 0.02), Vector2(0.02, 0.02)], 6, Vector3.UP), inlay, Vector3.ZERO)
	# the north needle: long, bright, pointing at -Z
	var needle := Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.8, 1.8, 2.4), "outline": 0.0})
	_part(self, MeshKit.tube(PackedVector3Array([at + Vector3(0, 0.01, 0.2), at + Vector3(0, 0.01, -4.2)]), [Vector2(0.28, 0.025), Vector2(0.02, 0.02)], 6, Vector3.UP), needle, Vector3.ZERO)
	_part(self, MeshKit.gem(4, 0.5, 0.9, 0.9, 0.1), needle, at + Vector3(0, 0.1, -4.6), Vector3(0.4, 0.2, 0.6))


func _watcher(id: String, pos: Vector3, facing: int) -> void:
	_block(Vector3(1.5, 0.7, 1.5), pos + Vector3(0, 0.35, 0), _stone_dark)
	var st := StaticBody3D.new()
	st.position = pos + Vector3(0, 0.7, 0)
	st.rotation.y = facing * PI / 2.0
	add_child(st)
	var jade := Mats.toon(Color(0.42, 0.72, 0.62), {"outline": 0.02, "spec": 0.6, "rim": 0.6})
	var eye := Mats.toon(Color(1.0, 0.8, 0.3), {"emission": Color(1.6, 1.0, 0.2), "outline": 0.0})
	match id:
		"heron":
			_part(st, MeshKit.column([[0.0, 0.05, 0.05], [0.9, 0.05, 0.05]], 6), jade, Vector3(0.08, 0, 0))
			_part(st, MeshKit.column([[0.0, 0.05, 0.05], [0.9, 0.05, 0.05]], 6), jade, Vector3(-0.08, 0, 0))
			_part(st, _ball, jade, Vector3(0, 1.15, -0.05), Vector3(0.26, 0.34, 0.40))
			_part(st, MeshKit.tube(MeshKit.bezier(Vector3(0, 1.3, 0.2), Vector3(0, 1.7, 0.45), Vector3(0, 1.9, 0.1), Vector3(0, 2.15, 0.28), 8), [0.09, 0.07, 0.06, 0.06, 0.06, 0.06, 0.07, 0.09, 0.10], 8), jade, Vector3.ZERO)
			_part(st, MeshKit.tube(PackedVector3Array([Vector3(0, 2.15, 0.32), Vector3(0, 2.08, 0.95)]), [0.06, 0.01], 6), eye, Vector3.ZERO)
		"frog":
			_part(st, MeshKit.blob(21, 0.12, 1.2, 0.5), jade, Vector3(0, 0.42, 0), Vector3(0.62, 0.48, 0.66))
			for sx: float in [1.0, -1.0]:
				_part(st, _ball, jade, Vector3(sx * 0.26, 0.86, 0.34), Vector3(0.17, 0.17, 0.17))
				_part(st, _ball, eye, Vector3(sx * 0.26, 0.88, 0.47), Vector3(0.09, 0.09, 0.06))
				_part(st, _ball, jade, Vector3(sx * 0.52, 0.16, 0.30), Vector3(0.20, 0.12, 0.30))
		"fish":
			_part(st, MeshKit.column([[0.0, 0.22, 0.22], [0.5, 0.08, 0.08]], 8), jade, Vector3.ZERO)
			_part(st, _ball, jade, Vector3(0, 0.95, 0.05), Vector3(0.20, 0.36, 0.72))
			_part(st, MeshKit.tube(PackedVector3Array([Vector3(0, 0.95, -0.6), Vector3(0, 0.95, -1.1)]), [Vector2(0.03, 0.06), Vector2(0.03, 0.42)], 6, Vector3.RIGHT), jade, Vector3.ZERO)
			_part(st, MeshKit.tube(PackedVector3Array([Vector3(0, 1.25, 0.1), Vector3(0, 1.55, -0.25)]), [Vector2(0.03, 0.22), Vector2(0.02, 0.04)], 6, Vector3.RIGHT), jade, Vector3.ZERO)
			for sx: float in [1.0, -1.0]:
				_part(st, _ball, eye, Vector3(sx * 0.17, 1.02, 0.50), Vector3(0.06, 0.07, 0.07))
		"owl":
			_part(st, MeshKit.blob(31, 0.10, 1.2, 0.3), jade, Vector3(0, 0.62, 0), Vector3(0.46, 0.64, 0.42))
			_part(st, _ball, jade, Vector3(0, 1.32, 0.02), Vector3(0.38, 0.34, 0.34))
			for sx: float in [1.0, -1.0]:
				_part(st, _ball, eye, Vector3(sx * 0.16, 1.36, 0.30), Vector3(0.13, 0.13, 0.06))
				_part(st, MeshKit.column([[0.0, 0.08, 0.06], [0.26, 0.01, 0.01]], 6), jade, Vector3(sx * 0.24, 1.58, 0.0))
			_part(st, MeshKit.tube(PackedVector3Array([Vector3(0, 1.28, 0.33), Vector3(0, 1.18, 0.46)]), [0.05, 0.01], 6), eye, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.6
	cyl.height = 1.6
	cs.shape = cyl
	cs.position.y = 0.8
	st.add_child(cs)
	var it := Interactable.new("Turn the %s" % id, 2.6, func() -> void: _turn(id))
	it.position = pos + Vector3(0, 1.4, 0)
	add_child(it)
	_watchers[id] = {"node": st, "facing": facing, "inter": it}


func _turn(id: String) -> void:
	if _door_watch.position.y < 0.0:
		return
	var w: Dictionary = _watchers[id]
	w["facing"] = (int(w["facing"]) + 1) % 4
	var node: Node3D = w["node"]
	create_tween().tween_property(node, "rotation:y", node.rotation.y + PI / 2.0, 0.35).set_trans(Tween.TRANS_SINE)
	Sfx.play("stone", -10.0, 1.8)
	for k: String in _watchers:
		if int(_watchers[k]["facing"]) != int(VIGIL[k]):
			return
	for k: String in _watchers:
		(_watchers[k]["inter"] as Interactable).enabled = false
	_move_door(_door_watch, true)
	GameState.show_message("Each watcher finds its vigil. Somewhere below, water begins to move.")


# ------------------------------------------------------------------ 2. the span

func _span() -> void:
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.10, 0.35, 0.45, 0.8)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.emission_enabled = true
	water.emission = Color(0.02, 0.12, 0.16)
	water.roughness = 0.05
	_block(Vector3(16, 1.0, 4.0), Vector3(0, -0.5, -26.0), _stone)                 # near ledge
	_block(Vector3(16, 1.0, 4.0), Vector3(0, -DROP - 0.5, -56.0), _stone)         # far ledge
	_block(Vector3(16, 0.1, 26.0), Vector3(0, -6.0, -41.0), water, false)
	_block(Vector3(16, 1.0, 34.0), Vector3(0, -9.0, -41.0), _stone_dark, false)
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(1.0, H + 9.0, 34.0), Vector3(sx * 8.5, (H - 9.0) * 0.5, -41.0), _stone_dark)
	_block(Vector3(18.0, H - 3.6, 1.0), Vector3(0, 3.6 + (H - 3.6) * 0.5, -24.5), _stone_dark)
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(7.0, H, 1.0), Vector3(sx * 5.5, H * 0.5, -24.5), _stone_dark)
		_block(Vector3(7.0, H + DROP, 1.0), Vector3(sx * 5.5, (H - DROP) * 0.5, -58.5), _stone_dark)
	_block(Vector3(18.0, H - 3.6 + DROP, 1.0), Vector3(0, 3.6 - DROP + (H - 3.6 + DROP) * 0.5, -58.5), _stone_dark)
	_block(Vector3(18, 0.4, 36), Vector3(0, H + 2.7, -41), Mats.toon(Color(0.06, 0.08, 0.11), {"outline": 0.0, "rim": 0.0}), false)
	# three pillars, each a little lower than the last, so every hop is a short glide
	var tops: Array[Vector3] = [Vector3(-2.5, -0.6, -34.5), Vector3(3.0, -1.2, -41.5), Vector3(-2.0, -1.8, -48.5)]
	for top: Vector3 in tops:
		var body := StaticBody3D.new()
		body.position = top
		_part(body, MeshKit.column([[-9.0, 1.3, 1.3], [-0.5, 1.5, 1.5], [-0.25, 1.9, 1.9], [0.0, 1.8, 1.8]], 14), _trim, Vector3.ZERO)
		_part(body, MeshKit.ring(1.5, 1.5, Vector2(0.08, 0.02), 24), _gold, Vector3(0, 0.02, 0))
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 1.8
		cyl.height = 9.0
		cs.shape = cyl
		cs.position.y = -4.5
		body.add_child(cs)
		add_child(body)
	var hint := Interactable.new("Read the plaque", 2.4, func() -> void: GameState.show_message("THE SUNKEN SPAN\n\nThe bridge drowned with the ember. Those who carry a feather of the First need no bridge."))
	hint.position = Vector3(3.5, 1.0, -25.6)
	add_child(hint)
	_block(Vector3(0.9, 1.1, 0.2), Vector3(3.5, 0.55, -24.95), _gold, false)


# ------------------------------------------------------------------ 3. the warden

func _process(delta: float) -> void:
	super(delta)
	var amber: Node3D = get_tree().get_first_node_in_group("player")
	if amber == null:
		return
	if amber.global_position.z < -55.0 and amber.global_position.y > -DROP - 0.5:
		checkpoint = Vector3(0, -DROP + 0.3, -60.0)
	if _fight == 0 and amber.global_position.z < -67.0:
		_fight = 1
		_move_door(_door_pool_in, false)
		_warden = Warden.new()
		_warden.position = Vector3(0, 0.1, -80.0)
		_root.add_child(_warden)
		_warden.died.connect(_on_warden_down)
		GameState.show_message("The pool shudders. Something that has stood guard since the first ash fell opens two cold blue eyes.\n\nThe STILLWATER WARDEN. Its stone turns your blade - except in the moments after it strikes.")


func _on_warden_down() -> void:
	_fight = 2
	_move_door(_door_pool_in, true)
	_move_door(_door_pool_out, true)
	GameState.max_hearts += 1
	GameState.heal_full()
	GameState.flags["warden_down"] = true
	GameState.show_message("The Warden bows, and comes apart like a held breath let go.\n\nIts stillness passes into you. You gained a HEART.")
