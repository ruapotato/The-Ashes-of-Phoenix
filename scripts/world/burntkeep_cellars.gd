class_name BurntKeepCellars
extends BurntKeepKit
## The Burnt Keep, lowest level: the cellars (floor y = -9). Black brick, live cracks, and one cold room.
##
##   down the dumb waiter by egg -> the Undercroft -> the Gaol (ash and egg, key 2) -> the Drill Cellar
##   (the Quartermaster) -> the Strongroom (REKINDLE), and up its mended stair into the ward.
##   West of the Drill Cellar, once she can mend: the Powder Store -> the Cold Cell (key 3) -> back to the Strongroom.

const LOW := -9.0
const DUMB := Vector2(21.4, -35.4)          # where the dumb waiter comes down
const TRAP_A := Vector3(21.5, LOW, -24.4)   # the cellar stair: its foot, and its head in the kitchen
const TRAP_B := Vector3(35.0, 0.0, -24.4)
const VAULT_A := Vector3(-7.5, LOW, -25.5)  # the strongroom stair: its foot, and its head in the ward
const VAULT_B := Vector3(3.5, 0.0, -25.5)
const LANE := -27.0                         # the middle of the burning lane in the powder store
const SCREEN_Z := -60.0

const T_GAOL := "PRISON RULES\n\nA plate in the END cell opens the strong cell.\nThe end cell itself cannot be opened.\n\n(Someone has added in charcoal: But ash can go through the bars.)"
const T_VAULT := "THIS IS NOT OURS. WE WERE ASKED TO LOOK AFTER IT.\nIT MENDS THINGS, BUT ONLY WHILE SHE HOLDS THEM, AND SHE CAN ONLY HOLD ONE AT A TIME.\nTHINGS WITH GOLD IN THE CRACKS STAY MENDED."
const T_COLD := "The bars are as thick as your arm, and something has bent them OUTWARD.\n\nThe ash on the floor is grey and icy cold. Nothing else in the keep is cold.\n---\nThere is a tall shadow on the wall. Every other shadow in this keep belongs to something, but this one does not.\n---\nFlick: \"Can we go now? Please?\""

# undercroft
var door_under: StaticBody3D
var under_it: Interactable
var trap: Node3D
var trap_it: Interactable
# gaol
var gaol_plate: EggPlate
var gaol_door: StaticBody3D
var chest_k2: Chest
var lock_drill: StaticBody3D
# drill cellar
var quarter: BurntKeepQuartermaster
var quarter_state := 0
var drill_in: StaticBody3D
var drill_out: StaticBody3D
var drill_w: StaticBody3D
var b_weight: Broken
# strongroom
var chest_rekindle: Chest
var b_vault: Broken
var vault_trap: Node3D
var door_deep: StaticBody3D
# powder store
var b_screen: Broken
var b_plug: Broken
var _blaze: Array = []
var _tongues: Array[Node3D] = []
# cold cell
var b_cage: Broken
var chest_k3: Chest
var deep_it: Interactable


func _build_cellars() -> void:
	_undercroft()
	_gaol()
	_drill()
	_strong()
	_powder()
	_cold_cell()


# ====================================================================== the undercroft

