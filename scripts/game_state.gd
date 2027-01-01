extends Node
## Autoload: persistent player stats, inventory, on-screen text, and the input map (defined in code).

signal changed
signal text_changed
signal flick_spoke

var sunstones: int = 0
var hearts: int = 3
var max_hearts: int = 3
var chips: int = 0                 # quarters missing from the last of her hearts, 0..3
var items: Dictionary = {}
var flags: Dictionary = {}
var message_text: String = ""
var prompt_text: String = ""
var objective: String = ""
var shards: int = 0
var keys: int = 0          # small keys held in the current dungeon
var boss_key: bool = false
var _queue: Array[String] = []
var _silent: Dictionary = {}     # text -> true: pages put up by found(), which nobody reads out (Voice looks here)
var area: String = "village"
var dungeon: String = ""   # the dungeon she is inside ("" under the open sky): a save made there loads at its entrance

const SAVE_PATH := "user://save.json"
## The save's own number. 1: saves written before they were numbered. 2: numbered, and checked as they are read.
## A place is never kept as a spot, only as a name (she comes back at the way in), so rooms can be moved freely.
const SAVE_VERSION := 2
## The places a save may name: under the open sky (`area`) and the ones with a roof that save by themselves (`dungeon`).
const SAVE_AREAS: Array[String] = ["village", "hollow", "field", "town", "nestwood", "grounds", "canyon", "pyre", "shore", "ashlands", "gorge"]
const SAVE_DUNGEONS: Array[String] = ["sanctum", "shrine", "forge", "heartwood", "keep", "aerie", "understair", "thehollow", "seacave", "mine", "glasshouse"]
## Where the game is saved. Tests point this at a scratch file; the real save is never written by a test run.
var save_path: String = SAVE_PATH

# ---- the living world: clock, quests, places (see scripts/world/world_*.gd)
signal night_changed(night: bool)
signal quest_changed(id: String)

const DAY_SECONDS := 720.0          # one full day and night, in real seconds
var time_of_day: float = 9.5        # hours, 0..24
var time_scale: float = 1.0         # tests speed the clock up or stop it
var banner: String = ""             # one status line for a game in progress (timer, score)
var toast_text: String = ""         # a place name or small notice that fades by itself
var toast_serial: int = 0
var _was_night := false
## Test switch (user arg "bare"): build the outdoor areas without the living-world layer, to measure what it costs.
var bare: bool = OS.get_cmdline_user_args().has("bare")
var map_pos := Vector2(-250, 0)     # where Ember is, in map space (set by main every frame outdoors)

## Side quests. State lives in flags["q_<id>"]: 0 = not begun, 1 = begun, 2 = done.
const QUESTS := {
	"herd": {"title": "Birds in the Pen", "who": "Henkeeper Dalla, Hearthvale", "what": "Shoo the four loose true phoenixes back into Dalla's pen before her patience runs out.", "reward": "an ember shard"},
	"chick": {"title": "The Lost Chick", "who": "Maren, Hearthvale", "what": "Find Maren's littlest chick. She climbed into a peddler's basket and rode off.", "reward": "an ember shard"},
	"fish": {"title": "A Fish from Mirrormere", "who": "Old Tolle, Hearthvale", "what": "Take Tolle's rod to the old dock on Mirrormere, catch a real fish, and bring it home to him.", "reward": "an ember shard"},
	"trade": {"title": "One Thing for Another", "who": "Granny Iseult, Hearthvale", "what": "Give what you carry to somebody who needs it, and see what they give you for it.", "reward": "something for the Emberblade"},
	"parcel": {"title": "Voss's Parcel", "who": "Peddler Voss, Sunreach Field", "what": "Carry the peddler's parcel across the field to his sister Vessa's stall in Sunreach market.", "reward": "30 sunstones"},
	"rings": {"title": "The Kite Hill Run", "who": "Jory, Kite Hill", "what": "Glide from the top of Kite Hill through all six hoops before the time runs out.", "reward": "an ember shard"},
	"targets": {"title": "Sparks at the Fair", "who": "Barker Quill, Sunreach market", "what": "Hit eight targets with the wand before the bell.", "reward": "an ember shard"},
	"cull": {"title": "Notice: Cinderlings", "who": "The notice board, Sunreach", "what": "Put out five cinderlings in Sunreach Field, then claim the bounty at the board.", "reward": "40 sunstones"},
	"vanes": {"title": "Three Readings", "who": "Barney, the Rising Canyon", "what": "Read Barney's three wind meters: in the garden behind the waterfall, in the slot, and on Wilf's perch.", "reward": "60 sunstones"},
	"oldkite": {"title": "The Old Lady", "who": "Sukie, the Rising Canyon", "what": "Bring Sukie's oldest kite down from the canyon's rim.", "reward": "an ember shard"},
	"bath": {"title": "Something Hot", "who": "Dilly Farrow, Cinderford", "what": "Bring a hot clinker from the Forge's yard to the baths before it goes cold.", "reward": "60 sunstones"},
	"tally": {"title": "Number Seventeen", "who": "Old Enoch, Cinderford", "what": "Find Amos's brass tag in Number Two and hang it on the board.", "reward": "an ember shard"},
	"hottea": {"title": "One Hot Cup", "who": "Dorcas, the Ashlands", "what": "Get the ash off Dorcas's stove, and light it.", "reward": "60 sunstones"},
	"letter": {"title": "Number Six", "who": "Ned, Lamp Row", "what": "Deliver Ned's last letter to Number Six, Lamp Row.", "reward": "an ember shard"},
	"boats": {"title": "The Trestle Fleet", "who": "Bea, under the broken bridge", "what": "Find Bea's three boats, one down each way the raftmen's song does not go.", "reward": "an ember shard"},
	"sound": {"title": "Sound Timber", "who": "Clem, under the broken bridge", "what": "Hit the three posts along the walkway, listen, and tell Clem if one sounds wrong.", "reward": "60 sunstones"},
	"redcloth": {"title": "The Red Cloth", "who": "Sella the dyer, the Wash, Sunreach", "what": "Someone took Sella's red cloth while it was still wet. Follow the red drops from the dye yard and find out who has it.", "reward": "an ember shard"},
	"letters": {"title": "Five Letters", "who": "Postwoman Petra, the Wash, Sunreach", "what": "Deliver five letters in the city. They are for: the lady who sleeps all day, the man whose garden is on a roof, the loudest woman in Sunreach, the man who makes things to hold water, and the woman with the cleanest hands.", "reward": "40 sunstones and a post badge"},
}

