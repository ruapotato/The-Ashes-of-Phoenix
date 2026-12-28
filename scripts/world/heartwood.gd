class_name Heartwood
extends HeartwoodBoughs
## The Heartwood, inside the Mother Tree in Nestwood - the fourth dungeon. Five levels, thirty rooms.
##
##   CROWN (y 18)      Crown Stair, the Great Nest (boss), the Empty Nest (mural, way out)
##   BOUGHS (y 9)      High Ring, Windgate, Hanging Nests, Far Perch, Whistling Hollow, Two Nests, Counterweight Loft
##   GALLERIES (y 0)   Threshold, the Shaft (hub), Nursery, Forester's Room, Choir, Feather Walk
##   SAPWORKS (y -9)   the Pool, Sluice Room, Amber Hall, Weigh Room, Year Room, Store
##   ROOTS (y -21)     Root Stair, Blind Roots, Cistern, Deathwatch Court (mid-boss), First Nest, Taproot, Lamp Cell
##
## Riddles: the five mothers (who is lying), the choir (a song sung back, and then upside down), the sluices
## (levers that each turn two gates), the beam and nine eggs, the year room (the tree's rings as a calendar),
## the two nests (what the egg is holding, it stops holding when she comes back to it).
## What reaches across rooms: three taps. The first wakes the sap (pools, channels, the way to the sluices),
## the second drives the lift, the third washes the stranger's egg out of the great door. The vein in the
## shaft wall lights a length for each.
##
## Built in layers, one file to a level: heartwood_kit (how a room is grown) <- heartwood_roots <-
## heartwood_sapworks <- heartwood_galleries <- heartwood_boughs <- this file (the plan, the crown, the frame).

const TOP := 18.0
const NEST := Vector3(0, TOP, -26.5)        # the middle of the Great Nest, and how far it is to its rim
const NEST_R := 18.2
const MURAL := "This is the last painting in the tree. The red-haired girl is putting an egg into a nest as big as a house. She looks sad.\n\nThere are birds on every branch around her. One of them, on the lowest branch, is grey."

# the crown door
var great_door: StaticBody3D
var great_it: Interactable
var _stranger: Node3D
var _hollow_egg: Node3D
# the great nest
var boss: HeartwoodBroodless
var boss_state := 0
var _boss_in: StaticBody3D
var _boss_out: StaticBody3D
var exit_it: Interactable


func _init() -> void:
	dungeon_id = "heartwood"
	boss_flag = "heartwood_boss"
	setup(1212, Color(0.5, 0.35, 0.22), Color(0.3, 0.2, 0.13), Color(0.4, 0.27, 0.17), Color(0.22, 0.34, 0.16))
	set_meta("music", "shrine")
	kill_y = -30.0
	checkpoint = Vector3(0, 0.3, -2.5)
	add_to_group("swim_area")          # the egg asks the ground it lies on about water; so does she
	_plan()
	_grow()
	_build_roots()
	_build_sapworks()
	_build_galleries()
	_build_boughs()
	_build_crown()
	_root = self


