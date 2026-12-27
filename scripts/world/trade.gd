class_name Trade
extends RefCounted
## The long swap: one thing for another, all the way round the world, from a scarf that came out too long to the Emberblade
## made whole. flags["trade"] is all there is to it: how many things she has been given (0 = not begun, DONE = the sword is
## mended), so nothing can be lost, dropped or carried twice. People are asked first whether this is their moment
## (Villager._talk, or a shop's opening); if it is not, they talk as they always do.

const DONE := 11

## [what she carries, who wants it, how it is pictured, what the errands page says, what Flick says, what she must have first to get there]
const THINGS: Array = [
	[],
	["LONG SCARF", "harrow", "scarf", "You have a LONG SCARF. It is for somebody who has to stand outside at night. The bellwarden in Sunreach might like it.",
		"Flick: \"We still have Granny's scarf, too. The old man by the bell in Sunreach stands outside all night. I bet he's freezing!\"", "phoenix_plume"],
	["OLD BELL ROPE", "ambrose", "rope", "You have an OLD BELL ROPE. Somebody who pulls things out of the water could use it. There is a lost and found under the broken bridge.",
		"Flick: \"And we've got that old rope. Doesn't Ambrose pull things out of the river, down under the broken bridge? He'd want a good rope.\"", "phoenix_plume"],
	["SURVEYOR'S HAT", "plum", "hat", "You have a SURVEYOR'S HAT. Its owner must be somewhere windy. Try the mouth of the Rising Canyon.",
		"Flick: \"Don't forget the hat! It belongs to a surveyor. He's probably standing in the wind, up by the Rising Canyon.\"", "phoenix_plume"],
	["BRASS SPYGLASS", "halden", "spyglass", "You have a BRASS SPYGLASS. It is best for looking at the sea. The man at the lighthouse on the Far Shore watches it every day.",
		"Flick: \"You know who'd love that spyglass? The lighthouse man, on the Far Shore. All he does is look at the sea.\"", "wand"],
	["SACK OF SEAWEED", "otho", "seaweed", "You have a SACK OF SEAWEED. It is good for vegetables. Otho Peck grows leeks in Cinderford, on Mount Pyre.",
		"Flick: \"Can we get rid of the seaweed soon? It really smells. It's for gardens, so let's give it to the man with the leeks, in Cinderford.\"", "wand"],
	["GIANT LEEK", "hob", "leek", "You have a GIANT LEEK. It is for somebody who eats the same thing every day. In Highbough, up in the trees of Nestwood, they only have mushrooms.",
		"Flick: \"That leek is bigger than me! Hob in Highbough only ever eats mushroom soup. Let's bring it to him.\"", "ashform"],
	["JAR OF MUSHROOM GLUE", "sukie", "glue", "You have a JAR OF MUSHROOM GLUE. Somebody with a broken toy would want it. Sukie in the Rising Canyon has a lot of kites.",
		"Flick: \"We've got glue! Kites break all the time, don't they? Let's ask Sukie, at the camp in the Rising Canyon.\"", "rekindle"],
	["JAR OF CLIFF HONEY", "dorcas", "honey", "You have a JAR OF CLIFF HONEY. Dorcas in the Ashlands would like something sweet in her tea, once she can make some.",
		"Flick: \"I only tasted the honey once. Okay, twice. Dorcas in the Ashlands said her tea wants sugar, so let's take it to her before I eat it all.\"", "updraft"],
	["SKY STONE", "marta", "skystone", "You have a black SKY STONE. It is as heavy as iron. Somebody who knows about metal should see it. Try Marta Gudge at the lift in Cinderford.",
		"Flick: \"That black stone is so heavy! I think it might be metal. Marta runs the big lift in Cinderford, so she should know.\"", "ashform"],
	["BAR OF SKY IRON", "orra", "bar", "You have a BAR OF SKY IRON. Take it to the best smith you know.",
		"Flick: \"We should show the shiny bar to Orra. She's the best smith in the whole world. Well, she's the only one I know.\"", ""],
]

const GOT: Array[String] = ["", "You got the LONG SCARF!", "You got the OLD BELL ROPE!", "You got the SURVEYOR'S HAT!", "You got the BRASS SPYGLASS!", "You got the SACK OF SEAWEED!",
	"You got the GIANT LEEK!", "You got the JAR OF MUSHROOM GLUE!", "You got the JAR OF CLIFF HONEY!", "You got the SKY STONE!", "You got the BAR OF SKY IRON!"]

static var _told := -1
static var _asked := -100000


static func stage() -> int:
	return clampi(int(GameState.flags.get("trade", 0)), 0, DONE)


## The sword she has by rights, if the game was put away between the hammering and the handing back.
static func catch_up() -> void:
	if stage() == DONE and not GameState.has_item("brightblade") and not MendIt.at_work:
		GameState.items["brightblade"] = true


static func carrying() -> String:
	var s: int = stage()
	return str(THINGS[s][0]) if s > 0 and s < DONE else ""


