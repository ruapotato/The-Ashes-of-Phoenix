class_name WorldVillage
extends Node3D
## Hearthvale's daily life: who goes where and when, the children, Dalla's pen and her loose birds, the errands
## Maren and Old Tolle hand out, the way back over the gorge, and the small strange things nobody mentions.
## Village adds one of these as a child named "WorldVillage".

const PEN := Vector2(-27, 25)
const PEN_R := 3.6
const SPAN_Z := 7.0            # the old high span stands south of the low bridge
const SPAN_X0 := 68.0          # foot of its stair
const SPAN_X1 := 55.4          # the lip she jumps from

var v: Village
var herding: WorldHerding
var dalla: Villager
var maren: Villager
var tolle: Villager
var pip: Villager
var orra: Villager
var granny: Villager
var kids: Array[Villager] = []
var span_top := Vector3.ZERO
var tufts: WorldTufts
var lines: Array = []          # the washing on each line: [[WorldWash, ...], ...]


## False where scattered trees and rocks should keep off something built here.
static func clear(x: float, z: float) -> bool:
	if Vector2(x - PEN.x, z - PEN.y).length() < PEN_R + 7.0:
		return false
	if x > 52.0 and absf(z - SPAN_Z) < 4.5:
		return false
	if Vector2(x - 27.0, z + 10.0).length() < 7.0 or Vector2(x - 29.0, z - 20.0).length() < 3.0:
		return false
	return true


func _init(village: Village) -> void:
	v = village
	name = "WorldVillage"
	_find_people()
	_routines()
	_high_span()
	_pen()
	_story()
	_dressing()
	WorldProps.cull_small_things(v)
	var split: int = v.get_meta("world_from", 0)
	WorldProps.merge_static(v, v._crowns, split)
	WorldProps.merge_static(v, v._crowns, 0, split).set_meta("base", true)
	v.places = [[Village.ROOST, 9.0, "roost"], [Village.SHRINE, 8.0, "hill_shrine"], [Vector2(42, 0), 6.0, "gorge"], [Vector2(60, 3), 7.0, "gorge"]]
	v.surface_zones.append([Vector2(41.0, 0.0), 5.5, "wood"])
	v.surface_zones.append([Vector2(55.0, 0.0), 2.6, "wood"])
	v.surface_zones.append([Village.SHRINE, 3.4, "stone"])
	v.life = WorldLife.new(v, {"butterflies": 20, "fireflies": 44, "clouds": 6, "flocks": [Vector2(7, 15), Vector2(-12, -15), Vector2(30, -5), Vector2(-3, 31)], "water": [[Village.POND, 7.5]]})
	v.add_child(v.life)


func _who(x: float, z: float) -> Villager:
	for c in v.get_children():
		if c is Villager and Vector2((c as Villager).position.x - x, (c as Villager).position.z - z).length() < 0.6:
			return c
	return null


func _find_people() -> void:
	maren = _who(15.5, 10.5)
	tolle = _who(24.0, 6.0)
	pip = _who(-16.0, -1.0)
	orra = _who(8.0, -8.0)


func _door(i: int) -> Vector2:
	var h: Array = Village.HUTS[i]
	return Vector2(float(h[0]) + sin(float(h[2])) * 3.9 * float(h[3]), float(h[1]) + cos(float(h[2])) * 3.9 * float(h[3]))


