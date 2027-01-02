class_name AeriePipes
extends AerieLofts
## The Aerie, y 24: the Organ Room (three flutes: the note, and where the air comes out), the Gust Room (key 4), the
## Works (which wheel drives the winch, and which way), the Long Ledge and the Far Stack across the open canyon, and
## the becalmed rooms: the Bunk Loft and the Quiet Room. Then the weather kite, flown the whole height of the Windpipe.

const ORG := Vector3(-28, D3, 0)
const GUST := Vector3(-28, D3, -30)
const WORK := Vector3(28, D3, 0)
const STACK := Vector3(62, 31, 50)            # (well to one side: nothing may stand in front of the kite room's windows)
const CHORD: Array[int] = [3, 1, 2]                 # what the door's three glasses show
const OUT_VENTS: Array[Vector3] = [Vector3(14, 12, 54), Vector3(38, 12, 62)]
const DRIVES: Array[String] = ["ledge", "trap", "bell", "dust"]     # what each of the four wheels turns
const PAIRS: Array[int] = [3, 0, 1, 2]              # how many pairs of cogs there are on its way there
const BAND := 1.15                                  # one slat's worth of the weather kite's height
const KITE_TOP := 34.0
const HOOK := 10                                    # the gold hook: ten slats down from the lid

const T_ORGAN := "THE ORGAN\n\nShort way for the air: a high note. Long way: a low note.\n\nAll three flutes right, and the door opens."
const T_WORKS := "THE MACHINE ROOM\n\nA belt keeps the turn. TWO COGS reverse it.\n\nLEDGE WINCH: turn it the way the arrow points."
const T_LEDGE := "THE LONG LEDGE\n\nLong drop."
const T_PERCH := "THE LAST PERCH\n\nThree wing beats. No gliding down."

# organ
var flutes: Array[Dictionary] = []          # {open: [4], winds: [4], ball, its: [4], lids: [4]}
var b_lid: Broken
var chord_door: StaticBody3D
var gusts: Array[Wind] = []
var chest_k4: Chest
# works
var turns: Array[int] = [0, 0, 0, 0]        # 0 stopped, 1 sunwise, -1 widdershins
var wheel_its: Array[Interactable] = []
var _wheels: Array[Node3D] = []
var _lines: Array = []                      # for each wheel: [[node, sense], ...]
var _outs: Dictionary = {}
var far_vents: Array[Vent] = []
var cross_wind: Wind
var line_it: Interactable
var _line_node: Node3D
# the still rooms
var kite_it: Interactable
var _kite_node: Node3D
var b_mast: Broken
var big_lull: AerieLull
# the weather kite
var fly_it: Interactable
var pin_it: Interactable
var weather: Node3D
var _weather_line: MeshInstance3D
var _hooked := false
var _lid: StaticBody3D
var _leaves: Array[Node3D] = []
var _flick: PhoenixModel


# ====================================================================== the way up: a shelf half-way

func _build_shelf() -> void:
	enter("shaft2")
	shelf(Vector2.ZERO, 7.0, 11.2, deg_to_rad(198), deg_to_rad(246), 18.4, "shaft")
	streamer(Vector3(cos(deg_to_rad(205)) * 7.4, 18.3, sin(deg_to_rad(205)) * 7.4), 1.8, GOLDEN, CREAM, 0.22)
	streamer(Vector3(cos(deg_to_rad(240)) * 7.4, 18.3, sin(deg_to_rad(240)) * 7.4), 1.8, RUST, CREAM, 0.22)
	lantern(Vector3(cos(deg_to_rad(222)) * 9.6, 21.2, sin(deg_to_rad(222)) * 9.6), WING["shaft"]["lamp"], 1.8, 8.0, 0.8)
	spill([Vector3(cos(deg_to_rad(222)) * 9.2, 18.5, sin(deg_to_rad(222)) * 9.2)], 5)


# ====================================================================== the organ room

func _build_organ() -> void:
	var r: Room = enter("organ")
	r.back = Vector3(-18.8, D3 + 0.3, 0)
	var o := ORG
	# three flutes, all on the floor: [mouth, far end, holes along it]. (The third used to stand on a balcony that
	# she rode the first one's breath up to; the next room is all riding, and this one is all listening.)
	_flute(0, o + Vector3(-6.6, 0.75, 5.6), o + Vector3(8.0, 0.75, 5.6), [0.14, 0.40, 0.66, 0.92], 5.0)
	_flute(1, o + Vector3(-8.6, 0.75, 3.4), o + Vector3(-7.4, 0.75, -6.4), [0.14, 0.40, 0.66, 0.92], 6.0)
	_flute(2, o + Vector3(9.0, 0.75, -2.5), o + Vector3(4.4, 0.75, -7.2), [0.10, 0.37, 0.64, 0.91], 4.0)
	# one cover of the second flute is in bits
	var h: Vector3 = _hole(1, 2)
	b_lid = broken("flute_lid", h + Vector3(0, 0.42, 0))
	b_lid.centre = Vector3(0, 0.1, 0)
	b_lid.reach = 7.0
	piece(b_lid, MeshKit.column([[0.0, 0.42, 0.42], [0.10, 0.40, 0.40], [0.16, 0.24, 0.24]], 14), clay(Color(0.96, 0.80, 0.56)), Vector3.ZERO)
	piece(b_lid, MeshKit.tube(PackedVector3Array([Vector3(-0.12, 0.14, 0), Vector3(-0.08, 0.28, 0), Vector3(0.08, 0.28, 0), Vector3(0.12, 0.14, 0)]), _same(0.035, 4), 6), brass(), Vector3.ZERO)
	for k in 4:
		_part(b_lid.ruin, MeshKit.gem(3 + k % 2, 0.16, 0.05, 0.05, 0.03), clay(Color(0.96, 0.80, 0.56)), Vector3(0.62 + 0.18 * (k % 2), -1.12, -0.4 + k * 0.26))
	b_lid.mended.connect(func(_on: bool) -> void: _blow_flutes())
	# the door, and over it the chord it wants, in three glasses
	chord_door = way_door("organ", "gust", not done("chord"), 0.3)
	var dt: Transform3D = on_wall("organ", 270, 0.75, 4.4)
	for k in 3:
		_glass(dt * Vector3(-1.5 + k * 1.5, 0.0, 0), k, dt.basis.get_euler().y, CHORD[k], true)
	carving(o + Vector3(-3.4, 0, -6.9), 0.3, T_ORGAN, "Read how it goes")
	_light(o + Vector3(0, 8.0, 0), Color(0.80, 1.0, 0.94), 3.6, 18.0)
	_light(o + Vector3(-6, 3.0, 4), Color(1.0, 0.80, 0.56), 2.0, 9.0)
	_light(o + Vector3(6, 3.4, -4), Color(1.0, 0.84, 0.60), 2.0, 9.0)
	dress_room("organ", 7, [spot("organ", 350, 0), spot("organ", 334, 0), spot("organ", 318, 0), spot("organ", 302, 0), spot("organ", 30, 0), spot("organ", 60, 0), spot("organ", 90, 0), spot("organ", 180, 0), spot("organ", 200, 0)])
	pots([spot("organ", 128, 1.4), spot("organ", 134, 1.5)])
	_say("organ", "The whole room is one giant organ.\n---\nFlick: \"Can we play it?\"")
	_blow_flutes()


## The three colours of the three flutes, so that a glass can be told for its flute.
func _flute_clay(i: int) -> ShaderMaterial:
	return clay([Color(0.84, 0.36, 0.22), Color(0.94, 0.70, 0.30), Color(0.30, 0.46, 0.74)][i])


