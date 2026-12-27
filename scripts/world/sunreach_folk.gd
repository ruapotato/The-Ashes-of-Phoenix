class_name SunreachFolk
extends Node3D
## Who lives in Sunreach's outer quarters, and their two errands.
##   Five Letters    Postwoman Petra's; the addresses have washed off all but one line each. Old Abel wrote them: he is ninety
##                   today, and in the evening everyone sits down with him at the long table on the quay.
##   The Red Cloth   Sella the dyer's; the cloth was carried off wet. Red drops lead from the Wash through the Yards and up the
##                   Steps, to the top of the pigeon tower, where Wim has gone up wearing it and cannot get down.
## Flags: q_letters, sr_l_<who>, sr_l_said, post_badge, sr_party; q_redcloth, sr_wim (found), sr_run (Nettie's bet won).

const L := preload("res://scripts/world/sunreach_land.gd")
const PARTY := Vector2(17.2, 23.0)          # hours the long table is full
const LETTERS: Array[String] = ["isolde", "lorcan", "greta", "rolf", "magda"]
const ADDRESSES := "You take the FIVE LETTERS. The rain has washed off the names, but you can still read one line on each:\n\n\"To the lady who sleeps all day.\"\n\"To the man whose garden is on a roof.\"\n\"To the loudest woman in Sunreach.\""
const ADDRESSES2 := "\"To the man who makes things to hold water.\"\n\"To the woman with the cleanest hands in the city.\""
## The drops: from the drying frame over the bridge, round through the Yards, up three flights to the pigeon tower.
const TRAIL: Array = [[103.6, 88.6], [98.0, 88.0], [90.0, 88.2], [89.0, 85.5], [89.0, 74.0], [84.0, 69.6], [74.0, 68.6], [66.0, 67.4], [57.0, 60.6], [48.0, 61.4], [36.0, 60.8], [22.0, 60.4], [8.0, 62.0], [352.0, 60.6], [338.0, 61.4], [324.0, 61.6], [312.0, 61.0], [300.0, 60.6], [290.0, 60.4], [285.6, 62.8]]
const TRAIL_UP: Array = [[275.0, 69.0], [274.2, 72.0], [275.4, 74.6], [283.4, 81.0], [291.4, 85.0], [292.4, 87.0], [299.6, 93.6], [301.6, 96.4]]

var city: SunreachCity
var who: Dictionary = {}                # id -> Villager
var guests: Array[Villager] = []
var _trail: Node3D
var _party := -1
var _cake: Node3D
var _look_t := 0.0


func _init(p_city: SunreachCity) -> void:
	name = "Folk"
	city = p_city
	_wash_people()
	_yard_people()
	_steps_people()
	_table()
	_drops()


## Somebody at a bearing. They are children of the city, which knows how high the ground is.
func _one(id: String, a: float, r: float, look: Dictionary, lines: Array, routine: Array = [], lead: Callable = Callable()) -> Villager:
	var v := Villager.new(look, lines)
	v.name = id.capitalize()
	v.position = city.ground(a, r)
	v.rotation.y = SunreachBuild.inward(L.polar(a, r))
	v.lead = lead
	for e: Array in routine:
		v.routine.append([e[0], L.polar(e[1], e[2])])
	city.add_child(v)
	who[id] = v
	return v


# ---------------------------------------------------------------- letters

static func letters_left() -> int:
	return LETTERS.filter(func(id: String) -> bool: return not GameState.flag("sr_l_" + id)).size()


## Hands `id` their letter if she has it. Returns what they say, or "".
static func deliver(id: String, text: String) -> String:
	if GameState.quest("letters") != 1 or GameState.flag("sr_l_" + id):
		return ""
	GameState.flags["sr_l_" + id] = true
	Sfx.play("coin", -10.0, 0.9)
	var n: int = letters_left()
	GameState.toast("Letters left: %d" % n if n > 0 else "All five delivered. Tell Petra.")
	GameState.save_game()
	return text


