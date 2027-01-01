class_name UnderStairWorks
extends UnderStairNiches
## The Under-Stair, y 0. East, in black brick: the Bell-works (three bells and a floor to be read by ear, key 3) and the
## Moulding Room. South: the Bearers' Court (mid-boss) and the Cradle (THE SECOND BREATH). West, in green tile: the
## Drowned Chapel (a procession to be put right), the Vestry (three at once: the CHAPEL lamp), and the Scale House under the Quiet Hall.

const GRID := Vector2(20.8, -54.0)          # the corner of the ringing floor, six slabs by five
const CELL := 2.4
const HOLLOW := Vector2i(4, 1)              # the slab with nothing under it but a key
# (the first stands clear of the door from the stair; where it stands, the first two circles still cross on two slabs)
const BELLS: Array[Vector3] = [Vector3(18.7, 0, -43.0), Vector3(37.4, 0, -48.0), Vector3(28.0, 0, -39.9)]
const RING_LIFE := 26.0
const BIER := Vector3(0, 0, -16.8)
const PULL := Vector3(-8.7, 3.35, -44.0)     # the ledge with the chapel's bell-pull: a leap from the stair
const PLACES: Array[float] = [-33.0, -30.4, -27.8, -25.2]
const ORDER: Array[String] = ["child", "baker", "dog", "widow"]

const T_BELLS := "THE SOUNDING FLOOR\n\nThere is water under all of it, except one place.\nThe three bells agree on where that is.\n\nThe iron is thin. PLEASE DO NOT JUMP."
const T_CRACKED := "The south bell fell down one cold winter, and nobody has ever repaired it."
const T_MOULD := "The bell makers wrote this in their book:\n\n\"We made the big bell for the tower today. She came to watch. She said it was the best sound anyone had ever made, and that she would always come back when she heard it.\"\n---\n\"So we ring it every morning.\""
const T_BIER := "THE BEARERS\n\nFor Alderman Pym."
const T_CRADLE := "THIS BELONGS TO HER. She left it here before she climbed the stairs.\n\nTAP to use the breath on yourself.\nHOLD to give it to someone else.\nThere is only one breath, but it comes back.\n---\nSomeone has added:\n\nIt also blows out candles."
const T_ORDER := "THE ORDER OF THE LINE\n\nThe child goes first.\nThe dog goes behind the one who feeds it.\nThe baker does not stand next to the widow.\nThe ringer goes last.\n---\nThe front of the line is at the altar."
const T_VESTRY := "THREE MUST STAND HERE TO OPEN THE CAGE\n\nONE WHO IS ALIVE.\nONE WHO IS DEAD.\nAND ONE WHO IS NOT BORN YET."
const T_SCALES := "THE SCALE HOUSE"

# bell-works
var lock_works: StaticBody3D
var slabs: Array = []                 # {body, mesh, at, col, row, gone}
var bells: Array = []                 # Struck
var b_bell: Broken
var rings_out: Array = []             # {i, mi, t, r}
var _jump_was := 0
var _ring_mat: ShaderMaterial
# bearers and the cradle
var lock_bier: StaticBody3D
var bier_in: StaticBody3D
var bearers: UnderStairBearers
var bier_state := 0
var chest_breath: Chest
var cradle_gate: StaticBody3D
var cradle_plate: Plate
var _cradle_shut := false
# chapel
var chapel_gate: StaticBody3D
var pull_it: Interactable
var place_plates: Array[Plate] = []
var placed: Array[String] = ["", "", "", ""]
var _standing: Array = [null, null, null, null]
var _who_is_up := ""
var vestry_door: StaticBody3D
# vestry
var v_live: Plate
var v_dead: Plate
var v_egg: Plate
var lamp_b: Lamp
var v_cage: Node3D
var _three_t := 0.0
# scale house
var hook_it: Interactable
var scale_door: StaticBody3D
var scale_it: Interactable


func _build_works() -> void:
	_bellworks()
	_moulding()
	_bearers_court()
	_cradle()
	_chapel()
	_vestry()
	_scales()


# ====================================================================== the bell-works

func slab_at(col: int, row: int) -> Vector3:
	return Vector3(GRID.x + (col + 0.5) * CELL, 0, GRID.y + (row + 0.5) * CELL)