func _plan() -> void:
	# ---- galleries
	_chamber("threshold", "Threshold", "gallery", Vector3(0, 0, -5.5), 7.0, 6.5, 6.6)
	_chamber("ring", "The Shaft", "gallery", Vector3(0, 0, -30), 13, 13, 9, {"tube": true, "sd": 2.0})
	_chamber("nursery", "Nursery", "gallery", Vector3(-28, 0, -30), 10, 9, 7.2)
	_chamber("choir", "Choir", "gallery", Vector3(27, 0, -30), 10, 10, 7.2)
	_chamber("forester", "Forester's Room", "gallery", Vector3(-5, 0, -50.5), 6, 5.2, 6.3)
	_chamber("walk", "Feather Walk", "gallery", Vector3(18, 0, -52.5), 13, 8.0, 7.6)
	# ---- sapworks
	_chamber("foot", "The Pool", "sap", Vector3(0, -9, -30), 13, 13, 9, {"tube": true, "sd": 2.0, "low": 1.4})
	_chamber("sluice", "Sluice Room", "sap", Vector3(0, -9, -58.5), 12.5, 11.5, 7.8)
	_chamber("amber", "Amber Hall", "sap", Vector3(-30, -9, -57), 12.5, 12.0, 9.4)
	_chamber("weigh", "Weigh Room", "sap", Vector3(-55.5, -9, -56.5), 8, 8, 7.2)
	_chamber("years", "Year Room", "sap", Vector3(-26, -9, -30.5), 10, 10, 7.4)
	_chamber("store", "Store", "sap", Vector3(24.5, -9, -30), 7, 6.6, 6.6)
	# ---- roots
	_chamber("stairtop", "Root Stair", "roots", Vector3(0, -9, -5.5), 9, 9, 7.6, {"floored": false, "sd": 4.0})
	_chamber("stairlow", "Root Stair (foot)", "roots", Vector3(0, LOW, -5.5), 9, 9, 12, {"tube": true, "sd": 4.0, "low": 1.6})
	_chamber("blind", "Blind Roots", "roots", Vector3(-25, LOW, -5.5), 13, 10, 8.4)
	_chamber("cistern", "Cistern", "roots", Vector3(-30, LOW, -32), 12.5, 12.5, 9.6)
	_chamber("court", "Deathwatch Court", "roots", Vector3(0, LOW, -32), 14.5, 14.5, 10.2)
	_chamber("vault", "First Nest", "roots", Vector3(0, LOW, -57.5), 8.5, 8, 8.0)
	_chamber("taproot", "Taproot", "roots", Vector3(23.5, LOW, -57.5), 12, 12, 10.0)
	_chamber("lampcell", "Lamp Cell", "roots", Vector3(-30, LOW, -57.5), 9, 8, 7.4)
	# ---- boughs
	_chamber("upper", "High Ring", "bough", Vector3(0, 9, -30), 13, 13, 7.9, {"sd": 2.0, "low": 0.3})
	_chamber("windgate", "Windgate", "bough", Vector3(25, 9, -30), 10.5, 5.6, 6.6, {"hull": true})
	_chamber("hanging", "Hanging Nests", "bough", Vector3(50, 9, -30), 15, 13.5, 16, {"walled": false, "floored": false, "low": 6.0})
	_chamber("perch", "Far Perch", "bough", Vector3(52, 5, -57), 7.5, 7.0, 16, {"walled": false, "floored": false, "low": 1.6})
	_chamber("whistle", "Whistling Hollow", "bough", Vector3(-28.5, 9, -30), 11.5, 11, 8.6)
	_chamber("twonests", "Two Nests", "bough", Vector3(-28.5, 9, -61), 13.5, 12.5, 10.0, {"low": 0.9})
	_chamber("pit", "Two Nests (pit)", "bough", Vector3(-34.5, 5, -56.8), 3.9, 3.9, 4.0, {"tube": true, "low": 1.6})
	_chamber("cell3", "Two Nests (cell)", "bough", Vector3(-44.4, 5, -56.8), 3.4, 3.3, 5.0)
	_chamber("loft", "Counterweight Loft", "bough", Vector3(0, 9, -67), 11, 11, 9, {"tube": true, "sd": 1.0})
	_chamber("well", "Counterweight Loft (well)", "bough", Vector3(LOFT_A.x, 0, LOFT_A.y), 1.75, 1.75, 9, {"tube": true, "low": 1.6})
	# ---- crown
	_chamber("lofttop", "Counterweight Loft (landing)", "crown", Vector3(0, 18, -67), 11, 11, 8.6, {"hull": true, "floored": false, "sd": 1.0})
	_chamber("crownstair", "Crown Stair", "crown", Vector3(0, 18, -50.6), 6.2, 4.1, 6.4, {"hull": true})
	_chamber("crown", "The Great Nest", "crown", NEST, NEST_R, NEST_R, 30, {"walled": false, "sd": 0.0})
	_chamber("empty", "The Empty Nest", "crown", Vector3(0, 18, 0.5), 7, 6.4, 6.8, {"hull": true})

	_way("threshold", "n", "ring", 0.0)
	_way("ring", "w", "nursery", -30.0)
	_way("ring", "e", "choir", -30.0)
	_way("ring", "n", "forester", -5.0)
	_way("choir", "n", "walk", 24.0)
	_way("walk", "s", "ring", 8.0)
	_way("foot", "s", "stairtop", 0.0)
	_way("foot", "n", "sluice", 0.0)
	_way("foot", "n", "sluice", 4.6, "sap")
	_way("foot", "e", "store", -33.6)
	_way("foot", "e", "store", -28.0, "sap")
	_way("sluice", "w", "amber", -60.2)
	_way("sluice", "w", "amber", -54.5, "sap")
	_way("amber", "w", "weigh", -60.0)
	_way("amber", "w", "weigh", -54.5, "sap")
	_way("amber", "s", "years", -25.0)
	_way("years", "e", "foot", -30.0)
	_way("stairlow", "w", "blind", -5.5)
	_way("blind", "n", "cistern", -28.0)
	_way("cistern", "e", "court", -32.0)
	_way("court", "s", "stairlow", 0.0)
	_way("court", "n", "vault", 0.0)
	_way("vault", "e", "taproot", -57.5)
	_way("cistern", "n", "lampcell", -30.0, "sap")
	_way("lampcell", "e", "vault", -58.0)
	_way("upper", "e", "windgate", -30.0)
	_way("windgate", "e", "", -30.0)
	_way("upper", "w", "whistle", -30.0)
	for x in PIPES:
		_way("whistle", "n", "twonests", x, "pipe")
	_way("whistle", "n", "twonests", -31.4)
	_way("pit", "w", "cell3", -56.8, "hall", 3.0)       # (lower than the rest: the pit is only four metres deep, and the arch came up through the floor above)
	_way("twonests", "e", "loft", -58.0)
	_way("upper", "n", "loft", 3.0)
	_way("lofttop", "s", "crownstair", 0.0)
	_way("crownstair", "s", "crown", 0.0)
	_way("crown", "s", "empty", 0.0)
	# storeys that stand on one another
	for e: Array in [["foot", "ring"], ["ring", "upper"], ["foot", "upper"], ["stairtop", "stairlow"], ["loft", "lofttop"], ["loft", "well"], ["windgate", "hanging"], ["hanging", "perch"], ["twonests", "pit"]]:
		join(e[0], e[1])
	# what is cut out of the floors
	_cut("ring", disc_poly(Vector2(0, -30), 7.5, 44), false)
	_cut("upper", disc_poly(Vector2(0, -30), 9.5, 48), false)
	_cut("foot", disc_poly(Vector2(0, -30), 4.4, 34))
	_cut("foot", rect_poly(3.0, 14.5, -28.8, -27.2))
	_cut("foot", rect_poly(3.8, 5.4, -43.8, -31.0))
	_cut("store", rect_poly(16.6, 21.0, -28.8, -27.2))
	_cut("store", disc_poly(Vector2(21.4, -28.0), 1.5, 18))
	for q: Array in [[-0.8, 0.8, -71.6, -56.7], [-5.4, -0.7, -58.3, -56.7], [0.7, 9.2, -58.3, -56.7], [-5.4, -3.8, -62.4, -53.7], [-14.1, -5.3, -55.3, -53.7], [3.8, 5.4, -56.8, -46.0]]:
		_cut("sluice", rect_poly(q[0], q[1], q[2], q[3]))
	_cut("amber", rect_poly(-44.2, -16.3, -55.3, -53.7))
	_cut("weigh", rect_poly(-51.5, -45.9, -55.3, -53.7))
	_cut("weigh", disc_poly(Vector2(-52.1, -54.5), 1.5, 18))
	_cut("cistern", disc_poly(Vector2(-30, -32), 5.2, 30))
	_cut("cistern", rect_poly(-30.8, -29.2, -46.9, -36.4))
	_cut("lampcell", rect_poly(-30.8, -29.2, -54.9, -47.9))
	_cut("lampcell", disc_poly(Vector2(-30, -53.7), 1.7, 20))
	_cut("windgate", rect_poly(20.0, 23.6, -40, -20), false)
	_cut("windgate", rect_poly(23.5, 33.2, -40, -31.2), false)
	_cut("windgate", rect_poly(23.5, 33.2, -28.8, -20), false)
	var pit := PackedVector2Array()
	for i in 30:
		pit.append(R("pit").edge(TAU * i / 30.0, -0.45))       # (the floor overhangs the pit's bark: cut flush, one saw out past it)
	_cut("twonests", pit, false)
	_cut("loft", disc_poly(LOFT_A, 1.5, 22), false)


