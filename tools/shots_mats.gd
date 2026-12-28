extends Node
## Is every surface what it says it is? Boards of the shared materials, each on a cube, a plank, a wall and a post with its
## name under it; the real rooms and places; and what they cost to draw. Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --path . res://tools/shots_mats.tscn -- play board [kit ...]
##   ./godot --fixed-fps 60 --disable-vsync --path . res://tools/shots_mats.tscn -- play rooms [name ...] [night]
##   ./godot --disable-vsync --path . res://tools/shots_mats.tscn -- play cost
## out=before puts a word in front of every picture's name: screens/<out>_<name>.png

const KITS: Dictionary = {
	"props": ["wood", "dark_wood", "pale_wood", "stone", "old_stone", "burnt", "plaster", "plaster_rose", "plaster_blue", "thatch", "hay", "tile_red", "tile_blue", "tile_green", "iron", "gold", "rope", "bramble", "nest"],
	"homes": ["wall_home", "wall_maren", "wall_pip", "wall_birds", "wall_smithy", "field_stone", "straw", "shingle", "board", "clay", "steel", "net", "b4472a"],
	"sunreach": ["hill", "quay", "trim", "step", "lime", "honey", "rose", "sky", "mint", "brick", "soot", "deck", "copper", "pot", "soil"],
	"shore": ["plank", "stilt", "tar", "net", "cork", "sail", "sail_red", "chain", "white"],
	"pyre": ["wall", "block", "flag", "slab", "slate", "slate_red", "slate_green", "timber", "grey_timber", "new_timber", "rust", "red_paint", "iron", "iron_dull", "brass", "bark", "dead", "soil"],
	"masonry": ["warm", "warm_dark", "warm_trim", "lake", "lake_trim", "crypt", "crypt_trim", "slate", "rock"],
	"gorge": ["trunk", "plank", "grey_plank", "prop", "red", "cream", "blue", "rust", "bronze"],
	"canyon": ["plaster", "carved", "blue", "red", "white", "bronze"],
	"keep": ["ash", "hedge", "bronze", "rust", "clean", "soot", "wall", "block", "oak", "char"],
	"ash": ["stone", "brick", "smooth", "plaster", "boards", "beam", "tiles", "packed", "iron", "clay", "red"],
}