## Someone who has no letter coming, but knows who does. Says it once a visit while she still has that one.
func _pointer(id: String, about: String, text: String) -> Callable:
	return func() -> String:
		if GameState.quest("letters") == 1 and not GameState.flag("sr_l_" + about) and not has_meta("said_" + id):
			set_meta("said_" + id, true)
			return text
		return ""


func _petra() -> String:
	match GameState.quest("letters"):
		0:
			GameState.show_message("Postwoman Petra: \"Are you any good at climbing stairs? I twisted my ankle this morning, and I still have five letters to deliver.\"")
			GameState.show_message("Postwoman Petra: \"The rain got into my bag, too, so the names have washed off. Could you work out who they are for? If you're not sure, just ask people. Everybody here knows everybody.\"")
			GameState.show_message(ADDRESSES)
			GameState.show_message(ADDRESSES2)
			GameState.set_quest("letters", 1)
			GameState.save_game()
			return " "
		1:
			if letters_left() > 0:
				GameState.show_message("Postwoman Petra: \"How is it going? You still have %d to deliver. Here, let me read them to you again.\"" % letters_left())
				var left := {"isolde": "To the lady who sleeps all day.", "lorcan": "To the man whose garden is on a roof.", "greta": "To the loudest woman in Sunreach.", "rolf": "To the man who makes things to hold water.", "magda": "To the woman with the cleanest hands in the city."}
				for id in LETTERS:
					if not GameState.flag("sr_l_" + id):
						GameState.show_message("Postwoman Petra: \"This one says: '%s'\"" % left[id])
				return " "
			GameState.set_quest("letters", 2)
			GameState.flags["post_badge"] = true
			GameState.add_sunstones(40)
			GameState.save_game()
			GameState.show_message("Postwoman Petra: \"You found all five of them? That's wonderful! Here are FORTY SUNSTONES, and you've earned this too.\"")
			GameState.show_message("You got the POST BADGE! It is a small brass horn on a pin. The gates of Sunreach will now open for you at night as well.")
			GameState.show_message("Postwoman Petra: \"Old Abel wrote those letters. He's ninety years old today, and he has invited everyone to supper. It's this evening, at the long table by the canal. You should go.\"")
			return " "
	return ""


# ---------------------------------------------------------------- the red cloth

func _sella() -> String:
	match GameState.quest("redcloth"):
		0:
			GameState.show_message("Sella: \"Did you see anyone run past with a big red cloth? I hung it up to dry last night, and this morning it was gone.\"")
			GameState.show_message("Sella: \"It was still wet, so it must have dripped all the way. I can't leave my vats, or the other colors will spoil. Could you follow the drops for me?\"")
			GameState.set_quest("redcloth", 1)
			GameState.save_game()
			_show_red()
			return " "
		1:
			if not GameState.flag("sr_wim"):
				return "Sella: \"The red drops start right here by the empty frame, and then they go over the bridge. Please find out where they end.\""
			GameState.set_quest("redcloth", 2)
			GameState.show_message("Sella: \"So it was Wim! He came and told me himself, and he said sorry. He even washed it. I'm not angry. I'm just glad he didn't jump.\"")
			GameState.show_message("Sella: \"We only make one red cloth a year. We never sell it. My family has always hung it out here, in case the girl it belongs to ever comes back and needs a new coat.\"")
			GameState.show_message("Sella: \"My grandmother found this in the bottom of the red vat, years ago. She said to give it to somebody kind. Here.\"")
			GameState.add_shard()
			GameState.save_game()
			_show_red()
			return " "
	return ""