func _ready() -> void:
	super()
	_light_vein()
	_flow()
	_live = true
	if not done("egg"):
		GameState.set_objective("Find out what the Mother Tree is waiting for")
	if not done("plug"):
		tell("Flick: \"Wow, it's huge in here!\"\n---\nFlick: \"My great-grandmother hatched in this tree. We all lived here once, and then one autumn everybody left. I don't think it's empty, though. I can hear something.\"")


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.1, -1.6), PI]


## Kept: everything she has opened, lit, turned or worked out (each has its mark; see the _restore_* of each
## level). Not kept: songs half sung, eggs half weighed, how the sluice levers stand, ordinary packs.
func _restore() -> void:
	_restore_roots()
	_restore_sapworks()
	_restore_galleries()
	_restore_boughs()
	if done("tap3"):
		_free_door(true)
	if done("great_door") or _boss_beaten():
		_set_door(great_door, true)
		great_it.enabled = false
		_hollow_egg.visible = true


func respawn_point() -> Array:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg != null and (boss_state == 1 or egg.has_meta("swallowed")):
		egg.take_back()
	refill_fights()
	return [checkpoint, PI]


func debug_complete() -> void:
	GameState.give_item("egg")
	if not GameState.flag("heartwood_boss"):
		GameState.flags["heartwood_boss"] = true
		GameState.max_hearts += 1
	GameState.flags["heartwood_done"] = true
	GameState.heal_full()
	GameState.set_objective("Go back out to Nestwood")
	GameState.changed.emit()


