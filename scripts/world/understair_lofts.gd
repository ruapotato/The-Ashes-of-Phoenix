class_name UnderStairLofts
extends UnderStairDeeps
## The Under-Stair, the rooms between: what lies between a key and its lock.
##
##   y 18  THE DIPPING HOUSE  out of the back of Tallow's: frames that dip in and out of a vat as big as a room
##         THE BACK COURT     behind the houses of Old Street, and by an alley to the Landing
##   y 9   THE CANDLE WALK    north of the stair: long, narrow and very quiet, and it is listened to
##   y 9 to 0  THE ROPE SHAFT where the ringers' ropes went down, to the Moulding Room's back door

const VAT := Rect2(31.0, -17.2, 20.0, 8.4)             # the big vat in the Dipping House, wall to wall (x, z, width, depth)
const WAX_Y := TOP - 1.5
const FRAMES: Array[Vector2] = [Vector2(38.4, -15.4), Vector2(42.0, -13.0), Vector2(38.6, -10.6)]
const DIP := 5.2                                      # seconds from one dip of a frame to the next
const SHAFT := Vector3(21.0, 0, -94.5)
const SHAFT_R := 4.6

const T_DIP := "THE DIPPING HOUSE\n\nDown, up, and wait for it to set. Forty dips to a candle.\nNo standing on the frames.\n---\nUnderneath, in wax:\n\nWe all stand on the frames."
const T_COURT := "NO BALL GAMES."
const T_WALK := "THE CANDLE WALK\n\nFor going up and down in when one can't sleep.\nSOFTLY. There are people who can."
const T_SHAFT := "Eight ropes went down here, and a boy at the bottom of every one.\n---\nThe ropes were sold. Nobody can say what became of the boys. They are probably aldermen."
const T_WORKS_IN := "TRADE ENTRANCE IS BY THE STAIR.\n\n(Bolted on the stair side. Go and knock.)"

var shop_door: StaticBody3D           # Tallow's front door: it shuts when the till has been robbed
var back_door: StaticBody3D           # ...and the one behind the counter opens
var court_door: StaticBody3D
var frames: Array[AnimatableBody3D] = []
var _dip_t := 0.0
var works_bolt: Interactable
var works_door: StaticBody3D


func _plan_lofts() -> void:
	_chamber("dipping", "The Dipping House", "house", Vector3(41.0, TOP, -13.0), 9.2, 9.6, 6.4, {"p": 4.4, "piers": 0, "low": 3.0})
	_chamber("court", "The Back Court", "street", Vector3(16.0, TOP, -1.0), 7.6, 8.0, 9.4, {"p": 3.0, "piers": 0, "sd": 0.6})
	_chamber("walk", "The Candle Walk", "walk", Vector3(0, MID, -78.5), 5.6, 16.6, 5.8, {"p": 5.0, "piers": 10})
	_chamber("shaft", "The Rope Shaft", "works", Vector3(SHAFT.x, MID, SHAFT.z), 7.6, 7.6, 7.6, {"p": 2.2, "piers": 0, "sd": 3.0})
	_chamber("shaft0", "The Rope Shaft", "works", Vector3(SHAFT.x, 0, SHAFT.z), 7.6, 7.6, 9.0, {"tube": true, "p": 2.2, "piers": 0, "sd": 3.0, "low": 1.6})
	_way("tallow", "e", "dipping", -20.0)
	_way("dipping", "w", "court", -6.0)
	_way("court", "w", "landing", 0.6)
	_way("well2", "n", "walk", 0.0)
	_way("walk", "e", "shaft", -92.0)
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
		tell("Down in the shop the front door drops like a till. Then, a good deal more slowly, a door goes down behind the counter.\n---\nFlick: \"I think we've been SERVED.\""))


# ====================================================================== the dipping house

