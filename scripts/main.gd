extends Node3D
## Entry point. Owns Ember, the camera, the HUD and the sky, and swaps world areas in and out.

var player: EmberPlayer
var rig: FollowCamera
var hud: Hud
var area: Node3D
var area_name := ""
var _env: Environment
var _sky: Sky
var _sun: DirectionalLight3D
var _busy := false
var _stars: MultiMeshInstance3D
var _star_mat: StandardMaterial3D
var _sky_mat: ProceduralSkyMaterial
var weather_dim := 0.0      # 0..1, set by the weather: dulls the sun under rain cloud
var _sky_wait := 0.0
var _sky_time := -1.0
var _sky_dim := 0.0

## Where each outdoor area sits on the world map: [offset, scale].
const MAP_FRAME := {"village": [Vector2(-250, 0), 1.0], "hollow": [Vector2(-250, -124), 0.8], "field": [Vector2(0, 0), 1.0], "town": [Vector2(182, 0), 0.75]}
const AREA_PLACE := {"village": "hearthvale", "hollow": "northvale", "field": "field", "town": "sunreach"}


func _ready() -> void:
	add_to_group("main")
	_build_sky()
	player = EmberPlayer.new()
	player.name = "Ember"
	add_child(player)
	rig = FollowCamera.new()
	rig.name = "CameraRig"
	rig.target = player
	rig.capture_mouse = not (OS.get_cmdline_user_args().has("world") or OS.get_cmdline_user_args().has("play"))
	add_child(rig)
	var layer := CanvasLayer.new()
	hud = Hud.new()
	layer.add_child(hud)
	add_child(layer)
	GameState.night_changed.connect(func(_n: bool) -> void: _update_audio())
	var testing: bool = OS.get_cmdline_user_args().has("world") or OS.get_cmdline_user_args().has("play")
	if not testing and not OS.get_cmdline_user_args().has("new") and GameState.load_game():
		# a save made inside a dungeon puts her back at that dungeon's entrance, with what she had done there
		await goto(GameState.dungeon if GameState.dungeon != "" else GameState.area, true)
		GameState.show_message("Welcome back, Ember.\n\n(Press F9 at any time to start a new game.)")
		return
	GameState.new_game()
	GameState.set_objective("Speak with Elder Cael at the Roost")
	await goto("village", true)
	GameState.show_message("Hearthvale. Home.\n\nMove: {move}     Camera: {cam}\nJump: {jump}     Use / talk: {interact}     Ask Flick: {hint}\nMap and errands: {map}     Music on / off: {mute_music}\n\n(Keyboard and mouse or a controller - the game follows whichever you touch.)")
	GameState.show_message("Flick: \"Cheep. You're up. Good. The others were shouting all night and the old man by the tree wants you. I live in your hair now, by the way. We discussed this.\"")


## Swap to another area ("village", "hollow", "sanctum" or "field") with a fade.
func goto(target: String, instant: bool = false) -> void:
	if _busy:
		return
	_busy = true
	player.frozen = true
	if not instant:
		await create_tween().tween_property(hud, "fade", 1.0, 0.35).finished
	var prev: String = area_name
	if area:
		area.queue_free()
		await get_tree().process_frame
	match target:
		"sanctum":
			area = Sanctum.new()
		"shrine":
			area = Shrine.new()
		"forge":
			area = Forge.new()
		"hollow", "meadow":
			target = "hollow"
			area = Meadow.new()
		"field":
			area = Field.new()
		"town":
			area = Town.new()
		_:
			target = "village"
			area = Village.new()
	area.name = "Area"
	area_name = target
	add_child(area)
	var spawn: Array = area.spawn_for(prev)
	player.global_position = spawn[0]
	player.rotation.y = spawn[1]
	player.velocity = Vector3.ZERO
	rig.global_position = player.global_position + Vector3(0, 1.35, 0)
	rig.yaw = spawn[1] + PI
	_apply_mood(area.mood)
	if area.mood != "dungeon" and not GameState.bare:
		_apply_time()
	_fight_cue = ""
	_update_audio()
	if AREA_PLACE.has(target) and not instant:
		var place: String = AREA_PLACE[target]
		if GameState.flag("seen_" + place):
			GameState.toast(str(GameState.PLACES[place]["title"]))
		else:
			GameState.discover(place)
	elif AREA_PLACE.has(target):
		GameState.flags["seen_" + str(AREA_PLACE[target])] = true
	# progress is saved whenever she arrives somewhere under the open sky, or steps into a dungeon
	# (a dungeon then saves again by itself at every milestone: see Dungeon.mark)
	if area is Outdoor or area is Meadow:
		GameState.area = target
		GameState.dungeon = ""
		GameState.save_game()
	elif area is Dungeon:
		GameState.dungeon = target
		GameState.save_game()
	await get_tree().physics_frame
	player.frozen = false
	if not instant:
		await create_tween().tween_property(hud, "fade", 0.0, 0.35).finished
	_busy = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_F9:
		GameState.new_game()
		GameState.save_game()
		get_tree().reload_current_scene()


