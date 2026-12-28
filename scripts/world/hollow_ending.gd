class_name HollowEnding
extends Node
## How it ends, played in the game itself: what was left over goes back in; the burning; the tree from outside, at
## first light; a flight over where she has been; and then, a long time afterwards, a room with a window. Then who made
## it. Then the title.
##
## It writes the save before it leaves the Hollow, and nothing after that touches it: the journey stays as it was on the
## step before the last fight, home in Hearthvale, with GameState.flags["game_done"] to show for it.
## The first time it is only to be watched. After that the pause button skips it.

signal finished

const GOLD := Color(1.0, 0.86, 0.60)
const CREDITS: Array = [
	["THE ASHES OF PHOENIX", 54, 3.6],
	["", 20, 0.6],
	["made with Godot", 24, 0.5],
	["", 20, 0.6],
	["music from\nThe Legend of Tux  and  Rhabdos", 24, 0.5],
	["", 20, 0.6],
	["voices made with Zonos, by Zyphra", 24, 0.5],
	["", 20, 0.6],
	["free software, under the GPL-3.0", 24, 0.5],
	["", 40, 1.2],
	["Thank you for playing.", 34, 2.0],
]

var main: Node
var hollow: TheHollow
var step := ""                       # what is on the screen now (for tests and pictures)
var t := 0.0                         # how long it has been
var speed := 1.0                     # tests run it faster
var _cam: Camera3D
var _layer: CanvasLayer
var _screen: Screen
var _want_music := ""
var _kept_path := ""
var _seen := false
var _skip := false
var _move: Callable = Callable()     # the camera, from 0 to 1
var _move_t := 0.0
var _move_len := 1.0
var _bird: Bird
var _on := false


## What is written over the picture: a colour laid over it, a line at the foot of it, and the names at the end.
class Screen extends Control:
	var veil := Color(0, 0, 0, 0)
	var line := ""
	var line_a := 0.0
	var roll := -1.0                 # how far the names have gone, in pixels
	var bars := 0.0
	var skip := ""

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		if veil.a > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), veil)
		if bars > 0.0:
			var h: float = size.y * 0.085 * bars
			draw_rect(Rect2(0, 0, size.x, h), Color.BLACK)
			draw_rect(Rect2(0, size.y - h, size.x, h), Color.BLACK)
		if line != "" and line_a > 0.0:
			var wide: float = minf(size.x - 160.0, 900.0)
			var th: float = font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, wide, 26).y
			var at := Vector2(size.x * 0.5 - wide * 0.5, (size.y * 0.5 - th * 0.5 + 22.0) if veil.a > 0.9 else size.y * 0.80 - th * 0.5)
			for o: Vector2 in [Vector2(2, 2), Vector2(-1, 1), Vector2(1, -1)]:
				draw_multiline_string(font, at + o, line, HORIZONTAL_ALIGNMENT_CENTER, wide, 26, -1, Color(0.06, 0.03, 0.03, line_a * 0.8))
			draw_multiline_string(font, at, line, HORIZONTAL_ALIGNMENT_CENTER, wide, 26, -1, Color(1.0, 0.94, 0.80, line_a))
		if roll >= 0.0:
			var y: float = size.y + 40.0 - roll
			for e: Array in HollowEnding.CREDITS:
				var fs: int = e[1]
				for part: String in str(e[0]).split("\n"):
					var a: float = smoothstep(size.y * 0.98, size.y * 0.80, y) * smoothstep(size.y * 0.04, size.y * 0.20, y)
					if part != "" and a > 0.0:
						draw_string_outline(font, Vector2(0, y), part, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 8, Color(0.05, 0.03, 0.05, a * 0.7))
						draw_string(font, Vector2(0, y), part, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color(1.0, 0.88, 0.62, a) if fs > 30 else Color(1.0, 0.96, 0.88, a))
					y += fs * 1.75
		if skip != "":
			draw_string(font, Vector2(size.x - 260.0, size.y - 22.0), skip, HORIZONTAL_ALIGNMENT_RIGHT, 236.0, 14, Color(1.0, 0.94, 0.8, 0.5))

	static func tall() -> float:
		var y := 0.0
		for e: Array in HollowEnding.CREDITS:
			y += int(e[1]) * 1.75 * str(e[0]).split("\n").size()
		return y


