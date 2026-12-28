class_name UnderStairStreets
extends UnderStairKit
## The Under-Stair, top level (floor y = 18), and the great stair itself, all four floors of it.
## y 18: the Landing, Old Street (a street that was roofed over and built on, and is still a street), the Marrables'
## Parlour (whose family tree is wanted two floors down), and Tallow's shop (key 1: wings, then ash).

const TOP := 18.0
const MID := 9.0
const LOW := -9.0
const WELL := Vector3(0, 0, -48)
const RIM := 6.2                         # the hole in the middle of the stair's galleries
const OFF := PI * 0.25                   # where on the circle the stair meets every floor
const LAMP_IDS: Array[String] = ["lamp_a", "lamp_b", "lamp_c", "lamp_d"]

const T_LAND := "THE UNDER-STAIR\n\nOld Sunreach. Please talk quietly."
const T_LAND2 := "Someone has scratched a message underneath, and many people have signed it:\n\nSHE SAID SHE WOULD COME BACK AND PUT OUT THE LIGHTS."
const T_FRIEZE := "This painting shows a child, a baker, a dog, a widow and a bell ringer, all walking in the same direction.\n\nA red-haired girl in a long coat walks in front and lights all the lamps.\n---\nFlick: \"She lit all of these lamps, just for them.\""
const T_SAMPLER := "This is a picture made of wool. It shows a family.\n\nAMBROSE MARRABLE and WINIFRED\nhad three children, in this order:\nHUGO, MABEL, CLEMENCE.\n---\nHUGO married EDITH, and they had BARNABY.\nMABEL did not wed.\nCLEMENCE married OSGOOD, and they had a dog."
const T_ORDERS := "This is the shop's order book. It has the same order every day, for nine hundred years:\n\n\"All of them. Keep them lit until she comes back.\"\n---\nOn the first page, there is a note in different handwriting:\n\n\"Please keep them lit until I come back, Wick. I won't be long.\"\n---\nFlick: \"But the others said she promised to put the lights out.\"\n\nHe thinks about it.\n\nFlick: \"Then she promised both of them something different. Oh dear.\""
const T_ROPE := "This is the rope from the Dawnbell. Someone has cut it with kitchen scissors, and left a note.\n---\n\"We're sorry. The bell kept waking us up.\"\n---\nFlick: \"So that's why the bell stopped ringing! They only wanted to sleep.\""

var exit_top: Interactable
var chest_k1: Chest
var lock_well: StaticBody3D
var great_door: StaticBody3D
var great_it: Interactable
var _door_lamps: Array[Lamp] = []      # one for each great lamp, in the order the door names them
var b_flight: Broken
var sampler_it: Interactable
var orders_it: Interactable
var frieze_it: Interactable
var rope_it: Interactable


func _build_streets() -> void:
	_well()
	_landing()
	_street()
	_parlour()
	_tallows()


## Posts and a rail along a line of points. Bodies are stopped by it (not ash, not the camera).
func rail(pts: PackedVector3Array, wing: String, tall: float = 0.95) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	_root.add_child(body)
	var list: Array = []
	for i in pts.size():
		list.append([MeshKit.column([[0.0, 0.10, 0.10], [0.10, 0.07, 0.07], [tall * 0.45, 0.095, 0.095], [tall * 0.8, 0.055, 0.055], [tall, 0.08, 0.08]], 8), Transform3D(Basis.IDENTITY, pts[i])])
		if i + 1 < pts.size():
			var d: Vector3 = pts[i + 1] - pts[i]
			WorldProps.collider(body, Vector3(0.18, tall, d.length() + 0.1), (pts[i] + pts[i + 1]) * 0.5 + Vector3(0, tall * 0.5, 0), Vector3(0, atan2(d.x, d.z), 0))
	_part(_root, bunch(list), stone(wing), Vector3.ZERO)
	var top := PackedVector3Array()
	for p in pts:
		top.append(p + Vector3(0, tall + 0.03, 0))
	_part(_root, MeshKit.tube(top, _same(0.085, top.size()), 7, Vector3.UP), stone(wing), Vector3.ZERO)


## A slab of floor standing at a height, with its own edge: x0..x1, z0..z1, top at y.
func deck(x0: float, x1: float, z0: float, z1: float, y: float, thick: float, mat: Material) -> StaticBody3D:
	return slab([rect_poly(x0, x1, z0, z1)], y, thick, mat)


# ====================================================================== the great stair