func _wim() -> String:
	if GameState.quest("redcloth") == 1 and not GameState.flag("sr_wim"):
		GameState.show_message("Wim: \"Don't come any closer! I'm going to fly. I've got wings and everything.\"\n\nHe is wearing a wet red cloth, tied around his neck.")
		GameState.show_message("Wim: \"Only, it's a lot higher than it looked from down there. I've been standing here all day, and now my legs won't move.\"")
		GameState.show_message("Flick: \"Hey, I can't fly very well either, and I have real wings! It's okay to climb down. Nobody will laugh.\"")
		GameState.show_message("Wim: \"Will you go first, so I can see where to put my feet? Okay. I'll take the cloth back to Sella and say sorry. I promise.\"")
		GameState.flags["sr_wim"] = true
		GameState.set_objective(GameState.objective)
		GameState.save_game()
		return " "
	return ""


## What of all this can be seen: the drops, Wim on his tower or in the yard, the cloth on its frame.
func _show_red() -> void:
	var q: int = GameState.quest("redcloth")
	var found: bool = GameState.flag("sr_wim")
	_trail.visible = q == 1 and not found
	if city.red_cloth:
		city.red_cloth.visible = found or q == 2
	_there(who["wim_up"], q == 1 and not found)
	_there(who["wim"], found or q == 2)


## Makes somebody be there or not, whatever hour it is.
func _there(v: Villager, yes: bool) -> void:
	v.set_process(yes)
	if v.visible == yes and v.inside == not yes:
		return
	v.inside = yes          # (so that the next line is a change, whichever way)
	v._set_inside(not yes)


func _drops() -> void:
	_trail = Node3D.new()
	_trail.name = "Drops"
	city.add_child(_trail)
	var xf: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for line: Array in [TRAIL, TRAIL_UP]:
		for k in line.size() - 1:
			var a: Vector2 = L.polar(line[k][0], line[k][1])
			var b: Vector2 = L.polar(line[k + 1][0], line[k + 1][1])
			var n: int = maxi(1, int(a.distance_to(b) / 2.3))
			for i in n:
				var p: Vector2 = a.lerp(b, float(i) / n) + Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35))
				if absf(L.canal_off(L.bearing(p.x, p.y), p.length())) < L.QUAY + 2.2 and L.quarter(L.bearing(p.x, p.y)) == "wash":
					continue
				for j in 1 + rng.randi() % 3:
					var s: float = rng.randf_range(0.5, 1.25) / (1.0 + j * 0.8)
					var o := Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4)) * (1.0 if j > 0 else 0.0)
					xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, 1, s * rng.randf_range(0.7, 1.0))), Vector3(p.x + o.x, city.height_at(p.x + o.x, p.y + o.y) + 0.045, p.y + o.y)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = MeshKit.column([[0.0, 0.26, 0.23], [0.012, 0.23, 0.2]], 11)
	mm.instance_count = xf.size()
	for i2 in xf.size():
		mm.set_instance_transform(i2, xf[i2])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Mats.toon(Color(0.74, 0.07, 0.05), {"outline": 0.0, "rim": 0.0, "spec": 0.7})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.add_child(mi)


# ---------------------------------------------------------------- the Wash

