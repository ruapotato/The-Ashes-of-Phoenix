class_name UnderStairLofts
extends UnderStairDeeps
## The Under-Stair, the rooms between: what lies between a key and its lock.
##
##   y 18  THE DIPPING HOUSE  out of the back of Tallow's: frames that dip in and out of a vat as big as a room
##         THE BACK COURT     behind the houses of Old Street, and by an alley to the Landing
##   y 9   THE CANDLE WALK    north of the stair: long, narrow and very quiet, and it is listened to
##   y 9 to 0  THE ROPE SHAFT where the ringers' ropes went down, to the Moulding Room's back door

const VAT := Rect2(42.2, -12.2, 24.4, 8.4)             # the big vat in the Dipping House, wall to wall (x, z, width, depth)
const WAX_Y := TOP - 1.5
const FRAMES: Array[Vector2] = [Vector2(51.8, -10.4), Vector2(55.4, -8.0), Vector2(52.0, -5.6)]
const DIP := 5.2                                      # seconds from one dip of a frame to the next
const SHAFT := Vector3(25.0, 0, -101.8)
const SHAFT_R := 6.4

const T_DIP := "THE CANDLE WORKSHOP\n\nThe frames go down into the hot wax, come up, and wait for the wax to get hard.\nPlease do not stand on the frames.\n---\nSomeone has added:\n\nWe all stand on the frames."
const T_COURT := "NO BALL GAMES."
const T_WALK := "THE CANDLE WALK\n\nThis is a hallway for people who cannot sleep.\nPlease WALK SOFTLY. The others are sleeping."
const T_SHAFT := "Eight bell ropes went down through here, and a boy pulled each one.\n---\nThe ropes were sold a long time ago."
const T_WORKS_IN := "DELIVERIES: PLEASE USE THE STAIRS.\n\n(This door is bolted on the other side.)"

var shop_door: StaticBody3D           # Tallow's front door: it shuts when the till has been robbed
var back_door: StaticBody3D           # ...and the one behind the counter opens
var court_door: StaticBody3D
var frames: Array[AnimatableBody3D] = []
var _dip_t := 0.0
var works_bolt: Interactable
var works_door: StaticBody3D


func _plan_lofts() -> void:
	_chamber("dipping", "The Dipping House", "house", Vector3(54.4, TOP, -8.0), 11.4, 11.4, 9.0, {"p": 4.4, "piers": 0, "low": 3.0})
	_chamber("court", "The Back Court", "street", Vector3(20.5, TOP, 5.4), 11.7, 11.6, 11.4, {"p": 3.0, "piers": 0, "sd": 0.6})
	_chamber("walk", "The Candle Walk", "walk", Vector3(0, MID, -82.2), 7.4, 20.2, 8.0, {"p": 5.0, "piers": 12})
	_chamber("shaft", "The Rope Shaft", "works", Vector3(SHAFT.x, MID, SHAFT.z), 11.4, 11.4, 9.6, {"p": 2.2, "piers": 0, "sd": 3.0})
	_chamber("shaft0", "The Rope Shaft", "works", Vector3(SHAFT.x, 0, SHAFT.z), 11.4, 11.4, 9.0, {"tube": true, "p": 2.2, "piers": 0, "sd": 3.0, "low": 1.6})
	_way("tallow", "e", "dipping", -15.0)
	_way("dipping", "w", "court", -1.0)
	_way("court", "w", "landing", 0.6)
	_way("well2", "n", "walk", 0.0)
	_way("walk", "e", "shaft", -99.0)
	_way("shaft0", "s", "mould", 24.6)
	join("shaft", "shaft0")
	_cut("dipping", rect_poly(VAT.position.x, VAT.end.x, VAT.position.y, VAT.end.y), false)
	_cut("shaft", disc_poly(Vector2(SHAFT.x, SHAFT.z), SHAFT_R, 36), false)


func _build_lofts() -> void:
	_shop_doors()
	_dipping()
	_court()
	_candle_walk()
	_rope_shaft()


# ====================================================================== Tallow's, in front and behind

func _shop_doors() -> void:
	enter("tallow")
	shop_door = way_door("street", "tallow", false, 0.5)
	back_door = way_door("tallow", "dipping", true, 0.4)
	chest_k1.opened.connect(func() -> void:
		if done("roofs"):
			return
		_move_door(shop_door, false)
		_move_door(back_door, true)
		tell("Down in the shop, the front door slams shut. Then another door closes behind the counter.\n---\nFlick: \"He locked us in! We have to find another way out.\""))


