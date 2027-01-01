class_name HeartwoodRoots
extends HeartwoodKit
## The Heartwood, lowest level: the Roots (floor y = -21). Dark, wet, and cut off from the rest until the
## Deathwatch is beaten and the first tap is turned.
##
##   Root Stair -> Blind Roots -> the Dry Cistern -> Deathwatch Court (mid-boss) -> the First Nest (the egg)
##   -> the Taproot (first tap) ; the Cistern then carries the egg under a wall into the Lamp Cell (key 3)

const LOW := -21.0

const T_BLIND := "Someone has scratched a warning into the root:\n\nTHEY ARE BLIND, BUT THEY HEAR EVERYTHING.\n\nWe went past them slowly, behind our shields."
const T_CISTERN := "THE CISTERN\n\nOverflow runs north, under the wall, to the lamp room."
const T_COURT := "Someone has painted a warning on the arch:\n\nIt knocks three times, and then it runs.\nIT CANNOT TURN."
const T_NEST := "THE FIRST NEST\n\nRoom for one egg. It holds the east door open."
const T_TAP1 := "THE FIRST TAP\n\nThree taps: the roots, the year room, the branches."
const T_CELL := "THE LAMP ROOM\n\nLit by hatching."

# the deathwatch
var beetle: HeartwoodBeetle
var beetle_state := 0         # 0 waiting, 1 fighting, 2 beaten
var _beetle_pending := false
var _court_in: StaticBody3D
var _court_out: StaticBody3D
var _court_south: StaticBody3D
# the first nest and the first tap
var chest_egg: Chest
var nest_plate: EggPlate
var door_nest: StaticBody3D
var tap1_it: Interactable
var _tap1_node: Node3D
# the lamp cell
var cell_lamps: Array[HeartwoodProps.ColdLamp] = []
var door_cell: StaticBody3D
var chest_k3: Chest
var _cell_hint := false


func _build_roots() -> void:
	_root_stair()
	_blind_roots()
	_cistern()
	_court()
	_first_nest()
	_taproot()
	_lamp_cell()


func _root_stair() -> void:
	var r: Room = enter("stairtop")
	r.back = Vector3(0, -8.7, -13.0)
	# a shelf inside the door, then the long way round and down
	var shelf := PackedVector2Array()
	for i in 13:
		shelf.append(r.edge(lerpf(-2.05, -1.05, i / 12.0), 0.5))
	for i in 7:
		var a: float = lerpf(-1.05, -2.05, i / 6.0)
		shelf.append(Vector2(r.c.x + cos(a) * 5.2, r.c.z + sin(a) * 5.2))
	slab([shelf], r.c.y, 0.7, rings("roots", Vector2(3, -20), 0.5))
	enter("stairlow")
	winding(Vector2(r.c.x, r.c.z), 5.2, 9.1, -1.10, 2.62, r.c.y, LOW, "roots")
	dress_room("stairlow", 5)
	shelves(R("stairtop"), 0.3, 1.2, 4, 0.5, Color(0.30, 0.78, 0.72), 0.8)
	shelves(R("stairtop"), 2.6, 1.6, 4, 0.5, Color(0.30, 0.78, 0.72), 0.8)
	hanging(R("stairtop"), 9, 3.4, 3)
	# down in the well of it, a pale thing grows that has never seen the day
	enter("stairlow")
	for k in 7:
		var a: float = k * 0.9 + 0.3
		var at := Vector3(cos(a) * (1.0 + 0.35 * (k % 3)), LOW, -5.5 + sin(a) * (1.0 + 0.35 * (k % 3)))
		var tall: float = 0.7 + 0.4 * (k % 4)
		_part(_root, MeshKit.column([[0.0, 0.09, 0.09], [tall * 0.7, 0.06, 0.06], [tall, 0.05, 0.05]], 8), paint("stalk", Color(0.62, 0.66, 0.62), {"outline": 0.008}), at)
		_part(_root, MeshKit.column([[0.0, 0.34, 0.34], [0.06, 0.30, 0.30], [0.16, 0.16, 0.16], [0.20, 0.02, 0.02]], 12), _mat("cap", func() -> ShaderMaterial: return Mats.toon(Color(0.30, 0.78, 0.72), {"emission": Color(0.16, 0.52, 0.46), "outline": 0.008})), at + Vector3(0, tall - 0.03, 0))
	_light(Vector3(0, LOW + 1.8, -5.5), Color(0.40, 0.86, 0.80), 1.8, 9.0)
	_light(Vector3(0, LOW + 14.0, -5.5), Color(0.56, 0.78, 0.80), 2.4, 13.0)
	R("stairlow").back = Vector3(0, LOW + 0.3, -7.5)
	_say("stairtop", "Flick: \"It smells like old rain down here. And like beetles. Really big beetles.\"")
	_pack("stair", "stairlow", [["m", Vector3(-2, LOW + 3.0, -5)], ["m", Vector3(2, LOW + 3.0, -3)]])
	pots([Vector3(3.4, LOW, -8.6), Vector3(2.6, LOW, -9.0)])


