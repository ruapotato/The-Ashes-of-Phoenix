extends Node
## The wandering foes (scripts/world/foe_*.gd), each against the real Ember with real inputs.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_foes.tscn -- play
## Name parts to run only those: dropnest twigling sitter doorman gloam huffer hark sinker skimmer ledge field placed bounce
## (they are independent, so they can run side by side). Most happen on a bare floor far above the village.
## The signature elites (scripts/world/elite_*.gd) are parts too: kiln stilt temper mantis firedog vane sexton mourner,
## or "elites" for all eight; "deaths" puts down one of everything ("dshots" photographs three moments of each); "eshots" photographs them (screens/elite_*.png).
## "estrip [ids] [noash] [before] [top]" plays each elite the way it is beaten and photographs the moment that counts, a
## frame at a time (screens/estrip_<id>_<n>.png; "noash" takes ash form away, "before" waits for the old moment instead).
## Add "cost" to print what each takes to make.
## Pictures: ./godot --path . --fixed-fps 60 --disable-vsync res://tools/test_foes.tscn -- play shots [parts] [sheet]

const Y := 500.0
const ElitePlay := preload("res://tools/elite_play.gd")
const ELITES: Array[String] = ["kiln", "stilt", "temper", "mantis", "firedog", "vane", "sexton", "mourner"]

var fails := 0
var main: Node
var ember: EmberPlayer
var rig: FollowCamera
var arena: Node3D


func check(name_: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name_ + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Nothing on screen to read: every message stops the world, and the places the parts visit have some to say.
func _physics_process(_delta: float) -> void:
	if ember and GameState.message_text != "":
		GameState.clear_all_messages()


func release() -> void:
	for a: String in ["move_forward", "move_back", "move_left", "move_right", "jump", "attack", "block", "flare", "ash"]:
		Input.action_release(a)


func tap(a: String, n: int = 2) -> void:
	Input.action_press(a)
	await frames(n)
	Input.action_release(a)


func until(n: int, cond: Callable) -> bool:
	for i in n:
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


func alive(n: Variant) -> bool:
	return is_instance_valid(n) and not (n as Node).is_queued_for_deletion() and not (n is FoeKit and (n as FoeKit).dying)


## Ember at a spot, whole, unhurt and facing `at`.
func put(p: Vector3, at: Vector3 = Vector3.INF, settle_: int = 6) -> void:
	release()
	GameState.clear_all_messages()
	GameState.heal_full()
	ember._end_moves()
	ember._stop_swimming()
	ember._invuln = 0.0
	ember._ignore_input = 0.0
	ember._flare_cd = 0.0
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	if at != Vector3.INF:
		face(at)
	await frames(settle_)


func face(at: Vector3) -> void:
	var d: Vector3 = at - ember.global_position
	ember.rotation.y = atan2(d.x, d.z)
	rig.yaw = ember.rotation.y + PI


## Runs at something until within `near` of it.
func run_to(n: Node3D, near: float, most: int = 240) -> bool:
	Input.action_press("move_forward")
	var ok := false
	for i in most:
		if not is_instance_valid(n):
			break
		face(n.global_position)
		if flat(n) < near:
			ok = true
			break
		await get_tree().physics_frame
	Input.action_release("move_forward")
	return ok


func flat(n: Node3D) -> float:
	return Vector2(n.global_position.x - ember.global_position.x, n.global_position.z - ember.global_position.z).length()


## One sword cut at it from where she stands; true if it was felt.
func cut(f: Variant) -> bool:
	if not alive(f):
		return false
	var hp: int = (f as FoeKit).hp
	face(f.global_position)
	await tap("attack")
	await until(26, func() -> bool: return not alive(f) or f.hp < hp)
	await until(26, func() -> bool: return ember._attack < 0.0)
	return not is_instance_valid(f) or f.hp < hp


## A jump strike that comes down on something about 2.4 m ahead.
func leap_at(n: Node3D) -> void:
	face(n.global_position)
	Input.action_press("move_forward")
	await frames(3)
	await tap("jump")
	await frames(9)
	Input.action_release("move_forward")
	await tap("attack")
	await until(60, func() -> bool: return ember.jump_attack == 2)
	await until(40, func() -> bool: return ember.jump_attack == 0)


func hurt_within(n: int) -> bool:
	return await until(n, func() -> bool: return GameState.hearts < GameState.max_hearts)


func stones() -> int:
	# those lying about, and those she has already walked over
	return GameState.sunstones + arena.get_children().filter(func(c: Node) -> bool: return c is Sunstone and not (c as Sunstone)._taken).size()


func sweep() -> void:
	release()
	GameState.clear_all_messages()
	for c: Node in arena.get_children():
		if not c.has_meta("keep"):
			c.queue_free()
	await frames(3)


func add(f: FoeKit, p: Vector3, yaw: float = 0.0) -> FoeKit:
	arena.add_child(f)
	f.global_position = p
	f.rotation.y = yaw
	return f


func box(pos: Vector3, size: Vector3, col: Color = Color(0.42, 0.46, 0.30)) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.set_meta("keep", true)
	WorldProps.collider(b, size, Vector3.ZERO)
	var m := BoxMesh.new()
	m.size = size
	WorldProps.part(b, m, Mats.toon(col, {"outline": 0.0, "grain": 0.35, "grain_scale": 1.6}))
	arena.add_child(b)
	b.global_position = pos
	return b


func gave_up(f: FoeKit, name_: String, secs: float = 14.0) -> void:
	await put(Vector3(40, Y + 0.1, 0))
	var ok: bool = await until(int(secs * 60), func() -> bool: return f.state == "idle")
	var d: float = Vector2(f.global_position.x - f.home.x, f.global_position.z - f.home.z).length()
	check(name_ + ": it gives her up when she leaves, and goes home", ok and d < 4.0 and alive(f), "state %s, %.1f m from home" % [f.state, d])


func killed(f: Variant, name_: String, died: Array, before: int) -> void:
	await frames(3)
	check(name_ + ": it dies, says so, and drops sunstones", not alive(f) and died[0] == 1 and stones() > before, "died %d times, %d stones" % [died[0], stones() - before])
	await frames(70)
	check(name_ + ": nothing of it is left behind", not is_instance_valid(f))


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(40)
	ember = main.player
	rig = main.rig
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true}
	GameState.max_hearts = 8
	GameState.heal_full()
	arena = Node3D.new()
	add_child(arena)
	box(Vector3(0, Y - 0.5, 0), Vector3(140, 1, 60))
	var args: Array = Array(OS.get_cmdline_user_args())
	if args.has("shots"):
		await _shots(args)
	elif args.has("dshots"):
		await _death_shots(args)
	elif args.has("eshots"):
		await _elite_shots(args)
	elif args.has("estrip"):
		await _elite_strips(args)
	else:
		_cost()
		await sweep()
		var parts: Dictionary = {"dropnest": _dropnest, "twigling": _twigling, "sitter": _sitter, "doorman": _doorman, "gloam": _gloam, "huffer": _huffer, "hark": _hark, "sinker": _sinker, "skimmer": _skimmer, "ledge": _ledge, "field": _field, "placed": _placed, "bounce": _bounce}
		for id: String in ELITES:
			parts[id] = _elite.bind(id)
		parts["deaths"] = _deaths
		if args.has("elites"):
			args.append_array(ELITES)
		var asked: Array = args.filter(func(x: String) -> bool: return parts.has(x))
		for part: String in (parts.keys() if asked.is_empty() else asked):
			await sweep()
			await (parts[part] as Callable).call()
		print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


## What a foe costs to make: the first of its kind sculpts the meshes, the rest share them.
func _cost() -> void:
	if not OS.get_cmdline_user_args().has("cost"):
		return
	for id: String in CAST:
		var t0: int = Time.get_ticks_usec()
		make(id, Vector3(0, Y, 0), 0.0)
		var t1: int = Time.get_ticks_usec()
		var f: FoeKit = make(id, Vector3(0, Y, 0), 0.0)
		var t2: int = Time.get_ticks_usec()
		print("     %-9s first %5.1f ms, then %4.1f ms, %d meshes" % [id, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, f.find_children("*", "MeshInstance3D", true, false).size()])


# ---------------------------------------------------------------- off the shield

## A blow on the shield throws whoever struck it back: clear of her, about a metre, for a moment on its heels; never into
## a wall, and never over a brink.
func _bounce() -> void:
	var kinds: Array[String] = ["cinder", "brute", "thornback", "doorman", "lull", "lodger", "kiln", "firedog", "temper", "mantis", "moth"]
	for kind: String in kinds:
		await _bounce_one(kind, "open")
	await _bounce_one("cinder", "wall")
	await _bounce_one("thornback", "wall")
	await _bounce_one("cinder", "brink")
	await _bounce_one("thornback", "brink")


func _bounce_foe(kind: String) -> CharacterBody3D:
	match kind:
		"cinder", "brute":
			var c := Cinderling.new()
			if kind == "brute":
				c.make_brute()
			return c
		"thornback": return WorldThornback.new()
		"doorman": return FoeDoorman.new()
		"hark": return FoeHark.new()
		"lull": return AerieLull.new()
		"lodger": return ShoreFoeLodger.new()
		"moth": return Moth.new()
	return elite(kind)


