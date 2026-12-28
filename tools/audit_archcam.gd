extends Node
## The camera and the doorway columns of the Sanctum and the Shrine: with her back to the wall beside a doorway the
## camera must not come to rest inside a column (they are only looks; the camera alone feels them).
##   ./godot --headless --fixed-fps 60 --path . res://tools/audit_archcam.tscn -- play        (a window and `shots`: pictures)

## dungeon, the arch's middle, does its wall run along x, which side of the wall she stands on
const SPOTS: Array = [["sanctum", Vector3(0, 0, -14.5), true, -1.0], ["sanctum", Vector3(12.5, 0, -27), false, -1.0], ["shrine", Vector3(19.5, 0, -42.5), false, 1.0]]

var main: Node
var fails := 0


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in 40:
		await get_tree().physics_frame
	GameState.save_path = ""
	GameState.items = {"emberblade": true, "wingshield": true}
	for s: Array in SPOTS:
		if main.area_name != s[0]:
			await main.goto(s[0], true)
		var at: Vector3 = s[1]
		if not at.is_finite():
			at = Vector3(0, 0, -14.5) if not main.area.has_meta("first_arch") else main.area.get_meta("first_arch")
		for sx: float in [-1.0, 1.0]:
			var out: Vector3 = (Vector3(0, 0, 1) if s[2] else Vector3(1, 0, 0)) * float(s[3])
			var along: Vector3 = Vector3(1, 0, 0) if s[2] else Vector3(0, 0, 1)
			var col: Vector3 = at + along * 2.25 * sx + out * 0.66
			var her: Vector3 = col + out * 1.15
			var p: EmberPlayer = main.player
			p.frozen = true
			var worst := 9.0
			for k in 90:
				p.global_position = her + Vector3(0, 0.05, 0)
				p.velocity = Vector3.ZERO
				p.rotation.y = atan2(out.x, out.z)
				if k == 0:
					main.rig.yaw = atan2(-out.x, -out.z)
					main.rig.settle()
				main.rig.yaw = atan2(-out.x, -out.z)        # (the camera is asked to sit between her and the wall)
				GameState.clear_all_messages()
				await get_tree().physics_frame
				if k > 20:
					var c: Vector3 = (main.rig.camera as Camera3D).global_position
					if c.y < 3.6:
						worst = minf(worst, Vector2(c.x - col.x, c.z - col.z).length())
			var ok: bool = worst > 0.4
			fails += 0 if ok else 1
			print("%s  %s arch %s side %d: the camera keeps %.2f m from the column's middle" % ["PASS" if ok else "FAIL", s[0], at, int(sx), worst])
			if OS.get_cmdline_user_args().has("shots"):
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("res://screens/archcam_%s_%d_%d.png" % [s[0], int(at.z), int(sx)])
	print("audit_archcam: %d FAILED" % fails if fails > 0 else "audit_archcam: ALL PASSED")
	get_tree().quit()