## The bird. It is as big as a house, and made of fire, and it is somebody's hair colour.
class Bird extends Node3D:
	var wings: Array = []            # each: [shoulder, elbow, wrist]
	var tails: Array = []            # each: [joint, joint, joint, joint]
	var neck: Node3D
	var flap := 1.0                  # how hard
	var glide := 0.0                 # 1 = wings held out
	var open_ := 1.0                 # 0 = folded
	var _t := 0.0
	var _p := 0.0
	var trail: CPUParticles3D
	var light: OmniLight3D

	func _init() -> void:
		var red := Mats.flame(Color(0.80, 0.07, 0.02), Color(1.0, 0.44, 0.07), 0.85, 0.02)
		var gold := Mats.flame(Color(0.92, 0.20, 0.03), Color(1.0, 0.78, 0.26), 1.15, 0.02)
		var pale := Mats.flame(Color(1.0, 0.50, 0.10), Color(1.0, 0.92, 0.56), 1.3, 0.001)
		for m: ShaderMaterial in [red, gold, pale]:
			m.set_shader_parameter("fire", 1.0)
			m.set_shader_parameter("fire_speed", 1.2)
		var skin := Mats.toon(Color(0.90, 0.20, 0.04), {"color2": Color(1.0, 0.62, 0.16), "gradient": 1.0, "emission": Color(0.50, 0.13, 0.02), "rim": 0.8, "rim_color": Color(1.0, 0.8, 0.4), "outline": 0.02})
		_p3(self, MeshKit.tube(PackedVector3Array([Vector3(0, 0.05, -1.25), Vector3(0, -0.02, -0.8), Vector3(0, -0.08, -0.1), Vector3(0, 0.02, 0.55), Vector3(0, 0.16, 0.95)]), [Vector2(0.10, 0.10), Vector2(0.34, 0.30), Vector2(0.50, 0.46), Vector2(0.38, 0.38), Vector2(0.17, 0.18)], 16, Vector3.RIGHT), skin)
		for k in 16:       # breast feathers, laid like shingles
			var a: float = -1.2 + 0.8 * (k % 4)
			var z: float = 0.65 - 0.38 * int(k / 4.0)
			_feather(self, Vector3(sin(a) * 0.36, -0.10 - cos(a) * 0.30, z), Vector3(sin(a) * 0.46, -0.16 - cos(a) * 0.40, z - 0.62), 0.16, gold if k % 2 == 0 else red)
		neck = Node3D.new()
		neck.position = Vector3(0, 0.14, 0.86)
		add_child(neck)
		_p3(neck, MeshKit.tube(PackedVector3Array([Vector3(0, -0.02, -0.12), Vector3(0, 0.16, 0.22), Vector3(0, 0.40, 0.46), Vector3(0, 0.56, 0.74)]), [Vector2(0.20, 0.21), Vector2(0.145, 0.15), Vector2(0.115, 0.12), Vector2(0.13, 0.13)], 14, Vector3.RIGHT), skin)
		_p3(neck, WorldProps.ball(), skin, Vector3(0, 0.60, 0.86), Vector3(0.155, 0.15, 0.21))
		var horn := Mats.toon(Color(1.0, 0.76, 0.22), {"spec": 0.8, "outline": 0.014, "emission": Color(0.2, 0.1, 0.0)})
		_p3(neck, MeshKit.tube(PackedVector3Array([Vector3(0, 0.60, 1.02), Vector3(0, 0.585, 1.18), Vector3(0, 0.515, 1.30)]), [Vector2(0.075, 0.07), Vector2(0.045, 0.042), 0.004], 9, Vector3.RIGHT), horn)
		var dark := Mats.toon(Color(0.05, 0.02, 0.02), {"outline": 0.0})
		for sx: float in [-1.0, 1.0]:
			_p3(neck, WorldProps.ball(), dark, Vector3(sx * 0.125, 0.635, 0.95), Vector3(0.028, 0.036, 0.034))
			_p3(neck, WorldProps.ball(), Mats.toon(Color.WHITE, {"outline": 0.0, "emission": Color(0.8, 0.8, 0.8)}), Vector3(sx * 0.143, 0.650, 0.962), Vector3.ONE * 0.010)
		for k in 7:       # a crest that stands up like her hair does
			var a: float = (k - 3) * 0.20
			_feather(neck, Vector3(sin(a) * 0.08, 0.70, 0.80 - absf(a) * 0.1), Vector3(sin(a) * 0.40, 1.28 - absf(a) * 0.35, 0.16 - absf(a) * 0.2), 0.075, pale if k % 2 == 0 else gold)
		for sx: float in [1.0, -1.0]:
			var sh := Node3D.new()
			sh.position = Vector3(sx * 0.30, 0.16, 0.34)
			add_child(sh)
			var el := Node3D.new()
			el.position = Vector3(sx * 1.55, 0, 0.12)
			sh.add_child(el)
			var wr := Node3D.new()
			wr.position = Vector3(sx * 1.55, 0, -0.10)
			el.add_child(wr)
			wings.append([sh, el, wr])
			_p3(sh, MeshKit.tube(PackedVector3Array([Vector3(-sx * 0.1, 0, 0), Vector3(sx * 0.8, 0.04, 0.10), Vector3(sx * 1.58, 0, 0.12)]), [0.17, 0.13, 0.10], 10, Vector3.UP), skin)
			_p3(el, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(sx * 0.8, 0.02, 0.0), Vector3(sx * 1.58, 0, -0.10)]), [0.105, 0.08, 0.055], 10, Vector3.UP), skin)
			for row in 2:       # flight feathers, long; and coverts over the roots of them
				var ln: float = 1.0 if row == 0 else 0.48
				var lift: float = 0.0 if row == 0 else 0.055
				for k in 7:
					var u: float = (k + 0.5) / 7.0
					var root_ := Vector3(sx * 1.55 * u, lift, 0.06)
					_feather(sh, root_, root_ + Vector3(sx * 0.10, -0.03, -(1.25 + 0.55 * u) * ln), 0.19, (red if k % 2 == 0 else gold) if row == 0 else skin_of(red, gold, k))
				for k in 7:
					var u: float = (k + 0.5) / 7.0
					var root_ := Vector3(sx * 1.55 * u, lift, 0.02 - 0.08 * u)
					_feather(el, root_, root_ + Vector3(sx * (0.25 + 0.55 * u), -0.03, -(1.85 - 0.10 * u) * ln), 0.19, (gold if k % 2 == 0 else red) if row == 0 else skin_of(gold, red, k))
			for k in 8:       # and the fingers of it
				var a: float = lerpf(-1.12, 0.10, k / 7.0)
				var d := Vector3(sx * cos(a), 0.02, sin(a))
				_feather(wr, d * 0.04, d * (2.15 - 0.30 * absf(k - 4.0) * 0.4), 0.17, pale if k % 3 == 0 else gold)
		# (the tail goes from one colour to the next all the way down: no joint of it starts again)
		var run_: Array[Color] = [Color(0.80, 0.07, 0.02), Color(0.93, 0.24, 0.03), Color(1.0, 0.46, 0.07), Color(1.0, 0.72, 0.20), Color(1.0, 0.92, 0.55)]
		var down: Array[ShaderMaterial] = []
		for j in 4:
			var m := Mats.toon(run_[j], {"color2": run_[j + 1], "gradient": 1.0, "emission": run_[j] * (0.35 + 0.22 * j), "rim": 0.6, "rim_color": Color(1.0, 0.8, 0.4), "outline": 0.018, "outline_color": Color(0.36, 0.05, 0.02)})
			down.append(m)
		for k in 7:       # the tail
			var a: float = (k - 3) * 0.17
			var chain: Array = []
			var par: Node3D = self
			var at := Vector3(sin(a) * 0.12, 0.05, -1.10)
			var long: float = 1.30 - 0.13 * absf(k - 3.0)
			for j in 4:
				var n := Node3D.new()
				n.position = at
				if j == 0:
					n.rotation.y = -a
				par.add_child(n)
				var w0: float = [0.09, 0.16, 0.15, 0.11][j]
				var w1: float = [0.16, 0.15, 0.11, 0.004][j]
				_p3(n, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.02, -long * 0.5), Vector3(0, 0, -long)]), [Vector2(w0, 0.03), Vector2((w0 + w1) * 0.54, 0.035), Vector2(w1, 0.02)], 8, Vector3.RIGHT), down[j])
				chain.append(n)
				par = n
				at = Vector3(0, 0, -long)
			if k in [1, 3, 5]:
				for q: float in [-0.5, 0.0, 0.5]:
					_feather(par, Vector3(0, 0, -long * 0.35), Vector3(q * 0.62, 0.0, -long * (1.25 - absf(q) * 0.5)), 0.10, pale)
			tails.append(chain)
		light = OmniLight3D.new()
		light.light_color = Color(1.0, 0.60, 0.26)
		light.light_energy = 5.0
		light.omni_range = 26.0
		light.position = Vector3(0, -1.0, 0)
		add_child(light)
		trail = FoeKit.motes(Color(1.0, 0.56, 0.18), 220, 1.2, 0.16, 2.6)
		trail.emission_sphere_radius = 1.8
		trail.gravity = Vector3(0, -0.5, 0)
		trail.ready.connect(func() -> void: trail.emitting = true)
		add_child(trail)

	static func skin_of(a: Material, b: Material, k: int) -> Material:
		return a if k % 2 == 0 else b

	func _p3(parent: Node3D, m: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
		var mi := WorldProps.part(parent, m, mat, pos, scl)
		if (mat as ShaderMaterial).get_shader_parameter("fire") != null:
			mi.set_instance_shader_parameter("fire_phase", fposmod(pos.x * 7.0 + get_child_count() * 1.7, TAU))
		return mi

	func _feather(parent: Node3D, a: Vector3, b: Vector3, wide: float, mat: Material) -> void:
		var d: Vector3 = b - a
		var pts := MeshKit.bezier(a, a + d * 0.33 + Vector3(0, 0.05, 0), a + d * 0.7 + Vector3(0, 0.03, 0), b, 7)
		var side: Vector3 = d.normalized().cross(Vector3.UP)
		if side.length() < 0.2:
			side = Vector3.RIGHT
		var mi := WorldProps.part(parent, MeshKit.tube(pts, [Vector2(0.35, 0.05), Vector2(0.72, 0.09), Vector2(0.94, 0.11), Vector2(1.0, 0.11), Vector2(0.95, 0.10), Vector2(0.74, 0.08), Vector2(0.42, 0.05), Vector2(0.02, 0.01)].map(func(v: Vector2) -> Vector2: return v * wide), 7, side), mat)
		mi.set_instance_shader_parameter("fire_phase", fposmod(a.x * 5.0 + a.z * 9.0, TAU))

	func _process(delta: float) -> void:
		_t += delta
		_p += delta * lerpf(4.4, 1.0, glide) * maxf(flap, 0.05)
		var beat: float = sin(_p)
		var amp: float = lerpf(0.62, 0.07, glide) * clampf(flap, 0.0, 1.3)
		for i in 2:
			var sx: float = 1.0 if i == 0 else -1.0
			var w: Array = wings[i]
			var fold: float = 1.0 - open_
			(w[0] as Node3D).rotation = Vector3(0.10 * cos(_p) * amp, sx * 1.25 * fold, sx * (beat * amp + 0.10 - 0.55 * fold))
			(w[1] as Node3D).rotation = Vector3(0, sx * (0.12 - 2.3 * fold), sx * (sin(_p - 0.8) * amp * 0.75 - 0.05))
			(w[2] as Node3D).rotation = Vector3(0, sx * (0.10 + 1.6 * fold), sx * (sin(_p - 1.5) * amp * 0.8 - 0.05))
		neck.rotation = Vector3(0.10 * sin(_p + 0.6) * amp + 0.03 * sin(_t * 1.1), 0.10 * sin(_t * 0.5), 0)
		for k in tails.size():
			for j in 4:
				var n: Node3D = tails[k][j]
				n.rotation.x = (0.05 + 0.05 * j) * sin(_t * 2.1 - j * 0.9 + k * 0.5) + 0.06 * beat * amp
				if j > 0:
					n.rotation.y = 0.06 * sin(_t * 1.4 - j * 0.8 + k)
		light.light_energy = 5.0 + sin(_t * 9.0) * 0.4


# ====================================================================== running it

func play() -> void:
	_on = true
	_seen = GameState.flag("ending_seen")
	hollow.king_state = 3
	var ember: EmberPlayer = main.player
	ember.frozen = true
	main.hud.visible = false
	GameState.clear_all_messages()
	_layer = CanvasLayer.new()
	_layer.layer = 20
	add_child(_layer)
	_screen = Screen.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_screen)
	TitleArt.mark_over(_layer, main.hud)
	if _seen:
		_screen.skip = "%s: skip" % GameState.key_label("pause")
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.far = 900.0
	add_child(_cam)
	write_save()
	_kept_path = GameState.save_path
	GameState.save_path = ""
	GameState.time_scale = 0.0
	await _taking_back()
	if not _skip:
		await _outside()
	if not _skip:
		await _over()
	if not _skip:
		await _afterwards()
	if not _skip:
		await _names()
	_end()


