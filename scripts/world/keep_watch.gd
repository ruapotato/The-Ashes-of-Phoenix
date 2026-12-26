class_name KeepWatch
extends Node
## The evening watch that was never relieved, and everybody else the evening left behind.
##
## The great door opens when the watch is off. No guard leaves a post until the next one is standing there, and
## the first relief is still looking for his left boot. So: find the boot; then walk each guard to the one they
## are meant to relieve. Nobody knows a name, only a habit - the one who whistles, the one with the birds, the
## one who is always cold - and the last is the new girl on the gate, who is not there. Somebody has to stand in
## her place, or it does not count.
##
## GameState.flags: kg_boot (she has it), kg_watch (0..4: how many posts have been relieved), kg_brazier, kg_door.

const LAST := 4
const ORDER: Array[String] = ["Tam", "Perrin", "Bess", "Dunstan"]
const BOARD := "THE EVENING WATCH. Change at the bell.\n\nNOBODY leaves a post until the relief is standing there.\nNO brazier is handed over cold.\nNO DOOR in this keep opens until the WHOLE watch is relieved. That includes the great door, Perrin.\n---\nThe names have burnt off. What is left is the sergeant's own notes, down the margin, in order:\n\nCOBB goes first, if he can find his boots. He's for the one who WHISTLES.\nThat one's for the one with the BIRDS.\nThen the one who's always COLD.\nThen the NEW GIRL, on the gate."

var g: Node3D                              # KeepGrounds
var folk: Dictionary = {}                  # name -> KeepEcho, watch and household both
var follower: KeepEcho = null
var brazier: FireTarget
var prints := Vector3.ZERO                 # the clean footprints by the gate
var boot: Node3D
var ending := false
var _trail: Array[Vector3] = []
var _asked_gate := false
var _wrong := 0
var _chat := 0.0


func _init(grounds: Node3D) -> void:
	g = grounds
	name = "KeepWatch"
	add_to_group("keep_watch")


static func step() -> int:
	return int(GameState.flags.get("kg_watch", 0))


func post(who: String) -> Vector3:
	return g.get("spots")[who][0]


func _stand(who: String, look: Dictionary, says: Callable, prompt: String = "Listen") -> KeepEcho:
	var e := KeepEcho.new(who, look, says, prompt)
	var at: Array = g.get("spots")[who]
	e.position = at[0]
	e.rotation.y = at[1]
	g.add_child(e)
	folk[who] = e
	return e


## Called once everything has been built. Puts everybody where the evening (and the save) has them.
func people() -> void:
	if GameState.flag("keep_done"):
		return
	_watchmen()
	_household()


func _watchmen() -> void:
	var s: int = step()
	brazier = FireTarget.new()
	brazier.position = g.get("spots")["brazier"][0]
	g.add_child(brazier)
	if GameState.flag("kg_brazier"):
		brazier.lit = true
		brazier._flames.visible = true
		brazier._light.light_energy = 3.0
	brazier.kindled.connect(func() -> void:
		GameState.flags["kg_brazier"] = true
		GameState.show_message("Dunstan: \"Oh, that's lovely. Oh, that is - who did that? Never mind. Never mind who did that.\"")
		GameState.save_game())
	if s >= LAST:
		return
	var looks: Dictionary = {
		"Tam": {"helm": true, "sit": s == 0, "one_boot": s == 0 and not GameState.flag("kg_boot"), "lean": 0.35 if s == 0 else 0.0, "left": Vector3(0.18, 0.55, 0.42) if s == 0 else Vector3(0.27, 0.83, 0.08), "right": Vector3(-0.16, 0.55, 0.42) if s == 0 else Vector3(-0.32, 1.05, 0.18), "spear": s > 0},
		"Perrin": {"helm": true, "spear": true, "right": Vector3(-0.34, 1.0, 0.16), "left": Vector3(0.16, 1.18, 0.20)},
		"Bess": {"hood": true, "bun": true, "right": Vector3(-0.30, 1.0, 0.34), "left": Vector3(0.18, 0.98, 0.22), "lean": 0.12},
		"Dunstan": {"helm": true, "robe": true, "left": Vector3(0.12, 1.02, 0.40), "right": Vector3(-0.12, 1.02, 0.40), "lean": 0.16},
	}
	for i in ORDER.size():
		var who: String = ORDER[i]
		var e := _stand(who, looks[who], _speak.bind(who))
		if i < s:
			e.position = post(ORDER[i + 1]) + _beside(ORDER[i + 1])
			e.rotation.y = float(g.get("spots")[ORDER[i + 1]][1])
	# (whoever is next to be walked is standing at their own post until she says come on)


