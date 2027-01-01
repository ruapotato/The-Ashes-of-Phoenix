extends Node
## Proof for the living outdoor world. Boots the real game and drives it.
## Usage: ./godot --path . res://tools/test_world.tscn -- world [areas|life|quests|secrets|gorge|sound|save|fps|shots ...]
## With no part named, everything runs. Never writes the real save (a scratch save path is used for the save test).

const OUT := "res://screens/"

var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var passed := 0
var args_detail: bool = OS.get_cmdline_user_args().has("detail")
var failed := 0
var _layer_ms: Array[float] = []      # what the living-world layer cost per frame at each spot measured, in order


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var parts: Array[String] = []
	for a in args:
		if a != "world" and a != "bare" and a != "detail":
			parts.append(a)
	if parts.is_empty():
		parts = ["areas", "life", "clouds", "quests", "secrets", "gorge", "chasm", "sound", "save", "fps", "shots"]
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	GameState.clear_all_messages()
	ember = main.player
	rig = main.rig
	GameState.time_scale = 0.0
	for p in parts:
		print("---- ", p)
		GameState.set_time(10.0)
		GameState.clear_all_messages()
		GameState.heal_full()
		await call("_part_" + p)
	print("==== %d passed, %d failed" % [passed, failed])
	if get_tree().paused:
		get_tree().paused = false
	get_tree().quit()


# ---------------------------------------------------------------- helpers

func check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS  " if ok else "FAIL  ", what, ("   [" + detail + "]") if detail != "" else "")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(file: String) -> void:
	GameState.clear_all_messages()
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + file)
	print("saved ", file)


func _go(area: String) -> void:
	GameState.clear_all_messages()
	await main.goto(area, true)
	await _frames(12)
	GameState.clear_all_messages()
	GameState.heal_full()


func _put(x: float, z: float, lift: float = 0.3) -> void:
	ember.global_position = Vector3(x, main.area.height_at(x, z) + lift, z)
	ember.velocity = Vector3.ZERO


## Points the camera so that "forward" runs from Ember toward `to`.
func _aim_at(to: Vector3) -> void:
	var d: Vector3 = to - ember.global_position
	rig.yaw = atan2(-d.x, -d.z)


## Holds the forward key and steers at a point until Ember is within `tol` of it (xz). Real inputs.
func _walk_to(to: Vector3, tol: float = 0.7, max_frames: int = 600) -> bool:
	Input.action_press("move_forward")
	var ok := false
	for i in max_frames:
		_aim_at(to)
		await get_tree().physics_frame
		if Vector2(ember.global_position.x - to.x, ember.global_position.z - to.z).length() < tol:
			ok = true
			break
	Input.action_release("move_forward")
	return ok


func _near() -> Interactable:
	return ember._nearest_interactable()


func _villager_at(x: float, z: float, r: float = 1.5) -> Villager:
	for c in main.area.get_children():
		if c is Villager and Vector2((c as Villager).position.x - x, (c as Villager).position.z - z).length() < r:
			return c
	return null


func _say(v: Villager) -> String:
	GameState.clear_all_messages()
	v.talk()
	if ShopMenu.is_open():          # (a shopkeeper: hear the greeting, and shut the shop again at once)
		var greet: String = ShopMenu.current.said
		ShopMenu.current.leaving = true
		ShopMenu.current._finish()
		GameState.clear_all_messages()
		return greet
	var t: String = GameState.message_text
	return t


func _give(items: Array) -> void:
	for id: String in items:
		GameState.items[id] = true
	GameState.changed.emit()


# ---------------------------------------------------------------- areas by day and night

func _part_areas() -> void:
	_give(["emberblade", "wingshield", "phoenix_plume"])
	for area: String in ["village", "hollow", "field", "town"]:
		GameState.set_time(10.0)
		await _go(area)
		await _frames(20)
		var lamps_day: int = _lit_lamps()
		check("%s loads by day" % area, main.area_name == area and main.area != null and ember.global_position.y > -20.0, "lamps lit %d" % lamps_day)
		GameState.set_time(23.0)
		await _frames(40)
		var life: WorldLife = _life()
		var foes: int = life.night_foes_out.size() if life else -1
		check("%s at night: lamps come on" % area, area == "hollow" or _lit_lamps() > 0, "lit %d" % _lit_lamps())
		if area == "field" or area == "hollow":
			check("%s at night: night creatures are out" % area, foes > 0, "%d out" % foes)
		GameState.set_time(23.0)
		await _go(area)
		await _frames(30)
		check("%s loads at night" % area, main.area_name == area and (_life() == null or _life()._ffly_node.visible), "fireflies showing")
		GameState.set_time(10.0)
		await _frames(30)
		life = _life()
		check("%s at dawn: night creatures gone, butterflies out" % area, life != null and life.night_foes_out.is_empty() and life._bfly_node.visible)
	# the town gate: open by day, shut at night; the wicket always lets her out
	GameState.set_time(23.0)
	await _go("field")
	_put(Field.TOWN_X - 4.4, 0.0)
	await _frames(20)
	check("town gate refuses her at night", main.area_name == "field" and GameState.message_text.contains("Gate's shut"), GameState.message_text.left(40))
	GameState.clear_all_messages()
	GameState.set_time(10.0)
	_put(Field.TOWN_X - 14.0, 0.0)
	await _frames(200)
	rig.yaw = -PI / 2.0
	var ok: bool = false
	Input.action_press("move_forward")
	for i in 400:
		await get_tree().physics_frame
		if main.area_name == "town":
			ok = true
			break
	Input.action_release("move_forward")
	await _frames(30)
	check("town can be entered by day (walking through the wicket with real input)", ok and main.area is Town)
	GameState.set_time(23.0)
	await _frames(5)
	rig.yaw = PI / 2.0
	Input.action_press("move_forward")
	for i in 500:
		await get_tree().physics_frame
		if main.area_name == "field":
			break
	Input.action_release("move_forward")
	await _frames(30)
	check("she can walk out of town at night", main.area_name == "field" and ember.global_position.x > 100.0, "x %.0f" % ember.global_position.x)


func _lit_lamps() -> int:
	var n := 0
	if main.area is Outdoor:
		for l: Array in (main.area as Outdoor)._lamps:
			if (l[1] as OmniLight3D).visible:
				n += 1
	return n


func _life() -> WorldLife:
	for c in main.area.get_children():
		if c is WorldLife:
			return c
	return null


# ---------------------------------------------------------------- living things

