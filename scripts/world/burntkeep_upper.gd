class_name BurntKeepUpper
extends BurntKeepWard
## The Burnt Keep, upper floor (y = 9): the Wall-walk round the ward, the blue Armoury (coat of arms, the flue),
## the Captain's Room (the damper), the Chapel (the window), the Bell Stair, the Portrait Gallery and the
## Minstrels' Gallery over the Red Hall (the chandelier, key 4).

const UP := 9.0
const RIGHT_ARMS: Array[String] = ["tower", "bird", "key", "flame"]        # upper left, upper right, lower left, lower right
const CHARGES: Array[String] = ["flame", "key", "tower", "bird"]
const STAIR_C := Vector3(-17.5, UP, -5.0)

const T_ARMS := "HERALD'S FRAME\n\nEach lever swaps two pictures that are next to each other. Put all four in the right places before every parade."
const T_GLASS := "THIS WINDOW WAS MADE TO BE SEEN FROM THE ROAD, by the people who come to us.\n\nFrom in here, we only see the back of it."
const T_DESK := "This is the last page of the Captain's diary:\n\n\"We shut the gates tonight, because a new recruit told us to. She has red hair, and her armor is too big for her. She said that it was not to keep something out. It was to keep something IN.\n\nI asked her how long we had to wait. She said that she would send somebody.\"\n---\nFlick: \"But she never sent anybody. They waited for a hundred years.\"\n---\nFlick: \"Maybe she forgot. Or maybe she couldn't.\""

# wall-walk
var b_bridge: Broken
var lock_gallery: StaticBody3D
# armoury
var b_suit: Broken
var suit_plate: EggPlate
var egg_plate_: EggPlate
var door_solar: StaticBody3D
var b_flue: Broken
var b_frame: Broken
var banner_it: Interactable
var quarters: Array[int] = [0, 2, 3, 1]                                    # as the last parade left them
var _cranked := 0
var crank_its: Array[Interactable] = []
var _quarter_nodes: Array[Node3D] = []
# solar
var damper_it: Interactable
var solar_it: Interactable
# chapel
var b_window: Broken
var lock_bell: StaticBody3D
var _glass_lights: Array[OmniLight3D] = []
# bell stair
var b_half1: Broken
var b_half2: Broken
# gallery
var b_ports: Array[Broken] = []
var port_its: Array[Interactable] = []
# minstrels
var b_chand: Broken
var chest_k4: Chest


func _build_upper() -> void:
	_wall_walk()
	_armoury()
	_solar()
	_chapel()
	_bell_stair()
	_gallery()
	_minstrels()