## The save, as it will be found again: home, on the step before the last fight, with everything she had.
static func write_save() -> void:
	var fl: Dictionary = GameState.flags.duplicate(true)
	Medal.catch_up()
	GameState.flags["game_done"] = true
	GameState.flags["ending_seen"] = true
	GameState.flags["medal_thehollow"] = true
	GameState.flags.erase("hollow_king")
	var rec: Variant = GameState.flags.get("dng_thehollow")
	if rec is Dictionary:
		for n in [2, 3, 4]:
			(rec as Dictionary).erase("king%d" % n)
	var was: Array = [GameState.area, GameState.dungeon, GameState.objective]
	GameState.area = "village"
	GameState.dungeon = ""
	GameState.objective = "Go wherever you like"
	GameState.save_game()
	GameState.area = was[0]
	GameState.dungeon = was[1]
	GameState.objective = was[2]
	fl["game_done"] = true
	fl["ending_seen"] = true
	fl["medals_begun"] = true
	fl["medal_thehollow"] = true
	GameState.flags = fl


func _end() -> void:
	step = "title"
	_on = false
	GameState.save_path = _kept_path
	GameState.time_scale = 1.0
	GameState.clear_all_messages()
	finished.emit()
	if is_inside_tree() and main.is_inside_tree():
		main._restart()


func _unhandled_input(event: InputEvent) -> void:
	if _on and _seen and event.is_action_pressed("pause"):
		_skip = true
	if _on:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _on:
		return
	t += delta * speed
	GameState.clear_all_messages()
	if main.hud != null and is_instance_valid(main.hud):
		main.hud.visible = false
		main.hud.fade = 0.0
	if str(Sfx.current_music) != _want_music:
		Sfx.set_music(_want_music)
	if _move.is_valid():
		_move_t += delta * speed
		_move.call(clampf(_move_t / _move_len, 0.0, 1.0))
	if is_instance_valid(_cam) and not _cam.current:
		_cam.make_current()


func _wait(s: float) -> void:
	var u := 0.0
	while u < s and not _skip:
		await get_tree().process_frame
		u += get_process_delta_time() * speed


## The camera goes from one [eye, target] to another over `s` seconds, easing.
func _glide(a: Array, b: Array, s: float, fov0: float = 50.0, fov1: float = 50.0) -> void:
	_move_t = 0.0
	_move_len = s
	_move = func(k: float) -> void:
		var e: float = smoothstep(0.0, 1.0, k)
		var eye: Vector3 = (a[0] as Vector3).lerp(b[0], e)
		var at: Vector3 = (a[1] as Vector3).lerp(b[1], e)
		_cam.fov = lerpf(fov0, fov1, e)
		_cam.look_at_from_position(eye, at, Vector3.UP if absf((at - eye).normalized().y) < 0.985 else Vector3.FORWARD)
	_move.call(0.0)


