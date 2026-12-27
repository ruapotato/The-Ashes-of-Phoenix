class_name BurntKeepWard
extends BurntKeepCellars
## The Burnt Keep, ground level (floor y = 0): the Gatehouse, the Inner Ward that everything looks onto, the
## Guardroom (soot shadows, key 1), the Kitchen (dumb waiter, great hearth), the Bakehouse, and the Red Hall.

const HEARTH := Vector2(42.3, -30.0)
const LAND := Vector2(0.0, 4.5)              # the landing of the ward stair: its angle, and its height
const HALL_C := Vector2(-36.0, -58.5)
const CHAIR_RIGHT := 5                       # counting from the fire, from nought: the sixth
const THINGS: Array[String] = ["jug", "helm", "lantern", "glass", "boot"]     # as their shadows stand, left to right

const T_GATE := "STANDING ORDERS\n\nClose the gate at sunset.\n\n(Someone has pinned a note over it:)\nCLOSE IT NOW, NO MATTER WHO IS STILL OUTSIDE."
const T_DOOR := "ONLY THE RELIEF MAY PASS THIS DOOR.\n\nShe wears our ARMS, the right way around.\nShe comes at her HOUR: two watches after the gates are shut.\nShe knows the WORD for the night. If she misses dinner, we leave it at her place.\n\n          A. VANE, Captain of the Gate"
const T_ROTA := "THE WATCHES\n\nCANDLE . . 6 to 8\nHOUND . . 8 to 10\nOWL . . . 10 to 12\nMOON . . 12 to 2\nCAT . . . . 2 to 4\nCOCK . . . 4 to 6\n\nTHE GATE: Capt. Vane, until relieved."
const T_CARD := "HIGH TABLE, SEVEN PLACES\n(Count from the FIRE.)\n\nThe Captain sits in the MIDDLE.\nThe Steward sits at the end NEAREST THE FIRE, because he is always cold."
const T_SLATE := "NOTES FOR DINNER\n\nFather Corm sits next to the Captain, on the side by the fire.\nSurgeon Pell sits between Father Corm and the Steward.\n\nI put out seven plates. Six came back empty. Nobody has touched the last one.\nKEEP IT WARM FOR HER.\n---\nFlick: \"Somebody saved some dinner for her. That's really nice.\""

# ward
var wicket: Node3D
var wicket_it: Interactable
var b_stair1: Broken
var b_stair2: Broken
var great_door: StaticBody3D
var great_it: Interactable
var _lamps: Array = []                 # three: [flames, light]
var _wreck: Node3D
var key5_it: Interactable
# guardroom
var things: Array[String] = []         # what stands on each of the five plinths ("" = nothing)
var hand := ""
var _fit_told := -1
var thing_its: Array[Interactable] = []
var _thing_nodes: Array[Node3D] = []
var _hand_node: Node3D
var chest_k1: Chest
var _locker: Node3D
var b_lintel: Broken
# kitchen
var lock_kitchen: StaticBody3D
var dumb: AnimatableBody3D
var dumb_it: Interactable
var _dumb_down := false
var hearth: FireTarget
var riding := false
# hall
var b_chairs: Array[Broken] = []
var chair_its: Array[Interactable] = []


func _build_ward() -> void:
	_gatehouse()
	_inner_ward()
	_guardroom()
	_kitchen()
	_bakehouse()
	_red_hall()


# ====================================================================== the gatehouse

func _gatehouse() -> void:
	var r: Room = enter("gatehouse")
	r.back = Vector3(0, 0.3, -2.5)
	# the portcullis she came in by, run like wax
	var slag := _mat("slag", func() -> ShaderMaterial: return Mats.toon(Color(0.14, 0.12, 0.13), {"color2": Color(0.50, 0.22, 0.09), "gradient": 1.0, "outline": 0.012, "spec": 0.8, "emission": Color(0.12, 0.035, 0.0)}))
	var zs: float = r.wall_at("s", 0.0) - 0.35
	for k in 9:
		var x: float = -1.9 + k * 0.475
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(x, 4.0, zs), Vector3(x + sin(k * 1.7) * 0.2, 2.6, zs - 0.05), Vector3(x + sin(k * 2.9) * 0.3, 1.1, zs - 0.1), Vector3(x + sin(k * 0.7) * 0.4, 0.05, zs - 0.45)]), [0.10, 0.12, 0.15, 0.36], 7), slag, Vector3.ZERO)
	for y: float in [1.2, 2.3, 3.3]:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(-2.1, y, zs), Vector3(-0.7, y - 0.22, zs - 0.03), Vector3(0.8, y - 0.12, zs), Vector3(2.1, y, zs)]), _same(0.09, 4), 6), slag, Vector3.ZERO)
	for k in 3:
		_part(_root, MeshKit.blob(k + 2, 0.2, 1.2, 0.8), slag, Vector3(-1.4 + k * 1.3, 0.02, zs - 0.9 - 0.3 * (k % 2)), Vector3(0.8, 0.16, 0.6))
	var stop := StaticBody3D.new()
	_root.add_child(stop)
	WorldProps.collider(stop, Vector3(5.0, 4.4, 1.0), Vector3(0, 2.2, zs - 0.15))
	carving(Vector3(-3.6, 0, -8.6), 0.35, T_GATE)
	wicket = way_bars("gatehouse", "ward", 0.35)
	_light(Vector3(0, 4.2, -5.6), Color(1.0, 0.64, 0.36), 2.6, 12.0)
	_light(Vector3(0, 1.4, -1.0), Color(1.0, 0.44, 0.16), 1.6, 5.0)
	drips(r, 12, 2.2, 1)
	dress_room("gatehouse", 6, [Vector3(0, 0, 1)])
	timber(Vector3(4.8, 0, -9.6), Vector3(2.6, 4.6, -10.8), 0.4)
	timber(Vector3(5.4, 0, -4.4), Vector3(3.0, 3.6, -9.0), 0.36)
	sparks(Vector3(0, 0.4, -2.0), Vector3(4, 0.4, 2))
	pots([Vector3(-5.4, 0, -3.4), Vector3(-5.8, 0, -4.5)])


# ====================================================================== the inner ward

