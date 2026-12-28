class_name UnderStairNiches
extends UnderStairStreets
## The Under-Stair, y 9. West, in chalk: the Family Niches (whose lid? key 2), the Eggshell Room (a floor that will bear
## the light and not the living, key 4) and the Quiet Hall (somebody heavy, on two floors at once: the NICHES lamp).
## East, in earth: the Night Garden (what opens in the dark, what opens in the light), the Lantern Room (what casts which
## shadow), and the Arbour (the GARDEN lamp).

const CRUST := Rect2(-33.6, -25.6, 9.6, 8.4)          # the thin floor (x, z, width, depth)
const PIT := 6.4
const PAN_A := Vector3(-36.2, MID, -78.3)             # the heavy pan, and the one the lamp stands on
const PAN_B := Vector3(-27.6, MID, -78.3)
const SCREEN := -86.2
const TRACK := -75.0
const STOPS: Array[float] = [23.0, 25.3, 27.6, 30.0, 32.4]
const HIGHS: Array[float] = [1.25, 1.90, 2.60]
const FIT := Vector2i(3, 1)                           # where the lantern must stand for every hand to be full
const P_GATE := Vector3(28.0, MID, -59.2)
const G_GATE := Vector3(28.0, MID, -64.2)

const T_LEDGER := "THE GRAVEKEEPER'S BOOK\n\nBell workshop key: left with Barnaby's aunt, the one who never married.\n\nPlease KNOCK."
const LIDS: Array = [
	["MOTHER OF THREE CHILDREN.\nTWO OF THEM GOT MARRIED.", "\"Is it time to get up?\" says a very old voice. \"No? Then please let me sleep.\""],
	["HER HUSBAND.\nSHE IS ON THE LEFT.", "\"You should ask my wife,\" says a voice."],
	["HE LOVED HIS DOG.", "\"I don't have a key,\" says a kind voice. \"But have you seen my dog?\""],
	["YOUNGEST OF THREE CHILDREN.\nSHE AND HER HUSBAND HAD A DOG.", "\"You're looking for my sister,\" says a voice. \"People always look for my sister.\""],
	["MIDDLE ONE OF THREE CHILDREN.\nSHE LOOKED AFTER HER SISTER'S DOG.", ""],
	["SHE MARRIED THE OLDEST SON.", "\"Not today, thank you,\" says a voice."],
	["THE OLDEST SON.\nHE LIES BETWEEN HIS WIFE AND HIS SON.", "A man starts to answer, but the voices on both sides of him say \"Shh!\""],
	["AN ONLY CHILD.", "\"Go away, this is my grave!\" says a voice."],
]
const RIGHT_LID := 4
const T_NARROW := "THE NARROW DOOR\n\nTHE LIVING, PLEASE USE THE STAIRS."
const T_SHELL := "THIN FLOOR\n\nPlease walk around by the rail."
const T_PANS := "THE BIG LAMP\n\nIt hangs on the floor below, and goes up when something heavy comes down. Hook the chain on first."
const T_GARDEN := "THE NIGHT GARDEN\n\nPale vines open in the DARK. Gold vines open in the LIGHT."
const T_LANTERN := "WHAT THEY CARRIED\n\nThe girl, a lantern. The baker, a bread shovel. The gravekeeper, a spade.\n---\nTheir hands are empty in the painting."

# niches
var lids: Array = []                  # [interactable, mesh]
var ledger_it: Interactable
var narrow: StaticBody3D
var narrow_plate: Plate
var wrong_knocks := 0
# eggshell
var crust: StaticBody3D
var shell_plate: Plate
var shell_cage: Node3D
var chest_k4: Chest
var _patch: Array[Node3D] = []
var falls_shell := 0
# quiet hall
var pan_a: AnimatableBody3D
var pan_b: AnimatableBody3D
var hooked := false
var _pan := 0.0                       # 0 the lamp is below, 1 it is above
var lamp_a: Lamp
var _pan_chain: Array[Node3D] = []
var _pan_told := false
# garden
var door_garden: StaticBody3D
var eye_lamp: Lamp
var l_beds: Array[Lamp] = []
var hedges: Array = []                # {body, leaves, pale, k, at}
# lantern room
var cart: Node3D
var stop := Vector2i(0, 0)
var _cart_at := Vector2.ZERO
var wash_lamp: Lamp
var _casts: Array = []                # {poly, at, mesh, mi}
var door_arbour: StaticBody3D
var lever_x: Interactable
var lever_y: Interactable
var _fit_t := 0.0
var _shadow_mat: StandardMaterial3D
var girl_light: MeshInstance3D
var lamp_c: Lamp


func _build_niches() -> void:
	_ossuary()
	_eggshell()
	_quiet_hall()
	_garden()
	_lantern_room()
	_arbour()


# ====================================================================== the family niches

func _ossuary() -> void:
	var r: Room = enter("ossuary")
	r.back = Vector3(-20.6, MID + 0.3, -48)
	var wall := StaticBody3D.new()
	wall.position = Vector3(-36.4, MID, -48)
	wall.rotation.y = PI * 0.5
	_root.add_child(wall)
	_part(wall, MeshKit.round_box(Vector3(14.6, 0.5, 1.1), 0.06, 0.04), stone("bone"), Vector3(0, 0.25, 0))
	_part(wall, MeshKit.round_box(Vector3(14.0, 1.9, 0.7), 0.05, 0.03), stone("bone"), Vector3(0, 1.4, -0.06))
	_part(wall, MeshKit.round_box(Vector3(14.6, 0.3, 1.1), 0.06, 0.04), stone("bone"), Vector3(0, 2.46, 0))
	WorldProps.collider(wall, Vector3(14.6, 2.6, 1.1), Vector3(0, 1.3, 0))
	for k in 9:
		_part(wall, MeshKit.column([[0.5, 0.16, 0.12], [0.62, 0.10, 0.08], [2.1, 0.09, 0.07], [2.3, 0.16, 0.12]], 10), stone("bone"), Vector3(-6.8 + k * 1.7, 0, 0.34))
	for k in 8:
		var x: float = -5.95 + k * 1.7
		var m := lid(wall, Vector3(x, 1.40, 0.34), "bone", k + 2, Vector2(1.25, 0.80))
		candles(wall.transform * Vector3(x + 0.55, 2.61, 0.1), 3, k, "bone", k % 3 == 1)
		var it := Interactable.new("Read the lid", 1.45, Callable())
		it.position = Vector3(x, 1.0, 1.0)
		wall.add_child(it)
		it.action = _knock.bind(k)
		lids.append([it, m])
	ledger_it = carving(Vector3(-31.6, MID, -44.0), 0.5, func() -> String:
		# once she has seen the sampler upstairs, she has it in her head
		return T_LEDGER + ("\n---\nYou remember the wool picture:\n\nAMBROSE and WINIFRED had HUGO, MABEL and CLEMENCE, in that order.\nHUGO married EDITH, and they had BARNABY. CLEMENCE married OSGOOD, and they had a dog.\nMABEL did not wed." if done("sampler") else ""), "Read the ledger")
	# somebody who will get up, if asked
	lay_out("porter", UnderStairFolk.new("porter"), bed_niche(r, 5.35), 0.4)
	draught(Vector3(-22.4, MID, -53.0))
	narrow = way_door("ossuary", "quiet", true, 0.35)
	narrow_plate = plate(Vector3(-28.0, MID, -54.6), "dead", 1.0)
	narrow_plate.changed.connect(func(down: bool) -> void:
		if down:
			_narrow_opens(false))
	carving(Vector3(-24.9, MID, -55.0), 0.0, T_NARROW, "Read the door-stone")
	for q: Vector2 in [Vector2(-24.0, -43.4), Vector2(-24.4, -50.0)]:
		tomb(Vector3(q.x, MID, q.y), 0.1 * q.x, "bone", "widow" if q.y > -45 else "ringer")
	_light(Vector3(-33, MID + 4.2, -48), Color(0.70, 0.84, 1.0), 2.4, 11.0)
	_light(Vector3(-24, MID + 4.4, -47), Color(1.0, 0.84, 0.60), 1.8, 10.0)
	dress_room("ossuary", 7, [Vector3(-38, 0, -44), Vector3(-38, 0, -48), Vector3(-38, 0, -52), r_spot(r, 5.35)])
	_say("ossuary", "You hear someone turning over behind the wall.\n---\nFlick, whispering: \"They're dead, but they can't sleep. That's so sad.\"")


