class_name BurntKeep
extends BurntKeepHalls
## The Burnt Keep, on Keepmoor - the fifth dungeon. Four levels, thirty-one rooms.
##
##   ROOFS (y 18)     the Leads, the Battlements, the Belfry, the Clock Room, the Beacon
##   UPPER (y 9)      the Wall-walk, the Armoury, the Captain's Room, the Chapel, the Bell Stair, the Portrait
##                    Gallery, the Minstrels' Gallery
##   GROUND (y 0)     the Gatehouse, the Inner Ward (hub), the Guardroom, the Kitchen, the Bakehouse, the Red Hall,
##                    the Gate Court (boss), the Gate (mural, way out)
##   CELLARS (y -11)   the Undercroft, the Gaol, the Drill Cellar (mid-boss), the Strongroom (REKINDLE), the Powder
##                    Store, the Cold Cell, *the Barrel Run, *the Root Cellar, *the Dig, *the Cinder Pit
##   ALL FOUR         *the Weight Shaft, under the clock
##
## (* in burntkeep_halls.gd.) The way through, with the rooms between a key (k) and its lock (l):
##   guardroom k1 | kitchen, undercroft | l_kitchen (in the cellar's east door): barrel run, root cellar, gaol k2 |
##   the dig, cinder pit | l_drill: Quartermaster, REKINDLE, powder store, cold cell k3 | ward stair, armoury, chapel |
##   l_gallery: portraits, minstrels k4 | bell stair, belfry | l_bell (belfry to leads): leads, the Round k5 | weight
##   shaft | l_clock: clock, belfry (HOUR) | the great door
## The leads' lock takes no key but the minstrels' (it says so), so none can be spent where it shuts another in.
##
## The great door in the ward opens for nobody but the relief, who must have the garrison's arms, the hour and the
## word. Each is a wing:
##   ARMS  the chapel window shows them, whole, from the back; the herald's frame in the armoury sets them. Both are
##         broken, and she can hold only one.
##   HOUR  two watches after the gates were shut. The clock says when that was; the rota and the rule are both on the
##         wall by the bell. The clock and the bell are both broken.
##   WORD  left under the arm of the one chair that was never sat in, of seven. Three rooms know who sat where.
## Other riddles: what the fire drew round (soot shadows), the plate and the bars, the screen and the hole in the
## wall, two sentries, the chimney (mended above, it goes somewhere else from below), and the Round.
##
## One file to a level: burntkeep_kit <- _cellars <- _ward <- _upper <- _towers <- _halls <- this (the plan, the court, the frame).

const COURT := Vector3(0, 0, -65)
const MURAL := "This painting shows forty-one soldiers walking home across the moor in the morning.\n\nBehind them, a red-haired girl in armor that is too big for her holds a gate shut with both hands. She is looking at something on the other side.\n---\nThere is a hand print in the corner of the painting. It is grey, and much too long."

var boss: BurntKeepCaptain
var boss_state := 0                 # 0 waiting, 1 fighting, 2 kneeling, 3 relieved
var b_arch: Broken
var relieve_it: Interactable
var exit_it: Interactable
var hands_it: Interactable
var _boss_in: StaticBody3D
var _boss_out: StaticBody3D


func _init() -> void:
	dungeon_id = "keep"
	boss_flag = "keep_boss"
	setup(1313, Color(0.42, 0.38, 0.36), Color(0.24, 0.21, 0.21), Color(0.46, 0.40, 0.37))
	set_meta("music", "forge")
	kill_y = -26.0
	checkpoint = Vector3(0, 0.3, -2.5)
	key_source("k5")
	_plan()
	_grow()
	_make_sky()
	_build_cellars()
	_build_ward()
	_build_upper()
	_build_towers()
	_build_halls()
	_build_court()
	_build_gate()
	_root = self


