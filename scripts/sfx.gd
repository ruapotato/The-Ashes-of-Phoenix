extends Node
## Autoload: every sound is synthesised here from sine waves and noise - no audio files.
## Sfx.play("block") etc. Tweak the recipes in _build().
## Also: footsteps (automatic, by surface), looping ambient beds (set_bed) and generated music
## (set_music; themes are sequenced in scripts/gen/music.gd). Press M to mute the music.

const RATE := 22050
const OFF_DB := -60.0
const MUSIC_DB := -16.0
const STEP_METRES := 1.9

var long_ready := false          # true once the worker thread has rendered music and beds
var long_render_seconds := 0.0
var current_music := ""
var music_muted := false

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()
var _thread: Thread
var _abort := false
var _long: Dictionary = {}       # "music_<theme>" / "bed_<name>" -> AudioStreamWAV
var _beds: Dictionary = {}       # name -> [AudioStreamPlayer, target dB, current dB]
var _file: Dictionary = {}       # theme -> recorded track from assets/music (takes the place of the generated one)
var _music: Array[AudioStreamPlayer] = []
var _music_db: Array[float] = [OFF_DB, OFF_DB]
var _music_on := 0               # which of the two music players carries the current theme
var _step_dist := 0.0
var _step_last := Vector3.ZERO
var _step_have := false


## Recorded themes (by the game's author, from The Legend of Tux and Rhabdos; see assets/music/README.md).
const FILE_THEMES: Array[String] = ["village", "northvale", "field", "town", "night", "sanctum", "shrine", "forge", "combat", "boss",
	"title", "nestwood", "heartwood", "grounds", "keep", "canyon", "aerie", "pyre", "mine", "shore", "understair", "thehollow", "last"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 5
	Settings.apply_audio()     # (the buses the ones below send to)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = &"Sfx"          # sounds and music each have a bus, so Options can turn them down (see Settings)
		add_child(p)
		_players.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = channel("music%d" % i, &"Music")
		add_child(m)
		_music.append(m)
	for th: String in FILE_THEMES:
		var path: String = "res://assets/music/%s.ogg" % th
		if ResourceLoader.exists(path):
			var st: AudioStreamOggVorbis = load(path) as AudioStreamOggVorbis
			if st:
				st.loop = true
				_file[th] = st
	for b: String in Music.BEDS:
		var bp := AudioStreamPlayer.new()
		bp.bus = channel("bed_" + b, &"Sfx")
		add_child(bp)
		_beds[b] = [bp, OFF_DB, OFF_DB]
	_build()
	_build_more()
	_thread = Thread.new()
	_thread.start(_render_long)


func _exit_tree() -> void:
	_abort = true
	if _thread and _thread.is_started():
		_thread.wait_to_finish()


## A bus of its own for something that fades while it plays. NEVER change the volume_db of a player that is playing:
## the engine then frees the old volumes while its mixing thread may still be reading them, and now and then that
## closes the game (found 2026-12-26, tools/test_sound.gd). A bus's volume is one number and safe to change.
static func channel(called: String, into: StringName) -> StringName:
	var bus := StringName("ch_" + called)
	if AudioServer.get_bus_index(bus) < 0:
		AudioServer.add_bus()
		var i: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus)
		AudioServer.set_bus_send(i, into)
		AudioServer.set_bus_volume_db(i, OFF_DB)
	return bus


static func fade_to(bus: StringName, db: float) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	if i >= 0 and AudioServer.get_bus_volume_db(i) != db:
		AudioServer.set_bus_volume_db(i, db)


func play(sound: String, volume_db: float = -6.0, pitch: float = 1.0) -> void:
	if not _streams.has(sound):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stop()                   # (before its volume is touched: see channel)
	p.stream = _streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


# ---------------------------------------------------------------- music and ambience

## Worker thread: renders every theme and bed, then hands them to the main thread.
func _render_long() -> void:
	var t0: int = Time.get_ticks_msec()
	var out: Dictionary = {}
	for b: String in Music.BEDS:
		if _abort:
			return
		out["bed_" + b] = Music.bed(b)
	for th: String in Music.THEMES:
		if _abort:
			return
		if _file.has(th):
			continue
		out["music_" + th] = Music.render(th)
	_long_done.call_deferred(out, (Time.get_ticks_msec() - t0) / 1000.0)