# ====================================================================== the dipping house

func _dipping() -> void:
	var r: Room = enter("dipping")
	r.back = Vector3(48.0, TOP + 0.3, -15.2)
	# the vat: a tank let into the floor, brim-full but for a metre and a half
	var c: Rect2 = VAT
	var tank := StaticBody3D.new()
	_root.add_child(tank)
	for e: Array in [[Vector3(c.get_center().x, 0, c.position.y - 0.2), Vector3(c.size.x + 0.8, 4.0, 0.4)], [Vector3(c.get_center().x, 0, c.end.y + 0.2), Vector3(c.size.x + 0.8, 4.0, 0.4)],
			[Vector3(c.position.x - 0.2, 0, c.get_center().y), Vector3(0.4, 4.0, c.size.y)], [Vector3(c.end.x + 0.2, 0, c.get_center().y), Vector3(0.4, 4.0, c.size.y)]]:
		var at: Vector3 = (e[0] as Vector3) + Vector3(0, TOP - 2.06, 0)
		_part(tank, _box(e[1]), iron(), at)
		WorldProps.collider(tank, e[1], at)
	var hot := _part(_root, _box(Vector3(c.size.x, 0.2, c.size.y)), _mat("hot_wax", func() -> ShaderMaterial: return Mats.toon(Color(0.95, 0.84, 0.56), {"outline": 0.0, "spec": 0.9, "grain": 0.35, "grain_scale": 0.8, "emission": Color(0.42, 0.26, 0.08)})), Vector3(c.get_center().x, WAX_Y, c.get_center().y))
	hot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var skin := soft(Color(0.98, 0.92, 0.74), 0.15)
	for k in 14:
		_part(_root, MeshKit.column([[0.0, 0.5, 0.42], [0.02, 0.44, 0.36]], 14), skin, Vector3(c.position.x + 0.9 + fmod(k * 2.7, c.size.x - 1.6), WAX_Y + 0.10, c.position.y + 0.9 + fmod(k * 4.3, c.size.y - 1.6)), Vector3(0.7 + 0.13 * (k % 4), 1.0, 0.6 + 0.1 * (k % 3)))
	# a brass lip round it, and a rail where one might back into it
	for z: float in [c.position.y - 0.1, c.end.y + 0.1]:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(c.position.x - 0.1, TOP + 0.03, z), Vector3(c.end.x + 0.1, TOP + 0.03, z)]), [0.09, 0.09], 7, Vector3.UP), brass(), Vector3.ZERO)
	for x: float in [c.position.x - 0.1, c.end.x + 0.1]:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(x, TOP + 0.03, c.position.y), Vector3(x, TOP + 0.03, c.end.y)]), [0.09, 0.09], 7, Vector3.UP), brass(), Vector3.ZERO)
	# the frames: oak, hung on four chains, with a fringe of candles below
	for i in 3:
		var b := AnimatableBody3D.new()
		b.sync_to_physics = false
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(2.7, 0.24, 2.3)
		cs.shape = sh
		cs.position.y = -0.12
		b.add_child(cs)
		_root.add_child(b)
		b.position = Vector3(FRAMES[i].x, TOP, FRAMES[i].y)
		for k in 5:
			_part(b, MeshKit.round_box(Vector3(0.44, 0.16, 2.3), 0.04, 0.02, k), oak(), Vector3(-1.08 + k * 0.54, -0.08, 0))
		for sz: float in [-1.0, 1.0]:
			_part(b, MeshKit.round_box(Vector3(2.76, 0.14, 0.16), 0.03), iron(), Vector3(0, -0.13, sz * 1.0))
		var list: Array = []
		for a in 5:
			for d in 4:
				list.append([MeshKit.column([[-0.72, 0.075, 0.075], [-0.2, 0.06, 0.06], [-0.18, 0.01, 0.01], [-0.1, 0.01, 0.01]], 7), Transform3D(Basis.IDENTITY, Vector3(-1.0 + a * 0.5, 0, -0.84 + d * 0.56))])
		_part(b, bunch(list), wax(), Vector3.ZERO)
		for q: Vector2 in [Vector2(-1.25, -1.02), Vector2(1.25, -1.02), Vector2(-1.25, 1.02), Vector2(1.25, 1.02)]:
			_part(b, MeshKit.tube(PackedVector3Array([Vector3(q.x, 0, q.y), Vector3(q.x * 0.4, 7.3, q.y * 0.4)]), [0.03, 0.03], 5), iron(), Vector3.ZERO)
		frames.append(b)
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(c.position.x + 0.6, TOP + 7.5, FRAMES[i].y), Vector3(c.end.x - 0.6, TOP + 7.5, FRAMES[i].y)]), [0.13, 0.13], 7), oak(), Vector3.ZERO)
	carving(Vector3(50.4, TOP, -15.4), 0.5, T_DIP, "Read the notice")
	for e: Array in [[62.8, -15.4, 1.0], [62.6, -0.4, 0.9], [61.8, 0.8, 1.0], [46.6, -16.4, 0.9]]:
		barrel(Vector3(e[0], TOP, e[1]), e[2])
	candles(Vector3(59.0, TOP, -17.54), 9, 131, "house")
	_light(Vector3(54.4, TOP + 3.6, -8.0), Color(1.0, 0.80, 0.48), 3.4, 18.0)
	_light(Vector3(54.4, TOP - 0.6, -8.0), Color(1.0, 0.66, 0.30), 1.8, 8.0)
	dress_room("dipping", 8, [Vector3(63, 0, -15.6), Vector3(44, 0, -15), Vector3(44, 0, -1), Vector3(63, 0, 0), Vector3(66, 0, -8), Vector3(43, 0, -8), Vector3(65, 0, -11), Vector3(65, 0, -4)])
	for p: Vector3 in [Vector3(56.4, TOP, -18.0), Vector3(55.5, TOP, -18.2)]:
		_make_pot(p, _root, true)
	_say("dipping", "It is very hot in here. Three big frames go down into a tank of candle wax and come up again.\n---\nFlick: \"That whole tank is full of hot wax! Don't fall in.\"")
	_pack("dipping", "dipping", [["m", Vector3(59, TOP + 2.4, -8)]])


