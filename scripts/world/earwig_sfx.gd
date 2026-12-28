class_name EarwigSfx
extends Node
## The earwig's voice, synthesised from sine waves and noise like everything in scripts/sfx.gd:
## skittering feet (a loop whose pitch and loudness follow her speed), chitters, the pincer snap,
## and Ember's whistle. One instance lives under the scene root; get it with EarwigSfx.of(node).

const RATE := 22050

static var _inst: EarwigSfx

var _streams: Dictionary = {}
var _fresh: Dictionary = {}          # being made, on another core
var _job := -1
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _skitter: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var played: Dictionary = {}          # sound -> times played (tests read this)


static func of(node: Node) -> EarwigSfx:
	if _inst == null or not is_instance_valid(_inst):
		_inst = EarwigSfx.new()
		_inst.name = "EarwigSfx"
		node.get_tree().root.add_child.call_deferred(_inst)
	return _inst


func _init() -> void:
	_rng.seed = 11
	for i in 5:
		var p := AudioStreamPlayer.new()
		p.bus = &"Sfx"
		add_child(p)
		_players.append(p)
	_skitter = AudioStreamPlayer.new()
	_skitter.bus = Sfx.channel("skitter", &"Sfx")      # (its own: it fades while it plays)
	add_child(_skitter)
	# (two and a half seconds of arithmetic: not while she waits to get into the field. Until it is done there is nothing to hear.)
	_job = WorkerThreadPool.add_task(func() -> void:
		_build()
		_made.call_deferred(), true, "earwig sounds")


func _made() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
	_streams = _fresh
	_skitter.stream = _streams["skitter"]


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)


func play(sound: String, volume_db: float = -6.0, pitch: float = 1.0) -> void:
	played[sound] = int(played.get(sound, 0)) + 1
	if not _streams.has(sound) or not is_inside_tree():
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stop()
	p.stream = _streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


## Feet on the ground: `cadence` in strides a second (0 = standing), `loud` 0..1.
func skitter(cadence: float, loud: float) -> void:
	if not is_inside_tree() or _skitter.stream == null:
		return
	if cadence < 0.3 or loud <= 0.01:
		if _skitter.playing:
			_skitter.stop()
		return
	# the loop holds four strides a second (eight tripod landings)
	_skitter.pitch_scale = clampf(cadence / 4.0, 0.35, 2.6)
	Sfx.fade_to(_skitter.bus, lerpf(-30.0, -11.0, clampf(loud, 0.0, 1.0)))
	if not _skitter.playing:
		_skitter.play()


func _noise() -> float:
	return _rng.randf_range(-1.0, 1.0)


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
	_fresh[sound] = s


## One dry tick of a clawed foot: a click with a tiny woody body.
func _tick(t: float, f: float) -> float:
	if t < 0.0 or t > 0.05:
		return 0.0
	return (sin(TAU * f * t) * 0.55 + _noise() * 0.6 * exp(-t * 260.0)) * exp(-t * 95.0)


func _build() -> void:
	# skittering: eight tripod landings a second, each three feet a few milliseconds apart
	_make("skitter", 1.0, func(t: float) -> float:
		var v: float = 0.0
		for k in 8:
			var t0: float = k / 8.0
			var f: float = 1250.0 if k % 2 == 0 else 1050.0
			v += _tick(t - t0, f) + _tick(t - t0 - 0.012, f * 1.18) * 0.8 + _tick(t - t0 - 0.026, f * 0.86) * 0.7
		return v * 0.7)
	var loop: AudioStreamWAV = _fresh["skitter"]
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = RATE
	_make("tick", 0.07, func(t: float) -> float:
		return (_tick(t, 1150.0) + _tick(t - 0.014, 1380.0) * 0.7) * 0.8)
	# chitter: a quick run of clicks that rises, like a question
	_make("chitter", 0.42, func(t: float) -> float:
		var v: float = 0.0
		for k in 9:
			var t0: float = 0.02 + k * 0.038 + 0.004 * sin(k * 2.1)
			var l: float = t - t0
			if l >= 0.0 and l < 0.03:
				v += sin(TAU * (1700.0 + k * 170.0) * l) * exp(-l * 150.0)
		return v * 0.6)
	# balk: the same clicks falling away - "no"
	_make("balk", 0.5, func(t: float) -> float:
		var v: float = 0.0
		for k in 7:
			var t0: float = 0.02 + k * 0.055
			var l: float = t - t0
			if l >= 0.0 and l < 0.045:
				v += (sin(TAU * (2100.0 - k * 210.0) * l) + _noise() * 0.25) * exp(-l * 95.0)
		return v * 0.6)
	# the pincers: a hard double clack over a low thunk, with a short metallic ring
	_make("snap", 0.34, func(t: float) -> float:
		var v: float = _noise() * exp(-t * 190.0) * 1.1
		var l: float = t - 0.028
		if l >= 0.0:
			v += _noise() * exp(-l * 150.0) * 0.8
		v += sin(TAU * 185.0 * t * (1.0 - t * 1.2)) * exp(-t * 26.0) * 0.8
		v += (sin(TAU * 2350.0 * t) * 0.20 + sin(TAU * 3480.0 * t) * 0.12) * exp(-t * 20.0)
		return v * 0.8)
	# the tail cutting the air before the snap
	var lp := [0.0]
	_make("whip", 0.22, func(t: float) -> float:
		lp[0] = lerpf(lp[0], _noise(), lerpf(0.05, 0.55, t / 0.22))
		return lp[0] * sin(PI * t / 0.22) * 1.2)
	# Ember's whistle: two clear notes, the second higher and held, with a little breath and vibrato
	var ph := [0.0]
	_make("whistle", 0.86, func(t: float) -> float:
		var f: float = 1480.0
		var env: float = 0.0
		if t < 0.20:
			f = lerpf(1320.0, 1560.0, smoothstep(0.0, 0.12, t))
			env = smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.15, 0.20, t))
		elif t > 0.26:
			var l: float = t - 0.26
			f = lerpf(1760.0, 2090.0, smoothstep(0.0, 0.16, l)) + sin(TAU * 6.5 * l) * 14.0 * smoothstep(0.15, 0.4, l)
			env = smoothstep(0.0, 0.03, l) * (1.0 - smoothstep(0.38, 0.60, l))
		ph[0] += TAU * f / RATE
		return (sin(ph[0]) * 0.75 + sin(ph[0] * 2.0) * 0.07 + _noise() * 0.045) * env * 0.7)
	# munching a petal
	_make("munch", 0.5, func(t: float) -> float:
		var v: float = 0.0
		for k in 4:
			var l: float = t - (0.03 + k * 0.11)
			if l >= 0.0 and l < 0.06:
				v += (_noise() * 0.7 + sin(TAU * 520.0 * l) * 0.4) * exp(-l * 60.0)
		return v * 0.6)
	# a happy purr of clicks when she is pleased
	_make("purr", 0.6, func(t: float) -> float:
		var v: float = 0.0
		for k in 16:
			var l: float = t - (0.01 + k * 0.035)
			if l >= 0.0 and l < 0.03:
				v += sin(TAU * (900.0 + 80.0 * sin(k * 0.7)) * l) * exp(-l * 120.0)
		return v * 0.5 * sin(PI * t / 0.6))
