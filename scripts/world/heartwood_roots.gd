class_name HeartwoodRoots
extends HeartwoodKit
## The Heartwood, lowest level: the Roots (floor y = -18). Dark, wet, and cut off from the rest until the
## Deathwatch is beaten and the first tap is turned.
##
##   Root Stair -> Blind Roots -> the Dry Cistern -> Deathwatch Court (mid-boss) -> the First Nest (the egg)
##   -> the Taproot (first tap) ; the Cistern then carries the egg under a wall into the Lamp Cell (key 3)

const LOW := -18.0

const T_BLIND := "Scratched low down on the root, at about the height of a frightened person sitting:\n\nTHEY GAVE UP THEIR EYES FOR EARS.\nTHEY CANNOT SEE YOU. THEY DO NOT NEED TO.\n\nWalk behind your shield, a step at a time, and your feet make no sound."
const T_CISTERN := "THE CISTERN\n\nWhat the leaves drink is sent up from here. What is left over goes north, under the wall, to the lamp cell.\nThe cell has no door on this side. It never needed one. Nobody was ever small enough to want in."
const T_COURT := "Painted on the arch in something that has gone brown:\n\nIt knocks three times. Then it comes. IN A STRAIGHT LINE.\nIt cannot turn. It has never needed to: nobody has ever thought of standing in front of something hard."
const T_NEST := "THE FIRST NEST\n\nThe dish on the floor is a nest for one egg. It is too fine for boots.\nWhile an egg lies in it, the east door believes somebody is home."
const T_TAP1 := "THE FIRST TAP\n\nThree taps feed the tree: one in the root, one in the ring, one in the bough.\nShut them and it sleeps.\nOpen them and it will remember what it was for."
const T_CELL := "THE LAMP CELL\n\nThe lamps here were lit by hatchings. Nothing else was thought polite."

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
	r.back = Vector3(0, -8.7, -11.2)
	# a shelf inside the door, then the long way round and down
	var shelf := PackedVector2Array()
	for i in 13:
		shelf.append(r.edge(lerpf(-2.05, -1.05, i / 12.0), 0.5))
	for i in 7:
		var a: float = lerpf(-1.05, -2.05, i / 6.0)
		shelf.append(Vector2(r.c.x + cos(a) * 3.4, r.c.z + sin(a) * 3.4))
	slab([shelf], r.c.y, 0.7, rings("roots", Vector2(3, -20), 0.5))
	enter("stairlow")
	winding(Vector2(r.c.x, r.c.z), 3.4, 7.1, -1.10, 2.62, r.c.y, LOW, "roots")
	dress_room("stairlow", 5)
	shelves(R("stairtop"), 0.3, 1.2, 4, 0.5, Color(0.30, 0.78, 0.72), 0.8)
	shelves(R("stairtop"), 2.6, 1.6, 4, 0.5, Color(0.30, 0.78, 0.72), 0.8)
	hanging(R("stairtop"), 7, 3.0, 3)
	R("stairlow").back = Vector3(0, LOW + 0.3, -7.5)
	_say("stairtop", "Flick: \"It smells of old rain down here. And something else. ...Beetle. It smells of beetle.\"")
	_pack("stair", "stairlow", [["m", Vector3(-2, LOW + 3.0, -5)], ["m", Vector3(2, LOW + 3.0, -3)]])
	pots([Vector3(4.6, LOW, -8.6), Vector3(3.8, LOW, -9.4)])