func _flute(i: int, a: Vector3, b: Vector3, holes: Array, high: float) -> void:
	var d: Vector3 = b - a
	var m := _flute_clay(i)
	var body := StaticBody3D.new()
	_root.add_child(body)
	_part(_root, MeshKit.tube(PackedVector3Array([a - d.normalized() * 1.0, a - d.normalized() * 0.45, a, a.lerp(b, 0.5), b, b + d.normalized() * 0.25]), [0.72, 0.50, 0.40, 0.40, 0.40, 0.18], 16), m, Vector3.ZERO)
	for k in 6:
		_part(_root, loop(0.42, 0.42, Vector2(0.04, 0.06), 18, 5), brass(), a.lerp(b, (k + 0.02) / 5.0)).basis = Basis(Quaternion(Vector3.UP, d.normalized()))
	for k in 5:
		var p: Vector3 = a.lerp(b, k / 4.0)
		_part(_root, MeshKit.tube(PackedVector3Array([p + Vector3(0, -0.75, 0) + d.normalized() * 0.3, p + Vector3(0, -0.36, 0), p + Vector3(0, -0.75, 0) - d.normalized() * 0.3]), [0.07, 0.09, 0.07], 6), pole(), Vector3.ZERO)
	var cs := WorldProps.collider(body, Vector3(0.80, 0.86, d.length() + 1.2), (a + b) * 0.5 + Vector3(0, -0.32, 0))
	cs.rotation.y = atan2(d.x, d.z)
	var f: Dictionary = {"open": [true, false, true, false], "winds": [], "its": [], "lids": [], "at": [], "ball": null, "high": high}
	if i == 1:
		f["open"] = [true, false, true, true]
	flutes.append(f)
	for k in 4:
		var p: Vector3 = a.lerp(b, float(holes[k]))
		(f["at"] as Array).append(p)
		_part(_root, MeshKit.column([[0.30, 0.34, 0.34], [0.46, 0.40, 0.40], [0.50, 0.36, 0.36], [0.44, 0.27, 0.27], [0.36, 0.01, 0.01]], 16), m, p)
		_part(_root, MeshKit.column([[0.425, 0.27, 0.27], [0.43, 0.01, 0.01]], 14), soot_mat(), p)
		var lid := Node3D.new()
		lid.position = p + Vector3(0, 0.47, 0)
		_root.add_child(lid)
		if not (i == 1 and k == 2):
			_part(lid, MeshKit.column([[0.0, 0.42, 0.42], [0.10, 0.40, 0.40], [0.16, 0.24, 0.24]], 14), clay(Color(0.96, 0.80, 0.56)), Vector3.ZERO)
			_part(lid, MeshKit.tube(PackedVector3Array([Vector3(-0.12, 0.14, 0), Vector3(-0.08, 0.28, 0), Vector3(0.08, 0.28, 0), Vector3(0.12, 0.14, 0)]), _same(0.035, 4), 6), brass(), Vector3.ZERO)
		(f["lids"] as Array).append(lid)
		var w := Wind.new(Vector3(2.0, high, 2.0), Vector3(0, 7.0, 0))
		w.position = p + Vector3(0, high * 0.5 + 0.2, 0)
		w.on = false
		w.strength = 0.0
		_root.add_child(w)
		(f["winds"] as Array).append(w)
		var it := Interactable.new("", 1.75, _touch_hole.bind(i, k))
		it.position = p + Vector3(0, 0.4, 0)
		_root.add_child(it)
		(f["its"] as Array).append(it)
		if i == 1 and k == 2:
			it.enabled = false
	# its glass, beside its mouth
	var side: Vector3 = d.normalized().cross(Vector3.UP)
	if side.dot(ORG - a) < 0.0:
		side = -side
	var at_: Vector3 = a - d.normalized() * 0.2 + side * 0.95 - Vector3(0, 0.75, 0)
	_glass(at_ + Vector3(0, 0.55, 0), i, atan2(side.x, side.z), 0, false)
	var st := StaticBody3D.new()
	st.position = at_
	_root.add_child(st)
	_part(st, MeshKit.column([[0.0, 0.26, 0.26], [0.1, 0.16, 0.16], [0.5, 0.12, 0.12], [0.58, 0.20, 0.20]], 12), m, Vector3.ZERO)
	WorldProps.cyl(st, 0.24, 2.0)


func _hole(i: int, k: int) -> Vector3:
	return flutes[i]["at"][k]


## A tall glass with five marks and a ball in it: how high the ball stands is the note.
func _glass(at: Vector3, i: int, yaw: float, note: int, carved: bool) -> void:
	var g := Node3D.new()
	g.position = at
	g.rotation.y = yaw
	_root.add_child(g)
	var glassy := _mat("tube_glass", func() -> ShaderMaterial: return Mats.toon(Color(0.10, 0.22, 0.25), {"outline": 0.0, "spec": 0.9, "rim": 1.0, "rim_color": Color(0.8, 1.0, 1.0)}))
	_part(g, MeshKit.round_box(Vector3(0.46, 1.62, 0.10), 0.05), glassy, Vector3(0, 0.78, -0.07))
	for sx: float in [-1.0, 1.0]:
		_part(g, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.25, 0, 0), Vector3(sx * 0.25, 1.58, 0)]), [0.045, 0.045], 6), brass(), Vector3.ZERO)
	for k in 5:          # (the lowest is silence)
		var y: float = 0.14 + k * 0.33
		_part(g, MeshKit.round_box(Vector3(0.50 if k == 0 else 0.42, 0.035, 0.05), 0.01), brass(), Vector3(0, y - 0.15, 0.0))
	var ball := _part(g, _ball, glow_mat("pith%d" % i, [Color(1.0, 0.36, 0.20), Color(1.0, 0.78, 0.28), Color(0.40, 0.62, 1.0)][i], 1.1), Vector3(0, 0.16 + note * 0.33, 0.06), Vector3.ONE * 0.135)
	if not carved:
		flutes[i]["ball"] = ball
	else:
		_part(g, MeshKit.round_box(Vector3(0.62, 0.18, 0.16), 0.05), _flute_clay(i), Vector3(0, 1.68, 0))
		_part(g, MeshKit.round_box(Vector3(0.62, 0.18, 0.16), 0.05), _flute_clay(i), Vector3(0, -0.10, 0))


func _touch_hole(i: int, k: int) -> void:
	var f: Dictionary = flutes[i]
	f["open"][k] = not bool(f["open"][k])
	Sfx.play("pop", -7.0, 1.3 if bool(f["open"][k]) else 0.8)
	_blow_flutes()


func _is_open(i: int, k: int) -> bool:
	if i == 1 and k == 2:
		return b_lid == null or not b_lid.on
	return bool(flutes[i]["open"][k])


## The hole the air comes out of (0 nearest the mouth), or -1 if there is none open.
func first_open(i: int) -> int:
	for k in 4:
		if _is_open(i, k):
			return k
	return -1


## The note it sounds: 4 for the nearest hole, down to 1 for the furthest; 0 is silence.
func note(i: int) -> int:
	var k: int = first_open(i)
	return 0 if k < 0 else 4 - k


