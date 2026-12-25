class_name Music
extends RefCounted
## Generated music and ambience. Short looping themes are sequenced from note data through a few
## simple synthesised voices; ambient beds (wind, water, birdsong...) are shaped noise and chirps.
## Everything renders into looping AudioStreamWAVs. Called from a worker thread by Sfx, so nothing
## here may touch the scene tree or share a RandomNumberGenerator with the main thread.

const RATE := 11025
const THEMES: Array[String] = ["village", "field", "town", "night"]
const BEDS: Array[String] = ["wind", "water", "birds", "crickets", "rain", "town"]

## Filled in by the last render/bed call: [peak, rms] before the final scaling, for sanity checks.
static var last_stats: Array[float] = [0.0, 0.0]


static func hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


# ---------------------------------------------------------------- voices

## Adds one note into buf, wrapping past the end so the loop is seamless.
static func note(buf: PackedFloat32Array, start_s: float, dur_s: float, midi: float, voice: String, gain: float) -> void:
	var n: int = buf.size()
	var f: float = hz(midi)
	var w: float = TAU * f / RATE
	var tail: float = 0.0
	match voice:
		"pluck":
			tail = 0.5
		"bass":
			tail = 0.25
		"flute":
			tail = 0.14
		"pad":
			tail = 0.7
		"bell":
			tail = 2.2
	var count: int = int((dur_s + tail) * RATE)
	var i0: int = int(start_s * RATE)
	var dt: float = 1.0 / RATE
	match voice:
		"pluck":
			for i in count:
				var t: float = i * dt
				var ph: float = w * i
				var env: float = minf(t * 250.0, 1.0) * exp(-t * 5.5)
				if t > dur_s:
					env *= maxf(0.0, 1.0 - (t - dur_s) / tail)
				buf[(i0 + i) % n] += (sin(ph) + 0.38 * sin(ph * 2.0) + 0.16 * sin(ph * 3.0)) * env * gain
		"bass":
			for i in count:
				var t: float = i * dt
				var ph: float = w * i
				var env: float = minf(t * 120.0, 1.0) * exp(-t * 2.2)
				if t > dur_s:
					env *= maxf(0.0, 1.0 - (t - dur_s) / tail)
				buf[(i0 + i) % n] += (sin(ph) + 0.30 * sin(ph * 2.0) + 0.08 * sin(ph * 3.0)) * env * gain
		"flute":
			for i in count:
				var t: float = i * dt
				var ph: float = w * i + sin(TAU * 5.2 * t) * 0.9 * smoothstep(0.12, 0.45, t) * f / 440.0 * 0.35
				var env: float = minf(t / 0.05, 1.0) * (0.85 + 0.15 * exp(-t * 3.0))
				if t > dur_s:
					env *= maxf(0.0, 1.0 - (t - dur_s) / tail)
				buf[(i0 + i) % n] += (sin(ph) + 0.22 * sin(ph * 2.0) + 0.06 * sin(ph * 3.0)) * env * gain
		"pad":
			var w2: float = w * 1.004
			for i in count:
				var t: float = i * dt
				var env: float = minf(t / 0.35, 1.0)
				if t > dur_s:
					env *= maxf(0.0, 1.0 - (t - dur_s) / tail)
				buf[(i0 + i) % n] += (sin(w * i) + sin(w2 * i) + 0.25 * sin(w * 2.0 * i)) * 0.5 * env * gain
		"bell":
			for i in count:
				var t: float = i * dt
				var ph: float = w * i
				var env: float = minf(t * 400.0, 1.0) * exp(-t * 2.4)
				buf[(i0 + i) % n] += (sin(ph) + 0.45 * sin(ph * 2.76) * exp(-t * 3.0) + 0.2 * sin(ph * 4.07) * exp(-t * 6.0)) * env * gain


## A line of [midi, beats] entries played one after another (midi 0 = rest).
static func line(buf: PackedFloat32Array, beat_s: float, seq: Array, voice: String, gain: float, legato: float = 0.92) -> void:
	var at: float = 0.0
	for e: Array in seq:
		var m: float = e[0]
		var beats: float = e[1]
		if m > 0.0:
			note(buf, at * beat_s, beats * beat_s * legato, m, voice, gain)
		at += beats


static func _finish(buf: PackedFloat32Array, peak_to: float) -> AudioStreamWAV:
	var n: int = buf.size()
	var peak: float = 0.0001
	var sq: float = 0.0
	for i in n:
		var v: float = buf[i]
		peak = maxf(peak, absf(v))
		sq += v * v
	last_stats = [peak, sqrt(sq / n)]
	var k: float = peak_to / peak * 32000.0
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(buf[i] * k))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = n
	return s


# ---------------------------------------------------------------- themes

