extends Node
## The shield: what it stops, and from where; and whether every blow of the eight bosses gives fair warning and leaves her
## a chance to act before the next.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_guard.tscn -- play [shield] [sanctum shrine forge heartwood keep aerie understair thehollow]

const LONG := 40.0           # seconds with each boss, each way
const TMP := "user://test_guard_%d.json"

var fails := 0
var main: Node
var ember: EmberPlayer
var log_: Array = []          # [seconds, "hit" or "block", how far in front of her it came from (cosine), the boss's state, seconds of it]
var t := 0.0
var way := 0                  # 1: she faces the boss, -1: her back is to it
var boss: Node3D
var _was := ""
var _since := 0.0
var _chain: Array = []


func check(what: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + what + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(40)
	ember = main.player
	GameState.save_path = TMP % OS.get_process_id()
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true}
	GameState.max_hearts = 40
	GameState.heal_full()
	var args: Array = Array(OS.get_cmdline_user_args())
	args.erase("play")
	if args.is_empty() or args.has("shield"):
		await shield()
	for id: String in Rematch.FIGHTS:
		if args.is_empty() or args.has(id):
			await one(id)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP % OS.get_process_id()))
	print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


# ---------------------------------------------------------------- from where

func shield() -> void:
	var arena := StaticBody3D.new()
	WorldProps.collider(arena, Vector3(60, 1, 60), Vector3.ZERO)
	add_child(arena)
	arena.global_position = Vector3(0, 399.5, 0)
	var at := Vector3(0, 400.05, 0)
	for kind: String in ["a blow", "slag", "a thrown thing", "the lurker's spit"]:
		for turned: float in [0.0, 60.0, -60.0, 110.0, -110.0, 180.0]:
			ember.global_position = at
			ember.velocity = Vector3.ZERO
			ember.rotation.y = 0.0
			ember._end_moves()
			ember._invuln = 0.0
			ember._guard_t = 0.0
			ember._ash = 0.0
			GameState.clear_all_messages()
			Input.action_press("block")
			await frames(20)
			var h: int = GameState.hearts
			var blocks := [0]
			var on_block := func() -> void: blocks[0] += 1
			ember.blocked.connect(on_block)
			var from: Vector3 = at + Vector3(sin(deg_to_rad(turned)), 0, cos(deg_to_rad(turned))) * 4.0 + Vector3(0, 0.9, 0)
			var dir: Vector3 = (at + Vector3(0, 0.9, 0) - from).normalized()
			match kind:
				"a blow":
					ember.hurt(1, from)
				"slag":
					var g := ForgeGob.new()
					g.dir = dir
					add_child(g)
					g.global_position = from
				"a thrown thing":
					var s := FoeElite.Shot.new(Color.RED, Color.RED, 0.2)
					s.vel = dir * 9.0
					add_child(s)
					s.global_position = from
				_:
					var s := ShrineLurker.Glob.new()
					s.vel = dir * 9.0
					add_child(s)
					s.global_position = from
			await frames(50)
			ember.blocked.disconnect(on_block)
			var stopped: bool = blocks[0] == 1 and GameState.hearts == h
			var hurt_: bool = blocks[0] == 0 and GameState.hearts == h - 1
			check("%s from %d degrees off: %s" % [kind, int(turned), "stopped" if absf(turned) < 80.0 else "not stopped"], stopped if absf(turned) < 80.0 else hurt_, "%d blocks, hearts %d -> %d" % [blocks[0], h, GameState.hearts])
	Input.action_release("block")
	ember._invuln = 0.0
	ember._guard_t = 0.0
	# burnt floors and the like: no shield for those
	Input.action_press("block")
	await frames(30)
	var hh: int = GameState.hearts
	ember.hurt(1, ember.global_position + ember.global_basis.z, true)
	check("a floor of fire is not stopped by a shield", GameState.hearts == hh - 1)
	Input.action_release("block")
	# struck as fast as anything can strike: how long is she her own mistress in between?
	await frames(90)
	var own := 0
	var least := 999
	h_last = GameState.hearts
	for i in 600:
		ember.hurt(1, ember.global_position + Vector3(0, 0, 1))
		await get_tree().physics_frame
		if GameState.hearts < h_last:
			if i > 5:
				least = mini(least, own)
			own = 0
			h_last = GameState.hearts
			GameState.heal_full()
			h_last = GameState.hearts
		elif ember._reel <= 0.0 and ember.input_ready():
			own += 1
	check("under a rain of blows she can act between two of them", least >= 36, "%.2f s at the least" % (least / 60.0))
	arena.queue_free()


