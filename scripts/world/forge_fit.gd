class_name ForgeFit
extends Node3D
## The Great Furnace's door in the Pyre Forge: a board beside it with three shadows burnt into the wood - a
## hammer's, a pair of tongs', a shoe's - and on the walls of the same room three racks with four of each,
## no two made alike. She carries the one that fits to its shadow. What does not fit says how it does not.

const KINDS: Array[String] = ["hammer", "tongs", "shoe"]
const FIT: Array[int] = [1, 2, 3]                       # the long hammer, the broad tongs, the pony's shoe
const MAKES := {
	"hammer": ["plain hammer", "long hammer", "broad hammer", "small hammer"],
	"tongs": ["plain tongs", "long tongs", "broad tongs", "small tongs"],
	"shoe": ["plain shoe", "long shoe", "broad shoe", "pony's shoe"],
}
const SHAPES: Array[Vector3] = [Vector3.ONE, Vector3(0.92, 1.42, 1.0), Vector3(1.6, 0.96, 1.1), Vector3(0.62, 0.64, 0.8)]
const ON_RACK := {"hammer": [0, 2, 1, 3], "tongs": [3, 1, 2, 0], "shoe": [1, 3, 2, 0]}
const TALL := {"hammer": 1.0, "tongs": 1.0, "shoe": 0.80}
const WHY: Array[String] = ["That one is not the right shape", "That one is too long for the black shape", "That one is too wide for the black shape", "That one is too small for the black shape"]

var f: Forge
var hung: Array[int] = [-1, -1, -1]      # what hangs on each shadow
var carry: Array = []                    # [kind, make] in her hand
var tools: Dictionary = {}               # "hammer1" -> {node, home, it}
var boards: Array[Interactable] = []
var _spots: Array[Node3D] = []
var _wrong := 0


func _init(forge: Forge) -> void:
	f = forge


static func made(kind: String, make: int) -> Node3D:
	var hold := Node3D.new()
	var t: Node3D = ForgeProps.tool(kind)
	t.scale = SHAPES[make] * (0.95 if kind == "shoe" else 1.25)
	t.position.y = -float(TALL[kind]) * t.scale.y      # (the origin is where it hangs from)
	hold.add_child(t)
	return hold


## A board with a tool's shadow burnt into it, over an iron chest.
func board(i: int, pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	f._part(n, MeshKit.round_box(Vector3(0.9, 0.8, 0.6), 0.05), f._iron, Vector3(0, 0.4, 0))
	f._part(n, MeshKit.round_box(Vector3(1.3, 2.5, 0.12), 0.04, 0.02, i + 3), Mats.toon(Color(0.52, 0.36, 0.22), {"outline": 0.012, "grain": 0.35, "grain_scale": 5.0}), Vector3(0, 2.2, -0.35))
	for sy: float in [1.08, 3.32]:
		f._part(n, MeshKit.round_box(Vector3(1.36, 0.10, 0.18), 0.03), f._iron, Vector3(0, sy, -0.33))
	f._part(n, MeshKit.column([[0.0, 0.035, 0.035], [0.2, 0.035, 0.035]], 6), f._iron, Vector3(0, 3.06, -0.32)).rotation.x = PI / 2.0
	var soot := Mats.toon(Color(0.035, 0.028, 0.03), {"outline": 0.0, "rim": 0.0})
	var s: Node3D = made(KINDS[i], FIT[i])
	s.position = Vector3(0, 3.02, -0.283)
	s.scale = Vector3(1.10, 1.04, 0.06)
	for m in s.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = soot
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(s)
	var spot := Node3D.new()
	spot.position = Vector3(0, 3.02, -0.16)
	n.add_child(spot)
	_spots.append(spot)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.78, 0.55)
	light.light_energy = 1.3
	light.omni_range = 4.0
	light.position = Vector3(0, 2.6, 1.5)
	n.add_child(light)
	var it := Interactable.new("Look at the board", 1.5, func() -> void: hang(i))
	it.position = Vector3(0, 1.0, 0.6)
	n.add_child(it)
	boards.append(it)