func _blow_flutes() -> void:
	if flutes.size() < 3:
		return
	for i in 3:
		var f: Dictionary = flutes[i]
		var at: int = first_open(i)
		for k in 4:
			var w: Wind = f["winds"][k]
			if w.on != (k == at):
				w.on = k == at
				if w.on and _live:
					Sfx.play("ring", -9.0, 0.5 + 0.18 * note(i))
			var lid: Node3D = f["lids"][k]
			var p: Vector3 = (f["at"][k] as Vector3) + Vector3(0, 0.47, 0)
			var off: Vector3 = Vector3(0, -0.86, 0) + (Vector3(0.0, 0, -0.95) if i == 0 else (Vector3(0.95, 0, 0) if i == 1 else Vector3(-0.95, 0, 0)))
			lid.position = p + (off if _is_open(i, k) else Vector3.ZERO)
			(f["its"][k] as Interactable).prompt = "Put the cover on" if _is_open(i, k) else "Take the cover off"
		var ball: MeshInstance3D = f["ball"]
		var y: float = 0.16 + note(i) * 0.33
		if ball.is_inside_tree() and _live:
			create_tween().tween_property(ball, "position:y", y, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			ball.position.y = y
	if _live and not done("chord") and note(0) == CHORD[0] and note(1) == CHORD[1] and note(2) == CHORD[2]:
		mark("chord")
		for i in 3:
			Sfx.play("bell", -6.0, 0.6 + 0.2 * CHORD[i])
		Reveal.show(self, chord_door.global_position, func() -> void: _move_door(chord_door, true))
		tell("Flick: \"That was so loud! I could feel it in my feet!\"")


# ====================================================================== the gust room

func _build_gust() -> void:
	var r: Room = enter("gust")
	r.back = Vector3(-28, D3 + 0.3, -22.0)
	# three pipes of three heights. Each blows for a breath, and hands it on.
	for e: Array in [[Vector3(-34.2, 0.0, -29.0), 0.0, 6.6, 0.0], [Vector3(-29.6, 4.0, -36.6), 4.0, 6.4, 1.7], [Vector3(-21.8, 7.2, -33.4), 7.2, 7.0, 3.4]]:
		var at: Vector3 = e[0]
		var base := Vector3(at.x, D3, at.z)
		var tall: float = e[1]
		if tall > 0.0:
			var b := StaticBody3D.new()
			b.position = base
			_root.add_child(b)
			_part(b, MeshKit.column([[0.0, 1.35, 1.35], [0.4, 1.0, 1.0], [1.0, 0.86, 0.86], [tall - 0.6, 0.90, 0.90], [tall, 1.12, 1.12], [tall - 0.02, 0.90, 0.90], [tall - 0.5, 0.75, 0.75], [tall - 0.51, 0.01, 0.01]], 20), clay([Color(0.94, 0.70, 0.30), Color(0.30, 0.46, 0.74)][int(tall > 5.0)]), Vector3.ZERO)
			for k in int(tall / 1.3):
				_part(b, loop(0.92, 0.92, Vector2(0.05, 0.08), 24, 5), brass(), Vector3(0, 0.9 + k * 1.3, 0))
			WorldProps.cyl(b, 1.0, tall - 0.2)
		var w: Wind
		if tall == 0.0:
			var v := vent(base, 1.5, float(e[2]), 7.0, true)
			w = v.wind
		else:
			w = Wind.new(Vector3(3.4, float(e[2]), 3.4), Vector3(0, 7.5, 0))
			w.position = base + Vector3(0, tall + float(e[2]) * 0.5 - 0.3, 0)
			_root.add_child(w)
		w.pulse = Vector2(2.4, 2.7)
		w.phase = -float(e[3])
		gusts.append(w)
		for k in 3:
			var a: float = k * TAU / 3.0
			streamer(base + Vector3(cos(a) * 1.1, tall + 0.1, sin(a) * 1.1), 1.4, [RUST, GOLDEN, CREAM][k], CREAM, 0.16)
	balcony("gust", 196, 226, 3.0, 4.6)
	balcony("gust", 330, 378, 3.4, 10.4, 1.8)
	chest_k4 = key_chest(spot("gust", 358, 1.5, 10.4), -PI * 0.5, false, "k4")
	carving(Vector3(-24.4, D3, -22.6), -0.6, "THE THREE WINDS\n\nThey blow in turn: ONE, TWO, THREE.", "Read the board")
	_light(GUST + Vector3(0, 9.0, 0), Color(0.80, 1.0, 0.94), 3.4, 18.0)
	_light(GUST + Vector3(0, 3.0, 4), Color(1.0, 0.82, 0.58), 2.0, 10.0)
	dress_room("gust", 7, [spot("gust", 354, 0), spot("gust", 210, 0)])
	pots([spot("gust", 40, 1.4), spot("gust", 48, 1.4), spot("gust", 130, 1.4)])
	_pack("gust", "gust", [["u", Vector3(-25, D3 + 0.2, -30)], ["m", Vector3(-30, D3 + 3.4, -28)]])


# ====================================================================== the works

## How high the roof of a domed room is over a spot in it.
func _roof_over(id: String, p: Vector3) -> float:
	var r: Nook = nook(id)
	var f: float = pow(absf(p.x - r.c.x) / r.rx, r.p) + pow(absf(p.z - r.c.z) / r.rz, r.p)
	return r.c.y + r.h * 0.60 + r.h * 0.40 * sqrt(maxf(0.0, 1.0 - pow(minf(f, 1.0), 2.0 / r.p)))


func _wheel_z(k: int) -> float:
	return -5.4 + 3.6 * k


## The way each wheel's drive goes, in (x, z) about the middle of the room, and how high it hangs.
func _drive_path(k: int) -> PackedVector2Array:
	match k:
		0:
			return PackedVector2Array([Vector2(8.0, -5.4), Vector2(3.6, -5.4), Vector2(3.6, 2.4), Vector2(-3.4, 2.4), Vector2(-3.4, 5.6), Vector2(-7.4, 5.6)])
		1:
			return PackedVector2Array([Vector2(8.0, -1.8), Vector2(1.0, -1.8), Vector2(1.0, 6.9), Vector2(-3.0, 6.9)])
		2:
			return PackedVector2Array([Vector2(8.0, 1.8), Vector2(-1.4, 1.8), Vector2(-1.4, -5.6), Vector2(-7.4, -5.6)])
	return PackedVector2Array([Vector2(8.0, 5.4), Vector2(5.6, 5.4), Vector2(5.6, -7.0), Vector2(-3.0, -7.0)])


func _build_works() -> void:
	var r: Room = enter("works")
	r.back = Vector3(19.0, D3 + 0.3, 0)
	way_lock("shaft3", "works", "l_works", 0.45)
	var o := WORK
	var steel_ := _mat("shaftrod", func() -> ShaderMaterial: return Mats.toon(Color(0.86, 0.60, 0.26), {"color2": Color(1.0, 0.82, 0.48), "gradient": 1.0, "outline": 0.010, "spec": 0.8}))
	for k in 4:
		var y: float = 3.5 + 0.62 * k
		var path: PackedVector2Array = _drive_path(k)
		var parts: Array = []
		# the wheel: four small sails on a stand, with a window to the canyon behind it
		var z: float = _wheel_z(k)
		var b := StaticBody3D.new()
		b.position = o + Vector3(8.6, 0, z)
		_root.add_child(b)
		_part(b, MeshKit.tube(PackedVector3Array([Vector3(0.1, 0, -0.5), Vector3(0, 1.5, 0), Vector3(0.1, 0, 0.5)]), [0.09, 0.08, 0.09], 6), pole(), Vector3.ZERO)
		WorldProps.cyl(b, 0.45, 2.0)
		var wh := Node3D.new()
		wh.position = o + Vector3(8.35, 1.5, z)
		_root.add_child(wh)
		_part(wh, loop(0.62, 0.62, Vector2(0.05, 0.06), 28, 6), brass(), Vector3.ZERO).rotation.z = PI * 0.5
		for j in 5:
			var a: float = TAU * j / 5.0
			var fin := _part(wh, poly_mesh(PackedVector2Array([Vector2(0.12, 0.03), Vector2(0.86, 0.06), Vector2(0.80, 0.42), Vector2(0.24, 0.20)]), 0.05), cloth([RUST, CREAM, GOLDEN, BLUE][k]), Vector3(-0.02, 0, 0))
			fin.basis = Basis(Vector3.RIGHT, a) * Basis(Vector3.UP, PI * 0.5)
		_wheels.append(wh)
		parts.append([wh, 1.0, Vector3.RIGHT])
		var it := Interactable.new("", 1.6, _turn_wheel.bind(k))
		it.position = o + Vector3(7.4, 1.0, z)
		_root.add_child(it)
		wheel_its.append(it)
		# up from the wheel, along under the roof, round its corners, and down to what it drives
		var top := o + Vector3(8.0, y, z)
		parts.append([_rod(o + Vector3(8.0, 1.5, z), top, steel_), 1.0, Vector3.UP])
		var pairs: int = PAIRS[k]
		var sense := 1.0
		var legs: int = path.size() - 1
		var put := 0
		for s in legs:
			var pa: Vector3 = o + Vector3(path[s].x, y, path[s].y)
			var pb: Vector3 = o + Vector3(path[s + 1].x, y, path[s + 1].y)
			var rod: Node3D
			if put < pairs and pa.distance_to(pb) > 2.6:
				# a pair of cogs, side by side, half-way along: what comes in on one goes out on the other
				put += 1
				var mid: Vector3 = pa.lerp(pb, 0.5)
				var dir: Vector3 = (pb - pa).normalized()
				var side: Vector3 = Vector3(0, -0.62, 0)
				parts.append([_rod(pa, mid - dir * 0.05, steel_), sense, dir])
				parts.append([_cog_at(mid - dir * 0.16, dir, 0.36), sense, dir])
				sense = -sense
				parts.append([_cog_at(mid - dir * 0.16 + side, dir, 0.36), sense, dir])
				parts.append([_rod(mid - dir * 0.3 + side, mid + dir * 0.5 + side, steel_), sense, dir])
				_part(_root, MeshKit.tube(PackedVector3Array([mid + dir * 0.44 + side * 1.12, mid + dir * 0.44 - side * 0.12]), [Vector2(0.10, 0.03), Vector2(0.10, 0.03)], 5), oak(), Vector3.ZERO)          # (a belt brings it up to the line again: it does not turn it about)
				rod = _rod(mid + dir * 0.40, pb, steel_)
			else:
				rod = _rod(pa, pb, steel_)
			parts.append([rod, sense, (pb - pa).normalized()])
			if s < legs - 1:
				_part(_root, MeshKit.blob(3, 0.05, 1.0), brass(), pb, Vector3.ONE * 0.24)          # a corner, in its case
			for q: float in [0.2, 0.8]:
				var h: Vector3 = pa.lerp(pb, q)
				_part(_root, MeshKit.tube(PackedVector3Array([h + Vector3(0, 0.08, 0), Vector3(h.x, _roof_over("works", h) + 0.2, h.z)]), [0.03, 0.03], 4), pole(), Vector3.ZERO)
		var end: Vector3 = o + Vector3(path[legs].x, 0, path[legs].y)
		parts.append([_rod(end + Vector3(0, y, 0), end + Vector3(0, 1.5, 0), steel_), sense, Vector3.UP])
		_machine(DRIVES[k], end, parts, sense)
		_lines.append(parts)
	carving(o + Vector3(-6.0, 0, -2.6) + Vector3(0, 0, 0.0), PI * 0.5 - 0.5, T_WORKS, "Read the notice")
	_light(o + Vector3(-4, 5.6, 0), Color(1.0, 0.82, 0.50), 3.4, 14.0)
	_light(o + Vector3(6, 3.4, 0), Color(1.0, 0.90, 0.70), 2.6, 12.0)
	dress_room("works", 7, [spot("works", 0, 0), spot("works", 30, 0), spot("works", 330, 0), spot("works", 215, 0), spot("works", 145, 0), spot("works", 105, 0), spot("works", 255, 0)])
	_say("works", "There are four wheels at the far end and four machines at this end, with a lot of belts and cogs in between.")
	# sticks from the old nests, playing catch with a coal out of the works' own fire
	_pack("works", "works", [["c", o + Vector3(3, 0.3, 0)], ["t", o + Vector3(-1.5, 0.1, -3)], ["m", o + Vector3(1, 3.2, 2)]])
	_pack("works2", "works", [["vane", o + Vector3(1.5, 0.1, 0.5)]], once_down("works", 1))
	_show_wheels()


## A turning rod from a to b, striped so that it can be seen to turn.
func _rod(a: Vector3, b: Vector3, m: Material) -> Node3D:
	var n := Node3D.new()
	n.position = a
	var d: Vector3 = b - a
	n.basis = Basis(Quaternion(Vector3.UP, d.normalized())) if d.normalized().dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)
	_root.add_child(n)
	_part(n, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, d.length(), 0)]), [0.055, 0.055], 8), m, Vector3.ZERO)
	var pins: Array = []
	for k in maxi(1, int(d.length() / 0.9)):
		pins.append([MeshKit.round_box(Vector3(0.30, 0.05, 0.05), 0.015), Transform3D(Basis(Vector3.UP, k * 0.8), Vector3(0, 0.45 + k * 0.9, 0))])
	_part(n, bunch(pins), cloth(CREAM), Vector3.ZERO)
	return n


