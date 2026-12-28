class_name HeartwoodGalleries
extends HeartwoodSapworks
## The Heartwood, third level: the Galleries (floor y = 0). The way in, and the great shaft that everything
## hangs from. Five storeys look into it.
##
##   Threshold -> the Shaft -> the Nursery (key 1), the Choir -> the Feather Walk (key 2), the Forester's Room

const SONGS: Array = [[0, 2, 1], [1, 3, 2, 4], [0, 1, 3, 2, 4]]        # what the chick sings (0 = lowest)
const MOTHERS: Array[String] = [
	"The FIRST nest, by the door.\n\n\"The strange egg is not at either end of the row.\"",
	"The SECOND nest.\n\n\"The strange egg is in a nest right next to mine. I can feel how cold it is.\"",
	"The THIRD nest.\n\n\"The strange egg is further along than mine. It's in the fourth or the fifth nest.\"",
	"The FOURTH nest.\n\n\"The strange egg isn't mine, and it isn't in the first nest.\"",
	"The FIFTH nest, by the far wall.\n\n\"The strange egg is in a nest that is closer to the door than mine.\""]
const CUCKOO := 2                 # the third nest

const T_SHAFT := "THE HEART OF THE TREE\n\nWEST: the nursery. EAST: the choir.\nNORTH: the forester.\nDOWN: the works, the roots.\nUP: the branches, the great nest.\n\nThree taps fill the vein."
const T_NURSERY := "THE NURSERY\n\nFive mothers, five nests, five eggs. One egg does not belong.\n\nThe mother sitting on it SAYS THE OPPOSITE OF WHAT IS TRUE."
const T_CHOIR := "THE CHOIR\n\nSing his song back to him, twice.\n\nThe third is his mother's. SHE ALWAYS SANG IT UPSIDE DOWN."
const T_WALK := "THE FEATHER WALK\n\nNot every nest is a nest."
const T_DIARY := "This is the forester's diary. The handwriting looks a lot like yours.\n---\n\"Year seven. I counted the rings with the children today. A black ring means there was a fire. The birds always leave in the year after a fire.\"\n---\n\"Year eight. We had the second fire. We lost almost everything.\"\n---\n\"Year nine. The birds came BACK, right in the next summer! They say I came back with them. I walked out of the ash without any shoes on. I don't remember it at all.\"\n---\n\"The summer after that I grew the tree a door, with a place for an egg in it. If something happens to me, there will always be a way back in.\"\n---\nFlick: \"She GREW a door! I wish I could do that.\""

# the threshold
var plug: HeartwoodProps.DeadNest
# the shaft
var _vein: Array = []           # three lengths of the vein, each [meshes, lights]
var shelves_up := false
var _shelf_parts: Array = []
# the nursery
var chest_k1: Chest
var _turned_out := false
var egg_cuckoo: Node3D
var nursery_its: Array[Interactable] = []
# the choir
var lock_choir: StaticBody3D
var birds: Array[HeartwoodProps.SongBird] = []
var chick_it: Interactable
var verse := 0                   # songs sung back so far
var _sung: Array[int] = []
var _singing := false
var _want: Array[int] = []
var door_choir: StaticBody3D
var _choir_fails := 0
# the feather walk
var chest_k2: Chest
var door_walk: StaticBody3D


func _build_galleries() -> void:
	_threshold()
	_shaft()
	_nursery()
	_forester()
	_choir()
	_feather_walk()


