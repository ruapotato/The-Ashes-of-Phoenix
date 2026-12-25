extends Node
## Renders review images into res://screens/.
## Usage: ./godot --path . res://tools/shots.tscn -- <ember|bird|sunstone|world>

const OUT := "res://screens/"

var _vp: SubViewport
var _cam: Camera3D
var _stage: Node3D


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # keeps captures fast when the window is hidden
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "ember"
	match mode:
		"ember":
			await _ember()
		"emberback":
			await _ember_back()
		"emberzoom":
			await _ember_zoom()
		"emberanim":
			await _ember_anim()
		"play":
			await _play()
		"gear":
			await _gear()
		"bird":
			await _bird()
		"sunstone":
			await _sunstone()
		"world":
			await _world(args)
	get_tree().quit()


func _studio(size: Vector2i) -> void:
	if _vp:
		_vp.queue_free()
	_vp = SubViewport.new()
	_vp.size = size
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.36, 0.40, 0.48)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.72, 0.74)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 28, 0)
	sun.light_energy = 0.95
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.shadow_enabled = true
	_vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-50, 200, 0)
	fill.light_energy = 0.55
	fill.light_color = Color(0.9, 0.9, 1.0)
	_vp.add_child(fill)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_vp.add_child(_cam)
	_stage = Node3D.new()
	_vp.add_child(_stage)


func _aim(target: Vector3, dist: float, height: float = 0.0) -> void:
	_cam.position = target + Vector3(0, height, dist)
	_cam.look_at(target)


func _snap() -> Image:
	for i in 4:
		await RenderingServer.frame_post_draw
	return _vp.get_texture().get_image()