func _wash_people() -> void:
	var petra := _one("petra", 95.6, 69.4, {"robe": Color(0.72, 0.24, 0.16), "hair": Color(0.32, 0.18, 0.10), "hat": "cap", "basket": true}, [
		Villager.by_story([["night", "Postwoman Petra: \"I'm just finishing up for the night. You can use the gate whenever you want with that badge.\""], ["", "Postwoman Petra: \"My ankle is much better, thank you. I still take the stairs slowly, though.\""]]),
		"Postwoman Petra: \"If you want to see the whole city, go up the Steps to the star house. You can even see the sea from there on a clear day.\"",
	], [[0.0, 98.0, 68.0], [6.5, 95.6, 69.4], [20.5, 98.0, 68.0]], _petra)
	petra.prompt("Talk to the postwoman")
	petra.indoors_at_night = true
	_one("abel", 85.2, 70.2, {"robe": Color(0.42, 0.46, 0.34), "hair": Color(0.90, 0.90, 0.88), "beard": true, "staff": true, "scale": 0.95}, [
		Villager.by_story([["q:letters=2", "Old Abel: \"They all came to my supper. I'm ninety years old, and I think that was the best evening of my life.\""], ["q:letters=1", "Old Abel: \"I sent out some letters today. I hope people come. My eyes are bad now, so I just wrote what I know about each of them.\""], ["", "Old Abel: \"I was a stonemason. I built the top stairs on the Steps, all by hand. Now I need an hour to walk up them.\""]]),
		"Old Abel: \"The city used to end at the old wall. When I was a boy, this was all grass, and there were cows where the inn is now.\"",
	], [[0.0, 82.0, 68.0], [7.0, 85.2, 70.2], [20.0, 82.0, 68.0]]).indoors_at_night = true
	_one("sella", 103.0, 95.2, {"robe": Color(0.55, 0.22, 0.42), "hair": Color(0.18, 0.12, 0.12), "apron": true}, [
		Villager.by_story([["night", "Sella: \"I have to stir the vats one more time, and then I'm going to bed.\""], ["", "Sella: \"The blue comes from leaves, the yellow comes from onion skins, and the green is both of them together. The red is a family secret.\""]]),
		"Sella: \"My mother is in the house. She doesn't hear very well, but she loves visitors. She'll tell you about the red cloth, if you ask her.\"",
	], [[0.0, 105.6, 97.4], [6.0, 103.0, 95.2], [21.0, 105.6, 97.4]], _sella).indoors_at_night = true
	_one("magda", 65.2, 74.6, {"robe": Color(0.36, 0.50, 0.66), "hair": Color(0.74, 0.44, 0.20), "apron": true, "scale": 1.05}, [
		Villager.by_story([["night", "Magda: \"The washing is all in. I can finally sit down.\""], ["", "Magda: \"I wash clothes for half the city. My hands have been in soap for thirty years. They've never been dirty, not even once.\""]]),
		"Magda: \"Please don't run through the wet sheets. I know it's fun. I used to do it too.\"",
	], [[0.0, 61.4, 66.8], [6.5, 65.2, 74.6], [12.0, 57.4, 77.4], [15.0, 65.2, 74.6], [20.0, 61.4, 66.8]], func() -> String:
		return deliver("magda", "Magda: \"A letter for me? 'To the woman with the cleanest hands in the city.' That's so sweet! It's from old Abel. He's having a birthday supper tonight!\"")).indoors_at_night = true
	_one("corwin", 101.8, 71.4, {"robe": Color(0.24, 0.36, 0.42), "hair": Color(0.40, 0.28, 0.18), "beard": true, "hat": "straw"}, [
		Villager.by_story([["flag:cache_sr_boat", "Boatman Corwin: \"You got into the old boathouse? And the money was still there? My uncle always said it was, and we all laughed at him.\""], ["", "Boatman Corwin: \"That old boathouse belonged to my uncle. He barred the door on the inside, swam out, and never told anyone why. The water gate doesn't go all the way down, you see.\""]]),
		Villager.by_story([["night", "Boatman Corwin: \"The canal is lovely at night. It's warmer than you'd think, too.\""], ["", "Boatman Corwin: \"You can swim in the canal if you like. Just climb out wherever the edge is low.\""]]),
	], [[0.0, 113.0, 67.6], [6.0, 101.8, 71.4], [22.5, 113.0, 67.6]], _pointer("corwin", "rolf", "Boatman Corwin: \"'The man who makes things to hold water'? That's not me. I make things that keep water out! It must be Rolf, the barrel maker. He works down in the Yards.\"")).indoors_at_night = true
	for kid: Array in [["kit", "Kit", Color(0.90, 0.72, 0.25), Color(0.20, 0.12, 0.08), 92.0], ["dill", "Dill", Color(0.40, 0.62, 0.40), Color(0.82, 0.46, 0.18), 97.0]]:
		var c := _one(kid[0], kid[4], 90.6, {"robe": kid[2], "hair": kid[3], "scale": 0.7}, [
			Villager.by_story([["q:redcloth=1", "%s: \"Have you seen Wim? He said he was going to fly today, but he does say that a lot.\"" % kid[1]], ["", "%s: \"We're having a boat race! Mine is the leaf, and hers is the stick.\"" % kid[1] if kid[0] == "kit" else "Dill: \"My stick always wins, because it's a very good stick.\""]]),
		], [[0.0, 83.4, 90.4], [7.5, 94.0, 90.6], [18.8, 83.4, 90.4]])
		c.wander_radius = 3.0
		c.indoors_at_night = true
	var wim := _one("wim", 101.0, 90.2, {"robe": Color(0.30, 0.46, 0.62), "hair": Color(0.52, 0.30, 0.14), "scale": 0.74}, [
		"Wim: \"Sella lets me help with the vats now, because I said sorry. My hands are blue. Look!\"",
		"Wim: \"I'm going to build real wings when I'm older. I'll try them on a very small wall first.\"",
	], [[0.0, 104.4, 97.4], [7.0, 101.0, 90.2], [19.5, 104.4, 97.4]])
	wim.indoors_at_night = false
	var up := _one("wim_up", SunreachCity.PIGEON.x, SunreachCity.PIGEON.y, {"robe": Color(0.30, 0.46, 0.62), "hair": Color(0.52, 0.30, 0.14), "scale": 0.74}, [""], [], _wim)
	up.position.y += 4.86
	up.lines = ["Wim: \"I'm coming down now. I'll go slowly.\""]
	var cape := Node3D.new()
	cape.position = Vector3(0, 0.98, -0.16)
	cape.scale = Vector3(0.40, 0.32, 1.1)
	cape.rotation = Vector3(0.22, PI, 0)
	up._body.add_child(cape)
	SunreachCity._sheet(cape, Color(0.78, 0.10, 0.07), Color(0.95, 0.30, 0.12), 2.6, 2.7)
	cape.get_child(0).position.y = -3.3