static func errand() -> String:
	var s: int = stage()
	return str(THINGS[s][3]) if s > 0 and s < DONE else ""


## What Flick adds when he is asked the way, after the way itself: once for each new thing, and again if she asks him twice.
## Only about somebody she could get to by now.
static func flick() -> String:
	var s: int = stage()
	if s <= 0 or s >= DONE or GameState.dungeon != "":
		return ""
	var need: String = THINGS[s][5]
	if need != "" and not GameState.has_item(need):
		return ""
	var now: int = Time.get_ticks_msec()
	var again: bool = _told == s and now - _asked > 25000
	_asked = now
	if again:
		return ""
	_told = s
	return THINGS[s][4]


static func say(text: String) -> void:
	for page: String in text.split("\n---\n", false):
		GameState.show_message(page)


## Who somebody is in this story: what they were told they are or, for the few nobody told, the name on their lines.
static func who(v: Villager) -> String:
	if v.trader == "":
		v.trader = "-"
		for l: Variant in v.lines:
			if l is String and str(l).begins_with("Bellwarden Harrow:"):
				v.trader = "harrow"
	return v.trader


## It shows on people what they were given.
static func dress(v: Villager) -> void:
	var id: String = who(v)
	var s: int = stage()
	if v.has_meta("dressed"):
		return
	if id == "harrow" and s >= 2:
		v.set_meta("dressed", true)
		TradePics.worn_scarf(v._body)
	elif id == "plum" and s >= 4:
		v.set_meta("dressed", true)
		TradePics.hat(v._head)


## Ember has come to talk to them. True if the swap is what they talk about.
static func meet(v: Villager) -> bool:
	var id: String = who(v)
	if id == "-":
		return false
	# old Iseult gives the first thing, to anybody who has listened to her a little and has a sword to travel with
	if id == "iseult":
		if stage() > 0 or v._line < 1 or not GameState.has_item("emberblade"):
			return false
		_hand_over(v, "Granny Iseult: \"I'm glad you came by, dear. I've just finished this scarf. It's very long, because I kept talking and forgot to stop.\"\n---\nGranny Iseult: \"It's too warm for you, though. You never get cold. Could you give it to somebody who does? Somebody who has to stand outside at night.\"")
		return true
	var ok: bool = deal(id, v)
	if ok:
		dress(v)
	return ok


## The same for somebody who may not be a Villager at all (a counter). False if this is not their moment.
static func deal(id: String, by: Node) -> bool:
	var s: int = stage()
	if s <= 0 or s >= DONE or str(THINGS[s][1]) != id or not _willing(id):
		return false
	match id:
		"harrow":
			_hand_over(by, "Bellwarden Harrow: \"Is that scarf for me? I've stood out here every night for forty years, and nobody has ever brought me a scarf.\"\n---\nHe puts it on. It goes around his neck four times.\n---\nBellwarden Harrow: \"I'd like to give you something, too. This is the old bell rope. Somebody cut it, so it's too short for the bell now. But it's good, strong rope, and somebody must need one.\"")
		"ambrose":
			_hand_over(by, "Ambrose: \"That's a strong rope! Mine broke last week, and I need one to pull things out of the river. There's a whole wardrobe down there right now.\"\n---\nAmbrose: \"Take something from the shelf for it. Not the trombone, though. I'm learning to play it. How about the surveyor's hat? You travel a lot more than I do, so you might meet him.\"")
		"plum":
			_hand_over(by, "Surveyor Plum: \"That's my hat! The wind took it right off my head, and I watched it fly all the way to the gorge. My ears have been cold ever since.\"\n---\nSurveyor Plum: \"Please take my spyglass for it. I bought it to look at this canyon, but all I ever see is dust. It would be much better for looking at the sea.\"")
		"halden":
			_hand_over(by, "Halden: \"Is that a real spyglass? The keeper before me had one. I've wanted one ever since I was a boy.\"\n---\nHe looks out over the water for a long time.\n---\nHalden: \"I can see the old dock on the other side! There's a heron on it! Thank you. Here, take this sack of seaweed. There's nothing better for a garden, and I don't have a garden. I live on a rock.\"")
		"otho":
			_hand_over(by, "Otho Peck: \"Is that seaweed? Real seaweed, from the sea? My leeks have never had anything that good!\"\n---\nHe digs it into the ground right away. Then he pulls up his biggest leek, and it is almost as tall as you are.\n---\nOtho Peck: \"Here, this is my best one. Please give it to somebody who will really enjoy it. Somebody who's tired of eating the same thing every day.\"")
		"hob":
			_hand_over(by, "Hob: \"Is that a leek? A real vegetable? I've had mushroom soup every single day for thirty years. Can I have it? Please?\"\n---\nHe starts to cook, and soon there are people leaning out of every window to smell it.\n---\nHob: \"Take this jar for it. It used to be soup, but I cooked it too long, and now it's glue. It's really good glue. I can't get the spoon out.\"")
		"sukie":
			_hand_over(by, "Sukie: \"Is that glue? Gravy broke in half yesterday! He's my best kite! Can I use some?\"\n---\nShe sticks the two halves together. Then she sticks her sleeve to the kite by accident, and it takes a while to get it off again.\n---\nSukie: \"He's as good as new! You can have my honey. I got it from the bees on the cliff, all by myself. Nance says I've had enough sweet things this year.\"")
		"dorcas":
			_hand_over(by, "Dorcas: \"Honey! I said my tea wanted sugar, but honey is even better!\"\n---\nShe puts four big spoons of it into her cup and tries it. Then she sits quietly for a while and smiles.\n---\nDorcas: \"Let me give you my doorstop. It fell out of the sky one night, and it made a hole in my step. It's very heavy, and the ash never sticks to it. I'm sure it's good for more than holding a door.\"")
		"marta":
			_hand_over(by, "Marta Gudge: \"Where did you get this? This isn't a stone. It's iron, and it came out of the sky! I've only ever read about it.\"\n---\nMarta Gudge: \"The Forge is hot again, so I could melt it down for you. Can I keep a small piece? My lift needs a new bearing, and one made of this would last for a hundred years.\"\n---\nShe is gone for a while. When she comes back, her face is black with soot, and she is carrying a bright bar of metal.\n---\nMarta Gudge: \"Here's the rest of it. I'm no good at making swords, but there must be a smith somewhere who can do something with this. Take it to the best one you know.\"")
		"orra":
			_mend(by)
	return true