## The frames go down into the wax and come up again, one after another.
## (Each comes up a third of a turn after the one before it, so that the next is there while hers still is.)
func _tick_dip(ember: EmberPlayer, delta: float) -> void:
	if GameState.message_text != "" or not here in ["dipping", "tallow", "court"]:
		return
	_dip_t += delta
	for i in 3:
		var t: float = fposmod(_dip_t - i * DIP / 3.0, DIP) / DIP
		# up for three parts in five of the time
		var k: float = smoothstep(0.60, 0.72, t) * (1.0 - smoothstep(0.84, 0.98, t))
		frames[i].position.y = TOP + 0.05 - 1.62 * k
	var p: Vector3 = ember.global_position
	if p.y < WAX_Y + 0.12 and p.y > WAX_Y - 3.0 and VAT.has_point(Vector2(p.x, p.z)):
		Sfx.play("splash", -4.0, 0.6)
		put_back(ember, R("dipping").back if p.z < -7.0 else Vector3(50.8, TOP + 0.3, -1.0), true)
		if once("waxed"):
			tell("Flick: \"I've got wax all over me! I look like a candle!\"")


# ====================================================================== the back court

func _court() -> void:
	var r: Room = enter("court")
	r.back = Vector3(28.4, TOP + 0.3, -0.8)
	front(r, 0.55, 3.4, Color(0.72, 0.56, 0.42), false)
	front(r, 1.70, 3.4, Color(0.60, 0.64, 0.56), true)
	front(r, 4.30, 3.2, Color(0.78, 0.62, 0.42), false)
	front(r, 1.12, 3.0, Color(0.66, 0.50, 0.48), false)
	front(r, 2.35, 3.2, Color(0.74, 0.68, 0.50), true)
	# a coal bunker, somebody's bench by the pump, and boxes the grocer never took in
	crate(Vector3(28.8, TOP, 11.6), Vector3(2.2, 1.0, 1.4), -0.75)
	heap(Vector3(28.6, TOP + 0.95, 11.7), 0.6, 9, 77, "street")
	crate(Vector3(22.8, TOP, 8.4), Vector3(2.6, 0.44, 0.6), 0.5)
	for e: Array in [[11.2, 5.0, 0.9, 0.0, 0.3], [11.0, 6.2, 1.0, 0.0, -0.2], [11.1, 5.6, 0.7, 0.95, 0.5]]:
		crate(Vector3(e[0], TOP + float(e[3]), e[1]), Vector3.ONE * float(e[2]), e[4])
	# a pump in the middle, washing on three lines, and what is left of a game
	var pump := StaticBody3D.new()
	pump.position = Vector3(20.7, TOP, 5.8)
	_root.add_child(pump)
	_part(pump, MeshKit.column([[0.0, 1.0, 1.0], [0.3, 0.9, 0.9], [0.52, 1.0, 1.0], [0.5, 0.78, 0.78], [0.3, 0.72, 0.72], [0.3, 0.01, 0.01]], 18), stone("street"), Vector3.ZERO)
	_part(pump, MeshKit.column([[0.3, 0.16, 0.16], [1.5, 0.13, 0.13], [1.6, 0.2, 0.2], [1.8, 0.05, 0.05]], 10), iron(), Vector3(0, 0, -0.5))
	_part(pump, MeshKit.tube(PackedVector3Array([Vector3(0, 1.3, -0.4), Vector3(0, 1.36, 0.05), Vector3(0, 1.15, 0.14)]), [0.07, 0.06, 0.05], 7), iron(), Vector3.ZERO)
	WorldProps.cyl(pump, 1.0, 0.6)
	for n in 3:
		var line := PackedVector3Array()
		for k in 9:
			line.append(Vector3(lerpf(r.wall_at("w", 0.4 + n * 4.6), r.wall_at("e", 2.0 + n * 4.6), k / 8.0), TOP + 5.2 + n * 0.8 - 0.6 * sin(PI * k / 8.0), 0.4 + n * 4.6 + 0.2 * k))
		_part(_root, MeshKit.tube(line, _same(0.02, 9), 4), soft(Color(0.7, 0.6, 0.45)), Vector3.ZERO)
		for k in 3:
			_part(_root, rag_mesh(1.0, 1.2, [Color(0.82, 0.78, 0.68), Color(0.40, 0.52, 0.56), Color(0.78, 0.50, 0.34)][(k + n) % 3], Color(0.86, 0.82, 0.72), k + n * 4 + 20), painted("cloth", {"grain": 0.0}), line[2 + k * 2] + Vector3(0, -0.02, 0))
	_part(_root, _ball, soft(Color(0.70, 0.22, 0.16)), Vector3(15.8, TOP + 0.2, 8.6), Vector3.ONE * 0.2)
	carving(Vector3(16.7, TOP, 2.4), 0.7, T_COURT, "Read the notice")
	for e: Array in [[29.6, 7.4, 1.0], [29.9, 5.8, 0.9]]:
		barrel(Vector3(e[0], TOP, e[1]), e[2])
	pots([Vector3(25.39, TOP, 9.0), Vector3(14.49, TOP, 1.8), Vector3(12.63, TOP, 2.8)])
	spill([Vector3(20.5, TOP + 0.2, 8.8), Vector3(23.3, TOP + 0.2, 7.0), Vector3(18.5, TOP + 0.2, 3.8)], 5)
	lamp(Vector3(13.6, TOP, 11.4), "stand", Color(1.0, 0.74, 0.40), 2.4, 9.0)
	_light(Vector3(20.5, TOP + 7.4, 5.4), Color(0.62, 0.66, 0.90), 2.4, 18.0)
	# the alley: shut until she has come out by it
	court_door = way_door("court", "landing", not done("roofs"), 0.5)
	var bolt: Interactable = Interactable.new("Draw the bolt", 2.4, func() -> void: _open_alley())
	bolt.position = way_point("court", "landing", 0.12) + Vector3(0, 1.0, 0)
	bolt.name = "Bolt"
	_root.add_child(bolt)
	court_door.set_meta("bolt", bolt)
	_say("court", "This is somebody's back yard. There is a ball in it, and it is still rolling.\n---\nFlick: \"Who was playing with that ball? I don't see anybody. I don't like this.\"")
	_pack("court", "court", [["c", Vector3(15.2, TOP + 0.3, 6.4)], ["c", Vector3(24.6, TOP + 0.3, 1.4)], ["u", Vector3(21.0, TOP + 0.2, 10.6)]])