func _long_done(out: Dictionary, seconds: float) -> void:
	_long = out
	long_render_seconds = seconds
	long_ready = true
	for b: String in _beds:
		var e: Array = _beds[b]
		(e[0] as AudioStreamPlayer).stream = _long["bed_" + b]
	if current_music != "" and not _file.has(current_music):
		_start_music(current_music)


## Crossfades to a theme: "village", "field", "town", "night", or "" for silence.
func set_music(theme: String) -> void:
	if theme != "" and not Music.THEMES.has(theme) and not _file.has(theme):
		theme = ""
	if theme == current_music:
		return
	current_music = theme
	if long_ready or _file.has(theme):
		_start_music(theme)


func _start_music(theme: String) -> void:
	if theme == "" or music_muted:
		return     # both players simply fade out in _process
	_music_on = 1 - _music_on
	var p: AudioStreamPlayer = _music[_music_on]
	p.stream = _file[theme] if _file.has(theme) else _long["music_" + theme]
	_music_db[_music_on] = OFF_DB
	fade_to(p.bus, OFF_DB)
	p.play()


func music_playing() -> bool:
	return (long_ready or _file.has(current_music)) and current_music != "" and not music_muted and _music[_music_on].playing


func toggle_music() -> void:
	music_muted = not music_muted
	GameState.toast("Music off  ({mute_music})" if music_muted else "Music on")
	if not music_muted and (long_ready or _file.has(current_music)) and current_music != "":
		_start_music(current_music)


## Sets one ambient bed's loudness ("wind", "water", "birds", "crickets", "rain", "town").
## <= -60 dB turns it off. Volumes glide rather than jump.
func set_bed(bed: String, volume_db: float) -> void:
	if _beds.has(bed):
		var e: Array = _beds[bed]
		e[1] = maxf(volume_db, OFF_DB)


func bed_playing(bed: String) -> bool:
	if not _beds.has(bed):
		return false
	var e: Array = _beds[bed]
	return (e[0] as AudioStreamPlayer).playing


## Music plus the whole set of beds in one call; beds not named are turned off.
func set_scene(music: String, beds: Dictionary = {}) -> void:
	set_music(music)
	for b: String in _beds:
		set_bed(b, float(beds.get(b, OFF_DB)))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mute_music") and not event.is_echo():
		toggle_music()


func _process(delta: float) -> void:
	for i in 2:
		var p: AudioStreamPlayer = _music[i]
		var want: float = MUSIC_DB if (i == _music_on and current_music != "" and not music_muted) else OFF_DB
		_music_db[i] = move_toward(_music_db[i], want, 24.0 * delta)
		fade_to(p.bus, _music_db[i])
		if p.playing and want <= OFF_DB and _music_db[i] <= OFF_DB + 0.5:
			p.stop()
	if not long_ready:
		return
	for b: String in _beds:
		var e: Array = _beds[b]
		var bp: AudioStreamPlayer = e[0]
		var target: float = e[1]
		var cur: float = move_toward(float(e[2]), target, 28.0 * delta)
		e[2] = cur
		fade_to(bp.bus, cur)
		if target > OFF_DB and not bp.playing:
			bp.play(_rng.randf() * 3.0)
		elif target <= OFF_DB and cur <= OFF_DB + 0.5 and bp.playing:
			bp.stop()


# ---------------------------------------------------------------- footsteps