## A few of them have something of their own to say first, or cannot use the thing yet.
static func _willing(id: String) -> bool:
	match id:
		"ambrose":
			return GameState.flag("gg_said_amb")
		"otho":
			return int(GameState.flags.get("py_trough", 0)) != 0 or GameState.has_item("ashform") or GameState.flag("py_wheel")
		"sukie":
			return int(GameState.flags.get("cn_kite", 0)) != 0
		"dorcas":
			return int(GameState.flags.get("al_tea", 0)) >= 2
		"marta":
			return GameState.has_item("ashform")
	return true


static func _hand_over(by: Node, words: String) -> void:
	var s: int = stage() + 1
	GameState.flags["trade"] = s
	if s == 1:
		GameState.set_quest("trade", 1)
	var got: String = GOT[s]
	say(words)
	GameState.show_message(got)
	HeldUp.show_it(by, TradePics.of(str(THINGS[s][2])), got)
	Sfx.play("item", -8.0)
	GameState.changed.emit()
	GameState.save_game()


## Orra, who does not make swords. The room goes dark while she works; the sword is hers and the errand done before it does,
## so whatever happens in the middle of it, it has happened.
static func _mend(by: Node) -> void:
	say("Smith Orra: \"What have you got there, Ember? I've never seen iron like that.\"\n---\nSmith Orra: \"You know I don't make swords. But I can mend one. There's a crack in the Emberblade, right here by the handle. I've been worried about it since the day you found it.\"\n---\nSmith Orra: \"Give me the sword and the bar, and sit down by the fire. This will take a while.\"")
	GameState.flags["trade"] = DONE
	GameState.set_quest("trade", 2)
	var after: String = "The EMBERBLADE is whole again!\n\nIts edge is as bright as a flame. It hits twice as hard now.\n---\nSmith Orra: \"That's the best work I've ever done. I felt as if I had done it before, a long time ago. Isn't that strange?\"\n---\nSmith Orra: \"Be careful with it. It's much sharper than it was.\"\n---\nFlick: \"Wow! Can I touch it? Okay, no. I won't touch it.\""
	var work := MendIt.new()
	work.after = after
	by.add_child(work)
	GameState.save_game()


class MendIt extends Node:
	static var at_work := false
	var after := ""

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_PAUSABLE
		at_work = true
		while GameState.message_text != "":
			await get_tree().physics_frame
		var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
		var main: Node = get_tree().get_first_node_in_group("main")
		var screen: Control = main.get("hud") if main != null and is_instance_valid(main.get("hud")) else null
		if ember != null:
			ember.frozen = true
		if screen != null:
			await create_tween().tween_property(screen, "fade", 1.0, 0.6).finished
		for k in 7:
			Sfx.play("block", -5.0, 0.72 if k % 3 == 2 else 0.62)
			await get_tree().create_timer(0.42 if k % 3 != 2 else 0.62, false).timeout
		Sfx.play("splash", -8.0, 1.5)
		GameState.items["brightblade"] = true
		await get_tree().create_timer(0.5, false).timeout
		if screen != null:
			await create_tween().tween_property(screen, "fade", 0.0, 0.8).finished
		if ember != null:
			ember.frozen = false
			await get_tree().physics_frame
			ember.set("_item_count", GameState.items.size() - 1)      # (so that she holds it up now, not when it was written down)
		Sfx.play("item", -4.0)
		Trade.say(after)
		GameState.changed.emit()
		GameState.save_game()
		queue_free()

	func _exit_tree() -> void:
		at_work = false