# ---------------------------------------------------------------- the Yards

func _yard_people() -> void:
	_one("tobias", 14.6, 91.6, {"robe": Color(0.42, 0.62, 0.66), "hair": Color(0.70, 0.56, 0.30), "apron": true}, [
		Villager.by_story([["night", "Glassblower Tobias: \"I have to keep the fire going all night, or the glass will crack. I don't mind. It's quiet.\""], ["wand", "Glassblower Tobias: \"Is that a sunstone in your wand? It's beautiful. I've tried to make glass that color for years, and I can't.\""], ["", "Glassblower Tobias: \"I make the glass for every lamp in Sunreach. That big kiln has been hot since before I was born.\""]]),
		"Glassblower Tobias: \"I made the lenses for the telescope up at the star house. It took me two years. Go and look through it some night. It's worth it.\"",
	], [], _pointer("tobias", "isolde", "Glassblower Tobias: \"'The lady who sleeps all day'? That's Isolde. She watches the stars at night, so she's in bed when everyone else is up. She lives in the star house, at the top of the Steps.\""))
	_one("rolf", 27.0, 96.4, {"robe": Color(0.56, 0.38, 0.22), "hair": Color(0.26, 0.18, 0.12), "beard": true, "apron": true, "scale": 1.1}, [
		Villager.by_story([["night", "Cooper Rolf: \"I'm finished for today. My back hurts.\""], ["", "Cooper Rolf: \"A good barrel has no nails and no glue. The wood just holds itself together. When it's done right, not one drop gets out.\""]]),
		Villager.by_story([["q:redcloth=1", "Cooper Rolf: \"Red drops? Yes, I saw them this morning. They go along the top of the wall and on toward the Steps. I thought somebody was hurt.\""], ["", "Cooper Rolf: \"That big wheel over there is the old crane. Two men used to walk inside it to lift the stones for the city wall.\""]]),
	], [[0.0, 32.4, 95.6], [6.5, 27.0, 96.4], [20.0, 32.4, 95.6]], func() -> String:
		return deliver("rolf", "Cooper Rolf: \"'To the man who makes things to hold water.' That's me, all right! It's an invitation from Abel. I'll bring him a barrel of apple juice.\"")).indoors_at_night = true
	_one("odger", 342.5, 78.0, {"robe": Color(0.50, 0.44, 0.40), "hair": Color(0.64, 0.62, 0.60), "hat": "cap", "scale": 1.05}, [
		Villager.by_story([["night", "Old Odger: \"I like to walk around down here when it's quiet.\""], ["flag:freed_sr_tower", "Old Odger: \"So it was a phoenix on top of the water tower! I kept hearing it, but my knees won't let me climb anymore.\""], ["updraft", "Old Odger: \"I keep hearing a bird up on the water tower. It sounds sad. You have wings, don't you? Could you have a look?\""], ["", "Old Odger: \"I keep hearing a bird up on the water tower, and it sounds sad. You can't climb up there from here. You'd have to come down on it from the edge of the Steps.\""]]),
		"Old Odger: \"This was a quarry once. Every stone in the old city wall came out of this hole.\"",
	], [[0.0, 347.0, 70.6], [7.0, 342.5, 78.0], [13.0, 352.0, 72.4], [17.0, 342.5, 78.0], [22.0, 347.0, 70.6]], _pointer("odger", "greta", "Old Odger: \"'The loudest woman in Sunreach'? That's got to be Greta. She makes bells, and she tests every single one. Knock on the foundry door, the one with the tall chimney.\""))