func _physics_process(_delta: float) -> void:
	var player: CharacterBody3D = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if player == null or get_tree().paused:
		_step_have = false
		return
	var pos: Vector3 = player.global_position
	var moved: float = Vector2(pos.x - _step_last.x, pos.z - _step_last.z).length() if _step_have else 0.0
	_step_last = pos
	_step_have = true
	var model: Node3D = player.get("model") as Node3D
	if moved > 1.0 or bool(player.get("frozen")) or (model and not model.visible) or not player.is_on_floor():
		return     # teleports, transitions, ash form and air time make no footfalls
	if Vector2(player.velocity.x, player.velocity.z).length() < 1.5:
		_step_dist = STEP_METRES * 0.6
		return
	_step_dist += moved
	if _step_dist < STEP_METRES:
		return
	_step_dist = 0.0
	var surface: String = "stone"
	var main: Node = get_tree().get_first_node_in_group("main")
	if main:
		var area: Variant = main.get("area")
		if area is Node and is_instance_valid(area) and (area as Node).has_method("surface_at"):
			surface = str((area as Node).call("surface_at", pos))
	if not _streams.has("step_" + surface):
		surface = "stone"
	play("step_" + surface, -20.0 if surface != "grass" else -18.0, _rng.randf_range(0.88, 1.14))