func _inner_ward() -> void:
	var r: Room = enter("ward")
	r.back = Vector3(0, 0.3, -18.8)
	wicket_it = lever(Vector3(3.4, 0, -19.4), PI, "Wind up the wicket", func() -> void:
		if done("wicket"):
			return
		mark("wicket")
		_wicket_up(false)
		tell("The iron bars go up."))[0]
	# an oak that was here before the walls, and is still here, in a manner of speaking
	var tree := StaticBody3D.new()
	tree.position = Vector3(-2.6, 0, -33.6)
	_root.add_child(tree)
	_part(tree, MeshKit.tube(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0.1, 1.4, 0.05), Vector3(-0.2, 3.2, 0.1), Vector3(0.1, 5.0, -0.1)]), [1.15, 0.66, 0.52, 0.34], 9), char_wood(), Vector3.ZERO)
	for k in 9:
		var a: float = k * 2.4
		var y: float = 3.0 + (k % 4) * 0.6
		var o := Vector3(cos(a), 0, sin(a))
		_part(tree, MeshKit.tube(MeshKit.bezier(Vector3(-0.1, y, 0), Vector3(0, y + 0.8, 0) + o * 0.8, Vector3(0, y + 1.2, 0) + o * 1.7, Vector3(0, y + 1.5 + 0.7 * (k % 3), 0) + o * 2.4, 7), [0.24, 0.20, 0.16, 0.12, 0.09, 0.06, 0.04, 0.015], 6), char_wood(), Vector3.ZERO)
	for k in 6:
		var a: float = k * TAU / 6.0
		_part(tree, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.5, 0.5, sin(a) * 0.5), Vector3(cos(a) * 1.3, 0.12, sin(a) * 1.3), Vector3(cos(a) * 2.2, -0.08, sin(a) * 2.2)]), [0.32, 0.2, 0.03], 6), char_wood(), Vector3.ZERO)
	WorldProps.cyl(tree, 0.75, 4.6)
	_light(Vector3(-2.6, 1.0, -31.8), Color(1.0, 0.46, 0.16), 2.0, 6.0)
	_part(_root, _ball, glow_mat("heartcoal", Color(1.0, 0.40, 0.10), 1.6), Vector3(-2.5, 1.2, -33.0), Vector3(0.16, 0.42, 0.14))
	# the great stair: a pier still stands with its landing on it, over the kitchen door. The rest is on the ground
	var c := Vector3(0, 0, -30)
	var land := StaticBody3D.new()
	land.position = c
	_root.add_child(land)
	for k in 3:
		var ps := PackedVector3Array()
		for j in 2:
			var a: float = deg_to_rad(-10.5 + 7.0 * (k + j))
			var o := Vector3(cos(a), 0, sin(a))
			for q: Vector2 in [Vector2(6.3, 4.5), Vector2(9.35, 4.5), Vector2(9.2, 3.95), Vector2(6.6, 3.95)]:
				ps.append(o * q.x + Vector3(0, q.y, 0))
		var l: Array = lump8(ps)
		_part(land, l[0], stone("ward"), l[1])
		land.add_child(hull_of(ps))
	for a: float in [-0.13, 0.13]:
		_part(land, MeshKit.column([[0.0, 0.62, 0.62], [0.4, 0.42, 0.42], [3.0, 0.36, 0.36], [3.6, 0.55, 0.55], [4.0, 0.8, 0.8]], 8), stone("ward"), Vector3(cos(a) * 7.7, 0, sin(a) * 7.7))
		WorldProps.cyl(land, 0.42, 4.0, Vector3(cos(a) * 7.7, 0, sin(a) * 7.7))
	b_stair1 = broken("stair_low", c)
	b_stair1.centre = Vector3(cos(0.75) * 7.9, 2.2, sin(0.75) * 7.9)
	b_stair1.reach = 10.0
	steps_round(b_stair1.whole, 6.4, 9.3, deg_to_rad(76), deg_to_rad(10), 0.0, 4.5, stone("ward"))
	b_stair2 = broken("stair_high", c)
	b_stair2.centre = Vector3(cos(-0.62) * 7.9, 6.7, sin(-0.62) * 7.9)
	b_stair2.reach = 10.0
	steps_round(b_stair2.whole, 6.4, 9.4, deg_to_rad(-10), deg_to_rad(-64), 4.5, 9.0, stone("ward"))
	for a: float in [1.15, 0.72, 0.34]:
		heap(Vector3(cos(a) * 7.9, 0, sin(a) * 7.9), 1.0, 9, int(a * 100.0), "ward", false, b_stair1.ruin)
	for a: float in [-0.45, -0.95]:
		heap(Vector3(cos(a) * 7.9, 0, sin(a) * 7.9), 1.0, 9, int(a * 100.0) + 900, "ward", false, b_stair2.ruin)
	b_stair1.mended.connect(func(on: bool) -> void:
		if on and once("stair1"):
			tell("Flick: \"That's only half of the stairs!\""))
	b_stair2.mended.connect(func(on: bool) -> void:
		if on and once("stair2"):
			tell("Behind you, the lower half of the stairs falls down again. The upper half holds."))
	_great_door(r)
	# where the strongroom stair comes up
	vault_trap = _hatch(Vector3(1.6, -0.02, VAULT_B.z), Vector2(4.4, 2.9), -1.0)
	for e: Array in [[Vector3(-0.9, 0, VAULT_B.z), 0.3]]:
		crate(e[0], Vector3(0.4, 0.4, 3.0), 0.0, stone("ward"))
	# what fell off the roofs
	heap(Vector3(-8.6, 0, -37.6), 1.9, 18, 21, "ward", true)
	heap(Vector3(8.4, 0, -21.4), 1.3, 12, 22, "ward", true)
	timber(Vector3(-9.8, 0.1, -36.4), Vector3(-5.8, 2.0, -38.8), 0.42)
	timber(Vector3(-10.4, 0, -21.8), Vector3(-11.8, 4.2, -25.0), 0.4)
	for e: Array in [[3.75, 6.6, ""], [5.55, 6.6, ""]]:
		hanging_cloth(r, e[0], e[1], 1.9, 3.8, e[2], Color(0.56, 0.10, 0.08), Color(0.86, 0.62, 0.22))
	for a: float in [0.55, 2.55, 3.65, 5.65]:
		sconce(r, a, 2.7, 2.0, 10.0)
	_light(Vector3(0, 11.0, -30), Color(1.0, 0.72, 0.58), 3.4, 20.0)
	_light(Vector3(-6, 5.5, -24), Color(0.72, 0.70, 1.0), 1.6, 13.0)
	beam(Vector3(5, 17, -26), Vector3(-3, 0.2, -31), 1.2, 3.6, Color(1.0, 0.74, 0.58), 0.10)
	ashfall(Vector3(0, 9, -30), Vector3(10, 6, 10), 150)
	pots([Vector3(10.4, 0, -35.8), Vector3(9.8, 0, -36.8), Vector3(-10.8, 0, -34.2)])
	_say("ward", "Flick: \"It's still warm in here, after a hundred years!\"")
	_pack("ward", "ward", [["c", Vector3(-6, 0.3, -27)], ["c", Vector3(5, 0.3, -35)], ["D", Vector3(-1, 0.1, -38.5)]])
	_pack("ward2", "ward", [["m", Vector3(-6, 3.4, -28)], ["m", Vector3(5, 3.6, -34)], ["c", Vector3(-7, 0.3, -24)]], func() -> bool: return done("vault"))


func _wicket_up(at_once: bool) -> void:
	if at_once:
		wicket.queue_free()
		return
	Sfx.play("ring", -6.0, 0.6)
	var tw := create_tween()
	tw.tween_property(wicket, "position:y", 5.6, 1.0)
	tw.tween_callback(wicket.queue_free)


