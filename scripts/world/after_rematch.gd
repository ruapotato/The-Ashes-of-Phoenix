class_name Rematch
extends Node
## Fighting the eight bosses again, from the Ring under the Roost (AfterHall). What happens in here is a memory: the whole
## of GameState is put away first and put back afterwards, nothing is saved in between, and only her best time is kept.
##     Rematch.begin(main, ["shrine"])          one of them          Rematch.begin(main, Medal.ORDER)      all eight in a row
## Main asks three things of it: allows() before going anywhere, place() for where she stands, and died() when she rises.
## However it ends - won, lost, given up, walked out of, or the game sent back to the title - the journey is as it was
## (_exit_tree sees to the last). A game that is switched off in the middle has not written anything: there is no save path.

signal over(result: String)

const HOME := "afterhall"
## [flag its fall sets, where she stands, which way she looks, what has been done in there by then]
const FIGHTS := {
	"sanctum": ["sanctum_boss", Vector3(0, 0.15, -102.4), PI, ["bd"]],
	"shrine": ["warden_down", Vector3(32, 0.15, -161.0), PI, ["bd"]],
	"forge": ["forge_boss", Vector3(0, 0.15, -61.6), PI, ["bd"]],
	"heartwood": ["heartwood_boss", Vector3(0, 18.15, -47.4), 0.0, ["plug", "nursery", "k1", "choir", "walk_door", "k2", "beetle", "egg", "tap1", "lamps", "k3", "l_choir", "l_stair", "l_sluice",
		"weigh_door", "k4", "l_years", "years", "tap2", "shelves", "k5", "l_whistle", "hollow", "tap3", "two", "loft_door", "peg", "great_door"]],
	"keep": ["keep_boss", Vector3(0, 0.15, -45.6), PI, ["wicket", "shadows", "k1", "l_kitchen", "under", "trap", "gaol", "k2", "l_drill", "quarter", "vault", "k3", "deep", "l_gallery", "solar",
		"damper", "hearth", "beacon", "k4", "l_bell", "draw", "round", "k5", "l_clock", "arms", "hour", "word", "great_door"]],
	"aerie": ["aerie_boss", Vector3(0, 36.15, -14.6), PI, ["cock", "ventgate", "footgate", "k1", "l_lungs", "wind", "k2", "kites", "k3", "l_sails", "ballast", "loftgate", "l_dry", "patches",
		"chord", "k4", "l_works", "farvents", "line", "kite", "kiteup", "hooked", "lid", "k5", "l_harp"]],
	"understair": ["understair_boss", Vector3(0, -8.85, -64.6), PI, ["sampler", "k1", "roofs", "l_well", "k2", "l_works", "k3", "l_bier", "bearers", "cradle", "quench", "flight", "narrow", "hook",
		"scales", "lamp_a", "shell", "k4", "garden_door", "lantern", "lamp_c", "chapel", "procession", "three", "lamp_b", "l_stage", "watergate", "lamp_d"]],
	"thehollow": ["hollow_king", Vector3(0, -11.8, -41.6), PI, ["ledge1", "hall_fire", "k1", "l1", "cloak", "bars", "font", "k2", "l2", "ledge2", "ledge3", "gate", "k3", "l3", "other", "glass",
		"k4", "ledge4", "l4", "stair", "kin", "m_hall", "m_shrine", "m_forge", "m_nest", "m_gate", "m_aerie", "m_stair", "great"]],
}
## What a fight won marks in the dungeon's own record: not there yet, as she comes in.
const UNDONE: Array[String] = ["f_crown", "f_warden", "king2", "king3", "king4"]
const WHO := {"sanctum": "The Sentinel", "shrine": "The Stillwater Warden", "forge": "The Last Fire", "heartwood": "The Broodless", "keep": "The Captain of the Gate",
	"aerie": "The Hush", "understair": "Wick, the candle maker", "thehollow": "The Hollow King"}
## Her hands and the machine she is playing on are not part of the journey.
const NOT_KEPT: Array[String] = ["pad_active", "pad_device", "bare", "time_scale", "toast_text", "toast_serial"]
const SAVOUR := 3.4            # seconds between the last blow and the way home

static var now: Rematch        # the one that is running, if there is one

