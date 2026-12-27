class_name UnderStair
extends UnderStairLofts
## The Under-Stair, beneath Sunreach - the seventh dungeon. Four levels, thirty-one rooms, round one great stair.
##
##   y 18   the Landing, Old Street, the Parlour, Tallow's, *the Dipping House, *the Back Court, the Great Stair (top)
##   y 9    the Great Stair, the Family Niches, the Eggshell Room, the Quiet Hall, the Night Garden, the Lantern Room, the Arbour,
##          *the Candle Walk, *the Rope Shaft (down to y 0)
##   y 0    the Great Stair, the Bell-works, the Moulding Room, the Bearers' Court (mid-boss), the Cradle (SECOND BREATH),
##          the Drowned Chapel, the Vestry, the Scale House
##   y -9   the Great Stair (foot), the Quench, the Ferry Stage, the Dark Water, the Far Bank, the Long Sleep (boss),
##          the Root Room (mural, way out)
##
## (* in understair_lofts.gd.) The way through, with the rooms between a key (k) and its lock (l):
##   Tallow's k1 | dipping house, back court | l_well: stair, lids k2 | candle walk, rope shaft | l_works: moulding
##   room, bells k3 | quench, foot of the stair (to be mended) | l_bier: Bearers, Cradle (SECOND BREATH) | then the
##   four lamps in any order; the Eggshell Room's k4 | the garden, or the chapel | l_stage: ferry, far bank | Wick
## The Bearers' lock takes no key before the bells have been rung for them, and the ferry's takes none before she
## has the breath to wake the ferryman: so no key can be spent where it leaves another lock without one.
##
## The people who lit the city's lamps lie here. They were promised somebody would come back and put the lights out, so
## that they could sleep. The man who makes the candles was promised she would come back if he kept them lit. So: four
## great lamps to put out, and then the last one. Her breath does it. (Every other dungeon asks for a fire to be lit.)
##
## Riddles, each of its own kind:
##   the lids         a family tree in wool upstairs, eight epitaphs without a name on them, and one right lid to knock on
##   the ringing floor  three bells; each leaves a circle where its echo came back from; the slab where they cross is hollow
##   the light-lock, the two creepers   one opens in the dark, one in the light, and she is carrying a light herself
##   the lantern      three painted people with empty hands; one lamp on a track; what it shines on, and where that falls
##   the eggshell     somebody who weighs nothing, led along the inside of a rail from the outside of it
##   the pans         somebody heavy goes down one floor, and what is on that floor comes up
##   the order of going   four of the dead, raised one by one and led to their places in a line
##   three at once    one living, one dead, one not born yet
##   the ferryman     who knows the way, for as long as he lasts
## The mid-boss is four men who cannot put a coffin down. The boss is the chandler.
##
## One file to a level: understair_kit <- _streets (and the stair) <- _niches <- _works <- _deeps <- _lofts <- this.

const SLEEP := Vector3(0, LOW, -79.5)
const MURAL := "The city, with every window dark, and everybody in it asleep: you can tell by the shoes outside the doors.\n\nA red-haired girl in a bell-ringer's long coat is going up a stair with a lamp in her hand. She is looking back, and she has her finger to her lips.\n---\nIn the corner somebody else is standing. He is tall, and he has not taken his shoes off."
const T_MAP := "A map, laid in the floor. The city is near the edge of it. So are the lake and the mountain, the wood, the moor and the canyon.\n---\nThere are no roads on it, only roots. They come from every place, and they go to one place.\n\nIn the middle, where you would have put the city, there is a tree.\n---\nFlick looks at it for a long time.\n\nFlick: \"There's a rope swing on that tree,\" he says. \"On the real one.\""
const T_PRINTS := "Grey footprints, long and thin, and rimed with cold. They cross the map, and do not go round anything.\n\nThey go west, along the thickest of the roots. They do not come back."

var chandler: UnderStairChandler
var boss_state := 0                   # 0 waiting, 1 fighting, 2 asleep
var exit_it: Interactable
var map_it: Interactable
var prints_it: Interactable
var _boss_in: StaticBody3D
var _boss_out: StaticBody3D
var _hall_lights: Array[OmniLight3D] = []
var _told_pinch := false
var _told_alone := false