func _threshold() -> void:
	var r: Room = enter("threshold")
	r.back = Vector3(0, 0.3, -2.5)
	plug = HeartwoodProps.DeadNest.new(Vector3(4.0, 3.4, 1.2))
	plug.position = way_point("threshold", "ring", 0.1)
	_root.add_child(plug)
	plug.burnt.connect(func() -> void:
		mark("plug")
		tell("The old nests burn quickly. Someone had pushed them into the doorway from the INSIDE.\n---\nFlick: \"Why would somebody block their own door? Maybe they were hiding from something.\""))
	var leave := Interactable.new("Go back out to Nestwood", 1.3, func() -> void: get_tree().call_group("main", "goto", "nestwood"))
	leave.position = Vector3(0, 1.0, 0.35)
	_root.add_child(leave)
	# the crack of the front door, with the evening behind it
	_part(_root, _ball, glow_mat("dusk", Color(1.0, 0.72, 0.46), 1.3), Vector3(0, 1.5, 0.95), Vector3(0.75, 1.75, 0.10))
	for sx: float in [-1.0, 1.0]:
		root(MeshKit.bezier(Vector3(sx * 1.7, -0.1, 0.4), Vector3(sx * 1.25, 1.2, 0.7), Vector3(sx * 1.05, 2.6, 0.7), Vector3(-sx * 0.25, 3.7, 0.6), 10), 0.42, 0.20, "gallery")
	beam(Vector3(0, 2.0, 0.7), Vector3(0, 0.1, -6.0), 0.8, 1.9, Color(1.0, 0.76, 0.5), 0.22)
	_light(Vector3(0, 2.2, -0.8), Color(1.0, 0.76, 0.52), 2.4, 9.0)
	hanging(r, 6, 1.8, 1)
	litter(r, 30, 2, Color(0.90, 0.84, 0.74))
	nest(Vector3(-4.0, 0, -8.0), 0.8, [])
	nest(Vector3(4.4, 0, -7.0), 0.7, [])
	nest(Vector3(4.9, 0, -5.0), 0.55, [])
	carving(Vector3(-2.9, 0, -9.0), 0.2, "There are words around the arch. They look like a child wrote them:\n\nCOME IN IF YOU ARE COMING BACK.\n\nThe way through is blocked with dry old nests.\n---\nFlick: \"Those nests are really dry. They crackle when I touch them.\"")
	dress_room("threshold", 6, [Vector3(0, 0, 1)])
	pots([Vector3(-5.2, 0, -3.4), Vector3(5.2, 0, -2.6), Vector3(4.6, 0, -1.7)])


func _shaft() -> void:
	var r: Room = enter("ring")
	r.back = Vector3(0, 0.3, -19.0)
	carving(Vector3(-2.8, 0, -19.4), 0.2, T_SHAFT)
	dress_room("ring", 7)
	litter(r, 22, 44)
	pots([Vector3(-9.4, 0, -37.6), Vector3(9.6, 0, -22.4), Vector3(-10.2, 0, -23.6)])
	_say("ring", "Flick: \"Look, it goes all the way up! And all the way down. The whole tree is hollow!\"")
	_say("ring", "Flick: \"There's a ledge up there with some doors, but there aren't any stairs.\"")
	_pack("ring", "ring", [["t", Vector3(-9.5, 0.1, -26)]])
	# the vein: a great pipe of the tree's own, up the south-east wall from the pool to the crown
	for k in 3:
		var y0: float = [-9.0, -0.4, 8.6][k]
		var y1: float = [-0.4, 8.6, 16.6][k]
		var parts: Array = []
		var m := Mats.toon(Color(0.30, 0.20, 0.14), {"color2": Color(0.40, 0.27, 0.18), "gradient": 1.0, "outline": 0.0, "spec": 0.6})
		_root = R(["foot", "ring", "upper"][k]).node
		for j in 3:
			var pts := PackedVector3Array()
			var rad: Array = []
			for i in 15:
				var u: float = i / 14.0
				var y: float = lerpf(y0, y1, u)
				var a: float = 0.86 + (j - 1) * 0.13 * (1.0 + 0.4 * sin(y * 0.7)) + 0.05 * sin(y * 0.9 + j * 2.0)
				var e: Vector2 = R("ring").edge(a, -0.62)
				pts.append(Vector3(e.x, y, e.y))
				rad.append((0.36 if j == 1 else 0.20) * (1.0 + 0.10 * sin(y * 2.0 + j)))
			parts.append(_part(_root, MeshKit.tube(pts, rad, 10, Vector3.RIGHT), m, Vector3.ZERO))
		var e2: Vector2 = R("ring").edge(0.86, -2.2)
		var lamp: OmniLight3D = _light(Vector3(e2.x, (y0 + y1) * 0.5, e2.y), Color(1.0, 0.62, 0.22), 0.0, 13.0)
		_vein.append([m, lamp])
	# the way up: shelves the tree has pulled in, until somebody at the top lets them out
	_root = r.node
	winding(Vector2(0, -30), 7.7, 10.2, deg_to_rad(-6), deg_to_rad(282), 0.0, 9.0, "gallery", _shelf_parts)
	for i in range(2, 36, 3):
		var u: float = i / 36.0
		var a: float = lerpf(deg_to_rad(-6), deg_to_rad(282), u)
		var y: float = 9.0 * minf(u / 0.92, 1.0) - 0.38
		var hold := Node3D.new()
		hold.position = Vector3(cos(a) * 10.0, y, -30 + sin(a) * 10.0)
		hold.rotation.y = atan2(cos(a), sin(a))
		_root.add_child(hold)
		for j in 3:
			_part(hold, _fungus_mesh(), _mat("shelf", func() -> ShaderMaterial: return Mats.toon(Color(0.86, 0.56, 0.30), {"color2": Color(1.0, 0.82, 0.58), "gradient": 1.0, "outline": 0.012, "emission": Color(0.10, 0.05, 0.02)})), Vector3((j - 1) * 0.9, -0.10 * j, -0.3), Vector3(1.0, 0.8, 1.0) * (0.9 - 0.14 * j))
		_shelf_parts.append(hold)
	_set_shelves(false, true)