func _great_door(r: Room) -> void:
	great_door = way_door("ward", "court", true, 0.12)
	great_door.set_meta("great", true)
	for sx: float in [-1.0, 1.0]:
		_part(great_door, MeshKit.shield_face(0.5, 0.5, 0.8, 0.1), brass(), Vector3(sx * 0.9, 0.1, 0.30))
	var z: float = r.wall_at("n", 0.0)
	for k in 3:
		var x: float = (k - 1) * 1.75
		var hold := Node3D.new()
		hold.position = Vector3(x, 4.95, z + 0.75)
		_root.add_child(hold)
		_part(hold, MeshKit.shield_face(0.62, 0.62, 0.82, 0.06), iron(), Vector3(0, 0.05, -0.12))
		_part(hold, sign_mesh(["owl", "candle", "cock"][k], 0.86, Color(0.13, 0.11, 0.12), Color(0.66, 0.58, 0.50)), painted("sign", {"grain": 0.0}), Vector3(0, 0.10, 0.02))
		_part(hold, MeshKit.column([[-0.10, 0.10, 0.10], [0.0, 0.22, 0.22], [0.10, 0.27, 0.27], [0.07, 0.2, 0.2]], 10), iron(), Vector3(0, 0.80, 0.1))
		var fl: Node3D = _flames(hold, 0.55)
		fl.position = Vector3(0, 0.84, 0.1)
		fl.visible = false
		var l := _light(Vector3(0, 1.3, 0.7), Color(1.0, 0.60, 0.26), 0.0, 6.0, hold)
		_lamps.append([fl, l])
	great_it = Interactable.new("Read the orders on the great door", 2.7, _at_the_door)
	great_it.position = Vector3(0, -0.6, 1.4)
	great_door.add_child(great_it)


func tokens() -> int:
	return int(done("arms")) + int(done("hour")) + int(done("word"))


func _show_lamps() -> void:
	for k in 3:
		var on: bool = done(["arms", "hour", "word"][k])
		(_lamps[k][0] as Node3D).visible = on
		(_lamps[k][1] as OmniLight3D).light_energy = 2.2 if on else 0.0
	if tokens() == 3:
		great_it.prompt = "Report for duty"


func _at_the_door() -> void:
	if done("great_door"):
		return
	if tokens() < 3:
		tell(T_DOOR)
		if tokens() == 0 and once("orders"):
			tell("Flick: \"There are three lamps over that door, and they're all out. I think somebody is waiting behind it.\"")
			GameState.set_objective("The great door opens for the relief: arms, hour and word")
		return
	mark("great_door")
	great_it.enabled = false
	tell("You have the arms, the hour and the word. You tell the door your name.\n\nBehind the door, someone very heavy stands up.\n---\nFlick: \"Let's break the pots first, in case there are hearts in them.\"")
	get_tree().create_timer(0.6, false).timeout.connect(func() -> void: _move_door(great_door, true))


## One of the three things the relief must have is hers.
func _token(id: String, text: String) -> void:
	if done(id):
		return
	mark(id)
	_show_lamps()
	Sfx.play("item", -4.0, 0.9)
	tell(text)
	var n: int = tokens()
	tell("(A lamp lights up over the great door. %s)" % ["", "Two are still dark.", "One is still dark.", "That is all of them."][n])
	if n == 3:
		GameState.set_objective("Report to the great door in the ward")


# ====================================================================== the guardroom: what the fire drew round

## The things that stood along the wall: a jug, a helm, a lantern, an hourglass, a boot. Painted `m`, or as they are.
func _thing(parent: Node3D, kind: String, m: Material = null) -> void:
	var a: Material = m if m else brass()
	var b: Material = m if m else iron()
	match kind:
		"jug":
			_part(parent, MeshKit.column([[0.0, 0.13, 0.13], [0.06, 0.20, 0.20], [0.24, 0.25, 0.25], [0.42, 0.16, 0.16], [0.56, 0.11, 0.11], [0.66, 0.15, 0.15]], 14), a, Vector3.ZERO)
			_part(parent, MeshKit.tube(MeshKit.bezier(Vector3(0.12, 0.58, 0), Vector3(0.44, 0.60, 0), Vector3(0.46, 0.22, 0), Vector3(0.2, 0.16, 0), 9), _same(0.035, 10), 6), a, Vector3.ZERO)
			_part(parent, MeshKit.tube(PackedVector3Array([Vector3(-0.1, 0.56, 0), Vector3(-0.24, 0.70, 0)]), [0.07, 0.02], 6), a, Vector3.ZERO)
		"helm":
			_part(parent, MeshKit.column([[0.0, 0.27, 0.27], [0.04, 0.23, 0.23], [0.24, 0.22, 0.22], [0.40, 0.15, 0.15], [0.48, 0.02, 0.02]], 14), m if m else steel(), Vector3.ZERO)
			_part(parent, MeshKit.tube(PackedVector3Array([Vector3(0, 0.44, 0), Vector3(-0.02, 0.72, 0), Vector3(0.14, 0.80, 0), Vector3(0.36, 0.62, 0)]), [0.03, 0.05, 0.08, 0.01], 6), a, Vector3.ZERO)
		"lantern":
			_part(parent, MeshKit.column([[0.0, 0.20, 0.20], [0.06, 0.20, 0.20], [0.07, 0.14, 0.14], [0.42, 0.14, 0.14], [0.43, 0.21, 0.21], [0.60, 0.05, 0.05]], 6), b, Vector3.ZERO)
			_part(parent, MeshKit.ring(0.12, 0.12, Vector2(0.022, 0.022), 16, 5), b, Vector3(0, 0.72, 0)).rotation.x = PI * 0.5
		"glass":
			_part(parent, MeshKit.column([[0.0, 0.21, 0.21], [0.05, 0.21, 0.21], [0.06, 0.15, 0.15], [0.20, 0.15, 0.15], [0.34, 0.03, 0.03], [0.48, 0.15, 0.15], [0.62, 0.15, 0.15], [0.63, 0.21, 0.21], [0.68, 0.21, 0.21]], 12), a, Vector3.ZERO)
		"boot":
			_part(parent, MeshKit.tube(PackedVector3Array([Vector3(-0.06, 0.70, 0), Vector3(-0.07, 0.40, 0), Vector3(-0.06, 0.14, 0)]), [0.17, 0.13, 0.13], 10), m if m else char_wood(), Vector3.ZERO)
			_part(parent, MeshKit.tube(PackedVector3Array([Vector3(-0.16, 0.10, 0), Vector3(0.1, 0.11, 0), Vector3(0.36, 0.07, 0)]), [0.10, 0.11, 0.05], 9), m if m else char_wood(), Vector3.ZERO)


