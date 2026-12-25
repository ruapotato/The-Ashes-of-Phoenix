extends Node
## Renders review images of the shared props into res://screens/ without booting the game:
## the chest (shut, open, and from above), a pot breaking, and trees / bushes / rocks with their colliders drawn.
## `chasm` builds Hearthvale on its own (no player, no villagers) and looks into the gorge from several places.
## Usage: ./godot --path . res://tools/shots_props.tscn -- play [chest|pot|colliders|chasm]

const OUT := "res://screens/"

var _vp: SubViewport
var _cam: Camera3D
var _stage: Node3D


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var all: bool = not (args.has("chest") or args.has("pot") or args.has("colliders") or args.has("chasm"))
	if all or args.has("chest"):
		await _chest()
	if all or args.has("pot"):
		await _pot()
	if all or args.has("colliders"):
		await _colliders()
	if args.has("chasm"):
		await _chasm(10.0 if not args.has("night") else 23.0)
	get_tree().quit()


func _studio(size: Vector2i, sky: Color = Color(0.36, 0.40, 0.48)) -> void:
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
	env.background_color = sky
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
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 1.0
	sun.light_color = Color(1.0, 0.96, 0.9)
	sun.shadow_enabled = true
	_vp.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_vp.add_child(_cam)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	floor_mi.mesh = pm
	floor_mi.material_override = Mats.toon(Color(0.52, 0.50, 0.46), {"outline": 0.0, "tile_size": 1.2, "grain": 0.2})
	_stage.add_child(floor_mi)


func _look(from: Vector3, at: Vector3) -> void:
	_cam.position = from
	_cam.look_at(at)


func _snap(frames: int = 3) -> Image:
	for i in frames:
		await get_tree().process_frame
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


func _chest() -> void:
	_studio(Vector2i(640, 560))
	var tiles: Array[Image] = []
	var chest := Chest.new("", "")
	_stage.add_child(chest)
	_look(Vector3(1.9, 1.5, 2.6), Vector3(0, 0.42, 0))
	tiles.append(await _snap(6))
	_look(Vector3(-2.4, 0.9, 1.6), Vector3(0, 0.45, 0))
	tiles.append(await _snap())
	chest.set_opened()
	_look(Vector3(1.9, 1.5, 2.6), Vector3(0, 0.42, 0))
	tiles.append(await _snap())
	# from above and in front: straight into the hollow
	_look(Vector3(0.0, 2.9, 1.5), Vector3(0, 0.3, -0.05))
	tiles.append(await _snap())
	_look(Vector3(0.9, 2.2, 0.9), Vector3(0, 0.3, 0))
	tiles.append(await _snap())
	# from behind, where the lid leans back
	_look(Vector3(-1.6, 1.6, -2.6), Vector3(0, 0.5, -0.2))
	tiles.append(await _snap())
	_sheet(tiles, 3, "props_chest.png")


func _pot() -> void:
	_studio(Vector2i(560, 420))
	var tiles: Array[Image] = []
	seed(11)
	var pot := Pot.new()
	_stage.add_child(pot)
	var other := Pot.new()
	other.position = Vector3(0.9, 0, -0.3)
	_stage.add_child(other)
	var from := Node3D.new()
	from.position = Vector3(-0.3, 0, 1.4)
	_stage.add_child(from)
	_look(Vector3(1.3, 1.5, 3.4), Vector3(0.2, 0.45, 0))
	tiles.append(await _snap(6))
	pot.take_hit(from, 1)
	for wait: int in [3, 5, 8, 14, 40]:
		tiles.append(await _snap(wait))
	var burst := 0
	var drops := 0
	for c in _stage.get_children():
		if c is WorldBreak:
			burst += c.get_child_count()
		if c is HeartPickup or c is Sunstone:
			drops += 1
	print("pot: ", burst, " pieces still on the floor, ", drops, " thing(s) dropped")
	_sheet(tiles, 3, "props_pot.png")


## Draws every collider under `n` as a bright wireframe.
func _show_colliders(n: Node) -> void:
	for c in n.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape != null and not (c as CollisionShape3D).disabled:
			var mi := MeshInstance3D.new()
			mi.mesh = (c as CollisionShape3D).shape.get_debug_mesh()
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(0.2, 1.0, 1.0)
			m.no_depth_test = true
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.add_child(mi)
		_show_colliders(c)


