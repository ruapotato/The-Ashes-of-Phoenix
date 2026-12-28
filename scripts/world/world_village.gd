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
	if Vector2(x + 18.0, z - 17.5).length() < 7.5:
		return false          # the ground Dalla's birds are shooed home over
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
	v.life = WorldLife.new(v, {"butterflies": 20, "fireflies": 44, "clouds": 6, "flocks": [Vector2(7, 15), Vector2(-12, -15), Vector2(30, -5), Vector2(-3, 31)], "water": [[Village.POND, 7.5], [VillageLand.PLUNGE, 7.0], [Vector2(-39, 33), 4.0], [Vector2(2, 36), 4.0]]})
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
			return "Smith Orra: \"I'm closed for the night, Ember. Come back in the morning and I'll help you then.\"" if GameState.is_night() else ""
	# another child for Pip to chase
	var wren := v.villager(-12.0, -3.0, 0.0, {"robe": Color(0.50, 0.70, 0.55), "hair": Color(0.92, 0.78, 0.40), "scale": 0.7}, [
		Villager.by_story([["phoenix_plume", "Wren: \"I saw you fly over the gorge! Nobody believes me, but I really did see it.\""], ["", "Wren: \"Do you want to play phoenix with us? I'm the phoenix. Pip has to be the ash.\""]]),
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
	v.signpost(60.5, 3.4, 1.9, "WEST: Hearthvale.\n\nThe low bridge is broken. The stairs of the old bridge are still standing.")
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
	dalla.lead = func() -> String: return "" if herding.running else AfterWords.once(dalla, "Henkeeper Dalla")
	v.signpost(PEN.x + 8.5, PEN.y - 5.5, 0.8, "DALLA'S PEN\n\nThese phoenixes are not pets. They stay because they like it here.")


func start_herding() -> String:
	if herding.running:
		return "Henkeeper Dalla: \"They run away from you, so walk around behind them and push them toward the pen. Be gentle, and please don't hit them.\""
	if GameState.is_night():
		return "Henkeeper Dalla: \"The birds are asleep, and you should be too. Come back in the morning.\""
	if GameState.quest("herd") == 0:
		GameState.set_quest("herd", 1)
	herding.start()
	if GameState.quest("herd") == 2:
		return "Henkeeper Dalla: \"They got out again! Could you put all four back in the pen for me? I'll give you ten sunstones.\""
	return "Henkeeper Dalla: \"Ember, can you help me? The gate broke, and four of my birds got out. They run away from whoever is closest, so get behind them and chase them back into the pen.\""


func _herd_done(won: bool) -> void:
	if not won:
		GameState.show_message("Henkeeper Dalla: \"Oh, they flew up on the roofs. Don't worry, I'll get them down again. Come back and have another try when you're ready.\"")
		return
	if GameState.quest("herd") != 2:
		GameState.set_quest("herd", 2)
		GameState.show_message("Henkeeper Dalla: \"You got all four! Thank you, Ember. Here, take this. One of the birds left it in her nest last spring. I don't know what it is, but it has never gone cold.\"")
		GameState.add_shard()
	else:
		GameState.add_sunstones(10)
		GameState.show_message("Henkeeper Dalla: \"All four are back, and none of them are hurt. Thank you! Here are your ten sunstones.\"")
	GameState.save_game()


# ---------------------------------------------------------------- errands: the chick, the fish

func maren_lead() -> String:
	match GameState.quest("chick"):
		0:
			if GameState.is_night():
				return ""
			GameState.set_quest("chick", 1)
			return "Maren: \"Ember, have you seen my littlest chick? She climbed into a peddler's basket, and he left before I noticed. Could you look for her?\""
		1:
			if GameState.flag("chick_carried"):
				GameState.flags.erase("chick_carried")
				GameState.set_quest("chick", 2)
				var c := TruePhoenix.new()
				c.chick = true
				c.roam = 2.5
				c.position = maren.position + maren.basis.z * 0.9 + Vector3(0, 0.3, 0)
				v.add_child(c)
				GameState.show_message("Maren: \"There she is! Oh, I was so worried about you!\"\n\nThe chick looks up at you and cheeps quietly.")
				GameState.show_message("Maren: \"She's saying thank you, and so am I. Please take this. It was in her feathers on the day she hatched. I don't know what it is, but I think you should have it.\"")
				GameState.add_shard()
				GameState.save_game()
				return " "
			return "Maren: \"Have you found my littlest chick, dear? She cheeps all the time, so listen for her.\""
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
			return "Old Tolle: \"You got across the gorge, didn't you? Then would you do something for me? Take my rod to the old dock on the north shore of Mirrormere, and catch me one real fish.\"\n\nOld Tolle: \"Cast it out, and wait until the float goes under. Then pull.\"\n\nYou borrowed TOLLE'S ROD."
		1:
			if n > 0:
				GameState.flags["fish"] = n - 1
				GameState.set_quest("fish", 2)
				GameState.show_message("Old Tolle holds the silverfin up to the light. He looks at it for a long time.\n\n\"It's beautiful. I almost caught one just like it forty years ago. Thank you, Ember. You can keep the rod. I'm happy with my little pond.\"")
				GameState.show_message("Old Tolle: \"Here, this is for you. The ferryman gave it to me on his last day. He told me to keep it for a red-haired girl who would ask about fishing. I didn't understand him then, but I think he meant you.\"")
				GameState.add_shard()
				GameState.save_game()
				return " "
			return "Old Tolle: \"The dock is on the north shore of Mirrormere, by the old watchtower. Remember to wait until the float goes under before you pull.\""
	return ""


# ---------------------------------------------------------------- things nobody mentions

func _story() -> void:
	# Granny Iseult by her bench at the pond (standing in front of it, not in it)
	WorldProps.bench(v, 29.0, 20.0, -2.2)
	granny = v.villager(29.0 + sin(-2.2) * 0.85, 20.0 + cos(-2.2) * 0.85, -2.2, {"robe": Color(0.45, 0.42, 0.52), "hair": Color(0.90, 0.90, 0.88), "hat": "hood", "scale": 0.92}, [
		Villager.by_story([
			["night", "Granny Iseult: \"I don't sleep much, so I sit here and look at the Roost. Some nights a tall man stands under the tree. He never moves. I don't go near him, and you shouldn't either.\""],
			["ashform", "Granny Iseult: \"You've been through a fire, haven't you? You always look the same when you come back. Oh, don't listen to me, dear. I must be thinking of someone else.\""],
			["", "Granny Iseult: \"Come and sit with me, Ember. You haven't changed at all since I was a little girl. You had the same red hair, and I thought you were so grown-up.\"\n\nShe stops knitting and looks confused.\n\n\"I'm sorry, dear. What was I saying? I think I was talking about the kettle.\""]]),
	])
	granny.trader = "iseult"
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
	WorldProps.plaque(slate, Vector3(0, 0.5, 0.5), "Look at the drawing", "There is a new drawing on the slate. It shows the Roost again, with lots of orange birds.\n\nThe grey man is still there, but now he is small, and he has a smile. A girl with red hair is holding his hand." if GameState.flag("game_done") else "This is a chalk drawing of the Roost, on a piece of slate. There are lots of orange birds in the sky.\n\nNext to the tree is a grey man, as tall as the first branch. He has a hat and buttons, but no face.\n\nUnderneath, it says: THE QUIET MAN.\n---\nFlick: \"That's a bit creepy. Pip probably made him up. Can we go now?\"", 2.0)
	if pip:
		pip.lines = [Villager.by_story([["night", "Pip: \"Please don't tell Mum I'm outside. I'm supposed to be in bed.\""], ["emberblade", "Pip: \"That's the quiet man. He stands by the Roost at night, when everyone is asleep. Mum says it was a dream, but I really saw him. He doesn't have a face.\""], ["", pip.lines[0]]])]
	# the Roost's roots, after dark
	var roots := Interactable.new("Listen at the roots", 2.2, func() -> void:
		if GameState.is_night():
			GameState.show_message("You put your ear against the bark. Far below, under the roots, you can hear something breathing. It is very slow.")
			GameState.show_message("Flick: \"It's probably a badger. A really, really big one. Can we go and stand somewhere else, please?\"")
		else:
			GameState.show_message("The bark is warm. You can hear the phoenixes moving around up in the branches."))
	if GameState.flag("game_done"):
		roots.action = func() -> void:
			GameState.show_message("You put your ear against the bark. Nobody is breathing down there anymore. It is quiet, and warm.")
			GameState.show_message("Flick: \"It's a nice kind of quiet, isn't it?\"")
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
	# and in twos and threes beside every path, from her own door on: never on a doorstep, nor in the middle of anything
	var kept := func(x: float, z: float) -> bool:
		return VillageBuild.clear_of_built(x, z) and not Village.HUTS.any(func(h: Array) -> bool:
			return Vector2(x - float(h[0]) - sin(float(h[2])) * 4.2, z - float(h[1]) - cos(float(h[2])) * 4.2).length() < 2.2)
	for c2: Vector2 in [Vector2(-4.6, 13.2), Vector2(-11.0, 4.4), Vector2(3.6, 13.8), Vector2(-9.6, -4.0), Vector2(9.0, -6.6)]:
		spots.append_array(WorldTufts.cluster(v, rng, c2, 5, kept))
	spots.append_array(WorldTufts.beside_paths(v, 78, 26, 58.0, 5.0, kept))
	tufts = WorldTufts.new(v, spots)
	v.add_child(tufts)
	for k in 2:
		var b := TruePhoenix.new()
		b.position = WorldProps.gnd(v, 13.0 + k * 2.0, 16.0 - k) + Vector3(0, 0.2, 0)
		v.add_child(b)