## It opens to anybody who is not altogether alive: one of the dead on the step - or her, as ash.
func _narrow_opens(ashen: bool) -> void:
	if done("narrow"):
		return
	mark("narrow")
	_move_door(narrow, true)
	thank()
	tell("The door looks at you for a moment.\n\n\"Good evening,\" it says, and it opens." + ("\n---\nFlick: \"It thought you were dead! Well, you were ash just now, so I guess that's fair.\"" if ashen else ""))


func _tick_narrow(ember: EmberPlayer) -> void:
	if here != "ossuary" or done("narrow") or GameState.message_text != "" or flat_dist(ember.global_position, Vector3(-28.0, 0, -55.4)) > 1.9:
		return
	if ember._ash > 0.0:
		_narrow_opens(true)
	elif ember.is_on_floor() and once("narrow_living"):
		tell("The door looks at you.\n\n\"You're alive,\" it says. \"Please use the STAIRS.\"")


func r_spot(r: Room, a: float) -> Vector3:
	var e: Vector2 = r.edge(a)
	return Vector3(e.x, r.c.y, e.y)


func _knock(k: int) -> void:
	var it: Interactable = lids[k][0]
	if it.prompt == "Read the lid":
		it.prompt = "Knock"
		tell(str(LIDS[k][0]))
		return
	it.prompt = "Read the lid"
	Sfx.play("step_wood", -2.0, 1.3)
	Sfx.play("step_wood", -4.0, 1.1)
	if k != RIGHT_LID:
		wrong_knocks += 1
		tell(str(LIDS[k][1]) + ("\n---\nFlick: \"Sorry! Sorry, wrong person!\"" if wrong_knocks % 3 == 0 else ""))
		return
	if done("k2"):
		tell("\"You already have my key, dear.\"")
		return
	give_key("k2")
	_slide_lid(false)
	tell("The lid opens a little, and a thin grey hand gives you a key.\n\n\"Here you are, dear,\" says Mabel Marrable. \"Be careful with the bells. And say hello to the dog for me.\"\n---\nYou were given a SMALL KEY.")


func _slide_lid(at_once: bool) -> void:
	var m: MeshInstance3D = lids[RIGHT_LID][1]
	if at_once:
		m.position.x += 0.26
	else:
		create_tween().tween_property(m, "position:x", m.position.x + 0.26, 0.8)


# ====================================================================== the eggshell room

