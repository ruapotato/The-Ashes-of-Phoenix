extends Node
## Frames of the camera where it is hard put to it, and of the two small scenes at the start (screens/view_*.png).
## Usage: ./godot --fixed-fps 60 --disable-vsync --resolution 1280x720 --path . res://tools/shots_view.tscn -- play [doors|walls|gate|wake]

var main: Node
var said := ""

func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await steps(40)
	GameState.save_path = ""
	GameState.time_scale = 0.0
	GameState.set_time(10.0)
	GameState.clear_all_messages()
	var args := OS.get_cmdline_user_args()
	if args.has("doors"):
		for h: String in ["home", "smithy", "house_maren", "house_pip", "house_tolle"]:
			await main.goto(h, true)
			await steps(20)
			await snap("in_" + h)
			await main.goto("village", true)
			await steps(20)
			GameState.clear_all_messages()
			await snap("out_" + h)
			print(h, " back ", snappedf(main.rig._out, 0.1), " lift ", snappedf(main.rig._lift, 0.01))
	if args.has("walls"):
		for i: int in [0, 1, 3]:
			# her back to a house, and the camera behind her: she comes toward it
			var c: Vector2 = VillageBuild.hut_centre(i)
			var yaw: float = float(Village.HUTS[i][2]) + 1.0
			var out := Vector2(sin(yaw), cos(yaw))
			var p: Vector2 = c + out * (3.0 * float(Village.HUTS[i][3]) + 4.0)
			main.player.global_position = main.area.ground(p.x, p.y) + Vector3(0, 0.1, 0)
			main.player.rotation.y = yaw + PI
			main.rig.yaw = yaw + PI
			main.rig.settle()
			main.rig.yaw = yaw + PI          # (looking away from the house, the camera between her and it)
			Input.action_press("move_back")
			var least := 9.0
			var short := 0
			for k in 150:
				await get_tree().physics_frame
				least = minf(least, main.rig._out)
				short += 1 if main.rig._out < 1.05 else 0
				if k % 50 == 49:
					await snap("wall%d_%d" % [i, k / 50])
			Input.action_release("move_back")
			print("wall ", i, " least ", snappedf(least, 0.01), " now ", snappedf(main.rig._out, 0.01), " short ", short)
	if args.has("gate"):
		GameState.items = {"emberblade": true, "wingshield": true}
		main.player.global_position = main.area.ground(0, VillageBuild.GATE_Z + 15.0) + Vector3(0, 0.1, 0)
		main.player.rotation.y = PI
		main.rig.yaw = 0.0
		Input.action_press("move_forward")
		await steps(50)
		Input.action_release("move_forward")
		await snap("gate_say")
		GameState.clear_all_messages()
		for k in 11:
			await steps(48)
			await snap("gate%02d" % k)
		print("open ", main.area.works.gate.is_open, " free ", not main.player.frozen)
	if args.has("wake"):
		main._begin_new_game()
		while not main.hud.cards_on:
			await get_tree().process_frame
		main.hud._card_skip_all = true
		await steps(110)
		for k in 4:
			await snap("wake%02d" % k)
			await steps(20)
		GameState.clear_message()
		for k in 14:
			await steps(20)
			await snap("wake%02d" % (k + 4))
		print("free ", not main.player.frozen)
	get_tree().quit()

func steps(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screens/view_%s.png" % n)