func _undercroft() -> void:
	var r: Room = enter("under")
	r.back = Vector3(24.5, LOW + 0.3, -31.0)
	# the kitchen's floor is its roof: big ribs of brick go across under it
	for x: float in [21.0, 28.0, 35.0]:
		var pts := PackedVector3Array()
		for k in 9:
			var u: float = -1.0 + 0.25 * k
			if x == 35.0 and u > 0.3:
				continue
			pts.append(Vector3(x, LOW + 7.7 - 1.9 * pow(absf(u), 3.0), -30.0 + u * 8.6))
		_part(_root, MeshKit.tube(pts, _same(0.42, pts.size()), 7, Vector3.RIGHT), stone("cellar"), Vector3.ZERO)
	for q: Vector2 in [Vector2(24.5, -31.0), Vector2(31.5, -31.0)]:
		var b := StaticBody3D.new()
		b.position = Vector3(q.x, LOW, q.y)
		_root.add_child(b)
		_part(b, MeshKit.column([[0.0, 0.95, 0.95], [0.3, 0.72, 0.72], [0.8, 0.55, 0.55], [4.6, 0.50, 0.50], [5.6, 0.68, 0.68], [6.6, 1.15, 1.15], [8.0, 1.9, 1.9]], 9), stone("cellar"), Vector3.ZERO)
		WorldProps.cyl(b, 0.6, 8.0)
	# where the dumb waiter lands
	_part(_root, MeshKit.ring(0.85, 0.85, Vector2(0.10, 0.10), 24, 6), iron(), Vector3(DUMB.x, LOW + 0.05, DUMB.y))
	# the shelf with the wheel on it, and the way up to it
	crate(Vector3(29.6, LOW, -36.3), Vector3(1.8, 1.05, 1.7), 0.1)
	crate(Vector3(32.0, LOW, -36.5), Vector3(1.7, 2.1, 1.7), -0.06)
	crate(Vector3(35.4, LOW, -35.6), Vector3(4.4, 3.1, 3.4), 0.0, stone("cellar"))
	barrel(Vector3(34.4, LOW + 3.1, -34.7), 0.9)
	door_under = way_door("under", "run", true, 0.25)
	under_it = lever(Vector3(36.2, LOW + 3.1, -36.2), -PI * 0.5, "Turn the cellar crank", func() -> void:
		if done("under"):
			return
		mark("under")
		_move_door(door_under, true)
		tell("The door in the east wall sinks into the floor. There is a locked door behind it."), 2.0)[0]
	for e: Array in [[20.0, -29.0, 1.0], [20.6, -27.6, 0.8], [30.6, -25.0, 1.0], [37.0, -29.0, 1.1], [36.6, -27.6, 0.9]]:
		barrel(Vector3(e[0], LOW, e[1]), e[2])
	barrel(Vector3(29.0, LOW, -27.8), 1.0, true)
	# the stair up to the kitchen, and the bolts on its trap
	var st := StaticBody3D.new()
	_root.add_child(st)
	steps_straight(st, TRAP_A, TRAP_B, 2.2, stone("cellar"), 0.6)
	for x: float in [25.4, 29.4]:
		var y: float = LOW + (x - TRAP_A.x) * 9.0 / (TRAP_B.x - TRAP_A.x)
		_part(_root, MeshKit.column([[LOW, 0.62, 0.8], [y - 0.4, 0.5, 0.75]], 8), stone("cellar"), Vector3(x, 0, TRAP_A.z))
	trap_it = lever(Vector3(19.6, LOW, -25.8), PI * 0.5, "Draw the bolts of the trap", func() -> void:
		if done("trap"):
			tell("The trapdoor is open now.")
			return
		mark("trap")
		_open_trap(false)
		tell("Flick: \"So this is how other people get down here!\""), 2.0)[0]
	carving(Vector3(24.0, LOW, -33.8), 0.2, "THE CELLAR\n\n40 barrels of ale, 11 barrels of wine.\n\nBe careful of the things in the dark. They cannot see you, but they can hear you.", "Read the cellarer's board")
	_light(Vector3(28, LOW + 4.6, -31.0), Color(1.0, 0.56, 0.28), 2.4, 13.0)
	_light(Vector3(35.0, LOW + 5.2, -34.4), Color(1.0, 0.64, 0.34), 2.0, 7.0)
	dress_room("under", 7, [Vector3(36, 0, -36), Vector3(30, 0, -39), Vector3(28, 0, -21.4), Vector3(21, 0, -36)])
	sparks(Vector3(28, LOW + 1.5, -29), Vector3(8, 1.2, 7))
	_say("under", "Flick: \"We came down here in a dumb waiter! I can't wait to tell everybody at home.\"")
	_pack("under", "under", [["h", Vector3(28.4, LOW + 0.1, -28.6)], ["h", Vector3(33.6, LOW + 0.1, -31.5)]])


## The trapdoors lie flat until they are opened; then they stand on their long edge.
func _hatch(at: Vector3, size: Vector2, hinge: float) -> Node3D:
	var piv := Node3D.new()
	piv.position = at + Vector3(0, 0, hinge * size.y * 0.5)
	_root.add_child(piv)
	var b := StaticBody3D.new()
	b.position = Vector3(0, -0.10, -hinge * size.y * 0.5)
	piv.add_child(b)
	WorldProps.collider(b, Vector3(size.x, 0.26, size.y), Vector3.ZERO)
	var n: int = int(size.y / 0.44)
	for k in n:
		_part(b, MeshKit.round_box(Vector3(size.x, 0.24, size.y / n - 0.03), 0.04, 0.03, k), oak(), Vector3(0, 0, -size.y * 0.5 + size.y * (k + 0.5) / n))
	for sx: float in [-0.36, 0.36]:
		_part(b, MeshKit.round_box(Vector3(0.18, 0.06, size.y * 0.98), 0.02, 0.02), iron(), Vector3(sx * size.x, 0.13, 0))
	piv.set_meta("hinge", hinge)
	return piv


