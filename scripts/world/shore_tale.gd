class_name ShoreTale
extends Node3D
## What there is to do on the Far Shore, and who says what about it.
##
## THE THREE ANCHORS. Eleven years ago Eben, the ferryman, rowed a grey passenger to the sea cave. The tide stopped.
## Eben chained the cave shut and dropped the three anchors that hold the chains where only somebody from Slackwater
## could find them; then he was gone too. His tally-book hangs by his door. Any order:
##   1  in the deep, where two pairs of sea marks line up (sail there, dive)
##   2  under one of six patches of weed; white stones on the bottom point to it, and make sense only from a height
##   3  under his own table, in the drowned street, where the air never got out of the roof
## With the third pin out the gate goes down, and the sea cave (shore_cave.gd) is open.
##
## Flags: sh_met, sh_book, sh_pin1..3, sh_open - sh_bottle (0, 1, 2), sh_heap - sh_pots (0, 1, 2), sh_pot1..3 -
## sh_sail (the red one), sh_lamp, sh_hatch, sh_door, sh_after - and the cave's "seacave_done".

const L := preload("res://scripts/world/shore_land.gd")
const SAIL_PRICE := 60
const BOTTLE: Array[Vector2] = [Vector2(20, -91), Vector2(12, -108), Vector2(-12, -116), Vector2(-38, -112), Vector2(-54, -104), Vector2(-64, -92), Vector2(-73, -81)]
const POTS: Array[Vector2] = [Vector2(27, -44), Vector2(-26, -32), Vector2(62, 6)]
const WHISTLES: Array = [["jetty", Vector2(-2.7, -104.4)], ["slip", Vector2(35.6, -74.1)], ["lamp", Vector2(71.8, -47.75)], ["sister", Vector2(17.8, 10.5)], ["little", Vector2(88.0, 19.6)], ["head", Vector2(-52.6, 18.1)], ["throat", Vector2(21.0, 80.0)], ["ferry", Vector2(-38.2, -70.6)]]
const ARROW := Vector2(-62, 36)
const BOOK := "These are the last three pages of EBEN'S BOOK:"
const PAGES: Array[String] = [
	"THE FIRST ANCHOR is out in the deep water.\nSail until the church fish is UNDER THE SMOKE.\nThen sail until the tall pine is IN FRONT OF THE LIGHTHOUSE.\nWhere you see both at the same time, the anchor is right below you.",
	"THE SECOND ANCHOR cannot be found from a boat.\nClimb up to where the gannets sit, and look at what I have WRITTEN ON THE BOTTOM of the sea.",
	"THE THIRD ANCHOR is in my old house, under the table.\nStart at the church. The first house is the baker's. The second one, across the road, is his mother's. The third one is mine.\nIt has a Blue door. Push hard, because it sticks.",
]

var s: FarShore
var village: ShoreVillage
var gate: Node3D
var anchors: Array = []                     # [node, pin, interactable, place]
var bottle: Node3D
var _bottle_d := 0.0
var _bottle_len := 0.0
var _gate_chains: Array[Node3D] = []
var _on_line := [false, false]
var _both := false
var _entering := false
var _t := 0.0
var _slow := 0.0
var _rail: StaticBody3D
var _rail_it: Interactable


func _init(shore: FarShore) -> void:
	s = shore
	village = s.village
	name = "Tale"
	for i in BOTTLE.size() - 1:
		_bottle_len += BOTTLE[i].distance_to(BOTTLE[i + 1])
	_marks()
	_anchors()
	_third()
	_gate()
	_people()
	_book()
	_whistles()
	_errands()
	_kettle()
	_places()


static func flag(id: String) -> bool:
	return GameState.flag("sh_" + id)


func keep(id: String, v: Variant = true) -> void:
	GameState.flags["sh_" + id] = v
	GameState.save_game()


static func pins() -> int:
	return int(flag("pin1")) + int(flag("pin2")) + int(flag("pin3"))


static func hint() -> String:
	if GameState.flag("seacave_done"):
		return "Flick: \"The tide is out! Now we can walk where the water used to be. And we still have the boat, so let's look around.\""
	if flag("open"):
		return "Flick: \"The gate is open now! It's in the south, in that big black rock with the cave. Take a really deep breath before we go in.\""
	if not flag("met"):
		return "Flick: \"Let's find the person who's in charge here. I think it's the lady with the stick.\""
	if not flag("book"):
		return "Flick: \"Eben's house is out on the west side of the village. It has a blue roof, and there's no smoke. His book is hanging by the door.\""
	if not flag("pin1") and (flag("pin2") or not flag("pin3")):
		return "Flick: \"For the first anchor, take the boat and go south, until the fish on the church is right under the chimney smoke. Stay on that line until the tall pine is in front of the lighthouse. Then dive down!\""
	if not flag("pin2"):
		return "Flick: \"For the second anchor, we have to climb Gannet Head, on the west side. Watch out for the birds. Then look down to the southeast. Something is written on the bottom of the sea.\""
	if not flag("pin1"):
		return "Flick: \"For the first anchor, get the church fish under the smoke, and the tall pine in front of the lighthouse. When both are right, dive straight down.\""
	return "Flick: \"For the third anchor, follow the sunken road from the Lantern Steps down to the church. Then find the third house. It has a blue door and a boat on the roof. There's air under the roof, too.\""


# ---------------------------------------------------------------- the three anchors

