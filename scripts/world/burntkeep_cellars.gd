class_name BurntKeepCellars
extends BurntKeepKit
## The Burnt Keep, lowest level: the cellars (floor y = -11). Black brick, live cracks, and one cold room.
##
##   down the dumb waiter by egg -> the Undercroft -> the Gaol (ash and egg, key 2) -> the Drill Cellar
##   (the Quartermaster) -> the Strongroom (REKINDLE), and up its mended stair into the ward.
##   West of the Drill Cellar, once she can mend: the Powder Store -> the Cold Cell (key 3) -> back to the Strongroom.

const LOW := -11.0
const DUMB := Vector2(21.4, -38.9)          # where the dumb waiter comes down
const TRAP_A := Vector3(25.5, LOW, -20.9)   # the cellar stair: its foot, and its head in the kitchen
const TRAP_B := Vector3(39.0, 0.0, -20.9)
const VAULT_A := Vector3(-9.3, LOW, -25.5)  # the strongroom stair: its foot, and its head in the ward
const VAULT_B := Vector3(3.5, 0.0, -25.5)
const LANE := -31.0                         # the middle of the burning lane in the powder store
const SCREEN_Z := -65.5

const T_GAOL := "THE GAOL"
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
	r.back = Vector3(27.5, LOW + 0.3, -31.0)
	# the kitchen's floor is its roof: big ribs of brick go across under it
	for x: float in [24.0, 31.0, 38.0]:
		var pts := PackedVector3Array()
		for k in 9:
			var u: float = -1.0 + 0.25 * k
			if x == 38.0 and u > 0.3:
				continue
			pts.append(Vector3(x, LOW + 9.7 - 2.2 * pow(absf(u), 3.0), -30.0 + u * 11.9))
		_part(_root, MeshKit.tube(pts, _same(0.42, pts.size()), 7, Vector3.RIGHT), stone("cellar"), Vector3.ZERO)
	for q: Vector2 in [Vector2(24.0, -31.0), Vector2(38.0, -31.0)]:
		var b := StaticBody3D.new()
		b.position = Vector3(q.x, LOW, q.y)
		_root.add_child(b)
		_part(b, MeshKit.column([[0.0, 0.95, 0.95], [0.3, 0.72, 0.72], [0.8, 0.55, 0.55], [6.0, 0.50, 0.50], [7.2, 0.68, 0.68], [8.4, 1.15, 1.15], [10.0, 1.9, 1.9]], 9), stone("cellar"), Vector3.ZERO)
		WorldProps.cyl(b, 0.6, 10.0)
	# where the dumb waiter lands
	_part(_root, MeshKit.ring(0.85, 0.85, Vector2(0.10, 0.10), 24, 6), iron(), Vector3(DUMB.x, LOW + 0.05, DUMB.y))
	# the shelf with the wheel on it, and the way up to it
	crate(Vector3(35.6, LOW, -39.8), Vector3(1.8, 1.05, 1.7), 0.1)
	crate(Vector3(38.0, LOW, -40.0), Vector3(1.7, 2.1, 1.7), -0.06)
	crate(Vector3(41.4, LOW, -39.1), Vector3(4.4, 3.1, 3.4), 0.0, stone("cellar"))
	barrel(Vector3(40.4, LOW + 3.1, -38.2), 0.9)
	door_under = way_door("under", "run", true, 0.25)
	under_it = lever(Vector3(42.2, LOW + 3.1, -39.7), -PI * 0.5, "Turn the cellar crank", func() -> void:
		if done("under"):
			return
		mark("under")
		Reveal.show(self, door_under.global_position, func() -> void: _move_door(door_under, true)), 2.0)[0]
	for e: Array in [[20.0, -29.0, 1.0], [20.6, -27.6, 0.8], [41.9, -22.6, 1.0], [43.0, -29.0, 1.1], [42.6, -27.6, 0.9]]:
		barrel(Vector3(e[0], LOW, e[1]), e[2])
	barrel(Vector3(22.4, LOW, -34.4), 1.0, true)
	# the stair up to the kitchen, and the bolts on its trap
	var st := StaticBody3D.new()
	_root.add_child(st)
	steps_straight(st, TRAP_A, TRAP_B, 2.2, stone("cellar"), 0.6)
	for x: float in [29.4, 33.4]:
		var y: float = LOW + (x - TRAP_A.x) * -LOW / (TRAP_B.x - TRAP_A.x)
		_part(_root, MeshKit.column([[LOW, 0.62, 0.8], [y - 0.4, 0.5, 0.75]], 8), stone("cellar"), Vector3(x, 0, TRAP_A.z))
	trap_it = lever(Vector3(21.0, LOW, -22.6), PI * 0.5, "Draw the bolts of the trap", func() -> void:
		if done("trap"):
			return
		mark("trap")
		Reveal.show(self, trap.global_position, func() -> void: _open_trap(false))
		tell("Flick: \"So this is how other people get down here!\""), 2.0)[0]
	carving(Vector3(27.0, LOW, -33.8), 0.2, "THE CELLAR\n\n40 barrels of ale, 11 of wine.\n---\nIn chalk: THEY ARE BLIND. THEY CAN HEAR.", "Read the cellarer's board")
	hang_lamp(Vector3(31, LOW + 9.6, -31.0), 4.2, 1.25, Color(1.0, 0.60, 0.32), 3.0, 17.0)
	_light(Vector3(41.0, LOW + 5.2, -34.4), Color(1.0, 0.64, 0.34), 2.2, 9.0)
	skirts(r, 9, 301, [Vector3(42, 0, -39.5), Vector3(37, 0, -42.5), Vector3(21, 0, -39.5), Vector3(24, 0, -19)])
	dress_room("under", 9, [Vector3(38, 0, -42.5), Vector3(36, 0, -17.9), Vector3(42, 0, -39.5), Vector3(33, 0, -42.5), Vector3(31, 0, -17.9), Vector3(21, 0, -39.5)])
	sparks(Vector3(31, LOW + 1.5, -29), Vector3(11, 1.2, 10), 34)
	_say("under", "Flick: \"We came down here in a dumb waiter! I can't wait to tell everybody at home.\"")
	_pack("under", "under", [["h", Vector3(31.4, LOW + 0.1, -28.6)], ["h", Vector3(39.6, LOW + 0.1, -31.5)]])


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
	r.back = Vector3(31, LOW + 0.3, -51.6)
	bars(Vector3(26.25, LOW + 2.4, -68.5), Vector3(15.3, 4.8, 0.12))
	bars(Vector3(26.0, LOW + 2.4, -72.1), Vector3(0.12, 4.8, 7.0))
	# the strong cell, all stone, with a door of plate
	for e: Array in [[Vector3(33.9, 0, -72.1), Vector3(0.7, 5.4, 7.6)], [Vector3(34.7, 0, -68.6), Vector3(1.6, 5.4, 0.7)], [Vector3(40.9, 0, -68.6), Vector3(5.6, 5.4, 0.7)], [Vector3(36.8, 3.0, -68.6), Vector3(2.8, 2.4, 0.7)]]:
		var at: Vector3 = e[0]
		_block(e[1], Vector3(at.x, LOW + at.y + (e[1] as Vector3).y * 0.5, at.z), stone("cellar"))
	_strong_cell_front()
	gaol_door = StaticBody3D.new()
	gaol_door.position = Vector3(36.8, LOW + 1.5, -68.6)
	gaol_door.set_meta("base_y", LOW - 0.3)
	_root.add_child(gaol_door)
	WorldProps.collider(gaol_door, Vector3(2.7, 3.0, 0.4), Vector3.ZERO)
	_part(gaol_door, MeshKit.round_box(Vector3(2.7, 3.0, 0.3), 0.05, 0.03), iron(), Vector3.ZERO)
	for k in 12:
		_part(gaol_door, _ball, steel(), Vector3(-1.1 + (k % 4) * 0.73, -1.1 + (k / 4) * 1.1, 0.16), Vector3(0.09, 0.09, 0.06))
	bars(Vector3(38.9, LOW + 2.4, -71.9), Vector3(9.4, 4.8, 0.12))
	chest_k2 = key_chest(Vector3(35.4, LOW, -73.7), 0.35, false, "k2")
	gaol_plate = EggPlate.new(0.85)
	dull(gaol_plate)
	gaol_plate.position = Vector3(21.8, LOW, -72.3)
	_root.add_child(gaol_plate)
	gaol_plate.changed.connect(func(down: bool) -> void:
		if down and not done("gaol"):
			mark("gaol")
			Reveal.show(self, gaol_door.global_position, func() -> void: _move_door(gaol_door, true)))
	carving(Vector3(27.6, LOW, -66.1), 0.0, T_GAOL)
	# what the cells had in them
	for x: float in [29.8, 21.4]:
		crate(Vector3(x, LOW, -74.4 if x > 24.0 else -74.5), Vector3(2.0, 0.42, 0.9), 0.05, oak())
	soot_shadow(r, atan2(-7.8, -0.4 * 8.0 / 9.5), 1.5, [[MeshKit.column([[-0.7, 0.34, 0.3], [0.1, 0.22, 0.2], [0.35, 0.10, 0.1]], 10), Vector3(0, -0.1, 0), Vector3.ONE], [_ball, Vector3(0, 0.42, 0), Vector3(0.16, 0.18, 0.16)]])
	hang_lamp(Vector3(31, LOW + 8.2, -57.0), 3.4, 1.1, Color(1.0, 0.58, 0.30), 3.0, 16.0)
	_light(Vector3(22, LOW + 3.0, -72.5), Color(1.0, 0.60, 0.32), 1.6, 6.0)
	_light(Vector3(38, LOW + 3.0, -70.4), Color(1.0, 0.60, 0.32), 1.8, 6.0)
	_gaol_yard(r)
	dress_room("gaol", 11, [Vector3(37, 0, -75.5), Vector3(28, 0, -75.5), Vector3(24, 0, -75.5), Vector3(19, 0, -72.5), Vector3(43.5, 0, -68.5), Vector3(40, 0, -75.5), Vector3(42, 0, -75.5), Vector3(35, 0, -75.5), Vector3(43, 0, -72.5), Vector3(31, 0, -75.5), Vector3(21, 0, -74.5), Vector3(18.5, 0, -68.5)])
	_say("gaol", "Flick: \"All of these cells are unlocked. Somebody let the prisoners out before the fire. That was kind.\"")
	_pack("gaol", "gaol", [["g", Vector3(27, LOW + 0.1, -57.0)], ["c", Vector3(34.5, LOW + 0.3, -58.0)], ["c", Vector3(21.5, LOW + 0.3, -59.0)]])