## Where a relief stands: a pace to the side of whoever it is they are relieving.
func _beside(who: String) -> Vector3:
	var yaw: float = g.get("spots")[who][1]
	return Vector3(cos(yaw), 0, -sin(yaw)) * 0.9


# ---------------------------------------------------------------- listening

func _speak(who: String) -> void:
	var s: int = step()
	var i: int = ORDER.find(who)
	if follower == folk.get(who) and follower != null:
		remind()
	elif follower != null:
		if i == s + 1:
			_relieve(who)
		else:
			_not_this_one(who)
	elif i < s:
		g.call("say", _on_post(who))
	elif i == s:
		_set_off(who)
	else:
		g.call("say", _alone(who))


func _alone(who: String) -> String:
	match who:
		"Tam":
			return ""
		"Perrin":
			return "He is whistling, very softly, through his teeth. It is four notes, over and over. He never gets to the fifth.\n---\nPerrin: \"My feet hurt. What's for supper? If it's turnip I'm staying up here.\""
		"Bess":
			return "She is crumbling something that isn't there, and the jackdaws - which are - are coming down for it anyway.\n---\nBess Hollis: \"That one's Admiral. That one's Soup. Don't tell the sergeant it's my crusts, he thinks I've a good appetite.\""
		"Dunstan":
			if not GameState.flag("kg_brazier"):
				return "He is holding his hands out to a brazier with nothing in it.\n---\nDunstan: \"It's not that I'm COLD. I'm just not warm. It's gone out again, look. It's August, they say. I know it's August.\""
			return "Dunstan: \"That's better. You could stand here all night, by that. I have to, mind.\""
	return ""


func _on_post(who: String) -> String:
	match who:
		"Tam":
			return "Tam Cobb: \"Both boots. BOTH. Look at that. And nobody up here to see it.\""
		"Perrin":
			return "Perrin: \"I don't mind the height. It's the way they LOOK at me.\"\n\n(The jackdaws are looking at him.)"
		"Bess":
			return "Bess Hollis: \"He never said there was a FIRE. I'd have come down years ago.\""
	return ""


## She has listened to whoever is free to go. They come along.
func _set_off(who: String) -> void:
	match who:
		"Tam":
			if not GameState.flag("kg_boot"):
				g.call("say", "He is sitting on the end of a bed with one boot on, looking under it for the other.\n---\nTam Cobb: \"I'm not late. I'm not LATE. I've one on, that's half-way there. It was here this morning. If that dog's had it again I'll - I won't do anything. I never do. That's why he has it.\"\n---\nTam Cobb: \"I can't go up and relieve anyone in one boot. They'd write it down.\"" + ("" if GameState.flag("kg_tam") else "\n---\nFlick: \"He's looking right at you, and he isn't. He's looking at an evening a hundred years ago. ...Everybody here is still in the middle of it, aren't they.\""))
				GameState.flags["kg_tam"] = true
				g.call("goal")
				return
			g.call("say", "You set the boot down by his foot. He doesn't see you do it. He sees the BOOT.\n---\nTam Cobb: \"There! Under the - well, there. Who's late? Nobody's late.\" He stamps, twice, and it makes no noise at all.\n---\nTam Cobb: \"Right. I'm for the one who WHISTLES. Go on, I'm behind you. It's dark on those stairs.\"")
			_swap_body("Tam", {"helm": true, "right": Vector3(-0.32, 1.05, 0.18), "spear": true})
		"Perrin":
			g.call("say", "Perrin: \"I'm to go and fetch her down. The one with the BIRDS. Somebody's got to, she'd be up there all night with her crusts if you let her. Lead on.\"")
		"Bess":
			g.call("say", "Bess Hollis: \"I'm for the one who's always COLD. He'd light a brazier in August. That's how you find him: look for one.\"")
		"Dunstan":
			g.call("say", "Dunstan: \"That leaves the gate. The new one. Red hair, somebody else's mail. She's been on since the bell and I don't suppose anyone's told her she can stop.\"\n---\nDunstan: \"I don't know her name, either. I meant to ask. I'll ask tomorrow.\"")
	follower = folk[who]
	_trail.clear()
	g.call("goal")