func _init() -> void:
	dungeon_id = "understair"
	boss_flag = "understair_boss"
	setup(7070, Color(0.42, 0.42, 0.50), Color(0.22, 0.22, 0.28), Color(0.50, 0.46, 0.44))
	set_meta("music", "night")
	add_to_group("swim_area")
	kill_y = -24.0
	checkpoint = Vector3(0, TOP + 0.3, 2.5)
	key_source("k2")
	key_source("k3")
	_plan()
	_grow()
	_build_streets()
	_build_niches()
	_build_works()
	_build_deeps()
	_build_lofts()
	_build_sleep()
	_build_root()
	_root = self


func _plan() -> void:
	# ---- the great stair, floor on floor
	for k in 4:
		_chamber("well%d" % k, ["Foot of the Stair", "The Great Stair", "The Great Stair", "Head of the Stair"][k], "well", Vector3(0, LOW + 9.0 * k, -48), 12, 12, 9.0 if k < 3 else 8.6, {"tube": k < 3, "p": 2.3, "sd": 2.0, "piers": 0, "low": 1.6 if k == 0 else 0.3})
	# ---- y 18
	_chamber("landing", "The Landing", "street", Vector3(0, TOP, 1.0), 5.4, 6.4, 7.0, {"p": 2.8, "piers": 5})
	_chamber("street", "Old Street", "street", Vector3(0, TOP, -20), 8.6, 12.2, 8.6, {"p": 3.4, "piers": 0, "sd": 1.2})
	_chamber("parlour", "The Marrables' Parlour", "house", Vector3(-21, TOP, -20), 7.0, 6.6, 6.2, {"p": 4.6, "piers": 0})
	_chamber("tallow", "Tallow's", "house", Vector3(21, TOP, -20), 7.4, 7.2, 8.4, {"p": 4.0, "piers": 0})
	# ---- y 9
	_chamber("ossuary", "The Family Niches", "bone", Vector3(-28, MID, -48), 10, 8.6, 7.4, {"bare": Rect2(-39.0, -56.0, 4.0, 16.0)})
	_chamber("eggshell", "The Eggshell Room", "bone", Vector3(-28, MID, -24), 9.6, 8.4, 7.2, {"p": 5.0, "piers": 8, "low": 3.0})
	_chamber("quiet", "The Quiet Hall", "bone", Vector3(-28, MID, -74), 10, 9.2, 7.6, {"p": 3.0})
	_chamber("garden", "The Night Garden", "garden", Vector3(28, MID, -48), 11.2, 9.6, 7.8, {"p": 2.4, "piers": 0})
	_chamber("lantern", "The Lantern Room", "brick", Vector3(28, MID, -75), 10.2, 8.8, 7.4, {"p": 5.0, "bare": Rect2(18.0, -85.0, 20.0, 6.0)})
	_chamber("arbour", "The Arbour", "garden", Vector3(49, MID, -75), 7.0, 7.0, 6.6, {"p": 2.1, "piers": 0})
	# ---- y 0
	_chamber("works", "The Bell-works", "works", Vector3(28, 0, -48), 11.4, 10.0, 7.6, {"p": 4.4})
	_chamber("mould", "The Moulding Room", "works", Vector3(28, 0, -75), 9.6, 8.6, 7.6, {"p": 3.2})
	_chamber("bearers", "The Bearers' Court", "bier", BIER, 12.2, 12.2, 7.8, {"sides": 10, "piers": 10})
	_chamber("cradle", "The Cradle", "bier", Vector3(22, 0, -19), 6.6, 6.6, 6.4, {"p": 2.1, "piers": 6})
	_chamber("chapel", "The Drowned Chapel", "chapel", Vector3(-28, 0, -48), 10.6, 10.0, 7.8, {"p": 4.6, "piers": 8, "low": 3.4})
	_chamber("vestry", "The Vestry", "chapel", Vector3(-28, 0, -24), 8.6, 7.8, 5.7, {"p": 4.0, "piers": 6})
	_chamber("scales", "The Scale House", "works", Vector3(-28, 0, -74), 10, 9.2, 9.0, {"tube": true, "p": 3.0, "low": 1.6, "piers": 8})
	# ---- y -9
	_chamber("quench", "The Quench", "canal", Vector3(28, LOW, -48), 11.4, 10.0, 9.0, {"tube": true, "p": 4.4, "low": 4.0, "piers": 8})
	_chamber("stage", "The Ferry Stage", "canal", Vector3(-28, LOW, -48), 9.2, 8.4, 7.4, {"p": 3.0})
	_chamber("canal", "The Dark Water", "canal", Vector3(-28, LOW, -77), 8.6, 15.0, 7.4, {"p": 5.0, "piers": 10, "low": 4.4})
	_chamber("farbank", "The Far Bank", "root", Vector3(-28, LOW, -106), 8.4, 8.0, 7.6, {"p": 2.4, "piers": 0})
	_chamber("sleep", "The Long Sleep", "sleep", SLEEP, 15.0, 15.0, 13.0, {"p": 2.2, "piers": 12})
	_chamber("root", "The Root Room", "root", Vector3(0, LOW, -107), 8.8, 8.4, 8.0, {"p": 2.3, "piers": 0})

	_way("landing", "n", "street", 0.0)
	_way("street", "w", "parlour", -20.0)
	_way("street", "e", "tallow", -20.0)
	_way("street", "n", "well3", 0.0)
	_way("well2", "w", "ossuary", -48.0)
	_way("well2", "e", "garden", -48.0)
	_way("ossuary", "s", "eggshell", -28.0)
	_way("ossuary", "n", "quiet", -28.0)
	_way("garden", "n", "lantern", 28.0)
	_way("lantern", "e", "arbour", -75.0)
	_way("well1", "e", "works", -48.0)
	_way("well1", "w", "chapel", -48.0)
	_way("well1", "s", "bearers", 0.0)
	_way("bearers", "e", "cradle", -19.0)
	_way("works", "n", "mould", 28.0)
	_way("chapel", "s", "vestry", -28.0)
	_way("chapel", "n", "scales", -28.0)
	_way("well0", "e", "quench", -48.0)
	_way("well0", "w", "stage", -48.0)
	_way("well0", "n", "sleep", 0.0)
	_way("stage", "n", "canal", -28.0)
	_way("canal", "n", "farbank", -28.0)
	_way("sleep", "n", "root", 0.0)
	_plan_lofts()
	for e: Array in [["well0", "well1"], ["well1", "well2"], ["well2", "well3"], ["quiet", "scales"], ["works", "quench"]]:
		join(e[0], e[1])
	# what is cut out of the floors
	for k in range(1, 4):
		_cut("well%d" % k, disc_poly(Vector2(0, -48), RIM, 48), false)
	_cut("eggshell", rect_poly(CRUST.position.x, CRUST.end.x + 2.0, CRUST.position.y, CRUST.end.y), false)
	_cut("quiet", disc_poly(Vector2(PAN_A.x, PAN_A.z), 1.82, 30), false)
	_cut("quiet", disc_poly(Vector2(PAN_B.x, PAN_B.z), 1.82, 30), false)
	_cut("garden", PackedVector2Array([Vector2(24.4, -49.8), Vector2(27.0, -51.4), Vector2(31.0, -51.0), Vector2(33.2, -48.6), Vector2(32.0, -45.6), Vector2(28.0, -44.8), Vector2(25.2, -46.4)]), false)
	_cut("works", rect_poly(GRID.x, GRID.x + CELL * 6, GRID.y, GRID.y + CELL * 5), false)
	_cut("chapel", rect_poly(-34.4, -21.4, -55.0, -49.6), false)
	_cut("chapel", rect_poly(-34.4, -21.4, -46.4, -41.0), false)
	_cut("quench", rect_poly(20.4, 35.6, -54.4, -41.6), false)
	_cut("canal", rect_poly(-35.6, -20.4, -87.0, -67.0), false)