func _plan() -> void:
	# ---- ground
	_chamber("gatehouse", "Gatehouse", "gate", Vector3(0, 0, -5.5), 7.6, 6.5, 7.0, {"p": 4.6})
	_chamber("ward", "Inner Ward", "ward", Vector3(0, 0, -30), 13, 13, 9, {"tube": true, "sides": 12, "sd": 2.0, "piers": 0, "sky": true})
	_chamber("guard", "Guardroom", "guard", Vector3(-30.5, 0, -30), 12.5, 12.0, 7.9, {"shoulder": 0.72, "piers": 10, "bare": Rect2(-36.5, -21.5, 12.0, 8.0)})
	_chamber("kitchen", "Kitchen", "kitchen", Vector3(31, 0, -30), 13.5, 12.5, 7.9, {"sd": 5.0, "piers": 11, "shoulder": 0.72})
	_chamber("bake", "Bakehouse", "kitchen", Vector3(31, 0, -53.5), 9, 8, 7.2, {"p": 2.6, "piers": 6})
	_chamber("hall", "Red Hall", "hall", Vector3(-36, 0, -58.5), 15, 14, 9, {"tube": true, "p": 5.0, "sd": 3.0, "sky": true, "piers": 0})
	_chamber("court", "Gate Court", "gate", COURT, 18.5, 18.5, 9.5, {"crown": true, "sides": 14, "piers": 13, "low": 1.6})
	_chamber("gate", "The Gate", "gate", Vector3(0, 0, -94), 8, 7.5, 7.4, {"p": 3.0})
	# ---- cellars
	_chamber("under", "Undercroft", "cellar", Vector3(31, LOW, -30), 13.5, 12.5, 11, {"tube": true, "sd": 5.0, "low": 1.6, "piers": 12})
	_chamber("gaol", "Gaol", "cellar", Vector3(31, LOW, -60.5), 12.5, 15.0, 8.8, {"p": 5.0, "piers": 9})
	_chamber("drill", "Drill Cellar", "cellar", Vector3(0, LOW, -57), 15.5, 15.0, 9.9, {"shoulder": 0.66, "sides": 10, "piers": 12})
	_chamber("strong", "Strongroom", "cellar", Vector3(0, LOW, -30), 11.5, 8, 10, {"tube": true, "low": 1.6})
	_chamber("powder", "Powder Store", "cellar", Vector3(-31, LOW, -60), 12.5, 12.5, 8.8, {"p": 4.6, "piers": 10})
	_chamber("deep", "Cold Cell", "cold", Vector3(-31, LOW, -32.5), 11.5, 11.5, 9.4, {"p": 2.2, "piers": 10})
	# ---- upper
	_chamber("wallwalk", "Wall-walk", "ward", Vector3(0, UP, -30), 13, 13, 9, {"tube": true, "sides": 12, "sd": 2.0, "piers": 0, "sky": true})
	_chamber("armoury", "Armoury", "armoury", Vector3(31, UP, -30), 13.5, 12.5, 7.9, {"piers": 11, "shoulder": 0.72})
	_chamber("solar", "Captain's Room", "solar", Vector3(31, UP, -52.5), 8.5, 7.5, 7.4, {"p": 3.2, "piers": 6})
	_chamber("chapel", "Chapel", "chapel", Vector3(0, UP, -2), 11.5, 11.5, 7.9, {"shoulder": 0.74, "p": 3.4, "piers": 12})
	_chamber("bellstair", "Bell Stair", "tower", STAIR_C, 6.5, 6.5, 9, {"tube": true, "sides": 8, "sd": 1.0, "piers": 0})
	_chamber("gallery", "Portrait Gallery", "gallery", Vector3(-31.5, UP, -30), 14.0, 10.5, 7.9, {"shoulder": 0.72, "p": 5.0, "piers": 10})
	_chamber("hallup", "Minstrels' Gallery", "hall", Vector3(-36, UP, -58.5), 15, 14, 7.5, {"crown": true, "p": 5.0, "sd": 3.0, "floored": false, "piers": 10, "low": 0.5})
	# ---- roofs
	_chamber("batt", "Battlements", "tower", Vector3(0, TOP, -30), 17.4, 17.4, 14, {"walled": false, "floored": false, "low": 1.6, "sd": 2.0, "sides": 48, "sky": true})
	_chamber("leads", "The Leads", "tower", Vector3(0, TOP, -2.9), 11.2, 12.3, 14, {"walled": false, "floored": false, "low": 1.6, "p": 8.0, "sky": true})
	_chamber("belfry", "Belfry", "tower", BELFRY, 6.5, 6.5, 8.4, {"floored": false, "sides": 8, "sd": 1.0, "hull": true, "piers": 0, "low": 0.4})
	_chamber("clock", "Clock Room", "tower", Vector3(-30.5, TOP, -30), 11.0, 11.0, 9.4, {"hull": true, "sides": 10})
	_chamber("beacon", "Beacon", "tower", Vector3(34, TOP, -30), 10.5, 10.0, 9.0, {"hull": true, "sides": 10})

	_way("gatehouse", "n", "ward", 0.0)
	_way("ward", "w", "guard", -30.0)
	_way("ward", "e", "kitchen", -30.0)
	_way("ward", "n", "court", 0.0)
	_way("kitchen", "n", "bake", 31.0)
	_way("guard", "n", "hall", -32.0)
	_way("court", "n", "gate", 0.0)
	_way("gaol", "w", "drill", -51.5)
	_way("drill", "s", "strong", 0.0)
	_way("drill", "w", "powder", -57.0)
	_way("powder", "s", "deep", LANE)
	_way("deep", "e", "strong", -31.0)
	_way("wallwalk", "e", "armoury", -30.0)
	_way("wallwalk", "s", "chapel", 0.0)
	_way("wallwalk", "w", "gallery", -30.0)
	_way("wallwalk", "n", "", 4.5)
	_way("armoury", "n", "solar", 31.0)
	_way("chapel", "w", "bellstair", -5.0)
	_way("gallery", "n", "hallup", -32.0)
	_way("belfry", "e", "leads", -5.0)
	_way("batt", "w", "clock", -30.0)
	_way("batt", "e", "beacon", -30.0)
	_plan_halls()
	for e: Array in [["ward", "wallwalk"], ["wallwalk", "batt"], ["ward", "batt"], ["hall", "hallup"], ["bellstair", "belfry"], ["leads", "batt"], ["under", "kitchen"], ["strong", "ward"], ["wallwalk", "court"], ["kitchen", "armoury"], ["armoury", "beacon"]]:
		join(e[0], e[1])
	# what is cut out of the floors
	var c := Vector2(0, -30)
	_cut("ward", rect_poly(-0.6, 3.8, VAULT_B.z - 1.35, VAULT_B.z + 1.35), false)
	_cut("kitchen", rect_poly(34.3, 39.3, TRAP_B.z - 1.25, TRAP_B.z + 1.25), false)
	_cut("kitchen", disc_poly(DUMB, 0.62, 18), false)
	_cut("wallwalk", disc_poly(c, 9.5, 48), false)
	_cut("wallwalk", sector(c, 8.0, 15.0, 108.0, 168.0, 0.1), false)
	_cut("wallwalk", sector(c, 8.0, 15.0, 225.0, 285.0, 0.1), false)
	_cut("armoury", disc_poly(HEARTH, 1.1, 20), false)
	_cut("beacon", disc_poly(HEARTH, 1.1, 20), false)


