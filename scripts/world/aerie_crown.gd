class_name AerieCrown
extends AeriePipes
## The Aerie, y 36: the Masthead (the top of the Windpipe), the Cloud Ledge and the Spur (two cowls, two winds, and she
## can only hold one), the Harp (the boss), and the Sail-maker's Loft: mural, and the way out.

const HARP := Vector3(1.0, D4, -32.5)          # (a pace to the east: the Gust Room's roof is on the other side)
const CLOUD := Vector3(28, D4, 0)
const SPUR := Vector3(84, 38, 0)

const T_COWLS := "OUT AND BACK\n\nThis pipe blows OUT to the Spur.\nThe one on the Spur blows BACK.\nOnly one can be open at a time."
const T_LAST := "The painting shows a red-haired girl at the top of the tower, in a flying harness. She is letting a lot of small birds go.\n\nShe is not looking at them. She is looking down at a shadow in the canyon, and nobody is standing there.\n---\nThere are three little scratches at the very bottom of the picture.\n\nFlick: \"We make a mark like that when we fly for the first time. So one of us was here with her!\""

var b_out: Broken
var b_home: Broken
var w_out: Wind
var w_home: Wind
var chest_k5: Chest
var harp_door: AnimatableBody3D
var boss: AerieHush
var boss_state := 0                     # 0 waiting, 1 fighting, 3 done
var b_great: Broken
var harp_vents: Array[Vent] = []
var out_door: StaticBody3D
var exit_it: Interactable
var _strings: Array[Node3D] = []


# ====================================================================== the masthead

func _build_mast() -> void:
	var r: Room = enter("shaft4")
	r.back = Vector3(0, D4 + 0.3, 8.6)
	way_lock("shaft4", "harp", "l_harp", 0.30)
	harp_door = cock_door(way_point("shaft4", "harp", 0.72), true, true, GOLDEN, CREAM)
	for k in 8:
		var a: float = TAU * k / 8.0 + 0.4
		streamer(Vector3(cos(a) * 9.0, D4 + 9.6, sin(a) * 9.0) * Vector3(0.6, 1, 0.6), 2.0, [RUST, BLUE, GOLDEN, CREAM][k % 4], CREAM, 0.24)
	dress_room("shaft4", 5, [])
	pots([spot("shaft4", 45, 1.5), spot("shaft4", 225, 1.5), spot("shaft4", 315, 1.6), spot("shaft4", 322, 1.5)])
	_say("shaft4", "You are at the top of the Windpipe. There are windows all around, and only sky outside.\n---\nThere is a door in the north, and there is no sound at all behind it.")


# ====================================================================== the cloud ledge, and the spur

func _build_cloud() -> void:
	var r: Room = enter("cloud")
	r.back = CLOUD + Vector3(0, 0.3, 0)
	b_out = _cowl_on(CLOUD + Vector3(3.6, 0, -4.4), PI * 0.5 + PI, "cowl_out")
	w_out = stream(Vector3(37.0, D4 + 3.4, 0), Vector3(88.0, D4 + 3.4, 0), 11.0, 9.0, 1.1)
	w_out.on = false
	w_out.strength = 0.0
	b_out.mended.connect(func(on: bool) -> void:
		w_out.on = on
		if on and once("out"):
			tell("The pipe goes back together, and a strong wind blows out over the edge."))
	carving(CLOUD + Vector3(1.4, 0, 4.6), -0.5, T_COWLS, "Read the board")
	for e: Array in [[CLOUD + Vector3(7.6, 0, 5.0), 4.6, RUST], [CLOUD + Vector3(8.0, 0, -5.4), 4.2, GOLDEN]]:
		mast_pole(e[0], e[1])
		streamer((e[0] as Vector3) + Vector3(0, float(e[1]) - 0.1, 0), 2.6, e[2], CREAM, 0.34)
	pots([CLOUD + Vector3(-6.4, 0, 5.2), CLOUD + Vector3(-7.0, 0, 4.2), CLOUD + Vector3(-6.6, 0, -4.8)])
	dress_room("cloud", 4, [])
	_light(CLOUD + Vector3(-2, 5.0, 0), Color(1.0, 0.92, 0.78), 2.4, 14.0)
	_say("cloud", "You are so high up that the birds are flying below you.")
	enter("spur")
	R("spur").back = SPUR + Vector3(0, 0.3, 0)
	b_home = _cowl_on(SPUR + Vector3(2.8, 0, -3.0), PI * 0.5, "cowl_home")
	w_home = stream(Vector3(90.0, D4 + 5.0, 0), Vector3(34.0, D4 + 5.0, 0), 11.0, 9.0, 0.9)
	w_home.on = false
	w_home.strength = 0.0
	b_home.mended.connect(func(on: bool) -> void: w_home.on = on)
	chest_k5 = key_chest(SPUR + Vector3(2.6, 0, 2.2), -PI * 0.75, false, "k5")
	mast_pole(SPUR + Vector3(-3.6, 0, 3.4), 4.4)
	streamer(SPUR + Vector3(-3.6, 4.3, 3.4), 2.6, RUST, CREAM, 0.34)
	spill([SPUR + Vector3(-3.0, 0.3, -2.6), SPUR + Vector3(0.6, 0.3, -4.0), SPUR + Vector3(0, 0.3, 4.2)], 5)
	_light(SPUR + Vector3(0, 3.6, 0), Color(1.0, 0.92, 0.78), 2.0, 11.0)


