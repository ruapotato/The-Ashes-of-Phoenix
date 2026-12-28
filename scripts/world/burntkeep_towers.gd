class_name BurntKeepTowers
extends BurntKeepUpper
## The Burnt Keep, the roofs (floor y = 18), under the open sky: the Leads, the Battlements round the top of the
## ward (the Round, key 5), the Belfry (the hour), the Clock Room, and the Beacon at the top of the chimney.

const TOP := 18.0
const RING0 := 11.2
const RING1 := 16.8
const BELFRY := Vector3(-21.0, TOP, -5.0)
const WATCHES: Array[String] = ["candle", "hound", "owl", "moon", "cat", "cock"]
const RIGHT_WATCH := 3

const T_BELL := "WATCH BELL\n\nRing for the watch that is COMING ON. Strokes are on the board.\nThe IRON HAND only."
const T_CLOCK := "GATE CLOCK\n\nStops when the gate is shut."

# battlements
var b_span: Broken
var husk: BurntKeepHusk
var draw: Node3D
var draw_it: Interactable
var _draw_body: StaticBody3D
# belfry
var b_bell: Broken
var bell: Struck
var ring_it: Interactable            # the iron hand, on its chain, by the bell
var strokes := 0                     # rung so far
var _quiet := 0.0                    # how long since
var watch := 0
var _dial_hand: Node3D
# clock room
var lock_clock: StaticBody3D
var b_clock: Broken
var clock_it: Interactable
var _clock_hands: Array[Node3D] = []
var _clock_t := 0.0
# beacon
var chest_hand: Chest
var beacon: FireTarget
var _lost_t := 0.0


func _build_towers() -> void:
	_build_roofs()
	_battlements()
	_leads()
	_belfry()
	_clock_room()
	_beacon()


## Everything between the towers, as far as the edge of the moor: roofs that ran, and set.
func _build_roofs() -> void:
	_roofs = Node3D.new()
	add_child(_roofs)
	var n := FastNoiseLite.new()
	n.seed = 9
	n.frequency = 0.06
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var radii: Array[float] = [16.9, 18.5, 21.0, 24.0, 28.0, 33.0, 39.0, 46.0, 54.0, 64.0, 90.0]
	for i in 73:
		var a: float = TAU * i / 72.0
		for j in radii.size():
			var p := Vector2(cos(a), sin(a)) * radii[j]
			var gable: float = 1.5 * absf(sin(p.x * 0.35 + 0.4)) + 1.3 * n.get_noise_2d(p.x, p.y)
			var y: float = 15.6 + gable - pow(maxf(0.0, radii[j] - 44.0), 1.15) * 0.45
			# (they part round the weight shaft, which comes up through them)
			var off: float = p.distance_to(Vector2(-59.0, 0.0))
			if off < 19.0:
				y = minf(y, lerpf(7.6, y, smoothstep(14.0, 19.0, off)))
			verts.append(Vector3(p.x, y, p.y - 30.0))
			uvs.append(p * 0.8)
	for i in 72:
		for j in radii.size() - 1:
			var p0: int = i * radii.size() + j
			var p1: int = p0 + radii.size()
			idx.append_array(PackedInt32Array([p0, p1, p0 + 1, p1, p1 + 1, p0 + 1]))
	for i in range(0, idx.size(), 3):
		if (verts[idx[i + 2]] - verts[idx[i]]).cross(verts[idx[i + 1]] - verts[idx[i]]).y < 0.0:
			var t: int = idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = t
	_part(_roofs, MeshKit.build(verts, uvs, idx), paint("leadroof", Color(0.20, 0.20, 0.25), {"outline": 0.0, "grain": 0.5, "grain_scale": 0.9, "rim": 0.0}), Vector3.ZERO)
	var g := RandomNumberGenerator.new()
	g.seed = 14
	var list: Array = []
	for i in 60:
		var a: float = g.randf() * TAU
		var rr: float = g.randf_range(24.0, 50.0)
		var p := Vector3(cos(a) * rr, 14.3, -30 + sin(a) * rr)
		if p.x > -31 and p.x < -7 and p.z > -14 or absf(p.x) < 13.5 and p.z > -16 or absf(absf(p.x) - 32.0) < 14.0 and absf(p.z + 30.0) < 13.5 or Vector2(p.x + 59.0, p.z + 30.0).length() < 15.0:
			continue
		var h: float = g.randf_range(2.0, 5.5)
		list.append([MeshKit.round_box(Vector3(g.randf_range(0.8, 2.4), h, g.randf_range(0.8, 1.8)), 0.12, 0.12, i % 7), Transform3D(Basis.from_euler(Vector3(g.randf_range(-0.12, 0.12), g.randf() * TAU, g.randf_range(-0.12, 0.12))), p + Vector3(0, h * 0.4, 0))])
	_part(_roofs, bunch(list), stone("tower"), Vector3.ZERO)
	_roofs.visible = false


# ====================================================================== the battlements