var main: Node
var line: Array = []           # who is still to come, the present one first
var fights := 0                # how many there are in all
var step := "off"              # off, going, waiting, fight, won, leaving
var clock := 0.0               # this fight
var total := 0.0               # and those before it
var beaten: Array[String] = []
var result := ""
var again := false             # she had beaten the first of them in here before
var _kept := {}
var _curtain: ColorRect
var _wait := 0.0
var _ours := false             # it is this that is asking main to go somewhere


static func on() -> bool:
	return now != null and is_instance_valid(now) and now.step != "off"


## Her best time against `id` ("all" for the eight together) in seconds, 0 if there is none.
static func best(id: String) -> float:
	return float(GameState.flags.get("mem_" + id, 0.0))


static func told(seconds: float) -> String:
	var s: int = int(ceilf(seconds))
	return "%d:%02d" % [s / 60, s % 60]


static func begin(main_: Node, ids: Array) -> Rematch:
	if on() or ids.is_empty() or main_._busy:
		return now
	var r := Rematch.new()
	r.name = "Rematch"
	r.main = main_
	r.line = ids.duplicate()
	r.fights = ids.size()
	r.again = best(ids[0]) > 0.0
	now = r
	main_.add_child(r)
	r._start()
	return r


# ------------------------------------------------------------------ what main asks

## Whether main may go to `target`. Any way out of a memory leads back to the Ring.
static func allows(_target: String) -> bool:
	if not on() or now._ours:
		return true
	if now.step in ["waiting", "fight"]:
		now.leave("left")
	return false


## Where she stands as she arrives: before the last door, not at the first.
static func place(spawn: Array) -> Array:
	if not on() or now.step != "going" or now.line.is_empty():
		return spawn
	var f: Array = FIGHTS[now.line[0]]
	return [f[1], f[2]]


## True if she has fallen for good in here. (A slip into a pit is not the end of it: main.fell puts her back.)
static func died(ember: EmberPlayer) -> bool:
	if not on():
		return false
	if ember.dying:
		now.leave("lost")
	return ember.dying


# ------------------------------------------------------------------ keeping the journey safe

## Everything GameState knows, copied all the way down.
static func snapshot() -> Dictionary:
	var out := {}
	for p: Dictionary in GameState.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not str(p["name"]) in NOT_KEPT:
			var v: Variant = GameState.get(p["name"])
			if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY]:
				v = v.duplicate(true)
			if typeof(v) != TYPE_OBJECT and typeof(v) != TYPE_CALLABLE:
				out[p["name"]] = v
	return out


static func restore(kept: Dictionary) -> void:
	for k: String in kept:
		var v: Variant = kept[k]
		GameState.set(k, v.duplicate(true) if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY] else v)
	GameState.changed.emit()
	GameState.text_changed.emit()


func _exit_tree() -> void:
	if step != "off":              # the scene is going (Quit to title): no time to be tidy about anything else
		step = "off"
		restore(_kept)
		result = "left"
	if now == self:
		now = null


# ------------------------------------------------------------------ running it

func _ready() -> void:
	process_priority = 100         # after the dungeon has had its say
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	_curtain = ColorRect.new()
	_curtain.color = Color(1.0, 0.86, 0.62, 0.0)
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_curtain)
	TitleArt.mark_over(layer, main.hud)


func _veil(a: float, s: float) -> void:
	await create_tween().tween_property(_curtain, "color:a", a, s).finished


func _start() -> void:
	GameState.clear_all_messages()
	_kept = snapshot()
	GameState.save_path = ""       # from here on nothing can be written
	step = "going"
	await _go()


## To the next one in the line.
func _go() -> void:
	step = "going"
	var id: String = line[0]
	main.player.frozen = true
	await _veil(1.0, 0.45)
	await _empty()
	# the journey as it is, but for this: the one she is going to see has not been beaten yet
	restore(_kept)
	GameState.save_path = ""
	GameState.dungeon = id
	GameState.flags.erase(str(FIGHTS[id][0]))
	var rec: Variant = GameState.flags.get("dng_" + id)
	var there: Dictionary = rec if rec is Dictionary else {}
	for m: String in FIGHTS[id][3]:
		there[m] = true
	for m in UNDONE:
		there.erase(m)
	GameState.flags["dng_" + id] = there
	GameState.flags["hollow_leaving"] = true
	GameState.heal_full()
	main.player.breath_left = 1.0
	_ours = true
	await main.goto(id, true)
	_ours = false
	if not main.area is Dungeon:       # (nothing of the kind has ever happened)
		leave("left")
		return
	(main.area as Dungeon).checkpoint = FIGHTS[id][1]
	if "_revive" in main.area:
		main.area.set("_revive", FIGHTS[id][1])
	GameState.clear_all_messages()
	GameState.set_objective("Beat %s again" % str(WHO[id]).replace("The ", "the "))
	clock = 0.0
	step = "waiting"
	GameState.toast(str(WHO[id]) if fights == 1 else "%s  -  %d of %d" % [WHO[id], fights - line.size() + 1, fights])
	await _veil(0.0, 0.6)