func _eggshell() -> void:
	var r: Room = enter("eggshell")
	r.back = Vector3(-28.0, MID + 0.3, -30.6)
	var c: Rect2 = CRUST
	# under it: a shallow cellar, and steps back up on the east side
	deck(c.position.x - 0.6, c.end.x + 2.6, c.position.y - 0.6, c.end.y + 0.6, PIT, 0.5, rings("bone", Vector2.ZERO))
	var sides := StaticBody3D.new()
	_root.add_child(sides)
	var x1: float = c.end.x + 2.0
	for e: Array in [[Vector3((c.position.x + x1) * 0.5, 0, c.position.y - 0.25), Vector3(x1 - c.position.x + 1.0, 2.0, 0.5)], [Vector3((c.position.x + x1) * 0.5, 0, c.end.y + 0.25), Vector3(x1 - c.position.x + 1.0, 2.0, 0.5)], [Vector3(c.position.x - 0.25, 0, c.get_center().y), Vector3(0.5, 2.0, c.size.y)], [Vector3(x1 + 0.25, 0, c.get_center().y), Vector3(0.5, 2.0, c.size.y)]]:
		var at: Vector3 = (e[0] as Vector3) + Vector3(0, PIT + 0.75, 0)
		_part(sides, _box(e[1]), stone("bone"), at)
		WorldProps.collider(sides, e[1], at)
	var st := StaticBody3D.new()
	_root.add_child(st)
	steps_straight(st, Vector3(c.end.x + 1.0, PIT, c.position.y + 0.6), Vector3(c.end.x + 1.0, MID, c.end.y), 1.9, stone("bone"), 0.5)
	for k in 6:
		bones(Vector3(c.position.x + 1.2 + k * 1.5, PIT, c.position.y + 1.4 + 2.6 * (k % 3)), k + 40, 8)
	# the crust itself: she goes through it, and what weighs nothing does not
	crust = StaticBody3D.new()
	crust.add_to_group("crust")
	_root.add_child(crust)
	WorldProps.collider(crust, Vector3(c.size.x, 0.3, c.size.y), Vector3(c.get_center().x, MID - 0.15, c.get_center().y))
	var shell := soft(Color(0.90, 0.86, 0.78))
	var seam := soft(Color(0.42, 0.44, 0.52))
	for i in 8:
		for j in 7:
			var q := Vector3(c.position.x + (i + 0.5) * c.size.x / 8.0, MID - 0.05, c.position.y + (j + 0.5) * c.size.y / 7.0)
			var tile := _part(_root, MeshKit.round_box(Vector3(c.size.x / 8.0 - 0.02, 0.09, c.size.y / 7.0 - 0.02), 0.03, 0.02, i * 7 + j), shell, q)
			var pts := PackedVector3Array()
			for s in 5:
				pts.append(Vector3(-0.5 + s * 0.25, 0.052, 0.34 * sin(i * 3.0 + j * 5.0 + s * 1.9)))
			_part(tile, MeshKit.tube(pts, _same(0.010, 5), 3), seam, Vector3.ZERO)
			_patch.append(tile)
	# the rail round it. The way in to the steps is at the far end of them
	var y := MID
	rail(PackedVector3Array([Vector3(x1 + 0.1, y, c.end.y + 0.2), Vector3(x1 + 0.1, y, c.get_center().y), Vector3(x1 + 0.1, y, c.position.y - 0.2), Vector3(c.end.x, y, c.position.y - 0.2), Vector3(c.get_center().x, y, c.position.y - 0.2), Vector3(c.position.x - 0.2, y, c.position.y - 0.2), Vector3(c.position.x - 0.2, y, c.get_center().y), Vector3(c.position.x - 0.2, y, c.end.y + 0.2), Vector3(c.get_center().x, y, c.end.y + 0.2), Vector3(c.end.x - 0.1, y, c.end.y + 0.2)]), "bone", 1.0)
	rail(PackedVector3Array([Vector3(c.end.x, y, c.position.y), Vector3(c.end.x, y, c.get_center().y), Vector3(c.end.x, y, c.end.y)]), "bone", 1.0)
	lay_out("light", UnderStairFolk.new("child"), Vector3(-25.2, MID, -24.4), 0.0)
	shell_plate = plate(Vector3(c.position.x + 1.1, MID, c.end.y - 1.1), "dead", 1.05)
	shell_plate.position.y = MID + 0.01
	shell_cage = bars(Vector3(-28.0, MID + 1.6, -12.3), Vector3(3.6, 3.2, 0.12))
	for sx: float in [-1.0, 1.0]:
		_block(Vector3(0.5, 3.4, 1.5), Vector3(-28.0 + sx * 2.0, MID + 1.7, -12.0), stone("bone"))
	_block(Vector3(4.6, 0.4, 1.7), Vector3(-28.0, MID + 3.4, -12.0), stone("bone"))
	_block(Vector3(4.2, 3.3, 0.4), Vector3(-28.0, MID + 1.65, -11.05), stone("bone"))          # (its back: the wall is a step behind it)
	chest_k4 = key_chest(Vector3(-28.0, MID, -11.55), PI, false, "k4")
	chest_k4._inter.enabled = false
	shell_plate.changed.connect(func(down: bool) -> void:
		if down and not done("shell"):
			mark("shell")
			_lift_cage(shell_cage, false)
			chest_k4._inter.enabled = true
			thank()
			tell("At the far end of the room, a cage goes up into the ceiling and stays there.\n---\nFlick: \"It worked! Thank you, skeleton!\""))
	carving(Vector3(-31.6, MID, -29.6), 0.5, T_SHELL)
	draught(Vector3(-24.2, MID, -29.6))
	_light(Vector3(-28.0, MID + 4.6, -21.2), Color(0.80, 0.90, 1.0), 2.6, 12.0)
	_light(Vector3(-28.0, PIT + 1.6, -21.2), Color(0.40, 0.56, 1.0), 1.6, 8.0)
	dress_room("eggshell", 8, [Vector3(-28, 0, -10)])
	_say("eggshell", "The middle of the floor is so thin that you can see through it.")
	_pack("eggshell", "eggshell", [["c", Vector3(-35.8, MID + 0.3, -15.4)]])


func _lift_cage(cage: Node3D, at_once: bool) -> void:
	if at_once:
		cage.position.y += 3.3
	else:
		Sfx.play("stone", -6.0, 1.2)
		create_tween().tween_property(cage, "position:y", cage.position.y + 3.3, 1.1)


func on_crust(p: Vector3) -> bool:
	return CRUST.has_point(Vector2(p.x, p.z)) and absf(p.y - MID) < 0.4


func _tick_shell(ember: EmberPlayer) -> void:
	if here != "eggshell":
		return
	# solid to the light, and to nobody else
	if not crust.get_collision_exceptions().has(ember):
		crust.add_collision_exception_with(ember)
	var r: Raised = ally()
	if r != null and heavy(r) and not crust.get_collision_exceptions().has(r):
		crust.add_collision_exception_with(r)
	if on_crust(ember.global_position) and ember.velocity.y < -0.4 and not _patch.is_empty():
		var hit := false
		for tile in _patch:
			if tile.visible and Vector2(tile.global_position.x - ember.global_position.x, tile.global_position.z - ember.global_position.z).length() < 1.1:
				tile.visible = false
				hit = true
				get_tree().create_timer(5.0).timeout.connect(func() -> void:
					if is_instance_valid(tile):       # (she may have left by then)
						tile.visible = true)
		if hit:
			falls_shell += 1
			Sfx.play("shatter", -5.0, 1.4)
			if once("shellfall"):
				tell("Flick: \"The sign said that would happen.\"")


# ====================================================================== the quiet hall: heavy above, lamp below

func _pan_make(at: Vector3) -> AnimatableBody3D:
	var b: AnimatableBody3D = mover(at, 1.75, 0.3)
	_part(b, MeshKit.column([[-0.34, 0.5, 0.5], [-0.22, 1.35, 1.35], [-0.10, 1.72, 1.72], [0.0, 1.74, 1.74], [0.005, 1.5, 1.5], [0.006, 0.01, 0.01]], 26), iron(), Vector3.ZERO)
	_part(b, MeshKit.ring(1.62, 1.62, Vector2(0.07, 0.05), 36, 6), brass(), Vector3(0, 0.02, 0))
	remove_from(b)
	return b


## The pans go from floor to floor: they belong to neither room.
func remove_from(b: Node3D) -> void:
	b.get_parent().remove_child(b)
	add_child(b)


