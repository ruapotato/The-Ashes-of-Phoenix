class_name Forge
extends Dungeon
## The Pyre Forge, inside Mount Pyre - the third dungeon.
##   1. The Cold Hearth  - three dead braziers across a river of slag: wake them with the wand.
##   2. The Bellows Hall - pillars over the slag; the chest in the middle holds ASH FORM. The way
##                         on is a vent of rising air and a grate: neither can be passed in the flesh.
##   3. The Smith's Rest - a barred hall, and a third mural.

const MURAL := "A third mural, scorched at the edges. The same girl, in the leather apron of a smith, standing in a furnace mouth. She is on fire.\n\nShe is smiling. The grey shape behind her is not."

var _targets: Array[FireTarget] = []
var _door_hearth: StaticBody3D
var _bridge: StaticBody3D
var _slag_mat: ShaderMaterial
var _fight := 0
var _foes: Array = []


func _init() -> void:
	setup(733, Color(0.36, 0.30, 0.30), Color(0.20, 0.17, 0.19), Color(0.30, 0.24, 0.24), Color(0.30, 0.14, 0.08))
	banner_color = Color(0.20, 0.18, 0.20)
	kill_y = -1.2
	checkpoint = Vector3(0, 0.3, -2.0)
	_slag_mat = Mats.toon(Color(1.0, 0.45, 0.08), {"emission": Color(3.2, 1.0, 0.1), "outline": 0.0, "grain": 0.5, "grain_scale": 0.9})

	# 1. the cold hearth
	_room(2.0, -18.0, 16.0, false, true, false, false)
	_block(Vector3(16, 1.0, 8.0), Vector3(0, -0.5, -2.0), _stone)
	_block(Vector3(16, 1.0, 3.0), Vector3(0, -0.5, -16.5), _stone)
	_slag(Vector3(0, -1.6, -10.5), Vector2(16, 9))
	_door_hearth = _door(-18.5, true)
	for p: Vector3 in [Vector3(-5.5, 0, -16.4), Vector3(5.5, 0, -16.4), Vector3(0, 0, -10.5)]:
		if p.z > -12.0:
			var isle := StaticBody3D.new()
			isle.position = p
			_part(isle, MeshKit.column([[-3.0, 1.0, 1.0], [-0.3, 1.2, 1.2], [0.0, 1.1, 1.1]], 12), _trim, Vector3.ZERO)
			add_child(isle)
		var t := FireTarget.new()
		t.position = p
		add_child(t)
		t.kindled.connect(_on_kindled)
		_targets.append(t)
	_bridge = _block(Vector3(3.0, 0.5, 9.4), Vector3(0, -3.2, -10.5), _trim) as StaticBody3D
	var tablet := Interactable.new("Read the plate", 2.4, func() -> void: GameState.show_message("Stamped into an iron plate:\n\nNO HAND LIGHTS THIS FORGE. THE SMITH LIT IT FROM WHERE SHE STOOD."))
	tablet.position = Vector3(3.0, 1.0, -4.6)
	add_child(tablet)
	_block(Vector3(1.3, 1.1, 0.25), Vector3(3.0, 0.55, -5.4), _stone_dark, false)
	_block(Vector3(1.0, 0.6, 0.06), Vector3(3.0, 0.7, -5.25), Mats.toon(Color(0.22, 0.18, 0.18), {"outline": 0.01, "spec": 0.6}), false)

	# 2. the bellows hall
	_room(-18.0, -24.0, 4.0, true, true, true)
	_room(-24.0, -60.0, 16.0, true, true, false, false)
	_block(Vector3(16, 1.0, 4.0), Vector3(0, -0.5, -26.0), _stone)
	_block(Vector3(16, 1.0, 4.0), Vector3(0, -0.5, -58.0), _stone)
	_slag(Vector3(0, -1.6, -42.0), Vector2(16, 28))
	for top: Array in [[Vector3(-3.0, 0, -33.0), 1.7], [Vector3(3.0, 0, -39.0), 1.7], [Vector3(0, 0, -45.5), 3.6]]:
		var pos: Vector3 = top[0]
		var r: float = top[1]
		var body := StaticBody3D.new()
		body.position = pos
		_part(body, MeshKit.column([[-4.0, r * 0.75, r * 0.75], [-0.5, r * 0.85, r * 0.85], [-0.25, r * 1.05, r * 1.05], [0.0, r, r]], 16), _trim, Vector3.ZERO)
		_part(body, MeshKit.ring(r * 0.82, r * 0.82, Vector2(0.08, 0.02), 28), _gold, Vector3(0, 0.02, 0))
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = r
		cyl.height = 4.0
		cs.shape = cyl
		cs.position.y = -2.0
		body.add_child(cs)
		add_child(body)
	var chest := Chest.new("ashform", "You remember ASH FORM.\n\nPress C (or the left bumper) to let go of your shape and drift as ash for a breath. Nothing can strike what is already burnt. Bars cannot hold it. And rising air will carry it.")
	chest.position = Vector3(0, 0, -46.5)
	add_child(chest)
	chest.opened.connect(func() -> void:
		GameState.show_message("Flick: \"WHOA. Warn me next time! I was IN that hair. ...It's fine. I'm fine. I came back too. Apparently I do that.\""))
	# the vent between the middle pillar and the far ledge, and the grate that is the only way out
	var vent := Draft.new(Vector3(5.0, 9.0, 4.4), Vector3(0, 30, 0))
	vent.position = Vector3(0, 2.6, -52.2)
	add_child(vent)
	_part(self, MeshKit.column([[-2.0, 2.2, 1.9], [-1.5, 2.6, 2.2]], 12), _trim, Vector3(0, 0, -52.2))
	_grate(Vector3(0, 1.8, -60.5), Vector3(4.0, 3.6, 0.3))
	var plaque := Interactable.new("Read the plate", 2.4, func() -> void: GameState.show_message("THE BELLOWS HALL\n\nThe smith never used the door. She went out with the smoke."))
	plaque.position = Vector3(-3.5, 1.0, -26.2)
	add_child(plaque)
	_block(Vector3(1.0, 0.6, 0.06), Vector3(-3.5, 1.3, -24.95), Mats.toon(Color(0.22, 0.18, 0.18), {"outline": 0.01, "spec": 0.6}), false)

	# 3. the smith's rest: a hall cut in two by bars
	_room(-60.0, -66.0, 4.0, true, true, true)
	_room(-66.0, -88.0, 18.0, true, false)
	_grate(Vector3(0, 1.8, -77.0), Vector3(18.0, 3.6, 0.3))
	_block(Vector3(18.0, H - 3.6, 0.6), Vector3(0, 3.6 + (H - 3.6) * 0.5, -77.0), _stone_dark)
	mural(Vector3(0, 2.1, -87.9), 0.0, MURAL, Color(0.42, 0.26, 0.16), true)
	var shard := Chest.new("forge_shard", "Inside, wrapped in a smith's glove: an EMBER SHARD.")
	shard.position = Vector3(-5.5, 0, -84.0)
	shard.rotation.y = 0.5
	add_child(shard)
	shard.opened.connect(func() -> void: GameState.add_shard())
	var out := Interactable.new("Follow the smoke out", 2.6, func() -> void: get_tree().call_group("main", "goto", "field"))
	out.position = Vector3(6.0, 1.0, -85.0)
	add_child(out)
	_block(Vector3(0.3, 3.6, 2.4), Vector3(8.8, 1.8, -85.0), Mats.toon(Color(1.0, 0.8, 0.5), {"emission": Color(1.6, 1.0, 0.4), "outline": 0.0}), false)

	for z: float in [-2.0, -14.0, -28.0, -56.0, -70.0, -84.0]:
		var half: float = 8.4 if z < -66.0 else 7.4
		_torch(Vector3(-half, 3.0, z))
		_torch(Vector3(half, 3.0, z))
	dress([[2.0, -18.0, 16.0], [-66.0, -88.0, 18.0]], [-18.5, -23.5, -65.5])
	var leave := Interactable.new("Go back down the pass", 2.6, func() -> void: get_tree().call_group("main", "goto", "field"))
	leave.position = Vector3(0, 1.0, 1.6)
	add_child(leave)
	_block(Vector3(4.0, 4.0, 0.3), Vector3(0, 2.0, 2.2), Mats.toon(Color(0.9, 0.75, 0.5), {"emission": Color(1.2, 0.9, 0.5), "outline": 0.0}), false)