func _battlements() -> void:
	var r: Room = enter("batt")
	r.back = Vector3(0, TOP + 0.3, -15.6)
	var c := Vector2(0, -30)
	for e: Array in [[-25.0, 15.0], [65.0, 115.0], [165.0, 200.0]]:
		slab([sector(c, RING0, RING1, e[0], e[1], 0.12)], TOP, 0.9, rings("tower", c + Vector2(e[0], 3)))
		_merlons(c, float(e[0]), float(e[1]))
	b_span = broken("span", _mid(115.0, 165.0), _yaw(115.0, 165.0))
	b_span.centre = Vector3(0, 0.3, 0)
	b_span.reach = 13.0
	span(b_span, _gap(115.0, 165.0) + 0.7, 2.2, stone("tower"), false)
	b_span.mended.connect(func(on: bool) -> void:
		if on and once("span") and not done("round"):
			tell("Something at the far end has not moved for a very long time. Now it starts to walk.\n---\nFlick: \"It's coming over here! And it isn't even looking where it's going.\""))
	# the drawbridge to the beacon, wound up on this side
	draw = Node3D.new()
	var p0: Vector2 = c + Vector2(cos(deg_to_rad(65.0)), sin(deg_to_rad(65.0))) * 12.6
	draw.position = Vector3(p0.x, TOP - 0.10, p0.y)
	draw.rotation.y = _yaw(65.0, 15.0)
	_root.add_child(draw)
	_draw_body = StaticBody3D.new()
	_draw_body.rotation.z = 1.35
	draw.add_child(_draw_body)
	var long: float = _gap(65.0, 15.0) + 0.6
	for k in 11:
		_part(_draw_body, MeshKit.round_box(Vector3(long / 11.0 - 0.05, 0.2, 2.3), 0.04, 0.04, k), oak() if k % 4 != 1 else char_wood(), Vector3(long * (k + 0.5) / 11.0, 0, 0))
	for sz: float in [-0.8, 0.8]:
		_part(_draw_body, MeshKit.round_box(Vector3(long, 0.14, 0.2), 0.04, 0.03), iron(), Vector3(long * 0.5, -0.12, sz))
	WorldProps.collider(_draw_body, Vector3(long, 0.24, 2.3), Vector3(long * 0.5, 0, 0))
	var lv: Array = lever(Vector3(3.2, TOP, -16.6), PI * 0.5 + 0.6, "Let down the drawbridge", func() -> void:
		if done("draw"):
			tell("The drawbridge is already down.")
			return
		mark("draw")
		_draw_down(false)
		tell("The drawbridge comes down with a loud crash. You can walk over to the beacon tower now."))
	draw_it = lv[0]
	draw_it.reach = 1.9
	for e: Array in [[-5.0, 15.4], [108.0, 15.2], [172.0, 15.6]]:
		var a: float = deg_to_rad(e[0])
		_light(Vector3(cos(a) * 13.6, TOP + 2.6, -30 + sin(a) * 13.6), Color(1.0, 0.72, 0.54), 2.4, 12.0)
	ashfall(Vector3(0, TOP + 5.0, -26), Vector3(17, 5, 17), 130)
	heap(Vector3(cos(3.4) * 15.2, TOP, -30 + sin(3.4) * 15.2), 0.9, 9, 140, "tower")
	pots([Vector3(-5.1, TOP, -16.3), Vector3(14.6, TOP, -34.2)])


func _mid(a0: float, a1: float) -> Vector3:
	var o := Vector3(0, TOP, -30)
	return (o + Vector3(cos(deg_to_rad(a0)), 0, sin(deg_to_rad(a0))) * 12.6 + o + Vector3(cos(deg_to_rad(a1)), 0, sin(deg_to_rad(a1))) * 12.6) * 0.5


func _gap(a0: float, a1: float) -> float:
	return 2.0 * 12.6 * absf(sin(deg_to_rad(a1 - a0) * 0.5))


## The turn that lays local +x along the line from the ring's edge at a0 to its edge at a1.
func _yaw(a0: float, a1: float) -> float:
	var d := Vector2(cos(deg_to_rad(a1)) - cos(deg_to_rad(a0)), sin(deg_to_rad(a1)) - sin(deg_to_rad(a0)))
	return atan2(-d.y, d.x)


func _merlons(c: Vector2, a0: float, a1: float) -> void:
	var body := StaticBody3D.new()
	_root.add_child(body)
	var n: int = int((a1 - a0) / 7.0)
	var g := RandomNumberGenerator.new()
	g.seed = int(a0) + 400
	var list: Array = []
	for i in n:
		var a: float = deg_to_rad(lerpf(a0, a1, (i + 0.5) / n))
		var p := Vector3(c.x + cos(a) * 16.5, TOP, c.y + sin(a) * 16.5)
		if absf(sin(a)) * 16.5 < 2.7 or p.z > -14.4 and absf(p.x) < 6.6:
			continue
		var tall: float = (1.9 if i % 2 == 0 else 1.0) * g.randf_range(0.85, 1.1)
		list.append([MeshKit.round_box(Vector3(0.8, tall + 1.0, 2.12), 0.10, 0.09, i), Transform3D(Basis(Vector3.UP, -a), p + Vector3(0, tall * 0.5 - 0.5, 0))])
		WorldProps.collider(body, Vector3(0.8, 3.4, 2.2), p + Vector3(0, 1.7, 0), Vector3(0, -a, 0))
	if not list.is_empty():
		_part(_root, bunch(list), stone("tower"), Vector3.ZERO)


func _draw_down(at_once: bool) -> void:
	if at_once:
		_draw_body.rotation.z = 0.0
		return
	Sfx.play("ring", -6.0, 0.7)
	var tw := create_tween()
	tw.tween_property(_draw_body, "rotation:z", 0.0, 0.8).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_callback(func() -> void: Sfx.play("stone", 0.0, 0.7)).set_delay(0.35)