# ====================================================================== the crown

func _build_crown() -> void:
	var r: Room = enter("crownstair")
	r.back = Vector3(0, TOP + 0.3, -53.0)
	carving(Vector3(-3.2, TOP, -48.6), PI - 0.5, T_CROWN)
	carving(Vector3(3.2, TOP, -48.6), PI + 0.5, T_CUCKOO, "Look at the painted panel")
	dress_room("crownstair", 5)
	litter(r, 24, 200, Color(0.62, 0.60, 0.60))
	pots([Vector3(4.6, TOP, -51.8), Vector3(4.8, TOP, -50.6), Vector3(-5.0, TOP, -51.6), Vector3(-4.6, TOP, -52.6)])
	_light(Vector3(0, TOP + 3.4, -50.4), Color(1.0, 0.72, 0.50), 2.2, 8.0)
	great_door = way_door("crownstair", "crown", true, 0.4)
	var band := Node3D.new()
	great_door.add_child(band)
	for sz: float in [-1.0, 1.0]:
		_part(band, MeshKit.ring(0.62, 0.82, Vector2(0.09, 0.09), 30), _gold, Vector3(0, 0, sz * 0.36)).rotation.x = PI * 0.5
		_part(band, MeshKit.ring(0.92, 1.14, Vector2(0.045, 0.045), 30), _gold, Vector3(0, 0, sz * 0.34)).rotation.x = PI * 0.5
	_part(band, _ball, paint("hole", Color(0.02, 0.015, 0.02), {"outline": 0.0, "rim": 0.0}), Vector3(0, 0, -0.30), Vector3(0.58, 0.76, 0.06))
	_stranger = Node3D.new()
	_stranger.position = Vector3(0, -0.55, -0.42)
	great_door.add_child(_stranger)
	egg_shape(_stranger, Vector3.ZERO, 1.05, Color(0.40, 0.39, 0.41))
	_hollow_egg = Node3D.new()
	_hollow_egg.position = Vector3(0, -0.36, -0.36)
	great_door.add_child(_hollow_egg)
	egg_shape(_hollow_egg, Vector3.ZERO, 0.72, glow_mat("own", Color(1.0, 0.66, 0.26), 0.9))
	_hollow_egg.visible = false
	great_it = Interactable.new("Look at the great door", 2.3, _at_the_door)
	great_it.position = Vector3(0, -0.6, -1.3)
	great_door.add_child(great_it)
	_say("crownstair", "Flick: \"Something is breathing on the other side of that door. It sounds really big.\"")
	_great_nest()
	_empty_nest()


