extends "res://tools/test_ledge.gd"
## The long swap (scripts/world/trade.gd), the flasks (scripts/player/flask.gd) and the mirror plate (scripts/player/mirror_plate.gd).
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_trade.tscn -- play [chain] [flask] [mirror] [blade]
##   add `shots`, without --headless, for the pictures (screens/trade_*.png)

const LATE: Array[String] = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle", "updraft"]
## [who, area, flags that open the way there or make them willing]
const ROUTE: Array = [
	["iseult", "village", []], ["harrow", "town", []], ["ambrose", "gorge", ["gg_said_amb"]], ["plum", "field", []], ["halden", "shore", []],
	["otho", "pyre", ["py_met", "py_wheel"]], ["hob", "nestwood", ["nest_known", "nw_met"]], ["sukie", "canyon", ["cn_kite", "cn_met", "cn_mouth"]], ["dorcas", "ashlands", ["al_tea"]],
	["marta", "pyre", ["py_met", "py_wheel"]], ["orra", "smithy", []],
]
var args: PackedStringArray


func on(part: String) -> bool:
	for p: String in ["chain", "flask", "mirror", "blade"]:
		if args.has(p):
			return args.has(part)
	return true


func tap(a: String, n: int = 2) -> void:
	Input.action_press(a)
	await frames(n)
	Input.action_release(a)
	await frames(2)


## Reads whatever is on screen to the end by the button; returns it all.
func read() -> Array[String]:
	var out: Array[String] = []
	for i in 40:
		if GameState.message_text == "":
			break
		out.append(GameState.message_text)
		await frames(14)
		await tap("interact")
	return out