func _bounce_one(kind: String, where: String) -> void:
	await sweep()
	GameState.max_hearts = 40
	var foe_at := Vector3(0, Y, 0)
	var her_at := Vector3(0, Y + 0.1, 2.4)
	var wall: StaticBody3D = null
	if where == "wall":
		wall = box(Vector3(0, Y + 1.5, -0.6), Vector3(6, 3, 0.4))
		wall.remove_meta("keep")
		foe_at = Vector3(0, Y, 0.1)
		her_at = Vector3(0, Y + 0.1, 1.7)
	elif where == "brink":
		foe_at = Vector3(0, Y, -29.2)         # the floor ends at z = -30
		her_at = Vector3(0, Y + 0.1, -26.9)
	var f: CharacterBody3D = _bounce_foe(kind)
	arena.add_child(f)
	f.global_position = foe_at
	if f is Moth:
		f.global_position = foe_at + Vector3(0, 1.0, 0)
	f.look_at(Vector3(her_at.x, f.global_position.y, her_at.z), Vector3.UP, true)
	await put(her_at, foe_at)
	if f is FoeKit:
		(f as FoeKit).notice = 30.0
	var blocks := [0]
	var count := func() -> void: blocks[0] += 1
	ember.blocked.connect(count)
	Input.action_press("block")
	var at_block := -1.0
	var struck_at := Vector3.ZERO
	var away := Vector2.ZERO
	var least := 99.0
	var after := -1.0
	var reeled := false
	var n := 0
	for i in 1500:
		if is_instance_valid(f):
			face(f.global_position)
		if OS.get_cmdline_user_args().has("why") and i % 20 == 0:
			print("   ", i, " her ", ember.global_position - her_at, " it ", f.global_position - foe_at)
		GameState.heal_full()
		ember.global_position.x = her_at.x
		if blocks[0] > 0 and at_block < 0.0:
			at_block = flat(f)
			struck_at = f.global_position
			away = Vector2(struck_at.x - ember.global_position.x, struck_at.z - ember.global_position.z).normalized()
			reeled = f.get_node_or_null("ShieldBounce") != null
		if at_block >= 0.0 and is_instance_valid(f):
			n += 1
			least = minf(least, flat(f))
			var went: Vector3 = f.global_position - struck_at
			after = maxf(after, Vector2(went.x, went.z).dot(away))
			if n == 24:
				break
		await get_tree().physics_frame
	ember.blocked.disconnect(count)
	release()
	var r := 0.36 * (2.4 if kind == "brute" else 1.0)
	var name_ := "bounce: %s %s" % [kind, where]
	if at_block < 0.0:
		check(name_ + ": it struck the shield", false, "it is at %s, she at %s" % [f.global_position - foe_at, ember.global_position - her_at])
	elif where == "open":
		check(name_ + ": thrown clear of her, back about a metre, reeling", reeled and least > 0.26 + r * 0.8 and after > (0.35 if kind in ["brute", "kiln", "firedog", "temper", "mantis"] else 0.7), "%.2f m apart at the blow, thrown %.2f m, nearest %.2f" % [at_block, after, least])
	elif where == "wall":
		var z: float = f.global_position.z
		check(name_ + ": stopped by the wall, not in it", reeled and z > -0.4 + r * 0.6 and least > 0.26 + r * 0.8, "at z %.2f (the wall's face -0.4), nearest %.2f" % [z, least])
	else:
		await frames(40)
		var y: float = f.global_position.y if is_instance_valid(f) else -999.0
		check(name_ + ": not over the brink", reeled and y > Y - 0.5, "%.2f up, z %.2f" % [y - Y, f.global_position.z if is_instance_valid(f) else 0.0])
	if is_instance_valid(f):
		f.queue_free()
	if wall != null:
		wall.queue_free()
	await frames(2)


# ---------------------------------------------------------------- one by one

func _dropnest() -> void:
	await put(Vector3(20, Y + 0.1, 0))
	var f := FoeDropnest.new(6.0)
	var died := [0]
	f.died.connect(func() -> void: died[0] += 1)
	add(f, Vector3(0, Y, 0))
	await frames(60)
	check("dropnest: hangs overhead and minds its own business", f.state == "idle" and absf(f.global_position.y - Y - 6.0) < 0.1, "%.1f m up" % (f.global_position.y - Y))
	# never standing still: up and down under it for six seconds
	await put(Vector3(-5, Y + 0.1, 0.5))
	Input.action_press("move_forward")
	for i in 360:
		face(Vector3(5.0 if (i / 100) % 2 == 0 else -5.0, Y, 0.5))
		await get_tree().physics_frame
	release()
	check("dropnest: it notices her, but cannot hit her while she keeps running", GameState.hearts == GameState.max_hearts and f.state != "idle", f.state)
	await put(Vector3(1.0, Y + 0.1, 0))
	Input.action_press("block")
	var told: bool = await until(400, func() -> bool: return f.state == "tell")
	var t0: int = Engine.get_physics_frames()
	var hit: bool = await hurt_within(200)
	check("dropnest: standing still gets her hit, after a warning, shield or no shield", told and hit, "%.2f s of warning" % ((Engine.get_physics_frames() - t0) / 60.0))
	release()
	await frames(100)
	await until(500, func() -> bool: return f.state == "stalk")
	# the counter: wait for the rustle, step out, hit it while it is down
	var before: int = stones()
	for round_ in 3:
		if not alive(f):
			break
		await put(Vector3(1.0, Y + 0.1, 0))
		await until(600, func() -> bool: return f.state == "tell")
		await frames(12)
		face(ember.global_position + Vector3(1, 0, 0))
		Input.action_press("move_forward")
		await frames(26)
		release()
		await until(200, func() -> bool: return f.state == "dazed")
		check("dropnest: stepping out from under the shadow saves her", GameState.hearts == GameState.max_hearts)
		await run_to(f, 1.5)
		for i in 3:
			await cut(f)
	await killed(f, "dropnest", died, before)
	f = FoeDropnest.new(6.0)
	add(f, Vector3(0, Y, 0))
	await put(Vector3(3, Y + 0.1, 0))
	await frames(60)
	await gave_up(f, "dropnest")
	# under a ceiling lower than it would like
	var lid: StaticBody3D = box(Vector3(-40, Y + 5.5, 0), Vector3(12, 1, 12))
	f = FoeDropnest.new(9.0)
	add(f, Vector3(-40, Y, 0))
	await put(Vector3(-30, Y + 0.1, 0))
	await frames(10)
	check("dropnest: hangs lower where the ceiling is low", f.global_position.y + 1.4 < Y + 5.0 and f.global_position.y > Y + 2.5, "%.1f m up" % (f.global_position.y - Y))
	lid.queue_free()


func _twigling() -> void:
	await put(Vector3(22, Y + 0.1, 0))
	var gang: Array[FoeTwigling] = FoeTwigling.pack(arena, Vector3(0, Y, 0), 3)
	var died := [0]
	for f: FoeTwigling in gang:
		f.died.connect(func() -> void: died[0] += 1)
	await frames(60)
	var coal: FoeTwigling.Coal = gang[0].pack_.coal
	check("twigling: they sit round their coal until somebody comes", gang.all(func(f: FoeTwigling) -> bool: return f.state == "idle") and coal.mode == "ground")
	await put(Vector3(6, Y + 0.1, 0), Vector3(0, Y, 0))
	var modes: Dictionary = {}
	var passes := 0
	var last := ""
	for i in 1500:
		if coal.mode != last:
			last = coal.mode
			modes[last] = true
			passes += 1 if last == "pass" else 0
		if GameState.hearts < GameState.max_hearts:
			break
		await get_tree().physics_frame
	check("twigling: they surround her, pass the coal and throw it; it hurts", passes >= 2 and modes.has("shot") and GameState.hearts < GameState.max_hearts, "%d passes first" % passes)
	# the shield
	await put(ember.global_position, Vector3.INF)
	var blocks := [0]
	var count := func() -> void: blocks[0] += 1
	ember.blocked.connect(count)
	Input.action_press("block")
	for i in 1500:
		if coal.mode == "shot" or coal.mode == "held":
			face(coal.global_position)
		if blocks[0] > 0:
			break
		await get_tree().physics_frame
	ember.blocked.disconnect(count)
	release()
	check("twigling: a shield turned to the thrower stops it", blocks[0] > 0 and GameState.hearts == GameState.max_hearts)
	# knocked back in the air
	var home_run := false
	for round_ in 8:
		await until(1200, func() -> bool: return coal.mode == "shot")
		face(coal.global_position)
		ember._invuln = 0.0
		coal.global_position = ember.global_position + ember.global_basis.z * 4.2 + Vector3(0, 0.9, 0)
		coal.vel = -ember.global_basis.z * 11.0
		await tap("attack")
		if await until(20, func() -> bool: return coal.mode == "back"):
			home_run = true
			break
		await put(ember.global_position)
	check("twigling: a swing in time knocks the coal back", home_run)
	await put(Vector3(0, Y + 0.1, 0))
	GameState.max_hearts = 40
	GameState.heal_full()
	# whoever has the coal, till there is one left
	var before: int = stones()
	for i in 60:
		var left: Array = gang.filter(func(f: Variant) -> bool: return alive(f))
		if left.size() <= 1:
			break
		if await until(400, func() -> bool: return coal.mode == "held"):
			var who_: FoeTwigling = coal.to_who
			await run_to(who_, 1.5, 60)
			if alive(who_):
				await cut(who_)
	var rest: Array = gang.filter(func(f: Variant) -> bool: return alive(f))
	check("twigling: going for whoever holds it thins them out", rest.size() == 1 and died[0] == 2, "%d left" % rest.size())
	if rest.size() == 1:
		var one: FoeTwigling = rest[0]
		check("twigling: the last one loses its head", await until(120, func() -> bool: return one.state == "panic"), one.state)
		for i in 12:
			if alive(one):
				await run_to(one, 1.4, 300)
				await cut(one)
		check("twigling: and can be run down", not alive(one))
	await frames(80)
	check("twigling: all dead, each said so once, stones dropped, coal gone out", died[0] == 3 and stones() >= before + 3 and not is_instance_valid(coal), "%d died, %d stones" % [died[0], stones() - before])
	GameState.max_hearts = 8
	await sweep()
	gang = FoeTwigling.pack(arena, Vector3(0, Y, 0), 4)
	await put(Vector3(4, Y + 0.1, 0))
	await frames(200)
	await gave_up(gang[1], "twigling")
	# a burst of fire
	await put(Vector3(0, Y + 0.1, 0))
	await frames(200)
	Input.action_press("flare")
	await frames(35)
	Input.action_release("flare")
	await frames(20)
	check("twigling: one burst of fire does for any it reaches", gang.filter(func(f: Variant) -> bool: return alive(f)).size() <= 1, "%d of 4 left" % gang.filter(func(f: Variant) -> bool: return alive(f)).size())


