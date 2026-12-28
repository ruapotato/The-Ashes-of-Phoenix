class_name Hud
extends Control
## Hearts, sunstone counter, item icons, the goal line, interaction prompt and message box - all drawn in code.
## Also owns the screens that sit over the game: the map (MapScreen), the pause menu and title (GameMenu),
## the opening's text cards, and the small control tips that teach each button when it first matters.

signal quit_to_title

var fade: float = 0.0:
	set(v):
		fade = v
		if _small != null:
			_small.modulate.a = 1.0 - clampf(v, 0.0, 1.0)
		queue_redraw()
var _pulse := 0.0
var map_open := false
var pause_open := false
## True while the title screen is up: the play HUD is not drawn and nothing can be paused.
var title_mode := false
var menu: GameMenu
## The map (a MapScreen) and the small round chart, bottom right (a Minimap). They know every place in the land by name, which would
## bring all of it into the start of the game: so they are read and made when they are first wanted.
var map_screen: Variant:
	get:
		if _map == null:
			_map = (load(MAP_FILE) as GDScript).new()
			_map.visible = false
			add_child(_map)
			move_child(_map, 1 if _small != null else 0)
		return _map
var minimap: Variant:
	get:
		if _small == null:
			_small = (load(MINIMAP_FILE) as GDScript).new()
			_small.set("hud", self)
			_small.modulate.a = 1.0 - clampf(fade, 0.0, 1.0)
			add_child(_small)
			move_child(_small, 0)
		return _small
var _map: Control
var _small: Control
## True while a place is being made and the screen is dark: the mark turns (TitleArt).
var loading := false:
	set(v):
		loading = v
		queue_redraw()
var _toast_seen := 0
var _toast_t := 0.0
var _toast_shown := ""
var _clock_drawn := -1.0
var _map_from_menu := false
var _unpausing := false
var _unpause_frame := 0
var _unpause_t := 0.0
var _goal_shown := ""
var _goal_t := 0.0
var _air := 1.0        # breath left under water, 0..1

# the opening's text cards
var cards_on := false
var _card_text := ""
var _card_a := 0.0
var _card_skip := false
var _card_skip_all := false

# control tips
## Tips are off in the automated tests (they would add flags and paint over the review shots).
var tips_on := false
var tip_id := ""
var _tip_text := ""
var _tip_t := 0.0
var _tip_a := 0.0
var _tip_used := false
var _tip_gap := 1.5
var _tip_from := Vector3.ZERO
var _tip_walked := 0.0

const MAP_FILE := "res://scripts/ui/map_screen.gd"
const MINIMAP_FILE := "res://scripts/ui/minimap.gd"
const HEARTS_ACROSS := 10
const HEART_ROW := 38.0
const TOAST_TIME := 3.5
const GOAL_FLASH := 4.0
const TIP_MAX := 18.0

## Taught one at a time, in this order, from the first moment of a new game.
const TIPS := [
	["move", "Move: {move}.   Look around: {cam}."],
	["jump", "Jump with {jump}."],
	["talk", "Walk up to people and things, then press {interact}."],
	["flick", "Press {hint} to talk to Flick."],
	["menus", "{map} opens the map and your errands.   {pause} pauses."],
]
## Taught when the thing is first in her hands: [text, the action that shows she has understood].
const ITEM_TIPS := {
	"emberblade": ["Press {attack} to swing the Emberblade.", "attack"],
	"wingshield": ["Hold {block} to raise the Wingshield.", "block"],
	"phoenix_plume": ["Glide: jump, then hold {jump} in the air.", "jump"],
	"wand": ["Wand: tap {flare} for a bolt.  Hold it, then let go, for a burst.", "flare"],
	"swim": ["Swimming: hold {block} to dive.  Rise with {jump}.", "block"],
	"ashform": ["Ash form: press {ash} to turn into ash and float through bars.", "ash"],
	"egg": ["Phoenix egg: press {egg} to put it down. Press {egg} again to come back to life where it is.", "egg"],
	"rekindle": ["Rekindle: face something broken and press {rekindle} to repair it. Only one thing stays repaired at a time.", "rekindle"],
	"updraft": ["Updraft: while you glide, let go of {jump} and tap it again to fly higher. You can do this three times in a row.", "jump"],
	"flask": ["Flask: press {drink} to drink hot tea when you are hurt. It gives you back four hearts.", "drink"],
	"mirror": ["Mirror plate: raise the shield with {block} just before something thrown at you hits it, and it flies back.", "block"],
	"breath": ["Second Breath: tap {breath} to heal.  Hold it by a fallen enemy to bring it back as a friend. Hold again to make it wait.", "breath"],
}
const TIP_ACTION := {"jump": "jump", "talk": "interact", "flick": "hint"}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS       # the menus pause the game, not the HUD
	add_to_group("hud")
	_toast_seen = GameState.toast_serial
	tips_on = not Settings.testing()
	menu = GameMenu.new()
	add_child(menu)
	if Settings.testing():
		minimap.queue_redraw()
	menu.resumed.connect(close_pause)
	menu.map_requested.connect(_map_from_pause)
	menu.title_requested.connect(func() -> void:
		close_pause()
		quit_to_title.emit())
	GameState.changed.connect(func() -> void:
		_pulse = 1.0
		queue_redraw())
	GameState.text_changed.connect(queue_redraw)


