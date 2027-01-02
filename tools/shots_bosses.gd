extends Node
## The two slam bosses beaten their own way, as the shared bot (tools/elite_play.gd) plays them in their own rooms: a
## strip of frames from the moment it counts (screens/bstrip_<id>_<n>.png). Needs a window.
##   ./godot --fixed-fps 60 --disable-vsync --resolution 640x360 --path . res://tools/shots_bosses.tscn -- play [sentinel] [striker] [lodger] [patches] [other]
## (lodger, patches and other are played here by a few lines of their own: a jump strike; knocks on the winch; the egg.)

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
	var all: bool = not ["sentinel", "striker", "lodger", "patches", "other"].any(func(x: String) -> bool: return args.has(x))
	if all or args.has("sentinel"):
		await _one("sentinel", "sanctum", 0, Vector3(0, 0.1, -108.0), Vector3(0, 0, -120.0))
	if all or args.has("striker"):
		await _one("striker", "forge", 2, Vector3(40.0, 0.1, -64.0), Vector3(33.0, 0, -60.0))
	if all or args.has("lodger"):
		await _three("lodger", "shore", 2)
	if all or args.has("patches"):
		await _three("patches", "aerie", 8)
	if all or args.has("other"):
		await _three("other", "thehollow", 10)
	get_tree().quit()


## The Lodger (a jump strike tips it), Old Patches (the winch hauls it down), the Other One (her egg broken, then the hatch).
func _three(id: String, area: String, chapter: int) -> void:
	Chapters.begin(chapter)
	GameState.time_scale = 0.0
	GameState.set_time(11.0)
	GameState.max_hearts = 40
	GameState.heal_full()
	await main.goto(area, true)
	for i in 20:
		await get_tree().physics_frame
	main.hud.visible = false
	var f: Node = main.area
	var foe: Node3D = null
	var mid := Vector3.ZERO
	match id:
		"lodger":
			var at: Vector3 = f.call("ground", 46.0, 22.0)
			foe = ShoreFoeLodger.new(1)
			foe.position = at + Vector3(0, 0.1, 0)
			f.add_child(foe)
			ember.global_position = at + Vector3(0, 0.3, 4.0)
			mid = at
		"patches":
			ember.global_position = AerieLofts.DRY + Vector3(0, 0.1, 8.5)
			mid = AerieLofts.DRY
		"other":
			ember.global_position = HollowMiddle.BLACK + Vector3(-8.9, 0.1, 0)
			mid = HollowMiddle.BLACK
	ember.velocity = Vector3.ZERO
	ember.reset_physics_interpolation()
	var taken := 0
	var next := -1
	var side := 1.0
	var since := 0
	for n in 60 * 150:
		GameState.clear_all_messages()
		GameState.heal_full()
		if id == "patches" and foe == null:
			foe = f.get("patches")
		if id == "other" and foe == null:
			foe = f.get("other")
		if foe == null or not is_instance_valid(foe) or taken >= 10:
			if foe == null:
				await get_tree().physics_frame
				continue
			break
		var go := Vector3.ZERO
		var fwd := false
		var atk := false
		var blk := false
		var jmp := false
		var egg := false
		var d: Vector3 = foe.global_position - ember.global_position
		d.y = 0.0
		var trigger := false
		match id:
			"lodger":
				var c := foe as ShoreFoeLodger
				go = d
				if c.state == "tumbled":
					fwd = d.length() > 1.0
					atk = d.length() < 1.6
				else:
					since += 1
					fwd = d.length() > 2.0
					if d.length() < 2.3 and ember.is_on_floor() and since > 30:
						jmp = true
						since = 0
					elif not ember.is_on_floor() and ember.velocity.y < 1.0:
						atk = true
				trigger = jmp
			"patches":
				var b := foe as AeriePatches
				var w: Vector3 = b._winch.global_position - ember.global_position
				w.y = 0.0
				if b.open_():
					go = d
					fwd = d.length() > 1.5
					atk = d.length() < 2.5
				elif b.state in ["aim", "stoop"]:
					go = d
					blk = true
				else:
					go = w
					fwd = w.length() > 1.7
					atk = w.length() < 1.9 and b.state in ["circle", "rise"]
				trigger = b.turns >= 2
			"other":
				var o := foe as HollowOther
				var mine: PhoenixEgg = PhoenixEgg.out(get_tree())
				if o.open_():
					go = d
					fwd = d.length() > 1.3
					atk = d.length() < 2.1
				elif o.state in ["swing_up", "swing"] and d.length() < 4.2:
					go = d
					blk = true
				elif o.state in ["leap_up", "leap", "air", "dive_up", "dive"]:
					go = d.cross(Vector3.UP)
					fwd = true
				elif ember.hatching or o._copy != "":
					go = d
				elif mine == null and o.grey == null:
					go = d
					egg = ember.is_on_floor()
				elif o.grey != null and is_instance_valid(o.grey):
					go = o.grey.global_position - ember.global_position
					go.y = 0.0
					fwd = go.length() > 1.0
					atk = go.length() < 1.6
				elif mine != null:
					var fe: Vector3 = ember.global_position - mine.global_position
					fe.y = 0.0
					if fe.length() < 2.2:
						go = fe
						fwd = true
					else:
						go = d
						egg = true
				trigger = o.broken > 0
		if go.length() > 0.01:
			main.rig.yaw = atan2(-go.x, -go.z)
			main.rig.rotation.y = main.rig.yaw
		hold("move_forward", fwd)
		hold("block", blk)
		hold("jump", jmp)
		hold("attack", atk and not blk and not bool(_held.get("attack", false)))
		hold("egg", egg and Engine.get_physics_frames() % 2 == 0)
		await get_tree().physics_frame
		if next < 0 and trigger:
			next = n
			var line: Vector3 = foe.global_position - ember.global_position
			side = 1.0 if line.cross(Vector3.UP).dot(mid - (foe.global_position + ember.global_position) * 0.5) >= 0.0 else -1.0
		if next >= 0 and n >= next and is_instance_valid(foe):
			var m: Vector3 = (foe.global_position + ember.global_position) * 0.5
			var line2: Vector3 = foe.global_position - ember.global_position
			line2.y = 0.0
			var across: Vector3 = line2.cross(Vector3.UP).normalized() * side if line2.length() > 0.2 else Vector3.RIGHT
			var far: float = 4.0 if id == "lodger" else clampf(line2.length() + 5.0, 7.0, 10.0)
			cam.global_position = m + across * far + Vector3(0, 2.4 if id == "lodger" else 3.4, 0)
			cam.look_at(m + Vector3(0, 0.6 if id == "lodger" else 1.4, 0), Vector3.UP)
			cam.current = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://screens/bstrip_%s_%d.png" % [id, taken])
			print("wrote screens/bstrip_%s_%d.png  (%s)" % [id, taken, foe.get("state")]
			main.rig.camera.current = true
			taken += 1
			next = n + (6 if id == "lodger" else 16)
	for a: String in _held.keys():
		hold(a, false)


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
