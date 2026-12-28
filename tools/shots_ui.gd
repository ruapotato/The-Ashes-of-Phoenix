extends Node
## Every screen that lies over the game, at whatever size the window is, for looking at what falls off or overlaps.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 1280x800 --path . res://tools/shots_ui.tscn -- play [tag]
## Writes screens/ui_<tag>_<screen>.png (tag: the window's size if none is given).

var main: Node
var tag := ""


func snap(n: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/ui_%s_%s.png" % [tag, n])


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var sz: Vector2i = get_window().size
	tag = args[1] if args.size() > 1 else "%dx%d" % [sz.x, sz.y]
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 50:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.clear_all_messages()
	var hud: Hud = main.hud
	var menu: GameMenu = hud.menu
	# the play screen with everything on it at once
	for id: String in ["emberblade", "wingshield", "phoenix_plume", "wand", "ashform", "egg", "rekindle", "updraft", "breath", "flask", "mirror"]:
		GameState.items[id] = true
	GameState.flags["earwig"] = true
	GameState.flags["has_rod"] = true
	GameState.flags["fish"] = 3
	GameState.flags["has_parcel"] = true
	GameState.flags["chick_carried"] = true
	GameState.max_hearts = 20
	GameState.hearts = 14
	GameState.chips = 2
	GameState.shards = 3
	GameState.keys = 3
	GameState.boss_key = true
	GameState.sunstones = 999
	GameState.set_objective("It's dangerous out there. We might need a blade and a shield.")
	GameState.set_banner("The Kite Hill Run: 7 of 9 rings   0:41")
	GameState.toast("Errand done: A Fish from Mirrormere")
	GameState.set_prompt("Go down into the split")
	await snap("play")
	GameState.show_message(str(GameState.QUESTS["letters"]["what"]) + "\n\n" + str(GameState.QUESTS["redcloth"]["what"]))
	await snap("page_long")
	GameState.clear_all_messages()
	GameState.show_message("Hearthvale. Home.\n\nMove: {move}     Camera: {cam}\nJump: {jump}     Use / talk: {interact}     Talk to Flick: {hint}\nMap and errands: {map}     Music on / off: {mute_music}\n\n(Keyboard and mouse or a controller - the game follows whichever you touch.)")
	await snap("page_first")
	GameState.clear_all_messages()
	GameState.set_banner("")
	for q: String in GameState.QUESTS:
		GameState.flags["q_" + q] = 1
	for p: String in GameState.PLACES:
		GameState.flags["seen_" + p] = true
	hud.toggle_map()
	await snap("map")
	hud.toggle_map()
	hud.open_pause()
	await snap("pause")
	for page: String in ["options", "controls"]:
		menu._goto(page)
		await snap("pause_" + page)
	GameState.pad_active = true
	GameState.text_changed.emit()
	await snap("pause_controls_pad")
	GameState.pad_active = false
	menu._goto("root")
	hud.close_pause()
	hud.show_title(true)
	await snap("title")
	for page: String in ["chapters", "confirm_new", "options"]:
		menu._goto(page)
		await snap("title_" + page)
	hud.end_title()
	GameState.sunstones = 40
	ShopMenu.open_shop(main.area, {"title": "CUTHBERT ROWE", "greet": "Cuthbert Rowe: \"Rocks keep falling on the top road, because of the frost. A tin hat will keep you safe. It's sixty sunstones.\"", "wares": [
		{"id": "hat", "name": "Tin hat", "price": 60, "pic": ShopPics.tin_hat, "what": "It has one small dent. Falling rocks cannot hurt you when you wear it.",
			"sold": func() -> bool: return false, "gone": "The tin hat has been sold.",
			"poor": func() -> String: return "The TIN HAT costs 60 sunstones. It keeps falling rocks from hurting you. You have 40.",
			"buy": func() -> String: return "x"}]})
	for i in 40:
		await get_tree().process_frame
	await snap("shop")
	get_tree().quit()