## What Flick says when Ember asks: the next thing there is to do, going by what has been done.
static func hint() -> String:
	var rec: Variant = GameState.flags.get("dng_understair")
	var d: Dictionary = rec if rec is Dictionary else {}
	if GameState.flag("understair_done"):
		return "Flick: \"They're asleep. All of them. ...Those roots, Ember. On the floor in there. I know that tree. I can see it from my BED.\""
	for step: Array in [
		["k1", "The candle shop. There's a loft in it, and bars across the loft. Wings first. Then ash."],
		["l_well", "He's shut the front of the shop on us! Out the back, then. Ride the frames when they're UP. There's a yard, and an alley, and that locked door at the end of the street."],
		["k2", "One floor down, west. Eight lids and no names. The wool in the parlour's got the family in it: who had a sister, who had a dog, who never got married."],
		["l_works", "North off the stair, on the lids' floor. Tiptoe. It LISTENS. Then there's a hole, and we're good at holes."],
		["k3", "Ring one, ring two, mend the third one and ring that. Where all three circles cross, jump and come down blade first."],
		["l_bier", "That's the bearers rung for. South door, second floor down. If you're stuck in the bell room, well. The floor breaks. It's wet, and then it's the bottom of the stair. And that stair wants MENDING."],
		["bearers", "When they've run into something they see stars. Get the ones who are still holding it up."],
		["cradle", "It wants somebody dead on that step. He's lying right there. Hold {breath} by him, and tell him to stay."],
	]:
		if not bool(d.get(step[0], false)):
			return "Flick: \"%s\"" % step[1]
	var left: Array[String] = []
	for e: Array in [["lamp_b", "the chapel's (its bell-pull's over the door, off the stair)"], ["lamp_a", "the niches' (go to that narrow door as something that isn't quite the living)"], ["lamp_c", "the garden's (blow, and see what opens in the dark)"], ["lamp_d", "the one over the water (there's a key in the eggshell room, and a ferryman to wake)"]]:
		if not bool(d.get(e[0], false)):
			left.append(e[1])
	if left.is_empty():
		return "Flick: \"All four are out. So it's the big door, right at the bottom. ...He's not going to like it. I don't think he's going to be ANGRY. I think it's worse.\""
	return "Flick: \"Lamps still lit: %s. Any one you like.\"" % ", and ".join(left)