const _CH := {
	"G": [55, 59, 62], "C": [55, 60, 64], "Em": [55, 59, 64], "D": [54, 57, 62],
	"D4": [57, 62, 66], "C4": [55, 60, 64], "G4": [55, 59, 62], "A4": [57, 61, 64],
	"Ct": [60, 64, 67], "Ft": [60, 65, 69], "Gt": [59, 62, 67], "Amt": [60, 64, 69],
	"Am": [57, 60, 64], "F": [53, 57, 60], "Cn": [55, 60, 64], "Emn": [52, 55, 59], "Dm": [53, 57, 62],
}


static func render(theme: String) -> AudioStreamWAV:
	match theme:
		"village":
			return _village()
		"field":
			return _field()
		"town":
			return _town()
		_:
			return _night()


static func _buf(beats: float, bpm: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(round(beats * 60.0 / bpm * RATE)))
	return b


## Hearthvale: a lilting waltz in G.
static func _village() -> AudioStreamWAV:
	var bpm: float = 126.0
	var bs: float = 60.0 / bpm
	var buf := _buf(48.0, bpm)
	var bars: Array = [["G", 43], ["G", 43], ["C", 48], ["G", 43], ["Em", 40], ["C", 48], ["D", 50], ["D", 45],
			["G", 43], ["G", 47], ["C", 48], ["G", 43], ["Em", 40], ["C", 48], ["D", 50], ["G", 43]]
	for b in bars.size():
		var bar: Array = bars[b]
		var t0: float = b * 3.0 * bs
		note(buf, t0, bs * 1.8, float(bar[1]), "bass", 0.55)
		var ch: Array = _CH[bar[0]]
		for beat: int in [1, 2]:
			for m: int in ch:
				note(buf, t0 + beat * bs, bs * 0.5, float(m), "pluck", 0.13)
	line(buf, bs, [
		[71, 2], [74, 1], [74, 2], [71, 1], [76, 2], [79, 1], [74, 3],
		[76, 1], [74, 1], [71, 1], [72, 2], [76, 1], [74, 1], [72, 1], [69, 1], [69, 2], [74, 1],
		[71, 2], [74, 1], [79, 2], [78, 1], [76, 1], [79, 1], [76, 1], [74, 2], [71, 1],
		[76, 1], [79, 1], [83, 1], [81, 2], [79, 1], [78, 1], [76, 1], [69, 1], [67, 3],
	], "flute", 0.42)
	return _finish(buf, 0.7)


## Sunreach Field: open road, a rising fifth, D with a flat seventh.
static func _field() -> AudioStreamWAV:
	var bpm: float = 132.0
	var bs: float = 60.0 / bpm
	var buf := _buf(48.0, bpm)
	var bars: Array = [["D4", 38], ["D4", 38], ["C4", 36], ["G4", 43], ["D4", 38], ["D4", 38], ["C4", 36], ["A4", 45],
			["G4", 43], ["D4", 38], ["C4", 36], ["D4", 38]]
	for b in bars.size():
		var bar: Array = bars[b]
		var t0: float = b * 4.0 * bs
		var root: float = float(bar[1])
		# a cantering bass: long, short-short, long
		note(buf, t0, bs * 1.2, root, "bass", 0.55)
		note(buf, t0 + 1.5 * bs, bs * 0.4, root, "bass", 0.40)
		note(buf, t0 + 2.0 * bs, bs * 0.9, root + 7.0, "bass", 0.45)
		note(buf, t0 + 3.0 * bs, bs * 0.8, root, "bass", 0.42)
		var ch: Array = _CH[bar[0]]
		for m: int in ch:
			note(buf, t0, bs * 3.6, float(m), "pad", 0.075)
			note(buf, t0 + 1.0 * bs, bs * 0.3, float(m), "pluck", 0.09)
			note(buf, t0 + 2.5 * bs, bs * 0.3, float(m), "pluck", 0.07)
			note(buf, t0 + 3.0 * bs, bs * 0.3, float(m), "pluck", 0.09)
	line(buf, bs, [
		[69, 1.5], [74, 0.5], [74, 2],
		[78, 1], [76, 0.5], [74, 0.5], [69, 2],
		[72, 1.5], [76, 0.5], [79, 2],
		[79, 1], [74, 1], [71, 2],
		[69, 1.5], [74, 0.5], [78, 2],
		[81, 1], [79, 0.5], [78, 0.5], [74, 2],
		[76, 1], [72, 1], [67, 1], [72, 1],
		[76, 3], [0, 1],
		[71, 1], [74, 1], [79, 1.5], [78, 0.5],
		[78, 2], [74, 1], [69, 1],
		[72, 1], [76, 1], [79, 1], [76, 1],
		[74, 3], [0, 1],
	], "flute", 0.40)
	return _finish(buf, 0.7)