## Places for the map. pos is in map space (metres, Sunstone Circle at the origin, north up).
const CAGES := 16        # caged true phoenixes in the whole world, and hidden caches (the map counts them)
const CACHES := 24

const PLACES := {
	"hearthvale": {"title": "Hearthvale", "pos": Vector2(-250, 0)},
	"roost": {"title": "The Roost", "pos": Vector2(-250, -12)},
	"hill_shrine": {"title": "Hill Shrine", "pos": Vector2(-282, -24)},
	"gorge": {"title": "The Gorge", "pos": Vector2(-196, 0)},
	"northvale": {"title": "Northvale", "pos": Vector2(-250, -120)},
	"sanctum": {"title": "The Sanctum", "pos": Vector2(-250, -158)},
	"field": {"title": "Sunreach Field", "pos": Vector2(-52, 34)},
	"circle": {"title": "Sunstone Circle", "pos": Vector2(0, 0)},
	"herons_watch": {"title": "Heron's Watch", "pos": Vector2(4, 116)},
	"mirrormere": {"title": "Mirrormere", "pos": Vector2(8, 138)},
	"kite_hill": {"title": "Kite Hill", "pos": Vector2(-80, 70)},
	"burnt_keep": {"title": "The Burnt Keep", "pos": Vector2(-95, -95)},
	"mill": {"title": "Millbrook Farm", "pos": Vector2(92, -44)},
	"nestwood": {"title": "Nestwood", "pos": Vector2(138, 138)},
	"highbough": {"title": "Highbough", "pos": Vector2(152, 153)},
	"mother_tree": {"title": "The Mother Tree", "pos": Vector2(164, 164)},
	"keep_grounds": {"title": "The Keep's Grounds", "pos": Vector2(-95, -95)},
	"keep_inner": {"title": "The Inner Ward", "pos": Vector2(-95, -101)},
	"keep_garden": {"title": "The Dead Garden", "pos": Vector2(-105, -97)},
	"keep_graves": {"title": "The Graveyard", "pos": Vector2(-85, -101)},
	"canyon_camp": {"title": "The Wind Camp", "pos": Vector2(83, -122)},
	"canyon_garden": {"title": "The Hanging Garden", "pos": Vector2(89, -130)},
	"aerie_door": {"title": "The Aerie's Doorstep", "pos": Vector2(85, -147)},
	"gorge_floor": {"title": "The Gorge Floor", "pos": Vector2(-196, 9)},
	"underbridge": {"title": "Underbridge", "pos": Vector2(-201, 0)},
	"gorge_head": {"title": "The Head", "pos": Vector2(-199, -39)},
	"old_man": {"title": "The Old Man", "pos": Vector2(-199, -12)},
	"wicket": {"title": "The Wicket", "pos": Vector2(-205, 20)},
	"stoneyard": {"title": "The Stoneyard", "pos": Vector2(-215, 19)},
	"ashlands": {"title": "The Ashlands", "pos": Vector2(-215, 130)},
	"lamp_row": {"title": "Lamp Row", "pos": Vector2(-212, 125)},
	"the_snag": {"title": "The Snag", "pos": Vector2(-228, 143)},
	"dorcas": {"title": "Dorcas's Step", "pos": Vector2(-200, 122)},
	"far_shore": {"title": "The Far Shore", "pos": Vector2(40, 204)},
	"slackwater": {"title": "Slackwater", "pos": Vector2(40, 189)},
	"lamp_rock": {"title": "Lamp Rock", "pos": Vector2(58, 196)},
	"gannet_head": {"title": "Gannet Head", "pos": Vector2(22, 205)},
	"drowned_road": {"title": "The Drowned Road", "pos": Vector2(40, 208)},
	"two_sisters": {"title": "The Two Sisters", "pos": Vector2(53, 210)},
	"the_throat": {"title": "The Throat", "pos": Vector2(42, 224)},
	"cinderford": {"title": "Cinderford", "pos": Vector2(0, -160)},
	"forge_door": {"title": "The Forge's Door", "pos": Vector2(0, -188)},
	"pyre_crater": {"title": "The Crater", "pos": Vector2(-18, -187)},
	"pyre_workings": {"title": "The Old Workings", "pos": Vector2(-7, -152)},
	"canyon": {"title": "The Rising Canyon", "pos": Vector2(85, -128)},
	"pyre_pass": {"title": "Pyre Pass", "pos": Vector2(0, -128)},
	"mount_pyre": {"title": "Mount Pyre", "pos": Vector2(0, -196)},
	"sunreach": {"title": "Sunreach", "pos": Vector2(182, 0)},
	"sunreach_steps": {"title": "The Steps", "pos": Vector2(188, -25)},
	"sunreach_yards": {"title": "The Yards", "pos": Vector2(213, 0)},
	"sunreach_wash": {"title": "The Wash", "pos": Vector2(188, 24)},
}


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
	_keys("hint", [KEY_T])
	_keys("ash", [KEY_C])
	_mouse("ash", MOUSE_BUTTON_MIDDLE)
	_button("ash", JOY_BUTTON_RIGHT_SHOULDER)
	_keys("egg", [KEY_X])
	_mouse("egg", MOUSE_BUTTON_XBUTTON1)
	_button("egg", JOY_BUTTON_DPAD_RIGHT)
	_keys("rekindle", [KEY_R])
	_button("rekindle", JOY_BUTTON_DPAD_LEFT)
	_keys("breath", [KEY_V])
	_button("breath", JOY_BUTTON_LEFT_STICK)
	_button("hint", JOY_BUTTON_DPAD_UP)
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
	# the shield also brings the camera round behind her (FollowCamera). Not on the trigger: one that does not come all the way
	# back would leave the shield raised.
	_button("block", JOY_BUTTON_LEFT_SHOULDER)
	_keys("map", [KEY_TAB])
	_button("map", JOY_BUTTON_BACK)
	_keys("pause", [KEY_ESCAPE])
	_button("pause", JOY_BUTTON_START)
	_keys("mute_music", [KEY_M])
	_keys("drink", [KEY_G])
	_button("drink", JOY_BUTTON_RIGHT_STICK)        # (the pad has no button to spare for the music: Options has its volume)
	_axis("attack", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	Input.joy_connection_changed.connect(_on_joy_connection)


# ---------------------------------------------------------------- keyboard / controller

## True while the last thing touched was a controller: on-screen button names follow it.
var pad_active := false
var pad_device := 0

const KEY_LABELS := {
	"move": "WASD", "cam": "mouse", "jump": "Space", "interact": "E", "attack": "left click or J",
	"block": "right click or Shift", "flare": "Q", "ash": "C", "egg": "X", "rekindle": "R", "breath": "V", "drink": "G", "hint": "T", "whistle": "H",
	"map": "Tab", "pause": "Esc", "mute_music": "M",
}
const PAD_LABELS := {
	"move": "left stick", "cam": "right stick", "jump": "A", "interact": "Y", "attack": "X",
	"block": "LB", "flare": "B", "ash": "RB", "egg": "D-pad right", "rekindle": "D-pad left", "breath": "L3", "drink": "R3", "hint": "D-pad up", "whistle": "D-pad down",
	"map": "Back", "pause": "Start", "mute_music": "in Options",
}
## The same buttons as they are printed on other pads (Godot numbers buttons by position).
const PAD_STYLES := {
	"ps": {"A": "Cross", "B": "Circle", "X": "Square", "Y": "Triangle", "LB": "L1", "RB": "R1", "LT": "L2", "Start": "Options", "Back": "Share"},
	"nintendo": {"A": "B", "B": "A", "X": "Y", "Y": "X", "LB": "L", "RB": "R", "LT": "ZL", "Start": "+", "Back": "-"},
}


## If the window loses the keyboard, or a controller drops out, while the shield is up, nobody will ever say that its button
## has been let go: so it comes down there and then. (Nothing polls the devices: some pads do not answer truly.)
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		drop_shield()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		# the window is shut by its own button: as good as "Quit game" in the pause menu, which saves first
		# (behind the title and in a memory of an old fight there is nowhere to save to, and nothing is written)
		save_game()


func drop_shield() -> void:
	if Input.is_action_pressed("block"):
		Input.action_release("block")


func _input(event: InputEvent) -> void:
	var pad: bool = pad_active
	if event is InputEventJoypadButton:
		pad = true
		pad_device = event.device
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) < 0.5:
			return
		pad = true
		pad_device = event.device
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length() < 4.0:
			return
		pad = false
	else:
		return
	if pad != pad_active:
		pad_active = pad
		text_changed.emit()
		changed.emit()