## A broken cowl on a stump. Whole, it looks along `yaw` (its back to where it blows).
func _cowl_on(pos: Vector3, yaw: float, id: String, s: float = 1.0) -> Broken:
	var st := StaticBody3D.new()
	st.position = pos
	_root.add_child(st)
	_part(st, MeshKit.column([[0.0, 0.95, 0.95], [0.16, 0.90, 0.90], [0.24, 0.60, 0.60], [0.9, 0.42, 0.42], [1.05, 0.50, 0.50], [1.0, 0.36, 0.36], [0.8, 0.01, 0.01]], 16), stone("canyon"), Vector3.ZERO, Vector3.ONE * s)
	WorldProps.cyl(st, 0.55 * s, 1.0 * s)
	var b := broken(id, pos, yaw)
	b.centre = Vector3(0, 2.0 * s, 0)
	b.reach = 13.0
	var m := _mat("horn", func() -> ShaderMaterial: return Mats.toon(Color(0.84, 0.50, 0.30), {"color2": Color(0.96, 0.72, 0.46), "gradient": 1.0, "outline": 0.0, "double_sided": true, "grain": 0.25, "grain_scale": 5.0}))
	var pts: PackedVector3Array = MeshKit.bezier(Vector3(0, 1.0, 0) * s, Vector3(0, 1.75, -0.15) * s, Vector3(0, 1.95, 0.15) * s, Vector3(0, 1.95, 1.15) * s, 10)
	var rad: Array = [0.36, 0.38, 0.41, 0.45, 0.50, 0.56, 0.63, 0.72, 0.84, 1.0, 1.18]
	for k in 5:
		var part_pts := PackedVector3Array()
		var part_r: Array = []
		for j in 3:
			part_pts.append(pts[k * 2 + j])
			part_r.append(float(rad[k * 2 + j]) * s)
		piece(b, MeshKit.tube(part_pts, part_r, 20, Vector3.RIGHT, false, false), m, Vector3.ZERO)
		piece(b, loop(float(rad[k * 2 + 2]) * s, float(rad[k * 2 + 2]) * s, Vector2(0.05, 0.07) * s, 26, 6), brass(), pts[k * 2 + 2], Vector3(PI * 0.5 - (0.0 if k > 2 else 0.9 - 0.3 * k), 0, 0))
	WorldProps.collider(b.whole, Vector3(1.6, 1.6, 1.8) * s, Vector3(0, 1.9, 0.4) * s)
	for k in 6:
		var a: float = k * 1.1 + 0.3
		_part(b.ruin, MeshKit.tube(PackedVector3Array([Vector3(-0.3, 0.04, 0), Vector3(0, 0.20, 0), Vector3(0.3, 0.05, 0)]), [Vector2(0.10, 0.04), Vector2(0.34, 0.04), Vector2(0.12, 0.04)], 7, Vector3.BACK), m, Vector3(cos(a) * 1.35, 0, sin(a) * 1.35) * s, Vector3.ONE * (0.7 + 0.12 * (k % 3)) * s).rotation.y = a
	return b


