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
	var testing: bool = OS.get_cmdline_user_args().has("world") or OS.get_cmdline_user_args().has("play")
	if not testing and not OS.get_cmdline_user_args().has("new") and GameState.load_game():
		await goto(GameState.area, true)
		GameState.show_message("Welcome back, Ember.\n\n(Press F9 at any time to start a new game.)")
		return
	GameState.new_game()
	GameState.set_objective("Speak with Elder Cael at the Roost")
	await goto("village", true)
	GameState.show_message("Hearthvale. Home.\n\nMove: WASD / left stick     Camera: mouse / right stick\nJump: Space     Use / talk: E     Ask Flick: T")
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
	# progress is saved whenever she arrives somewhere under the open sky
	if area is Outdoor or area is Meadow:
		GameState.area = target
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


func respawn() -> void:
	var spawn: Array = area.respawn_point() if area.has_method("respawn_point") else area.spawn_for("")
	player.global_position = spawn[0]
	player.velocity = Vector3.ZERO


func _apply_mood(mood: String) -> void:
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
	add_child(_sun)
	_apply_mood("day")