func _ready() -> void:
	super()
	_live = true
	breathed.connect(_on_breath)
	if not _boss_beaten():
		GameState.set_objective("Find out who is still awake down here" if lamps_out() < 4 else "Go down to the Long Sleep, and see to the last light")


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, TOP + 0.1, 2.0), PI]


## Kept: everything opened, put out, set or worked out, and the lowest turn of the stair. Not kept: what the bells left on the
## floor, broken slabs, a line half made, how the lantern stood, whoever was up.
func _restore() -> void:
	_restore_streets()
	_restore_niches()
	_restore_works()
	_restore_deeps()
	_restore_lofts()
	if _boss_beaten():
		boss_state = 2
		_set_door(_boss_out, true)
		_set_door(great_door, true)
		_lights_down(true)


func respawn_point() -> Array:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg != null and (boss_state == 1 or bier_state == 1):
		egg.take_back()
	if ally() != null:
		ally().let_go()
	refill_fights()
	return [checkpoint, PI]


func debug_complete() -> void:
	GameState.give_item("breath")
	if not GameState.flag("understair_boss"):
		GameState.flags["understair_boss"] = true
		GameState.max_hearts += 1
	GameState.flags["understair_done"] = true
	GameState.heal_full()
	GameState.set_objective("Go back up into Sunreach")
	GameState.changed.emit()


# ====================================================================== the Long Sleep