func _guardroom() -> void:
	var r: Room = enter("guard")
	r.back = Vector3(-20.0, 0.3, -30.0)
	carving(Vector3(-21.4, 0, -38.1), 0.35, T_ROTA, "Read the watch-rota")
	carving(Vector3(-40.0, 0, -25.6), 0.5, "KIT INSPECTION\n\nPUT EVERYTHING BACK WHERE IT WAS, or the locker with the key stays closed.\nIf you do not remember, look at the shadows on the wall.", "Read the sergeant's notice")
	# five plinths under a wall the fire painted black, except where something was in the way
	var pale := paint("pale", Color(0.66, 0.60, 0.54), {"outline": 0.0, "rim": 0.0, "grain": 0.3, "grain_scale": 5.0})
	for i in 5:
		var x: float = -34.9 + i * 2.2
		var zw: float = r.wall_at("s", x)
		# the wall curves: what is painted on it lies along it
		var turn: float = atan2(r.wall_at("s", x + 0.6) - r.wall_at("s", x - 0.6), 1.2)
		var off := Vector3(sin(turn), 0, -cos(turn))
		soot_cloud(_root, Vector3(x, 2.05, zw) + off * 0.29, Vector2(3.0, 3.1), i * 1.9 + 0.4, PI - turn)
		var pl := StaticBody3D.new()
		pl.position = Vector3(x, 0, zw - 1.15)
		_root.add_child(pl)
		_part(pl, MeshKit.round_box(Vector3(0.9, 0.8, 0.66), 0.06, 0.05, i), stone("guard"), Vector3(0, 0.4, 0))
		_part(pl, MeshKit.round_box(Vector3(1.06, 0.12, 0.80), 0.04, 0.03, i + 5), oak(), Vector3(0, 0.84, 0))
		WorldProps.collider(pl, Vector3(1.0, 0.95, 0.8), Vector3(0, 0.46, 0))
		var sh := Node3D.new()
		sh.position = Vector3(x, 1.62, zw) + off * 0.35
		sh.rotation.y = -turn
		sh.scale = Vector3(1.35, 1.35, 0.03)
		_root.add_child(sh)
		_thing(sh, THINGS[i], pale)
		var n := Node3D.new()
		n.position = Vector3(0, 0.90, 0)
		pl.add_child(n)
		_thing_nodes.append(n)
		var it := Interactable.new("", 1.5, _touch_thing.bind(i))
		it.position = Vector3(0, 1.0, -0.8)
		pl.add_child(it)
		thing_its.append(it)
	things = ["boot", "lantern", "jug", "helm", "glass"]
	_hand_node = Node3D.new()
	add_child(_hand_node)
	_show_things()
	# the key locker: a cupboard in the wall behind bars
	chest_k1 = key_chest(Vector3(-41.0, 0, -31.6), PI * 0.5, false, "k1")
	_locker = Node3D.new()
	_locker.position = Vector3(-40.2, 0, -31.6)
	_root.add_child(_locker)
	var keep: Node3D = _root
	_root = _locker
	_grate(Vector3(0, 1.2, 0), Vector3(0.12, 2.4, 2.6))
	_root = keep
	for sz: float in [-1.0, 1.0]:
		crate(Vector3(-41.1, 0, -31.6 + sz * 1.45), Vector3(2.0, 2.6, 0.34), 0.0, stone("guard"))
	crate(Vector3(-41.1, 2.5, -31.6), Vector3(2.1, 0.3, 3.3), 0.0, oak())
	# bunks, a cold hearth, a table with a game of dice on it that nobody won
	for e: Array in [[-38.6, -39.9, 0.0], [-25.7, -40.1, 0.06]]:
		for y: float in [0.45, 1.6]:
			_part(_root, MeshKit.round_box(Vector3(2.5, 0.14, 1.1), 0.04, 0.03, int(y * 9.0)), char_wood(), Vector3(e[0], y, e[1])).rotation = Vector3(0.0, e[2], 0.10 if y > 1.0 else 0.0)
		var b := StaticBody3D.new()
		b.position = Vector3(e[0], 0, e[1])
		_root.add_child(b)
		WorldProps.collider(b, Vector3(2.5, 1.7, 1.1), Vector3(0, 0.85, 0))
		for q: Vector2 in [Vector2(-1.2, -0.5), Vector2(1.2, -0.5), Vector2(-1.2, 0.5), Vector2(1.2, 0.5)]:
			_part(b, MeshKit.round_box(Vector3(0.14, 1.9, 0.14), 0.03, 0.02), char_wood(), Vector3(q.x, 0.95, q.y))
	crate(Vector3(-28.9, 0, -33.4), Vector3(1.7, 0.8, 1.1), 0.3)
	for k in 5:
		_part(_root, MeshKit.round_box(Vector3(0.10, 0.10, 0.10), 0.02), paint("bone", Color(0.86, 0.82, 0.72)), Vector3(-29.3 + k * 0.2, 0.86, -33.3 + 0.14 * sin(k * 2.0))).rotation.y = k
	b_lintel = broken("lintel", way_point("guard", "hall", 0.4))
	b_lintel.centre = Vector3(0, 1.8, 0)
	b_lintel.reach = 9.0
	for i in 11:         # whole, it is an arch one can walk under; broken, it is all in the doorway
		var u: float = -1.0 + 0.2 * i
		var y: float = arch(u * 0.93, 3.4)
		piece(b_lintel, MeshKit.round_box(Vector3(0.62, 0.62 if absf(u) < 0.95 else 2.2, 0.9), 0.07, 0.05, i), stone("gate"), Vector3(u * 1.72, y + 0.1 if absf(u) < 0.95 else 1.1, 0), Vector3(0, 0, -u * 0.7 if absf(u) < 0.95 else 0.0))
	heap(Vector3(-0.8, 0, 0.1), 1.3, 14, 31, "gate", false, b_lintel.ruin)
	heap(Vector3(0.9, 0, -0.1), 1.3, 14, 32, "gate", false, b_lintel.ruin)
	heap(Vector3(0.0, 0.9, 0.0), 1.2, 12, 33, "gate", false, b_lintel.ruin)
	timber(Vector3(-1.6, 0.1, 0.5), Vector3(1.4, 2.9, -0.2), 0.4, false, b_lintel.ruin)
	WorldProps.collider(b_lintel.ruin, Vector3(4.0, 3.4, 1.2), Vector3(0, 1.7, 0))
	b_lintel.mended.connect(func(on: bool) -> void:
		if on and once("lintel"):
			tell("The stones go back together, and now there is a door."))
	_light(Vector3(-30.5, 4.6, -30), Color(1.0, 0.74, 0.44), 2.6, 15.0)
	hang_lamp(Vector3(-24.4, 7.4, -27.0), 2.6, 0.95, Color(1.0, 0.72, 0.42), 2.0, 11.0)
	hang_lamp(Vector3(-36.4, 7.4, -33.6), 2.6, 0.95, Color(1.0, 0.72, 0.42), 2.0, 11.0)
	_guard_things(r)
	_light(Vector3(-30.5, 2.6, -21.5), Color(1.0, 0.80, 0.54), 2.0, 8.0)
	dress_room("guard", 10, [Vector3(-42.6, 0, -31.6), Vector3(-34.5, 0, -17.5), Vector3(-30.5, 0, -17.5), Vector3(-26.5, 0, -17.5), Vector3(-38.6, 0, -41.5), Vector3(-25.5, 0, -41.5)])
	_say("guard", "Flick: \"Look at the wall! The fire left a shadow of everything that was standing there!\"")
	_pack("guard", "guard", [["c", Vector3(-32.5, 0.3, -28)], ["c", Vector3(-27.5, 0.3, -27.5)], ["m", Vector3(-34.5, 3.0, -34)]])


