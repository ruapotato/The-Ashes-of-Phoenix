extends Node
## The way into every dungeon: the doors are seen to open and she walks in between them before the place changes;
## she cannot be moved or hurt meanwhile, and whatever happens she is handed back.
## Usage: ./godot --headless --fixed-fps 60 --path . res://tools/test_entrances.tscn -- play [sanctum ...] [shots]
## With `shots` (and a window) it renders screens/enter_<dungeon>_<n>.png.

const FLAGS: Array[String] = ["sanctum_boss", "warden_down", "pyre_open", "forge_boss", "forge_done", "heartwood_boss", "heartwood_done", "nw_door_open", "kg_door", "keep_boss", "keep_done", "aerie_boss", "aerie_done", "cn_mouth", "cn_met", "cn_reed", "cn_crown", "cn_door", "understair_open", "hollow_met"]
# dungeon, the area its door is in, what the door says ("" = walk in at a spot), whether it has leaves
const DOORS: Array = [["sanctum", "hollow", "Enter the Sanctum", true], ["shrine", "field", "Descend into the Mirrormere Shrine", true], ["forge", "pyre", "Go into the Pyre Forge", true],
	["heartwood", "nestwood", "Go into the Mother Tree", true], ["keep", "grounds", "", false], ["aerie", "canyon", "", false], ["understair", "town", "Go down the Under-Stair", false], ["thehollow", "village", "Go down into the split", false]]

var main: Node
var ember: EmberPlayer
var fails := 0
var shots := false


func _ready() -> void:
	await _run()
	print("RESULT: %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(what: String, good: bool, note: String = "") -> void:
	if not good:
		fails += 1
	print("%s  %s%s" % ["PASS" if good else "FAIL", what, ("   [" + note + "]") if note != "" else ""])


func door(text: String) -> Interactable:
	for n in get_tree().get_nodes_in_group("interactable"):
		if n is Interactable and (n as Interactable).prompt == text and main.area.is_ancestor_of(n):
			return n
	return null


func snap(id: String, n: int) -> void:
	if not shots:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/enter_%s_%02d.png" % [id, n])


func _run() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	ember = main.player
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	shots = OS.get_cmdline_user_args().has("shots")
	var only: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return DOORS.any(func(d: Array) -> bool: return d[0] == a))
	for d: Array in DOORS:
		if only.is_empty() or only.has(d[0]):
			await _door(d)
	if only.is_empty() or only.has("sanctum"):
		await _awkward()


func _arrange(id: String) -> void:
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true}
	for f in FLAGS:
		GameState.flags[f] = true
	GameState.flags.erase("understair_done")
	if id == "thehollow":
		GameState.flags["understair_done"] = true
	for i in NestwoodVillage.LAMPS.size():
		GameState.flags["nw_lamp_%d" % i] = true