func _veil(c: Color, a: float, s: float) -> void:
	var from: Color = _screen.veil
	var u := 0.0
	while u < s and not _skip:
		await get_tree().process_frame
		u += get_process_delta_time() * speed
		var k: float = clampf(u / s, 0.0, 1.0)
		_screen.veil = Color(c.r, c.g, c.b, lerpf(from.a, a, k)) if from.a <= 0.01 or a <= 0.01 else from.lerp(Color(c, a), k)
	_screen.veil = Color(c, a)


func _say(text: String, s: float) -> void:
	_screen.line = text
	s = maxf(s, Voice.say(text) + 0.7)
	var u := 0.0
	while u < s and not _skip:
		await get_tree().process_frame
		u += get_process_delta_time() * speed
		_screen.line_a = smoothstep(0.0, 0.9, u) * smoothstep(s, s - 0.7, u)
	_screen.line = ""
	_screen.line_a = 0.0


# ====================================================================== one: what was left over

func _taking_back() -> void:
	step = "taking back"
	_want_music = ""
	var king: HollowKing = hollow.king
	var ember: EmberPlayer = main.player
	king.state = "over"
	king.music_cue = ""
	king.remove_from_group("enemy")
	for l in hollow.lamps5:
		l._flames.visible = l.lit
	# the two of them, an arm's length apart
	var d: Vector3 = HollowGirl.flat(ember.global_position - king.global_position)
	d = d.normalized() if d.length() > 0.2 else Vector3.BACK
	ember.global_position = king.global_position + d * 2.35
	ember.global_position.y = TheHollow.BOTTOM.y + 0.02
	ember.rotation.y = atan2(-d.x, -d.z)
	king.rotation.y = atan2(d.x, d.z)
	ember.model.flick.visible = true
	ember.visible = true
	var side: Vector3 = d.cross(Vector3.UP)
	var mid: Vector3 = (ember.global_position + king.global_position) * 0.5
	_cam.make_current()
	var tw := create_tween()
	tw.tween_property(_screen, "bars", 1.0, 1.4)
	for s in hollow.sleepers:
		if is_instance_valid(s):
			s.queue_free()
	for e: Array in hollow.columns:
		(e[0] as Node3D).visible = false
	_glide([mid + side * 8.4 + d * 1.6 + Vector3(0, 2.1, 0), mid + Vector3(0, 1.75, 0)], [mid + side * 7.2 + d * 0.9 + Vector3(0, 1.9, 0), mid + Vector3(0, 2.05, 0)], 9.0, 46.0, 42.0)
	await _wait(3.2)
	# he goes in: his hands first, and the rest of him after them
	step = "going in"
	Sfx.play("wisp", -8.0, 0.5)
	var stream := FoeKit.motes(Color(0.60, 0.60, 0.66), 620, 2.0, 0.045, 1.15)
	stream.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	stream.emission_box_extents = Vector3(0.45, 1.3, 0.45)
	stream.direction = d
	stream.spread = 9.0
	stream.initial_velocity_min = 1.8
	stream.initial_velocity_max = 2.4
	stream.gravity = Vector3.ZERO
	stream.damping_min = 0.0
	stream.damping_max = 0.2
	add_child(stream)
	stream.global_position = king.global_position + Vector3(0, 1.6, 0)
	stream.emitting = true
	var girls: Array = []
	for c in king.get_children():
		if c.has_meta("holder"):
			girls.append(c)
	var u := 0.0
	while u < 6.0 and not _skip:
		await get_tree().process_frame
		u += get_process_delta_time() * speed
		king.body.param("hold", clampf(1.0 - u / 5.4, 0.0, 1.0))
		king.body.param("warm", clampf(u / 3.0, 0.0, 1.0) * 1.4)
		for g: Variant in girls:
			if is_instance_valid(g):
				(g as HollowKit.Leaving).mesh.set_instance_shader_parameter("hold", clampf(1.2 - u / 3.6, 0.0, 1.0))
		king.body.crown.position.y = 0.40
		if u > 2.6:
			king._shed.emitting = false
	stream.emitting = false
	# and there is a crown, with nobody in it. It falls down
	step = "crown"
	var crown: Node3D = king.body.crown
	var at: Transform3D = crown.global_transform
	crown.reparent(self)
	crown.global_transform = at
	king.visible = false
	var fall := create_tween()
	fall.tween_property(crown, "global_position:y", TheHollow.BOTTOM.y + 0.08, 0.62 / speed).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.parallel().tween_property(crown, "rotation", Vector3(1.35, 0.6, 0.2), 0.62 / speed)
	fall.tween_callback(func() -> void:
		Sfx.play("rustle", -2.0, 0.8)
		Sfx.play("pop", -8.0, 0.5))
	# ...and something is lying in the ring of it that was not there before: the last of the eight
	var medal := Medal.new("thehollow")
	add_child(medal)
	medal.global_position = Vector3(crown.global_position.x, TheHollow.BOTTOM.y + 0.10, crown.global_position.z) + d * 0.55
	medal.rotation = Vector3(-1.32, atan2(side.x, side.z), 0.0)
	medal.scale = Vector3.ONE * 0.01
	var shine := OmniLight3D.new()
	shine.light_color = Color(1.0, 0.72, 0.34)
	shine.light_energy = 0.0
	shine.omni_range = 3.0
	medal.add_child(shine)
	shine.position = Vector3(0, 0, 0.8)
	var up := create_tween()
	up.tween_interval(0.62 / speed)
	up.tween_property(medal, "scale", Vector3.ONE * 0.62, 0.35 / speed).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.parallel().tween_property(shine, "light_energy", 2.2, 0.35 / speed)
	await _wait(2.4)
	# her face
	step = "her face"
	var f: Vector3 = -d
	var head: Vector3 = ember.global_position + Vector3(0, 1.60, 0)
	_glide([head + f * 1.75 + side * 0.55 + Vector3(0, -0.05, 0), head + Vector3(0, -0.02, 0)], [head + f * 1.35 + side * 0.25 + Vector3(0, 0.02, 0), head], 7.0, 36.0, 32.0)
	_screen.veil = Color(0, 0, 0, 0)
	var sparks := FoeKit.motes(Color(1.0, 0.62, 0.22), 90, 1.0, 0.045, 2.0)
	sparks.gravity = Vector3(0, 0.7, 0)
	sparks.emission_sphere_radius = 0.7
	add_child(sparks)
	sparks.global_position = ember.global_position + Vector3(0, 0.6, 0)
	await _wait(3.0)
	sparks.emitting = true
	Sfx.play("flame", -9.0, 0.7)
	await _wait(2.0)
	Sfx.play("chirp", -10.0, 0.75)
	await _wait(1.6)
	# ---- the burning
	step = "burning"
	_want_music = "title"
	ember.visible = false
	var her := EmberModel.new()
	her.set_grip(false, false)
	her.sword.visible = false
	her.shield.visible = false
	add_child(her)
	her.global_position = ember.global_position
	her.rotation.y = ember.rotation.y
	var fires := Node3D.new()
	add_child(fires)
	fires.global_position = ember.global_position
	var fm := Mats.flame(Color(0.95, 0.16, 0.02), Color(1.0, 0.70, 0.22), 0.95, 0.0)
	fm.set_shader_parameter("fire", 1.0)
	var tongues: Array = []
	for ring in 3:
		var many: int = 14 + ring * 9
		for k in many:
			var a: float = TAU * k / many + ring * 0.4 + 0.12 * sin(k * 2.7)
			var r: float = 1.15 + ring * 0.75 + 0.22 * sin(k * 1.9)
			var tall: float = (1.0 + ring * 0.30) * (0.55 + 0.9 * absf(sin(k * 2.3 + ring)))
			var fat: float = 0.06 + 0.045 * absf(sin(k * 1.3))
			if Vector3(cos(a), 0, sin(a)).dot((f * 2.0 + side * 0.8).normalized()) > 0.55:
				tall *= 0.30             # (not between her and us)
			var fl := WorldProps.part(fires, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.20, tall * 0.3, 0.05), Vector3(-0.22, tall * 0.65, 0.04), Vector3(0.12, tall, 0), 12), MeshKit.taper(13, Vector2(fat * 0.7, fat * 0.4), Vector2(fat, fat * 0.55), 0.22), 7), fm, Vector3(cos(a) * r, -0.02, sin(a) * r), Vector3(1, 0.01, 1), Vector3(0, a * 2.3, 0))
			fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fl.set_instance_shader_parameter("fire_phase", a * 3.0 + ring)
			tongues.append([fl, 0.9 * ring + 1.8 * fposmod(k * 0.37, 1.0), a])
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.60, 0.28)
	glow.light_energy = 0.0
	glow.omni_range = 34.0
	fires.add_child(glow)
	glow.position.y = 2.6
	hollow.put_right("ash", ember.global_position)
	Sfx.play("flare", -3.0, 0.5)
	_glide([head + f * 3.6 + side * 1.5 + Vector3(0, -0.1, 0), head + Vector3(0, -0.25, 0)], [head + f * 6.6 + side * 2.3 + Vector3(0, -0.3, 0), head + Vector3(0, 1.0, 0)], 12.0, 44.0, 52.0)
	u = 0.0
	var open_ := false
	while u < 12.0 and not _skip:
		await get_tree().process_frame
		var dt: float = get_process_delta_time() * speed
		u += dt
		for e: Array in tongues:
			var k: float = clampf((u - float(e[1])) / 1.6, 0.0, 1.0)
			(e[0] as Node3D).scale = Vector3(0.7 + 0.5 * k, k * (1.0 + 0.22 * sin(t * 6.0 + float(e[2]) * 4.0)) * (1.0 + smoothstep(8.0, 12.0, u) * 1.8), 0.7 + 0.5 * k)
		glow.light_energy = minf(1.0 + u * 0.45, 5.0)
		# she looks at her hands; and then there is no floor under her, and it does not matter
		if u > 4.6 and not open_:
			open_ = true
			Sfx.play("swing", -3.0, 0.4)
			Sfx.play("flame", -2.0, 0.6)
		var lift: float = smoothstep(4.4, 11.0, u)
		her.global_position.y = TheHollow.BOTTOM.y + 0.02 + 1.75 * lift + 0.05 * sin(u * 1.6) * lift
		her.animate(dt, 0.0, open_, -0.6 if open_ else 0.0, -1.0, 1.0 if open_ else 0.0)
		for i in 2:
			if her.wings.size() > i and open_:
				her.wings[i].scale *= 1.0 + 0.9 * smoothstep(5.0, 9.5, u)
	her.queue_free()
	# ---- from the top of the dark, looking down
	step = "the dark fills up"
	for w: String in hollow._shell_mats:
		hollow._shell_glow(w, 1.0)
	for l in hollow._void.get_children():
		if l is OmniLight3D:
			create_tween().tween_property(l, "light_color", Color(1.0, 0.70, 0.40), 3.0)
			create_tween().tween_property(l, "light_energy", 3.4, 4.5)
	var eye := Vector3(1.5, 38.0, -52.0)
	_glide([eye, TheHollow.BOTTOM + Vector3(0, 0, 0)], [eye + Vector3(0, 13.0, 1.0), TheHollow.BOTTOM + Vector3(0, 8.0, 0)], 7.0, 66.0, 60.0)
	var rush := FoeKit.motes(Color(1.0, 0.62, 0.24), 420, 9.0, 0.26, 5.0)
	rush.direction = Vector3.UP
	rush.spread = 10.0
	rush.gravity = Vector3(0, 2.6, 0)
	rush.emission_sphere_radius = 4.5
	rush.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 90, 80))
	add_child(rush)
	rush.global_position = TheHollow.BOTTOM + Vector3(0, 1.0, 0)
	rush.emitting = true
	glow.omni_range = 70.0
	create_tween().tween_property(glow, "light_energy", 14.0, 5.0)
	Sfx.play("bell", -6.0, 0.5)
	await _wait(4.6)
	await _veil(Color(1.0, 0.93, 0.78), 1.0, 2.4)
	for n: Node in [fires, stream, sparks, rush, crown]:
		n.queue_free()


