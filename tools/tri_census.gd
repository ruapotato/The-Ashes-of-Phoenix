extends Node
## Who owns the triangles of a place: every mesh under the area, added up by the node that holds it (two levels down)
## and by kind, with how far each is drawn. Says nothing of culling; it shows where to look.
##   ./godot --headless --path . res://tools/tri_census.tscn -- play village [g=0]

func _tris(m: Mesh) -> int:
	if m == null:
		return 0
	var n := 0
	for s in m.get_surface_count():
		if m is ArrayMesh:
			var am := m as ArrayMesh
			var il: int = am.surface_get_array_index_len(s)
			n += (il if il > 0 else am.surface_get_array_len(s)) / 3
		else:
			var arr: Array = m.surface_get_arrays(s)
			var idx: Variant = arr[Mesh.ARRAY_INDEX]
			n += ((idx as PackedInt32Array).size() if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 30:
		await get_tree().process_frame
	for a: String in args:
		if a.begins_with("g="):
			Settings.graphics = clampi(int(a.get_slice("=", 1)), 0, 2)
			Settings.apply_graphics()
	GameState.save_path = ""
	await main.goto(args[1] if args.size() > 1 else "village", true)
	for i in 200:
		await get_tree().process_frame
	var by: Dictionary = {}
	var who: Dictionary = {}
	var total := 0
	var stack: Array = [main.area]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var t := 0
		var kind := ""
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			var cnt: int = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			t = _tris(mm.mesh) * cnt
			kind = "multi"
		elif n is MeshInstance3D:
			t = _tris((n as MeshInstance3D).mesh)
			kind = "mesh"
		if t == 0:
			continue
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			kind += " hidden"
		var path: String = str(main.area.get_path_to(n))
		var parts: PackedStringArray = path.split("/")
		var top: Node = main.area.get_node(parts[0])
		var scr: Script = top.get_script()
		parts[0] = (scr.resource_path.get_file().get_basename() if scr != null else top.get_class()) + ":" + parts[0]
		var key: String = "%s | %s | %s | end %d | shadow %d" % [parts[0].rstrip("0123456789@"), (parts[1].rstrip("0123456789@") if parts.size() > 2 else ""), kind, int(gi.visibility_range_end), gi.cast_shadow]
		var e: Array = by.get(key, [0, 0])
		e[0] += t
		e[1] += 1
		by[key] = e
		if not who.has(key):
			who[key] = []
		(who[key] as Array).append(n)
		total += t
	var keys: Array = by.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return by[a][0] > by[b][0])
	print("CENSUS total %.2f M triangles in %d kinds" % [total / 1.0e6, keys.size()])
	for k: String in keys.slice(0, 40):
		print("CENSUS %8.2f M  x%-5d %s" % [by[k][0] / 1.0e6, by[k][1], k])
	if DisplayServer.get_name() != "headless":
		# with a window: what each kind really costs in the frame (shadow and outline passes and culling counted)
		main.player.global_position = Vector3(0, float(main.area.call("height_at", 0.0, 8.0)) + 0.2, 8) if main.area_name == "village" else main.player.global_position
		main.rig.yaw = PI
		for i in 60:
			await get_tree().process_frame
		var base: float = await _drawn()
		print("DRAWN %.2f M in all, %d draws" % [base / 1.0e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		for k: String in keys.slice(0, 14):
			for n: Node3D in who[k]:
				n.visible = false
			var d: float = await _drawn()
			for n: Node3D in who[k]:
				n.visible = true
			print("DRAWN %8.2f M less without  %s" % [(base - d) / 1.0e6, k])
		var sun: DirectionalLight3D = main.get("_sun")
		sun.shadow_enabled = false
		print("DRAWN %8.2f M less without  the sun's shadows" % [(base - await _drawn()) / 1.0e6])
		sun.shadow_enabled = true
	get_tree().quit()


func _drawn() -> float:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