func _bellworks() -> void:
	var r: Room = enter("works")
	r.back = Vector3(28.0, 0.3, -55.4)          # by the Moulding Room's door: that is the way she comes in
	for col in 6:
		for row in 5:
			var at: Vector3 = slab_at(col, row)
			var b := StaticBody3D.new()
			b.position = at
			_root.add_child(b)
			var m := _part(b, MeshKit.round_box(Vector3(CELL - 0.06, 0.34, CELL - 0.06), 0.05, 0.02, col * 5 + row), soft([Color(0.33, 0.34, 0.38), Color(0.29, 0.30, 0.34), Color(0.36, 0.35, 0.37)][(col * 2 + row) % 3]), Vector3(0, -0.17, 0))
			for k in 4:
				_part(m, _ball, soft(Color(0.62, 0.36, 0.20)), Vector3((-1.0 if k < 2 else 1.0) * 1.02, 0.17, (-1.0 if k % 2 == 0 else 1.0) * 1.02), Vector3(0.05, 0.025, 0.05))
			WorldProps.collider(b, Vector3(CELL, 0.34, CELL), Vector3(0, -0.17, 0))
			slabs.append({"body": b, "mesh": m, "at": at, "col": col, "row": row, "gone": false})
	for i in 7:           # the iron it lies on
		_part(_root, MeshKit.round_box(Vector3(0.16, 0.3, 12.2), 0.02), iron(), Vector3(GRID.x + i * CELL, -0.52, -48))
	for i in 6:
		_part(_root, MeshKit.round_box(Vector3(14.6, 0.3, 0.16), 0.02), iron(), Vector3(28, -0.56, GRID.y + i * CELL))
	_ring_mat = glow_mat("echo", Color(0.45, 0.90, 1.0), 1.8)
	for i in 3:
		var hold := Struck.new()
		hold.position = BELLS[i]
		_root.add_child(hold)
		var side := Vector3(0, 0, 1) if i < 2 else Vector3(1, 0, 0)
		for s: float in [-1.0, 1.0]:
			_part(hold, MeshKit.tube(PackedVector3Array([side * s * 1.05, side * s * 0.95 + Vector3(0, 1.5, 0), side * s * 0.75 + Vector3(0, 2.9, 0)]), [0.14, 0.11, 0.10], 7), oak(), Vector3.ZERO)
		_part(hold, MeshKit.tube(PackedVector3Array([-side * 0.95 + Vector3(0, 2.85, 0), side * 0.95 + Vector3(0, 2.85, 0)]), [0.12, 0.12], 7), oak(), Vector3.ZERO)
		if i < 2:
			_part(hold, _bell_mesh(), brass(), Vector3(0, 1.0, 0), Vector3.ONE * (0.95 + 0.15 * i))
			_part(hold, _ball, iron(), Vector3(0, 0.98, 0), Vector3.ONE * 0.12)
			WorldProps.collider(hold, Vector3(1.0, 1.9, 1.0), Vector3(0, 1.4, 0))
		hold.struck.connect(_ring.bind(i))
		bells.append(hold)
	b_bell = broken("bell", BELLS[2])
	b_bell.centre = Vector3(0, 1.5, 0)
	b_bell.reach = 9.0
	for k in 6:          # a bell in staves, so that it can come to bits
		var a: float = k * TAU / 6.0
		var prof: Array = [[-0.05, 0.62], [0.12, 0.56], [0.5, 0.42], [1.0, 0.34], [1.35, 0.26], [1.5, 0.10]]
		var ps := PackedVector3Array()
		var idx := PackedInt32Array()
		var uvs := PackedVector2Array()
		for q: Array in prof:
			for j in 4:
				var aa: float = a + TAU / 18.0 * j
				ps.append(Vector3(cos(aa) * float(q[1]), float(q[0]), sin(aa) * float(q[1])))
				uvs.append(Vector2(j / 3.0, float(q[0]) / 1.5))
		for y in 5:
			for j in 3:
				var p0: int = y * 4 + j
				idx.append_array(PackedInt32Array([p0, p0 + 4, p0 + 1, p0 + 1, p0 + 4, p0 + 5]))
		_face(ps, idx, Vector3(0, 0.6, 0), false)
		piece(b_bell, MeshKit.build(ps, uvs, idx), _mat("bellmetal", func() -> ShaderMaterial: return Mats.toon(Color(0.66, 0.42, 0.14), {"color2": Color(0.92, 0.68, 0.28), "gradient": 1.0, "outline": 0.0, "spec": 0.9, "double_sided": true})), Vector3(0, 1.05, 0))
	heap(Vector3(0, 0, 0.1), 0.7, 5, 12, "works", false, b_bell.ruin)
	b_bell.mended.connect(func(on: bool) -> void:
		(bells[2] as Struck).get_node("Feel").set_deferred("disabled", not on))
	var feel: CollisionShape3D = WorldProps.collider(bells[2], Vector3(1.0, 1.9, 1.0), Vector3(0, 1.4, 0))
	feel.name = "Feel"
	feel.disabled = true
	carving(Vector3(18.6, 0, -51.8), 1.2, T_BELLS)
	carving(Vector3(31.0, 0, -39.4), PI - 0.3, T_CRACKED, "Read the tag")
	_light(Vector3(28, 5.4, -48), Color(1.0, 0.70, 0.42), 2.2, 15.0)
	_light(Vector3(28, -3.0, -48), Color(0.40, 0.80, 0.86), 1.6, 12.0)
	dress_room("works", 9, [Vector3(28, 0, -38), Vector3(17, 0, -43), Vector3(17, 0, -48), Vector3(39, 0, -48)])
	_say("works", "This floor is made of black iron squares, and you can hear water under it.")
	_pack("works", "works", [["c", Vector3(24, 0.3, -56.2)], ["c", Vector3(33, 0.3, -56.0)]])


func _bell_mesh() -> Mesh:
	return WorldProps.mesh("us_bell", func() -> Mesh: return MeshKit.column([[-0.05, 0.66, 0.66], [0.02, 0.62, 0.62], [0.14, 0.52, 0.52], [0.5, 0.40, 0.40], [1.0, 0.33, 0.33], [1.35, 0.25, 0.25], [1.5, 0.10, 0.10], [1.62, 0.07, 0.07], [1.72, 0.10, 0.10], [1.80, 0.02, 0.02]], 22))


func hollow_from(i: int) -> float:
	var h: Vector3 = slab_at(HOLLOW.x, HOLLOW.y)
	return Vector2(h.x - BELLS[i].x, h.z - BELLS[i].z).length()


