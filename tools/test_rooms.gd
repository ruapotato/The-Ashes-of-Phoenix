extends Node
## What every dungeon's rooms owe her: a locked door is in chains (and only a locked door is), a room whose
## doors shut on a fight has pots with hearts in them, whole again when the fight begins again, and the first
## fight room of the Sanctum hands over one key.
## Usage: ./godot --headless --fixed-fps 60 --path . res://tools/test_rooms.tscn -- play [sanctum|shrine|...]

const FIGHTS := {
	"sanctum": ["cinders", "roost", "niche", "undercroft", "crown"], "shrine": ["reeds", "pike", "warden"],
	"forge": ["striker", "pit", "boss"], "heartwood": ["beetle", "boss"], "keep": ["quarter", "boss"],
	"aerie": ["patches", "boss"], "understair": ["bearers", "boss"], "thehollow": ["kin", "other", "king"]}

var main: Node
var ember: EmberPlayer
var fails := 0


func _ready() -> void:
	await _run()
	print("RESULT: %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func check(what: String, good: bool, note: String = "") -> void:
	if not good:
		fails += 1
	print("%s  %s%s" % ["PASS" if good else "FAIL", what, ("   [" + note + "]") if note != "" else ""])


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	ember = main.player
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true, "breath": true}
	var only: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return FIGHTS.has(a))
	for id: String in FIGHTS:
		if only.is_empty() or only.has(id):
			await _dungeon(id)
	if only.is_empty() or only.has("sanctum"):
		await _first_room()


func open_(d: StaticBody3D) -> bool:
	return d.position.y < float(d.get_meta("base_y", 0.0)) - 1.5


func _dungeon(id: String) -> void:
	GameState.items["wand"] = true
	if id == "shrine":
		GameState.items.erase("wand")           # (or the Old Pike is long beaten)
	await main.goto(id, true)
	await _frames(10)
	var d: Dungeon = main.area
	ember.frozen = true
	var space: PhysicsDirectSpaceState3D = d.get_world_3d().direct_space_state

	# ---- pots
	var have: Array = d._fight_pots.map(func(f: Dictionary) -> String: return f["id"])
	check("%s: every sealed fight has its pots" % id, FIGHTS[id].all(func(f: String) -> bool: return have.has(f)), str(have))
	for f: Dictionary in d._fight_pots:
		var bad: Array = []
		for pot: Pot in f["pots"]:
			var q := PhysicsShapeQueryParameters3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = 0.31
			cyl.height = 0.6
			q.shape = cyl
			q.transform.origin = pot.global_position + Vector3(0, 0.5, 0)
			q.collision_mask = 5
			q.exclude = [pot.get_rid(), ember.get_rid()]
			for hit: Dictionary in space.intersect_shape(q, 4):
				if not hit["collider"] is CharacterBody3D:
					bad.append("%s in %s" % [pot.global_position, hit["collider"]])
			var ray := PhysicsRayQueryParameters3D.create(pot.global_position + Vector3(0, 0.6, 0), pot.global_position + Vector3(0, -0.6, 0), 1, [pot.get_rid(), ember.get_rid()])
			var under: Dictionary = space.intersect_ray(ray)
			if under.is_empty() or absf((under["position"] as Vector3).y - pot.global_position.y) > 0.06:
				bad.append("%s stands on %s" % [pot.global_position, under.get("position", "nothing")])
		var hearts: int = (f["pots"] as Array).filter(func(p: Pot) -> bool: return p.heart).size()
		check("%s/%s: %d heart pots, on the floor, clear of everything" % [id, f["id"], hearts], hearts >= 3 and bad.is_empty(), "; ".join(PackedStringArray(bad)))
		# every one gives a heart
		for h in get_tree().get_nodes_in_group("x"):
			h.queue_free()
		var got := 0
		for pot2: Pot in (f["pots"] as Array).duplicate():
			var holder: Node = pot2.get_parent()
			var n0: int = holder.get_children().filter(func(c: Node) -> bool: return c is HeartPickup and (c as HeartPickup).waits).size()
			pot2.take_hit(null, 1)
			got += holder.get_children().filter(func(c: Node) -> bool: return c is HeartPickup and (c as HeartPickup).waits).size() - n0
		check("%s/%s: a heart in every one" % [id, f["id"]], got == hearts, "%d of %d" % [got, hearts])
		f["was"] = 1
		await _frames(4)
		var whole: int = (f["pots"] as Array).filter(func(p: Variant) -> bool: return is_instance_valid(p) and not (p as Pot).broken).size()
		check("%s/%s: whole again when the fight begins again" % [id, f["id"]], whole == hearts and int(f["was"]) == 0, "%d, state %d" % [whole, int(f["was"])])

	# ---- locks
	var bare: Array = []
	for e: Dictionary in d._locks:
		var c: DoorLock = d.chains_on(e["door"] as StaticBody3D)
		if c == null or c.boss != bool(e["boss"]) or c._padlocks.size() != 2 or c.global_position.distance_to((e["door"] as Node3D).global_position - Vector3(0, 1.8, 0)) > 0.1:
			bare.append(e["id"])
	check("%s: all %d locked doors are in chains, with a padlock on both faces" % [id, d._locks.size()], bare.is_empty() and (d._locks.size() > 0), str(bare))
	check("%s: as many keys to find as locks" % id, d.keys_left() + GameState.keys == d.locks_left(), "%d keys, %d locks" % [d.keys_left(), d.locks_left()])
	var first: Dictionary = d._locks[0]
	var door: StaticBody3D = first["door"]
	var it: Interactable = first["inter"]
	GameState.keys = 0
	GameState.boss_key = false
	it.action.call()
	check("%s: no key: the chains rattle, she is told it is locked" % id, GameState.message_text.contains("Locked") and d.chains_on(door)._shake > 0.0 and not open_(door))
	await _frames(50)
	check("%s: ...and hang still again" % id, d.chains_on(door)._shake == 0.0 and not d.chains_on(door).is_processing())
	GameState.keys = 1
	GameState.boss_key = bool(first["boss"])
	ember.global_position = door.global_position + door.global_basis.z * 2.0
	it.action.call()
	var lock: DoorLock = door.get_meta("lock")
	await _frames(35)
	check("%s: the key turns; the padlock is falling; the door has not moved yet" % id, not open_(door) and absf(door.position.y - float(door.get_meta("base_y")) - 1.8) < 0.01 and lock._padlocks[0].position.y < 1.2 and lock.t_cut())
	await _frames(85)
	check("%s: then the door opens" % id, open_(door) and is_instance_valid(lock))
	await _frames(60)
	check("%s: and the chains are gone" % id, not is_instance_valid(lock))
	ember.frozen = false
	await main.goto(id, true)
	await _frames(5)
	d = main.area
	var again: Dictionary = d._locks[0]
	check("%s: on the next visit that door stands open with no chains on it" % id, open_(again["door"]) and not (again["inter"] as Interactable).enabled and d.chains_on(again["door"]) == null)
	Dungeon.forget(d.dungeon_id)