func _free_door(at_once: bool) -> void:
	if not is_instance_valid(_stranger):
		return
	great_it.prompt = "Set the egg in the hollow"
	if at_once:
		_stranger.queue_free()
	else:
		var tw := create_tween()
		tw.tween_property(_stranger, "scale", Vector3.ONE * 0.02, 1.2)
		tw.tween_callback(_stranger.queue_free)


func _at_the_door() -> void:
	if not done("tap3"):
		tell("There is a gold ring on this door, with an egg-shaped hollow in the middle, just like the front door. But something is already in it.\n\nIt is a cold grey egg. It does not really fit. Someone has pushed it in.\n---\nYou cannot pull it out, and it will not burn, because it is made of ash. It has to be washed out from behind.\n\n(%d of the three taps are open.)" % (int(done("tap1")) + int(done("tap2")) + int(done("tap3"))))
		return
	if done("great_door"):
		return
	var out: PhoenixEgg = PhoenixEgg.out(get_tree())
	if out != null:
		out.take_back()
	mark("great_door")
	great_it.enabled = false
	_hollow_egg.visible = true
	_hollow_egg.scale = Vector3.ONE * 0.2
	create_tween().tween_property(_hollow_egg, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("item", -6.0, 0.8)
	tell("You put the egg in the hollow, and it fits perfectly.\n\nThe gold ring starts to glow. The egg comes back to your hand, but a light in the same shape stays in the door.\n---\nFlick: \"Let's break the pots first, in case there are hearts in them. Then we can go in.\"")
	get_tree().create_timer(0.7, false).timeout.connect(func() -> void: _move_door(great_door, true))


func _great_nest() -> void:
	var r: Room = enter("crown")
	r.back = Vector3(0, TOP + 0.3, -52.0)          # (a fight lost begins again outside the door)
	# the rim: branches as thick as a horse, woven, higher than she can jump
	var body := StaticBody3D.new()
	_root.add_child(body)
	var n := 60
	var g := RandomNumberGenerator.new()
	g.seed = 77
	for i in n:
		var a: float = TAU * (i + 0.5) / n
		var p := NEST + Vector3(cos(a), 0, sin(a)) * (NEST_R + 0.1)
		if absf(p.x) < 2.4:
			continue
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(1.4, 5.0, 2.2)
		cs.shape = sh
		cs.position = p + Vector3(0, 2.5, 0)
		cs.rotation.y = -a
		body.add_child(cs)
	for i in 128:
		var a: float = g.randf() * TAU
		var y: float = 3.8 * pow(g.randf(), 0.8)
		var ln: float = g.randf_range(0.21, 0.42)
		var rr: float = NEST_R - 0.4 + y * 0.42 + g.randf_range(-0.3, 0.5)
		var tilt: float = g.randf_range(-1.1, 1.1)
		var pts := PackedVector3Array()
		var clear_ := true
		for k in 6:
			var u: float = (k / 5.0 - 0.5) * 2.0
			var q := Vector3(cos(a + u * ln) * (rr + absf(u) * 0.5), TOP + maxf(0.05, y + tilt * u), NEST.z + sin(a + u * ln) * (rr + absf(u) * 0.5))
			pts.append(q)
			clear_ = clear_ and (absf(q.x) > 2.6)
		if clear_:
			root(pts, g.randf_range(0.20, 0.42), 0.07, "crown")
	for i in 32:         # and the ends that stick out against the sky
		var a: float = TAU * i / 32.0 + 0.06
		var p := NEST + Vector3(cos(a) * (NEST_R + 0.7), 1.6, sin(a) * (NEST_R + 0.7))
		if absf(p.x) > 3.2:
			root(MeshKit.bezier(p, p + Vector3(cos(a) * 1.2, 1.8, sin(a) * 1.2), p + Vector3(cos(a + 0.2) * 2.0, 3.2, sin(a + 0.2) * 2.0), p + Vector3(cos(a + 0.3) * 3.4, 4.2 + 2.2 * absf(sin(i * 2.1)), sin(a + 0.3) * 3.4), 6), 0.26, 0.03, "crown")
	litter(r, 110, 210, Color(0.60, 0.58, 0.60))
	var stand: Array = []
	for a: float in [0.30, 0.36, 2.80, 3.48, 5.95, 2.20]:
		stand.append(NEST + Vector3(cos(a), 0, sin(a)) * (NEST_R - 1.8))
	fight_pots("boss", stand, func() -> int: return 2 if _boss_beaten() else boss_state)
	# in the very middle, a bed of down with small things in it
	slab([disc_poly(Vector2(NEST.x, NEST.z), 3.0, 26)], TOP + 0.06, 0.2, paint("ashdown", Color(0.46, 0.44, 0.46), {"outline": 0.0, "grain": 0.5, "grain_scale": 5.0}))
	for i in 7:
		var a: float = i * 0.9
		egg_shape(_root, NEST + Vector3(cos(a) * 1.2, 0.05, sin(a) * 1.2), 0.42, Color(0.36, 0.35, 0.38))
	# what it threw out of the other nests to line its own: hollows of sticks along the rim, some with a shell left in them
	for i in 11:
		var a: float = 0.12 + TAU * i / 11.0
		var at: Vector3 = NEST + Vector3(cos(a), 0, sin(a)) * (NEST_R - 1.5 - 0.5 * absf(sin(i * 2.7)))
		if absf(at.x) < 3.6 or stand.any(func(q: Vector3) -> bool: return q.distance_to(at) < 1.6):
			continue
		nest(at, 0.8 + 0.35 * absf(sin(i * 1.9)), [Color(0.72, 0.66, 0.58)] if i % 3 == 0 else [])
	# branches laid flat under the down, all pointing at the middle: the floor of a nest, not of a room
	for i in 26:
		var a: float = TAU * i / 26.0 + 0.10 * sin(i * 3.1)
		var r0: float = 4.4 + 2.6 * absf(sin(i * 1.7))
		var r1: float = NEST_R - 1.2 - 1.6 * absf(cos(i * 2.3))
		var pts := PackedVector3Array()
		for k in 9:
			var u: float = k / 8.0
			pts.append(NEST + Vector3(cos(a + 0.16 * sin(u * 3.0 + i)), 0, sin(a + 0.16 * sin(u * 3.0 + i))) * lerpf(r0, r1, u) + Vector3(0, -0.10 + 0.02 * sin(u * 7.0 + i) - 0.20 * pow(absf(2.0 * u - 1.0), 4.0), 0))
		root(pts, 0.12, 0.15, "crown")          # (both ends go down into the floor)
	_light(NEST + Vector3(0, 10.0, 0), Color(1.0, 0.76, 0.62), 4.6, 30.0)
	_light(NEST + Vector3(-11, 4.0, 9), Color(0.72, 0.76, 1.0), 2.4, 16.0)
	_light(NEST + Vector3(11, 4.0, -9), Color(1.0, 0.64, 0.42), 2.4, 16.0)
	_light(NEST + Vector3(10, 4.0, 10), Color(1.0, 0.70, 0.50), 1.8, 14.0)
	_light(NEST + Vector3(-10, 4.0, -10), Color(0.80, 0.76, 0.96), 1.8, 14.0)
	_boss_in = way_door("crownstair", "crown", false, 0.85)
	_boss_out = way_door("crown", "empty", not _boss_beaten(), 0.4)
	if not _boss_beaten():
		_make_boss()


func _make_boss() -> void:
	boss = HeartwoodBroodless.new()
	boss.home = NEST
	boss.position = boss.home
	add_child(boss)
	boss.died.connect(_on_boss_down)


func _tick_boss(ember: EmberPlayer, delta: float) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	var p: Vector3 = ember.global_position
	var inside: bool = p.y > TOP - 1.5 and Vector2(p.x, p.z - NEST.z).length() < NEST_R + 1.1
	if boss_state == 0 and inside and p.z > NEST.z - NEST_R + 2.0 and GameState.message_text == "":
		boss_state = 1
		_move_door(_boss_in, false)
		var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
		if egg != null:
			egg.take_back()            # whatever she left where, she has it with her now
		boss.wake()
		tell("A huge grey bird fills the whole nest. It is sitting on something.\n\nIt looks at you, and then it looks at your bag.\n---\nTHE BROODLESS\nIt never had an egg of its own.\n---\nFlick: \"It's a giant cuckoo made of ash! I don't think it cares about us, Ember. It wants your egg!\"")
	elif boss_state == 1 and not inside and not ember.hatching:
		boss_state = 0                # she fell, or slipped out: it settles down again
		boss.reset()
		_move_door(_boss_in, true)
	elif boss_state == 1:
		nudge(ember, delta, 1 if boss.fed() else 0, boss.hp, "Flick: \"It's still glowing in there. Can you see it?\"" if boss.fed() else "Flick: \"It keeps looking at your egg.\"")


func _on_boss_down() -> void:
	boss_state = 2
	_move_door(_boss_in, true)
	_move_door(_boss_out, true)
	if not GameState.flag("heartwood_boss"):
		GameState.flags["heartwood_boss"] = true
		GameState.max_hearts += 1
	GameState.heal_full()
	GameState.set_objective("Go out by the empty nest")
	tell("The big bird sits down, very slowly, and puts its head under its wing.\n\nWhen you reach it, there is only ash, and the wind blows it away.\n---\nThere are seven grey stones where it was sitting. They are still warm.\n\nYou put them back together in the middle of the nest. One of them is a glowing coal. It sinks into your chest.\n\nYou gained a HEART.\n---\nFlick: \"It was so mean to us, for years and years. It threw us all out.\"\n---\nFlick: \"But I think it was just lonely. I feel a bit sorry for it.\"")
	save_progress()


func _empty_nest() -> void:
	var r: Room = enter("empty")
	r.back = Vector3(0, TOP + 0.3, -4.0)
	mural(Vector3(0, TOP + 2.3, 6.25), PI, MURAL, Color(0.26, 0.46, 0.26), true)
	nest(Vector3(-3.6, TOP, 2.0), 1.3)
	nest(Vector3(3.8, TOP, -1.2), 1.0)
	Medal.altar(self, _root, "heartwood", Vector3(0, TOP, 1.6), PI, wood("crown"), _gold)
	exit_it = Interactable.new("Climb down the outside, into Nestwood", 2.4, func() -> void:
		GameState.flags["heartwood_done"] = true
		get_tree().call_group("main", "goto", "nestwood"))
	exit_it.position = Vector3(5.4, TOP + 1.0, 2.6)
	_root.add_child(exit_it)
	var gap: Transform3D = wall_spot(r, 0.32, 0.30, 1.5)
	var glow := _part(_root, _ball, glow_mat("dusk", Color(1.0, 0.72, 0.46), 1.3), gap.origin, Vector3(0.75, 1.6, 0.10))
	glow.basis = gap.basis.scaled_local(Vector3(0.75, 1.6, 0.10))
	beam(gap.origin, Vector3(0, TOP + 0.1, -0.6), 0.7, 1.8, Color(1.0, 0.76, 0.5), 0.2)
	_light(gap * Vector3(0, 0.6, 1.4), Color(1.0, 0.76, 0.52), 2.4, 9.0)
	_light(Vector3(0, TOP + 4.2, 1.0), Color(1.0, 0.80, 0.60), 2.0, 9.0)
	litter(r, 26, 220, Color(0.95, 0.60, 0.32))
	dress_room("empty", 5, [Vector3(0, 0, 6.5), gap.origin])
	pots([Vector3(-5.2, TOP, -1.6), Vector3(-4.4, TOP, -2.6)])


# ====================================================================== every frame

func _process(delta: float) -> void:
	super(delta)
	var ember: EmberPlayer = player()
	if ember == null:
		return
	_tick_kit(ember)
	_tick_beetle(ember)
	_tick_years(ember, delta)
	_tick_two(ember, delta)
	_tick_boss(ember, delta)
	_tick_falls(ember, delta)


func _physics_process(delta: float) -> void:
	super(delta)
	var ember: EmberPlayer = player()
	if ember == null:
		return
	_tick_lift(ember, delta)
	_tick_wind(ember, delta)
	_tick_swings(ember, delta)
	_tick_pipes(delta)
	_tick_loft(ember, delta)