func _lift_hatch(h: Node3D, at_once: bool) -> void:
	var goal: float = float(h.get_meta("hinge")) * deg_to_rad(179.0)        # flat on its back, out of the way
	(h.get_child(0) as StaticBody3D).collision_layer = 0
	if at_once:
		h.rotation.x = goal
	else:
		Sfx.play("stone", -5.0, 0.9)
		create_tween().tween_property(h, "rotation:x", goal, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _open_trap(at_once: bool) -> void:
	_lift_hatch(trap, at_once)


# ====================================================================== the gaol

func _gaol() -> void:
	var r: Room = enter("gaol")
	r.back = Vector3(28, LOW + 0.3, -49.0)
	bars(Vector3(24.8, LOW + 2.4, -56.0), Vector3(12.4, 4.8, 0.12))
	bars(Vector3(24.8, LOW + 2.4, -59.6), Vector3(0.12, 4.8, 7.0))
	# the strong cell, all stone, with a door of plate
	for e: Array in [[Vector3(30.9, 0, -59.6), Vector3(0.7, 5.4, 7.6)], [Vector3(31.7, 0, -56.1), Vector3(1.6, 5.4, 0.7)], [Vector3(36.4, 0, -56.1), Vector3(2.6, 5.4, 0.7)], [Vector3(33.8, 3.0, -56.1), Vector3(2.8, 2.4, 0.7)]]:
		var at: Vector3 = e[0]
		_block(e[1], Vector3(at.x, LOW + at.y + (e[1] as Vector3).y * 0.5, at.z), stone("cellar"))
	gaol_door = StaticBody3D.new()
	gaol_door.position = Vector3(33.8, LOW + 1.5, -56.1)
	gaol_door.set_meta("base_y", LOW - 0.3)
	_root.add_child(gaol_door)
	WorldProps.collider(gaol_door, Vector3(2.7, 3.0, 0.4), Vector3.ZERO)
	_part(gaol_door, MeshKit.round_box(Vector3(2.7, 3.0, 0.3), 0.05, 0.03), iron(), Vector3.ZERO)
	for k in 12:
		_part(gaol_door, _ball, steel(), Vector3(-1.1 + (k % 4) * 0.73, -1.1 + (k / 4) * 1.1, 0.16), Vector3(0.09, 0.09, 0.06))
	bars(Vector3(34.0, LOW + 2.4, -59.4), Vector3(5.8, 4.8, 0.12))
	chest_k2 = key_chest(Vector3(32.4, LOW, -61.2), 0.35, false, "k2")
	gaol_plate = EggPlate.new(0.85)
	dull(gaol_plate)
	gaol_plate.position = Vector3(21.8, LOW, -59.8)
	_root.add_child(gaol_plate)
	gaol_plate.changed.connect(func(down: bool) -> void:
		if down and not done("gaol"):
			mark("gaol")
			_move_door(gaol_door, true)
			tell("The door of the strong cell drops down and stays open."))
	carving(Vector3(24.6, LOW, -53.6), 0.0, T_GAOL)
	# what the cells had in them
	for x: float in [27.8, 21.0]:
		crate(Vector3(x, LOW, -61.9 if x > 24.0 else -62.0), Vector3(2.0, 0.42, 0.9), 0.05, oak())
	soot_shadow(r, atan2(-7.8, -0.4 * 8.0 / 9.5), 1.5, [[MeshKit.column([[-0.7, 0.34, 0.3], [0.1, 0.22, 0.2], [0.35, 0.10, 0.1]], 10), Vector3(0, -0.1, 0), Vector3.ONE], [_ball, Vector3(0, 0.42, 0), Vector3(0.16, 0.18, 0.16)]])
	_light(Vector3(27, LOW + 4.0, -51.5), Color(1.0, 0.56, 0.28), 2.2, 10.0)
	_light(Vector3(22, LOW + 3.0, -60.0), Color(1.0, 0.60, 0.32), 1.6, 6.0)
	_light(Vector3(34, LOW + 3.0, -58.0), Color(1.0, 0.60, 0.32), 1.8, 6.0)
	dress_room("gaol", 7, [Vector3(34, 0, -63), Vector3(36, 0, -63), Vector3(32, 0, -63), Vector3(37, 0, -60), Vector3(28, 0, -63), Vector3(21, 0, -62), Vector3(18.5, 0, -58)])
	_say("gaol", "Flick: \"All of these cells are unlocked. Somebody let the prisoners out before the fire. That was kind.\"")
	_pack("gaol", "gaol", [["g", Vector3(24, LOW + 0.1, -51.5)], ["c", Vector3(31.5, LOW + 0.3, -52.5)], ["c", Vector3(21.5, LOW + 0.3, -53.5)]])


# ====================================================================== the drill cellar: the Quartermaster

func _drill() -> void:
	var r: Room = enter("drill")
	r.back = Vector3(0.4, LOW + 0.3, -73.4)           # (a fight lost begins again outside the north door)
	drill_out = way_door("drill", "strong", true, 0.4)
	drill_w = way_door("drill", "powder", true, 0.4)
	# painted in the floor: the square they were drilled on
	for k in 4:
		var a: float = k * PI * 0.5 + PI * 0.25
		_part(_root, MeshKit.round_box(Vector3(9.4, 0.05, 0.16), 0.02, 0.02), paint("limewash", Color(0.72, 0.68, 0.60), {"outline": 0.0, "grain": 0.5, "grain_scale": 4.0}), Vector3(cos(a + PI * 0.25) * 4.7, LOW + 0.015, -57 + sin(a + PI * 0.25) * 4.7)).rotation.y = -(a + PI * 0.75)
	for a: float in [5.9, 1.05, 3.75, 5.0]:
		_rack(r, a, _rng)
	# the weight that hangs the west door
	var frame := Node3D.new()
	frame.position = Vector3(-9.0, LOW, -51.6)
	_root.add_child(frame)
	for sx: float in [-1.0, 1.0]:
		_part(frame, MeshKit.round_box(Vector3(0.26, 4.2, 0.30), 0.05, 0.04), oak(), Vector3(sx * 0.95, 2.1, 0))
	_part(frame, MeshKit.round_box(Vector3(2.4, 0.34, 0.36), 0.05, 0.04), oak(), Vector3(0, 4.2, 0))
	_part(frame, MeshKit.column([[-0.10, 0.34, 0.34], [-0.05, 0.24, 0.24], [0.05, 0.24, 0.24], [0.10, 0.34, 0.34]], 16), iron(), Vector3(0, 3.8, 0)).rotation.x = PI * 0.5
	_part(frame, MeshKit.tube(PackedVector3Array([Vector3(0.24, 3.8, 0), Vector3(0.24, 2.6, 0)]), [0.035, 0.035], 5), iron(), Vector3.ZERO)
	b_weight = broken("weight", Vector3(-9.0, LOW, -51.6), 0.0)
	b_weight.centre = Vector3(0, 1.6, 0)
	for y in 4:
		for x in 2:
			piece(b_weight, MeshKit.round_box(Vector3(0.62, 0.44, 0.9), 0.05, 0.05, y * 2 + x), stone("gate"), Vector3((x - 0.5) * 0.62 + 0.06 * (y % 2), 0.72 + y * 0.44, 0))
	for sz: float in [-1.0, 1.0]:
		piece(b_weight, MeshKit.round_box(Vector3(0.16, 2.0, 0.07), 0.02, 0.02), iron(), Vector3(0, 1.5, sz * 0.48))
	WorldProps.collider(b_weight.whole, Vector3(1.3, 1.9, 0.95), Vector3(0, 1.4, 0))
	heap(Vector3(0, 0, 0), 0.9, 10, 4, "gate", false, b_weight.ruin)
	b_weight.mended.connect(func(on: bool) -> void:
		_move_door(drill_w, on)
		if on and once("weight"):
			tell("The west gate sinks into the floor. It stays open while the weight is mended.\n---\nFlick: \"Don't mend anything else until we're through, or the gate will close again!\""))
	_light(Vector3(0, LOW + 5.4, -57), Color(1.0, 0.60, 0.32), 3.0, 15.0)
	_light(Vector3(-8, LOW + 3.0, -52), Color(1.0, 0.66, 0.40), 2.0, 8.0)
	dress_room("drill", 6, [Vector3(-9, 0, -49), Vector3(-12, 0, -57)])
	drips(r, 9, 1.8, 51)
	sparks(Vector3(0, LOW + 1.0, -57), Vector3(9, 0.8, 8), 40)
	var stand: Array = []
	for a: float in [0.60, 0.70, 2.42, 2.52]:
		var at: Vector2 = r.edge(a, -1.7)
		stand.append(Vector3(at.x, LOW, at.y))
	fight_pots("quarter", stand, func() -> int: return 2 if done("quarter") else quarter_state)
	_say("drill", "Flick: \"This is a really big room, and it's really quiet. I don't like that.\"", func() -> bool: return done("quarter"))


func _tick_drill(ember: EmberPlayer) -> void:
	if done("quarter"):
		return
	var inside: bool = here == "drill" and ember.global_position.z > -64.8
	if quarter_state == 0 and inside and GameState.message_text == "":
		quarter_state = 1
		_move_door(drill_in, false)
		quarter = BurntKeepQuartermaster.new()
		quarter.arena = Vector3(0, LOW, -57)
		quarter.position = Vector3(-3.0, LOW + 0.05, -58.5)
		add_child(quarter)
		quarter.died.connect(_on_quarter_down)
		tell("There is a pile of clean, shiny armor in the middle of the floor.\n\nIt looks up at you.\n---\nTHE QUARTERMASTER\nHe wants every piece of armor back.\n---\nFlick: \"He's throwing his armor at us! Hold up your shield! He'll run out of pieces soon!\"")
	elif quarter_state == 1 and (here != "drill" or ember.global_position.z < -70.6) and not ember.hatching:
		quarter_state = 0
		if is_instance_valid(quarter):
			quarter.queue_free()
		_move_door(drill_in, true)


func _on_quarter_down() -> void:
	quarter_state = 2
	mark("quarter")
	_move_door(drill_in, true)
	_move_door(drill_out, true)
	_open_gaol_back()
	tell("He calls his armor back to him one more time, but this time nothing comes.\n---\nFlick: \"How did he do that? He fell apart, and then he was whole again!\"")


# ====================================================================== the strongroom

## (the short way back to the gaol: see burntkeep_halls.gd)
func _open_gaol_back() -> void:
	pass


func _strong() -> void:
	var r: Room = enter("strong")
	r.back = Vector3(0, LOW + 0.3, -36.0)
	chest_rekindle = Chest.new("rekindle", "You found REKINDLE!\n\nLook at something broken and press {rekindle}, and it is whole again. Press again to let it go. You can only hold one thing at a time. If you mend a second thing, the first one breaks again.")
	chest_rekindle.position = Vector3(5.4, LOW, -31.4)
	chest_rekindle.rotation.y = -PI * 0.5
	_root.add_child(chest_rekindle)
	carving(Vector3(3.6, LOW, -34.4), 0.5, T_VAULT, "Read the shelf")
	b_vault = broken("vault", Vector3(0, 0, 0), 0.0, true)
	b_vault.centre = (VAULT_A + VAULT_B) * 0.5 + Vector3(0, 0.4, 0)
	b_vault.reach = 9.0
	steps_straight(b_vault.whole, VAULT_A, VAULT_B, 2.3, stone("ward"), 0.55)
	var seam := PackedVector3Array()
	for k in 14:
		seam.append(VAULT_A.lerp(VAULT_B, (k + 0.2) / 16.0) + Vector3(0, 0.40, 0.55 * sin(k * 1.9)))
	gild(b_vault, [seam])
	heap(Vector3(-5.0, LOW, -25.6), 1.6, 16, 60, "ward", false, b_vault.ruin)
	heap(Vector3(0.8, LOW, -25.3), 1.4, 14, 61, "ward", false, b_vault.ruin)
	b_vault.mended.connect(func(on: bool) -> void:
		if on and not done("vault"):
			mark("vault")
			_lift_hatch(vault_trap, false)
			tell("All the stones go back into place, and gold runs into the cracks. These stairs will stay mended. A trapdoor opens at the top.\n---\nFlick: \"That was amazing! Do it again! Do it to everything!\""))
	# shelves cut in the walls, and what the fire left of what was on them
	for a: float in [0.5, 2.7, 3.6, 5.7]:
		var t: Transform3D = wall_spot(r, a, 0.5, 0.0)
		for y: float in [0.8, 1.7, 2.6]:
			var s := _part(_root, MeshKit.round_box(Vector3(2.2, 0.16, 0.6), 0.04, 0.03), stone("cellar"), t * Vector3(0, y, 0))
			s.basis = t.basis
			for k in 3:
				_part(_root, MeshKit.blob(k + int(y * 3.0), 0.2, 1.5, 0.6), brass() if (k + int(a * 3.0)) % 3 == 0 else iron(), t * Vector3(-0.7 + k * 0.7, y + 0.17, 0.02), Vector3(0.17, 0.14, 0.15))
	brazier(Vector3(-4.6, LOW, -34.6))
	# (hearts, always: she has just come from the Quartermaster, and it is a long way to the next)
	for hp: Vector3 in [Vector3(4.6, LOW, -28.6), Vector3(5.3, LOW, -28.2)]:
		_make_pot(hp, _root, true)
	_light(Vector3(4.2, LOW + 3.4, -30.0), Color(1.0, 0.76, 0.46), 2.8, 9.0)
	_light(Vector3(-4, LOW + 3.6, -26), Color(1.0, 0.62, 0.36), 2.0, 9.0)
	for x: float in [-5.5, 0.0, 5.5]:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(x, LOW + 5.6, -37.6), Vector3(x, LOW + 7.2, -34.0), Vector3(x, LOW + 7.5, -30.0), Vector3(x, LOW + 7.2, -26.0), Vector3(x, LOW + 5.6, -22.4)]) if x != 0.0 else PackedVector3Array([Vector3(x, LOW + 5.6, -37.6), Vector3(x, LOW + 7.2, -34.0), Vector3(x, LOW + 7.4, -31.0)]), _same(0.38, 5 if x != 0.0 else 3), 7), stone("cellar"), Vector3.ZERO)
	door_deep = way_door("deep", "strong", true, 0.6)
	dress_room("strong", 4)