func _dipping() -> void:
	var r: Room = enter("dipping")
	r.back = Vector3(35.0, TOP + 0.3, -20.0)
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
	for k in 11:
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
			_part(b, MeshKit.tube(PackedVector3Array([Vector3(q.x, 0, q.y), Vector3(q.x * 0.5, 4.9, q.y * 0.5)]), [0.03, 0.03], 5), iron(), Vector3.ZERO)
		frames.append(b)
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(FRAMES[i].x - 2.2, TOP + 5.4, FRAMES[i].y), Vector3(FRAMES[i].x + 2.2, TOP + 5.4, FRAMES[i].y)]), [0.13, 0.13], 7), oak(), Vector3.ZERO)
	carving(Vector3(36.6, TOP, -19.4), 0.5, T_DIP, "Read the notice")
	for e: Array in [[47.8, -20.0, 1.0], [47.2, -6.0, 0.9], [46.4, -5.0, 1.0]]:
		barrel(Vector3(e[0], TOP, e[1]), e[2])
	candles(Vector3(45.6, TOP, -20.8), 9, 131, "house")
	_light(Vector3(41.0, TOP + 3.6, -13.0), Color(1.0, 0.80, 0.48), 3.0, 13.0)
	_light(Vector3(41.0, TOP - 0.6, -13.0), Color(1.0, 0.66, 0.30), 1.8, 8.0)
	dress_room("dipping", 5, [Vector3(47.6, 0, -20), Vector3(32, 0, -20), Vector3(33, 0, -6), Vector3(48, 0, -6), Vector3(50, 0, -13), Vector3(32, 0, -13)])
	for p: Vector3 in [Vector3(43.0, TOP, -21.2), Vector3(42.1, TOP, -21.4)]:
		_make_pot(p, _root, true)
	_say("dipping", "It is as hot as a kitchen. Three great frames go down into the vat, and think about it, and come up again with a little more candle on them.\n---\nFlick: \"Is that ALL candle? In there? That's a candle you could DROWN in.\"")
	_pack("dipping", "dipping", [["m", Vector3(45, TOP + 2.4, -13)]])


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
		put_back(ember, R("dipping").back if p.z < -12.0 else Vector3(37.4, TOP + 0.3, -6.4), true)
		if once("waxed"):
			tell("Flick, stiffly: \"I am a CANDLE.\"")


# ====================================================================== the back court

func _court() -> void:
	var r: Room = enter("court")
	r.back = Vector3(20.8, TOP + 0.3, -5.6)
	front(r, 0.55, 3.4, Color(0.72, 0.56, 0.42), false)
	front(r, 1.70, 3.4, Color(0.60, 0.64, 0.56), true)
	front(r, 4.30, 3.2, Color(0.78, 0.62, 0.42), false)
	# a pump in the middle, washing on three lines, and what is left of a game
	var pump := StaticBody3D.new()
	pump.position = Vector3(16.2, TOP, -0.6)
	_root.add_child(pump)
	_part(pump, MeshKit.column([[0.0, 1.0, 1.0], [0.3, 0.9, 0.9], [0.52, 1.0, 1.0], [0.5, 0.78, 0.78], [0.3, 0.72, 0.72], [0.3, 0.01, 0.01]], 18), stone("street"), Vector3.ZERO)
	_part(pump, MeshKit.column([[0.3, 0.16, 0.16], [1.5, 0.13, 0.13], [1.6, 0.2, 0.2], [1.8, 0.05, 0.05]], 10), iron(), Vector3(0, 0, -0.5))
	_part(pump, MeshKit.tube(PackedVector3Array([Vector3(0, 1.3, -0.4), Vector3(0, 1.36, 0.05), Vector3(0, 1.15, 0.14)]), [0.07, 0.06, 0.05], 7), iron(), Vector3.ZERO)
	WorldProps.cyl(pump, 1.0, 0.6)
	for n in 3:
		var line := PackedVector3Array()
		for k in 9:
			line.append(Vector3(10.0 + k * 1.5, TOP + 4.6 + n * 0.8 - 0.45 * sin(PI * k / 8.0), -4.8 + n * 3.4 + 0.2 * k))
		_part(_root, MeshKit.tube(line, _same(0.02, 9), 4), soft(Color(0.7, 0.6, 0.45)), Vector3.ZERO)
		for k in 3:
			_part(_root, rag_mesh(1.0, 1.2, [Color(0.82, 0.78, 0.68), Color(0.40, 0.52, 0.56), Color(0.78, 0.50, 0.34)][(k + n) % 3], Color(0.86, 0.82, 0.72), k + n * 4 + 20), painted("cloth", {"grain": 0.0}), line[2 + k * 2] + Vector3(0, -0.02, 0))
	_part(_root, _ball, soft(Color(0.70, 0.22, 0.16)), Vector3(12.6, TOP + 0.2, 2.0), Vector3.ONE * 0.2)
	carving(Vector3(12.2, TOP, -4.0), 0.7, T_COURT, "Read the notice")
	for e: Array in [[21.6, 0.4, 1.0], [21.8, -1.2, 0.9]]:
		barrel(Vector3(e[0], TOP, e[1]), e[2])
	pots([Vector3(20.4, TOP, 2.6), Vector3(11.2, TOP, -4.6), Vector3(10.6, TOP, -3.6)])
	spill([Vector3(16.0, TOP + 0.2, 2.4), Vector3(18.8, TOP + 0.2, 0.6), Vector3(14.0, TOP + 0.2, -2.6)], 5)
	lamp(Vector3(12.6, TOP, 3.4), "stand", Color(1.0, 0.74, 0.40), 2.4, 9.0)
	_light(Vector3(16.0, TOP + 6.0, -1.0), Color(0.62, 0.66, 0.90), 2.0, 13.0)
	# the alley: shut until she has come out by it
	court_door = way_door("court", "landing", not done("roofs"), 0.5)
	var bolt: Interactable = Interactable.new("Draw the bolt", 2.4, func() -> void: _open_alley())
	bolt.position = way_point("court", "landing", 0.12) + Vector3(0, 1.0, 0)
	bolt.name = "Bolt"
	_root.add_child(bolt)
	court_door.set_meta("bolt", bolt)
	_say("court", "Somebody's back yard. There is a ball in it, and it is still rolling.\n---\nFlick: \"I don't like that. ...I don't like that ONE BIT.\"")
	_pack("court", "court", [["c", Vector3(13.0, TOP + 0.3, 0.6)], ["c", Vector3(18.6, TOP + 0.3, -3.4)], ["u", Vector3(16.0, TOP + 0.2, 2.6)]])


