class_name HeartwoodSapworks
extends HeartwoodRoots
## The Heartwood, second level: the Sapworks (floor y = -9), dead until the first tap is turned.
##
##   the Pool (foot of the shaft) -> Sluice Room -> Amber Hall -> Weigh Room (key 4) and the Year Room (second
##   tap) ; the Store (an ember shard) ; and the sap lift, which goes up the middle of the shaft

const WORKS := -9.0
const BOWL := Vector2(4.6, -34.2)      # where the lift's bowl hangs, in the shaft
const LIFT_TOP := 9.12
const NAMES: Array[String] = ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth"]
const YEAR_W := 0.70                   # how broad one year is, on the floor of the Year Room
const YEARS_ASKED: Array[int] = [4, 11, 10]
const FIRES: Array[int] = [4, 8]
const EMPTY: Array[int] = [1, 5, 11]   # years with no gold in them (the first is the seed)

const T_POOL := "THE POOL\n\nNORTH: the sluice room. SOUTH: the root stairs.\nWEST: the year room. EAST: the storeroom.\nUP: the lift. Light things only."
const T_STORE := "STOREROOM.\n\nBarred from the inside."
const T_SLUICE := "THE SLUICE ROOM\n\nThere are three gates. The HEART gate sends the sap west or east.\nThe WEST gate sends it on to the weigh room, or down the drain.\nThe EAST gate sends it on to the pool and the lift, or down the drain.\n\nThere are three levers, and two of them move more than one gate:\nOAK turns the heart gate AND the west gate.\nASH turns the west gate AND the east gate.\nELM turns only the east gate."
const T_AMBER := "THE AMBER HALL\n\nThe nest by the north wall opens the grating while you stand on it."
const T_WEIGH := "THE WEIGH ROOM\n\nNine eggs. Eight are stone, one is ash. ASH IS LIGHTER.\n\nThree weighings.\nPut the ash egg ALONE in the west pan, under the knocker."
const T_YEARS := "THE YEAR ROOM\n\nEach ring in the floor is one year. Count from the middle. The seed in the middle is year one.\nA black ring means there was a fire. Gold leaves mean the birds nested here that year.\n\nPUT THE EGG ON THE RIGHT RING, AND STEP AWAY FROM IT.\n\nI.  The year of the first fire.\nII.  The year the birds did not come, though nothing had burned since they came back.\nIII.  The year the door was made.\n\n(A page from a diary is pinned up next to this.)"
const T_PAGE := "This is a page from the forester's diary.\n---\n\"Year eight. We had the second fire. We lost almost everything.\"\n---\n\"Year nine. The birds came BACK, right in the next summer!\"\n---\n\"And the summer after THAT I grew the tree a door.\""
const T_LIFT := "THE LIFT\n\nRuns when there is sap under it. Eggs only."
const T_TAP2 := "THE SECOND TAP"

# the pool, the knot, the lift
var lock_stair: StaticBody3D
var lock_sluice: StaticBody3D
var _knot: Node3D
var _knot_south: Node3D
var bowl: AnimatableBody3D
var bowl_t := 0.0
var _bowl_wait := 0.0
var _column: MeshInstance3D
# the sluices
var gates: Array[bool] = [false, true, false]        # heart: west?   west: on?   east: on?
var lever_its: Array[Interactable] = []
var _lever_arms: Array[Node3D] = []
var _boards: Array = []           # [node for open = true side, node for open = false side], per gate
var pulls := 0
# the amber hall
var grille: Node3D
var grille_plate: EggPlate
var door_weigh: StaticBody3D
var lock_years: StaticBody3D
# the weigh room
var false_egg := 0
var egg_at: Array[int] = []       # 0 in its nest, 1 west pan, 2 east pan
var egg_its: Array[Interactable] = []
var _egg_nodes: Array[Node3D] = []
var _nest_spots: Array[Vector3] = []
var swings := 0
var beam_it: Interactable
var knock_it: Interactable
var _beam: Node3D
var _pans: Array[Node3D] = []
var weighed := false
# the year room
var year_step := 0
var _year_wait := -1.0
var _year_seen: PhoenixEgg
var _year_rings: Array[MeshInstance3D] = []
var _tap2_node: Node3D
var tap2_it: Interactable
var door_years_foot: StaticBody3D
# the store
var door_store: StaticBody3D
var store_it: Interactable


func _build_sapworks() -> void:
	_pool_room()
	_sluice()
	_amber_hall()
	_weigh_room()
	_year_room()
	_store()


# ====================================================================== the pool, and the lift