func _sitter() -> void:
	await put(Vector3(30, Y + 0.1, 0))
	var f := FoeSitter.new()
	var died := [0]
	f.died.connect(func() -> void: died[0] += 1)
	add(f, Vector3(0, Y, 0))
	await frames(60)
	check("sitter: asleep on the nest", f.state == "idle")
	await put(Vector3(9, Y + 0.1, 0), Vector3(0, Y, 0))
	var laid: bool = await until(400, func() -> bool: return f.eggs() > 0)
	check("sitter: lobs an egg at her", laid)
	check("sitter: an egg does harm if she stands there", await hurt_within(400))
	await put(Vector3(2.4, Y + 0.1, 0), Vector3(0, Y, 0))
	var hp: int = (f as FoeKit).hp
	await cut(f)
	check("sitter: a sword is lost in the feathers", f.hp == hp)
	check("sitter: too near, she gets pecked", await hurt_within(300), "state %s" % f.state)
	await sweep_eggs()
	await put(Vector3(1.0, Y + 0.1, 2.2))
	face(f.global_position)
	Input.action_press("block")
	await until(300, func() -> bool: return f.state == "peck")
	await frames(70)
	check("sitter: a shield stops the peck", GameState.hearts == GameState.max_hearts)
	release()
	var before: int = stones()
	var bats := 0
	for round_ in 10:
		if not alive(f):
			break
		await sweep_eggs()
		await put(Vector3(8, Y + 0.1, 0), Vector3(0, Y, 0))
		await until(500, func() -> bool: return f.eggs() > 0)
		var egg: FoeSitter.Egg = get_tree().get_nodes_in_group("sitter_egg")[0]
		# stand off, let it land, come at it from the far side
		await put(Vector3(11.0, Y + 0.1, 0), Vector3(0, Y, 0))
		if not await until(120, func() -> bool: return is_instance_valid(egg) and egg.mode == "lie"):
			continue
		await run_to(egg, 1.35, 100)
		await tap("attack")
		var down: bool = await until(80, func() -> bool: return not alive(f) or f.state == "winded")
		if not down:
			continue
		bats += 1
		await run_to(f, 2.0, 120)
		for i in 3:
			await cut(f)
	check("sitter: an egg struck back at her knocks her flat, and then the blade bites", bats > 0, "%d eggs returned" % bats)
	await killed(f, "sitter", died, before)
	f = FoeSitter.new()
	add(f, Vector3(0, Y, 0))
	await put(Vector3(9, Y + 0.1, 0))
	await frames(120)
	await gave_up(f, "sitter")


func sweep_eggs() -> void:
	for n: Node in get_tree().get_nodes_in_group("sitter_egg"):
		n.queue_free()
	await frames(2)


func _doorman() -> void:
	await put(Vector3(22, Y + 0.1, 0))
	var f := FoeDoorman.new()
	var died := [0]
	f.died.connect(func() -> void: died[0] += 1)
	add(f, Vector3(0, Y, 0), PI / 2)
	await frames(60)
	check("doorman: stands where he was put", f.state == "idle" and f.global_position.distance_to(Vector3(0, Y, 0)) < 0.2)
	await put(Vector3(5, Y + 0.1, 0), Vector3(0, Y, 0))
	check("doorman: he comes, and brings the door down on her", await hurt_within(700), f.state)
	await put(Vector3(0, Y + 0.1, 10))
	await until(300, func() -> bool: return f.state == "come")
	await until(300, func() -> bool: return f.in_front(ember.global_position - f.global_position, 0.95))
	var hp: int = (f as FoeKit).hp
	await put(f.global_position + f.global_basis.z * 1.6, f.global_position, 2)
	await cut(f)
	check("doorman: a blow from in front is a knock at the door", f.hp == hp)
	await put(f.global_position - f.global_basis.z * 1.4, f.global_position, 1)
	await cut(f)
	check("doorman: a blow from behind is felt", f.hp == hp - 1, "hp %d of %d" % [f.hp, hp])
	# round him at a run, no teleporting: can she get behind faster than he turns?
	await put(f.global_position + f.global_basis.z * 2.6, f.global_position, 2)
	Input.action_press("move_forward")
	var behind := false
	for i in 200:
		var r: Vector3 = ember.global_position - f.global_position
		r.y = 0.0
		face(ember.global_position + r.normalized().cross(Vector3.UP) + r.normalized() * (2.3 - r.length()))
		await get_tree().physics_frame
		if f.global_basis.z.dot(r.normalized()) < -0.2:
			behind = true
			break
	release()
	check("doorman: running round gets her behind him", behind)
	# the other way: bait the slam, step aside
	var before: int = stones()
	for round_ in 5:
		if not alive(f):
			break
		await put(f.global_position + f.global_basis.z * 5.0, f.global_position, 2)
		await until(300, func() -> bool: return f.state == "come")
		await put(f.global_position + f.global_basis.z * 2.0, f.global_position, 2)
		if not await until(500, func() -> bool: return f.state == "rear"):
			continue
		await frames(24)
		face(ember.global_position + f.global_basis.x)
		Input.action_press("move_forward")
		await frames(24)
		release()
		await until(80, func() -> bool: return f.state == "heave")
		if round_ == 0:
			check("doorman: stepping aside from the door is enough", GameState.hearts == GameState.max_hearts)
		await run_to(f, 1.4, 60)
		for i in 3:
			await cut(f)
	await killed(f, "doorman", died, before)
	f = FoeDoorman.new()
	add(f, Vector3(0, Y, 0))
	await put(Vector3(6, Y + 0.1, 0))
	await frames(200)
	await gave_up(f, "doorman", 20.0)


func _gloam() -> void:
	GameState.set_time(12.0)
	await put(Vector3(4, Y + 0.1, 0))
	var f := FoeGloam.new()
	var died := [0]
	f.died.connect(func() -> void: died[0] += 1)
	add(f, Vector3(0, Y, 0))
	await frames(120)
	check("gloam: not there by day", not f.body.visible and not f.is_in_group("enemy") and f.collision_layer == 0)
	GameState.set_time(23.0)
	await put(Vector3(5, Y + 0.1, 0))
	check("gloam: at night it slides under her and grabs", await hurt_within(500), f.state)
	await until(300, func() -> bool: return f.state == "slide")
	await put(f.global_position + Vector3(2.0, 0.1, 0), f.global_position, 1)
	var hp: int = (f as FoeKit).hp
	f.set_physics_process(false)      # hold it still for a fair cut at it
	await cut(f)
	f.set_physics_process(true)
	check("gloam: flat on the ground, a sword goes through it", f.hp == hp)
	await until(300, func() -> bool: return f.state == "slide" or f.state == "idle")
	await put(f.global_position + Vector3(6.0, 0.1, 0), f.global_position, 20)
	await until(100, func() -> bool: return flat(f) < 3.4)
	f.set_physics_process(false)
	await leap_at(f)
	f.set_physics_process(true)
	check("gloam: a jump strike pins it and drags it up", f.hp == hp - 1 and f.state == "pinned", "hp %d, %s" % [f.hp, f.state])
	await run_to(f, 1.5, 60)
	var before: int = stones()
	for i in 3:
		await cut(f)
	await killed(f, "gloam", died, before)
	f = FoeGloam.new()
	add(f, Vector3(0, Y, 0))
	await put(Vector3(4, Y + 0.1, 0))
	await until(200, func() -> bool: return f.state == "slide" and flat(f) < 3.5)
	Input.action_press("flare")
	await frames(35)
	Input.action_release("flare")
	await frames(6)
	check("gloam: so does the light of a burst", f.state == "pinned" or f.hp < 3, "hp %d, %s" % [f.hp, f.state])
	await gave_up(f, "gloam")
	await put(Vector3(6, Y + 0.1, 0))
	await until(120, func() -> bool: return f.state == "slide")
	GameState.set_time(9.0)
	check("gloam: morning puts an end to it", await until(300, func() -> bool: return not f.body.visible))
	f = FoeGloam.new(true)
	add(f, Vector3(-20, Y, 0))
	await put(Vector3(-15, Y + 0.1, 0))
	check("gloam: one made to walk by day does", await hurt_within(500))
	GameState.set_time(10.0)


func _huffer() -> void:
	await put(Vector3(24, Y + 0.1, 0))
	var f := FoeHuffer.new()
	var died := [0]
	f.died.connect(func() -> void: died[0] += 1)
	add(f, Vector3(0, Y, 0))
	await frames(60)
	check("huffer: bobs about at home", f.state == "idle" and absf(f.global_position.y - Y - f.hover) < 0.3)
	await put(Vector3(4, Y + 0.1, 0), Vector3(0, Y, 0))
	await until(500, func() -> bool: return f.state == "breathe")
	var t0: int = Engine.get_physics_frames()
	await until(200, func() -> bool: return f.state == "blow")
	var warn: float = (Engine.get_physics_frames() - t0) / 60.0
	var at: Vector3 = ember.global_position
	# (moved in close: the grit only stings near to)
	await put(f.global_position * Vector3(1, 0, 1) + Vector3(0, Y + 0.1, 0) + f.global_basis.z * 3.6, f.global_position, 1)
	at = ember.global_position
	var hurt_: bool = await hurt_within(100)
	await until(120, func() -> bool: return f.state != "blow")
	check("huffer: takes a breath, then the grit stings and the wind throws her back", hurt_ and warn > 0.8 and ember.global_position.distance_to(at) > 2.5, "%.1f s of warning, thrown %.1f m" % [warn, ember.global_position.distance_to(at)])
	# shield up, walking into it
	await until(500, func() -> bool: return f.state == "breathe" and f.st > 0.9)
	await put(f.global_position * Vector3(1, 0, 1) + Vector3(0, Y + 0.1, 0) + f.global_basis.z * 4.5, f.global_position, 1)
	var d0: float = flat(f)
	Input.action_press("block")
	Input.action_press("move_forward")
	await until(60, func() -> bool: return f.state == "blow")
	while f.state == "blow":
		face(f.global_position)
		await get_tree().physics_frame
	var d1: float = flat(f)
	release()
	check("huffer: behind a shield she gains ground on it unhurt", d1 < d0 - 1.0 and GameState.hearts == GameState.max_hearts, "%.1f m to %.1f m" % [d0, d1])
	var hp: int = (f as FoeKit).hp
	await run_to(f, 1.4, 80)
	await cut(f)
	check("huffer: spent, it sags into reach of the sword", f.hp < hp and f.state == "spent", "hp %d, %.1f m up" % [f.hp, f.global_position.y - Y])
	var before: int = stones()
	await until(600, func() -> bool: return f.full() and f.st > 0.5)
	hp = f.hp
	if f.full():
		await put(f.global_position * Vector3(1, 0, 1) + Vector3(0, Y + 0.1, 0) + f.global_basis.z * 5.0, f.global_position, 1)
		await tap("flare")
		await until(40, func() -> bool: return not alive(f) or f.hp < hp)
		check("huffer: a bolt while it is full takes two out of it", not alive(f) or f.hp == hp - 2, "hp %d to %d" % [hp, f.hp if is_instance_valid(f) else 0])
	for i in 12:
		if alive(f):
			await run_to(f, 1.4, 120)
			await cut(f)
	await killed(f, "huffer", died, before)
	f = FoeHuffer.new()
	add(f, Vector3(0, Y, 0))
	await put(Vector3(5, Y + 0.1, 0))
	await frames(120)
	await gave_up(f, "huffer")