# ====================================================================== two: the tree, from outside

func _goto(where: String, hour: float) -> void:
	_move = Callable()
	GameState.set_time(hour)
	main._busy = false
	await main.goto(where, true)
	GameState.set_time(hour)
	main._apply_time()
	var ember: EmberPlayer = main.player
	ember.frozen = true
	ember.visible = false
	ember.set_physics_process(false)
	if main.area is Outdoor:
		main.area.set_physics_process(false)
	_cam.make_current()
	for i in 4:
		await get_tree().process_frame


## Keeps the things near the camera awake without letting anybody meet her.
func _near(p: Vector3) -> void:
	main.player.global_position = p


func _folk(at: Vector2, look: Dictionary, toward: Vector3) -> Villager:
	var v := Villager.new(look, [])
	v.position = Vector3(at.x, main.area.height_at(at.x, at.y), at.y)
	v.rotation.y = atan2(toward.x - at.x, toward.z - at.y)
	main.area.add_child(v)
	return v


func _look_up(list: Array, to: Vector3, s: float) -> void:
	for v: Variant in list:
		var n := v as Villager
		if n == null or not is_instance_valid(n):
			continue
		var d: Vector3 = to - n.global_position
		var up: float = clampf(atan2(d.y - 1.2, Vector2(d.x, d.z).length()), 0.0, 0.95)
		create_tween().tween_property(n._head, "rotation:x", -up, s).set_trans(Tween.TRANS_SINE)