## The strong cell is a small house inside the gaol, and was built like one: stones at its corners and round its door,
## a ledge half way up, a row of heavy ones along the top, and chains on it for whoever had to wait outside.
func _strong_cell_front() -> void:
	var list: Array = []
	var x0 := 33.55
	var z := -68.25
	for k in 13:                 # along the top, in front and down the side
		var tall: float = 0.62 + 0.16 * sin(k * 2.3)
		if k != 9:
			list.append([MeshKit.round_box(Vector3(0.80, tall, 0.96), 0.10, 0.09, k), Transform3D(Basis(Vector3.UP, 0.05 * sin(k * 3.1)), Vector3(x0 + 0.35 + k * 0.80, LOW + 5.3 + tall * 0.4, z - 0.35))])
		if k > 0 and k < 9:
			list.append([MeshKit.round_box(Vector3(0.96, tall, 0.80), 0.10, 0.09, k + 3), Transform3D(Basis(Vector3.UP, 0.05 * sin(k * 2.1)), Vector3(x0 + 0.35, LOW + 5.3 + tall * 0.4, z - 0.35 - k * 0.80))])
	for y in 8:                  # the corner, long and short
		var long: bool = y % 2 == 0
		list.append([MeshKit.round_box(Vector3(1.10 if long else 0.66, 0.62, 0.66 if long else 1.10), 0.08, 0.06, y), Transform3D(Basis.IDENTITY, Vector3(x0 + (0.42 if long else 0.20), LOW + 0.34 + y * 0.64, z - (0.14 if long else 0.36)))])
	for k in 11:                 # a ledge, broken by the door
		var x: float = x0 + 0.9 + k * 0.88
		if absf(x - 36.8) > 1.95:
			list.append([MeshKit.round_box(Vector3(0.86, 0.24, 0.50), 0.06, 0.05, k), Transform3D(Basis(Vector3.BACK, 0.03 * sin(k * 2.0)), Vector3(x, LOW + 3.30, z - 0.02))])
	for sx: float in [-1.0, 1.0]:
		for y in 5:
			list.append([MeshKit.round_box(Vector3(0.62 if y % 2 == 0 else 0.44, 0.60, 0.40), 0.07, 0.05, y + 2), Transform3D(Basis.IDENTITY, Vector3(36.8 + sx * (1.66 if y % 2 == 0 else 1.58), LOW + 0.32 + y * 0.62, z))])
	for k in 7:                  # over the door, wedged
		var u: float = (k - 3) / 3.0
		list.append([MeshKit.round_box(Vector3(0.50, 0.74, 0.46), 0.07, 0.05, k), Transform3D(Basis(Vector3.BACK, -u * 0.34), Vector3(36.8 + u * 1.62, LOW + 3.62 - 0.20 * u * u, z + 0.02))])
	_part(_root, bunch(list), stone("ward"), Vector3.ZERO)
	var fe: Array = []
	for x: float in [39.4, 40.9, 42.2]:
		fe.append([MeshKit.ring(0.16, 0.16, Vector2(0.035, 0.035), 14, 5), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, LOW + 2.2, z + 0.06))])
		for i in 7:
			fe.append([MeshKit.ring(0.07, 0.10, Vector2(0.022, 0.022), 8, 4), Transform3D(Basis(Vector3.UP, (i % 2) * PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, LOW + 1.96 - i * 0.155, z + 0.10))])
		fe.append([MeshKit.ring(0.15, 0.13, Vector2(0.03, 0.05), 14, 5), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(x, LOW + 0.80, z + 0.14))])
	_part(_root, bunch(fe), iron(), Vector3.ZERO)