func _build_sleep() -> void:
	var r: Room = enter("sleep")
	r.back = Vector3(4.0, LOW + 0.3, -55.0)            # (a fight lost begins again outside the great door)
	_boss_in = way_door("well0", "sleep", false, 0.75)
	_boss_out = way_door("sleep", "root", not _boss_beaten(), 0.5)
	# beds, all round: a hall for sleeping in. The beds have been turned down
	for k in 14:
		var a: float = TAU * (k + 0.5) / 14.0
		if absf(angle_difference(a, PI * 0.5)) < 0.36 or absf(angle_difference(a, -PI * 0.5)) < 0.36:
			continue
		var at: Vector3 = SLEEP + Vector3(cos(a) * 13.3, 0, sin(a) * 13.3)
		tomb(at, -a, "sleep", ["widow", "porter", "baker", "ringer"][k % 4] if k % 2 == 0 else "")
	_part(_root, MeshKit.ring(6.0, 6.0, Vector2(0.10, 0.02), 70, 5), brass(), SLEEP + Vector3(0, 0.01, 0))
	_part(_root, MeshKit.ring(11.6, 11.6, Vector2(0.10, 0.02), 90, 5), brass(), SLEEP + Vector3(0, 0.01, 0))
	for k in 12:
		var a: float = TAU * k / 12.0
		var o := Vector3(cos(a), 0, sin(a))
		_part(_root, MeshKit.tube(PackedVector3Array([SLEEP + o * 6.0 + Vector3(0, 0.015, 0), SLEEP + o * 11.6 + Vector3(0, 0.015, 0)]), [Vector2(0.05, 0.015), Vector2(0.05, 0.015)], 5, Vector3.UP), brass(), Vector3.ZERO)
	# a wheel of candles, hung over the middle
	var wheel := Node3D.new()
	wheel.position = SLEEP + Vector3(0, 8.4, 0)
	_root.add_child(wheel)
	_part(wheel, MeshKit.ring(3.2, 3.2, Vector2(0.12, 0.10), 50, 6), iron(), Vector3.ZERO)
	_part(wheel, MeshKit.ring(1.6, 1.6, Vector2(0.10, 0.08), 36, 6), iron(), Vector3(0, 0.5, 0))
	for k in 6:
		var a: float = TAU * k / 6.0
		_part(wheel, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 3.2, 0, sin(a) * 3.2), Vector3(cos(a) * 1.6, 0.5, sin(a) * 1.6), Vector3(0, 3.6, 0)]), [0.05, 0.05, 0.04], 5), iron(), Vector3.ZERO)
	for e: Array in [[0.0, 3.0, 3.4], [2.1, 3.0, 3.4], [4.2, 3.0, 3.4]]:
		_hall_lights.append(_light(SLEEP + Vector3(cos(float(e[0])) * 6.5, 6.4, sin(float(e[0])) * 6.5), Color(1.0, 0.80, 0.48), 3.0, 15.0))
	_light(SLEEP + Vector3(0, 9.6, 0), Color(0.40, 0.50, 1.0), 2.6, 18.0)
	# whoever will get up for her, on three shelves; and two gratings
	lay_out("sleep_big", FoeDoorman.new(), SLEEP + Vector3(-11.0, 0.05, 4.4), 1.4)
	lay_out("sleep_child", UnderStairFolk.new("child"), SLEEP + Vector3(11.2, 0.05, 3.8), -1.4)
	lay_out("sleep_man", UnderStairFolk.new("ferryman"), SLEEP + Vector3(3.6, 0.05, -11.4), 0.0)
	draught(SLEEP + Vector3(-11.4, 0, -2.6))
	draught(SLEEP + Vector3(11.4, 0, -2.6))
	draught(SLEEP + Vector3(4.0, 0, 11.2))
	fight_pots("boss", [SLEEP + Vector3(-3.3, 0, 12.6), SLEEP + Vector3(-4.1, 0, 13.1), SLEEP + Vector3(-3.3, 0, -12.6), SLEEP + Vector3(-4.1, 0, -13.1), SLEEP + Vector3(3.2, 0, -13.3)], func() -> int: return 2 if _boss_beaten() else boss_state)
	if not _boss_beaten():
		chandler = UnderStairChandler.new()
		chandler.arena = SLEEP
		chandler.position = SLEEP + Vector3(0, 0.05, -7.0)
		for k in 4:
			var a: float = PI * 0.25 + k * PI * 0.5
			var l := lamp(SLEEP + Vector3(cos(a) * 8.8, 0, sin(a) * 8.8), "stand", Color(1.0, 0.74, 0.36), 3.4, 9.0)
			l.scale = Vector3.ONE * 1.35
			l.remove_from_group("flare_target")
			l.set_lit(false, true)
			chandler.stands.append(l)
			var s := Lean.new()
			s.lamp = l
			l.add_child(s)
		add_child(chandler)
		chandler.stage_changed.connect(_on_stage)
		chandler.slept.connect(_on_slept)


## What somebody ash-grey and willing sees when one of the tall lamps is lit: a thing to be leaned on.
class Lean extends Node3D:
	var lamp: UnderStairKit.Lamp
	var hits := 0

	func _process(_delta: float) -> void:
		if lamp.lit != is_in_group("enemy"):
			if lamp.lit:
				hits = 0
				add_to_group("enemy")
			else:
				remove_from_group("enemy")

	func take_hit(from: Node3D, _dmg: int) -> void:
		if from is Raised and lamp.lit:
			hits += 3 if UnderStairKit.heavy(from as Raised) else 1
			if hits >= 3:
				lamp.set_lit(false)


func _lights_down(at_once: bool) -> void:
	for l in _hall_lights:
		if at_once:
			l.light_energy = 0.25
			l.light_color = Color(0.5, 0.6, 1.0)
		else:
			create_tween().tween_property(l, "light_energy", 0.25, 2.5)
	for w: String in LOOK:
		bark(w).set_shader_parameter("alight", 0.0)