func _outside() -> void:
	step = "first light"
	await _goto("village", 5.35)
	var c := Vector3(Village.ROOST.x, main.area.height_at(Village.ROOST.x, Village.ROOST.y), Village.ROOST.y)
	_near(c + Vector3(30, 26, 40))
	var crown: Vector3 = c + Vector3(0.4, 14.0, 0)
	# whoever was up early
	var people: Array = [
		_folk(Vector2(3.6, 6.4), {"robe": Color(0.34, 0.58, 0.38), "hair": Color(0.85, 0.55, 0.20)}, c),
		_folk(Vector2(5.0, 7.2), {"robe": Color(0.42, 0.30, 0.55), "hair": Color(0.55, 0.50, 0.48), "hat": "straw"}, c),
		_folk(Vector2(-2.6, 7.4), {"robe": Color(0.70, 0.52, 0.22), "hair": Color(0.15, 0.10, 0.10), "scale": 0.8}, c),
		_folk(Vector2(-3.7, 6.7), {"robe": Color(0.50, 0.70, 0.55), "hair": Color(0.92, 0.78, 0.40), "scale": 0.7}, c),
		_folk(Vector2(0.6, 8.4), {"robe": Color(0.78, 0.36, 0.42), "hair": Color(0.30, 0.18, 0.30)}, c)]
	_glide([c + Vector3(sin(0.86) * 45.0, 12.5, cos(0.86) * 45.0), c + Vector3(0, 9.0, 0)], [c + Vector3(sin(0.98) * 38.0, 10.5, cos(0.98) * 38.0), c + Vector3(0, 10.0, 0)], 13.0, 46.0, 44.0)
	await _veil(Color(1.0, 0.93, 0.78), 0.0, 3.4)
	await _wait(3.4)
	# it comes up through the tree
	step = "up through the tree"
	var lights: Array = []
	for k in 6:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.56, 0.22)
		l.light_energy = 0.0
		l.omni_range = 11.0 if k < 3 else 17.0
		main.area.add_child(l)
		l.global_position = c + Vector3([1.8, -2.0, 2.2, -3.0, 3.4, 0.0][k], [0.8, 3.6, 7.0, 11.6, 13.6, 16.5][k], [3.6, 3.2, 3.0, 4.5, 3.0, 5.0][k])
		lights.append(l)
	var embers := FoeKit.motes(Color(1.0, 0.60, 0.22), 260, 2.4, 0.13, 3.4)
	embers.direction = Vector3.UP
	embers.spread = 24.0
	embers.gravity = Vector3(0, 0.9, 0)
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(4.6, 0.3, 4.6)
	main.area.add_child(embers)
	embers.global_position = c + Vector3(0, 0.4, 0)
	embers.emitting = true
	Sfx.play("flame", -8.0, 0.5)
	for k in 6:
		create_tween().tween_property(lights[k], "light_energy", [3.0, 3.4, 3.8, 5.0, 5.5, 8.0][k], 1.4 / speed)
		await _wait(0.75)
	await _wait(1.0)
	# from among them, looking up
	step = "people look up"
	GameState.set_time(5.75)
	main._apply_time()
	_look_up(people, crown + Vector3(0, 6, 0), 1.6)
	_glide([c + Vector3(3.2, 1.9, 22.6), c + Vector3(0.2, 8.4, 0)], [c + Vector3(2.6, 1.5, 21.4), c + Vector3(0.6, 19.0, 0)], 9.0, 58.0, 68.0)
	await _wait(2.6)
	step = "she gets up"
	_bird = Bird.new()
	main.area.add_child(_bird)
	_bird.global_position = crown + Vector3(0, 1.0, 0)
	_bird.scale = Vector3.ONE * 0.2
	_bird.open_ = 0.0
	Sfx.play("flare", 0.0, 0.45)
	Sfx.play("bell", -5.0, 0.75)
	FoeKit.puff_in(main.area, crown + Vector3(0, 1.5, 0), Color(1.0, 0.66, 0.26), 160, 9.0, 0.30)
	FoeKit.puff_in(main.area, crown, Color(0.95, 0.36, 0.10), 120, 7.0, 0.34)
	for b in get_tree().get_nodes_in_group("phoenix"):
		b.call("startle", (b as Node3D).global_position)
	var u := 0.0
	while u < 7.4 and not _skip:
		await get_tree().process_frame
		u += get_process_delta_time() * speed
		var k: float = smoothstep(0.0, 2.2, u)
		_bird.scale = Vector3.ONE * lerpf(0.2, 1.65, k)
		_bird.open_ = smoothstep(0.7, 2.4, u)
		_bird.flap = 1.15
		_bird.global_position = crown + Vector3(0.6, 2.6 + 4.6 * smoothstep(0.2, 6.6, u) + 0.4 * sin(u * 3.0), 2.0 + 7.5 * smoothstep(0.3, 6.0, u))
		_bird.rotation = Vector3(-0.75 * (1.0 - 0.6 * smoothstep(4.0, 7.0, u)) * k, sin(u * 0.35) * 0.3, 0)
	# round the tree once, low over the roofs, and away east, to where the sun is
	step = "round the tree"
	GameState.set_time(6.15)
	main._apply_time()
	_look_up(people, crown + Vector3(10, 4, 10), 1.0)
	_move = Callable()
	u = 0.0
	while u < 11.0 and not _skip:
		await get_tree().process_frame
		u += get_process_delta_time() * speed
		var a: float = 0.6 + u * 0.42
		var r: float = 15.0 + maxf(0.0, u - 6.0) * 5.0
		var p: Vector3 = c + Vector3(sin(a) * r, 15.5 + 1.6 * sin(u * 0.7) + maxf(0.0, u - 6.5) * 2.4, cos(a) * r)
		var before: Vector3 = _bird.global_position
		_bird.global_position = p if u > 1.0 else before.lerp(p, u)
		var v: Vector3 = _bird.global_position - before
		if v.length() > 0.001:
			_fly(v, 0.34)
		_bird.glide = smoothstep(2.0, 3.2, u) * (1.0 - smoothstep(6.5, 7.6, u))
		var eye: Vector3 = c + Vector3(sin(a - 1.25) * 30.0, 17.5 + sin(u * 0.4), cos(a - 1.25) * 30.0)
		_cam.fov = 52.0
		_cam.look_at_from_position(eye, _bird.global_position.lerp(crown, 0.35), Vector3.UP)
	await _veil(Color(1.0, 0.90, 0.70), 1.0, 1.6)