func _door(d: Array) -> void:
	var id: String = d[0]
	_arrange(id)
	await main.goto(d[1], true)
	await _frames(20)
	GameState.clear_all_messages()
	if d[2] != "":
		var it: Interactable = door(d[2])
		if it == null:
			check("%s: its door is there" % id, false)
			return
		var out: Vector3 = _outward(id, it)
		ember.global_position = it.global_position + out * 1.6 + Vector3(0.5, 0, 0) - Vector3(0, 0.8, 0)
		await _frames(15)
		main.rig.yaw = atan2(out.x, out.z) + 0.5
		await _frames(25)
		GameState.clear_all_messages()
		it.action.call()
	else:
		var spot: Vector3 = Vector3.INF
		if id == "aerie":
			(main.area as Canyon).door_open()
			for e: Array in main.area._ways:
				if e[2] == "aerie":
					spot = e[0]
		else:
			if not main.area._ways.any(func(e: Array) -> bool: return e[2] == "keep"):
				(main.area as KeepGrounds).hall_open()
			for e: Array in main.area._ways:
				if e[2] == "keep":
					spot = e[0]
		ember.global_position = spot + Vector3(0, 0.4, 5.0)
		main.rig.yaw = 0.3
		await _frames(30)
		Input.action_press("move_forward")
		for i in 200:
			GameState.clear_all_messages()
			main.rig.yaw = 0.0
			await get_tree().physics_frame
			if not get_tree().get_nodes_in_group("threshold").is_empty():
				break
		Input.action_release("move_forward")
	await _frames(2)
	var th: Threshold = get_tree().get_first_node_in_group("threshold")
	check("%s: going in begins with the doors, not with the fade" % id, th != null and main.area_name == d[1] and main.hud.fade == 0.0)
	if th == null:
		return
	var from: Vector3 = ember.global_position
	var turned := 0.0
	var walked := 0.0
	var hearts: int = GameState.hearts
	var black_at := -1
	var frames := 0
	var early := false
	Input.action_press("move_back")            # held all the while: it must make no difference
	Input.action_press("jump")
	while main.area_name == d[1] and frames < 400:
		await get_tree().physics_frame
		frames += 1
		ember.hurt(1, ember.global_position + Vector3(1, 0, 0))
		if is_instance_valid(th):
			for i in th._from.size():
				turned = maxf(turned, absf(th._o["leaves"][i][0].rotation.y - th._from[i]))
			walked = maxf(walked, (ember.global_position - from).dot(th._way))
			if main.hud.fade > 0.0 and black_at < 0:
				black_at = frames
				early = th._o.get("leaves", []).size() > 0 and turned < 0.8
		if frames in [2, 38, 62, 90, 110]:
			await snap(id, frames)
	Input.action_release("move_back")
	Input.action_release("jump")
	check("%s: she walks in, the way it goes" % id, walked > 0.8, "%.1f m" % walked)
	if d[3]:
		check("%s: the doors have swung wide before the picture begins to go" % id, turned > 0.9 and not early, "%.2f rad" % turned)
	check("%s: %.2f s to the fade; then the dungeon" % [id, black_at / 60.0], main.area_name == id and black_at > 55 and black_at < 125, main.area_name)
	for i in 120:
		await get_tree().physics_frame
		GameState.clear_all_messages()
		if not main._busy:
			break
	check("%s: unhurt, and hers again on the other side" % id, GameState.hearts == hearts and not ember.frozen and ember.is_physics_processing() and get_tree().get_nodes_in_group("threshold").is_empty())


func _outward(id: String, it: Interactable) -> Vector3:
	match id:
		"heartwood":
			return main.area._tree.global_basis.z
		"understair", "thehollow":
			return (it.get_parent() as Node3D).global_basis.z
	return Vector3(0, 0, 1)


## A message up, a second press, a way that is refused, and in the saddle.
func _awkward() -> void:
	_arrange("sanctum")
	await main.goto("hollow", true)
	await _frames(20)
	GameState.clear_all_messages()
	var it: Interactable = door("Enter the Sanctum")
	ember.global_position = it.global_position + Vector3(0, -0.8, 1.6)
	await _frames(20)
	GameState.show_message("Something to read.")
	it.action.call()
	it.action.call()
	await _frames(150)
	check("with a message up it waits, once", main.area_name == "hollow" and not ember.frozen and get_tree().get_nodes_in_group("threshold").size() == 1)
	GameState.clear_all_messages()
	await _frames(150)
	check("...and goes when it has been read", main.area_name == "sanctum")
	for i in 90:
		await get_tree().physics_frame
	await main.goto("hollow", true)
	await _frames(20)
	GameState.clear_all_messages()
	it = door("Enter the Sanctum")
	ember.global_position = it.global_position + Vector3(0, -0.8, 1.6)
	await _frames(20)
	Threshold.enter(main.area, "sanctum", {"at": ember.global_position - Vector3(0, 0, 1.5), "way": Vector3.FORWARD})
	await _frames(10)
	main._busy = true                          # goto will not hear of it
	await _frames(90)
	main._busy = false
	await _frames(30)
	check("refused at the last moment, she is handed back where she stands", main.area_name == "hollow" and not ember.frozen and ember.is_physics_processing() and get_tree().get_nodes_in_group("threshold").is_empty())
	var steed := Node3D.new()
	main.area.add_child(steed)
	ember.set_mount(steed)
	door("Enter the Sanctum").action.call()
	await _frames(170)
	for i in 60:
		await get_tree().physics_frame
	check("riding: the doors open and the place changes all the same", main.area_name == "sanctum" and not ember.frozen and not main._busy)