func _well() -> void:
	for k in 4:
		var id := "well%d" % k
		var y: float = LOW + 9.0 * k
		var r: Room = enter(id)
		r.back = Vector3(6.4, y + 0.3, -39.4)
		if k > 0:
			var pts := PackedVector3Array()
			for i in 33:
				var a: float = OFF + 0.34 + (TAU - 0.68) * i / 32.0
				pts.append(WELL + Vector3(cos(a) * (RIM + 0.15), y, sin(a) * (RIM + 0.15)))
			if k == 3:           # (open where the plank goes out to the bell-rope)
				var post := func(deg: float) -> Vector3: return WELL + Vector3(cos(deg_to_rad(deg)) * (RIM + 0.15), y, sin(deg_to_rad(deg)) * (RIM + 0.15))
				rail(PackedVector3Array([pts[0], pts[1], post.call(81.5)]), "well")
				rail(PackedVector3Array([post.call(98.5)]) + pts.slice(4), "well")
			else:
				rail(pts, "well")
		# the stair, winding once from floor to floor
		if k > 0 and k < 3:
			_flight(y)
		for i in 3:
			var a: float = OFF + 1.3 + i * 1.9 + k
			_light(WELL + Vector3(cos(a) * 9.0, y + 4.2, sin(a) * 9.0), Color(1.0, 0.76, 0.46) if i != 1 else Color(0.60, 0.70, 1.0), 2.3, 12.0)
		for e: Array in [[1.9, 9], [3.9, 7], [5.5, 11]]:
			var a: float = float(e[0]) + k * 0.23
			if _by_door(r, r.edge(a, -1.2), 1.4):
				continue
			var at: Vector2 = r.edge(a, -1.2)
			candles(Vector3(at.x, y, at.y), e[1], k * 10 + int(e[0]), "well", false)
	enter("well0")
	b_flight = broken("flight", Vector3(WELL.x, LOW, WELL.z), 0.0, true)
	b_flight.centre = Vector3(5.2 * cos(OFF - 0.6), 6.0, 5.2 * sin(OFF - 0.6))
	b_flight.reach = 13.0
	steps_round(b_flight.whole, 4.4, 6.3, OFF, OFF + TAU, 0.0, 9.0, stone("well"))
	_underside(b_flight.whole, 0.0, true)
	var seam := PackedVector3Array()
	for i in 40:
		var a: float = OFF + TAU * i / 40.0
		seam.append(Vector3(cos(a) * (5.3 + 0.5 * sin(i * 1.7)), 9.0 * i / 40.0 + 0.26, sin(a) * (5.3 + 0.5 * sin(i * 1.7))))
	gild(b_flight, [seam])
	for e: Array in [[0.4, 1.3], [2.0, 1.0], [3.7, 1.2], [5.2, 1.1]]:
		heap(Vector3(cos(float(e[0])) * 5.0, 0, sin(float(e[0])) * 5.0), e[1], 9, int(float(e[0]) * 10.0), "well", false, b_flight.ruin)
	b_flight.mended.connect(func(on: bool) -> void:
		if on and not done("flight"):
			mark("flight")
			tell("The bottom part of the stairs goes back together. It will stay like that now."))
	# the rope that comes down from the Dawnbell, and does not get any further
	enter("well3")
	_part(_root, MeshKit.tube(PackedVector3Array([Vector3(0, TOP + 8.6, -48), Vector3(0.05, TOP + 5.0, -48), Vector3(-0.04, TOP + 2.6, -47.95), Vector3(0, TOP + 1.5, -48)]), [0.06, 0.06, 0.06, 0.075], 8), soft(Color(0.72, 0.56, 0.34)), Vector3.ZERO)
	_part(_root, MeshKit.round_box(Vector3(0.26, 0.34, 0.02), 0.01, 0.01), sign_wood(), Vector3(0, TOP + 1.8, -47.88))
	var plank := StaticBody3D.new()
	_root.add_child(plank)
	_part(plank, MeshKit.round_box(Vector3(1.3, 0.16, 5.2), 0.04, 0.03), oak(), Vector3(0, TOP - 0.02, -44.2))
	WorldProps.collider(plank, Vector3(1.3, 0.16, 5.2), Vector3(0, TOP - 0.02, -44.2))
	rope_it = Interactable.new("Look at the rope", 2.9, func() -> void: tell(T_ROPE))
	rope_it.position = Vector3(0, TOP + 1.0, -46.9)
	_root.add_child(rope_it)
	_say("well3", "The stairs go down and around, and there are hundreds of lamps. All of them are burning.\n---\nFlick: \"Who keeps all of these lamps lit?\"")
	carving(Vector3(-5.4, TOP, -38.6), 0.4, "THE STAIRS\n\nFirst floor down: the graves, and the garden.\nSecond floor down: the chapel, the bell workshop and the bearers.\nBottom: the water, and the Long Sleep.", "Read the stair-board")
	enter("well2")
	carving(Vector3(-9.6, MID, -44.4), 1.2, "WEST: the family graves.\nEAST: the garden.", "Read the stair-board")
	enter("well1")
	carving(Vector3(-9.4, 0, -52.4), 1.9, "WEST: the chapel. Ring first.\nEAST: the bell workshop.\nSOUTH: the bearers.", "Read the stair-board")
	# the great door, and what it is waiting for
	enter("well0")
	great_door = way_door("well0", "sleep", true, 0.3)
	great_it = Interactable.new("Read the great door", 2.8, func() -> void: tell(_great_text()))
	great_it.position = Vector3(0, LOW + 1.0, -58.6)
	_root.add_child(great_it)
	# the four gilt lamps on its frame: the garden, the chapel, the niches, the far bank
	var zn: float = R("well0").wall_at("n", 0.0)
	for k in 4:
		var l := lamp(Vector3([-2.75, -1.35, 1.35, 2.75][k], LOW + [3.0, 4.35, 4.35, 3.0][k], zn + 0.72), "wall", Color(1.0, 0.78, 0.40), 0.9, 3.0)
		l.locked = true
		l.near = 0.0
		l.scale = Vector3.ONE * 1.3
		_door_lamps.append(l)
	carving(Vector3(5.0, LOW, -57.6), -0.4, "WEST: the ferry. EAST: the cooling pool.\nNORTH: the Long Sleep.", "Read the stair-board")
	_part(_root, MeshKit.ring(3.4, 3.4, Vector2(0.10, 0.05), 60, 5), brass(), Vector3(0, LOW + 0.02, -48))
	_pack("well0", "well0", [["h", Vector3(-6, LOW + 0.1, -54)], ["c", Vector3(6, LOW + 0.3, -52)]])
	_pack("well2", "well2", [["c", Vector3(-9, MID + 0.3, -44)], ["c", Vector3(8, MID + 0.3, -53)]])