func _cog_at(at: Vector3, dir: Vector3, rad: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.basis = Basis(Quaternion(Vector3.BACK, dir)) if dir.dot(Vector3.BACK) > -0.999 else Basis(Vector3.UP, PI)
	_root.add_child(n)
	_part(n, cog(rad, 12, 0.12), brass(), Vector3.ZERO)
	return n


## What stands at the near end of a drive.
func _machine(kind: String, at: Vector3, parts: Array, sense: float) -> void:
	var b := StaticBody3D.new()
	b.position = at
	_root.add_child(b)
	var drum := Node3D.new()
	drum.position = Vector3(0, 1.15, 0)
	b.add_child(drum)
	parts.append([drum, sense, Vector3.UP])
	WorldProps.cyl(b, 0.6, 1.5)
	_part(b, MeshKit.column([[0.0, 0.72, 0.72], [0.14, 0.66, 0.66], [0.18, 0.40, 0.40], [0.62, 0.34, 0.34], [0.68, 0.52, 0.52], [0.72, 0.50, 0.50]], 14), pole(), Vector3.ZERO)
	var plate := Node3D.new()
	var inward: Vector3 = Vector3(WORK.x, 0, WORK.z) - Vector3(at.x, 0, at.z)
	plate.rotation.y = atan2(inward.x, inward.z)
	b.add_child(plate)
	_part(plate, MeshKit.round_box(Vector3(0.98, 0.66, 0.08), 0.03, 0.02), oak(), Vector3(0, 0.66, 0.74))
	var gold := _gold
	match kind:
		"ledge":
			# a drum of cable, an arrow round it, and on its plate a ledge with two puffs of wind beyond
			_part(drum, MeshKit.column([[-0.40, 0.50, 0.50], [-0.34, 0.50, 0.50], [-0.32, 0.36, 0.36], [0.20, 0.36, 0.36], [0.22, 0.50, 0.50], [0.28, 0.50, 0.50]], 18), rope(), Vector3.ZERO)
			var arc := PackedVector3Array()
			var front: float = atan2(inward.z, inward.x)
			for i in 13:             # (sunwise, seen from above)
				var a: float = front - 1.15 + i * 0.165
				arc.append(Vector3(cos(a) * 0.46, 1.10, sin(a) * 0.46))
			_part(b, MeshKit.tube(arc, _same2(Vector2(0.03, 0.055), 13), 6, Vector3.UP), glow_mat("arrow", Color(1.0, 0.42, 0.16), 0.7), Vector3.ZERO)
			var way: Vector3 = (arc[12] - arc[11]).normalized()
			var hd := _part(b, MeshKit.gem(4, 0.17, 0.36, 0.02, 0.02), glow_mat("arrow", Color(1.0, 0.42, 0.16), 0.7), arc[12])
			hd.basis = Basis(Quaternion(Vector3.UP, way))
			_part(plate, MeshKit.round_box(Vector3(0.38, 0.07, 0.03), 0.01), gold, Vector3(-0.24, 0.52, 0.80))
			_part(plate, MeshKit.round_box(Vector3(0.10, 0.34, 0.03), 0.01), gold, Vector3(-0.40, 0.64, 0.80))
			for k in 2:
				_part(plate, MeshKit.tube(PackedVector3Array([Vector3(0.08 + k * 0.22, 0.44, 0.80), Vector3(0.03 + k * 0.22, 0.60, 0.80), Vector3(0.12 + k * 0.22, 0.74, 0.80), Vector3(0.07 + k * 0.22, 0.88, 0.80)]), [0.018, 0.024, 0.024, 0.008], 5), gold, Vector3.ZERO)
		"bell":
			_part(drum, MeshKit.column([[0.1, 0.02, 0.02], [0.12, 0.42, 0.42], [0.22, 0.38, 0.38], [0.52, 0.24, 0.24], [0.64, 0.08, 0.08], [0.72, 0.05, 0.05]], 18), brass(), Vector3.ZERO)
			_part(plate, MeshKit.column([[-0.14, 0.20, 0.02], [-0.10, 0.16, 0.02], [0.10, 0.10, 0.02], [0.17, 0.03, 0.02]], 14), gold, Vector3(0, 0.66, 0.80))
		"dust":
			_part(drum, MeshKit.column([[-0.30, 0.20, 0.20], [0.10, 0.50, 0.50], [0.34, 0.54, 0.54], [0.30, 0.42, 0.42]], 16), clay(), Vector3.ZERO)
			fluff(Vector3(0, 0.22, 0), 0.40, 9, drum)
			for k in 7:
				_part(plate, _ball, gold, Vector3(-0.24 + (k * 0.173) - floorf(k / 4.0) * 0.6, 0.78 - 0.14 * floorf(k / 4.0) - 0.05 * (k % 2), 0.80), Vector3(0.035, 0.035, 0.015))
		"trap":
			_part(drum, MeshKit.column([[-0.36, 0.40, 0.40], [0.1, 0.34, 0.34], [0.2, 0.44, 0.44]], 8), iron(), Vector3.ZERO)
			_part(plate, loop(0.17, 0.17, Vector2(0.02, 0.025), 20, 5), gold, Vector3(0, 0.66, 0.80)).rotation.x = PI * 0.5
			_part(plate, MeshKit.tube(PackedVector3Array([Vector3(-0.15, 0.51, 0.81), Vector3(0.15, 0.81, 0.81)]), [0.022, 0.022], 5), gold, Vector3.ZERO)
	_outs[kind] = at


func _turn_wheel(k: int) -> void:
	turns[k] = {0: 1, 1: -1, -1: 0}[turns[k]]
	Sfx.play("ring", -9.0, 0.9)
	_show_wheels()
	if turns[k] != 0:
		get_tree().create_timer(1.2, false).timeout.connect(_drive.bind(k, turns[k]))


func _show_wheels() -> void:
	for k in 4:
		wheel_its[k].prompt = {0: "Set the wheel turning, sunwise", 1: "Turn the wheel widdershins", -1: "Stop the wheel"}[turns[k]]


func _drive(k: int, way: int) -> void:
	if turns[k] != way:
		return
	var out: int = way * (1 if PAIRS[k] % 2 == 0 else -1)
	match DRIVES[k]:
		"ledge":
			if done("farvents"):
				return
			if out == 1:
				mark("farvents")
				_open_far(false)
				set_stage(2)
				GameState.set_objective("Two far winds are up. Look before you jump")
				tell("The rope unwinds. Far away in the canyon, two stone chimneys start to blow. The wind in the Windpipe gets stronger, too.\n---\nFlick: \"Those are way out there! Do we have to fly to them?\"")
			else:
				tell("The rope winds up the wrong way. Outside, something closes even tighter.\n---\nFlick: \"That didn't sound right.\"")
		"bell":
			Sfx.play("bell", -2.0, 1.0)
			if once("bell"):
				tell("The machine rings a bell.\n---\nFlick: \"I think that's the dinner bell. I wish there was some dinner.\"")
		"dust":
			var e: EmberPlayer = player()
			FoeKit.puff_in(self, e.global_position + Vector3(0, 2.2, 0), Color(0.72, 0.71, 0.75), 60, 3.0, 0.34)
			Sfx.play("rustle", 0.0, 0.5)
			if once("dustbin"):
				tell("A box opens above your head, and a lot of dust falls on you.\n---\nFlick: \"Yuck! Let's not turn that wheel again.\"")
		"trap":
			if here != "works":
				return                  # (she has already gone: it opens under nobody)
			Sfx.play("stone", -2.0, 0.7)
			var e: EmberPlayer = player()
			put_back(e, Vector3(19.4, D3 + 0.1, 0), false)
			FoeKit.puff_in(self, e.global_position + Vector3(0, 0.6, 0), Color(0.95, 0.90, 0.82), 24, 3.0, 0.2)
			if once("trap"):
				tell("A trapdoor opens under you. You slide down a chute, and you come out by the door.")


func _tick_works(delta: float) -> void:
	if not (here == "works" or here == "shaft3"):
		return
	for k in 4:
		if turns[k] == 0:
			continue
		for e: Array in _lines[k]:
			var n: Node3D = e[0]
			# seen from above (or from where it comes from), sunwise is the way the arrow goes
			n.global_rotate((e[2] as Vector3).normalized(), -float(turns[k]) * float(e[1]) * delta * 2.6)


# ====================================================================== the long ledge, the canyon, and the far stack

func _build_ledge() -> void:
	var r: Room = enter("ledge")
	r.back = Vector3(0, D3 + 0.3, 33.6)
	for e: Array in [[Vector3(-10.0, D3, 33.4), 4.4, RUST], [Vector3(10.4, D3, 33.0), 4.8, BLUE]]:
		mast_pole(e[0], e[1])
		streamer((e[0] as Vector3) + Vector3(0, float(e[1]) - 0.1, 0), 2.4, e[2], CREAM, 0.32)
	carving(Vector3(9.4, D3, 35.0), -0.9, T_LEDGE, "Read the board")
	basket(Vector3(-8.0, D3, 25.0), 1.1, 1)
	pots([Vector3(9.6, D3, 26.4), Vector3(10.6, D3, 27.2)])
	dress_room("ledge", 5, [])
	_light(Vector3(0, D3 + 5.0, 27), Color(1.0, 0.88, 0.70), 2.4, 16.0)
	# two chimneys of rock standing in the canyon, each with a vent on its head
	for k in 2:
		var at: Vector3 = OUT_VENTS[k]
		var ring_ := PackedVector2Array()
		for i in 33:
			var a: float = TAU * i / 32.0
			ring_.append(Vector2(at.x, at.z) + Vector2(cos(a), sin(a)) * (3.6 + 0.3 * sin(a * 3.0 + k)))
		cliff(ring_, at.y, at.y - 52.0, Vector2(at.x, at.z), -0.9, "canyon")
		var poly := PackedVector2Array()
		for i in 32:
			poly.append(ring_[i])
		slab([poly], at.y, 0.6, rings("canyon", Vector2(at.x, at.z)))
		var v := vent(at, 2.6, [22.0, 27.0][k], 7.5, false)
		v.wind.size.x = 6.4
		v.wind.size.z = 6.4
		if k == 0:
			v.wind.pulse = Vector2(4.4, 2.4)
		far_vents.append(v)
		for i in 4:
			var a: float = TAU * i / 4.0 + 0.4
			streamer(at + Vector3(cos(a) * 3.0, 0.3, sin(a) * 3.0), 2.6, [RUST, GOLDEN][k], CREAM, 0.34)
	# between them the canyon's own wind goes straight across
	cross_wind = Wind.new(Vector3(7, 24, 46), Vector3(0, 0, 6.5))
	cross_wind.position = Vector3(26.5, 27, 60)
	_root.add_child(cross_wind)
	_say("ledge", "You can see the whole canyon from here. There are two tall chimneys of rock on the left. Far behind them, even higher up, there is a rock with a post on top.\n---\nFlick: \"That's the Last Perch,\" he says, very quietly.")


func _open_far(at_once: bool) -> void:
	for v in far_vents:
		v.set_open(true, at_once)


func _build_stack() -> void:
	var r: Room = enter("stack")
	r.back = STACK + Vector3(0, 0.3, 0)
	var c := STACK
	# a post rubbed smooth, a hundred small marks on it, and the line of the weather kite hung up out of the damp
	var b := StaticBody3D.new()
	b.position = c + Vector3(-2.6, 0, 1.0)
	_root.add_child(b)
	_part(b, MeshKit.column([[0.0, 0.42, 0.42], [0.2, 0.30, 0.30], [1.4, 0.24, 0.24], [2.5, 0.26, 0.26], [2.7, 0.34, 0.34], [2.8, 0.10, 0.10]], 12), pole(), Vector3.ZERO)
	WorldProps.cyl(b, 0.34, 2.7)
	var marks: Array = []
	for k in 26:
		var a: float = k * 0.9 - 1.2
		var y: float = 0.5 + 0.07 * k
		for j in 3:
			marks.append([MeshKit.round_box(Vector3(0.025, 0.12, 0.02), 0.008), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, (j - 1) * 0.5), Vector3(sin(a) * 0.255, y, cos(a) * 0.255) + Basis(Vector3.UP, a) * Vector3((j - 1) * 0.04, 0, 0))])
	_part(b, bunch(marks), soot_mat(), Vector3.ZERO)
	_line_node = Node3D.new()
	_line_node.position = c + Vector3(2.4, 0, 1.2)
	_root.add_child(_line_node)
	_part(_line_node, MeshKit.column([[0.0, 0.40, 0.40], [0.1, 0.30, 0.30], [0.8, 0.22, 0.22], [0.9, 0.34, 0.34]], 11), stone("canyon"), Vector3.ZERO)
	var keep: Node3D = _root
	var hank := Node3D.new()
	hank.position = Vector3(0, 0.95, 0)
	_line_node.add_child(hank)
	_part(hank, MeshKit.column([[0.0, 0.12, 0.12], [0.03, 0.30, 0.30], [0.08, 0.30, 0.30], [0.10, 0.15, 0.15], [0.42, 0.15, 0.15], [0.44, 0.30, 0.30], [0.49, 0.30, 0.30], [0.52, 0.1, 0.1]], 16), brass(), Vector3.ZERO)
	_part(hank, MeshKit.column([[0.10, 0.25, 0.25], [0.26, 0.27, 0.27], [0.42, 0.25, 0.25]], 16), glow_mat("goldline", Color(1.0, 0.78, 0.30), 0.35), Vector3.ZERO)
	_root = keep
	_line_node.set_meta("hank", hank)
	line_it = Interactable.new("Take the reel of golden line", 2.0, func() -> void:
		if done("line"):
			return
		mark("line")
		line_it.enabled = false
		hank.visible = false
		Sfx.play("item", -5.0)
		tell("This is the golden string for the weather kite. The label says: PLEASE BRING IT BACK.\n---\nYou feel Flick moving around in your hair. Then he falls onto your shoulder.\n---\nFlick: \"Don't look! I was just practicing something.\"")
		_what_next())
	line_it.position = c + Vector3(2.4, 1.0, 0.0)
	_root.add_child(line_it)
	carving(c + Vector3(-0.2, 0, 3.2), PI, T_PERCH, "Read the board")
	mast_pole(c + Vector3(4.8, 0, 3.0), 4.2)
	streamer(c + Vector3(4.8, 4.1, 3.0), 2.6, GOLDEN, CREAM, 0.34)
	spill([c + Vector3(-4.6, 0.3, -2.0), c + Vector3(-4.0, 0.3, -3.0), c + Vector3(4.6, 0.3, -2.4)], 5)
	_light(c + Vector3(0, 3.6, 0), Color(1.0, 0.90, 0.72), 2.0, 11.0)