func _pool_room() -> void:
	var r: Room = enter("foot")
	r.back = Vector3(-8.6, WORKS + 0.3, -35.5)
	sap("pool", "foot", disc_poly(Vector2(0, -30), 4.4, 34), Vector3.ZERO)
	sap("store_run", "foot", rect_poly(4.0, 20.4, -28.8, -27.2), Vector3(1.5, 0, 0), false)
	winding(Vector2(0, -30), 5.0, 7.6, deg_to_rad(-82), deg_to_rad(-386), WORKS, 0.0, "sap")
	carving(Vector3(-2.6, WORKS, -20.2), 0.0, T_POOL)
	carving(Vector3(7.2, WORKS, -37.6), 0.4, T_LIFT)
	enter("foot")
	lock_stair = way_lock("foot", "stairtop", "l_stair", 0.5)
	# the knots: ways the tree is not using, clenched shut until it has a reason to
	lock_sluice = way_lock("foot", "sluice", "l_sluice", 0.62)
	_knot = _clench(way_point("foot", "sluice", 0.02), 1.0, "A big knot in the wood blocks the way. It is dry.\n\nIt will not open until the tree has some sap again.")
	_knot_south = _clench(way_point("foot", "stairtop", 0.02), -1.0, "A big knot in the wood blocks the way. When you put your ear to it, you can hear the end of a song.")
	# the bowl of the lift, and the pillar of sap that will carry it
	bowl = mover(Vector3(BOWL.x, WORKS + 0.16, BOWL.y), 0.62, 0.24)
	_part(bowl, _nest_mesh(), _mat("straw_", func() -> ShaderMaterial: return Mats.toon(Color(0.86, 0.62, 0.26), {"outline": 0.012, "emission": Color(0.25, 0.13, 0.02), "grain": 0.0})), Vector3(0, -0.10, 0), Vector3.ONE * 0.66)
	_part(bowl, MeshKit.column([[-0.42, 0.10, 0.10], [-0.30, 0.42, 0.42], [-0.10, 0.62, 0.62], [0.0, 0.64, 0.64]], 18), _gold, Vector3.ZERO)
	_column = _part(_root, MeshKit.column([[0.0, 0.50, 0.50], [0.2, 0.36, 0.36], [0.85, 0.32, 0.32], [1.0, 0.40, 0.40]], 14), _mat("amber", func() -> ShaderMaterial: return Mats.toon(Color(1.0, 0.58, 0.14), {"color2": Color(1.0, 0.76, 0.30), "gradient": 1.0, "emission": Color(1.1, 0.42, 0.05), "outline": 0.0, "spec": 1.0, "rim": 0.8})), Vector3(BOWL.x, WORKS - 0.6, BOWL.y))
	_column.visible = false
	dress_room("foot", 7)
	pots([Vector3(-10.4, WORKS, -36.0), Vector3(-9.6, WORKS, -36.9)])
	heart_pots([Vector3(10.6, WORKS, -23.4), Vector3(9.8, WORKS, -22.4)])      # (she comes down here hurt, and the Blind Roots are next)
	litter(r, 18, 6)
	_say("foot", "Flick: \"Look at all these pipes, and they're all dry. I think there used to be a lot of sap in here.\"", func() -> bool: return not done("tap1"))
	_say("foot", "Flick: \"Look, it's full! And it glows! I drank some, and it's really sweet.\"", func() -> bool: return done("tap1"))


func _clench(at: Vector3, face: float, says: String) -> Node3D:
	var k_: StaticBody3D = StaticBody3D.new()
	k_.position = at
	_root.add_child(k_)
	WorldProps.collider(k_, Vector3(4.2, 3.8, 0.8), Vector3(0, 1.8, 0))
	for k in 9:
		var a: float = k * 0.7
		var o := Vector3(cos(a) * 2.2, 1.8 + sin(a) * 2.0, 0.1 * (k % 3))
		_part(k_, MeshKit.tube(MeshKit.bezier(o, o * 0.6 + Vector3(sin(a) * 0.8, 0.7, 0.35 * face), Vector3(-sin(a) * 0.7, 1.8 + cos(a) * 0.7, 0.4 * face), Vector3(-cos(a) * 1.9, 1.8 - sin(a) * 1.8, 0.0), 8), [0.42, 0.42, 0.40, 0.38, 0.36, 0.34, 0.32, 0.30, 0.26], 8), wood("roots"), Vector3.ZERO)
	var it := Interactable.new("Put a hand on the knot", 2.4, func() -> void: tell(says))
	it.position = Vector3(0, 1.2, 1.4 * face)
	k_.add_child(it)
	return k_


## True when the sluices send sap to the lift, and the second tap gives it something to push with.
func lift_ready() -> bool:
	return done("tap2") and gates[2] and not gates[0]


func _tick_lift(ember: EmberPlayer, delta: float) -> void:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	var top: Vector3 = bowl.global_position
	var has_egg := false
	if egg != null:
		var d: Vector3 = egg.global_position - top
		has_egg = Vector2(d.x, d.z).length() < 0.62 and d.y > -0.4 and d.y < 0.7
	var e: Vector3 = ember.global_position - top
	var boots: bool = ember._ash <= 0.0 and Vector2(e.x, e.z).length() < 0.75 and absf(e.y) < 0.35
	var want: float = WORKS + 0.16
	if has_egg and lift_ready():
		want = LIFT_TOP
		_bowl_wait = 1.5
	elif _bowl_wait > 0.0:
		_bowl_wait -= delta          # somebody has just hatched in it: a moment to step off
		want = top.y
	var y: float = move_toward(top.y, want, delta * (2.4 if want > top.y else 3.4))
	bowl.position.y = y
	_column.visible = y > WORKS + 0.3 or (lift_ready() and has_egg)
	_column.scale = Vector3(1, maxf(0.05, y - (WORKS - 0.6) - 0.3), 1)
	# an egg in the bowl, and nothing doing: it says what is the matter
	if has_egg and not lift_ready() and not ember.hatching:
		_lift_dud += delta
		if _lift_dud > 1.4 and _lift_dud - delta <= 1.4:
			if not done("tap2"):
				tell("The bowl moves a little and stops. There is some sap under it, but not enough.\n---\nFlick: \"It wants to go up! I think it's just thirsty.\"")
			elif gates[0]:
				tell("The bowl moves a little and stops. There is no sap coming this way.\n---\nFlick: \"All the sap is going somewhere else. I can hear it.\"")
			else:
				tell("The bowl moves a little and stops. The sap comes this way, but then it goes down the drain.\n---\nFlick: \"Oh no, it's all running away!\"")
	else:
		_lift_dud = 0.0
	if boots and y < WORKS + 0.3 and lift_ready() and not _said.has("boots"):
		_said["boots"] = true
		tell("You are too heavy for the bowl, and it does not move.")


var _lift_dud := 0.0             # how long an egg has sat in the bowl with nothing under it
var _said: Dictionary = {}


# ====================================================================== the sluice room

