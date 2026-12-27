extends Node
## The eight medallions: found, held up, kept, shown on the map, and given quietly to old saves.
##   ./godot --headless --fixed-fps 60 --path . res://tools/test_medals.tscn -- play        (add `shots`, without --headless, for pictures)

## [dungeon, the flag that opens its last room, where she stands to take it, or null = in front of the altar]
const WHERE: Array = [["sanctum", "sanctum_cleared", Vector3(0, 0.5, -147.7)], ["shrine", "warden_down", Vector3(32.0, 0.5, -209.9)], ["forge", "forge_boss", null], ["heartwood", "heartwood_boss", null],
	["keep", "keep_boss", null], ["aerie", "aerie_boss", null], ["understair", "understair_boss", null]]

var main: Node
var ember: EmberPlayer
var fails := 0
var shots := false


func _ready() -> void:
	shots = OS.get_cmdline_user_args().has("shots")
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(40)
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true, "ashform": true, "egg": true, "rekindle": true, "updraft": true}
	ember = main.player
	for id in Medal.ORDER:
		check("%s has a name, words, metals and a picture" % id, Medal.NAMES.has(id) and Medal.SAYS.has(id) and Medal.METAL.has(id) and Medal.picture(id).size() > 3 and not Geometry2D.triangulate_polygon(Medal.outline(id)).is_empty())
	# an old save, from before
	GameState.flags = {"sanctum_cleared": true, "warden_down": true, "forge_boss": true}
	Medal.catch_up()
	check("an old save is given those of the dungeons that are finished, and no others", Medal.count() == 2 and Medal.has("sanctum") and Medal.has("shrine") and not Medal.has("forge"))
	GameState.flags["forge_done"] = true
	Medal.catch_up()
	check("...once only: from then on they have to be found", not Medal.has("forge"))
	GameState.flags = {}
	Medal.catch_up()
	check("a new game has none", Medal.count() == 0)
	for e: Array in WHERE:
		await _one(e[0], e[1], e[2])
	check("seven are hers", Medal.count() == 7)
	if shots:
		await _map()
		GameState.flags["medal_thehollow"] = true
		await _map()
	print("RESULT: %s" % ("ALL PASS" if fails == 0 else "%d FAILED" % fails))
	get_tree().quit(1 if fails > 0 else 0)


func check(what: String, good: bool, more: String = "") -> void:
	fails += 0 if good else 1
	print("%s  %s%s" % ["PASS" if good else "FAIL", what, "" if more == "" else "   [%s]" % more])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _one(id: String, flag: String, at: Variant) -> void:
	GameState.flags[flag] = true
	await main.goto(id, true)
	GameState.clear_all_messages()
	var d: Node3D = main.area
	var altar: Node3D = null
	for n in d.find_children("MedalAltar", "", true, false):
		altar = n as Node3D
	if at == null:
		if altar == null:
			check("%s: there is an altar" % id, false)
			return
		at = altar.global_position + altar.global_basis.z * 1.55 + Vector3(0, 0.1, 0)
	var room: Vector3 = altar.global_position if altar != null else (at as Vector3) + Vector3(0, 0, -1.6)
	for i in 70:
		GameState.clear_all_messages()
		ember.velocity = Vector3.ZERO
		if i < 30:
			ember.global_position = at
		var to: Vector3 = room - ember.global_position
		ember.rotation.y = atan2(to.x, to.z)
		main.rig.yaw = atan2(-to.x, -to.z)
		await get_tree().physics_frame
	check("%s: she can stand before it" % id, ember.is_on_floor() and ember.global_position.distance_to(at) < 0.7, "%s" % ember.global_position)
	if shots:
		await _shot("medal_%s_waits" % id, room, 3.6, 1.9)
	var s0: int = GameState.sunstones
	Input.action_press("interact")
	await _frames(3)
	Input.action_release("interact")
	await _frames(4)
	var heard: Array[String] = []
	var held := false
	for i in 40:
		var m: String = GameState.message_text
		if m == "":
			break
		heard.append(m)
		await _frames(50)
		var gem: MeshInstance3D = ember.model.anim.get("_prop_gem")
		if m.begins_with("MEDALLION"):
			held = gem.visible and gem.get_child_count() == 1 and (gem.get_child(0) as Node3D).global_basis.get_scale().x > 0.4 and gem.global_position.y > ember.global_position.y + 1.4
			if shots:
				await _shot("medal_%s_held" % id, ember.global_position, 3.1, 1.5, true)
		GameState.clear_message()
		await _frames(2)
	await _frames(8)
	check("%s: hers, and described, and Flick has a word to say" % id, Medal.has(id) and heard.any(func(m: String) -> bool: return m.begins_with(Medal.NAMES[id])) and str(heard.back()).begins_with("Flick"), "%d messages" % heard.size())
	check("%s: she holds it up while it is told of" % id, held)
	var gem2: MeshInstance3D = ember.model.anim.get("_prop_gem")
	check("%s: and her hand is as it was" % id, gem2.mesh != null and gem2.get_child_count() == 0 and GameState.sunstones == s0)
	await main.goto(id, true)
	GameState.clear_all_messages()
	var again := 0
	for n in main.area.find_children("*", "Interactable", true, false):
		if (n as Interactable).enabled and str((n as Interactable).prompt) == "Take the medallion":
			again += 1
	check("%s: it is not there a second time" % id, again == 0 and main.area.find_children("Medal", "", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty())


func _shot(name_: String, at: Vector3, far: float, high: float, front: bool = false) -> void:
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	var way: Vector3 = ember.global_basis.z
	var from: Vector3 = at + (way if front else -way).rotated(Vector3.UP, 0.45) * far + Vector3(0, high, 0)
	main.hud.visible = false
	cam.look_at_from_position(from, at + Vector3(0, 1.35, 0))
	cam.make_current()
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/%s.png" % name_)
	main.hud.visible = true
	cam.queue_free()
	(main.rig.find_children("*", "Camera3D", true, false)[0] as Camera3D).make_current()


func _map() -> void:
	main.hud.toggle_map()
	await _frames(60)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/medal_map_%d.png" % Medal.count())
	main.hud.toggle_map()
	await _frames(20)