func _routines() -> void:
	if maren:
		maren.routine = [[0.0, _door(1)], [6.5, Vector2(15.5, 10.5)], [10.5, Vector2(-0.6, 6.9)], [13.0, Vector2(14.3, 12.2)], [16.0, Vector2(5.5, 3.0)], [19.0, _door(1)]]
		maren.indoors_at_night = true
		maren.lead = maren_lead
	if tolle:
		tolle.routine = [[0.0, _door(5)], [6.0, Vector2(24.0, 6.0)], [12.0, Vector2(27.2, 10.2)], [19.3, _door(5)]]
		tolle.indoors_at_night = true
		tolle.lead = tolle_lead
	if pip:
		pip.routine = [[0.0, _door(2)], [7.5, VillageBuild.PLAY + Vector2(-0.5, -0.5)], [18.8, _door(2)]]
		pip.wander_radius = 3.0
		pip.indoors_at_night = true
	var ysolde: Villager = _who(-10.0, 22.0)
	if ysolde:
		ysolde.routine = [[0.0, _door(4)], [7.0, Vector2(-10.0, 22.0)], [9.5, Vector2(2.5, 7.5)], [13.0, Vector2(-10.0, 22.0)], [16.5, Vector2(3.5, -1.5)], [19.2, _door(4)]]
		ysolde.indoors_at_night = true
	if orra:
		orra.lead = func() -> String:
			return "Smith Orra: \"Forge is banked and I'm off my feet. Come back with the sun.\"" if GameState.is_night() else ""
	# another child for Pip to chase
	var wren := v.villager(-12.0, -3.0, 0.0, {"robe": Color(0.50, 0.70, 0.55), "hair": Color(0.92, 0.78, 0.40), "scale": 0.7}, [
		"Wren: \"You be the phoenix, Pip's the ash. No - I'M the phoenix. I'm ALWAYS the phoenix.\"",
		Villager.by_story([["phoenix_plume", "Wren: \"I saw you jump the gorge. Everyone says I didn't. I DID.\""], ["", "Wren: \"The big birds let me pat them. Only me. Pip says that's a lie but he's got a peck on his knee, so.\""]]),
	])
	wren.routine = [[0.0, _door(2) + Vector2(0.9, 0.6)], [7.6, VillageBuild.PLAY + Vector2(0.5, 0.5)], [18.6, _door(2) + Vector2(0.9, 0.6)]]      # she and Pip share a house
	wren.wander_radius = 3.4
	wren.indoors_at_night = true
	kids = [wren]
	if pip:
		kids.append(pip)


# ---------------------------------------------------------------- the way back over the gorge

## East of the gorge the stair of the OLD bridge still stands - a higher span that fell long before the low
## one did. From its lip the home side is one glide away.
func _high_span() -> void:
	var stone := WorldProps.mat("old_stone")
	var west_y: float = v.height_at(43.0, SPAN_Z)
	var foot_y: float = v.height_at(SPAN_X0, SPAN_Z)
	var top_y: float = west_y + 4.4
	span_top = Vector3(SPAN_X1 + 1.2, top_y, SPAN_Z)
	var body := WorldProps.body(v, Vector3.ZERO)
	# the stair: one long sloping slab to walk on, dressed with treads
	var a := Vector3(SPAN_X0, foot_y - 0.25, SPAN_Z)
	var b := Vector3(SPAN_X1 + 3.0, top_y - 0.2, SPAN_Z)
	var len: float = a.distance_to(b)
	var pitch: float = atan2(b.y - a.y, a.x - b.x)
	# one continuous walking surface: up the stair and across the landing, with no lip between them
	var tv := PackedVector3Array()
	var tu := PackedVector2Array()
	var ti := PackedInt32Array()
	for q: Vector3 in [Vector3(SPAN_X0 + 0.6, foot_y - 0.3, 0), Vector3(SPAN_X0, foot_y - 0.03, 0), Vector3(SPAN_X1 + 3.0, top_y, 0), Vector3(SPAN_X1 - 0.2, top_y, 0)]:
		for sz: float in [-1.5, 1.5]:
			tv.append(Vector3(q.x, q.y, SPAN_Z + sz))
			tu.append(Vector2(sz, q.x))
	for k in 3:
		ti.append_array(PackedInt32Array([k * 2, k * 2 + 1, k * 2 + 2, k * 2 + 1, k * 2 + 3, k * 2 + 2]))
	var walk := CollisionShape3D.new()
	walk.shape = MeshKit.build(tv, tu, ti).create_trimesh_shape()
	(walk.shape as ConcavePolygonShape3D).backface_collision = true
	body.add_child(walk)
	var steps: int = 14
	for k in steps:
		var u: float = (k + 0.5) / steps
		var p: Vector3 = a.lerp(b, u)
		WorldProps.box(body, Vector3(len / steps + 0.12, 0.5 + u * 0.2, 3.0 - (k % 3) * 0.12), p + Vector3(0, -0.16, 0), stone, Vector3(0, 0, -pitch * 0.35), false, 0.08)
	# the landing and the piers that hold it up
	WorldProps.box(body, Vector3(3.4, 0.5, 3.2), Vector3(SPAN_X1 + 1.5, top_y - 0.29, SPAN_Z), stone, Vector3.ZERO, false, 0.08)
	for px: float in [SPAN_X1 + 0.6, SPAN_X1 + 4.6, SPAN_X1 + 8.4]:
		var g: float = v.height_at(px, SPAN_Z)
		var top: float = lerpf(top_y, foot_y, clampf((px + 0.8 - SPAN_X1 - 3.0) / (SPAN_X0 - SPAN_X1 - 3.0), 0.0, 1.0)) - 0.7
		if top - g > 0.6:
			WorldProps.box(body, Vector3(1.5, top - g + 1.2, 2.6), Vector3(px, (top + g) * 0.5 - 0.6, SPAN_Z), stone, Vector3.ZERO, false, 0.1)
	# a stub of the old arch reaching out over the drop, and its twin on the home side
	WorldProps.box(body, Vector3(1.6, 0.45, 2.4), Vector3(SPAN_X1 - 0.7, top_y - 0.5, SPAN_Z), stone, Vector3(0, 0, 0.12), false, 0.1)
	var pier := WorldProps.body(v, Vector3(42.2, west_y - 0.5, SPAN_Z + 3.4))
	WorldProps.box(pier, Vector3(1.6, 3.6, 2.2), Vector3(0, 1.8, 0), stone, Vector3(0, 0, -0.06), true, 0.1)
	WorldProps.box(pier, Vector3(1.4, 0.5, 1.0), Vector3(1.4, 0.4, -0.9), stone, Vector3(0.2, 0.5, 0.3), false, 0.1)
	WorldProps.pennant(v, SPAN_X1 + 2.6, SPAN_Z + 1.25, Color(0.85, 0.25, 0.15), 3.2, top_y)
	v.signpost(60.5, 3.4, 1.9, "WEST: Hearthvale.\n\nThe low bridge is out. The stair of the OLD bridge still stands, just south of here.\nFrom the top, the home side is one good glide. (Jump first. THEN wings.)")
	v.signpost(64.0, -3.6, -1.6, "EAST: Sunreach Field.\nThe Sunstone Circle, Sunreach, Mirrormere, the Pyre Pass.")
	v.lantern(58.5, -3.2)
	v.lantern(63.8, SPAN_Z + 2.6)