# ---------------------------------------------------------------- the Steps

func _steps_people() -> void:
	_one("lorcan", 279.6, 81.4, {"robe": Color(0.34, 0.52, 0.28), "hair": Color(0.58, 0.36, 0.18), "hat": "straw", "basket": true}, [
		Villager.by_story([["night", "Lorcan: \"I water the plants at night in summer. It's cooler, and they drink more.\""], ["", "Lorcan: \"There's no soil on the Steps, so I carried all of mine up here in buckets. Now I grow beans, tomatoes and roses, all on my own roof.\""]]),
		"Lorcan: \"You can walk on the flat roofs if you like. Everybody does. Just please don't step on the lettuce.\"",
	], [[0.0, 277.0, 81.8], [6.0, 279.6, 81.4], [11.5, 271.2, 83.0], [15.0, 279.6, 81.4], [20.5, 277.0, 81.8]], func() -> String:
		return deliver("lorcan", "Lorcan: \"'To the man whose garden is on a roof.' Ha, that's me! Abel is turning ninety? I'll cut him some roses.\"")).indoors_at_night = true
	_one("amble", 257.4, 69.2, {"robe": Color(0.66, 0.54, 0.70), "hair": Color(0.86, 0.84, 0.80), "scale": 0.92}, [
		Villager.by_story([["night", "Mrs Amble: \"Have you seen a gray cat? He comes home when he feels like it.\""], ["q:redcloth=1", "Mrs Amble: \"Somebody has dripped red all over the stairs, and they went right up to the top. I just washed those!\""], ["", "Mrs Amble: \"I have four cats, or maybe five. They sleep on the roofs all day, so it's hard to count them.\""]]),
		"Mrs Amble: \"There are 48 stairs from here to the star house. I count them every time I go up.\"",
	], [[0.0, 252.8, 69.0], [6.5, 257.4, 69.2], [21.0, 252.8, 69.0]], _pointer("amble", "lorcan", "Mrs Amble: \"'The man whose garden is on a roof'? That's Lorcan. He's on the second terrace, just up those stairs. He gives me tomatoes.\"")).indoors_at_night = true
	var net := _one("nettie", 265.6, 94.2, {"robe": Color(0.22, 0.20, 0.24), "hair": Color(0.80, 0.34, 0.12), "hat": "cap", "scale": 0.96}, [
		func() -> String: return _nettie(),
	])
	net.prompt("Talk to the chimney sweep")