func _wake_round() -> void:
	husk = BurntKeepHusk.new()
	var at := func(deg: float, r: float) -> Vector3: return Vector3(cos(deg_to_rad(deg)) * r, TOP, -30 + sin(deg_to_rad(deg)) * r)
	husk.path = [at.call(193.0, 14.0), at.call(168.0, 12.6), at.call(112.0, 12.6), at.call(88.0, 14.4)]
	husk.gap = Vector2i(1, 2)
	husk.bridge = b_span
	husk.position = husk.path[0]
	husk.rotation.y = PI
	add_child(husk)
	husk.fell.connect(_on_round_fell)


func _on_round_fell(where: Vector3) -> void:
	mark("round")
	get_tree().create_timer(1.35, false).timeout.connect(func() -> void:
		Sfx.play("shatter", -2.0, 0.5)
		Sfx.play("stone", -4.0, 0.7)
		if is_instance_valid(husk):
			husk.queue_free()
		_lay_wreck(Vector3(where.x, 0, where.z))
		tell("It just keeps on walking, and it falls all the way down.\n\nYou hear a loud crash in the yard below, and then the sound of a KEY.\n---\nFlick: \"It didn't even notice that the bridge was gone!\""))


func _lay_wreck(at: Vector3) -> void:
	var keep: Node3D = _root
	_root = R("ward").node
	_wreck = Node3D.new()
	_wreck.position = Vector3(clampf(at.x, -9.0, -7.2), 0, clampf(at.z, -24.0, -21.6))
	_root.add_child(_wreck)
	var m: Dictionary = BurntKeepArmour.suit_mats(0.55, false)
	var g := RandomNumberGenerator.new()
	g.seed = 3
	for e: Array in BurntKeepArmour.pieces():
		if e[0] in ["head", "torso", "arm_l", "leg_r"]:
			WorldProps.part(_wreck, e[1], m[e[2]], Vector3(g.randf_range(-0.3, 0.3), 0.15, g.randf_range(-0.3, 0.3)) + {"head": Vector3(0.9, 0, 0.3), "torso": Vector3(0, 0.05, 0), "arm_l": Vector3(-0.8, 0, 0.7), "leg_r": Vector3(0.3, 0.1, -0.9)}[e[0]], e[5], Vector3(1.4, g.randf() * 0.4, 0.3))
	_part(_wreck, MeshKit.ring(0.16, 0.16, Vector2(0.025, 0.025), 18, 5), _gold, Vector3(0.1, 0.42, 0.3))
	_part(_wreck, MeshKit.round_box(Vector3(0.07, 0.42, 0.05), 0.02), _gold, Vector3(0.26, 0.24, 0.34))
	_light(Vector3(0, 1.0, 0.3), Color(1.0, 0.80, 0.40), 1.8, 4.0, _wreck)
	key5_it = Interactable.new("Take the key", 2.0, func() -> void:
		key5_it.enabled = false
		give_key("k5")
		tell("You found a SMALL KEY on a big ring. The label says CLOCK ROOM."))
	key5_it.position = Vector3(0, 0.8, 0.3)
	_wreck.add_child(key5_it)
	_root = keep


# ====================================================================== the leads

func _leads() -> void:
	var r: Room = enter("leads")
	r.back = Vector3(0, TOP + 0.3, -9.0)
	var edge: PackedVector2Array = sector(Vector2(0, -30), RING0, RING1, 65.0, 115.0, 0.12)
	var pieces: Array = []
	for p in Geometry2D.clip_polygons(rect_poly(-8.0, 8.0, -18.6, -12.4), edge):
		for q in Geometry2D.intersect_polygons(p, rect_poly(-60, 60, -17.0, 60)):
			pieces.append(q)
	pieces.append(rect_poly(-11.0, 11.0, -12.4, 9.4))
	slab(pieces, TOP, 0.9, rings("tower", Vector2(0, -1.5)))
	var body := StaticBody3D.new()
	_root.add_child(body)
	var list: Array = []
	var put := func(p: Vector3, along_x: bool, i: int) -> void:
		var tall: float = 1.7 if i % 2 == 0 else 0.95
		list.append([MeshKit.round_box(Vector3(2.0, tall, 0.8) if along_x else Vector3(0.8, tall, 2.0), 0.10, 0.09, i % 6), Transform3D(Basis.IDENTITY, p + Vector3(0, tall * 0.5, 0))])
		WorldProps.collider(body, Vector3(2.1, 3.4, 0.8) if along_x else Vector3(0.8, 3.4, 2.1), p + Vector3(0, 1.7, 0))
	for i in 11:
		put.call(Vector3(-10.0 + i * 2.0, TOP, 9.0), true, i)
	for i in 11:
		var z: float = 8.0 - i * 1.98
		put.call(Vector3(10.7, TOP, z), false, i)
		if absf(z + 5.0) > 2.9:
			put.call(Vector3(-10.7, TOP, z), false, i + 1)
	for sx: float in [-1.0, 1.0]:          # it narrows, where it joins the round
		put.call(Vector3(sx * 9.3, TOP, -12.1), true, 1)
		for i in 2:
			put.call(Vector3(sx * 7.7, TOP, -13.4 - i * 2.0), false, i)
	_part(_root, bunch(list), stone("tower"), Vector3.ZERO)
	# the ridge of the chapel roof, and a weathercock somebody has dressed in a scarf
	for k in 10:
		_part(_root, MeshKit.round_box(Vector3(1.8 - 0.07 * k, 0.5, 1.5), 0.12, 0.06, k), stone("tower"), Vector3(0.2 * sin(k * 2.0), TOP + 0.18, 6.6 - k * 1.45)).rotation.z = 0.04 * sin(k * 3.0)
	WorldProps.collider(body, Vector3(1.6, 0.42, 14.4), Vector3(0, TOP + 0.21, 0.1))
	_part(_root, MeshKit.tube(PackedVector3Array([Vector3(7.0, TOP, 5.0), Vector3(7.0, TOP + 3.2, 5.0)]), [0.07, 0.04], 6), iron(), Vector3.ZERO)
	_part(_root, sign_mesh("cock", 1.0, Color(0, 0, 0, 0), Color(0.80, 0.58, 0.22)), painted("sign", {"grain": 0.0}), Vector3(7.0, TOP + 3.7, 5.0)).rotation.y = 0.7
	_light(Vector3(0, TOP + 3.4, -2), Color(1.0, 0.70, 0.54), 2.8, 17.0)
	brazier(Vector3(-7.6, TOP, 5.8), 2.0, 9.0)
	heap(Vector3(8.4, TOP, -4.6), 1.1, 10, 331, "tower")
	heap(Vector3(-8.6, TOP, 0.6), 0.9, 8, 332, "tower")
	timber(Vector3(-9.6, TOP + 0.1, 1.6), Vector3(-7.4, TOP + 1.3, -1.6), 0.34)
	pots([Vector3(9.2, TOP, -10.4), Vector3(9.5, TOP, -9.4)])
	_say("leads", "Flick: \"I can see our wood from up here!\"")
	_pack("leads", "leads", [["m", Vector3(-5, TOP + 3.2, 3)], ["m", Vector3(6, TOP + 3.2, -6)], ["c", Vector3(5, TOP + 0.3, 1)]])