func _open_alley() -> void:
	if done("roofs"):
		return
	mark("roofs")
	(court_door.get_meta("bolt") as Interactable).enabled = false
	_move_door(court_door, true)
	_set_door(shop_door, true)
	tell("The bolt goes back. At the end of the alley is the very first landing, with the evening still coming down the steps; and Old Street, and the way down.")


# ====================================================================== the candle walk

func _candle_walk() -> void:
	var r: Room = enter("walk")
	r.back = Vector3(0, MID + 0.3, -64.0)
	# a row of bed-ends down either side, a carpet down the middle, and a candle to every one
	for k in 6:
		var z: float = -66.2 - k * 4.6
		for sx: float in [-1.0, 1.0]:
			if sx > 0.0 and absf(z + 92.0) < 3.0:
				continue
			tomb(Vector3(sx * 3.9, MID, z), PI * 0.5, "bier", ["widow", "porter", "baker", "ringer"][(k + int(sx)) % 4] if k % 2 == 0 else "")
			if k % 2 == int(sx > 0.0):
				candles(Vector3(sx * 3.6, MID, z - 2.2), 4, 140 + k, "bier", k % 3 == 0)
	var run := soft(Color(0.40, 0.16, 0.24))
	for k in 9:
		_part(_root, MeshKit.round_box(Vector3(1.9, 0.03, 3.3), 0.01, 0.01, k), run, Vector3(0.05 * sin(k * 2.0), MID + 0.012, -64.4 - k * 3.4))
	carving(Vector3(-2.4, MID, -63.6), 0.5, T_WALK)
	_light(Vector3(0, MID + 4.0, -68), Color(0.92, 0.80, 1.0), 1.9, 10.0)
	_light(Vector3(0, MID + 4.0, -80), Color(0.62, 0.66, 1.0), 1.7, 10.0)
	_light(Vector3(0, MID + 4.0, -91), Color(1.0, 0.80, 0.56), 1.9, 10.0)
	for k in 5:
		for sx: float in [-1.0, 1.0]:
			if sx > 0.0 and k == 4:
				continue
			var lz: float = -68.4 - k * 4.6
			var wx: float = r.wall_at("e" if sx > 0.0 else "w", lz)
			candles(Vector3(wx - sx * 0.45, MID, lz), 3, 160 + k, "bier", false)
	draught(Vector3(0, MID, -93.6))
	_say("walk", "A long carpet, with beds down both sides of it. Something at the far end has its head on one side.\n---\nFlick, hardly at all: \"It can't SEE us. Shield up, small steps. Or be very quick and very sorry.\"")
	_pack("walk", "walk", [["h", Vector3(0.8, MID + 0.1, -74.6)], ["h", Vector3(-0.8, MID + 0.1, -85.4)]])