func _great_text() -> String:
	var n: int = lamps_out()
	return "THE LONG SLEEP\n\nNobody can sleep with the lights on.\n---\nThere are four small lights around the door, with a name under each one: THE GARDEN. THE CHAPEL. THE GRAVES. THE FAR BANK.\n\n%s" % ["All four are still burning.", "One is dark, and three are still burning.", "Two are dark, and two are still burning.", "Three are dark, and one is still burning.", "All four are dark. The door is open."][n]


func lamps_out() -> int:
	var n := 0
	for id in LAMP_IDS:
		n += 1 if done(id) else 0
	return n


func _by_door(r: Room, e: Vector2, pad: float) -> bool:
	for o: Dictionary in r.openings:
		if _faces(r, o, e) and absf(_along(o, e) - float(o["g"])) < float(o["w"]) + pad:
			return true
	return false


func _flight(y0: float) -> void:
	var st := StaticBody3D.new()
	st.position = Vector3(WELL.x, y0, WELL.z)
	_root.add_child(st)
	steps_round(st, 4.4, 6.3, OFF, OFF + TAU, 0.0, 9.0, stone("well"))
	_underside(st, 0.0, false)


## The string of the stair, and the thin posts it hangs from.
func _underside(body: Node3D, _y: float, _whole: bool) -> void:
	var pts := PackedVector3Array()
	var top := PackedVector3Array()
	for i in 49:
		var a: float = OFF + TAU * i / 48.0
		pts.append(Vector3(cos(a) * 4.5, 9.0 * i / 48.0 - 0.30, sin(a) * 4.5))
		top.append(Vector3(cos(a) * 4.45, 9.0 * i / 48.0 + 0.95, sin(a) * 4.45))
	WorldProps.part(body, MeshKit.tube(pts, _same(0.20, 49), 7, Vector3.UP), stone("well"))
	WorldProps.part(body, MeshKit.tube(top, _same(0.045, 49), 6, Vector3.UP), brass())
	var list: Array = []
	for i in range(0, 48, 2):
		list.append([MeshKit.tube(PackedVector3Array([pts[i], top[i]]), [0.03, 0.03], 5), Transform3D.IDENTITY])
	WorldProps.part(body, bunch(list), iron())


# ====================================================================== the landing

