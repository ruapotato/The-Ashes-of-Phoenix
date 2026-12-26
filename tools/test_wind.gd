extends Node
## Wind and wings, with real inputs: columns, streams, wingbeats, and the egg on the wind.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_wind.tscn -- play

var fails := 0
var main: Node
var ember: EmberPlayer
var rig: FollowCamera


class Tank extends Node3D:
	var mood := "day"


func check(name_: String, ok: bool, note: String = "") -> void:
	print(("PASS  " if ok else "FAIL  ") + name_ + ("   [" + note + "]" if note != "" else ""))
	if not ok:
		fails += 1


func _frames(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func _drop(p: Vector3) -> void:
	Input.action_release("jump")
	ember.global_position = p
	ember.velocity = Vector3.ZERO
	ember.beats = EmberPlayer.BEATS
	ember._wings_t = 9.0              # (a new flight, not the tail of the last one)
	await _frames(12)
	Input.action_press("jump")
	await _frames(6)


## Lets go of jump and taps it again, as a player does. Returns how much height it gained.
func _beat() -> float:
	Input.action_release("jump")
	await _frames(3)
	var y0: float = ember.global_position.y
	Input.action_press("jump")
	var top: float = y0
	for i in 45:
		await get_tree().physics_frame
		if OS.get_cmdline_user_args().has("dbg") and i % 6 == 0:
			print("   ", i, " y ", snappedf(ember.global_position.y, 0.01), " v ", ember.velocity, " wings ", snappedf(ember._wings_t, 0.01), " beats ", ember.beats, " frozen ", ember.frozen)
		top = maxf(top, ember.global_position.y)
	return top - y0


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(40)
	ember = main.player
	rig = main.rig
	GameState.clear_all_messages()
	GameState.time_scale = 0.0
	var tank := Tank.new()
	var keep: Node3D = main.area
	main.remove_child(keep)
	main.area = tank
	main.add_child(tank)
	var b := StaticBody3D.new()
	WorldProps.collider(b, Vector3(200, 1, 200), Vector3(0, -0.5, 0))
	tank.add_child(b)
	GameState.items = {"phoenix_plume": true, "egg": true}
	await _frames(5)
	GameState.clear_all_messages()

	await _drop(Vector3(0, 30, 0))
	check("wings open", ember.gliding and absf(ember.velocity.y + EmberPlayer.GLIDE_FALL) < 0.1)
	var gain: float = await _beat()
	check("without the gift a second tap is nothing", gain < 0.2, "%.2f m" % gain)
	GameState.items["updraft"] = true
	await _frames(3)
	GameState.clear_all_messages()
	await _drop(Vector3(0, 30, 0))
	gain = await _beat()
	check("a wingbeat climbs", gain > 2.2 and gain < 3.4, "%.2f m" % gain)
	await _frames(30)
	var second: float = await _beat()
	await _frames(30)
	var third: float = await _beat()
	await _frames(30)
	check("three to a flight", second > 2.2 and third > 2.2 and ember.beats == 0)
	gain = await _beat()
	check("and no fourth", gain < 0.2, "%.2f m" % gain)
	Input.action_release("jump")
	ember.global_position = Vector3(0, 0.2, 0)
	ember.velocity = Vector3.ZERO
	await _frames(20)
	check("the ground gives them back", ember.is_on_floor() and ember.beats == EmberPlayer.BEATS)
	Input.action_press("jump")
	await _frames(4)
	Input.action_release("jump")
	await _frames(4)
	Input.action_press("jump")
	await _frames(3)
	Input.action_release("jump")
	check("a double tap from the ground is still one jump", ember.beats == EmberPlayer.BEATS, "%d" % ember.beats)
	await _frames(60)

	var col := Wind.new(Vector3(6, 20, 6), Vector3(0, 7, 0))
	col.position = Vector3(40, 10, 0)
	tank.add_child(col)
	await _frames(3)
	await _drop(Vector3(40, 6, 0))
	ember.beats = 0
	await _frames(90)
	check("a column lifts her", ember.global_position.y > 12.0, "y %.1f" % ember.global_position.y)
	check("and gives her beats back", ember.beats == EmberPlayer.BEATS)
	await _frames(120)
	check("she rides at the top of it, not off into the sky", ember.global_position.y > 17.0 and ember.global_position.y < 24.0, "y %.1f" % ember.global_position.y)
	Input.action_release("jump")
	await _frames(150)
	check("wings shut, it does not hold her", ember.is_on_floor())
	col.on = false
	await _frames(60)
	await _drop(Vector3(40, 8, 0))
	await _frames(60)
	check("a wind that has died does nothing", ember.velocity.y < 0.0 and not col.blowing())

	var stream := Wind.new(Vector3(30, 8, 8), Vector3(9, 0, 0))
	stream.position = Vector3(0, 10, 40)
	tank.add_child(stream)
	await _drop(Vector3(-10, 13, 40))
	if OS.get_cmdline_user_args().has("dbg"):
		for i in 12:
			await _frames(4)
			print("   stream ", ember.global_position, " v ", ember.velocity, " glide ", ember.gliding, " air ", Wind.at(get_tree(), ember.global_position + Vector3(0, 0.9, 0)))
	await _frames(70)
	check("a stream carries her along", ember.global_position.x > -3.0, "x %.1f" % ember.global_position.x)
	Input.action_release("jump")
	stream.pulse = Vector2(1.5, 1.5)
	var seen_on := false
	var seen_off := false
	for i in 260:
		await get_tree().physics_frame
		seen_on = seen_on or stream.strength > 0.95
		seen_off = seen_off or stream.strength < 0.05
	check("a gusting wind comes and goes", seen_on and seen_off)

	col.on = true
	await _frames(60)
	ember.global_position = Vector3(39.3, 0.2, 0)
	ember.velocity = Vector3.ZERO
	ember.rotation.y = PI * 0.5
	await _frames(20)
	ember.use_egg()
	await _frames(150)
	var egg: PhoenixEgg = PhoenixEgg.out(get_tree())
	check("a rising wind bears the egg up", egg != null and egg.global_position.y > 6.0, "y %.1f" % (egg.global_position.y if egg != null else -1.0))
	ember.global_position = Vector3(0, 0.2, -30)
	await _frames(10)
	ember.use_egg()
	await _frames(32)
	check("and she hatches in the air", ember.global_position.y > 5.0 or ember.velocity.y < -1.0, "y %.1f" % ember.global_position.y)

	var push := Wind.new(Vector3(20, 4, 6), Vector3(6, 0, 0))
	push.position = Vector3(0, 2, -60)
	push.shoves = 4.0
	tank.add_child(push)
	ember.global_position = Vector3(-6, 0.1, -60)
	ember.velocity = Vector3.ZERO
	await _frames(60)
	check("a wind that shoves, shoves", ember.global_position.x > -4.0, "x %.1f" % ember.global_position.x)
	keep.free()
	print("\nALL PASS" if fails == 0 else "\n%d FAILED" % fails)
	get_tree().quit(mini(fails, 1))