func _quiet_hall() -> void:
	var r: Room = enter("quiet")
	r.back = Vector3(-28.0, MID + 0.3, -67.4)
	for at: Vector3 in [PAN_A, PAN_B]:
		_part(_root, MeshKit.ring(1.95, 1.95, Vector2(0.13, 0.10), 40, 7), brass(), at + Vector3(0, 0.02, 0))
		# the wheel over it
		for sx: float in [-1.0, 1.0]:
			_part(_root, MeshKit.tube(PackedVector3Array([at + Vector3(sx * 2.3, 0, -1.6), at + Vector3(sx * 1.6, 4.0, -0.8), at + Vector3(0, 5.5, 0)]), [0.20, 0.17, 0.14], 7), oak(), Vector3.ZERO)
	_part(_root, MeshKit.tube(PackedVector3Array([PAN_A + Vector3(0, 5.5, 0), PAN_B + Vector3(0, 5.5, 0)]), [0.13, 0.13], 7), oak(), Vector3.ZERO)
	for at: Vector3 in [PAN_A, PAN_B]:
		_part(_root, MeshKit.column([[-0.14, 0.55, 0.55], [-0.07, 0.40, 0.40], [0.07, 0.40, 0.40], [0.14, 0.55, 0.55]], 20), brass(), at + Vector3(0, 5.35, 0)).rotation.x = PI * 0.5
	var pts := PackedVector3Array()
	for i in 21:
		var a: float = PI * 0.5 + 0.5 + (TAU - 1.0) * i / 20.0
		pts.append(PAN_B + Vector3(cos(a) * 2.25, 0, sin(a) * 2.25))
	rail(pts, "bone")
	pan_a = _pan_make(PAN_A)
	pan_a.add_to_group("stand_here")
	enter("quiet")
	pan_b = _pan_make(PAN_B - Vector3(0, 9.0, 0))
	enter("quiet")
	lamp_a = lamp(Vector3.ZERO, "great", Color(0.66, 0.84, 1.0), 4.0, 13.0)
	lamp_a.get_parent().remove_child(lamp_a)
	pan_b.add_child(lamp_a)
	lamp_a.out.connect(_great_out.bind("lamp_a", "the graves"))
	_great_look(lamp_a)
	for k in 2:
		var ch := Node3D.new()
		add_child(ch)
		var list: Array = []
		for i in 58:
			list.append([MeshKit.ring(0.07, 0.10, Vector2(0.022, 0.022), 10, 5), Transform3D(Basis(Vector3.UP, (i % 2) * PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, -0.25 * i, 0))])
		_part(ch, bunch(list), iron(), Vector3.ZERO)
		ch.position = (PAN_A if k == 0 else PAN_B) + Vector3(0, 5.0, 0)
		_pan_chain.append(ch)
	lay_out("doorman", FoeDoorman.new(), bed_niche(r, 0.35), -1.2)
	draught(Vector3(-32.0, MID, -85.88))
	carving(Vector3(-32.0, MID, -80.4), 0.0, T_PANS)
	_light(Vector3(-32.0, MID + 4.8, -77.8), Color(0.72, 0.86, 1.0), 2.8, 18.0)
	_light(Vector3(-23, MID + 3.4, -71), Color(1.0, 0.82, 0.56), 2.0, 11.0)
	dress_room("quiet", 10, [r_spot(r, 0.35)])
	_say("quiet", "There are two holes in the floor, with a big wheel above each one. A bright white light shines up through one of them.")


func _tick_pans(delta: float) -> void:
	if pan_a == null:
		return
	var load_ := false
	var r: Raised = ally()
	if r != null and heavy(r) and Vector2(r.global_position.x - PAN_A.x, r.global_position.z - PAN_A.z).length() < 1.7 and absf(r.global_position.y - pan_a.global_position.y) < 0.9:
		load_ = true
	# one at a time: he will not go down with her standing on it
	var ember: EmberPlayer = player()
	if load_ and _pan <= 0.0 and Vector2(ember.global_position.x - PAN_A.x, ember.global_position.z - PAN_A.z).length() < 2.1 and absf(ember.global_position.y - MID) < 1.0:
		load_ = false
		if r.staying and hooked and once("polite"):
			tell("He looks at you and waits. Only one person can stand here at a time.")
	if load_ and not hooked and not _pan_told:
		_pan_told = true
		tell("The plate goes down a little and stops. Somewhere below, a loose chain hits the wall.")
	if not load_:
		_pan_told = false
	var want: float = 1.0 if load_ and hooked or done("lamp_a") else 0.0
	if _pan != want and GameState.message_text == "":
		var was: float = _pan
		_pan = move_toward(_pan, want, delta / 5.5)
		if int(was * 12.0) != int(_pan * 12.0):
			Sfx.play("stone", -14.0, 1.5)
	var k: float = smoothstep(0.0, 1.0, _pan)
	pan_a.global_position.y = MID - 9.0 * k
	pan_b.global_position.y = 9.0 * k
	_pan_chain[1].visible = hooked
	_pan_chain[0].visible = true
	_pan_chain[0].scale.y = clampf((5.0 + 9.0 * k) / 14.3, 0.1, 1.0)
	_pan_chain[1].scale.y = clampf((1.6 + 9.0 * (1.0 - k)) / 14.3, 0.1, 1.0)
	lamp_a.near = 5.2 if k > 0.9 else 0.0


# ====================================================================== the night garden

func _garden() -> void:
	var r: Room = enter("garden")
	r.back = Vector3(18.0, MID + 0.3, -48)
	# the light-lock: a door that cannot shut its eyes
	enter("well2")
	eye_lamp = lamp(Vector3(9.0, MID, -51.6), "stand", Color(1.0, 0.70, 0.36), 2.4, 8.0)
	eye_lamp.out.connect(func() -> void:
		if not done("garden_door"):
			mark("garden_door")
			eye_lamp.locked = true
			_move_door(door_garden, true)
			tell("The lamp goes out, and the door opens.\n---\nFlick: \"You just blew it out, like a birthday candle!\""))
	carving(Vector3(9.4, MID, -44.6), -1.9, "THE NIGHT GARDEN\n\nPlease put out the LAMP.", "Read the door-stone")
	draught(Vector3(6.8, MID, -53.6))
	door_garden = way_door("well2", "garden", true, 0.5)
	enter("garden")
	pond(PackedVector2Array([Vector2(24.4, -46.3), Vector2(27.0, -47.9), Vector2(31.0, -47.5), Vector2(33.2, -45.1), Vector2(32.0, -42.1), Vector2(28.0, -41.3), Vector2(25.2, -42.9)]), MID - 0.22, 1.0, Vector2.ZERO, "garden")
	for e: Array in [[23.6, -33.4, 1.1], [37.2, -36.2, 1.5], [38.4, -51.0, 1.1], [18.8, -53.6, 1.0], [30.4, -33.0, 1.2]]:
		_pale_tree(Vector3(e[0], MID, e[1]), e[2])
	var g := RandomNumberGenerator.new()
	g.seed = 77
	for i in 116:
		var a: float = g.randf() * TAU
		var f: float = sqrt(g.randf_range(0.12, 0.86))
		var e: Vector2 = Vector2(28, -44.5).lerp(r.edge(a), f)
		if absf(e.x - 28.0) < 2.0 and e.y < -51.0 or absf(e.y + 48.0) < 1.7 and e.x < 23.0 or Vector2(e.x - 28.6, e.y + 44.7).length() < 5.0:
			continue
		_flower(Vector3(e.x, MID, e.y), g)
	for p: Vector3 in [Vector3(23.4, MID, -54.2), Vector3(32.6, MID, -54.2), Vector3(21.2, MID, -39.2)]:
		l_beds.append(lamp(p, "stand", Color(1.0, 0.86, 0.58), 3.0, 9.0))
	l_beds[2].set_lit(false, true)
	hedges.clear()
	_hedge(P_GATE, true, true)
	_hedge(G_GATE, false, true)
	# an alcove in the south-west corner: two stone cheeks out from the wall, a lintel, and gold creeper across the front
	var nook := Vector3(19.45, MID, -35.95)
	var bay := StaticBody3D.new()
	bay.position = nook
	bay.rotation.y = -PI * 0.25
	_root.add_child(bay)
	for sx: float in [-1.0, 1.0]:
		_part(bay, MeshKit.round_box(Vector3(0.7, 4.0, 2.9), 0.09, 0.05, 3 + int(sx)), stone("bone"), Vector3(sx * 2.4, 2.0, 1.1))
		WorldProps.collider(bay, Vector3(0.7, 4.0, 2.9), Vector3(sx * 2.4, 2.0, 1.1))
		_part(bay, MeshKit.round_box(Vector3(0.95, 0.3, 3.1), 0.06, 0.04, 5), stone("bone"), Vector3(sx * 2.4, 0.15, 1.1))
	_part(bay, MeshKit.round_box(Vector3(5.9, 0.45, 3.1), 0.09, 0.05, 7), stone("bone"), Vector3(0, 4.2, 1.1))
	WorldProps.collider(bay, Vector3(5.9, 0.45, 3.1), Vector3(0, 4.2, 1.1))
	_hedge(nook, false, false, -PI * 0.25)
	var back: Vector3 = Vector3(-0.7071, 0, 0.7071)
	var along: Vector3 = Vector3(0.7071, 0, 0.7071)
	spill([nook + back * 1.0 + along * 0.9 + Vector3(0, 0.3, 0), nook + back * 1.15 + along * 0.3 + Vector3(0, 0.3, 0), nook + back * 1.0 - along * 0.3 + Vector3(0, 0.3, 0), nook + back * 1.15 - along * 0.9 + Vector3(0, 0.3, 0)], 5)
	draught(Vector3(37.0, MID, -45.6))
	carving(Vector3(24.0, MID, -37.2), 0.3, T_GARDEN)
	var it := Interactable.new("Look at the grave", 1.8, func() -> void: tell("This is a very small grave with a bone on it.\n\nGOOD DOG."))
	it.position = Vector3(37.4, MID + 0.6, -41.4)
	_root.add_child(it)
	_part(_root, MeshKit.round_box(Vector3(0.46, 0.56, 0.12), 0.06, 0.03), stone("bone"), Vector3(37.8, MID + 0.26, -41.4)).rotation.y = -1.3
	_light(Vector3(28, MID + 6.4, -44.5), Color(0.70, 0.66, 1.0), 2.8, 19.0)
	_light(Vector3(29, MID + 0.8, -44.5), Color(0.52, 0.80, 1.0), 1.4, 7.0)
	roots_in(r, 14, 3.4, 21)
	dress_room("garden", 9, [Vector3(18.6, 0, -35.1), Vector3(21.4, 0, -33.6), Vector3(17.0, 0, -38.0), Vector3(39, 0, -41.4)])
	_say("garden", "Someone has planted a garden down here, in the dark, and everything is growing.\n---\nFlick: \"Oh, this is so nice! I wonder who waters it.\"")
	_pack("garden", "garden", [["sexton", Vector3(35.4, MID + 0.1, -44.0)], ["m", Vector3(34, MID + 2.2, -37)]])