# ---------------------------------------------------------------- Dalla's pen

func _pen() -> void:
	var gate_dir: Vector2 = (Vector2(-18, 17) - PEN).normalized()
	var ga: float = atan2(gate_dir.x, gate_dir.y)
	var pts: Array = []
	for k in 13:
		var a: float = ga + 0.42 + (TAU - 0.84) * k / 12.0
		pts.append(PEN + Vector2(sin(a), cos(a)) * (PEN_R + 0.5))
	WorldProps.fence(v, pts, true, [0.3, 0.6, 0.9])
	# a little coop inside
	var coop := WorldProps.body(v, WorldProps.gnd(v, PEN.x - gate_dir.x * 2.2, PEN.y - gate_dir.y * 2.2), ga)
	WorldProps.box(coop, Vector3(1.6, 0.9, 1.2), Vector3(0, 0.6, 0), WorldProps.mat("pale_wood"))
	WorldProps.part(coop, WorldProps.roof_mesh(2.0, 0.85, 0.6), WorldProps.mat("thatch"), Vector3(0, 1.05, 0))
	WorldProps.box(coop, Vector3(0.5, 0.5, 0.05), Vector3(0, 0.45, 0.61), Mats.toon(Color(0.08, 0.05, 0.04), {"outline": 0.0}), Vector3.ZERO, false)
	WorldProps.haystack(v, PEN.x + 6.5, PEN.y + 2.0, 0.8)
	var spawn: Array = [Vector2(-19, 15.5), Vector2(-15.5, 20.5), Vector2(-21.5, 12.0), Vector2(-13.5, 15.5)]
	herding = WorldHerding.new(v, PEN, PEN_R, spawn)
	v.add_child(herding)
	herding.finished.connect(_herd_done)
	var at: Vector2 = PEN + gate_dir.orthogonal() * 4.6 + gate_dir * 3.0
	dalla = v.villager(at.x, at.y, ga, {"robe": Color(0.66, 0.36, 0.22), "hair": Color(0.40, 0.24, 0.14), "apron": true, "hat": "straw"}, [start_herding])
	dalla.routine = [[0.0, _door(4) + Vector2(1.5, 0.5)], [6.2, at], [19.6, _door(4) + Vector2(1.5, 0.5)]]
	dalla.indoors_at_night = true
	v.signpost(PEN.x + 8.5, PEN.y - 5.5, 0.8, "DALLA'S PEN\n\nTrue phoenixes are not kept. They are INVITED.\n(The invitation is grain.)")


