extends Node3D
## Entry point. Assembles the world, Nix, the camera and the HUD from code.

var player: NixPlayer
var rig: FollowCamera


func _ready() -> void:
	_build_sky()
	var meadow := Meadow.new()
	meadow.name = "Meadow"
	add_child(meadow)

	player = NixPlayer.new()
	player.name = "Nix"
	player.position = Vector3(0, meadow.height_at(0, 4) + 0.3, 4)
	player.rotation.y = PI
	add_child(player)

	rig = FollowCamera.new()
	rig.name = "CameraRig"
	rig.target = player
	rig.capture_mouse = not OS.get_cmdline_user_args().has("world")
	add_child(rig)

	var layer := CanvasLayer.new()
	layer.add_child(Hud.new())
	add_child(layer)


func _build_sky() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.36, 0.72)
	sky_mat.sky_horizon_color = Color(1.0, 0.74, 0.52)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.35, 0.25, 0.22)
	sky_mat.ground_horizon_color = Color(1.0, 0.74, 0.52)
	sky_mat.sun_angle_max = 12.0
	sky_mat.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.66, 0.78)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(1.0, 0.78, 0.6)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.0
	env.ssao_enabled = true
	env.ssao_intensity = 1.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -140, 0)
	sun.light_color = Color(1.0, 0.90, 0.76)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