func _pale_tree(at: Vector3, s: float) -> void:
	var b := StaticBody3D.new()
	b.position = at
	_root.add_child(b)
	var bark_ := soft(Color(0.66, 0.62, 0.70))
	var leaf := soft(Color(0.78, 0.80, 0.94), 0.10)
	_part(b, MeshKit.tube(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0.1, 0.9, 0.05), Vector3(-0.08, 1.9, 0), Vector3(0.05, 2.9, 0.1)]), [0.30, 0.19, 0.15, 0.09], 9), bark_, Vector3.ZERO, Vector3.ONE * s)
	for k in 7:
		var a: float = k * 2.4 + at.x
		var o := Vector3(cos(a), 0, sin(a))
		var y: float = 1.9 + 0.16 * k
		var tip: Vector3 = o * (1.5 - 0.10 * k) + Vector3(0, y + 0.7, 0)
		_part(b, MeshKit.tube(MeshKit.bezier(Vector3(0, y - 0.2, 0), o * 0.5 + Vector3(0, y + 0.3, 0), o * 1.0 + Vector3(0, y + 0.8, 0), tip, 6), MeshKit.taper(7, Vector2(0.07, 0.07), Vector2(0.05, 0.05), 0.2, 0.01), 6), bark_, Vector3.ZERO, Vector3.ONE * s)
		# long pale leaves that hang
		for j in 5:
			var from: Vector3 = tip.lerp(o * 0.4 + Vector3(0, y, 0), 0.16 * j)
			_part(b, MeshKit.tube(MeshKit.bezier(from, from + Vector3(0.1 * sin(j * 2.0), -0.1, 0.1 * cos(j * 3.0)), from + Vector3(0, -0.45, 0.06), from + Vector3(0.08 * sin(j * 5.0), -0.95 - 0.15 * (j % 3), 0), 6), MeshKit.taper(7, Vector2(0.01, 0.01), Vector2(0.06, 0.012), 0.5), 5), leaf, Vector3.ZERO, Vector3.ONE * s)
	WorldProps.cyl(b, 0.28 * s, 2.4 * s)


func _flower(at: Vector3, g: RandomNumberGenerator) -> void:
	var stem := soft(Color(0.36, 0.44, 0.48))
	var tint: Color = [Color(0.86, 0.86, 1.0), Color(0.72, 0.80, 0.98), Color(0.92, 0.80, 0.94)][g.randi() % 3]
	var h: float = g.randf_range(0.25, 0.7)
	var hold := Node3D.new()
	hold.position = at
	hold.rotation.y = g.randf() * TAU
	_root.add_child(hold)
	_part(hold, WorldProps.mesh("us_leaves", func() -> Mesh:
		var list: Array = []
		for k in 5:
			var a: float = k * 1.26
			var o := Vector3(cos(a), 0, sin(a))
			list.append([MeshKit.tube(MeshKit.bezier(Vector3.ZERO, o * 0.08 + Vector3(0, 0.16, 0), o * 0.2 + Vector3(0, 0.22, 0), o * 0.34 + Vector3(0, 0.08, 0), 6), MeshKit.taper(7, Vector2(0.012, 0.012), Vector2(0.05, 0.01), 0.5), 5), Transform3D.IDENTITY])
		return bunch(list)), stem, Vector3.ZERO, Vector3.ONE * (0.7 + h * 0.6))
	_part(hold, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.03, h * 0.5, 0), Vector3(0, h, 0.02)]), [0.014, 0.011, 0.009], 5), stem, Vector3.ZERO)
	_part(hold, WorldProps.mesh("us_bloom", func() -> Mesh:
		var list: Array = []
		for k in 6:
			var a: float = k * TAU / 6.0
			var o := Vector3(cos(a), 0, sin(a))
			list.append([MeshKit.tube(MeshKit.bezier(Vector3.ZERO, o * 0.05 + Vector3(0, 0.05, 0), o * 0.10 + Vector3(0, 0.07, 0), o * 0.16 + Vector3(0, 0.03, 0), 5), MeshKit.taper(6, Vector2(0.012, 0.008), Vector2(0.036, 0.008), 0.55), 5), Transform3D.IDENTITY])
		return bunch(list)), soft(tint, 0.35), Vector3(0, h, 0.02))