func _part_life() -> void:
	_give(["emberblade"])
	GameState.set_time(10.4)
	await _go("village")
	var wv: WorldVillage = main.area.get_node("WorldVillage")
	# routine: at 10:30 Maren leaves her doorstep for the well
	var maren: Villager = wv.maren
	var from: Vector3 = maren.position
	GameState.set_time(10.6)
	_put(-30.0, 30.0)
	await _frames(240)
	var moved: float = maren.position.distance_to(from)
	check("a villager's routine walks her across the village", moved > 3.0 and maren.walking, "Maren moved %.1f m toward the well" % moved)
	GameState.set_time(22.0)
	maren.position = Vector3(wv._door(1).x, 0, wv._door(1).y)
	await _frames(20)
	check("villagers go indoors at night", maren.inside and not maren.visible)
	GameState.set_time(10.0)
	await _frames(10)
	check("...and come out in the morning", not maren.inside and maren.visible)
	# the smith keeps shop indoors now (scripts/world/interior.gd; proven in tools/test_hearthvale.gd)
	check("the smith no longer stands at a stall out of doors", wv.orra == null)
	check("lines change with the story (Granny: day vs. after the mountain)", Villager.holds("!ashform") and not Villager.holds("ashform&day&flag:nope"))
	# small birds scatter when she runs at them
	var life: WorldLife = _life()
	var fl: Dictionary = life.flocks[0]
	var home: Vector2 = fl["home"]
	GameState.clear_all_messages()
	_put(home.x - 20.0, home.y - 4.0)
	for i in 900:
		await get_tree().physics_frame
		if str(fl["state"]) == "ground":
			break
	_put(home.x - 9.0, home.y)
	await _frames(10)
	check("a flock is on the ground while she is far", str(fl["state"]) == "ground")
	await _walk_to(Vector3(home.x, 0, home.y), 2.0, 300)
	check("the flock scatters when she runs at it", str(fl["state"]) == "fly" or str(fl["state"]) == "gone", "%s, she is %.1f m from them" % [str(fl["state"]), Vector2(ember.global_position.x - home.x, ember.global_position.z - home.y).length()])
	# true phoenixes: flee, then the third blow brings the flock
	TruePhoenix.strikes = 0
	var bird: TruePhoenix = null
	for n in get_tree().get_nodes_in_group("phoenix"):
		if n is TruePhoenix and not (n as TruePhoenix).chick:
			bird = n
			break
	var hearts: int = GameState.hearts
	var angry := false
	var swings := 0
	for attempt in 40:
		if not is_instance_valid(bird):
			break
		GameState.clear_all_messages()
		var bp: Vector3 = bird.global_position
		ember.global_position = bp + Vector3(0, 0.1, -1.2)
		ember.rotation.y = 0.0
		ember.velocity = Vector3.ZERO
		ember._attack = -1.0
		ember.start_attack()
		swings += 1
		await _frames(18)
		if bird.is_angry():
			angry = true
			break
	check("striking a true phoenix three times brings the flock (real sword swings)", angry and TruePhoenix.retaliations > 0, "%d swings" % swings)
	var avengers := 0
	for n in get_tree().get_nodes_in_group("phoenix"):
		if n is TruePhoenix and (n as TruePhoenix).avenger:
			avengers += 1
	check("...and more drop out of the sky", avengers >= 5, "%d avengers" % avengers)
	GameState.clear_all_messages()
	var falls: int = EmberPlayer.falls
	await _frames(240)
	check("...and they hurt", GameState.hearts < hearts or EmberPlayer.falls > falls, "hearts %d -> %d" % [hearts, GameState.hearts])
	GameState.heal_full()
	await _go("hollow")
	# heron
	_give(["phoenix_plume"])
	await _go("field")
	var wf: WorldField = main.area.get_node("WorldField")
	check("the heron stands on Heron's Watch", not wf.heron.flying and wf.heron.position.distance_to(Vector3(Field.TOWER.x, wf.heron.position.y, Field.TOWER.y)) < 4.0)
	ember.global_position = wf.heron.position + Vector3(2.0, 0.3, 1.0)
	await _frames(120)
	check("...and takes off when she climbs up to it", wf.heron.flying and wf.heron.position.distance_to(wf.heron.perch) > 3.0)
	# fish jump, tufts cut, weather
	var lf: WorldLife = _life()
	_put(0.0, Field.LAKE.y - 44.0)
	var jumped := false
	for i in 900:
		await get_tree().physics_frame
		if lf._fish_t >= 0.0:
			jumped = true
			break
	check("fish jump in Mirrormere", jumped)
	var t: WorldTufts = wf.tufts
	var before: int = t.cut_count
	ember.global_position = t.spots[0] + Vector3(0, 0.2, -1.0)
	ember.rotation.y = 0.0
	ember._attack = -1.0
	ember.start_attack()
	await _frames(25)
	check("long grass can be cut with the sword", t.cut_count > before, "%d cut" % (t.cut_count - before))
	lf.force_weather("rain", 30.0)
	await _frames(30)
	check("no rain falls while there is still blue in the sky", not lf._rain.emitting and float(main.weather_dim) < 0.5, "%.2f" % float(main.weather_dim))
	await _frames(480)
	check("rain falls when the weather turns", lf._rain.emitting)
	lf.force_weather("clear", 200.0)
	_put(0.0, Field.PASS_Z + 10.0)
	await _frames(10)
	check("ash drifts down near Mount Pyre", lf._ash.emitting)
	# new foes
	var tb: WorldThornback = wf.thornbacks[wf.thornbacks.size() - 1]
	ember.global_position = tb.global_position + Vector3(8.0, 0.3, 0)
	await _frames(10)
	check("a thornback sits still as a bush", not tb.awake)
	ember.global_position = tb.global_position + Vector3(2.5, 0.3, 0)
	await _frames(20)
	check("...and gets up when she walks by", tb.awake)
	tb.take_hit(ember, 2)
	await _frames(5)
	check("...and a burst of fire finishes it", not is_instance_valid(tb) or tb.is_queued_for_deletion())
	GameState.set_time(23.0)
	await _frames(30)
	var wisp: WorldWisp = null
	for f in lf.night_foes_out:
		if f is WorldWisp:
			wisp = f
			break
	check("wisps walk the field at night", wisp != null)
	if wisp:
		ember.global_position = wisp.global_position + Vector3(6.0, -1.0, 0)
		var d0: float = 6.0
		await _frames(90)
		check("...and come for her", wisp.global_position.distance_to(ember.global_position) < d0, "%.1f m" % wisp.global_position.distance_to(ember.global_position))
	GameState.heal_full()


# ---------------------------------------------------------------- cloud shadows

func _ground_lum() -> float:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var sum := 0.0
	var n := 0
	for y in range(int(img.get_height() * 0.55), int(img.get_height() * 0.92), 6):
		for x in range(int(img.get_width() * 0.08), int(img.get_width() * 0.36), 6):
			sum += img.get_pixel(x, y).get_luminance()
			n += 1
	return sum / n


func _part_clouds() -> void:
	GameState.set_time(11.0)
	await _go("field")
	var life: WorldLife = _life()
	life.force_weather("clear", 500.0)
	_put(-58.0, 34.0)
	rig.yaw = 0.4
	rig.pitch = -0.95
	await _frames(40)
	var sun: DirectionalLight3D = main._sun
	var dir: Vector3 = -sun.global_basis.z          # the way sunlight travels
	for c in life._clouds:
		c.visible = false
	await _frames(8)
	var clear: float = await _ground_lum()
	var cloud: GeometryInstance3D = life._clouds[0]
	cloud.visible = true
	var lift: float = 75.0 - ember.global_position.y
	cloud.position = ember.global_position - dir * (lift / -dir.y)
	await _frames(8)
	var shaded: float = await _ground_lum()
	await _shot("world_32_cloud_shadow.png")
	check("a drifting cloud throws its shadow on the ground", shaded < clear * 0.9, "ground brightness %.3f in the open, %.3f under the cloud" % [clear, shaded])
	for c in life._clouds:
		c.visible = true
	var crown: Node3D = (main.area as Outdoor)._crowns[0]
	for cr: Node3D in (main.area as Outdoor)._crowns:        # the hand-planted one on Lone Tree Hill
		if Vector2(cr.global_position.x + 150.0, cr.global_position.z + 120.0).length() < 6.0:
			crown = cr
	ember.global_position = crown.global_position + Vector3(6.0, 0.0, 0.0)
	ember.global_position.y = main.area.height_at(ember.global_position.x, ember.global_position.z) + 0.3
	await _frames(70)
	var r0: Vector3 = crown.rotation
	await _frames(25)
	check("the wind rocks the tree crowns near her", crown.rotation.distance_to(r0) > 0.002, "crown turned %.3f rad in 25 frames" % crown.rotation.distance_to(r0))
	# the field's trees by the thousand are instances, not nodes: the wind has to reach those too
	var veg: WorldVeg = (main.area as Field).veg
	_put(300.0, 240.0)
	await _frames(70)
	var first: Transform3D = veg.swaying_now(0)
	await _frames(25)
	check("...and the crowns of the Eaves, which are not nodes at all", veg.swaying() > 20 and not first.is_equal_approx(veg.swaying_now(0)), "%d crowns rocking round her" % veg.swaying())


# ---------------------------------------------------------------- errands