func _anchor(i: int, at: Vector3, yaw: float) -> void:
	var b := StaticBody3D.new()
	b.position = at
	b.rotation = Vector3(0, yaw, 0)
	b.set_meta("nobake", true)
	s.add_child(b)
	var iron: ShaderMaterial = ShoreKit.mat("chain")
	var tilt := Node3D.new()
	tilt.rotation = Vector3(0.0, 0.0, 1.02 if i != 2 else 1.42)
	tilt.position = Vector3(0.35, 0.35, 0)
	b.add_child(tilt)
	WorldProps.part(tilt, MeshKit.tube(PackedVector3Array([Vector3(0, -0.5, 0), Vector3(0, 1.5, 0)]), [0.10, 0.075], 8), iron)
	WorldProps.part(tilt, MeshKit.tube(MeshKit.bezier(Vector3(-0.72, 0.02, 0), Vector3(-0.52, -0.62, 0), Vector3(0.52, -0.62, 0), Vector3(0.72, 0.02, 0), 12), [0.03, 0.06, 0.08, 0.09, 0.10, 0.11, 0.11, 0.11, 0.10, 0.09, 0.08, 0.06, 0.03], 8), iron)
	for sx: float in [-1.0, 1.0]:
		WorldProps.part(tilt, MeshKit.gem(4, 0.5, 0.7, 0.4, 0.1), iron, Vector3(sx * 0.66, -0.06, 0), Vector3(0.30, 0.40, 0.14), Vector3(0, 0, -sx * 0.5))
	WorldProps.part(tilt, MeshKit.tube(PackedVector3Array([Vector3(0, 1.22, -0.62), Vector3(0, 1.22, 0.62)]), [0.055, 0.055], 7), ShoreKit.mat("stilt"))
	WorldProps.part(tilt, MeshKit.ring(0.16, 0.16, Vector2(0.03, 0.03), 14, 6), iron, Vector3(0, 1.62, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	WorldProps.collider(b, Vector3(1.6, 0.7, 0.7), Vector3(-0.3, 0.35, 0))
	# the pin: a bar through the ring, painted red so that he would find it again
	var pin := Node3D.new()
	pin.position = tilt.transform * Vector3(0, 1.62, 0)
	b.add_child(pin)
	var red := Mats.toon(Color(0.95, 0.26, 0.16), {"emission": Color(0.35, 0.05, 0.02), "outline": 0.012})
	WorldProps.part(pin, MeshKit.tube(PackedVector3Array([Vector3(0, -0.12, -0.34), Vector3(0, 0.02, 0.34)]), [0.045, 0.045], 8), red)
	WorldProps.part(pin, MeshKit.ring(0.12, 0.12, Vector2(0.03, 0.03), 14, 6), red, Vector3(0, 0.04, 0.44), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	var line := PackedVector3Array()
	for k in 7:
		var o: float = k / 6.0
		line.append(pin.position + Vector3(-0.15 - o * 4.2, -pin.position.y * minf(1.0, o * 2.2) + 0.07 - maxf(0.0, o - 0.7) * 1.2, sin(o * 5.0) * 0.4))
	ShoreKit.chain(b, line, 0.13)
	var it := Interactable.new("Pull the pin", 2.4, _pull.bind(i))
	it.position = pin.position + Vector3(0, 0.2, 0)
	it.set_meta("sunken", true)
	b.add_child(it)
	anchors.append([b, pin, it, at])
	if flag("pin%d" % (i + 1)):
		pin.visible = false
		it.enabled = false


func _pull(i: int) -> void:
	if flag("pin%d" % (i + 1)):
		return
	(anchors[i][2] as Interactable).enabled = false
	keep("pin%d" % (i + 1))
	Sfx.play("block", -4.0, 0.7)
	var pin: Node3D = anchors[i][1]
	var tw := create_tween()
	tw.tween_property(pin, "position", pin.position + Vector3(0.0, 0.9, 0.7), 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(pin, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(func() -> void:
		pin.visible = false
		Sfx.play("stone", -3.0, 0.45))
	FoeKit.puff_in(s, (anchors[i][3] as Vector3) + Vector3(0, 0.8, 0), Color(0.80, 0.90, 0.92, 0.8), 30, 2.4, 0.16)
	_slacken()
	match pins():
		1:
			s.say("You pull out the pin. The chain slides away toward the south.\n---\nFlick: \"That's one! I heard something move over there.\"")
		2:
			s.say("You pull out the pin, and another chain slides away toward the south.\n---\nFlick: \"That's two! Only one more to go.\"")
		3:
			_open()


func _third() -> void:
	var y: float = s.sites.home_y
	var yaw: float = ShoreSites.HOUSES[2][1]
	var c := Vector3(L.HOME.x, y, L.HOME.y)
	_anchor(2, c + Vector3(1.4, 0.02, -0.9).rotated(Vector3.UP, yaw), yaw + 0.3)
	var door: StaticBody3D = s.sites.home_door
	if flag("door"):
		door.rotation.y += 1.9
		return
	var it := Interactable.new("Put your shoulder to the door", 2.6, Callable())
	it.position = c + Vector3(-1.3, 1.1, 3.3).rotated(Vector3.UP, yaw)
	it.set_meta("sunken", true)
	add_child(it)
	it.action = func() -> void:
		keep("door")
		it.enabled = false
		Sfx.play("stone", -5.0, 1.5)
		create_tween().tween_property(door, "rotation:y", door.rotation.y + 1.9, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _marks() -> void:
	_anchor(0, Vector3(L.ANCHOR1.x, s.height_at(L.ANCHOR1.x, L.ANCHOR1.y) + 0.02, L.ANCHOR1.y), 2.2)
	# (bubbles come up over her, for whoever is close enough to have earned them)
	var b: CPUParticles3D = FoeKit.motes(Color(0.88, 0.98, 1.0, 0.8), 26, 1.2, 0.12, 3.6)
	b.gravity = Vector3(0, 1.6, 0)
	b.local_coords = true
	b.spread = 14.0
	b.position = Vector3(L.ANCHOR1.x, -9.4, L.ANCHOR1.y)
	b.emitting = true
	add_child(b)


func _anchors() -> void:
	# the white stones: a shaft and two barbs, thirteen metres long, on pale sand
	var way: Vector2 = (L.ANCHOR2 - ARROW).normalized()
	var side := Vector2(-way.y, way.x)
	var body := StaticBody3D.new()
	s.add_child(body)
	var white := Mats.toon(Color(0.98, 0.97, 0.92), {"outline": 0.02, "emission": Color(0.26, 0.28, 0.27)})
	var put := func(q: Vector2, k: int) -> void:
		var r: float = 0.62 + 0.16 * sin(k * 2.3)
		WorldProps.part(body, s._rock_meshes[k % 4], white, Vector3(q.x, s.height_at(q.x, q.y) + 0.12, q.y), Vector3(r, r * 0.55, r), Vector3(0, k * 1.7, 0))
	for k in 12:
		put.call(ARROW - way * 6.0 + way * k * 1.12, k)
	for k2 in 5:
		for sg: float in [-1.0, 1.0]:
			put.call(ARROW + way * 6.6 - way * (k2 + 0.8) * 0.95 + side * sg * (k2 + 0.8) * 0.95, k2 + 20)
	# six patches of weed, all alike
	var weed: ShaderMaterial = ShoreKit.weed(Color(0.10, 0.20, 0.08), Color(0.34, 0.44, 0.14), 0.30, 1.0)
	s.waters.append(weed)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var xf: Array = []
	for a: float in [45.0, -20.0, 12.0, 76.0, 106.0, 140.0]:
		var c: Vector2 = L.ANCHOR2 if a == 45.0 else ARROW + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * 21.0
		for k3 in 46:
			var o: Vector2 = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf_range(0.16, 1.0)) * 2.9
			var h: float = s.height_at(c.x + o.x, c.y + o.y)
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(2.6, rng.randf_range(2.6, 4.2), 2.6)), Vector3(c.x + o.x, h - 0.05, c.y + o.y)))
	s.many(MeshKit.grass_clump(6, 4, 0.5, 0.07, 15), weed, xf, 110.0)
	_anchor(1, Vector3(L.ANCHOR2.x, s.height_at(L.ANCHOR2.x, L.ANCHOR2.y) + 0.02, L.ANCHOR2.y), 1.0)


## Puts right which chains are up across the cave's mouth.
func _slacken() -> void:
	for i in _gate_chains.size():
		var on: bool = not flag("pin%d" % (i + 1))
		var c: Node3D = _gate_chains[i]
		if not on and c.visible and is_inside_tree():
			var tw := create_tween()
			tw.tween_property(c, "position:y", c.position.y - 9.0, 1.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_callback(c.hide)
		elif not on:
			c.visible = false


## The iron gate in the Throat, and the three chains that hold it up.
func _gate() -> void:
	gate = Node3D.new()
	gate.position = Vector3(L.MOUTH.x, 0, L.MOUTH.y)
	add_child(gate)
	var g := StaticBody3D.new()
	g.name = "Bars"
	gate.add_child(g)
	var iron: ShaderMaterial = ShoreKit.mat("chain")
	for k in 15:
		var x: float = -4.9 + k * 0.7
		var top: float = 5.4 * sqrt(maxf(0.0, 1.0 - pow(x / 5.6, 2.0))) + 0.9
		WorldProps.part(g, MeshKit.column([[-4.8, 0.09, 0.09], [top - 0.3, 0.08, 0.08], [top, 0.01, 0.01]], 7), iron, Vector3(x, 0, 0))
	for y: float in [-2.6, -0.2, 2.4]:
		WorldProps.part(g, MeshKit.tube(PackedVector3Array([Vector3(-5.2, y, 0.05), Vector3(5.2, y, 0.05)]), [0.11, 0.11], 7), iron)
	WorldProps.collider(g, Vector3(12.0, 13.0, 0.5), Vector3(0, 0.6, 0))
	for e: Array in [[Vector3(-6.4, 6.0, -2.6), Vector3(5.6, 0.6, -1.0)], [Vector3(6.6, 6.2, -2.6), Vector3(-5.6, 0.4, -1.3)], [Vector3(-6.4, 1.4, -2.9), Vector3(6.4, 1.6, -2.9)]]:
		var c := Node3D.new()
		gate.add_child(c)
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		ShoreKit.chain(c, MeshKit.bezier(a, a.lerp(b, 0.33) - Vector3(0, 1.6, 0), a.lerp(b, 0.67) - Vector3(0, 1.6, 0), b, 12), 0.30)
		_gate_chains.append(c)
	var it := Interactable.new("Look at the gate", 7.0, func() -> void:
		var n: int = 3 - pins()
		s.say("An iron gate closes the mouth of the cave. It is held by %s that %s off under the water.\n\nIt is very quiet in there. You can feel that something is inside.\n---\nFlick: \"I don't think it's asleep. I think it's holding its breath.\"" % [["", "a single chain", "two chains", "three chains"][n], ["", "goes", "go", "go"][n]] if n > 0 else ""))
	it.position = Vector3(0, 1.0, -5.0)
	it.name = "Look"
	gate.add_child(it)
	if flag("open"):
		g.queue_free()
		it.enabled = false
	_slacken()
	# a landing beside it, so that coming out she has somewhere to stand
	ShoreKit.deck(s, Vector3(21.0, ShoreVillage.D, 81.2), 2.9, 0.4)
	ShoreKit.steps(s, Vector3(18.4, ShoreVillage.D, 80.2), -PI * 0.5 - 0.3, 1.8)
	ShoreKit.lamp(s, Vector3(22.6, ShoreVillage.D, 82.8), -2.4)
	s._works.append([Vector2(21, 81), 4.0])


func _open() -> void:
	keep("open")
	s.say("You pull out the last pin. For a moment, nothing happens.\n---\nThen, a long way off to the south, you hear a deep groan, and iron falling on stone.\n---\nFlick: \"That was the gate! I bet the thing in the cave heard it, too.\"")
	(gate.get_node("Look") as Interactable).enabled = false
	var bars: Node3D = gate.get_node("Bars")
	var tw := create_tween()
	tw.tween_property(bars, "position:y", -14.0, 3.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(bars.queue_free)


# ---------------------------------------------------------------- people

func _people() -> void:
	var done: String = "flag:seacave_done"
	village.soul("Ishbel", {"robe": Color(0.18, 0.34, 0.52), "hair": Color(0.82, 0.82, 0.84), "staff": true, "scale": 1.05}, [_ishbel],
		[[0.0, "reeve", -1.6, -2.4], [7.0, "boards", 2.4, -2.2], [18.5, "steps", -1.2, 0.4], [23.0, "reeve", -1.6, -2.4]])
	village.soul("Corm", {"robe": Color(0.50, 0.36, 0.26), "hair": Color(0.92, 0.90, 0.86), "beard": true, "hat": "cap"}, [_corm],
		[[0.0, "loft", 1.0, 1.4], [19.0, "steps", 1.6, -1.2], [22.0, "loft", 1.0, 1.4]])
	village.soul("Merrin", {"robe": Color(0.66, 0.24, 0.30), "hair": Color(0.20, 0.13, 0.12), "apron": true}, [_merrin],
		[[0.0, "shop", 0.6, 1.8], [7.5, "shop", 1.4, -1.0], [20.0, "boards", -2.6, 3.4], [22.5, "shop", 0.6, 1.8]])
	village.soul("Dob", {"robe": Color(0.34, 0.32, 0.36), "hair": Color(0.52, 0.30, 0.16), "beard": false, "hat": "cap", "scale": 1.12}, [Villager.by_story([
		[done, "Dob: \"I haven't seen the ground here for eleven years! I got stuck in the mud and lost both of my boots, and I don't even mind!\""],
		["night", "Dob: \"We put a lantern on the water for everyone who hasn't come home. It's a nice thing to do. I always get smoke in my eyes, though.\""],
		["", "Dob: \"You can see our chimney from far out at sea. My father built it extra tall, so that all the boats can find their way home.\""]]),
		"Dob: \"Would you like some smoked fish? No? I think your bird wants some.\"\n\nFlick: \"Yes, please!\""],
		[[0.0, "smoke", -1.6, 2.2], [6.0, "smoke", -3.6, -0.6], [20.0, "steps", 0.4, -1.6], [22.5, "smoke", -1.6, 2.2]])
	village.soul("Hessie", {"robe": Color(0.90, 0.72, 0.36), "hair": Color(0.70, 0.34, 0.16), "apron": true, "scale": 1.04}, [_hessie],
		[[0.0, "inn", -0.4, 0.2], [18.0, "inn", 0.6, -3.6], [20.0, "steps", -1.8, -1.0], [22.5, "inn", -0.4, 0.2]])
	village.soul("Tuck", {"robe": Color(0.30, 0.60, 0.44), "hair": Color(0.85, 0.62, 0.28), "scale": 0.72}, [Villager.by_story([
		["flag:sh_sail", "Tuck: \"You've got the red sail! That's the fastest boat in the whole village now!\""],
		["", "Tuck: \"You can take the Dabchick, she's everybody's boat. If you leave her somewhere, go to any jetty and whistle, and she'll come to you.\""]]),
		"Tuck: \"Watch out for the skimmers. If you sail right over one, it flips onto its back. But don't tell anyone that I told you.\""],
		[[0.0, "boards", 1.8, 3.6], [8.0, "boards", -1.0, 2.6], [15.0, "jetty", 0.0, 0.0], [19.0, "steps", 0.6, 0.6], [21.5, "boards", 1.8, 3.6]], true)
	village.soul("Nell", {"robe": Color(0.86, 0.46, 0.34), "hair": Color(0.18, 0.12, 0.12), "scale": 0.68}, [Villager.by_story([
		[done, "Nell: \"There's real ground under the water! I've never seen it before!\""],
		["", "Nell: \"I can hold my breath until I count to fifty! Tuck says he can do a hundred, but I don't believe him.\""]]),
		"Nell: \"There are houses down there, under the water. I looked in through a window once, and there were still plates on the table.\""],
		[[0.0, "boards", 2.6, 3.0], [8.0, "boards", 1.4, 3.0], [15.0, "steps", 0.0, -0.4], [21.5, "boards", 2.6, 3.0]], true)
	var hal: Vector2 = L.LAMP + Vector2(-9.4, -3.6)
	var h := Villager.new({"robe": Color(0.24, 0.30, 0.34), "hair": Color(0.66, 0.60, 0.54), "hat": "straw", "beard": true}, [_halden])
	h.position = Vector3(hal.x, maxf(s.height_at(hal.x, hal.y), 0.0), hal.y)
	h.rotation.y = -2.0
	h.set_meta("lamp", true)
	h.trader = "halden"
	s.add_child(h)
	_stand_later.append(h)
	# the ferry is lying at the jetty, with Moll; and, once it is over, somebody beside her
	var fb: Node3D = ShoreFerry.ferry_boat()
	fb.position = Vector3(-5.2, s.tide, -107.0)
	fb.rotation.y = 0.12
	add_child(fb)
	_ferry_boat = fb
	village.soul("Moll", {"robe": Color(0.82, 0.58, 0.20), "hair": Color(0.32, 0.18, 0.12), "hat": "hood", "scale": 1.02}, [_moll],
		[[0.0, "jetty", -1.7, -1.2], [20.0, "steps", 1.4, 0.8], [22.0, "jetty", -1.7, -1.2]])
	var back := Interactable.new("Cross back to the field", 2.3, func() -> void:
		GameState.set_prompt("")
		get_tree().call_group("main", "goto", "field"))
	back.position = Vector3(-3.0, 1.9, -106.9)
	back.set_meta("ashore", true)
	add_child(back)
	if GameState.flag("seacave_done"):
		village.soul("Eben", {"robe": Color(0.20, 0.36, 0.42), "hair": Color(0.88, 0.86, 0.80), "beard": true, "hat": "hood", "scale": 1.06}, [
			"Eben: \"They told me it was eleven years. It didn't feel that long. I just kept on reading.\"",
			"Eben: \"He was tall, and grey all over. It rained the whole way, but he never got wet. And when I looked down at the water, I could see the boat and myself, but not him.\"",
			"Eben: \"He asked me if I knew you. I said I didn't know who he meant. Then he said that you would come one day. He didn't say it in a nice way.\"\n\nFlick: \"I don't like that. Can we go and sit in the sun for a while?\""],
			[[0.0, "ferry", 0.6, 0.8], [8.0, "jetty", 1.0, -1.6], [19.5, "steps", 0.0, 0.9], [22.0, "ferry", 0.6, 0.8]])


var _stand_later: Array = []
var _ferry_boat: Node3D


func _ready() -> void:
	# people who stand on rock are set down on it once there is something to feel for
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	for v: Node3D in _stand_later:
		var q := PhysicsRayQueryParameters3D.create(v.global_position + Vector3(0, 6.0, 0), v.global_position - Vector3(0, 6.0, 0), 1)
		if v is CollisionObject3D:
			q.exclude = [(v as CollisionObject3D).get_rid()]
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			v.global_position = hit["position"]


func _ishbel() -> String:
	if GameState.flag("seacave_done"):
		if not flag("after"):
			keep("after")
			GameState.add_sunstones(50)
			s.say("Ishbel: \"The tide went out! I was standing on the steps, and the water just went down and down. Corm was so happy that he cried.\"\n---\nIshbel: \"And you brought Eben home. I can never thank you enough. Please take this. We were saving it for a new roof, but the roof can wait.\"\n\nShe gives you 50 SUNSTONES.\n---\nIshbel: \"Our village used to be called Ebbing. Maybe we should change the name back now.\"")
			return ""
		return "Ishbel: \"It was low tide this morning! I had forgotten how pretty the beach is.\""
	if not flag("met"):
		keep("met")
		s.say("Ishbel: \"Visitors! It's been such a long time. Welcome to Slackwater. We used to be called Ebbing, before the tide stopped.\"\n---\nIshbel: \"Eleven years ago, the water came up one evening, and it never went down again. Half of our village is still under there. You may have seen the church.\"\n---\nIshbel: \"On that same evening, Eben took a stranger to the sea cave, a tall grey man. Eben came back alone and chained the cave shut. The next morning he was gone, too.\"\n---\nIshbel: \"Three anchors hold those chains, and he hid them somewhere. We were always too scared to look for them. If you want to try, his book is hanging by the door of his house, on the west side. It has a blue roof.\"")
		return ""
	if flag("open"):
		return "Ishbel: \"We heard the gate open! The whole house was shaking. The cave is open now, but there's no hurry. Have some soup before you go.\""
	return ["Ishbel: \"Eben's house is on the west side of the village. His book is hanging by the door. Nobody wanted to touch it.\"", "Ishbel: \"You found one of the three? Then I think he wanted somebody to find them. He was never good at hiding things.\"", "Ishbel: \"You've already found two! You're very brave. There's only one more.\""][clampi(pins(), 0, 2)] if not flag("book") or pins() > 0 else "Ishbel: \"So you've read his book. You can take the Dabchick, our boat, she's by the east slip. If you want to know how to find a place out on the water, ask Corm.\""


func _corm() -> String:
	if int(GameState.flags.get("sh_pots", 0)) == 1:
		var n: int = int(flag("pot1")) + int(flag("pot2")) + int(flag("pot3"))
		if n < 3:
			return "Corm: \"%s I have three pots, and each one has a yellow float. One is by the smokehouse, one is west of the steps, and one is by the Big Sister. The pot is right below the float.\"" % ["Have you found them?", "That's one.", "That's two."][n]
		keep("pots", 2)
		GameState.add_sunstones(50)
		Sfx.play("quest", -8.0)
		s.say("Corm looks into the pots. There are two lobsters, and one very small crab with a hat on.\n---\nCorm: \"That's my hat! No, he can keep it. It looks better on him.\"\n\nHe gives you 50 SUNSTONES.")
		return ""
	if flag("book") and not flag("pin1") and not flag("marks"):
		keep("marks")
		return "Corm: \"It's easy to find a place on the water. Pick something near and something far away, and sail until one is right BEHIND the other. Now you're on a line. Do it again with two other things. Where the two lines cross, that's your place.\""
	if int(GameState.flags.get("sh_pots", 0)) == 0:
		keep("pots", 1)
		GameState.toast("New errand: Corm's pots")
		for p: Node3D in _pot_nodes:
			p.visible = true
			(p.get_node("Take") as Interactable).enabled = not flag(str(p.get_meta("key")))
		return "Corm: \"Could you help me? I have three lobster pots under water, and my knees are too bad for diving. They have yellow floats: one by the smokehouse, one west of the steps, and one by the Big Sister. Dive down and pull the knot, and they'll float up by themselves.\""
	if GameState.flag("seacave_done"):
		return "Corm: \"I told everyone that the tide would turn one day. I said it every single night. And now it has!\""
	return "Corm: \"I saw the man that Eben took across. I said good evening to him, and he didn't answer. And after that, there was ice on my fishing net.\""


const FLASK_PRICE := 80

func _merrin() -> String:
	if flag("sail") and Flask.has("merrin"):
		return "Merrin: \"How do you like the red sail? I made it out of an old festival tent. People used to dance under it.\""
	open_shop()
	return ""


## Merrin's shop: from her, or from the sail on its rail.
func open_shop() -> void:
	ShopMenu.open_shop(self, {"title": "MERRIN - CHANDLER", "greet": "Merrin: \"Rope, tar, hooks, hats. I have everything you need for a boat. And look at this red sail. I made it for Eben's boat, and he never came to get it.\"",
		"wares": [{"id": "sail", "name": "The red sail", "price": SAIL_PRICE, "pic": ShopPics.red_sail, "closes": true,
			"what": "A strong red sail. The Dabchick goes a third faster with it.",
			"sold": func() -> bool: return flag("sail"),
			"poor": "Merrin: \"It's %d sunstones. You can come back later, nobody else wants it.\"" % SAIL_PRICE,
			"buy": func() -> String:
				keep("sail")
				s.boat.set_red(true)
				if _rail != null:
					_rail.queue_free()
				if _rail_it != null:
					_rail_it.queue_free()
				if Flask.has("merrin"):
					_say_merrin("Talk")
				return "The RED SAIL is yours! Merrin puts it on the Dabchick for you.\n\nThe boat goes a third faster now."},
			{"id": "flask", "name": "Flask", "price": FLASK_PRICE, "pic": ShopPics.flask, "closes": true,
				"what": "It is a good strong flask. You can carry hot tea in it. Press {drink} to drink it.",
				"sold": func() -> bool: return Flask.has("merrin"),
				"gone": "Merrin: \"That was my last flask, sorry. The fishermen buy them all.\"",
				"poor": func() -> String: return "Merrin: \"The flask is %d sunstones, and you have %d. It won't leak, even if you fall in.\"" % [FLASK_PRICE, GameState.sunstones],
				"buy": func() -> String:
					Flask.gain("merrin")
					GameState.save_game()
					if flag("sail"):
						_say_merrin("Talk")
					HeldUp.show_it(self, ShopPics.flask, "You got a FLASK!")
					return "You got a FLASK!\n\nMerrin has filled it with hot tea. Press {drink} to drink it when you are hurt. It gives you back four hearts."}]})


func _say_merrin(words: String) -> void:
	(village.souls["Merrin"]["v"] as Villager).prompt(words)


func _halden() -> String:
	if s.sites.wick.lit:
		if not flag("lamp_paid"):
			keep("lamp_paid")
			GameState.add_sunstones(20)
			return "Halden: \"You LIT the lamp! I tried every night for eleven years, and it never worked. I can't believe it!\"\n\nHe gives you 20 SUNSTONES and wipes his eyes."
		return "Halden: \"You have the best view on the whole coast from up there. Be careful near the edge.\""
	return "Halden: \"I look after the lighthouse here on Lamp Rock. But the lamp went out on the night that Eben took that man across, and I can't light it anymore. It would need a much stronger fire than mine.\""


func _moll() -> String:
	if GameState.flag("seacave_done"):
		return "Moll: \"Eben got into the boat this morning, and he sat down on the RIGHT, just like he used to. We went in a perfectly straight line.\""
	return "Moll: \"Do you want to go back across? I'll wait for you here.\"\n\nWhen she walks along the jetty, she steps over the third plank."


func _hessie() -> String:
	var q: int = int(GameState.flags.get("sh_bottle", 0))
	if q == 2:
		return "Hessie: \"This is the Dry Bed. It's only a hammock, but you can sleep in it for as long as you like.\"" if not GameState.flag("seacave_done") else "Hessie: \"Eben has read all of my letters now, one after another! He liked the one about the soup best.\""
	if q == 1:
		if not flag("heap"):
			if bottle == null:
				_launch()
				return "Hessie: \"Did you lose the bottle? Don't worry, there goes another one. Follow it!\""
			return "Hessie: \"The bottle floated north, around the end of the jetty. Go on, before you lose it!\""
		keep("bottle", 2)
		Sfx.play("quest", -8.0)
		s.say("Hessie: \"They're all stuck in the reeds? Every one of them?\"\n\nShe sits down on a barrel.\n---\nHessie: \"I thought that he got my letters and just didn't want to answer. So he never got them at all. I actually feel better now.\"\n---\nHessie: \"Here, take this. It washed up on the beach years ago, when we still had a tide.\"")
		GameState.add_shard()
		return ""
	keep("bottle", 1)
	GameState.toast("New errand: Where the bottles go")
	_launch()
	return "Hessie: \"You have a boat, don't you? Could you find something out for me? I put a letter in a bottle every Sunday, for my brother Eben. I drop it into the water here, and it always floats away in the same direction.\n\nI just threw in a new one. Could you follow it, and see where it goes?\""


# ---------------------------------------------------------------- the book, the shop, the whistles, a few places

func look_at_thing(at: Vector3, prompt: String, what: Callable, reach: float = 2.2) -> Interactable:
	var it := Interactable.new(prompt, reach, what)
	it.position = at
	it.set_meta("ashore", true)
	add_child(it)
	return it


func _book() -> void:
	var d: float = float(ShoreVillage.DECKS["ferry"][1]) - 2.2 * 0.80 - 0.5
	var a: float = -1.9
	var hut: Vector3 = village.at("ferry", sin(a) * d, cos(a) * d)
	var out := Vector3(-sin(a), 0, -cos(a))
	var side := Vector3(out.z, 0, -out.x)
	var at: Vector3 = hut + out * 1.86 + side * 0.86
	var b := StaticBody3D.new()
	b.position = at + Vector3(0, 1.25, 0)
	b.rotation.y = atan2(out.x, out.z)
	b.set_meta("nobake", true)
	s.add_child(b)
	WorldProps.part(b, MeshKit.round_box(Vector3(0.30, 0.38, 0.07), 0.02, 0.01, 3), Mats.toon(Color(0.36, 0.20, 0.13), {"outline": 0.008}))
	WorldProps.part(b, MeshKit.round_box(Vector3(0.27, 0.35, 0.05), 0.01), Mats.toon(Color(0.95, 0.90, 0.76), {"outline": 0.0}), Vector3(0.012, 0, 0.0))
	WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-0.08, 0.18, 0), Vector3(0, 0.34, 0), Vector3(0.08, 0.18, 0)]), [0.008, 0.008, 0.008], 4), WorldProps.mat("rope"))
	WorldProps.part(b, WorldProps.ball(), WorldProps.mat("iron"), Vector3(0, 0.34, 0.0), Vector3.ONE * 0.022)
	look_at_thing(at + Vector3(0, 0.9, 0) + out * 0.3, "Read the book on the nail", func() -> void:
		GameState.show_message(BOOK)
		for p: String in PAGES:
			GameState.show_message(p)
		if not flag("book"):
			keep("book")
			GameState.show_message("Under that, there is one more line:\n\nI TOOK HIM OVER. SO I SHOULD BE THE ONE TO CLOSE THE CAVE.")
			GameState.show_message("Flick: \"There are three anchors, and we can find them in any order. I'll remember what the book says. Press {hint} and ask me if you forget.\"")
			GameState.toast("The three anchors: any order"))