## A bell is struck: a ring runs out over the floor, and stops where the sound came back from.
func _ring(i: int) -> void:
	if i == 2 and not b_bell.on:
		return
	Sfx.play("bell", -5.0, [1.0, 1.25, 0.8][i])
	for e: Dictionary in rings_out:
		if e["i"] == i:
			(e["mi"] as Node).queue_free()
			rings_out.erase(e)
			break
	var mi := _part(_root, ArrayMesh.new(), _ring_mat, BELLS[i] + Vector3(0, 0.03, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rings_out.append({"i": i, "mi": mi, "t": 0.0, "r": 0.0, "far": hollow_from(i)})


func _tick_rings(ember: EmberPlayer, delta: float) -> void:
	for e: Dictionary in rings_out.duplicate():
		e["t"] = float(e["t"]) + delta
		var t: float = e["t"]
		var rad: float = minf(t * 6.0, e["far"])
		if rad != float(e["r"]):
			if rad == float(e["far"]):
				Sfx.play("bell", -13.0, 0.5)
			e["r"] = rad
			# only as much of the circle as has floor under it
			var pts := PackedVector3Array()
			var list: Array = []
			for k in 97:
				var a: float = TAU * k / 96.0
				var p := Vector3(cos(a) * rad, 0, sin(a) * rad)
				var w: Vector3 = p + BELLS[int(e["i"])]
				if absf(w.x - 28.0) < 9.6 and absf(w.z + 48.0) < 9.6:
					pts.append(p)
				elif pts.size() > 1:
					list.append(pts)
					pts = PackedVector3Array()
				else:
					pts = PackedVector3Array()
			if pts.size() > 1:
				list.append(pts)
			var parts: Array = []
			for l: PackedVector3Array in list:
				parts.append([MeshKit.tube(l, _same2(Vector2(0.07, 0.025), l.size()), 5, Vector3.UP), Transform3D.IDENTITY])
			if not parts.is_empty():
				(e["mi"] as MeshInstance3D).mesh = bunch(parts)
		if t > RING_LIFE:
			(e["mi"] as Node).queue_free()
			rings_out.erase(e)
		elif t > RING_LIFE - 4.0:
			(e["mi"] as Node3D).visible = fmod(t, 0.5) < 0.32
	# a leap, and the blade straight down
	if ember.jump_attack == 2 and _jump_was != 2 and here == "works":
		var p: Vector3 = ember.global_position + ember.global_basis.z * 0.25
		for s: Dictionary in slabs:
			var at: Vector3 = s["at"]
			if not s["gone"] and absf(p.x - at.x) <= CELL * 0.5 and absf(p.z - at.z) <= CELL * 0.5 and absf(p.y) < 0.6:
				_break_slab(s)
				break
	_jump_was = ember.jump_attack


func _break_slab(s: Dictionary) -> void:
	var right: bool = Vector2i(s["col"], s["row"]) == HOLLOW
	if right and done("k3"):
		return
	s["gone"] = true
	(s["mesh"] as Node3D).visible = false
	Sfx.play("shatter", -2.0, 0.7)
	var p: CPUParticles3D = FoeKit.motes(Color(0.5, 0.5, 0.55), 40, 4.0, 0.2, 0.9)
	p.position = (s["at"] as Vector3) + Vector3(0, 0.1, 0)
	p.one_shot = true
	_root.add_child(p)
	p.restart()
	if right:
		_hollow_open(s)
		give_key("k3")
		tell("The square breaks, and there is no water under it. There is a stone box with a key in it.\n\nYou found a SMALL KEY.")
	else:
		for c in (s["body"] as Node).get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).set_deferred("disabled", true)
		_wrong_slabs += 1
		if once("slab"):
			tell("Flick: \"Wrong square! Now I'm all wet!\"")
		elif _wrong_slabs % 2 == 0:
			_after_quench = true


var _wrong_slabs := 0
var _after_quench := false

## On the bank of the quench, after a second wrong guess (and every other one after that).
func _tick_wet(ember: EmberPlayer) -> void:
	if _after_quench and here == "quench" and ember.is_on_floor() and GameState.message_text == "":
		_after_quench = false
		tell("Flick: \"I don't want to guess anymore. I hate getting wet.\"" if b_bell.on or done("k3") else "Flick: \"I'm all wet AGAIN! That's not fair!\"")


func _hollow_open(s: Dictionary) -> void:
	(s["mesh"] as Node3D).visible = false
	var b: Node3D = s["body"]
	_part(b, MeshKit.round_box(Vector3(CELL - 0.1, 0.2, CELL - 0.1), 0.03), stone("bone"), Vector3(0, -0.20, 0))
	for sx: float in [-1.0, 1.0]:
		_part(b, MeshKit.round_box(Vector3(0.18, 0.3, CELL - 0.1), 0.03, 0.03), stone("bone"), Vector3(sx * 1.05, -0.12, 0))
		_part(b, MeshKit.round_box(Vector3(CELL - 0.1, 0.3, 0.18), 0.03, 0.03), stone("bone"), Vector3(0, -0.12, sx * 1.05))


# ====================================================================== the moulding room

func _moulding() -> void:
	var r: Room = enter("mould")
	r.back = Vector3(28, 0.3, -68.0)
	# the ninth pour, still in the ground, mouth up
	_part(_root, MeshKit.column([[0.0, 3.2, 3.2], [0.5, 3.0, 3.0], [0.75, 2.7, 2.7], [0.55, 2.3, 2.3], [0.1, 1.9, 1.9]], 30), stone("works"), Vector3(27, 0, -75))
	_part(_root, MeshKit.column([[0.0, 1.5, 1.5], [0.9, 1.9, 1.9], [1.15, 2.05, 2.05], [1.2, 1.95, 1.95], [0.9, 1.75, 1.75], [0.3, 1.2, 1.2], [0.28, 0.01, 0.01]], 30), brass(), Vector3(27, 0.2, -75))
	var pit := StaticBody3D.new()
	_root.add_child(pit)
	WorldProps.cyl(pit, 2.9, 1.0, Vector3(27, 0, -75))
	# the kiln, with something on top of it
	var kiln := StaticBody3D.new()
	kiln.position = Vector3(34.6, 0, -78.0)
	_root.add_child(kiln)
	_part(kiln, MeshKit.column([[0.0, 2.4, 2.4], [0.4, 2.15, 2.15], [3.2, 2.0, 2.0], [4.3, 1.95, 1.95], [4.6, 2.1, 2.1], [4.62, 0.01, 0.01]], 18), stone("brick"), Vector3.ZERO)
	WorldProps.cyl(kiln, 2.05, 4.6)
	_part(kiln, _plate_mesh(arch_poly(1.0, 0.5, 1.0), 0.1), glow_mat("kiln", Color(1.0, 0.42, 0.12), 1.6), Vector3(-1.62, 0.35, 1.36), Vector3.ONE, Vector3(0, -0.87, 0))
	_light(Vector3(32.0, 1.6, -75.8), Color(1.0, 0.50, 0.20), 2.4, 7.0)
	var shard := Chest.new("understair_shard", "In a box of sand, you find an EMBER SHARD.")
	shard.position = Vector3(35.2, 4.62, -78.8)
	shard.rotation.y = -0.6
	_root.add_child(shard)
	shard.opened.connect(func() -> void: GameState.add_shard())
	carving(Vector3(23.0, 0, -70.6), 0.7, T_MOULD, "Read the day-book")
	for e: Array in [[21.6, -78.0, 0.9], [20.8, -74.6, 0.7], [23.4, -80.0, 0.6]]:
		_part(_root, _bell_mesh(), brass() if float(e[2]) != 0.7 else iron(), Vector3(e[0], 0.05, e[1]), Vector3.ONE * float(e[2]))
		var b := StaticBody3D.new()
		b.position = Vector3(e[0], 0, e[1])
		_root.add_child(b)
		WorldProps.cyl(b, 0.55 * float(e[2]), 1.5 * float(e[2]))
	_light(Vector3(26, 5.0, -73), Color(1.0, 0.72, 0.44), 2.0, 12.0)
	dress_room("mould", 6, [Vector3(37, 0, -80)])
	pots([Vector3(35.6, 0, -70.4), Vector3(36.4, 0, -71.4), Vector3(20.6, 0, -70.0)])
	_say("mould", "A huge bell is lying upside down in the floor. Nobody ever came to get it.\n---\nFlick: \"You could take a bath in that!\"")


# ====================================================================== the bearers

func _bearers_court() -> void:
	var r: Room = enter("bearers")
	r.back = Vector3(4.6, 0.3, -38.0)
	lock_bier = way_lock("well1", "bearers", "l_bier", 0.35)
	not_before(lock_bier, func() -> bool: return done("k3") or GameState.has_item("breath"), "THE BEARERS ARE NOT HERE.\n\nPLEASE RING.\n\nThere is no bell here.")
	bier_in = way_door("well1", "bearers", false, 0.85)
	for k in 8:
		var a: float = TAU * k / 8.0 + 0.39
		if absf(angle_difference(a, 0.0)) < 0.35 or absf(angle_difference(a, -PI * 0.5)) < 0.35:
			continue
		candles(BIER + Vector3(cos(a) * 12.0, 0, sin(a) * 12.0), 9, k + 60, "bier", k % 2 == 0)
	for k in 3:
		var a: float = 0.95 + k * 0.75
		tomb(BIER + Vector3(cos(a) * 12.3, 0, sin(a) * 12.3), PI * 0.5 - a, "bier", ["ringer", "porter", "baker"][k])
	_part(_root, MeshKit.ring(9.6, 9.6, Vector2(0.02, 0.62), 84, 5), soft(Color(0.30, 0.27, 0.34)), BIER + Vector3(0, 0.005, 0))      # where they have walked
	carving(Vector3(-3.4, 0, -28.6), 0.5, T_BIER)
	_light(BIER + Vector3(0, 7.4, 0), Color(0.92, 0.80, 1.0), 3.6, 22.0)
	_light(BIER + Vector3(-7.4, 3.4, 5), Color(1.0, 0.76, 0.46), 2.2, 12.0)
	_light(BIER + Vector3(7.4, 3.4, 5), Color(0.62, 0.72, 1.0), 2.0, 12.0)
	var stand: Array = []
	for a: float in [3.10, 3.17, 4.15, 5.25]:
		stand.append(BIER + Vector3(cos(a) * 12.8, 0, sin(a) * 12.8))
	dress_room("bearers", 10, [Vector3(14, 0, -16.8), Vector3(9, 0, -6), Vector3(0, 0, -3), Vector3(-9, 0, -6)] + stand)
	fight_pots("bearers", stand, func() -> int: return 2 if done("bearers") else bier_state)


func _tick_bearers(ember: EmberPlayer) -> void:
	if done("bearers"):
		return
	var inside: bool = here == "bearers" and flat_dist(ember.global_position, BIER) < 13.0
	if bier_state == 0 and not is_instance_valid(bearers) and here != "" and R(here).near.has("bearers"):
		# four men with a coffin, there in their room from before she can see in
		bearers = UnderStairBearers.new()
		bearers.arena = BIER
		bearers.position = BIER + Vector3(0, 0.05, 8.0)
		add_child(bearers)
		bearers.done_.connect(_on_bier_down)
		FoeKit.hold(bearers, true)
	if bier_state == 0 and inside and GameState.message_text == "" and is_instance_valid(bearers):
		bier_state = 1
		_move_door(bier_in, false)
		var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
		if egg != null:
			egg.take_back()
		FoeKit.hold(bearers, false)
		tell("Four men in black are carrying a stone coffin around the room. They have walked in circles for so long that there is a path in the floor.\n\nThey see you, and they turn toward you.\n---\nTHE BEARERS\nThey were hired for one day.\n---\nFlick: \"They can't stop, Ember! They don't know where to put it down!\"")
	elif bier_state == 1 and not inside and flat_dist(ember.global_position, BIER) > 15.6 and not ember.hatching:
		bier_state = 0
		if is_instance_valid(bearers):
			bearers.queue_free()
		_move_door(bier_in, true)


func _on_bier_down() -> void:
	bier_state = 2
	mark("bearers")
	_move_door(bier_in, true)
	_move_door(cradle_gate, true)
	tell("The coffin falls over on its side and stays there.\n---\n\"This is fine,\" says Alderman Pym. \"I like it here.\"\n---\nFlick: \"He would have been happy with the floor, all this time!\"")


# ====================================================================== the cradle: the second breath

func _cradle() -> void:
	var r: Room = enter("cradle")
	r.back = Vector3(20.4, 0.3, -16.8)
	cradle_gate = way_door("bearers", "cradle", true, 0.55)
	chest_breath = Chest.new("breath", "You found the SECOND BREATH!\n\nTap {breath} to get three hearts back.\nHold {breath} next to someone who has fallen, and they get up and help you for a while. Hold it again to tell them to wait, or to come with you.\n\nYou only have one breath at a time. Every enemy you beat gives you a third of it back.")
	chest_breath.position = Vector3(27.8, 0, -16.8)
	chest_breath.rotation.y = -PI * 0.5
	_root.add_child(chest_breath)
	chest_breath.opened.connect(func() -> void:
		var ember: EmberPlayer = player()
		if ember:
			ember.breath_left = 1.0
		if not done("cradle"):
			_cradle_shut = true
			_move_door(cradle_gate, false)
			tell("The door closes behind you. In front of it is a step with two bony footprints on it.\n---\nFlick: \"Those aren't your feet. They're much too bony.\""))
	_part(_root, MeshKit.column([[0.0, 1.9, 1.9], [0.10, 1.8, 1.8], [0.11, 0.01, 0.01]], 28), stone("bier"), Vector3(27.8, -0.09, -16.8))
	for k in 10:
		var a: float = -1.2 + 2.4 * k / 9.0
		candles(Vector3(27.4 + cos(a) * 3.2, 0, -16.8 + sin(a) * 4.4), 4, k + 80, "bier", k == 4)
	lay_out("bearer", UnderStairFolk.new("bearer"), Vector3(22.8, 0.05, -21.0), 0.6)
	_part(_root, MeshKit.round_box(Vector3(2.4, 0.12, 1.4), 0.04, 0.03), stone("bier"), Vector3(22.8, 0.0, -21.0)).rotation.y = 0.2
	cradle_plate = plate(Vector3(20.4, 0, -16.8), "dead", 1.05)
	cradle_plate.changed.connect(func(down: bool) -> void:
		if not _cradle_shut:
			return
		_move_door(cradle_gate, down)
		if down and once("cradle_held"):
			tell("The door opens. It stays open while he is standing on the step.\n---\nFlick: \"He's really doing it!\""))
	draught(Vector3(23.8, 0, -12.6))
	carving(Vector3(25.8, 0, -12.8), 0.4, T_CRADLE)
	_light(Vector3(27.2, 4.4, -16.8), Color(0.62, 0.84, 1.0), 2.8, 10.0)
	dress_room("cradle", 5, [Vector3(30.4, 0, -16.8), Vector3(22.4, 0, -22.8)])


func _tick_cradle(ember: EmberPlayer) -> void:
	if _cradle_shut and here == "bearers" and ember.global_position.x < 13.7:
		_cradle_shut = false
		mark("cradle")
		_set_door(cradle_gate, true)
		tell("The door stays open now. The dead man goes back and lies down again.\n---\nFlick: \"He held the door for us! That was really nice of him.\"")
		if ally() != null:
			ally().let_go()


# ====================================================================== the drowned chapel

func _chapel() -> void:
	var r: Room = enter("chapel")
	r.back = Vector3(-19.2, 0.3, -48)
	# its door is held by a plate out on the stair
	enter("well1")
	chapel_gate = way_door("well1", "chapel", true, 0.6)
	var ledge_ := StaticBody3D.new()
	ledge_.position = PULL
	ledge_.rotation.y = atan2(PULL.x, PULL.z + 48.0)
	_root.add_child(ledge_)
	_part(ledge_, MeshKit.round_box(Vector3(3.0, 0.36, 2.2), 0.06, 0.04), stone("well"), Vector3(0, -0.18, 0))
	for sx: float in [-1.0, 1.0]:
		_part(ledge_, MeshKit.tube(PackedVector3Array([Vector3(sx * 1.1, -1.7, 1.1), Vector3(sx * 1.0, -0.9, 0.5), Vector3(sx * 0.9, -0.34, -0.5)]), [0.24, 0.20, 0.14], 7), stone("well"), Vector3.ZERO)
	WorldProps.collider(ledge_, Vector3(3.0, 0.36, 2.2), Vector3(0, -0.18, 0))
	_part(ledge_, MeshKit.tube(PackedVector3Array([Vector3(0, 4.6, 0.7), Vector3(0.03, 2.6, 0.5), Vector3(0, 1.15, 0.4)]), [0.035, 0.035, 0.045], 7), soft(Color(0.62, 0.22, 0.20)), Vector3.ZERO)
	_part(ledge_, MeshKit.column([[0.0, 0.03, 0.03], [0.05, 0.11, 0.11], [0.22, 0.09, 0.09], [0.32, 0.02, 0.02]], 12), brass(), Vector3(0, 0.86, 0.4))
	_light(PULL + Vector3(0, 1.8, 0), Color(1.0, 0.78, 0.46), 1.8, 6.0)
	pull_it = Interactable.new("Pull", 2.0, func() -> void: _pull_chapel())
	pull_it.position = Vector3(0, 1.0, 0.2)
	ledge_.add_child(pull_it)
	lay_out("usher", UnderStairFolk.new("porter"), Vector3(-6.9, 0.05, -56.0), 0.8)
	draught(Vector3(-9.0, 0, -42.4))
	enter("chapel")
	for z: float in [-52.3, -43.7]:
		pond(rect_poly(-34.4, -21.4, z - 2.7, z + 2.7), -0.30, 2.6, Vector2.ZERO, "chapel")
		# pews, gone down with their hymn books
		for k in 5:
			var p := _part(_root, MeshKit.round_box(Vector3(0.5, 0.9, 3.8), 0.05, 0.04, k), oak(), Vector3(-32.6 + k * 2.5, -2.35 + 0.1 * (k % 2), z))
			p.rotation = Vector3(0.04 * k, 0.1 * sin(k * 3.0), 0.12 * sin(k * 2.0))
	var altar := StaticBody3D.new()
	altar.position = Vector3(-36.6, 0, -48)
	_root.add_child(altar)
	_part(altar, MeshKit.round_box(Vector3(1.3, 1.05, 3.4), 0.05, 0.03), stone("chapel"), Vector3(0, 0.52, 0))
	_part(altar, MeshKit.round_box(Vector3(1.6, 0.16, 3.8), 0.05, 0.03), stone("bone"), Vector3(0, 1.10, 0))
	WorldProps.collider(altar, Vector3(1.4, 1.2, 3.6), Vector3(0, 0.6, 0))
	candles(Vector3(-36.6, 1.18, -49.2), 5, 90, "chapel")
	candles(Vector3(-36.6, 1.18, -46.8), 6, 91, "chapel", false)
	var win := Node3D.new()
	win.transform = wall_spot(r, PI, 0.32, 4.0)
	_root.add_child(win)
	_part(win, MeshKit.ring(1.55, 1.55, Vector2(0.14, 0.16), 40, 7), stone("bone"), Vector3.ZERO, Vector3.ONE).rotation.x = PI * 0.5
	for k in 8:
		var a: float = TAU * k / 8.0
		var g := _part(win, MeshKit.shield_face(0.42, 0.50, 0.60, 0.02), glow_mat("rose%d" % (k % 3), [Color(0.30, 0.90, 0.60), Color(0.95, 0.80, 0.40), Color(0.30, 0.62, 0.90)][k % 3], 0.8), Vector3(cos(a) * 0.86, sin(a) * 0.86, 0.02))
		g.rotation.z = a - PI * 0.5
	_part(win, _ball, glow_mat("rose_c", Color(1.0, 0.70, 0.30), 1.4), Vector3(0, 0, 0.03), Vector3(0.24, 0.24, 0.04))
	# five places on the causeway, and one of them taken
	for k in 4:
		var p := plate(Vector3(PLACES[k], 0, -48), "dead", 0.98)
		_part(p, MeshKit.ring(1.12, 1.12, Vector2(0.05, 0.03), 30, 5), brass(), Vector3(0, 0.02, 0))
		place_plates.append(p)
	var ringer := UnderStairFolk.new("ringer", 0.85)
	ringer.position = Vector3(-22.6, 0, -48)
	ringer.rotation.y = -PI * 0.5
	_root.add_child(ringer)
	_part(_root, MeshKit.ring(1.12, 1.12, Vector2(0.05, 0.03), 30, 5), brass(), Vector3(-22.6, 0.02, -48))
	# the rest of them, lying where they were left: two to a wall
	for e: Array in [["child", 1.92, 0.3], ["baker", 1.18, 0.2], ["dog", 4.36, 0.0], ["widow", 5.12, -0.2]]:
		lay_out(e[0], UnderStairFolk.new(e[0]), bed_niche(r, e[1]), e[2])
		var it := Interactable.new("Look at the niche", 1.7, func() -> void: tell({"child": "The child is lying here. There is a hoop on the shelf, and a sugar mouse.", "baker": "The baker is lying here, with flour on his clothes and a long bread shovel next to him. There is a dog's lead around his wrist.", "dog": "The dog is lying here, on a very nice cushion. The name on the collar is BISCUIT.\n---\nFlick: \"Can we wake him up first? Please?\"", "widow": "The widow is lying here, in a black dress. Half of a recipe for pie is pinned to the shelf."}[e[0]]))
		it.position = bed_niche_front(r, e[1]) + Vector3(0, 0.9, 0)
		_root.add_child(it)
	draught(Vector3(-36.0, 0, -42.4))
	draught(Vector3(-19.4, 0, -53.4))
	carving(Vector3(-20.3, 0, -50.6), PI * 0.5 + 0.2, T_ORDER, "Read the order")
	vestry_door = way_door("chapel", "vestry", true, 0.45)
	_light(Vector3(-34, 4.0, -48), Color(0.60, 1.0, 0.74), 2.6, 11.0)
	_light(Vector3(-24, 4.6, -48), Color(1.0, 0.86, 0.60), 2.0, 11.0)
	for z: float in [-52.3, -43.7]:
		_light(Vector3(-28, -1.2, z), Color(0.24, 0.90, 0.70), 1.8, 7.0)
	var avoid: Array = [Vector3(-38.5, 0, -48)]
	for a: float in [1.92, 1.18, 4.36, 5.12]:
		avoid.append(r_spot(r, a))
	dress_room("chapel", 6, avoid)
	_say("chapel", "The benches of the chapel are under water. A man in a tall hat is standing on the walkway. He is counting.\n---\nFlick: \"He's waiting for the others, so they can get in line.\"")


func bed_niche_front(r: Room, a: float) -> Vector3:
	return wall_spot(r, a, 1.6, 0.0).origin


func _pull_chapel() -> void:
	Sfx.play("bell", -4.0, 0.9)
	if done("chapel"):
		tell("You hear a small bell. The door is already open.")
		return
	mark("chapel")
	Reveal.show(self, chapel_gate.global_position, func() -> void: _move_door(chapel_gate, true))


## Somebody on a brass-ringed place, and told to stay, has taken their place in the line.
func _tick_procession() -> void:
	if done("procession") or here != "chapel":
		return
	var r: Raised = ally()
	if r == null:
		_who_is_up = ""
		return
	for who in ORDER:
		if (laid_out[who] as Remains).raised_now == r:
			_who_is_up = who
	if _who_is_up == "" or not r.staying:
		return
	for k in 4:
		if placed[k] == "" and flat_dist(r.global_position, place_plates[k].global_position) < 1.25 and absf(r.global_position.y) < 0.6:
			_take_place(k, _who_is_up, false)
			r.remove_from_group("raised")
			r.queue_free()
			_who_is_up = ""
			_judge()
			return


func _take_place(k: int, who: String, _at_once: bool) -> void:
	placed[k] = who
	(laid_out[who] as Remains).visible = false
	var f := UnderStairFolk.new(who, 0.85)
	f.position = Vector3(PLACES[k], 0.06, -48)
	f.rotation.y = -PI * 0.5
	R("chapel").node.add_child(f)
	_standing[k] = f
	Sfx.play("stone", -8.0, 1.3)


func _judge() -> void:
	if placed.has(""):
		if once("placed1"):
			tell("%s gets up and stands in the ring. Behind you, the man in the hat says \"Two.\"" % _name(placed.filter(func(w: String) -> bool: return w != "")[0]))
		return
	if placed == ORDER:
		mark("procession")
		_move_door(vestry_door, true)
		tell("\"Five,\" says the ringer, and he closes his eyes.\n\nNow they are all in the right order. A door opens in the south wall.\n---\nFlick: \"Look at the dog! Look how nicely he's sitting!\"")
		return
	var out_: Array[String] = []
	for k in 4:
		if placed[k] != ORDER[k]:
			out_.append(placed[k])
			(_standing[k] as Node).queue_free()
			_standing[k] = null
			(laid_out[placed[k]] as Remains).visible = true
			placed[k] = ""
	tell("The ringer opens one eye and shakes his head.\n\n%s are in the wrong place. They go back and lie down again." % ("The " + " and the ".join(out_)))


func _name(who: String) -> String:
	return {"child": "The child", "baker": "The baker", "dog": "The dog", "widow": "The widow"}[who]


# ====================================================================== the vestry: three at once

func _vestry() -> void:
	var r: Room = enter("vestry")
	r.back = Vector3(-28, 0.3, -30.6)
	lamp_b = lamp(Vector3(-28, 0, -20.4), "great", Color(0.56, 1.0, 0.66), 4.0, 13.0)
	lamp_b.near = 0.0
	lamp_b.out.connect(_great_out.bind("lamp_b", "the chapel"))
	_great_look(lamp_b)
	v_cage = Node3D.new()
	v_cage.position = Vector3(-28, 0, -20.4)
	_root.add_child(v_cage)
	var body := StaticBody3D.new()
	body.collision_layer = 4
	v_cage.add_child(body)
	var list: Array = []
	for k in 22:
		var a: float = TAU * k / 22.0
		var o := Vector3(cos(a) * 2.3, 0, sin(a) * 2.3)
		list.append([MeshKit.column([[0.0, 0.05, 0.05], [3.8, 0.04, 0.04]], 6), Transform3D(Basis.IDENTITY, o)])
	for y: float in [0.15, 1.9, 3.75]:
		list.append([MeshKit.ring(2.3, 2.3, Vector2(0.06, 0.08), 40, 6), Transform3D(Basis.IDENTITY, Vector3(0, y, 0))])
	_part(v_cage, bunch(list), iron(), Vector3.ZERO)
	WorldProps.cyl(body, 2.35, 3.8)
	v_live = plate(Vector3(-28, 0, -27.2), "living", 0.95)
	v_dead = plate(Vector3(-23.0, 0, -21.0), "dead", 1.0)
	v_egg = plate(Vector3(-34.0, 0, -20.6), "egg", 0.9)
	# the egg's plate is in a cage of its own
	var west: float = r.wall_at("w", -22.6) - 0.35                      # (both sides of it run into the wall)
	var south: float = r.wall_at("s", -31.8) + 0.35
	bars(Vector3((west - 31.7) * 0.5, 1.5, -22.6), Vector3(-31.7 - west, 3.0, 0.12))
	bars(Vector3(-31.8, 1.5, (south - 22.65) * 0.5), Vector3(0.12, 3.0, south + 22.65))
	lay_out("verger", UnderStairFolk.new("porter"), Vector3(-23.0, 0.05, -21.0), -0.6)       # (on his own plate: he has only to stand up, and stay)
	draught(Vector3(-32.4, 0, -28.6))
	carving(Vector3(-25.4, 0, -28.6), -0.3, T_VESTRY)
	for x: float in [-21.6, -20.9]:
		_part(_root, rag_mesh(0.9, 1.7, Color(0.80, 0.78, 0.70), Color(0.16, 0.42, 0.34), int(x)), painted("cloth", {"grain": 0.0}), Vector3(x, 2.4, -24.6 - x * 0.02)).rotation.y = -PI * 0.5
	_part(_root, MeshKit.tube(PackedVector3Array([Vector3(-20.6, 2.44, -26.2), Vector3(-21.8, 2.44, -22.8)]), [0.04, 0.04], 6), oak(), Vector3.ZERO)
	_light(Vector3(-28, 4.0, -26), Color(0.66, 1.0, 0.76), 2.0, 10.0)
	_light(Vector3(-34, 3.2, -20.6), Color(1.0, 0.76, 0.44), 1.4, 5.0)
	dress_room("vestry", 5, [Vector3(-34, 0, -18), Vector3(-28, 0, -16)])
	_say("vestry", "The big lamp of the chapel is in a cage. There are three different plates on the floor in front of it.")


func _tick_three(delta: float) -> void:
	if done("three") or here != "vestry":
		return
	if v_live.down and v_dead.down and v_egg.down:
		_three_t += delta
		if _three_t > 0.7:
			mark("three")
			lamp_b.near = 4.6
			Reveal.show(self, v_cage.global_position + Vector3(0, 1.2, 0), func() -> void: _lift_cage(v_cage, false))
			thank()
			tell("One who is alive, one who is dead, and one who is not born yet.")
	else:
		_three_t = 0.0


# ====================================================================== the scale house, under the quiet hall

func _scales() -> void:
	var r: Room = enter("scales")
	r.back = Vector3(-28, 0.3, -67.2)
	for at: Vector3 in [PAN_A, PAN_B]:
		_part(_root, MeshKit.ring(1.95, 1.95, Vector2(0.14, 0.05), 40, 6), brass(), Vector3(at.x, 0.01, at.z))
	hook_it = lever(Vector3(-22.0, 0, -82.0), -PI * 0.5 - 0.5, "Hook the chain on", func() -> void:
		if hooked:
			tell("The chain is already hooked on.")
			return
		hooked = true
		mark("hook")
		tell("You hook the chain onto the big lamp. The chain goes up through the hole in the ceiling.\n---\nFlick: \"That lamp must weigh as much as you do!\""))[0]
	scale_door = way_door("chapel", "scales", true, 0.5)
	scale_it = lever(Vector3(-25.0, 0, -66.9), 0.0, "Let down the chapel door", func() -> void:
		if done("scales"):
			tell("The door is down.")
			return
		mark("scales")
		Reveal.show(self, scale_door.global_position, func() -> void: _move_door(scale_door, true)))[0]
	draught(Vector3(-32.0, 0, -86.98))
	carving(Vector3(-31.0, 0, -72.4), 0.1, T_SCALES)
	for k in 5:
		var s: float = 0.45 + 0.14 * k
		_part(_root, MeshKit.column([[0.0, s, s], [s * 1.2, s * 0.85, s * 0.85], [s * 1.25, s * 0.25, s * 0.25], [s * 1.5, s * 0.25, s * 0.25], [s * 1.55, s * 0.4, s * 0.4], [s * 1.7, s * 0.3, s * 0.3]], 14), iron(), Vector3(-43.2 + k * 0.2, 0, -72.4 - k * 2.4))
		var b := StaticBody3D.new()
		b.position = Vector3(-43.2 + k * 0.2, 0, -72.4 - k * 2.4)
		_root.add_child(b)
		WorldProps.cyl(b, s, s * 1.5)
	# the lead shot they weighed by, in bags; spare chain on its hooks; and a ring in the floor between the pans
	for e: Array in [[-20.6, -73.6, 0.4], [-20.2, -75.0, -0.2], [-37.0, -89.0, 0.1]]:
		crate(Vector3(e[0], 0, e[1]), Vector3(1.3, 0.8, 1.1), e[2])
	for k in 6:
		_part(_root, MeshKit.blob(k + 30, 0.14, 1.5, 0.35), soft(Color(0.52, 0.46, 0.36)), Vector3(-35.2 + 0.75 * k, 0.26 if k % 3 != 1 else 0.24, -89.3 + 0.16 * (k % 2)), Vector3(0.40, 0.34, 0.32))
	_part(_root, MeshKit.ring(6.8, 6.8, Vector2(0.015, 0.12), 70, 5), brass(), Vector3(-31.9, 0.01, -78.3))
	_part(_root, MeshKit.round_box(Vector3(8.6, 0.012, 0.16), 0.005), brass(), Vector3(-31.9, 0.012, -78.3))
	_light(Vector3(-32.0, 5.4, -77.8), Color(0.80, 0.86, 1.0), 2.8, 18.0)
	dress_room("scales", 9, [Vector3(-45, 0, -74), Vector3(-45, 0, -78), Vector3(-45, 0, -82), Vector3(-19, 0, -82), Vector3(-25, 0, -65)])
	_say("scales", "The big lamp of the graves is standing on an iron plate. It is much too bright to get close to it.")
	_pack("scales", "scales", [["h", Vector3(-37.5, 0.1, -83.4)], ["c", Vector3(-23, 0.3, -71.6)], ["c", Vector3(-33.6, 0.3, -83)]])
	_pack("scales2", "scales", [["sexton", Vector3(-31.8, 0.1, -80.6)], ["u", Vector3(-28.6, 0.2, -86)]], once_down("scales", 1))


func _restore_works() -> void:
	if done("k3"):
		for s: Dictionary in slabs:
			if Vector2i(s["col"], s["row"]) == HOLLOW:
				_hollow_open(s)
	if done("bearers"):
		bier_state = 2
		_set_door(cradle_gate, true)
	if chest_breath.taken and not done("cradle"):
		_cradle_shut = true               # she left by way of a save: the door is as it was
		_set_door(cradle_gate, true)
	if done("chapel"):
		_set_door(chapel_gate, true)
	if done("procession"):
		for k in 4:
			_take_place(k, ORDER[k], true)
		_set_door(vestry_door, true)
	if done("three"):
		_lift_cage(v_cage, true)
		lamp_b.near = 4.6
	if done("lamp_b"):
		lamp_b.set_lit(false, true)
		lamp_b.locked = true
	if done("scales"):
		_set_door(scale_door, true)