func _light_vein() -> void:
	for k in 3:
		if not done("tap%d" % (k + 1)):
			continue
		var m: ShaderMaterial = _vein[k][0]
		if not _live:
			_vein_glow(m, _vein[k][1], 1.0)
		elif (_vein[k][1] as OmniLight3D).light_energy < 0.1:
			create_tween().tween_method(func(v: float) -> void: _vein_glow(m, _vein[k][1], v), 0.0, 1.0, 3.0)


func _vein_glow(m: ShaderMaterial, l: OmniLight3D, v: float) -> void:
	m.set_shader_parameter("emission", Color(1.5, 0.62, 0.10) * v)
	m.set_shader_parameter("albedo", Color(0.30, 0.20, 0.14).lerp(Color(1.0, 0.60, 0.16), v))
	l.light_energy = 2.6 * v


## The winding shelves between the galleries and the high ring.
func _set_shelves(out: bool, at_once: bool) -> void:
	shelves_up = out
	for i in _shelf_parts.size():
		var n: Node3D = _shelf_parts[i]
		if not n.has_meta("rest_y"):
			n.set_meta("rest_y", n.position.y)
		var y: float = float(n.get_meta("rest_y")) - (0.0 if out else 14.0)
		if n is StaticBody3D:
			(n as StaticBody3D).collision_layer = 1 if out else 0
		if at_once:
			n.position.y = y
			n.visible = out
		else:
			n.visible = true
			create_tween().tween_property(n, "position:y", y, 1.4).set_delay(0.05 * (i % 40)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ====================================================================== the nursery

func _nursery() -> void:
	var r: Room = enter("nursery")
	r.back = Vector3(-20.4, 0.3, -30.0)
	carving(Vector3(-20.8, 0, -34.0), -0.5, T_NURSERY)
	for i in 5:
		var x: float = -21.8 - i * 3.0
		var z: float = -25.2 + 1.25 * sin(PI * i / 4.0)
		var stand := StaticBody3D.new()
		stand.position = Vector3(x, 0, z)
		_root.add_child(stand)
		_part(stand, MeshKit.column([[0.0, 1.0, 0.95], [0.2, 0.70, 0.66], [0.6, 0.62, 0.60], [0.85, 0.86, 0.82]], 13), wood("gallery"), Vector3.ZERO)
		WorldProps.cyl(stand, 0.78, 0.95)
		nest(Vector3(x, 0.78, z), 0.92, [Color(0.88, 0.80, 0.66)])
		for k in i + 1:
			_part(_root, _ball, _gold, Vector3(x + (k - i * 0.5) * 0.17, 0.52, z - 0.63), Vector3.ONE * 0.055)
		# her portrait: a little wooden mother, sitting over the back of her nest
		var hue: Color = Color.from_hsv(0.02 + 0.04 * i, 0.75, 0.85 - 0.06 * i)
		var hen := Node3D.new()
		hen.position = Vector3(x, 1.62, z + 0.95)
		hen.rotation.y = PI
		_root.add_child(hen)
		var hm := paint("hen%d" % i, hue, {"outline": 0.012, "grain": 0.35, "grain_scale": 8.0})
		root(PackedVector3Array([Vector3(x, 0, z + 1.05), Vector3(x + 0.08, 0.8, z + 1.1), Vector3(x, 1.5, z + 1.0)]), 0.16, 0.10, "gallery")
		_part(hen, _ball, hm, Vector3(0, 0.16, 0), Vector3(0.30, 0.26, 0.38))
		_part(hen, _ball, hm, Vector3(0, 0.46, 0.24), Vector3(0.18, 0.18, 0.19))
		_part(hen, MeshKit.gem(4, 0.5, 1.2, 0.2, 0.05), _gold, Vector3(0, 0.44, 0.42), Vector3(0.10, 0.16, 0.10)).rotation.x = PI * 0.5
		for sx: float in [-1.0, 1.0]:
			_part(hen, _ball, paint("eye", Color(0.05, 0.03, 0.03), {"outline": 0.0}), Vector3(sx * 0.13, 0.51, 0.35), Vector3.ONE * 0.028)
		var it := Interactable.new("Listen to the %s mother" % NAMES[i], 1.45, func() -> void: _mother(i))
		it.position = Vector3(x, 1.0, z - 1.5)
		_root.add_child(it)
		nursery_its.append(it)
	egg_cuckoo = null
	key_source("k1")
	_light(Vector3(-28, 4.6, -29.0), Color(1.0, 0.80, 0.52), 2.6, 12.0)
	beam(Vector3(-30, 6.6, -32), Vector3(-27.5, 0.1, -28.0), 0.5, 2.0, Color(1.0, 0.84, 0.56), 0.16)
	dress_room("nursery", 6)
	hanging(r, 6, 1.6, 51)
	litter(r, 30, 52)
	pots([Vector3(-35.6, 0, -33.6), Vector3(-34.8, 0, -34.6)])
	_say("nursery", "Flick: \"What a nice place to hatch! I hatched in a gutter.\"")


var _heard: Dictionary = {}


func _mother(i: int) -> void:
	if _turned_out:
		tell("The wooden mother is quiet now. She looks happier.")
		return
	if not _heard.has(i):
		_heard[i] = true
		nursery_its[i].prompt = "Turn out the %s egg" % NAMES[i]
		tell(MOTHERS[i])
		if _heard.size() == 5:
			tell("Flick: \"That's all five. One of them is mixed up, but they all sound so sure!\"")
		return
	if _heard.size() < 5:
		tell(MOTHERS[i] + "\n\n(You have not listened to all of them yet.)")
		return
	if i == CUCKOO:
		_turned_out = true
		Sfx.play("shatter", -5.0, 0.8)
		mark("nursery")
		chest_k1 = _k1_chest()
		_watch_chests(self)
		for it in nursery_its:
			it.prompt = "Look at the wooden mother"
		tell("You take out the third egg. It has no weight at all, and it turns to grey dust in your hand.\n\nThe third mother lifts her head. In the middle of the floor, a wooden lid opens.\n---\n\"It was in MY nest,\" says the third mother. \"Thank you. I feel much better now.\"")
	else:
		tell("You touch the %s egg, and all five mothers scream at you. This egg is warm, and it belongs here.\n\nThat was not the strange egg. Listen to the mothers again." % NAMES[i])
		for k in 5:
			nursery_its[k].prompt = "Listen to the %s mother" % NAMES[k]
		_heard.clear()
		var list: Array = foes.get("nursery", [])
		if alive(list) < 2:
			list.append_array(_spawn("m", Vector3(-32, 3.2, -32)))
			list.append_array(_spawn("m", Vector3(-25, 3.2, -34)))
			foes["nursery"] = list


func _k1_chest() -> Chest:
	_root = R("nursery").node
	var c := key_chest(Vector3(-28.0, 0, -31.8), PI, false, "k1")
	_root = self
	return c


# ====================================================================== the forester's room

func _forester() -> void:
	var r: Room = enter("forester")
	r.back = Vector3(-5, 0.3, -47.0)
	bars(way_point("ring", "forester", 0.55) + Vector3(0, 1.8, 0), Vector3(4.0, 3.6, 0.3))
	var desk := StaticBody3D.new()
	desk.position = Vector3(-8.2, 0, -51.4)
	desk.rotation.y = PI * 0.5
	_root.add_child(desk)
	_part(desk, MeshKit.round_box(Vector3(2.0, 0.12, 1.0), 0.05, 0.03, 3), door_wood(), Vector3(0, 0.86, 0))
	for sx: float in [-0.8, 0.8]:
		_part(desk, MeshKit.column([[0.0, 0.16, 0.30], [0.4, 0.09, 0.22], [0.82, 0.14, 0.34]], 9), wood("gallery"), Vector3(sx, 0, 0))
	WorldProps.collider(desk, Vector3(2.0, 0.95, 1.0), Vector3(0, 0.47, 0))
	_part(desk, MeshKit.round_box(Vector3(0.62, 0.05, 0.44), 0.015), paint("page", Color(0.93, 0.87, 0.72), {"outline": 0.008}), Vector3(0.1, 0.95, 0.05)).rotation.y = 0.2
	_part(desk, MeshKit.column([[0.0, 0.05, 0.05], [0.16, 0.045, 0.045], [0.17, 0.01, 0.01]], 8), paint("candle", Color(0.95, 0.90, 0.75), {"emission": Color(0.4, 0.25, 0.1), "outline": 0.006}), Vector3(-0.7, 0.92, -0.2))
	_flames(desk, 0.14).position = Vector3(-0.7, 1.09, -0.2)
	_light(Vector3(-7.6, 1.8, -51.4), Color(1.0, 0.72, 0.42), 2.2, 7.0)
	var diary := Interactable.new("Read the day-book", 1.9, func() -> void:
		_said["diary"] = true
		tell(T_DIARY))
	diary.position = Vector3(-7.3, 1.0, -51.4)
	_root.add_child(diary)
	# a green smock on a peg, and a bed grown out of the wall
	var peg: Transform3D = wall_spot(r, 5.4, 0.35, 1.9)
	var smock := Node3D.new()
	smock.transform = peg
	_root.add_child(smock)
	var green := paint("smock", Color(0.26, 0.46, 0.26), {"color2": Color(0.16, 0.32, 0.18), "gradient": 1.0, "outline": 0.012, "grain": 0.3, "grain_scale": 6.0})
	_part(smock, MeshKit.tube(PackedVector3Array([Vector3(0, 0.30, 0), Vector3(0, 0.05, 0.02), Vector3(0, -0.45, 0.02), Vector3(0, -1.0, 0.05)]), [Vector2(0.20, 0.06), Vector2(0.30, 0.10), Vector2(0.27, 0.10), Vector2(0.46, 0.14)], 12, Vector3.RIGHT), green, Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:
		_part(smock, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.2, 0.18, 0), Vector3(sx * 0.42, -0.12, 0.05), Vector3(sx * 0.46, -0.48, 0.08)]), [0.10, 0.09, 0.10], 8), green, Vector3.ZERO)
	var sm := Interactable.new("Look at the smock", 1.7, func() -> void: tell("This is an old green work coat. Someone has repaired the elbows with red thread.\n---\nFlick: \"That isn't thread, Ember. It's hair. It's red, like yours.\""))
	sm.position = peg * Vector3(0, -0.8, 1.0)
	_root.add_child(sm)
	_coins("hw_forester", "You look under the bed and find a sock with 20 SUNSTONES in it.", Vector3(-2.0, 0, -53.4), -0.5, 20)
	# the bed itself (it was spoken of and never made): a low cot along the wall, the box at its side
	var cot: Transform3D = wall_spot(r, -1.32, 0.80, 0.0)
	var bed := StaticBody3D.new()
	bed.transform = cot
	_root.add_child(bed)
	_part(bed, MeshKit.round_box(Vector3(2.1, 0.14, 0.96), 0.05, 0.03, 5), door_wood(), Vector3(0, 0.40, 0))
	for sx: float in [-0.92, 0.92]:
		for sz: float in [-0.36, 0.36]:
			_part(bed, MeshKit.column([[0.0, 0.11, 0.11], [0.2, 0.07, 0.07], [0.36, 0.09, 0.09]], 8), wood("gallery"), Vector3(sx, 0, sz))
	_part(bed, MeshKit.round_box(Vector3(2.0, 0.16, 0.88), 0.07, 0.04, 2), paint("tick", Color(0.80, 0.72, 0.56), {"outline": 0.010, "grain": 0.3, "grain_scale": 9.0}), Vector3(0, 0.54, 0))
	_part(bed, MeshKit.round_box(Vector3(1.25, 0.08, 0.94), 0.04, 0.03, 4), green, Vector3(-0.36, 0.64, 0)).rotation.y = 0.03
	_part(bed, MeshKit.blob(5, 0.10, 1.2), paint("pillow", Color(0.90, 0.86, 0.76), {"outline": 0.010}), Vector3(0.70, 0.68, 0), Vector3(0.26, 0.10, 0.36))
	WorldProps.collider(bed, Vector3(2.1, 0.7, 0.96), Vector3(0, 0.35, 0))
	dress_room("forester", 4, [peg.origin, cot.origin])
	litter(r, 10, 66)
	_say("forester", "Flick: \"There are bars on her own room! How did she get to bed?\"")