## A piece of a ring as a polygon: between two radii, from angle a0 to a1 (degrees), its edges chewed.
static func sector(c: Vector2, r0: float, r1: float, a0: float, a1: float, chew: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = maxi(3, int(absf(a1 - a0) / 6.0))
	for i in n + 1:
		var a: float = deg_to_rad(lerpf(a0, a1, float(i) / n))
		var r: float = r1 + chew * sin(i * 2.3)
		out.append(c + Vector2(cos(a), sin(a)) * r)
	for i in n + 1:
		var a: float = deg_to_rad(lerpf(a1, a0, float(i) / n))
		var r: float = r0 + chew * sin(i * 3.1 + 1.0)
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


# ====================================================================== the wall-walk

func _wall_walk() -> void:
	var r: Room = enter("wallwalk")
	r.back = Vector3(11.2, UP + 0.3, -31.0)
	# corbels under it, or it would be a miracle
	for k in 26:
		var a: float = TAU * k / 26.0
		var deg: float = rad_to_deg(a)
		if (deg > 107 and deg < 169) or (deg > 224 and deg < 286):
			continue
		var e: Vector2 = r.edge(a)
		var inn: Vector2 = (Vector2(0, -30) - e).normalized()
		# three stones, each standing further out of the ward's wall than the one below it
		for step in 3:
			var out: float = 0.75 + 0.62 * step
			var mid: Vector2 = e + inn * (out * 0.5 - 0.30)
			var hold := Node3D.new()
			hold.position = Vector3(mid.x, UP - 2.18 + 0.48 * step, mid.y)
			hold.rotation.y = atan2(inn.x, inn.y)
			R("ward").node.add_child(hold)
			_part(hold, MeshKit.round_box(Vector3(0.62 + 0.05 * step, 0.50, out + 0.6), 0.10, 0.06, k + step * 7), stone("ward"), Vector3.ZERO)
	# stumps of the parapet it had
	var g := RandomNumberGenerator.new()
	g.seed = 5
	for deg: float in [-44.0, -30.0, 14.0, 30.0, 45.0, 58.0, 70.0, 172.0, 194.0, 208.0, 220.0]:
		var a: float = deg_to_rad(deg)
		if absf(deg) < 12.0 or absf(deg - 180.0) < 12.0:
			continue
		var tall: float = g.randf_range(0.3, 0.95)
		var b := StaticBody3D.new()
		b.position = Vector3(cos(a) * 9.9, UP, -30 + sin(a) * 9.9)
		b.rotation.y = -a
		_root.add_child(b)
		_part(b, MeshKit.round_box(Vector3(0.55, tall, 1.5), 0.08, 0.07, int(deg)), stone("ward"), Vector3(0, tall * 0.5, 0))
		WorldProps.collider(b, Vector3(0.5, tall, 1.4), Vector3(0, tall * 0.5, 0))
	b_bridge = broken("bridge", Vector3(0, UP, -30.0))
	b_bridge.centre = Vector3(0, 0.2, 0)
	b_bridge.reach = 13.5
	span(b_bridge, 19.6, 2.3, stone("ward"))
	for sx: float in [-1.0, 1.0]:
		_part(b_bridge.ruin, MeshKit.round_box(Vector3(1.3, 0.7, 2.0), 0.1, 0.08, 3), stone("ward"), Vector3(sx * 9.6, -0.38, 0))
	b_bridge.mended.connect(func(on: bool) -> void:
		if on and once("bridge"):
			tell("Flick: \"If you mend something else now, this breaks again, right? So please don't do that while we're standing on it.\""))
	lock_gallery = way_lock("wallwalk", "gallery", "l_gallery", 0.5)
	# the window on the gate court
	bars(Vector3(4.5, UP + 1.7, r.wall_at("n", 4.5) - 0.3), Vector3(4.2, 3.4, 0.12))
	_part(_root, MeshKit.round_box(Vector3(9.0, 1.2, 3.6), 0.2, 0.1), stone("ward"), Vector3(4.5, UP - 0.68, -45.2))
	var look := Interactable.new("Look down into the gate court", 2.3, func() -> void:
		tell("You can see someone very tall down there. He is walking up and down in front of the gate, under a broken arch." if not _boss_beaten() else "There is nobody down there."))
	look.position = Vector3(4.5, UP + 1.0, -41.0)
	_root.add_child(look)
	for a: float in [0.42, 2.95]:
		sconce(r, a, 2.5, 2.0, 9.0)
	hanging_cloth(r, 0.75, 4.6, 1.8, 3.4, "", Color(0.56, 0.10, 0.08), Color(0.86, 0.62, 0.22))
	hanging_cloth(r, 3.75, 4.6, 1.8, 3.4, "", Color(0.56, 0.10, 0.08), Color(0.86, 0.62, 0.22))
	timber(Vector3(-11.6, UP, -34.0), Vector3(-9.8, UP + 4.0, -37.4), 0.36)
	pots([Vector3(7.6, UP, -20.6), Vector3(6.6, UP, -20.0), Vector3(-11.1, UP, -33.0)])
	_pack("wallwalk", "wallwalk", [["m", Vector3(8, UP + 3.4, -24)], ["m", Vector3(-10, UP + 3.4, -30)]])


# ====================================================================== the armoury

func _armoury() -> void:
	var r: Room = enter("armoury")
	r.back = Vector3(20.2, UP + 0.3, -30.0)
	# the chimney breast in the east wall: broken, the kitchen's smoke comes out here
	var f := Vector3(HEARTH.x, UP, HEARTH.y)
	b_flue = broken("flue", f)
	b_flue.centre = Vector3(-0.4, 2.4, 0)
	b_flue.reach = 9.0
	for y in 11:
		for k in 5:
			var a: float = PI * 0.5 + PI * (k + 0.5 + 0.35 * (y % 2)) / 5.0
			piece(b_flue, MeshKit.round_box(Vector3(0.50, 0.60, 1.05), 0.06, 0.05, y * 5 + k), stone("kitchen") if y % 4 == 1 else stone("armoury"), Vector3(cos(a) * 1.45, 0.75 + y * 0.6, sin(a) * 1.6), Vector3(0, -a, 0))
	WorldProps.collider(b_flue.whole, Vector3(0.6, 6.6, 3.2), Vector3(-1.4, 3.6, 0))
	for sz: float in [-1.0, 1.0]:
		WorldProps.collider(b_flue.whole, Vector3(2.4, 6.6, 0.6), Vector3(-0.2, 3.6, sz * 1.6))
	heap(Vector3(-2.2, 0, 1.6), 1.0, 10, 80, "armoury", false, b_flue.ruin)
	heap(Vector3(-1.9, 0, -2.0), 0.9, 9, 81, "armoury", false, b_flue.ruin)
	# the kerb that stands either way
	var kerb := StaticBody3D.new()
	kerb.position = f
	_root.add_child(kerb)
	for k in 7:
		var a: float = PI * 0.5 + PI * (k + 0.5) / 7.0
		_part(kerb, MeshKit.round_box(Vector3(0.45, 0.44 + 0.12 * (k % 2), 0.80), 0.06, 0.06, k), stone("armoury"), Vector3(cos(a) * 1.4, 0.24, sin(a) * 1.55)).rotation.y = -a
	WorldProps.collider(kerb, Vector3(0.4, 0.5, 3.2), Vector3(-1.35, 0.25, 0))
	_part(_root, MeshKit.column([[6.4, 1.2, 1.5], [7.4, 1.1, 1.3]], 12), stone("armoury"), f)
	_light(f + Vector3(-1.8, 1.4, 0), Color(1.0, 0.50, 0.22), 1.6, 6.0)
	b_flue.mended.connect(func(on: bool) -> void:
		if on and once("flue"):
			tell("You cannot get out of the chimney on this floor.\n---\nFlick: \"Then it must go all the way up to the roof.\""))
	# two plates and a door
	suit_plate = EggPlate.new(0.8)
	dull(suit_plate)
	suit_plate.position = Vector3(22.6, UP, -35.2)
	_root.add_child(suit_plate)
	egg_plate_ = EggPlate.new(0.8, true)
	dull(egg_plate_)
	egg_plate_.position = Vector3(33.0, UP, -35.4)
	_root.add_child(egg_plate_)
	b_suit = broken("suit", Vector3(22.6, UP + 0.06, -35.2))
	b_suit.centre = Vector3(0, 1.2, 0)
	b_suit.reach = 8.0
	BurntKeepArmour.into(b_suit)
	WorldProps.cyl(b_suit.whole, 0.45, 2.0)
	for e: Array in BurntKeepArmour.pieces():
		if e[0] in ["head", "hips"]:
			WorldProps.part(b_suit.ruin, e[1], steel(), (e[3] as Vector3) + (Vector3(0.7, 0.12, 0.3) if e[0] == "head" else Vector3(-0.4, 0.24, 0.6)), e[5], Vector3(1.4, 0.4, 0.3))
	for k in 4:
		_part(b_suit.ruin, MeshKit.column([[0.0, 0.08, 0.08], [0.4, 0.09, 0.09]], 10), steel(), Vector3(sin(k * 1.9) * 0.6, 0.12, cos(k * 1.9) * 0.6 + 0.2)).rotation = Vector3(PI * 0.5, k * 1.4, 0)
	door_solar = way_door("armoury", "solar", true, 0.5)
	carving(Vector3(25.2, UP, -36.0), 0.25, "THE CAPTAIN'S ROOM\n\nTwo guards have to stand here, one on each plate.\nLeft: a man in full armor.\nRight: a boy who weighs about as much as an egg.")
	_frame_of_arms(r)
	# one rag of the old colours that the fire only got half of
	var rag := Node3D.new()
	rag.transform = wall_spot(r, 2.62, 0.42, 4.2)
	_root.add_child(rag)
	_part(rag, mosaic(16, 14, 0.15, func(x: int, y: int) -> Color:
		var burnt: float = x * 0.9 + y * 1.1 + 2.0 * sin(x * 1.7 + y)
		if burnt > 15.0:
			return Color(0, 0, 0, 0)
		var c: Color = COATS["tower"][0]
		if dot("tower", x - 2, y - 2):
			c = COATS["tower"][1]
		elif x > 11 or y > 11:
			c = Color(0.5, 0.1, 0.1)
		return c.lerp(Color(0.05, 0.03, 0.03), smoothstep(10.0, 15.0, burnt)), Vector2i.ZERO, Vector2i(-1, -1), 0.0), painted("cloth", {"grain": 0.0}), Vector3(0, -1.0, 0))
	_part(rag, MeshKit.tube(PackedVector3Array([Vector3(-1.4, 0.1, 0), Vector3(1.4, 0.06, 0)]), [0.05, 0.05], 7), brass(), Vector3.ZERO)
	var rit := Interactable.new("Look at the burnt banner", 2.2, func() -> void: tell("This banner shows part of the keep's coat of arms: a white tower on blue, at the upper LEFT. The rest has burned away."))
	rit.position = rag.transform * Vector3(0, -3.0, 1.3)
	_root.add_child(rit)
	banner_it = rit
	_light(Vector3(28, UP + 4.8, -30), Color(0.88, 0.90, 1.0), 3.2, 14.0)
	_light(Vector3(28, UP + 3.0, -24), Color(1.0, 0.84, 0.66), 2.0, 8.0)
	window(r, 5.25, 2.6, 1.5, 2.9, [Color(0.25, 0.45, 1.0), Color(0.85, 0.9, 1.0), Color(0.15, 0.25, 0.8)])
	dress_room("armoury", 9, [Vector3(38, 0, -30), Vector3(28, 0, -21), Vector3(25, 0, -21), Vector3(31, 0, -21), rag.position, Vector3(33.4, 0, -37.5)])
	pots([Vector3(36.0, UP, -24.6), Vector3(35.0, UP, -23.8)])
	_say("armoury", "Flick: \"Look, a tiny shield, just my size! Oh, it's only a belt buckle. It's still nice.\"")
	_pack("armoury", "armoury", [["D", Vector3(30, UP + 0.1, -32)], ["c", Vector3(26, UP + 0.3, -26)]])
	# (hearts, always, just inside the door)
	for hp: Vector3 in [Vector3(20.2, UP, -26.3), Vector3(20.6, UP, -25.5)]:
		_make_pot(hp, _root, true)


func _tick_armoury(_ember: EmberPlayer) -> void:
	if done("solar"):
		return
	var want: bool = (suit_plate.down or (b_suit.on and not b_suit.busy)) and egg_plate_.down
	var is_: bool = door_solar.get_meta("want", false)
	if want != is_:
		door_solar.set_meta("want", want)
		_move_door(door_solar, want)
		if want and once("solar_open"):
			tell("There are two guards on the plates now, and the door opens.")


## The great shield on the south wall: smashed, it is a hook and a mess. Whole, it has all four charges on it, in the
## wrong places, and four levers that each change two of them about.
func _frame_of_arms(r: Room) -> void:
	var zw: float = r.wall_at("s", 28.0) - 0.55
	b_frame = broken("frame", Vector3(28, UP, zw), PI)
	b_frame.centre = Vector3(0, 2.6, 0.4)
	b_frame.reach = 6.5
	piece(b_frame, MeshKit.shield_rim(1.55, 1.50, 2.0, 0.05, 0.09), brass(), Vector3(0, 3.0, 0.06))
	piece(b_frame, MeshKit.shield_face(1.50, 1.45, 1.95, 0.02), painted("board", {"grain": 0.0}), Vector3(0, 3.0, 0.0))
	piece(b_frame, MeshKit.round_box(Vector3(0.12, 2.9, 0.10), 0.03), brass(), Vector3(0, 3.0, 0.14))
	piece(b_frame, MeshKit.round_box(Vector3(2.8, 0.12, 0.10), 0.03), brass(), Vector3(0, 3.06, 0.14))
	for k in 4:
		var x: float = [-0.68, 0.68, -0.55, 0.55][k]
		var y: float = [3.76, 3.76, 2.54, 2.54][k]
		var hold := Node3D.new()
		hold.position = Vector3(x, y, 0.13)
		hold.visible = false
		b_frame.add_child(hold)
		_quarter_nodes.append(hold)
	for k in 4:
		piece(b_frame, MeshKit.tube(PackedVector3Array([Vector3(-2.1 + k * 1.4, 0.95, 1.55), Vector3(-1.4 + k * 0.94, 1.1, 0.4) if k != 1 else Vector3(-0.3, 0.85, -0.16), Vector3([-1.36, 0.0, 0.0, 1.36][k], [3.1, 4.4, 1.6, 3.1][k], 0.10 if k != 1 else -0.16)]), [0.03, 0.03, 0.03], 5), iron(), Vector3.ZERO)
		var post := MeshKit.column([[0.0, 0.2, 0.2], [0.1, 0.10, 0.10], [0.85, 0.09, 0.09], [0.95, 0.2, 0.2], [1.05, 0.2, 0.2]], 9)
		piece(b_frame, post, iron(), Vector3(-2.1 + k * 1.4, 0, 1.55))
		piece(b_frame, MeshKit.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.26, 0.05, 0), Vector3(0.28, 0.22, 0)]), [0.035, 0.035, 0.05], 6), brass(), Vector3(-2.1 + k * 1.4, 1.06, 1.55))
		WorldProps.cyl(b_frame.whole, 0.2, 1.1, Vector3(-2.1 + k * 1.4, 0, 1.55))
		var it := Interactable.new("Swap the two %s" % ["on the left", "at the top", "at the bottom", "on the right"][k], 1.35, _change.bind(k))
		it.position = Vector3(-2.1 + k * 1.4, 1.0, 2.2)
		it.enabled = false
		b_frame.add_child(it)
		crank_its.append(it)
	heap(Vector3(0.3, 0, 0.9), 0.9, 9, 90, "armoury", false, b_frame.ruin)
	_part(b_frame.ruin, MeshKit.shield_rim(1.55, 1.50, 2.0, 0.05, 0.07), iron(), Vector3(0.4, 1.2, 0.2)).rotation.z = 0.5
	b_frame.mended.connect(func(on: bool) -> void:
		_show_quarters(on)
		if on and once("frame"):
			tell("All four pictures are on the shield, but none of them is in the right place. Each lever swaps two of them."))
	carving(Vector3(24.8, UP, -23.4), PI + 0.35, func() -> String:
		return T_ARMS + ("\n---\nYou remember the chapel window. From INSIDE you saw the bird at the upper left, the tower at the upper right, the flame at the lower left and the key at the lower right.\n---\nBut from inside you see the BACK of the window, so left and right are swapped." if done("saw_window") else "\n---\nWritten under it in pencil: The window in the chapel shows how it should look."), "Read the herald's note")
	_paint_quarters()