func _whistles() -> void:
	for w: Array in WHISTLES:
		var q: Vector2 = w[1]
		var b := StaticBody3D.new()
		b.position = Vector3(q.x, ShoreVillage.D, q.y)
		s.add_child(b)
		WorldProps.part(b, MeshKit.column([[-1.4, 0.10, 0.10], [1.25, 0.075, 0.075], [1.32, 0.10, 0.10]], 8), ShoreKit.paint(Color(0.92, 0.88, 0.78)))
		var brass := Mats.toon(Color(0.95, 0.70, 0.28), {"spec": 0.9, "outline": 0.008, "emission": Color(0.12, 0.07, 0.0)})
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(-0.14, 1.12, 0.12), Vector3(0.02, 1.12, 0.12), Vector3(0.10, 1.13, 0.12)]), [0.028, 0.034, 0.062], 9), brass)
		WorldProps.part(b, WorldProps.ball(), brass, Vector3(0.12, 1.10, 0.12), Vector3(0.062, 0.070, 0.058))
		WorldProps.part(b, MeshKit.tube(PackedVector3Array([Vector3(0.10, 1.05, 0.12), Vector3(0.06, 0.80, 0.11), Vector3(0.0, 0.95, 0.09)]), [0.008, 0.008, 0.008], 4), WorldProps.mat("rope"))
		WorldProps.cyl(b, 0.12, 1.3)
		look_at_thing(b.position + Vector3(0, 1.0, 0), "Whistle for the boat", func() -> void:
			EarwigSfx.of(get_tree().get_first_node_in_group("player") as EmberPlayer).play("whistle", -3.0)
			s.boat.come(Vector3(q.x, 0, q.y)), 1.7)