func _on_joy_connection(device: int, connected: bool) -> void:
	if not connected:
		drop_shield()
	if connected:
		toast("Controller connected")
	elif device == pad_device and pad_active:
		pad_active = false
		toast("Controller disconnected")
		text_changed.emit()
		get_tree().call_group("hud", "pad_lost")       # (the game stops and waits: nobody is steering her)


func pad_style() -> String:
	var n: String = Input.get_joy_name(pad_device).to_lower()
	for k: String in ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony"]:
		if n.contains(k):
			return "ps"
	for k: String in ["nintendo", "switch", "joy-con", "pro controller"]:
		if n.contains(k):
			return "nintendo"
	return "xbox"


## What the button for an action is called on whatever the player is holding.
func key_label(action: String) -> String:
	if not pad_active:
		return str(KEY_LABELS.get(action, action))
	var l: String = str(PAD_LABELS.get(action, action))
	return str((PAD_STYLES.get(pad_style(), {}) as Dictionary).get(l, l))


## Fills in {jump}, {interact}... in on-screen text with the right button names.
func keys_text(t: String) -> String:
	if not t.contains("{"):
		return t
	for a: String in KEY_LABELS:
		t = t.replace("{" + a + "}", key_label(a))
	return t


func rumble(weak: float, strong: float, seconds: float) -> void:
	if pad_active:
		Input.start_joy_vibration(pad_device, weak, strong, seconds)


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
	rumble(0.5, 0.8, 0.22)
	hearts = maxi(0, hearts - n)
	if hearts == 0:
		chips = 0
	changed.emit()