## More bunks along the walls, and what the watch played with: a ring let into the boards for quoits.
func _guard_things(_r: Room) -> void:
	inlay(Vector3(-25.0, 0, -25.4), 1.9, 0.12, "guard")
	inlay(Vector3(-25.0, 0, -25.4), 0.5, 0.12, "guard")
	_part(_root, MeshKit.column([[0.0, 0.10, 0.10], [0.05, 0.06, 0.06], [0.42, 0.05, 0.05], [0.46, 0.0, 0.0]], 8), iron(), Vector3(-25.0, 0, -25.4))
	for e: Array in [[-25.0, 0.05, -25.4, 0.0], [-24.2, 0.02, -25.9, 0.0], [-26.0, 0.02, -24.6, 0.0], [-23.4, 0.02, -24.5, 0.0]]:
		_part(_root, MeshKit.ring(0.22, 0.22, Vector2(0.035, 0.035), 18, 5), iron(), Vector3(e[0], float(e[1]) + 0.02, e[2]))
	crate(Vector3(-19.9, 0, -25.6), Vector3(0.7, 0.46, 2.4), 0.05)
	crate(Vector3(-38.2, 0, -23.4), Vector3(1.1, 0.8, 1.7), 0.5)
	crate(Vector3(-37.2, 0, -21.9), Vector3(0.9, 0.55, 0.9), -0.2)
	barrel(Vector3(-20.6, 0, -22.4), 0.95)
	barrel(Vector3(-21.6, 0, -21.6), 0.8)


func _touch_thing(i: int) -> void:
	if done("shadows"):
		return
	var was: String = things[i]
	things[i] = hand
	hand = was
	Sfx.play("pickup" if hand != "" else "block", -8.0, 1.2)
	_show_things()
	if hand == "" and things == THINGS:
		mark("shadows")
		_open_locker(false)
		tell("The locker in the corner clicks open.\n---\nFlick: \"You did it! Everything is back in its place.\"")
	elif hand == "" and not things.has(""):
		# five things on five shelves, and not the right five: how many are where the fire knew them
		var fit := 0
		for k in 5:
			fit += 1 if things[k] == THINGS[k] else 0
		if fit != _fit_told:
			_fit_told = fit
			tell("The locker stays shut. %s" % ["None of the five things is in front of its own shadow.", "ONE of the five things is in front of its own shadow.", "TWO of the five things are in front of their own shadows.", "THREE of the five things are in front of their own shadows.", "", ""][fit])


func _open_locker(at_once: bool) -> void:
	for it in thing_its:
		it.enabled = false
	if at_once:
		_locker.queue_free()
	else:
		Sfx.play("ring", -8.0, 0.8)
		create_tween().tween_property(_locker, "position:y", -2.6, 0.9)


func _show_things() -> void:
	const NAMES := {"jug": "the jug", "helm": "the helmet", "lantern": "the lantern", "glass": "the hourglass", "boot": "the boot"}
	for i in 5:
		for c in _thing_nodes[i].get_children():
			c.queue_free()
		if things[i] != "":
			_thing(_thing_nodes[i], things[i])
		var it: Interactable = thing_its[i]
		it.enabled = things[i] != "" or hand != ""
		if hand == "":
			it.prompt = "Pick up %s" % NAMES.get(things[i], "")
		elif things[i] == "":
			it.prompt = "Put %s here" % NAMES[hand]
		else:
			it.prompt = "Swap it for %s" % NAMES[things[i]]
	for c in _hand_node.get_children():
		c.queue_free()
	if hand != "":
		_thing(_hand_node, hand)


func _tick_guard(ember: EmberPlayer) -> void:
	if hand == "":
		return
	_hand_node.global_position = ember.global_position + ember.global_basis.z * 0.42 + Vector3(0, 0.95, 0)
	_hand_node.rotation.y = ember.rotation.y + PI
	if here != "guard":
		for i in 5:                    # it is put back on the empty shelf rather than carried about the keep
			if things[i] == "":
				things[i] = hand
				hand = ""
				break
		_show_things()


# ====================================================================== the kitchen

func _kitchen() -> void:
	var r: Room = enter("kitchen")
	r.back = Vector3(20.0, 0.3, -30.0)
	# the great hearth in the east wall, and the chimney that goes up through everything
	var h := Vector3(HEARTH.x, 0, HEARTH.y)
	for sz: float in [-1.0, 1.0]:
		crate(h + Vector3(0.3, 0, sz * 2.25), Vector3(2.4, 2.7, 0.8), 0.0, stone("kitchen"))
	_part(_root, MeshKit.tube(PackedVector3Array([h + Vector3(-0.5, 2.75, -2.7), h + Vector3(-0.62, 3.0, -1.2), h + Vector3(-0.62, 3.0, 1.2), h + Vector3(-0.5, 2.75, 2.7)]), _same(0.36, 4), 7), oak(), Vector3.ZERO)
	_part(_root, MeshKit.column([[2.8, 1.7, 2.6], [3.6, 1.45, 2.1], [4.8, 1.2, 1.5], [6.0, 1.1, 1.3], [9.0, 1.1, 1.3]], 14), stone("kitchen"), h + Vector3(0.45, 0, 0))
	hearth = FireTarget.new()
	hearth.position = h
	_root.add_child(hearth)
	hearth.kindled.connect(_on_hearth)
	for k in 4:
		timber(h + Vector3(-0.5 + 0.3 * k, 0.16, -0.9), h + Vector3(0.3 - 0.2 * k, 0.28, 0.9), 0.24)
	# the dumb waiter: a cupboard no higher than a ham
	var w := StaticBody3D.new()
	w.position = Vector3(DUMB.x, 0, DUMB.y)
	_root.add_child(w)
	for e: Array in [[Vector3(-0.72, 1.25, -0.12), Vector3(0.24, 2.5, 1.24)], [Vector3(0.72, 1.25, -0.12), Vector3(0.24, 2.5, 1.24)], [Vector3(0, 1.65, -0.12), Vector3(1.3, 1.70, 1.24)], [Vector3(0, 0.4, -0.68), Vector3(1.3, 0.8, 0.14)]]:
		_part(w, MeshKit.round_box(e[1], 0.05, 0.03), oak() if (e[1] as Vector3).x > 1.0 else char_wood(), e[0])
		WorldProps.collider(w, e[1], e[0])
	_part(w, MeshKit.round_box(Vector3(1.7, 0.16, 1.44), 0.05, 0.03), stone("kitchen"), Vector3(0, 2.55, -0.12))
	_part(w, sign_mesh("candle", 0.5, Color(0.10, 0.30, 0.22), Color(0.86, 0.82, 0.62)), painted("sign", {"grain": 0.0}), Vector3(0, 1.65, 0.53))
	dumb = mover(Vector3(DUMB.x, 0.02, DUMB.y), 0.55, 0.16)
	_part(dumb, MeshKit.column([[-0.16, 0.50, 0.50], [-0.02, 0.56, 0.56], [0.0, 0.52, 0.52]], 18), oak(), Vector3.ZERO)
	_part(dumb, MeshKit.ring(0.55, 0.55, Vector2(0.035, 0.05), 20, 6), brass(), Vector3.ZERO)
	for k in 3:
		var a: float = k * TAU / 3.0 + 0.5
		_part(dumb, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.5, 0, sin(a) * 0.5), Vector3(cos(a) * 0.5, 0.7, sin(a) * 0.5)]), [0.02, 0.02], 4), iron(), Vector3.ZERO)
	dumb_it = lever(Vector3(DUMB.x + 1.7, 0, DUMB.y + 0.55), 0.0, "Wind the dumb waiter", _wind_dumb, 1.9)[0]
	trap = _hatch(Vector3(36.8, -0.02, TRAP_B.z), Vector2(5.0, 2.7), 1.0)
	carving(Vector3(27.9, 0, -33.4), 0.2, "DOWN TO THE CELLAR\n\nThe trapdoor is bolted from below, so please USE THE DUMB WAITER.\nIt cannot carry a person. It can carry things about as big as a goose.", "Read the cook's notice")
	# tables, a block, a big pot
	crate(Vector3(30.6, 0, -29.8), Vector3(4.2, 0.92, 1.5), 0.05)
	crate(Vector3(27.8, 0, -25.6), Vector3(1.1, 0.8, 1.1), 0.3)
	for e: Array in [[29.4, -29.6, 0.24], [30.4, -30.0, 0.30], [31.7, -29.6, 0.20]]:
		_part(_root, MeshKit.column([[0.0, 0.8, 0.8], [0.3, 1.0, 1.0], [0.75, 0.95, 0.95], [0.8, 1.05, 1.05], [0.75, 0.8, 0.8]], 14), paint("copper", Color(0.72, 0.32, 0.16), {"color2": Color(0.94, 0.56, 0.32), "gradient": 1.0, "outline": 0.012, "spec": 0.9}), Vector3(e[0], 0.92, e[1]), Vector3.ONE * float(e[2]))
	_light(Vector3(31, 5.4, -30), Color(1.0, 0.86, 0.60), 3.2, 17.0)
	_kitchen_things(r)
	_light(Vector3(40.2, 1.8, -30), Color(1.0, 0.56, 0.26), 1.8, 7.0)
	dress_room("kitchen", 12, [Vector3(39, 0, -18), Vector3(44, 0, -30), Vector3(21, 0, -40.5), Vector3(36, 0, -17.5), Vector3(43, 0, -27), Vector3(43, 0, -33)])
	pots([Vector3(20.6, 0, -21.1), Vector3(21.4, 0, -20.3), Vector3(42.2, 0, -38.7), Vector3(41.4, 0, -39.7)])
	_say("kitchen", "Flick: \"What a nice kitchen! Look at all the little pictures on the tiles!\"")
	_pack("kitchen", "kitchen", [["c", Vector3(34, 0.3, -33.5)], ["t", Vector3(28.5, 0.1, -39.9)]])
	_pack("kitchen2", "kitchen", [["firedog", Vector3(34, 0.1, -28.5)]], once_down("kitchen", 1))