# ====================================================================== the harp

func _build_harp() -> void:
	var r: Room = enter("harp")
	r.back = Vector3(0, D4 + 0.3, -8.6)               # (a fight lost begins again at the masthead)
	var c := HARP
	out_door = way_door("harp", "loft", not _boss_beaten(), 0.45)
	# the harp: two horns of pale wood as tall as a house, and between them what the wind used to play on
	for sx: float in [-1.0, 1.0]:
		var b := StaticBody3D.new()
		b.position = c + Vector3(sx * 5.0, 0, 0)
		_root.add_child(b)
		_part(b, MeshKit.tube(MeshKit.bezier(Vector3(0, -0.3, 0), Vector3(sx * 2.6, 3.4, 0), Vector3(sx * 0.6, 7.2, 0), Vector3(sx * 0.4, 10.6, 0), 14), [0.95, 0.72, 0.60, 0.54, 0.50, 0.46, 0.43, 0.40, 0.37, 0.35, 0.33, 0.31, 0.30, 0.28, 0.24], 20), _mat("bonewood", func() -> ShaderMaterial: return Mats.toon(Color(0.74, 0.56, 0.38), {"color2": Color(0.98, 0.90, 0.74), "gradient": 1.0, "outline": 0.014, "grain": 0.25, "grain_scale": 4.0})), Vector3.ZERO)
		var curl_ := PackedVector3Array()
		var cr: Array = []
		for i in 18:                # it rolls over outward from the tip of the horn, like a fern
			var a: float = 3.51 - i * 0.40
			var q: float = 0.97 * (1.0 - i / 21.0)
			curl_.append(Vector3(sx * (0.4 + 0.9 + cos(a) * q), 10.6 + 0.35 + sin(a) * q, 0))
			cr.append(0.25 - 0.011 * i)
		_part(b, MeshKit.tube(curl_, cr, 9), _gold, Vector3.ZERO)
		WorldProps.cyl(b, 0.85, 3.0, Vector3(sx * 0.6, 0, 0))
	_part(_root, MeshKit.tube(PackedVector3Array([c + Vector3(-5.4, 9.6, 0), c + Vector3(-2.0, 10.5, 0), c + Vector3(2.0, 10.0, 0), c + Vector3(5.4, 9.4, 0)]), [0.26, 0.34, 0.32, 0.26], 10), _gold, Vector3.ZERO)
	for k in 11:
		var x: float = -4.5 + k * 0.9
		var s := Node3D.new()
		s.position = c + Vector3(x, 0, 0)
		_root.add_child(s)
		_part(s, MeshKit.tube(PackedVector3Array([Vector3(0, 0.1, 0), Vector3(0, 9.9, 0)]), [0.028, 0.028], 5), glow_mat("string", Color(1.0, 0.86, 0.52), 0.55), Vector3.ZERO)
		_strings.append(s)
	_part(_root, hoop(5.9, 0.10, 0.30, 44, 9), clay(), c)
	for k in 6:
		var a: float = TAU * k / 6.0 + PI / 6.0
		var v := vent(c + Vector3(cos(a), 0, sin(a)) * 11.4, 1.7, 10.5, 7.5, true)
		harp_vents.append(v)
	carving(c + Vector3(4.2, 0, 13.0), 0.2, "THE HARP'S SIX VENTS\n\nPlease keep the vents clear. Anything light that is put down on one goes straight UP, into whatever is above it.")
	# the great cowl, up on the wall over the north door, in more pieces than anything ought to be
	b_great = _cowl_on(c + Vector3(0, 8.9, -16.6), 0.0, "great_cowl", 2.0)
	b_great.centre = Vector3(0, 3.6, 0)
	b_great.reach = 40.0
	b_great.enabled = false
	ledge_of(PackedVector2Array([Vector2(c.x - 3.4, c.z - 18.6), Vector2(c.x + 3.4, c.z - 18.6), Vector2(c.x + 3.2, c.z - 15.4), Vector2(c.x + 1.4, c.z - 14.4), Vector2(c.x - 1.4, c.z - 14.4), Vector2(c.x - 3.2, c.z - 15.4)]), D4 + 8.9, "high", 2.0, Vector2(c.x, c.z))
	for k in 9:
		var a: float = deg_to_rad(20 + k * 40)
		var e: Vector2 = r.edge(a, -0.4)
		streamer(Vector3(e.x, D4 + 8.2, e.y), 2.6, [RUST, BLUE, GOLDEN][k % 3], CREAM, 0.30)
	for k in 5:
		fluff(spot("harp", 30 + k * 72, 2.2), 1.5, 200 + k)
	fight_pots("boss", [spot("harp", 0, 2.4), spot("harp", 5, 2.5), spot("harp", 180, 2.4), spot("harp", 185, 2.5), spot("harp", 62, 2.4)], func() -> int: return 2 if _boss_beaten() else boss_state)
	_light(c + Vector3(0, 9.0, 8), Color(1.0, 0.92, 0.78), 3.4, 22.0)
	_light(c + Vector3(-10, 5.0, -6), Color(0.80, 0.88, 1.0), 2.0, 14.0)
	_light(c + Vector3(10, 5.0, -6), Color(1.0, 0.84, 0.62), 2.0, 14.0)
	if _boss_beaten():
		_harp_plays()
		return
	boss = AerieHush.new()
	boss.home = c
	boss.position = c
	boss.vents = harp_vents
	boss.cowl = b_great
	boss.gale = Wind.new(Vector3(36, 13, 36), Vector3(0, 4.2, 2.8), Color(1.0, 0.95, 0.84))
	boss.gale.position = c + Vector3(0, 6.0, 0)
	boss.gale.on = false
	boss.gale.strength = 0.0
	_root.add_child(boss.gale)
	add_child(boss)
	boss.died.connect(_on_hush_down)