## A scratch: so many quarters of a heart.
func chip(quarters: int) -> void:
	Sfx.play("hurt", -11.0, 1.3)
	rumble(0.3, 0.3, 0.12)
	chips += quarters
	while chips >= 4:
		chips -= 4
		hearts = maxi(0, hearts - 1)
	if hearts == 0:
		chips = 0
	changed.emit()


## Gives back a quarter of a heart. False if nothing was missing.
func mend() -> bool:
	if whole():
		return false
	if chips > 0:
		chips -= 1
	else:
		hearts += 1
		chips = 3
	changed.emit()
	return true


func whole() -> bool:
	return hearts >= max_hearts and chips == 0


func heal_full() -> void:
	hearts = max_hearts
	chips = 0
	changed.emit()


## Goals are short and open: they say what she is wondering about, not what to do (tools/writing_guide.md).
const NEXT_GOAL := {
	"phoenix_plume": "See what's across the gorge",
	"wand": "See if there's a way up the mountain",
	"ashform": "Find the way out of the Forge",
}


## The goal for as long as she has never been outside the village. Nobody has spoken of a blade or a shield until
## the watchman has (flag "told_arms", VillageBuild.brandt_says).
func arms_goal() -> String:
	if has_item("emberblade") and has_item("wingshield"):
		return "See what's outside the village"
	if not flag("told_arms"):
		return "Look around Hearthvale"
	if has_item("emberblade"):
		return "It's dangerous out there. We might still need a shield."
	if has_item("wingshield"):
		return "It's dangerous out there. We might still need a blade."
	return "It's dangerous out there. We might need a blade and a shield."