var _fight_cue := ""
var _cue_t := 0.0
var _cue_hold := 0.0


## Mini-bosses and bosses carry a music_cue ("combat" / "boss"); while one is near and alive its music plays.
func _watch_fights(delta: float) -> void:
	_cue_t -= delta
	_cue_hold -= delta
	if _cue_t > 0.0 or player == null or not is_instance_valid(player):
		return
	_cue_t = 0.4
	var cue := ""
	for e: Node in get_tree().get_nodes_in_group("enemy"):
		var c: Variant = e.get("music_cue")
		if typeof(c) != TYPE_STRING or str(c) == "" or not (e is Node3D) or not (e as Node3D).is_visible_in_tree():
			continue
		var hp: Variant = e.get("hp")
		if typeof(hp) == TYPE_INT and int(hp) <= 0:
			continue
		var d: Vector3 = (e as Node3D).global_position - player.global_position
		if absf(d.y) < 6.0 and Vector2(d.x, d.z).length() < (22.0 if str(c) == "boss" else 15.0):
			if cue != "boss":
				cue = str(c)
	if cue != "":
		_cue_hold = 2.5
	elif _cue_hold > 0.0:
		return
	if cue != _fight_cue:
		_fight_cue = cue
		_update_audio()


func _process(delta: float) -> void:
	if area != null and is_instance_valid(area) and area.mood == "dungeon":
		_watch_fights(delta)
	if area == null or not is_instance_valid(area) or area.mood == "dungeon":
		return
	if GameState.bare:
		return
	if not _busy:
		GameState.advance_time(delta)
	# the sky is only re-lit a few times a second (or at once if the clock jumps): changing it every frame
	# makes the renderer rebuild its sky lighting every frame
	_sky_wait -= delta
	if _sky_wait <= 0.0 or absf(GameState.time_of_day - _sky_time) > 0.05 or absf(weather_dim - _sky_dim) > 0.02:
		_sky_wait = 0.25
		if GameState.time_of_day != _sky_time or weather_dim != _sky_dim:
			_apply_time()
	if MAP_FRAME.has(area_name):
		var fr: Array = MAP_FRAME[area_name]
		var off: Vector2 = fr[0]
		GameState.map_pos = off + Vector2(player.global_position.x, player.global_position.z) * float(fr[1])
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam and _stars.visible:
		_stars.global_position = cam.global_position


## Music and the steady ambient beds for where she is and the hour (weather and water are layered on by WorldLife).
func _update_audio() -> void:
	if area == null:
		GameState.sfx("set_scene", ["", {}])
		return
	if area.mood == "dungeon":
		GameState.sfx("set_scene", [_fight_cue if _fight_cue != "" else area_name, {}])
		return
	var night: bool = GameState.is_night()
	var theme: String = {"village": "village", "hollow": "northvale", "field": "field", "town": "town"}.get(area_name, "field")
	var beds: Dictionary = {"wind": -24.0 if area_name == "field" else -30.0}
	if night:
		theme = "night"
		beds["crickets"] = -24.0
	else:
		beds["birds"] = -22.0
		if area_name == "town":
			beds["town"] = -22.0
	GameState.sfx("set_scene", [theme, beds])


## Sun, moon, sky and fog for the hour. The day look at mid-morning is the game's original lighting.
func _apply_time() -> void:
	_sky_time = GameState.time_of_day
	_sky_dim = weather_dim
	var t: float = GameState.time_of_day
	var day: float = GameState.daylight()
	var sun_up: bool = day >= 0.5
	var blend: float = absf(day * 2.0 - 1.0)            # light dips to nothing as sun hands over to moon
	if sun_up:
		var a: float = clampf((t - 5.5) / 14.0, 0.0, 1.0)
		_sun.rotation_degrees = Vector3(-(6.0 + sin(a * PI) * 38.0), lerpf(-110.0, -215.0, a), 0)
		var low: float = 1.0 - smoothstep(0.0, 0.25, sin(a * PI))
		_sun.light_color = Color(1.0, 0.90, 0.76).lerp(Color(1.0, 0.55, 0.30), low)
		_sun.light_energy = 1.25 * blend * (1.0 - weather_dim * 0.45)
	else:
		var b: float = fposmod(t - 19.5, 24.0) / 10.0
		_sun.rotation_degrees = Vector3(-(18.0 + sin(clampf(b, 0.0, 1.0) * PI) * 30.0), lerpf(70.0, -50.0, b), 0)
		_sun.light_color = Color(0.62, 0.74, 1.0)
		_sun.light_energy = 0.55 * blend
	var dusk: float = 1.0 - blend                          # 1 right at the hand-over
	var top: Color = Color(0.015, 0.03, 0.10).lerp(Color(0.20, 0.36, 0.72), day)
	var hor: Color = Color(0.10, 0.15, 0.32).lerp(Color(1.0, 0.74, 0.52), day).lerp(Color(1.0, 0.42, 0.28), dusk * 0.6)
	var grey: Color = Color(0.55, 0.57, 0.62)
	top = top.lerp(grey * (0.25 + 0.6 * day), weather_dim * 0.7)
	hor = hor.lerp(grey * (0.3 + 0.7 * day), weather_dim * 0.6)
	_sky_mat.sky_top_color = top
	_sky_mat.sky_horizon_color = hor
	_sky_mat.ground_horizon_color = hor
	_sky_mat.ground_bottom_color = Color(0.05, 0.05, 0.10).lerp(Color(0.35, 0.25, 0.22), day)
	_env.ambient_light_color = Color(0.42, 0.52, 0.95).lerp(Color(0.72, 0.66, 0.78), day)
	_env.ambient_light_energy = lerpf(0.52, 0.62, day) * (1.0 - weather_dim * 0.15)
	_env.fog_light_color = Color(0.10, 0.14, 0.28).lerp(Color(1.0, 0.78, 0.6), day).lerp(grey * (0.3 + 0.6 * day), weather_dim * 0.6)
	_env.fog_density = lerpf(0.0030, 0.0016, day) + weather_dim * 0.0025
	_stars.visible = day < 0.6
	_star_mat.albedo_color = Color(1, 1, 1, (1.0 - smoothstep(0.1, 0.6, day)) * (1.0 - weather_dim))