func _blind_roots() -> void:
	var r: Room = enter("blind")
	r.back = Vector3(-14.2, LOW + 0.3, -5.5)
	carving(Vector3(-14.8, LOW, -9.0), -0.6, T_BLIND, "Read the scratches")
	# great roots stand through the room like pillars, and lean on one another
	for e: Array in [[-19.6, -9.4, 0.55], [-19.0, -0.6, 0.45], [-24.4, -3.0, 0.70], [-29.6, -7.8, 0.60], [-25.4, 1.6, 0.42], [-32.8, -1.8, 0.55]]:
		var x: float = e[0]
		var z: float = e[1]
		root(MeshKit.bezier(Vector3(x, LOW - 0.4, z), Vector3(x + 0.7, LOW + 2.4, z + 0.5), Vector3(x - 0.5, LOW + 4.8, z - 0.4), Vector3(x + 0.6, LOW + 8.2, z + 0.5), 9), float(e[2]) * 1.25, float(e[2]) * 0.8, "roots", true)
	hanging(r, 17, 4.2, 8)
	dress_room("blind", 8)
	_light(Vector3(-20, LOW + 5.6, -6.0), Color(0.52, 0.74, 0.80), 2.6, 15.0)
	_light(Vector3(-31, LOW + 5.6, -5.0), Color(0.52, 0.74, 0.80), 2.6, 15.0)
	litter(r, 14, 4, Color(0.55, 0.58, 0.62))
	var c := _coins("hw_blind", "You find an old lunch box with 30 SUNSTONES in it.", Vector3(-35.6, LOW, -4.6), PI * 0.5, 30)
	c.name = "BlindChest"
	_say("blind", "Flick: (very, very quietly) \"Ember, don't run. They'll hear us.\"")
	_pack("blind", "blind", [["h", Vector3(-25.0, LOW + 0.1, -9.6)], ["h", Vector3(-30.0, LOW + 0.1, -3.0)]])


## A chest of sunstones that is found once.
func _coins(flag: String, text: String, pos: Vector3, yaw: float, amount: int) -> Chest:
	var c := Chest.new("", text)
	c.position = pos
	c.rotation.y = yaw
	_root.add_child(c)
	c.opened.connect(func() -> void: GameState.add_sunstones(amount))
	keep_chest(c, flag)
	return c