func give_item(id: String) -> void:
	items[id] = true
	if NEXT_GOAL.has(id):
		set_objective(NEXT_GOAL[id])
	Sfx.play("item", -4.0)
	changed.emit()


func has_item(id: String) -> bool:
	return items.has(id)


## Messages queue up: a second one waits until the first is dismissed.
func show_message(t: String) -> void:
	if message_text != "":
		_queue.append(t)
		return
	_present(t)


## A short popup for something picked up ("You found a SMALL KEY!"): the text box, but never read out loud.
## tools/voice/extract.py knows this call (and Chest.new / WorldCache.new texts) and gives such pages no recording.
func found(t: String) -> void:
	if t.strip_edges() == "":
		return
	_silent[t] = true
	show_message(t)


## (Any page that opens with "You found", "You got", "You bought" or "You gained" is such a popup too, however it is shown.)
const POPUP_STARTS: Array[String] = ["You found ", "You got ", "You bought ", "You gained "]
func is_silent(t: String) -> bool:
	if _silent.has(t):
		return true
	for s: String in POPUP_STARTS:
		if t.begins_with(s):
			return true
	return false


func _present(t: String) -> void:
	message_text = t
	if t.begins_with("Flick"):
		flick_spoke.emit()
		Sfx.play("chirp", -6.0)
	text_changed.emit()


func clear_message() -> void:
	if _queue.is_empty():
		message_text = ""
		text_changed.emit()
	else:
		_present(_queue.pop_front())


func clear_all_messages() -> void:
	_queue.clear()
	message_text = ""
	text_changed.emit()


## Four ember shards make a new heart. The popup says only how many more the next heart wants, never how many there are.
const SHARD_MORE := ["", "One more will make a new heart.", "Two more will make a new heart.", "Three more will make a new heart."]
func add_shard() -> void:
	shards += 1
	if shards % 4 == 0:
		max_hearts += 1
		hearts = max_hearts
		chips = 0
		found("You found an EMBER SHARD!\n\nThe shards join together. You have a new HEART!")
	else:
		found("You found an EMBER SHARD!\n\n" + str(SHARD_MORE[4 - shards % 4]))
	changed.emit()


## This file, Sfx, Voice and Settings are read before anything can be drawn. A place named here by its class would bring the
## whole game in with it (ten seconds of black): so places are asked by their file, and only once she is in them.
func _hint_of(file: String) -> String:
	return str((load("res://scripts/world/%s.gd" % file) as GDScript).call("hint"))