## Creeper across a doorway. It rolls itself up to either side when it is suited.
func _hedge(at: Vector3, pale: bool, gate: bool, turn_: float = 0.0) -> void:
	var hold := Node3D.new()
	hold.position = at
	hold.rotation.y = turn_
	_root.add_child(hold)
	var body := StaticBody3D.new()
	hold.add_child(body)
	WorldProps.collider(body, Vector3(4.1, 3.8, 0.7), Vector3(0, 1.9, 0))
	var leaves: Array = []
	var c: Color = Color(0.80, 0.84, 1.0) if pale else Color(1.0, 0.76, 0.24)
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position.x = side * 2.1
		hold.add_child(half)
		var stems: Array = []
		var tufts: Array = []
		for k in 7:
			var y: float = 0.15 + k * 0.50
			var pts := PackedVector3Array()
			for s in 7:
				pts.append(Vector3(-side * 2.15 * s / 6.0, y + 0.22 * sin(s * 1.4 + k * 2.0), 0.18 * sin(s * 2.1 + k)))
			stems.append([MeshKit.tube(pts, MeshKit.taper(7, Vector2(0.07, 0.07), Vector2(0.06, 0.06), 0.2, 0.02), 6), Transform3D.IDENTITY])
			for s in range(1, 7):
				for m in 3:
					var a: float = m * 2.1 + s + k
					var d := Vector3(sin(a) * 0.5, cos(a), 0.7 * sin(a * 1.7 + 1.0))
					tufts.append([MeshKit.tube(MeshKit.bezier(pts[s], pts[s] + d * 0.10, pts[s] + d * 0.22, pts[s] + d * 0.34 + Vector3(0, -0.05, 0), 4), MeshKit.taper(5, Vector2(0.01, 0.01), Vector2(0.075, 0.014), 0.5), 5), Transform3D.IDENTITY])
		_part(half, bunch(stems), soft(Color(0.34, 0.32, 0.40) if pale else Color(0.46, 0.34, 0.14)), Vector3.ZERO)
		_part(half, bunch(tufts), soft(c, 0.12), Vector3.ZERO)
		leaves.append(half)
	hedges.append({"body": body, "leaves": leaves, "pale": pale, "gate": gate, "k": 0.0, "at": at})


## Whether any light falls on a point of the garden, and from what.
func lit_at(p: Vector3) -> bool:
	for l in l_beds:
		if l.lit and Vector2(l.position.x - p.x, l.position.z - p.z).length() < 7.6:
			return true
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	return egg != null and egg.global_position.distance_to(p) < 2.4


func _tick_garden(ember: EmberPlayer, delta: float) -> void:
	if not here in ["garden", "lantern", "well2"]:
		return
	for h: Dictionary in hedges:
		var at: Vector3 = h["at"]
		var want: float = 1.0 if (h["gate"] and done("lantern")) or lit_at(at) != bool(h["pale"]) else 0.0
		# (it never closes on her)
		if want == 0.0 and flat_dist(ember.global_position, at) < 1.5 and absf(ember.global_position.y - at.y) < 3.0:
			want = maxf(want, float(h["k"]))
		var k: float = move_toward(float(h["k"]), want, delta * 1.1)
		if k != float(h["k"]):
			if float(h["k"]) in [0.0, 1.0]:
				Sfx.play("rustle", -6.0, 0.8)
			h["k"] = k
			for half: Node3D in h["leaves"]:
				half.scale = Vector3(1.0 - 0.90 * k, 1.0, 1.0 + 0.5 * k)
			(h["body"] as StaticBody3D).collision_layer = 0 if k > 0.75 else 1


# ====================================================================== the lantern room