func _nettie() -> String:
	var run: SunreachRun = city.run
	if run.running:
		return "Nettie: \"Go on, then! The seven ribbons are tied to the chimneys below us. You can stop whenever you want. Just step onto the street.\""
	if GameState.is_night():
		return "Nettie: \"It's too dark for the roofs now. Come back when it's light.\""
	if not GameState.has_item("phoenix_plume"):
		return "Nettie: \"I'm a chimney sweep. I can cross the whole city without touching the street. You'd need wings to keep up with me.\""
	if not get_meta("net_bound", false):
		set_meta("net_bound", true)
		run.over.connect(_run_over)
	GameState.show_message("Nettie: \"I bet you can't cross the roofs as well as I can. I tied seven red ribbons to seven chimneys on the two terraces below us.\"" if not GameState.flag("sr_run") else "Nettie: \"Do you want to go again? I've tied the ribbons back on.\"")
	GameState.show_message("Nettie: \"Get all seven without touching the street. You can jump, climb and glide. Take as long as you like. Start by hopping down onto a roof.\"")
	run.start()
	return " "


func _run_over(won: bool) -> void:
	if not won:
		GameState.toast("You touched the street. Nettie ties the ribbons back on.")
		return
	Sfx.play("bell", -10.0, 1.4)
	if GameState.flag("sr_run"):
		GameState.add_sunstones(10)
		GameState.show_message("You got all seven ribbons! Nettie waves from the top terrace and throws you TEN SUNSTONES.")
	else:
		GameState.flags["sr_run"] = true
		GameState.add_sunstones(50)
		GameState.show_message("You got all seven ribbons! Nettie cheers from the top terrace and throws you a purse. There are FIFTY SUNSTONES in it.")
		GameState.show_message("Flick: \"We did it! I didn't look down once. Well, I kept my eyes shut.\"")
	GameState.save_game()


# ---------------------------------------------------------------- the long table