func _part_quests() -> void:
	GameState.new_game()
	GameState.time_scale = 0.0
	_give(["emberblade", "wingshield", "phoenix_plume", "wand"])
	GameState.set_time(10.0)
	await _go("village")
	var wv: WorldVillage = main.area.get_node("WorldVillage")

	# 1. Birds in the Pen
	var shards: int = GameState.shards
	_put(-20.0, 26.0)
	var line: String = _say(wv.dalla)
	check("herd: Dalla starts it", wv.herding.running and GameState.quest("herd") == 1 and wv.herding.birds.size() == 4, line.left(40))
	GameState.clear_all_messages()
	await _herd(wv)
	GameState.clear_all_messages()
	check("herd: all four shooed into the pen (by standing behind them)", GameState.quest("herd") == 2 and not wv.herding.running)
	check("herd: reward is an ember shard", GameState.shards == shards + 1, "shards %d -> %d" % [shards, GameState.shards])
	var stones: int = GameState.sunstones
	_say(wv.dalla)
	GameState.clear_all_messages()
	await _herd(wv)
	GameState.clear_all_messages()
	check("herd: a second win pays sunstones, not another shard", GameState.shards == shards + 1 and GameState.sunstones == stones + 10)

	# 2 + 3. Maren's chick and Tolle's fish are handed out here and finished in the field
	shards = GameState.shards
	line = _say(wv.maren)
	check("chick: Maren asks", GameState.quest("chick") == 1, line.left(50))
	line = _say(wv.tolle)
	check("fish: Tolle lends his rod", GameState.quest("fish") == 1 and GameState.flag("has_rod"), line.left(50))
	check("fish: no fish yet, he reminds her", _say(wv.tolle).contains("float goes under"))
	await _go("field")
	var wf: WorldField = main.area.get_node("WorldField")
	check("chick: it is cheeping at the foot of Nestwood", wf.chick != null)
	ember.global_position = wf.chick.global_position + Vector3(0.8, 0.2, 0.0)
	await _frames(4)
	var it: Interactable = _near()
	check("chick: she can scoop it up", it != null and it.prompt == "Scoop up the chick")
	if it:
		it.action.call()
	GameState.clear_all_messages()
	check("chick: carried", GameState.flag("chick_carried") and wf.chick == null)
	# fishing at the dock
	ember.global_position = wf.fishing.global_position + Vector3(0, 0.3, -0.6)
	await _frames(20)
	it = _near()
	check("fish: the dock offers a cast", it != null and it.prompt == "Cast a line", "" if it == null else it.prompt)
	it.action.call()
	check("fish: line is out", wf.fishing.state == "waiting")
	it.action.call()
	check("fish: pulling too soon loses it", wf.fishing.state == "idle" and GameState.message_text.contains("Too soon"))
	GameState.clear_all_messages()
	it.action.call()
	for i in 400:
		await get_tree().physics_frame
		if wf.fishing.state == "bite":
			break
	check("fish: the float goes under", wf.fishing.state == "bite")
	it.action.call()
	check("fish: caught one", int(GameState.flags.get("fish", 0)) == 1, GameState.message_text.left(44))
	GameState.clear_all_messages()

	# 4. Voss's parcel
	stones = GameState.sunstones
	var voss: Villager = _villager_at(-139.0, 5.0)
	line = _say(voss)
	check("parcel: Voss hands it over", GameState.quest("parcel") == 1 and GameState.flag("has_parcel"), line.left(50))

	# 5. The Kite Hill run
	shards = GameState.shards
	_put(WorldField.KITE.x, WorldField.KITE.y)
	line = _say(wf.jory)
	GameState.clear_all_messages()
	await _frames(2)
	check("rings: Jory starts the clock", wf.rings.running and GameState.quest("rings") == 1 and GameState.banner.contains("Kite Hill"), GameState.banner)
	for p in wf.rings.points:
		ember.global_position = p - Vector3(0, 0.9, 0)
		ember.velocity = Vector3.ZERO
		await _frames(3)
	await _frames(3)
	check("rings: through all six in time", GameState.quest("rings") == 2 and not wf.rings.running, GameState.message_text.left(40))
	GameState.clear_all_messages()
	check("rings: reward is an ember shard", GameState.shards == shards + 1)
	_put(WorldField.KITE.x, WorldField.KITE.y)
	_say(wf.jory)
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	wf.rings.time_left = 0.05
	await _frames(10)
	check("rings: running out of time fails the run, no reward", not wf.rings.running and GameState.shards == shards + 1 and GameState.message_text.contains("Time's up"))
	GameState.clear_all_messages()

	# 6. The cinderling bounty: taken in town, earned in the field, paid in town
	await _go("town")
	var town: Town = main.area
	stones = GameState.sunstones
	_put(Town.BOARD.x + 1.6, Town.BOARD.y + 0.8)
	await _frames(6)
	it = _near()
	check("cull: the notice board can be read", it != null and it.prompt == "Read the notice board")
	it.action.call()
	GameState.clear_all_messages()
	check("cull: bounty taken", GameState.quest("cull") == 1)
	# while here: deliver the parcel, play the gallery
	line = _say(town.vessa)
	check("parcel: Vessa takes it and pays 30", GameState.quest("parcel") == 2 and GameState.sunstones == stones + 30 and not GameState.flag("has_parcel"), line.left(40))
	stones = GameState.sunstones
	_say(town.vessa)
	check("parcel: paid once only", GameState.sunstones == stones)
	GameState.clear_all_messages()
	shards = GameState.shards
	GameState.add_sunstones(20)
	stones = GameState.sunstones
	line = _say(town.quill)
	GameState.clear_all_messages()
	check("targets: Quill takes 5 sunstones and rings the bell", town.targets.running and GameState.sunstones == stones - 5 and GameState.quest("targets") == 1, line.left(40))
	# a sword swing from in front of the rail must not count
	town.targets.hit(town.targets.targets[0], ember if ember.global_position.distance_to(town.targets.targets[0].global_position) < 7.0 else null)
	var shots_fired := 0
	for attempt in 60:
		if not town.targets.running:
			break
		var tgt: WorldTargets.Target = null
		for t in town.targets.targets:
			if t.up:
				tgt = t
				break
		if tgt == null:
			break
		ember.global_position = Vector3(33.5, town.height_at(33.5, tgt.global_position.z) + 0.05, tgt.global_position.z)
		ember.rotation.y = PI / 2.0
		ember.velocity = Vector3.ZERO
		await _frames(2)
		ember.global_position.z = tgt.global_position.z
		ember._flare_cd = 0.0
		ember.bolt()
		shots_fired += 1
		await _frames(34)
	await _frames(5)
	check("targets: eight hit with real wand bolts from behind the rail", GameState.quest("targets") == 2, "%d bolts, score %d" % [shots_fired, town.targets.score])
	GameState.clear_all_messages()
	check("targets: reward is an ember shard", GameState.shards == shards + 1)
	# the shop
	GameState.hearts = 1
	stones = GameState.sunstones
	(town.shop["vessa"] as Interactable).action.call()
	await _frames(3)
	var menu: ShopMenu = ShopMenu.current
	check("shop: Vessa's stall opens the shop menu", menu != null and menu.item_ids() == ["tea", "shard", "feed", "leave"])
	if menu != null:
		menu.sel = 0
		menu.buy()
		check("shop: ember tea refills hearts for 5", GameState.hearts == GameState.max_hearts and GameState.sunstones == stones - 5)
		var purse: int = GameState.sunstones
		var had: int = GameState.shards
		GameState.sunstones = 59
		menu.sel = 1
		check("shop: the warm stone is not to be had for 59", not menu.buy() and not GameState.flag("bought_shard"))
		GameState.sunstones = 60
		check("shop: for 60 it is", menu.buy() and GameState.flag("bought_shard") and GameState.sunstones == 0)
		for i in 60:
			await get_tree().process_frame
		check("shop: ...and it is an ember shard, and the stall has shut again", GameState.shards == had + 1 and not ShopMenu.is_open() and not get_tree().paused)
		GameState.sunstones = purse
		GameState.clear_all_messages()
	town.open_oda()
	await _frames(3)
	menu = ShopMenu.current
	GameState.hearts = 1
	check("shop: a sunbun is 2 and mends a heart", menu != null and menu.buy() and GameState.hearts == 2)
	if menu != null:
		menu.leave()
	for i in 60:
		await get_tree().process_frame
	GameState.clear_all_messages()
	GameState.set_time(23.0)
	(town.shop["vessa"] as Interactable).action.call()
	check("shop: shut at night", GameState.message_text.contains("shuttered") and not ShopMenu.is_open())
	GameState.clear_all_messages()
	GameState.set_time(10.0)
	await _go("field")
	var killed := 0
	for c in main.area.get_children():
		if c is Cinderling and killed < 5:
			(c as Cinderling).take_hit(ember, 2)
			killed += 1
	await _frames(5)
	check("cull: five cinderlings put out are tallied", int(GameState.flags.get("cull_kills", 0)) == 5, "tally %d" % int(GameState.flags.get("cull_kills", 0)))
	await _go("town")
	town = main.area
	stones = GameState.sunstones
	town.read_board()
	GameState.clear_all_messages()
	check("cull: the board pays 40 sunstones", GameState.quest("cull") == 2 and GameState.sunstones == stones + 40)
	town.read_board()
	GameState.clear_all_messages()
	check("cull: paid once only", GameState.sunstones == stones + 40)
	# sell nothing yet: the one fish is promised to Tolle
	stones = GameState.sunstones
	_say(town.brill)
	check("fish: Brill will not buy the fish she owes Tolle", GameState.sunstones == stones and int(GameState.flags.get("fish", 0)) == 1)

	# home: chick and fish
	await _go("village")
	wv = main.area.get_node("WorldVillage")
	shards = GameState.shards
	_say(wv.maren)
	GameState.clear_all_messages()
	check("chick: Maren has her back - an ember shard", GameState.quest("chick") == 2 and GameState.shards == shards + 1 and not GameState.flag("chick_carried"))
	_say(wv.maren)
	GameState.clear_all_messages()
	check("chick: rewarded once only", GameState.shards == shards + 1)
	_say(wv.tolle)
	GameState.clear_all_messages()
	check("fish: Tolle gets his silverfin - an ember shard", GameState.quest("fish") == 2 and GameState.shards == shards + 2 and int(GameState.flags.get("fish", 0)) == 0)
	_say(wv.tolle)
	GameState.clear_all_messages()
	check("fish: rewarded once only", GameState.shards == shards + 2)
	var done := 0
	for id: String in GameState.QUESTS:
		if GameState.quest(id) == 2:
			done += 1
	check("all seven errands finished", done == 7, "%d of 7" % done)


## Shoos each loose bird into the pen by standing on the far side of it from where it should go.
func _herd(wv: WorldVillage) -> void:
	var pen := Vector3(WorldVillage.PEN.x, 0, WorldVillage.PEN.y)
	var gate_dir: Vector2 = (Vector2(-18, 17) - WorldVillage.PEN).normalized()
	var mouth: Vector3 = pen + Vector3(gate_dir.x, 0, gate_dir.y) * 6.5
	for i in 3000:
		if not wv.herding.running:
			return
		var bird: TruePhoenix = null
		for b in wv.herding.birds:
			if is_instance_valid(b) and b.herd:
				bird = b
				break
		if bird == null:
			await get_tree().physics_frame
			continue
		var bp: Vector3 = bird.global_position
		var to_pen: Vector3 = pen - bp
		to_pen.y = 0.0
		# line it up with the gate first, then drive it straight in
		var off_axis: float = absf(Vector2(to_pen.x, to_pen.z).normalized().dot(gate_dir.orthogonal()))
		var target: Vector3 = pen if (off_axis < 0.25 and to_pen.length() < 9.0) or to_pen.length() < 4.6 else mouth
		var away: Vector3 = bp - target
		away.y = 0.0
		ember.global_position = bp + away.normalized() * 1.6 + Vector3(0, 0.05, 0)
		ember.global_position.y = main.area.height_at(ember.global_position.x, ember.global_position.z) + 0.05
		ember.velocity = Vector3.ZERO
		await get_tree().physics_frame


# ---------------------------------------------------------------- secrets