# ====================================================================== the rope shaft

func _rope_shaft() -> void:
	var r: Room = enter("shaft")
	r.back = Vector3(14.9, MID + 0.3, -92.2)
	carving(Vector3(15.2, MID, -96.8), 1.6, T_SHAFT, "Read the plate")
	_part(_root, MeshKit.ring(SHAFT_R + 0.1, SHAFT_R + 0.1, Vector2(0.12, 0.10), 44, 6), brass(), Vector3(SHAFT.x, MID + 0.03, SHAFT.z))
	# eight holes in a wheel of oak, and one rope that was missed
	for k in 8:
		var a: float = TAU * k / 8.0
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(SHAFT.x, MID + 6.4, SHAFT.z), Vector3(SHAFT.x + cos(a) * 6.6, MID + 6.0, SHAFT.z + sin(a) * 6.6)]), [0.13, 0.13], 6), oak(), Vector3.ZERO)
	_part(_root, MeshKit.ring(3.0, 3.0, Vector2(0.14, 0.12), 36, 6), oak(), Vector3(SHAFT.x, MID + 6.2, SHAFT.z))
	_part(_root, MeshKit.tube(PackedVector3Array([Vector3(SHAFT.x + 2.6, MID + 6.1, SHAFT.z), Vector3(SHAFT.x + 2.66, MID + 1.0, SHAFT.z + 0.05), Vector3(SHAFT.x + 2.6, 3.4, SHAFT.z), Vector3(SHAFT.x + 2.62, 2.2, SHAFT.z)]), [0.05, 0.05, 0.05, 0.09], 7), soft(Color(0.72, 0.56, 0.34)), Vector3.ZERO)
	_light(Vector3(SHAFT.x, MID + 4.4, SHAFT.z), Color(1.0, 0.70, 0.42), 2.4, 12.0)
	dress_room("shaft", 5, [Vector3(13, 0, -92)])
	# three rests on the way down, and something shining over each
	enter("shaft0")
	R("shaft0").back = Vector3(24.6, 0.3, -89.4)
	for e: Array in [[0.4, 6.4], [2.5, 4.3], [4.6, 2.2]]:
		var at := Vector3(SHAFT.x + cos(float(e[0])) * 6.0, float(e[1]), SHAFT.z + sin(float(e[0])) * 6.0)
		var shelf := StaticBody3D.new()
		shelf.position = at
		shelf.rotation.y = -float(e[0])
		_root.add_child(shelf)
		_part(shelf, MeshKit.round_box(Vector3(3.8, 0.34, 2.6), 0.06, 0.03), oak(), Vector3(0, -0.17, 0))
		for sz: float in [-0.9, 0.9]:
			_part(shelf, MeshKit.tube(PackedVector3Array([Vector3(1.9, -2.0, sz), Vector3(-1.0, -0.3, sz)]), [0.1, 0.09], 6), iron(), Vector3.ZERO)
		WorldProps.collider(shelf, Vector3(3.8, 0.34, 2.6), Vector3(0, -0.17, 0))
		spill([at + Vector3(-cos(float(e[0])) * 0.4, 0.3, -sin(float(e[0])) * 0.4)], 5)
	for k in 3:
		_part(_root, MeshKit.ring(0.6, 0.6, Vector2(0.10, 0.10), 24, 7), soft(Color(0.60, 0.46, 0.28)), Vector3(16.8, 0.1 + k * 0.18, -97.4))
	for p: Vector3 in [Vector3(15.6, 0, -91.6), Vector3(15.0, 0, -92.6)]:
		_make_pot(p, _root, true)
	_light(Vector3(SHAFT.x, 3.0, SHAFT.z), Color(1.0, 0.64, 0.34), 2.0, 11.0)
	_say("shaft", "The floor stops. A long way down there is another one.\n---\nFlick: \"Oh, GOOD. This bit I can help with. Jump.\"")
	_pack("shaft0", "shaft0", [["c", Vector3(SHAFT.x - 2.4, 0.3, SHAFT.z + 1.4)], ["c", Vector3(SHAFT.x + 2.0, 0.3, SHAFT.z - 2.0)], ["m", Vector3(SHAFT.x, 3.4, SHAFT.z)]])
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