## What tells Merrin's from the houses: a sign on a post, and rope, corks and hats out by the door.
func _chandlery() -> void:
	var post := WorldProps.body(s, village.at("shop", 2.7, -2.2), -PI * 0.5 - 0.1)
	VillageHomes.shop_sign(post, func(n: Node3D) -> void:
		n.scale = Vector3.ONE * 0.72
		n.position.z += 0.02
		VillageHomes.anchor(n))
	var b := WorldProps.body(s, village.at("shop", 0.15, -2.35), PI * 0.5)
	for k in 4:
		WorldProps.part(b, MeshKit.ring(0.34 - 0.02 * k, 0.34 - 0.02 * k, Vector2(0.05, 0.05), 20, 6), WorldProps.mat("rope"), Vector3(0.75 + 0.02 * sin(k * 2.0), 0.05 + 0.09 * k, 0.1))
	for k2 in 3:
		WorldProps.part(b, MeshKit.ring(0.24, 0.24, Vector2(0.04, 0.04), 18, 6), VillageHomes.mat("8a6a4a"), Vector3(0.70, 0.045 + 0.075 * k2, 0.85))
	WorldProps.box(b, Vector3(1.15, 0.72, 0.62), Vector3(-0.35, 0.36, 0.1), WorldProps.mat("wood"), Vector3.ZERO, true, 0.03)
	WorldProps.box(b, Vector3(1.25, 0.07, 0.72), Vector3(-0.35, 0.75, 0.1), WorldProps.mat("pale_wood"), Vector3.ZERO, false, 0.02)
	for k3 in 3:                 # hats: one straw, two for weather
		var hat := Vector3(-0.74 + k3 * 0.39, 0.79, 0.1 + 0.05 * (k3 % 2))
		WorldProps.part(b, MeshKit.column([[0.0, 0.20, 0.20], [0.02, 0.19, 0.19], [0.03, 0.115, 0.115], [0.12, 0.10, 0.10], [0.15, 0.03, 0.03]], 18), [WorldProps.mat("hay"), VillageHomes.mat("e0a32c"), VillageHomes.mat("2f5f7e")][k3], hat, Vector3.ONE, Vector3(0.04 * k3, 0, 0.05))
	WorldProps.cyl(b, 0.34, 0.4, Vector3(0.75, 0, 0.1))


