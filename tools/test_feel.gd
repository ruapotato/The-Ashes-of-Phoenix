extends Node
## Hits, blocks, falls, thorns, fires, hair and the flock's temper.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_feel.tscn -- play

var fails := 0
var main: Node
var ember: EmberPlayer


func check(what: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + what + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func calm() -> void:
	GameState.clear_all_messages()
	GameState.heal_full()
	ember._invuln = 0.0
	ember._guard_t = 0.0
	ember._reel = 0.0
	ember._fire_wait = 0.0
	ember.frozen = false
	ember.velocity = Vector3.ZERO


## How often she is not drawn over the next n frames.
func blinks(n: int) -> int:
	var k := 0
	for i in n:
		await get_tree().physics_frame
		if not ember.model.visible:
			k += 1
	return k


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(40)
	ember = main.player
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true}
	await main.goto("village", true)
	await frames(20)
	calm()

	# ---- a blow that lands, and one that does not
	ember.global_position = main.area.ground(0, 6) + Vector3(0, 0.1, 0)
	ember.rotation.y = 0.0
	await frames(20)
	var p0: Vector3 = ember.global_position
	ember.hurt(1, p0 + Vector3(0, 0, 1))
	var n: int = await blinks(45)
	var back: float = p0.z - ember.global_position.z
	check("an open blow costs a heart, blinks and throws her back", GameState.hearts == 2 and n > 8 and back > 2.0, "blinked %d frames, %.2f m" % [n, back])
	await frames(60)
	calm()
	ember.global_position = p0
	ember.rotation.y = 0.0
	Input.action_press("block")
	await frames(15)
	check("(her shield is up)", ember.guarding)
	p0 = ember.global_position
	var rang := [0]
	ember.blocked.connect(func() -> void: rang[0] += 1)
	ember.hurt(1, p0 + Vector3(0, 0, 1))
	n = await blinks(30)
	var shove: float = p0.z - ember.global_position.z
	check("on the shield: no harm, no blinking, a small shove", GameState.whole() and n == 0 and rang[0] == 1 and shove > 0.03 and shove < back * 0.25, "%.2f m" % shove)
	Input.action_release("block")

	# ---- hearts in quarters
	calm()
	GameState.chip(1)
	check("a scratch is a quarter", GameState.hearts == 3 and GameState.chips == 1)
	GameState.chip(3)
	check("four of them are a heart", GameState.hearts == 2 and GameState.chips == 0)
	check("and it mends the same way", GameState.mend() and GameState.hearts == 3 and GameState.chips == 3 and GameState.mend() and GameState.mend() and GameState.mend() and GameState.whole() and not GameState.mend())

	# ---- thorns
	calm()
	var b := WorldBramble.new("test_thorn", 4.0, 3.0)
	main.area.add_child(b)
	b.global_position = main.area.ground(0, 2)
	ember.global_position = main.area.ground(0, 5.5) + Vector3(0, 0.1, 0)
	await frames(10)
	main.rig.yaw = 0.0
	Input.action_press("move_forward")
	var pricked := false
	for i in 90:
		await get_tree().physics_frame
		if GameState.chips == 1:
			pricked = true
			break
	Input.action_release("move_forward")
	var at_z: float = ember.global_position.z
	await frames(20)
	check("walking into thorns costs a quarter and pushes her off", pricked and GameState.hearts == 3 and GameState.chips == 1 and ember.global_position.z > at_z + 0.3, "%.2f m, hearts %d chips %d" % [ember.global_position.z - at_z, GameState.hearts, GameState.chips])
	b.queue_free()

	# ---- falling
	await frames(60)
	calm()
	ember.global_position = main.area.ground(0, 6) + Vector3(0, 0.1, 0)
	await frames(10)
	var ledge: Vector3 = Vector3(45.5, 0.5, 12.0)
	for spot: Vector3 in [Vector3(WorldChasm.centre(12.0), 0.5, 12.0), ledge]:
		calm()
		ember.global_position = spot
		for i in 400:
			await get_tree().physics_frame
			if GameState.hearts < 3:
				break
		n = await blinks(60)
		check("%s costs one heart, and she blinks on safe ground" % ("a ledge she cannot climb out from" if spot == ledge else "the gorge"), GameState.hearts == 2 and GameState.chips == 0 and n > 10 and ember.global_position.y > -4.0, "hearts %d, blinked %d, at %s" % [GameState.hearts, n, ember.global_position])

	# ---- hair
	await frames(60)
	calm()
	check("no sparks in her hair", ember.model.find_children("*", "CPUParticles3D", true, false).is_empty())
	var pace := func() -> float:
		var c0: float = ember.model._hair_clock
		await frames(60)
		return ember.model._hair_clock - c0
	ember.global_position = main.area.ground(0, 6) + Vector3(0, 0.1, 0)
	await frames(90)
	var cold: float = await pace.call()

	# ---- a fire to stand in
	WorldProps.campfire(main.area, 0.0, 6.0)
	ember._fires_of = null
	GameState.hearts = 1
	var t0: int = Time.get_ticks_usec()
	ember._find_fires(main.area)
	var ms: float = (Time.get_ticks_usec() - t0) / 1000.0
	print("      looking for fires: %.1f ms, %d of them in the village" % [ms, ember._fires.size()])
	await frames(100)
	check("she is in the fire", ember.in_fire)
	var hot: float = await pace.call()
	check("her hair is far calmer outside it", cold / hot < 0.45 and cold > 0.0 and float(ember.model._m_hair.get_shader_parameter("fire")) > 0.95, "%.2f against %.2f" % [cold, hot])
	var q0: int = GameState.hearts * 4 - GameState.chips
	await frames(192)
	var q: int = GameState.hearts * 4 - GameState.chips - q0
	check("it mends her slowly", q == 4, "%d quarters in 3.2 s" % q)
	ember.global_position = main.area.ground(0, 2) + Vector3(0, 0.1, 0)
	await frames(30)
	var q1: int = GameState.hearts * 4 - GameState.chips
	await frames(120)
	check("and stops when she steps out", GameState.hearts * 4 - GameState.chips == q1 and not ember.in_fire)

	# ---- the flock
	calm()
	var bird: TruePhoenix = null
	for nn in get_tree().get_nodes_in_group("phoenix"):
		if nn is TruePhoenix and not (nn as TruePhoenix).chick:
			bird = nn
			break
	for i in 3:
		bird.take_hit(ember, 1)
	GameState.clear_all_messages()
	ember.global_position = bird.global_position + Vector3(1, 0.3, 0)
	GameState.hearts = 1
	var died := false
	var fell0: int = EmberPlayer.falls
	for i in 900:
		await get_tree().physics_frame
		if EmberPlayer.falls > fell0:
			died = true
			break
	GameState.clear_all_messages()
	await frames(5)
	var angry := 0
	for nn in get_tree().get_nodes_in_group("phoenix"):
		if nn is TruePhoenix and (nn as TruePhoenix).is_angry():
			angry += 1
	await frames(600)
	check("the flock stops once she has gone down", died and angry == 0 and GameState.whole(), "went down %s, %d still angry, hearts %d" % [died, angry, GameState.hearts])
	var left := 0
	for nn in get_tree().get_nodes_in_group("phoenix"):
		if nn is TruePhoenix and (nn as TruePhoenix).avenger:
			left += 1
	check("and the ones out of the sky go home", left == 0, "%d left" % left)
	print("test_feel: %d failures" % fails)
	get_tree().quit(1 if fails > 0 else 0)