## Sunreach market: a bouncy plucked tune in C.
static func _town() -> AudioStreamWAV:
	var bpm: float = 144.0
	var bs: float = 60.0 / bpm
	var buf := _buf(48.0, bpm)
	var bars: Array = [["Ct", 48], ["Ft", 41], ["Ct", 48], ["Gt", 43], ["Amt", 45], ["Ft", 41], ["Gt", 43], ["Gt", 43],
			["Ct", 48], ["Ft", 41], ["Gt", 43], ["Ct", 48]]
	for b in bars.size():
		var bar: Array = bars[b]
		var t0: float = b * 4.0 * bs
		var root: float = float(bar[1])
		note(buf, t0, bs * 0.8, root, "bass", 0.55)
		note(buf, t0 + 2.0 * bs, bs * 0.8, root + 7.0, "bass", 0.45)
		var ch: Array = _CH[bar[0]]
		for beat: int in [1, 3]:
			for m: int in ch:
				note(buf, t0 + beat * bs, bs * 0.3, float(m), "pluck", 0.11)
	var tune: Array = [
		[76, 0.5], [79, 0.5], [84, 1], [79, 0.5], [76, 0.5], [72, 1],
		[77, 0.5], [81, 0.5], [84, 1], [81, 1], [77, 1],
		[76, 0.5], [79, 0.5], [76, 0.5], [72, 0.5], [74, 1], [76, 1],
		[74, 1.5], [71, 0.5], [67, 2],
		[72, 0.5], [76, 0.5], [81, 1], [79, 0.5], [76, 0.5], [72, 1],
		[69, 0.5], [72, 0.5], [77, 1], [76, 1], [74, 1],
		[74, 0.5], [79, 0.5], [83, 1], [81, 0.5], [79, 0.5], [77, 1],
		[74, 2], [0, 0.5], [67, 0.5], [69, 0.5], [71, 0.5],
		[72, 1], [76, 0.5], [79, 0.5], [84, 2],
		[81, 0.5], [84, 0.5], [81, 0.5], [77, 0.5], [72, 1], [77, 1],
		[79, 0.5], [77, 0.5], [74, 0.5], [71, 0.5], [74, 1], [79, 1],
		[72, 1], [79, 0.5], [76, 0.5], [72, 2],
	]
	line(buf, bs, tune, "pluck", 0.40, 0.8)
	line(buf, bs, tune, "flute", 0.10, 0.6)
	return _finish(buf, 0.7)


## Night: slow bells over a soft pad in A minor.
static func _night() -> AudioStreamWAV:
	var bpm: float = 66.0
	var bs: float = 60.0 / bpm
	var buf := _buf(24.0, bpm)
	var bars: Array = [["Am", 45], ["F", 41], ["Cn", 48], ["Emn", 40], ["Dm", 38], ["Emn", 40]]
	for b in bars.size():
		var bar: Array = bars[b]
		var t0: float = b * 4.0 * bs
		note(buf, t0, bs * 3.7, float(bar[1]), "pad", 0.22)
		var ch: Array = _CH[bar[0]]
		for m: int in ch:
			note(buf, t0, bs * 3.7, float(m), "pad", 0.11)
	line(buf, bs, [
		[0, 1], [76, 1.5], [72, 1.5],
		[69, 2], [0, 0.5], [72, 1.5],
		[79, 1.5], [76, 1.5], [0, 1],
		[71, 3], [0, 1],
		[0, 1], [77, 1.5], [74, 1.5],
		[76, 2], [71, 2],
	], "bell", 0.34)
	return _finish(buf, 0.7)


# ---------------------------------------------------------------- ambient beds

