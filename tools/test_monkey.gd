extends Node
## A player who does anything at all: runs, jumps, swings, talks, rides, dies and leaves, at random, everywhere.
## It knows nothing about the game; it only watches for what must never happen: script errors, falling out of
## the world, controls that stay dead, a place nothing gets her out of, a number that is not a number.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_monkey.tscn -- play area=field seed=1 secs=240 [late|early]
## `hop` sets her down somewhere else in the area every 25 seconds, so that she sees rooms she could not have opened
## `rush` leaves for another area every few seconds, whatever is going on, with one heart left.
## (she may then well be shut in, so being stuck is not counted). `late` (the default) gives her everything; `early` only sword and shield. Prints one FOUND line per trouble.

const ALL: Array[String] = ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle", "updraft", "breath"]
const TAPS: Array[String] = ["jump", "attack", "interact", "flare", "ash", "egg", "rekindle", "breath", "hint", "map", "pause", "ui_cancel", "ui_accept", "whistle"]
const ODDS: Array[float] = [0.24, 0.20, 0.17, 0.07, 0.06, 0.05, 0.04, 0.03, 0.02, 0.012, 0.012, 0.02, 0.03, 0.02]

const RUSH: Array[String] = ["village", "home", "smithy", "barrow", "hollow", "sanctum", "field", "shrine", "town", "pyre", "mine", "forge", "nestwood", "heartwood", "grounds", "keep", "canyon", "aerie", "shore", "seacave", "gorge", "ashlands", "glasshouse", "understair", "thehollow"]

var rng := RandomNumberGenerator.new()
var main: Node
var ember: EmberPlayer
var found := {}
var places := {}
var held := {}
var opt := {}


func trouble(kind: String, what: String) -> void:
	var key: String = kind + " " + main.area_name
	found[key] = int(found.get(key, 0)) + 1
	if int(found[key]) <= 3:
		print("FOUND %s in %s: %s" % [kind, main.area_name, what])


func press(a: String, on: bool) -> void:
	if not InputMap.has_action(a) or bool(held.get(a, false)) == on:
		return
	held[a] = on
	var ev := InputEventAction.new()
	ev.action = a
	ev.pressed = on
	ev.strength = 1.0 if on else 0.0
	Input.parse_input_event(ev)


func key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)


## Somewhere with a floor and air over it, near a thing she can use or an enemy, or anywhere at all.
func hop_to_somewhere() -> void:
	var spots: Array[Vector3] = []
	for n: Node in main.area.find_children("*", "Node3D", true, false):
		if n is Interactable or n.is_in_group("enemy") or n is Chest or n is Pot:
			spots.append((n as Node3D).global_position)
	var space := ember.get_world_3d().direct_space_state
	for k in 40:
		var at: Vector3 = spots[rng.randi() % spots.size()] if not spots.is_empty() else ember.global_position
		at += Vector3(rng.randf_range(-2.5, 2.5), 0.0, rng.randf_range(-2.5, 2.5))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.6, 0), at - Vector3(0, 4, 0), 1))
		if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.8:
			ember.global_position = (hit["position"] as Vector3) + Vector3(0, 0.1, 0)
			ember.velocity = Vector3.ZERO
			GameState.keys = 1
			return


func steer(v: Vector2) -> void:
	press("move_left", v.x < -0.35)
	press("move_right", v.x > 0.35)
	press("move_forward", v.y < -0.35)
	press("move_back", v.y > 0.35)