func _process(delta: float) -> void:
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 3.0)
		queue_redraw()
	if GameState.toast_serial != _toast_seen:
		_toast_seen = GameState.toast_serial
		_toast_shown = GameState.keys_text(GameState.toast_text)
		_toast_t = TOAST_TIME
	if _toast_t > 0.0:
		_toast_t = maxf(0.0, _toast_t - delta)
		queue_redraw()
	var swimmer := get_tree().get_first_node_in_group("player") as EmberPlayer
	var air: float = swimmer.breath / EmberPlayer.lungs() if swimmer else 1.0
	if air != _air:
		_air = air
		queue_redraw()
	if absf(GameState.time_of_day - _clock_drawn) > 0.05:
		queue_redraw()
	# a new goal glows for a few seconds so it is noticed
	var goal: String = goal_text()
	if goal != _goal_shown:
		_goal_shown = goal
		_goal_t = GOAL_FLASH if goal != "" else 0.0
		if _small != null:
			_small.call("notice")
		queue_redraw()
	if _goal_t > 0.0 and not get_tree().paused and not title_mode:
		_goal_t = maxf(0.0, _goal_t - delta)
		queue_redraw()
	if _unpausing:
		# the button that closed the map must be let go before the game runs again (B is also the wand)
		_unpause_t += delta
		var dev: int = GameState.pad_device
		var held: bool = Input.is_joy_button_pressed(dev, JOY_BUTTON_B) or Input.is_joy_button_pressed(dev, JOY_BUTTON_START) or Input.is_joy_button_pressed(dev, JOY_BUTTON_BACK)
		if (not held and Engine.get_physics_frames() > _unpause_frame + 1) or _unpause_t > 0.6:
			_unpausing = false
			if not map_open and not pause_open:
				get_tree().paused = false
	_tips(delta)
	if loading:
		queue_redraw()
	if _small == null and not title_mode and not cards_on and fade < 0.99:
		minimap.queue_redraw()             # (play has begun: here it is)


func _input(event: InputEvent) -> void:
	# fullscreen: F11 or Alt+Enter, anywhere - title, menus or play
	if event is InputEventKey and event.pressed and not event.echo and not Settings.testing():
		var k := event as InputEventKey
		if k.physical_keycode == KEY_F11 or (k.alt_pressed and (k.physical_keycode == KEY_ENTER or k.physical_keycode == KEY_KP_ENTER)):
			Settings.toggle_fullscreen()
			menu.queue_redraw()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if cards_on:
		if event.is_action_pressed("pause"):
			_card_skip_all = true
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("interact") or event.is_action_pressed("jump") or event.is_action_pressed("attack"):
			_card_skip = true
			get_viewport().set_input_as_handled()
		return
	if title_mode:
		return
	if event.is_action_pressed("pause"):
		if map_open:
			_close_map_by_button()
		elif not _unpausing:
			open_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map"):
		if map_open:
			_close_map_by_button()
		else:
			toggle_map()
		get_viewport().set_input_as_handled()
	elif map_open and event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B:
		_close_map_by_button()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- map and pause

## Opens or closes the map and errands screen at once. The game is paused while it is open.
func toggle_map() -> void:
	if not map_open and (GameState.message_text != "" or fade > 0.5 or title_mode):
		return
	map_open = not map_open
	map_screen.visible = map_open
	_map_from_menu = false
	_unpausing = false
	get_tree().paused = map_open
	if map_open:
		map_screen.queue_redraw()
	queue_redraw()


## Closing the map with a button: back to the pause menu if it was opened from there; otherwise the
## game runs again as soon as the button is let go.
func _close_map_by_button() -> void:
	map_open = false
	map_screen.visible = false
	if _map_from_menu:
		_map_from_menu = false
		pause_open = true
		menu.open(GameMenu.Mode.PAUSE)
		menu.sel = maxi(0, menu.item_ids().find("map"))
	else:
		_unpausing = true
		_unpause_frame = Engine.get_physics_frames()
		_unpause_t = 0.0
	queue_redraw()


func _map_from_pause() -> void:
	menu.close()
	pause_open = false
	_map_from_menu = true
	map_open = true
	map_screen.visible = true
	map_screen.queue_redraw()
	queue_redraw()


## Opens the pause menu and stops the game.
func open_pause() -> void:
	if pause_open or map_open or title_mode or cards_on or fade > 0.5:
		return
	pause_open = true
	get_tree().paused = true
	menu.open(GameMenu.Mode.PAUSE)
	queue_redraw()


func close_pause() -> void:
	if not pause_open:
		return
	pause_open = false
	menu.close()
	get_tree().paused = false
	queue_redraw()


## The controller she was being played with has gone (its lead pulled, its battery flat): the game waits in the pause
## menu. Not over a shop or the map, which have stopped the game already.
func pad_lost() -> void:
	if not get_tree().paused:
		open_pause()