func _tick_towers(ember: EmberPlayer) -> void:
	if husk == null and not done("round") and here in ["batt", "leads"]:
		_wake_round()
	if not here in ["batt", "leads"]:
		return
	var p: Vector3 = ember.global_position
	if here == "batt" and ember.is_on_floor():
		R("batt").back = Vector3(14.0, TOP + 0.3, -30.6) if p.x > 9.0 and p.z < -23.0 else (Vector3(-14.2, TOP + 0.3, -31.2) if p.x < -10.0 and p.z < -23.0 else Vector3(0, TOP + 0.3, -15.4))
	if p.y < TOP - 0.7 and flat_dist(p, Vector3(0, 0, -30)) > 13.0 and not ember.frozen and not riding:
		Sfx.play("swing", -4.0, 0.5)
		put_back(ember, R(here).back, true)
		if once("fell"):
			tell("You climb over the edge.\n\nThere is a flagpole to hold on to.")


# ====================================================================== the belfry

func _belfry() -> void:
	var r: Room = enter("belfry")
	r.back = BELFRY + Vector3(-3.4, 0.3, 2.4)
	var outline := PackedVector2Array()
	for i in 60:
		outline.append(r.edge(TAU * i / 60.0, 0.5))
	slab(_pieces(outline, [sector(Vector2(BELFRY.x, BELFRY.z), 3.35, 7.6, 259.0, 344.0)] as Array[PackedVector2Array]), TOP, 0.9, rings("tower", Vector2(BELFRY.x, BELFRY.z)))
	for k in 5:        # a rail round the hole
		var a: float = deg_to_rad(262.0 + 17.0 * k)
		var b := StaticBody3D.new()
		b.position = BELFRY + Vector3(cos(a) * 3.1, 0, sin(a) * 3.1)
		b.rotation.y = -a
		_root.add_child(b)
		_part(b, MeshKit.round_box(Vector3(0.12, 0.9, 1.1), 0.03, 0.03), oak() if k % 2 == 0 else char_wood(), Vector3(0, 0.45, 0))
		WorldProps.collider(b, Vector3(0.14, 0.9, 1.15), Vector3(0, 0.45, 0))
	# the frame, and in it nothing, or a bell
	for sx: float in [-1.0, 1.0]:
		var post := StaticBody3D.new()
		post.position = BELFRY + Vector3(0.0, 0, sx * 2.15)
		_root.add_child(post)
		for q: float in [-0.7, 0.7]:
			_part(post, MeshKit.tube(PackedVector3Array([Vector3(q, 0, 0), Vector3(q * 0.35, 2.4, 0), Vector3(0, 4.3, 0)]), [0.17, 0.15, 0.13], 6), oak(), Vector3.ZERO)
		WorldProps.cyl(post, 0.2, 4.2)
	_part(_root, MeshKit.tube(PackedVector3Array([BELFRY + Vector3(0, 4.3, -2.5), BELFRY + Vector3(0, 4.35, 0), BELFRY + Vector3(0, 4.3, 2.5)]), _same(0.20, 3), 7), oak(), Vector3.ZERO)
	b_bell = broken("bell", BELFRY)
	b_bell.centre = Vector3(0, 2.4, 0)
	b_bell.reach = 6.0
	var bronze := paint("bronze", Color(0.44, 0.30, 0.14), {"color2": Color(0.78, 0.58, 0.28), "gradient": 1.0, "outline": 0.016, "spec": 0.9})
	piece(b_bell, MeshKit.column([[1.05, 1.12, 1.12], [1.12, 1.16, 1.16], [1.35, 0.98, 0.98], [1.9, 0.78, 0.78], [2.6, 0.66, 0.66], [3.1, 0.58, 0.58], [3.35, 0.36, 0.36], [3.45, 0.06, 0.06]], 26, false), bronze, Vector3.ZERO)
	for y: float in [1.5, 2.9]:
		piece(b_bell, MeshKit.ring(0.95 if y < 2.0 else 0.62, 0.95 if y < 2.0 else 0.62, Vector2(0.035, 0.05), 30, 6), brass(), Vector3(0, y, 0))
	piece(b_bell, MeshKit.tube(PackedVector3Array([Vector3(0, 3.0, 0), Vector3(0, 1.6, 0), Vector3(0, 1.0, 0)]), [0.05, 0.06, 0.15], 8), iron(), Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:
		piece(b_bell, MeshKit.tube(PackedVector3Array([Vector3(0, 3.4, sx * 0.2), Vector3(0, 4.3, sx * 0.24)]), [0.07, 0.07], 6), iron(), Vector3.ZERO)
	bell = Struck.new()
	bell.collision_layer = 0
	bell.position = Vector3(0, 1.0, 0)
	b_bell.add_child(bell)
	WorldProps.cyl(bell, 1.0, 2.4)
	for k in 6:
		_part(b_bell.ruin, MeshKit.tube(MeshKit.bezier(Vector3(-0.4, 0, 0), Vector3(-0.2, 0.3, 0), Vector3(0.2, 0.3, 0), Vector3(0.45, 0.02, 0), 5), [Vector2(0.3, 0.05), Vector2(0.4, 0.05), Vector2(0.42, 0.05), Vector2(0.36, 0.05), Vector2(0.24, 0.05), Vector2(0.1, 0.04)], 6, Vector3.BACK), bronze, Vector3(cos(k * 1.1) * 0.9, 0.04, sin(k * 1.1) * 0.8)).rotation.y = k * 1.9
	b_bell.mended.connect(func(on: bool) -> void:
		bell.collision_layer = 1 if on else 0
		if on and once("bell"):
			tell("The bell goes back up piece by piece, humming, and hangs there waiting to be rung.\n---\nFlick: \"Now it looks like a real bell again!\""))
	bell.struck.connect(_strike_bell)
	# the board on the west wall: six watches, and the strokes that call each
	var d := Node3D.new()
	d.transform = wall_spot(r, PI, 0.45, 2.7)
	_root.add_child(d)
	_part(d, MeshKit.column([[-0.08, 1.62, 1.62], [0.0, 1.66, 1.66], [0.06, 1.55, 1.55]], 40), iron(), Vector3.ZERO).rotation.x = PI * 0.5
	_part(d, MeshKit.ring(1.62, 1.62, Vector2(0.07, 0.07), 44, 6), brass(), Vector3(0, 0, 0.06)).rotation.x = PI * 0.5
	for i in 6:
		var a: float = PI * 0.5 - TAU * i / 6.0
		_part(d, sign_mesh(WATCHES[i], 0.70, Color(0.12, 0.13, 0.17), Color(0.92, 0.78, 0.46)), painted("sign", {"grain": 0.0}), Vector3(cos(a) * 1.10, sin(a) * 1.10, 0.09))
		for j in i + 1:
			_part(d, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), _gold, Vector3(cos(a) * 0.50 + (j % 3 - (mini(i, 2)) * 0.5) * 0.15, sin(a) * 0.50 + (0.08 if j < 3 else -0.08) * (1.0 if i > 2 else 0.0), 0.10), Vector3(0.10, 0.10, 0.06))
	# the watch-hand, on its chain from the beam: an iron fist to ring the bell with
	_dial_hand = Node3D.new()
	_dial_hand.position = BELFRY + Vector3(-1.75, 4.2, 0.0)
	_root.add_child(_dial_hand)
	_part(_dial_hand, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -2.2, 0)]), [0.035, 0.035], 6), iron(), Vector3.ZERO)
	_part(_dial_hand, MeshKit.column([[-2.62, 0.13, 0.13], [-2.5, 0.12, 0.12], [-2.2, 0.09, 0.09], [-2.1, 0.05, 0.05]], 10), brass(), Vector3.ZERO)
	_part(_dial_hand, MeshKit.round_box(Vector3(0.26, 0.24, 0.30), 0.08), brass(), Vector3(0.02, -2.74, 0))
	for k in 4:
		_part(_dial_hand, MeshKit.tube(PackedVector3Array([Vector3(0.12, -2.64, -0.11 + k * 0.074), Vector3(0.20, -2.74, -0.11 + k * 0.074), Vector3(0.12, -2.86, -0.11 + k * 0.074)]), [0.042, 0.044, 0.036], 6), brass(), Vector3.ZERO)
	_part(_root, MeshKit.tube(PackedVector3Array([BELFRY + Vector3(0.05, 4.34, 0), BELFRY + Vector3(-0.9, 4.46, 0), BELFRY + Vector3(-1.72, 4.30, 0), BELFRY + Vector3(-1.76, 4.14, 0)]), [0.075, 0.065, 0.055, 0.05], 7, Vector3.BACK), iron(), Vector3.ZERO)
	ring_it = Interactable.new("Swing the iron hand", 1.7, _swing)
	ring_it.position = BELFRY + Vector3(-1.9, 1.0, 0.0)
	_root.add_child(ring_it)
	carving(BELFRY + Vector3(-4.3, 0, 2.9), PI * 0.5 + 0.5, func() -> String:
		# the rule and the rota are by the bell, where they are wanted; the time is the one thing to be fetched
		return T_BELL + "\n---\nStanding order, nailed underneath: THE RELIEF COMES ON TWO WATCHES AFTER THE GATES ARE SHUT.\n\none CANDLE 6 to 8 . two HOUND 8 to 10 . three OWL 10 to 12\nfour MOON 12 to 2 . five CAT 2 to 4 . six COCK 4 to 6" + ("\n---\nYou remember the gate clock. It stopped at TWENTY MINUTES TO NINE, when the gates were shut." if done("saw_clock") else "\n---\nThe GATE CLOCK stopped at the moment the gates were shut."))
	_light(BELFRY + Vector3(-1, 4.6, 0), Color(1.0, 0.76, 0.56), 2.8, 11.0)
	window(r, 1.6, 2.6, 1.5, 2.8, [Color(0.4, 0.9, 0.8), Color(1.0, 0.8, 0.5), Color(0.3, 0.6, 0.7)], 1.8)
	dress_room("belfry", 5, [Vector3(-27.5, 0, -5), Vector3(-26.1, 0, -7.4), Vector3(-25.5, 0, -9.0), Vector3(-26.1, 0, -2.6), Vector3(-21.0, 0, 1.5), Vector3(-17.5, 0, -10)])