func _hark() -> void:
	await put(Vector3(30, Y + 0.1, 0))
	var f := FoeHark.new()
	var died := [0]
	f.died.connect(func() -> void: died[0] += 1)
	add(f, Vector3(0, Y, 0), 0.0)
	await frames(30)
	await put(Vector3(5, Y + 0.1, 0), Vector3(0, Y, 0), 90)
	await frames(200)
	check("hark: five metres off and standing still, it has no idea", f.state == "idle")
	face(Vector3(5, Y, 9))
	Input.action_press("move_forward")
	await frames(30)
	release()
	check("hark: running feet bring it", await until(40, func() -> bool: return f.state == "prick" or f.state == "rush"))
	Input.action_press("move_forward")
	var caught := false
	for i in 240:
		face(ember.global_position + Vector3(sin(i * 0.02), 0, cos(i * 0.02)))
		await get_tree().physics_frame
		if GameState.hearts < GameState.max_hearts:
			caught = true
			break
	release()
	check("hark: and if she keeps running it has her", caught)
	# quiet again: it loses her
	await put(f.global_position + Vector3(7, 0.1, 0))
	check("hark: silent, she is lost to it", await until(700, func() -> bool: return f.state == "idle" or f.state == "home") and GameState.hearts == GameState.max_hearts, f.state)
	# a bolt against a wall sends it the wrong way
	await until(600, func() -> bool: return f.state == "idle")
	await put(f.global_position + Vector3(4, 0.1, 2.0), Vector3(f.global_position.x + 4.0, Y, 20), 20)
	await until(900, func() -> bool: return f.state == "idle")
	var wall: StaticBody3D = box(Vector3(f.global_position.x, Y + 2, 15), Vector3(16, 4, 1))
	await put(f.global_position * Vector3(1, 0, 1) + Vector3(4.0, Y + 0.02, 2.0), Vector3(f.global_position.x + 4.0, Y, 20), 6)
	var z0: float = f.global_position.z
	await tap("flare")
	await until(200, func() -> bool: return f.state == "puzzled")
	check("hark: a bolt cracking on a wall draws it off", f.global_position.z > z0 + 8.0 and GameState.hearts == GameState.max_hearts, "went %.1f m that way" % (f.global_position.z - z0))
	wall.queue_free()
	# a bolt from across the room is not a blow in the back
	await put(f.global_position + Vector3(9.0, 0.1, 0), Vector3(f.global_position.x, Y, f.global_position.z), 6)
	await until(1200, func() -> bool: return f.state == "idle")
	face(f.global_position)
	await tap("flare")
	await until(60, func() -> bool: return f.hp < 4)
	check("hark: a bolt from a distance only stings it", alive(f) and f.hp == 3, "hp %d" % f.hp)
	await put(f.global_position + Vector3(18.0, 0.1, 0))
	# creeping up on it, shield raised, and one cut
	await until(900, func() -> bool: return f.state == "idle")
	await put(f.global_position + Vector3(5.0, 0.1, 0), f.global_position, 30)
	var before: int = stones()
	Input.action_press("block")
	Input.action_press("move_forward")
	var got_there := false
	for i in 400:
		face(f.global_position)
		await get_tree().physics_frame
		if flat(f) < 1.5:
			got_there = true
			break
	Input.action_release("move_forward")
	Input.action_release("block")
	await frames(2)
	check("hark: she can creep right up to it", got_there and f.state == "idle", "%s at %.1f m" % [f.state, flat(f)])
	await tap("attack")
	await until(30, func() -> bool: return not alive(f))
	check("hark: and one blow it never heard is the end of it", not alive(f))
	await killed(f, "hark", died, before)
	# a straight fight
	f = FoeHark.new()
	add(f, Vector3(0, Y, 0))
	await put(Vector3(4, Y + 0.1, 0), Vector3(0, Y, 0))
	f._hear(ember.global_position)
	f.go("prick")
	Input.action_press("block")
	for i in 150:
		face(f.global_position)
		await get_tree().physics_frame
	release()
	check("hark: awake, its claws stop at the shield", GameState.hearts == GameState.max_hearts)
	var hp: int = (f as FoeKit).hp
	f.go("rush")
	await cut(f)
	check("hark: awake, a blow is only a blow", alive(f) and f.hp >= hp - 1, "hp %d" % f.hp)
	await gave_up(f, "hark")


func _sinker() -> void:
	await put(Vector3(20, Y + 0.1, 0))
	var f := FoeSinker.new()
	var died := [0]
	f.died.connect(func() -> void: died[0] += 1)
	add(f, Vector3(0, Y, 0))
	await frames(40)
	check("sinker: nothing to see but a dimple", f.state == "idle" and not f._grub.visible and f.collision_layer == 0)
	await put(Vector3(3.4, Y + 0.1, 0))
	await until(60, func() -> bool: return f.state == "drag")
	var d0: float = flat(f)
	await frames(50)
	check("sinker: the ash carries her in", flat(f) < d0 - 0.8, "%.1f to %.1f m in 50 frames" % [d0, flat(f)])
	check("sinker: and it bites", await hurt_within(300), f.state)
	# running straight out
	await until(400, func() -> bool: return f.state == "idle")
	await put(Vector3(2.4, Y + 0.1, 0))
	await until(100, func() -> bool: return f.state == "drag")
	face(ember.global_position + Vector3(5, 0, 0))
	Input.action_press("move_forward")
	var out: bool = await until(150, func() -> bool: return flat(f) > FoeSinker.PIT)
	release()
	check("sinker: straight out at a run gets her clear", out and GameState.hearts == GameState.max_hearts)
	await until(500, func() -> bool: return f.state == "idle")
	# the counter
	var before: int = stones()
	var choked := 0
	for round_ in 3:
		if not alive(f):
			break
		await until(500, func() -> bool: return f.state == "idle")
		await put(Vector3(3.0, Y + 0.1, 0))
		ember._ash_cd = 0.0
		await until(120, func() -> bool: return f.state == "drag")
		face(f.global_position)
		Input.action_press("ash")
		await frames(2)
		Input.action_release("ash")
		Input.action_press("move_forward")
		var ate: bool = await until(100, func() -> bool: return f.state == "choke")
		release()
		choked += 1 if ate else 0
		await until(100, func() -> bool: return f.state == "belly")
		await until(80, func() -> bool: return ember._ash <= 0.0 and ember.is_on_floor())
		await run_to(f, 1.6, 80)
		for i in 5:
			await cut(f)
	check("sinker: as ash she chokes it, and it throws itself up on its back", choked > 0 and GameState.hearts == GameState.max_hearts, "%d times" % choked)
	await killed(f, "sinker", died, before)
	# without ash form
	f = FoeSinker.new()
	add(f, Vector3(0, Y, 0))
	await put(Vector3(1.8, Y + 0.1, 0))
	await until(300, func() -> bool: return f.state == "snap")
	await put(Vector3(2.1, Y + 0.1, 0), f.global_position, 1)
	await until(60, func() -> bool: return f.state == "stuck")
	await cut(f)
	check("sinker: its jaws can be struck when they have shut on nothing", f.hp == 3 and GameState.hearts == GameState.max_hearts, "hp %d" % f.hp)
	await gave_up(f, "sinker")