func _show_quarters(on: bool) -> void:
	for n in _quarter_nodes:
		n.visible = on
	for it in crank_its:
		it.enabled = on and not done("arms")


func _paint_quarters() -> void:
	for k in 4:
		for c in _quarter_nodes[k].get_children():
			c.queue_free()
		var s: String = CHARGES[quarters[k]]
		_part(_quarter_nodes[k], sign_mesh(s, 1.20 if k < 2 else 0.96, COATS[s][0], COATS[s][1]), painted("sign", {"grain": 0.0}), Vector3.ZERO)


## Which two each lever changes about: the left pair, the upper, the lower, the right.
const PAIRS: Array = [[0, 2], [0, 1], [2, 3], [1, 3]]


func _change(k: int) -> void:
	if done("arms") or not b_frame.on:
		return
	var a: int = PAIRS[k][0]
	var b: int = PAIRS[k][1]
	var was: int = quarters[a]
	quarters[a] = quarters[b]
	quarters[b] = was
	Sfx.play("stone", -10.0, 1.5)
	_paint_quarters()
	# each slides over from where the other was, one in front of the other
	for e: Array in [[a, b, 0.10], [b, a, 0.02]]:
		var plate: Node3D = _quarter_nodes[e[0]].get_child(-1)
		plate.position = _quarter_nodes[e[1]].position - _quarter_nodes[e[0]].position + Vector3(0, 0, e[2])
		create_tween().tween_property(plate, "position", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_SINE)
	var now: Array[String] = []
	for q in quarters:
		now.append(CHARGES[q])
	if now == RIGHT_ARMS:
		keep_it(b_frame)
		_show_quarters(true)
		_token("arms", "That is right! A drawer opens in the frame. Inside is a soldier's coat with the coat of arms on it.\n\nIt is just your size.")
	elif now[0] == RIGHT_ARMS[1] and now[1] == RIGHT_ARMS[0] and now[2] == RIGHT_ARMS[3] and now[3] == RIGHT_ARMS[2]:
		tell("That is exactly how the window looks from in here. But from here you see the back of it, like in a looking-glass. Left and right have to change places.")
	else:
		# every fourth change the frame says how it is getting on
		_cranked += 1
		if _cranked % 4 == 0:
			var fit := 0
			for i in 4:
				fit += 1 if now[i] == RIGHT_ARMS[i] else 0
			tell(["The frame clicks. None of the four pictures is in the right place.", "The frame clicks. ONE picture is in the right place.", "The frame clicks. TWO pictures are in the right place.", ""][fit])