# ====================================================================== the powder store

func _powder() -> void:
	var r: Room = enter("powder")
	r.back = Vector3(-15.0, LOW + 0.3, -57.0)
	# the seam in the north wall that has been burning for a hundred years
	var zn: float = r.wall_at("n", LANE)
	for k in 5:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(LANE - 1.6 + k * 0.8, LOW + 0.1, zn + 0.5), Vector3(LANE - 1.3 + k * 0.65 + 0.2 * sin(k * 3.0), LOW + 1.2, zn + 0.55), Vector3(LANE - 0.8 + k * 0.4, LOW + 2.6 + 0.3 * (k % 2), zn + 0.5)]), [0.22, 0.17, 0.02], 6), glow_mat("seam", Color(1.0, 0.42, 0.10), 2.2), Vector3.ZERO)
	for long: bool in [false, true]:
		var fx: CPUParticles3D = FoeKit.motes(Color(1.0, 0.30, 0.05), 150 if long else 60, 13.0, 0.34, 1.05 if long else 0.32)
		fx.position = Vector3(LANE, LOW + 1.1, zn + 0.9)
		fx.direction = Vector3(0, 0.02, 1)
		fx.spread = 4.0
		fx.gravity = Vector3(0, 0.8, 0)
		fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fx.emission_box_extents = Vector3(1.5, 0.8, 0.2)
		fx.initial_velocity_min = 14.0
		fx.initial_velocity_max = 17.0
		fx.damping_min = 0.0
		fx.damping_max = 0.0
		_root.add_child(fx)
		_blaze.append(fx)
		# and the flames themselves, tongue over tongue, as far as they are let
		var tongues := Node3D.new()
		tongues.position = Vector3(LANE, LOW, zn + 0.7)
		_root.add_child(tongues)
		var reach_: float = (-47.6 if long else SCREEN_Z - 0.5) - tongues.position.z
		# sheets of it, crossed through one another, so that from any side it has a body
		for k in 11:
			var sheet := PlaneMesh.new()
			sheet.orientation = PlaneMesh.FACE_Y
			sheet.size = Vector2(reach_, 2.3 if k < 5 else 2.0)
			var hold := Node3D.new()
			tongues.add_child(hold)
			hold.position = Vector3(-1.2 + 0.6 * k, 1.15, reach_ * 0.5) if k < 5 else Vector3(-0.7 + 0.7 * ((k - 5) % 3), 0.55 + 0.5 * int((k - 5) / 3) + 0.25 * ((k - 5) % 3), reach_ * 0.5)
			hold.rotation = Vector3(0, -PI * 0.5, 0)
			var mi := _part(hold, sheet, _blaze_mat(), Vector3.ZERO)
			mi.rotation.x = PI * 0.5 if k < 5 else [0.0, 0.6, -0.6][(k - 5) % 3]
			mi.set_instance_shader_parameter("seed_", k * 1.7)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_tongues.append(tongues)
	_light(Vector3(LANE, LOW + 2.2, zn + 2.4), Color(1.0, 0.48, 0.16), 4.0, 11.0)
	_blaze.append(_light(Vector3(LANE, LOW + 2.0, -52.5), Color(1.0, 0.48, 0.16), 3.0, 9.0))
	# a screen of stone that used to stand in front of it
	b_screen = broken("screen", Vector3(LANE, LOW, SCREEN_Z))
	b_screen.centre = Vector3(0, 1.2, 0)
	for y in 5:
		for x in 6:
			piece(b_screen, MeshKit.round_box(Vector3(1.02, 0.56, 0.62), 0.05, 0.05, y * 6 + x), stone("cellar"), Vector3((x - 2.5) * 1.0 + 0.24 * (y % 2) - 0.12, 0.28 + y * 0.55, 0))
	WorldProps.collider(b_screen.whole, Vector3(6.0, 2.8, 0.7), Vector3(0, 1.4, 0))
	for sx: float in [-1.0, 1.0]:
		heap(Vector3(sx * 2.9, 0, 0.2), 0.7, 8, 70 + int(sx), "cellar", false, b_screen.ruin)
	b_screen.mended.connect(func(on: bool) -> void:
		if on and once("screen"):
			tell("The fire hits the wall behind you and burns all the way up."))
	# and one that would be better left as it is: the hole in it is the way on
	var dp: Vector3 = way_point("powder", "deep", 0.45)
	b_plug = broken("plug", dp)
	b_plug.centre = Vector3(0, 1.4, 0)
	b_plug.reach = 9.0
	for y in 6:
		for x in 4:
			piece(b_plug, MeshKit.round_box(Vector3(1.02, 0.60, 0.7), 0.05, 0.05, y * 4 + x), stone("gate"), Vector3((x - 1.5) * 1.0, 0.30 + y * 0.6, 0))
	WorldProps.collider(b_plug.whole, Vector3(4.0, 3.6, 0.8), Vector3(0, 1.8, 0))
	for e: Array in [[-1.75, 2.5], [1.75, 1.7]]:
		for y in int(float(e[1]) / 0.6):
			_part(b_plug.ruin, MeshKit.round_box(Vector3(0.66 + 0.2 * sin(y * 3.0), 0.58, 0.7), 0.06, 0.06, y), stone("gate"), Vector3(e[0], 0.30 + y * 0.6, 0))
	b_plug.mended.connect(func(on: bool) -> void:
		if on and once("plugged"):
			tell("Flick: \"I think we should leave that one broken, Ember.\""))
	carving(Vector3(-20.4, LOW, -53.4), 0.5, "POWDER STORE\n\nNO FIRE IN HERE, NOT EVEN A SMALL ONE.\nIF SOMETHING BURNS, STAND BEHIND THE SCREEN.")
	for e: Array in [[-20.6, -61.0], [-21.6, -62.0], [-20.2, -62.4], [-33.8, -60.4], [-34.4, -59.0], [-33.0, -53.0]]:
		barrel(Vector3(e[0], LOW, e[1]), 0.85)
	barrel(Vector3(-32.2, LOW, -56.6), 0.9, true)
	dress_room("powder", 6, [Vector3(LANE, 0, zn), Vector3(LANE, 0, -48)])
	_light(Vector3(-20, LOW + 4.0, -57), Color(1.0, 0.58, 0.30), 1.8, 9.0)
	_say("powder", "Flick: \"Has that fire been burning in here for a hundred years?\"")
	_pack("powder", "powder", [["c", Vector3(-20.5, LOW + 0.3, -58.6)], ["u", Vector3(-22.0, LOW + 0.2, -52.6)]])


