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
const BOARD := "THE EVENING WATCH\n\nNOBODY leaves their post until the next guard is there.\nNEVER hand over a brazier that has gone out.\nNO DOOR in this keep opens until ALL the guards have been relieved. That means the great door too.\n---\nThe names have burned away, but you can still read the sergeant's notes, in order:\n\nCOBB goes first, when he finds his boots. He takes over from the one who WHISTLES.\nHe takes over from the one with the BIRDS.\nShe takes over from the one who is always COLD.\nHe takes over from the NEW GIRL, at the gate."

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
		GameState.show_message("Dunstan: \"Oh, that's wonderful! It's so warm! Thank you, whoever did that.\"")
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
			return "A grey guard is whistling the same four notes, again and again.\n---\nPerrin: \"My feet hurt. What's for dinner tonight? I hope it isn't turnips again.\""
		"Bess":
			return "A grey guard is holding out her hand, and real jackdaws come down to her.\n---\nBess Hollis: \"This one is called Admiral, and that one is Soup. Please don't tell the sergeant that I give them my bread.\""
		"Dunstan":
			if not GameState.flag("kg_brazier"):
				return "A grey guard is holding his hands out over a brazier, but there is no fire in it.\n---\nDunstan: \"It's gone out again. I'm so cold. I know it's August, but I'm always cold.\""
			return "Dunstan: \"That's much better. Now I can stay here all night.\""
	return ""


func _on_post(who: String) -> String:
	match who:
		"Tam":
			return "Tam Cobb: \"I have both of my boots on, and I'm on time! I wish somebody was up here to see it.\""
		"Perrin":
			return "Perrin: \"I don't mind being high up. But those birds keep staring at me.\"\n\n(The jackdaws are looking at him.)"
		"Bess":
			return "Bess Hollis: \"He never told me there was a fire down here! I would have come down much sooner.\""
	return ""


## She has listened to whoever is free to go. They come along.
func _set_off(who: String) -> void:
	match who:
		"Tam":
			if not GameState.flag("kg_boot"):
				g.call("say", "A grey guard is sitting on a bed. He has one boot on, and he is looking for the other.\n---\nTam Cobb: \"I'm going to be late! It was here this morning. I bet the dog took my boot again.\"\n---\nTam Cobb: \"I can't go on duty with only one boot.\"" + ("" if GameState.flag("kg_tam") else "\n---\nFlick: \"He can't see us, can he? I think he's still in that evening, a hundred years ago. All of them are.\""))
				GameState.flags["kg_tam"] = true
				g.call("goal")
				return
			g.call("say", "You put the boot down next to his foot. He does not see you, but he sees the boot.\n---\nTam Cobb: \"There it is! Now I won't be late!\" He puts it on and stands up.\n---\nTam Cobb: \"All right, I have to go to the one who WHISTLES. You go first, and I'll follow you. It's dark on those stairs.\"")
			_swap_body("Tam", {"helm": true, "right": Vector3(-0.32, 1.05, 0.18), "spear": true})
		"Perrin":
			g.call("say", "Perrin: \"Now I have to take over from the one with the BIRDS. If nobody goes, she'll stay up there all night. You go first, and I'll follow you.\"")
		"Bess":
			g.call("say", "Bess Hollis: \"I have to take over from the one who's always COLD. Look for a brazier. That's where he'll be.\"")
		"Dunstan":
			g.call("say", "Dunstan: \"Now only the gate is left. There's a new girl there, with red hair and armor that doesn't fit her. She's been there for hours, and I don't think anyone has told her she can stop.\"\n---\nDunstan: \"I don't even know her name. I wanted to ask her tomorrow.\"")
	follower = folk[who]
	_trail.clear()
	g.call("goal")


func _swap_body(who: String, look: Dictionary) -> void:
	var e: KeepEcho = folk[who]
	e.body.mesh = KeepEcho.shape(look)