## What stands in the open part of the gaol: a drain, the warders' bench, and a cage for one, hung up out of the way.
func _gaol_yard(r: Room) -> void:
	inlay(Vector3(31, LOW, -57), 3.0, 0.16, "cellar")
	inlay(Vector3(31, LOW, -57), 1.1, 0.30, "cellar")
	for k in 7:
		_part(_root, MeshKit.round_box(Vector3(0.10, 0.03, 2.0 - 0.22 * absf(k - 3)), 0.01), iron(), Vector3(30.1 + 0.3 * k, LOW + 0.012, -57))
	crate(Vector3(22.0, LOW, -55.6), Vector3(1.2, 0.86, 2.6), 0.12)
	crate(Vector3(24.0, LOW, -55.4), Vector3(0.6, 0.46, 2.0), -0.1)
	barrel(Vector3(21.0, LOW, -58.0), 0.9)
	barrel(Vector3(41.4, LOW, -64.6), 1.0)
	barrel(Vector3(40.4, LOW, -65.6), 0.85)
	var at := Vector3(40.0, LOW + 3.2, -58.6)
	var list: Array = []
	for k in 10:
		var a: float = TAU * k / 10.0
		list.append([MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.75, 0, sin(a) * 0.75), Vector3(cos(a) * 0.80, 1.4, sin(a) * 0.80), Vector3(cos(a) * 0.5, 2.1, sin(a) * 0.5), Vector3(0, 2.4, 0)]), _same(0.04, 4), 5), Transform3D.IDENTITY])
	for y: float in [0.0, 1.1]:
		list.append([MeshKit.ring(0.77, 0.77, Vector2(0.05, 0.06), 24, 5), Transform3D(Basis.IDENTITY, Vector3(0, y, 0))])
	list.append([MeshKit.column([[-0.04, 0.02, 0.02], [-0.04, 0.76, 0.76], [0.03, 0.76, 0.76], [0.03, 0.02, 0.02]], 18), Transform3D.IDENTITY])
	var d := Vector2(at.x - r.c.x, at.z - r.c.z)
	var roof: float = r.h * 0.6 + r.h * 0.4 * sqrt(maxf(0.0, 1.0 - pow(Vector2(d.x / r.rx, d.y / r.rz).length(), 2.0)))
	list.append([MeshKit.tube(PackedVector3Array([Vector3(0, 2.4, 0), Vector3(0, roof - 3.0, 0)]), _same(0.045, 2), 5), Transform3D.IDENTITY])
	_part(_root, bunch(list), iron(), at).rotation.y = 0.3