func _what_next() -> void:
	if done("line") and done("kite"):
		GameState.set_objective("You have the weather kite and its string")
	elif done("line"):
		GameState.set_objective("The string is found. Now for the weather kite")
	elif done("kite"):
		GameState.set_objective("The weather kite is found. Now for its string")


## The canyon does not let anybody fall far.
func _tick_open(ember: EmberPlayer) -> void:
	if not here in ["doorstep", "ledge", "stack", "cloud", "spur", "quiet", "kites"]:
		return
	var p: Vector3 = ember.global_position
	var floor_: float = {"doorstep": -7.0, "ledge": 6.0, "stack": 6.0, "cloud": 24.0, "spur": 24.0, "quiet": D3 - 5.0, "kites": -40.0}[here]
	if p.y < floor_ and room_at(p) == "" and not ember.hatching:
		# (the Quiet Room has no wind in it: there it is a well inside the house that she has gone down)
		whisk(ember, "You fall a long way down into the dark. Then a cold draft lifts you up and puts you back." if here == "quiet" else "You fall, but the wind from the canyon catches you and carries you back.\n---\nFlick: \"The wind caught us! That was lucky. Let's not do that again.\"")


# ====================================================================== the becalmed rooms

func _build_bunks() -> void:
	var r: Room = enter("bunks")
	r.back = Vector3(0, D3 + 0.3, -17.4)
	still_air(Vector3(0, D3 + 3.5, -28), Vector3(8, 5, 12), 130, 5)
	# two curtains of old sail, hung the whole width of the place: one to go over, and then one to go under
	for e: Array in [[-25.4, -2.0, 4.4], [-31.0, 2.7, 9.0]]:
		var z: float = e[0]
		var wide: float = 8.6
		var b := StaticBody3D.new()
		b.position = Vector3(0, D3 + (float(e[1]) + float(e[2])) * 0.5, z)
		_root.add_child(b)
		WorldProps.collider(b, Vector3(wide * 2.0, float(e[2]) - float(e[1]), 0.3), Vector3.ZERO)
		for k in 5:
			sail(_root, Vector3(-6.9 + k * 3.45, D3 + float(e[2]), z + 0.06 * (k % 2)), 4.1, float(e[2]) - float(e[1]) + 0.35, Color(0.60, 0.60, 0.63) if k % 2 == 0 else Color(0.50, 0.51, 0.55), 0.12, 0.0, false)
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(-9, D3 + float(e[2]) + 0.06, z), Vector3(0, D3 + float(e[2]) + 0.14, z), Vector3(9, D3 + float(e[2]) + 0.06, z)]), [0.12, 0.14, 0.12], 8), pole_grey(), Vector3.ZERO)
	# hammocks in tiers along both sides, all of them made up, nobody in them
	for sx: float in [-1.0, 1.0]:
		for k in 2:
			for y: float in [1.4, 3.4]:
				hammock(Vector3(sx * 7.4, D3 + y + 0.7, -18.6 - k * 2.6 + 0.0) if k == 0 else Vector3(sx * 7.0, D3 + y + 0.7, -36.0), Vector3(sx * 4.2, D3 + y + 0.7, -16.6) if k == 0 else Vector3(sx * 4.0, D3 + y + 0.7, -39.2), 0.42, Color(0.62, 0.62, 0.65))
	carving(Vector3(2.9, D3, -17.8), -0.4, "PLEASE BE QUIET\n\nPeople are sleeping here.\n\n(Someone else has written underneath, in grey:)\nSTAY ASLEEP.", "Read the board")
	_light(Vector3(0, D3 + 5.6, -19), Color(0.82, 0.86, 1.0), 2.0, 12.0)
	_light(Vector3(0, D3 + 5.6, -28), Color(0.78, 0.82, 1.0), 1.8, 12.0)
	_light(Vector3(0, D3 + 5.0, -38), Color(0.82, 0.86, 1.0), 2.0, 12.0)
	fluff(Vector3(-4.6, D3, -17.8), 1.2, 81)
	fluff(Vector3(3.8, D3, -38.0), 1.3, 82)
	dress_room("bunks", 5, [Vector3(-9, 0, -24), Vector3(9, 0, -24), Vector3(-9, 0, -30), Vector3(9, 0, -30), Vector3(7, 0, -18), Vector3(-7, 0, -18), Vector3(7, 0, -37), Vector3(-7, 0, -37)])
	_say("bunks", "There is no wind in here at all.\n\nThe dust hangs in the air and does not move. Even your footsteps sound strange.\n---\nFlick, whispering: \"It's too quiet. Even my feathers won't move.\"")
	_pack("bunks", "bunks", [["L", Vector3(-3.0, D3 + 0.1, -18.2)]])
	_pack("bunks2", "bunks", [["L", Vector3(-3.4, D3 + 0.1, -38.6)]], func() -> bool: return player().global_position.z < -34.0, true)