## Clears the place away, so that nothing of it is left to write into what is put back.
func _empty() -> void:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg != null:
		egg.take_back()
	var who: Raised = main.player.raised
	if who != null and is_instance_valid(who):
		who.let_go()
	main.player.raised = null
	if main.area != null and is_instance_valid(main.area):
		main.area.process_mode = Node.PROCESS_MODE_DISABLED
		main.area.queue_free()
	main.area = null
	await get_tree().process_frame
	await get_tree().process_frame
	GameState.clear_all_messages()


## Is the fight on? Is it won?
func _state() -> int:
	var a: Node = main.area
	if a == null or not is_instance_valid(a) or line.is_empty():
		return 0
	var id: String = line[0]
	if GameState.flag(str(FIGHTS[id][0])):
		return 2
	match id:
		"sanctum":
			for f: Dictionary in a._fights:
				if f["id"] == "crown":
					return int(f["state"])
			return 0
		"shrine":
			return int(a._fight)
		"thehollow":
			return mini(2, int(a.king_state))
	return mini(2, int(a.boss_state))


func _physics_process(delta: float) -> void:
	match step:
		"waiting":
			if _state() == 1:
				step = "fight"
				clock = 0.0
		"fight":
			var s: int = _state()
			if s == 0:                 # she slipped out, and it has settled down again: from the beginning
				step = "waiting"
				GameState.set_banner("")
				return
			clock += delta
			if s == 2:
				_won()
				return
		"won":
			main.player._invuln = 1.0
			_wait -= delta
			if _wait <= 0.0:
				_next()


func _process(_delta: float) -> void:
	if step == "off":
		return
	# what was said the first time is not said again
	if GameState.message_text != "":
		GameState.clear_all_messages()
	if step == "fight":
		var t: String = told(total + clock)
		GameState.set_banner(t if fights == 1 else "%d of %d   %s" % [fights - line.size() + 1, fights, t])


func _won() -> void:
	step = "won"
	_wait = SAVOUR
	var id: String = line[0]
	beaten.append(id)
	total += clock
	# the best of each is kept as she goes, also in the long run
	_note(id, clock)
	GameState.set_banner("%s   %s" % [WHO[id], told(clock)])
	Sfx.play("item", -5.0)
	GameState.rumble(0.3, 0.2, 0.3)


## A time goes into the journey that was put away, not into this one.
func _note(id: String, seconds: float) -> void:
	var fl: Dictionary = _kept["flags"]
	var was: float = float(fl.get("mem_" + id, 0.0))
	if was <= 0.0 or seconds < was:
		fl["mem_" + id] = snappedf(seconds, 0.01)
		_better.append(id)


var _better: Array[String] = []


func _next() -> void:
	line.pop_front()
	if line.is_empty():
		if fights > 1:
			_note("all", total)
		leave("won")
	else:
		_go()


## From the pause menu.
static func give_up() -> void:
	if on() and now.step in ["waiting", "fight"]:
		now.leave("left")


## The end of it, however it came: back to the Ring, with everything as it was.
func leave(how: String) -> void:
	if step in ["off", "leaving"]:
		return
	step = "leaving"
	result = how
	main.player.frozen = true
	if main.area != null and is_instance_valid(main.area):
		main.area.process_mode = Node.PROCESS_MODE_DISABLED
	await _veil(1.0, 0.45)
	while main.player.dying:
		await get_tree().process_frame
	while main._busy:
		await get_tree().process_frame
	await _empty()
	restore(_kept)
	GameState.save_path = ""
	_ours = true
	await main.goto(HOME, true)
	_ours = false
	restore(_kept)                 # (the small map has been putting away its pages)
	step = "off"
	now = null
	GameState.save_game()          # her best times, and nothing else that is new
	main.player.breath_left = 1.0
	if main.area is AfterHall:
		(main.area as AfterHall).welcome(self)
	over.emit(result)
	await _veil(0.0, 0.7)
	queue_free()