## Turns the bird the way it is going, leaning into its turns.
func _fly(v: Vector3, bank: float) -> void:
	var f: Vector3 = v.normalized()
	var want := Basis.looking_at(-f, Vector3.UP)
	var q: Quaternion = _bird.global_basis.orthonormalized().get_rotation_quaternion()
	var turn_: float = (q * Vector3.BACK).cross(f).y
	var g: Quaternion = (want * Basis(Vector3.BACK, clampf(-turn_ * 9.0, -0.7, 0.7) * bank * 2.0)).get_rotation_quaternion()
	var s: float = _bird.scale.x
	_bird.global_basis = Basis(q.slerp(g, 0.10)).scaled(Vector3.ONE * s)


# ====================================================================== three: over where she has been

## [area, hour, from, to (x, z), how high, the camera's place beside her, what is said]
const PLACES: Array = [
	["field", 6.35, Vector2(-70, 34), Vector2(60, -30), 17.0, Vector3(-7.0, 3.6, -12.0), ""],
	["town", 6.9, Vector2(-34, 30), Vector2(22, -34), 21.0, Vector3(6.0, 3.0, -12.5), "They had stopped waiting for it."],
	["nestwood", 7.4, Vector2(-40, 60), Vector2(30, -50), 30.0, Vector3(-6.0, 4.0, -13.0), ""],
	["grounds", 17.6, Vector2(50, 50), Vector2(-40, -30), 24.0, Vector3(7.0, 3.4, -12.0), ""],
]


func _over() -> void:
	for e: Array in PLACES:
		if _skip:
			return
		step = "over " + str(e[0])
		await _goto(e[0], e[1])
		if str(main.area_name) != str(e[0]) or not main.area is Outdoor:
			continue
		var a: Vector2 = e[2]
		var b: Vector2 = e[3]
		_bird = Bird.new()
		main.area.add_child(_bird)
		_bird.scale = Vector3.ONE * 1.5
		var long := 13.0
		var ground := func(q: Vector2) -> float: return main.area.height_at(q.x, q.y)
		var look_ups: Array = []
		if e[0] == "town":
			for q: Array in [[Vector2(-6.0, 7.0), Color(0.30, 0.44, 0.60)], [Vector2(-4.4, 8.0), Color(0.62, 0.30, 0.24)], [Vector2(6.6, 5.6), Color(0.36, 0.54, 0.34)], [Vector2(0.8, 10.4), Color(0.60, 0.48, 0.22)]]:
				look_ups.append(_folk(q[0], {"robe": q[1]}, Vector3(-34, 0, 30)))
		var high: float = maxf(maxf(ground.call(a), ground.call(b)), ground.call(a.lerp(b, 0.5))) + float(e[4])
		var here := func(k: float) -> Vector3:
			var q: Vector2 = a.lerp(b, k) + (b - a).orthogonal().normalized() * sin(k * PI) * 14.0
			return Vector3(q.x, high + 3.0 * sin(k * 5.0), q.y)
		_bird.global_position = here.call(0.0)
		_bird.look_at(_bird.global_position - ((here.call(0.03) as Vector3) - (here.call(0.0) as Vector3)), Vector3.UP)
		_bird.scale = Vector3.ONE * 1.5
		_veil(Color(1.0, 0.90, 0.70), 0.0, 1.8)
		if e[6] != "":
			_later_line(str(e[6]), 3.2, 3.6)
		var u := 0.0
		var eye := Vector3.INF
		while u < long and not _skip:
			await get_tree().process_frame
			u += get_process_delta_time() * speed
			var k: float = u / long
			var p: Vector3 = here.call(k)
			var v: Vector3 = (here.call(k + 0.01) as Vector3) - p
			_bird.global_position = p
			_fly(v, 0.30)
			_bird.glide = smoothstep(0.35, 0.45, k) * (1.0 - smoothstep(0.80, 0.9, k))
			var fwd: Vector3 = Vector3(v.x, 0, v.z).normalized()
			var o: Vector3 = e[5]
			var swing: float = lerpf(1.0, -0.5, smoothstep(0.1, 0.95, k))
			var goal: Vector3 = p + fwd * o.z * lerpf(1.0, 0.62, k) + fwd.cross(Vector3.UP) * o.x * swing + Vector3(0, o.y, 0)
			goal.y = maxf(goal.y, float(ground.call(Vector2(goal.x, goal.z))) + 3.0)
			eye = goal if eye == Vector3.INF else eye.lerp(goal, 1.0 - exp(-3.0 * get_process_delta_time() * speed))
			_cam.fov = 58.0
			_cam.look_at_from_position(eye, p + fwd * 7.0 - Vector3(0, 2.4, 0), Vector3.UP)
			_near(p + Vector3(0, 3, 0))
			for n: Variant in look_ups:
				var w := n as Villager
				var d: Vector3 = p - w.global_position
				w._rest_yaw = atan2(d.x, d.z)
				w._head.rotation.x = -clampf(atan2(d.y - 1.2, Vector2(d.x, d.z).length()), 0.0, 0.95)
			if u > long - 1.6 and _screen.veil.a <= 0.0:
				_veil(Color(1.0, 0.90, 0.70), 1.0, 1.5)
		if e[0] == "town" and not _skip:
			# from the square, with everybody
			step = "the square"
			_bird.glide = 0.0
			_glide([Vector3(-2.0, ground.call(Vector2(-2, 13)) + 1.7, 13.6), Vector3(0, ground.call(Vector2.ZERO) + 6.0, -6.0)], [Vector3(-1.6, ground.call(Vector2(-2, 13)) + 1.5, 12.8), Vector3(0, ground.call(Vector2.ZERO) + 13.0, -8.0)], 6.5, 58.0, 60.0)
			_near(Vector3(0, 60, 0))
			_veil(Color(1.0, 0.90, 0.70), 0.0, 1.0)
			u = 0.0
			while u < 6.5 and not _skip:
				await get_tree().process_frame
				u += get_process_delta_time() * speed
				var p := Vector3(lerpf(-34.0, 40.0, u / 6.5), ground.call(Vector2.ZERO) + 15.5 + sin(u) * 0.7, -8.0 - 5.0 * sin(u * 0.4))
				var v: Vector3 = p - _bird.global_position
				_bird.global_position = p
				if u > 0.1:
					_fly(v, 0.2)
				else:
					_bird.global_basis = Basis.looking_at(Vector3.LEFT, Vector3.UP).scaled(Vector3.ONE * 1.5)
				for n: Variant in look_ups:
					var w := n as Villager
					var d: Vector3 = p - w.global_position
					w._rest_yaw = atan2(d.x, d.z)
					w._head.rotation.x = -clampf(atan2(d.y - 1.2, Vector2(d.x, d.z).length()), 0.0, 0.95)
			await _veil(Color(1.0, 0.90, 0.70), 1.0, 1.2)
	step = "gone"
	await _veil(Color(0, 0, 0), 1.0, 3.2)