func _blind_roots() -> void:
	var r: Room = enter("blind")
	r.back = Vector3(-15.8, LOW + 0.3, -5.5)
	carving(Vector3(-16.2, LOW, -8.6), -0.6, T_BLIND, "Read the scratches")
	# great roots stand through the room like pillars, and lean on one another
	for e: Array in [[-20.5, -8.4, 0.5], [-24.0, -3.0, 0.62], [-28.6, -7.2, 0.55], [-31.6, -3.2, 0.5]]:
		var x: float = e[0]
		var z: float = e[1]
		root(PackedVector3Array([Vector3(x, LOW - 0.4, z), Vector3(x + 0.25, LOW + 1.6, z + 0.2), Vector3(x - 0.1, LOW + 3.6, z - 0.1), Vector3(x + 0.6, LOW + 6.4, z + 0.5)]), float(e[2]) * 1.25, float(e[2]) * 0.8, "roots", true)
	hanging(r, 12, 3.4, 8)
	dress_room("blind", 6)
	_light(Vector3(-24, LOW + 5.0, -6.0), Color(0.52, 0.74, 0.80), 1.7, 13.0)
	litter(r, 14, 4, Color(0.55, 0.58, 0.62))
	var c := _coins("hw_blind", "Somebody's lunch, once. And 30 SUNSTONES.", Vector3(-33.0, LOW, -4.6), PI * 0.5, 30)
	c.name = "BlindChest"
	_say("blind", "Flick: (very, very quietly) \"Ember. Shield up. Small steps. Don't. Run.\"")
	_pack("blind", "blind", [["h", Vector3(-24.5, LOW + 0.1, -8.6)], ["h", Vector3(-29.5, LOW + 0.1, -3.4)]])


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
	r.back = Vector3(-25, LOW + 0.3, -21.0)
	sap("cis_pool", "cistern", disc_poly(Vector2(-25, -30), 5.2, 30), Vector3(0, 0, -1.3))
	sap("cis_run", "cistern", rect_poly(-25.8, -24.2, -48.7, -34.8), Vector3(0, 0, -1.6), false)
	carving(Vector3(-20.6, LOW, -37.6), 0.5, T_CISTERN)
	# the old spout over the pool: a root with its mouth open
	root(PackedVector3Array([Vector3(-36.0, LOW + 4.2, -26.0), Vector3(-33.0, LOW + 4.6, -27.5), Vector3(-30.0, LOW + 4.1, -28.8), Vector3(-28.4, LOW + 3.0, -29.4)]), 0.75, 0.42, "roots")
	hanging(r, 10, 2.4, 15)
	dress_room("cistern", 7)
	_light(Vector3(-25, LOW + 5.6, -30), Color(0.60, 0.80, 0.84), 1.9, 14.0)
	litter(r, 12, 9, Color(0.5, 0.52, 0.58))
	pots([Vector3(-33.6, LOW, -34.4), Vector3(-33.0, LOW, -35.2), Vector3(-17.0, LOW, -24.2)])
	_pack("cistern", "cistern", [["c", Vector3(-31.5, LOW + 0.3, -34)], ["c", Vector3(-19, LOW + 0.3, -36)], ["m", Vector3(-25, LOW + 3.4, -30)], ["m", Vector3(-22, LOW + 3.4, -27)]])
	_say("cistern", "Flick: \"A pond with nothing in it. That's just a hole, isn't it. That's a hole with ambitions.\"", func() -> bool: return not done("tap1"))


func _court() -> void:
	var r: Room = enter("court")
	r.back = Vector3(-16.2, LOW + 0.3, -31.0)
	_court_in = way_door("cistern", "court", false, 0.75)
	_court_out = way_door("court", "vault", true, 0.4)
	_court_south = way_door("court", "stairlow", true, 0.3)
	for k in 4:
		var a: float = PI * 0.25 + k * PI * 0.5
		var p := Vector3(cos(a) * 6.3, LOW, -30 + sin(a) * 6.3)
		root(PackedVector3Array([p + Vector3(0, -0.4, 0), p + Vector3(0.1, 1.8, 0.1), p + Vector3(-0.1, 4.0, 0), p + Vector3(cos(a) * 0.6, 6.6, sin(a) * 0.6)]), 0.92, 0.62, "roots", true)
		for j in 4:
			var b: float = a + j * PI * 0.5 + 0.5
			root(MeshKit.bezier(p + Vector3(cos(b) * 0.5, 0.8, sin(b) * 0.5), p + Vector3(cos(b) * 0.9, 0.35, sin(b) * 0.9), p + Vector3(cos(b) * 1.2, 0.12, sin(b) * 1.2), p + Vector3(cos(b) * 1.6, -0.05, sin(b) * 1.6), 5), 0.26, 0.05, "roots")
	# it has eaten its way about in here for a very long time: round borings in the wall
	for i in 9:
		var a: float = 0.55 + i * 0.66
		if absf(cos(a)) > 0.93 or absf(sin(a)) > 0.93:
			continue                  # not across a doorway
		var hold := Node3D.new()
		hold.transform = wall_spot(r, a, 0.20, 1.2 + 1.5 * absf(sin(i * 2.2)))
		_root.add_child(hold)
		_part(hold, MeshKit.ring(0.42, 0.42, Vector2(0.10, 0.10), 18), wood("roots"), Vector3.ZERO).rotation.x = PI * 0.5
		_part(hold, _ball, paint("hole", Color(0.02, 0.015, 0.02), {"outline": 0.0, "rim": 0.0}), Vector3(0, 0, -0.05), Vector3(0.40, 0.40, 0.06))
	dress_room("court", 6)
	_light(Vector3(0, LOW + 5.6, -30), Color(0.72, 0.86, 0.86), 3.4, 15.0)
	beam(Vector3(2.0, LOW + 6.6, -32.0), Vector3(0, LOW + 0.1, -30), 0.6, 3.0, Color(0.70, 0.90, 0.88), 0.12)
	litter(r, 16, 21, Color(0.42, 0.40, 0.42))
	fight_pots("beetle", [Vector3(-8.0, LOW, -36.6), Vector3(8.0, LOW, -36.6), Vector3(8.4, LOW, -23.6), Vector3(-8.2, LOW, -23.4)], func() -> int: return beetle_state)
	enter("cistern")
	carving(Vector3(-15.6, LOW, -26.4), -PI * 0.5, T_COURT, "Read the warning")