func _cistern() -> void:
	var r: Room = enter("cistern")
	r.back = Vector3(-28, LOW + 0.3, -21.8)
	sap("cis_pool", "cistern", disc_poly(Vector2(-30, -32), 5.2, 30), Vector3(0, 0, -1.3))
	sap("cis_run", "cistern", rect_poly(-30.8, -29.2, -52.2, -36.8), Vector3(0, 0, -1.6), false)
	carving(Vector3(-24.6, LOW, -40.2), 0.5, T_CISTERN)
	# the old spout over the pool: a root with its mouth open
	root(PackedVector3Array([Vector3(-43.0, LOW + 4.8, -27.0), Vector3(-39.0, LOW + 5.4, -29.0), Vector3(-35.4, LOW + 4.8, -30.6), Vector3(-33.4, LOW + 3.4, -31.4)]), 0.95, 0.48, "roots")
	hanging(r, 14, 3.4, 15)
	dress_room("cistern", 9)
	# where the water used to stand it has left its marks: a kerb of roots worn smooth, all round the pond
	for i in 22:
		var a: float = TAU * i / 22.0
		var b_: float = a + TAU / 22.0
		if absf(-30.0 + cos((a + b_) * 0.5) * 5.6 + 30.0) < 1.5 and sin((a + b_) * 0.5) < 0.0:
			continue               # (not over the channel)
		root(PackedVector3Array([Vector3(-30 + cos(a) * 5.55, LOW - 0.02, -32 + sin(a) * 5.55), Vector3(-30 + cos((a + b_) * 0.5) * 5.7, LOW + 0.04, -32 + sin((a + b_) * 0.5) * 5.7), Vector3(-30 + cos(b_) * 5.55, LOW - 0.02, -32 + sin(b_) * 5.55)]), 0.11, 0.09, "roots")
	_light(Vector3(-30, LOW + 6.4, -32), Color(0.60, 0.80, 0.84), 3.4, 19.0)
	litter(r, 12, 9, Color(0.5, 0.52, 0.58))
	pots([Vector3(-40.6, LOW, -35.4), Vector3(-40.0, LOW, -36.4), Vector3(-20.4, LOW, -26.2)])
	_pack("cistern", "cistern", [["c", Vector3(-37.5, LOW + 0.3, -30)], ["c", Vector3(-23, LOW + 0.3, -34)], ["m", Vector3(-31, LOW + 3.4, -31)], ["m", Vector3(-26, LOW + 3.4, -28)]])
	_say("cistern", "Flick: \"There's no water in this pond. I bet it was a nice one.\"", func() -> bool: return not done("tap1"))