# ====================================================================== the drill cellar: the Quartermaster

## Round the edge of the drill square: straw men, spears in their racks, and the two iron wheels that light it.
func _drill_yard(r: Room) -> void:
	inlay(Vector3(0, LOW, -57), 2.4, 0.14, "gate")
	for e: Array in [[5.6, -65.5], [-5.6, -65.5]]:
		hang_lamp(Vector3(e[0], LOW + 9.0, e[1]), 3.0, 1.2, Color(1.0, 0.62, 0.34), 2.2, 13.0)
	hang_lamp(Vector3(0, LOW + 9.4, -48.6), 3.4, 1.2, Color(1.0, 0.62, 0.34), 2.2, 13.0)
	var straw := paint("straw", Color(0.62, 0.48, 0.24), {"color2": Color(0.80, 0.66, 0.36), "gradient": 1.0, "outline": 0.012, "grain": 0.6, "grain_scale": 8.0})
	for e: Array in [[0.02, 0.2], [2.80, -0.3], [5.45, 0.1]]:          # (clear of the three doors: the east one is at 0.38)
		var t: Transform3D = wall_spot(r, e[0], 1.5, 0.0)
		var man := StaticBody3D.new()
		man.transform = t
		_root.add_child(man)
		_part(man, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.03, 1.2, 0), Vector3(0, 2.1, 0)]), [0.10, 0.08, 0.07], 7), oak(), Vector3.ZERO)
		_part(man, MeshKit.tube(PackedVector3Array([Vector3(-0.75, 1.42, 0), Vector3(0, 1.50, 0), Vector3(0.75, 1.40, 0)]), [0.06, 0.07, 0.06], 6), oak(), Vector3.ZERO)
		_part(man, MeshKit.column([[0.72, 0.16, 0.14], [0.85, 0.30, 0.24], [1.2, 0.34, 0.26], [1.55, 0.30, 0.22], [1.66, 0.12, 0.10]], 10), straw, Vector3.ZERO).rotation.z = float(e[1]) * 0.3
		_part(man, MeshKit.blob(5, 0.14, 1.4), straw, Vector3(0.02, 1.92, 0.02), Vector3(0.20, 0.23, 0.20))
		WorldProps.cyl(man, 0.34, 1.9)