## The title screen: the same menu, in its title dress, over whatever main is showing behind.
func show_title(has_save: bool) -> void:
	title_mode = true
	Settings.menu_open = true
	menu.has_save = has_save
	menu.open(GameMenu.Mode.TITLE)
	queue_redraw()


func end_title() -> void:
	title_mode = false
	Settings.menu_open = false
	menu.close()
	menu.fade = 0.0
	queue_redraw()


func _exit_tree() -> void:
	if map_open or pause_open or _unpausing:
		get_tree().paused = false
	if title_mode:
		Settings.menu_open = false


# ---------------------------------------------------------------- the opening's text cards

## Shows lines of text one after another on black. Any action button moves on; pause skips the lot.
func play_cards(lines: Array) -> void:
	cards_on = true
	_card_skip_all = false
	for line: String in lines:
		if _card_skip_all:
			break
		_card_text = line
		_card_skip = false
		var hold: float = maxf(2.6 + line.length() * 0.045, Voice.say(line) + 0.7)
		var t := 0.0
		while t < hold and not _card_skip and not _card_skip_all:
			await get_tree().process_frame
			t += get_process_delta_time()
			_card_a = minf(1.0, t / 0.9)
			queue_redraw()
		t = 0.0
		var from: float = _card_a
		while t < 0.45 and not _card_skip_all:
			await get_tree().process_frame
			t += get_process_delta_time()
			_card_a = from * (1.0 - t / 0.45)
			queue_redraw()
	_card_text = ""
	_card_a = 0.0
	Voice.stop()
	cards_on = false
	queue_redraw()


# ---------------------------------------------------------------- goal line and control tips

## What Ember is after right now: the goal the story has set or, failing that, the next thing she lacks.
func goal_text() -> String:
	if GameState.objective != "":
		return GameState.keys_text(GameState.objective)
	if not GameState.has_item("phoenix_plume"):
		return GameState.arms_goal()
	return ""


## Marks as known every tip a returning player has no use for (called after loading a save).
func tips_settle() -> void:
	for tip: Array in TIPS:
		GameState.flags["tip_" + str(tip[0])] = true
	for id: String in ITEM_TIPS:
		if GameState.has_item(id):
			GameState.flags["tip_" + id] = true
	tip_id = ""
	_tip_a = 0.0


func _next_tip() -> String:
	var p := get_tree().get_first_node_in_group("player") as EmberPlayer
	if p and p.swimming and not GameState.flags.get("tip_swim", false):
		return "swim"
	for tip: Array in TIPS:
		if not GameState.flags.get("tip_" + str(tip[0]), false):
			return str(tip[0])
	for id: String in ITEM_TIPS:
		if GameState.has_item(id) and not GameState.flags.get("tip_" + id, false):
			return id
	return ""


func _tip_line(id: String) -> String:
	if ITEM_TIPS.has(id):
		return str((ITEM_TIPS[id] as Array)[0])
	for tip: Array in TIPS:
		if str(tip[0]) == id:
			return str(tip[1])
	return ""


func _tips(delta: float) -> void:
	if not tips_on or title_mode or cards_on or get_tree().paused or fade > 0.5:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	if tip_id == "":
		if _tip_a > 0.0:
			_tip_a = maxf(0.0, _tip_a - delta * 2.5)
			queue_redraw()
			return
		_tip_gap -= delta
		if _tip_gap > 0.0 or GameState.message_text != "":
			return
		var next: String = _next_tip()
		if next == "":
			_tip_gap = 1.0
			return
		tip_id = next
		_tip_text = _tip_line(next)
		_tip_t = 0.0
		_tip_used = false
		_tip_walked = 0.0
		_tip_from = player.global_position
		return
	queue_redraw()
	if GameState.message_text != "":
		return                      # someone is talking: the tip waits out of the way
	_tip_t += delta
	_tip_a = minf(1.0, _tip_a + delta * 3.0)
	# has she done it?
	if tip_id == "move":
		var here: Vector3 = player.global_position
		_tip_walked += Vector2(here.x - _tip_from.x, here.z - _tip_from.z).length()
		_tip_from = here
		_tip_used = _tip_walked > 5.0
	elif tip_id == "menus":
		_tip_used = _tip_t > 7.0
	else:
		var act: String = str((ITEM_TIPS[tip_id] as Array)[1]) if ITEM_TIPS.has(tip_id) else str(TIP_ACTION.get(tip_id, ""))
		if act != "" and InputMap.has_action(act) and Input.is_action_just_pressed(act):
			_tip_used = true
	if (_tip_used and _tip_t > 2.0) or _tip_t > TIP_MAX:
		GameState.flags["tip_" + tip_id] = true
		tip_id = ""
		_tip_gap = 1.2


var _goal_box := Rect2()