func _swap_body(who: String, look: Dictionary) -> void:
	var e: KeepEcho = folk[who]
	e.body.mesh = KeepEcho.shape(look)


## The right guard, brought to the right post.
func _relieve(who: String) -> void:
	if who == "Dunstan" and not GameState.flag("kg_brazier"):
		g.call("say", "Dunstan: \"You're my relief? You can't be. Look at it. I can't hand over a COLD BRAZIER. It's not me being fussy, it's on the board.\"\n---\nBess Hollis: \"It is on the board.\"")
		return
	var came: KeepEcho = follower
	follower = null
	GameState.flags["kg_watch"] = step() + 1
	came.sway = 1.0
	var to: Vector3 = post(who) + _beside(who)
	create_tween().tween_property(came, "global_position", to, 0.8).set_trans(Tween.TRANS_SINE)
	came.rotation.y = float(g.get("spots")[who][1])
	Sfx.play("ring", -10.0, 0.7)
	match who:
		"Perrin":
			g.call("say", "Tam Cobb: \"Relieving you.\"\n---\nPerrin: \"About time. Is it turnip?\"\n---\nTam Cobb: \"It's turnip.\"\n---\nPerrin stops whistling. He is not looking at an evening a hundred years ago any more. He is looking at the stairs.")
		"Bess":
			g.call("say", "Perrin: \"Relieving you. Come on, they've had enough.\"\n---\nBess Hollis: \"They've never had enough, they're jackdaws. ...Tell Soup I'll be back in the morning.\"")
		"Dunstan":
			g.call("say", "Bess Hollis: \"Relieving you. Go and get warm.\"\n---\nDunstan: \"I AM warm. That's the thing. I'm warm, and now I've got to go.\"")
	GameState.toast("Posts relieved: %d of 4" % step())
	GameState.save_game()
	g.call("goal")


const OTHERS := {
	"Cook": "Cook Marl: \"Relieve ME? I'm not on watch, my love, I'm on soup.\"",
	"Nan": "Nan Rudge: \"I've birds, yes. I've eleven hens and a cockerel. Do I look like I'm on GUARD?\"",
	"Wat": "Wat: \"Shh. You'll set him off. He can't abide a helmet.\"",
	"Ives": "Ives: \"The watch? The watch is up on the walls, treading on my wallflowers.\"",
	"Odo": "Brother Odo: \"You may relieve me at the end of the world, my son. I'm told it's in hand.\"",
	"Lottie": "Lottie: \"You're not Jem. Go away, you'll make me lose count.\"",
	"Jem": "Jem: \"SHHH.\"",
}


func _not_this_one(who: String) -> void:
	var line: String = OTHERS.get(who, _alone(who) if ORDER.find(who) > step() else _on_post(who))
	var f: String = follower.who
	var no: String = {"Tam": "Tam Cobb: \"Not that one. Mine WHISTLES.\"", "Perrin": "Perrin: \"That's not her. Mine's got the birds. Off duty, she'd be. No - ON duty. That's the trouble with her.\"",
		"Bess": "Bess Hollis: \"That's not him. Mine's always cold.\"", "Dunstan": "Dunstan: \"No, no. The new girl. On the GATE.\""}[f]
	_wrong += 1
	if _wrong == 2:
		no += "\n---\nFlick: \"There's a board outside the barracks with all this on it. In order. I'm not saying we should have copied it down. I'm saying I haven't got hands.\""
	g.call("say", line + "\n---\n" + no)