func _landing() -> void:
	var r: Room = enter("landing")
	r.back = Vector3(0, TOP + 0.3, 2.5)
	# the way she came: steps going up into the evening
	for k in 7:
		_part(_root, MeshKit.round_box(Vector3(3.2, 0.34, 0.6), 0.05, 0.03, k), stone("street"), Vector3(0, TOP + 0.10 + k * 0.30, 5.0 + k * 0.42))
	var ramp := StaticBody3D.new()
	_root.add_child(ramp)
	WorldProps.collider(ramp, Vector3(3.2, 2.0, 2.0), Vector3(0, TOP + 1.0, 6.4))
	lit_arch(Transform3D(Basis(Vector3.UP, PI), Vector3(0, TOP + 2.0, 6.95)), 2.3, 2.6, Color(0.62, 0.74, 1.0), "street")
	beam(Vector3(0, TOP + 4.0, 7.0), Vector3(0, TOP, 0.4), 1.0, 1.7, Color(0.66, 0.76, 1.0), 0.16)
	exit_top = Interactable.new("Go back up into Sunreach", 2.0, func() -> void: get_tree().call_group("main", "goto", "town"))
	exit_top.position = Vector3(0, TOP + 1.0, 4.5)
	_root.add_child(exit_top)
	carving(Vector3(-2.7, TOP, -1.6), 0.6, T_LAND + "\n---\n" + T_LAND2)
	_light(Vector3(0, TOP + 3.6, 4.0), Color(0.62, 0.74, 1.0), 2.0, 9.0)
	lamp(Vector3(3.0, TOP, -2.6), "stand", Color(1.0, 0.74, 0.40), 2.2, 8.0)
	dress_room("landing", 5, [Vector3(0, 0, 7), Vector3(-3, 0, -2)])
	pots([Vector3(3.4, TOP, 2.2), Vector3(3.8, TOP, 1.2)])
	_say("landing", "It is very quiet down here, and all the lamps are lit.\n---\nFlick: \"Everything is so clean and tidy. Somebody must be looking after it.\"")


# ====================================================================== Old Street

## The front of an old house, standing out of the wall: door, shuttered window, a storey leaning out over them.
func front(r: Room, a: float, wide: float, wash: Color, lit: bool, sign_: String = "") -> void:
	var hold := StaticBody3D.new()
	hold.transform = wall_spot(r, a, 0.35, 0.0)
	_root.add_child(hold)
	var w := soft(wash)
	_part(hold, MeshKit.round_box(Vector3(wide, 2.9, 0.5), 0.05, 0.03), w, Vector3(0, 1.45, 0))
	_part(hold, MeshKit.round_box(Vector3(wide + 0.3, 2.3, 1.1), 0.05, 0.04), w, Vector3(0, 4.05, 0.30))
	for x: float in [-0.5, 0.0, 0.5]:
		_part(hold, MeshKit.round_box(Vector3(0.16, 2.3, 0.10), 0.02, 0.03), oak(), Vector3(x * wide, 4.05, 0.87))
	for y: float in [2.92, 5.15]:
		_part(hold, MeshKit.round_box(Vector3(wide + 0.5, 0.20, 1.25), 0.03, 0.03), oak(), Vector3(0, y, 0.32))
	for k in 4:
		_part(hold, MeshKit.tube(PackedVector3Array([Vector3((k - 1.5) * wide * 0.3, 2.45, 0.24), Vector3((k - 1.5) * wide * 0.3, 2.86, 0.82)]), [0.06, 0.06], 5), oak(), Vector3.ZERO)
	_part(hold, MeshKit.round_box(Vector3(1.0, 2.05, 0.12), 0.03, 0.02), soft(wash.darkened(0.6)), Vector3(-wide * 0.25, 1.03, 0.27))
	_part(hold, _ball, brass(), Vector3(-wide * 0.25 + 0.36, 1.0, 0.36), Vector3.ONE * 0.05)
	for q: Vector2 in [Vector2(wide * 0.22, 1.5), Vector2(-wide * 0.22, 4.1), Vector2(wide * 0.24, 4.1)]:
		var z: float = 0.27 if q.y < 2.0 else 0.87
		_part(hold, MeshKit.round_box(Vector3(0.86, 1.0, 0.06), 0.02, 0.01), glow_mat("pane_lit", Color(1.0, 0.72, 0.36), 0.7) if lit else soft(Color(0.10, 0.12, 0.17)), Vector3(q.x, q.y, z))
		for k in 3:
			_part(hold, MeshKit.round_box(Vector3(0.045, 1.0, 0.09), 0.01), oak(), Vector3(q.x + (k - 1) * 0.40, q.y, z + 0.01))
		_part(hold, MeshKit.round_box(Vector3(0.9, 0.045, 0.09), 0.01), oak(), Vector3(q.x, q.y, z + 0.01))
		_part(hold, MeshKit.round_box(Vector3(1.05, 0.08, 0.22), 0.02), oak(), Vector3(q.x, q.y - 0.55, z + 0.06))
	WorldProps.collider(hold, Vector3(wide, 2.9, 0.6), Vector3(0, 1.45, 0))
	if sign_ != "":
		_part(hold, MeshKit.tube(PackedVector3Array([Vector3(wide * 0.45, 2.7, 0.2), Vector3(wide * 0.45, 2.75, 1.5)]), [0.03, 0.03], 5), iron(), Vector3.ZERO)
		var s := _part(hold, MeshKit.round_box(Vector3(0.05, 0.6, 0.8), 0.02, 0.02), sign_wood(), Vector3(wide * 0.45, 2.35, 1.1))
		match sign_:
			"candle":
				_part(s, MeshKit.column([[-0.16, 0.06, 0.06], [0.08, 0.05, 0.05], [0.10, 0.01, 0.01], [0.20, 0.03, 0.03], [0.27, 0.0, 0.0]], 8), soft(Color(0.86, 0.30, 0.12)), Vector3(0.04, 0, 0))
			"loaf":
				_part(s, _ball, soft(Color(0.72, 0.44, 0.20)), Vector3(0.03, 0, 0), Vector3(0.05, 0.14, 0.24))