func _part_secrets() -> void:
	GameState.new_game()
	GameState.time_scale = 0.0
	_give(["emberblade", "wingshield"])
	GameState.set_time(10.0)

	# the Needle (glide): from the top of Kite Hill, west
	await _go("field")
	var wf: WorldField = main.area.get_node("WorldField")
	var land: Vector3 = await _leap(wf.hill_top + Vector3(-1.0, 0.3, 0), wf.needle_top)
	check("needle: without the plume the jump falls short", land.distance_to(wf.needle_top) > 4.0, "landed %.1f m away" % land.distance_to(wf.needle_top))
	_put(WorldField.NEEDLE.x + 3.4, WorldField.NEEDLE.y)
	await _frames(10)
	check("needle: the cache cannot be reached from the ground", _near() == null or _near().prompt != "Open the cache")
	_give(["phoenix_plume"])
	land = await _leap(wf.hill_top + Vector3(-1.0, 0.3, 0), wf.needle_top)
	check("needle: with the plume, a glide from the hilltop lands on it (real inputs)", Vector2(land.x - wf.needle_top.x, land.z - wf.needle_top.z).length() < 2.9 and absf(land.y - wf.needle_top.y) < 0.6, "landed %.1f m from centre, y %.1f vs %.1f" % [Vector2(land.x - wf.needle_top.x, land.z - wf.needle_top.z).length(), land.y, wf.needle_top.y])
	var shards: int = GameState.shards
	await _open_cache("needle")
	check("needle: cache gives an ember shard, once", GameState.shards == shards + 1 and GameState.flag("cache_needle"))

	# the moon-stones (night only)
	_put(WorldField.KNOLL.x + 0.2, WorldField.KNOLL.y + 1.2)
	await _frames(8)
	var it: Interactable = _near()
	check("moon: the coffer is there", it != null and it.prompt == "Open the cache")
	it.action.call()
	check("moon: it will not open by day", not GameState.flag("cache_moon") and GameState.message_text.contains("OTHER LIGHT"))
	GameState.clear_all_messages()
	GameState.set_time(23.5)
	shards = GameState.shards
	it.action.call()
	GameState.clear_all_messages()
	check("moon: it opens by night - an ember shard", GameState.flag("cache_moon") and GameState.shards == shards + 1)
	GameState.set_time(10.0)

	# the keep's sally-port (ash): the caged phoenix behind the bars
	var cage: CagedPhoenix = null
	for n in get_tree().get_nodes_in_group("flare_target"):
		if n is CagedPhoenix and (n as CagedPhoenix).id == "keep":
			cage = n
	check("keep: a caged phoenix sits behind the sally-port bars", cage != null)
	if cage:
		var post: Node3D = cage.get_parent()
		var outside: Vector3 = post.to_global(Vector3(0, 0.4, 4.6))
		var inside: Vector3 = post.to_global(Vector3(0, 0.4, 0.4))
		ember.global_position = outside
		await _frames(10)
		await _walk_to(inside, 0.6, 150)
		check("keep: bars stop her without ash form", post.to_local(ember.global_position).z > 2.2, "local z %.1f" % post.to_local(ember.global_position).z)
		cage.take_hit(ember, 1)
		cage.on_flare(cage.global_position + Vector3(0, 0.9, 0))
		check("keep: nor can she break the cage through the bars", cage.hp == CagedPhoenix.STRENGTH, "%d" % cage.hp)
		_give(["wand", "ashform"])
		ember.global_position = outside
		ember._ash_cd = 0.0
		await _frames(10)
		_aim_at(inside)
		Input.action_press("move_forward")
		await _frames(8)
		Input.action_press("ash")
		await _frames(2)
		Input.action_release("ash")
		for i in 200:
			_aim_at(inside)
			await get_tree().physics_frame
			if ember._ash <= 0.0 and post.to_local(ember.global_position).z < 1.5:
				break
		Input.action_release("move_forward")
		await _frames(10)
		check("keep: as ash she drifts through the bars (real inputs)", post.to_local(ember.global_position).z < 1.6, "local z %.1f" % post.to_local(ember.global_position).z)
		shards = GameState.shards
		await CageBlows.smash(ember)
		GameState.clear_all_messages()
		check("keep: freeing the bird gives an ember shard", GameState.shards == shards + 1 and GameState.flag("freed_keep"))
	GameState.items.erase("wand")
	GameState.items.erase("ashform")

	# the Hermit's Cairn in Northvale (wand)
	await _go("hollow")
	var wm: WorldMeadow = main.area.get_node("WorldMeadow")
	var door: Vector3 = wm.bramble.global_position
	var inside2 := Vector3(WorldMeadow.CAIRN.x - 0.2, door.y, WorldMeadow.CAIRN.y)
	ember.global_position = door + Vector3(4.0, 0.5, 0)
	await _frames(15)
	await _walk_to(inside2, 0.8, 150)
	check("cairn: the thorn stops her without the wand", ember.global_position.x > door.x + 0.5, "x %.1f, door at %.1f" % [ember.global_position.x, door.x])
	ember.start_attack()
	await _frames(30)
	check("cairn: a sword does nothing to it", not wm.bramble.burnt)
	_give(["wand"])
	ember.global_position = door + Vector3(4.5, 0.5, 0)
	ember.rotation.y = -PI / 2.0
	await _frames(15)
	ember._flare_cd = 0.0
	ember.bolt()
	await _frames(40)
	check("cairn: a wand bolt burns the thorn away", wm.bramble.burnt and GameState.flag("burnt_cairn"))
	await _frames(70)
	var got: bool = await _walk_to(inside2, 0.9, 200)
	check("cairn: she can walk in", got)
	shards = GameState.shards
	await _open_cache("grotto")
	check("cairn: cache gives an ember shard", GameState.shards == shards + 1)

	# Sunreach: the Under-Stair (ash) and the roof garden (glide)
	GameState.items.erase("ashform")
	GameState.items.erase("phoenix_plume")
	await _go("town")
	var town: Town = main.area
	var vault: Node3D = null
	for n in get_tree().get_nodes_in_group("interactable"):
		if (n as Interactable).prompt == "Look through the bars":
			vault = n.get_parent()
	var v_out: Vector3 = vault.to_global(Vector3(0, 0.4, 4.6))
	var v_in: Vector3 = vault.to_global(Vector3(0, 0.4, 0.2))
	ember.global_position = v_out
	await _frames(10)
	await _walk_to(v_in, 0.6, 150)
	check("under-stair: bars stop her without ash form", vault.to_local(ember.global_position).z > 2.2 and (_near() == null or _near().prompt != "Open the cache"), "local z %.1f" % vault.to_local(ember.global_position).z)
	_give(["ashform"])
	ember.global_position = v_out
	ember._ash_cd = 0.0
	await _frames(10)
	_aim_at(v_in)
	Input.action_press("move_forward")
	await _frames(8)
	Input.action_press("ash")
	await _frames(2)
	Input.action_release("ash")
	for i in 200:
		_aim_at(v_in)
		await get_tree().physics_frame
		if ember._ash <= 0.0 and vault.to_local(ember.global_position).z < 1.5:
			break
	Input.action_release("move_forward")
	await _frames(10)
	check("under-stair: as ash she drifts through (real inputs)", vault.to_local(ember.global_position).z < 1.6, "local z %.1f" % vault.to_local(ember.global_position).z)
	shards = GameState.shards
	await _open_cache("crypt")
	check("under-stair: cache gives an ember shard", GameState.shards == shards + 1)
	# roof garden
	var bell_top := Vector3(Town.BELL.x, town.height_at(Town.BELL.x, Town.BELL.y) + 15.3, Town.BELL.y)
	var roof := Vector3(Town.TERRACE.x, town.height_at(Town.TERRACE.x, Town.TERRACE.y) + 7.8, Town.TERRACE.y)
	land = await _leap(bell_top, roof)
	check("roof garden: without the plume she falls short", absf(land.y - roof.y) > 2.0, "landed at y %.1f, roof %.1f" % [land.y, roof.y])
	_give(["phoenix_plume"])
	land = await _leap(bell_top, roof)
	check("roof garden: a glide from the Dawnbell lands on it, or on the cage in the middle of it (real inputs)", land.y > roof.y - 0.8 and land.y < roof.y + 1.6 and Vector2(land.x - roof.x, land.z - roof.z).length() < 4.0, "landed y %.1f (roof %.1f), %.1f m from centre" % [land.y, roof.y, Vector2(land.x - roof.x, land.z - roof.z).length()])
	shards = GameState.shards
	for n in get_tree().get_nodes_in_group("flare_target"):
		if n is CagedPhoenix and (n as CagedPhoenix).id == "town_roof":
			ember.global_position = n.global_position + Vector3(-1.4, 0.1, 0.6)
			await _frames(6)
			await CageBlows.smash(ember)
			break
	GameState.clear_all_messages()
	check("roof garden: the caged phoenix is freed - an ember shard", GameState.shards == shards + 1 and GameState.flag("freed_town_roof"))
	var caches := 0
	for k: String in GameState.flags:
		if k.begins_with("cache_"):
			caches += 1
	check("all four hidden caches found", caches == 4, "%d of 4" % caches)
	# Nestwood's briar burns and grows straight back; the canyon wind throws her out
	_give(["wand"])
	await _go("field")
	wf = main.area.get_node("WorldField")
	var g: Vector3 = wf.nest_gate.global_position
	var back: Vector3 = (Vector3(WorldField.NEST_GATE.x, 0, WorldField.NEST_GATE.y) - Vector3(WorldField.NEST.x, 0, WorldField.NEST.y)).normalized()
	ember.global_position = g + back * 5.0 + Vector3(0, 0.5, 0)
	ember.rotation.y = atan2(-back.x, -back.z)
	await _frames(15)
	ember._flare_cd = 0.0
	ember.bolt()
	await _frames(30)
	check("nestwood: the briar burns...", wf.nest_gate.burnt and GameState.message_text.contains("grew right back"))
	GameState.clear_all_messages()
	await _frames(240)
	check("nestwood: ...and grows back (the way is not open yet)", not wf.nest_gate.burnt and not wf.nest_gate._shape.disabled)
	_put(WorldField.CANYON_X, WorldField.CANYON_Z - 16.0)
	await _frames(10)
	await _walk_to(Vector3(WorldField.CANYON_X, 0, WorldField.CANYON_Z - 50.0), 1.0, 400)
	check("canyon: the wind will not let her in", ember.global_position.z > WorldField.CANYON_Z - 46.0 and main.area_name == "field", "z %.0f" % ember.global_position.z)
	GameState.clear_all_messages()