## name: [area, eye, what it looks at]. Outdoors heights are over the ground under the eye. An area alone:
## what she sees as she comes in.
const PLACES: Dictionary = {
	"home": ["home", Vector3(0.4, 1.9, 3.6), Vector3(-0.8, 0.9, -2.5)],
	"home_floor": ["home", Vector3(2.0, 1.6, 2.4), Vector3(-0.6, 0.0, 0.2)],
	"home_wall": ["home", Vector3(-0.5, 1.6, 0.5), Vector3(4.2, 1.5, 1.8)],
	"smithy": ["smithy", Vector3(0.4, 1.9, 3.8), Vector3(0.0, 1.0, -2.0)],
	"maren": ["house_maren", Vector3(0.6, 1.9, 3.6), Vector3(-0.6, 0.8, -2.0)],
	"pip": ["house_pip", Vector3(-0.6, 1.9, 3.6), Vector3(1.0, 0.9, -2.4)],
	"tolle": ["house_tolle", Vector3(0.6, 1.9, 3.6), Vector3(-0.6, 1.0, -2.4)],
	"star": ["sr_star", Vector3(0.0, 2.0, 3.4), Vector3(0.0, 1.4, -3.0)],
	"inn": ["sr_inn", Vector3(2.4, 2.0, 3.0), Vector3(-1.5, 0.8, -2.5)],
	"foundry": ["sr_foundry", Vector3(2.4, 2.0, 3.6), Vector3(-1.5, 1.0, -2.5)],
	"dyer": ["sr_dyer", Vector3(2.0, 2.0, 3.0), Vector3(-1.5, 0.8, -2.5)],
	"hut_ember": ["village", Vector3(-6.4, 1.9, 15.2), Vector3(-12.0, 1.9, 10.8)],
	"hut_maren": ["village", Vector3(6.0, 1.9, 0.0), Vector3(13.0, 1.9, 4.6)],
	"hut_pip": ["village", Vector3(-11.0, 1.9, -2.8), Vector3(-18.0, 1.9, -4.8)],
	"hut_smithy": ["village", Vector3(9.0, 1.9, -9.0), Vector3(16.0, 1.9, -12.6)],
	"hut_birds": ["village", Vector3(-4.6, 1.9, 17.2), Vector3(-6.9, 1.9, 24.0)],
	"hut_tolle": ["village", Vector3(5.6, 1.9, 17.4), Vector3(8.8, 1.9, 23.0)],
	"plaza": ["village", Vector3(3.0, 3.0, 11.0), Vector3(-6.0, 1.4, -4.0)],
	"well": ["village", Vector3(0.6, 2.2, 8.0), Vector3(-3.2, 0.6, 4.7)],
	"bridge": ["village", Vector3(35.0, 2.4, 2.6), Vector3(42.0, 0.0, -0.6)],
	"gate": ["village", Vector3(1.0, 2.0, -56.0), Vector3(0.0, 2.2, -66.0)],
	"shrine_hill": ["village", Vector3(-15.5, 2.0, -10.5), Vector3(-24.0, 2.0, -18.0)],
	"city_gate": ["town", Vector3(-44.0, 2.2, 3.0), Vector3(-30.0, 2.4, -4.0)],
	"city_square": ["town", Vector3(0.0, 2.2, 16.0), Vector3(-4.0, 3.0, -8.0)],
	"city_fair": ["town", Vector3(26.0, 2.2, 14.0), Vector3(38.0, 2.2, 28.0)],
	"city_yard": ["town", Vector3(-20.0, 2.2, 30.0), Vector3(-34.0, 2.4, 44.0)],
	"shore_boards": ["shore", Vector3(-3.0, 6.2, -70.0), Vector3(-16.0, 4.6, -82.0)],
	"shore_jetty": ["shore", Vector3(0.0, 6.0, -98.0), Vector3(-6.0, 4.4, -80.0)],
	"cinder_square": ["pyre", Vector3(4.0, 2.2, 14.0), Vector3(-10.0, 2.4, -2.0)],
	"cinder_east": ["pyre", Vector3(20.0, 2.2, 8.0), Vector3(36.0, 2.2, -2.0)],
	"field_road": ["field", Vector3(-300.0, 2.6, 6.0), Vector3(-280.0, 1.6, 0.0)],
	"nestwood": ["nestwood", Vector3(0.0, 2.6, 10.0), Vector3(0.0, 2.4, -10.0)],
	"canyon_south": ["canyon", Vector3(6.0, 2.4, 112.0), Vector3(2.0, 14.0, 50.0)],
	"canyon_wall": ["canyon", Vector3(5.0, 2.4, 84.0), Vector3(-14.0, 14.0, 66.0)],
	"canyon_near": ["canyon", Vector3(-7.0, 2.0, 73.0), Vector3(-16.0, 4.0, 70.0)],
	"canyon_east": ["canyon", Vector3(-6.0, 2.4, 6.0), Vector3(24.0, 20.0, -8.0)],
	"canyon_head": ["canyon", Vector3(0.0, 3.0, -62.0), Vector3(2.0, 24.0, -112.0)],
	"canyon_high": ["canyon", Vector3(-26.0, 3.0, 44.0), Vector3(20.0, 6.0, 10.0)],
	"gorge_floor": ["gorge", Vector3(0.0, 2.4, 20.0), Vector3(4.0, 8.0, -20.0)],
	"gorge_side": ["gorge", Vector3(0.0, 2.4, -10.0), Vector3(20.0, 8.0, 0.0)],
	"shrine": ["shrine"], "sanctum": ["sanctum"], "forge": ["forge"], "heartwood": ["heartwood"], "keep": ["keep"], "aerie": ["aerie"], "understair": ["understair"], "thehollow": ["thehollow"],
	"grounds": ["grounds"], "ashlands": ["ashlands"], "glasshouse": ["glasshouse"], "seacave": ["seacave"], "mine": ["mine"], "shore": ["shore"], "canyon": ["canyon"], "northvale": ["hollow"],
	"steps": ["town", Vector3(-70.0, 2.4, -4.0), Vector3(-90.0, 4.0, -26.0)],
	"yards": ["town", Vector3(6.0, 2.4, -76.0), Vector3(-12.0, 3.0, -92.0)],
	"lamp_row": ["ashlands", Vector3(6.0, 2.6, -34.0), Vector3(24.0, 3.0, -40.0)],
	"keep_gate": ["grounds", Vector3(4.0, 2.6, 22.0), Vector3(0.0, 5.0, 4.0)],
	"keep_door": ["grounds", Vector3(5.0, 2.6, -40.0), Vector3(0.0, 4.0, -61.0)],
	"farm": ["field", Vector3(-160.0, 2.4, 60.0), Vector3(-140.0, 1.6, 50.0)],
	"nest_deck": ["nestwood", Vector3(-6.0, 9.0, -6.0), Vector3(4.0, 7.0, -16.0)],
	"haystack": ["village", Vector3(-11.5, 1.6, 0.5), Vector3(-15.0, 0.6, 2.0)],
	"barrow": ["barrow", Vector3(0.0, 2.2, -5.0), Vector3(0.0, 1.2, -16.0)],
}
const COSTLY: Array[String] = ["home", "smithy", "hut_smithy", "plaza", "city_square", "city_yard", "shore_boards", "cinder_square", "sanctum"]