func _tick_sleep(ember: EmberPlayer) -> void:
	if chandler == null or not is_instance_valid(chandler) or boss_state == 2:
		return
	var inside: bool = here == "sleep" and flat_dist(ember.global_position, SLEEP) < 13.6
	if boss_state == 0 and inside and lamps_out() == 4 and GameState.message_text == "":
		boss_state = 1
		_move_door(_boss_in, false)
		var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
		if egg != null:
			egg.take_back()
		chandler.wake()
		tell("A hall of beds, all turned down, and nobody in them.\n\nSomebody is going along the rows with a pole. There is a good deal more candle to him than there is man.\n---\n\"YOU CAN'T PUT THEM OUT,\" he says, not turning round. \"SHE SAID. TILL SHE COMES BACK.\"\n---\nWICK, THE CHANDLER\nwho has not sat down since")
	elif boss_state == 1 and not inside and flat_dist(ember.global_position, SLEEP) > 16.0 and not ember.hatching:
		_boss_over()


func _boss_over() -> void:
	boss_state = 0
	chandler.reset()
	_told_pinch = false
	_told_alone = false
	bark("sleep").set_shader_parameter("alight", 1.0)
	for l in _hall_lights:
		l.light_energy = 2.3
	_move_door(_boss_in, true)


func _on_stage(n: int) -> void:
	if n == 2:
		tell("He straightens up, slowly, and reaches out with the pole; and the four tall lamps take light, and so does he.\n---\nFlick: \"It's the LAMPS! He can't go out while they're lit!\"")
	else:
		bark("sleep").set_shader_parameter("alight", 0.10)
		for l in _hall_lights:
			create_tween().tween_property(l, "light_energy", 0.45, 1.2)
		tell("All round the hall the niches go dark. He has one candle left. It is a red one, and very small, and he has both hands round it.\n---\n\"THIS IS THE FIRST ONE,\" says Wick. \"SHE GAVE ME THIS ONE.\"")


func _on_breath(_at: Vector3) -> void:
	if boss_state != 1 or chandler.stage != 3:
		return
	var ember: EmberPlayer = player()
	if flat_dist(ember.global_position, chandler.global_position) > 4.4:
		return
	ember.breath_left = 0.0
	_puff(ember)
	if chandler.breathed_on(ally()):
		_lights_down(false)
		tell("%s puts a grey hand on his sleeve.\n\n\"It's all right, Wick,\" says somebody who has been dead nine hundred years. \"You can stop now. We're all going to bed.\"\n---\nYou lean over and blow out the candle." % ("Somebody very small" if ally()._tall < 1.3 else "Somebody"))
	elif not _told_alone:
		_told_alone = true
		tell("The little flame lies right over, and he curls his hand round it, and it stands up again.\n\n\"NOT TILL SHE COMES,\" says Wick. \"NOT TILL THEY'RE ALL IN BED.\"\n---\nFlick: \"He won't stop for US. ...He might for one of THEM.\"")


func _on_slept() -> void:
	boss_state = 2
	_move_door(_boss_in, true)
	_move_door(_boss_out, true)
	if ally() != null:
		ally().let_go()
	if not GameState.flag("understair_boss"):
		GameState.flags["understair_boss"] = true
		GameState.max_hearts += 1
	GameState.heal_full()
	GameState.set_objective("Follow the cold air north")
	tell("All down the length of the hall there is the sound of people breathing out.\n---\nThe chandler has gone to sleep sitting up. Somebody has put a blanket on him. You did not see who.\n\nIn the dish, the end of the red candle is still warm.\n\nYou gained a HEART.\n---\nFlick, in the smallest voice he has: \"Did she forget, do you think? Or did it just take her this long?\"")
	save_progress()


# ====================================================================== the root room