func start_herding() -> String:
	if herding.running:
		return "Henkeeper Dalla: \"Walk ROUND behind them and they'll go where you're not. Gently! And for the love of ash, don't hit one.\""
	if GameState.is_night():
		return "Henkeeper Dalla: \"They're roosting. So should you be.\""
	if GameState.quest("herd") == 0:
		GameState.set_quest("herd", 1)
	herding.start()
	if GameState.quest("herd") == 2:
		return "Henkeeper Dalla: \"They're out AGAIN. Same as before - all four in the pen. Ten sunstones if you manage it.\""
	return "Henkeeper Dalla: \"Ember! The gate latch went and four of them are loose. They won't come to me - I smell of the coop. Shoo them back into the pen? They run from whoever's nearest, so get BEHIND them.\""


func _herd_done(won: bool) -> void:
	if not won:
		GameState.show_message("Henkeeper Dalla: \"Too slow - they've gone up on the roofs. I'll coax them down. Come and try again when you've your breath back.\"")
		return
	if GameState.quest("herd") != 2:
		GameState.set_quest("herd", 2)
		GameState.show_message("Henkeeper Dalla: \"All four! You've a way with them. One of them laid this last spring - it isn't an egg, and it isn't a stone, and it's never gone cold. It's yours.\"")
		GameState.add_shard()
	else:
		GameState.add_sunstones(10)
		GameState.show_message("Henkeeper Dalla: \"All four, and not a feather out of place. Ten sunstones, as promised.\"")
	GameState.save_game()


# ---------------------------------------------------------------- errands: the chick, the fish

func maren_lead() -> String:
	match GameState.quest("chick"):
		0:
			if GameState.is_night():
				return ""
			GameState.set_quest("chick", 1)
			return "Maren: \"Ember - have you seen my littlest chick? She climbed into a peddler's basket and he was over the east road before I'd counted heads. They always make for Nestwood, the little ones. South-east, past the lake, where the big trees start.\""
		1:
			if GameState.flag("chick_carried"):
				GameState.flags.erase("chick_carried")
				GameState.set_quest("chick", 2)
				var c := TruePhoenix.new()
				c.chick = true
				c.roam = 2.5
				c.position = maren.position + maren.basis.z * 0.9 + Vector3(0, 0.3, 0)
				v.add_child(c)
				GameState.show_message("Maren: \"There she is! Oh, you bad, brave little thing. Nestwood! At your age!\"\n\nThe chick opens one eye, looks at Ember, and makes a sound like a very small kettle.")
				GameState.show_message("Maren: \"She says thank you. Well - she says something. Here: this was in her down when she hatched. I never knew what to make of it. You will.\"")
				GameState.add_shard()
				GameState.save_game()
				return " "
			return "Maren: \"Nestwood, dear - south-east across the field, where the ground climbs up to the big trees. She'll be cheeping. She's always cheeping.\""
	return ""


func tolle_lead() -> String:
	var n: int = int(GameState.flags.get("fish", 0))
	match GameState.quest("fish"):
		0:
			if not GameState.has_item("phoenix_plume") or GameState.is_night():
				return ""
			GameState.set_quest("fish", 1)
			GameState.flags["has_rod"] = true
			GameState.changed.emit()
			return "Old Tolle: \"You've been over the gorge. Don't deny it, you've got field-dust on you. ...Take my rod. There's a dock on Mirrormere's north shore, by the old watchtower. Cast, wait for the float to go under, THEN pull. Bring me one real fish. Just one.\"\n\nYou borrowed TOLLE'S ROD."
		1:
			if n > 0:
				GameState.flags["fish"] = n - 1
				GameState.set_quest("fish", 2)
				GameState.show_message("Old Tolle holds the silverfin up to the light for a long time.\n\n\"That's her. That's the one that got away, forty years back - or her granddaughter. Same look in the eye.\" He blows his nose. \"Keep the rod. I've a puddle to get back to.\"")
				GameState.show_message("Old Tolle: \"The ferryman gave me this, the day he stopped coming. Said to hand it to the red-haired girl when she asked for a fishing rod. I thought he'd gone soft. ...Here.\"")
				GameState.add_shard()
				GameState.save_game()
				return " "
			return "Old Tolle: \"The dock on Mirrormere. Float goes under, THEN you pull. Not before. Everyone pulls before.\""
	return ""