func _skimmer() -> void:
	await main.goto("field", true)
	await frames(12)
	GameState.clear_all_messages()
	var a: Field = main.area
	arena.remove_meta("keep")
	var wy: float = FieldLand.WATER_Y
	# open water off the dock, and the shore south of it
	var spot := Vector3(-14.0, wy, Field.LAKE.y - 12.0)
	await put(Vector3(-14.0, wy - 1.2, spot.z + 30.0))
	var f := FoeSkimmer.new()
	var died := [0]
	f.died.connect(func() -> void: died[0] += 1)
	arena.add_child(f)
	f.global_position = spot + Vector3(0, 2.0, 0)
	await frames(120)
	check("skimmer: finds the surface and rows about on it", absf(f.global_position.y - wy) < 0.1 and f.state == "idle", "%.2f m off it" % (f.global_position.y - wy))
	await put(f.global_position + Vector3(6, -1.42, 0))
	var told: bool = await until(700, func() -> bool: return f.state == "line")
	check("skimmer: lines up on a swimmer, and hits her", told and await hurt_within(400), f.state)
	# dive
	await put(f.global_position + Vector3(7, -1.42, 0))
	await until(700, func() -> bool: return f.state == "line")
	Input.action_press("block")
	await until(100, func() -> bool: return f.state == "dash")
	await until(150, func() -> bool: return f.state != "dash")
	check("skimmer: goes right over her if she dives", ember.under and GameState.hearts == GameState.max_hearts, "%.1f m down" % (wy - ember.global_position.y))
	await frames(260)
	check("skimmer: and loses her", f.state == "idle", f.state)
	release()
	Input.action_press("jump")
	await frames(120)
	release()
	# the shore: find where the ground comes up out of the lake
	var z := spot.z
	while a.height_at(spot.x, z) < wy + 0.12 and z > spot.z - 80.0:
		z -= 0.25
	var shore := Vector3(spot.x, wy, z)
	f.queue_free()
	f = FoeSkimmer.new()
	f.died.connect(func() -> void: died[0] += 1)
	arena.add_child(f)
	var float_z := z
	while a.height_at(spot.x, float_z) > wy - 0.3:
		float_z += 0.25
	f.global_position = Vector3(spot.x, wy, float_z + 3.0)
	print("     shore at z %.1f, water deep enough at %.1f" % [z, float_z])
	await put(a.ground(spot.x, z - 0.8) + Vector3(0, 0.1, 0), f.global_position)
	var beached := 0
	var before: int = stones()
	for round_ in 6:
		if not alive(f):
			break
		await put(a.ground(spot.x, z - 0.8) + Vector3(0, 0.1, 0), f.global_position, 2)
		if not await until(900, func() -> bool: return f.state == "dash"):
			print("     no dash: ", f.state, " ", f.global_position, " ", flat(f))
			continue
		face(ember.global_position + f._dir.cross(Vector3.UP))
		Input.action_press("move_forward")
		await frames(20)
		release()
		if not await until(120, func() -> bool: return f.state == "aground" or f.state == "cruise"):
			continue
		if f.state != "aground":
			continue
		beached += 1
		if beached == 1:
			check("skimmer: side-stepped at the water's edge, it runs aground", GameState.hearts == GameState.max_hearts, "%.2f m above the water" % (f.global_position.y - wy))
		await run_to(f, 1.5, 90)
		if round_ > 0:
			for i in 3:
				await cut(f)
		else:
			var hp: int = f.hp
			await cut(f)
			check("skimmer: and there the sword reaches it", f.hp < hp)
			check("skimmer: left alone it gets back into the water", await until(600, func() -> bool: return f.state == "cruise" or f.state == "idle") and f._afloat(f.global_position))
	check("skimmer: beached at all", beached > 0, "%d times" % beached)
	await frames(3)
	check("skimmer: it dies, says so, and drops sunstones", not alive(f) and died[0] == 1 and stones() > before, "%d stones" % (stones() - before))
	# in the shallows with a shield
	f = FoeSkimmer.new()
	arena.add_child(f)
	f.global_position = Vector3(spot.x, wy, float_z + 3.0)
	var wade := z
	while a.height_at(spot.x, wade) > wy - 0.45:
		wade += 0.1
	await put(a.ground(spot.x, wade) + Vector3(0, 0.1, 0), f.global_position)
	Input.action_press("block")
	var flipped := false
	for i in 1200:
		face(f.global_position)
		await get_tree().physics_frame
		if f.state == "flipped":
			flipped = true
			break
	release()
	check("skimmer: a shield in the shallows turns it over", flipped and GameState.hearts == GameState.max_hearts, "depth %.2f" % (wy - ember.global_position.y))
	await put(a.ground(spot.x, z - 24.0) + Vector3(0, 0.3, 0))
	check("skimmer: gives her up when she walks away", await until(900, func() -> bool: return f.state == "idle"), f.state)


## Nobody walks off an edge after her.
func _ledge() -> void:
	box(Vector3(0, Y + 19.5, 0), Vector3(9, 1, 9))
	box(Vector3(12.5, Y + 19.5, 0), Vector3(9, 1, 9))
	var made: Dictionary = {}
	made["doorman"] = add(FoeDoorman.new(), Vector3(0, Y + 20.05, -2))
	made["hark"] = add(FoeHark.new(), Vector3(-1, Y + 20.05, 2.5))
	made["gloam"] = add(FoeGloam.new(true), Vector3(-2, Y + 20.05, 0))
	var gang: Array[FoeTwigling] = FoeTwigling.pack(arena, Vector3(1.0, Y + 20.0, 0), 3)
	for i in 3:
		made["twigling %d" % i] = gang[i]
	await put(Vector3(9.4, Y + 20.1, 0), Vector3(0, Y + 20, 0))
	GameState.max_hearts = 40
	GameState.heal_full()
	var low: Dictionary = {}
	for i in 2400:
		if i % 90 == 0:
			(made["hark"] as FoeHark)._hear(ember.global_position)
			if ember.global_position.y < Y + 19.0 or ember.global_position.distance_to(Vector3(9.4, Y + 20.0, 0)) > 1.0:
				await put(Vector3(9.4, Y + 20.1, 0), Vector3(0, Y + 20, 0), 1)
		await get_tree().physics_frame
		for k: String in made:
			if alive(made[k]):
				low[k] = minf(float(low.get(k, 1e9)), (made[k] as Node3D).global_position.y)
	for k: String in made:
		# (crowding at the brink can jostle one over the edge: it must catch itself and climb back, not be lost)
		var f: FoeKit = made[k]
		check("ledge: the %s is not lost down the gap" % k, float(low[k]) > Y + 18.4 and f.global_position.y > Y + 19.4, "lowest %.2f, %s" % [float(low[k]) - Y - 20.0, (made[k] as FoeKit).state])
	GameState.max_hearts = 8


## On real, uneven ground: nobody sinks, floats or gets lost.
func _field() -> void:
	await main.goto("field", true)
	await frames(12)
	GameState.clear_all_messages()
	GameState.set_time(23.0)
	var a: Field = main.area
	GameState.max_hearts = 40
	var c := Vector2(-60.0, 60.0)
	var made: Array[FoeKit] = [FoeDoorman.new(), FoeHark.new(), FoeGloam.new(), FoeHuffer.new(), FoeSitter.new(), FoeDropnest.new(6.0), FoeSinker.new()]
	for i in made.size():
		a.add_child(made[i])
		made[i].global_position = a.ground(c.x + sin(i * 0.9) * 9.0, c.y + cos(i * 0.9) * 9.0) + Vector3(0, 0.1, 0)
	var gang: Array[FoeTwigling] = FoeTwigling.pack(a, a.ground(c.x - 6.0, c.y), 3)
	for f: FoeTwigling in gang:
		made.append(f)
	print("     slope across the spot: ", a.height_at(c.x - 9, c.y), " ", a.height_at(c.x, c.y), " ", a.height_at(c.x + 9, c.y), " ", a.height_at(c.x, c.y + 9))
	var worst: Dictionary = {}
	var astray: Dictionary = {}
	Input.action_press("move_forward")
	for i in 1500:
		face(a.ground(c.x + sin(i * 0.012) * 6.0, c.y + cos(i * 0.012) * 6.0))
		Input.action_press("move_forward")
		if ember.global_position.distance_to(a.ground(c.x, c.y)) > 20.0:
			ember.global_position = a.ground(c.x, c.y) + Vector3(0, 0.2, 0)
			GameState.heal_full()
		if GameState.hearts < 6:
			GameState.heal_full()
		await get_tree().physics_frame
		for f: FoeKit in made:
			if alive(f) and not (f is FoeDropnest or f is FoeHuffer) and i > 30:
				var under: Dictionary = f.floor_at(f.global_position, 0.7, 6.0)      # the ground, or a rock on it
				var off: float = (f.body if f is FoeGloam else f as Node3D).global_position.y - (under["position"] as Vector3).y if not under.is_empty() else 9.0
				if absf(off) > absf(float(worst.get(f, 0.0))) and f.is_on_floor():
					worst[f] = off
				if absf(off) > 0.3 and f.is_on_floor():
					astray[f] = int(astray.get(f, 0)) + 1
	release()
	for f: FoeKit in made:
		if alive(f):
			var d: float = Vector2(f.global_position.x - f.home.x, f.global_position.z - f.home.z).length()
			check("field: %s keeps its footing and its bounds" % (f.get_script() as Script).get_global_name(), int(astray.get(f, 0)) < 45 and d < 32.0, "%.2f m off the ground at worst, more than 0.3 m for %d frames of 1500, %.1f m from home, %s" % [float(worst.get(f, 0.0)), int(astray.get(f, 0)), d, f.state])
	GameState.max_hearts = 8
	GameState.set_time(10.0)


# ---------------------------------------------------------------- pictures