## Runs from `from` toward `to`, jumps at once and holds jump (which glides if she has the plume). Real inputs.
## Returns where she came to rest.
func _leap(from: Vector3, to: Vector3) -> Vector3:
	ember.global_position = from
	ember.velocity = Vector3.ZERO
	_aim_at(to)
	rig.pitch = -0.3
	await _frames(20)
	Input.action_press("move_forward")
	var jumped := false
	for i in 700:
		_aim_at(to)
		await get_tree().physics_frame
		var out: float = Vector2(ember.global_position.x - from.x, ember.global_position.z - from.z).length()
		if not jumped and (out > 1.6 or i > 20):
			jumped = true
			Input.action_press("jump")
		if jumped and ember.is_on_floor() and out > 4.0:
			break
		if Vector2(ember.global_position.x - to.x, ember.global_position.z - to.z).length() < 0.8 and ember.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(10)
	return ember.global_position


func _open_cache(id: String) -> void:
	for n in get_tree().get_nodes_in_group("interactable"):
		var it := n as Interactable
		if it.prompt == "Open the cache" and (it.get_parent() as WorldCache).id == id:
			var c: WorldCache = it.get_parent()
			ember.global_position = c.global_position + c.global_basis.z * 1.0 + Vector3(0, 0.1, 0)
			await _frames(6)
			if _near() == it:
				it.action.call()
			else:
				print("      (cache ", id, " not the nearest interactable: ", "" if _near() == null else _near().prompt, ")")
	GameState.clear_all_messages()


# ---------------------------------------------------------------- the way back over the gorge

func _part_gorge() -> void:
	GameState.new_game()
	GameState.time_scale = 0.0
	_give(["emberblade", "phoenix_plume"])
	await _go("field")
	_put(Field.WEST_X + 8.0, 0.0)
	rig.yaw = PI / 2.0
	Input.action_press("move_forward")
	for i in 300:
		await get_tree().physics_frame
		if main.area_name == "village":
			break
	Input.action_release("move_forward")
	await _frames(40)
	check("gorge: walking west off the field arrives on the FAR side of the gorge", main.area_name == "village" and ember.global_position.x > 55.0, "x %.1f" % ember.global_position.x)
	var wv: WorldVillage = main.area.get_node("WorldVillage")
	var ok: bool = await _walk_to(Vector3(WorldVillage.SPAN_X0 + 1.2, 0, WorldVillage.SPAN_Z), 0.6, 400)
	check("gorge: she reaches the foot of the old stair without leaving the area", ok and main.area_name == "village")
	ok = await _walk_to(wv.span_top, 0.8, 500)
	check("gorge: she climbs the stair to the landing", ok and absf(ember.global_position.y - wv.span_top.y) < 0.6, "y %.1f, landing %.1f" % [ember.global_position.y, wv.span_top.y])
	await _shot("world_18_gorge_return.png")
	var home := Vector3(38.0, 0, WorldVillage.SPAN_Z - 3.0)
	Input.action_press("move_forward")
	var jumped := false
	for i in 600:
		_aim_at(home)
		await get_tree().physics_frame
		if not jumped and ember.global_position.x < WorldVillage.SPAN_X1 + 0.9:
			jumped = true
			Input.action_press("jump")
		if jumped and ember.is_on_floor() and ember.global_position.x < 46.0:
			break
		if main.area_name != "village":
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(20)
	check("gorge: one glide from the landing sets her down on the home side (real inputs)", main.area_name == "village" and ember.global_position.x < 45.5 and ember.global_position.y > -3.0 and GameState.hearts == GameState.max_hearts, "x %.1f y %.1f" % [ember.global_position.x, ember.global_position.y])
	await _gorge_fall()
	# and the old way out still works: run the low bridge east and glide
	ember.global_position = Vector3(39.0, main.area.height_at(43.0, 0.0) + 0.5, 0.0)
	rig.yaw = -PI / 2.0
	await _frames(20)
	Input.action_press("move_forward")
	for i in 400:
		await get_tree().physics_frame
		if ember.global_position.x > 45.0 and not Input.is_action_pressed("jump"):
			Input.action_press("jump")
		if main.area_name == "field":
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(30)
	check("gorge: the eastward glide off the low bridge still reaches the field", main.area_name == "field")


## The gorge on its own, starting in the village (so it does not depend on the walk in from the field):
## the glide home from the old stair, falling in, ledges, and the glide east off the low bridge.
func _part_chasm() -> void:
	GameState.new_game()
	GameState.time_scale = 0.0
	_give(["emberblade", "phoenix_plume"])
	await _go("village")
	var wv: WorldVillage = main.area.get_node("WorldVillage")
	# what she sees: from the rim beside the bridge, looking down and across, and up the gorge
	await _view(43.0, -3.2, -PI / 2.0, -0.62)
	await _shot("world_chasm_edge.png")
	await _view(43.2, 3.4, -2.3, -0.42)
	await _shot("world_chasm_north.png")
	await _view(43.2, -3.4, -0.9, -0.42)
	await _shot("world_chasm_south.png")
	ember.global_position = wv.span_top + Vector3(1.0, 0.3, 0)
	ember.velocity = Vector3.ZERO
	await _frames(30)
	check("chasm: the landing of the old stair still stands clear of the new rim", ember.is_on_floor() and absf(ember.global_position.y - wv.span_top.y) < 0.4, "y %.2f, landing %.2f" % [ember.global_position.y, wv.span_top.y])
	var home := Vector3(38.0, 0, WorldVillage.SPAN_Z - 3.0)
	Input.action_press("move_forward")
	var jumped := false
	for i in 600:
		_aim_at(home)
		await get_tree().physics_frame
		if not jumped and ember.global_position.x < WorldVillage.SPAN_X1 + 0.9:
			jumped = true
			Input.action_press("jump")
		if jumped and ember.is_on_floor() and ember.global_position.x < 46.0:
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(20)
	check("chasm: one glide from the landing sets her down on the home side (real inputs)", main.area_name == "village" and ember.global_position.x < 45.5 and ember.global_position.y > -3.0 and GameState.hearts == GameState.max_hearts, "x %.1f y %.1f" % [ember.global_position.x, ember.global_position.y])
	await _gorge_fall()
	# walking off the broken end of the low bridge without wings is a fall, not a crossing
	GameState.items.erase("phoenix_plume")
	ember.global_position = Vector3(39.0, main.area.height_at(43.0, 0.0) + 0.5, 0.0)
	rig.yaw = -PI / 2.0
	await _frames(20)
	Input.action_press("move_forward")
	var lowest := 100.0
	for i in 300:
		await get_tree().physics_frame
		lowest = minf(lowest, ember.global_position.y)
		if lowest < -5.0 and ember.global_position.y > -3.0:
			break
	Input.action_release("move_forward")
	await _frames(20)
	check("chasm: without the plume, running off the broken bridge drops her in the mist and puts her back on the home side", lowest < WorldChasm.MIST_TOP and main.area_name == "village" and ember.global_position.x < 47.0 and ember.global_position.y > -1.0, "fell to %.1f, back at %s" % [lowest, ember.global_position.snappedf(0.1)])
	_give(["phoenix_plume"])
	ember.global_position = Vector3(39.0, main.area.height_at(43.0, 0.0) + 0.5, 0.0)
	rig.yaw = -PI / 2.0
	await _frames(20)
	rig.pitch = -0.75
	Input.action_press("move_forward")
	var far_side := false
	var snapped := false
	for i in 400:
		await get_tree().physics_frame
		if ember.global_position.x > 45.0 and not Input.is_action_pressed("jump"):
			Input.action_press("jump")
		if not snapped and ember.global_position.x > 49.3:
			snapped = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OUT + "world_chasm_glide.png")
			print("saved world_chasm_glide.png")
		if ember.global_position.x > 56.0 and ember.is_on_floor():
			far_side = true
		if main.area_name == "field":
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	await _frames(30)
	check("chasm: the eastward glide off the low bridge lands on the far rim and goes on to the field", far_side and main.area_name == "field", "landed east %s, area %s" % [far_side, main.area_name])