## Four of a kind on a wall, no two alike.
func rack(pos: Vector3, yaw: float, kind: String, wide: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	f._part(n, MeshKit.round_box(Vector3(wide, 2.1, 0.12), 0.04), Mats.toon(Color(0.30, 0.19, 0.12), {"outline": 0.012, "grain": 0.35, "grain_scale": 5.0}), Vector3(0, 2.2, 0.06))
	f._part(n, MeshKit.round_box(Vector3(wide + 0.2, 0.12, 0.2), 0.03), f._iron, Vector3(0, 3.3, 0.08))
	for k in 4:
		var x: float = -wide * 0.5 + wide * (k + 0.5) / 4.0
		var make: int = ON_RACK[kind][k]
		f._part(n, MeshKit.column([[0.0, 0.035, 0.035], [0.26, 0.035, 0.035]], 6), f._iron, Vector3(x, 3.02, 0.1)).rotation.x = PI / 2.0
		var t: Node3D = made(kind, make)
		add_child(t)
		var home := Transform3D(Basis(Vector3.UP, yaw), pos + Basis(Vector3.UP, yaw) * Vector3(x, 2.98, 0.28))
		t.transform = home
		var it := Interactable.new("Take the %s" % MAKES[kind][make], 1.6, func() -> void: take(kind, make))
		it.position = Vector3(x, 1.0, 0.9)
		n.add_child(it)
		tools[kind + str(make)] = {"node": t, "home": home, "it": it}
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.75, 0.5)
	light.light_energy = 2.4
	light.omni_range = 7.0
	light.position = Vector3(0, 2.6, 2.4)
	n.add_child(light)


func right() -> int:
	var n := 0
	for i in 3:
		if hung[i] == FIT[i]:
			n += 1
	return n


func take(kind: String, make: int) -> void:
	if f.furnace_open:
		return
	put_back()
	carry = [kind, make]
	(tools[kind + str(make)]["it"] as Interactable).enabled = false
	Sfx.play("block", -14.0, 1.3)
	_prompts()


## Whatever is in her hand goes back on its peg.
func put_back() -> void:
	if carry.is_empty():
		return
	var t: Dictionary = tools[str(carry[0]) + str(carry[1])]
	carry = []
	(t["it"] as Interactable).enabled = true
	create_tween().tween_property(t["node"], "transform", t["home"], 0.35).set_trans(Tween.TRANS_SINE)
	_prompts()


func _prompts() -> void:
	for i in 3:
		boards[i].enabled = hung[i] < 0
		boards[i].prompt = "Look at the board" if carry.is_empty() else "Hang up the %s" % MAKES[carry[0]][carry[1]]


func hang(i: int) -> void:
	if hung[i] >= 0:
		return
	if carry.is_empty():
		GameState.show_message("There is a black shape on this board, where the soot did not reach. %s used to hang here." % ["A hammer", "A pair of tongs", "A shoe"][i])
		return
	var kind: String = carry[0]
	var make: int = carry[1]
	if kind == KINDS[i] and make == FIT[i]:
		var t: Dictionary = tools[kind + str(make)]
		carry = []
		hung[i] = make
		(t["node"] as Node3D).global_transform = _spots[i].global_transform
		Sfx.play("block", -4.0, 0.7)
		_prompts()
		GameState.show_message("The %s fits the black shape perfectly. A bolt opens behind the furnace door." % MAKES[kind][make] + (" That was the third one. Now pull the lever." if right() == 3 else ""))
		return
	_wrong += 1
	Sfx.play("block", -8.0, 0.5)
	put_back()
	if kind != KINDS[i]:
		GameState.show_message("This is the place for %s. You put your tool back on the rack." % ["a hammer", "a pair of tongs", "a shoe"][i])
	else:
		GameState.show_message("%s. You put it back on the rack." % WHY[make])
	if _wrong == 2:
		GameState.show_message("Flick: \"Look at the black shape first, and then find a tool with the same shape. Is it long, wide or small?\"")


## Everything where it belongs, as she left it.
func restore() -> void:
	carry = []
	for i in 3:
		hung[i] = FIT[i]
		(tools[KINDS[i] + str(FIT[i])]["node"] as Node3D).global_transform = _spots[i].global_transform
	finish()


func finish() -> void:
	put_back()
	for it in boards:
		it.enabled = false
	for k: String in tools:
		(tools[k]["it"] as Interactable).enabled = false


func _process(_delta: float) -> void:
	if carry.is_empty():
		return
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	var p: Vector3 = ember.global_position
	if p.x < 38.4 or p.x > 55.6 or p.z > -45.4 or p.z < -62.6:
		put_back()
		GameState.show_message("Flick: \"Let's not leave it lying around.\" You put it back on the rack.")
		return
	# over her shoulder
	var t: Node3D = tools[str(carry[0]) + str(carry[1])]["node"]
	t.global_transform = Transform3D(ember.global_basis.orthonormalized() * Basis(Vector3.BACK, 0.35), p + ember.global_basis.orthonormalized() * Vector3(-0.30, 1.75, -0.34))
