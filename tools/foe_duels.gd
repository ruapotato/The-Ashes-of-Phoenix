extends Node
## Each of the ordinary foes the dungeons' rooms hold (DungeonFoes) against what the bots do about it (tools/foe_play.gd),
## three rounds each on a bare floor: seconds to win, and hearts lost. Every round must be won.
##   ./godot --headless --fixed-fps 60 --path . res://tools/foe_duels.tscn -- play [kind ...]
const FoePlay := preload("res://tools/foe_play.gd")
var main: Node
var ember: EmberPlayer
var _held: Dictionary = {}
var _flare := 0
var _lost_rounds := 0

func hold(a: String, on: bool) -> void:
	if on != bool(_held.get(a, false)):
		if on: Input.action_press(a)
		else: Input.action_release(a)
	_held[a] = on

func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 30: await get_tree().physics_frame
	ember = main.player
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true}
	GameState.time_scale = 0.0
	GameState.set_time(12.0)
	await main.goto("village", true)
	for i in 20: await get_tree().physics_frame
	var y := 500.0
	var floor_ := StaticBody3D.new()
	WorldProps.collider(floor_, Vector3(60, 1, 60), Vector3.ZERO)
	main.area.add_child(floor_)
	floor_.global_position = Vector3(0, y - 0.5, 0)
	var kinds: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return DungeonFoes.knows(a))
	if kinds.is_empty():
		kinds = ["jar", "lodger", "doorman", "hark", "huffer", "twigs", "sinker", "dropnest", "gloam"]
	for k: String in kinds:
		for round_ in 3:
			GameState.max_hearts = 20
			GameState.heal_full()
			var list: Array = DungeonFoes.make(k, main.area, Vector3(0, y, 0))
			ember.global_position = Vector3(0, y + 0.1, 7.0)
			ember.velocity = Vector3.ZERO
			var h0: int = GameState.hearts
			var n := 0
			var lost := 0
			var h := h0
			while n < 60 * 60:
				n += 1
				GameState.clear_all_messages()
				var t: Node3D = null
				var bd := 99.0
				for e: Variant in list:
					if FoeKit.on_its_feet(e) and (e as Node3D).global_position.distance_to(ember.global_position) < bd:
						bd = (e as Node3D).global_position.distance_to(ember.global_position)
						t = e
				if t == null:
					break
				if t is FoeTwigling:
					t = FoePlay.holder(t as FoeTwigling)
				var m: Dictionary = FoePlay.step(t, ember)
				var aim: Vector3 = m["aim"]
				if aim.length() > 0.01:
					main.rig.yaw = atan2(-aim.x, -aim.z)
					main.rig.rotation.y = main.rig.yaw
				var blk: bool = m["block"] and absf(angle_difference(ember.rotation.y, main.rig.yaw + PI)) < (1.0 if ember.guarding else 0.5)
				hold("move_forward", m["fwd"])
				hold("block", blk)
				hold("attack", m["atk"] and not blk and not bool(_held.get("attack", false)))
				hold("jump", m["jump"] and ember.is_on_floor())
				hold("ash", m["ash"] and not bool(_held.get("ash", false)))
				if int(m["flare"]) > 0 and _flare == 0:
					_flare = int(m["flare"])
				hold("flare", _flare > 0)
				_flare = maxi(0, _flare - 1)
				await get_tree().physics_frame
				if GameState.hearts < h:
					lost += h - GameState.hearts
					print("   hurt by %s in %s, guarding %s, block asked %s, off %.2f, dist %.2f" % [t.get_script().get_global_name(), t.get("state"), ember.guarding, m["block"], FoePlay.off(ember, FoePlay.flat(t.global_position - ember.global_position)), FoePlay.flat(t.global_position - ember.global_position).length()])
				h = GameState.hearts
			for a: String in _held.keys():
				hold(a, false)
			var left := 0
			for e: Variant in list:
				if FoeKit.on_its_feet(e):
					left += 1
					(e as Node).queue_free()
			print("DUEL %-9s round %d: %s in %5.1f s, lost %d" % [k, round_, "WON " if left == 0 else "LOST", n / 60.0, lost])
			if left > 0:
				_lost_rounds += 1
			for i in 60: await get_tree().physics_frame
	print("\nALL PASS" if _lost_rounds == 0 else "\n%d ROUNDS LOST" % _lost_rounds)
	get_tree().quit(mini(_lost_rounds, 1))