func _lantern_room() -> void:
	var r: Room = enter("lantern")
	r.back = Vector3(28.0, MID + 0.3, -68.0)
	_shadow_mat = StandardMaterial3D.new()
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mat.albedo_color = Color(0.10, 0.03, 0.05, 0.8)
	_shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# the wall they were painted on
	var sc := StaticBody3D.new()
	_root.add_child(sc)
	_part(sc, MeshKit.round_box(Vector3(14.8, 4.5, 0.4), 0.05, 0.02), soft(Color(0.92, 0.84, 0.66), 0.10), Vector3(28, MID + 2.35, SCREEN - 0.24))
	WorldProps.collider(sc, Vector3(14.8, 4.8, 0.5), Vector3(28, MID + 2.4, SCREEN - 0.28))
	for y: float in [0.16, 4.62]:
		_part(sc, MeshKit.round_box(Vector3(15.3, 0.30, 0.66), 0.05, 0.03), stone("brick"), Vector3(28, MID + y, SCREEN - 0.2))
	_part(sc, MeshKit.round_box(Vector3(14.4, 0.08, 0.03), 0.01), soft(Color(0.50, 0.30, 0.20)), Vector3(28, MID + 0.55, SCREEN - 0.02))
	var s := 1.1
	var goals: Array = []
	for e: Array in [["girl", 22.2, Vector2(0.365, 1.86)], ["baker", 27.8, Vector2(0.377, 1.06)], ["porter", 32.8, Vector2(0.255, 0.74)]]:
		var f := UnderStairFolk.new(e[0], 0.0, true)
		f.position = Vector3(float(e[1]), MID + 0.55, SCREEN + 0.03)
		f.scale = Vector3(s, s, 0.03)
		_root.add_child(f)
		var hand: Vector2 = e[2]
		goals.append(Vector2(float(e[1]) + hand.x * s, 0.55 + hand.y * s))
	girl_light = _part(_root, MeshKit.gem(8, 0.5, 0.9, 0.9, 0.2), glow_mat("girl", Color(1.0, 0.74, 0.32), 1.8), Vector3((goals[0] as Vector2).x, MID + (goals[0] as Vector2).y, SCREEN + 0.05), Vector3(0.34, 0.34, 0.03))
	girl_light.visible = false
	# the things themselves, on their stands. Where each stands is worked out from where its shadow has to fall
	var lamp_at := Vector2(STOPS[FIT.x], HIGHS[FIT.y])
	var shapes: Array = [_poly_lantern(), _poly_peel(), _poly_spade()]
	for k in 3:
		var z: float = [-81.0, -82.0, -80.2][k]
		var t: float = (SCREEN - TRACK) / (z - TRACK)
		var at: Vector2 = lamp_at + ((goals[k] as Vector2) - lamp_at) / t
		var hold := StaticBody3D.new()
		hold.position = Vector3(at.x, MID, z)
		_root.add_child(hold)
		_part(hold, MeshKit.column([[0.0, 0.34, 0.34], [0.08, 0.30, 0.30], [0.14, 0.07, 0.07], [at.y - float([0.25, 0.58, 0.36][k]), 0.04, 0.04]], 12), iron(), Vector3.ZERO)
		WorldProps.cyl(hold, 0.24, 1.6)
		var mat: ShaderMaterial = [brass(), oak(), steel()][k]
		for poly: PackedVector2Array in shapes[k]:
			var m := _part(hold, _plate_mesh(poly, 0.05), mat, Vector3(0, at.y, 0))
			m.name = "Thing"
		var mi := _part(_root, ArrayMesh.new(), _shadow_mat, Vector3.ZERO)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_casts.append({"polys": shapes[k], "at": Vector3(at.x, at.y, z), "mi": mi})
	# the track and the lantern on it
	for zz: float in [-0.22, 0.22]:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(22.0, MID + 0.07, TRACK + zz), Vector3(33.4, MID + 0.07, TRACK + zz)]), [0.05, 0.05], 5), iron(), Vector3.ZERO)
	for k in 12:
		_part(_root, MeshKit.round_box(Vector3(0.18, 0.06, 0.9), 0.02), oak(), Vector3(22.2 + k, MID + 0.03, TRACK))
	cart = Node3D.new()
	_root.add_child(cart)
	_part(cart, MeshKit.round_box(Vector3(0.7, 0.18, 0.6), 0.04, 0.02), oak(), Vector3(0, 0.24, 0))
	_part(cart, MeshKit.column([[0.3, 0.05, 0.05], [2.9, 0.035, 0.035]], 8), iron(), Vector3(0, 0, 0.1))
	var head_ := Node3D.new()
	head_.name = "Head"
	cart.add_child(head_)
	_part(head_, MeshKit.column([[-0.20, 0.13, 0.13], [-0.16, 0.15, 0.15], [-0.14, 0.11, 0.11]], 6), brass(), Vector3.ZERO)
	_part(head_, MeshKit.column([[0.14, 0.14, 0.14], [0.17, 0.15, 0.15], [0.28, 0.03, 0.03]], 6), brass(), Vector3.ZERO)
	_part(head_, _ball, glow_mat("bulb", Color(1.0, 0.86, 0.55), 1.8), Vector3.ZERO, Vector3.ONE * 0.10)
	_light(Vector3(0, 0.1, -0.5), Color(1.0, 0.82, 0.52), 2.6, 12.0, head_)
	wash_lamp = lamp(Vector3(26.0, MID, -84.6), "stand", Color(1.0, 0.90, 0.70), 3.4, 11.0)
	wash_lamp.out.connect(func() -> void:
		if once("wash"):
			tell("Now only the small lantern is burning. You can see sharp black shadows on the far wall.")
	)
	lever_x = lever(Vector3(25.0, MID, -73.0), PI, "Push the lantern along", func() -> void: _push(Vector2i(1, 0)))[0]
	lever_y = lever(Vector3(31.0, MID, -73.0), PI, "Wind the lantern up or down", func() -> void: _push(Vector2i(0, 1)))[0]
	carving(Vector3(20.4, MID, -72.4), 0.6, T_LANTERN)
	draught(Vector3(36.4, MID, -73.6))
	_cart_at = Vector2(STOPS[0], HIGHS[0])
	_cast_all()
	door_arbour = way_door("lantern", "arbour", true, 0.5)
	_light(Vector3(28, MID + 5.4, -71), Color(1.0, 0.62, 0.42), 1.8, 14.0)
	dress_room("lantern", 9, [Vector3(28, 0, -88), Vector3(24, 0, -88), Vector3(32, 0, -88), Vector3(36, 0, -86), Vector3(20, 0, -86)])
	_say("lantern", "Three people are painted on the wall. They are holding out their hands, but the hands are empty.")
	_pack("lantern", "lantern", [["g", Vector3(21.6, MID + 0.1, -76.6)], ["g", Vector3(34.4, MID + 0.1, -70.6)]])


static func _poly_lantern() -> Array:
	return [PackedVector2Array([Vector2(-0.10, -0.20), Vector2(0.10, -0.20), Vector2(0.13, 0.08), Vector2(0.05, 0.18), Vector2(-0.05, 0.18), Vector2(-0.13, 0.08)]), PackedVector2Array([Vector2(-0.02, 0.18), Vector2(0.02, 0.18), Vector2(0.02, 0.27), Vector2(-0.02, 0.27)]), PackedVector2Array([Vector2(-0.14, -0.25), Vector2(0.14, -0.25), Vector2(0.14, -0.20), Vector2(-0.14, -0.20)])]


static func _poly_peel() -> Array:
	return [PackedVector2Array([Vector2(-0.018, -0.62), Vector2(0.018, -0.62), Vector2(0.018, 0.42), Vector2(-0.018, 0.42)]), PackedVector2Array([Vector2(-0.12, 0.42), Vector2(0.12, 0.42), Vector2(0.14, 0.62), Vector2(0.10, 0.76), Vector2(-0.10, 0.76), Vector2(-0.14, 0.62)])]


static func _poly_spade() -> Array:
	return [PackedVector2Array([Vector2(-0.016, -0.12), Vector2(0.016, -0.12), Vector2(0.016, 0.44), Vector2(-0.016, 0.44)]), PackedVector2Array([Vector2(-0.08, 0.44), Vector2(0.08, 0.44), Vector2(0.08, 0.48), Vector2(-0.08, 0.48)]), PackedVector2Array([Vector2(-0.10, -0.12), Vector2(-0.09, -0.32), Vector2(0.0, -0.40), Vector2(0.09, -0.32), Vector2(0.10, -0.12)])]


## The shadows: every corner of every thing, thrown from the lantern on to the wall.
func _cast_all() -> void:
	cart.position = Vector3(_cart_at.x, MID, TRACK)
	(cart.get_node("Head") as Node3D).position.y = _cart_at.y
	var from := Vector3(_cart_at.x, _cart_at.y, TRACK)
	for c: Dictionary in _casts:
		var at: Vector3 = c["at"]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for poly: PackedVector2Array in c["polys"]:
			for i in Geometry2D.triangulate_polygon(poly):
				var p := Vector3(at.x + poly[i].x, at.y + poly[i].y, at.z)
				var t: float = (SCREEN - TRACK) / (p.z - TRACK)
				var q: Vector3 = from + (p - from) * t
				st.set_normal(Vector3.BACK)
				st.add_vertex(Vector3(q.x, MID + q.y, SCREEN + 0.075))
		(c["mi"] as MeshInstance3D).mesh = st.commit()


## Where the middle of a shadow falls, for tests: (x, height).
func shadow_of(k: int) -> Vector2:
	var at: Vector3 = _casts[k]["at"]
	var t: float = (SCREEN - TRACK) / (at.z - TRACK)
	return _cart_at + (Vector2(at.x, at.y) - _cart_at) * t


var _dir := Vector2i(1, 1)

func _push(way: Vector2i) -> void:
	if done("lantern"):
		return
	if way.x != 0:
		if stop.x + _dir.x < 0 or stop.x + _dir.x >= STOPS.size():
			_dir.x = -_dir.x
		stop.x += _dir.x
	else:
		if stop.y + _dir.y < 0 or stop.y + _dir.y >= HIGHS.size():
			_dir.y = -_dir.y
		stop.y += _dir.y
	Sfx.play("stone", -10.0, 1.7)
	_fit_t = 0.0