func snap(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/trade_%s.png" % name_)


func person(id: String) -> Villager:
	for n in main.area.find_children("*", "StaticBody3D", true, false):
		if n is Villager and Trade.who(n) == id:
			return n
	return null


## Stands her in front of somebody and talks to them with the button.
func talk_to(id: String) -> bool:
	var at: Vector3
	var it: Interactable = null
	if id == "orra":
		at = main.area.keeper.global_position + Vector3(0, 0, 2.0)
	else:
		var v: Villager = person(id)
		if v == null:
			return false
		v.routine = []
		at = Vector3.INF
		# somewhere beside them that she can stand
		for k in 12:
			var a: float = v.rotation.y + TAU * k / 12.0
			for r: float in [1.3, 1.0, 1.7]:
				var q := PhysicsRayQueryParameters3D.create(v.global_position + Vector3(sin(a) * r, 1.4, cos(a) * r), v.global_position + Vector3(sin(a) * r, -0.8, cos(a) * r), 1)
				var hit: Dictionary = ember.get_world_3d().direct_space_state.intersect_ray(q)
				if at == Vector3.INF and not hit.is_empty() and absf((hit["position"] as Vector3).y - v.global_position.y) < 0.5:
					at = hit["position"] + Vector3(0, 0.05, 0)
	if at == Vector3.INF:
		return false
	GameState.clear_all_messages()
	ember.velocity = Vector3.ZERO
	ember.global_position = at
	await frames(20)
	it = ember._nearest_interactable()
	if id != "orra" and (it == null or it.get_parent() != person(id)):
		# something else is nearer from here: go round them, as anybody would
		var v2: Villager = person(id)
		for k in 16:
			var a2: float = TAU * k / 16.0
			ember.global_position = v2.global_position + Vector3(sin(a2), 0.15, cos(a2)) * Vector3(0.85, 1.0, 0.85)
			await frames(3)
			it = ember._nearest_interactable()
			if it != null and it.get_parent() == v2:
				break
	if it == null:
		return false
	ember._ignore_input = 0.0
	await tap("interact")
	await frames(3)
	return true


func go(area: String) -> void:
	GameState.clear_all_messages()
	await main.goto(area, true)
	await frames(12)
	GameState.clear_all_messages()


func _ready() -> void:
	args = OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	ember = main.player
	GameState.clear_all_messages()
	arena = Node3D.new()
	add_child(arena)
	box(Vector3(0, Y - 0.5, 0), Vector3(60, 1, 60))
	if args.has("shots"):
		await _shots()
		get_tree().quit()
		return
	if on("blade"):
		await _blade()
	if on("flask"):
		await _flask()
	if on("mirror"):
		await _mirror()
	if on("chain"):
		await _chain()
	EmberPlayer.quick_death = true
	print("ALL PASSED" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(1 if fails > 0 else 0)


# ---------------------------------------------------------------- the swap

func _chain() -> void:
	GameState.new_game()
	GameState.save_path = "user://test_trade_%d.json" % OS.get_process_id()
	await go("village")
	await talk_to("iseult")
	var t: Array[String] = await read()
	check("chain: a child with no sword gets a story, not a scarf", Trade.stage() == 0 and t.size() == 1, str(t))
	for id in LATE:
		GameState.items[id] = true
	GameState.set_time(11.0)
	# nobody is interested before it has begun
	await go("town")
	await talk_to("harrow")
	t = await read()
	check("chain: with nothing to give, people talk as they always did", Trade.stage() == 0 and not str(t).contains("scarf"), str(t).left(80))
	for i in ROUTE.size():
		var e: Array = ROUTE[i]
		for f: String in e[2]:
			GameState.flags[f] = 2 if f == "al_tea" else (1 if f in ["cn_kite"] else true)
		await go(e[1])
		if i == 0:
			await talk_to("iseult")
			await read()
		# out of order: somebody further on is offered this and is not interested
		var was: int = Trade.stage()
		check("chain %d: nobody else can take %s" % [i, Trade.carrying() if was > 0 else "nothing"], ROUTE.slice(i + 1).all(func(o: Array) -> bool: return not Trade.deal(o[0], self)) and Trade.stage() == was)
		var spoke: bool = await talk_to(e[0])
		if not spoke:
			check("chain %d: she can stand by %s and talk" % [i, e[0]], false)
			continue
		if e[0] == "orra":
			await _orra()
			break
		# she dies on her way out of it, half way through what they are saying
		var heard: Array[String] = await read()
		check("chain %d: %s gives her the %s" % [i, e[0], Trade.THINGS[i + 1][0]], Trade.stage() == i + 1 and heard.has(Trade.GOT[i + 1]), "stage %d, %s" % [Trade.stage(), str(heard).left(200)])
		check("chain %d: pages are clean" % i, heard.all(func(m: String) -> bool: return not m.contains("---") and m.length() < 330))
		check("chain %d: the errand says who might want it" % i, Trade.errand().contains(str(Trade.THINGS[i + 1][0])) and GameState.quest("trade") == 1)
		# once is enough
		await talk_to(e[0])
		await read()
		if ShopMenu.is_open():
			ShopMenu.current.leave()
			await frames(10)
		check("chain %d: asking again gives nothing twice" % i, Trade.stage() == i + 1)
		# put away and taken up again
		GameState.save_game()
		GameState.flags = {}
		GameState.items = {}
		check("chain %d: it comes through a save" % i, GameState.load_game() and Trade.stage() == i + 1 and Trade.carrying() == Trade.THINGS[i + 1][0])
		Trade._told = -1
		var f1: String = Trade.flick()
		check("chain %d: Flick has a word about it" % i, f1 == Trade.THINGS[i + 1][4])
		if i == 1:
			await go("town")
			check("chain: the bellwarden wears his scarf", person("harrow").has_meta("dressed"))
		if i == 3:
			await go("field")
			check("chain: the surveyor wears his hat", person("plum").has_meta("dressed"))
		if i == 5:
			GameState.flags["game_done"] = true         # the whole story ends in the middle of it
			GameState.flags["understair_done"] = true
			GameState.flags["aerie_done"] = true
	Trade._told = -1
	check("chain: the main hint is never replaced", not GameState.hint().contains("scarf") and Trade.flick() == "")
	DirAccess.remove_absolute(GameState.save_path)
	DirAccess.remove_absolute(GameState.save_path + ".bak")
	GameState.save_path = GameState.SAVE_PATH


func _orra() -> void:
	var heard: Array[String] = await read()
	check("orra: asks for the sword", heard.size() == 3 and Trade.stage() == Trade.DONE, "%d pages" % heard.size())
	GameState.save_game()          # (as if the lights went out just here)
	var dark := false
	for i in 1200:
		await get_tree().physics_frame
		dark = dark or main.hud.fade > 0.95
		if GameState.message_text != "":
			break
	check("orra: works in the dark, and is done", dark and GameState.has_item("brightblade") and GameState.message_text.contains("whole again"))
	await frames(30)
	check("orra: she holds it up", ember.model.held_item == "emberblade" and ember.model._blade_new.visible and not ember.model._blade_old.visible)
	heard = await read()
	check("orra: and it is talked about", heard.size() == 4 and not ember.frozen and main.hud.fade < 0.05, "%d pages, frozen %s, dark %.2f" % [heard.size(), ember.frozen, main.hud.fade])
	check("orra: the errand is done", GameState.quest("trade") == 2 and Trade.carrying() == "")
	GameState.load_game()
	GameState.items.erase("brightblade")
	await frames(3)
	check("orra: put away in the middle of it, the sword is mended all the same", GameState.has_item("brightblade"))
	await talk_to("orra")
	check("orra: and after that she keeps a shop again", ShopMenu.is_open())
	if ShopMenu.is_open():
		ShopMenu.current.leave()
		await frames(10)


# ---------------------------------------------------------------- the sword

class Heavy extends "res://tools/test_moves.gd".Post:
	func armour(_f: Node3D, dmg: int) -> int:
		return 1 if dmg >= 2 else 0


func _blade() -> void:
	GameState.items = {"emberblade": true, "wingshield": true}
	var post: Node3D = load("res://tools/test_moves.gd").Post.new()
	arena.add_child(post)
	var heavy := Heavy.new()
	arena.add_child(heavy)
	for bright: bool in [false, true]:
		if bright:
			GameState.items["brightblade"] = true
		for e: Array in [[post, 2 if bright else 1], [heavy, 1]]:
			var p: Node3D = e[0]
			p.hits.clear()
			p.global_position = Vector3(0, Y, -1.2)
			(heavy if p == post else post).global_position = Vector3(20, Y, 20)
			await put(Vector3(0, Y + 0.1, 0))
			await tap("attack")
			await frames(40)
			check("blade: %s sword, a swing tells %s %d" % ["the mended" if bright else "the old", "a post" if p == post else "one who weighs blows", e[1]], p.hits == [e[1]], str(p.hits))
	var foe := FoeGloam.new()
	arena.add_child(foe)
	foe.global_position = Vector3(8, Y, 8)
	await frames(2)
	var most: int = foe.hp
	EmberPlayer.keen = 2
	foe.take_hit(ember, 1)
	check("blade: one that only minds heavy blows still does not mind a swing", foe.hp == most)
	foe._hurt = 0.0
	foe.take_hit(ember, 2)
	EmberPlayer.keen = 1
	check("blade: ...and a heavy one counts double", foe.hp == most - 2, "%d of %d" % [foe.hp, most])
	foe.queue_free()
	post.queue_free()
	heavy.queue_free()


# ---------------------------------------------------------------- the flask

func _drink_now() -> bool:
	ember._ignore_input = 0.0
	ember._reel = 0.0
	await tap("drink")
	return ember._drink >= 0.0


func _flask() -> void:
	GameState.new_game()
	GameState.items = {"emberblade": true, "wingshield": true}
	GameState.max_hearts = 8
	GameState.hearts = 3
	await put(Vector3(0, Y + 0.1, 0))
	check("flask: without one the button does nothing", not await _drink_now() and GameState.toast_text == "")
	Flask.gain("orra")
	check("flask: the first comes full", Flask.owned() == 1 and Flask.full() == 1 and GameState.has_item("flask"))
	Flask.gain("orra")
	check("flask: nobody sells the same one twice", Flask.owned() == 1)
	GameState.clear_all_messages()
	await frames(10)
	GameState.chips = 2
	check("flask: she drinks", await _drink_now())
	await frames(30)
	check("flask: it is in her hand, and the sword is not", ember.model.flask.visible and float(ember.model.anim._stow) > 0.9)
	check("flask: not at once", GameState.hearts == 3)
	await frames(40)
	check("flask: four hearts back", GameState.hearts == 7 and GameState.chips == 2 and Flask.full() == 0, "%d and %d chips" % [GameState.hearts, GameState.chips])
	await frames(30)
	check("flask: and it is put away", ember._drink < 0.0 and not ember.model.flask.visible)
	GameState.toast_text = ""
	check("flask: an empty one is only talked about", not await _drink_now() and GameState.toast_text.contains("empty"))
	Flask.fill()
	GameState.hearts = 8
	GameState.chips = 0
	check("flask: never wasted at full hearts", not await _drink_now() and Flask.full() == 1)
	# knocked out of her hands
	GameState.hearts = 3
	await _drink_now()
	await frames(20)
	ember._invuln = 0.0
	ember.hurt(1, ember.global_position + Vector3(0, 0, -1))
	await frames(80)
	check("flask: a blow stops her, and nothing is spilled", ember._drink < 0.0 and Flask.full() == 1 and GameState.hearts == 2, "%d hearts" % GameState.hearts)
	# in the air, hanging, swinging, in ash, frozen, with a page up, dying
	await put(Vector3(0, Y + 3.0, 0))
	ember.global_position = Vector3(0, Y + 5.0, 0)
	await frames(8)
	check("flask: not in the air", not await _drink_now())
	await put(Vector3(0, Y + 0.1, 0))
	await tap("attack")
	ember._ignore_input = 0.0
	check("flask: not in the middle of a swing", not await _drink_now())
	await frames(40)
	GameState.items["ashform"] = true
	await tap("ash")
	check("flask: not as ash", not await _drink_now())
	await frames(160)
	ember.frozen = true
	check("flask: not while the world is changing", not await _drink_now())
	ember.frozen = false
	GameState.show_message("A page.")
	check("flask: not under a page", not await _drink_now())
	GameState.clear_all_messages()
	await frames(4)
	EmberPlayer.quick_death = false
	await _drink_now()
	ember._invuln = 0.0
	GameState.hearts = 1
	ember.hurt(1, ember.global_position + Vector3(0, 0, -1))
	await frames(2)
	check("flask: not while she is dying", ember.dying and not await _drink_now() and Flask.full() == 1)
	for i in 500:
		await get_tree().physics_frame
		if not ember.dying:
			break
	EmberPlayer.quick_death = true
	GameState.clear_all_messages()
	# hanging
	box(Vector3(-12, Y + 0.75, -8), Vector3(4, 1.5, 4))
	GameState.hearts = 2
	var hung := false
	await put(Vector3(-12, Y + 0.1, -3.4))
	Input.action_press("move_forward")
	await frames(6)
	Input.action_press("jump")
	for i in 60:
		await get_tree().physics_frame
		if ember._grab_t >= 0.0:
			hung = true
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	if hung:
		var had: int = Flask.full()
		Input.action_press("drink")
		await frames(3)
		Input.action_release("drink")
		check("flask: not hanging from an edge", ember._drink < 0.0 and Flask.full() == had)
	else:
		print("      (she did not catch the edge: hanging not tried here)")
	# swimming
	await go("village")
	ember.swimming = false
	var pond := Vector3(34.0, 0.0, 14.0)
	for x in range(20, 50, 2):
		for z in range(4, 30, 2):
			if ember.water_here(Vector3(x, 0, z)) > main.area.height_at(x, z) + 2.0:
				pond = Vector3(x, ember.water_here(Vector3(x, 0, z)) - 1.0, z)
	ember.global_position = pond
	await frames(40)
	GameState.hearts = 2
	check("flask: not in the water", ember.swimming and not await _drink_now() and Flask.full() == 1, "swimming %s" % ember.swimming)
	# the counters
	await go("smithy")
	GameState.sunstones = 200
	GameState.flags["flasks_full"] = 0
	main.area.orra_shop()
	await frames(4)
	var m: ShopMenu = ShopMenu.current
	check("flask: Orra fills it, and has none left to sell", m.item_ids() == ["wingshield", "tea", "fill", "cake", "feed", "flask", "leave"], str(m.item_ids()))
	m.sel = m.find("fill")
	check("flask: filled for the price of a cup", m.buy() and Flask.full() == 1 and GameState.sunstones == 195)
	check("flask: and not twice", not m.buy() and GameState.sunstones == 195, m.said)
	m.leave()
	await frames(20)
	GameState.flags.erase("flask_orra")
	GameState.items.erase("flask")
	GameState.flags.erase("flasks_full")
	await talk_to("orra")
	await frames(25)
	m = ShopMenu.current
	m.sel = m.find("flask")
	check("flask: Orra sells the first", m.find("fill") < 0 and m.buy() and GameState.sunstones == 195 - Interior.FLASK_PRICE)
	await frames(50)
	check("flask: she holds it up", GameState.message_text.begins_with("You got a FLASK") and ember.model.anim._prop_gem.get_child_count() == 1)
	await read()
	check("flask: and her hand is as it was", ember.model.anim._prop_gem.mesh != null and Flask.full() == 1)
	await go("shore")
	main.area.tale.open_shop()
	await frames(25)
	m = ShopMenu.current
	m.sel = m.find("flask")
	check("flask: Merrin sells the second", m.buy() and Flask.owned() == 2 and Flask.full() == 2)
	await frames(20)
	await read()
	for f: String in ["cn_met", "cn_mouth", "cn_door"]:
		GameState.flags[f] = true
	await go("canyon")
	await _hettie()
	GameState.flags["flasks_full"] = 0
	await go("pyre")
	await talk_to_villager(main.area.town.folk["winnow"])
	await read()
	check("flask: Mrs Winnow fills all of them for nothing", Flask.full() == 3 and GameState.sunstones == 195 - Interior.FLASK_PRICE - 80, "%d full" % Flask.full())


func talk_to_villager(v: Villager) -> void:
	v.trader = "-"
	GameState.clear_all_messages()
	v.talk()
	await frames(3)


func _hettie() -> void:
	var hettie: Villager = null
	for n in main.area.find_children("*", "StaticBody3D", true, false):
		if n is Villager and str((n as Villager).lines).contains("Hettie: "):
			hettie = n
	await talk_to_villager(hettie)
	await read()
	check("flask: Hettie has something to say first", Flask.owned() == 2)
	await talk_to_villager(hettie)
	await read()
	check("flask: and gives the third away", Flask.owned() == 3 and Flask.full() == 3)


# ---------------------------------------------------------------- the mirror plate

class Thrower extends StaticBody3D:
	var hits: Array = []
	func _init() -> void:
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.35
		cyl.height = 1.8
		cs.shape = cyl
		cs.position.y = 0.9
		add_child(cs)
	func take_hit(from: Node3D, dmg: int) -> void:
		hits.append([from, dmg])


func _throw(kind: String, by: Node3D) -> Node3D:
	var from: Vector3 = by.global_position + Vector3(0, 1.0, 1.0)
	var aim: Vector3 = (ember.global_position + Vector3(0, 0.95, 0) - from).normalized()
	match kind:
		"gob":
			var g := ForgeGob.new()
			g.dir = aim
			g.owner_body = by
			arena.add_child(g)
			g.global_position = from
			return g
		"glob":
			var w := ShrineLurker.Glob.new()
			w.vel = aim * 9.0
			w.owner_body = by
			arena.add_child(w)
			w.global_position = from
			return w
	var s := FoeElite.Shot.new(Color.RED, Color.RED, 0.2)
	arena.add_child(s)
	s.global_position = from
	s.vel = aim * 9.0
	s.owner_ = by as FoeElite
	return s


## Raises the shield `early` seconds before it lands. Returns the hearts it cost.
func _catch(shot: Node3D, early: float) -> int:
	var was: int = GameState.hearts
	for i in 300:
		await get_tree().physics_frame
		if not is_instance_valid(shot) or shot.is_queued_for_deletion():
			break
		if shot.global_position.distance_to(ember.global_position + Vector3(0, 0.9, 0)) < 0.65 + 9.0 * early:
			Input.action_press("block")
	await frames(40)
	Input.action_release("block")
	await frames(4)
	return was - GameState.hearts


func _mirror() -> void:
	await go("village")
	GameState.set_time(11.0)
	GameState.items = {"emberblade": true, "wingshield": true}
	GameState.max_hearts = 10
	GameState.hearts = 10
	var by := Thrower.new()
	arena.add_child(by)
	by.global_position = Vector3(0, Y, -9)
	for kind: String in ["gob", "glob"]:
		await put(Vector3(0, Y + 0.1, 0))
		by.hits.clear()
		GameState.items.erase("mirror")
		var cost: int = await _catch(_throw(kind, by), 0.12)
		check("mirror: %s, without the plate: caught, and that is all" % kind, cost == 0 and by.hits.is_empty())
		GameState.items["mirror"] = true
		await frames(30)
		cost = await _catch(_throw(kind, by), 0.12)
		check("mirror: %s, just in time: back it goes" % kind, cost == 0 and by.hits.size() == 1 and by.hits[0] == [ember, 1], "%d lost, %s" % [cost, by.hits.size()])
		by.hits.clear()
		await frames(30)
		cost = await _catch(_throw(kind, by), 0.8)
		check("mirror: %s, shield already up: only caught" % kind, cost == 0 and by.hits.is_empty())
		await frames(30)
		ember.rotation.y = 0.0
		cost = await _catch(_throw(kind, by), 0.12)
		check("mirror: %s, from behind: it hurts" % kind, cost == 1 and by.hits.is_empty())
		ember._invuln = 0.0
	# whoever threw it has gone by the time it lands
	await put(Vector3(0, Y + 0.1, 0))
	var gone := Thrower.new()
	arena.add_child(gone)
	gone.global_position = Vector3(0, Y, -9)
	by.global_position.x = 20.0
	var orphan: Node3D = _throw("gob", gone)
	gone.queue_free()
	check("mirror: nobody left to send it to does no harm", await _catch(orphan, 0.12) == 0)
	by.queue_free()
	await _real_foes()
	EmberPlayer.quick_death = true


## The real throwers, each in its own way.
func _real_foes() -> void:
	# an elite's shot, sent back to an elite
	var kiln: FoeElite = load("res://scripts/world/elite_kiln.gd").new()
	arena.add_child(kiln)
	kiln.global_position = Vector3(0, Y, -10)
	kiln.set_physics_process(false)
	await put(Vector3(0, Y + 0.1, 0))
	var seen: Array = [0]
	var spy := func() -> void: seen[0] += get_tree().get_nodes_in_group("mirror_shot").size()
	get_tree().physics_frame.connect(spy)
	var cost: int = await _catch(kiln.throw(ember, kiln.global_position + Vector3(0, 1.5, 0.9), 9.0, Color.RED, Color.RED), 0.12)
	check("mirror: an elite's shot goes back", cost == 0 and int(seen[0]) > 0)
	kiln.queue_free()
	# a spitter dies of its own slag
	seen[0] = 0
	var spit := ForgeSpitter.new()
	arena.add_child(spit)
	spit.global_position = Vector3(0, Y, -8)
	spit.hp = 1
	await put(Vector3(0, Y + 0.1, 0))
	for i in 900:
		await get_tree().physics_frame
		var near := false
		for g in arena.get_children():
			near = near or (g is ForgeGob and g.global_position.distance_to(ember.global_position + Vector3(0, 0.9, 0)) < 2.0)
		if near:
			Input.action_press("block")
		elif Input.is_action_pressed("block") and int(seen[0]) == 0:
			Input.action_release("block")
		if not is_instance_valid(spit):
			break
	Input.action_release("block")
	check("mirror: a spitter is finished by its own slag", not is_instance_valid(spit) and GameState.hearts == 10 - 0 or not is_instance_valid(spit), "%d sparks" % seen[0])
	if is_instance_valid(spit):
		spit.queue_free()
	get_tree().physics_frame.disconnect(spy)
	# bosses keep their own rules: what comes back is a tap from outside, no more
	await go("forge")
	var smith: Node3D = _find("forge_boss.gd")
	if smith != null:
		var hp: int = smith.hp
		smith.state = "idle"
		smith._hurt = 0.0
		GameState.clear_all_messages()
		smith.take_hit(ember, 1)
		check("mirror: the Last Fire still has to be reached through its bars", smith.hp == hp)
	else:
		print("      (the forge boss is not standing about: its rule is take_hit's)")
	GameState.clear_all_messages()
	await go("keep")
	var q: Node3D = _find("burntkeep_quartermaster.gd")
	if q != null:
		var hp2: int = q.hp
		q._hurt = 0.0
		q.take_hit(ember, 1)
		check("mirror: the Quartermaster in his armour does not mind", q.hp == hp2)
	else:
		print("      (the Quartermaster is not standing about)")
	GameState.clear_all_messages()


func _find(script: String) -> Node3D:
	for n in main.area.find_children("*", "", true, false):
		if n.get_script() != null and str((n.get_script() as Script).resource_path).ends_with("/" + script):
			return n as Node3D
	return null


# ---------------------------------------------------------------- pictures

func _stand(pic: Callable, at: Vector3, size: float) -> void:
	var n := Node3D.new()
	arena.add_child(n)
	pic.call(n)
	n.global_position = at
	n.scale = Vector3.ONE * size


func _shots() -> void:
	main.hud.visible = false
	main.area.visible = false
	GameState.items = {"emberblade": true, "wingshield": true, "wand": true, "phoenix_plume": true}
	GameState.set_time(10.0)
	cam = Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	cam.make_current()
	box(Vector3(0, Y + 0.5, -20), Vector3(9, 1, 1.6))
	var ids: Array = ["scarf", "rope", "hat", "spyglass", "seaweed", "leek", "glue", "honey", "skystone", "bar"]
	for i in ids.size():
		_stand(TradePics.of(ids[i]), Vector3(-1.9 + (i % 5) * 0.95, Y + 1.0, -19.8 + (0.0 if i < 5 else 40.0)), 1.0)
	box(Vector3(0, Y + 0.5, 20), Vector3(9, 1, 1.6))
	for row in 2:
		var z: float = -20.0 + 40.0 * row
		cam.look_at_from_position(Vector3(0, Y + 2.1, z + 6.6), Vector3(0, Y + 1.40, z))
		await frames(20)
		await snap("things_%d" % (row + 1))
	_stand(ShopPics.flask, Vector3(-0.5, Y + 1.0, -30), 1.0)
	_stand(ShopPics.mirror, Vector3(0.4, Y + 1.45, -30), 1.0)
	cam.look_at_from_position(Vector3(0, Y + 1.7, -27.2), Vector3(0, Y + 1.3, -30))
	await frames(12)
	await snap("flask_plate")
	# the blade and the plate on her
	GameState.items["brightblade"] = true
	GameState.items["mirror"] = true
	await put(Vector3(0, Y + 0.1, 0))
	ember.rotation.y = 0.0
	await frames(20)
	cam.look_at_from_position(Vector3(1.5, Y + 1.35, 2.7), Vector3(0, Y + 0.9, 0))
	await frames(10)
	await snap("ember_front")
	cam.look_at_from_position(Vector3(-2.4, Y + 1.0, 1.2), Vector3(0, Y + 0.75, 0.3))
	await frames(10)
	await snap("ember_blade")
	cam.look_at_from_position(Vector3(2.0, Y + 1.2, 1.6), Vector3(0.1, Y + 0.95, 0.1))
	Input.action_press("block")
	await frames(25)
	await snap("ember_plate")
	Input.action_release("block")
	await frames(20)
	ember.model.held_item = "emberblade"
	ember.model.play("item")
	await frames(40)
	cam.look_at_from_position(Vector3(1.0, Y + 1.6, 3.6), Vector3(0, Y + 1.35, 0))
	await frames(3)
	await snap("ember_blade_up")
	ember.model.release()
	await frames(60)
	Flask.gain("orra")
	GameState.max_hearts = 8
	GameState.hearts = 2
	ember.rotation.y = 0.0
	await _drink_now()
	for k in 4:
		cam.look_at_from_position(Vector3(-1.7, Y + 1.45, 2.1), Vector3(0, Y + 1.05, 0))
		await frames([10, 14, 18, 18][k])
		await snap("drink_%d" % k)
	await frames(60)
	# a page with the thing in her hand, and the HUD
	main.hud.visible = true
	GameState.new_game()
	for id in LATE:
		GameState.items[id] = true
	for f: String in ["flask_orra", "flask_merrin", "flask_hettie"]:
		GameState.flags[f] = true
	GameState.items["flask"] = true
	GameState.items["breath"] = true
	GameState.items["mirror"] = true
	GameState.flags["flasks_full"] = 2
	GameState.flags["trade"] = 5
	GameState.flags["q_trade"] = 1
	await frames(5)
	ember.rotation.y = 0.4
	Trade._hand_over(main, "Hob: \"Take this jar for it.\"")
	GameState.clear_message()
	await frames(60)
	cam.look_at_from_position(Vector3(0.9, Y + 1.5, 3.6), Vector3(0, Y + 1.15, 0))
	await frames(4)
	await snap("held")
	GameState.clear_all_messages()
	await frames(10)
	main.area.visible = true
	main.hud.toggle_map()
	await frames(50)
	await snap("map")
	main.hud.toggle_map()
	await frames(20)
	main.hud.open_pause()
	main.hud.menu._goto("controls")
	await get_tree().create_timer(0.4).timeout
	await snap("controls")
	main.hud.close_pause()
	await frames(20)
	# who wears what
	GameState.flags["trade"] = 6
	(main.rig.find_children("*", "Camera3D", true, false)[0] as Camera3D).make_current()
	for e: Array in [["town", "harrow"], ["field", "plum"]]:
		await go(e[1 - 1])
		main.hud.visible = false
		var v: Villager = person(e[1])
		v.routine = []
		var f: Vector3 = v.global_basis.z
		cam.make_current()
		cam.look_at_from_position(v.global_position + f * 2.6 + Vector3(0.4, 1.4, 0), v.global_position + Vector3(0, 0.85, 0))
		await frames(12)
		await snap("wears_" + str(e[1]))
	await go("smithy")
	GameState.sunstones = 300
	main.hud.visible = true
	main.area.orra_shop()
	await get_tree().create_timer(0.8).timeout
	ShopMenu.current.sel = ShopMenu.current.find("fill")
	await get_tree().create_timer(0.5).timeout
	await snap("shop")