func _show_dial() -> void:
	_dial_hand.visible = GameState.has_item("keep_hand")
	if ring_it:
		ring_it.enabled = GameState.has_item("keep_hand") and b_bell.on and not done("hour")


## The sword makes a noise on it, and nothing more: the watch is called with the iron hand.
func _strike_bell() -> void:
	Sfx.play("bell", 2.0, 0.55)
	Sfx.play("ring", -4.0, 0.4)
	if done("hour"):
		return
	tell("The bell rings, but nobody comes. The watch only listens for the iron hand, not for a sword." + ("" if GameState.has_item("keep_hand") else "\n\nThe hook where the hand should hang is empty."))


func _swing() -> void:
	if done("hour") or not b_bell.on:
		return
	strokes += 1
	_quiet = 0.0
	Sfx.play("bell", 2.0, 0.55)
	Sfx.play("ring", -6.0, 0.4)
	var tw := create_tween()
	tw.tween_property(_dial_hand, "rotation:z", 0.30, 0.10)
	tw.tween_property(_dial_hand, "rotation:z", 0.0, 0.35).set_trans(Tween.TRANS_SINE)


## A breath and a half of quiet after the last stroke, and whoever is below has counted.
func _tick_bell(delta: float) -> void:
	_show_dial()
	if strokes == 0 or GameState.message_text != "":
		return
	_quiet += delta
	if here != "belfry":
		strokes = 0
		return
	if _quiet < 2.4:
		return
	var n: int = strokes
	strokes = 0
	if n > 6:
		tell("You rang %d strokes, but there are only six watches. Nobody comes." % n)
		return
	watch = n - 1
	if watch == RIGHT_WATCH:
		keep_it(b_bell)
		_show_dial()
		_token("hour", "You rang four strokes, for the watch of the MOON. Far below, someone stands to attention.")
		return
	tell("You rang %s, for the watch of the %s. Nobody comes. %s" % [["one stroke", "two strokes", "three strokes", "", "five strokes", "six strokes"][watch], WATCHES[watch], "That was the watch that SHUT the gates." if watch == 1 else ("That is only ONE watch after the gates were shut. The orders say TWO." if watch == 2 else "The orders say TWO watches after the gates were shut.")])