# ====================================================================== the choir

func _choir() -> void:
	var r: Room = enter("choir")
	r.back = Vector3(19.2, 0.3, -30.0)
	lock_choir = way_lock("ring", "choir", "l_choir", 0.5)
	for i in 5:
		var b := HeartwoodProps.SongBird.new(i, 0.7 + i * 0.42)
		var a: float = -0.52 + i * 0.36
		b.position = Vector3(27 + cos(a) * 6.6, 0, -30 + sin(a) * 6.6)
		b.rotation.y = atan2(-cos(a), -sin(a))
		_root.add_child(b)
		b.sang.connect(_on_sang)
		birds.append(b)
	# steps under them, like the seats of a small round theatre
	for k in 2:
		var ps := PackedVector2Array()
		for i in 13:
			var a: float = lerpf(-0.85, 1.25, i / 12.0)
			ps.append(Vector2(27 + cos(a) * (8.0 + k * 0.9), -30 + sin(a) * (8.0 + k * 0.9)))
		for i in 13:
			var a: float = lerpf(1.25, -0.85, i / 12.0)
			ps.append(Vector2(27 + cos(a) * 12.0, -30 + sin(a) * 12.0))
		slab([ps], 0.25 + k * 0.25, 0.5, rings("gallery", Vector2(27, -30), 0.6))
	# the chick, on a post in the middle
	var post := StaticBody3D.new()
	post.position = Vector3(27, 0, -30)
	_root.add_child(post)
	_part(post, MeshKit.column([[0.0, 0.7, 0.7], [0.2, 0.42, 0.42], [0.8, 0.30, 0.30], [0.95, 0.46, 0.46]], 13), wood("gallery"), Vector3.ZERO)
	WorldProps.cyl(post, 0.5, 1.4)
	nest(Vector3(0, 0.92, 0), 0.5, [], post)
	var fluff := paint("chick", Color(1.0, 0.76, 0.30), {"outline": 0.01, "emission": Color(0.15, 0.08, 0.0)})
	_part(post, _ball, fluff, Vector3(0, 1.22, 0), Vector3(0.21, 0.20, 0.23))
	_part(post, _ball, fluff, Vector3(0, 1.46, 0.08), Vector3(0.15, 0.15, 0.15))
	_part(post, MeshKit.ring(0.16, 0.16, Vector2(0.03, 0.03), 14), _gold, Vector3(0.40, 1.15, 0)).rotation.z = PI * 0.5
	chick_it = Interactable.new("Wind the wooden chick", 1.9, _wind)
	chick_it.position = Vector3(-0.5, 1.0, 0)
	post.add_child(chick_it)
	carving(Vector3(22.6, 0, -26.2), PI - 0.6, T_CHOIR)
	door_choir = way_door("choir", "walk", true, 0.4)
	_light(Vector3(27, 5.2, -30), Color(1.0, 0.82, 0.58), 2.4, 13.0)
	dress_room("choir", 6)
	hanging(r, 5, 1.4, 70)
	litter(r, 16, 71)
	pots([Vector3(20.8, 0, -36.4), Vector3(28.8, 0, -21.6)])
	_say("choir", "Flick: \"Those wooden birds look so real. I keep waiting for them to move.\"")