# ---------------------------------------------------------------- everybody else

func _household() -> void:
	var off: bool = step() >= LAST
	var tell := func(who: String, first: String, after: String) -> void:
		if follower != null:
			_not_this_one(who)
		else:
			g.call("say", after if off or step() >= LAST else first)
	_stand("Cook", {"robe": true, "apron": true, "cap": true, "right": Vector3(-0.10, 1.12, 0.46), "left": Vector3(0.24, 1.0, 0.16), "ladle": true, "lean": 0.12},
		tell.bind("Cook", "Cook Marl: \"It wants salt. No. No, it wanted salt an hour ago. Now it wants something else.\"", "Cook Marl: \"Was that the bell? That's the watch off. They'll want feeding. It's turnip, and I'll hear nothing about it.\""))
	_stand("Nan", {"robe": true, "bun": true, "right": Vector3(-0.30, 0.92, 0.30), "left": Vector3(0.24, 0.90, 0.16), "pail": true},
		tell.bind("Nan", "Nan Rudge: \"Nine, ten, eleven. Eleven. And the cockerel. In you go, my ladies, it's only an evening, we have them every day.\"", "Nan Rudge: \"Hark at that. Quiet as anything. You could hear a hen think.\""))
	_stand("Wat", {"right": Vector3(-0.22, 1.22, 0.50), "left": Vector3(0.16, 0.95, 0.42), "cap": true, "scale": 0.86},
		tell.bind("Wat", "Wat: \"Steady. Steady, Button. It's only the wind. It's only a funny smell. Nobody's going anywhere tonight.\"", "Wat: \"There, see? That's the bell. That's all it was. Good lad.\""))
	_stand("Ives", {"apron": true, "right": Vector3(-0.10, 1.16, 0.34), "left": Vector3(0.14, 1.16, 0.34), "shears": true, "lean": 0.1},
		tell.bind("Ives", "Ives: \"An inch more off the top and then I'm done. That's what I said last night. You can't leave box alone. It KNOWS.\"", "Ives: \"There. That's level. ...No it isn't.\""))
	_stand("Odo", {"robe": true, "hood": true, "left": Vector3(0.05, 1.14, 0.26), "right": Vector3(-0.05, 1.14, 0.26), "lean": 0.18},
		tell.bind("Odo", "Brother Odo: \"...and mend the chapel roof, and forgive Cook, and if it could possibly be somebody else's turn to talk to the king's man. Amen. And the ROOF.\"\n---\nFlick: \"There isn't a roof.\"", "Brother Odo: \"...and thank you for the quiet. I hadn't asked for it. I'd have asked if I'd known you did it.\""))
	if not GameState.flag("kg_jem"):
		_stand("Lottie", {"robe": true, "bun": true, "scale": 0.68, "left": Vector3(0.06, 1.36, 0.20), "right": Vector3(-0.06, 1.36, 0.20)}, func() -> void:
			if follower != null:
				_not_this_one("Lottie")
			elif GameState.flag("kg_jem_seen"):
				_found_him()
			else:
				g.call("say", "Lottie, with her hands over her eyes: \"...ninety-eight. Ninety-nine. A HUNDRED. Coming, Jem, ready or not!\"\n\nShe does not move. She has been about to for a very long time.\n---\nFlick: \"...Somebody ought to find Jem.\""))
		_stand("Jem", {"scale": 0.62, "sit": true, "left": Vector3(0.05, 0.98, 0.24), "right": Vector3(-0.12, 0.60, 0.40), "lean": 0.4}, func() -> void:
			if follower != null:
				_not_this_one("Jem")
				return
			GameState.flags["kg_jem_seen"] = true
			g.call("say", "Jem, in a whisper: \"Shh! She'll never look here. She ALWAYS looks in the fountain first. I've been here AGES.\""))
	_dog()