func _open_alley() -> void:
	if done("roofs"):
		return
	mark("roofs")
	(court_door.get_meta("bolt") as Interactable).enabled = false
	_move_door(court_door, true)
	_set_door(shop_door, true)
	tell("The door opens. You are back at the top of the stairs, by Old Street.")


# ====================================================================== the candle walk

func _candle_walk() -> void:
	var r: Room = enter("walk")
	r.back = Vector3(0, MID + 0.3, -64.0)
	# a row of bed-ends down either side, a carpet down the middle, and a candle to every one
	for k in 7:
		var z: float = -66.2 - k * 5.2
		for sx: float in [-1.0, 1.0]:
			if sx > 0.0 and absf(z + 99.0) < 3.2:
				continue
			tomb(Vector3(sx * 5.6, MID, z), PI * 0.5, "bier", ["widow", "porter", "baker", "ringer"][(k + int(sx)) % 4] if k % 2 == 0 else "")
			if k % 2 == int(sx > 0.0):
				candles(Vector3(sx * 5.4, MID, z - 2.5), 4, 140 + k, "bier", k % 3 == 0)
	var run := soft(Color(0.40, 0.16, 0.24))
	for k in 11:
		_part(_root, MeshKit.round_box(Vector3(2.6, 0.03, 3.3), 0.01, 0.01, k), run, Vector3(0.05 * sin(k * 2.0), MID + 0.012, -64.4 - k * 3.4))
	carving(Vector3(-2.4, MID, -63.6), 0.5, T_WALK)
	_light(Vector3(0, MID + 5.0, -69), Color(0.92, 0.80, 1.0), 2.2, 13.0)
	_light(Vector3(0, MID + 5.0, -83), Color(0.62, 0.66, 1.0), 2.0, 13.0)
	_light(Vector3(0, MID + 5.0, -96), Color(1.0, 0.80, 0.56), 2.2, 13.0)
	for k in 6:
		for sx: float in [-1.0, 1.0]:
			if sx > 0.0 and k == 5:
				continue
			var lz: float = -68.8 - k * 5.2
			var wx: float = r.wall_at("e" if sx > 0.0 else "w", lz)
			candles(Vector3(wx - sx * 0.45, MID, lz), 3, 160 + k, "bier", false)
	draught(Vector3(0, MID, -100.6))
	_say("walk", "This is a long room with beds on both sides. Something at the far end is listening.\n---\nFlick, very quietly: \"It can't see us. But I think it can hear us.\"")
	_pack("walk", "walk", [["h", Vector3(1.8, MID + 0.1, -76.4)], ["h", Vector3(-1.8, MID + 0.1, -89.4)]])