func snap(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/%s.png" % file)
	print("wrote screens/%s.png" % file)


const CAST := ["dropnest", "twigling", "sitter", "doorman", "gloam", "huffer", "hark", "sinker", "skimmer"]


func make(id: String, p: Vector3, yaw: float) -> FoeKit:
	var f: FoeKit
	match id:
		"dropnest": f = FoeDropnest.new(6.0)
		"twigling":
			var g: Array[FoeTwigling] = FoeTwigling.pack(arena, p, 3)
			return g[0]
		"sitter": f = FoeSitter.new()
		"doorman": f = FoeDoorman.new()
		"gloam": f = FoeGloam.new(true)
		"huffer": f = FoeHuffer.new()
		"hark": f = FoeHark.new()
		"sinker": f = FoeSinker.new()
		_: f = FoeSkimmer.new()
	return add(f, p, yaw)


## The camera, by hand: looking at a spot from an angle.
func look(cam: Camera3D, at: Vector3, dist: float, yaw: float, up: float) -> void:
	cam.global_position = at + Vector3(sin(yaw), up, cos(yaw)).normalized() * dist
	cam.look_at(at, Vector3.UP)


## Each one lit by day from the front three-quarter, then in the middle of what it does; "sheet" for the line-up.
func _shots(args: Array) -> void:
	DirAccess.make_dir_recursive_absolute("res://screens")
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	box(Vector3(0, Y - 1.0, -40), Vector3(300, 1, 200), Color(0.42, 0.46, 0.30))
	GameState.set_time(10.0)
	var size: Dictionary = {"dropnest": [0.6, 4.2], "twigling": [0.7, 4.0], "sitter": [1.1, 7.5], "doorman": [1.15, 5.2], "gloam": [0.9, 5.6], "huffer": [0.55, 4.2], "hark": [0.8, 4.2], "sinker": [0.6, 6.0], "skimmer": [0.4, 5.0]}
	var calm: Dictionary = {"dropnest": "dazed", "gloam": "up", "sitter": "watch", "sinker": "belly", "hark": "idle", "doorman": "come", "huffer": "near", "skimmer": "cruise", "twigling": "idle"}
	var asked: Array = args.filter(func(x: String) -> bool: return CAST.has(x))
	for id: String in (CAST if asked.is_empty() and not args.has("sheet") else asked):
		await sweep()
		await put(Vector3(0, Y + 0.1, 30))
		var f: FoeKit = make(id, Vector3(0, Y, 0), PI)
		await frames(8)
		if id != "twigling":
			if f is FoeDoorman:
				(f as FoeDoorman)._peek = 9.0
			await hold(f, str(calm[id]), 45)
		look(cam, f.global_position * Vector3(1, 0, 1) + Vector3(0, f.global_position.y + float(size[id][0]), 0) if id != "twigling" else Vector3(0, Y + 0.6, 0), size[id][1], {"sinker": 5.4, "doorman": PI + 0.45}.get(id, PI + 0.6), 0.32)
		await frames(3)
		await snap("foe_" + id)
		f.set_physics_process(true)
		await _action(id, f, cam)
	if args.has("sheet") or asked.is_empty():
		await _sheet(cam)


## Keeps a foe in one state for a while, posing as it would, and then stops it there.
func hold(f: FoeKit, state_: String, n: int) -> void:
	if f is FoeDropnest:
		f.global_position.y = Y
	if f is FoeGloam:
		(f as FoeGloam)._seep = 1.0
	f.set_physics_process(false)
	f.go(state_)
	for i in n:
		f.st += 1.0 / 60.0
		f.t += 1.0 / 60.0
		f.pose(1.0 / 60.0)
		await get_tree().physics_frame


## The same foe with Ember in front of it, caught in the act.
func _action(id: String, f: FoeKit, cam: Camera3D) -> void:
	var from: Dictionary = {"dropnest": Vector3(1.0, 0, 0.6), "twigling": Vector3(0, 0, 5), "sitter": Vector3(0, 0, 6.5), "doorman": Vector3(0, 0, 4.0), "gloam": Vector3(0, 0, 4), "huffer": Vector3(0, 0, 5), "hark": Vector3(0, 0, 5), "sinker": Vector3(0.6, 0, 3.0), "skimmer": Vector3(0, 0, 6)}
	if id == "skimmer":
		f.queue_free()
		await _on_the_lake(cam)
		return
	if f is FoeDropnest or f is FoeGloam or f is FoeSinker:
		f.queue_free()
		f = make(id, Vector3(0, Y, 0), 0.0)
	else:
		f.go("idle")
	await put(Vector3(0, Y + 0.1, 0) + (from[id] as Vector3), Vector3(0, Y, 0))
	if f is FoeHark:
		f.go("rush")
		(f as FoeHark)._hear(ember.global_position)
	var wait: Dictionary = {"dropnest": ["drop", 0.38], "sitter": ["strain", 0.7], "doorman": ["rear", 0.7], "gloam": ["rise", 0.1], "huffer": ["blow", 0.5], "hark": ["claw", 0.22], "sinker": ["snap", 0.25]}
	if id == "gloam":
		await until(900, func() -> bool: return f.state == "slide" and flat(f) < 2.6)
		get_tree().paused = true
		look(cam, f.global_position + Vector3(0, 0.3, 0), 5.0, 2.4, 0.75)
		for i in 3:
			await get_tree().process_frame
		await snap("foe_gloam_slide")
		get_tree().paused = false
	if id == "twigling":
		var g: FoeTwigling.Pack = (f as FoeTwigling).pack_
		await until(1500, func() -> bool: return g.all.any(func(w: FoeTwigling) -> bool: return w.job == FoeTwigling.Job.WIND and w._job_t > 0.45))
	else:
		if id == "huffer" or id == "hark":
			Input.action_press("block")
		await until(1500, func() -> bool: return f.state == str(wait[id][0]) and f.st >= float(wait[id][1]))
	var mid: Vector3 = (f.global_position + ember.global_position) * 0.5
	if id == "twigling":
		mid = ember.global_position
	mid.y = Y + (1.0 if id != "dropnest" else 1.5)
	var side: Vector3 = f.global_position - ember.global_position
	look(cam, mid, {"sitter": 12.0, "twigling": 10.5, "sinker": 8.5}.get(id, 7.5), atan2(side.x, side.z) + (1.15 if id != "dropnest" else 0.6), 0.35)
	get_tree().paused = true
	for i in 3:
		await get_tree().process_frame
	await snap("foe_%s_attack" % id)
	get_tree().paused = false
	release()


## The skimmer on Mirrormere, coming at her where she stands to her knees in it.
func _on_the_lake(cam: Camera3D) -> void:
	await main.goto("field", true)
	await frames(12)
	cam.current = true
	var a: Field = main.area
	var wy: float = FieldLand.WATER_Y
	var z: float = Field.LAKE.y - 45.0
	while a.height_at(-14.0, z) > wy - 0.45:
		z += 0.1
	var f := FoeSkimmer.new()
	arena.add_child(f)
	f.global_position = Vector3(-14.0, wy, z + 7.0)
	await put(a.ground(-14.0, z) + Vector3(0, 0.1, 0), f.global_position)
	Input.action_press("block")
	for i in 1500:
		face(f.global_position)
		await get_tree().physics_frame
		if f.state == "dash" and flat(f) < 3.2:
			break
	look(cam, (f.global_position + ember.global_position) * 0.5 + Vector3(0, 0.6, 0), 6.5, atan2(f._dir.x, f._dir.z) + 1.9, 0.3)
	get_tree().paused = true
	for i in 3:
		await get_tree().process_frame
	await snap("foe_skimmer_attack")
	get_tree().paused = false
	release()


func _sheet(cam: Camera3D) -> void:
	await sweep()
	var calm: Dictionary = {"dropnest": "dazed", "gloam": "up", "sitter": "watch", "sinker": "belly", "hark": "idle", "doorman": "come", "huffer": "near", "skimmer": "cruise"}
	var at: Dictionary = {"huffer": Vector3(-6.2, 0, 0.6), "doorman": Vector3(-4.2, 0, 0), "hark": Vector3(-2.2, 0, 0.8), "gloam": Vector3(2.0, 0, 0), "dropnest": Vector3(4.2, 0, 0.6), "sitter": Vector3(-3.6, 0, -4.4), "sinker": Vector3(6.6, 0, 0.6), "skimmer": Vector3(1.4, 0, -4.4), "twigling": Vector3(6.4, 0, -4.0)}
	for id: String in CAST:
		var p: Vector3 = Vector3(0, Y, 0) - (at[id] as Vector3)       # seen from the sunny side
		if id == "twigling":
			await put(Vector3(0, Y + 0.1, 30))
		var f: FoeKit = make(id, p, PI + (0.3 if p.x > 0 else -0.3) + (2.4 if id == "sinker" else 0.0))
		await frames(6)
		if id != "twigling":
			if f is FoeDoorman:
				(f as FoeDoorman)._peek = 9.0
			await hold(f, str(calm[id]), 40)
	await frames(40)
	for c: Node in arena.get_children():
		c.set_physics_process(false)          # everybody hold still for the picture
	await put(Vector3(0, Y + 0.1, -0.8), Vector3(0, Y, -9), 30)
	look(cam, Vector3(0.1, Y + 0.9, 1.2), 15.5, PI, 0.30)
	cam.fov = 38.0
	await frames(3)
	await snap("foes_sheet")


## Where they really live: every kind has its place, and all of them stand on something, awake and unhurt, after a while.
func _placed() -> void:
	for spot: Array in [["field", {"FoeTwigling": 12, "FoeSinker": 5, "FoeHuffer": 5, "FoeDoorman": 3, "FoeGloam": 6, "FoeSkimmer": 2}], ["nestwood", {"FoeDropnest": 6, "FoeTwigling": 6, "FoeSitter": 1, "FoeSkimmer": 1, "FoeGloam": 1}]]:
		await main.goto(str(spot[0]), true)
		await frames(90)
		GameState.clear_all_messages()
		var count: Dictionary = {}
		var lost := ""
		for n in main.area.get_children():
			if not n is FoeKit:
				continue
			var kind: String = (n.get_script() as Script).get_global_name()
			count[kind] = int(count.get(kind, 0)) + 1
			var foe := n as FoeKit
			var g: float = main.area.height_at(foe.global_position.x, foe.global_position.z)
			if foe.hp <= 0 or (kind != "FoeSkimmer" and kind != "FoeDropnest" and absf(foe.global_position.y - g) > 1.5):
				lost += "%s at %s, ground %.1f; " % [kind, foe.global_position, g]
		var short := ""
		for k: String in (spot[1] as Dictionary):
			if int(count.get(k, 0)) < int(spot[1][k]):
				short += k + " "
		check("%s: every kind has its place" % spot[0], short == "", "%s %s" % [short, count])
		check("%s: all of them on their feet" % spot[0], lost == "", lost)


# ================================================================ how each of them goes

const MORTAL: Array[String] = ["cinderling", "brute", "moth", "wisp", "thornback", "spitter", "warden", "sentinel", "striker", "swarden", "lurker", "beetle", "lull", "blinker", "lodger", "dropnest", "twigling", "sitter", "doorman", "gloam", "huffer", "hark", "sinker", "skimmer", "kiln", "stilt", "temper", "mantis", "firedog", "vane", "sexton", "mourner"]


## One of anything that can be put down.
func one_of(id: String) -> Node3D:
	match id:
		"cinderling": return Cinderling.new()
		"brute":
			var b := Cinderling.new()
			b.make_brute()
			return b
		"moth": return Moth.new()
		"wisp": return WorldWisp.new()
		"thornback": return WorldThornback.new()
		"spitter": return ForgeSpitter.new()
		"warden": return Warden.new()
		"sentinel": return SanctumSentinel.new()
		"striker": return ForgeStriker.new()
		"swarden": return ShrineWarden.new()
		"lurker": return ShrineLurker.new()
		"beetle": return HeartwoodBeetle.new()
		"lull": return AerieLull.new()
		"blinker": return ShoreFoeBlinker.new()
		"lodger": return ShoreFoeLodger.new()
	if id in ELITES:
		return elite(id)
	return null


func stand_one(id: String, p: Vector3) -> Node3D:
	if id in CAST:
		var k: FoeKit = make(id, p, 0.0)
		if k is FoeGloam:
			k.go.call_deferred("up")
		return k
	var n: Node3D = one_of(id)
	if n is ShrineLurker:
		n.call_deferred("set", "_state", "up")
		n.set_deferred("_timer", 8.0)
	n.position = p + Vector3(0, {"moth": 1.6, "wisp": 1.4, "brute": 0.2}.get(id, 0.02), 0)
	arena.add_child(n)
	return n


## Gives it its death blow, whatever it would have said about that.
func finish(n: Node3D, by: Node3D) -> void:
	n.set("_hurt", 0.0)
	if n is FoeKit:
		var f := n as FoeKit
		f.hp = 0
		f.last_blow = by
		f.die()
		return
	if n is Warden:
		n.set("_state", "recover")
		if n is ShrineWarden:
			(n as ShrineWarden).burning = 5.0
		elif n is SanctumSentinel:
			n.set("_open", 1.0)              # cracked by its own pyre: the only time it feels a blade
		elif n is ForgeStriker:
			(n as ForgeStriker).choked = true   # choking on a bolt: likewise
	elif n is ShrineLurker:
		n.set("_state", "up")
		(n.get("_neck") as Node3D).position.y = 0.0
	elif n is HeartwoodBeetle:
		n.set("state", "stuck")
	n.set("hp", 1)
	n.call("take_hit", by, 1)


func _deaths() -> void:
	GameState.items["breath"] = true
	for id: String in MORTAL:
		await sweep()
		await put(Vector3(0, Y + 0.1, 1.7), Vector3(0, Y, 0))
		for r in get_tree().get_nodes_in_group("remains"):
			r.free()
		var n: Node3D = stand_one(id, Vector3(0, Y, 0))
		await frames(12)
		ember._invuln = 99.0
		await frames(8)
		var died := [0]
		n.connect("died", func() -> void: died[0] += 1)
		if n is FoeDropnest:
			n.global_position.y = Y
		var others: Array = get_tree().get_nodes_in_group("enemy").filter(func(e: Node) -> bool: return e != n)
		finish(n, ember)
		var out: bool = not is_instance_valid(n) or not n.is_in_group("enemy")
		var solid: bool = is_instance_valid(n) and n is CollisionObject3D and not n.is_queued_for_deletion() and (n as CollisionObject3D).collision_layer != 0 and not n is ShrineLurker
		var once: int = died[0]
		if is_instance_valid(n):
			n.call("take_hit", ember, 3)
		# she stands in it while it goes, with nothing to protect her
		ember._invuln = 0.0
		GameState.heal_full()
		for e: Node in others:
			if is_instance_valid(e):
				ember._known.erase(e.get_instance_id())          # (taken away, not put down: they leave nothing)
				e.queue_free()
		var t0 := 0
		var heap_early := false
		var shown := false
		for i in 260:
			await get_tree().physics_frame
			var body_: bool = is_instance_valid(n) and not n.is_queued_for_deletion() or not get_tree().get_nodes_in_group("falling").is_empty()
			var heap: bool = get_tree().get_nodes_in_group("remains").any(func(r: Node) -> bool: return (r as Remains).can_rise())
			if body_:
				t0 = i
				heap_early = heap_early or (heap and not get_tree().get_nodes_in_group("falling").is_empty())
			shown = shown or heap
			if not body_ and i > t0 + 70:
				break
		var secs: float = t0 / 60.0
		# (the keepers kneel, or come apart, and take longer over it)
		check("%s goes: out of the fight at once, once, no harm in it, and it takes its time (%.2f s)" % [id, secs], out and not solid and once == 1 and died[0] == 1 and GameState.hearts == GameState.max_hearts and secs > 0.4 and secs < (5.0 if id in ["sentinel", "swarden", "striker"] else 3.2), "out %s solid %s died %d/%d hearts %d" % [out, solid, once, died[0], GameState.hearts])
		if not id in ["lurker", "beetle", "sentinel", "striker", "swarden"]:       # (too great to be raised)
			check("%s: its ash can be raised, and not before it has fallen" % id, not heap_early and (shown or id == "skimmer"), "early %s shown %s" % [heap_early, shown])
	# and if the place is left half way through
	await sweep()
	var room := Node3D.new()
	arena.add_child(room)
	for i in 6:
		var c := Cinderling.new()
		room.add_child(c)
		c.global_position = Vector3(i, Y + 0.3, -3)
	await frames(5)
	for c: Node in room.get_children():
		(c as Cinderling)._hurt = 0.0
		(c as Cinderling).take_hit(ember, 9)
	await frames(8)
	var some: int = get_tree().get_nodes_in_group("falling").size()
	room.queue_free()
	await frames(4)
	check("leaving in the middle of it leaves nothing behind", some == 6 and get_tree().get_nodes_in_group("falling").is_empty(), "%d were falling" % some)
	GameState.items.erase("breath")


func _death_shots(args: Array) -> void:
	DirAccess.make_dir_recursive_absolute("res://screens")
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.current = true
	box(Vector3(0, Y - 1.0, -40), Vector3(300, 1, 200), Color(0.42, 0.40, 0.38))
	GameState.set_time(10.0)
	var asked: Array = args.filter(func(x: String) -> bool: return x in MORTAL)
	for id: String in (MORTAL if asked.is_empty() else asked):
		await sweep()
		await put(Vector3(0, Y + 0.1, -2.2), Vector3(0, Y, 0))
		ember.frozen = true
		var n: Node3D = stand_one(id, Vector3(0, Y, 0))
		await frames(24)
		if n is FoeDropnest:
			n.global_position.y = Y
		var tall: float = Remains.new(Remains.likeness(n)).tall
		finish(n, ember)
		var long := 1.0
		var fd: Array = get_tree().get_nodes_in_group("falling")
		if not fd.is_empty() and not fd[0] is FoeDeath:
			long = 2.4                 # (the keepers of the first dungeons fall in their own way)
		elif not fd.is_empty():
			long = (fd[0] as FoeDeath)._long + 0.3 if (fd[0] as FoeDeath)._great else 1.0
		elif n is FoeKit:
			long = (n as FoeKit).fall_time
		look(cam, Vector3(0, Y + tall * 0.4, 1.0), 4.2 + tall * 1.7, PI * 0.5 + 0.5, 0.28)
		var at := 0
		for k: float in ([0.08, 0.20, 0.32, 0.55, 0.85] if long == 1.0 else [0.22, 0.52, 0.86]):
			while at < int(long * k * 60.0):
				at += 1
				await get_tree().physics_frame
			get_tree().paused = true
			await get_tree().process_frame
			await snap("death_%s_%d" % [id, int(k * 100)])
			get_tree().paused = false
		ember.frozen = false


# ================================================================ the signature elites

static func elite(id: String) -> FoeElite:
	return (load("res://scripts/world/elite_%s.gd" % id) as GDScript).new() as FoeElite


## The same questions asked of every one of them.
func _elite(id: String) -> void:
	# (everything she has by the time she meets any of them: each is beaten with what its dungeon gives her)
	var items: Dictionary = GameState.items.duplicate()
	for k: String in ["egg", "rekindle", "breath"]:
		GameState.items[k] = true
	await put(Vector3(24, Y + 0.1, 0))
	var f: FoeElite = elite(id)
	var died := [0]
	f.died.connect(func() -> void: died[0] += 1)
	add(f, Vector3(0, Y, 0))
	await frames(60)
	check(id + ": it waits until somebody comes", f.state == "idle" and absf(f.global_position.y - Y) < 0.15, "%s, %.2f up" % [f.state, f.global_position.y - Y])
	var like: Array = Remains.likeness(f)
	check(id + ": it can be raised again (a likeness to keep, few enough wounds)", like.size() > 3 and like.size() < 90 and f.hp <= 8, "%d pieces, %d wounds" % [like.size(), f.hp])
	# no shield, standing where it can get at her
	GameState.max_hearts = 40
	await put(Vector3(0, Y + 0.1, 5), Vector3(0, Y, 0))
	var warned := 1e9
	var tell_at := -1
	var hits := 0
	var far := 0.0
	var h: int = GameState.hearts
	for i in 2400:
		await _back_in(f)
		_only(f)
		var flying: bool = not get_tree().get_nodes_in_group("elite_shot").is_empty()      # (thrown a while ago: its warning was then)
		face(f.global_position)
		var c: String = f.coming()
		if c == "":
			tell_at = -1
		elif tell_at < 0:
			tell_at = i
		await get_tree().physics_frame
		far = maxf(far, Vector2(f.global_position.x, f.global_position.z).length())
		if GameState.hearts < h:
			hits += 1
			if tell_at >= 0 and not flying:
				warned = minf(warned, (i - tell_at) / 60.0)
			h = GameState.hearts
		if hits >= 4:
			break
	check(id + ": it hurts somebody who only stands there", hits >= 3, "%d blows, state %s" % [hits, f.state])
	check(id + ": it always gives warning, half a second or more", warned >= 0.5 and warned < 9.0, "%.2f s at the least" % warned)
	# hacking at it from in front, on its guard, does nothing
	var turned_ := 0
	var bit_ := 0
	for i in 2400:
		if not alive(f) or turned_ + bit_ >= 6:
			break
		await _back_in(f)
		_only(f)
		if f.state == "stalk" and flat(f) < 3.2 and f._hurt <= 0.0 and not f.is_behind(ember, 0.45):
			face(f.global_position)
			var hp0: int = f.hp
			f.take_hit(ember, 1)
			if f.hp < hp0:
				bit_ += 1
			else:
				turned_ += 1
		elif flat(f) > 2.6:
			face(f.global_position)
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		await get_tree().physics_frame
	release()
	check(id + ": on its guard, from in front, a blade does nothing", turned_ >= 5 and bit_ == 0, "%d turned, %d felt" % [turned_, bit_])
	# behind the shield
	await put(Vector3(0, Y + 0.1, 5), f.global_position)
	h = GameState.hearts
	var blocks := [0]
	var count := func() -> void: blocks[0] += 1
	ember.blocked.connect(count)
	var states: Dictionary = {}
	var unfair := ""
	Input.action_press("block")
	for i in 2700:
		await _back_in(f)
		_only(f)
		await shield_to(f.blow_from())
		if f.coming() == "dodge":
			ember._invuln = 0.3              # (its one blow from underneath is another matter: see below)
		states[f.state] = true
		await get_tree().physics_frame
		far = maxf(far, Vector2(f.global_position.x, f.global_position.z).length())
		if GameState.hearts < h:
			unfair += f.state + " "
			h = GameState.hearts
	release()
	ember.blocked.disconnect(count)
	check(id + ": a raised shield stops everything it does", blocks[0] >= 4 and unfair == "", "%d blocked%s" % [blocks[0], "" if unfair == "" else ", hurt by " + unfair])
	var unseen: Array = f.tells.keys().filter(func(k: String) -> bool: return not states.has(k) and f.tells[k] == "shield")
	check(id + ": and it has more than one thing to do", states.size() >= 6, "never saw %s" % [unseen])
	check(id + ": it stayed in its ring", far <= f.roam + 0.6, "%.1f m out of %.1f" % [far, f.roam])
	await gave_up(f, id, 20.0)
	# and beaten, the way it is meant to be
	f.queue_free()
	await sweep()
	var secs: Array[float] = []
	var lost: Array[int] = []
	for round_ in 3:
		f = elite(id)
		died = [0]
		f.died.connect(func() -> void: died[0] += 1)
		add(f, Vector3(0, Y, 0))
		var before: int = stones()
		await put(Vector3(0, Y + 0.1, 6), Vector3(0, Y, 0))
		h = GameState.hearts
		var n := 0
		while n < 5400 and alive(f):
			n += 1
			await elite_frame(f)
		release()
		secs.append(snappedf(n / 60.0, 0.1))
		lost.append(h - GameState.hearts)
		if round_ == 0:
			await frames(3)
			check(id + ": it can be beaten; it says so once, and drops sunstones", not alive(f) and died[0] == 1 and stones() > before, "died %d, %d stones" % [died[0], stones() - before])
			await frames(110)
			check(id + ": nothing of it is left behind", not is_instance_valid(f) and get_tree().get_nodes_in_group("elite_shot").is_empty())
		else:
			await frames(100)
		await sweep()
	check(id + ": a careful player loses little by it", lost.max() <= 3 and secs.max() < 80.0, "seconds %s, hearts %s" % [secs, lost])
	GameState.items = items
	for e in get_tree().get_nodes_in_group("raised"):
		(e as Node).queue_free()
	GameState.max_hearts = 8
	GameState.heal_full()


## Whoever it has called up is another matter.
func _only(f: FoeElite) -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Cinderling and arena.is_ancestor_of(e) and e != f:
			(e as Node).queue_free()


## The shield stays where it was raised, so to turn it she lowers it for a moment.
func shield_to(at: Vector3) -> void:
	var d: Vector3 = at - ember.global_position
	if ember.guarding and absf(angle_difference(ember.rotation.y, atan2(d.x, d.z))) < 0.9:
		return
	if ember.guarding:
		Input.action_release("block")
		await frames(2)
	face(at)
	Input.action_press("block")


## Knocked out of its ring, she is no trouble to it: back in she goes.
func _back_in(f: FoeElite) -> void:
	if Vector2(ember.global_position.x, ember.global_position.z).length() > 6.5:
		var h: int = GameState.hearts
		await put(Vector3(0, Y + 0.1, 4.5 if f.global_position.z < 0.0 else -4.5), f.global_position, 2)
		GameState.hearts = h


## One frame of a careful player, by the shared idea of how it is beaten.
func elite_frame(f: FoeElite) -> void:
	var m: Dictionary = ElitePlay.step(f, ember)
	face_way(m["aim"])
	press("move_forward", m["fwd"])
	press("block", m["block"])
	press("jump", m["jump"])
	press("attack", m["atk"] and not m["block"] and not Input.is_action_pressed("attack"))
	for k: String in ElitePlay.TOOLS:
		press(k, m.get(k, false))
	if m.has("leap") and ember.is_on_floor():
		release()
		await leap_at(f)
		return
	await get_tree().physics_frame


func face_way(d: Vector3) -> void:
	if Vector2(d.x, d.z).length() > 0.02:
		rig.yaw = atan2(d.x, d.z) + PI


func press(a: String, on: bool) -> void:
	if on and not Input.is_action_pressed(a):
		Input.action_press(a)
	elif not on and Input.is_action_pressed(a):
		Input.action_release(a)


## The moment each is beaten its own way, as the careful player plays it: frames from the trigger on, a little apart
## (screens/estrip_<id>_<n>.png). [id, the state that starts it, frames between pictures, pictures]
const STRIPS: Array = [["kiln", "rear", 9, 10], ["stilt", "crouch", 12, 10], ["temper", "lift", 12, 10], ["mantis", "cradle", 16, 10],
		["firedog", "panting", 10, 10], ["vane", "gust", 16, 10], ["sexton", "scold", 14, 10], ["mourner", "rise", 10, 10]]
## (with "before": the moments the old fights turned on, all of them a blow caught on the shield)
const STRIPS_BEFORE: Dictionary = {"kiln": "rear", "stilt": "draw", "temper": "stoke", "mantis": "spread", "firedog": "crouch", "vane": "point", "sexton": "heave", "mourner": "rise"}


func _elite_strips(args: Array) -> void:
	DirAccess.make_dir_recursive_absolute("res://screens")
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.current = true
	GameState.set_time(10.0)
	GameState.max_hearts = 40
	for k: String in ["egg", "rekindle", "breath"]:
		GameState.items[k] = true
	if args.has("noash"):
		GameState.items.erase("ashform")          # (the Journeyman as she first meets him, before the Ash Vault)
	rig.camera.current = true
	for e: Array in STRIPS:
		if args.filter(func(x: String) -> bool: return x in ELITES).size() > 0 and not args.has(e[0]):
			continue
		await sweep()
		for r in get_tree().get_nodes_in_group("remains"):
			r.queue_free()
		var f: FoeElite = elite(e[0])
		add(f, Vector3(0, Y, 0))
		await put(Vector3(0, Y + 0.1, 6), Vector3(0, Y, 0))
		var taken := 0
		var next := -1
		var n := 0
		var side := 1.0
		while n < 7200 and alive(f) and taken < int(e[3]):
			n += 1
			await elite_frame(f)
			if not alive(f):
				break
			# the camera off to one side of the two of them, a little above
			var mid: Vector3 = (f.global_position + ember.global_position) * 0.5
			var line: Vector3 = f.global_position - ember.global_position
			line.y = 0.0
			var across: Vector3 = line.cross(Vector3.UP).normalized() * side if line.length() > 0.2 else Vector3.RIGHT
			var far: float = clampf(line.length() * 1.1 + 4.5, 6.0, 11.0)
			var rise: float = maxf(0.0, ember.global_position.y - f.global_position.y) * 0.5
			cam.global_position = cam.global_position.lerp(mid + across * far + Vector3(0, 2.6 + rise, 0), 0.25 if n > 1 else 1.0)
			cam.look_at(mid + Vector3(0, 1.1 + rise, 0), Vector3.UP)
			if args.has("top"):
				cam.global_position = mid + Vector3(0.01, 14, 3)
				cam.look_at(mid, Vector3.UP)
			var trigger: String = STRIPS_BEFORE[e[0]] if args.has("before") else str(e[1])
			var now: bool = f.call("can_let_go") if e[0] == "firedog" and not args.has("before") else f.state == trigger
			if next < 0 and now:
				next = n
				side = 1.0 if cam.global_basis.x.dot(line) >= 0.0 else -1.0
			if next >= 0 and n >= next:
				# (her own camera stays hers between pictures: what she looks at is what Rekindle takes hold of)
				cam.current = true
				await snap("estrip_%s_%d" % [e[0], taken])
				rig.camera.current = true
				taken += 1
				next = n + int(e[2])
		release()
		f.queue_free()
	GameState.max_hearts = 8


## Each at rest (front, and from behind), in every tell, and open.
func _elite_shots(args: Array) -> void:
	DirAccess.make_dir_recursive_absolute("res://screens")
	main.hud.visible = false
	var cam := Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.current = true
	box(Vector3(0, Y - 1.0, -40), Vector3(300, 1, 200), Color(0.42, 0.40, 0.38))
	GameState.set_time(10.0)
	var asked: Array = args.filter(func(x: String) -> bool: return x in ELITES)
	for id: String in (ELITES if asked.is_empty() else asked):
		await sweep()
		await put(Vector3(0, Y + 0.1, 40))
		var f: FoeElite = elite(id)
		add(f, Vector3(0, Y, 0), PI)
		await frames(8)
		var seen: Array = ["stalk"]
		# (the moments that are openings of a kind without being "open from anywhere": its back, its lantern, its spindle)
		var more: Array = {"temper": ["bedded"], "sexton": ["scold"], "firedog": ["heap"]}.get(id, [])
		for k: String in f.tells.keys() + f.openings + more:
			if not k in seen:
				seen.append(k)
		if args.has("brief"):
			seen = ["stalk", f.tells.keys()[0], (f.openings + more)[0]]
		for k: String in seen:
			f.global_position = Vector3(0, Y, 0)
			if f is EliteFiredog and k == "heap":
				(f as EliteFiredog)._fall_apart(ember)
			await hold(f, k, 34 if k != "stalk" else 60)
			var mid := Vector3(0, Y + f.head_y * 0.48, 0)
			look(cam, mid, f.head_y * 2.6, PI + 0.55, 0.22)
			await frames(3)
			await snap("elite_%s_%s" % [id, k])
			if k == "stalk":
				look(cam, mid, f.head_y * 2.6, 0.7, 0.35)
				await frames(3)
				await snap("elite_%s_back" % id)
				look(cam, mid + Vector3(0, f.head_y * 0.24, 0), f.head_y * 1.25, PI - 0.35, 0.12)
				await frames(3)
				await snap("elite_%s_close" % id)
		# with her in front of it, for the size of it, mid-blow
		f.set_physics_process(true)
		f.go("stalk")
		await put(Vector3(0, Y + 0.1, -3.0), Vector3(0, Y, 0))
		await until(900, func() -> bool: return f.coming() != "" and f.st > 0.45)
		get_tree().paused = true
		var side: Vector3 = f.global_position - ember.global_position
		look(cam, (f.global_position + ember.global_position) * 0.5 + Vector3(0, 1.0, 0), 7.5, atan2(side.x, side.z) + 1.2, 0.3)
		for i in 3:
			await get_tree().process_frame
		await snap("elite_%s_and_her" % id)
		get_tree().paused = false