func _drill() -> void:
	var r: Room = enter("drill")
	r.back = Vector3(0.4, LOW + 0.3, -75.6)           # (a fight lost begins again outside the north door)
	drill_out = way_door("drill", "strong", true, 0.4)
	drill_w = way_door("drill", "powder", true, 0.4)
	# painted in the floor: the square they were drilled on
	for k in 4:
		var a: float = k * PI * 0.5 + PI * 0.25
		_part(_root, MeshKit.round_box(Vector3(14.4, 0.05, 0.18), 0.02, 0.02), paint("limewash", Color(0.72, 0.68, 0.60), {"outline": 0.0, "grain": 0.5, "grain_scale": 4.0}), Vector3(cos(a + PI * 0.25) * 7.2, LOW + 0.015, -57 + sin(a + PI * 0.25) * 7.2)).rotation.y = -(a + PI * 0.75)
	for a: float in [5.9, 1.05, 3.75, 5.0]:
		_rack(r, a, _rng)
	# the weight that hangs the west door
	var frame := Node3D.new()
	frame.position = Vector3(-11.8, LOW, -50.6)
	_root.add_child(frame)
	for sx: float in [-1.0, 1.0]:
		_part(frame, MeshKit.round_box(Vector3(0.26, 4.2, 0.30), 0.05, 0.04), oak(), Vector3(sx * 0.95, 2.1, 0))
	_part(frame, MeshKit.round_box(Vector3(2.4, 0.34, 0.36), 0.05, 0.04), oak(), Vector3(0, 4.2, 0))
	_part(frame, MeshKit.column([[-0.10, 0.34, 0.34], [-0.05, 0.24, 0.24], [0.05, 0.24, 0.24], [0.10, 0.34, 0.34]], 16), iron(), Vector3(0, 3.8, 0)).rotation.x = PI * 0.5
	_part(frame, MeshKit.tube(PackedVector3Array([Vector3(0.24, 3.8, 0), Vector3(0.24, 2.6, 0)]), [0.035, 0.035], 5), iron(), Vector3.ZERO)
	b_weight = broken("weight", Vector3(-11.8, LOW, -50.6), 0.0)
	b_weight.centre = Vector3(0, 1.6, 0)
	for y in 4:
		for x in 2:
			piece(b_weight, MeshKit.round_box(Vector3(0.62, 0.44, 0.9), 0.05, 0.05, y * 2 + x), stone("gate"), Vector3((x - 0.5) * 0.62 + 0.06 * (y % 2), 0.72 + y * 0.44, 0))
	for sz: float in [-1.0, 1.0]:
		piece(b_weight, MeshKit.round_box(Vector3(0.16, 2.0, 0.07), 0.02, 0.02), iron(), Vector3(0, 1.5, sz * 0.48))
	WorldProps.collider(b_weight.whole, Vector3(1.3, 1.9, 0.95), Vector3(0, 1.4, 0))
	heap(Vector3(0, 0, 0), 0.9, 10, 4, "gate", false, b_weight.ruin)
	b_weight.mended.connect(func(on: bool) -> void:
		if on and once("weight"):
			# the first time: shown as it goes down (if the weight still holds by then)
			Reveal.show(self, drill_w.global_position, func() -> void:
				if b_weight.on:
					_move_door(drill_w, true))
			tell("Flick: \"It's only holding together because of you, right? I'm holding my breath.\"")
		else:
			_move_door(drill_w, on))
	_light(Vector3(0, LOW + 6.4, -57), Color(1.0, 0.60, 0.32), 3.4, 20.0)
	_drill_yard(r)
	_light(Vector3(-11.5, LOW + 3.0, -52), Color(1.0, 0.66, 0.40), 2.0, 8.0)
	skirts(r, 10, 302, [Vector3(-12.5, 0, -45), Vector3(-15.5, 0, -57)])
	dress_room("drill", 11, [Vector3(-12.5, 0, -45), Vector3(-15.5, 0, -57)])
	drips(r, 14, 2.2, 51)
	sparks(Vector3(0, LOW + 1.0, -57), Vector3(12, 0.8, 11), 54)
	var stand: Array = []
	for a: float in [0.60, 0.70, 2.42, 2.52]:
		var at: Vector2 = r.edge(a, -1.7)
		stand.append(Vector3(at.x, LOW, at.y))
	fight_pots("quarter", stand, func() -> int: return 2 if done("quarter") else quarter_state)
	_say("drill", "Flick: \"This is a really big room, and it's really quiet. I don't like that.\"", func() -> bool: return done("quarter"))