func _build_quiet() -> void:
	var r: Room = enter("quiet")
	r.back = Vector3(0, D3 + 0.3, -48.6)
	var c: Vector3 = r.c
	still_air(c + Vector3(0, 3.6, 0), Vector3(9, 4.6, 8), 130, 5)
	# the middle of the floor has gone. A mast used to stand in it, with a crow's nest.
	# (The hole is lined, and dark at the bottom: without that it showed the rooms and the cliff outside, hanging in nothing.)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.085, 0.07, 0.08)
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark.disable_fog = true
	_part(_root, MeshKit.tube(PackedVector3Array([c + Vector3(0, -12.0, 0), c + Vector3(0, -8.0, 0), c + Vector3(0, -0.5, 0)]), [2.4, 5.4, 5.74], 36, Vector3.RIGHT, true, false), dark, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b_mast = broken("quiet_mast", c + Vector3(0, -3.0, 0))
	b_mast.centre = Vector3(0, 4.6, 0)
	b_mast.reach = 13.0
	for k in 5:
		piece(b_mast, MeshKit.column([[0.0, 0.34, 0.34], [0.55, 0.30, 0.30], [1.08, 0.33, 0.33]], 10), pole_grey(), Vector3(0, k * 1.05, 0))
	piece(b_mast, MeshKit.column([[-0.3, 0.4, 0.4], [-0.08, 1.35, 1.35], [0.0, 1.42, 1.42], [0.01, 0.01, 0.01]], 18), pole_grey(), Vector3(0, 5.55, 0))
	for k in 3:
		var a: float = TAU * k / 3.0
		piece(b_mast, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.3, 4.0, sin(a) * 0.3), Vector3(cos(a) * 0.8, 4.9, sin(a) * 0.8), Vector3(cos(a) * 1.2, 5.4, sin(a) * 1.2)]), _same(0.07, 3), 6), pole_grey(), Vector3.ZERO)
	WorldProps.cyl(b_mast.whole, 0.4, 5.2)
	WorldProps.cyl(b_mast.whole, 1.4, 0.3, Vector3(0, 5.27, 0))
	_part(b_mast.ruin, MeshKit.column([[-4.0, 0.34, 0.34], [1.2, 0.32, 0.32], [1.9, 0.10, 0.06]], 9), pole_grey(), Vector3.ZERO)
	# up under the roof, on a crossing of beams, something red
	var y: float = c.y + 7.9
	for k in 2:
		var a: float = k * PI * 0.5 + 0.5
		var d := Vector3(cos(a), 0, sin(a)) * 9.4
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(c.x, y - 0.42, c.z) - d, Vector3(c.x, y - 0.20, c.z), Vector3(c.x, y - 0.42, c.z) + d]), [Vector2(0.20, 0.18), Vector2(0.22, 0.2), Vector2(0.20, 0.18)], 6, Vector3.UP), pole_grey(), Vector3.ZERO)
	var top := StaticBody3D.new()
	top.position = Vector3(c.x + 3.2, y, c.z - 1.4)
	_root.add_child(top)
	WorldProps.cyl(top, 1.7, 0.3, Vector3(0, -0.3, 0))
	_part(top, MeshKit.column([[-0.30, 1.4, 1.4], [-0.06, 1.72, 1.72], [0.0, 1.66, 1.66], [0.01, 0.01, 0.01]], 20), pole_grey(), Vector3.ZERO)
	for k in 6:
		var a: float = TAU * k / 6.0
		_part(top, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 1.5, 0, sin(a) * 1.5), Vector3(cos(a) * 1.3, 1.2, sin(a) * 1.3), Vector3(cos(a) * 1.0, 1.6, sin(a) * 1.0)]), _same(0.025, 3), 4), rope(), Vector3.ZERO)
	_kite_node = Node3D.new()
	_kite_node.position = Vector3(0, 0.95, 0)
	_kite_node.rotation = Vector3(-0.30, 0.6, 0.1)
	top.add_child(_kite_node)
	_weather_kite(_kite_node, 0.85)
	_light(top.position + Vector3(0, 1.4, 1.2), Color(1.0, 0.62, 0.40), 2.4, 8.0)
	kite_it = Interactable.new("Take the weather kite", 2.3, func() -> void:
		if done("kite"):
			return
		mark("kite")
		kite_it.enabled = false
		_kite_node.visible = false
		Sfx.play("item", -5.0)
		tell("You found the weather kite. It is the only thing in here that still has any color.\n---\nThere is a cold spot on the floor where it was lying, in the shape of a hand. Something was holding on to it.")
		_what_next())
	kite_it.position = Vector3(0, 1.0, 0)
	top.add_child(kite_it)
	_light(c + Vector3(0, 5.0, 5), Color(0.82, 0.86, 1.0), 2.0, 12.0)
	_light(c + Vector3(0, 2.0, -5), Color(0.70, 0.76, 1.0), 1.6, 10.0)
	fluff(spot("quiet", 200, 1.6), 1.3, 91)
	fluff(spot("quiet", 340, 1.6), 1.2, 92)
	dress_room("quiet", 6, [])
	_say("quiet", "This is the Quiet Room. Nearly all the color has gone out of it.")
	_pack("quiet", "quiet", [["L", c + Vector3(-7.4, 0.1, 1.0)], ["L", c + Vector3(7.4, 0.1, 1.0)]])