func _build_root() -> void:
	var r: Room = enter("root")
	r.back = Vector3(0, LOW + 0.3, -101.0)
	mural(Vector3(4.6, LOW + 2.2, r.wall_at("n", 4.6) + 0.9), -0.45, MURAL, Color(0.24, 0.26, 0.48), true)
	# the map in the floor
	var c := Vector3(0, LOW, -107.4)
	_part(_root, MeshKit.column([[0.0, 3.7, 3.7], [0.06, 3.6, 3.6], [0.065, 0.01, 0.01]], 48), soft(Color(0.56, 0.54, 0.46)), c)
	_part(_root, MeshKit.ring(3.65, 3.65, Vector2(0.14, 0.07), 60, 6), brass(), c + Vector3(0, 0.05, 0))
	var g := RandomNumberGenerator.new()
	g.seed = 12
	# [angle, how far out, what]
	for e: Array in [[0.35, 2.9, "city"], [1.5, 2.3, "lake"], [-1.0, 2.7, "mountain"], [2.6, 2.6, "wood"], [-2.2, 2.6, "moor"], [-0.3, 2.0, "canyon"]]:
		var at: Vector3 = c + Vector3(cos(float(e[0])) * float(e[1]), 0.06, sin(float(e[0])) * float(e[1]))
		match str(e[2]):
			"city":
				_part(_root, MeshKit.ring(0.36, 0.36, Vector2(0.05, 0.10), 24, 5), stone("bone"), at + Vector3(0, 0.04, 0))
				for k in 5:
					_part(_root, MeshKit.round_box(Vector3(0.10, 0.14 + 0.05 * k, 0.10), 0.01), soft(Color(0.74, 0.36, 0.24)), at + Vector3(0.17 * cos(k * 1.3), 0.08, 0.17 * sin(k * 1.3)))
			"lake":
				_part(_root, _ball, soft(Color(0.24, 0.48, 0.66)), at, Vector3(0.52, 0.03, 0.38))
			"mountain":
				_part(_root, MeshKit.column([[0.0, 0.42, 0.40], [0.3, 0.22, 0.20], [0.52, 0.06, 0.06]], 9), soft(Color(0.40, 0.30, 0.30)), at)
				_part(_root, _ball, glow_mat("pyre", Color(1.0, 0.4, 0.1), 1.2), at + Vector3(0, 0.52, 0), Vector3.ONE * 0.05)
			"wood":
				for k in 9:
					_part(_root, MeshKit.column([[0.0, 0.02, 0.02], [0.08, 0.09, 0.09], [0.26, 0.01, 0.01]], 7), soft(Color(0.28, 0.44, 0.26)), at + Vector3(g.randf_range(-0.36, 0.36), 0, g.randf_range(-0.30, 0.30)))
			"moor":
				_part(_root, MeshKit.round_box(Vector3(0.36, 0.26, 0.30), 0.02, 0.03), stone("works"), at + Vector3(0, 0.13, 0))
			"canyon":
				for sx: float in [-1.0, 1.0]:
					_part(_root, MeshKit.tube(PackedVector3Array([at + Vector3(sx * 0.10, 0.06, -0.36), at + Vector3(sx * 0.16, 0.09, 0.0), at + Vector3(sx * 0.08, 0.05, 0.36)]), [0.05, 0.10, 0.05], 7), soft(Color(0.76, 0.44, 0.28)), Vector3.ZERO)
		# a root from every one of them, to the middle
		var mid: Vector3 = c + Vector3(0, 0.08, 0)
		var side: Vector3 = (at - mid).cross(Vector3.UP).normalized() * 0.4
		_part(_root, MeshKit.tube(MeshKit.bezier(at + Vector3(0, 0.02, 0), at.lerp(mid, 0.3) + side, at.lerp(mid, 0.7) - side, mid, 10), MeshKit.taper(11, Vector2(0.03, 0.02), Vector2(0.09, 0.05), 0.9, 0.12), 6, Vector3.UP), soft(Color(0.40, 0.26, 0.14)), Vector3.ZERO)
	_part(_root, MeshKit.tube(PackedVector3Array([c + Vector3(0, 0.0, 0), c + Vector3(0.04, 0.4, 0), c + Vector3(0, 0.8, 0.02)]), [0.17, 0.10, 0.07], 9), soft(Color(0.40, 0.26, 0.14)), Vector3.ZERO)
	for k in 7:
		var a: float = k * 0.9
		_part(_root, MeshKit.blob(k, 0.25, 1.4), brass(), c + Vector3(cos(a) * 0.30 * (0.4 if k == 6 else 1.0), 0.86 + 0.10 * (k % 3) + (0.16 if k == 6 else 0.0), sin(a) * 0.30 * (0.4 if k == 6 else 1.0)), Vector3(0.27, 0.20, 0.27))
	map_it = Interactable.new("Look at the map", 2.0, func() -> void: tell(T_MAP))
	map_it.position = c + Vector3(0, 0.9, 3.4)
	_root.add_child(map_it)
	# the real thing, coming through the roof and going west
	root(MeshKit.bezier(Vector3(7.8, LOW + 6.2, -109), Vector3(3.0, LOW + 7.6, -112), Vector3(-4.0, LOW + 5.0, -112.6), Vector3(-9.2, LOW + 2.4, -109.0), 14), 0.45, 0.95, "root")
	root(MeshKit.bezier(Vector3(5.0, LOW + 7.0, -103), Vector3(0.0, LOW + 7.6, -102), Vector3(-6.0, LOW + 5.4, -103), Vector3(-9.0, LOW + 2.6, -106.0), 14), 0.26, 0.60, "root")
	root(MeshKit.bezier(Vector3(-9.0, LOW + 2.2, -108.0), Vector3(-7.4, LOW + 0.8, -108.6), Vector3(-6.4, LOW + 0.2, -110.0), Vector3(-4.6, LOW - 0.15, -111.4), 9), 0.40, 0.10, "root", true)
	roots_in(r, 7, 1.8, 61)
	# and somebody's feet
	var rime := soft(Color(0.70, 0.80, 0.92), 0.25)
	for k in 11:
		var at := Vector3(6.4 - k * 1.22, LOW + (0.075 if absf(6.4 - k * 1.22) < 3.4 else 0.015), -106.0 - 0.18 * k + (0.24 if k % 2 == 0 else -0.24))
		_part(_root, _ball, rime, at, Vector3(0.20, 0.008, 0.055))
		_part(_root, _ball, rime, at + Vector3(0.28, 0, 0), Vector3(0.07, 0.008, 0.045))
	prints_it = Interactable.new("Look at the footprints", 1.8, func() -> void: tell(T_PRINTS))
	prints_it.position = Vector3(-6.2, LOW + 0.9, -106.4)
	_root.add_child(prints_it)
	# the way out: a stair that nobody has used, up to a cellar door in the city
	for k in 8:
		_part(_root, MeshKit.round_box(Vector3(2.0, 0.34, 0.6), 0.05, 0.04, k), stone("root"), Vector3(5.4 + k * 0.42, LOW + 0.05 + k * 0.30, -103.2 + k * 0.10)).rotation.y = PI * 0.5 - 0.24
	lit_arch(Transform3D(Basis(Vector3.UP, -PI * 0.5 - 0.2), Vector3(8.0, LOW + 2.1, -102.9)), 1.7, 2.3, Color(1.0, 0.86, 0.62), "root")
	beam(Vector3(7.9, LOW + 3.4, -102.9), Vector3(2.0, LOW + 0.1, -104.6), 0.7, 1.4, Color(1.0, 0.86, 0.62), 0.18)
	Medal.altar(self, _root, "understair", Vector3(-0.4, LOW, -112.0), 0.0, stone("root"), brass())
	exit_it = Interactable.new("Go up into the evening", 2.4, func() -> void:
		GameState.flags["understair_done"] = true
		GameState.save_game()
		get_tree().call_group("main", "goto", "town"))
	exit_it.position = Vector3(5.2, LOW + 1.0, -103.4)
	_root.add_child(exit_it)
	var blow := FoeKit.motes(Color(0.80, 0.92, 1.0, 0.5), 30, 2.6, 0.05, 2.6)
	blow.position = Vector3(-7.4, LOW + 2.0, -107)
	blow.direction = Vector3(1, 0, 0)
	blow.spread = 20.0
	blow.gravity = Vector3.ZERO
	blow.ready.connect(func() -> void: blow.emitting = true)
	_root.add_child(blow)
	_light(Vector3(0, LOW + 5.0, -106), Color(0.74, 0.88, 1.0), 2.4, 12.0)
	_light(Vector3(5.6, LOW + 3.0, -103.6), Color(1.0, 0.84, 0.60), 2.2, 8.0)
	_light(Vector3(0, LOW + 1.8, -107.2), Color(1.0, 0.82, 0.50), 1.4, 5.0)
	_say("root", "The air is cold, and it is coming from the west, along the roots. It smells of home.")


# ====================================================================== every frame

func _process(delta: float) -> void:
	super(delta)
	var ember: EmberPlayer = player()
	if ember == null:
		return
	_tick_kit(ember)
	_tick_garden(ember, delta)
	_tick_lantern(delta)
	_tick_procession()
	_tick_three(delta)
	_tick_bearers(ember)
	_tick_cradle(ember)
	_tick_narrow(ember)
	_tick_wet(ember)
	_tick_sleep(ember)


func _physics_process(delta: float) -> void:
	var ember: EmberPlayer = player()
	if ember == null:
		return
	_tick_breath(ember)
	_tick_raised(ember, delta)
	_tick_shell(ember)
	_tick_rings(ember, delta)
	_tick_pans(delta)
	_tick_ferry(ember, delta)
	_tick_dip(ember, delta)