func respawn() -> void:
	var spawn: Array = area.respawn_point() if area.has_method("respawn_point") else area.spawn_for("")
	player.global_position = spawn[0]
	player.velocity = Vector3.ZERO


func _apply_mood(mood: String) -> void:
	_stars.visible = false
	if mood == "dungeon":
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = Color(0.02, 0.01, 0.02)
		_env.ambient_light_color = Color(0.45, 0.42, 0.62)
		_env.ambient_light_energy = 0.30
		_env.fog_enabled = true
		_env.fog_light_color = Color(0.10, 0.05, 0.06)
		_env.fog_density = 0.012
		_sun.light_energy = 0.22
		_sun.shadow_enabled = false
		_sun.rotation_degrees = Vector3(-75, 20, 0)
	else:
		_env.background_mode = Environment.BG_SKY
		_env.ambient_light_color = Color(0.72, 0.66, 0.78)
		_env.ambient_light_energy = 0.62
		_env.fog_enabled = true
		_env.fog_light_color = Color(1.0, 0.78, 0.6)
		_env.fog_density = 0.0016
		_sun.light_energy = 1.25
		_sun.shadow_enabled = true
		_sun.rotation_degrees = Vector3(-34, -140, 0)


func _build_sky() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.36, 0.72)
	sky_mat.sky_horizon_color = Color(1.0, 0.74, 0.52)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.35, 0.25, 0.22)
	sky_mat.ground_horizon_color = Color(1.0, 0.74, 0.52)
	sky_mat.sun_angle_max = 12.0
	sky_mat.sun_curve = 0.08
	_sky_mat = sky_mat
	# stars: a dome of tiny bright quads that follows the camera and fades in at dusk
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	_star_mat = StandardMaterial3D.new()
	_star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_star_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_star_mat.billboard_keep_scale = true
	_star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_star_mat.vertex_color_use_as_albedo = true
	_star_mat.disable_fog = true
	_star_mat.disable_receive_shadows = true
	quad.material = _star_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = 420
	var srng := RandomNumberGenerator.new()
	srng.seed = 77
	for i in mm.instance_count:
		var dir := Vector3(srng.randfn(), absf(srng.randfn()) * 0.8 + 0.06, srng.randfn()).normalized()
		var sc: float = srng.randf_range(0.9, 2.6) * (2.2 if i % 37 == 0 else 1.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sc, sc, sc)), dir * 480.0))
		mm.set_instance_color(i, Color(1.0, 0.92, 0.8).lerp(Color(0.75, 0.85, 1.0), srng.randf()) * srng.randf_range(1.2, 2.6))
	_stars = MultiMeshInstance3D.new()
	_stars.multimesh = mm
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stars.extra_cull_margin = 16000.0
	_stars.visible = false
	add_child(_stars)
	_sky = Sky.new()
	_sky.sky_material = sky_mat
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = _sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 0.7
	_env.glow_bloom = 0.06
	_env.glow_hdr_threshold = 1.0
	_env.fog_sky_affect = 0.0
	_env.ssao_enabled = true
	_env.ssao_intensity = 1.2
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.light_color = Color(1.0, 0.90, 0.76)
	_sun.directional_shadow_max_distance = 90.0
	# two shadow cascades instead of four: every shadow caster is drawn half as often, which pays for the
	# livelier world; with a 90 m range the difference is not visible in play
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_split_1 = 0.16
	_sun.directional_shadow_blend_splits = true
	add_child(_sun)
	_apply_mood("day")