## The room the player complained of, as she meets it: a real fight, a real fall, one key.
func _first_room() -> void:
	Dungeon.forget("sanctum")
	GameState.items = {"emberblade": true, "wingshield": true}
	await main.goto("sanctum", true)
	await _frames(10)
	var s: Sanctum = main.area
	var hall := Rect2(-27, -29, 16, 16)
	var keys: Array = []
	for e: Dictionary in s._kept:
		var c: Chest = e["chest"]
		if hall.has_point(Vector2(c.global_position.x, c.global_position.z)) and s._key_ids.has(e["id"]):
			keys.append(e["id"])
	check("the first fight room hands over ONE key", keys == ["k1"], str(keys))
	check("the third key is at the head of the Stair of Ash", s._key3.global_position.distance_to(Vector3(-31, 3.1, -23.2)) < 0.3)
	ember.global_position = Vector3(-19, 0.2, -21)
	await _frames(20)
	check("it seals", int(s.fight("cinders")["state"]) == 1)
	var f: Dictionary = s._fight_pots[0]
	for p: Pot in (f["pots"] as Array).duplicate():
		p.take_hit(ember, 1)
	GameState.hearts = 1
	var i := 0
	while int(s.fight("cinders")["state"]) == 1 and i < 40:
		ember._invuln = 0.0
		ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
		await _frames(10)
		i += 1
	await _frames(60)
	check("she falls: the fight is reset, and its pots are whole", int(s.fight("cinders")["state"]) == 0 and (f["pots"] as Array).all(func(p: Variant) -> bool: return is_instance_valid(p) and not (p as Pot).broken), "at %s" % ember.global_position)
	# a heart waits for her while she is whole, and is hers when she is not
	GameState.heal_full()
	var h := HeartPickup.new()
	h.waits = true
	s.add_child(h)
	h.global_position = ember.global_position
	await _frames(10)
	check("a heart out of a heart pot is not used up while she is whole", is_instance_valid(h))
	GameState.hearts -= 1
	await _frames(5)
	check("...and is hers as soon as she is hurt", not is_instance_valid(h) and GameState.hearts == GameState.max_hearts)

	# ---- old saves
	for mode: String in ["took", "opened"]:
		GameState.flags["dng_sanctum"] = {"r1": true, "f_cinders": true, "k1": true, "l1": true, "urn": true, "l2": true, "k3": true} if mode == "took" else {"k1": true, "l1": true, "urn": true, "l2": true, "k3": true, "l3": true}
		await main.goto("sanctum", true)
		await _frames(5)
		s = main.area
		if mode == "took":
			check("an old save with key 3 in hand: the key is still in hand, its chest is empty, lock 3 is shut", GameState.keys == 1 and s._key3.taken and s.chains_on(s._lock3) != null and s.keys_left() == 0 and s.locks_left() == 1)
		else:
			check("an old save with lock 3 open: open, no chains, no key owed", GameState.keys == 0 and open_(s._lock3) and s.chains_on(s._lock3) == null and s.locks_left() == 0)
		check("...and the purse on the perch is there for the taking, and is no key", not s._perch_chest.taken and s._perch_chest._inter.enabled)
	var had: int = GameState.sunstones
	s._perch_chest.open()
	check("30 sunstones", GameState.sunstones == had + 30 and GameState.keys == 0)
	Dungeon.forget("sanctum")