## The game of hide and seek gets finished.
func _found_him() -> void:
	GameState.flags["kg_jem"] = true
	g.call("say", "You tell her. You feel silly, telling her. You say: he's behind the hedge, with his chin on his knees.\n---\nLottie takes her hands away from her eyes. \"FOUND you!\" she shouts, at the hedge; and somewhere behind it somebody small says a word he must have got from the stables, and laughs, and then they are both laughing.\n---\nAnd then it is only a garden. There is something on the rim of the fountain, where she had put it down so as to count properly: 20 SUNSTONES, tied up in a hair-ribbon.")
	GameState.add_sunstones(20)
	(folk["Lottie"] as KeepEcho).blow_away(0.4)
	(folk["Jem"] as KeepEcho).blow_away(1.0)
	folk.erase("Lottie")
	folk.erase("Jem")
	GameState.save_game()


## An ash dog, asleep on somebody's boot, in a run with the bars down.
func _dog() -> void:
	if GameState.flag("kg_boot"):
		return
	boot = Node3D.new()
	var at: Array = g.get("spots")["boot"]
	boot.position = at[0]
	boot.rotation.y = at[1]
	g.add_child(boot)
	var leather := Mats.toon(Color(0.36, 0.22, 0.13), {"outline": 0.01, "grain": 0.3, "grain_scale": 6.0})
	WorldProps.part(boot, MeshKit.column([[0.0, 0.10, 0.11], [0.08, 0.09, 0.09], [0.38, 0.12, 0.12], [0.36, 0.09, 0.09]], 12), leather, Vector3(0, 0.12, 0), Vector3.ONE, Vector3(0, 0, 1.25))
	WorldProps.part(boot, WorldProps.ball(), leather, Vector3(0.02, 0.15, 0.13), Vector3(0.09, 0.09, 0.16))
	var it := Interactable.new("Take the boot", 2.2, func() -> void:
		if GameState.flag("kg_boot"):
			return
		GameState.flags["kg_boot"] = true
		Sfx.play("pickup", -8.0, 0.8)
		boot.visible = false
		(boot.get_child(boot.get_child_count() - 1) as Interactable).enabled = false
		g.call("say", "You ease it out from under his chin. He lets you. He has been waiting a hundred years for somebody to be cross with him, and he can wait a bit longer.\n---\nIt is a LEFT BOOT, large, well chewed, with COBB burnt into the strap.\n---\nFlick: \"Some poor man is hopping about looking for that.\"")
		GameState.save_game()
		g.call("goal"))
	it.position = Vector3(0, 0.5, 0)
	boot.add_child(it)


# ---------------------------------------------------------------- walking along

func _physics_process(delta: float) -> void:
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember == null or not is_inside_tree():
		return
	if follower != null and is_instance_valid(follower):
		_follow(ember, delta)
	if step() == LAST - 1 and not ending:
		_at_the_gate(ember)


## An echo has no feet to speak of: it drifts after her along the way she took, over gaps and all.
func _follow(ember: EmberPlayer, delta: float) -> void:
	var at: Vector3 = ember.global_position
	if _trail.is_empty() or _trail[_trail.size() - 1].distance_to(at) > 0.6:
		_trail.append(at)
		if _trail.size() > 60:
			_trail.pop_front()
	var away: float = follower.global_position.distance_to(at)
	if away > 45.0:
		follower.global_position = at - ember.global_basis.z * 3.0
		_trail.clear()
		return
	if away > 2.6 and not _trail.is_empty():
		var goal: Vector3 = _trail[0]
		while _trail.size() > 1 and follower.global_position.distance_to(_trail[0]) < 0.5:
			_trail.pop_front()
			goal = _trail[0]
		var d: Vector3 = goal - follower.global_position
		follower.global_position = follower.global_position.move_toward(goal, clampf((away - 1.6) * 3.4, 0.0, 16.0) * delta)
		if Vector2(d.x, d.z).length() > 0.05:
			follower.rotation.y = lerp_angle(follower.rotation.y, atan2(d.x, d.z), 1.0 - exp(-6.0 * delta))
	elif away < 2.6:
		var to: Vector3 = at - follower.global_position
		follower.rotation.y = lerp_angle(follower.rotation.y, atan2(to.x, to.z), 1.0 - exp(-4.0 * delta))
		if ember.is_on_floor():
			follower.global_position.y = lerpf(follower.global_position.y, at.y, 1.0 - exp(-5.0 * delta))
	# speaking to it is only offered when nobody else is near to be spoken to
	var alone := true
	for k: String in folk:
		var e: KeepEcho = folk[k]
		if e != follower and is_instance_valid(e) and e.global_position.distance_to(at) < 5.0:
			alone = false
	follower.inter.enabled = alone