func _court() -> void:
	var r: Room = enter("court")
	r.back = Vector3(-19.4, LOW + 0.3, -33.0)
	_court_in = way_door("cistern", "court", false, 0.75)
	_court_out = way_door("court", "vault", true, 0.4)
	_court_south = way_door("court", "stairlow", true, 0.3)
	for k in 4:
		var a: float = PI * 0.25 + k * PI * 0.5
		var p := Vector3(cos(a) * 8.6, LOW, -32 + sin(a) * 8.6)
		root(MeshKit.bezier(p + Vector3(0, -0.4, 0), p + Vector3(0.5, 2.6, 0.3), p + Vector3(-0.5, 6.0, -0.2), p + Vector3(cos(a) * 1.0, 9.6, sin(a) * 1.0), 9), 1.05, 0.66, "roots", true)
		for j in 4:
			var b: float = a + j * PI * 0.5 + 0.5
			root(MeshKit.bezier(p + Vector3(cos(b) * 0.5, 0.8, sin(b) * 0.5), p + Vector3(cos(b) * 0.9, 0.35, sin(b) * 0.9), p + Vector3(cos(b) * 1.2, 0.12, sin(b) * 1.2), p + Vector3(cos(b) * 1.6, -0.05, sin(b) * 1.6), 5), 0.26, 0.05, "roots")
	# it has eaten its way about in here for a very long time: round borings in the wall
	for i in 13:
		var a: float = 0.40 + i * 0.47
		if absf(cos(a)) > 0.93 or absf(sin(a)) > 0.93:
			continue                  # not across a doorway
		var hold := Node3D.new()
		hold.transform = wall_spot(r, a, 0.20, 1.2 + 1.5 * absf(sin(i * 2.2)))
		_root.add_child(hold)
		_part(hold, MeshKit.ring(0.42, 0.42, Vector2(0.10, 0.10), 18), wood("roots"), Vector3.ZERO).rotation.x = PI * 0.5
		_part(hold, _ball, paint("hole", Color(0.02, 0.015, 0.02), {"outline": 0.0, "rim": 0.0}), Vector3(0, 0, -0.05), Vector3(0.40, 0.40, 0.06))
	dress_room("court", 9)
	# the dust of three hundred years of eating, thrown up in drifts at the foot of the wall, and the runs it has worn
	for i in 15:
		var a: float = 0.21 + i * TAU / 15.0
		if absf(cos(a)) > 0.95 or absf(sin(a)) > 0.95:
			continue
		var e: Vector2 = r.edge(a, -0.7)
		_part(_root, MeshKit.blob(i + 3, 0.3, 1.8, 0.5), paint("frass", Color(0.42, 0.33, 0.24), {"outline": 0.0, "grain": 0.6, "grain_scale": 7.0}), Vector3(e.x, LOW + 0.05, e.y), Vector3(1.5 + 0.5 * sin(i * 2.0), 0.34 + 0.12 * cos(i * 3.0), 0.8)).rotation.y = PI * 0.5 - a
	for i in 9:
		var a: float = i * 0.71
		var o := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-o.z, 0, o.x)
		var off: float = 3.4 * sin(i * 2.4)
		root(PackedVector3Array([Vector3(0, LOW - 0.075, -32) + o * 11.5 + s * off, Vector3(0, LOW - 0.055, -32) + s * off * 1.15, Vector3(0, LOW - 0.075, -32) - o * 11.5 + s * off]), 0.10, 0.10, "roots")
	_light(Vector3(0, LOW + 7.2, -32), Color(0.72, 0.86, 0.86), 4.2, 21.0)
	for k in 4:
		_light(Vector3(cos(k * PI * 0.5) * 9.5, LOW + 3.4, -32 + sin(k * PI * 0.5) * 9.5), Color(0.50, 0.82, 0.80), 1.3, 9.0)
	hanging(r, 9, 3.0, 23)
	beam(Vector3(2.0, LOW + 9.6, -34.0), Vector3(0, LOW + 0.1, -32), 0.6, 4.0, Color(0.70, 0.90, 0.88), 0.12)
	litter(r, 30, 21, Color(0.42, 0.40, 0.42))
	fight_pots("beetle", [Vector3(-11.6, LOW, -38.0), Vector3(11.6, LOW, -38.0), Vector3(11.8, LOW, -26.4), Vector3(-11.6, LOW, -26.0), Vector3(5.4, LOW, -43.6)], func() -> int: return beetle_state)
	enter("cistern")
	carving(Vector3(-19.6, LOW, -28.0), -PI * 0.5, T_COURT, "Read the warning")


var _mercy := false

