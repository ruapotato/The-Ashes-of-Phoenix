extends Node
## Autoload: every sound effect is synthesised here from sine waves and noise - no audio files.
## Sfx.play("block") etc. Tweak the recipes in _build().

const RATE := 22050

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 5
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_build()


func play(sound: String, volume_db: float = -6.0, pitch: float = 1.0) -> void:
	if not _streams.has(sound):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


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
	# shield: an inharmonic metallic ring
	_make("block", 0.45, func(t: float) -> float:
		var v: float = 0.0
		for f: float in [820.0, 1290.0, 2140.0, 3370.0]:
			v += sin(TAU * f * t) * 0.25
		return (v + _noise() * 0.3 * exp(-t * 60.0)) * exp(-t * 9.0))
	# sunstone: two bright rising notes
	_make("pickup", 0.28, func(t: float) -> float:
		var f: float = 1320.0 if t < 0.08 else 1760.0
		var local: float = t if t < 0.08 else t - 0.08
		return (sin(TAU * f * t) + sin(TAU * f * 2.0 * t) * 0.3) * exp(-local * 14.0) * 0.6)
	# taking damage: a falling buzz
	_make("hurt", 0.26, func(t: float) -> float:
		var f: float = lerpf(420.0, 150.0, t / 0.26)
		return signf(sin(TAU * f * t)) * 0.45 * exp(-t * 7.0))
	# new item: a rising four-note flourish
	_make("item", 1.1, func(t: float) -> float:
		var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
		var i: int = mini(int(t / 0.14), 3)
		var local: float = t - i * 0.14
		var f: float = notes[i]
		return (sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.0 * t) * 0.25 + sin(TAU * f * 3.0 * t) * 0.1) * exp(-local * (3.0 if i == 3 else 9.0)) * 0.7)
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
