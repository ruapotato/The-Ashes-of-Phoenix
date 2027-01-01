extends Node
## Pictures for the fights pass (playtest 11): a blow off the shield, a room that has its foes in it before she walks in,
## and a riddle answered far from what it opens. Needs a window. Each picture is a strip of moments side by side.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 960x540 --path . res://tools/shots_pt11.tscn -- play bounce|room|reveal|boss [tag]
## The pictures are screens/pt11_fights_<what>_<tag>.png (tag: "after" unless given).

var main: Node
var ember: EmberPlayer
var cam: Camera3D
var tag := "after"
var _panels: Array[Image] = []


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func grab() -> void:
	await RenderingServer.frame_post_draw
	var im: Image = get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	_panels.append(im)


func save(what: String, cols: int = 3) -> void:
	var w: int = _panels[0].get_width()
	var h: int = _panels[0].get_height()
	var rows: int = ceili(_panels.size() / float(cols))
	var out := Image.create(w * cols, h * rows, false, Image.FORMAT_RGB8)
	for i in _panels.size():
		out.blit_rect(_panels[i], Rect2i(0, 0, w, h), Vector2i(w * (i % cols), h * (i / cols)))
	out.save_png("res://screens/pt11_fights_%s_%s.png" % [what, tag])
	print("saved screens/pt11_fights_%s_%s.png (%d moments)" % [what, tag, _panels.size()])
	_panels.clear()


func look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)
	cam.make_current()


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for a: String in args:
		if a in ["before", "after"]:
			tag = a
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(30)
	ember = main.player
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	GameState.items = {"emberblade": true, "wingshield": true, "phoenix_plume": true, "wand": true}
	GameState.max_hearts = 20
	GameState.heal_full()
	cam = Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	if args.has("bounce"):
		await bounce()
	if args.has("room"):
		await room()
	if args.has("reveal"):
		await reveal()
	if args.has("boss"):
		await boss()
	get_tree().quit()


func clear_msgs() -> void:
	GameState.clear_all_messages()


## A cinderling hops at her and meets the shield; then a thornback rushes her and does the same. Side view.
func bounce() -> void:
	await main.goto("village", true)
	await frames(20)
	var y := 500.0
	var floor_ := StaticBody3D.new()
	WorldProps.collider(floor_, Vector3(40, 1, 40), Vector3.ZERO)
	var m := BoxMesh.new()
	m.size = Vector3(40, 1, 40)
	WorldProps.part(floor_, m, Mats.toon(Color(0.42, 0.46, 0.30), {"outline": 0.0, "grain": 0.35, "grain_scale": 1.6}))
	main.area.add_child(floor_)
	floor_.global_position = Vector3(0, y - 0.5, 0)
	for kind: String in ["cinder", "thornback"]:
		var f: CharacterBody3D = Cinderling.new() if kind == "cinder" else WorldThornback.new()
		main.area.add_child(f)
		f.global_position = Vector3(0, y, 0)
		ember.global_position = Vector3(0, y + 0.1, 2.6)
		ember.velocity = Vector3.ZERO
		ember.rotation.y = PI
		main.rig.yaw = 0.0
		Input.action_press("block")
		look(Vector3(5.2, y + 1.5, 1.3), Vector3(0, y + 0.6, 1.3))
		var blocked := [false]
		var on := func() -> void: blocked[0] = true
		ember.blocked.connect(on)
		for i in 600:
			clear_msgs()
			ember.rotation.y = atan2(f.global_position.x - ember.global_position.x, f.global_position.z - ember.global_position.z)
			if blocked[0]:
				break
			await get_tree().physics_frame
		ember.blocked.disconnect(on)
		await grab()
		for k in 2:
			await frames(7)
			await grab()
		Input.action_release("block")
		f.queue_free()
		await frames(40)
	save("bounce")


## The Forge's first court, seen from its near edge while she is still outside: its company should be there already.
func room() -> void:
	await main.goto("forge", true)
	await frames(30)
	ember.global_position = Vector3(0, 0.3, -21.0)
	ember.velocity = Vector3.ZERO
	for i in 90:
		clear_msgs()
		ember.global_position = Vector3(0, 0.3, -21.0)
		await get_tree().physics_frame
	look(Vector3(0, 3.2, -24.6), Vector3(0, 0.4, -36.0))
	await frames(4)
	await grab()
	look(Vector3(-9.0, 3.2, -25.0), Vector3(2.0, 0.4, -38.0))
	await frames(4)
	await grab()
	save("room", 2)


## The four fires of the Sanctum's hall, the last one lit with her back to the door they open.
func reveal() -> void:
	await main.goto("sanctum", true)
	await frames(30)
	var s: Node = main.area
	ember.global_position = Vector3(2.0, 0.3, -24.0)
	ember.rotation.y = PI * 0.5            # facing east: the west door is behind her
	main.rig.yaw = ember.rotation.y + PI
	main.rig.settle()
	for i in 60:
		clear_msgs()
		await get_tree().physics_frame
	s.set("_progress", 3)
	s.call("_kindle", "flame")
	for k in 8:
		await grab()
		# (the old way put a message up: read for a moment, then let it go, as a player would)
		var t := 0
		while t < 28:
			await get_tree().process_frame
			t += 1
			if GameState.message_text != "" and k >= 1:
				clear_msgs()
	save("reveal", 4)


## Old Patches, hanging among the sails of the drying loft before she has gone in (seen from inside the loft while she
## stands in the sail room next door).
func boss() -> void:
	await main.goto("aerie", true)
	await frames(30)
	var a: Node = main.area
	var at: Vector3 = (a.call("R", "sails") as HeartwoodKit.Room).c
	for i in 90:
		clear_msgs()
		ember.global_position = at + Vector3(0, 0.3, 0)
		ember.velocity = Vector3.ZERO
		await get_tree().physics_frame
	var dry: Vector3 = AerieLofts.DRY
	look(dry + Vector3(-6.0, 3.0, 4.0), dry + Vector3(0, 2.0, -7.0))
	await frames(4)
	await grab()
	look(dry + Vector3(5.0, 2.0, 2.0), dry + Vector3(0, 2.5, -7.0))
	await frames(4)
	await grab()
	var p: Node = a.get("patches")
	print("patches: ", p, " held ", p.get_meta("held", false) if p != null else false, "  she is in ", a.get("here"))
	save("boss", 2)