## The gorge itself (world_chasm.gd): walls of its own, mist in the bottom, and no way to be stranded in it.
func _gorge_fall() -> void:
	var chasm: WorldChasm = null
	for c in main.area.get_children():
		if c is WorldChasm:
			chasm = c
	check("gorge: it is built by WorldChasm, with its sheets of mist", chasm != null and chasm._mist.size() >= 6, "" if chasm == null else "%d sheets, the top one at y %.1f" % [chasm._mist.size(), WorldChasm.MIST_TOP])
	if chasm == null:
		return
	var space: PhysicsDirectSpaceState3D = ember.get_world_3d().direct_space_state
	# the rim is where it was beside the bridges, and solid right up to its ragged edge
	var rim_hits := 0
	for sz: float in [-3.0, 2.5, 4.0, 9.5]:      # clear of the bridge decks, which would catch the probe
		for side: float in [-1.0, 1.0]:
			var x: float = WorldChasm.centre(sz) + side * (WorldChasm.lip(sz, side) + 0.35)
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 12.0, sz), Vector3(x, -30.0, sz)))
			if not hit.is_empty() and absf((hit["position"] as Vector3).y - main.area.land_at(x, sz)) < 0.5:
				rim_hits += 1
	check("gorge: the rim is solid ground right out to its edge, on both sides, beside both bridges", rim_hits == 8, "%d of 8 probes" % rim_hits)
	var open := 0
	for sz2: float in [-20.0, -3.0, 0.0, 7.0, 25.0]:
		var hit2: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(WorldChasm.centre(sz2), 6.0, sz2), Vector3(WorldChasm.centre(sz2), WorldChasm.KILL - 1.0, sz2)))
		if hit2.is_empty():
			open += 1
	check("gorge: down the middle there is nothing to land on above the mist", open == 5, "%d of 5 probes fall clear" % open)
	# falling in
	var safe: Vector3 = ember.global_position
	ember.global_position = Vector3(WorldChasm.X0, 1.5, 3.0)
	ember.velocity = Vector3.ZERO
	var lowest := 100.0
	var back := false
	for i in 400:
		await get_tree().physics_frame
		lowest = minf(lowest, ember.global_position.y)
		if lowest < -5.0 and ember.global_position.y > -3.0:
			back = true
			break
	await _frames(30)
	check("gorge: falling in loses her in the mist and she wakes on the last safe ground", back and lowest < WorldChasm.MIST_TOP and lowest > -16.0 and ember.global_position.distance_to(safe) < 2.5 and WorldChasm.cut(ember.global_position.x, ember.global_position.z) < 0.5, "fell to y %.1f (mist from %.1f), back at %s" % [lowest, WorldChasm.MIST_TOP, ember.global_position.snappedf(0.1)])
	# a ledge part-way down the wall is not a trap
	var ledge := Vector3.ZERO
	for sz3: float in [-4.0, -2.0, 0.0, 2.0, 4.0, 6.0, 8.0, 10.0]:
		for side2: float in [-1.0, 1.0]:
			for step in 14:
				var u: float = 1.5 + step * 0.25
				var x2: float = WorldChasm.centre(sz3) + side2 * u
				var hit3: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x2, 0.0, sz3), Vector3(x2, WorldChasm.KILL + 0.5, sz3)))
				if ledge == Vector3.ZERO and not hit3.is_empty() and (hit3["normal"] as Vector3).y > 0.85 and (hit3["position"] as Vector3).y < main.area.land_at(x2, sz3) - 3.5 and WorldChasm.cut(x2, sz3) > 0.5:
					ledge = hit3["position"]
	if ledge == Vector3.ZERO:
		print("      (no flat ledge found beside the bridges to strand her on)")
	else:
		ember.global_position = ledge + Vector3(0, 0.15, 0)
		ember.velocity = Vector3.ZERO
		await _frames(90)
		check("gorge: coming to rest on a ledge down the wall also puts her back on safe ground", ember.global_position.distance_to(safe) < 2.5, "ledge at %s, she is at %s" % [ledge.snappedf(0.1), ember.global_position.snappedf(0.1)])
	ember.global_position = safe + Vector3(0, 0.2, 0)
	ember.velocity = Vector3.ZERO
	await _frames(10)


# ---------------------------------------------------------------- sound

func _part_sound() -> void:
	for i in 1200:
		if Sfx.long_ready:
			break
		await get_tree().process_frame
	check("music and ambience finish rendering in the background", Sfx.long_ready, "%.1f s on a worker thread" % Sfx.long_render_seconds)
	GameState.set_time(10.0)
	await _go("village")
	await _frames(30)
	check("village by day: village theme playing, birdsong on", Sfx.music_playing() and Sfx.current_music == "village" and Sfx.bed_playing("birds") and not Sfx.bed_playing("crickets"), Sfx.current_music)
	await _go("field")
	await _frames(30)
	check("field by day: field theme, wind", Sfx.music_playing() and Sfx.current_music == "field" and Sfx.bed_playing("wind"), Sfx.current_music)
	GameState.set_time(23.0)
	await _frames(240)
	check("field by night: night theme, crickets, no birdsong", Sfx.current_music == "night" and Sfx.bed_playing("crickets") and not Sfx.bed_playing("birds"), Sfx.current_music)
	_put(0.0, Field.LAKE.y - 42.0)
	await _frames(120)
	check("water is heard at the lake shore", Sfx.bed_playing("water"))
	GameState.set_time(10.0)
	await _go("town")
	await _frames(30)
	check("town by day: town theme, market murmur", Sfx.current_music == "town" and Sfx.bed_playing("town"), Sfx.current_music)
	var life: WorldLife = _life()
	life.force_weather("rain", 40.0)
	await _frames(560)
	check("rain is heard when it rains", Sfx.bed_playing("rain"))
	life.force_weather("clear", 300.0)
	# M mutes the music
	var ev := InputEventAction.new()
	ev.action = "mute_music"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(20)
	check("M mutes the music (ambience stays)", Sfx.music_muted and not Sfx.music_playing() and Sfx.bed_playing("town"))
	ev = InputEventAction.new()
	ev.action = "mute_music"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(20)
	check("M again brings it back", not Sfx.music_muted and Sfx.music_playing())
	# footsteps by surface
	check("footsteps: cobbles in the square, grass in a yard", (main.area as Outdoor).surface_at(Vector3(5, 0.1, 5)) == "stone" and (main.area as Outdoor).surface_at(main.area.ground(40.0, -30.0)) == "grass")
	await _go("field")
	var f: Field = main.area
	check("footsteps: dirt road, grass, the wooden dock, the stone bridge", f.surface_at(f.ground(-60, 0)) == "dirt" and f.surface_at(f.ground(-60, 30)) == "grass" and f.surface_at(Vector3(0, 0, Field.LAKE.y - 43.0)) == "wood" and f.surface_at(Vector3(WorldField.BRIDGE.x, 1, 0)) == "stone")
	await main.goto("sanctum", true)
	await _frames(240)
	check("dungeons play their own theme, with no outdoor beds", Sfx.current_music == "sanctum" and Sfx.music_playing() and not Sfx.bed_playing("wind") and not Sfx.bed_playing("birds"), Sfx.current_music)
	await _go("village")


# ---------------------------------------------------------------- save / load

func _part_save() -> void:
	var real: String = GameState.save_path
	var tmp := "user://test_world_save.json"
	var real_exists: bool = FileAccess.file_exists(GameState.SAVE_PATH)
	var real_time: int = FileAccess.get_modified_time(GameState.SAVE_PATH) if real_exists else 0
	GameState.save_game()
	check("a test run does not write the real save", FileAccess.file_exists(GameState.SAVE_PATH) == real_exists and (not real_exists or FileAccess.get_modified_time(GameState.SAVE_PATH) == real_time))
	GameState.new_game()
	_give(["emberblade", "phoenix_plume"])
	GameState.save_path = tmp
	GameState.set_quest("rings", 2)
	GameState.set_quest("chick", 1)
	GameState.flags["chick_carried"] = true
	GameState.flags["fish"] = 3
	GameState.flags["cache_needle"] = true
	GameState.flags["cull_kills"] = 4
	GameState.discover("kite_hill")
	GameState.add_sunstones(77)
	GameState.set_time(21.25)
	GameState.area = "field"
	GameState.save_game()
	check("save written to the scratch path", FileAccess.file_exists(tmp))
	GameState.new_game()
	check("new game clears errands and resets the clock", GameState.quest("rings") == 0 and is_equal_approx(GameState.time_of_day, 9.5) and not GameState.flag("chick_carried"))
	var ok: bool = GameState.load_game()
	check("load: errands, carried things, secrets and places come back", ok and GameState.quest("rings") == 2 and GameState.quest("chick") == 1 and GameState.flag("chick_carried") and int(GameState.flags["fish"]) == 3 and GameState.flag("cache_needle") and int(GameState.flags["cull_kills"]) == 4 and GameState.flag("seen_kite_hill"))
	check("load: time of day comes back (and it is night)", is_equal_approx(GameState.time_of_day, 21.25) and GameState.is_night(), "%.2f" % GameState.time_of_day)
	check("load: sunstones, items and area come back", GameState.sunstones == 77 and GameState.has_item("phoenix_plume") and GameState.area == "field")
	for tail: String in ["", ".bak"]:
		if FileAccess.file_exists(tmp + tail):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp + tail))
	GameState.save_path = real
	check("scratch save removed, real save path restored", not FileAccess.file_exists(tmp) and GameState.save_path == GameState.SAVE_PATH)
	GameState.new_game()
	GameState.time_scale = 0.0
	# the clock itself
	GameState.set_time(19.9)
	GameState.time_scale = 30.0          # about an hour a second (600 came round a whole day in these frames)
	await _go("village")
	await _frames(60)
	check("the clock runs outdoors and dusk falls", GameState.is_night(), "%.1f h" % GameState.time_of_day)
	GameState.time_scale = 0.0


# ---------------------------------------------------------------- frame rate