func _sheet(tiles: Array[Image], cols: int, path: String) -> void:
	var w: int = tiles[0].get_width()
	var h: int = tiles[0].get_height()
	var rows: int = ceili(float(tiles.size()) / cols)
	var img := Image.create(w * cols, h * rows, false, tiles[0].get_format())
	for i in tiles.size():
		img.blit_rect(tiles[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	img.save_png(OUT + path)
	print("saved ", OUT + path)


func _ember() -> void:
	_studio(Vector2i(560, 860))
	var ember := EmberModel.new()
	_stage.add_child(ember)
	ember.animate(0.016, 0.0)
	var tiles: Array[Image] = []
	for yaw: float in [0.0, 40.0, 180.0]:
		ember.rotation_degrees.y = yaw
		_aim(Vector3(0, 0.92, 0), 4.4, 0.25)
		tiles.append(await _snap())
	# face close-up
	ember.rotation_degrees.y = 12.0
	_aim(Vector3(0, 1.66, 0), 1.25, 0.02)
	tiles.append(await _snap())
	# face in profile
	ember.rotation_degrees.y = 80.0
	_aim(Vector3(0, 1.66, 0), 1.25, 0.02)
	tiles.append(await _snap())
	# run pose
	for i in 46:
		ember.animate(0.016, 5.5)
	ember.rotation_degrees.y = 55.0
	_aim(Vector3(0, 0.92, 0), 4.4, 0.25)
	tiles.append(await _snap())
	_sheet(tiles, 3, "ember_sheet.png")


func _ember_back() -> void:
	_studio(Vector2i(560, 700))
	var ember := EmberModel.new()
	_stage.add_child(ember)
	ember.animate(0.016, 0.0)
	var tiles: Array[Image] = []
	for yaw: float in [180.0, 215.0, 270.0]:
		ember.rotation_degrees.y = yaw
		_aim(Vector3(0, 0.95, 0), 2.3, 0.15)
		tiles.append(await _snap())
	# three moments of the run cycle, seen from behind
	for k in 3:
		for i in (46 if k == 0 else 9):
			ember.animate(0.016, 5.5)
		ember.rotation_degrees.y = [200.0, 235.0, 270.0][k]
		tiles.append(await _snap())
	_sheet(tiles, 3, "ember_back.png")


func _ember_zoom() -> void:
	# close-ups of the hips mid-stride, from several angles, to check for skinning artifacts
	_studio(Vector2i(560, 560))
	var ember := EmberModel.new()
	_stage.add_child(ember)
	for i in 46:
		ember.animate(0.016, 5.5)
	var tiles: Array[Image] = []
	for yaw: float in [200.0, 160.0, 270.0, 20.0, 180.0, 90.0]:
		ember.rotation_degrees.y = yaw
		_aim(Vector3(0, 0.86, 0), 1.25, -0.15 if tiles.size() == 4 else 0.1)
		tiles.append(await _snap())
	# boots
	for i in 60:
		ember.animate(0.016, 0.0)
	for yaw: float in [20.0, 100.0, 190.0]:
		ember.rotation_degrees.y = yaw
		_aim(Vector3(0, 0.45, 0), 1.3, 0.15)
		tiles.append(await _snap())
	_sheet(tiles, 3, "ember_zoom.png")


func _ember_anim() -> void:
	# Records Ember standing, breaking into a run, then stopping, as numbered frames in screens/anim_*/
	# (assemble with ffmpeg). Shows the spring bones, which stills cannot.
	for view: Array in [["rear", 205.0], ["front", 25.0]]:
		var clock: float = 0.0
		_studio(Vector2i(480, 640))
		var ember := EmberModel.new()
		_stage.add_child(ember)
		var dir: String = OUT + "anim_%s/" % view[0]
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		var yaw: float = deg_to_rad(view[1])
		ember.rotation.y = yaw
		var fwd := Vector3(sin(yaw), 0, cos(yaw))
		var speed: float = 0.0
		for f in 150:
			var want: float = 5.5 if (f > 20 and f < 105) else 0.0
			speed = move_toward(speed, want, 14.0 / 30.0)
			ember.position += fwd * speed / 30.0
			ember.animate(1.0 / 30.0, speed)
			_cam.position = ember.position + Vector3(0, 1.05, 3.4)
			_cam.look_at(ember.position + Vector3(0, 0.95, 0))
			await RenderingServer.frame_post_draw
			_vp.get_texture().get_image().save_png(dir + "%03d.png" % f)
		print("saved ", dir)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + file)
	print("saved ", file)


## Scripted playthrough of the opening: village -> sword -> hollow -> sanctum -> glide the gorge -> field.
func _play() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await _frames(50)
	GameState.clear_all_messages()
	var ember: EmberPlayer = main.player
	var rig: FollowCamera = main.rig
	rig.pitch = -0.28
	await _frames(20)
	await _shot("play_1_village.png")
	# the watchman turns her back without a blade
	ember.global_position = main.area.ground(0, -54) + Vector3(0, 0.2, 0)
	await _frames(12)
	print("north exit without sword -> area: ", main.area_name, " | ", GameState.message_text.left(34))
	GameState.clear_all_messages()
	# talk to the elder
	ember.global_position = main.area.ground(0, -1.5) + Vector3(0, 0.2, 0)
	ember.rotation.y = PI
	rig.yaw = 0.0
	await _frames(40)
	await _shot("play_2_roost.png")
	# the hill shrine
	ember.global_position = main.area.ground(-25.5, -20.5) + Vector3(0, 0.4, 0)
	rig.yaw = -1.0
	await _frames(40)
	for n in get_tree().get_nodes_in_group("interactable"):
		if n.prompt == "Open the chest":
			n.action.call()
	await _frames(30)
	await _shot("play_3_shrine.png")
	print("has emberblade: ", GameState.has_item("emberblade"))
	GameState.clear_all_messages()
	# buy the shield from the smith, then take a hit on it
	GameState.add_sunstones(15)
	for n in get_tree().get_nodes_in_group("interactable"):
		if n.prompt == "Talk" and n.get_parent().global_position.distance_to(main.area.ground(8.0, -8.0)) < 1.0:
			n.action.call()
	print("bought shield: ", GameState.has_item("wingshield"), "  sunstones left: ", GameState.sunstones)
	GameState.clear_all_messages()
	ember.global_position = main.area.ground(2.0, 6.0) + Vector3(0, 0.3, 0)
	ember.rotation.y = 0.0
	rig.yaw = 2.4
	Input.action_press("block")
	await _frames(25)
	ember.hurt(1, ember.global_position + Vector3(0, 0, 2.0))
	print("hit from the front while guarding -> hearts: ", GameState.hearts)
	await _frames(30)
	ember.hurt(1, ember.global_position + Vector3(0, 0, -2.0))
	print("hit from behind while guarding -> hearts: ", GameState.hearts)
	await _shot("play_3b_guard.png")
	Input.action_release("block")
	GameState.heal_full()
	await _frames(70)
	# free the caged phoenix by the village: Flick is grateful, and it is worth an ember shard
	for n in get_tree().get_nodes_in_group("interactable"):
		if n.prompt == "Break the cage open":
			ember.global_position = n.global_position + Vector3(1.8, -0.6, 1.8)
			rig.yaw = 0.8
			await _frames(30)
			await _shot("play_3c_cage.png")
			n.action.call()
	await _frames(20)
	print("cage: ", GameState.message_text.left(40))
	GameState.clear_message()
	print("then Flick: ", GameState.message_text.left(60))
	await _shot("play_3d_flick.png")
	GameState.clear_message()
	print("then: ", GameState.message_text.left(40), " | shards ", GameState.shards)
	GameState.clear_all_messages()
	# north to the hollow, into the sanctum
	ember.global_position = main.area.ground(0, -56) + Vector3(0, 0.2, 0)
	await _frames(80)
	print("north exit with sword -> area: ", main.area_name)
	rig.pitch = -0.2
	await _frames(20)
	await _shot("play_4_hollow.png")
	await main.goto("sanctum")
	await _frames(30)
	var s: Sanctum = main.area
	for id: String in ["ash", "egg", "wing", "flame"]:
		s._braziers[id]["inter"].action.call()
	GameState.clear_all_messages()
	ember.global_position = Vector3(0, 0.1, -26.0)
	await _frames(50)
	for f: Variant in s._foes.duplicate():
		if is_instance_valid(f):
			f.take_hit(ember, 2)
	await _frames(60)
	s._chest.action.call()
	GameState.clear_all_messages()
	print("sanctum: riddle ", s._progress == 4, " trial ", s._trial_state == 2, " plume ", GameState.has_item("phoenix_plume"))
	# home, then over the gorge on wings
	await main.goto("village")
	await _frames(20)
	ember.global_position = Vector3(39.0, main.area.height_at(43.0, 0.0) + 0.5, 0.0)
	rig.yaw = -PI / 2.0
	rig.pitch = -0.25
	await _frames(20)
	# run east along the bridge with real inputs, jump at the broken end, hold jump to glide
	Input.action_press("move_forward")
	for i in 400:
		await get_tree().physics_frame
		if ember.global_position.x > 45.0 and not Input.is_action_pressed("jump"):
			Input.action_press("jump")
		if ember.global_position.x > 49.0 and ember.global_position.x < 49.2:
			await _shot("play_5_gorge.png")
		if main.area_name == "field":
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	print("after gliding east -> area: ", main.area_name, "  hearts: ", GameState.hearts)
	await _frames(60)
	rig.pitch = -0.16
	rig.yaw = -PI / 2.0
	await _frames(20)
	await _shot("play_6_field.png")
	for spot: Array in [["play_7_circle.png", Vector2(-20, 6), -1.9], ["play_8_town.png", Vector2(92, 0), -PI / 2.0], ["play_9_lake.png", Vector2(0, 62), PI], ["play_10_pass.png", Vector2(0, -96), 0.0]]:
		var q: Vector2 = spot[1]
		ember.global_position = main.area.ground(q.x, q.y) + Vector3(0, 0.3, 0)
		rig.yaw = spot[2]
		rig.pitch = -0.12
		await _frames(45)
		await _shot(spot[0])

	# ---- chapter two: Mirrormere
	print("objective in the field: ", GameState.objective)
	var fld: Field = main.area
	# wading in drowns her and puts her back on dry land
	ember.global_position = fld.ground(-2, 70) + Vector3(0, 0.3, 0)
	await _frames(30)
	ember.global_position = Vector3(25, -2.5, 110)
	await _frames(20)
	print("after falling in the lake -> z: ", snappedf(ember.global_position.z, 0.1), " (dry land is z < 76) | ", GameState.message_text.left(28))
	GameState.clear_all_messages()
	# from the top of Heron's Watch, glide to the island with real inputs
	var top := Vector3(Field.TOWER.x, fld.height_at(Field.TOWER.x, Field.TOWER.y) + 13.6, Field.TOWER.y)
	ember.global_position = top
	var to_isle: Vector2 = Field.ISLE - Field.TOWER
	rig.yaw = atan2(-to_isle.x, -to_isle.y)
	rig.pitch = -0.35
	await _frames(30)
	await _shot("play_11_tower.png")
	Input.action_press("move_forward")
	var jumped := false
	for i in 900:
		await get_tree().physics_frame
		var out: float = Vector2(ember.global_position.x - Field.TOWER.x, ember.global_position.z - Field.TOWER.y).length()
		if out > 5.6 and not jumped:
			jumped = true
			Input.action_press("jump")
		if i == 150:
			await _shot("play_12_glide.png")
		if ember.is_on_floor() and out > 20.0:
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	var from_isle: float = Vector2(ember.global_position.x - Field.ISLE.x, ember.global_position.z - Field.ISLE.y).length()
	print("glide from the tower -> landed ", snappedf(from_isle, 0.1), " m from the island's centre, hearts ", GameState.hearts)
	ember.global_position = fld.ground(Field.ISLE.x, Field.ISLE.y - 3.0) + Vector3(0, 0.3, 0)
	rig.yaw = 0.0
	rig.pitch = -0.15
	await _frames(40)
	await _shot("play_13_island.png")
	await main.goto("shrine")
	await _frames(30)
	var sh: Shrine = main.area
	ember.global_position = Vector3(0, 0.1, -3.5)
	rig.yaw = 0.0
	rig.pitch = -0.32
	await _frames(40)
	await _shot("play_14_watchers.png")
	for id: String in ["heron", "frog", "fish", "owl"]:
		for n in 4:
			if int(sh._watchers[id]["facing"]) != int(Shrine.VIGIL[id]):
				sh._turn(id)
	print("watchers solved -> ", GameState.message_text.left(30))
	GameState.clear_all_messages()
	# a real glide hop from the ledge to the first pillar
	ember.global_position = Vector3(-0.6, 0.1, -25.0)
	rig.yaw = atan2(1.9, 9.5)
	rig.pitch = -0.3
	await _frames(20)
	await _shot("play_15_span.png")
	Input.action_press("move_forward")
	jumped = false
	for i in 300:
		await get_tree().physics_frame
		if ember.global_position.z < -27.7 and not jumped:
			jumped = true
			Input.action_press("jump")
		if jumped and ember.global_position.z < -33.6:
			Input.action_release("jump")          # over the pillar: fold the wings and drop
			Input.action_release("move_forward")
		if jumped and ember.is_on_floor() and ember.global_position.z < -30.0:
			break
		if ember.global_position.y < -5.0:
			break
	Input.action_release("jump")
	Input.action_release("move_forward")
	print("span hop -> landed at y ", snappedf(ember.global_position.y, 0.01), " z ", snappedf(ember.global_position.z, 0.1), " (first pillar top is y -0.6, z -34.5)")
	# falling in returns her to the ledge
	ember.global_position = Vector3(6, -7.0, -41)
	await _frames(10)
	print("after falling in the pit -> z ", snappedf(ember.global_position.z, 0.1), " hearts ", GameState.hearts)
	GameState.heal_full()
	# the warden
	ember.global_position = Vector3(0, -Shrine.DROP + 0.2, -68.0)
	rig.yaw = 0.0
	await _frames(40)
	GameState.clear_all_messages()
	await _frames(100)
	await _shot("play_16_warden.png")
	print("warden: fight state ", sh._fight, "  hp ", sh._warden.hp, "  hearts after its first swing ", GameState.hearts)
	sh._warden.take_hit(ember, 3)
	var hp_guarded: int = sh._warden.hp
	sh._warden._state = "recover"
	sh._warden._hurt = 0.0
	sh._warden.take_hit(ember, 8)
	await _frames(80)
	print("warden: hp after a hit on its guard ", hp_guarded, ", then struck while recovering -> fight state ", sh._fight, "  max hearts ", GameState.max_hearts)
	GameState.clear_all_messages()
	ember.global_position = Vector3(0, -Shrine.DROP + 0.6, -96.3)
	rig.pitch = -0.2
	await _frames(40)
	sh._chest.open()
	await _frames(40)
	await _shot("play_17_heartflame.png")
	print("has wand: ", GameState.has_item("wand"), "  goal: ", GameState.objective)
	GameState.clear_all_messages()
	# back in the field: the Flare burns the rockslide
	await main.goto("field")
	await _frames(30)
	fld = main.area
	ember.global_position = fld.ground(0, Field.PASS_Z + 12.0) + Vector3(0, 0.3, 0)
	ember.rotation.y = PI
	rig.yaw = 0.0
	rig.pitch = -0.12
	await _frames(40)
	await _shot("play_18_rockslide.png")
	GameState.show_message(GameState.hint())
	print("Flick's hint with the wand: ", GameState.message_text.left(60))
	GameState.clear_all_messages()
	ember.bolt()
	await _frames(8)
	await _shot("play_18b_bolt.png")
	await _frames(40)
	print("a single bolt at the rockslide -> pass open: ", GameState.flags.get("pyre_open", false))
	GameState.clear_all_messages()
	ember._flare_cd = 0.0
	ember.flare()
	await _frames(12)
	await _shot("play_19_flare.png")
	await _frames(90)
	GameState.clear_all_messages()
	await _frames(10)
	await _shot("play_20_pass_open.png")
	print("pyre open: ", GameState.flags.get("pyre_open", false), "  goal: ", GameState.objective)

	# ---- chapter three: the Pyre Forge
	await main.goto("forge")
	await _frames(30)
	GameState.clear_all_messages()
	var fg: Forge = main.area
	rig.yaw = 0.0
	rig.pitch = -0.28
	await _frames(20)
	await _shot("play_21_hearth.png")
	# wake the three braziers with real bolts, fired from the near bank
	for x: float in [-5.5, 5.5, 0.0]:
		ember.global_position = Vector3(x, 0.1, -4.5)
		ember.rotation.y = PI
		ember._flare_cd = 0.0
		await _frames(6)
		ember.bolt()
		await _frames(50)
	print("hearth: braziers lit ", fg._targets.map(func(t: FireTarget) -> bool: return t.lit), " | ", GameState.message_text.left(24))
	GameState.clear_all_messages()
	await _frames(100)
	await _shot("play_22_bridge.png")
	print("hearth: bridge top at y ", snappedf(fg._bridge.position.y + 0.25, 0.01), ", door y ", snappedf(fg._door_hearth.position.y, 0.1))
	# the bellows hall
	ember.global_position = Vector3(0, 0.1, -25.5)
	rig.pitch = -0.38
	await _frames(30)
	await _shot("play_23_bellows.png")
	ember.global_position = Vector3(0, 0.2, -45.0)
	await _frames(20)
	for n in get_tree().get_nodes_in_group("interactable"):
		if n.prompt == "Open the chest" and n.global_position.distance_to(ember.global_position) < 4.0:
			n.action.call()
	await _frames(10)
	print("ash form: ", GameState.has_item("ashform"), " | ", GameState.message_text.left(24))
	GameState.clear_all_messages()
	# without ash form's lift the gap cannot be crossed; with it, the vent carries her over
	ember.global_position = Vector3(0, 0.2, -47.2)
	rig.yaw = 0.0
	rig.pitch = -0.2
	await _frames(20)
	Input.action_press("move_forward")
	var ashed := false
	for i in 400:
		await get_tree().physics_frame
		if ember.global_position.z < -48.9 and not ashed:
			ashed = true
			ember.ash_form()
		if ashed and i % 12 == 0 and ember._ash > 0.9:
			await _shot("play_24_ash.png")
		if ashed and ember._ash <= 0.0 and ember.is_on_floor():
			break
		if ember.global_position.y < -1.1:
			break
	print("vent crossing as ash -> landed at y ", snappedf(ember.global_position.y, 0.01), " z ", snappedf(ember.global_position.z, 0.1), " (far ledge is y 0, z < -56)")
	# straight on through the grate
	ember._ash_cd = 0.0
	for i in 300:
		await get_tree().physics_frame
		if ember.global_position.z < -59.2 and ember._ash <= 0.0 and ember._ash_cd <= 0.0:
			ember.ash_form()
		if ember.global_position.z < -62.5 and ember._ash <= 0.0:
			break
	Input.action_release("move_forward")
	print("through the grate -> z ", snappedf(ember.global_position.z, 0.1), " (grate is at z -60.5)")
	# and walking into the same bars in the flesh does nothing
	ember.global_position = Vector3(0, 0.2, -75.0)
	rig.pitch = -0.25
	await _frames(20)
	GameState.clear_all_messages()
	await _shot("play_25_bars.png")
	Input.action_press("move_forward")
	await _frames(70)
	Input.action_release("move_forward")
	print("walking into the bars -> z ", snappedf(ember.global_position.z, 0.1), " (bars at z -77)")
	ember.global_position = Vector3(0, 0.2, -84.5)
	rig.yaw = 0.0
	await _frames(40)
	await _shot("play_26_mural.png")


func _gear() -> void:
	_studio(Vector2i(480, 700))
	var ember := EmberModel.new()
	_stage.add_child(ember)
	var tiles: Array[Image] = []
	# idle: front, shield side, rear; guard: front, three-quarter, side
	for pose: Array in [[20.0, 0.0], [-70.0, 0.0], [180.0, 0.0], [0.0, 1.0], [35.0, 1.0], [90.0, 1.0]]:
		for i in 30:
			ember.animate(0.016, 0.0, false, 0.0, -1.0, 0.0, pose[1])
		ember.rotation_degrees.y = pose[0]
		_aim(Vector3(0, 0.95, 0), 3.6, 0.25)
		tiles.append(await _snap())
	# running with the shield carried: four moments of the stride from the shield side and from behind
	for k in 4:
		for i in (46 if k == 0 else 7):
			ember.animate(0.016, 5.5)
		ember.rotation_degrees.y = [-60.0, -110.0, 180.0, 215.0][k]
		tiles.append(await _snap())
	# back-of-shield checks with the hair hidden: guard from behind and from her left, carry from her left and behind
	for h in ember.hair_back + ember.hair_front:
		h.visible = false
	for shot: Array in [[180.0, 1.0, 1.22], [240.0, 1.0, 1.22], [285.0, 0.0, 0.95], [200.0, 0.0, 0.95]]:
		for i in 30:
			ember.animate(0.016, 0.0, false, 0.0, -1.0, 0.0, shot[1])
		ember.rotation_degrees.y = shot[0]
		_aim(Vector3(0, shot[2], 0), 1.7, 0.15)
		tiles.append(await _snap())
	for h in ember.hair_back + ember.hair_front:
		h.visible = true
	_aim(Vector3(0, 0.95, 0), 3.6, 0.25)
	# the shield on its own, and the sword swing
	for i in 30:
		ember.animate(0.016, 0.0)
	ember.animate(0.016, 0.0, false, 0.0, 0.45)
	ember.rotation_degrees.y = 40.0
	tiles.append(await _snap())
	var solo := Node3D.new()
	_stage.add_child(solo)
	ember.visible = false
	ember.build_shield(solo)
	solo.position = Vector3(0, 1.0, 0)
	solo.rotation_degrees.y = 20.0
	_aim(Vector3(0, 0.96, 0), 1.9, 0.05)
	tiles.append(await _snap())
	_sheet(tiles, 6, "ember_gear.png")


func _bird() -> void:
	_studio(Vector2i(640, 640))
	var b: Node3D = load("res://scripts/gen/phoenix_model.gd").new()
	_stage.add_child(b)
	var tiles: Array[Image] = []
	for yaw: float in [35.0, -90.0, 180.0]:
		b.rotation_degrees.y = yaw
		_aim(Vector3(0, 0.33, 0), 2.6, 0.35)
		tiles.append(await _snap())
	_sheet(tiles, 3, "true_phoenix_sheet.png")


func _sunstone() -> void:
	_studio(Vector2i(900, 420))
	var script: GDScript = load("res://scripts/world/sunstone.gd")
	var x: float = -1.2
	for v: int in [1, 5, 20, 50]:
		var s: Node3D = script.new()
		s.value = v
		s.position = Vector3(x, 0.0, 0)
		_stage.add_child(s)
		x += 0.8
	_aim(Vector3(0, 0.55, 0), 4.6, 0.2)
	var tiles: Array[Image] = [await _snap()]
	_sheet(tiles, 1, "sunstones.png")


func _world(args: PackedStringArray) -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 50:
		await get_tree().process_frame
	GameState.clear_all_messages()
	var shots: Array = [["world_start.png", 0.3, -0.22], ["world_gate.png", 3.14, -0.12], ["world_wide.png", -2.2, -0.45]]
	var rig: Node = main.get_node_or_null("CameraRig")
	for s: Array in shots:
		if rig:
			rig.yaw = s[1]
			rig.pitch = s[2]
		for i in 20:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OUT + str(s[0]))
		print("saved ", s[0])