func _tick_drill(ember: EmberPlayer) -> void:
	if done("quarter"):
		return
	var inside: bool = here == "drill" and ember.global_position.z > -68.8
	if quarter_state == 0 and not is_instance_valid(quarter) and here != "" and R(here).near.has("drill"):
		# a heap of armour in the middle of the floor, and nothing more, until she walks in
		quarter = BurntKeepQuartermaster.new()
		quarter.arena = Vector3(0, LOW, -57)
		quarter.position = Vector3(-3.0, LOW + 0.05, -58.5)
		add_child(quarter)
		quarter.died.connect(_on_quarter_down)
		FoeKit.hold(quarter, true)
	if quarter_state == 0 and inside and GameState.message_text == "" and is_instance_valid(quarter):
		quarter_state = 1
		_move_door(drill_in, false)
		FoeKit.hold(quarter, false)
		tell("There is a pile of clean, shiny armor in the middle of the floor.\n\nIt looks up at you.\n---\nTHE QUARTERMASTER\nHe wants every piece of armor back.\n---\nFlick: \"He's throwing his armor at us!\"")
	elif quarter_state == 1 and (here != "drill" or ember.global_position.z < -74.3) and not ember.hatching:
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
	chest_rekindle.position = Vector3(7.4, LOW, -31.4)
	chest_rekindle.rotation.y = -PI * 0.5
	_root.add_child(chest_rekindle)
	carving(Vector3(5.6, LOW, -34.4), 0.5, T_VAULT, "Read the shelf")
	b_vault = broken("vault", Vector3(0, 0, 0), 0.0, true)
	b_vault.centre = (VAULT_A + VAULT_B) * 0.5 + Vector3(0, 0.4, 0)
	b_vault.reach = 11.0
	steps_straight(b_vault.whole, VAULT_A, VAULT_B, 2.3, stone("ward"), 0.55)
	var seam := PackedVector3Array()
	for k in 14:
		seam.append(VAULT_A.lerp(VAULT_B, (k + 0.2) / 16.0) + Vector3(0, 0.40, 0.55 * sin(k * 1.9)))
	gild(b_vault, [seam])
	heap(Vector3(-7.0, LOW, -25.6), 1.6, 16, 60, "ward", false, b_vault.ruin)
	heap(Vector3(0.8, LOW, -25.3), 1.4, 14, 61, "ward", false, b_vault.ruin)
	b_vault.mended.connect(func(on: bool) -> void:
		if on and not done("vault"):
			mark("vault")
			Reveal.show(self, vault_trap.global_position, func() -> void: _lift_hatch(vault_trap, false))
			tell("Flick: \"That was amazing! Do it again! Do it to everything!\""))
	# shelves cut in the walls, and what the fire left of what was on them
	for a: float in [0.5, 2.7, 3.6, 5.7]:
		var t: Transform3D = wall_spot(r, a, 0.5, 0.0)
		for y: float in [0.8, 1.7, 2.6]:
			var s := _part(_root, MeshKit.round_box(Vector3(2.2, 0.16, 0.6), 0.04, 0.03), stone("cellar"), t * Vector3(0, y, 0))
			s.basis = t.basis
			for k in 3:
				_part(_root, MeshKit.blob(k + int(y * 3.0), 0.2, 1.5, 0.6), brass() if (k + int(a * 3.0)) % 3 == 0 else iron(), t * Vector3(-0.7 + k * 0.7, y + 0.17, 0.02), Vector3(0.17, 0.14, 0.15))
	brazier(Vector3(-6.8, LOW, -34.8))
	# (hearts, always: she has just come from the Quartermaster, and it is a long way to the next)
	for hp: Vector3 in [Vector3(6.6, LOW, -28.6), Vector3(7.3, LOW, -28.2)]:
		_make_pot(hp, _root, true)
	_light(Vector3(5.4, LOW + 3.8, -30.0), Color(1.0, 0.76, 0.46), 3.0, 11.0)
	_light(Vector3(-4, LOW + 3.6, -26), Color(1.0, 0.62, 0.36), 2.0, 9.0)
	for x: float in [-7.0, 0.0, 7.0]:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(x, LOW + 7.6, -37.6), Vector3(x, LOW + 9.2, -34.0), Vector3(x, LOW + 9.5, -30.0), Vector3(x, LOW + 9.2, -26.0), Vector3(x, LOW + 7.6, -22.4)]) if x != 0.0 else PackedVector3Array([Vector3(x, LOW + 7.6, -37.6), Vector3(x, LOW + 9.2, -34.0), Vector3(x, LOW + 9.4, -31.0)]), _same(0.38, 5 if x != 0.0 else 3), 7), stone("cellar"), Vector3.ZERO)
	door_deep = way_door("deep", "strong", true, 0.6)
	dress_room("strong", 5)


