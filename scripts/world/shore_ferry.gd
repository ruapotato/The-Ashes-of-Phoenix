class_name ShoreFerry
extends Node3D
## The ferry on Mirrormere's old dock, and Moll in it. Once Ember has the wand (and the water under the island has
## started moving again) a boat is lying at the dock that has not been seen there for eleven years. Moll will take her
## over because the boat pulls to the left with only one in it.
##
## Add it to the field with one line, anywhere after the lake is built:   add_child(ShoreFerry.new())
## `ShoreFerry.landing(field)` is where she steps ashore coming back (for Field.spawn_for("shore")).

const AT := Vector3(3.7, -0.6, 368.6)          # off the end of the dock, afloat, stem to the south
const STAND := Vector2(0.0, 361.0)             # the dry end of the dock

static var met := false

var _boat: Node3D
var _moll: Villager
var _it: Interactable
var _t := 0.0
var _here := false
var _going := false


static func landing(f: Node3D) -> Array:
	return [Vector3(STAND.x, maxf(f.call("height_at", STAND.x, STAND.y), 0.0) + 0.35, STAND.y), PI]


func _init() -> void:
	name = "ShoreFerry"
	position = AT


func _ready() -> void:
	_look()
	GameState.changed.connect(_look)


## She only comes once there is somebody worth coming for.
func _look() -> void:
	if _here or not GameState.has_item("wand"):
		return
	_here = true
	_boat = ferry_boat()
	add_child(_boat)
	_moll = moll([_talk])
	_moll.position = Vector3(0, 0.20, -1.0)
	_moll.rotation.y = PI + 0.4
	_boat.add_child(_moll)
	for c in _moll.get_children():
		if c is Interactable:
			(c as Interactable).enabled = false      # (she is spoken to from the dock, by the prompt below)
	_it = Interactable.new("Talk to the woman in the boat", 3.6, _talk_or_go)
	_it.position = Vector3(-2.0, 1.5, -5.2)
	add_child(_it)


static func moll(lines: Array) -> Villager:
	return Villager.new({"robe": Color(0.82, 0.58, 0.20), "hair": Color(0.32, 0.18, 0.12), "hat": "hood", "scale": 1.02}, lines)


## The ferry: broader than the Dabchick, tarred, with a bench down each side and two long oars.
static func ferry_boat() -> Node3D:
	var b := Node3D.new()
	var tar: ShaderMaterial = ShoreKit.moving(Color(0.24, 0.21, 0.23), Color(0.72, 0.56, 0.36), true, 8.0)
	var wood: ShaderMaterial = ShoreKit.moving(Color(0.66, 0.48, 0.30))
	WorldProps.part(b, ShoreKit.hull(3.1, 1.25, 0.85, 0.55, 0.5, 22, 6), tar, Vector3(0, 0.62, 0))
	WorldProps.part(b, ShoreKit.sole(3.1, 1.25, 0.85, 0.46, 0.5), ShoreKit.moving(Color(0.46, 0.34, 0.23)), Vector3(0, 0.62, 0))
	for sg: float in [-1.0, 1.0]:
		var line: PackedVector3Array = ShoreKit.rail(3.1, 1.27, 0.55, sg, 0.5)
		WorldProps.part(b, MeshKit.tube(line, ShoreKit.even(line.size(), 0.055), 6), wood, Vector3(0, 0.64, 0))
		WorldProps.part(b, MeshKit.round_box(Vector3(0.34, 0.07, 2.4), 0.03), wood, Vector3(sg * 0.88, 0.42, 0.7))
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(sg * 0.75, 0.80, -0.5), Vector3(sg * 1.3, 0.72, -0.4), Vector3(sg * 2.7, 0.28, 0.2), Vector3(sg * 3.3, 0.06, 0.45)]), [0.035, 0.035, 0.035, Vector2(0.03, 0.11)], 6), wood)
	for k in 6:
		WorldProps.part(b, MeshKit.round_box(Vector3(0.24, 0.05, 3.6), 0.02, 0.01, k), wood, Vector3(-0.62 + k * 0.25, 0.175, -0.2))
	WorldProps.part(b, MeshKit.round_box(Vector3(2.2, 0.08, 0.4), 0.03), wood, Vector3(0, 0.45, -1.5))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0, 0.5, 2.9), Vector3(0, 1.9, 3.1), Vector3(0, 2.1, 3.25)]), [0.05, 0.04, 0.03], 6), wood)
	WorldProps.part(b, ShoreKit.lantern_mesh(), Mats.toon(Color(1.0, 0.74, 0.34), {"emission": Color(1.6, 0.8, 0.2), "outline": 0.004}), Vector3(0, 1.72, 3.28))
	WorldProps.part(b, ShoreKit.lantern_cage(), WorldProps.mat("iron"), Vector3(0, 1.72, 3.28))
	return b


func _talk() -> String:
	return ""


func _talk_or_go() -> void:
	if _going:
		return
	if not GameState.flag("sh_asked"):
		GameState.flags["sh_asked"] = true
		for t: String in ["A tarred boat is lying at the end of the dock, with a woman in it who is looking hard at the island and not liking it any more than it likes her.",
				"\"Moll. Ferry. I know - there isn't one. There hasn't been for eleven years, not since the water went still. Then a few days back it gave a sort of a SIGH, and I thought, well. Somebody's let something go.\"",
				"\"So I got the boat out. And do you know, she pulls to the left with only one in her? I've been trying to go home since Tuesday. I've seen that heron nine times.\"",
				"\"I don't want paying. I want somebody to sit on the RIGHT.\"",
				"Flick: \"I'll sit on the left. For science.\""]:
			GameState.show_message(t)
		_it.prompt = "Sit on the right (cross to the far shore)"
		return
	_cross()


func _cross() -> void:
	_going = true
	Sfx.play("splash", -9.0, 0.8)
	get_tree().call_group("main", "goto", "shore")


func _process(delta: float) -> void:
	if not _here:
		return
	_t += delta
	_boat.position.y = sin(_t * 0.9) * 0.035
	_boat.rotation = Vector3(sin(_t * 0.7) * 0.012, 0, sin(_t * 1.1) * 0.022)
	if GameState.flag("sh_asked") and _it.prompt.begins_with("Talk"):
		_it.prompt = "Sit on the right (cross to the far shore)"