# ====================================================================== the captain's room

func _solar() -> void:
	var r: Room = enter("solar")
	r.back = Vector3(28, UP + 0.3, -47.0)
	solar_it = lever(Vector3(31.2, UP, -46.6), PI, "Wedge the door open", func() -> void:
		if not done("solar"):
			mark("solar")
			_move_door(door_solar, true)
			tell("The door will stay open now, even without the guards."))[0]
	damper_it = lever(Vector3(33.4, UP, -51.0), -PI * 0.5, "Pull the damper chain", func() -> void:
		if done("damper"):
			tell("The chimney is already open.")
			return
		mark("damper")
		tell("The big chimney is open now, all the way from the kitchen to the roof.\n---\nFlick: \"You want to go up the chimney, don't you? We're going to get so dirty!\""))[0]
	# the desk, the chair pushed back, the bed that was not slept in
	crate(Vector3(24.8, UP, -54.6), Vector3(1.2, 0.86, 2.4), 0.25)
	_part(_root, MeshKit.round_box(Vector3(0.56, 0.05, 0.42), 0.01, 0.02), sign_wood(), Vector3(24.9, UP + 0.90, -54.5)).rotation.y = PI * 0.5 + 0.3
	var desk := Interactable.new("Read the captain's daybook", 2.1, func() -> void: tell(T_DESK))
	desk.position = Vector3(26.2, UP + 1.0, -54.4)
	_root.add_child(desk)
	var bed := StaticBody3D.new()
	bed.position = Vector3(31.6, UP, -55.4)
	bed.rotation.y = -0.35
	_root.add_child(bed)
	_part(bed, MeshKit.round_box(Vector3(1.8, 0.5, 2.6), 0.08, 0.04), oak(), Vector3(0, 0.3, 0))
	_part(bed, MeshKit.round_box(Vector3(1.66, 0.26, 2.4), 0.12, 0.04), paint("blanket", Color(0.44, 0.17, 0.42), {"outline": 0.01, "grain": 0.3, "grain_scale": 6.0}), Vector3(0, 0.62, 0.05))
	_part(bed, MeshKit.round_box(Vector3(1.1, 0.24, 0.5), 0.12), paint("linen", Color(0.82, 0.78, 0.72), {"outline": 0.01}), Vector3(0, 0.78, -0.95))
	for q: Vector2 in [Vector2(-0.9, -1.3), Vector2(0.9, -1.3), Vector2(-0.9, 1.3), Vector2(0.9, 1.3)]:
		_part(bed, MeshKit.column([[0.0, 0.08, 0.08], [2.4 if q.y < 0.0 or q.x < 0.0 else 1.1, 0.06, 0.06]], 8), char_wood(), Vector3(q.x, 0, q.y))
	_part(bed, rag_mesh(1.9, 1.2, Color(0.42, 0.16, 0.40), Color(0.88, 0.70, 0.44), 7), painted("cloth", {"grain": 0.0}), Vector3(0, 2.4, -1.3))
	WorldProps.collider(bed, Vector3(1.8, 0.9, 2.6), Vector3(0, 0.45, 0))
	var box := Chest.new("keep_box", "You find 30 SUNSTONES, the pay he never collected, and a note: \"If you are the relief, you can have it.\"")
	box.position = Vector3(26.6, UP, -57.0)
	box.rotation.y = 0.2
	_root.add_child(box)
	box.opened.connect(func() -> void: GameState.add_sunstones(30))
	window(r, 0.25, 2.5, 1.5, 2.8, [Color(0.95, 0.45, 0.85), Color(1.0, 0.8, 0.5), Color(0.55, 0.2, 0.7)])
	_light(Vector3(28, UP + 4.6, -52), Color(1.0, 0.78, 0.60), 2.8, 11.0)
	dress_room("solar", 6, [Vector3(36, 0, -51), Vector3(28, 0, -59), Vector3(33, 0, -57), Vector3(35.5, 0, -49.5)])
	_say("solar", "Flick: \"The castle was on fire, and he still made his bed!\"")


# ====================================================================== the chapel

## What the window shows at a place in it, as seen from in here: the arms, but turned round.
func _pane(x: int, y: int) -> Color:
	const NX := 30
	const NY := 34
	var u: float = absf((x + 0.5) / NX * 2.0 - 1.0)
	var up: float = 1.0 - (y + 0.5) / NY
	if up > 0.60 + 0.40 * pow(maxf(0.0, 1.0 - u), 0.62):
		return Color(0, 0, 0, 0)
	var j: float = 0.82 + 0.3 * absf(sin(x * 12.9 + y * 78.2))
	var hx: int = x - 4
	var hy: int = y - 9
	if hx >= 0 and hx < 22 and hy >= 0 and hy < 22:
		var foot: float = 11.0 if hy < 13 else 11.0 * sqrt(maxf(0.0, 1.0 - pow((hy - 12.5) / 11.0, 2.2)))
		if absf(hx - 10.5) < foot:
			if hx == 10 or hx == 11 or hy == 10 or hy == 11:
				if hx in [10, 11] and hy in [10, 11] or hx == 10 or hy == 10:
					return Color(1.0, 0.80, 0.34) * j
			var right: bool = hx > 10
			var low: bool = hy > 10
			var s: String = RIGHT_ARMS[(2 if low else 0) + (0 if right else 1)]      # left for right
			var gx: int = (hx - 11 if right else hx) - 1
			var gy: int = (hy - 11 if low else hy) - 1
			return (COATS[s][1] if dot(s, 8 - gx, gy) else COATS[s][0].lightened(0.12)) * j
	var ray: int = int(floor(atan2(y - 19.0, x - 14.5) * 14.0 / PI))
	return [Color(0.46, 0.26, 0.86), Color(0.22, 0.36, 0.92), Color(0.86, 0.34, 0.52)][posmod(ray, 3)] * j * 0.8