## A second table with half a dinner on it, sacks, and the wheel of candles that lit the cooks.
func _kitchen_things(r: Room) -> void:
	hang_lamp(Vector3(31.0, 7.7, -34.8), 2.8, 1.3, Color(1.0, 0.80, 0.52), 2.4, 13.0)
	crate(Vector3(36.0, 0, -37.8), Vector3(3.8, 0.92, 1.3), -0.08)
	var copper := paint("copper", Color(0.72, 0.32, 0.16), {"color2": Color(0.94, 0.56, 0.32), "gradient": 1.0, "outline": 0.012, "spec": 0.9})
	for e: Array in [[34.8, -37.7, 0.26], [35.7, -38.0, 0.19], [37.1, -37.8, 0.30]]:
		_part(_root, MeshKit.column([[0.0, 0.8, 0.8], [0.3, 1.0, 1.0], [0.75, 0.95, 0.95], [0.8, 1.05, 1.05], [0.75, 0.8, 0.8]], 14), copper, Vector3(e[0], 0.93, e[1]), Vector3.ONE * float(e[2]))
	var cloth := paint("sack", Color(0.50, 0.40, 0.26), {"color2": Color(0.68, 0.58, 0.40), "gradient": 1.0, "outline": 0.012, "grain": 0.6, "grain_scale": 9.0})
	for e: Array in [[24.6, -19.4, 0.8], [25.7, -19.0, 0.65], [25.2, -20.3, 0.55]]:
		_part(_root, MeshKit.blob(int(float(e[0]) * 3.0), 0.10, 1.3, 0.9), cloth, Vector3(e[0], 0.30 * float(e[2]), e[1]), Vector3(0.72, 0.80, 0.62) * float(e[2]))
	for e: Array in [[19.6, -34.6, 0.95], [19.2, -33.4, 0.8]]:
		barrel(Vector3(e[0], 0, e[1]), e[2])
	skirts(r, 8, 312, [Vector3(21, 0, -40.5), Vector3(44, 0, -30), Vector3(38, 0, -18)])


func _on_hearth() -> void:
	if done("damper"):
		if not done("hearth"):
			mark("hearth")
			tell("The fire burns well, and hot air goes up the chimney.\n---\nFlick: \"I wonder where that chimney goes.\"")
		return
	get_tree().create_timer(1.3, false).timeout.connect(func() -> void:
		hearth.lit = false
		hearth._flames.visible = false
		hearth._light.light_energy = 0.0
		Sfx.play("pop", -4.0, 0.5)
		tell("The fire burns for a moment, fills the room with smoke, and goes out. The chimney is closed somewhere higher up. There is a chain that opens it, and it goes up through the ceiling."))


func _wind_dumb() -> void:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if _dumb_down:
		_dumb_down = false
		Sfx.play("ring", -10.0, 1.2)
		return
	if egg == null or flat_dist(egg.global_position, dumb.global_position) > 0.6 or absf(egg.global_position.y - dumb.global_position.y) > 0.5:
		tell("You send the dumb waiter down and up again, but it is empty. Something about the size of a goose would fit in it.")
		return
	_dumb_down = true
	Sfx.play("ring", -10.0, 0.8)
	if once("dumb"):
		tell("The dumb waiter slowly goes down with the egg.")


func _tick_dumb(ember: EmberPlayer, delta: float) -> void:
	var want: float = LOW + 0.14 if _dumb_down else 0.02
	if dumb.position.y != want:
		dumb.position.y = move_toward(dumb.position.y, want, delta * 2.4)
	elif _dumb_down and PhoenixEgg.out(get_tree()) == null and not ember.hatching and flat_dist(ember.global_position, dumb.global_position) > 1.2:
		_dumb_down = false


## The chimney. Ash that gets into it goes up, and comes out where there is a hole to come out of.
func _tick_flue(ember: EmberPlayer, delta: float) -> void:
	if not riding:
		if hearth.lit and done("damper") and ember._ash > 0.0 and not ember.frozen and ember.global_position.y > -0.5 and ember.global_position.y < 3.0 and flat_dist(ember.global_position, Vector3(HEARTH.x, 0, HEARTH.y)) < 1.7:
			riding = true
			Sfx.play("flame", -2.0, 0.7)
		return
	ember._ash = 0.45
	ember.collision_mask = 0
	ember.velocity = Vector3.ZERO
	var p: Vector3 = ember.global_position
	var out_y: float = 18.35 if flue_whole() else 9.35
	if p.y < out_y:
		p.x = move_toward(p.x, HEARTH.x, delta * 5.0)
		p.z = move_toward(p.z, HEARTH.y, delta * 5.0)
		p.y += 7.5 * delta
	else:
		p.x -= 7.0 * delta
		if p.x < HEARTH.x - 3.2:
			riding = false
			ember.collision_mask = 1
	ember.global_position = p


func flue_whole() -> bool:
	return false


# ====================================================================== the bakehouse