func _street() -> void:
	var r: Room = enter("street")
	r.back = Vector3(0, TOP + 0.3, -9.8)
	front(r, 0.62, 3.6, Color(0.80, 0.66, 0.44), true, "loaf")
	front(r, 2.55, 3.4, Color(0.56, 0.62, 0.58), false)
	front(r, 3.95, 3.6, Color(0.76, 0.48, 0.36), true)
	front(r, 5.45, 3.4, Color(0.62, 0.60, 0.48), false, "candle")
	front(r, 1.08, 3.0, Color(0.70, 0.52, 0.52), false)
	front(r, 2.08, 3.0, Color(0.74, 0.70, 0.58), true)
	# one long board of painted people, all going the same way
	var fr := StaticBody3D.new()
	fr.position = Vector3(-4.4, TOP, -28.8)
	fr.rotation.y = 0.55
	_root.add_child(fr)
	_part(fr, MeshKit.round_box(Vector3(5.6, 2.2, 0.16), 0.05, 0.03), soft(Color(0.72, 0.66, 0.50)), Vector3(0, 1.45, 0))
	for y: float in [0.32, 2.58]:
		_part(fr, MeshKit.round_box(Vector3(5.8, 0.16, 0.26), 0.03, 0.03), oak(), Vector3(0, y, 0))
	for sx: float in [-1.0, 1.0]:
		_part(fr, MeshKit.round_box(Vector3(0.18, 2.7, 0.22), 0.03, 0.03), oak(), Vector3(sx * 2.85, 1.35, 0))
	WorldProps.collider(fr, Vector3(5.8, 2.7, 0.3), Vector3(0, 1.35, 0))
	var x := -2.25
	for who: String in ["girl", "child", "baker", "dog", "widow", "ringer"]:
		var p := UnderStairFolk.new(who, 0.1)
		p.position = Vector3(x, 0.52, 0.10)
		p.scale = Vector3(1.0, 1.0, 0.05)
		if who == "dog":
			p.rotation.y = -PI * 0.5
			p.scale = Vector3(0.05, 1.0, 1.0)
		fr.add_child(p)
		x += 0.92
	frieze_it = Interactable.new("Look at the painting", 2.4, func() -> void: tell(T_FRIEZE))
	frieze_it.position = Vector3(0, 1.0, 1.1)
	fr.add_child(frieze_it)
	for p: Vector3 in [Vector3(6.4, TOP, -12.4), Vector3(-6.8, TOP, -16.6), Vector3(6.6, TOP, -27.2)]:
		lamp(p, "stand", Color(1.0, 0.74, 0.40), 2.6, 10.0)
	# washing, still out
	var line := PackedVector3Array()
	for k in 9:
		line.append(Vector3(lerpf(r.wall_at("w", -22.5), r.wall_at("e", -20.5), k / 8.0), TOP + 6.0 - 0.7 * sin(PI * k / 8.0), -22.5 + 0.25 * k))
	_part(_root, MeshKit.tube(line, _same(0.02, 9), 4), soft(Color(0.7, 0.6, 0.45)), Vector3.ZERO)
	for k in 4:
		_part(_root, rag_mesh(1.0, 1.1, [Color(0.82, 0.78, 0.68), Color(0.44, 0.52, 0.62), Color(0.76, 0.42, 0.32), Color(0.70, 0.68, 0.50)][k], Color(0.86, 0.82, 0.72), k + 3), painted("cloth", {"grain": 0.0}), line[1 + k * 2] + Vector3(0, -0.02, 0))
	lock_well = way_lock("street", "well3", "l_well", 0.5)
	_light(Vector3(0, TOP + 7.0, -20), Color(0.62, 0.66, 0.90), 1.8, 18.0)
	for e: Array in [[-9.0, -11.8, 1.0], [8.8, -28.8, 0.9], [9.4, -27.6, 1.0]]:
		barrel(Vector3(e[0], TOP, e[1]), e[2])
	pots([Vector3(-9.2, TOP, -26.6), Vector3(8.6, TOP, -12.2), Vector3(9.3, TOP, -13.0)])
	roots_in(r, 5, 1.6, 11)
	_say("street", "You are in an old street with washing hanging across it. There is a brick roof where the sky should be.\n---\nFlick: \"Somebody has the kettle on in that house. Can you hear it?\"")
	_pack("street", "street", [["c", Vector3(-4.5, TOP + 0.3, -22)], ["c", Vector3(5.0, TOP + 0.3, -20.5)], ["g", Vector3(0.5, TOP + 0.1, -25.8)]])