func _places() -> void:
	_chandlery()
	# the red sail, on Merrin's rail
	if not flag("sail"):
		var r := StaticBody3D.new()
		r.position = village.at("shop", 2.7, 0.9)
		r.rotation.y = -0.5
		r.set_meta("nobake", true)
		s.add_child(r)
		for sx: float in [-0.8, 0.8]:
			WorldProps.part(r, MeshKit.column([[0.0, 0.06, 0.06], [1.45, 0.05, 0.05]], 7), ShoreKit.mat("stilt"), Vector3(sx, 0, 0))
		WorldProps.part(r, MeshKit.tube(PackedVector3Array([Vector3(-0.95, 1.4, 0), Vector3(0.95, 1.4, 0)]), [0.04, 0.04], 6), ShoreKit.mat("stilt"))
		var cl := PackedVector3Array()
		for k in 9:
			var v: float = k / 8.0
			cl.append(Vector3(0, 0.52 + absf(v - 0.5) * -0.0 + 0.92 * sin(minf(1.0, minf(v, 1.0 - v) * 2.6) * PI * 0.5), lerpf(-0.13, 0.13, v)))
		WorldProps.part(r, MeshKit.tube(cl, [Vector2(0.58, 0.02), Vector2(0.62, 0.03), Vector2(0.64, 0.03), Vector2(0.66, 0.03), Vector2(0.66, 0.03), Vector2(0.66, 0.03), Vector2(0.64, 0.03), Vector2(0.62, 0.03), Vector2(0.56, 0.02)], 8, Vector3.RIGHT), ShoreKit.mat("sail_red"))
		WorldProps.collider(r, Vector3(1.8, 1.4, 0.3), Vector3(0, 0.7, 0))
		_rail = r
		_rail_it = look_at_thing(r.position + Vector3(0, 1.0, 0), "See what Merrin sells", open_shop, 2.1)
		_say_merrin("See what Merrin sells")
	elif not Flask.has("merrin"):
		_say_merrin("See what Merrin sells")
	# the hammock
	look_at_thing(village.hammock + Vector3(0, 1.0, 0), "Lie in the hammock", func() -> void:
		GameState.heal_full()
		var to_night: bool = GameState.time_of_day > 5.0 and GameState.time_of_day < 17.0
		GameState.set_time(20.6 if to_night else 8.0)
		GameState.save_game()
		GameState.show_message("You close your eyes for a minute, and you fall asleep.\n\n%s All your hearts are full again." % ("When you wake up, someone has lit all the lanterns." if to_night else "When you wake up, it is morning, and someone has put a blanket over you.")), 2.3)
	# the third plank
	look_at_thing(village.at("jetty", 0.4, 3.0) + Vector3(0, 0.5, 0), "Look at the plank nobody treads on", func() -> void:
		s.say("This is the third plank from the end. Everyone here steps over it.\n\nYou put your hand on it, and it is as cold as ice.\n---\nFlick: \"Something stood right here, eleven years ago, and waited for a boat. Don't touch it, Ember.\""), 1.5)
	# lanterns
	look_at_thing(village.at("steps", 0.0, 1.4) + Vector3(0, 0.7, 0), "Look at the water", func() -> void:
		if GameState.daylight() > 0.5:
			GameState.show_message("These steps go down into the water, and so does the old road. In the evening, people put lanterns on the water here.")
		elif s.set_lantern:
			GameState.show_message("Your lantern is floating with the others. It keeps turning toward you.")
		else:
			s.set_lantern = true
			GameState.heal_full()
			Sfx.play("chirp", -10.0, 0.7)
			s.say(("You put a lantern on the water. There are lots of them tonight, just because they look so pretty.\n\nAll your hearts are full again." if GameState.flag("seacave_done") else "You put a lantern on the water. There are already eleven out there, one for every year.\n\nThe little flame leans toward you as it floats away. All your hearts are full again.")), 2.6)
	s.signpost(-33.0, -86.0, 0.4, "THE HOLM\n\nTake off your boots if you want to walk into the reeds, or you will lose them. The REED BEDS are to the west.")
	s.signpost(-66.5, 16.0, 1.9, "GANNET HEAD\n\nThe birds live here. Please walk slowly, and do not look them in the eye.")
	s.signpost(29.0, 14.0, 1.5, "THE BIG SISTER\n\nSailors use the tall pine to find their way, so please do NOT cut it down.\nThe Long Bar goes east from here to the Little Sister. The water is only up to your ankles.")