func _bakehouse() -> void:
	var r: Room = enter("bake")
	r.back = Vector3(31, 0.3, -47.1)
	carving(Vector3(27.6, 0, -51.2), 0.5, func() -> String:
		mark("saw_slate")
		return T_SLATE, "Read the cook's slate")
	# two bread ovens like a pair of eyes
	for sx: float in [-1.0, 1.0]:
		var at := Vector3(31 + sx * 2.5, 0, r.wall_at("n", 31 + sx * 2.5) + 0.4)
		_part(_root, MeshKit.blob(3, 0.08, 1.0, 0.7), stone("kitchen"), at + Vector3(0, 0.6, 0), Vector3(1.9, 2.0, 1.3))
		_part(_root, _ball, soot_mat(), at + Vector3(0, 1.35, 1.08), Vector3(0.66, 0.48, 0.24))
		_part(_root, MeshKit.tube(PackedVector3Array([at + Vector3(-0.75, 1.1, 1.22), at + Vector3(-0.6, 1.75, 1.18), at + Vector3(0, 1.98, 1.12), at + Vector3(0.6, 1.75, 1.18), at + Vector3(0.75, 1.1, 1.22)]), _same(0.12, 5), 6), stone("gate"), Vector3.ZERO)
		_light(at + Vector3(0, 1.3, 1.6), Color(1.0, 0.5, 0.2), 1.4, 4.5)
		var b := StaticBody3D.new()
		b.position = at
		_root.add_child(b)
		WorldProps.cyl(b, 1.5, 2.2)
	crate(Vector3(35.0, 0, -53.4), Vector3(2.8, 0.92, 1.1), PI * 0.5)
	for k in 6:
		_part(_root, MeshKit.blob(k, 0.12, 1.2, 0.5), paint("loaf", Color(0.10, 0.07, 0.06), {"outline": 0.01, "grain": 0.5, "grain_scale": 9.0}), Vector3(34.8 + 0.4 * (k % 2), 0.92, -54.4 + k * 0.4), Vector3(0.22, 0.17, 0.17))
	var shard := Chest.new("keep_shard", "At the bottom of the flour bin you find a clean cloth with a label: FOR EMERGENCIES. An EMBER SHARD is wrapped in it.")
	shard.position = Vector3(24.4, 0, -55.6)
	shard.rotation.y = PI * 0.4
	_root.add_child(shard)
	shard.opened.connect(func() -> void: GameState.add_shard())
	_light(Vector3(31, 4.4, -53), Color(1.0, 0.82, 0.56), 2.6, 11.0)
	skirts(r, 6, 311, [Vector3(28.5, 0, -61.5), Vector3(33.5, 0, -61.5)])
	dress_room("bake", 7, [Vector3(28.5, 0, -61.5), Vector3(33.5, 0, -61.5)])
	pots([Vector3(37.8, 0, -48.3), Vector3(24.6, 0, -50.4), Vector3(24.0, 0, -51.6)])
	_say("bake", "Flick: \"It smells like toast in here. Really, really old toast.\"")


# ====================================================================== the red hall

func _red_hall() -> void:
	var r: Room = enter("hall")
	r.back = Vector3(-32, 0.3, -46.5)
	var zt := -68.5
	# the high table, on a step, with a cloth that ends in a burnt edge
	_block(Vector3(14.6, 0.3, 4.6), Vector3(-36, 0.13, -69.5), stone("hall"))
	crate(Vector3(-36, 0.28, zt), Vector3(12.6, 0.80, 1.2))
	for k in 4:
		_part(_root, rag_mesh(3.0, 0.75, Color(0.80, 0.74, 0.62), Color(0.62, 0.08, 0.06), k + 3), painted("cloth", {"grain": 0.0}), Vector3(-40.6 + k * 3.05, 1.12, zt + 0.66))
	for k in 13:
		var x: float = -41.6 + k * 0.95
		if k % 2 == 0:
			_part(_root, MeshKit.column([[0.0, 0.3, 0.3], [0.03, 0.62, 0.62], [0.10, 1.0, 1.0], [0.07, 0.8, 0.8], [0.04, 0.1, 0.1]], 14), iron(), Vector3(x, 1.09, zt - 0.1), Vector3(0.26, 0.6, 0.26))
		else:
			_part(_root, MeshKit.column([[0.0, 0.10, 0.10], [0.03, 0.03, 0.03], [0.16, 0.03, 0.03], [0.20, 0.09, 0.09], [0.34, 0.10, 0.10]], 9), brass(), Vector3(x, 1.09, zt + 0.1))
	for i in 7:
		_chair(i, Vector3(-41.1 + i * 1.7, 0.28, zt - 1.45))
	carving(Vector3(-28.0, 0, -67.2), -0.5, func() -> String:
		# what she has read elsewhere about who sits where, she remembers here
		var also := ""
		if done("saw_slate"):
			also += "\n---\nYou remember the cook's slate. FATHER CORM sits next to the Captain, on the side by the fire. SURGEON PELL sits between him and the Steward."
		if done("saw_portrait"):
			also += "\n---\nYou remember the portrait. BRAND and HOLT never sit side by side. Whoever is NEWEST sits between them."
		return T_CARD + also, "Read the seating card")
	# the fireplace in the west wall: which end is the fire end is not in doubt
	var fx: float = r.wall_at("w", -64.5)
	for sz: float in [-1.0, 1.0]:
		crate(Vector3(fx + 0.6, 0, -64.5 + sz * 2.0), Vector3(1.4, 2.6, 0.8), 0.0, stone("hall"))
	_part(_root, MeshKit.tube(PackedVector3Array([Vector3(fx + 0.9, 2.75, -67.1), Vector3(fx + 1.0, 3.0, -65.3), Vector3(fx + 1.0, 3.0, -63.7), Vector3(fx + 0.9, 2.75, -61.9)]), _same(0.34, 4), 7), stone("hall"), Vector3.ZERO)
	_part(_root, MeshKit.column([[2.9, 0.9, 2.3], [4.6, 0.7, 1.6], [8.6, 0.6, 1.3]], 12), stone("hall"), Vector3(fx + 0.3, 0, -64.5))
	for k in 5:
		_part(_root, MeshKit.blob(k, 0.3, 1.5), glow_mat("coal", Color(1.0, 0.36, 0.08), 1.5), Vector3(fx + 0.7, 0.14, -65.3 + k * 0.4), Vector3(0.24, 0.16, 0.2))
	var fh := Node3D.new()
	fh.position = Vector3(fx + 0.6, 0.15, -64.5)
	_root.add_child(fh)
	_flames(fh, 1.1)
	_light(Vector3(fx + 2.4, 1.6, -64.5), Color(1.0, 0.52, 0.22), 3.4, 14.0)
	# pillars of the gallery overhead; benches; the long tables overturned
	for x: float in [-46.5, -41.0, -35.5, -28.3, -23.0]:
		var b := StaticBody3D.new()
		b.position = Vector3(x, 0, -52.5)
		_root.add_child(b)
		_part(b, MeshKit.column([[0.0, 0.46, 0.46], [0.3, 0.30, 0.30], [7.0, 0.26, 0.26], [7.8, 0.44, 0.44], [8.2, 0.7, 0.7]], 9), char_wood(), Vector3.ZERO)
		WorldProps.cyl(b, 0.34, 8.0)
	crate(Vector3(-46.4, 0, -57.4), Vector3(1.2, 0.86, 4.2), 0.2)
	timber(Vector3(-26.5, 0, -56.1), Vector3(-23.1, 5.2, -58.5), 0.46, true)
	timber(Vector3(-27.7, 0, -59.5), Vector3(-21.9, 3.6, -54.7), 0.4)
	heap(Vector3(-24.1, 0, -57.7), 1.7, 16, 40, "hall", true)
	for e: Array in [[0.55, 6.6], [2.35, 6.8], [4.1, 6.8], [5.0, 6.8]]:
		hanging_cloth(r, e[0], e[1], 2.2, 4.2, "")
	for a: float in [0.12, 0.42, 2.72, 5.95]:
		sconce(r, a, 2.7, 2.0, 11.0)
	_light(Vector3(-36, 6.0, -58.5), Color(1.0, 0.62, 0.38), 3.6, 21.0)
	_hall_things(r)
	_light(Vector3(-32, 3.2, -69.0), Color(1.0, 0.68, 0.42), 2.2, 11.0)
	_light(Vector3(-36, 3.6, -48.4), Color(1.0, 0.66, 0.40), 2.0, 12.0)
	sparks(Vector3(-36, 0.6, -57.5), Vector3(12, 0.5, 9), 56)
	pots([Vector3(-48.6, 0, -50.0), Vector3(-47.9, 0, -49.0), Vector3(-22.9, 0, -68.1), Vector3(-23.7, 0, -69.1)])
	_say("hall", "Flick: \"They were just having dinner when it happened.\"")
	_pack("hall", "hall", [["firedog", Vector3(-37, 0.1, -58.5)], ["D", Vector3(-31, 0.1, -62.0)]])