func _tick_beetle(ember: EmberPlayer) -> void:
	# somebody who comes to its door badly hurt finds a little warmth there first (once a visit)
	if not _mercy and beetle_state == 0 and GameState.hearts * 2 <= GameState.max_hearts and ember.global_position.distance_to(Vector3(-20.4, LOW, -32.0)) < 4.5:
		_mercy = true
		for sz: float in [-1.4, 0.0, 1.4]:
			var h := HeartPickup.new()
			h.position = Vector3(-20.4, LOW, -32.0 + sz)
			add_child(h)
	var inside: bool = R("court").has(ember.global_position, 0.2)
	if beetle_state == 0 and not is_instance_valid(beetle) and here != "" and R(here).near.has("court"):
		# it is there on its floor, head down, from before she can see in
		beetle = HeartwoodBeetle.new()
		beetle.arena = Vector3(0, LOW, -32)
		beetle.arena_r = 11.6
		beetle.position = Vector3(3.0, LOW + 0.1, -32)
		add_child(beetle)
		beetle.died.connect(_on_beetle_down)
		FoeKit.hold(beetle, true)
	match beetle_state:
		0:
			if inside and R("court").has(ember.global_position, -2.0) and GameState.message_text == "":
				beetle_state = 1
				_beetle_pending = true
				_move_door(_court_in, false)
				tell("Knock.\n\nKnock.\n\nKnock.\n---\nTHE DEATHWATCH\nThis beetle has been eating the tree for three hundred years.\n---\nFlick: \"That is a really, really big beetle!\"")
		1:
			if _beetle_pending and GameState.message_text == "":
				_beetle_pending = false
				if not is_instance_valid(beetle):
					beetle = HeartwoodBeetle.new()
					beetle.arena = Vector3(0, LOW, -32)
					beetle.arena_r = 11.6
					beetle.position = Vector3(3.0, LOW + 0.1, -32)
					add_child(beetle)
					beetle.died.connect(_on_beetle_down)
				FoeKit.hold(beetle, false)
			elif not _beetle_pending and not inside:
				beetle_state = 0             # she fell, and rose again outside: it starts over
				if is_instance_valid(beetle):
					beetle.queue_free()
				_move_door(_court_in, true)


func _on_beetle_down() -> void:
	beetle_state = 2
	mark("beetle")
	for k in 3:
		var h := HeartPickup.new()
		add_child(h)
		h.global_position = Vector3(cos(k * 2.1) * 1.6, LOW, -32 + sin(k * 2.1) * 1.6)
	_move_door(_court_in, true)
	Reveal.show(self, _court_out.global_position, func() -> void:
		_move_door(_court_out, true)
		_move_door(_court_south, true))
	tell("The beetle folds its legs and lies still.\n---\nFlick: \"You did it! It was so loud. I'm glad it didn't eat us.\"")


func _first_nest() -> void:
	var r: Room = enter("vault")
	r.back = Vector3(0, LOW + 0.3, -52.2)
	# the oldest nest in the tree, as wide as a cart
	nest(Vector3(0, LOW, -60.6), 2.1)
	slab([disc_poly(Vector2(0, -60.6), 1.25, 20)], LOW + 0.34, 0.34, paint("down", Color(0.62, 0.56, 0.50), {"outline": 0.0, "grain": 0.5, "grain_scale": 6.0}))
	chest_egg = Chest.new("egg", "You found the PHOENIX EGG!\n\nPress {egg} to put it down. Press {egg} again, wherever you are, and you will burn up and hatch out of the egg, right where you left it.\n\nIf you hold {egg}, the egg comes back to your hand.")
	chest_egg.position = Vector3(0, LOW + 0.34, -60.6)
	_root.add_child(chest_egg)
	chest_egg.opened.connect(func() -> void:
		mark("egg")
		_set_nest_glow()
		tell("Flick: \"You picked it up like it was yours. Weren't you worried it would break?\"\n---\nFlick: \"If you're going to burn up, please warn me first. I just grew a new tail feather.\""))
	nest_plate = EggPlate.new(0.8, true)
	dull(nest_plate)
	nest_plate.position = Vector3(-3.4, LOW, -55.6)
	_root.add_child(nest_plate)
	nest_plate.changed.connect(func(down: bool) -> void:
		if not done("tap1"):
			_move_door(door_nest, down))
	door_nest = way_door("vault", "taproot", true, 0.3)
	carving(Vector3(-2.0, LOW, -53.6), PI + 0.35, T_NEST)
	mural(Vector3(4.4, LOW + 2.3, -63.3), -0.62, "This painting is much older than the others. It shows a small figure curled up inside an egg. Next to it, the same figure is standing outside, holding the broken shell.\n\nIt has bright red hair.", Color(0.30, 0.44, 0.28))
	beam(Vector3(1.5, LOW + 7.4, -62.5), Vector3(0, LOW + 0.2, -60.4), 0.5, 1.9, Color(1.0, 0.72, 0.4), 0.20)
	_light(Vector3(0, LOW + 3.6, -60.0), Color(1.0, 0.70, 0.40), 2.6, 9.0)
	hanging(r, 6, 2.0, 5)
	litter(r, 26, 31, Color(0.95, 0.52, 0.25))
	dress_room("vault", 5, [Vector3(4.4, 0, -63.3)])


