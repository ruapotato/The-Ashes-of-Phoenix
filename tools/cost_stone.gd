extends Node3D
## What the dungeon stone costs the graphics card, with nothing else drawn: a wall and a floor filling the picture, in each
## material in turn, taken round several times so that others at work on the same card count for little (the least is kept).
##   ./godot --disable-vsync --resolution 1280x720 --path . res://tools/cost_stone.tscn -- play [old_bark=/path/to/shader]

var cam := Camera3D.new()
var wall := MeshInstance3D.new()
var flr := MeshInstance3D.new()


func _mats() -> Dictionary:
	var d := Dungeon.new()
	var out := {}
	out["toon masonry (old)"] = [d.stone_mat(Color(0.5, 0.45, 0.4), 1), d.stone_mat(Color(0.5, 0.45, 0.4), 0)]
	for st: int in [1, 2, 3]:
		d.surfaces = st
		out["style %d" % st] = [d.stone_mat(Color(0.5, 0.45, 0.4), 1), d.stone_mat(Color(0.5, 0.45, 0.4), 0)]
		out["style %d trim" % st] = [d.stone_mat(Color(0.5, 0.45, 0.4), 2), d.stone_mat(Color(0.5, 0.45, 0.4), 2)]
	Settings.graphics = 0
	for st: int in [1, 2, 3]:
		d.surfaces = st
		out["style %d low" % st] = [d.stone_mat(Color(0.5, 0.45, 0.4), 1), d.stone_mat(Color(0.5, 0.45, 0.4), 0)]
	Settings.graphics = 2
	var bark := ShaderMaterial.new()
	bark.shader = load("res://shaders/heartwood_bark.gdshader")
	out["heartwood bark"] = [bark, bark]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("old_bark="):
			var sh := Shader.new()
			sh.code = FileAccess.get_file_as_string(a.substr(9))
			var ob := ShaderMaterial.new()
			ob.shader = sh
			out["heartwood bark (old)"] = [ob, ob]
	d.free()
	return out


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	get_viewport().scaling_3d_scale = 2.0          # (four times the pixels: what the card does per pixel is what counts here)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.5)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	add_child(sun)
	var bw := BoxMesh.new()
	bw.size = Vector3(40, 20, 1)
	wall.mesh = bw
	wall.position = Vector3(0, 5, -8)
	add_child(wall)
	var bf := BoxMesh.new()
	bf.size = Vector3(40, 1, 40)
	flr.mesh = bf
	flr.position = Vector3(0, -0.5, -12)
	add_child(flr)
	cam.position = Vector3(0, 1.8, 0)
	cam.rotation.x = -0.25
	add_child(cam)
	cam.make_current()
	var vp: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var mats := _mats()
	var best := {}
	for round_ in 5:
		for k: String in mats:
			wall.material_override = mats[k][0]
			flr.material_override = mats[k][1]
			var ms: Array[float] = []
			for i in 70:
				await get_tree().process_frame
				if i > 20:
					ms.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
			ms.sort()
			best[k] = minf(best.get(k, 1e9), ms[ms.size() / 4])
	for k: String in best:
		print("STONE %-24s %.3f ms" % [k, best[k]])
	get_tree().quit()
