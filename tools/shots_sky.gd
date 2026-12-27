extends Node
## Pictures of the sky by day, at dusk, by night and in rain, and of Ember coming back out of the ash.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 1280x720 --path . res://tools/shots_sky.tscn -- play [sky|ash]
## -> screens/sky_*.png, screens/reborn_*.png

var main: Node
var cam: Camera3D


func _ready() -> void:
	EmberPlayer.quick_death = false
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await steps(40)
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.items = {"emberblade": true, "wingshield": true, "ashform": true}
	GameState.flags["rose_again"] = true
	main.player.model.set_grip(true, true)
	main.hud.visible = false
	cam = Camera3D.new()
	cam.fov = 58.0
	add_child(cam)
	var args := OS.get_cmdline_user_args()
	await main.goto("village", true)
	WorldLife.weather = "clear"
	WorldLife.weather_left = 9999.0
	if not args.has("ash"):
		for t: float in [10.0, 17.8, 22.5]:
			GameState.set_time(t)
			await steps(40)
			var sun: DirectionalLight3D = main._sun
			var to: Vector3 = sun.global_basis.z
			var eye: Vector3 = main.player.global_position + Vector3(0, 9.0, 0)
			cam.look_at_from_position(eye, eye + to * 10.0)
			cam.make_current()
			await steps(4)
			await snap("sky_%d_light" % int(t))
			cam.look_at_from_position(eye, eye + Vector3(-to.x, 0.32, -to.z) * 10.0)
			await steps(4)
			await snap("sky_%d_away" % int(t))
		GameState.set_time(11.0)
		main.area.life.force_weather("rain")
		for k in 5:
			await steps(110)
			await snap("sky_rain_%d" % k)
			print("rain %d: cloud %.2f, falling %s" % [k, main.weather_dim, main.area.life.is_raining()])
	if not args.has("sky"):
		GameState.set_time(10.0)
		main.weather_dim = 0.0
		WorldLife.weather = "clear"
		await steps(20)
		main.rig.camera.make_current()
		main.player._die("")
		for i in 420:
			await get_tree().physics_frame
			if main.player.dying and i > 200 and i % 7 == 0:
				var p: Vector3 = main.player.global_position
				cam.look_at_from_position(p + main.player.global_basis * Vector3(1.4, 1.5, 3.4), p + Vector3(0, 0.95, 0))
				cam.make_current()
				await snap("reborn_%03d" % i)
	get_tree().quit()


func steps(n: int) -> void:
	for i in n:
		GameState.clear_all_messages()
		await get_tree().physics_frame


func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/%s.png" % n)