## What Flick says when Ember asks: the next thing there is to do, going by what has been done.
static func hint() -> String:
	var rec: Variant = GameState.flags.get("dng_keep")
	var d: Dictionary = rec if rec is Dictionary else {}
	if GameState.flag("keep_boss"):
		return "Flick: \"We did it. I hope he's getting some sleep now.\""
	for step: Array in [
		["k1", "Did you see that wall in the guardroom? The fire left shadows on it."],
		["l_kitchen", "That dumb waiter in the kitchen is tiny! I'd fit in it, but you wouldn't."],
		["k2", "Can you hear those barrels? They just keep rolling and rolling."],
		["l_drill", "The prisoners dug a whole tunnel! I wonder where they wanted to go."],
		["quarter", "He's got so much armor! How much of it can he throw?"],
		["vault", "Everything in here is broken. Even the stairs."],
		["k3", "That room with the fire in it was so hot! There used to be a wall there."],
		["l_gallery", "There's a bridge up there on the west side, but the middle of it is gone."],
		["k4", "That must have been a really pretty chandelier, before it fell down."],
		["l_bell", "Those stairs behind the chapel are broken in two places. I counted."],
		["k5", "Someone is walking round and round up there. He never looks where he's going."],
		["l_clock", "There's something heavy behind the guardroom. It goes up and down, up and down."],
	]:
		if not bool(d.get(step[0], false)):
			return "Flick: \"%s\"" % step[1]
	for e: Array in [["arms", "I keep thinking about that colored window in the chapel."], ["hour", "That old clock stopped a long time ago. I wonder what time it was."], ["word", "There are seven chairs in the red hall. Somebody never came to dinner."]]:
		if not bool(d.get(e[0], false)):
			return "Flick: \"%s\"" % e[1]
	return "Flick: \"We have the arms, the hour and the word. I think he's waiting for us.\""