# ---------------------------------------------------------------- errands

var _pot_nodes: Array[Node3D] = []


func _errands() -> void:
	# three pots on the bottom, each under its yellow cork
	for i in POTS.size():
		var q: Vector2 = POTS[i]
		var h: float = s.height_at(q.x, q.y)
		var n := Node3D.new()
		n.position = Vector3(q.x, h + 0.02, q.y)
		n.set_meta("key", "pot%d" % (i + 1))
		add_child(n)
		var pot := Node3D.new()
		pot.name = "Pot"
		n.add_child(pot)
		WorldProps.part(pot, ShoreVillage.pot_mesh(), ShoreKit.moving(Color(0.52, 0.38, 0.24)), Vector3.ZERO, Vector3.ONE * 1.35, Vector3(0, i * 1.1, 0))
		var cork := Node3D.new()
		cork.name = "Cork"
		n.add_child(cork)
		cork.position.y = s.tide - h
		WorldProps.part(cork, WorldProps.ball(), ShoreKit.moving(Color(1.0, 0.80, 0.16), Color(-1, 0, 0), false), Vector3(0, 0.05, 0), Vector3(0.28, 0.24, 0.28))
		WorldProps.part(cork, MeshKit.column([[0.0, 0.03, 0.03], [0.95, 0.022, 0.022]], 6), ShoreKit.moving(Color(0.5, 0.35, 0.22), Color(-1, 0, 0), false), Vector3(0, 0.2, 0))
		WorldProps.part(cork, MeshKit.tube(PackedVector3Array([Vector3(0, 1.0, 0), Vector3(0.24, 0.94, 0.03), Vector3(0.46, 0.98, -0.02)]), [Vector2(0.02, 0.13), Vector2(0.015, 0.11), Vector2(0.01, 0.02)], 6, Vector3.BACK), WorldProps.cloth(Color(1.0, 0.80, 0.16)))
		WorldProps.part(cork, MeshKit.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.2, (h - s.tide) * 0.5, 0.1), Vector3(0, h - s.tide + 0.5, 0)]), [0.012, 0.012, 0.012], 4), WorldProps.mat("rope"))
		var it := Interactable.new("Pull the slip-knot", 2.2, _take_pot.bind(n))
		it.name = "Take"
		it.position.y = 0.6
		it.set_meta("sunken", true)
		it.enabled = int(GameState.flags.get("sh_pots", 0)) == 1
		n.add_child(it)
		n.visible = int(GameState.flags.get("sh_pots", 0)) == 1
		if flag("pot%d" % (i + 1)):
			n.queue_free()
		else:
			_pot_nodes.append(n)
	# where the bottles go
	var c := Vector3(L.REEDS.x, s.tide, L.REEDS.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = 572
	var heap := Node3D.new()
	heap.name = "Heap"
	add_child(heap)
	for k in 64:
		var a: float = rng.randf() * TAU
		var r: float = 2.6 + sqrt(rng.randf()) * 3.0
		var p := Vector3(c.x + sin(a) * r, 0, c.z + cos(a) * r)
		var g: float = s.height_at(p.x, p.z)
		p.y = maxf(g + 0.06, s.tide - 0.02)
		var tone: Color = [Color(0.40, 0.72, 0.52), Color(0.55, 0.78, 0.82), Color(0.72, 0.52, 0.26)][k % 3]
		WorldProps.part(heap, _bottle_mesh(), _glass(tone), p, Vector3.ONE * 1.25, Vector3(rng.randf_range(1.1, 1.9), rng.randf() * TAU, 0))
	WorldProps.bake(heap)
	var it2 := Interactable.new("Look at the bottles", 3.4, func() -> void:
		var first: bool = not flag("heap")
		if first:
			keep("heap")
		s.say("There are hundreds of bottles here, stuck in the reeds, and there is a letter in every one of them.\n---\nThe nearest one says: \"For Eben, wherever you are.\" You do not open it.\n\nFlick: \"I read a bit of it through the glass. It's about soup. It's a really nice letter.\"" + ("\n---\nYou should tell Hessie at the Dry Bed about this." if int(GameState.flags.get("sh_bottle", 0)) == 1 else "")))
	it2.position = c + Vector3(0, 0.2, 0)
	it2.set_meta("sunken", true)
	add_child(it2)


static var _glasses: Dictionary = {}
static func _glass(c: Color) -> ShaderMaterial:
	if not _glasses.has(c):
		_glasses[c] = Mats.toon(c, {"spec": 1.0, "rim": 0.8, "rim_color": Color.WHITE, "outline": 0.006, "emission": c * 0.18})
	return _glasses[c]


static func _bottle_mesh() -> Mesh:
	return WorldProps.mesh("shore_bottle", func() -> Mesh: return MeshKit.column([[-0.16, 0.06, 0.06], [-0.14, 0.075, 0.075], [0.06, 0.075, 0.075], [0.13, 0.03, 0.03], [0.22, 0.026, 0.026], [0.225, 0.036, 0.036], [0.25, 0.034, 0.034]], 10))


func _take_pot(n: Node3D) -> void:
	var key: String = n.get_meta("key")
	if flag(key):
		return
	keep(key)
	(n.get_node("Take") as Interactable).enabled = false
	_pot_nodes.erase(n)
	Sfx.play("pickup", -6.0, 0.8)
	var pot: Node3D = n.get_node("Pot")
	var up: float = (n.get_node("Cork") as Node3D).position.y
	var tw := create_tween()
	tw.tween_property(pot, "position:y", up - 0.25, 2.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(2.5)
	tw.tween_callback(n.queue_free)
	var k: int = int(flag("pot1")) + int(flag("pot2")) + int(flag("pot3"))
	GameState.toast("Corm's pots: %d of 3%s" % [k, "  - tell him at the net loft" if k == 3 else ""])


func _launch() -> void:
	if bottle != null and is_instance_valid(bottle):
		bottle.queue_free()
	bottle = Node3D.new()
	_bottle_d = 0.0
	add_child(bottle)
	WorldProps.part(bottle, _bottle_mesh(), _glass(Color(0.40, 0.72, 0.52)), Vector3.ZERO, Vector3.ONE * 1.6, Vector3(1.2, 0, 0))
	WorldProps.part(bottle, MeshKit.tube(PackedVector3Array([Vector3(0, 0.16, 0.30), Vector3(0.05, 0.75, 0.32)]), [0.012, 0.010], 5), WorldProps.mat("rope"))
	WorldProps.part(bottle, MeshKit.tube(PackedVector3Array([Vector3(0.05, 0.72, 0.32), Vector3(0.30, 0.66, 0.34), Vector3(0.52, 0.70, 0.30)]), [Vector2(0.02, 0.11), Vector2(0.015, 0.10), Vector2(0.01, 0.02)], 6, Vector3.BACK), WorldProps.cloth(Color(0.95, 0.32, 0.22)))
	bottle.position = Vector3(BOTTLE[0].x, s.tide, BOTTLE[0].y)
	Sfx.play("splash", -14.0, 1.7)


func _along(d: float) -> Array:
	for i in BOTTLE.size() - 1:
		var l: float = BOTTLE[i].distance_to(BOTTLE[i + 1])
		if d <= l:
			return [BOTTLE[i].lerp(BOTTLE[i + 1], d / l), (BOTTLE[i + 1] - BOTTLE[i]).normalized()]
		d -= l
	return [BOTTLE[BOTTLE.size() - 1], Vector2.ZERO]


## The two streams: past the jetty and round to the reeds, and in at the Kettle's slot.
func drift_at(q: Vector2) -> Vector3:
	var best := 5.0
	var way := Vector2.ZERO
	if q.y < -70.0 and q.x < 26.0:
		for i in BOTTLE.size() - 1:
			var c: Vector2 = Geometry2D.get_closest_point_to_segment(q, BOTTLE[i], BOTTLE[i + 1])
			var d: float = q.distance_to(c)
			if d < best:
				best = d
				way = (BOTTLE[i + 1] - BOTTLE[i]).normalized() * 0.9 + (c - q) * 0.12
		if q.distance_to(L.REEDS) < 6.0:
			way = Vector2.ZERO
		return Vector3(way.x, 0, way.y)
	var k: Vector2 = q - L.KETTLE
	if k.length() < 21.0 and k.x < -2.4:
		# everything west of the Kettle draws in to the slot, and the nearer the straighter
		if absf(k.y) < 1.4 and k.x > -13.0:
			return Vector3(1.2, 0, clampf(-k.y * 1.8, -0.8, 0.8))
		var to: Vector2 = Vector2(-12.5, 0.0) - k
		return Vector3(to.x, 0, to.y).normalized() * 1.25 if k.x < -9.0 else Vector3.ZERO
	return Vector3.ZERO


# ---------------------------------------------------------------- the Kettle's hatch

func _kettle() -> void:
	var c := Vector3(L.KETTLE.x, 0, L.KETTLE.y)
	var d := StaticBody3D.new()
	d.position = c + Vector3(7.2, 0.35, 0.3)
	d.set_meta("nobake", true)
	s.add_child(d)
	s.block(d, Vector3(0.3, 2.9, 3.2), Vector3(0, 1.25, 0), ShoreKit.mat("plank"))
	for y: float in [0.6, 1.9]:
		s.part(d, MeshKit.round_box(Vector3(0.42, 0.16, 3.0), 0.03), WorldProps.mat("iron"), Vector3(0, y, 0))
	s.part(d, MeshKit.tube(PackedVector3Array([Vector3(-0.28, 1.3, -1.3), Vector3(-0.28, 1.3, 1.3)]), [0.09, 0.09], 7), ShoreKit.mat("stilt"))
	var open := func() -> void:
		d.position.y = -4.0
	if flag("hatch"):
		open.call()
		return
	var inside: Interactable = look_at_thing(c + Vector3(6.2, 1.4, 0.3), "Lift the bar", Callable(), 1.9)
	var outside: Interactable = look_at_thing(c + Vector3(8.4, 1.4, 0.3), "Try the hatch", Callable(), 1.6)
	outside.action = func() -> void: s.say("The hatch is barred on the inside. You can hear cheeping through the gap.\n---\nFlick: \"One of my friends is in there!\"")
	inside.action = func() -> void:
		keep("hatch")
		inside.enabled = false
		outside.enabled = false
		Sfx.play("stone", -6.0, 1.2)
		create_tween().tween_property(d, "position:y", -4.0, 1.2).set_trans(Tween.TRANS_SINE)
	s.signpost_at(c + Vector3(-17.0, 0.0, 3.2), 0.4, "THE KETTLE\n\nSea water runs in and out through a small hole on the west side. A person cannot get through.\n\nSomeone scratched under that: THINGS THAT FLOAT GO IN.")


# ---------------------------------------------------------------- the frame

## Is `near` in front of `far`, seen from here? (degrees off, or 99)
func _off(q: Vector2, near: Vector2, far: Vector2) -> float:
	if q.distance_to(near) > q.distance_to(far) or q.distance_to(near) < 9.0:
		return 99.0
	return absf(rad_to_deg((near - q).angle_to(far - q)))


func _process(delta: float) -> void:
	_t += delta
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null:
		return
	var p: Vector3 = ember.global_position
	var q := Vector2(p.x, p.z)
	_ferry_boat.position.y = s.wave(-5.2, -107.0)
	_ferry_boat.rotation.z = sin(_t * 1.1) * 0.02
	for n: Node3D in _pot_nodes:
		if n.visible:
			var cork: Node3D = n.get_node("Cork")
			cork.position.y = s.wave(n.position.x, n.position.z) - n.position.y
			cork.rotation = Vector3(sin(_t * 1.3 + n.position.x) * 0.16, 0, cos(_t * 1.1) * 0.16)
	if bottle != null and is_instance_valid(bottle):
		# it waits for whoever is following it, a little
		var gap: float = q.distance_to(Vector2(bottle.position.x, bottle.position.z))
		if _bottle_d < _bottle_len:
			_bottle_d += delta * (2.5 if gap < 24.0 else (0.9 if gap < 45.0 else 0.0))
		var at: Array = _along(_bottle_d)
		var b2: Vector2 = at[0]
		bottle.position = Vector3(b2.x + sin(_t * 0.7) * 0.4, s.wave(b2.x, b2.y), b2.y + cos(_t * 0.6) * 0.4)
		bottle.rotation = Vector3(sin(_t * 1.9) * 0.2, _t * 0.4, cos(_t * 1.6) * 0.2)
	# the sea marks: a small bell in the ear for each line she comes on to
	_slow -= delta
	if _slow <= 0.0:
		_slow = 0.12
		var wet: bool = (ember.mount == s.boat or ember.swimming) and flag("book") and not flag("pin1")
		var on := [wet and _off(q, L.CHURCH, L.CHIMNEY) < 2.6, wet and _off(q, L.PINE, L.LAMP) < 2.0]
		for i in 2:
			if on[i] and not _on_line[i] and not (on[0] and on[1]):
				Sfx.play("ring", -11.0, [1.12, 1.5][i])
				GameState.toast(["The fish is under the smoke", "The pine is in front of the lamp"][i])
		var both: bool = on[0] and on[1]
		if both and not _both:
			Sfx.play("ring", -7.0, 1.12)
			Sfx.play("ring", -7.0, 1.5)
			GameState.toast("Both at once.  Straight down.")
		_both = both
		_on_line = on
	# into the cave
	if flag("open") and not _entering and not ember.frozen and absf(q.x - L.MOUTH.x) < 5.0 and q.y > L.MOUTH.y + 2.0 and q.y < L.MOUTH.y + 14.0 and p.y < 5.0:
		_entering = true
		if ember.mount == s.boat:
			s.boat.eject()
		s.boat.position = Vector3(13.0, s.tide, 74.0)
		get_tree().call_group("main", "goto", "seacave")
	if s.sites.wick.lit and not flag("lamp"):
		keep("lamp")
		s.sites.light_beam(true)
		s.say("The big lamp has been cold for eleven years. Now it is burning again.\n---\nAcross the water, people come out of their houses to look.\n---\nFlick: \"You did that with just one little bolt!\"")