func _sluice() -> void:
	var r: Room = enter("sluice")
	r.back = Vector3(0, WORKS + 0.3, -49.4)
	var bed := func(id: String, x0: float, x1: float, z0: float, z1: float, flow: Vector3, lit: bool = false) -> void:
		sap(id, "sluice", rect_poly(x0, x1, z0, z1), flow, lit)
	bed.call("s_in", -0.8, 0.8, -70.8, -58.3, Vector3(0, 0, 1.4), true)
	bed.call("s_heart", -0.8, 0.8, -58.3, -56.7, Vector3.ZERO)
	bed.call("s_w1", -3.8, -0.8, -58.3, -56.7, Vector3(-1.4, 0, 0))
	bed.call("s_wj", -5.4, -3.8, -58.3, -56.7, Vector3.ZERO)
	bed.call("s_w2", -5.4, -3.8, -56.7, -55.3, Vector3(0, 0, 1.4))
	bed.call("s_w3", -5.4, -3.8, -55.3, -53.7, Vector3(-1.4, 0, 0))
	bed.call("s_w4", -18.2, -5.4, -55.3, -53.7, Vector3(-1.6, 0, 0), true)
	bed.call("s_wd", -5.4, -3.8, -62.4, -58.3, Vector3(0, 0, -1.2))
	bed.call("s_e1", 0.8, 3.8, -58.3, -56.7, Vector3(1.4, 0, 0))
	bed.call("s_ej", 3.8, 5.4, -58.3, -56.7, Vector3.ZERO)
	bed.call("s_e2", 3.8, 5.4, -56.7, -33.4, Vector3(0, 0, 1.6), true)
	bed.call("s_ed", 5.4, 9.2, -58.3, -56.7, Vector3(1.2, 0, 0))
	# the spout the first tap feeds
	var a: float = r.angle_at("n", 0.0)
	weep(r, a - 0.10, 3.6)
	weep(r, a + 0.10, 3.2)
	# drains: a grating the stream falls through
	bars(Vector3(-4.6, WORKS - 0.4, -62.2), Vector3(1.6, 0.9, 0.2))
	bars(Vector3(9.0, WORKS - 0.4, -57.5), Vector3(0.2, 0.9, 1.6))
	# the gates: at each parting two boards, one up while the other is down
	for g: Array in [[Vector3(-0.95, 0, -57.5), false, Vector3(0.95, 0, -57.5), false], [Vector3(-4.6, 0, -56.55), true, Vector3(-4.6, 0, -58.45), true], [Vector3(4.6, 0, -56.55), true, Vector3(5.55, 0, -57.5), false]]:
		_boards.append([_board(g[0], g[1]), _board(g[2], g[3])])
	var levers: Array = [["OAK", -2.6], ["ASH", 0.0], ["ELM", 2.4]]
	for i in 3:
		var lv: Array = lever(Vector3(float(levers[i][1]), WORKS, -51.9), 0.0, "Pull the %s lever" % levers[i][0], func() -> void: _pull(i), 1.7)
		lever_its.append(lv[0])
		_lever_arms.append(lv[1])
	carving(Vector3(-4.8, WORKS, -50.2), 0.6, T_SLUICE)
	dress_room("sluice", 9)
	pots([Vector3(-7.4, WORKS, -51.0), Vector3(9.4, WORKS, -52.4), Vector3(8.8, WORKS, -64.6), Vector3(-9.6, WORKS, -64.2)])
	litter(r, 18, 60)
	hanging(r, 7, 2.2, 61)
	# spare boards for the gates, stacked where they were left, and lumps the spout has dripped over the years
	for e: Array in [[8.6, -61.4, 0.5], [-9.4, -61.0, -0.4]]:
		for k in 4:
			_part(_root, MeshKit.round_box(Vector3(1.7, 0.13, 0.95), 0.04, 0.03, k), door_wood(), Vector3(float(e[0]) + 0.05 * k, WORKS + 0.07 + k * 0.135, float(e[1]))).rotation.y = float(e[2]) + 0.09 * sin(k * 2.0)
	HeartwoodProps.amber(self, Vector3(-4.4, WORKS, -67.0), 1.1, "feather", 0.5)
	HeartwoodProps.amber(self, Vector3(4.6, WORKS, -67.2), 0.9, "beetle", -0.5)
	_light(Vector3(0, WORKS + 4.8, -62.0), Color(1.0, 0.70, 0.38), 2.2, 13.0)
	_pack("sluice", "sluice", [["t", Vector3(1.5, WORKS + 0.1, -54.6)]])
	_say("sluice", "Flick: \"Three levers! I want to pull all of them.\"")


func _board(at: Vector3, along_x: bool) -> Node3D:
	var b := StaticBody3D.new()
	b.collision_layer = 4
	b.position = Vector3(at.x, WORKS, at.z)
	_root.add_child(b)
	var size := Vector3(1.6, 0.95, 0.14) if along_x else Vector3(0.14, 0.95, 1.6)
	WorldProps.collider(b, size, Vector3(0, -0.42, 0))
	for k in 4:
		var o: float = (k - 1.5) * 0.4
		_part(b, MeshKit.round_box(Vector3(0.38, 0.95, 0.12) if along_x else Vector3(0.12, 0.95, 0.38), 0.03, 0.02, k), door_wood(), Vector3(o, -0.42, 0) if along_x else Vector3(0, -0.42, o))
	_part(b, MeshKit.tube(PackedVector3Array([Vector3(-0.85, 0.02, 0), Vector3(0.85, 0.02, 0)]) if along_x else PackedVector3Array([Vector3(0, 0.02, -0.85), Vector3(0, 0.02, 0.85)]), [0.07, 0.07], 8), _gold, Vector3.ZERO)
	return b


func _pull(i: int) -> void:
	pulls += 1
	_throw(i)
	if i == 0 or i == 1:
		gates[1] = not gates[1]
	if i == 0:
		gates[0] = not gates[0]
	if i == 1 or i == 2:
		gates[2] = not gates[2]
	_flow()
	if not done("tap1"):
		tell("You hear some wood moving under the floor, but there is no sap in there.")


func _throw(i: int) -> void:
	throw_arm(_lever_arms[i], _lever_arms[i].rotation.x < 0.0)


func _set_boards(at_once: bool) -> void:
	for i in 3:
		for k in 2:
			var up: bool = gates[i] == (k == 0)
			var b: Node3D = _boards[i][k]
			var y: float = WORKS + (1.22 if up else 0.0)
			if at_once:
				b.position.y = y
			elif absf(b.position.y - y) > 0.01:
				create_tween().tween_property(b, "position:y", y, 0.7).set_trans(Tween.TRANS_SINE)