# ====================================================================== the powder store

func _powder() -> void:
	var r: Room = enter("powder")
	r.back = Vector3(-20.4, LOW + 0.3, -57.0)
	# the seam in the north wall that has been burning for a hundred years
	var zn: float = r.wall_at("n", LANE)
	for k in 5:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(LANE - 1.6 + k * 0.8, LOW + 0.1, zn + 0.5), Vector3(LANE - 1.3 + k * 0.65 + 0.2 * sin(k * 3.0), LOW + 1.2, zn + 0.55), Vector3(LANE - 0.8 + k * 0.4, LOW + 2.6 + 0.3 * (k % 2), zn + 0.5)]), [0.22, 0.17, 0.02], 6), glow_mat("seam", Color(1.0, 0.42, 0.10), 2.2), Vector3.ZERO)
	for long: bool in [false, true]:
		var fx: CPUParticles3D = FoeKit.motes(Color(1.0, 0.30, 0.05), 200 if long else 64, 13.0, 0.34, 1.5 if long else 0.38)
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
		var reach_: float = (-47.1 if long else SCREEN_Z - 0.5) - tongues.position.z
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
	_blaze.append(_light(Vector3(LANE, LOW + 2.0, -55.5), Color(1.0, 0.48, 0.16), 3.2, 14.0))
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
	carving(Vector3(-22.4, LOW, -52.6), 0.5, "POWDER STORE\n\nNO FIRE IN HERE, NOT EVEN A SMALL ONE.\nIF SOMETHING BURNS, STAND BEHIND THE SCREEN.")
	for e: Array in [[-21.8, -66.0], [-22.8, -67.0], [-21.4, -67.4], [-40.8, -63.4], [-41.4, -62.0], [-40.0, -56.0]]:
		barrel(Vector3(e[0], LOW, e[1]), 0.85)
	barrel(Vector3(-39.2, LOW, -59.6), 0.9, true)
	dress_room("powder", 9, [Vector3(LANE - 3.0, 0, zn), Vector3(LANE + 3.0, 0, zn), Vector3(LANE, 0, zn), Vector3(LANE, 0, -48)])
	_light(Vector3(-22, LOW + 4.4, -58), Color(1.0, 0.58, 0.30), 2.2, 13.0)
	_light(Vector3(-39.5, LOW + 4.0, -59), Color(1.0, 0.58, 0.30), 2.0, 12.0)
	_powder_racks()
	skirts(r, 8, 303, [Vector3(LANE, 0, zn), Vector3(LANE, 0, -48)])
	_say("powder", "Flick: \"Has that fire been burning in here for a hundred years?\"")
	_pack("powder", "powder", [["c", Vector3(-23.0, LOW + 0.3, -60.0)], ["u", Vector3(-24.4, LOW + 0.2, -53.0)]])