func _set_nest_glow() -> void:
	_light(Vector3(-3.4, LOW + 1.2, -55.6), Color(1.0, 0.7, 0.35), 1.6, 5.0, R("vault").node)


func _taproot() -> void:
	var r: Room = enter("taproot")
	r.back = Vector3(14.2, LOW + 0.3, -57.5)
	_tap1_node = HeartwoodProps.tap_wheel(self, Vector3(31.6, LOW, -57.5), -PI * 0.5)
	tap1_it = Interactable.new("Turn the tap", 2.4, _turn_tap1)
	tap1_it.position = Vector3(0, 1.0, 1.4)
	_tap1_node.add_child(tap1_it)
	carving(Vector3(27.6, LOW, -61.4), -0.5, T_TAP1)
	for k in 7:
		var a: float = -1.1 + k * 0.37
		root(MeshKit.bezier(Vector3(32.0, LOW + 1.6 + 0.3 * k, -57.5), Vector3(33.4, LOW + 3.6, -57.5 + sin(a) * 3.0), Vector3(33.8, LOW + 5.0, -57.5 + sin(a) * 5.6), Vector3(35.8 - 3.0 * a * a, LOW + 7.0, -57.5 + sin(a) * 9.6), 9), 0.36, 0.12, "sap")
	hanging(r, 13, 3.6, 6)
	dress_room("taproot", 9)
	litter(r, 24, 22, Color(0.5, 0.52, 0.58))
	# the root itself comes down through the roof, as thick as a tower, and goes on down: everything in here leans on it
	for e: Array in [[17.6, -64.6, 0.8, 1.5], [18.0, -50.2, 0.7, -1.4], [28.0, -49.6, 0.62, -1.0], [27.4, -66.0, 0.7, 1.2]]:
		var p := Vector3(e[0], LOW, e[1])
		root(MeshKit.bezier(p + Vector3(0, -0.4, 0), p + Vector3(0.6, 2.6, 0.3), p + Vector3(-0.5, 5.6, float(e[3]) * 0.2), p + Vector3(0.5, 9.6, float(e[3])), 9), float(e[2]) * 1.2, float(e[2]) * 0.75, "roots", true)
		for j in 4:
			var b: float = j * PI * 0.5 + float(e[0])
			root(MeshKit.bezier(p + Vector3(cos(b) * 0.4, 0.8, sin(b) * 0.4), p + Vector3(cos(b) * 0.9, 0.35, sin(b) * 0.9), p + Vector3(cos(b) * 1.3, 0.12, sin(b) * 1.3), p + Vector3(cos(b) * 1.8, -0.05, sin(b) * 1.8), 5), 0.24, 0.05, "roots")
	_light(Vector3(22.5, LOW + 6.4, -57.5), Color(0.66, 0.84, 0.84), 4.0, 19.0)
	_light(Vector3(31.0, LOW + 3.0, -55.6), Color(1.0, 0.70, 0.40), 1.8, 9.0)
	pots([Vector3(14.6, LOW, -62.4), Vector3(14.2, LOW, -61.4), Vector3(21.6, LOW, -46.9)])
	_pack("taproot", "taproot", [["mantis", Vector3(24.0, LOW + 0.1, -57.0)], ["c", Vector3(24.5, LOW + 0.3, -52.0)]])


func _turn_tap1() -> void:
	if done("tap1"):
		tell("The tap is already open.")
		return
	mark("tap1")
	_spin(_tap1_node)
	HeartwoodProps.tap_stream(_tap1_node)
	Reveal.show(self, door_nest.global_position, func() -> void: _move_door(door_nest, true))
	_flow()
	_unclench_shown("tap1")
	tell("The tap is stuck, but you pull hard, and it turns.\n\nThe whole root shakes. Then golden sap starts to climb up the wall behind you.\n\nThe SAP IS RUNNING.\n---\nFlick: \"I can hear it filling the cistern! And some of it is going all the way up the tree!\"")
	GameState.set_objective("Find out how to wake the tree")