func _later_line(text: String, after: float, s: float) -> void:
	await _wait(after)
	if not _skip:
		await _say(text, s)


# ====================================================================== four: a long time afterwards

func _afterwards() -> void:
	step = "a long time"
	_want_music = ""
	await _wait(1.6)
	await _say("A long time later", 4.4)
	step = "sleeping late"
	await _goto("home", 8.6)
	_want_music = "village"
	var room: Interior = main.area
	_near(Vector3(0, -20, 0))
	main.player.velocity = Vector3.ZERO
	# the same bed. (See Interior._home)
	var bed_at: Vector3 = room.at(-2.2, 3.1)
	var yaw: float = -2.2 + PI / 2.0
	var bed := Node3D.new()
	bed.position = bed_at
	bed.rotation.y = yaw
	room.add_child(bed)
	var girl := EmberModel.new()
	girl.sword.visible = false
	girl.shield.visible = false
	girl.set_grip(false, false)
	girl.flick.visible = false
	for m: ShaderMaterial in [girl._m_hair, girl._m_hair.next_pass]:
		m.set_shader_parameter("fire", 0.22)
	for i in 40:
		girl.animate(1.0 / 60.0, 0.0)
	for p in girl.find_children("*", "CPUParticles3D", true, false):
		(p as CPUParticles3D).emitting = false
		(p as CPUParticles3D).visible = false
	girl.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)).scaled(Vector3.ONE * 0.80), Vector3(-0.04, 0.66, 0.66))
	bed.add_child(girl)
	girl.head.rotation = Vector3(0.10, 0.42, 0.05)
	_eyes(girl, 0.05)
	var quilt := WorldProps.cloth(Color(0.85, 0.36, 0.12))
	WorldProps.part(bed, MeshKit.round_box(Vector3(1.10, 0.30, 1.36), 0.14, 0.05, 7), quilt, Vector3(0, 0.62, 0.46))
	WorldProps.part(bed, MeshKit.blob(5, 0.10, 1.2, 0.3), quilt, Vector3(-0.05, 0.68, 0.16), Vector3(0.30, 0.16, 0.42))
	WorldProps.part(bed, MeshKit.round_box(Vector3(1.10, 0.07, 0.20), 0.03, 0.03), WorldProps.cloth(Color(0.96, 0.95, 0.90)), Vector3(0, 0.755, -0.20))
	# somebody very small, standing in her hair
	var bird := PhoenixModel.new()
	bird.scale = Vector3.ONE * 0.27
	bird.position = Vector3(0.27, 0.655, -0.80)
	bird.rotation.y = -0.35
	bed.add_child(bird)
	var sun := OmniLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.60)
	sun.light_energy = 0.5
	sun.omni_range = 5.0
	room.add_child(sun)
	sun.position = room.at(-1.25, 3.0, 2.2)
	var face: Vector3 = bed.global_transform * Vector3(0, 0.84, -0.66)
	_glide([room.at(1.2, 2.6, 2.1), face + Vector3(0, 0.2, 0)], [bed.global_transform * Vector3(0.72, 1.62, 0.36), face + Vector3(0, -0.06, 0)], 13.0, 52.0, 40.0)
	var hop := {"on": false, "t": 0.0}
	await _veil(Color(0, 0, 0), 0.0, 3.6)
	var live := func(s: float) -> void:
		var u := 0.0
		while u < s and not _skip:
			await get_tree().process_frame
			var dt: float = get_process_delta_time() * speed
			u += dt
			hop["t"] = float(hop["t"]) + dt
			bird.animate(dt, 0.0, 0.25 if hop["on"] and fmod(float(hop["t"]), 0.9) < 0.3 else 0.0)
			bird.position.y = 0.655 + (absf(sin(float(hop["t"]) * 7.0)) * 0.05 if hop["on"] else 0.0)
			girl.torso.scale = Vector3.ONE * (1.0 + 0.012 * sin(float(hop["t"]) * 1.5))
	await live.call(9.0)
	step = "cheep"
	hop["on"] = true
	Sfx.play("chirp", -6.0, 1.0)
	_say("\"Wake up! It's me, Flick.\"", 4.4)
	await live.call(4.6)
	hop["on"] = false
	_say("\"I live in your hair now, remember?\"", 4.2)
	await live.call(4.4)
	step = "her eyes"
	# she opens one eye, and then the other
	(girl.eyes[1] as MeshInstance3D).visible = true
	for k in 8:
		(girl.eyes[1] as MeshInstance3D).scale.y = EmberModel.EYE_H * lerpf(0.05, 0.62, (k + 1) / 8.0)
		await live.call(0.05)
	await live.call(0.9)
	for k in 8:
		_eyes(girl, lerpf(0.30, 0.82, (k + 1) / 8.0))
		await live.call(0.05)
	Sfx.play("chirp", -10.0, 0.8)
	_say("\"I missed you.\"", 4.6)
	await live.call(5.2)
	await _veil(Color(0, 0, 0), 1.0, 2.6)


func _eyes(m: EmberModel, k: float) -> void:
	for e in m.eyes:
		e.scale.y = EmberModel.EYE_H * k
		e.visible = k > 0.08


# ====================================================================== five: who made it

func _names() -> void:
	step = "names"
	await _goto("village", 7.0)
	_want_music = "village"
	var c := Vector3(Village.ROOST.x, 0.0, Village.ROOST.y)
	_near(c + Vector3(0, 60, 0))
	_screen.roll = 0.0
	var long: float = Screen.tall() + _screen.size.y + 60.0
	_veil(Color(0, 0, 0), 0.0, 4.0)
	var u := 0.0
	while _screen.roll < long and not _skip:
		await get_tree().process_frame
		var dt: float = get_process_delta_time() * speed
		u += dt
		_screen.roll += dt * 46.0
		var a: float = 0.9 + u * 0.035
		_cam.fov = 50.0
		_cam.look_at_from_position(c + Vector3(sin(a) * 41.0, 14.0 + sin(u * 0.08) * 2.0, cos(a) * 41.0), c + Vector3(0, 12.5, 0), Vector3.UP)
	await _veil(Color(0, 0, 0), 1.0, 2.4)