## Where the sap goes, from the taps that are open and the gates as they stand.
func _flow() -> void:
	super()
	var quiet: bool = not _live
	var on: bool = done("tap1")
	var west: bool = on and gates[0]
	var east: bool = on and not gates[0]
	set_sap("pool", on, quiet)
	set_sap("store_run", on, quiet)
	for e: Array in [["s_in", on], ["s_heart", on], ["s_w1", west], ["s_wj", west], ["s_w2", west and gates[1]], ["s_w3", west and gates[1]], ["s_w4", west and gates[1]], ["s_wd", west and not gates[1]], ["s_e1", east], ["s_ej", east], ["s_e2", east and gates[2]], ["s_ed", east and not gates[2]], ["a_run", west and gates[1]], ["a_end", west and gates[1]], ["w_basin", west and gates[1]]]:
		set_sap(e[0], e[1], quiet)
	pool("s_heart").flow = Vector3(-1.5 if gates[0] else 1.5, 0, 0)
	pool("s_wj").flow = Vector3(0, 0, 1.5 if gates[1] else -1.5)
	pool("s_ej").flow = Vector3(0, 0, 1.5) if gates[2] else Vector3(1.5, 0, 0)
	_set_boards(quiet)


func _unclench(at_once: bool) -> void:
	for k: Array in [[_knot, "tap1"], [_knot_south, "choir"]]:
		if not is_instance_valid(k[0]) or not done(k[1]):
			continue
		if at_once:
			(k[0] as Node).queue_free()
			continue
		var tw := create_tween()
		tw.tween_property(k[0], "scale", Vector3(1.3, 0.05, 1.0), 1.4)
		tw.tween_callback((k[0] as Node).queue_free)


# ====================================================================== the amber hall

func _amber_hall() -> void:
	var r: Room = enter("amber")
	r.back = Vector3(-20.0, WORKS + 0.3, -60.0)
	sap("a_run", "amber", rect_poly(-30.0, -18.2, -55.3, -53.7), Vector3(-1.6, 0, 0))
	sap("a_end", "amber", rect_poly(-50.9, -30.0, -55.3, -53.7), Vector3(-1.6, 0, 0), false)
	grille = bars(Vector3(-30.0, WORKS - 0.35, -54.5), Vector3(0.2, 1.0, 1.6))
	grille.set_meta("shut_y", grille.position.y)
	# beyond the grating the stream goes on under a hollow log: what is to go down it must come down it
	var trunk := StaticBody3D.new()
	_root.add_child(trunk)
	for sz: float in [-1.0, 1.0]:
		WorldProps.collider(trunk, Vector3(11.4, 1.1, 0.3), Vector3(-36.3, WORKS + 0.45, -54.5 + sz * 1.0))
	WorldProps.collider(trunk, Vector3(11.4, 0.3, 2.2), Vector3(-36.3, WORKS + 0.98, -54.5))
	var arch := PackedVector3Array()
	var idx := PackedInt32Array()
	var uvs := PackedVector2Array()
	for i in 17:
		for j in 11:
			var a: float = PI * j / 10.0
			var rad: float = 1.18 + 0.07 * sin(i * 1.7 + j)
			arch.append(Vector3(-30.5 - i * 0.74, WORKS - 0.05 + sin(a) * rad, -54.5 + cos(a) * rad))
			uvs.append(Vector2(j * 0.36, i * 0.74))
	for i in 16:
		for j in 10:
			var p: int = i * 11 + j
			idx.append_array(PackedInt32Array([p, p + 1, p + 11, p + 1, p + 12, p + 11]))
	for i in range(0, idx.size(), 3):
		var c: Vector3 = (arch[idx[i]] + arch[idx[i + 1]] + arch[idx[i + 2]]) / 3.0
		if (arch[idx[i + 2]] - arch[idx[i]]).cross(arch[idx[i + 1]] - arch[idx[i]]).dot(c - Vector3(c.x, WORKS, -54.5)) < 0.0:
			var t: int = idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = t
	_part(_root, MeshKit.build(arch, uvs, idx), bark("sap"), Vector3.ZERO)
	_part(_root, MeshKit.ring(1.14, 1.14, Vector2(0.13, 0.13), 24), wood("sap"), Vector3(-30.5, WORKS - 0.05, -54.5)).rotation = Vector3(0, 0, PI * 0.5)
	grille_plate = EggPlate.new(0.95, false)
	dull(grille_plate)
	grille_plate.position = Vector3(-28.2, WORKS, -66.4)      # ("by the north wall", as the carving says: the hall grew and left it in the middle)
	_root.add_child(grille_plate)
	grille_plate.changed.connect(func(down: bool) -> void:
		create_tween().tween_property(grille, "position:y", float(grille.get_meta("shut_y")) + (1.3 if down else 0.0), 0.5))
	carving(Vector3(-24.6, WORKS, -62.4), 0.3, T_AMBER)
	# (they stand round the walls like people waiting: the biggest is twice her height)
	HeartwoodProps.amber(self, Vector3(-37.6, WORKS, -63.4), 1.9, "feather", 0.9)
	HeartwoodProps.amber(self, Vector3(-22.4, WORKS, -49.6), 1.3, "beetle", 2.6)
	HeartwoodProps.amber(self, Vector3(-37.4, WORKS, -49.8), 1.5, "nest", 2.2)
	HeartwoodProps.amber(self, Vector3(-31.6, WORKS, -67.0), 1.4, "beetle", 0.1)
	HeartwoodProps.amber(self, Vector3(-22.8, WORKS, -65.4), 1.0, "nest", -0.6)
	HeartwoodProps.amber(self, Vector3(-30.6, WORKS, -47.4), 0.9, "feather", 3.0)
	_light(Vector3(-30.0, WORKS + 6.4, -60.0), Color(1.0, 0.72, 0.38), 3.0, 17.0)
	_light(Vector3(-28.0, WORKS + 5.6, -50.0), Color(1.0, 0.66, 0.34), 2.0, 13.0)
	hanging(r, 9, 2.8, 17)
	var look := Interactable.new("Look into the amber", 2.0, func() -> void: tell("There is a red and gold feather in the amber. It is as long as your arm.\n---\nFlick: \"That's much too big to be from one of us. What kind of bird has feathers like THAT?\""))
	look.position = Vector3(-36.6, WORKS + 1.0, -61.7)
	_root.add_child(look)
	door_weigh = way_door("amber", "weigh", true, 0.4)
	lock_years = way_lock("amber", "years", "l_years", 0.5)
	dress_room("amber", 9)
	litter(r, 24, 16)
	pots([Vector3(-41.0, WORKS, -57.4), Vector3(-19.4, WORKS, -57.6), Vector3(-26.6, WORKS, -67.6)])
	_pack("amber", "amber", [["c", Vector3(-26, WORKS + 0.3, -57.6)], ["m", Vector3(-28, WORKS + 3.2, -59)], ["m", Vector3(-32, WORKS + 3.2, -62)]])
	_pack("amber2", "amber", [["mantis", Vector3(-30.5, WORKS + 0.1, -60.6)]], once_down("amber", 1))