# ====================================================================== the rope shaft

func _rope_shaft() -> void:
	var r: Room = enter("shaft")
	r.back = Vector3(16.2, MID + 0.3, -99.0)
	carving(Vector3(16.6, MID, -104.6), 1.6, T_SHAFT, "Read the plate")
	_part(_root, MeshKit.ring(SHAFT_R + 0.1, SHAFT_R + 0.1, Vector2(0.12, 0.10), 44, 6), brass(), Vector3(SHAFT.x, MID + 0.03, SHAFT.z))
	# eight holes in a wheel of oak, and one rope that was missed
	for k in 8:
		var a: float = TAU * k / 8.0
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(SHAFT.x, MID + 7.4, SHAFT.z), Vector3(SHAFT.x + cos(a) * 9.6, MID + 6.2, SHAFT.z + sin(a) * 9.6)]), [0.13, 0.13], 6), oak(), Vector3.ZERO)
	_part(_root, MeshKit.ring(4.2, 4.2, Vector2(0.14, 0.12), 44, 6), oak(), Vector3(SHAFT.x, MID + 6.9, SHAFT.z))
	_part(_root, MeshKit.tube(PackedVector3Array([Vector3(SHAFT.x + 4.2, MID + 6.8, SHAFT.z), Vector3(SHAFT.x + 4.26, MID + 1.0, SHAFT.z + 0.05), Vector3(SHAFT.x + 4.2, 3.4, SHAFT.z), Vector3(SHAFT.x + 4.22, 2.2, SHAFT.z)]), [0.05, 0.05, 0.05, 0.09], 7), soft(Color(0.72, 0.56, 0.34)), Vector3.ZERO)
	_light(Vector3(SHAFT.x, MID + 4.4, SHAFT.z), Color(1.0, 0.70, 0.42), 2.8, 17.0)
	dress_room("shaft", 9, [Vector3(14, 0, -99)])
	# three rests on the way down, and something shining over each
	enter("shaft0")
	R("shaft0").back = Vector3(24.6, 0.3, -93.2)
	for e: Array in [[0.4, 6.4], [2.5, 4.3], [4.6, 2.2]]:
		var at := Vector3(SHAFT.x + cos(float(e[0])) * 8.5, float(e[1]), SHAFT.z + sin(float(e[0])) * 8.5)
		var shelf := StaticBody3D.new()
		shelf.position = at
		shelf.rotation.y = -float(e[0])
		_root.add_child(shelf)
		_part(shelf, MeshKit.round_box(Vector3(5.6, 0.34, 3.0), 0.06, 0.03), oak(), Vector3(0, -0.17, 0))
		for sz: float in [-0.9, 0.9]:
			_part(shelf, MeshKit.tube(PackedVector3Array([Vector3(2.6, -2.4, sz), Vector3(-1.6, -0.3, sz)]), [0.1, 0.09], 6), iron(), Vector3.ZERO)
		WorldProps.collider(shelf, Vector3(5.6, 0.34, 3.0), Vector3(0, -0.17, 0))
		spill([at + Vector3(-cos(float(e[0])) * 0.4, 0.3, -sin(float(e[0])) * 0.4)], 5)
	for k in 3:
		_part(_root, MeshKit.ring(0.6, 0.6, Vector2(0.10, 0.10), 24, 7), soft(Color(0.60, 0.46, 0.28)), Vector3(17.4, 0.1 + k * 0.18, -107.0))
	# what is left of the ringers' room: benches round the wall, boxes, and rope that nobody sold
	for e: Array in [[33.4, -106.8, 1.1, 0.0, 0.4], [34.0, -105.4, 0.9, 0.0, 0.1], [33.6, -106.4, 0.7, 1.15, -0.4], [22.0, -111.4, 1.0, 0.0, 0.2]]:
		crate(Vector3(e[0], float(e[3]), e[1]), Vector3.ONE * float(e[2]), e[4])
	for e: Array in [[35.0, -103.4, 1.0], [23.6, -111.8, 0.9], [15.4, -104.0, 1.0]]:
		barrel(Vector3(e[0], 0, e[1]), e[2])
	crate(Vector3(27.6, 0, -111.6), Vector3(3.4, 0.46, 0.7), 0.12)
	for k in 2:
		_part(_root, MeshKit.ring(0.5, 0.5, Vector2(0.10, 0.10), 24, 7), soft(Color(0.60, 0.46, 0.28)), Vector3(30.2, 0.1 + k * 0.18, -110.6))
	_part(_root, MeshKit.ring(SHAFT_R, SHAFT_R, Vector2(0.015, 0.16), 60, 5), brass(), Vector3(SHAFT.x, 0.01, SHAFT.z))
	for p: Vector3 in [Vector3(17.0, 0, -96.6), Vector3(16.2, 0, -97.8)]:
		_make_pot(p, _root, true)
	_light(Vector3(SHAFT.x, 3.0, SHAFT.z), Color(1.0, 0.64, 0.34), 2.6, 16.0)
	_say("shaft", "The floor ends here. There is another floor, a long way down.\n---\nFlick: \"I like this part! Just jump and open your wings!\"")
	_pack("shaft0", "shaft0", [["c", Vector3(SHAFT.x - 3.6, 0.3, SHAFT.z + 2.4)], ["c", Vector3(SHAFT.x + 3.4, 0.3, SHAFT.z - 3.6)], ["m", Vector3(SHAFT.x, 3.4, SHAFT.z)]])
	# the lock, on the back door of the works
	lock_works = way_lock("shaft0", "mould", "l_works", 0.5)
	# and the front door of them, bolted on the stair side
	enter("works")
	works_door = way_door("well1", "works", true, 0.5)
	carving(Vector3(18.4, 0, -45.0), PI * 0.5, T_WORKS_IN, "Read the notice")
	enter("well1")
	works_bolt = Interactable.new("Draw the bolt", 2.4, func() -> void: _open_works())
	works_bolt.position = way_point("well1", "works", 0.1) + Vector3(0, 1.0, 0)
	_root.add_child(works_bolt)


func _open_works() -> void:
	if done("works_front"):
		return
	mark("works_front")
	works_bolt.enabled = false
	_move_door(works_door, true)


func _restore_lofts() -> void:
	if done("roofs") or not done("k1"):
		_set_door(shop_door, true)
	_set_door(back_door, done("k1"))
	if done("k1") and not done("roofs"):
		# (she left by way of a save: the front is as open to her as the back)
		_set_door(shop_door, true)
	if done("roofs"):
		_set_door(court_door, true)
		(court_door.get_meta("bolt") as Interactable).enabled = false
	if done("works_front"):
		works_bolt.enabled = false
		_set_door(works_door, true)