## Speaking to whoever is walking with her: they say again whom they are looking for.
func remind() -> void:
	g.call("say", {"Tam": "Tam Cobb: \"The one who WHISTLES. You'll hear before you see. That's the only good thing about it.\"", "Perrin": "Perrin: \"The one with the BIRDS. She's on watch, mind, so she'll be up something.\"",
		"Bess": "Bess Hollis: \"The one who's always COLD. Look for a brazier.\"", "Dunstan": "Dunstan: \"The new girl. She's on the GATE. The big one, the east one. Where else would a gate be?\""}[follower.who])


# ---------------------------------------------------------------- the gate

func _at_the_gate(ember: EmberPlayer) -> void:
	if follower == null or follower.who != "Dunstan" or prints == Vector3.ZERO:
		return
	if ember.global_position.distance_to(prints) < 9.0 and not _asked_gate and GameState.message_text == "":
		_asked_gate = true
		g.call("say", "Dunstan: \"Where's she gone?\"\n---\nDunstan: \"You can't relieve NOBODY. There's got to be somebody standing there, or it isn't a relief. It's just me, in a gateway.\"\n---\nFlick: \"He needs someone to stand in those footprints. ...Don't look at me. I've got bird feet.\"")
	var flat := Vector2(ember.global_position.x - prints.x, ember.global_position.z - prints.z)
	if _asked_gate and GameState.message_text == "" and flat.length() < 0.55 and ember.is_on_floor() and not ember.frozen and not ember.is_mounted():
		_stand_down(ember)


func _stand_down(ember: EmberPlayer) -> void:
	ending = true
	var yaw: float = g.get("spots")["Gate"][1]
	var d: KeepEcho = follower
	follower = null
	d.inter.enabled = false
	ember.frozen = true
	var tw := create_tween()
	tw.tween_property(ember, "global_position", Vector3(prints.x, ember.global_position.y, prints.z), 0.35)
	tw.parallel().tween_property(ember, "rotation:y", ember.rotation.y + angle_difference(ember.rotation.y, yaw), 0.35)
	tw.parallel().tween_property(d, "global_position", prints - Vector3(sin(yaw), 0, cos(yaw)) * 1.5, 0.8)
	d.rotation.y = yaw
	await tw.finished
	ember.frozen = false
	GameState.flags["kg_watch"] = LAST
	g.call("say", "Your boots go into the prints as if they had been poured there. Your hands know how high the wheel was.\n---\nFlick: \"...Common size, I expect.\"\n---\nDunstan looks at you. It is the first time any of them has looked AT you.\n---\nDunstan: \"There you are. Evening. I relieve you.\"\n---\nDunstan: \"Go and get your supper, love. You've been on a long time.\"")
	GameState.save_game()
	await _quiet()
	Sfx.play("bell", -2.0, 0.55)
	d.blow_away(0.3)
	var wait := 0.9
	for who: String in ["Bess", "Perrin", "Tam"]:
		var e: Variant = folk.get(who)
		if e != null and is_instance_valid(e):
			(e as KeepEcho).blow_away(wait)
			wait += 0.5
		folk.erase(who)
	folk.erase("Dunstan")
	await get_tree().create_timer(1.6).timeout
	Sfx.play("bell", -4.0, 0.55)
	g.call("say", "There is no bell in this place any more. You hear it anyway: the end of the watch, one stroke and then another. High on the west wall somebody finally whistles the fifth note.\n---\nAnd behind you, a long way in, something very heavy lets go of something else.\n---\nFlick: \"That's the great door. I felt it in my FEET. ...Are you all right? You've gone quiet. You're never quiet, I'm quiet.\"")
	g.call("watch_is_off")


func _quiet() -> void:
	while GameState.message_text != "":
		await get_tree().process_frame