## Renders `seconds` of sound from fn(t) -> sample in -1..1.
func _make(sound: String, seconds: float, fn: Callable) -> void:
	var n: int = int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v: float = clampf(fn.call(float(i) / RATE), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	_streams[sound] = s


func _noise() -> float:
	return _rng.randf_range(-1.0, 1.0)


func _build() -> void:
	# sword: a short rising whoosh of filtered noise
	var lp := [0.0]
	_make("swing", 0.20, func(t: float) -> float:
		var k: float = lerpf(0.08, 0.5, t / 0.20)
		lp[0] = lerpf(lp[0], _noise(), k)
		return lp[0] * sin(PI * t / 0.20) * 0.9)
	# blade landing: thump plus crackle
	_make("hit", 0.14, func(t: float) -> float:
		return (sin(TAU * 150.0 * t * (1.0 - t * 2.0)) * 0.8 + _noise() * 0.5) * exp(-t * 28.0))
	# shield: a knock on something solid first, and only then the rim ringing, short and low
	_make("block", 0.34, func(t: float) -> float:
		var knock: float = sin(TAU * (185.0 - 190.0 * t) * t) * exp(-t * 30.0) * 0.85 + _noise() * exp(-t * 150.0) * 0.55
		var ring: float = 0.0
		var k := 0
		for f: float in [523.0, 1187.0, 1811.0, 2630.0]:
			ring += sin(TAU * f * t) * [0.30, 0.22, 0.13, 0.07][k] * exp(-t * (13.0 + k * 7.0))
			k += 1
		return knock + ring * smoothstep(0.0, 0.004, t))
	# steel on stone: a hard bright tick, and the blade ringing after it
	_make("clang", 0.75, func(t: float) -> float:
		var tick: float = _noise() * exp(-t * 260.0) * 0.8
		var ring: float = 0.0
		var k := 0
		for f: float in [1570.0, 2447.0, 3718.0, 4980.0, 6320.0]:
			ring += sin(TAU * f * t + sin(TAU * 9.0 * t) * 0.25) * [0.30, 0.34, 0.24, 0.14, 0.08][k] * exp(-t * (5.5 + k * 3.2))
			k += 1
		return tick + ring * 0.8)
	# steel into wood: short, dull, and it stays where it is
	_make("thock", 0.20, func(t: float) -> float:
		return sin(TAU * (240.0 - 420.0 * t) * t) * exp(-t * 34.0) * 0.8 + sin(TAU * 610.0 * t) * exp(-t * 60.0) * 0.25 + _noise() * exp(-t * 120.0) * 0.4)
	# steel on iron: a clear ring, lower and longer than on stone, the partials of a struck bar
	_make("ting", 0.95, func(t: float) -> float:
		var tick: float = _noise() * exp(-t * 400.0) * 0.5
		var ring: float = 0.0
		var k := 0
		for f: float in [980.0, 2702.0, 5296.0, 1313.0]:
			ring += sin(TAU * f * t) * [0.42, 0.26, 0.10, 0.16][k] * exp(-t * [3.6, 6.5, 11.0, 5.0][k])
			k += 1
		return tick + ring * 0.85 * smoothstep(0.0, 0.002, t))
	# steel into earth: a low soft thud and a spill of grit
	var lpe := [0.0]
	_make("thud", 0.22, func(t: float) -> float:
		lpe[0] = lerpf(lpe[0], _noise(), 0.10)
		return (sin(TAU * (110.0 - 90.0 * t) * t) * 0.75 * exp(-t * 26.0) + lpe[0] * 1.5 * exp(-t * 18.0)) * minf(t * 500.0, 1.0))
	# steel into cloth: a muffled flump, the air going out of it
	var lpc := [0.0]
	_make("flump", 0.20, func(t: float) -> float:
		lpc[0] = lerpf(lpc[0], _noise(), 0.07)
		return (lpc[0] * 2.2 * sin(PI * minf(t / 0.20, 1.0)) * exp(-t * 12.0) + sin(TAU * 140.0 * t) * 0.25 * exp(-t * 30.0)) * minf(t * 300.0, 1.0))
	# sunstone: two bright rising notes
	_make("pickup", 0.28, func(t: float) -> float:
		var f: float = 1320.0 if t < 0.08 else 1760.0
		var local: float = t if t < 0.08 else t - 0.08
		return (sin(TAU * f * t) + sin(TAU * f * 2.0 * t) * 0.3) * exp(-local * 14.0) * 0.6)
	# taking damage: a body blow, soft and low, with the breath going out of her after it
	var lph := [0.0]
	_make("hurt", 0.34, func(t: float) -> float:
		lph[0] = lerpf(lph[0], _noise(), 0.16)
		var thud: float = sin(TAU * (125.0 - 120.0 * t) * t) * exp(-t * 17.0)
		var gasp: float = lph[0] * 1.7 * smoothstep(0.03, 0.08, t) * exp(-t * 13.0)
		var cry: float = sin(TAU * (610.0 - 780.0 * t) * t) * 0.24 * smoothstep(0.01, 0.04, t) * exp(-t * 14.0)
		return thud + gasp + cry)
	# new item: a rising four-note flourish
	_make("item", 1.1, func(t: float) -> float:
		var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
		var i: int = mini(int(t / 0.14), 3)
		var local: float = t - i * 0.14
		var f: float = notes[i]
		return (sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.0 * t) * 0.25 + sin(TAU * f * 3.0 * t) * 0.1) * exp(-local * (3.0 if i == 3 else 9.0)) * 0.7)
	# a riddle answered, somewhere a way opens: a quick glassy run upward that settles on a ringing chord
	_make("unlock", 1.7, func(t: float) -> float:
		var notes: Array[float] = [587.33, 739.99, 880.0, 1174.66, 1318.51, 1479.98]
		var step := 0.085
		var v: float = 0.0
		for i in notes.size():
			var local: float = t - i * step
			if local < 0.0:
				break
			var f: float = notes[i]
			var last: bool = i == notes.size() - 1
			var tone: float = sin(TAU * f * local) * 0.55 + sin(TAU * f * 2.0 * local) * 0.18 + sin(TAU * f * 3.01 * local) * 0.07
			v += tone * exp(-local * (2.6 if last else 11.0)) * minf(local * 250.0, 1.0)
		# under the last note, the chord it belongs to, swelling softly and dying away
		var held: float = t - (notes.size() - 1) * step
		if held > 0.0:
			for f2: float in [587.33, 880.0, 1174.66]:
				v += sin(TAU * f2 * held) * 0.12 * minf(held * 8.0, 1.0) * exp(-held * 2.2)
		return v * 0.55 * smoothstep(1.7, 1.45, t))
	# door / stone grinding
	var lp2 := [0.0]
	_make("stone", 0.9, func(t: float) -> float:
		lp2[0] = lerpf(lp2[0], _noise(), 0.05)
		return lp2[0] * 2.2 * sin(PI * t / 0.9) * (0.7 + 0.3 * sin(TAU * 23.0 * t)))
	# flare: a rushing bloom of fire
	var lp4 := [0.0]
	_make("flare", 0.9, func(t: float) -> float:
		lp4[0] = lerpf(lp4[0], _noise(), lerpf(0.5, 0.06, t / 0.9))
		return (lp4[0] * 1.6 + sin(TAU * lerpf(220.0, 70.0, t / 0.9) * t) * 0.35) * exp(-t * 3.2) * smoothstep(0.0, 0.03, t))
	# Flick: three quick rising cheeps
	_make("chirp", 0.34, func(t: float) -> float:
		var i: int = mini(int(t / 0.11), 2)
		var local: float = t - i * 0.11
		var f: float = [2100.0, 2600.0, 3200.0][i] + local * 4000.0
		return sin(TAU * f * local) * exp(-local * 26.0) * 0.5)
	# brazier catching
	var lp3 := [0.0]
	_make("flame", 0.5, func(t: float) -> float:
		lp3[0] = lerpf(lp3[0], _noise(), 0.18)
		return lp3[0] * 1.4 * exp(-t * 5.0) * smoothstep(0.0, 0.04, t))