func _wind() -> void:
	if _singing:
		return
	if verse >= 3:
		tell("The chick sings his whole song by himself. He looks happy.")
		return
	_singing = true
	_sung.clear()
	_want.clear()
	for n: int in SONGS[verse]:
		_want.append(4 - n if verse == 2 else n)
	chick_it.enabled = false
	Sfx.play("chirp", -8.0, 1.2)
	await get_tree().create_timer(0.8, false).timeout
	for n: int in SONGS[verse]:
		birds[n].sing()
		await get_tree().create_timer(0.62, false).timeout
	chick_it.enabled = true
	_singing = false


func _on_sang(which: int) -> void:
	if _singing:
		return
	if verse >= 3 or _want.is_empty():
		birds[which].sing()
		if verse < 3 and not _said.has("wind"):
			_said["wind"] = true
			tell("The wooden bird sings one note and stops. You have to wind up the chick first.")
		return
	var ok: bool = which == _want[_sung.size()]
	birds[which].sing(not ok)
	if not ok:
		_sung.clear()
		_choir_fails += 1
		_want.clear()
		var hint: String = "\n\nWind him up again. Listen to the notes, and watch which lights come on." if verse < 2 else "\n\nThat is what the chick sang. His mother sang it upside down."
		tell("That was wrong. All five birds close their beaks." + hint)
		var list: Array = foes.get("choir", [])
		if alive(list) < 1:
			list.append_array(_spawn("m", Vector3(24, 3.6, -35)))
			foes["choir"] = list
		return
	_sung.append(which)
	if _sung.size() < _want.size():
		return
	_want.clear()
	_sung.clear()
	verse += 1
	Sfx.play("quest", -6.0)
	match verse:
		1:
			tell("That was right! The chick jumps up and down. He has another song for you.")
		2:
			tell("That was right again! The chick looks up at an empty perch, high above him.\n\nThe last song is for his mother.")
		3:
			mark("choir")
			_move_door(door_choir, true)
			_unclench(false)
			tell("You sing high when he sings low, and low when he sings high. The two songs fit together, and the whole tree rings.\n\nA door opens in the north wall. Far below, on the south side of the shaft, something else opens too.\n---\nFlick: \"I know that song! My mother sang it to me when I was still in my egg!\"")