func _blaze_mat() -> ShaderMaterial:
	return _mat("blaze", func() -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/burntkeep_jet.gdshader")
		return m)


## Whether the fire in the powder store reaches a point.
func in_blaze(p: Vector3) -> bool:
	if absf(p.x - LANE) > 2.1 or p.y > LOW + 2.4 or p.y < LOW - 0.5 or p.z > -46.6 or p.z < -66.5:
		return false
	return not (b_screen.on and p.z > SCREEN_Z)


func _tick_powder(ember: EmberPlayer) -> void:
	if not here in ["powder", "deep", "drill"]:
		return
	var stopped: bool = b_screen.on
	(_blaze[0] as CPUParticles3D).emitting = stopped
	(_blaze[1] as CPUParticles3D).emitting = not stopped
	_tongues[0].visible = stopped
	_tongues[1].visible = not stopped
	(_blaze[2] as OmniLight3D).light_energy = 0.0 if stopped else 3.0
	if GameState.message_text == "" and in_blaze(ember.global_position) and ember._ash <= 0.0 and ember._invuln <= 0.0 and not ember.frozen:
		ember.guarding = false
		ember.hurt(1, ember.global_position + Vector3(1.0 if ember.global_position.x < LANE else -1.0, 0, -0.4))
		if once("blaze"):
			tell("Flick: \"Ow, that's hot! There was a wall here once, to hide behind. Can you mend it?\"")