## Sounds of the living world: errands, birds, water, the town bell, footsteps.
func _build_more() -> void:
	# errand done: three soft rising notes
	_make("quest", 0.75, func(t: float) -> float:
		var notes: Array[float] = [659.25, 783.99, 1046.5]
		var i: int = mini(int(t / 0.13), 2)
		var local: float = t - i * 0.13
		var f: float = notes[i]
		return (sin(TAU * f * t) * 0.5 + sin(TAU * f * 2.0 * t) * 0.12) * exp(-local * (4.0 if i == 2 else 10.0)) * minf(local * 200.0, 1.0) * 0.6)
	# true phoenix: an indignant squawk
	_make("cluck", 0.24, func(t: float) -> float:
		var u: float = t / 0.24
		var f: float = lerpf(700.0, 1250.0, sin(PI * minf(u * 1.6, 1.0))) - u * 250.0
		var buzz: float = fposmod(f * t, 1.0) * 2.0 - 1.0
		return (buzz * 0.45 + sin(TAU * f * t) * 0.4 + _noise() * 0.08) * (0.65 + 0.35 * sin(TAU * 55.0 * t)) * sin(PI * pow(u, 0.6)) * 0.6)
	var lp5 := [0.0]
	_make("splash", 0.55, func(t: float) -> float:
		lp5[0] = lerpf(lp5[0], _noise(), lerpf(0.12, 0.45, minf(t / 0.2, 1.0)))
		return (lp5[0] * 1.3 * exp(-t * 7.0) + sin(TAU * lerpf(220.0, 90.0, t / 0.55) * t) * 0.4 * exp(-t * 14.0)) * minf(t * 150.0, 1.0))
	# glide ring: a bright chime
	_make("ring", 0.6, func(t: float) -> float:
		return (sin(TAU * 1568.0 * t) * 0.45 + sin(TAU * 2349.3 * t) * 0.3 * exp(-t * 4.0) + sin(TAU * 3136.0 * t) * 0.18 * exp(-t * 8.0)) * exp(-t * 6.5) * minf(t * 300.0, 1.0))
	# the town bell
	_make("bell", 1.6, func(t: float) -> float:
		var v: float = 0.0
		var k: int = 0
		for part: float in [0.5, 1.0, 1.19, 1.5, 2.0, 2.51]:
			v += sin(TAU * 196.0 * part * t) * [0.5, 1.0, 0.55, 0.35, 0.45, 0.2][k] * exp(-t * (1.6 + k * 0.9))
			k += 1
		return v * 0.3 * minf(t * 400.0, 1.0) * smoothstep(1.6, 1.3, t))
	# fishing: the bobber goes under
	_make("bite", 0.26, func(t: float) -> float:
		var plop: float = sin(TAU * lerpf(520.0, 190.0, minf(t / 0.1, 1.0)) * t) * exp(-t * 26.0)
		var blip: float = sin(TAU * 1180.0 * t) * exp(-maxf(t - 0.11, 0.0) * 30.0) * (1.0 if t >= 0.11 else 0.0)
		return plop * 0.6 + blip * 0.35)
	var lp6 := [0.0]
	_make("wisp", 0.8, func(t: float) -> float:
		var u: float = t / 0.8
		lp6[0] = lerpf(lp6[0], _noise(), 0.05 + 0.2 * sin(PI * u))
		var tone: float = sin(TAU * lerpf(310.0, 520.0, u) * t + sin(TAU * 7.0 * t) * 1.5)
		return (lp6[0] * 0.9 + tone * 0.22) * sin(PI * u) * sin(PI * u))
	_make("pop", 0.11, func(t: float) -> float:
		return (sin(TAU * lerpf(950.0, 300.0, t / 0.11) * t) * 0.7 + _noise() * 0.25 * exp(-t * 120.0)) * exp(-t * 38.0))
	# crockery: a dull crack, then the pieces ringing as they land
	_make("shatter", 0.42, func(t: float) -> float:
		var v: float = _noise() * 0.9 * exp(-t * 34.0) + sin(TAU * 210.0 * t) * 0.5 * exp(-t * 40.0)
		for k in 5:
			var t0: float = 0.03 + k * 0.055 + sin(k * 7.3) * 0.02
			if t > t0:
				v += sin(TAU * (1900.0 + k * 430.0 + sin(k * 3.1) * 300.0) * (t - t0)) * 0.22 * exp(-(t - t0) * 60.0)
		return v * minf(t * 600.0, 1.0))
	# a blade into wood: a knock with a bark to it
	_make("chop", 0.20, func(t: float) -> float:
		return (sin(TAU * (240.0 - 260.0 * t) * t) * 0.75 * exp(-t * 30.0) + sin(TAU * 610.0 * t) * 0.30 * exp(-t * 55.0) + _noise() * 0.55 * exp(-t * 90.0)) * minf(t * 900.0, 1.0))
	# a trunk giving way: fibres going one after another, faster and faster
	var lc := [0.0]
	_make("creak", 1.25, func(t: float) -> float:
		var u: float = t / 1.25
		var ph: float = 16.0 * t + 26.0 * t * t
		var tick: float = exp(-fposmod(ph, 1.0) * 9.0)
		lc[0] = lerpf(lc[0], _noise(), 0.35)
		return (lc[0] * 0.8 + sin(TAU * (190.0 + 130.0 * u) * t) * 0.5) * tick * lerpf(0.35, 0.9, u) * smoothstep(1.0, 0.9, u))
	# and the ground taking the weight of it
	var lth := [0.0]
	_make("thump", 0.7, func(t: float) -> float:
		lth[0] = lerpf(lth[0], _noise(), 0.10)
		return (sin(TAU * (78.0 - 40.0 * t) * t) * 1.0 * exp(-t * 9.0) + lth[0] * 1.6 * exp(-t * 7.0)) * minf(t * 300.0, 1.0))
	# leaves: a soft dry rustle
	var lr := [0.0]
	_make("rustle", 0.26, func(t: float) -> float:
		lr[0] = lerpf(lr[0], _noise(), 0.45)
		return (_noise() - lr[0]) * 0.55 * sin(PI * minf(t / 0.26, 1.0)) * exp(-t * 9.0))
	var lg := [0.0]
	_make("step_grass", 0.10, func(t: float) -> float:
		lg[0] = lerpf(lg[0], _noise(), 0.28)
		return lg[0] * 0.9 * exp(-t * 42.0) * minf(t * 250.0, 1.0))
	var ld := [0.0]
	_make("step_dirt", 0.09, func(t: float) -> float:
		ld[0] = lerpf(ld[0], _noise(), 0.12)
		return (ld[0] * 1.3 + sin(TAU * 95.0 * t) * 0.35) * exp(-t * 48.0) * minf(t * 250.0, 1.0))
	_make("step_stone", 0.07, func(t: float) -> float:
		return (_noise() * 0.35 * exp(-t * 110.0) + sin(TAU * 330.0 * t) * 0.4 * exp(-t * 70.0)) * minf(t * 400.0, 1.0))
	_make("step_wood", 0.11, func(t: float) -> float:
		return (sin(TAU * 185.0 * t) * 0.6 * exp(-t * 40.0) + sin(TAU * 415.0 * t) * 0.28 * exp(-t * 65.0) + _noise() * 0.15 * exp(-t * 150.0)) * minf(t * 400.0, 1.0))