func _chapel() -> void:
	var r: Room = enter("chapel")
	r.back = Vector3(0, UP + 0.3, -11.6)
	var zw: float = r.wall_at("s", 0.0) - 0.62
	b_window = broken("window", Vector3(0, UP, zw), PI)
	b_window.centre = Vector3(0, 3.2, 0.4)
	b_window.reach = 15.0
	var cell := 0.142
	for cy in 4:
		for cx in 3:
			var from := Vector2i(cx * 10, int(cy * 8.5))
			var to := Vector2i(cx * 10 + 10, int((cy + 1) * 8.5))
			var at := Vector3(((from.x + to.x) * 0.5 - 15.0) * cell, 1.15 + (34 - (from.y + to.y) * 0.5) * cell, 0.0)
			piece(b_window, mosaic(30, 34, cell, _pane, from, to, 0.13), glass(Color.WHITE, 1.35), at)
	var frame := func(parent: Node3D) -> void:
		var pts := PackedVector3Array()
		for k in 15:
			var u: float = ARCH_U[k]
			pts.append(Vector3(u * 2.25, 1.1 + 4.95 * (0.60 + 0.40 * pow(1.0 - absf(u), 0.62)), 0.0))
		pts.insert(0, Vector3(-2.25, 1.0, 0))
		pts.append(Vector3(2.25, 1.0, 0))
		_part(parent, MeshKit.tube(pts, _same(0.18, pts.size()), 8, Vector3.BACK), stone("chapel"), Vector3.ZERO)
		_part(parent, MeshKit.round_box(Vector3(5.0, 0.3, 0.6), 0.08, 0.04), stone("chapel"), Vector3(0, 0.98, 0.1))
	var fr := Node3D.new()
	fr.position = Vector3(0, UP, zw)
	fr.rotation.y = PI
	_root.add_child(fr)
	frame.call(fr)
	_part(fr, mosaic(30, 34, cell, func(x: int, y: int) -> Color: return Color(0.02, 0.015, 0.03) if _pane(x, y).a > 0.5 else Color(0, 0, 0, 0), Vector2i.ZERO, Vector2i(-1, -1), -0.02), painted("lead", {"grain": 0.0}), Vector3(0, 1.15 + 17 * cell, -0.05))
	_part(b_window.ruin, mosaic(30, 34, cell, func(x: int, y: int) -> Color: return _pane(x, y) * 0.8 if minf(minf(x, 29 - x), 33 - y) + 1.6 * sin(x * 1.3 + y * 0.9) < 1.2 else Color(0, 0, 0, 0)), glass(Color.WHITE, 0.8), Vector3(0, 1.15 + 17 * cell, 0))
	for k in 16:
		_part(b_window.ruin, MeshKit.gem(3, 0.5, 0.5, 0.5, 0.1), glass([Color(0.4, 0.3, 0.9), Color(0.9, 0.4, 0.4), Color(1.0, 0.8, 0.3)][k % 3], 0.8), Vector3(sin(k * 2.4) * 2.0, 0.04, 0.6 + absf(cos(k * 1.7)) * 1.4), Vector3(0.16, 0.03, 0.12))
	for e: Array in [[-1.6, 3.6, Color(0.9, 0.5, 0.5)], [1.6, 3.6, Color(0.5, 0.6, 1.0)], [0.0, 2.2, Color(1.0, 0.85, 0.6)]]:
		var l := _light(Vector3(e[0], UP + float(e[1]), zw - 2.0), e[2], 0.0, 10.0)
		_glass_lights.append(l)
	b_window.mended.connect(func(on: bool) -> void:
		for l in _glass_lights:
			create_tween().tween_property(l, "light_energy", 2.6 if on else 0.0, 0.8)
		if on:
			mark("saw_window")
		if on and once("window"):
			tell("The evening light shines through the window, and you can see the coat of arms on the floor."))
	carving(Vector3(-3.0, UP, zw - 1.7), PI + 0.3, T_GLASS, "Read the plate under the window")
	# pews, in the order they were left in
	for e: Array in [[-3.4, -7.4, 0.05], [3.4, -7.6, -0.04], [-3.2, -4.9, -0.12], [3.5, -4.8, 0.3], [3.0, -2.2, 0.02]]:
		var b := StaticBody3D.new()
		b.position = Vector3(e[0], UP, e[1])
		b.rotation.y = e[2]
		_root.add_child(b)
		_part(b, MeshKit.round_box(Vector3(3.2, 0.12, 0.5), 0.03, 0.02), char_wood(), Vector3(0, 0.48, 0))
		_part(b, MeshKit.round_box(Vector3(3.2, 0.6, 0.10), 0.03, 0.03), oak(), Vector3(0, 0.80, -0.26))
		for sx: float in [-1.5, 1.5]:
			_part(b, MeshKit.round_box(Vector3(0.12, 1.1, 0.6), 0.03, 0.02), oak(), Vector3(sx, 0.55, 0))
		WorldProps.collider(b, Vector3(3.2, 0.55, 0.55), Vector3(0, 0.27, 0))
	# the altar, and on it a row of little birds somebody carved
	crate(Vector3(0, UP, zw - 2.2), Vector3(2.6, 0.95, 0.9), 0.0, stone("chapel"))
	for k in 5:
		_part(_root, MeshKit.tube(PackedVector3Array([Vector3(-0.09, 0.05, 0), Vector3(0, 0.12, 0), Vector3(0.10, 0.20, 0), Vector3(0.17, 0.19, 0)]), [0.01, 0.07, 0.05, 0.008], 7), brass(), Vector3(-0.8 + k * 0.4, UP + 0.96, zw - 2.2))
	var birds := Interactable.new("Look at the little birds", 1.7, func() -> void: tell("Five little brass birds are sitting in a row, looking out of the window. There is an empty place for a sixth one.\n---\nFlick: \"I'd fit there! They're just my size.\""))
	birds.position = Vector3(0, UP + 1.0, zw - 3.4)
	_root.add_child(birds)
	for a: float in [0.35, 2.8]:
		window(r, a, 2.5, 1.2, 2.7, [Color(0.35, 0.4, 1.0), Color(0.8, 0.5, 1.0), Color(1.0, 0.8, 0.45)], 1.8)
	_light(Vector3(0, UP + 5.4, -5), Color(0.90, 0.80, 1.0), 2.8, 13.0)
	brazier(Vector3(5.4, UP, 1.0), 1.8, 7.0)
	dress_room("chapel", 7, [Vector3(0, 0, 4), Vector3(-3, 0, 4), Vector3(3, 0, 4), Vector3(7.6, 0, -1.4), Vector3(-7.6, 0, -1.4), Vector3(-8, 0, -5)])
	_pack("chapel", "chapel", [["g", Vector3(-3, UP + 0.1, -2.6)], ["g", Vector3(4, UP + 0.1, -0.6)]])