func _draw_goal(w: float) -> void:
	var goal: String = _goal_shown
	_goal_box = Rect2()
	if goal == "":
		return
	var font: Font = ThemeDB.fallback_font
	var maxw: float = 400.0
	var full: float = font.get_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var tw: float = minf(full, maxw)
	var th: float = font.get_multiline_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, maxw, 16).y
	var flash: float = clampf(_goal_t / 1.2, 0.0, 1.0) * (0.6 + 0.4 * sin(_goal_t * 7.0))
	var box := Rect2(w - tw - 86.0, 20.0, tw + 62.0, th + 34.0)
	_goal_box = box
	if flash > 0.0:
		draw_rect(box.grow(4.0 + flash * 2.0), Color(1.0, 0.72, 0.2, 0.55 * flash))
	draw_rect(box, Color(0.10, 0.05, 0.06, 0.74))
	draw_rect(Rect2(box.position, Vector2(4.0, box.size.y)), Color(1.0, 0.72, 0.2))
	# a small flame marks it
	var fc := Vector2(box.position.x + 24.0, box.position.y + 26.0)
	var fl := PackedVector2Array()
	var fi := PackedVector2Array()
	for i in 20:
		var a: float = TAU * (i + 0.5) / 20.0
		var v := Vector2(sin(a) * pow(sin(a * 0.5), 1.5) * 10.0, -cos(a) * 12.0)
		fl.append(fc + v)
		fi.append(fc + Vector2(0, 3.5) + v * 0.58)
	draw_colored_polygon(fl, Color(0.75, 0.2, 0.05))
	draw_colored_polygon(fi, Color(1.0, 0.78, 0.25))
	draw_string(font, Vector2(box.position.x + 44.0, box.position.y + 18.0), "GOAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.72, 0.2))
	draw_multiline_string(font, Vector2(box.position.x + 44.0, box.position.y + 37.0), goal, HORIZONTAL_ALIGNMENT_LEFT, maxw, 16, -1, Color(1.0, 0.95, 0.8).lerp(Color(1.0, 0.85, 0.4), flash))


func _draw_tip(h: float) -> void:
	if _tip_a <= 0.0 or _tip_text == "" or GameState.message_text != "":
		return
	var font: Font = ThemeDB.fallback_font
	var text: String = GameState.keys_text(_tip_text)
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var a: float = _tip_a
	var box := Rect2(28.0, h - 76.0 - (1.0 - a) * 8.0, tw + 64.0, 42.0)
	draw_rect(box, Color(0.10, 0.05, 0.06, 0.78 * a))
	draw_rect(Rect2(box.position.x, box.end.y - 2.0, box.size.x, 2.0), Color(1.0, 0.72, 0.2, a))
	# Flick's head, since the advice is his
	var c := Vector2(box.position.x + 24.0, box.position.y + 22.0)
	draw_circle(c, 9.0, Color(0.75, 0.2, 0.05, a))
	draw_circle(c, 7.0, Color(1.0, 0.62, 0.15, a))
	draw_colored_polygon(PackedVector2Array([c + Vector2(6, -2), c + Vector2(14, 1), c + Vector2(6, 4)]), Color(1.0, 0.85, 0.3, a))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-3, -7), c + Vector2(0, -15), c + Vector2(3, -7)]), Color(1.0, 0.45, 0.1, a))
	draw_circle(c + Vector2(2, -2), 1.6, Color(0.1, 0.03, 0.02, a))
	draw_string(font, Vector2(box.position.x + 46.0, box.position.y + 28.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.95, 0.8, a))


func _draw_card() -> void:
	if _card_text == "" and not cards_on:
		return
	var font: Font = ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 1))
	var maxw: float = minf(size.x - 160.0, 820.0)
	var th: float = font.get_multiline_string_size(_card_text, HORIZONTAL_ALIGNMENT_CENTER, maxw, 28).y
	draw_multiline_string(font, Vector2(size.x * 0.5 - maxw * 0.5, size.y * 0.5 - th * 0.5 + 24.0), _card_text, HORIZONTAL_ALIGNMENT_CENTER, maxw, 28, -1, Color(1.0, 0.93, 0.78, _card_a))
	var dy: float = size.y * 0.5 + th * 0.5 + 34.0
	draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.5, dy - 6.0), Vector2(size.x * 0.5 + 6.0, dy), Vector2(size.x * 0.5, dy + 6.0), Vector2(size.x * 0.5 - 6.0, dy)]), Color(1.0, 0.72, 0.2, _card_a * 0.9))
	var skip: String = "%s: next     %s: skip" % [GameState.key_label("interact"), GameState.key_label("pause")]
	var sw: float = font.get_string_size(skip, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(font, Vector2(size.x - sw - 32.0, size.y - 28.0), skip, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.93, 0.7, 0.45))