# ====================================================================== the clock room

func _clock_room() -> void:
	var r: Room = enter("clock")
	r.back = Vector3(-21.6, TOP + 0.3, -30.0)
	# on the south wall. (It hung on the west one until the weight shaft's door was cut through behind it.)
	var t: Transform3D = wall_spot(r, PI * 0.5, 0.75, 0.0)
	b_clock = broken("clock", t.origin, t.basis.get_euler().y)
	b_clock.centre = Vector3(0, 2.8, 0.5)
	b_clock.reach = 12.0
	var face := painted("dialface", {"grain": 0.0})
	piece(b_clock, MeshKit.column([[-0.10, 2.05, 2.05], [0.0, 2.10, 2.10], [0.05, 1.95, 1.95]], 44), paint("enamel", Color(0.90, 0.86, 0.76), {"outline": 0.014, "grain": 0.2, "grain_scale": 5.0}), Vector3(0, 2.9, 0), Vector3(PI * 0.5, 0, 0))
	piece(b_clock, MeshKit.ring(2.05, 2.05, Vector2(0.12, 0.10), 48, 8), brass(), Vector3(0, 2.9, 0.08), Vector3(PI * 0.5, 0, 0))
	for h in 12:
		var a: float = PI * 0.5 - TAU * (h + 1) / 12.0
		var at := Vector3(cos(a) * 1.55, 2.9 + sin(a) * 1.55, 0.075)
		piece(b_clock, _numeral(h + 1), face, at)
		piece(b_clock, MeshKit.round_box(Vector3(0.05, 0.16, 0.02), 0.01), soot_mat(), Vector3(cos(a) * 1.86, 2.9 + sin(a) * 1.86, 0.07), Vector3(0, 0, a - PI * 0.5))
	for e: Array in [[0.95, 0.10], [1.45, 0.06]]:
		var hd := Node3D.new()
		hd.position = Vector3(0, 2.9, 0.14 + 0.03 * _clock_hands.size())
		hd.visible = false
		b_clock.add_child(hd)
		_part(hd, MeshKit.tube(PackedVector3Array([Vector3(0, -0.25, 0), Vector3(0, float(e[0]) * 0.6, 0), Vector3(0, e[0], 0)]), [Vector2(e[1], 0.015), Vector2(float(e[1]) * 0.8, 0.015), Vector2(0.006, 0.01)], 6), soot_mat(), Vector3.ZERO)
		_clock_hands.append(hd)
	# wheels behind and beside it
	for e: Array in [[-3.0, 1.0, 0.9, 12], [-2.6, 2.6, 0.55, 9], [3.0, 1.3, 1.1, 14], [2.8, 3.2, 0.5, 8]]:
		var w := Node3D.new()
		w.transform = Transform3D(t.basis, t * Vector3(e[0], e[1], 0.1))
		_root.add_child(w)
		var rad: float = e[2]
		_part(w, MeshKit.ring(rad, rad, Vector2(0.07, 0.09), 30, 6), brass(), Vector3.ZERO).rotation.x = PI * 0.5
		var list: Array = []
		for k in int(e[3]):
			var a: float = TAU * k / float(e[3])
			list.append([MeshKit.round_box(Vector3(0.16, 0.14, 0.14), 0.03), Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * (rad + 0.10))])
		for k in 3:
			list.append([MeshKit.round_box(Vector3(rad * 1.9, 0.10, 0.07), 0.02), Transform3D(Basis(Vector3.BACK, k * PI / 3.0), Vector3.ZERO)])
		_part(w, bunch(list), brass() if int(e[3]) % 2 == 0 else iron(), Vector3.ZERO)
	heap(Vector3(0, 0, 0.9), 1.0, 8, 150, "tower", false, b_clock.ruin)
	for k in 7:
		_part(b_clock.ruin, MeshKit.round_box(Vector3(0.7, 0.06, 0.5), 0.03, 0.03, k), paint("enamel", Color(0.90, 0.86, 0.76), {"outline": 0.014, "grain": 0.2, "grain_scale": 5.0}), Vector3(sin(k * 2.0) * 1.3, 0.06 + 0.02 * k, 0.9 + cos(k * 2.6) * 0.7)).rotation.y = k
	clock_it = Interactable.new("Read the clock", 3.0, func() -> void:
		mark("saw_clock")
		tell("The hands of the clock run backward, faster and faster, and then they stop.\n\nTWENTY MINUTES TO NINE."))
	clock_it.position = Vector3(0, 1.0, 2.4)
	clock_it.enabled = false
	b_clock.add_child(clock_it)
	b_clock.mended.connect(func(on: bool) -> void:
		clock_it.enabled = on
		_clock_t = 2.2 if on else 0.0
		for hd in _clock_hands:
			hd.visible = on)
	carving(Vector3(-26.6, TOP, -22.4), PI - 0.5, T_CLOCK, "Read the plate")
	_light(Vector3(-30.5, TOP + 4.8, -30), Color(1.0, 0.80, 0.60), 3.0, 15.0)
	_clock_things(r)
	_light(Vector3(-37.6, TOP + 3.0, -30), Color(1.0, 0.86, 0.66), 1.8, 7.0)
	dress_room("clock", 9, [Vector3(-41, 0, -30), Vector3(-40.5, 0, -33), Vector3(-40.5, 0, -27), Vector3(-30.5, 0, -19), Vector3(-33.5, 0, -19.5), Vector3(-27.5, 0, -19.5)])
	pots([Vector3(-26.9, TOP, -38.6), Vector3(-27.9, TOP, -39.2)])
	_say("clock", "Flick: \"The clock isn't ticking. It must have stopped a long time ago.\"")
	_pack("clock", "clock", [["u", Vector3(-31.5, TOP + 0.3, -33)], ["c", Vector3(-30.5, TOP + 0.3, -26)], ["c", Vector3(-33.5, TOP + 0.3, -31)]])