func _ready() -> void:
	super()
	_live = true
	if tokens() < 3:
		GameState.set_objective("Find out who is still keeping the gate")
	if not done("wicket"):
		tell("Behind you, the gate melts again.\n---\nFlick: \"Don't worry, there's always another way out. But why is it so warm in here?\"")


func spawn_for(_prev: String) -> Array:
	return [Vector3(0, 0.1, -2.2), PI]


## Kept: everything opened, lit, set or worked out, and the things with gold in their cracks. Not kept: what she was
## holding whole, how the quarters stood, what was on which plinth, ordinary packs.
func _restore() -> void:
	_restore_cellars()
	_restore_ward()
	_restore_upper()
	_restore_towers()
	_restore_halls()


func respawn_point() -> Array:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg != null and boss_state == 1:
		egg.take_back()
	riding = false
	refill_fights()
	return [checkpoint, PI]


func debug_complete() -> void:
	GameState.give_item("rekindle")
	if not GameState.flag("keep_boss"):
		GameState.flags["keep_boss"] = true
		GameState.max_hearts += 1
	GameState.flags["keep_done"] = true
	GameState.heal_full()
	GameState.set_objective("Go back out to Keepmoor")
	GameState.changed.emit()


# ====================================================================== the gate court

func _build_court() -> void:
	var r: Room = enter("court")
	r.back = Vector3(0, 0.3, -39.6)           # (a fight lost begins again outside the great door)
	_boss_in = way_door("ward", "court", false, 0.9)
	_boss_out = way_door("court", "gate", not _boss_beaten(), 0.5)
	# the beat: a hundred years of the same two lines of footprints, worn into the flags
	for k in 35:
		for back: bool in [false, true]:       # up the beat on one side, and down it on the other
			var z: float = COURT.z - 12.2 + k * 0.72 + (0.3 if back else 0.0)
			boot_print(Vector3((-0.42 if back else 0.42) + (0.17 if k % 2 == 0 else -0.17), 0.018, z), PI if back else 0.0, (k % 2 == 0) != back, 1.35, false, 0.62)
	# the arch
	var piers := StaticBody3D.new()
	piers.position = COURT
	_root.add_child(piers)
	for sx: float in [-1.0, 1.0]:
		_part(piers, MeshKit.round_box(Vector3(1.5, 0.7, 1.7), 0.10, 0.08, 4), stone("gate"), Vector3(sx * 2.75, 0.35, 0))
		_part(piers, MeshKit.round_box(Vector3(1.1, 0.5, 1.2), 0.10, 0.12, 6), stone("gate"), Vector3(sx * 2.8, 0.85, 0.1)).rotation.y = 0.3 * sx
		WorldProps.collider(piers, Vector3(1.4, 1.1, 1.6), Vector3(sx * 2.75, 0.55, 0))
	b_arch = broken("arch", COURT)
	b_arch.centre = Vector3(0, 3.4, 0)
	b_arch.reach = 13.0
	for sx: float in [-1.0, 1.0]:
		for y in 4:
			piece(b_arch, MeshKit.round_box(Vector3(1.25, 0.72, 1.45), 0.09, 0.07, y + 3), stone("gate"), Vector3(sx * 2.75, 1.4 + y * 0.70, 0))
		WorldProps.collider(b_arch.whole, Vector3(1.3, 3.0, 1.5), Vector3(sx * 2.75, 2.5, 0))
	for i in 11:
		var a: float = PI * (i + 0.5) / 11.0
		piece(b_arch, MeshKit.round_box(Vector3(0.86, 1.1, 1.5), 0.08, 0.07, i), stone("gate") if i != 5 else brass(), Vector3(cos(a) * 2.7, 4.0 + sin(a) * 1.9, 0), Vector3(0, 0, a - PI * 0.5))
	WorldProps.collider(b_arch.whole, Vector3(6.0, 1.4, 1.5), Vector3(0, 5.6, 0))
	heap(Vector3(-4.4, 0, 1.4), 1.0, 9, 160, "gate", false, b_arch.ruin)
	heap(Vector3(4.5, 0, -1.2), 1.0, 9, 161, "gate", false, b_arch.ruin)
	b_arch.mended.connect(func(on: bool) -> void:
		if on:
			return
		var ember: EmberPlayer = player()
		if ember != null and absf(ember.global_position.x) < 2.3 and absf(ember.global_position.z - COURT.z) < 0.9 and here == "court":
			ember.hurt(1, ember.global_position + Vector3(0, 0, 1), true)
		if boss != null and is_instance_valid(boss) and boss_state == 1:
			boss.stones())
	# what is left round the edge of a garrison: braziers still lit, colours on their poles
	for a: float in [0.55, 2.6, 3.7, 5.75]:
		brazier(Vector3(cos(a) * 16.0, 0, COURT.z + sin(a) * 16.0), 3.0, 14.0)
	for e: Array in [[0.15, 6.2, ""], [2.98, 6.2, ""], [4.15, 6.0, ""], [5.27, 6.0, ""]]:
		hanging_cloth(r, e[0], e[1], 2.0, 4.0, e[2])
	for e: Array in [[0.95, 41], [2.15, 42]]:
		var p := Vector3(cos(float(e[0])) * 16.9, 0, COURT.z + sin(float(e[0])) * 16.9)
		heap(p, 1.5, 14, e[1], "gate", true)
		timber(p + Vector3(0.6, 0, -0.5), p + Vector3(-0.2, 3.6, 0.8), 0.4)
	var stand: Array = []
	for a: float in [0.10, 0.17, 3.02, 3.09, 6.10]:
		stand.append(COURT + Vector3(cos(a) * 16.8, 0, sin(a) * 16.8))
	fight_pots("boss", stand, func() -> int: return 2 if _boss_beaten() else boss_state)
	_light(COURT + Vector3(0, 9.0, 0), Color(1.0, 0.68, 0.50), 4.8, 32.0)
	_court_things(r)
	_light(COURT + Vector3(-10, 5.0, 8), Color(0.70, 0.70, 1.0), 2.0, 18.0)
	ashfall(COURT + Vector3(0, 6, 0), Vector3(16, 5, 16), 190)
	sparks(COURT + Vector3(0, 0.5, 0), Vector3(14, 0.5, 14), 56)
	if not _boss_beaten():
		boss = BurntKeepCaptain.new()
		boss.home = COURT
		boss.arch = b_arch
		boss.position = COURT + Vector3(0, 0, -BurntKeepCaptain.BEAT)
		add_child(boss)
		boss.kneeling.connect(_on_kneel)
		boss.died.connect(_on_relieved)
		relieve_it = Interactable.new("Relieve the watch", 3.2, _relieve)
		relieve_it.enabled = false
		relieve_it.position = Vector3(0, 1.0, 1.4)
		boss.add_child(relieve_it)