# ====================================================================== the feather walk

func _feather_walk() -> void:
	var r: Room = enter("walk")
	r.back = Vector3(24.2, 0.3, -47.6)
	carving(Vector3(27.0, 0, -47.4), PI + 0.4, T_WALK)
	# up the root at the east end...
	var ramp := StaticBody3D.new()
	_root.add_child(ramp)
	var a := Vector3(28.8, 0.0, -51.6)
	var b := Vector3(22.6, 3.3, -52.0)
	var d: Vector3 = b - a
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(d.length() + 0.6, 0.5, 2.2)
	cs.shape = sh
	cs.basis = Basis(d.normalized(), d.normalized().cross(Vector3.BACK).normalized() * -1.0, Vector3.BACK).orthonormalized()
	cs.position = (a + b) * 0.5 - Vector3(0, 0.24, 0)
	ramp.add_child(cs)
	for k in 5:
		var o: float = (k - 2) * 0.46
		root(PackedVector3Array([a + Vector3(0.9, -0.5, o), a.lerp(b, 0.3) + Vector3(0, -0.20 + 0.05 * (k % 2), o), a.lerp(b, 0.65) + Vector3(0, -0.24 + 0.05 * (k % 2), o * 1.05), b + Vector3(0, -0.22, o)]), 0.30, 0.27, "gallery")
	slab([PackedVector2Array([Vector2(20.4, -53.4), Vector2(22.45, -53.4), Vector2(22.45, -50.6), Vector2(20.4, -50.6)])], 3.3, 0.4, rings("gallery", Vector2(18, -52), 0.4))
	root(PackedVector3Array([Vector3(21.2, -0.3, -53.0), Vector3(21.0, 1.6, -52.4), Vector3(21.4, 3.0, -52.0)]), 0.55, 0.42, "gallery", true)
	# ...and across on the wing to the old perch at the west end
	var ledge := PackedVector2Array([Vector2(3.0, -48.0), Vector2(11.4, -49.6), Vector2(12.2, -51.4), Vector2(11.4, -54.4), Vector2(9.0, -57.0), Vector2(3.0, -61.0)])
	slab(Geometry2D.intersect_polygons(ledge, disc_poly(Vector2(18, -52.5), 13.2, 40)), 1.75, 2.1, rings("gallery", Vector2(8, -52), 0.4)).set_meta("no_grab", true)      # (she is to come over the root and across, not up from the floor)
	chest_k2 = key_chest(Vector3(7.2, 1.75, -51.4), PI * 0.5, false, "k2")
	door_walk = way_door("walk", "ring", true, 0.5)
	var bar: Array = lever(Vector3(10.6, 0, -47.6), PI * 0.85, "Lift the bar on the door", func() -> void:
		if not done("walk_door"):
			mark("walk_door")
			_move_door(door_walk, true)
			tell("You lift the bar, and the door to the shaft opens."))
	bar[0].reach = 1.7
	for i in 9:
		var x: float = 9.0 + i * 2.3
		var y: float = 5.0 - 0.5 * absf(i - 4.0) * 0.4
		var z: float = -52.5 + sin(i * 2.4) * 4.0
		root(PackedVector3Array([Vector3(x, 7.0, z), Vector3(x + 0.1, (y + 7.0) * 0.5, z), Vector3(x, y - 0.5, z)]), 0.03, 0.03, "gallery")
		nest(Vector3(x, y - 0.9, z), 0.55 + 0.12 * (i % 3))
	_light(Vector3(12, 4.6, -50.5), Color(1.0, 0.82, 0.56), 2.2, 11.0)
	_light(Vector3(24, 4.8, -50.5), Color(1.0, 0.82, 0.56), 2.2, 11.0)
	dress_room("walk", 10)
	# old nests along the north side, where nobody ever swept: these are only nests
	for e: Array in [[14.6, -57.8, 1.1], [17.6, -58.8, 0.8], [21.4, -58.6, 1.3], [25.2, -57.2, 0.9]]:
		nest(Vector3(e[0], 0, e[1]), e[2], [Color(0.88, 0.80, 0.66)] if float(e[2]) > 1.0 else [])
	hanging(r, 8, 1.6, 81)
	_light(Vector3(19, 4.6, -56.5), Color(1.0, 0.84, 0.60), 1.8, 10.0)
	litter(r, 60, 80)
	pots([Vector3(14.6, 0, -47.0), Vector3(28.6, 0, -48.4)])
	_pack("walk", "walk", [["d", Vector3(24.0, 0.05, -48.2)], ["d", Vector3(17.6, 0.05, -57.0)], ["d", Vector3(13.4, 0.05, -49.0)]])


## Each dropnest of the Feather Walk keeps to its own stretch of it: the room is wide enough now for all three to
## come together over one head, and that would be no fair fight.
func _spawn(kind: String, at: Vector3) -> Array:
	var out: Array = super(kind, at)
	if kind == "d":
		(out[0] as FoeDropnest).roam = 4.5
	return out


func _restore_galleries() -> void:
	if done("plug"):
		plug.clear()
	if done("nursery"):
		_turned_out = true
		chest_k1 = _k1_chest()
		for it in nursery_its:
			it.prompt = "Look at the wooden mother"
	if done("choir"):
		verse = 3
		_set_door(door_choir, true)
	if done("walk_door"):
		_set_door(door_walk, true)
	if done("shelves"):
		_set_shelves(true, true)
