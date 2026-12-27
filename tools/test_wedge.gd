extends Node
## Caught in mid-air between steep walls she is put back on good ground; and standing about, gliding or
## hanging is never taken for being caught.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_wedge.tscn -- play

var fails := 0


func check(what: String, ok: bool, note: String = "") -> void:
	fails += 0 if ok else 1
	print(("PASS  " if ok else "FAIL  ") + what + ("" if note == "" else "   [%s]" % note))


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	var e: EmberPlayer = main.player
	GameState.items = {"emberblade": true, "wingshield": true}
	GameState.clear_all_messages()
	await frames(60)
	# where a random player was really caught: a cleft in the gorge's wall under the village
	e.global_position = Vector3(54.21588, -9.10, -15.4056)
	e.velocity = Vector3(-1.9, -4.0, 5.9)
	var still := 0
	var last: Vector3 = e.global_position
	var fastest := 0.0
	for i in 170:
		await frames(1)
		still = still + 1 if e.global_position.distance_to(last) < 0.005 else 0
		last = e.global_position
		if still > 20:
			fastest = maxf(fastest, -e.velocity.y)
		if still > 40:
			break
	check("the cleft holds her in mid-air", still > 40 and not e.is_on_floor(), "%s" % e.global_position)
	check("...where her speed no longer runs away", fastest < 2.0, "%.1f" % fastest)
	var out := false
	for i in 180:
		await frames(1)
		if e.global_position.y > -1.0:
			out = true
			break
	check("...or is put back on good ground", out and GameState.hearts > 0, "%s, hearts %d" % [e.global_position, GameState.hearts])
	await frames(90)
	check("...where she stands", e.is_on_floor(), str(e.global_position))
	var stand: Vector3 = e.global_position
	await frames(360)
	check("standing still is not being caught", e.global_position.distance_to(stand) < 0.05)
	print("RESULT: %s" % ("ALL PASS" if fails == 0 else "%d failed" % fails))
	get_tree().quit(0 if fails == 0 else 1)