var main: Node
var cam: Camera3D
var out := "mat"


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var words: Array[String] = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a != "play":
			words.append(a)
	var what: String = words.pop_front() if not words.is_empty() else "board"
	var night: bool = words.has("night")
	words.erase("night")
	cam = Camera3D.new()
	cam.fov = 58.0
	cam.far = 900.0
	if what == "board":
		add_child(cam)
		await _boards(words)
		get_tree().quit()
		return
	main = load("res://main.tscn").instantiate()
	add_child(main)
	add_child(cam)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.set_time(22.0 if night else 10.0)
	var was := ""
	for id: String in PLACES:
		if not (words.has(id) or (words.is_empty() and (what != "cost" or COSTLY.has(id)))):
			continue
		var e: Array = PLACES[id]
		if e[0] != was:
			await main.goto(e[0], true)
			was = e[0]
		if e.size() > 1:
			await _look(e[1], e[2])
		else:
			var at: Array = main.area.spawn_for("") if main.area.has_method("spawn_for") else [main.player.global_position, main.player.rotation.y]
			var way := Vector3(sin(at[1]), 0, cos(at[1]))
			await _look((at[0] as Vector3) - way * 1.5 + Vector3(0, 2.3, 0), (at[0] as Vector3) + way * 8.0 + Vector3(0, 1.4, 0), false)
		if what == "cost":
			await _cost(id)
		else:
			await _snap(id + ("_night" if night else ""))
	get_tree().quit()


func _look(from: Vector3, to: Vector3, over_ground: bool = true) -> void:
	main.hud.visible = false
	main.player.visible = false
	main.player.frozen = true
	var up := 0.0
	if over_ground and main.area.has_method("height_at"):
		up = float(main.area.call("height_at", from.x, from.z))
	var lift := Vector3(0, up, 0)
	cam.look_at_from_position(from + lift, to + lift)
	cam.make_current()
	for i in 30:
		main.player.global_position = from + lift
		main.player.velocity = Vector3.ZERO
		GameState.clear_all_messages()
		await get_tree().physics_frame


func _snap(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/%s_%s.png" % [out, name_])
	print("saved ", out, "_", name_)


## What the card spends on one picture of the place, in milliseconds: the middle one of many, so that others at work on the same
## card do not count for much.
func _cost(id: String) -> void:
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var ms: Array[float] = []
	for i in 400:
		await get_tree().process_frame
		if i > 40:
			ms.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	ms.sort()
	print("COST %-14s gpu %.2f ms (best tenth %.2f), draws %d" % [id, ms[ms.size() / 2], ms[ms.size() / 10], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


# ---------------------------------------------------------------- the boards

func _mat(kit: String, id: String) -> Material:
	match kit:
		"homes":
			return VillageHomes.mat(id)
		"sunreach":
			return SunreachBuild.mat(id)
		"shore":
			return ShoreKit.mat(id)
		"pyre":
			return PyreKit.mat(id)
		"masonry":
			return Masonry.mat(id)
		"gorge":
			return GorgeKit.mat(id)
		"canyon":
			return CanyonKit.mat(id)
		"keep":
			return KeepKit.mat(id)
		"ash":
			return AshKit.mat(id)
	return WorldProps.mat(id)


func _boards(kits: Array[String]) -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.72, 0.80)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.72, 0.76, 0.86)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, 0.55, 0)
	sun.light_energy = 1.15
	add_child(sun)
	for kit: String in KITS:
		if not kits.is_empty() and not kits.has(kit):
			continue
		var ids: Array = KITS[kit]
		for page in range(0, ids.size(), 6):
			var hold := Node3D.new()
			add_child(hold)
			for k in range(page, mini(page + 6, ids.size())):
				var at := Vector3(((k - page) % 3 - 1) * 3.7, -float((k - page) / 3) * 3.0, 0)
				_sample(hold, at, _mat(kit, ids[k]), "%s: %s" % [kit, ids[k]])
			cam.look_at_from_position(Vector3(0, 0.1, 5.6), Vector3(0, -0.6, 0))
			cam.make_current()
			for i in 12:
				await get_tree().process_frame
			await _snap("board_%s_%d" % [kit, page / 6])
			hold.queue_free()
			await get_tree().process_frame


func _sample(hold: Node3D, at: Vector3, m: Material, label: String) -> void:
	WorldProps.box(hold, Vector3(3.3, 1.9, 0.2), at + Vector3(0, 0.95, -0.6), m, Vector3.ZERO, false, 0.0)          # a wall
	WorldProps.box(hold, Vector3(0.75, 0.75, 0.75), at + Vector3(-0.95, 0.40, 0.35), m, Vector3(0, 0.5, 0), false)          # a cube
	WorldProps.box(hold, Vector3(1.7, 0.10, 0.30), at + Vector3(0.75, 0.30, 0.55), m, Vector3(0.5, 0.12, 0), false)          # a plank
	WorldProps.part(hold, MeshKit.column([[0.0, 0.17, 0.17], [1.2, 0.15, 0.15]], 12), m, at + Vector3(0.05, 0.02, 0.0))          # a post
	WorldProps.part(hold, WorldProps.ball(), m, at + Vector3(1.05, 0.95, 0.0), Vector3.ONE * 0.36)
	var l := Label3D.new()
	l.text = label
	l.font_size = 40
	l.pixel_size = 0.005
	l.position = at + Vector3(0, -0.22, 0.6)
	hold.add_child(l)