# ====================================================================== the Marrables' parlour

func _parlour() -> void:
	var r: Room = enter("parlour")
	r.back = Vector3(-19.4, TOP + 0.3, -20.0)
	var tb := crate(Vector3(-24.4, TOP + 0.0, -20.0), Vector3(2.8, 0.86, 1.5), 0.08)
	for k in 4:
		var side: float = -1.0 if k < 2 else 1.0
		var at := Vector3(-0.7 + 1.4 * (k % 2), 0.0, side * 1.25)
		var ch := Node3D.new()
		ch.position = at
		ch.rotation.y = 0.0 if side > 0.0 else PI
		tb.add_child(ch)
		_part(ch, MeshKit.round_box(Vector3(0.5, 0.07, 0.5), 0.02, 0.02), oak(), Vector3(0, 0.46, 0))
		_part(ch, MeshKit.round_box(Vector3(0.5, 0.62, 0.06), 0.02, 0.02), oak(), Vector3(0, 0.80, 0.23))
		for q: Vector2 in [Vector2(-0.2, -0.2), Vector2(0.2, -0.2), Vector2(-0.2, 0.2), Vector2(0.2, 0.2)]:
			_part(ch, MeshKit.column([[0.0, 0.03, 0.03], [0.46, 0.035, 0.035]], 6), oak(), Vector3(q.x, 0, q.y))
		_part(tb, MeshKit.column([[0.0, 0.05, 0.05], [0.01, 0.15, 0.15], [0.03, 0.17, 0.17], [0.02, 0.14, 0.14]], 14), soft(Color(0.72, 0.78, 0.86)), Vector3(at.x, 0.87, side * 0.48))
		_part(tb, MeshKit.column([[0.0, 0.04, 0.04], [0.08, 0.055, 0.055], [0.07, 0.045, 0.045]], 10), soft(Color(0.72, 0.78, 0.86)), Vector3(at.x + 0.25, 0.87, side * 0.42))
	_part(tb, MeshKit.column([[0.0, 0.10, 0.10], [0.08, 0.17, 0.17], [0.17, 0.12, 0.12], [0.20, 0.04, 0.04], [0.24, 0.03, 0.03]], 14), soft(Color(0.30, 0.44, 0.58)), Vector3(0, 0.87, 0))
	candles(Vector3(-25.3, TOP + 0.87, -20.0), 3, 5, "house")
	# the sampler
	var t: Transform3D = wall_spot(r, PI * 0.5 + 0.35, 0.42, 1.9)
	var fr := Node3D.new()
	fr.transform = t
	_root.add_child(fr)
	_part(fr, MeshKit.round_box(Vector3(2.0, 1.5, 0.10), 0.03, 0.02), brass(), Vector3.ZERO)
	_part(fr, MeshKit.round_box(Vector3(1.8, 1.3, 0.08), 0.02, 0.01), sign_wood(), Vector3(0, 0, 0.03))
	var red := soft(Color(0.70, 0.16, 0.12))
	var blue := soft(Color(0.18, 0.30, 0.52))
	for e: Array in [[-0.22, 0.42, red], [0.22, 0.42, blue], [-0.60, 0.0, blue], [0.0, 0.0, red], [0.60, 0.0, red], [-0.32, 0.0, red], [0.86, 0.0, blue], [-0.46, -0.42, blue]]:
		_part(fr, _ball, e[2], Vector3(e[0], e[1], 0.08), Vector3(0.09, 0.10, 0.015))
	for ln: Array in [[[-0.13, 0.42], [0.13, 0.42]], [[0.0, 0.42], [0.0, 0.22]], [[-0.60, 0.22], [0.60, 0.22]], [[-0.60, 0.22], [-0.60, 0.10]], [[0.0, 0.22], [0.0, 0.10]], [[0.60, 0.22], [0.60, 0.10]], [[-0.52, 0.0], [-0.40, 0.0]], [[0.68, 0.0], [0.78, 0.0]], [[-0.46, 0.0], [-0.46, -0.32]], [[0.73, 0.0], [0.73, -0.30]]]:
		_part(fr, MeshKit.tube(PackedVector3Array([Vector3(ln[0][0], ln[0][1], 0.075), Vector3(ln[1][0], ln[1][1], 0.075)]), [0.012, 0.012], 4), soot_mat(), Vector3.ZERO)
	var pup := UnderStairFolk.new("dog", 0.0)
	pup.position = Vector3(0.78, -0.58, 0.08)
	pup.rotation.y = -PI * 0.5
	pup.scale = Vector3(0.02, 0.34, 0.34)
	fr.add_child(pup)
	sampler_it = Interactable.new("Look at the sampler", 2.4, func() -> void:
		mark("sampler")
		tell(T_SAMPLER))
	sampler_it.position = Vector3(0, -0.9, 1.0)
	fr.add_child(sampler_it)
	# a hearth with a kettle on it that has been about to boil for some time
	var h: Transform3D = wall_spot(r, PI, 0.6, 0.0)
	var hearth := StaticBody3D.new()
	hearth.transform = h
	_root.add_child(hearth)
	for sx: float in [-1.0, 1.0]:
		_part(hearth, MeshKit.round_box(Vector3(0.5, 1.7, 0.9), 0.05, 0.04), stone("brick"), Vector3(sx * 1.05, 0.85, 0))
	_part(hearth, MeshKit.round_box(Vector3(3.0, 0.3, 1.1), 0.05, 0.04), oak(), Vector3(0, 1.80, 0))
	_part(hearth, MeshKit.round_box(Vector3(2.2, 2.0, 0.6), 0.06, 0.04), stone("brick"), Vector3(0, 2.9, -0.1))
	_part(hearth, MeshKit.round_box(Vector3(1.6, 1.5, 0.1), 0.02), soot_mat(), Vector3(0, 0.75, -0.35))
	_flames(hearth, 0.7).position = Vector3(0, 0.12, 0.0)
	_part(hearth, MeshKit.column([[0.0, 0.16, 0.16], [0.10, 0.22, 0.22], [0.24, 0.14, 0.14], [0.27, 0.04, 0.04], [0.32, 0.03, 0.03]], 12), iron(), Vector3(0, 0.78, 0.0))
	WorldProps.collider(hearth, Vector3(2.8, 2.0, 1.0), Vector3(0, 1.0, 0))
	_light(h * Vector3(0, 1.0, 1.4), Color(1.0, 0.62, 0.32), 2.4, 8.0)
	var basket := _part(_root, MeshKit.ring(0.42, 0.36, Vector2(0.09, 0.10), 20, 7), soft(Color(0.62, 0.44, 0.24)), Vector3(-28.0, TOP + 0.08, -17.4))
	basket.rotation.y = 0.4
	var it := Interactable.new("Look in the basket", 1.7, func() -> void: tell("This is a dog's basket. The name on it is BISCUIT.\n\nIt is still warm."))
	it.position = Vector3(-27.6, TOP + 0.6, -17.6)
	_root.add_child(it)
	dress_room("parlour", 6, [h.origin, t.origin, Vector3(-28.0, 0, -17.0)])
	pots([Vector3(-27.6, TOP, -23.6), Vector3(-20.4, TOP, -24.0)])
	_say("parlour", "The table is set for four people, and there is no dust on it.\n---\nFlick: \"Please don't sit down. This place gives me the creeps.\"")