# ---------------------------------------------------------------- things nobody mentions

func _story() -> void:
	# Granny Iseult by her bench at the pond (standing in front of it, not in it)
	WorldProps.bench(v, 29.0, 20.0, -2.2)
	granny = v.villager(29.0 + sin(-2.2) * 0.85, 20.0 + cos(-2.2) * 0.85, -2.2, {"robe": Color(0.45, 0.42, 0.52), "hair": Color(0.90, 0.90, 0.88), "hat": "hood", "scale": 0.92}, [
		"Granny Iseult: \"Ember, dear. Sit. ...You know, you haven't changed a bit since I was a girl. Same hair. Same scowl when the wind's in the east. I used to think you were SO grown-up, and now look, I've gone and passed y-\"\n\nShe stops. Her knitting has stopped too.\n\n\"...What was I saying? The kettle. I was saying something about the kettle.\"",
		"Granny Iseult: \"I said nothing of the sort. Old women say all kinds of things. It's the pond; it makes one sleepy.\"",
		Villager.by_story([
			["night", "Granny Iseult: \"I don't sleep much now. I sit and watch the Roost. Something stands under it some nights. I don't wave. One doesn't like to encourage it.\""],
			["ashform", "Granny Iseult: \"You've been burned and come back. I can always tell - you get that look, like a room after the fire's been lit. ...Kettle. I meant the kettle.\""],
			["", "Granny Iseult: \"Go and play, dear. You've all the time in the world. More than most.\""]]),
	])
	# Pip's slate
	var slate := WorldProps.body(v, WorldProps.gnd(v, -17.6, -2.4), 1.9)
	WorldProps.box(slate, Vector3(0.9, 0.7, 0.05), Vector3(0, 0.42, 0), Mats.toon(Color(0.20, 0.22, 0.26), {"outline": 0.012}), Vector3(-0.3, 0, 0), false, 0.0)
	WorldProps.box(slate, Vector3(0.05, 0.75, 0.05), Vector3(0, 0.38, -0.2), WorldProps.mat("wood"), Vector3(0.3, 0, 0), false)
	var chalk := Mats.toon(Color(0.9, 0.9, 0.86), {"outline": 0.0})
	WorldProps.box(slate, Vector3(0.05, 0.3, 0.012), Vector3(-0.2, 0.42, 0.045), Mats.toon(Color(0.85, 0.45, 0.25), {"outline": 0.0}), Vector3(-0.3, 0, 0), false, 0.0)
	WorldProps.part(slate, WorldProps.ball(), Mats.toon(Color(0.9, 0.4, 0.2), {"outline": 0.0}), Vector3(-0.2, 0.6, 0.0), Vector3(0.12, 0.09, 0.01), Vector3(-0.3, 0, 0))
	WorldProps.box(slate, Vector3(0.07, 0.36, 0.012), Vector3(0.14, 0.42, 0.045), Mats.toon(Color(0.55, 0.55, 0.58), {"outline": 0.0}), Vector3(-0.3, 0, 0), false, 0.0)
	WorldProps.part(slate, WorldProps.ball(), Mats.toon(Color(0.55, 0.55, 0.58), {"outline": 0.0}), Vector3(0.14, 0.66, -0.03), Vector3(0.05, 0.05, 0.01), Vector3(-0.3, 0, 0))
	for k in 3:
		WorldProps.part(slate, WorldProps.ball(), chalk, Vector3(-0.32 + k * 0.1, 0.7 + (k % 2) * 0.04, -0.04), Vector3(0.02, 0.012, 0.005))
	WorldProps.plaque(slate, Vector3(0, 0.5, 0.5), "Look at the drawing", "A child's chalk drawing on a roofing slate. The Roost, with orange scribble for leaves and birds like ticks in the sky.\n\nBeside the trunk, as tall as the first branch, a grey man. He has been given a hat, and buttons, and no face at all.\n\nUnderneath, in careful letters: THE QUIET MAN.\n---\nFlick: \"...Kids draw all sorts. I once drew a worm with legs. Come on.\"", 2.0)
	if pip:
		pip.lines.append(Villager.by_story([["night", "Pip: \"I'm not allowed out. I'm not out. You can't see me.\""], ["", "Pip: \"That's the quiet man. He stands by the Roost when everyone's asleep and he doesn't do anything. Mum says I dreamt him. I didn't draw his face because he hasn't got one.\""]]))
	# the Roost's roots, after dark
	var roots := Interactable.new("Listen at the roots", 2.2, func() -> void:
		if GameState.is_night():
			GameState.show_message("With an ear against the bark, under the creak of the branches: something slow. In... and out. Like a tide in a cave, a long way down.")
			GameState.show_message("Flick: \"...Badgers. Big ones. Big, slow, enormous badgers. Let's go and stand somewhere else.\"")
		else:
			GameState.show_message("Warm bark, and the fuss of true phoenixes settling somewhere up in the crown. The roots go down a long way. Everyone says so."))
	roots.position = WorldProps.gnd(v, Village.ROOST.x - 1.2, Village.ROOST.y - 3.6) + Vector3(0, 1.0, 0)
	v.add_child(roots)