func _harp_plays() -> void:
	for v in harp_vents:
		v.sitters = []
		v.set_open(true, true)


func _tick_harp(ember: EmberPlayer, delta: float) -> void:
	if here == "harp" and (boss_state == 3 or _boss_beaten()):
		for k in _strings.size():
			_strings[k].position.z = HARP.z + 0.05 * sin(Time.get_ticks_msec() * 0.03 + k * 1.7) * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0011 + k))
	if boss == null or not is_instance_valid(boss) or boss_state >= 2:
		return
	var p: Vector3 = ember.global_position
	var inside: bool = flat_dist(p, HARP) < 18.6 and p.y > D4 - 3.0
	if boss_state == 0 and inside and p.z < -16.8 and GameState.message_text == "":
		boss_state = 1
		turn_door(harp_door, false)
		var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
		if egg != null:
			egg.take_back()
		boss.wake()
		tell("There is a harp here, as big as a house. The wind used to play it. Something grey is lying on it.\n\nIt opens one eye and looks at you.\n---\nTHE HUSH\nIt lay down on the wind, and everything went quiet.")
	elif boss_state == 1:
		if inside:
			_out_t = 0.0
			nudge(ember, delta, boss.stage, boss.hp, ["Flick: \"It just lies there! I don't think it even feels you down here.\"", "Flick: \"All the dust over the vents flies up and sticks to it.\"", "Flick: \"I can hear the wind out there. It just can't get in.\""][clampi(boss.stage, 1, 3) - 1])
		elif not ember.hatching:
			if p.z > -14.4 and p.z < -4.0 or here == "shaft4":
				boss_state = 0
				boss.reset()
				turn_door(harp_door, true)
				_out_t = 0.0
			else:
				# blown over the wall: the canyon hands her straight back
				var o := Vector3(p.x - HARP.x, 0, p.z - HARP.z).normalized() * 14.5
				ember.global_position = Vector3(HARP.x + o.x, maxf(p.y, D4 + 2.0) if p.y > D4 - 3.0 else D4 + 5.0, HARP.z + o.z)
				ember.velocity = Vector3.ZERO