# ====================================================================== the bell stair

func _bell_stair() -> void:
	var r: Room = enter("bellstair")
	r.back = Vector3(-12.6, UP + 0.3, -5.0)
	b_half1 = broken("half_low", STAIR_C)
	b_half1.centre = Vector3(cos(1.8) * 4.6, 2.2, sin(1.8) * 4.6)
	b_half1.reach = 9.0
	steps_round(b_half1.whole, 3.5, 6.0, deg_to_rad(34), deg_to_rad(168), 0.0, 4.5, stone("tower"))
	b_half2 = broken("half_high", STAIR_C)
	b_half2.centre = Vector3(cos(-1.2) * 4.6, 6.8, sin(-1.2) * 4.6)
	b_half2.reach = 10.0
	steps_round(b_half2.whole, 3.5, 6.0, deg_to_rad(233), deg_to_rad(345), 4.6, 9.0, stone("tower"))
	# all that is left between the two: a corbel, out of reach of a step but not of a jump
	var perch := StaticBody3D.new()
	perch.position = STAIR_C
	_root.add_child(perch)
	for k in 2:
		var ps := PackedVector3Array()
		for j in 2:
			var a: float = deg_to_rad(206.0 + 13.0 * (k + j))
			var o := Vector3(cos(a), 0, sin(a))
			for q: Vector2 in [Vector2(3.9, 4.6), Vector2(6.3, 4.6), Vector2(6.3, 4.0), Vector2(4.6, 4.05)]:
				ps.append(o * q.x + Vector3(0, q.y, 0))
		var l: Array = lump8(ps)
		_part(perch, l[0], stone("tower"), l[1])
		perch.add_child(hull_of(ps))
	for e: Array in [[1.1, 0], [2.2, 1], [4.3, 2], [5.3, 3]]:
		heap(Vector3(cos(float(e[0])) * 4.6, 0, sin(float(e[0])) * 4.6), 0.9, 8, 110 + int(e[1]), "tower", false, (b_half1 if int(e[1]) < 2 else b_half2).ruin)
	# the bell-rope, burnt off out of reach
	_part(_root, MeshKit.tube(PackedVector3Array([STAIR_C + Vector3(0, 8.4, 0), STAIR_C + Vector3(0.05, 6.4, 0), STAIR_C + Vector3(-0.03, 4.8, 0)]), [0.05, 0.05, 0.02], 6), paint("rope", Color(0.56, 0.42, 0.26), {"outline": 0.008}), Vector3.ZERO)
	sconce(r, 0.65, 2.6)
	sconce(r, 3.4, 6.6)
	_light(STAIR_C + Vector3(0, 5.2, 0), Color(1.0, 0.78, 0.60), 2.6, 11.0)
	hanging_cloth(r, 4.0, 4.0, 1.5, 2.8)
	pots([STAIR_C + Vector3(-1.2, 0, 1.6), STAIR_C + Vector3(-1.8, 0, 0.8)])
	_say("bellstair", "Flick: \"These stairs are broken in two places, and there's nothing in the middle! We have to mend them one half at a time.\"")


# ====================================================================== the portrait gallery

func _gallery() -> void:
	var r: Room = enter("gallery")
	r.back = Vector3(-20.0, UP + 0.3, -30.0)
	const TEXTS := [
		"SERGEANT BRAND and MASTER HOLT. They had a fight about a goose, and they do not talk to each other anymore.\n\nAt the high table, someone always has to sit between them. It is always the person who is NEWEST.",
		"CAPTAIN ALDOUS VANE. He asked the painter to show him at the gate.",
		"ALL OF US, IN SUMMER. There are forty-one soldiers in this painting.\n\nThe small one at the end of the back row did not stand still. You can only see a lot of red hair."]
	for i in 3:
		var x: float = [-22.6, -28.0, -33.4][i]
		var zw: float = r.wall_at("s", x) - 0.42
		var b := broken("portrait%d" % i, Vector3(x, UP, zw), PI)
		b.centre = Vector3(0, 2.3, 0.3)
		b.reach = 6.0
		_frame_piece(b.whole, 2.5, 2.9, true)
		_portrait(b, i)
		_frame_piece(b.ruin, 2.5, 2.9, false)
		_part(b.ruin, rag_mesh(2.2, 1.6, Color(0.30, 0.22, 0.14), Color(0.20, 0.14, 0.10), i + 20), painted("cloth", {"grain": 0.0}), Vector3(0, 3.6, 0.02))
		b_ports.append(b)
		var it := Interactable.new("Look at the portrait", 2.4, func() -> void:
			if i == 0:
				mark("saw_portrait")
			tell(TEXTS[i]))
		it.position = Vector3(0, 1.0, 1.5)
		it.enabled = false
		b.add_child(it)
		port_its.append(it)
		b.mended.connect(func(on: bool) -> void: it.enabled = on)
	# and one the fire never touched
	var t: Transform3D = wall_spot(r, 4.05, 0.42, 0.0)
	var cut := Node3D.new()
	cut.transform = t
	_root.add_child(cut)
	_frame_piece(cut, 1.9, 2.6, true)
	_part(cut, MeshKit.round_box(Vector3(1.7, 2.4, 0.04), 0.01), soot_mat(), Vector3(0, 2.3, -0.03))
	for k in 5:
		_part(cut, MeshKit.tube(PackedVector3Array([Vector3(-0.84 + 0.42 * k, 3.5, 0), Vector3(-0.80 + 0.40 * k, 3.36 - 0.08 * (k % 2), 0.05)]), [Vector2(0.18, 0.01), Vector2(0.03, 0.01)], 5), painted("canvas", {"grain": 0.0}), Vector3.ZERO)
	var it2 := Interactable.new("Look at the empty frame", 2.3, func() -> void: tell("This frame did not burn. Someone cut the picture out before the fire, and left a black thumb print.\n\nYour thumb fits it."))
	it2.position = t * Vector3(0, 1.0, 1.5)
	_root.add_child(it2)
	# a long carpet, burnt in the shape of somebody running
	_part(_root, MeshKit.round_box(Vector3(17.0, 0.04, 2.4), 0.02, 0.0), paint("carpet", Color(0.44, 0.12, 0.10), {"outline": 0.0, "grain": 0.5, "grain_scale": 4.0}), Vector3(-27.6, UP + 0.02, -30))
	for sz: float in [-1.0, 1.0]:
		_part(_root, MeshKit.round_box(Vector3(17.0, 0.045, 0.14), 0.02, 0.0), paint("braid", Color(0.80, 0.64, 0.28), {"outline": 0.0, "grain": 0.4}), Vector3(-27.6, UP + 0.022, -30 + sz * 1.0))
	for k in 9:
		boot_print(Vector3(-35.2 + k * 1.7, UP + 0.055, -30 + 0.17 * (1 if k % 2 == 0 else -1)), -PI * 0.5, k % 2 == 0, 1.0, true, 1.0)
	for x: float in [-31.0, -25.0]:
		_light(Vector3(x, UP + 4.2, -30), Color(1.0, 0.88, 0.62), 2.6, 11.0)
	window(r, PI, 2.5, 1.8, 3.0, [Color(0.75, 0.9, 0.35), Color(1.0, 0.85, 0.45), Color(0.4, 0.6, 0.25)], 2.0)
	dress_room("gallery", 8, [Vector3(-22.6, 0, -23), Vector3(-28, 0, -23), Vector3(-33.4, 0, -23), t.origin, Vector3(-38.5, 0, -30)])
	pots([Vector3(-36.6, UP, -33.4), Vector3(-36.0, UP, -34.2)])
	_say("gallery", "Flick: \"I don't like these paintings. The fire burned all of their eyes away.\"")
	_pack("gallery", "gallery", [["D", Vector3(-30, UP + 0.1, -31)], ["m", Vector3(-33, UP + 3.0, -28)], ["m", Vector3(-26, UP + 3.0, -33)]])