## The rest of the court: rings let into the flags that he has worn a path across, the stumps of the arcade that ran
## round it, spears where they were grounded, and what fell in from the walls.
func _court_things(r: Room) -> void:
	inlay(COURT, 5.0, 0.34, "ward")
	inlay(COURT, 5.7, 0.10, "ward")
	inlay(COURT, 13.2, 0.26, "ward")
	for k in 12:
		var a: float = TAU * (k + 0.5) / 12.0
		var o := Vector3(cos(a), 0, sin(a))
		_part(_root, MeshKit.round_box(Vector3(6.6, 0.03, 0.18), 0.01, 0.02, k), paint("inlay_ward", Color.WHITE), COURT + o * 9.4 + Vector3(0, 0.004, 0)).rotation.y = -a
	var g := RandomNumberGenerator.new()
	g.seed = 351
	for a: float in [0.36, 0.80, 1.22, 1.92, 2.36, 2.78, 3.42, 4.02, 5.40, 6.02]:
		var tall: float = [0.7, 2.6, 1.3, 1.0, 2.9, 0.8, 1.6, 3.2, 2.2, 0.9][int(g.randi() % 10)]
		var at: Vector3 = COURT + Vector3(cos(a) * 16.1, 0, sin(a) * 16.1) if absf(a - 0.80) > 0.3 and absf(a - 2.36) > 0.3 else COURT + Vector3(cos(a) * 14.2, 0, sin(a) * 14.2)
		var b := StaticBody3D.new()
		b.position = at
		_root.add_child(b)
		_part(b, MeshKit.column([[0.0, 0.62, 0.62], [0.24, 0.60, 0.60], [0.30, 0.42, 0.42], [tall - 0.12, 0.37, 0.37], [tall, 0.30, 0.30], [tall + 0.10, 0.12, 0.12]], 9), stone("gate"), Vector3.ZERO).rotation.y = a * 5.0
		WorldProps.cyl(b, 0.45, tall)
	for e: Array in [[0.24, 0.1], [2.62, -0.1], [4.42, 0.05]]:
		_rack(r, e[0], g)
	skirts(r, 12, 352)