## The hollow log is one more place with no room to stand: she comes out where it was taking the egg, in the weigh room.
func _out_from_under(ember: EmberPlayer) -> void:
	var p: Vector3 = ember.global_position
	if not ember.hatching and ember._ash <= 0.0 and p.x > -42.3 and p.x < -30.3 and absf(p.z + 54.5) < 0.95 and p.y < WORKS + 0.4 and p.y > WORKS - 1.6:
		for hl: Dictionary in _halls:
			if hl["kind"] == "sap" and hl["a"] == "amber" and hl["b"] == "weigh":
				_set_out(ember, hl, true)
				return
	super(ember)


# ====================================================================== the weigh room

func _weigh_room() -> void:
	var r: Room = enter("weigh")
	r.back = Vector3(-50.1, WORKS + 0.3, -59.2)
	sap("w_basin", "weigh", disc_poly(Vector2(-52.1, -54.5), 1.5, 18), Vector3(-0.7, 0, 0))
	var bar: Array = lever(Vector3(-49.7, WORKS, -62.2), PI * 0.75, "Lift the bar on the door", func() -> void:
		if not done("weigh_door"):
			mark("weigh_door")
			_move_door(door_weigh, true)
			tell("You lift the bar, and the door to the Amber Hall opens."))
	bar[0].reach = 1.8
	carving(Vector3(-52.3, WORKS, -58.4), PI * 0.5, T_WEIGH)
	# the scale
	var c := Vector3(-56.9, WORKS, -56.6)
	var post := StaticBody3D.new()
	post.position = c
	_root.add_child(post)
	_part(post, MeshKit.column([[0.0, 0.9, 0.7], [0.2, 0.5, 0.42], [1.2, 0.24, 0.24], [2.9, 0.20, 0.20], [3.2, 0.32, 0.32]], 12), wood("sap"), Vector3.ZERO)
	WorldProps.cyl(post, 0.4, 3.0)
	_beam = Node3D.new()
	_beam.position = Vector3(0, 3.05, 0)
	post.add_child(_beam)
	_part(_beam, MeshKit.tube(MeshKit.bezier(Vector3(-2.3, 0.0, 0), Vector3(-1.0, 0.42, 0), Vector3(1.0, 0.42, 0), Vector3(2.3, 0.0, 0), 12), _same(0.12, 13), 8), wood("gallery"), Vector3.ZERO)
	_part(_beam, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), _gold, Vector3(0, 0.55, 0), Vector3.ONE * 0.4)
	for sx: float in [-1.0, 1.0]:
		var pan := Node3D.new()
		pan.position = c + Vector3(sx * 2.3, 1.15, 0)
		_root.add_child(pan)
		_part(pan, MeshKit.column([[-0.16, 0.10, 0.10], [-0.10, 0.5, 0.5], [0.05, 0.80, 0.80], [0.08, 0.76, 0.76], [0.0, 0.4, 0.4]], 20), _gold, Vector3.ZERO)
		for k in 3:
			var a: float = TAU * k / 3.0 + 0.5
			_part(pan, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.76, 0.05, sin(a) * 0.76), Vector3(0, 1.85, 0)]), [0.018, 0.018], 5), paint("cord", Color(0.72, 0.60, 0.42), {"outline": 0.0}), Vector3.ZERO)
		_pans.append(pan)
	# the knocker: a stone on a root, over the west pan
	root(PackedVector3Array([c + Vector3(-3.6, 5.2, 0.4), c + Vector3(-2.9, 4.6, 0.2), c + Vector3(-2.35, 4.0, 0)]), 0.16, 0.09, "sap")
	_part(_root, MeshKit.blob(6, 0.2, 1.4), paint("stone", Color(0.50, 0.48, 0.48), {"outline": 0.014, "grain": 0.4}), c + Vector3(-2.3, 3.75, 0), Vector3.ONE * 0.38)
	beam_it = lever(c + Vector3(0.0, 0, 1.7), 0.0, "Let the beam swing", _swing, 1.6)[0]
	knock_it = lever(c + Vector3(-2.6, 0, 1.9), 0.0, "Let the knocker fall on the west pan", _knock, 1.6)[0]
	# nine nests round the wall, each marked with as many dots as its place in the row
	for i in 9:
		var a: float = lerpf(2.05, 4.55, i / 8.0)
		var e: Vector2 = r.edge(a, -1.25)
		var at := Vector3(e.x, WORKS, e.y)
		var stand := StaticBody3D.new()
		stand.position = at
		_root.add_child(stand)
		_part(stand, MeshKit.column([[0.0, 0.42, 0.42], [0.2, 0.30, 0.30], [0.7, 0.28, 0.28], [0.82, 0.40, 0.40]], 11), wood("sap"), Vector3.ZERO)
		WorldProps.cyl(stand, 0.36, 0.9)
		nest(at + Vector3(0, 0.80, 0), 0.42)
		var inn: Vector2 = (Vector2(r.c.x, r.c.z) - e).normalized()
		for k in i + 1:
			var row: int = k / 3
			_part(_root, _ball, _gold, at + Vector3(inn.x * 0.33 + inn.y * ((k % 3) - 1) * 0.12, 0.62 - row * 0.12, inn.y * 0.33 - inn.x * ((k % 3) - 1) * 0.12), Vector3.ONE * 0.045)
		_nest_spots.append(at + Vector3(0, 0.88, 0))
		var egg := Node3D.new()
		_root.add_child(egg)
		egg_shape(egg, Vector3.ZERO, 0.42, Color(0.70, 0.66, 0.60))
		for k in i + 1:
			var b: float = TAU * k / 9.0
			_part(egg, _ball, paint("dot", Color(0.25, 0.16, 0.12), {"outline": 0.0}), Vector3(cos(b) * 0.162, 0.20, sin(b) * 0.162), Vector3.ONE * 0.026)
		egg.position = _nest_spots[i]
		_egg_nodes.append(egg)
		egg_at.append(0)
		var it := Interactable.new("", 1.25, func() -> void: _carry(i))
		it.position = at + Vector3(inn.x * 0.7, 0.9, inn.y * 0.7)
		_root.add_child(it)
		egg_its.append(it)
	false_egg = _rng.randi() % 9 if weigh_seed < 0 else weigh_seed
	key_source("k4")
	_name_eggs()
	dress_room("weigh", 5)
	litter(r, 14, 90)
	_say("weigh", "Flick: \"One of these nine eggs is a fake, but they all look the same to me.\"")