func _frame_piece(parent: Node3D, w: float, h: float, gilt: bool) -> void:
	for e: Array in [[Vector3(0, 2.3 + h * 0.5, 0), Vector3(w + 0.3, 0.26, 0.18)], [Vector3(0, 2.3 - h * 0.5, 0), Vector3(w + 0.3, 0.26, 0.18)], [Vector3(-w * 0.5, 2.3, 0), Vector3(0.24, h, 0.18)], [Vector3(w * 0.5, 2.3, 0), Vector3(0.24, h, 0.18)]]:
		_part(parent, MeshKit.round_box(e[1], 0.06, 0.03, int(w * 9.0)), brass() if gilt else char_wood(), e[0])


## The paintings themselves, all in flat paint.
func _portrait(b: Broken, which: int) -> void:
	var flat_ := func(m: Mesh, c: Color, pos: Vector3, scl: Vector3) -> void:
		piece(b, m, paint("pt" + c.to_html(), c, {"outline": 0.0, "rim": 0.0, "grain": 0.25, "grain_scale": 7.0}), pos + Vector3(0, 0, 0.05), Vector3.ZERO, scl * Vector3(1, 1, 0.03))
	var man := MeshKit.column([[-0.9, 0.36, 0.36], [0.1, 0.42, 0.42], [0.42, 0.30, 0.30], [0.55, 0.10, 0.10]], 12)
	piece(b, MeshKit.round_box(Vector3(2.4, 2.8, 0.06), 0.01), paint("ground%d" % which, [Color(0.30, 0.22, 0.12), Color(0.20, 0.13, 0.13), Color(0.36, 0.44, 0.40)][which], {"outline": 0.0, "grain": 0.4, "grain_scale": 5.0}), Vector3(0, 2.3, 0))
	var skin_ := Color(0.90, 0.68, 0.52)
	match which:
		0:
			for sx: float in [-1.0, 1.0]:
				flat_.call(man, Color(0.20, 0.26, 0.50) if sx < 0.0 else Color(0.42, 0.26, 0.16), Vector3(sx * 0.52, 1.95, 0.01), Vector3(1.1, 1.1, 1))
				flat_.call(_ball, skin_, Vector3(sx * 0.60, 2.72, 0.02), Vector3(0.22, 0.26, 1))
				flat_.call(_ball, Color(0.18, 0.12, 0.08) if sx < 0.0 else Color(0.62, 0.60, 0.58), Vector3(sx * 0.52, 2.86, 0.03), Vector3(0.24, 0.16, 1))
				flat_.call(_ball, Color(0.18, 0.12, 0.08) if sx < 0.0 else Color(0.62, 0.60, 0.58), Vector3(sx * 0.70, 2.58, 0.035), Vector3(0.14, 0.08, 1))
		1:
			flat_.call(MeshKit.round_box(Vector3(2.2, 2.0, 0.5), 0.1), Color(0.34, 0.30, 0.30), Vector3(0, 2.2, 0.0), Vector3.ONE)
			flat_.call(MeshKit.round_box(Vector3(1.4, 1.9, 0.5), 0.3), Color(0.09, 0.07, 0.08), Vector3(0, 2.0, 0.008), Vector3.ONE)
			flat_.call(man, Color(0.60, 0.64, 0.72), Vector3(0, 1.98, 0.02), Vector3(1.05, 1.15, 1))
			flat_.call(man, Color(0.52, 0.07, 0.07), Vector3(0, 1.80, 0.028), Vector3(0.5, 0.95, 1))
			flat_.call(_ball, skin_, Vector3(0, 2.80, 0.03), Vector3(0.21, 0.26, 1))
			flat_.call(_ball, Color(0.50, 0.48, 0.48), Vector3(0, 2.64, 0.04), Vector3(0.17, 0.12, 1))
			flat_.call(MeshKit.round_box(Vector3(0.07, 2.4, 0.5), 0.02), Color(0.24, 0.15, 0.09), Vector3(0.62, 2.25, 0.03), Vector3.ONE)
		2:
			for row in 3:
				for k in 7:
					var x: float = -0.98 + k * 0.32 + 0.12 * (row % 2)
					var y: float = 1.55 + row * 0.46
					if row == 2 and k == 6:
						flat_.call(MeshKit.blob(8, 0.25, 1.6), Color(0.90, 0.27, 0.06), Vector3(1.02, y + 0.20, 0.02), Vector3(0.20, 0.17, 1))
						flat_.call(man, Color(0.52, 0.55, 0.60), Vector3(1.0, y - 0.18, 0.015), Vector3(0.36, 0.42, 1))
						continue
					flat_.call(man, [Color(0.46, 0.12, 0.10), Color(0.22, 0.26, 0.42), Color(0.44, 0.38, 0.28)][(k + row) % 3], Vector3(x, y, 0.045 - row * 0.012), Vector3(0.42, 0.55, 1))
					flat_.call(_ball, skin_.darkened(0.12 * (k % 3)), Vector3(x, y + 0.38, 0.05 - row * 0.012), Vector3(0.10, 0.12, 1))


# ====================================================================== the minstrels' gallery, over the red hall