## Sun by day and moon by night, riding a little arc.
func _clock(c: Vector2) -> void:
	var t: float = GameState.time_of_day
	_clock_drawn = t
	var day: float = GameState.daylight()
	var r: float = 26.0
	var sky: Color = Color(0.06, 0.07, 0.20, 0.72).lerp(Color(0.28, 0.48, 0.80, 0.72), day)
	var dome := PackedVector2Array()
	for i in 25:
		var a: float = PI + PI * i / 24.0
		dome.append(c + Vector2(cos(a), sin(a)) * (r + 7.0))
	draw_colored_polygon(dome, Color(0.10, 0.05, 0.06, 0.75))
	var inner := PackedVector2Array()
	for i in 25:
		var a: float = PI + PI * i / 24.0
		inner.append(c + Vector2(cos(a), sin(a)) * (r + 4.0))
	draw_colored_polygon(inner, sky)
	draw_line(c + Vector2(-r - 9.0, 0), c + Vector2(r + 9.0, 0), Color(1.0, 0.72, 0.2), 2.0)
	for k in 5:
		var a: float = PI + PI * k / 4.0
		draw_line(c + Vector2(cos(a), sin(a)) * (r + 1.0), c + Vector2(cos(a), sin(a)) * (r + 4.0), Color(1.0, 0.9, 0.6, 0.6), 1.5)
	# sun: 5.5 -> 19.5 left to right; moon: 19.5 -> 5.5
	var sun_f: float = (t - 5.5) / 14.0
	if sun_f >= 0.0 and sun_f <= 1.0:
		var a: float = PI + PI * sun_f
		var p: Vector2 = c + Vector2(cos(a), sin(a)) * (r - 8.0)
		for k in 8:
			var ra: float = TAU * k / 8.0 + t
			draw_line(p + Vector2(cos(ra), sin(ra)) * 7.0, p + Vector2(cos(ra), sin(ra)) * 10.0, Color(1.0, 0.85, 0.3), 1.5)
		draw_circle(p, 6.0, Color(1.0, 0.80, 0.25))
		draw_circle(p, 4.0, Color(1.0, 0.95, 0.6))
	else:
		var mf: float = fposmod(t - 19.5, 24.0) / 10.0
		var a: float = PI + PI * mf
		var p: Vector2 = c + Vector2(cos(a), sin(a)) * (r - 8.0)
		draw_circle(p, 6.0, Color(0.90, 0.93, 1.0))
		draw_circle(p + Vector2(3.0, -2.0), 5.0, sky.lerp(Color(0.06, 0.07, 0.20), 0.6))
		for k in 3:
			draw_circle(c + Vector2(-16.0 + k * 15.0, -9.0 - (k % 2) * 9.0), 1.0, Color(1, 1, 0.9, 0.8))


func _carried() -> void:
	var font: Font = ThemeDB.fallback_font
	var chips: Array[String] = []
	if GameState.flags.get("has_rod", false):
		chips.append("Rod")
	var fish: int = int(GameState.flags.get("fish", 0))
	if fish > 0:
		chips.append("Fish x%d" % fish)
	if GameState.flags.get("has_parcel", false):
		chips.append("Parcel")
	if GameState.flags.get("chick_carried", false):
		chips.append("Chick")
	var x: float = 28.0
	var y: float = 236.0
	for chip: String in chips:
		var tw: float = font.get_string_size(chip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_rect(Rect2(x, y, tw + 34.0, 24.0), Color(0.10, 0.05, 0.06, 0.65))
		var ic := Vector2(x + 13.0, y + 12.0)
		match chip.left(1):
			"R":
				draw_line(ic + Vector2(-7, 8), ic + Vector2(7, -8), Color(0.75, 0.55, 0.30), 2.0)
				draw_line(ic + Vector2(7, -8), ic + Vector2(7, 4), Color(0.9, 0.9, 0.9, 0.8), 1.0)
			"F":
				draw_colored_polygon(PackedVector2Array([ic + Vector2(-8, 0), ic + Vector2(-1, -5), ic + Vector2(5, 0), ic + Vector2(-1, 5)]), Color(0.45, 0.75, 0.90))
				draw_colored_polygon(PackedVector2Array([ic + Vector2(4, 0), ic + Vector2(9, -5), ic + Vector2(9, 5)]), Color(0.45, 0.75, 0.90))
			"P":
				draw_rect(Rect2(ic - Vector2(7, 6), Vector2(14, 12)), Color(0.72, 0.55, 0.32))
				draw_line(ic + Vector2(0, -6), ic + Vector2(0, 6), Color(0.75, 0.15, 0.10), 2.0)
				draw_line(ic + Vector2(-7, 0), ic + Vector2(7, 0), Color(0.75, 0.15, 0.10), 2.0)
			_:
				draw_circle(ic + Vector2(0, 2), 6.0, Color(1.0, 0.60, 0.15))
				draw_circle(ic + Vector2(3, -4), 4.0, Color(1.0, 0.78, 0.25))
				draw_colored_polygon(PackedVector2Array([ic + Vector2(6, -5), ic + Vector2(10, -3), ic + Vector2(6, -2)]), Color(0.9, 0.3, 0.1))
		draw_string(font, Vector2(x + 27.0, y + 17.0), chip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.93, 0.7))
		x += tw + 42.0


func _gem(center: Vector2, s: float) -> void:
	var p := PackedVector2Array([center + Vector2(0, -s), center + Vector2(s * 0.62, -s * 0.15), center + Vector2(s * 0.62, s * 0.15), center + Vector2(0, s), center + Vector2(-s * 0.62, s * 0.15), center + Vector2(-s * 0.62, -s * 0.15)])
	draw_colored_polygon(p, Color(0.45, 0.2, 0.0))
	var q := PackedVector2Array()
	for v in p:
		q.append(center + (v - center) * 0.8)
	draw_colored_polygon(q, Color(1.0, 0.72, 0.12))
	draw_colored_polygon(PackedVector2Array([q[0], q[1], center, q[5]]), Color(1.0, 0.92, 0.5))