## What Flick says when Ember asks him. He notices, wonders and is afraid; he never says how a thing works, what to use or
## where to go, and asking twice gives no more than asking once (tools/writing_guide.md, "Let her find it out").
func hint() -> String:
	# inside a dungeon, the dungeon comes first
	if dungeon == "sanctum":
		return _hint_of("sanctum")
	if dungeon == "shrine":
		return _hint_of("shrine")
	if dungeon == "forge":
		return _hint_of("forge")
	if dungeon == "thehollow":
		if flag("game_done"):
			return "Flick: \"It feels warmer down here now. Do you feel it too?\""
		return "Flick: \"It's so dark down here. And those cold coals look so lonely.\""
	if dungeon == "understair":
		return _hint_of("understair")
	if dungeon == "aerie":
		if flag("aerie_done"):
			return "Flick: \"Listen, the wind blows all the way up and out of the top!\""
		if has_item("updraft"):
			return "Flick: \"There's wind in there now! It nearly blew me right out of your hair.\""
		return "Flick: \"Did you see those ribbons? They keep moving.\""
	if dungeon == "glasshouse":
		return _hint_of("ash_glasshouse")
	if area == "gorge":
		return _hint_of("gorge")
	if area == "ashlands":
		return _hint_of("ashlands")
	if dungeon == "seacave":
		return _hint_of("shore_cave")
	if area == "shore":
		return _hint_of("shore")
	if dungeon == "mine":
		return "Flick: \"I don't like that blue air. It smells funny, and it makes my feathers tingle.\""
	if dungeon == "heartwood":
		if not has_item("egg"):
			return "Flick: \"That big hole in the middle goes down and down. I can't see the bottom!\""
		return "Flick: \"Did you see the stripes on the wall of the shaft? I wonder what they're for.\""
	if dungeon == "keep":
		return _hint_of("burntkeep")
	if not has_item("phoenix_plume"):
		if has_item("emberblade") and has_item("wingshield"):
			return "Flick: \"Look at that light! It's a door, and it's enormous.\"" if area == "hollow" else "Flick: \"I've never been outside the gate before. I'm a bit scared.\""
		if flag("barrow_hint") and not has_item("emberblade"):
			return "Flick: \"Where the village drinks? I don't get it. Do you?\""
		if not flag("told_arms"):
			return "Flick: \"What a nice morning! I like it when we just walk around.\""
		if has_item("emberblade"):
			return "Flick: \"We've got a blade now! But I think we still need a shield.\""
		if has_item("wingshield"):
			return "Flick: \"We've got a shield now! But I think we still need a blade.\""
		return "Flick: \"It looks like we might need a blade and a shield.\""
	if not has_item("wand"):
		if area != "field":
			return "Flick: \"You have WINGS, Ember! Where should we fly first?\""
		if flag("seen_mirrormere"):
			return "Flick: \"There's an island out in that lake. I wonder how the ferryman got up there.\""
		return "Flick: \"It's so big out here! I can't even see where it stops.\""
	if not flags.get("pyre_open", false):
		if flag("seen_pyre_pass"):
			return "Flick: \"Those rocks are huge! No wonder nobody uses this road anymore.\""
		return "Flick: \"That mountain in the north looks so dark. I wonder if anybody lives up there.\""
	if area == "pyre" and not has_item("ashform") and not flag("py_met"):
		return "Flick: \"That big lift isn't moving. And everybody here looks so worried.\""
	if area == "pyre" and not has_item("ashform") and not flag("py_wheel"):
		return "Flick: \"The big wheel is just standing there. Where did all the water go?\""
	if not has_item("ashform"):
		return "Flick: \"That mountain is so quiet. I thought it would be louder.\""
	if area != "nestwood" and not flag("burnt_nestwood_gate"):
		if flag("seen_nestwood"):
			return "Flick: \"Those thorns are so thick! Not even I could squeeze through there.\""
		if quest("chick") == 1 and not flags.get("chick_carried", false):
			return "Flick: \"I hope Maren's little chick is all right. Let's keep our ears open.\""
		return "Flick: \"There are some really big trees on the other side of the field. I wonder what lives in there.\""
	if not flag("nest_known"):
		return "Flick: \"We keep coming back to the same place! Or does it only look the same?\""
	if not flag("nw_met"):
		return "Flick: \"There's a whole village up in those trees!\""
	if not flag("nw_road_down"):
		return "Flick: \"It gets so dark between these trees. All of the lamps have gone out.\""
	if not flag("heartwood_done"):
		return "Flick: \"Look how big the Mother Tree is! It's even bigger than the Roost.\""
	if not flag("kg_arrived"):
		if flag("seen_burnt_keep"):
			return "Flick: \"Shh, listen. Can you hear water running somewhere?\""
		return "Flick: \"That old castle on the moor is all black. What do you think happened there?\""
	if not flag("kg_boot"):
		return "Flick: \"Did you see that? The man in the barracks only has one boot!\""
	match int(flags.get("kg_watch", 0)):
		0:
			return "Flick: \"Shh! Can you hear somebody whistling?\""
		1:
			return "Flick: \"There are birds flying around up there. Do you think somebody feeds them?\""
		2:
			return "Flick: \"Brr! It's so cold by the graveyard.\""
		3:
			return "Flick: \"That gate is enormous! Imagine having to guard it all by yourself.\""
	if not flag("keep_done"):
		return "Flick: \"All the guards have gone home. It's so quiet now.\""
	if flag("game_done"):
		return "Flick: \"Everything is all right now! But there are still some places on the map that we haven't seen.\""
	if flag("understair_done") and area == "village":
		return "Flick: \"Our tree has split open, Ember. I'm scared.\""
	if flag("understair_done"):
		return "Flick: \"All of those roots lead to our home. I don't like that.\""
	if flag("understair_open"):
		return "Flick: \"It's so dark down those stairs. But I'll be right here in your hair.\""
	if flag("aerie_done"):
		return "Flick: \"Did you hear that? Something is knocking, right under our feet!\"" if area == "town" else "Flick: \"I keep hearing a bell. It must be a really big one.\""
	if not flag("cn_mouth"):
		return "Flick: \"Whoa, that wind! Wait, it stopped. No, there it is again.\"" if area == "canyon" else "Flick: \"Listen to that wind! It's coming from somewhere up in the mountains.\""
	if not flag("cn_met"):
		return "Flick: \"Somebody is flying kites up on that ledge!\""
	if not flag("cn_reed"):
		return "Flick: \"The wind comes out of all those holes in the rock. It sounds like somebody blowing on a bottle!\""
	if not flag("cn_crown"):
		return "Flick: \"The wind sounds different now. Did you hear it change?\""
	if not flag("cn_door"):
		return "Flick: \"It's gone so quiet in here. Where did all that wind go?\""
	return "Flick: \"The big stone feathers are open! I'm a little bit nervous. Are you?\""