# ====================================================================== Tallow's

func _tallows() -> void:
	var r: Room = enter("tallow")
	r.back = Vector3(18.8, TOP + 0.3, -20)
	# the loft: too high to jump to, with bars across it
	deck(19.8, 36.2, -30.4, -26.9, TOP + 4.2, 0.35, rings("house", Vector2(28, -28)))
	for x: float in [20.8, 25.6, 30.4, 35.2]:
		_part(_root, MeshKit.round_box(Vector3(0.24, 4.0, 0.24), 0.04, 0.03), oak(), Vector3(x, TOP + 1.95, -27.1))
	bars(Vector3(28.0, TOP + 4.2 + 1.7, -28.2), Vector3(18.4, 3.4, 0.12))
	chest_k1 = key_chest(Vector3(28.0, TOP + 4.2, -29.4), 0.0, false, "k1")
	chest_k1._inter.reach = 1.15             # (not through the bars)
	# candles by the hundred, hung to set
	for row in 4:
		var y: float = TOP + 3.3 - 0.25 * (row % 2)
		var z: float = -23.4 + row * 1.9
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(23.0, y, z), Vector3(33.2, y, z)]), [0.04, 0.04], 6), oak(), Vector3.ZERO)
		var list: Array = []
		for k in 18:
			var x: float = 23.6 + k * 0.53
			var ln: float = 0.55 + 0.12 * sin(k * 2.0 + row)
			list.append([MeshKit.column([[-ln, 0.055, 0.055], [-0.10, 0.045, 0.045], [-0.08, 0.008, 0.008], [0.0, 0.008, 0.008]], 7), Transform3D(Basis.IDENTITY, Vector3(x, y, z))])
		_part(_root, bunch(list), wax(), Vector3.ZERO)
		for x: float in [24.0, 32.2]:           # each rod hangs from the roof on a pair of cords
			_part(_root, MeshKit.tube(PackedVector3Array([Vector3(x, y, z), Vector3(x + 0.05, TOP + 6.0, z), Vector3(x, TOP + 9.2 - 0.045 * pow(x - 28.0, 2.0) * 0.6, z)]), [0.022, 0.018, 0.018], 5), soft(Color(0.72, 0.56, 0.34)), Vector3.ZERO)
	# the long bench where they are trimmed and tied, boxes of them ready to go, and tallow in tubs
	crate(Vector3(33.4, TOP, -10.4), Vector3(4.2, 0.9, 1.0), -0.10)
	candles(Vector3(32.2, TOP + 0.9, -10.5), 7, 9, "house", false)
	candles(Vector3(34.4, TOP + 0.9, -10.3), 4, 10, "house", false)
	for e: Array in [[37.6, -18.6, 1.1, 0.0, 0.2], [37.8, -20.0, 0.9, 0.0, -0.3], [37.6, -18.7, 0.8, 1.1, 0.5], [20.2, -14.4, 1.0, 0.0, 0.4]]:
		crate(Vector3(e[0], TOP + float(e[3]), e[1]), Vector3.ONE * float(e[2]), e[4])
	for e: Array in [[36.4, -25.0, 1.0], [29.8, -9.7, 0.9], [28.8, -9.6, 1.0]]:
		barrel(Vector3(e[0], TOP, e[1]), e[2])
	var vat := StaticBody3D.new()
	vat.position = Vector3(35.2, TOP, -14.6)
	_root.add_child(vat)
	_part(vat, MeshKit.column([[0.0, 0.8, 0.8], [0.2, 0.95, 0.95], [0.95, 1.0, 1.0], [1.05, 1.08, 1.08], [1.0, 0.92, 0.92], [0.86, 0.90, 0.90], [0.85, 0.01, 0.01]], 20), iron(), Vector3.ZERO)
	_part(vat, MeshKit.column([[0.0, 0.90, 0.90], [0.02, 0.01, 0.01]], 20), wax(), Vector3(0, 0.88, 0))
	WorldProps.cyl(vat, 1.0, 1.1)
	_part(_root, MeshKit.round_box(Vector3(3.2, 1.0, 0.9), 0.05, 0.03), oak(), Vector3(22.6, TOP + 0.5, -11.8))
	var cb := StaticBody3D.new()
	_root.add_child(cb)
	WorldProps.collider(cb, Vector3(3.2, 1.0, 0.9), Vector3(22.6, TOP + 0.5, -11.8))
	_part(_root, MeshKit.round_box(Vector3(0.62, 0.08, 0.46), 0.02), sign_wood(), Vector3(22.6, TOP + 1.05, -11.8)).rotation.y = 0.2
	orders_it = Interactable.new("Read the order book", 2.0, func() -> void: tell(T_ORDERS))
	orders_it.position = Vector3(22.6, TOP + 1.0, -12.7)
	_root.add_child(orders_it)
	candles(Vector3(21.5, TOP + 1.0, -11.8), 5, 8, "house")
	_light(Vector3(28, TOP + 5.6, -18.0), Color(1.0, 0.80, 0.50), 3.2, 16.0)
	_light(Vector3(28, TOP + 6.4, -28.8), Color(1.0, 0.72, 0.42), 1.8, 9.0)
	dress_room("tallow", 9, [Vector3(28, 0, -31), Vector3(23, 0, -30), Vector3(33, 0, -30), Vector3(22, 0, -10), Vector3(37, 0, -13)])
	pots([Vector3(19.2, TOP, -26.4), Vector3(37.8, TOP, -23.6), Vector3(20.0, TOP, -27.2)])
	_say("tallow", "It smells of honey and hot wax. The shelves are full of new candles.")
	_pack("tallow", "tallow", [["m", Vector3(31, TOP + 2.2, -15.6)], ["m", Vector3(25, TOP + 2.2, -21)]])


func _restore_streets() -> void:
	if done("flight"):
		b_flight.set_whole(true)
	if lamps_out() == 4:
		_set_door(great_door, true)