## A burnt runner from the door to the high table, and the long tables of the garrison pushed back against the walls.
func _hall_things(r: Room) -> void:
	for e: Array in [[-46.6, 9.6, 1.0, -32.0], [-67.0, 6.4, -1.0, -36.0]]:
		var rug := _part(_root, rag_mesh(2.6, e[1], Color(0.44, 0.07, 0.06), Color(0.72, 0.48, 0.18), int(e[1]) + 5), painted("rug", {"grain": 0.4}), Vector3(e[3], 0.02, e[0]))
		rug.basis = Basis(Vector3.UP, 0.0 if float(e[2]) > 0.0 else PI) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, 1, 0.08))
		rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crate(Vector3(-24.6, 0, -62.6), Vector3(1.2, 0.86, 4.0), -0.10)
	crate(Vector3(-23.2, 0, -62.6), Vector3(0.5, 0.46, 3.6), -0.16)
	skirts(r, 9, 313, [Vector3(-51, 0, -64.5)])


func _chair(i: int, at: Vector3) -> void:
	var b := broken("chair%d" % i, at)
	b.centre = Vector3(0, 0.8, 0)
	b.reach = 2.7
	var red := paint("plush", Color(0.60, 0.07, 0.06), {"outline": 0.01})
	piece(b, MeshKit.round_box(Vector3(0.86, 0.12, 0.76), 0.03, 0.02), oak(), Vector3(0, 0.52, 0))
	piece(b, MeshKit.round_box(Vector3(0.70, 0.10, 0.62), 0.05), red, Vector3(0, 0.62, 0.02))
	for sx: float in [-1.0, 1.0]:
		piece(b, MeshKit.round_box(Vector3(0.10, 1.95, 0.10), 0.03, 0.02), oak(), Vector3(sx * 0.38, 0.97, -0.34))
		piece(b, MeshKit.round_box(Vector3(0.10, 0.84, 0.10), 0.03, 0.02), oak(), Vector3(sx * 0.38, 0.42, 0.32))
		piece(b, MeshKit.round_box(Vector3(0.12, 0.09, 0.76), 0.03, 0.02), oak(), Vector3(sx * 0.38, 0.88, 0.0))
		piece(b, _ball, brass(), Vector3(sx * 0.38, 2.0, -0.34), Vector3.ZERO, Vector3(0.09, 0.09, 0.09))
	piece(b, MeshKit.round_box(Vector3(0.68, 1.0, 0.08), 0.05), red, Vector3(0, 1.28, -0.32))
	piece(b, MeshKit.round_box(Vector3(0.80, 0.16, 0.10), 0.04), oak(), Vector3(0, 1.86, -0.34))
	WorldProps.collider(b.whole, Vector3(0.86, 0.6, 0.70), Vector3(0, 0.30, -0.05))
	WorldProps.collider(b.whole, Vector3(0.86, 1.4, 0.12), Vector3(0, 1.2, -0.36))
	for k in 5:
		_part(b.ruin, MeshKit.round_box(Vector3(0.09, 0.09, 0.4 + 0.1 * (k % 3)), 0.02, 0.02, k), char_wood(), Vector3(sin(k * 2.1) * 0.3, 0.05 + 0.03 * k, cos(k * 1.7) * 0.25)).rotation.y = k * 1.3
	_part(b.ruin, MeshKit.round_box(Vector3(0.09, 0.9, 0.09), 0.02, 0.02), char_wood(), Vector3(0.36, 0.42, -0.32)).rotation.z = 0.1
	b_chairs.append(b)
	var it := Interactable.new("Sit down", 1.7, _sit.bind(i))
	it.position = Vector3(0, 0.9, 0.5)
	it.enabled = false
	b.add_child(it)
	chair_its.append(it)
	b.mended.connect(func(on: bool) -> void: it.enabled = on and not done("word"))


func _sit(i: int) -> void:
	if done("word") or not b_chairs[i].on:
		return
	if i == CHAIR_RIGHT:
		for it in chair_its:
			it.enabled = false
		keep_it(b_chairs[i])
		_token("word", "Nobody has ever sat in this chair. You feel some letters cut into the wood under the arm.\n\nThe word for the night is HOME.")
		tell("Flick: \"It fits you.\"\n---\nFlick: \"The chair, I mean. It's just the right size.\"")
		return
	b_chairs[i].crumble()
	var ember: EmberPlayer = player()
	if GameState.hearts > 1:
		ember.hurt(1, ember.global_position + ember.global_basis.z)
	var who: String = ["the Steward's chair. It smells of brandy", "the Surgeon's chair. Someone has carved a tooth on it", "Father Corm's chair. There are crumbs on it", "the Captain's chair. It is the biggest one", "an old chair, and a sergeant sat in it for years", "", "an old chair, and a sergeant sat in it for years"][i]
	tell("That is %s. It is not the right one, and it breaks under you.%s" % [who, "\n---\nFlick: \"One person never came to dinner that night.\"" if once("sat") else ""])


func _restore_ward() -> void:
	if done("wicket"):
		_wicket_up(true)
	if done("shadows"):
		things = THINGS.duplicate()
		_show_things()
		_open_locker(true)
	if done("hearth"):
		_relight(hearth)
	if done("word"):
		keep_it(b_chairs[CHAIR_RIGHT])
	if done("great_door") or _boss_beaten():
		_set_door(great_door, true)
		great_it.enabled = false
	_show_lamps()