## The weather kite: a sun with a face, and a long tail.
func _weather_kite(at: Node3D, s: float) -> void:
	var pts := PackedVector2Array()
	for k in 16:
		var a: float = TAU * k / 16.0
		pts.append(Vector2(cos(a), sin(a)) * (1.0 if k % 2 == 0 else 0.72) * s)
	_part(at, poly_mesh(pts, 0.14), paint("weather1", Color(0.96, 0.30, 0.12), {"outline": 0.0, "double_sided": true, "emission": Color(0.42, 0.10, 0.03)}), Vector3.ZERO)
	var face := PackedVector2Array()
	for k in 14:
		face.append(Vector2(cos(TAU * k / 14.0), sin(TAU * k / 14.0)) * 0.56 * s)
	_part(at, poly_mesh(face, 0.08), paint("weather2", Color(1.0, 0.82, 0.34), {"outline": 0.0, "double_sided": true, "emission": Color(0.42, 0.30, 0.08)}), Vector3(0, 0, 0.08 * s))
	var ink := soot_mat()
	for sx: float in [-1.0, 1.0]:
		_part(at, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.30, 0.10, 0.16) * s, Vector3(sx * 0.20, 0.17, 0.18) * s, Vector3(sx * 0.10, 0.10, 0.18) * s]), _same(0.025 * s, 3), 5), ink, Vector3.ZERO)
	_part(at, MeshKit.tube(PackedVector3Array([Vector3(-0.20, -0.12, 0.17) * s, Vector3(0, -0.24, 0.17) * s, Vector3(0.20, -0.12, 0.17) * s]), _same(0.025 * s, 3), 5), ink, Vector3.ZERO)
	for k in 3:
		streamer(Vector3((k - 1) * 0.22 * s, -0.85 * s, 0), 1.7 * s, [Color(1.0, 0.82, 0.34), Color(0.96, 0.30, 0.12), CREAM][k], CREAM, 0.13 * s, at)


# ====================================================================== the weather kite, and the lid

func kite_y() -> float:
	return KITE_TOP - BAND * bled()


func _build_gauge() -> void:
	# a striped pole down the brink of the Windpipe, a band to a slat, and one of the bands gold, with a hook
	enter("shaft3")
	var at := Vector3(cos(deg_to_rad(125)), 0, sin(deg_to_rad(125))) * (HOLE - 0.25)
	for k in 17:
		var y: float = KITE_TOP - BAND * k
		var gold: bool = k == HOOK
		_part(_root, MeshKit.column([[-BAND * 0.5, 0.14, 0.14], [BAND * 0.5 - 0.02, 0.14, 0.14]], 10), _gold if gold else cloth([RUST, CREAM][k % 2]), at + Vector3(0, y, 0))
		if gold:
			_part(_root, MeshKit.tube(PackedVector3Array([at + Vector3(0, y, 0), at * 0.90 + Vector3(0, y - 0.05, 0), at * 0.80 + Vector3(0, y - 0.02, 0), at * 0.77 + Vector3(0, y + 0.22, 0)]), [0.10, 0.09, 0.08, 0.03], 8), glow_mat("hook", Color(1.0, 0.76, 0.24), 0.9), Vector3.ZERO)
			_part(_root, loop(0.32, 0.32, Vector2(0.06, 0.08), 22, 6), glow_mat("hook", Color(1.0, 0.76, 0.24), 0.9), at + Vector3(0, y, 0))
			_light(at * 0.8 + Vector3(0, y + 0.4, 0), Color(1.0, 0.80, 0.36), 1.6, 5.0)
	var post := lever(Vector3(cos(deg_to_rad(125)), 0, sin(deg_to_rad(125))) * 7.7 + Vector3(0, D3, 0), PI * 0.5 - deg_to_rad(125), "Look at the kite-post", _at_post, 2.2)
	fly_it = post[0]
	weather = Node3D.new()
	weather.position = Vector3(at.x * 0.62, KITE_TOP - 16.0 * BAND, at.z * 0.62)
	weather.rotation.y = atan2(-at.x, -at.z)
	add_child(weather)
	_weather_kite(weather, 1.0)
	weather.visible = false
	_weather_line = _part(self, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -1)]), [0.02, 0.02], 5), glow_mat("goldline", Color(1.0, 0.78, 0.30), 0.35), Vector3.ZERO)
	_weather_line.visible = false
	# the pin of the lid hangs out in the middle, on nothing much
	pin_it = Interactable.new("Reach for the pin", 2.4, _reach_pin)
	pin_it.position = Vector3(5.2, D3 + 1.0, -5.2)
	pin_it.enabled = false
	_root.add_child(pin_it)
	_part(_root, MeshKit.tube(PackedVector3Array([Vector3(0, 35.0, 0), Vector3(0.05, 32.5, 0), Vector3(0, 30.6, 0)]), _same(0.03, 3), 5), rope(), Vector3.ZERO).name = "PinCord"
	_part(_root, loop(0.20, 0.20, Vector2(0.035, 0.05), 18, 6), glow_mat("hook", Color(1.0, 0.76, 0.24), 0.9), Vector3(0, 30.4, 0)).name = "PinRing"
	# the lid itself: eight leaves of sail, shut like an eye
	enter("shaft4")
	_lid = StaticBody3D.new()
	_lid.position = Vector3(0, D4, 0)
	_root.add_child(_lid)
	WorldProps.cyl(_lid, HOLE + 0.3, 0.4, Vector3(0, -0.5, 0))
	for k in 8:
		var a: float = TAU * k / 8.0
		var leaf := Node3D.new()
		leaf.position = Vector3(cos(a) * HOLE, -0.28, sin(a) * HOLE)
		leaf.rotation.y = -a
		_lid.add_child(leaf)
		var half: float = tan(PI / 8.0) * HOLE
		_part(leaf, poly_mesh(PackedVector2Array([Vector2(0.15, -half * 1.03), Vector2(0.15, half * 1.03), Vector2(-HOLE, 0.0)]), 0.25), cloth([BLUE.lerp(GREY, 0.35), CREAM.lerp(GREY, 0.3)][k % 2]), Vector3.ZERO).rotation.x = -PI * 0.5
		_part(leaf, MeshKit.tube(PackedVector3Array([Vector3(0.1, 0.05, 0), Vector3(-HOLE * 0.96, 0.10, 0)]), [0.09, 0.04], 6), pole(), Vector3.ZERO)
		_leaves.append(leaf)