func _table() -> void:
	var t: Node3D = null
	for c in city.get_children():
		if c.name == "LongTable":
			t = c
	var seats: Array = [
		["Abel", Vector3(-4.35, 0, 0), {"robe": Color(0.42, 0.46, 0.34), "hair": Color(0.90, 0.90, 0.88), "beard": true, "scale": 0.95}],
		["Greta", Vector3(-2.3, 0, 1.75), {"robe": Color(0.50, 0.26, 0.18), "hair": Color(0.30, 0.16, 0.10), "apron": true, "scale": 1.12}],
		["Isolde", Vector3(-0.6, 0, 1.75), {"robe": Color(0.18, 0.22, 0.44), "hair": Color(0.88, 0.86, 0.94)}],
		["Lorcan", Vector3(1.4, 0, 1.75), {"robe": Color(0.34, 0.52, 0.28), "hair": Color(0.58, 0.36, 0.18), "hat": "straw"}],
		["Rolf", Vector3(-1.5, 0, -1.75), {"robe": Color(0.56, 0.38, 0.22), "hair": Color(0.26, 0.18, 0.12), "beard": true, "apron": true, "scale": 1.1}],
		["Magda", Vector3(0.8, 0, -1.75), {"robe": Color(0.36, 0.50, 0.66), "hair": Color(0.74, 0.44, 0.20), "apron": true, "scale": 1.05}],
	]
	var says := {
		"Greta": "Greta: \"I MADE HIM A BELL! Sorry. I made him a bell. It's a small one, for his door.\"",
		"Isolde": "Isolde: \"This is my breakfast. It's nice to eat it with other people for once.\"",
		"Lorcan": "Lorcan: \"The roses are from my roof. So is the salad, and so are most of the caterpillars. Sorry about that.\"",
		"Rolf": "Rolf: \"There's a whole barrel of apple juice. Have some! Have two!\"",
		"Magda": "Magda: \"I used to think Abel didn't even know my name. It turns out he knows something kind about every one of us.\"",
	}
	for s: Array in seats:
		var at: Vector3 = t.transform * (s[1] as Vector3)
		var lines: Array = [_abel_party] if s[0] == "Abel" else [says[s[0]]]
		var v := Villager.new(s[2], lines)
		v.name = "Guest" + str(s[0])
		v.position = Vector3(at.x, city.height_at(at.x, at.z), at.z)
		var to: Vector3 = t.position - at
		v.rotation.y = atan2(to.x, to.z)
		city.add_child(v)
		guests.append(v)
	_cake = Node3D.new()
	_cake.name = "Cake"
	_cake.transform = t.transform
	city.add_child(_cake)
	WorldProps.part(_cake, MeshKit.column([[0.86, 0.34, 0.34], [1.04, 0.33, 0.33], [1.05, 0.22, 0.22], [1.2, 0.21, 0.21], [1.21, 0.02, 0.02]], 18), SunreachBuild.mat("f4e4c8"), Vector3(-1.9, 0, 0))
	for k in 9:
		var q: float = TAU * k / 9.0
		WorldProps.part(_cake, MeshKit.column([[0.0, 0.014, 0.014], [0.12, 0.014, 0.014]], 5), SunreachBuild.mat("d8402c"), Vector3(-1.9 + cos(q) * 0.27, 1.04, sin(q) * 0.27))
		WorldProps.part(_cake, WorldProps.mesh("sr_gem", func() -> Mesh: return MeshKit.gem(6, 0.5, 0.9, 0.9, 0.2)), SunreachBuild.mat("pane"), Vector3(-1.9 + cos(q) * 0.27, 1.20, sin(q) * 0.27), Vector3.ONE * 0.035)
	for k2 in 5:
		WorldProps.part(_cake, WorldProps.mesh("sr_plate", func() -> Mesh: return MeshKit.column([[0.86, 0.12, 0.12], [0.885, 0.19, 0.19]], 14)), SunreachBuild.mat("f4efe2"), Vector3(-2.6 + k2 * 1.1, 0, 0.36 * (1 if k2 % 2 == 0 else -1)))


func _abel_party() -> String:
	if GameState.flag("sr_party"):
		return "Old Abel: \"Have some more cake. There's plenty.\""
	GameState.flags["sr_party"] = true
	GameState.heal_full()
	GameState.show_message("Old Abel: \"They came! Every one of them. And you're the one who found them. Sit down, sit down. Have some cake.\"\n\nThe cake is still warm. All your hearts are full.")
	GameState.show_message("Old Abel: \"You know, when I was five, a red-haired girl helped me carry a bucket up those stairs. She was so kind. That was 85 years ago, and you look just like her.\"")
	GameState.show_message("Flick: \"That's a funny coincidence. Isn't it, Ember?\"")
	GameState.save_game()
	return " "


## Is the table laid? Only once every letter has come to the right hands.
static func supper() -> bool:
	return GameState.quest("letters") == 2 and GameState.time_of_day >= PARTY.x and GameState.time_of_day < PARTY.y


func _ready() -> void:
	_seat(supper())
	_show_red()


func _seat(on: bool) -> void:
	_party = 1 if on else 0
	_cake.visible = on
	for g in guests:
		_there(g, on)
	for id: String in ["abel", "lorcan", "rolf", "magda"]:       # they cannot be in two places
		var v: Villager = who[id]
		v.set_process(not on)
		v._set_inside(on)


func _process(delta: float) -> void:
	_look_t -= delta
	if _look_t > 0.0:
		return
	_look_t = 0.5
	if (1 if supper() else 0) != _party:
		_seat(supper())
	if _trail.visible == GameState.flag("sr_wim"):
		# he waits for her to go first, and then he is down before her
		var ember: Node3D = get_tree().get_first_node_in_group("player")
		if ember and ember.global_position.distance_to((who["wim_up"] as Node3D).global_position) > 7.0:
			_show_red()