func _spin(n: Node3D) -> void:
	Sfx.play("stone", -3.0, 0.7)
	create_tween().tween_property(n.get_node("Wheel"), "rotation:z", TAU * 1.5, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _lamp_cell() -> void:
	var r: Room = enter("lampcell")
	r.back = Vector3(-24.0, LOW + 0.3, -58.0)
	var c := Vector2(-30, -53.7)
	sap("cell_basin", "lampcell", disc_poly(c, 1.7, 20), Vector3(0, 0, -0.7), false)
	for k in 4:
		var a: float = PI * 0.25 + k * PI * 0.5
		var l := HeartwoodProps.ColdLamp.new(4.6)
		l.position = Vector3(c.x + cos(a) * 2.9, LOW, c.y + sin(a) * 2.9)
		_root.add_child(l)
		l.woke.connect(_on_cell_lamp)
		cell_lamps.append(l)
	key_source("k3")
	door_cell = way_door("lampcell", "vault", true, 0.12)
	carving(Vector3(-30.0, LOW, -59.6), 0.0, T_CELL)
	litter(r, 14, 77, Color(0.7, 0.66, 0.6))
	hanging(r, 5, 1.6, 2)
	for a: float in [0.9, 2.4, 3.6, 5.6]:
		shelves(r, a, 1.4, 3, 0.45, Color(0.40, 0.38, 0.44))
	# (the north half is far from the lamps: something pale and cold grows there, enough to see the walls by)
	for a: float in [4.3, 5.1]:
		shelves(r, a, 1.7, 4, 0.42, Color(0.30, 0.78, 0.72), 0.8)
	_light(Vector3(-30.0, LOW + 4.6, -61.4), Color(0.45, 0.80, 0.85), 1.5, 13.0)
	_pack("cell", "lampcell", [["m", Vector3(-33, LOW + 3.0, -60)], ["m", Vector3(-27, LOW + 3.0, -61)]], func() -> bool: return done("lamps"))


func _on_cell_lamp() -> void:
	for l in cell_lamps:
		if not l.lit:
			return
	if done("lamps"):
		return
	mark("lamps")
	_cell_chest()
	_watch_chests(self)
	Reveal.show(self, door_cell.global_position, func() -> void: _move_door(door_cell, true))
	tell("You hatch in a burst of fire, and all four lamps light up.\n---\nFlick: \"You went under a wall! Inside an egg! That was amazing. Nobody at home is going to believe me.\"")


func _cell_chest() -> void:
	_root = R("lampcell").node
	chest_k3 = key_chest(Vector3(-35.2, LOW, -58.6), PI * 0.5 + 0.2, false, "k3")
	_root = self


## Filled in by the levels above: where the sap goes, and the knots that let go when it comes.
func _flow() -> void:
	for id: String in ["cis_pool", "cis_run", "cell_basin"]:
		set_sap(id, done("tap1"), not _live)


func _unclench(_at_once: bool) -> void:
	pass


## The knot a riddle has just loosened, far off: shown as it goes (HeartwoodSapworks knows where the knots are).
func _unclench_shown(_which: String) -> void:
	_unclench(false)


func _restore_roots() -> void:
	if done("beetle"):
		beetle_state = 2
		_set_door(_court_out, true)
		_set_door(_court_south, true)
	if done("egg"):
		_set_nest_glow()
	if done("tap1"):
		_set_door(door_nest, true)
		HeartwoodProps.tap_stream(_tap1_node)
	if done("lamps"):
		for l in cell_lamps:
			l.light_up(true)
		_set_door(door_cell, true)
		_cell_chest()