## Tests may fix which egg is the false one (-1: any).
static var weigh_seed := -1


func _name_eggs() -> void:
	for i in 9:
		egg_its[i].prompt = ["Lay the %s egg in the WEST pan", "Move the %s egg to the EAST pan", "Take the %s egg back out"][egg_at[i]] % NAMES[i]


func _carry(i: int) -> void:
	if weighed:
		tell("You have already found the fake egg, so you put this one back in its nest.")
		return
	egg_at[i] = (egg_at[i] + 1) % 3
	Sfx.play("pickup", -10.0, 0.6 + 0.2 * egg_at[i])
	_name_eggs()
	_lay_eggs(0.35)


func _on_pan(k: int) -> Array[int]:
	var out: Array[int] = []
	for i in 9:
		if egg_at[i] == k:
			out.append(i)
	return out


func _lay_eggs(seconds: float) -> void:
	for i in 9:
		var to: Vector3 = _nest_spots[i]
		if egg_at[i] > 0:
			var mates: Array[int] = _on_pan(egg_at[i])
			var k: int = mates.find(i)
			var a: float = TAU * k / maxf(mates.size(), 1.0)
			to = _pans[egg_at[i] - 1].position + (Vector3(cos(a) * 0.36, 0.04, sin(a) * 0.36) if mates.size() > 1 else Vector3(0, 0.02, 0))
		if seconds <= 0.0:
			_egg_nodes[i].position = to
		else:
			create_tween().tween_property(_egg_nodes[i], "position", to, seconds).set_trans(Tween.TRANS_SINE)


func _weight(k: int) -> float:
	var w := 0.0
	for i in _on_pan(k):
		w += 0.6 if i == false_egg else 1.0
	return w