func _ready() -> void:
	super()
	if not GameState.has_item("ashform"):
		GameState.set_objective("Relight the Pyre Forge")
		GameState.show_message("Flick: \"Oh, it's WARM in here. Finally. Everything's cold, though - the fires, I mean. Somebody put this whole forge out on purpose.\"")


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.1, 0.2), PI]


## A pool of molten slag. Falling in sends Ember back to the last safe ledge.
func _slag(center: Vector3, extent: Vector2) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(extent.x, 0.2, extent.y)
	mi.mesh = bm
	mi.material_override = _slag_mat
	mi.position = center
	add_child(mi)
	_block(Vector3(extent.x, 1.0, extent.y), center + Vector3(0, -3.0, 0), _stone_dark, false)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.45, 0.12)
	glow.light_energy = 3.5
	glow.omni_range = maxf(extent.x, extent.y) * 0.9
	glow.position = center + Vector3(0, 1.5, 0)
	add_child(glow)


func _on_kindled() -> void:
	for t in _targets:
		if not t.lit:
			return
	_move_door(_door_hearth, true)
	create_tween().tween_property(_bridge, "position:y", -0.25, 1.4).set_trans(Tween.TRANS_SINE)
	GameState.show_message("Three fires. The slag shivers, and a walkway of black iron climbs out of it.")


func _process(delta: float) -> void:
	super(delta)
	var nix: Node3D = get_tree().get_first_node_in_group("player")
	if nix == null:
		return
	var p: Vector3 = nix.global_position
	if p.y > -0.3:
		if p.z < -24.5 and p.z > -27.5:
			checkpoint = Vector3(0, 0.3, -25.5)
		elif p.z < -43.0 and p.z > -48.0 and absf(p.x) < 3.0:
			checkpoint = Vector3(0, 0.3, -44.5)
		elif p.z < -56.5:
			checkpoint = Vector3(0, 0.3, -58.0)
	if _fight == 0 and p.z < -68.0:
		_fight = 1
		for q: Vector3 in [Vector3(-5, 0.3, -73), Vector3(5, 0.3, -72), Vector3(0, 0.3, -74.5), Vector3(-2, 0.3, -70)]:
			var c := Cinderling.new()
			c.position = q
			add_child(c)