## What she is wondering about, told as she comes out of doors with one of the later dungeons behind her.
func late_goal() -> String:
	if flag("understair_done"):
		if flag("game_done"):
			return ""
		return "See what has happened to the Roost" if area == "village" else "Go home to Hearthvale"
	if flag("understair_open"):
		return "See what's down the stairs in Sunreach"
	if flag("aerie_done"):
		return "Find out where that bell is ringing" if not flag("seen_sunreach") else "Listen to the bell in Sunreach"
	if area != "field":
		return ""
	if flag("keep_done"):
		return "Find out where the wind comes from" if not flag("cn_mouth") else ""
	if flag("heartwood_done"):
		return "Find out what happened to the burnt castle"
	if has_item("ashform") and not flag("burnt_nestwood_gate"):
		return "See what lives in the big trees"
	return ""


func set_objective(t: String) -> void:
	if t != objective:
		objective = t
		text_changed.emit()


func save_game() -> void:
	# test runs must never touch the real save
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if (args.has("play") or args.has("world")) and save_path == SAVE_PATH:
		return
	if save_path == "":
		return
	# written beside the old one and only then put in its place: if the computer goes off in the middle, one
	# whole save is still there. The one before is kept too, as <name>.bak.
	var fresh: String = save_path + ".new"
	var f := FileAccess.open(fresh, FileAccess.WRITE)
	if f == null:
		push_warning("The game could not be saved: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify({"version": SAVE_VERSION, "sunstones": sunstones, "shards": shards, "max_hearts": max_hearts, "items": items, "flags": flags, "objective": objective, "area": area, "dungeon": dungeon, "time": time_of_day}))
	f.close()
	if _read_file(fresh).is_empty():
		return                              # (a full disk: leave the old save alone)
	if not _read_file(save_path).is_empty():
		DirAccess.rename_absolute(save_path, save_path + ".bak")
	DirAccess.rename_absolute(fresh, save_path)


## A save file as it stands, or {} if it is missing or not whole.
func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()                  # (parse_string would shout about a broken file; it is not an error here)
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data


## The save, or the one before it if that one is broken or gone; {} if there is no journey at all.
func _read_save() -> Dictionary:
	if save_path == "":
		return {}
	var data: Dictionary = _read_file(save_path)
	return data if not data.is_empty() else _read_file(save_path + ".bak")


func has_save() -> bool:
	return not _read_save().is_empty()


## One flag out of the save, without loading it.
func saved_flag(id: String) -> bool:
	var got: Variant = _read_save().get("flags", {})
	return got is Dictionary and bool((got as Dictionary).get(id, false))


## The number of the save on disk (0: there is none).
func saved_version() -> int:
	var data: Dictionary = _read_save()
	return 0 if data.is_empty() else _whole_number(data.get("version", 1), 1, 1, 9999)


## A number out of a save file, whatever was written there.
func _whole_number(v: Variant, otherwise: int, low: int, high: int) -> int:
	if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
		return otherwise
	var f: float = float(v)
	return otherwise if is_nan(f) else int(clampf(f, low, high))


## Makes a save of any age, or one somebody has been at, into one this game can go on from: every part of the kind
## it should be, every place one that exists. Nothing she holds or has done is thrown away.
func _mend_save(data: Dictionary) -> Dictionary:
	var out: Dictionary = data.duplicate()
	var got_items: Variant = data.get("items")
	var got_flags: Variant = data.get("flags")
	var its: Dictionary = (got_items as Dictionary).duplicate() if got_items is Dictionary else {}
	var fl: Dictionary = (got_flags as Dictionary).duplicate() if got_flags is Dictionary else {}
	for k: Variant in fl.keys():
		# a dungeon's record is a list of what is done there; anything else under that name is no record
		if str(k).begins_with("dng_") and not fl[k] is Dictionary:
			fl.erase(k)
	out["items"] = its
	out["flags"] = fl
	var where: String = str(data.get("area", "village")) if data.get("area") is String else "village"
	if where == "meadow":
		where = "hollow"                # (Northvale's first name)
	out["area"] = where if where in SAVE_AREAS else "village"
	var inside: String = str(data.get("dungeon", "")) if data.get("dungeon") is String else ""
	out["dungeon"] = inside if inside in SAVE_DUNGEONS else ""
	out["sunstones"] = _whole_number(data.get("sunstones"), 0, 0, 9999)
	out["shards"] = _whole_number(data.get("shards"), 0, 0, 400)
	# four shards make a heart: a save can never hold fewer hearts than its shards have made
	out["max_hearts"] = clampi(maxi(_whole_number(data.get("max_hearts"), 3, 3, 30), 3 + int(out["shards"]) / 4), 3, 30)
	out["objective"] = str(data.get("objective", "")) if data.get("objective") is String else ""
	var hour: Variant = data.get("time", 9.5)
	out["time"] = fposmod(float(hour), 24.0) if (typeof(hour) == TYPE_FLOAT or typeof(hour) == TYPE_INT) and not is_nan(float(hour)) and absf(float(hour)) < 1.0e6 else 9.5
	out["version"] = SAVE_VERSION
	return out


func load_game() -> bool:
	var data: Dictionary = _read_save()
	if data.is_empty():
		return false
	data = _mend_save(data)
	sunstones = int(data["sunstones"])
	shards = int(data["shards"])
	max_hearts = int(data["max_hearts"])
	hearts = max_hearts
	chips = 0
	items = data["items"]
	flags = data["flags"]
	objective = str(data["objective"])
	area = str(data["area"])
	dungeon = str(data["dungeon"])
	keys = 0
	boss_key = false
	time_of_day = float(data["time"])
	_was_night = is_night()
	_queue.clear()
	message_text = ""
	changed.emit()
	return true


func new_game() -> void:
	sunstones = 0
	shards = 0
	_queue.clear()
	message_text = ""
	max_hearts = 3
	hearts = 3
	chips = 0
	items = {}
	flags = {}          # (this is also where every dungeon's kept progress lives: flags["dng_<name>"])
	keys = 0
	boss_key = false
	objective = ""
	area = "village"
	dungeon = ""
	time_of_day = 9.5
	_was_night = false
	banner = ""
	toast_text = ""
	changed.emit()


# ---------------------------------------------------------------- clock, quests, places

func is_night() -> bool:
	return time_of_day >= 20.0 or time_of_day < 5.0


## 1 in full day, 0 in full night, easing through dawn (5-7) and dusk (18.5-20.5).
func daylight() -> float:
	return smoothstep(5.0, 7.0, time_of_day) * (1.0 - smoothstep(18.5, 20.5, time_of_day))


## Moves the clock on. Called by main while Ember is under the open sky.
func advance_time(delta: float) -> void:
	time_of_day = fposmod(time_of_day + delta * time_scale * 24.0 / DAY_SECONDS, 24.0)
	check_night()


## Emits night_changed if dusk or dawn has just passed (also after the clock is set by hand).
func check_night() -> void:
	var n: bool = is_night()
	if n != _was_night:
		_was_night = n
		night_changed.emit(n)


func set_time(hours: float) -> void:
	time_of_day = fposmod(hours, 24.0)
	check_night()


## Calls a method on the sound autoload if it exists (keeps callers safe while sounds are optional).
func sfx(method: String, args: Array = []) -> Variant:
	if Sfx.has_method(method):
		return Sfx.callv(method, args)
	return null


func quest(id: String) -> int:
	return int(flags.get("q_" + id, 0))


func set_quest(id: String, state: int) -> void:
	if quest(id) == state:
		return
	flags["q_" + id] = state
	if state == 1:
		toast("New errand: " + str(QUESTS[id]["title"]))
	elif state == 2:
		toast("Errand done: " + str(QUESTS[id]["title"]))
		Sfx.play("quest", -8.0)
	quest_changed.emit(id)
	changed.emit()


## A foe has been put out. Counts toward the cinderling bounty while that notice is taken.
func note_kill(kind: String) -> void:
	if kind == "cinderling" and quest("cull") == 1:
		flags["cull_kills"] = int(flags.get("cull_kills", 0)) + 1
		var n: int = int(flags["cull_kills"])
		toast("Cinderlings: %d of 5" % mini(n, 5) + ("  - claim the bounty in Sunreach" if n >= 5 else ""))


func flag(id: String) -> bool:
	return bool(flags.get(id, false))


## A small notice at the top of the screen that fades by itself (place names, errands).
func toast(t: String) -> void:
	toast_text = t
	toast_serial += 1
	text_changed.emit()


func set_banner(t: String) -> void:
	if t != banner:
		banner = t
		text_changed.emit()


## Marks a place as seen (it appears on the map) and names it on screen the first time.
func discover(id: String) -> void:
	if flags.get("seen_" + id, false):
		return
	flags["seen_" + id] = true
	if PLACES.has(id):
		toast(str(PLACES[id]["title"]))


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
