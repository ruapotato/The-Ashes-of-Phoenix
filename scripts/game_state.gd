extends Node
## Autoload: persistent player stats, inventory, on-screen text, and the input map (defined in code).

signal changed
signal text_changed

var sunstones: int = 0
var hearts: int = 3
var max_hearts: int = 3
var items: Dictionary = {}
var flags: Dictionary = {}
var message_text: String = ""
var prompt_text: String = ""
var objective: String = ""
var area: String = "village"

const SAVE_PATH := "user://save.json"


func _enter_tree() -> void:
	_keys("move_left", [KEY_A, KEY_LEFT])
	_keys("move_right", [KEY_D, KEY_RIGHT])
	_keys("move_forward", [KEY_W, KEY_UP])
	_keys("move_back", [KEY_S, KEY_DOWN])
	_keys("jump", [KEY_SPACE])
	_keys("interact", [KEY_E, KEY_ENTER])
	_keys("attack", [KEY_J, KEY_F])
	_mouse("attack", MOUSE_BUTTON_LEFT)
	_keys("block", [KEY_K, KEY_SHIFT])
	_keys("flare", [KEY_Q])
	_button("flare", JOY_BUTTON_B)
	_mouse("block", MOUSE_BUTTON_RIGHT)
	_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_axis("cam_left", JOY_AXIS_RIGHT_X, -1.0)
	_axis("cam_right", JOY_AXIS_RIGHT_X, 1.0)
	_axis("cam_up", JOY_AXIS_RIGHT_Y, -1.0)
	_axis("cam_down", JOY_AXIS_RIGHT_Y, 1.0)
	_button("jump", JOY_BUTTON_A)
	_button("attack", JOY_BUTTON_X)
	_button("interact", JOY_BUTTON_Y)
	_button("block", JOY_BUTTON_RIGHT_SHOULDER)
	_axis("block", JOY_AXIS_TRIGGER_LEFT, 1.0)


func spend_sunstones(n: int) -> bool:
	if sunstones < n:
		return false
	sunstones -= n
	changed.emit()
	return true


func add_sunstones(n: int) -> void:
	sunstones += n
	changed.emit()


func damage(n: int) -> void:
	Sfx.play("hurt", -6.0)
	hearts = maxi(0, hearts - n)
	changed.emit()


func heal_full() -> void:
	hearts = max_hearts
	changed.emit()


const NEXT_GOAL := {
	"emberblade": "Go north to the Ashen Hollow and enter the Emberdeep Sanctum",
	"phoenix_plume": "Cross the broken bridge east of Hearthvale - jump, then hold jump to glide",
	"heartflame": "Burn through the rockslide on the Pyre Pass, north of the Sunstone Circle",
}


func give_item(id: String) -> void:
	items[id] = true
	if NEXT_GOAL.has(id):
		set_objective(NEXT_GOAL[id])
	Sfx.play("item", -4.0)
	changed.emit()


func has_item(id: String) -> bool:
	return items.has(id)


func show_message(t: String) -> void:
	message_text = t
	text_changed.emit()


func clear_message() -> void:
	message_text = ""
	text_changed.emit()


func set_objective(t: String) -> void:
	if t != objective:
		objective = t
		text_changed.emit()


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"sunstones": sunstones, "max_hearts": max_hearts, "items": items, "flags": flags, "objective": objective, "area": area}))


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not data is Dictionary:
		return false
	sunstones = int(data.get("sunstones", 0))
	max_hearts = int(data.get("max_hearts", 3))
	hearts = max_hearts
	items = data.get("items", {})
	flags = data.get("flags", {})
	objective = str(data.get("objective", ""))
	area = str(data.get("area", "village"))
	changed.emit()
	return true


func new_game() -> void:
	sunstones = 0
	max_hearts = 3
	hearts = 3
	items = {}
	flags = {}
	objective = ""
	area = "village"
	changed.emit()


func set_prompt(t: String) -> void:
	if t != prompt_text:
		prompt_text = t
		text_changed.emit()


func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.25)


func _keys(action: String, codes: Array) -> void:
	_ensure(action)
	for c: Key in codes:
		var ev := InputEventKey.new()
		ev.physical_keycode = c
		InputMap.action_add_event(action, ev)


func _mouse(action: String, button: MouseButton) -> void:
	_ensure(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _axis(action: String, axis: JoyAxis, value: float) -> void:
	_ensure(action)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)


func _button(action: String, button: JoyButton) -> void:
	_ensure(action)
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)