func _plume(center: Vector2, s: float) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var t: float = float(i) / 23.0
		pts.append(center + Vector2(sin(t * PI) * s * 0.42, lerpf(s, -s, t)))
	for i in 24:
		var t: float = float(i) / 23.0
		pts.append(center + Vector2(-sin(t * PI) * s * 0.30, lerpf(-s, s, t)))
	draw_colored_polygon(pts, Color(0.5, 0.08, 0.0))
	var inner := PackedVector2Array()
	for v in pts:
		inner.append(center + (v - center) * 0.78)
	draw_colored_polygon(inner, Color(1.0, 0.55, 0.1))
	draw_line(center + Vector2(0, s * 0.9), center + Vector2(0, -s * 0.7), Color(1.0, 0.9, 0.5), 2.0)


## Her flasks, side by side: gold-brown with tea in them, an outline without.
func _flasks(at: Vector2) -> void:
	for i in Flask.owned():
		var c := at + Vector2(i * 25.0, 3.0)
		var body := PackedVector2Array()
		for k in 21:
			var a: float = -PI * 0.5 + 0.45 + (TAU - 0.9) * k / 20.0
			body.append(c + Vector2(cos(a), sin(a)) * 10.5)
		body.append(c + Vector2(-4.0, -15.0))
		body.append(c + Vector2(4.0, -15.0))
		var has_tea: bool = i < Flask.full()
		draw_colored_polygon(body, Color(0.76, 0.38, 0.14) if has_tea else Color(0.16, 0.09, 0.08, 0.75))
		if has_tea:
			draw_circle(c, 3.6, Color(1.0, 0.76, 0.3))
			draw_arc(c, 7.4, PI * 1.05, PI * 1.45, 8, Color(1.0, 0.90, 0.70), 1.6, true)
		body.append(body[0])
		draw_polyline(body, Color(0.32, 0.12, 0.05) if has_tea else Color(0.62, 0.46, 0.34), 1.8, true)
		draw_rect(Rect2(c + Vector2(-4.5, -19.0), Vector2(9.0, 4.0)), Color(1.0, 0.76, 0.3) if has_tea else Color(0.62, 0.46, 0.34))


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	if title_mode:
		if fade > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, fade))
		_draw_card()
		_draw_mark()
		return
	# more than ten hearts go in two rows (one long row runs under the goal), and all below them moves down
	var down: float = HEART_ROW if GameState.max_hearts > HEARTS_ACROSS else 0.0
	for i in GameState.max_hearts:
		var c := Vector2(44 + (i % HEARTS_ACROSS) * 44, 44 + (i / HEARTS_ACROSS) * HEART_ROW)
		HeartArt.draw(self, c, 17.5, 0 if i >= GameState.hearts else 4 - GameState.chips if i == GameState.hearts - 1 else 4, 2.4)
	# ember shards toward the next heart
	for i in 4:
		var c := Vector2(48 + mini(GameState.max_hearts, HEARTS_ACROSS) * 44 + i * 16, 44)
		var lit: bool = i < GameState.shards % 4
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 0), c + Vector2(0, 8), c + Vector2(-6, 0)]), Color(1.0, 0.55, 0.12) if lit else Color(0.25, 0.10, 0.08, 0.7))
	# breath: a ring of air beside the middle of the screen, only while it is not full
	if _air < 0.999:
		var bc := Vector2(size.x * 0.5 + 90.0, size.y * 0.5 - 40.0)
		var low: bool = _air < 0.3
		draw_circle(bc, 25.0, Color(0.03, 0.10, 0.14, 0.6))
		draw_arc(bc, 19.0, -PI / 2.0, -PI / 2.0 + TAU * _air, 40, Color(1.0, 0.45, 0.2) if low else Color(0.65, 0.93, 1.0), 7.0, true)
		draw_arc(bc, 6.0, 0.0, TAU, 18, Color(0.85, 0.97, 1.0, 0.9), 1.5, true)
	draw_set_transform(Vector2(0, down))
	var gs: float = 20.0 + _pulse * 6.0
	_gem(Vector2(44, 98), gs)
	var txt: String = "%03d" % GameState.sunstones
	draw_string_outline(font, Vector2(72, 109), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0.2, 0.08, 0.0))
	draw_string(font, Vector2(72, 109), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.93, 0.7))
	var slot: float = 44.0
	if GameState.has_item("wingshield"):
		var sp := PackedVector2Array()
		for i in 13:
			var t: float = i / 12.0
			sp.append(Vector2(slot + lerpf(-15, 15, t), 136))
		sp.append(Vector2(slot + 15, 154))
		sp.append(Vector2(slot, 178))
		sp.append(Vector2(slot - 15, 154))
		draw_colored_polygon(sp, Color(1.0, 0.72, 0.2))
		var inner := PackedVector2Array()
		for v in sp:
			inner.append(Vector2(slot, 154) + (v - Vector2(slot, 154)) * 0.76)
		draw_colored_polygon(inner, Color(0.70, 0.10, 0.10))
		slot += 40.0
	if GameState.has_item("phoenix_plume"):
		_plume(Vector2(slot, 156), 22.0)

	var w: float = size.x
	var h: float = size.y
	for i in GameState.keys + (1 if GameState.boss_key else 0):
		var kc := Vector2(48 + i * 30, 206)
		var boss: bool = GameState.boss_key and i == GameState.keys
		var col: Color = Color(1.0, 0.35, 0.12) if boss else Color(1.0, 0.78, 0.25)
		draw_circle(kc, 8.0, Color(0.25, 0.1, 0.0))
		draw_circle(kc, 6.0, col)
		draw_circle(kc, 2.5, Color(0.25, 0.1, 0.0))
		draw_rect(Rect2(kc.x - 2.5, kc.y + 5, 5, 16), col)
		draw_rect(Rect2(kc.x + 2.5, kc.y + 13, 5, 3), col)
		draw_rect(Rect2(kc.x + 2.5, kc.y + 18, 4, 3), col)
	if GameState.has_item("wand"):
		var c := Vector2(slot + (40.0 if GameState.has_item("phoenix_plume") else 0.0), 156)
		var fl := PackedVector2Array()
		for i in 20:
			var t: float = TAU * i / 20.0
			fl.append(c + Vector2(sin(t) * 12.0 * (0.6 + 0.4 * absf(cos(t))), -cos(t) * 20.0 + (6.0 if cos(t) < 0.0 else 0.0)))
		draw_colored_polygon(fl, Color(0.5, 0.08, 0.0))
		var fi := PackedVector2Array()
		for v in fl:
			fi.append(c + Vector2(0, 3) + (v - c) * 0.68)
		draw_colored_polygon(fi, Color(1.0, 0.75, 0.2))
	if GameState.has_item("ashform"):
		var ac := Vector2(slot + (40.0 if GameState.has_item("phoenix_plume") else 0.0) + (40.0 if GameState.has_item("wand") else 0.0), 158)
		for i in 9:
			var a: float = i * 2.4
			var rr: float = 3.0 + i * 1.6
			draw_circle(ac + Vector2(cos(a), sin(a)) * rr, 3.4 - i * 0.2, Color(0.75, 0.72, 0.72) if i % 3 else Color(1.0, 0.6, 0.2))
	if GameState.has_item("egg"):
		# the egg in her bag; only its outline while it is out in the world
		var ec := Vector2(slot + (40.0 if GameState.has_item("phoenix_plume") else 0.0) + (40.0 if GameState.has_item("wand") else 0.0) + (40.0 if GameState.has_item("ashform") else 0.0), 158)
		var shell := PackedVector2Array()
		for i in 24:
			var t: float = TAU * i / 24.0
			shell.append(ec + Vector2(sin(t) * (12.5 + cos(t) * -2.5), -cos(t) * 17.0))
		if PhoenixEgg.out(get_tree()) == null:
			draw_colored_polygon(shell, Color(0.98, 0.62, 0.26))
			draw_circle(ec + Vector2(-4, -5), 3.0, Color(1.0, 0.92, 0.7))
		shell.append(shell[0])
		draw_polyline(shell, Color(0.5, 0.10, 0.0) if PhoenixEgg.out(get_tree()) == null else Color(1.0, 0.72, 0.3), 2.0, true)
	if GameState.has_item("rekindle"):
		# a ring in three pieces; closed and bright while she is holding something whole
		var rc := Vector2(slot + 40.0 * (int(GameState.has_item("phoenix_plume")) + int(GameState.has_item("wand")) + int(GameState.has_item("ashform")) + int(GameState.has_item("egg"))), 158)
		var holding: bool = Broken.held != null and is_instance_valid(Broken.held)
		for i in 3:
			var a: float = TAU * i / 3.0 - 0.5
			var off: Vector2 = Vector2.ZERO if holding else Vector2(cos(a + 1.0), sin(a + 1.0)) * 3.0
			draw_arc(rc + off, 12.0, a, a + TAU / 3.0 - (0.0 if holding else 0.35), 12, Color(1.0, 0.76, 0.3) if holding else Color(0.86, 0.42, 0.16), 5.0, true)
	var flyer := get_tree().get_first_node_in_group("player") as EmberPlayer
	if GameState.has_item("breath") and flyer != null:
		# a small flask of cold light that fills as she wins
		var bc := Vector2(slot + 40.0 * (int(GameState.has_item("phoenix_plume")) + int(GameState.has_item("wand")) + int(GameState.has_item("ashform")) + int(GameState.has_item("egg")) + int(GameState.has_item("rekindle"))), 158)
		var full: bool = flyer.breath_left >= 1.0
		draw_circle(bc, 14.0, Color(0.10, 0.12, 0.18, 0.9))
		if flyer.breath_left > 0.02:
			var pts := PackedVector2Array()
			var level: float = 13.0 - 26.0 * clampf(flyer.breath_left, 0.0, 1.0)
			for i in 25:
				var a: float = TAU * i / 24.0
				pts.append(bc + Vector2(cos(a) * 12.0, maxf(sin(a) * 12.0, level)))
			draw_colored_polygon(pts, Color(0.55, 0.85, 1.0) if full else Color(0.30, 0.45, 0.62))
		draw_arc(bc, 14.0, 0.0, TAU, 28, Color(1.0, 0.76, 0.3) if full else Color(0.45, 0.42, 0.45), 2.0, true)
	if Flask.owned() > 0:
		_flasks(Vector2(slot + 40.0 * (int(GameState.has_item("phoenix_plume")) + int(GameState.has_item("wand")) + int(GameState.has_item("ashform")) + int(GameState.has_item("egg")) + int(GameState.has_item("rekindle")) + int(GameState.has_item("breath"))), 158))
	draw_set_transform(Vector2.ZERO)
	if GameState.has_item("updraft") and flyer != null and (flyer.gliding or flyer._wings_t < 0.7):
		# three small feathers beside her while she flies: the wingbeats she has left
		for i in EmberPlayer.BEATS:
			var fc := Vector2(w * 0.5 + 62.0 + i * 17.0, h * 0.5 + 6.0)
			var quill := PackedVector2Array([fc + Vector2(0, -13), fc + Vector2(6, -2), fc + Vector2(2, 11), fc + Vector2(-2, 11), fc + Vector2(-6, -2)])
			draw_colored_polygon(quill, Color(1.0, 0.76, 0.3) if i < flyer.beats else Color(0.25, 0.14, 0.12, 0.6))
			quill.append(quill[0])
			draw_polyline(quill, Color(0.45, 0.10, 0.02), 1.5, true)
	_draw_goal(w)
	draw_set_transform(Vector2(0, down))
	_carried()
	draw_set_transform(Vector2.ZERO)
	# the hour is told on the rim of the small map; without that map it keeps a little dial of its own in the same corner
	if not Settings.minimap:
		_clock(Vector2(w - 62.0, h - 34.0))
	else:
		_clock_drawn = GameState.time_of_day
	var push := 0.0
	if GameState.banner != "":
		var bw: float = font.get_string_size(GameState.keys_text(GameState.banner), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		# (a long one, with a long goal beside it, goes under the goal and not through it)
		if _goal_box.size.x > 0.0 and w * 0.5 + bw * 0.5 + 18.0 > _goal_box.position.x - 8.0:
			push = maxf(0.0, _goal_box.end.y + 10.0 - 62.0)
		draw_rect(Rect2(w * 0.5 - bw * 0.5 - 18.0, 62.0 + push, bw + 36.0, 36.0), Color(0.10, 0.05, 0.06, 0.78))
		draw_rect(Rect2(w * 0.5 - bw * 0.5 - 18.0, 96.0 + push, bw + 36.0, 2.0), Color(1.0, 0.72, 0.2))
		draw_string(font, Vector2(w * 0.5 - bw * 0.5, 87.0 + push), GameState.keys_text(GameState.banner), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1.0, 0.95, 0.8))
	if _toast_t > 0.0 and _toast_shown != "" and not map_open and not pause_open:
		var ta: float = minf(1.0, _toast_t / 0.8) * minf(1.0, (TOAST_TIME - _toast_t) / 0.35)
		var tw2: float = font.get_string_size(_toast_shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var ty: float = (150.0 if GameState.banner != "" else 132.0) + push
		draw_rect(Rect2(w * 0.5 - tw2 * 0.5 - 40.0, ty - 34.0, tw2 + 80.0, 48.0), Color(0.10, 0.05, 0.06, 0.55 * ta))
		draw_line(Vector2(w * 0.5 - tw2 * 0.5 - 28.0, ty + 10.0), Vector2(w * 0.5 + tw2 * 0.5 + 28.0, ty + 10.0), Color(1.0, 0.72, 0.2, ta), 2.0)
		draw_string_outline(font, Vector2(w * 0.5 - tw2 * 0.5, ty), _toast_shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, Color(0.15, 0.05, 0.0, ta))
		draw_string(font, Vector2(w * 0.5 - tw2 * 0.5, ty), _toast_shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.95, 0.8, ta))
	var msg: String = GameState.keys_text(GameState.message_text)
	if msg != "":
		var lines: int = msg.count("\n") + 1 + int(msg.length() / 70.0)
		var bh: float = maxf(150.0, 70.0 + lines * 30.0)
		var box := Rect2(w * 0.5 - 420, h - bh - 50, 840, bh)
		draw_rect(box.grow(4), Color(1.0, 0.72, 0.2))
		draw_rect(box, Color(0.10, 0.05, 0.06, 0.96))
		draw_multiline_string(font, box.position + Vector2(28, 44), msg, HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 56, 22, -1, Color(1.0, 0.95, 0.85))
		draw_string(font, box.position + Vector2(box.size.x - 200, box.size.y - 16), "[%s] continue" % GameState.key_label("interact"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.72, 0.2))
	elif GameState.prompt_text != "":
		var label: String = "[%s]  %s" % [GameState.key_label("interact"), GameState.keys_text(GameState.prompt_text)]
		var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var pos := Vector2(w * 0.5 - tw * 0.5, h - 90)
		draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Color(0.15, 0.05, 0.0))
		draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.93, 0.7))
	_draw_tip(h)
	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, fade))
	_draw_card()
	_draw_mark()


func _draw_mark() -> void:
	if loading and not cards_on:
		TitleArt.mark(self, size, clampf(fade * 4.0 - 3.0, 0.0, 1.0))