func _colliders() -> void:
	_studio(Vector2i(900, 700), Color(0.55, 0.68, 0.85))
	var tiles: Array[Image] = []
	var land := Outdoor.new()
	land.setup(31)
	_stage.add_child(land)
	land.tree(-4.0, 0.0, 1.1)
	land.tree(3.5, -1.0, 1.4)
	for k in 6:
		land.bush(-3.0 + k * 1.9, 4.0)
	land.rock(-6.5, 3.0, 1.6)
	land.rock(7.0, 2.0, 0.9)
	land.signpost(0.0, 2.0, 0.3, "x")
	WorldProps.fence(land, [Vector2(-8, 6.5), Vector2(-2, 6.8)])
	WorldProps.crates(land, 9.0, 5.0, 3)
	WorldProps.haystack(land, 11.0, 0.0)
	_look(Vector3(1.0, 5.5, 20.0), Vector3(0.5, 2.4, 0))
	tiles.append(await _snap(6))
	_show_colliders(land)
	tiles.append(await _snap())
	_look(Vector3(-4.0, 9.0, 11.0), Vector3(-4.0, 3.6, 0))
	tiles.append(await _snap())
	# cut every bush that can be cut
	var cut := 0
	for c in land.get_children():
		if c is Bush:
			(c as Bush).take_hit(null, 1)
			cut += 1
	_look(Vector3(1.5, 3.0, 12.5), Vector3(1.5, 0.5, 4.0))
	tiles.append(await _snap(8))
	print("colliders: ", cut, " of 6 bushes were small enough to cut")
	_sheet(tiles, 2, "props_colliders.png")


func _chasm(hour: float) -> void:
	_studio(Vector2i(1280, 720))
	_stage.get_child(0).queue_free()        # no studio floor
	GameState.set_time(hour)
	var day: float = GameState.daylight()
	var env: Environment = (_vp.get_child(0) as WorldEnvironment).environment
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.015, 0.03, 0.10).lerp(Color(0.20, 0.36, 0.72), day)
	sky_mat.sky_horizon_color = Color(0.10, 0.15, 0.32).lerp(Color(1.0, 0.74, 0.52), day)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_color = Color(0.42, 0.52, 0.95).lerp(Color(0.72, 0.66, 0.78), day)
	env.ambient_light_energy = lerpf(0.52, 0.62, day)
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.14, 0.28).lerp(Color(1.0, 0.78, 0.6), day)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.0
	var sun: DirectionalLight3D = _vp.get_child(1)
	sun.rotation_degrees = Vector3(-34, -140, 0) if day > 0.5 else Vector3(-40, 60, 0)
	sun.light_energy = 1.25 if day > 0.5 else 0.5
	sun.light_color = Color(1.0, 0.90, 0.76) if day > 0.5 else Color(0.62, 0.74, 1.0)
	_cam.fov = 60.0
	_cam.far = 400.0
	var v: Node3D = (load("res://scripts/world/village.gd") as GDScript).new()
	_stage.add_child(v)
	var ember := EmberModel.new()
	ember.position = Vector3(43.3, v.call("land_at", 43.3, 2.2), 2.2)
	ember.rotation.y = PI / 2.0
	_stage.add_child(ember)
	ember.animate(0.016, 0.0)
	var tag: String = "" if day > 0.5 else "_night"
	var views: Array = [
		["edge", Vector3(40.2, 4.6, 5.2), Vector3(51.5, -6.0, -3.0)],
		["glide", Vector3(48.6, 2.6, 0.6), Vector3(51.0, -9.0, -16.0)],
		["down", Vector3(46.0, 3.4, 0.4), Vector3(50.2, -20.0, -1.5)],
		["along", Vector3(49.0, 13.0, 34.0), Vector3(49.5, -8.0, -6.0)],
		["east", Vector3(59.0, 3.2, -5.0), Vector3(46.0, -5.0, 2.0)],
		["fall", Vector3(45.0, 3.6, -10.0), Vector3(54.0, -6.0, -17.0)],
		["south", Vector3(44.5, 4.0, 12.0), Vector3(51.0, -7.0, 30.0)],
		["rim", Vector3(42.6, 2.9, -2.6), Vector3(45.5, 0.6, -7.0)],
	]
	for e: Array in views:
		_look(e[1], e[2])
		(await _snap(5)).save_png(OUT + "chasm_%s%s.png" % [e[0], tag])
		print("saved chasm_", e[0], tag, ".png")