func equip() -> void:
	for it: String in (ALL.slice(0, 2) if opt.has("early") else ALL):
		GameState.items[it] = true
	if not opt.has("early"):
		GameState.flags["earwig"] = true
		GameState.max_hearts = 8
	GameState.sunstones = 500
	GameState.hearts = GameState.max_hearts
	GameState.clear_all_messages()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1) if a.contains("=") else "1"
	var secs := float(opt.get("secs", "240"))
	var start: String = opt.get("area", "village")
	rng.seed = int(opt.get("seed", "1")) * 7919 + start.hash()
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 30:
		await get_tree().physics_frame
	ember = main.player
	EmberPlayer.quick_death = false
	GameState.save_path = "user://monkey_%s_%s.json" % [start, opt.get("seed", "1")]
	equip()
	await main.goto(start)
	var dir := Vector2.UP
	var turn_t := 0.0
	var anchor: Vector3 = ember.global_position
	var still := 0.0
	var dead := 0.0
	var deaths := 0
	var was_dying := false
	var frames := int(secs * 60.0)
	var back := 0
	var quits := 0
	for f in frames:
		await get_tree().physics_frame
		if not is_instance_valid(ember) or not is_instance_valid(main) or not main.is_inside_tree():
			# she chose Quit: a new scene is on its way, find it and go on
			quits += 1
			get_tree().paused = false
			for i in 60:
				await get_tree().physics_frame
			main = get_tree().get_first_node_in_group("main")
			if main == null:
				print("FOUND restart: nothing came back after Quit")
				break
			ember = main.player
			equip()
			await main.goto(start)
			anchor = ember.global_position
			continue
		var dt := 1.0 / 60.0
		places[main.area_name] = float(places.get(main.area_name, 0.0)) + dt
		turn_t -= dt
		if turn_t <= 0.0:
			turn_t = rng.randf_range(0.3, 3.5)
			dir = Vector2.ZERO if rng.randf() < 0.08 else Vector2.UP.rotated(rng.randf() * TAU)
			main.rig.yaw += rng.randf_range(-1.2, 1.2)
			steer(dir)
			press("block", rng.randf() < 0.18)
		if f % 7 == 0:
			for a in TAPS:
				if bool(held.get(a, false)) and (a != "jump" or rng.randf() < 0.3):
					press(a, false)
			if rng.randf() < 0.55:
				var roll := rng.randf()
				for i in TAPS.size():
					roll -= ODDS[i]
					if roll <= 0.0:
						press(TAPS[i], true)
						break
		if opt.has("hop") and f % 1500 == 1499 and not ember.frozen and not ember.dying and not get_tree().paused:
			hop_to_somewhere()
			anchor = ember.global_position
			still = 0.0
		if opt.has("rush"):
			if f % 300 == 299:
				GameState.hearts = 1
				hop_to_somewhere()
			if f % 660 == 659:
				if rng.randf() < 0.3:
					ember.hurt(9, ember.global_position + Vector3(0.4, 0, 0))          # in the middle of dying
					for i in rng.randi_range(1, 200):
						await get_tree().physics_frame
				get_tree().paused = false
				await main.goto(RUSH[rng.randi() % RUSH.size()])
				anchor = ember.global_position
				still = 0.0
				continue
		var p: Vector3 = ember.global_position
		if not p.is_finite() or not ember.velocity.is_finite():
			trouble("not a number", "%s %s" % [p, ember.velocity])
			await main.goto(start)
			continue
		if ember.dying and not was_dying:
			deaths += 1
		was_dying = ember.dying
		if p.y < -140.0 or absf(p.x) > 900.0 or absf(p.z) > 900.0:
			trouble("out of the world", "%s, last at %s" % [p, anchor])
			await main.goto(start)
			anchor = ember.global_position
			still = 0.0
			continue
		# dead controls: frozen, dying or paused far longer than any scene lasts
		if ember.frozen or ember.dying or get_tree().paused:
			dead += dt
			if get_tree().paused and f % 12 == 0:
				# menus, shops and the map listen to a real keyboard; after a while she wants out
				var keys: Array[Key] = [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_E, KEY_TAB, KEY_ESCAPE]
				var code: Key = KEY_ESCAPE if dead > 6.0 else keys[rng.randi() % keys.size()]
				var ids: Array = main.hud.menu.item_ids() if main.hud.pause_open else []
				if code in [KEY_ENTER, KEY_E] and main.hud.pause_open and str(ids[clampi(main.hud.menu.sel, 0, ids.size() - 1)]).contains("quit"):
					code = KEY_UP                     # anything but switching the game off
				key(code)
			if dead > 75.0:
				trouble("controls dead", "frozen %s dying %s paused %s at %s, text '%s', map %s pause %s page %s pending %s" % [ember.frozen, ember.dying, get_tree().paused, p, GameState.message_text.left(60), main.hud.map_open, main.hud.pause_open, main.hud.menu.page, main.hud.menu._pending.is_valid()])
				for n: Node in get_tree().root.find_children("*", "ShopMenu", true, false):
					print("   a shop is open: ", n.get_path())
				get_tree().paused = false
				ember.frozen = false
				await main.goto(start)
				dead = 0.0
		else:
			dead = 0.0
			if p.distance_to(anchor) > 3.0:
				anchor = p
				still = 0.0
			else:
				still += dt
			if still > 20.0 and still < 21.0 and f % 15 == 0 and opt.has("watch"):
				var st := {}
				for pr: Dictionary in ember.get_property_list():
					if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and typeof(ember.get(pr["name"])) in [TYPE_BOOL, TYPE_FLOAT, TYPE_STRING, TYPE_VECTOR3, TYPE_INT] and ember.get(pr["name"]):
						st[pr["name"]] = ember.get(pr["name"])
				print("WATCH %s vel %s text '%s' %s" % [p, ember.velocity, GameState.message_text.left(40), st])
			if still > 60.0 and opt.has("hop"):
				hop_to_somewhere()
				anchor = ember.global_position
				still = 0.0
			if still > 60.0:
				trouble("stuck", "60 s within 3 m of %s (floor %s, mounted %s, swimming %s, act %s)" % [anchor.snapped(Vector3.ONE * 0.1), ember.is_on_floor(), ember.is_mounted(), ember.swimming, ember.model.get("_act")])
				await main.goto(start)
				anchor = ember.global_position
				still = 0.0
				back += 1
		if not ember.dying and GameState.hearts > 0 and rng.randf() < 0.0004:
			GameState.hearts = GameState.max_hearts
	for a: String in held:
		press(a, false)
	# whatever she has done, the journey must come back out of the save as it went in
	GameState.save_game()
	var kept := [GameState.sunstones, GameState.items.duplicate(true), GameState.flags.keys().size(), GameState.max_hearts]
	if not GameState.load_game() or kept[0] != GameState.sunstones or (kept[1] as Dictionary).size() != GameState.items.size() or kept[2] != GameState.flags.keys().size() or kept[3] != GameState.max_hearts:
		found["save"] = 1
		print("FOUND save: it did not come back as it went in")
	DirAccess.remove_absolute(GameState.save_path)
	print("DONE %s seed %s: %d s, %d deaths, been in %s, trouble %s" % [start, opt.get("seed", "1"), int(secs), deaths, places.keys(), found])
	get_tree().paused = false
	get_tree().quit(0 if found.is_empty() else 1)