func _tick_boss(ember: EmberPlayer, delta: float) -> void:
	if boss == null or not is_instance_valid(boss) or boss_state >= 2:
		return
	var p: Vector3 = ember.global_position
	var inside: bool = p.y > -2.0 and flat_dist(p, COURT) < 18.6
	if boss_state == 0 and inside and p.z < -48.4 and GameState.message_text == "":
		boss_state = 1
		_move_door(_boss_in, false)
		var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
		if egg != null:
			egg.take_back()
		boss.wake()
		tell("\"Stop. Who goes there?\"\n\nYou say that you are the relief.\n\n\"Then show me,\" says the armor. \"Make me believe it.\"\n---\nTHE CAPTAIN OF THE GATE\nHe was told to wait, and he is still waiting.")
	elif boss_state == 1 and not inside and not ember.hatching:
		boss_state = 0
		boss.reset()
		_move_door(_boss_in, true)
	elif boss_state == 1:
		nudge(ember, delta, boss.stage, boss.hp, ["Flick: \"He walks under that broken arch every single time.\"", "Flick: \"He only ever looks at YOU.\"", "Flick: \"He thinks nobody can get through those bars.\""][clampi(boss.stage, 1, 3) - 1])


func _on_kneel() -> void:
	boss_state = 2
	relieve_it.enabled = true
	GameState.heal_full()
	tell("He goes down on one knee and stays there.\n---\nFlick: \"Don't hit him anymore. I think he's just waiting for somebody to tell him that he can go.\"")


func _relieve() -> void:
	if boss_state != 2:
		return
	boss_state = 3
	relieve_it.enabled = false
	tell("You tell him that the gate stayed shut, and that you will look after it now. Then you give him the word for the night.\n\nHOME.\n---\nHe lifts his head.\n\n\"You said you would send somebody,\" says the Captain. \"You're late.\"")
	boss.relieve()


func _on_relieved() -> void:
	_move_door(_boss_in, true)
	_move_door(_boss_out, true)
	if not GameState.flag("keep_boss"):
		GameState.flags["keep_boss"] = true
		GameState.max_hearts += 1
	GameState.heal_full()
	GameState.set_objective("Go out by the gate")
	tell("He stands up straight and salutes. Then the armor is empty.\n\nIn his glove there is a glowing coal. He kept it safe for a hundred years. It sinks into your chest.\n\nYou gained a HEART.\n---\nFlick: \"He said that YOU would send somebody. Why did he say that?\"")
	save_progress()


# ====================================================================== the gate

