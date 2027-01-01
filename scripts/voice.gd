extends Node
## Autoload: says out loud what the text box shows. Every page has (or has not) a recording, res://voice/<id>.ogg, where
## the id is made from the page's own words - so a page whose text is changed simply falls silent until tools/voice makes
## a new one, and nothing else in the game has to know about voices.
##
## It watches GameState.message_text and the shopkeeper's words. The opening's cards and the ending call say() themselves.
## A page that is turned, closed, or left behind by the pause menu or the title stops at once. Recordings are loaded when
## they are wanted, in the background. A popup for something picked up (GameState.found) is never said. "-- voicelog" writes every page shown without one to user://voice_missing.txt.

const DIR := "res://voice/"
const BUS := &"Voice"
const MUSIC_BUS := &"Music"
const DUCK_DB := -7.0            # the music, while somebody is speaking
const WAIT := 0.12               # a page flicked past makes no sound at all...
const WAIT_FLICK := 0.34         # ...and Flick cheeps first

static var _spaces: RegEx
var player: AudioStreamPlayer
var saying := ""                 # the id of the page being said, or about to be ("" = silence)
var missing: Dictionary = {}     # text -> true: pages shown that had no recording (kept under "voicelog")
var shop_menu: Node              # the ShopMenu that is open: it says so itself (this file may not name it: GameState._hint_of)
var _page := ""                  # the text on screen
var _from_page := false          # what is being said is that page (and not a card or the ending)
var _loading := ""
var _wait := 0.0
var _duck: AudioEffectAmplify
var _log := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100         # after whoever turns the page this frame
	_log = OS.get_cmdline_user_args().has("voicelog")
	Settings.apply_audio()         # (makes the buses, if nothing has yet)
	player = AudioStreamPlayer.new()
	player.bus = BUS
	add_child(player)
	var b: int = AudioServer.get_bus_index(MUSIC_BUS)
	if b >= 0:
		_duck = AudioEffectAmplify.new()
		AudioServer.add_bus_effect(b, _duck)


## The name of a page's recording: from its words alone; how the lines are broken makes no difference.
static func page_id(text: String) -> String:
	if _spaces == null:
		_spaces = RegEx.create_from_string("\\s+")
	return _spaces.sub(text, " ", true).strip_edges().md5_text().left(12)


static func path_of(text: String) -> String:
	return DIR + page_id(text) + ".ogg"


func has_page(text: String) -> bool:
	return ResourceLoader.exists(path_of(text))


func speaking() -> bool:
	return player.playing


## Says a text there and then (cards, the ending). Returns how long it takes in seconds, 0 if it stays unsaid.
func say(text: String) -> float:
	stop()
	if not _wanted(text):
		return 0.0
	var s: AudioStream = load(path_of(text)) as AudioStream
	if s == null:
		return 0.0
	saying = page_id(text)
	player.stream = s
	player.play()
	return s.get_length()


func stop() -> void:
	player.stop()
	player.stream = null
	saying = ""
	_loading = ""              # (a file still on its way is let go of when it arrives)


func _wanted(text: String) -> bool:
	if text.strip_edges() == "":
		return false
	if not has_page(text):
		if _log and not missing.has(text):
			missing[text] = true
			_write_missing(text)
		return false
	return Settings.voices and Settings.voice > 0.0


func _write_missing(text: String) -> void:
	var p := "user://voice_missing.txt"
	var f: FileAccess = FileAccess.open(p, FileAccess.READ_WRITE if FileAccess.file_exists(p) else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line(JSON.stringify(text))


func _process(delta: float) -> void:
	var shop: bool = shop_menu != null and is_instance_valid(shop_menu)
	var text: String = str(shop_menu.get("said")) if shop else GameState.message_text
	if text != _page:
		_page = text
		if text != "" or _from_page:
			stop()
		_from_page = false
		var hush: bool = GameState.is_silent(text) or shop and not text.contains("\"")      # (in a shop only the shopkeeper talks)
		if not hush and _wanted(text):
			_loading = path_of(text)
			saying = page_id(text)
			_from_page = true
			_wait = WAIT_FLICK if text.begins_with("Flick") else WAIT
			ResourceLoader.load_threaded_request(_loading)
	if saying != "" and (get_tree().paused and not shop or not Settings.voices):
		stop()
	if _loading != "":
		_wait -= delta
		if _wait <= 0.0:
			var st: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(_loading)
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				player.stream = ResourceLoader.load_threaded_get(_loading) as AudioStream
				_loading = ""
				if player.stream != null:
					player.play()
			elif st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				stop()
	elif saying != "" and not player.playing:
		saying = ""                # said
	if _duck != null:
		_duck.volume_db = move_toward(_duck.volume_db, DUCK_DB if player.playing else 0.0, delta * (30.0 if player.playing else 10.0))