## The right guard, brought to the right post.
func _relieve(who: String) -> void:
	if who == "Dunstan" and not GameState.flag("kg_brazier"):
		g.call("say", "Dunstan: \"Are you taking over from me? I can't go yet. Look, the fire is out, and I'm not allowed to hand over a COLD BRAZIER. It says so on the board.\"\n---\nBess Hollis: \"He's right, it does.\"")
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
			g.call("say", "Tam Cobb: \"I'm here to relieve you.\"\n---\nPerrin: \"Finally! Is it turnips?\"\n---\nTam Cobb: \"Yes, it's turnips.\"\n---\nPerrin stops whistling. He looks at the stairs, and he gets ready to go.")
		"Bess":
			g.call("say", "Perrin: \"I'm here to relieve you. Come on, the birds have had enough.\"\n---\nBess Hollis: \"They're always hungry. Tell Soup I'll be back in the morning, all right?\"")
		"Dunstan":
			g.call("say", "Bess Hollis: \"I'm here to relieve you. Go and get warm.\"\n---\nDunstan: \"I'm finally warm, and now I have to go!\"")
	GameState.toast("Posts relieved: %d of 4" % step())
	GameState.save_game()
	g.call("goal")


const OTHERS := {
	"Cook": "Cook Marl: \"I'm not a guard, dear. I'm making the soup.\"",
	"Nan": "Nan Rudge: \"Yes, I have birds. I have eleven hens and a rooster. But I'm not a guard.\"",
	"Wat": "Wat: \"Shh, please be quiet. This horse gets scared when he sees a helmet.\"",
	"Ives": "Ives: \"The guards are up on the walls. I hope they're not stepping on my flowers.\"",
	"Odo": "Brother Odo: \"I'm not a guard, my child. I'm only praying.\"",
	"Lottie": "Lottie: \"You're not Jem! Please go away, I'm trying to count.\"",
	"Jem": "Jem: \"SHHH.\"",
}


func _not_this_one(who: String) -> void:
	var line: String = OTHERS.get(who, _alone(who) if ORDER.find(who) > step() else _on_post(who))
	var f: String = follower.who
	var no: String = {"Tam": "Tam Cobb: \"No, that's not the one. Mine WHISTLES.\"", "Perrin": "Perrin: \"No, that's not her. Mine is up high, and there are birds all around her.\"",
		"Bess": "Bess Hollis: \"No, that's not him. Mine is always cold.\"", "Dunstan": "Dunstan: \"No, not here. I'm looking for the new girl, at the GATE.\""}[f]
	_wrong += 1
	if _wrong == 2:
		no += "\n---\nFlick: \"There's a board outside the barracks with the right order on it. We could go and read it again.\""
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
		tell.bind("Cook", "Cook Marl: \"The soup needs more salt. Or maybe something else. I can't get it right tonight.\"", "Cook Marl: \"Was that the bell? Then they'll all be hungry. Dinner's ready! It's turnip soup!\""))
	_stand("Nan", {"robe": true, "bun": true, "right": Vector3(-0.30, 0.92, 0.30), "left": Vector3(0.24, 0.90, 0.16), "pail": true},
		tell.bind("Nan", "Nan Rudge: \"Nine, ten, eleven. That's all of them, and the rooster too. In you go, my dears, it's getting late.\"", "Nan Rudge: \"Listen to how quiet it is now. All my hens are asleep.\""))
	_stand("Wat", {"right": Vector3(-0.22, 1.22, 0.50), "left": Vector3(0.16, 0.95, 0.42), "cap": true, "scale": 0.86},
		tell.bind("Wat", "Wat: \"Easy, Button, easy. It's only the wind. There's nothing to be afraid of. I'm here.\"", "Wat: \"Did you hear that? It was only the bell. Good boy, Button.\""))
	_stand("Ives", {"apron": true, "right": Vector3(-0.10, 1.16, 0.34), "left": Vector3(0.14, 1.16, 0.34), "shears": true, "lean": 0.1},
		tell.bind("Ives", "Ives: \"I'll just cut a little bit more off this hedge, and then I'll stop. I said that last night, too.\"", "Ives: \"There, it's finished. It looks good, doesn't it?\""))
	_stand("Odo", {"robe": true, "hood": true, "left": Vector3(0.05, 1.14, 0.26), "right": Vector3(-0.05, 1.14, 0.26), "lean": 0.18},
		tell.bind("Odo", "Brother Odo: \"And please help us to repair the chapel roof, because it's going to rain. Amen.\"\n---\nFlick: \"There isn't any roof left.\"", "Brother Odo: \"And thank you for this quiet evening. I didn't know how much I needed it.\""))
	if not GameState.flag("kg_jem"):
		_stand("Lottie", {"robe": true, "bun": true, "scale": 0.68, "left": Vector3(0.06, 1.36, 0.20), "right": Vector3(-0.06, 1.36, 0.20)}, func() -> void:
			if follower != null:
				_not_this_one("Lottie")
			elif GameState.flag("kg_jem_seen"):
				_found_him()
			else:
				g.call("say", "Lottie, with her hands over her eyes: \"Ninety-eight, ninety-nine, A HUNDRED! I'm coming, Jem!\"\n\nBut she does not move.\n---\nFlick: \"She's been counting for a hundred years. I think we should find Jem for her.\""))
		_stand("Jem", {"scale": 0.62, "sit": true, "left": Vector3(0.05, 0.98, 0.24), "right": Vector3(-0.12, 0.60, 0.40), "lean": 0.4}, func() -> void:
			if follower != null:
				_not_this_one("Jem")
				return
			GameState.flags["kg_jem_seen"] = true
			g.call("say", "Jem, in a whisper: \"Shh! She'll never find me here. She always looks in the fountain first.\""))
	_dog()