func _tick_lantern(delta: float) -> void:
	if here != "lantern":
		return
	var want := Vector2(STOPS[stop.x], HIGHS[stop.y])
	if _cart_at != want:
		_cart_at = _cart_at.move_toward(want, delta * 2.4)
		_cast_all()
	if stop == FIT and _cart_at == want and wash_lamp.lit and GameState.message_text == "" and once("washed_out"):
		tell("For a moment you see faint shadows in the painted hands, but the big lamp is too bright.\n---\nFlick: \"Something was there! But it's so bright in here.\"")
	var a: float = move_toward(_shadow_mat.albedo_color.a, 0.05 if wash_lamp.lit else 0.84, delta * 1.5)
	_shadow_mat.albedo_color.a = a
	if done("lantern"):
		return
	if stop == FIT and _cart_at == want and not wash_lamp.lit:
		_fit_t += delta
		if _fit_t > 0.9:
			mark("lantern")
			girl_light.visible = true
			wash_lamp.locked = true
			_move_door(door_arbour, true)
			Sfx.play("item", -8.0, 1.0)
			tell("Now all of the painted hands are full.\n\nThe lantern in the painted girl's hand starts to glow, and a door opens in the east wall.")


# ====================================================================== the arbour: the garden lamp

func _arbour() -> void:
	var r: Room = enter("arbour")
	r.back = Vector3(43.4, MID + 0.3, -75)
	lamp_c = lamp(Vector3(49.6, MID, -75), "great", Color(1.0, 0.80, 0.42), 4.2, 13.0)
	lamp_c.out.connect(_great_out.bind("lamp_c", "the garden"))
	for k in 8:
		var a: float = TAU * k / 8.0 + 0.39
		var o := Vector3(cos(a) * 4.7, 0, sin(a) * 4.7)
		if absf(angle_difference(a, PI)) < 0.45:
			continue
		var foot: Vector3 = Vector3(49, MID, -75) + o
		var hoop_: PackedVector3Array = MeshKit.bezier(foot, foot + Vector3(0, 2.6, 0), foot - o * 0.3 + Vector3(0, 4.4, 0), Vector3(49, MID + 5.0, -75), 17)
		_part(_root, MeshKit.tube(hoop_, _same(0.09, 18), 6), oak(), Vector3.ZERO)
		var list: Array = []
		var g := RandomNumberGenerator.new()
		g.seed = k
		for j in 40:
			var p: Vector3 = hoop_[j % 17].lerp(hoop_[j % 17 + 1], g.randf())
			var d := Vector3(g.randf_range(-1, 1), g.randf_range(-0.6, 0.8), g.randf_range(-1, 1)).normalized()
			list.append([MeshKit.tube(MeshKit.bezier(p, p + d * 0.1, p + d * 0.24, p + d * 0.36 + Vector3(0, -0.08, 0), 4), MeshKit.taper(5, Vector2(0.01, 0.01), Vector2(0.08, 0.016), 0.5), 5), Transform3D.IDENTITY])
		_part(_root, bunch(list), soft(Color(0.90, 0.70, 0.30), 0.06), Vector3.ZERO)
	var g2 := RandomNumberGenerator.new()
	g2.seed = 5
	for i in 22:
		var a: float = g2.randf() * TAU
		_flower(Vector3(49 + cos(a) * g2.randf_range(2.6, 5.6), MID, -75 + sin(a) * g2.randf_range(2.6, 5.4)), g2)
	for e: Array in [[1.57, 0.0], [4.71, 0.0]]:          # (between the feet of the hoops)
		var at: Vector2 = r.edge(e[0], -1.5)
		tomb(Vector3(at.x, MID, at.y), e[1], "bone", "baker" if float(e[0]) < 3.0 else "widow")
	draught(Vector3(45.4, MID, -78.2))
	_great_look(lamp_c)
	_light(Vector3(49, MID + 4.6, -75), Color(0.76, 0.70, 1.0), 1.4, 9.0)
	dress_room("arbour", 4)
	_say("arbour", "Two people are lying in the garden, trying to sleep. There is a huge lamp between them.")


func _great_look(l: Lamp) -> void:
	_great.append(l)
	var it := Interactable.new("Look at the great lamp", 2.6, func() -> void:
		tell("This lamp has been burning for nine hundred years.\n\nStand close to it with a full breath, and tap {breath} to blow it out." if l.lit else "The lamp is out. Someone nearby is snoring quietly."))
	it.position = Vector3(0, 1.0, 0)
	l.add_child(it)


## One of the four great lamps is out, for good.
func _great_out(id: String, name_: String) -> void:
	if done(id):
		return
	mark(id)
	thank()
	for l in _great:
		if not l.lit:
			l.locked = true
	_dim()
	GameState.heal_full()
	var n: int = lamps_out()
	tell("The big lamp of %s goes out.%s\n---\n%s" % [name_, "\n\nAll around you, people turn over and go to sleep." if n == 1 else "", ["", "Far below, on the big door, the first of four small lights goes dark.", "Two of the four lights on the big door are dark now. There are two more.\n---\nFlick, very quietly: \"I think they're saying thank you.\"", "Three of the lights on the big door are dark now. There is only one left.", "Far below, the last light goes dark, and something heavy sinks into the floor.\n---\nFlick: \"That was the big door, all the way at the bottom. It's open now.\""][n]])
	if n == 4:
		_move_door(great_door, true)
		GameState.set_objective("Go down to the Long Sleep, and see to the last light")


## Every great lamp that goes out takes a share of the small ones with it.
func _dim() -> void:
	for k in 4:
		_door_lamps[k].set_lit(not done(["lamp_c", "lamp_b", "lamp_a", "lamp_d"][k]), true)
	var k: float = 1.0 - 0.22 * lamps_out()
	for w: String in ["well", "bone", "chapel", "canal", "bier"]:
		bark(w).set_shader_parameter("alight", k)


func _restore_niches() -> void:
	if done("k2"):
		_slide_lid(true)
	if done("narrow"):
		_set_door(narrow, true)
	if done("shell"):
		_lift_cage(shell_cage, true)
		chest_k4._inter.enabled = not done("k4")
	hooked = done("hook")
	if done("lamp_a"):
		lamp_a.set_lit(false, true)
		lamp_a.locked = true
		_pan = 1.0
	if done("garden_door"):
		eye_lamp.set_lit(false, true)
		eye_lamp.locked = true
		_set_door(door_garden, true)
	if done("lantern"):
		stop = FIT
		_cart_at = Vector2(STOPS[FIT.x], HIGHS[FIT.y])
		_cast_all()
		girl_light.visible = true
		wash_lamp.set_lit(false, true)
		wash_lamp.locked = true
		_set_door(door_arbour, true)
	if done("lamp_c"):
		lamp_c.set_lit(false, true)
		lamp_c.locked = true
	_dim()