var _mercy := false

func _tick_beetle(ember: EmberPlayer) -> void:
	# somebody who comes to its door badly hurt finds a little warmth there first (once a visit)
	if not _mercy and beetle_state == 0 and GameState.hearts * 2 <= GameState.max_hearts and ember.global_position.distance_to(Vector3(-17.4, LOW, -30.0)) < 4.5:
		_mercy = true
		for sz: float in [-1.4, 0.0, 1.4]:
			var h := HeartPickup.new()
			h.position = Vector3(-17.4, LOW, -30.0 + sz)
			add_child(h)
	var inside: bool = R("court").has(ember.global_position, 0.2)
	match beetle_state:
		0:
			if inside and R("court").has(ember.global_position, -2.0) and GameState.message_text == "":
				beetle_state = 1
				_beetle_pending = true
				_move_door(_court_in, false)
				tell("Knock.\n\nKnock.\n\nKnock.\n---\nTHE DEATHWATCH\nit has been eating the same tree for three hundred years, and it is not full\n---\nFlick: \"It can't turn when it runs! Get something SOLID behind you. Not me. I'm not solid.\"")
		1:
			if _beetle_pending and GameState.message_text == "":
				_beetle_pending = false
				beetle = HeartwoodBeetle.new()
				beetle.arena = Vector3(0, LOW, -30)
				beetle.position = Vector3(3.0, LOW + 0.1, -30)
				add_child(beetle)
				beetle.died.connect(_on_beetle_down)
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
		h.global_position = Vector3(cos(k * 2.1) * 1.6, LOW, -30 + sin(k * 2.1) * 1.6)
	for d: StaticBody3D in [_court_in, _court_out, _court_south]:
		_move_door(d, true)
	tell("It folds its legs in, one after another, in no hurry. Then it knocks: once. Nothing answers.\n\nNorth and south, two doors that it had been leaning on swing open.\n---\nFlick: \"...I think it was lonely. It was still going to eat us.\"")


func _first_nest() -> void:
	var r: Room = enter("vault")
	r.back = Vector3(0, LOW + 0.3, -47.2)
	# the oldest nest in the tree, as wide as a cart
	nest(Vector3(0, LOW, -55.6), 2.1)
	slab([disc_poly(Vector2(0, -55.6), 1.25, 20)], LOW + 0.34, 0.34, paint("down", Color(0.62, 0.56, 0.50), {"outline": 0.0, "grain": 0.5, "grain_scale": 6.0}))
	chest_egg = Chest.new("egg", "You found the PHOENIX EGG.\n\nIt is warm, and exactly as heavy as you expected. Press {egg} to set it down. Press {egg} again, wherever you are, and you will burn up - and be born out of it, wherever IT is.\n\nHold {egg}, and it comes home to your hand unhatched.")
	chest_egg.position = Vector3(0, LOW + 0.34, -55.6)
	_root.add_child(chest_egg)
	chest_egg.opened.connect(func() -> void:
		mark("egg")
		_set_nest_glow()
		tell("Flick: \"You just picked it up like you'd put it down there yourself. Didn't even look to see if it was heavy.\"\n---\nFlick: \"I'm not saying anything. I'm saying: mind my tail when you go up. It took ages to grow.\""))
	nest_plate = EggPlate.new(0.8, true)
	dull(nest_plate)
	nest_plate.position = Vector3(-3.4, LOW, -50.6)
	_root.add_child(nest_plate)
	nest_plate.changed.connect(func(down: bool) -> void:
		if not done("tap1"):
			_move_door(door_nest, down))
	door_nest = way_door("vault", "taproot", true, 0.3)
	carving(Vector3(-2.0, LOW, -48.6), PI + 0.35, T_NEST)
	mural(Vector3(3.9, LOW + 2.3, -57.4), -0.62, "Older than the others: hardly more than a red hand-print and a few strokes. A small figure curled inside an egg, and the same figure standing outside it, holding the shell and looking put out.\n\nThe hair is unmistakable.", Color(0.30, 0.44, 0.28))
	beam(Vector3(1.5, LOW + 6.2, -57.5), Vector3(0, LOW + 0.2, -55.4), 0.5, 1.9, Color(1.0, 0.72, 0.4), 0.20)
	_light(Vector3(0, LOW + 3.6, -55.0), Color(1.0, 0.70, 0.40), 2.6, 9.0)
	hanging(r, 6, 2.0, 5)
	litter(r, 26, 31, Color(0.95, 0.52, 0.25))
	dress_room("vault", 5, [Vector3(3.9, 0, -57.4)])