## Where the powder kegs used to stand: racks along the west wall and the east one, most of them fallen in.
func _powder_racks() -> void:
	for e: Array in [[-41.6, -66.4, 0.5], [-22.0, -63.0, -0.06]]:
		var b := StaticBody3D.new()
		b.position = Vector3(e[0], LOW, e[1])
		b.rotation.y = PI * 0.5 + float(e[2])
		_root.add_child(b)
		var wood_: Array = []
		for x: float in [-1.5, 0.0, 1.5]:
			for z: float in [-0.42, 0.42]:
				wood_.append([MeshKit.round_box(Vector3(0.14, 2.3, 0.14), 0.03, 0.03), Transform3D(Basis(Vector3.BACK, 0.02 * x), Vector3(x, 1.15, z))])
		for y: float in [0.35, 1.35]:
			for z: float in [-0.42, 0.42]:
				wood_.append([MeshKit.round_box(Vector3(3.3, 0.12, 0.12), 0.03, 0.03, int(y * 5.0)), Transform3D(Basis(Vector3.BACK, 0.03 * (y - 0.8)), Vector3(0, y, z))])
		_part(b, bunch(wood_), char_wood(), Vector3.ZERO)
		var kegs: Array = []
		for k in 5:
			var at := Vector3(-0.95 + 0.75 * (k % 3), 0.72 + float(k / 3), 0)
			kegs.append([MeshKit.column([[-0.42, 0.02, 0.02], [-0.42, 0.24, 0.24], [0.0, 0.32, 0.32], [0.42, 0.24, 0.24], [0.42, 0.02, 0.02]], 12), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at)])
		_part(b, bunch(kegs), oak(), Vector3.ZERO)
		WorldProps.collider(b, Vector3(3.3, 2.3, 1.0), Vector3(0, 1.15, 0))


func _blaze_mat() -> ShaderMaterial:
	return _mat("blaze", func() -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/burntkeep_jet.gdshader")
		return m)


## Whether the fire in the powder store reaches a point.
func in_blaze(p: Vector3) -> bool:
	if absf(p.x - LANE) > 2.1 or p.y > LOW + 2.4 or p.y < LOW - 0.5 or p.z > -46.1 or p.z < -73.0:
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
			tell("Flick: \"Ow, that's hot! And there's nothing left to hide behind!\"")


# ====================================================================== the cold cell

func _cold_cell() -> void:
	var r: Room = enter("deep")
	r.back = Vector3(-31, LOW + 0.3, -42.1)
	var c := Vector3(-32.6, LOW, -32.1)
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
	deep_it = lever(Vector3(-22.2, LOW, -28.0), -PI * 0.5, "Lift the bar on the door", func() -> void:
		if not done("deep"):
			mark("deep")
			_move_door(door_deep, true)
			tell("You lift the bar, and the door opens. The strongroom is behind it, and the stairs with gold in the cracks.")
		else:
			tell("The door is already open."))[0]
	_light(Vector3(-32, LOW + 4.2, -31.5), Color(0.60, 0.76, 1.0), 3.0, 15.0)
	_light(Vector3(-40, LOW + 2.2, -32.5), Color(0.50, 0.66, 0.96), 2.0, 8.0)
	skirts(r, 8, 304, [Vector3(-42.5, 0, -32.5)])
	dress_room("deep", 8, [Vector3(-42.5, 0, -32.5)])
	ashfall(Vector3(-31, LOW + 4.5, -32.5), Vector3(9, 0.4, 9), 60)
	drips(r, 15, 2.6, 52)
	_say("deep", "It is so cold in here that you can see your breath.\n---\nFlick does not say anything.")
	_pack("deep", "deep", [["g", Vector3(-27, LOW + 0.1, -28.5)], ["g", Vector3(-28, LOW + 0.1, -40.5)]], func() -> bool: return done("k3"))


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