func _build_gate() -> void:
	var r: Room = enter("gate")
	r.back = Vector3(0, 0.3, -89.0)
	mural(Vector3(0, 2.3, r.wall_at("n", 0.0) + 0.75), 0.0, MURAL, Color(0.52, 0.55, 0.62), true)
	# the inside of the gate: the marks of two hands, burnt in, small ones; and of what pushed from the other side
	var t: Transform3D = wall_spot(r, PI + 0.25, 0.42, 0.0)
	var leaf := Node3D.new()
	leaf.transform = t
	_root.add_child(leaf)
	for k in 5:
		_part(leaf, MeshKit.round_box(Vector3(0.62, 3.8, 0.24), 0.06, 0.04, k), oak() if k % 2 == 0 else char_wood(), Vector3(-1.28 + k * 0.64, 1.9, 0))
	for y: float in [0.8, 2.9]:
		_part(leaf, MeshKit.round_box(Vector3(3.3, 0.24, 0.12), 0.04, 0.03), iron(), Vector3(0, y, 0.16))
	for sx: float in [-1.0, 1.0]:
		_part(leaf, _ball, soot_mat(), Vector3(sx * 0.34, 1.35, 0.13), Vector3(0.09, 0.10, 0.02))
		for f in 5:
			var a: float = PI * 0.5 + (f - 2) * 0.32 - sx * 0.12
			_part(leaf, _ball, soot_mat(), Vector3(sx * 0.34 + cos(a) * 0.14, 1.35 + sin(a) * 0.15, 0.13), Vector3(0.022, 0.022, 0.015) + Vector3(absf(cos(a)), absf(sin(a)), 0) * 0.04)
	var hands := Interactable.new("Look at the gate", 2.2, func() -> void: tell("Two small hand prints are burned into the wood of the gate. Someone pushed against it for a long time.\n---\nFlick: \"Please don't put your hands on it.\""))
	hands.position = t * Vector3(0, 1.0, 1.5)
	_root.add_child(hands)
	hands_it = hands
	Medal.altar(self, _root, "keep", Vector3(0, 0, -94.4), 0.0, stone("gate"), brass())
	exit_it = Interactable.new("Lift the bar, and go out onto the moor", 2.4, func() -> void:
		GameState.flags["keep_done"] = true
		get_tree().call_group("main", "goto", "grounds"))
	exit_it.position = Vector3(6.0, 1.0, -94.6)
	_root.add_child(exit_it)
	var gap: Transform3D = wall_spot(r, -0.08, 0.40, 0.0)
	var glow := _part(_root, MeshKit.shield_face(1.0, 1.0, 1.4, 0.02), glow_mat("dawn", Color(1.0, 0.76, 0.52), 1.3), gap * Vector3(0, 1.5, 0))
	glow.basis = gap.basis * Basis(Vector3.BACK, PI)
	var arch_ := PackedVector3Array()
	for k in 15:
		arch_.append(gap * Vector3(ARCH_U[k] * 1.15, 3.0 * (0.62 + 0.38 * pow(1.0 - absf(ARCH_U[k]), 0.62)), 0.05))
	arch_.insert(0, gap * Vector3(-1.15, 0, 0.05))
	arch_.append(gap * Vector3(1.15, 0, 0.05))
	_part(_root, MeshKit.tube(arch_, _same(0.22, arch_.size()), 7), stone("gate"), Vector3.ZERO)
	beam(gap * Vector3(0, 2.0, 0.2), Vector3(0.5, 0.1, -93.4), 0.8, 1.8, Color(1.0, 0.80, 0.58), 0.2)
	_light(gap * Vector3(0, 1.6, 1.8), Color(1.0, 0.80, 0.58), 2.6, 9.0)
	_light(Vector3(0, 4.6, -94), Color(1.0, 0.76, 0.54), 2.4, 10.0)
	dress_room("gate", 5, [Vector3(0, 0, -101.5), t.origin, gap.origin])
	pots([Vector3(-4.8, 0, -89.4), Vector3(-5.6, 0, -90.4), Vector3(4.8, 0, -89.6)])


# ====================================================================== every frame

func _process(delta: float) -> void:
	super(delta)
	var ember: EmberPlayer = player()
	if ember == null:
		return
	_tick_kit(ember)
	_tick_drill(ember)
	_tick_powder(ember)
	_tick_guard(ember)
	_tick_armoury(ember)
	_tick_towers(ember)
	_tick_clock(delta)
	_tick_boss(ember, delta)
	_tick_lost_egg(ember, delta)


func _physics_process(delta: float) -> void:
	var ember: EmberPlayer = player()
	if ember == null:
		return
	_tick_dumb(ember, delta)
	_tick_run(ember, delta)
	_tick_bell(delta)
	_tick_weights(delta)
	_tick_flue(ember, delta)