# ====================================================================== the cold cell

func _cold_cell() -> void:
	var r: Room = enter("deep")
	r.back = Vector3(-27, LOW + 0.3, -37.6)
	var c := Vector3(-28.6, LOW, -30.6)
	# a cage, burst from the inside
	for i in 18:
		var a: float = TAU * i / 18.0
		if absf(angle_difference(a, -0.9)) < 0.55:
			continue
		var o := Vector3(cos(a), 0, sin(a))
		var far: float = 0.7 + 0.8 * absf(sin(i * 2.3))
		_part(_root, MeshKit.tube(MeshKit.bezier(c + o * 2.6, c + o * 2.6 + Vector3(0, 1.4, 0), c + o * (2.7 + far * 0.4) + Vector3(0, 2.4, 0), c + o * (2.8 + far) + Vector3(0, 3.0 + far * 0.6, 0), 7), [0.11, 0.105, 0.10, 0.09, 0.08, 0.07, 0.05, 0.02], 7), iron(), Vector3.ZERO)
	_part(_root, MeshKit.ring(2.6, 2.6, Vector2(0.14, 0.12), 40, 6), iron(), c + Vector3(0, 0.08, 0))
	var cage := StaticBody3D.new()
	_root.add_child(cage)
	for i in 14:
		var a: float = TAU * i / 14.0
		if absf(angle_difference(a, -0.9)) < 0.62:
			continue
		WorldProps.collider(cage, Vector3(0.24, 2.6, 1.0), c + Vector3(cos(a) * 2.6, 1.3, sin(a) * 2.6), Vector3(0, -a, 0))
	b_cage = broken("cage", c)
	b_cage.centre = Vector3(0, 1.8, 0)
	b_cage.reach = 4.6
	b_cage.refuse = "The bars move a little, but then they stop and shake.\n\nThey do not want to close again."
	for i in 18:
		var a: float = TAU * i / 18.0
		piece(b_cage, MeshKit.tube(PackedVector3Array([Vector3(cos(a), 0, sin(a)) * 2.6, Vector3(cos(a), 0.7, sin(a)) * Vector3(2.6, 3.2, 2.6), Vector3(0, 4.2, 0)]), [0.08, 0.08, 0.06], 5), iron(), Vector3.ZERO)
	chest_k3 = key_chest(c + Vector3(-0.3, 0, -0.2), 0.9, false, "k3")
	# the one shadow in the keep that is not the shadow of anything
	var sh := Node3D.new()
	sh.transform = wall_spot(r, PI, 0.30, 0.0)
	_root.add_child(sh)
	_part(sh, MeshKit.column([[0.0, 0.85, 0.5], [1.6, 0.62, 0.4], [2.7, 0.46, 0.3], [3.1, 0.20, 0.2], [3.35, 0.24, 0.2], [3.7, 0.16, 0.15], [3.85, 0.02, 0.02]], 14), soot_mat(), Vector3(0, 0, 0.02), Vector3(1, 1, 0.05))
	for k in 5:
		_part(sh, MeshKit.tube(MeshKit.bezier(Vector3(0.5, 2.3, 0.03), Vector3(1.0, 2.6, 0.03), Vector3(1.4, 2.3, 0.03), Vector3(1.75 + k * 0.08, 2.0 + k * 0.17, 0.03), 7), MeshKit.taper(8, Vector2(0.12, 0.01), Vector2(0.10, 0.01), 0.2), 5, Vector3.UP), soot_mat(), Vector3.ZERO)
	var it := Interactable.new("Look at the cage", 2.3, func() -> void: tell(T_COLD))
	it.position = c + Vector3(1.8, 1.0, -2.6)
	_root.add_child(it)
	deep_it = lever(Vector3(-21.0, LOW, -28.0), -PI * 0.5, "Lift the bar on the door", func() -> void:
		if not done("deep"):
			mark("deep")
			_move_door(door_deep, true)
			tell("You lift the bar, and the door opens. The strongroom is behind it, and the stairs with gold in the cracks.")
		else:
			tell("The door is already open."))[0]
	_light(Vector3(-28, LOW + 4.2, -30), Color(0.60, 0.76, 1.0), 2.6, 11.0)
	_light(Vector3(-33, LOW + 2.2, -31), Color(0.50, 0.66, 0.96), 1.8, 6.0)
	dress_room("deep", 5, [Vector3(-35.5, 0, -31)])
	ashfall(Vector3(-27, LOW + 4.5, -31), Vector3(6.5, 0.4, 6.5), 40)
	drips(r, 8, 1.8, 52)
	_say("deep", "It is so cold in here that you can see your breath.\n---\nFlick does not say anything.")
	_pack("deep", "deep", [["g", Vector3(-23, LOW + 0.1, -27.0)], ["g", Vector3(-24, LOW + 0.1, -36.0)]], func() -> bool: return done("k3"))


func _restore_cellars() -> void:
	if done("under"):
		_set_door(door_under, true)
	if done("trap"):
		_open_trap(true)
	if done("gaol"):
		_set_door(gaol_door, true)
	if done("quarter"):
		quarter_state = 2
		_set_door(drill_out, true)
	if done("vault"):
		b_vault.set_whole(true)
		_lift_hatch(vault_trap, true)
	if done("deep"):
		_set_door(door_deep, true)