func _set_nest_glow() -> void:
	_light(Vector3(-3.4, LOW + 1.2, -50.6), Color(1.0, 0.7, 0.35), 1.6, 5.0, R("vault").node)


func _taproot() -> void:
	var r: Room = enter("taproot")
	r.back = Vector3(17.0, LOW + 0.3, -52.5)
	_tap1_node = HeartwoodProps.tap_wheel(self, Vector3(25.4, LOW, -52.5), -PI * 0.5)
	tap1_it = Interactable.new("Turn the tap", 2.4, _turn_tap1)
	tap1_it.position = Vector3(0, 1.0, 1.4)
	_tap1_node.add_child(tap1_it)
	carving(Vector3(22.6, LOW, -56.0), 0.2, T_TAP1)
	for k in 7:
		var a: float = -1.1 + k * 0.37
		root(MeshKit.bezier(Vector3(25.8, LOW + 1.6 + 0.3 * k, -52.5), Vector3(27.0, LOW + 3.0, -52.5 + sin(a) * 2.0), Vector3(27.4, LOW + 3.8, -52.5 + sin(a) * 4.0), Vector3(27.9 - absf(a), LOW + 5.4, -52.5 + sin(a) * 6.0), 8), 0.30, 0.10, "sap")
	hanging(r, 6, 2.2, 6)
	dress_room("taproot", 5)
	pots([Vector3(18.4, LOW, -57.4), Vector3(17.8, LOW, -56.6), Vector3(20.4, LOW, -47.4)])
	_pack("taproot", "taproot", [["mantis", Vector3(22.6, LOW + 0.1, -52.0)], ["c", Vector3(24, LOW + 0.3, -48.5)]])


func _turn_tap1() -> void:
	if done("tap1"):
		tell("It is open as far as it goes. The spout is warm.")
		return
	mark("tap1")
	_spin(_tap1_node)
	HeartwoodProps.tap_stream(_tap1_node)
	_move_door(door_nest, true)
	_flow()
	_unclench(false)
	tell("The wheel sticks, and sticks, and gives.\n\nFor a moment nothing. Then the whole root shudders like a horse, and something slow and golden begins to climb the wall behind you.\n\nThe SAP IS RUNNING.\n---\nFlick: \"It's in the cistern. I can hear it filling. And it's going up, Ember. It's going all the way UP.\"")
	GameState.set_objective("Open the tree's three taps")


func _spin(n: Node3D) -> void:
	Sfx.play("stone", -3.0, 0.7)
	create_tween().tween_property(n.get_node("Wheel"), "rotation:z", TAU * 1.5, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _lamp_cell() -> void:
	var r: Room = enter("lampcell")
	r.back = Vector3(-21.5, LOW + 0.3, -53.0)
	var c := Vector2(-25, -50.2)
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
	carving(Vector3(-25.0, LOW, -55.6), 0.0, T_CELL)
	litter(r, 14, 77, Color(0.7, 0.66, 0.6))
	hanging(r, 5, 1.6, 2)
	for a: float in [0.9, 2.4, 3.6, 5.6]:
		shelves(r, a, 1.4, 3, 0.45, Color(0.40, 0.38, 0.44))
	_pack("cell", "lampcell", [["m", Vector3(-28, LOW + 3.0, -56)], ["m", Vector3(-22, LOW + 3.0, -57)]], func() -> bool: return done("lamps"))


func _on_cell_lamp() -> void:
	for l in cell_lamps:
		if not l.lit:
			return
	if done("lamps"):
		return
	mark("lamps")
	_cell_chest()
	_watch_chests(self)
	_move_door(door_cell, true)
	tell("You come up out of the sap in a burst of fire, and all four lamps take it from you at once, as if they had been holding their breath.\n\nIn the east wall a door that has no handle on either side decides to open.\n---\nFlick: \"You went UNDER A WALL. You went under a wall as an EGG. I'm never going to be able to explain this to my mother.\"")


func _cell_chest() -> void:
	_root = R("lampcell").node
	chest_k3 = key_chest(Vector3(-29.6, LOW, -54.6), PI * 0.5 + 0.2, false, "k3")
	_root = self


## Filled in by the levels above: where the sap goes, and the knots that let go when it comes.
func _flow() -> void:
	for id: String in ["cis_pool", "cis_run", "cell_basin"]:
		set_sap(id, done("tap1"), not _live)


func _unclench(_at_once: bool) -> void:
	pass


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