func _tip(lean: float) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(_beam, "rotation:z", -lean * 0.17, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in 2:
		var sx: float = -1.0 if k == 0 else 1.0
		tw.tween_property(_pans[k], "position:y", WORKS + 1.15 - sx * lean * 0.40, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(_lay_eggs.bind(0.12))


func _swing() -> void:
	if weighed:
		tell("You swing the beam, but there are no eggs left to weigh.")
		return
	if _on_pan(1).is_empty() and _on_pan(2).is_empty():
		tell("You swing the beam, but both pans are empty. Put some eggs in them first.")
		return
	if swings >= 3:
		_shuffle()
		tell("You have used all three swings. The pans tip over, and all the eggs roll back into the nests, but not into the same ones.\n\nYou have three new swings. You have to find the ash egg again.")
		return
	swings += 1
	var d: float = _weight(2) - _weight(1)
	Sfx.play("stone", -8.0, 1.3)
	_tip(signf(d) * (1.0 if absf(d) > 0.9 else 0.6) if absf(d) > 0.01 else 0.0)
	var left: String = ["", "You have two swings left.", "You have one swing left.", "That was your last swing. Let the knocker fall on one egg, or swing again to start over."][swings]
	if absf(d) < 0.01:
		tell("The beam stays level. Both sides weigh the same.\n\n" + left)
	else:
		tell("The %s pan goes down. The %s pan is the lighter one.\n\n%s" % ["EAST" if d > 0.0 else "WEST", "west" if d > 0.0 else "east", left])


func _shuffle() -> void:
	swings = 0
	var was: int = false_egg
	false_egg = (was + 1 + _rng.randi() % 8) % 9
	for i in 9:
		egg_at[i] = 0
	_name_eggs()
	_tip(0.0)
	_lay_eggs(0.6)


func _knock() -> void:
	if weighed:
		tell("You have already used the knocker.")
		return
	var on: Array[int] = _on_pan(1)
	if on.size() != 1 or not _on_pan(2).is_empty():
		tell("The knocker only works when there is one egg alone in the west pan, and nothing in the east pan.")
		return
	Sfx.play("hit", -1.0, 0.5)
	if on[0] == false_egg:
		weighed = true
		Sfx.play("shatter", -4.0, 0.8)
		var egg: Node3D = _egg_nodes[on[0]]
		var puff: CPUParticles3D = FoeKit.motes(Color(0.6, 0.58, 0.58), 40, 3.0, 0.2, 1.0)
		puff.position = egg.position
		_root.add_child(puff)
		puff.emitting = true
		egg.visible = false
		give_key("k4")
		tell("The knocker falls. The egg turns to grey dust. It was the fake one!\n\nThere was a SMALL KEY inside it.\n---\nFlick: \"Who would put a fake egg in somebody else's nest? That's so mean. I think I know who it was, and I don't like him.\"")
	else:
		tell("The knocker falls with a loud CLANG, but the egg does not break. It was a real one.\n\nAll the eggs roll around in their nests, and now you do not know which is which. Something wakes up under the straw.")
		_shuffle()
		var list: Array = foes.get("weigh", [])
		if alive(list) < 2:
			list.append_array(_spawn("c", Vector3(-58.5, WORKS + 0.3, -52)))
			list.append_array(_spawn("c", Vector3(-53.5, WORKS + 0.3, -61)))
			foes["weigh"] = list


# ====================================================================== the year room

func _year_room() -> void:
	var r: Room = enter("years")
	r.back = Vector3(-25, WORKS + 0.3, -39.2)
	var c := Vector2(-26, -30.5)
	for y in range(1, 13):
		var r0: float = (y - 1) * YEAR_W
		var r1: float = y * YEAR_W
		var fire: bool = FIRES.has(y)
		var col: Color = Color(0.70, 0.47, 0.26) if y % 2 == 0 else Color(0.52, 0.32, 0.17)
		var m: ShaderMaterial = Mats.toon(Color(0.07, 0.05, 0.05) if fire else col, {"outline": 0.0, "grain": 0.5, "grain_scale": 4.0 if not fire else 7.0, "rim": 0.0, "emission": Color(0.10, 0.02, 0.0) if fire else Color(0, 0, 0)})
		_year_rings.append(_part(_root, _annulus(r0 + 0.02, r1 - 0.035, y), m, Vector3(c.x, WORKS + 0.022, c.y)))
		if fire:       # a scar still has a spark or two in it
			for k in 7:
				var a: float = k * 0.9 + y
				_part(_root, _ball, glow_mat("spark", Color(1.0, 0.4, 0.1), 1.8), Vector3(c.x + cos(a) * (r0 + 0.35), WORKS + 0.03, c.y + sin(a) * (r0 + 0.35)), Vector3(0.05, 0.02, 0.05))
		elif not EMPTY.has(y):
			var n: int = maxi(3, int(r0 * 2.1))
			for k in n:
				var a: float = TAU * k / n + y * 0.7
				var o := Vector3(cos(a), 0, sin(a)) * ((r0 + r1) * 0.5)
				var leaf := _part(_root, WorldProps.mesh("hw_leaf", func() -> Mesh: return MeshKit.tube(PackedVector3Array([Vector3(-0.20, 0, 0), Vector3(-0.05, 0.012, 0.02), Vector3(0.10, 0.012, 0.02), Vector3(0.24, 0, -0.01)]), [Vector2(0.01, 0.02), Vector2(0.012, 0.085), Vector2(0.012, 0.07), Vector2(0.004, 0.006)], 7, Vector3.UP)), glow_mat("leafgold", Color(1.0, 0.74, 0.22), 0.55), Vector3(c.x, WORKS + 0.035, c.y) + o)
				leaf.rotation.y = -a + PI * 0.5
	carving(Vector3(-22.6, WORKS, -39.0), 0.35, T_YEARS, "Read the carving")
	# (the third year used to be written down only in the forester's room, a floor up and behind bars)
	carving(Vector3(-20.6, WORKS, -37.9), 0.75, T_PAGE, "Read the torn page")
	# the tap sleeps under the heart of it
	_tap2_node = HeartwoodProps.tap_wheel(self, Vector3(-34.4, WORKS, -30.5), PI * 0.5)
	tap2_it = Interactable.new("Turn the tap", 2.3, _turn_tap2)
	tap2_it.position = Vector3(0, 1.0, 1.4)
	_tap2_node.add_child(tap2_it)
	_tap2_node.position.y = WORKS - 3.2
	tap2_it.enabled = false
	door_years_foot = way_door("years", "foot", true, 0.4)
	_light(Vector3(-26, WORKS + 5.0, -30.5), Color(1.0, 0.74, 0.42), 3.4, 13.0)
	beam(Vector3(-24.0, WORKS + 7.0, -32.0), Vector3(-26, WORKS + 0.1, -30.5), 0.7, 2.4, Color(1.0, 0.78, 0.45), 0.13)
	dress_room("years", 6, [Vector3(-34.4, 0, -30.5)])
	_say("years", "Flick: \"The whole floor is one tree!\"")


## A flat ring lying on the floor, its edge as uneven as a tree's.
func _annulus(r0: float, r1: float, sd: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var n := 64
	for i in n + 1:
		var a: float = TAU * i / n
		var w: float = 0.025 * sin(a * 5.0 + sd) + 0.02 * sin(a * 9.0 + sd * 2.0)
		verts.append(Vector3(cos(a), 0, sin(a)) * maxf(0.0, r0 + (w if r0 > 0.1 else 0.0)))
		verts.append(Vector3(cos(a), 0, sin(a)) * (r1 + w))
		uvs.append(Vector2(0.5, 0.5))
		uvs.append(Vector2(0.5, 0.5))
	for i in n:
		var p: int = i * 2
		idx.append_array(PackedInt32Array([p, p + 1, p + 2, p + 1, p + 3, p + 2]))
	_face(verts, idx, Vector3(0, 5, 0), true)
	return MeshKit.build(verts, uvs, idx)


## The year a spot on the floor belongs to (1 is the seed), and how far out from its middle it lies.
func year_at(p: Vector3) -> int:
	return int(Vector2(p.x + 26.0, p.z + 30.5).length() / YEAR_W) + 1


func _tick_years(ember: EmberPlayer, delta: float) -> void:
	if year_step >= 3:
		return
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg == null or not R("years").has(egg.global_position) or not egg.is_on_floor():
		_year_seen = null
		return
	if egg != _year_seen:
		_year_seen = egg
		_year_wait = 0.7
	if _year_wait <= 0.0 or ember.global_position.distance_to(egg.global_position) < 0.5:
		return
	_year_wait -= delta
	if _year_wait > 0.0:
		return
	var d: float = Vector2(egg.global_position.x + 26.0, egg.global_position.z + 30.5).length()
	var y: int = year_at(egg.global_position)
	var ask: int = YEARS_ASKED[year_step]
	# a hair over the line is still the year she meant
	if absf(d - (ask - 0.5) * YEAR_W) < YEAR_W * 0.5 + 0.10:
		y = ask
	if y > 12:
		tell("You have put the egg outside the last ring. Put it on one of the rings.")
		return
	if y == ask:
		year_step += 1
		_year_rings[y - 1].material_override = glow_mat("year", Color(1.0, 0.62, 0.20), 0.9)
		Sfx.play("ring", -4.0, 0.6 + 0.2 * year_step)
		if year_step < 3:
			tell("Year %d is right! The ring lights up.\n\n%s" % [y, ["", "You found the year of the first fire.\nNow find the second one.", "You found the year the birds did not come.\nNow find the third one."][year_step]])
		else:
			_years_done()
	else:
		tell("Year %d was the wrong ring.%s" % [y, "" if year_step == 0 else "\n\nThe light goes out, and you have to start again from the first one."])
		_dim_years()
		year_step = 0
		var list: Array = foes.get("years", [])
		if alive(list) < 2:
			list.append_array(_spawn("m", Vector3(-30, WORKS + 3.4, -27)))
			list.append_array(_spawn("m", Vector3(-22, WORKS + 3.4, -34)))
			foes["years"] = list


func _dim_years() -> void:
	for y in range(1, 13):
		if y in YEARS_ASKED:
			var fire: bool = FIRES.has(y)
			var col: Color = Color(0.70, 0.47, 0.26) if y % 2 == 0 else Color(0.52, 0.32, 0.17)
			_year_rings[y - 1].material_override = Mats.toon(Color(0.07, 0.05, 0.05) if fire else col, {"outline": 0.0, "grain": 0.5, "grain_scale": 4.0, "rim": 0.0, "emission": Color(0.10, 0.02, 0.0) if fire else Color(0, 0, 0)})


func _years_done() -> void:
	mark("years")
	tap2_it.enabled = true
	Sfx.play("stone", -2.0, 0.6)
	create_tween().tween_property(_tap2_node, "position:y", WORKS, 2.0).set_trans(Tween.TRANS_SINE)
	tell("Year ten is right! All three rings light up, and the floor turns.\n\nA tap comes up out of the wood by the west wall.\n---\nFlick: \"She made the door the year after the birds came back, so there would always be a way in. I wonder what she was afraid of.\"")


func _turn_tap2() -> void:
	if done("tap2"):
		tell("The tap is already open.")
		return
	mark("tap2")
	_spin(_tap2_node)
	HeartwoodProps.tap_stream(_tap2_node)
	_move_door(door_years_foot, true)
	_light_vein()
	tell("You open the second tap. Sap rises in the pool at the bottom of the shaft.\n\nA door to the pool opens in the east wall.\n---\nFlick: \"The whole pool is filling up! Can you hear it?\"")


## The great vein in the shaft wall: the galleries build it, and it lights a length for every tap.
func _light_vein() -> void:
	pass


# ====================================================================== the store

func _store() -> void:
	var r: Room = enter("store")
	r.back = Vector3(21.6, WORKS + 0.3, -33.5)         # (inside the door, clear of the lever that lifts its bar)
	sap("store_basin", "store", disc_poly(Vector2(21.4, -28.0), 1.5, 18), Vector3(0.7, 0, 0))
	# bars, not boards: she goes in as smoke, and lifts the bar from inside. (It used to take the egg floating in by
	# the side stream, straight after the Year Room and straight before the lift: the same trick three times running.)
	door_store = bars(way_point("foot", "store", 0.6) + Vector3(0, 1.8, 0), Vector3(0.3, 3.6, 4.0)) as StaticBody3D
	door_store.set_meta("base_y", WORKS)
	var lv: Array = lever(Vector3(20.2, WORKS, -31.6), PI * 0.5, "Lift the bar", func() -> void:
		if not done("store"):
			mark("store")
			_move_door(door_store, true)
			tell("You lift the bar, and the storeroom door opens.\n---\nFlick: \"Now we can get in and out this way. That's much easier.\""))
	store_it = lv[0]
	var shard := Chest.new("heartwood_shard", "You find a jar with the word MARBLES on it. There is an EMBER SHARD inside, wrapped in moss.")
	shard.position = Vector3(28.8, WORKS, -30.0)
	shard.rotation.y = -PI * 0.5
	_root.add_child(shard)
	shard.opened.connect(func() -> void: GameState.add_shard())
	spill([Vector3(26, WORKS, -33), Vector3(27, WORKS, -26.5), Vector3(24.6, WORKS, -25.8)], 5)
	for k in 3:
		var a: float = -1.2 + k * 1.1
		var e: Vector2 = r.edge(a, -0.9)
		for j in 2:
			egg_shape(_root, Vector3(e.x, WORKS + 0.02 + j * 0.6, e.y), 0.6, Color(0.72, 0.42, 0.24))
	pots([Vector3(27.6, WORKS, -34.6), Vector3(28.4, WORKS, -33.8), Vector3(28.6, WORKS, -26.6), Vector3(26.0, WORKS, -24.6), Vector3(23.6, WORKS, -35.0)])
	dress_room("store", 5)
	enter("foot")
	carving(Vector3(10.4, WORKS, -31.6), -PI * 0.5 - 0.2, T_STORE)


func _restore_sapworks() -> void:
	_unclench(true)
	if done("weigh_door"):
		_set_door(door_weigh, true)
	if done("k4"):
		weighed = true
		_egg_nodes[false_egg].visible = false
	if done("years"):
		year_step = 3
		_tap2_node.position.y = WORKS
		tap2_it.enabled = true
		for y in YEARS_ASKED:
			_year_rings[y - 1].material_override = glow_mat("year", Color(1.0, 0.62, 0.20), 0.9)
	if done("tap2"):
		HeartwoodProps.tap_stream(_tap2_node)
		_set_door(door_years_foot, true)
	if done("store"):
		_set_door(door_store, true)