func _dressing() -> void:
	# washing lines: she walks under them (WorldWash); neither crosses anybody's daily walk
	lines = [WorldProps.laundry(v, Vector2(-2.2, 25.5), Vector2(3.8, 27.0)), WorldProps.laundry(v, Vector2(18.5, 0.5), Vector2(21.5, -5.5))]
	WorldProps.cart(v, 12.6, -3.2, 0.9)
	WorldProps.haystack(v, -24.0, 1.5, 1.0)
	WorldProps.haystack(v, -26.5, -1.0, 0.8)
	WorldProps.crates(v, 23.2, -14.6, 3)
	WorldProps.crates(v, -1.2, 19.8, 2)
	WorldProps.bench(v, 5.2, 10.6, 3.6)
	WorldProps.bench(v, -6.4, -0.2, 1.3)
	# a kitchen garden with a scarecrow
	var gc := Vector2(27, -10)
	WorldProps.fence(v, [gc + Vector2(-4, -3), gc + Vector2(4, -3.4), gc + Vector2(4.4, 3), gc + Vector2(-1.5, 3.3)])
	WorldProps.scarecrow(v, gc.x + 1.0, gc.y - 0.5, 2.4)
	for k in 12:
		var q: Vector2 = gc + Vector2(-3.0 + (k % 4) * 2.0, -2.0 + (k / 4) * 1.8)
		WorldProps.part(v, v._bush_meshes[k % 3], v._bush_mats[k % 2], WorldProps.gnd(v, q.x, q.y) + Vector3(0, 0.12, 0), Vector3(0.32, 0.24, 0.32))
	# woodpile by the smithy
	for k in 7:
		WorldProps.part(v, WorldProps.mesh("log", func() -> Mesh: return MeshKit.column([[-0.6, 0.13, 0.13], [0.6, 0.12, 0.12]], 7)), WorldProps.mat("wood"), WorldProps.gnd(v, 22.0, -12.2) + Vector3(0, 0.14 + (k / 3) * 0.24, (k % 3) * 0.27 - 0.27 + (k / 3) * 0.13), Vector3.ONE, Vector3(0, 0, PI / 2.0))
	for p: Vector2 in [Vector2(-10.6, 6.4), Vector2(-11.3, 7.2), Vector2(16.6, 9.6), Vector2(-21.6, -8.0), Vector2(7.6, 28.4), Vector2(-4.4, 29.0), Vector2(20.0, -16.6)]:
		var pot := Pot.new()
		pot.position = WorldProps.gnd(v, p.x, p.y)
		v.add_child(pot)
	var spots: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for c: Vector2 in [Vector2(-22, -12), Vector2(10, 16), Vector2(30, 8), Vector2(-14, 30), Vector2(-34, 0), Vector2(24, -22), Vector2(60, -7)]:
		for k in 6:
			var q2: Vector2 = c + Vector2(rng.randf_range(-3.5, 3.5), rng.randf_range(-3.5, 3.5))
			if v.growable(q2.x, q2.y) and v.path_at(q2.x, q2.y) < 0.2:
				spots.append(q2)
	tufts = WorldTufts.new(v, spots)
	v.add_child(tufts)
	for k in 2:
		var b := TruePhoenix.new()
		b.position = WorldProps.gnd(v, 13.0 + k * 2.0, 16.0 - k) + Vector3(0, 0.2, 0)
		v.add_child(b)