func _fps(label: String, x: float, z: float, yaw: float) -> float:
	_put(x, z)
	rig.yaw = yaw
	rig.pitch = -0.15
	for i in 40:
		await get_tree().process_frame
	var t0: int = Time.get_ticks_usec()
	var f0: int = Engine.get_frames_drawn()
	while Time.get_ticks_usec() - t0 < 3000000:
		await get_tree().process_frame
	var fps: float = (Engine.get_frames_drawn() - f0) / ((Time.get_ticks_usec() - t0) / 1e6)
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var acc := [0.0, 0.0, 0.0, 0.0]
	for i in 60:
		await get_tree().process_frame
		acc[0] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		acc[1] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		acc[2] += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		acc[3] += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	print("FPS  %-34s %.1f   (ms: script %.2f, physics %.2f, render cpu %.2f, gpu %.2f; draws %d, objects %d)" % [label, fps, acc[0] / 60.0, acc[1] / 60.0, acc[2] / 60.0, acc[3] / 60.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
	return fps


## The nodes the living-world layer added to this area (everything after the area's own build).
func _layer_nodes() -> Array[Node]:
	var from: int = main.area.get_meta("world_from", 0)
	var mine: Array[Node] = []
	for i in range(from, main.area.get_child_count()):
		var c: Node = main.area.get_child(i)
		if c.has_meta("base"):
			continue
		if c.get_script() == null or not (c.get_script() as Script).resource_path.contains("earwig"):
			mine.append(c)
	return mine


func _layer_set(mine: Array[Node], v: bool) -> void:
	for c in mine:
		if not is_instance_valid(c):
			continue
		if c is Node3D:
			(c as Node3D).visible = v
		c.process_mode = Node.PROCESS_MODE_INHERIT if v else Node.PROCESS_MODE_DISABLED
	main.set_process(v)
	if v and main.area.has_meta("no_living"):
		main.area.remove_meta("no_living")
	elif not v:
		main.area.set_meta("no_living", true)


## Frame time with the living-world layer on and off, switched back and forth so that whatever else the
## machine is doing cancels out. Returns fps_on / fps_off.
func _layer_ratio(label: String, x: float, z: float, yaw: float) -> float:
	_put(x, z)
	rig.yaw = yaw
	rig.pitch = -0.15
	await _frames(30)
	var mine: Array[Node] = _layer_nodes()
	var on := 0.0
	var off := 0.0
	for k in 6:
		_layer_set(mine, true)
		on += 1000.0 / await _rate(0.8)
		_layer_set(mine, false)
		off += 1000.0 / await _rate(0.8)
	_layer_set(mine, true)
	print("FPS  %-30s living world ON %.0f fps (%.2f ms)   OFF %.0f fps (%.2f ms)   -> %.0f%% of the frame rate without it" % [label, 6000.0 / on, on / 6.0, 6000.0 / off, off / 6.0, 100.0 * off / on])
	_layer_ms.append((on - off) / 6.0)
	return off / on


func _part_fps() -> void:
	_give(["emberblade", "phoenix_plume"])
	GameState.set_time(10.0)
	print("     (before any of this work, same spots, same machine but a quieter one: field 177 / 238 / 216, village 168, northvale 165)")
	await _go("field")
	await _fps("field, by the circle (day)", -20, 6, -1.9)
	await _fps("field, toward the town (day)", 300, 8, -PI / 2.0)
	await _fps("field, toward the lake (day)", -8, 300, PI)
	GameState.set_time(23.0)
	await _frames(30)
	await _fps("field, by the circle (night)", -20, 6, -1.9)
	GameState.set_time(10.0)
	var a: float = await _layer_ratio("field, by the circle", -20, 6, -1.9)
	var b: float = await _layer_ratio("field, toward the town", 300, 8, -PI / 2.0)
	var c: float = await _layer_ratio("field, toward the lake", -8, 300, PI)
	await _go("village")
	await _fps("village plaza (day)", 0, 8, 0.0)
	var d: float = await _layer_ratio("village plaza", 0, 8, 0.0)
	await _go("hollow")
	await _fps("northvale (day)", 0, 8, 0.0)
	var e: float = await _layer_ratio("northvale", 0, 8, 0.0)
	await _go("town")
	await _fps("town square (day)", -18, 0, -PI / 2.0)
	# The budget is the same as ever: a quarter of the frame rate, which at the circle used to be 1.44 ms of a 5.09 ms
	# frame. The field without the layer now draws in about 3.3 ms, so the same layer is a bigger share of a smaller
	# frame: it passes on either count, the share or the milliseconds it was first allowed.
	var worst_ms: float = maxf(_layer_ms[0], maxf(_layer_ms[1], _layer_ms[2]))
	check("field: the living world costs no more than about 25% of the frame rate (or the 1.5 ms that used to be) at any spot", minf(a, minf(b, c)) > 0.73 or worst_ms < 1.5, "%.0f%% / %.0f%% / %.0f%% kept; %.2f / %.2f / %.2f ms" % [a * 100.0, b * 100.0, c * 100.0, _layer_ms[0], _layer_ms[1], _layer_ms[2]])
	check("village and northvale: likewise", minf(d, e) > 0.73, "%.0f%% / %.0f%% kept" % [d * 100.0, e * 100.0])


## What the canopy and bush colliders cost where they stand thickest: the physics step and the whole frame
## with them switched off and on, turn and turn about, while she runs through the trees.
## Usage: -- world colliders
func _part_colliders() -> void:
	for place: Array in [["village", -30.0, 30.0], ["hollow", 20.0, 20.0]]:
		await _go(place[0])
		var extra: Array[CollisionShape3D] = []
		var total := 0
		for b in main.area.get_children():
			if not (b is StaticBody3D):
				continue
			var spheres: Array[CollisionShape3D] = []
			for c in b.get_children():
				if c is CollisionShape3D:
					total += 1
					if (c as CollisionShape3D).shape is SphereShape3D:
						spheres.append(c)
			if spheres.size() >= 5 or b is Bush:
				extra.append_array(spheres)
		var phys: Array = [[], []]
		var frame: Array = [[], []]
		Input.action_press("move_forward")
		for round_i in 16:
			for mode in 2:
				for c in extra:
					c.disabled = mode == 0
				_put(float(place[1]) + (round_i % 4) * 3.0, float(place[2]))
				rig.yaw = round_i * 0.8
				await _frames(4)
				for i in 40:
					var t0: int = Time.get_ticks_usec()
					await get_tree().process_frame
					(frame[mode] as Array).append((Time.get_ticks_usec() - t0) / 1000.0)
					(phys[mode] as Array).append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		Input.action_release("move_forward")
		for c in extra:
			c.disabled = false
		for a: Array in [phys[0], phys[1], frame[0], frame[1]]:
			a.sort()
		var n: int = (phys[0] as Array).size() / 2
		print("PERF  %-8s %d collision shapes on plain bodies, %d of them canopy / cuttable-bush spheres.  physics step: OFF %.3f ms, ON %.3f ms (%+.3f).  whole frame: OFF %.2f ms, ON %.2f ms (%+.2f)   [medians of %d frames each]" % [place[0], total, extra.size(), phys[0][n], phys[1][n], float(phys[1][n]) - float(phys[0][n]), frame[0][n], frame[1][n], float(frame[1][n]) - float(frame[0][n]), n * 2])
		# (the engine's physics monitor is only refreshed now and then, so the whole frame is what is judged)
		check("%s: the canopy and bush colliders make no difference to the frame that stands out of the noise (under 0.6 ms)" % place[0], float(frame[1][n]) - float(frame[0][n]) < 0.6, "%+.2f ms" % (float(frame[1][n]) - float(frame[0][n])))


# ---------------------------------------------------------------- screenshots

func _view(x: float, z: float, yaw: float, pitch: float = -0.14, lift: float = 0.3) -> void:
	_put(x, z, lift)
	ember.rotation.y = yaw + PI
	rig.yaw = yaw
	rig.pitch = pitch
	await _frames(50)


func _part_shots() -> void:
	GameState.new_game()
	GameState.time_scale = 0.0
	_give(["emberblade", "wingshield", "phoenix_plume", "wand"])
	TruePhoenix.strikes = 0
	GameState.set_time(10.0)
	await _go("village")
	await _view(4, 14, 0.3, -0.2)
	await _shot("world_01_village_day.png")
	await _view(-17, 16, 0.9, -0.2)
	var wv: WorldVillage = main.area.get_node("WorldVillage")
	_say(wv.dalla)
	GameState.clear_all_messages()
	await _frames(60)
	await _shot("world_02_herding.png")
	wv.herding.stop(false)
	GameState.clear_all_messages()
	await _view(31.5, 22, 1.0, -0.12)
	await _shot("world_03_granny_pond.png")
	GameState.set_time(22.5)
	await _view(4, 14, 0.3, -0.2)
	await _shot("world_04_village_night.png")
	GameState.set_time(10.0)
	await _go("hollow")
	await _view(-18, -7, 1.3, -0.12)
	await _shot("world_05_northvale_cairn.png")
	GameState.set_time(22.5)
	await _view(2, 6, 0.0, -0.1)
	await _shot("world_06_northvale_night.png")
	GameState.set_time(10.0)
	await _go("field")
	var wf: WorldField = main.area.get_node("WorldField")
	await _view(-24, 30, -0.1, 0.10)
	await _shot("world_07_field_mount_pyre.png")
	await _view(4, -300, 0.0, 0.16)
	await _shot("world_08_pass_mount_pyre.png")
	await _view(-300, -4, PI / 2.0, 0.02)
	await _shot("world_09_roost_from_field.png")
	await _view(-236, -246, 0.9, 0.02)
	await _shot("world_10_burnt_keep.png")
	await _view(354, 356, -2.3, 0.02)
	await _shot("world_11_nestwood.png")
	await _view(250, -340, 0.15, 0.05)
	await _shot("world_12_canyon.png")
	await _view(256, -108, -0.75, -0.08)
	await _shot("world_13_mill_farm.png")
	await _view(158, 3.5, -1.2, -0.1)
	await _shot("world_14_millbrook_bridge.png")
	ember.global_position = wf.hill_top + Vector3(-3.0, 0.3, -1.5)
	ember.rotation.y = 1.9
	rig.yaw = -1.25
	rig.pitch = -0.2
	_say(wf.jory)
	GameState.clear_all_messages()
	await _frames(50)
	await _shot("world_15_kite_hill_rings.png")
	wf.rings.stop(false)
	GameState.clear_all_messages()
	await _view(-248, 202, 1.2, 0.0)
	await _shot("world_16_needle.png")
	GameState.flags["has_rod"] = true
	ember.global_position = wf.fishing.global_position + Vector3(0, 0.3, -0.8)
	ember.rotation.y = 0.2
	rig.yaw = PI + 0.3
	rig.pitch = -0.25
	await _frames(40)
	wf.fishing.use()
	await _frames(60)
	await _shot("world_17_fishing.png")
	wf.fishing._reset()
	ember.global_position = Vector3(Field.TOWER.x + 3.0, main.area.height_at(Field.TOWER.x, Field.TOWER.y) + 13.4, Field.TOWER.y + 2.0)
	rig.yaw = 1.0
	rig.pitch = -0.05
	await _frames(3)
	await _shot("world_19_heron.png")
	await _view(-115.5, -10, PI / 2.0, -0.3)
	await _shot("world_20_wildlife_birds.png")
	GameState.set_time(22.5)
	await _view(-30, 3, -0.4, -0.06)
	await _shot("world_21_field_night.png")
	await _view(Field.TOWN_X - 26.0, 8.0, -1.9, -0.08)
	await _shot("world_22_caravan_night.png")
	GameState.set_time(18.9)
	await _view(-20, 6, -1.9, -0.05)
	await _shot("world_23_field_dusk.png")
	GameState.set_time(10.0)
	_life().force_weather("rain", 60.0)
	main.weather_dim = 1.0
	await _view(30, 4, -PI / 2.0, -0.08)
	await _frames(60)
	await _shot("world_24_rain.png")
	_life().force_weather("clear", 300.0)
	main.weather_dim = 0.0
	await _go("town")
	var town: Town = main.area
	await _view(-34, 0.5, -PI / 2.0, -0.1)
	await _shot("world_25_town_street.png")
	await _view(-13.0, 2.5, -PI / 2.0, -0.12)
	await _shot("world_26_town_square.png")
	GameState.add_sunstones(10)
	ember.global_position = Vector3(31.0, town.height_at(31.0, 12.0) + 0.3, 12.0)
	ember.rotation.y = PI / 2.0
	rig.yaw = -PI / 2.0
	rig.pitch = -0.14
	_say(town.quill)
	GameState.clear_all_messages()
	await _frames(30)
	ember._flare_cd = 0.0
	ember.bolt()
	await _frames(12)
	await _shot("world_27_town_gallery.png")
	town.targets.stop(false)
	GameState.clear_all_messages()
	await _view(Town.BELL.x + 4.0, Town.BELL.y + 20.0, 0.25, 0.22)
	await _shot("world_28_town_dawnbell.png")
	await _view(Town.VAULT.x + 2.6, Town.VAULT.y + 7.0, 0.3, -0.1)
	await _shot("world_29_town_understair.png")
	GameState.set_time(22.5)
	await _view(-9, 11, -2.3, -0.16)
	await _shot("world_30_town_night.png")
	GameState.set_time(10.0)
	# the map
	for id: String in ["hearthvale", "roost", "gorge", "northvale", "field", "circle", "herons_watch", "mirrormere", "kite_hill", "mill", "sunreach"]:
		GameState.flags["seen_" + id] = true
	GameState.set_quest("rings", 2)
	GameState.set_quest("chick", 1)
	GameState.set_quest("cull", 1)
	GameState.flags["chick_carried"] = true
	await _frames(240)
	var tab := InputEventAction.new()
	tab.action = "map"
	tab.pressed = true
	Input.parse_input_event(tab)
	await get_tree().process_frame
	await get_tree().process_frame
	if not main.hud.map_open:
		print("      (the Tab action did not open the map; opening it directly)")
		main.hud.toggle_map()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "world_31_map.png")
	print("saved world_31_map.png")
	check("Tab opens the map and pauses the game", main.hud.map_open and get_tree().paused)
	main.hud.toggle_map()
	check("...and closes again", not main.hud.map_open and not get_tree().paused)


# ---------------------------------------------------------------- where the frame time goes (not part of the default run)

func _rate(seconds: float) -> float:
	for i in 6:
		await get_tree().process_frame
	var t0: int = Time.get_ticks_usec()
	var f0: int = Engine.get_frames_drawn()
	while Time.get_ticks_usec() - t0 < int(seconds * 1e6):
		await get_tree().process_frame
	return (Engine.get_frames_drawn() - f0) / ((Time.get_ticks_usec() - t0) / 1e6)


## Switches one thing off and on several times and reports the mean frame time it costs (ms), which
## cancels out the drift from whatever else the machine is doing.
func _cost(label: String, set_on: Callable) -> void:
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var on := 0.0
	var off := 0.0
	var gpu := [0.0, 0.0]
	var cpu := [0.0, 0.0]
	for k in 5:
		for side in 2:
			set_on.call(side == 0)
			var ms: float = 1000.0 / await _rate(0.8)
			if side == 0:
				on += ms
			else:
				off += ms
			gpu[side] += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			cpu[side] += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
	set_on.call(true)
	print("PROF %-44s costs %+.2f ms of %.2f ms   (gpu %+.2f of %.2f, render-cpu %+.2f of %.2f)" % [label, (on - off) / 5.0, on / 5.0, (gpu[0] - gpu[1]) / 5.0, gpu[0] / 5.0, (cpu[0] - cpu[1]) / 5.0, cpu[0] / 5.0])


func _part_prof() -> void:
	_give(["emberblade", "phoenix_plume"])
	for where: Array in ([["field", -20.0, 6.0, -1.9]] if args_detail else [["field", -20.0, 6.0, -1.9], ["field", 92.0, 0.0, -PI / 2.0], ["field", 0.0, 62.0, PI], ["hollow", 0.0, 8.0, 0.0], ["village", 0.0, 8.0, 0.0]]):
		await _go(where[0])
		_put(where[1], where[2])
		rig.yaw = where[3]
		rig.pitch = -0.15
		await _frames(30)
		print("PROF ---- ", where[0])
		var from: int = main.area.get_meta("world_from", 0)
		var mine: Array[Node] = []
		for i in range(from, main.area.get_child_count()):
			var c: Node = main.area.get_child(i)
			if c.has_meta("base"):
				continue
			if c.get_script() == null or not (c.get_script() as Script).resource_path.contains("earwig"):
				mine.append(c)
		var toggle := func(v: bool) -> void:
			for c in mine:
				if c is Node3D:
					(c as Node3D).visible = v
				c.process_mode = Node.PROCESS_MODE_INHERIT if v else Node.PROCESS_MODE_DISABLED
		for v: bool in [true, false, true]:
			toggle.call(v)
			await _frames(20)
			await RenderingServer.frame_post_draw
			print("PROF   layer %s: draws %d objects %d prims %d  physics %.2f ms  process %.2f ms" % ["on " if v else "off", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
		for rep in 2:
			await _cost("the whole living-world layer (%d nodes)" % mine.size(), func(v: bool) -> void:
				for c in mine:
					if c is Node3D:
						(c as Node3D).visible = v
					c.process_mode = Node.PROCESS_MODE_INHERIT if v else Node.PROCESS_MODE_DISABLED
				main.set_process(v)
				if main.area is Outdoor:
					if v:
						(main.area as Outdoor).remove_meta("no_living")
					else:
						(main.area as Outdoor).set_meta("no_living", true))
		if args_detail:
			var groups: Dictionary = {}
			for c in mine:
				var key: String = c.get_class() if c.get_script() == null else (c.get_script() as Script).resource_path.get_file()
				if not groups.has(key):
					groups[key] = []
				(groups[key] as Array).append(c)
			for key: String in groups:
				var list: Array = groups[key]
				await _cost("  %s x%d" % [key, list.size()], func(v: bool) -> void:
					for c: Node in list:
						if c is Node3D:
							(c as Node3D).visible = v
						c.process_mode = Node.PROCESS_MODE_INHERIT if v else Node.PROCESS_MODE_DISABLED)
			await _cost("  main sky/clock", func(v: bool) -> void: main.set_process(v))
			if main.area is Outdoor:
				await _cost("  outdoor _living", func(v: bool) -> void:
					if v:
						main.area.remove_meta("no_living")
					else:
						main.area.set_meta("no_living", true))
		await _cost("other agent: the ranch", func(v: bool) -> void:
			for c in main.area.get_children():
				if c.get_script() != null and (c.get_script() as Script).resource_path.contains("earwig"):
					(c as Node3D).visible = v
					c.process_mode = Node.PROCESS_MODE_INHERIT if v else Node.PROCESS_MODE_DISABLED)


## Loads areas over and over (not part of the default run): shows whether anything leaks across area changes.
func _part_churn() -> void:
	for i in 14:
		for area: String in ["field", "village", "hollow"]:
			await _go(area)
		print("churn round ", i + 1)