## Renders a looping ambient bed. The tail is crossfaded into the head so the loop has no seam.
static func bed(kind: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind) + 77
	var secs: float = 8.0
	var fade_s: float = 1.0
	match kind:
		"wind":
			secs = 10.0
		"birds":
			secs = 12.0
			fade_s = 0.3
		"crickets":
			secs = 6.0
			fade_s = 0.3
		"rain":
			secs = 6.0
	var n: int = int(secs * RATE)
	var fade: int = int(fade_s * RATE)
	var raw := PackedFloat32Array()
	raw.resize(n + fade)
	var total: int = n + fade
	var dt: float = 1.0 / RATE
	match kind:
		"wind":
			var a: float = 0.0
			var b: float = 0.0
			for i in total:
				var t: float = i * dt
				var k: float = 0.035 + 0.022 * sin(TAU * t / 5.0) + 0.012 * sin(TAU * t / 2.5 + 1.0)
				a = lerpf(a, rng.randf_range(-1.0, 1.0), k)
				b = lerpf(b, a, 0.25)
				raw[i] = b * (0.62 + 0.30 * sin(TAU * t / 10.0 * 2.0 + 0.6) + 0.08 * sin(TAU * t / 1.25))
		"water":
			var a: float = 0.0
			var slow: float = 0.0
			for i in total:
				var t: float = i * dt
				a = lerpf(a, rng.randf_range(-1.0, 1.0), 0.22)
				slow = lerpf(slow, a, 0.02)
				var lap: float = 0.5 + 0.5 * sin(TAU * t * 0.375)
				var lap2: float = 0.5 + 0.5 * sin(TAU * t * 0.625 + 1.3)
				raw[i] = (a - slow) * (0.25 + 0.55 * lap * lap + 0.2 * lap2)
			for k in 26:      # little glugs and drips
				var at: int = rng.randi_range(0, n - 1)
				var f0: float = rng.randf_range(420.0, 950.0)
				var len: int = int(rng.randf_range(0.03, 0.07) * RATE)
				var g: float = rng.randf_range(0.08, 0.2)
				for j in len:
					var u: float = float(j) / len
					raw[(at + j) % total] += sin(TAU * f0 * (1.0 + u * 0.5) * j * dt) * sin(PI * u) * g
		"birds":
			var at_s: float = 0.6
			while at_s < secs - 1.0:
				var base: float = rng.randf_range(1900.0, 3300.0)
				var notes: int = rng.randi_range(2, 5)
				var style: int = rng.randi_range(0, 2)
				var g: float = rng.randf_range(0.25, 0.6)
				var t0: float = at_s
				for k in notes:
					var len_s: float = rng.randf_range(0.05, 0.11) if style != 2 else 0.16
					var len: int = int(len_s * RATE)
					var f0: float = base * (1.0 + 0.08 * k * (1.0 if style == 0 else -0.6))
					var sweep: float = [0.35, -0.25, 0.0][style]
					var i0: int = int(t0 * RATE)
					var ph: float = 0.0
					for j in len:
						var u: float = float(j) / len
						var f: float = f0 * (1.0 + sweep * u) * (1.0 + (0.06 * sin(TAU * 28.0 * j * dt) if style == 2 else 0.0))
						ph += TAU * f * dt
						raw[(i0 + j) % total] += sin(ph) * sin(PI * u) * g
					t0 += len_s + rng.randf_range(0.03, 0.09)
				at_s = t0 + rng.randf_range(0.7, 2.3)
		"crickets":
			for c: Array in [[3900.0, 0.52, 0.0, 0.5], [4450.0, 0.71, 0.2, 0.32], [3500.0, 1.13, 0.45, 0.22]]:
				var f: float = c[0]
				var period: float = c[1]
				var off: float = c[2]
				var g: float = c[3]
				for i in total:
					var t: float = i * dt
					var u: float = fposmod(t - off, period)
					if u < 0.11:
						# three quick pulses per chirp
						var p: float = fposmod(u, 0.0367) / 0.0367
						raw[i] += sin(TAU * f * t) * sin(PI * p) * sin(PI * p) * g
		"rain":
			var slow: float = 0.0
			var mid: float = 0.0
			for i in total:
				var w: float = rng.randf_range(-1.0, 1.0)
				slow = lerpf(slow, w, 0.08)
				mid = lerpf(mid, w, 0.5)
				raw[i] = (mid - slow) * 0.6 + slow * 0.25
			for k in 40:
				var at: int = rng.randi_range(0, n - 1)
				var f0: float = rng.randf_range(900.0, 2200.0)
				var len: int = int(0.02 * RATE)
				var g: float = rng.randf_range(0.1, 0.25)
				for j in len:
					var u: float = float(j) / len
					raw[(at + j) % total] += sin(TAU * f0 * j * dt) * (1.0 - u) * g
		_:   # "town": a far-off murmur of voices
			var a: float = 0.0
			var b: float = 0.0
			var lo: float = 0.0
			var ph: Array[float] = [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
			for i in total:
				var t: float = i * dt
				a = lerpf(a, rng.randf_range(-1.0, 1.0), 0.16)
				b = lerpf(b, a, 0.16)
				lo = lerpf(lo, b, 0.03)
				var syl: float = 0.45 + 0.22 * sin(TAU * 3.1 * t + ph[0]) + 0.18 * sin(TAU * 4.7 * t + ph[1]) + 0.15 * sin(TAU * 0.4 * t + ph[2])
				raw[i] = (b - lo) * syl
	# crossfade: the extra tail is folded over the head
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		if i < fade:
			var u: float = float(i) / fade
			buf[i] = raw[i] * u + raw[n + i] * (1.0 - u)
		else:
			buf[i] = raw[i]
	return _finish(buf, 0.6)
