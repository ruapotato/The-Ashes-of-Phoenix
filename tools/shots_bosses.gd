extends Node
## The two slam bosses beaten their own way, as the shared bot (tools/elite_play.gd) plays them in their own rooms: a
## strip of frames from the moment it counts (screens/bstrip_<id>_<n>.png). Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 640x360 --path . res://tools/shots_bosses.tscn -- play [sentinel] [striker]

const ElitePlay := preload("res://tools/elite_play.gd")

var main: Node
var ember: EmberPlayer
var cam: Camera3D
var _held: Dictionary = {}


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	ember = main.player
	GameState.save_path = ""
	DirAccess.make_dir_recursive_absolute("res://screens")
	cam = Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	var args: Array = Array(OS.get_cmdline_user_args())
	if args.has("sentinel") or not args.has("striker"):
		await _one("sentinel", "sanctum", 0, Vector3(0, 0.1, -108.0), Vector3(0, 0, -120.0))
	if args.has("striker") or not args.has("sentinel"):
		await _one("striker", "forge", 2, Vector3(40.0, 0.1, -64.0), Vector3(33.0, 0, -60.0))
	get_tree().quit()


func hold(a: String, on: bool) -> void:
	if on != bool(_held.get(a, false)):
		if on:
			Input.action_press(a)
		else:
			Input.action_release(a)
	_held[a] = on


## `mid`: the middle of its room, which side the camera stays on.
func _one(id: String, area: String, chapter: int, at: Vector3, room_mid: Vector3) -> void:
	Chapters.begin(chapter)
	GameState.time_scale = 0.0
	GameState.set_time(11.0)
	GameState.max_hearts = 40
	GameState.heal_full()
	await main.goto(area, true)
	for i in 20:
		await get_tree().physics_frame
	main.hud.visible = false
	ember.global_position = at
	ember.velocity = Vector3.ZERO
	ember.reset_physics_interpolation()
	var boss: Warden = null
	var taken := 0
	var next := -1
	var side := 1.0
	for n in 60 * 150:
		GameState.clear_all_messages()
		GameState.heal_full()
		if boss == null or not is_instance_valid(boss):
			for e in get_tree().get_nodes_in_group("enemy"):
				if (id == "sentinel" and e is SanctumSentinel) or (id == "striker" and e is ForgeStriker):
					boss = e
			if boss == null:
				await get_tree().physics_frame
				continue
		if boss.hp <= 0 or taken >= 10:
			break
		var m: Dictionary = ElitePlay.warden(boss, ember)
		if n % 120 == 0:
			print("   %s %s hp %d  her %s  boss %s  pyres %d" % [id, boss._state, boss.hp, ember.global_position.snapped(Vector3.ONE * 0.1), boss.global_position.snapped(Vector3.ONE * 0.1), (boss as SanctumSentinel).pyres.size() if boss is SanctumSentinel else 0])
		var aim: Vector3 = m["aim"]
		if aim.length() > 0.01:
			main.rig.yaw = atan2(-aim.x, -aim.z)
			main.rig.rotation.y = main.rig.yaw
		hold("move_forward", m["fwd"])
		hold("block", m["block"])
		hold("jump", m["jump"])
		hold("attack", m["atk"] and not m["block"] and not bool(_held.get("attack", false)))
		hold("flare", m["flare"])
		await get_tree().physics_frame
		var trigger: bool = boss._state == "windup" and ((boss as SanctumSentinel).pyre_under_fists() != null if boss is SanctumSentinel else (boss as ForgeStriker).grate_open())
		if next < 0 and trigger:
			next = n
			var line: Vector3 = boss.global_position - ember.global_position
			var halfway: Vector3 = (boss.global_position + ember.global_position) * 0.5
			side = 1.0 if line.cross(Vector3.UP).dot(room_mid - halfway) >= 0.0 else -1.0
		if next >= 0 and n >= next:
			var mid: Vector3 = (boss.global_position + ember.global_position) * 0.5
			var line2: Vector3 = boss.global_position - ember.global_position
			line2.y = 0.0
			var across: Vector3 = line2.cross(Vector3.UP).normalized() * side
			cam.global_position = mid + across * clampf(line2.length() + 5.0, 7.0, 10.0) + Vector3(0, 3.2, 0)
			cam.look_at(mid + Vector3(0, 1.6, 0), Vector3.UP)
			cam.current = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://screens/bstrip_%s_%d.png" % [id, taken])
			print("wrote screens/bstrip_%s_%d.png  (%s)" % [id, taken, boss._state])
			main.rig.camera.current = true
			taken += 1
			next = n + 14
	for a: String in _held.keys():
		hold(a, false)