## What drove it, taken down once to be cleaned and never put back: wheels against the walls, one of them on its side.
func _clock_things(r: Room) -> void:
	for e: Array in [[0.9, 1.5, 16], [2.35, 1.2, 14], [4.4, 1.35, 15], [5.6, 1.0, 12]]:
		var t: Transform3D = wall_spot(r, e[0], 0.75, float(e[1]) + 0.12)
		var list: Array = []
		var rad: float = e[1]
		list.append([MeshKit.ring(rad, rad, Vector2(0.09, 0.11), 34, 6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)])
		for k in int(e[2]):
			var a: float = TAU * k / float(e[2])
			list.append([MeshKit.round_box(Vector3(0.20, 0.17, 0.17), 0.03), Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * (rad + 0.10))])
		for k in 3:
			list.append([MeshKit.round_box(Vector3(rad * 1.9, 0.13, 0.08), 0.02), Transform3D(Basis(Vector3.BACK, k * PI / 3.0), Vector3.ZERO)])
		var w := Node3D.new()
		w.transform = t
		w.basis = t.basis * Basis(Vector3.RIGHT, -0.20)
		_root.add_child(w)
		_part(w, bunch(list), brass() if int(e[2]) % 2 == 0 else iron(), Vector3.ZERO)
	inlay(Vector3(-30.5, TOP, -30), 4.4, 0.20, "tower")
	inlay(Vector3(-30.5, TOP, -30), 3.4, 0.08, "tower")
	for h in 12:
		var a: float = TAU * h / 12.0
		_part(_root, MeshKit.round_box(Vector3(0.6, 0.03, 0.12), 0.01), brass(), Vector3(-30.5 + cos(a) * 3.9, TOP + 0.006, -30 + sin(a) * 3.9)).rotation.y = -a
	skirts(r, 8, 333, [Vector3(-30.5, 0, -19), Vector3(-33.5, 0, -19.5), Vector3(-27.5, 0, -19.5)])