func _at_post() -> void:
	if done("hooked"):
		tell("The weather kite is hanging on its hook.")
	elif done("kiteup"):
		tell("The kite is %d marks below the lid. The gold hook is at mark ten.\n\nEvery open slat in the shaft lets it sink by one." % bled())
	elif done("line") and done("kite"):
		mark("kiteup")
		_show_weather()
		GameState.set_objective("The weather kite is flying, a long way down")
		tell("You tie the golden string to the kite, hold it out over the edge, and let go.\n\nIt falls, and then the wind in the Windpipe catches it. But it stays a long way down.\n---\nFlick: \"It's flying! But it's so far down.\"")
	else:
		tell("You can fly a kite from this post, inside the Windpipe. Next to it is a pole with colored marks, and one of them is gold.\n\nThe hook for the kite is empty. The one for the string: %s." % ("it is empty too" if not done("line") else "you have the string"))


func _show_weather() -> void:
	var up: bool = done("kiteup")
	weather.visible = up
	_weather_line.visible = up
	fly_it.prompt = "Look at the kite-post"


func _tick_weather(delta: float) -> void:
	if not weather.visible:
		return
	var want: float = kite_y() if not done("hooked") else KITE_TOP - BAND * HOOK
	var y: float = weather.position.y
	weather.position.y = move_toward(y, want + 0.10 * sin(Time.get_ticks_msec() * 0.002), delta * 3.2)
	weather.rotation.z = 0.08 * sin(Time.get_ticks_msec() * 0.0013)
	var a := Vector3(cos(deg_to_rad(125)), 0, sin(deg_to_rad(125))) * 7.3 + Vector3(0, D3 + 0.9, 0)
	var b: Vector3 = weather.position + Vector3(0, -0.1, 0)
	if absf((b - a).normalized().y) < 0.995:
		_weather_line.look_at_from_position(a, b, Vector3.UP)
		_weather_line.scale = Vector3(1, 1, a.distance_to(b))
	if done("kiteup") and not done("hooked") and bled() == HOOK and absf(y - want) < 0.25:
		mark("hooked")
		pin_it.enabled = true
		Sfx.play("quest", -3.0)
		GameState.set_objective("The lid is trying to open")
		tell("CLICK! The weather kite has reached the hook, and the hook is turning.\n\nHigh above you, the lid is trying to open, but there is still a pin in it.")


## Nothing Ember can do will hold her still in the middle of nothing. But there is somebody who weighs two ounces.
func _reach_pin() -> void:
	if done("lid") or not done("hooked"):
		return
	pin_it.enabled = false
	tell("There is a ring on a string, high up in the middle of the shaft. There is nothing to stand on. You could fly up there, but you could not stay in the air long enough to pull it.\n---\nFlick does not say anything for a moment.\n---\nFlick: \"It's only three wing beats. I counted. I think I can do it.\"")
	_flick_flies()


func _flick_flies() -> void:
	var ember: EmberPlayer = player()
	while GameState.message_text != "":
		await get_tree().physics_frame
	if not is_instance_valid(ember) or not is_inside_tree():
		return
	ember.frozen = true
	ember.model.flick.visible = false
	_flick = PhoenixModel.new()
	_flick.scale = Vector3.ONE * 0.75
	add_child(_flick)
	var from: Vector3 = ember.global_position + Vector3(0, 1.7, 0)
	var to := Vector3(0, 30.35, 0)
	_flick.global_position = from
	_flick.rotation.y = atan2(to.x - from.x, to.z - from.z)
	ember.rotation.y = _flick.rotation.y
	var tw := create_tween()
	for k in 3:              # up, and nearly down again; up, and nearly down again; up
		var a: Vector3 = from.lerp(to, k / 3.0)
		var b: Vector3 = from.lerp(to, (k + 1) / 3.0)
		tw.tween_callback(func() -> void: Sfx.play("swing", -8.0, 2.0))
		tw.tween_method(func(u: float) -> void: _flap_to(a, b + Vector3(0, 0.7, 0), u), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(u: float) -> void: _flap_to(b + Vector3(0, 0.7, 0), b, u), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: Sfx.play("chirp", -2.0, 1.2))
	tw.tween_method(func(u: float) -> void: _flap_to(to, to - Vector3(0, 0.9, 0), u), 0.0, 1.0, 0.5)
	tw.tween_callback(func() -> void:
		mark("lid")
		_open_lid(false))
	tw.tween_method(func(u: float) -> void: _flap_to(to - Vector3(0, 0.9, 0), from, u), 0.0, 1.0, 1.3)
	# everybody watches
	var rig: FollowCamera = null
	for n in get_tree().get_nodes_in_group("main"):
		rig = n.get("rig") as FollowCamera
	while tw.is_running() and is_instance_valid(_flick):
		if rig != null:
			var d: Vector3 = _flick.global_position - ember.global_position - Vector3(0, 1.4, 0)
			var k: float = 1.0 - exp(-5.0 * get_process_delta_time())
			rig.yaw = lerp_angle(rig.yaw, atan2(-d.x, -d.z) + 0.42, k)       # (from beside her, or her hair is in the way)
			rig.pitch = lerpf(rig.pitch, clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.48), k)
		await get_tree().process_frame
	if not is_inside_tree():
		return
	if is_instance_valid(_flick):
		_flick.queue_free()
	if is_instance_valid(ember):
		ember.model.flick.visible = true
		ember.frozen = false
	GameState.set_objective("Go up through the lid")
	tell("Flick: \"Did you see that? DID YOU SEE THAT?\"\n---\nFlick: \"I flew! Three beats, all by myself, and no gliding!\"\n---\nYou tell him that you saw it, and that he was great.\n\nFlick: \"I'm really tired now. Can I sit in your hair for a while?\"")


func _flap_to(a: Vector3, b: Vector3, u: float) -> void:
	if _flick == null or not is_instance_valid(_flick):
		return
	_flick.global_position = a.lerp(b, u)
	for i in _flick.wings.size():
		var sx: float = 1.0 if i == 0 else -1.0
		_flick.wings[i].rotation.z = sx * (0.9 + 0.9 * sin(Time.get_ticks_msec() * 0.045))


func _open_lid(at_once: bool) -> void:
	_lid.collision_layer = 0
	for k in _leaves.size():
		var want := 1.52                       # (they fall open, and hang down round the brink like bunting)
		var small := Vector3(0.42, 1.0, 0.62)
		if at_once:
			_leaves[k].rotation.z = want
			_leaves[k].scale = small
		else:
			var tw := create_tween()
			tw.tween_property(_leaves[k], "rotation:z", want, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(k * 0.06)
			tw.parallel().tween_property(_leaves[k], "scale", small, 1.2).set_delay(k * 0.06)
	if not at_once:
		Sfx.play("flare", 0.0, 0.6)
	set_stage(3, at_once)
	for n: String in ["PinCord", "PinRing"]:
		var c: Node = R("shaft3").node.get_node_or_null(n)
		if c:
			(c as Node3D).visible = false


func _restore_pipes() -> void:
	if done("chord"):
		flutes[0]["open"] = [false, true, false, false]
		flutes[1]["open"] = [false, false, true, true]
		flutes[2]["open"] = [false, false, true, false]
		_blow_flutes()
	if done("farvents"):
		_open_far(true)
	if done("line"):
		line_it.enabled = false
		(_line_node.get_meta("hank") as Node3D).visible = false
	if done("kite"):
		kite_it.enabled = false
		_kite_node.visible = false
	if done("hooked"):
		_set_shutter(0, false, true)
		_set_shutter(2, false, true)
		weather.position.y = KITE_TOP - BAND * HOOK
	_show_weather()
	pin_it.enabled = done("hooked") and not done("lid")
	var n: int = 0
	if done("wind"):
		n = 1
	if done("farvents"):
		n = 2
	if done("lid"):
		_open_lid(true)
	else:
		set_stage(n, true)