func _minstrels() -> void:
	var r: Room = enter("hallup")
	r.back = Vector3(-28, UP + 0.3, -47.6)
	var outline := PackedVector2Array()
	for i in 60:
		outline.append(r.edge(TAU * i / 60.0, 0.5))
	var chew := func(z0: float, z1: float, side: float) -> PackedVector2Array:
		var p := PackedVector2Array([Vector2(-60, z0), Vector2(-10, z0)])
		for k in 26:
			p.append(Vector2(-10 - k * 2.0, z1 + side * 0.18 * sin(k * 2.3)))
		return p
	slab(Geometry2D.intersect_polygons(outline, chew.call(-40.0, -49.7, 1.0)), UP, 0.6, rings("hall", Vector2(-30, -47)))
	slab(Geometry2D.intersect_polygons(outline, chew.call(-70.0, -60.5, -1.0)), UP, 0.6, rings("hall", Vector2(-30, -63)))
	for x: float in [-43.0, -40.4, -37.8, -26.0, -23.4, -21.0]:
		var b := StaticBody3D.new()
		b.position = Vector3(x, UP, -49.4)
		_root.add_child(b)
		var tall: float = 0.75 + 0.2 * sin(x * 3.0)
		_part(b, MeshKit.round_box(Vector3(2.0, 0.14, 0.18), 0.03, 0.03), oak(), Vector3(0, tall, 0)).rotation.z = 0.05 * sin(x)
		for k in 4:
			_part(b, MeshKit.column([[0.0, 0.07, 0.07], [0.3, 0.10, 0.10], [0.62, 0.05, 0.05]], 8), char_wood(), Vector3(-0.75 + k * 0.5, 0, 0), Vector3(1, tall / 0.66, 1))
		WorldProps.collider(b, Vector3(2.0, tall, 0.2), Vector3(0, tall * 0.5, 0))
	# what is left of the roof: rafters, against the sky
	for k in 5:
		var x: float = -42.5 + k * 5.4
		timber(Vector3(x, UP + 6.4, -64.0), Vector3(x + 0.4, UP + 8.8, -56.0 if k % 2 == 0 else -58.5), 0.5)
		if k != 2:
			timber(Vector3(x + 0.3, UP + 6.2, -46.4), Vector3(x + 0.1, UP + 8.9, -53.5), 0.5)
	timber(Vector3(-46, UP + 8.6, -55.6), Vector3(-19, UP + 9.0, -55.0), 0.6)
	# the chandelier: a cartwheel of iron and candles, that would bear a regiment
	b_chand = broken("chandelier", Vector3(HALL_C.x, 0, HALL_C.y))
	b_chand.centre = Vector3(0, UP - 0.2, 0)
	b_chand.reach = 11.0
	var y0: float = UP - 0.30
	piece(b_chand, MeshKit.ring(1.95, 1.95, Vector2(0.16, 0.14), 40, 8), iron(), Vector3(0, y0, 0))
	for k in 8:
		var a: float = k * PI / 4.0
		var l: Array = lump8(PackedVector3Array([Vector3(0.1, 0.12, -0.05), Vector3(0.1, 0.12, 0.05), Vector3(0.1, -0.02, 0.05), Vector3(0.1, -0.02, -0.05), Vector3(1.9, 0.12, -0.70), Vector3(1.9, 0.12, 0.70), Vector3(1.9, -0.02, 0.70), Vector3(1.9, -0.02, -0.70)]))
		piece(b_chand, l[0], oak(), Vector3(0, y0, 0) + Basis(Vector3.UP, a) * (l[1] as Vector3), Vector3(0, a, 0))
		piece(b_chand, MeshKit.column([[0.0, 0.13, 0.13], [0.05, 0.09, 0.09], [0.06, 0.06, 0.06], [0.34, 0.055, 0.055]], 9), paint("wax", Color(0.92, 0.84, 0.66), {"outline": 0.008}), Vector3(cos(a + 0.39) * 1.97, y0 + 0.10, sin(a + 0.39) * 1.97))
		piece(b_chand, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.01, 0.10, 0), Vector3(0, 0.22, 0)]), [0.03, 0.05, 0.004], 6), _flame_mat, Vector3(cos(a + 0.39) * 1.97, y0 + 0.44, sin(a + 0.39) * 1.97))
	for k in 3:
		var a: float = k * TAU / 3.0 + 0.2
		piece(b_chand, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 1.9, y0 + 0.1, sin(a) * 1.9), Vector3(cos(a) * 0.4, y0 + 5.0, sin(a) * 0.4), Vector3(0, y0 + 8.8, 0)]), [0.04, 0.04, 0.05], 5), iron(), Vector3.ZERO)
	WorldProps.cyl(b_chand.whole, 2.05, 0.3, Vector3(0, y0 - 0.12, 0))
	heap(Vector3(0, 0, 0), 1.6, 12, 120, "hall", false, b_chand.ruin)
	_part(b_chand.ruin, MeshKit.ring(1.95, 1.95, Vector2(0.14, 0.12), 34, 7), iron(), Vector3(0, 0.46, 0)).rotation = Vector3(0.14, 0, 0.09)      # one side on the boards, the other on the heap
	b_chand.mended.connect(func(on: bool) -> void:
		if on and once("chand"):
			tell("Flick: \"You're going to jump onto that chandelier, aren't you? I know that look.\""))
	chest_k4 = key_chest(Vector3(HALL_C.x, UP, -62.4), 0.0, false, "k4")
	# the band's things
	for e: Array in [[-38.0, 0.0], [-36.0, 0.6]]:
		var drum := StaticBody3D.new()
		drum.position = Vector3(e[0], UP, -47.6)
		_root.add_child(drum)
		_part(drum, MeshKit.column([[0.0, 0.42, 0.42], [0.04, 0.46, 0.46], [0.62, 0.46, 0.46], [0.66, 0.42, 0.42]], 16), paint("drum", Color(0.60, 0.10, 0.08), {"outline": 0.012, "grain": 0.3}), Vector3.ZERO)
		_part(drum, MeshKit.column([[0.0, 0.41, 0.41], [0.01, 0.40, 0.40]], 16), sign_wood(), Vector3(0, 0.66, 0))
		WorldProps.cyl(drum, 0.46, 0.68)
	carving(Vector3(-24.2, UP, -47.8), -0.3, "MUSICIANS, PLEASE\n\ndo not swing on the chandelier.\nThis means you, Corporal Finch.", "Read the notice")
	_light(Vector3(-32, UP + 4.0, -48), Color(1.0, 0.70, 0.46), 2.6, 13.0)
	_light(Vector3(-32, UP + 3.4, -62), Color(1.0, 0.66, 0.42), 2.4, 10.0)
	ashfall(Vector3(-32, UP + 4.0, -55), Vector3(11, 4, 7), 70)
	pots([Vector3(-41.6, UP, -47.8), Vector3(-37.6, UP, -62.6), Vector3(-26.6, UP, -62.4)])
	_pack("hallup", "hallup", [["m", Vector3(-38, UP + 3.0, -49)], ["u", Vector3(-24.5, UP + 0.4, -47.6)]])


func flue_whole() -> bool:
	return b_flue != null and b_flue.on


func _restore_upper() -> void:
	if done("solar"):
		_set_door(door_solar, true)
	if done("arms"):
		for k in 4:
			quarters[k] = CHARGES.find(RIGHT_ARMS[k])
		_paint_quarters()
		keep_it(b_frame)
		_show_quarters(true)