## The game of hide and seek gets finished.
func _found_him() -> void:
	GameState.flags["kg_jem"] = true
	g.call("say", "You tell her that Jem is behind the hedge.\n---\nLottie takes her hands away from her eyes. \"FOUND you!\" she shouts. Someone behind the hedge starts to laugh, and then she laughs too.\n---\nThen the two children are gone. On the edge of the fountain you find a hair ribbon with 20 SUNSTONES tied up in it.")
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
		g.call("say", "You carefully take the boot from the dog. He does not mind.\n---\nIt is a LEFT BOOT with a lot of tooth marks. There is a name on it: COBB.\n---\nFlick: \"Somebody must be looking for that! Let's find Cobb.\"")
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
	g.call("say", {"Tam": "Tam Cobb: \"I have to go to the one who WHISTLES. You'll hear him before you see him.\"", "Perrin": "Perrin: \"I have to go to the one with the BIRDS. She'll be somewhere high up.\"",
		"Bess": "Bess Hollis: \"I have to go to the one who's always COLD. Look for a brazier.\"", "Dunstan": "Dunstan: \"I have to go to the new girl. She's at the GATE, the big one in the east.\""}[follower.who])


# ---------------------------------------------------------------- the gate

func _at_the_gate(ember: EmberPlayer) -> void:
	if follower == null or follower.who != "Dunstan" or prints == Vector3.ZERO:
		return
	if ember.global_position.distance_to(prints) < 9.0 and not _asked_gate and GameState.message_text == "":
		_asked_gate = true
		g.call("say", "Dunstan: \"Where is she?\"\n---\nDunstan: \"I can't relieve NOBODY. Someone has to be standing here, or it doesn't count.\"\n---\nFlick: \"Somebody has to stand in those boot prints. My feet are too small. What about yours?\"")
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
	g.call("say", "Your boots fit into the prints perfectly. You put your hands up, and you know just where the wheel was.\n---\nFlick: \"Ember, how did you know that?\"\n---\nDunstan looks at you. None of the others could see you, but he can.\n---\nDunstan: \"There you are. Good evening. I relieve you.\"\n---\nDunstan: \"You've been here for such a long time. Go and get some dinner, love.\"")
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
	g.call("say", "There is no bell here anymore, but you can hear it ring. The evening watch is over. High up on the wall, someone whistles the last note of the song.\n---\nBehind you, something very heavy opens.\n---\nFlick: \"That was the great door! Are you all right, Ember? You're so quiet.\"")
	g.call("watch_is_off")


func _quiet() -> void:
	while GameState.message_text != "":
		await get_tree().process_frame