var _out_t := 0.0


func _on_hush_down() -> void:
	boss_state = 3
	turn_door(harp_door, true)
	Reveal.show(self, out_door.global_position, func() -> void: _move_door(out_door, true))
	_harp_plays()
	if b_great.on:
		keep_it(b_great)
	if not GameState.flag("aerie_boss"):
		GameState.flags["aerie_boss"] = true
		GameState.max_hearts += 1
	GameState.heal_full()
	GameState.set_objective("Go out by the sail-maker's loft")
	for k in 4:
		Sfx.play("bell", -8.0 - k * 2.0, 0.6 + 0.25 * k)
	tell("Only a small grey hand is left, and it is very cold. It was never strong. It just would not let go.\n\nThe wind opens its fingers, one, two, three, and it turns to dust.\n---\nThen the harp plays. On every floor below you, the windows fly open.\n\nYou gained a HEART.\n---\nFlick: \"Why did it want everybody to sleep?\"")
	save_progress()


# ====================================================================== the sail-maker's loft, and out

func _build_loft_end() -> void:
	var r: Room = enter("loft")
	r.back = Vector3(0, D4 + 0.3, -55.4)
	var c: Vector3 = r.c
	mural(on_wall("loft", 270, 0.7, 2.4).origin, 0.0, T_LAST, Color(0.94, 0.72, 0.38), true)
	var mt: Vector3 = on_wall("loft", 270, 0.7, 2.4).origin
	trestle(c + Vector3(-5.0, 0, 1.4), Vector3(3.0, 0.88, 1.4), PI * 0.5 + 0.15, RUST)
	basket(c + Vector3(-4.6, 0, -2.4), 1.1, 0)
	coil(c + Vector3(4.4, 0, -2.6), 0.6, 7)
	# the way out: a round window with the slats taken down, and the evening in it
	var t: Transform3D = on_wall("loft", 0, 0.30, 0.0)
	_part(_root, MeshKit.column([[0.0, 1.45, 1.45], [0.01, 1.45, 1.45], [0.012, 0.01, 0.01]], 34), glow_mat("dawn", Color(1.0, 0.86, 0.64), 1.0), t * Vector3(0, 1.75, 0.05)).basis = t.basis * Basis(Vector3.RIGHT, PI * 0.5)
	for q: float in [0.0, 0.14]:
		var ring_ := PackedVector3Array()
		for i in 33:
			var a: float = TAU * i / 32.0
			ring_.append(t * Vector3(cos(a) * (1.5 + 0.06 * cos(i * 1.2 + q * 20.0)), 1.75 + sin(a) * 1.5, 0.14 + q))
		_part(_root, MeshKit.tube(ring_, _same(0.12, 33), 7, Vector3.UP, false, false), pole(), Vector3.ZERO)
	beam(t * Vector3(0, 2.2, 0.2), t * Vector3(0, 0.1, 5.0), 0.9, 1.9, Color(1.0, 0.86, 0.62), 0.20)
	_light(t * Vector3(0, 1.8, 1.6), Color(1.0, 0.88, 0.68), 2.8, 9.0)
	Medal.altar(self, _root, "aerie", c, 0.0, stone("high"), brass())
	exit_it = Interactable.new("Step out onto the wind, and down", 2.4, func() -> void:
		GameState.flags["aerie_done"] = true
		get_tree().call_group("main", "goto", "canyon"))
	exit_it.position = t * Vector3(0, 1.0, 1.5)
	_root.add_child(exit_it)
	_light(c + Vector3(0, 4.6, 0), Color(1.0, 0.92, 0.76), 2.8, 11.0)
	dress_room("loft", 5, [mt, t.origin, spot("loft", 170, 0)])
	pots([spot("loft", 50, 1.4), spot("loft", 58, 1.5), spot("loft", 125, 1.4)])