## Numbers as a clock has them, in strokes: five-by-seven, tiled.
static func _numeral(n: int) -> ArrayMesh:
	const D := ["###|#.#|#.#|#.#|###", ".#.|##.|.#.|.#.|###", "###|..#|###|#..|###", "###|..#|.##|..#|###", "#.#|#.#|###|..#|..#", "###|#..|###|..#|###", "###|#..|###|#.#|###", "###|..#|.#.|.#.|.#.", "###|#.#|###|#.#|###", "###|#.#|###|..#|###"]
	var s: String = str(n)
	var wide: int = s.length() * 4 - 1
	return mosaic(wide, 5, 0.085, func(x: int, y: int) -> Color:
		if x % 4 == 3:
			return Color(0, 0, 0, 0)
		var rows: PackedStringArray = (D[int(s[x / 4])] as String).split("|")
		return Color(0.06, 0.05, 0.06) if rows[y][x % 4] == "#" else Color(0, 0, 0, 0), Vector2i.ZERO, Vector2i(-1, -1), 0.0)


func _tick_clock(delta: float) -> void:
	if not b_clock.on:
		return
	_clock_t = maxf(0.0, _clock_t - delta)
	var back: float = _clock_t * _clock_t * 0.55          # hours still to unwind
	var hours: float = 8.0 + 40.0 / 60.0 + back
	_clock_hands[0].rotation.z = -TAU * fposmod(hours / 12.0, 1.0)
	_clock_hands[1].rotation.z = -TAU * fposmod(hours, 1.0)


# ====================================================================== the beacon

func _beacon() -> void:
	var r: Room = enter("beacon")
	r.back = Vector3(27.4, TOP + 0.3, -30.0)
	var f := Vector3(HEARTH.x, TOP, HEARTH.y)
	_part(_root, MeshKit.ring(1.30, 1.30, Vector2(0.20, 0.16), 28, 7), stone("tower"), f + Vector3(0, 0.08, 0))
	_part(_root, MeshKit.column([[4.6, 1.5, 1.6], [6.0, 1.2, 1.3], [9.6, 0.9, 1.0]], 12), stone("tower"), f)
	# (the hood stands on two piers and goes on up through the vault: it used to hang in the air)
	for sz: float in [-1.0, 1.0]:
		var pier := StaticBody3D.new()
		pier.position = f + Vector3(0.5, 0, sz * 1.5)
		_root.add_child(pier)
		_part(pier, MeshKit.column([[0.0, 0.40, 0.40], [0.3, 0.27, 0.27], [4.2, 0.24, 0.24], [4.5, 0.34, 0.34], [4.75, 0.46, 0.46]], 8), stone("tower"), Vector3.ZERO)
		WorldProps.cyl(pier, 0.27, 4.6)
	_light(f + Vector3(-1.2, 1.6, 0), Color(1.0, 0.52, 0.22), 2.0, 7.0)
	beacon = FireTarget.new()
	beacon.position = Vector3(34.6, TOP, -36.6)
	beacon.scale = Vector3.ONE * 1.25
	_root.add_child(beacon)
	beacon.kindled.connect(func() -> void:
		if not done("beacon"):
			mark("beacon")
			spill([Vector3(32.6, TOP, -35.4), Vector3(33.4, TOP, -34.4), Vector3(32.4, TOP, -36.8), Vector3(36.4, TOP, -35.0)], 5)
			tell("The beacon is burning. Far across the moor, lights go on in the windows, one after another."))
	chest_hand = Chest.new("keep_hand", "You found the WATCH-HAND, a heavy iron hand on a rod. It smells of cheese.\n\nIt belongs on the hook next to the big bell.")
	chest_hand.position = Vector3(33.6, TOP, -23.0)
	chest_hand.rotation.y = 0.15
	_root.add_child(chest_hand)
	carving(Vector3(29.8, TOP, -26.6), 0.6, "BEACON\n\nLight this if the keep is in trouble.\n\n(Someone has added:)  What if the trouble is a fire?")
	for e: Array in [[40.0, -24.4], [40.8, -25.5], [39.3, -23.4]]:
		barrel(Vector3(e[0], TOP, e[1]), 0.9)
	for k in 5:
		timber(Vector3(27.6, TOP + 0.2 + 0.24 * (k / 3), -36.0 + 0.4 * (k % 3)), Vector3(29.5, TOP + 0.2 + 0.24 * (k / 3), -36.6 + 0.4 * (k % 3)), 0.28)
	window(r, 0.62, 2.6, 1.4, 2.6, [Color(1.0, 0.6, 0.3), Color(0.4, 0.8, 0.75), Color(1.0, 0.85, 0.55)], 1.8)
	_light(Vector3(33, TOP + 4.6, -30), Color(1.0, 0.74, 0.50), 2.8, 15.0)
	skirts(r, 7, 334)
	dress_room("beacon", 8, [Vector3(44.5, 0, -30), Vector3(33.6, 0, -21), Vector3(34.6, 0, -39), Vector3(42.6, 0, -23.6)])
	_say("beacon", "Flick: \"We flew up a chimney! I've got soot everywhere now!\"")


func _tick_lost_egg(ember: EmberPlayer, delta: float) -> void:
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	if egg == null or ember.hatching or in_keep(egg.global_position) or _dumb_down:
		_lost_t = 0.0
		return
	_lost_t += delta
	if _lost_t > 1.5:
		_lost_t = 0.0
		egg.take_back("Flick: \"The egg fell somewhere, but now it's back in your bag.\"")


func _restore_towers() -> void:
	if done("draw"):
		_draw_down(true)
	if done("round") and not done("k5"):
		_lay_wreck(Vector3(-8.0, 0, -22.6))
	if done("beacon"):
		_relight(beacon)
	if done("hour"):
		watch = RIGHT_WATCH
		keep_it(b_bell)
		bell.collision_layer = 1
	_show_dial()