var h_last := 0


# ---------------------------------------------------------------- the eight

func _who() -> Node3D:
	for k: String in ["_sentinel", "_warden", "boss", "chandler", "king"]:
		var n: Variant = main.area.get(k)
		if n != null and is_instance_valid(n) and n is Node3D:
			return n
	return null


func _state_of() -> String:
	if boss == null or not is_instance_valid(boss):
		return "?"
	var s: Variant = boss.get("state")
	return str(s if s != null else boss.get("_state"))


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		GameState.clear_all_messages()
	if way == 0 or boss == null or not is_instance_valid(boss):
		return
	t += delta
	var s: String = _state_of()
	_since += delta
	if s != _was:
		_chain.append("%s %.2f" % [_was, _since])
		if _chain.size() > 3:
			_chain.pop_front()
		_was = s
		_since = 0.0
	var to: Vector3 = boss.global_position - ember.global_position
	to.y = 0.0
	if to.length() > 0.2 and ember._reel <= 0.0:
		ember.rotation.y = atan2(to.x, to.z) + (PI if way < 0 else 0.0)
	if to.length() > 7.0 and ember.is_on_floor() and ember._reel <= 0.0 and ember._ash <= 0.0:
		ember.global_position += to.normalized() * 2.0 * delta       # (the ones that keep to their place: she goes to them)
	if GameState.hearts < h_last:
		var push := Vector3(ember.velocity.x, 0, ember.velocity.z).normalized()
		log_.append([t, "hit", ember.global_basis.z.dot(-push), s, "%s, %s %.2f" % [", ".join(_chain), s, _since]])
		GameState.heal_full()
	h_last = GameState.hearts


func _on_block() -> void:
	log_.append([t, "block", ember.global_basis.z.dot(-Vector3(ember.velocity.x, 0, ember.velocity.z).normalized()), _state_of(), "%s, %s %.2f" % [", ".join(_chain), _state_of(), _since]])


func one(id: String) -> void:
	for w: int in [1, -1]:
		await main.goto("village", true)
		await frames(10)
		GameState.clear_all_messages()
		Rematch.begin(main, [id])
		var n := 0
		while not (Rematch.on() and Rematch.now.step == "waiting" and not ember.frozen) and n < 1500:
			n += 1
			await get_tree().physics_frame
		main.rig.yaw = ember.rotation.y + PI
		main.rig.global_position = ember.global_position
		Input.action_press("move_forward")
		n = 0
		while Rematch.on() and Rematch.now.step != "fight" and n < 400:
			n += 1
			await get_tree().physics_frame
		await frames(50)
		Input.action_release("move_forward")
		boss = _who()
		if boss == null:
			await frames(120)
			boss = _who()
		GameState.max_hearts = 40
		GameState.heal_full()
		h_last = GameState.hearts
		log_.clear()
		_chain.clear()
		t = 0.0
		way = w
		ember.blocked.connect(_on_block)
		Input.action_press("block")
		while t < LONG and Rematch.on() and Rematch.now.step == "fight" and boss != null and is_instance_valid(boss):
			await get_tree().physics_frame
		Input.action_release("block")
		ember.blocked.disconnect(_on_block)
		way = 0
		var hits := log_.filter(func(e: Array) -> bool: return e[1] == "hit")
		var blocks := log_.filter(func(e: Array) -> bool: return e[1] == "block")
		print("%s, %s: %.0f s, %d hits, %d blocks" % [id, "facing it" if w > 0 else "back turned", t, hits.size(), blocks.size()])
		for e: Array in log_:
			print("     %5.2f %-5s from %+.2f  after: %s" % [e[0], e[1], e[2], e[4]])
		check("%s: nothing is stopped from behind" % id, blocks.all(func(e: Array) -> bool: return float(e[2]) > 0.1))
		var close := 99.0
		for i in range(1, hits.size()):
			close = minf(close, float(hits[i][0]) - float(hits[i - 1][0]))
		check("%s: a second or more between two hits" % id, close >= 1.0, "%.2f s" % close)
		Rematch.give_up()
		n = 0
		while (Rematch.on() or main._busy or not main.area is AfterHall) and n < 1500:
			n += 1
			await get_tree().physics_frame
