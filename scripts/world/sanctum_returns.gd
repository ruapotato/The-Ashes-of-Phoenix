class_name SanctumReturns
extends SanctumSteps
## The Sanctum's west wing, behind the third lock:
##
##   13a The Hall of Shutters     one ray of fire, three mirrors to turn, and an eye that wants to see it
##   13b The Wheel of Returning   a great wheel over the embers: she rides it up one side of a wall and down the other
##   13  The Tally Vault          riddle 3: three things to count, all of them in the room; the boss key
##
## Everything west of x = -37.5 lies further out than it used to: the vault is 50 m west of where it was built first.

const SHUTTER_TEXT := "THE HALL OF MIRRORS\n\nThe fire goes straight until a mirror turns it.\n\nThe eye by the door is waiting for it."
const TALLY_TEXT := "THE COUNTING ROOM\n\nLook across the gap and count.\n\nHow many FIRES are burning?\nHow many stone birds on the wall have their WINGS open?\nHow many EGGS are in the nest?\n\nTurn each wheel to its number. Then pull the chain."
const TALLY := {"flame": 4, "wing": 2, "egg": 3}
const VAULT_X := -50.0                         # how far the vault stands west of its old place
const WHEEL := Vector3(-49.0, 5.2, -88.0)
const WHEEL_R := 7.0
const WHEEL_TURN := 27.0                       # seconds to go right round

var mirrors: Array = []                        # {node, at, turn (0-3), inter}
var _rays: Array[MeshInstance3D] = []
var _ray_mat: StandardMaterial3D
var _eye_mat: ShaderMaterial
var _door_eye: StaticBody3D
var _shutters_done := false
var _wheel_arm: Node3D
var _wheel_boards: Array[AnimatableBody3D] = []
var _wheel_a := 0.0
var _wheels: Dictionary = {}                   # the tally: id -> {n, marks, inter}
var _tally_done := false
var _tally_misses := 0
var _tally_ring: Node3D
var _boss_chest: Chest
var _home_statue: Interactable


func _build_west() -> void:
	_build_shutters()
	_build_wheel()
	_build_tally()


func _restore_west() -> void:
	if done("shutters") or done("tally"):
		_shutters_done = true
		for i in mirrors.size():
			mirrors[i]["turn"] = int(MIRRORS[i][2])
			(mirrors[i]["node"] as Node3D).rotation.y = int(MIRRORS[i][2]) * PI * 0.25
			(mirrors[i]["inter"] as Interactable).enabled = false
		_set_door(_door_eye, true)
	if done("tally"):
		_tally_done = true
		for id: String in _wheels:
			_wheels[id]["n"] = int(TALLY[id])
			_show_wheel(id)
			(_wheels[id]["inter"] as Interactable).enabled = false
		_tally_ring.position.y = -0.55
		_reveal(_boss_chest, true)
		_home_statue.enabled = true
	_cast_ray()


func _tick_west(delta: float) -> void:
	if GameState.message_text == "":
		_turn_great_wheel(delta)


# ------------------------------------------------------------------ 13a. the hall of shutters

const RAY_Y := 1.35
const RAY_FROM := Vector3(-16.5, RAY_Y, -78.0)
const RAY_EYE := Vector3(-36.7, RAY_Y, -79.2)      # (between two buttresses, where it is seen from everywhere)
## Each mirror: where it stands, how it stands at first, how it must stand (eighths of a turn; two sides alike).
const MIRRORS: Array = [[Vector3(-16.5, 0, -95.5), 2, 3], [Vector3(-28.0, 0, -95.5), 3, 1], [Vector3(-28.0, 0, -79.2), 2, 1]]


func _build_shutters() -> void:
	_own_stone(Color(0.52, 0.50, 0.56), Color(0.36, 0.34, 0.44), Color(0.66, 0.60, 0.58))
	banner_color = Color(0.86, 0.62, 0.10)
	var tall := 9.0
	chamber(-37, -13, -77, -99, {"w": [-88.0]}, ["e"])
	_adorn(-37, -13, -77, -99, {"e": [-88.0], "w": [-88.0], "n": [], "s": []}, false, tall)
	_cut_corners(-37, -13, -77, -99, 3.4, ["ne", "se", "nw"], 0.0, 12.75, tall - 1.2)
	_revives.append([_rect(-37, -13, -77, -99), Vector3(-15, 0.3, -88)])
	_arch(Vector3(-37.5, 0, -88), false)
	_door_eye = door_at(Vector3(-37.5, 0, -88.0), false, true)
	_border(-37, -13, -77, -99, 1.9)
	_round_floor(Vector3(-24.6, 0, -87.6), 4.4, 8)
	_crown_light(Vector3(-24.6, 12.4, -87.6), 6.8, 1.6, 16.0, 2.2)
	_bird_recess(Vector3(-22.3, 0, -98.98), 0.0)
	_jar_recess(Vector3(-32.6, 0, -98.98), 0.0)
	_ray_mat = StandardMaterial3D.new()
	_ray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ray_mat.albedo_color = Color(1.0, 0.72, 0.28, 0.72)
	_ray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ray_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ray_mat.disable_receive_shadows = true
	# the fire behind its shutter: a brass throat in the south wall
	var lens := Node3D.new()
	lens.position = RAY_FROM
	_root.add_child(lens)
	_part(lens, MeshKit.column([[-1.0, 0.85, 0.85], [-0.5, 0.80, 0.80], [-0.1, 0.52, 0.52], [0.25, 0.40, 0.40], [0.32, 0.46, 0.46], [0.36, 0.40, 0.40], [0.10, 0.30, 0.30]], 18), _gold, Vector3.ZERO).rotation.x = -PI * 0.5
	_part(lens, _ball, _lava, Vector3(0, 0, -0.12), Vector3(0.29, 0.29, 0.12))
	_block(Vector3(1.3, 0.8, 1.3), RAY_FROM * Vector3(1, 0, 1) + Vector3(0, 0.40, 0.3), _stone_dark)
	_glow(RAY_FROM + Vector3(0, 0.6, -1.0), Color(1.0, 0.62, 0.25), 3.0, 7.0)
	# the eye it is to be shown to, in the west wall beside the door it keeps
	var eye := Node3D.new()
	eye.position = RAY_EYE
	eye.rotation.y = PI * 0.5
	_root.add_child(eye)
	_eye_mat = Mats.toon(Color(0.16, 0.12, 0.12), {"outline": 0.0, "spec": 1.0})
	_part(eye, MeshKit.ring(0.62, 0.62, Vector2(0.12, 0.10), 30), _gold, Vector3.ZERO).rotation.x = PI * 0.5
	for sy: float in [-1.0, 1.0]:
		_part(eye, MeshKit.tube(MeshKit.bezier(Vector3(-1.15, 0, 0), Vector3(-0.5, sy * 0.95, 0.06), Vector3(0.5, sy * 0.95, 0.06), Vector3(1.15, 0, 0), 12), MeshKit.taper(13, Vector2(0.03, 0.03), Vector2(0.10, 0.08), 0.5), 8, Vector3.BACK), _gold, Vector3.ZERO)
	_part(eye, _ball, _eye_mat, Vector3(0, 0, 0.02), Vector3(0.44, 0.44, 0.16))
	for i in MIRRORS.size():
		_mirror(i)
	for k in 8:
		var ray := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.075
		cyl.bottom_radius = 0.075
		cyl.height = 1.0
		cyl.radial_segments = 8
		cyl.rings = 0
		ray.mesh = cyl
		ray.material_override = _ray_mat
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ray.visible = false
		_root.add_child(ray)
		_rays.append(ray)
	_tablet(Vector3(-17.6, 0, -86.0), PI * 0.5 + 0.35, "Read the tablet", SHUTTER_TEXT)
	for z: float in [-82.6, -92.8]:
		_torch(Vector3(-13.6, 3.0, z))
	_torch(Vector3(-36.4, 3.2, -92.4))
	_torch(Vector3(-36.4, 3.2, -83.6))
	_torch(Vector3(-22.3, 4.9, -98.4))
	_great_pillar(Vector3(-20.6, 0, -82.4), tall)
	_great_pillar(Vector3(-32.6, 0, -83.6), tall)
	_great_pillar(Vector3(-32.6, 0, -92.4), tall)
	_great_pillar(Vector3(-20.6, 0, -92.4), tall)
	pots([Vector3(-14.2, 0, -84.0), Vector3(-22.4, 0, -77.9), Vector3(-21.6, 0, -78.0), Vector3(-36.2, 0, -94.6)])
	_when(_rect(-35, -14.5, -77.5, -98.5), func() -> void:
		_foe("cinderling", Vector3(-30.5, 0.3, -86.0))
		_foe("cinderling", Vector3(-24.0, 0.3, -95.0))
		GameState.show_message("Flick: \"Look at that beam of fire! It hits the mirror and stops.\""))
	_own_stone()


## A round mirror of polished bronze on a turning foot.
func _mirror(i: int) -> void:
	var at: Vector3 = MIRRORS[i][0]
	var b := StaticBody3D.new()
	b.position = at
	_root.add_child(b)
	WorldProps.cyl(b, 0.55, 2.0)
	_part(b, MeshKit.column([[0.0, 0.62, 0.62], [0.16, 0.56, 0.56], [0.24, 0.34, 0.34], [0.55, 0.20, 0.20], [0.62, 0.26, 0.26]], 14), _trim, Vector3.ZERO)
	var head := Node3D.new()
	b.add_child(head)
	head.rotation.y = int(MIRRORS[i][1]) * PI * 0.25
	var shine := Mats.toon(Color(1.0, 0.86, 0.58), {"spec": 1.0, "emission": Color(0.28, 0.18, 0.06), "outline": 0.0, "rim": 0.6})
	_part(head, MeshKit.column([[-0.035, 0.70, 0.70], [0.035, 0.70, 0.70]], 32), shine, Vector3(0, RAY_Y, 0)).rotation.x = PI * 0.5
	_part(head, MeshKit.ring(0.72, 0.72, Vector2(0.07, 0.07), 32), _gold, Vector3(0, RAY_Y, 0)).rotation.x = PI * 0.5
	_part(head, MeshKit.gem(6, 0.5, 0.9, 0.9, 0.1), _gold, Vector3(0, RAY_Y + 0.92, 0), Vector3(0.18, 0.26, 0.18))
	for sx: float in [-1.0, 1.0]:
		_part(head, MeshKit.tube(PackedVector3Array([Vector3(0, 0.58, 0), Vector3(sx * 0.52, 0.72, 0), Vector3(sx * 0.80, RAY_Y - 0.1, 0)]), [0.07, 0.06, 0.05], 7), _gold, Vector3.ZERO)
	var it := Interactable.new("Turn the mirror", 1.9, func() -> void: _turn_mirror(i))
	it.position = Vector3(0, 1.0, 0)
	b.add_child(it)
	mirrors.append({"node": head, "at": at, "turn": int(MIRRORS[i][1]), "inter": it, "yaw": head.rotation.y})


func _turn_mirror(i: int) -> void:
	if _shutters_done:
		return
	var m: Dictionary = mirrors[i]
	m["turn"] = (int(m["turn"]) + 1) % 4
	m["yaw"] = float(m["yaw"]) + PI * 0.25
	Sfx.play("stone", -11.0, 1.9)
	create_tween().tween_property(m["node"], "rotation:y", float(m["yaw"]), 0.25).set_trans(Tween.TRANS_SINE)
	_cast_ray()


## Follows the fire from mirror to mirror, draws it, and sees whether the eye is looking at it.
func _cast_ray() -> bool:
	var p: Vector3 = RAY_FROM
	var way := Vector3(0, 0, -1)
	var seen := false
	var used := 0
	for k in _rays.size():
		# the nearest mirror this way, or the eye, or a wall
		var best := 60.0
		var hit := -1
		for i in mirrors.size():
			var to: Vector3 = (mirrors[i]["at"] as Vector3) + Vector3(0, RAY_Y, 0) - p
			var ahead: float = to.dot(way)
			if ahead > 0.4 and ahead < best and (to - way * ahead).length() < 0.35:
				best = ahead
				hit = i
		if hit < 0:
			best = _to_wall(p, way)
			var end: Vector3 = p + way * best
			seen = end.distance_to(RAY_EYE) < 0.9
		_draw_ray(k, p, p + way * best)
		used = k + 1
		if hit < 0:
			break
		p += way * best
		var a: float = int(mirrors[hit]["turn"]) * PI * 0.25
		var n := Vector3(sin(a), 0, cos(a))
		var into: float = way.dot(n)
		if absf(into) < 0.1:
			continue                        # edge on: it goes by
		way = (way - n * 2.0 * into).normalized()
	for k in range(used, _rays.size()):
		_rays[k].visible = false
	_eye_mat.set_shader_parameter("emission", Color(3.0, 1.3, 0.25) if seen else Color(0, 0, 0))
	if seen and not _shutters_done and is_inside_tree() and _restored:
		_shutters_done = true
		for m: Dictionary in mirrors:
			(m["inter"] as Interactable).enabled = false
		mark("shutters")
		Sfx.play("item", -8.0, 0.8)
		_move_door(_door_eye, true)
		GameState.show_message("The fire hits the stone eye, and it starts to glow.\n\nThe door next to it opens.")
	return seen


## How far the ray goes before it meets the wall of this room (its corners are cut).
func _to_wall(p: Vector3, way: Vector3) -> float:
	var best := 60.0
	for e: Array in [[Vector3(1, 0, 0), -13.0], [Vector3(-1, 0, 0), 36.7], [Vector3(0, 0, 1), -77.3], [Vector3(0, 0, -1), 98.9]]:
		var n: Vector3 = e[0]
		var d: float = way.dot(n)
		if d > 0.01:
			best = minf(best, (float(e[1]) - p.dot(n)) / d)
	return maxf(best, 0.1)


func _draw_ray(k: int, a: Vector3, b: Vector3) -> void:
	var r: MeshInstance3D = _rays[k]
	r.visible = true
	var way: Vector3 = (b - a).normalized()
	var side: Vector3 = Vector3.UP.cross(way).normalized()
	r.transform = Transform3D(Basis(side, way * a.distance_to(b), side.cross(way)), (a + b) * 0.5)


# ------------------------------------------------------------------ 13b. the wheel of returning

func _build_wheel() -> void:
	_own_stone(Color(0.60, 0.40, 0.34), Color(0.46, 0.24, 0.22), Color(0.76, 0.54, 0.40))
	banner_color = Color(0.80, 0.22, 0.06)
	var tall := 15.0
	var x0 := -60.0
	var x1 := -38.0
	_wall(x0 - 0.5, x1 + 0.5, -82.5, true, -8.0, tall)
	_wall(x0 - 0.5, x1 + 0.5, -93.5, true, -8.0, tall)
	# (its end walls stand half inside their neighbours', and their doorways are a finger wider: no face in one plane)
	for x: float in [x0 - 0.05, x1 + 0.05]:
		_wall(-94.0, -90.04, x, false, -8.0, tall)
		_wall(-85.96, -82.0, x, false, -8.0, tall)
		_wall(-90.04, -85.96, x, false, 3.64, tall)
		_wall(-90.04, -85.96, x, false, -8.0, -1.03)
	_arch(Vector3(x0 - 0.5, 0, -88), false)
	_block(Vector3(x1 - x0 + 2.0, 0.5, 13.0), Vector3(-49, tall + 0.2, -88), Mats.toon(Color(0.13, 0.08, 0.07), {"outline": 0.0, "rim": 0.0}), false)
	_floor(-41.4, -38.0, -83, -93, 0.0, 8.0)
	_floor(-60.0, -56.6, -83, -93, 0.0, 8.0)
	for x: float in [-41.35, -56.65]:
		_block(Vector3(0.22, 0.12, 10.0), Vector3(x, 0.02, -88), _gold, false)
	_pit(-56.6, -41.4, -83, -93, [])
	# a landing-stage on each side, out to where the boards go by
	for e: Array in [[-42.6, -41.2], [-56.8, -55.4]]:
		_floor(e[0], e[1], -86.2, -89.8, -0.012, 0.7, _trim)
	for x: float in [-42.5, -55.5]:
		_block(Vector3(0.16, 0.12, 3.6), Vector3(x, 0.0, -88), _gold, false)
	# the wall she has to get past: nothing goes through it but the wheel, and nobody climbs it
	for z: float in [-84.2, -91.8]:
		var w := _block(Vector3(1.2, 18.5, 2.4), Vector3(-49, 1.75, z), _stone_dark)
		w.set_meta("no_grab", true)
	for z: float in [-85.4, -90.6]:
		_part(_root, MeshKit.column([[-7.0, 0.62, 0.62], [4.2, 0.50, 0.50], [4.7, 0.80, 0.80], [5.7, 0.80, 0.80], [5.9, 0.5, 0.5], [11.0, 0.44, 0.44]], 11), _trim, Vector3(-49, 0, z))
	# the wheel
	_wheel_arm = Node3D.new()
	_wheel_arm.position = WHEEL
	_root.add_child(_wheel_arm)
	var iron := Mats.toon(Color(0.20, 0.17, 0.18), {"outline": 0.012, "spec": 0.6, "grain": 0.3})
	_part(_wheel_arm, MeshKit.column([[-2.7, 0.34, 0.34], [2.7, 0.34, 0.34]], 14), iron, Vector3.ZERO).rotation.x = PI * 0.5
	for z: float in [-2.05, 2.05]:
		for e: Array in [[WHEEL_R, 0.16, _gold], [WHEEL_R - 0.55, 0.09, _trim], [2.0, 0.14, _gold]]:
			_part(_wheel_arm, MeshKit.ring(e[0], e[0], Vector2(e[1], 0.12), 60), e[2], Vector3(0, 0, z)).rotation.x = PI * 0.5
		_part(_wheel_arm, MeshKit.gem(8, 0.5, 0.35, 0.35, 0.1), _gold, Vector3(0, 0, z + signf(z) * 0.5), Vector3(1.7, 1.7, 0.6))
		for k in 12:
			var a: float = TAU * k / 12.0
			var o := Vector3(cos(a), sin(a), 0)
			var side := Vector3(-o.y, o.x, 0)
			if k % 2 == 0:
				_part(_wheel_arm, MeshKit.tube(PackedVector3Array([o * 0.3 + Vector3(0, 0, z), o * WHEEL_R + Vector3(0, 0, z)]), [0.16, 0.11], 8), _trim, Vector3.ZERO)
			else:                 # a feather between every two spokes
				_part(_wheel_arm, MeshKit.tube(MeshKit.bezier(o * 2.0 + Vector3(0, 0, z), o * 3.4 + side * 0.5 + Vector3(0, 0, z), o * 4.9 + side * 0.4 + Vector3(0, 0, z), o * 6.3 - side * 0.35 + Vector3(0, 0, z), 9), MeshKit.taper(10, Vector2(0.05, 0.03), Vector2(0.30, 0.04), 0.55), 8, side), _gold, Vector3.ZERO)
	for k in 6:
		var b := AnimatableBody3D.new()
		b.collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(2.7, 0.3, 3.6)
		cs.shape = sh
		cs.position.y = -0.15
		b.add_child(cs)
		_part(b, MeshKit.round_box(Vector3(2.7, 0.26, 3.6), 0.06, 0.03, k), _stone, Vector3(0, -0.15, 0))
		for sx: float in [-1.0, 1.0]:
			_part(b, MeshKit.round_box(Vector3(0.18, 0.34, 3.68), 0.05), _gold, Vector3(sx * 1.28, -0.16, 0))
		for z: float in [-1.92, 1.92]:
			_part(b, MeshKit.column([[-0.16, 0.16, 0.16], [0.16, 0.16, 0.16]], 12), iron, Vector3(0, -0.15, z)).rotation.x = PI * 0.5
		_root.add_child(b)
		_wheel_boards.append(b)
	_turn_great_wheel(0.0)
	for e: Vector3 in [Vector3(-38.6, 3.0, -84.6), Vector3(-38.6, 3.0, -91.4), Vector3(-59.4, 3.0, -84.6), Vector3(-59.4, 3.0, -91.4)]:
		_torch(e)
	_glow(Vector3(-43.5, 9.0, -88.0), Color(1.0, 0.74, 0.44), 3.0, 13.0)
	_glow(Vector3(-54.5, 9.0, -88.0), Color(1.0, 0.74, 0.44), 3.0, 13.0)
	_tablet(Vector3(-39.4, 0, -84.4), 0.0, "Read the plaque", "THE TURNING WHEEL\n\nThe steps go up on one side and down on the other.")
	pots([Vector3(-39.0, 0, -92.3), Vector3(-39.9, 0, -92.4), Vector3(-59.2, 0, -83.8)])
	zone(-42.7, -38, -83, -93, Vector3(-39.4, 0.3, -88.0))
	zone(-60, -55.4, -83, -93, Vector3(-58.6, 0.3, -88.0))
	_revives.append([_rect(-41.4, -38, -83, -93), Vector3(-35.0, 0.3, -88.0)])
	_revives.append([_rect(-60, -56.6, -83, -93), Vector3(-58.6, 0.3, -88.0)])
	_when(_rect(-41.4, -38, -83, -93), func() -> void:
		GameState.show_message("Flick: \"It's like a big water wheel. Can we ride on it?\""))
	_own_stone()


## Round it goes: up on this side, over the wall, down on the other. The boards hang level.
func _turn_great_wheel(delta: float) -> void:
	_wheel_a = fposmod(_wheel_a + delta * TAU / WHEEL_TURN, TAU)
	_wheel_arm.rotation.z = _wheel_a
	for k in _wheel_boards.size():
		var a: float = _wheel_a + TAU * k / _wheel_boards.size()
		_wheel_boards[k].position = WHEEL + Vector3(cos(a) * WHEEL_R, sin(a) * WHEEL_R, 0)


# ------------------------------------------------------------------ 13. the tally vault (riddle 3, boss key)

func _build_tally() -> void:
	_own_stone(Color(0.56, 0.62, 0.56), Color(0.30, 0.42, 0.42), Color(0.62, 0.64, 0.54))
	banner_color = Color(0.12, 0.42, 0.40)
	var d := VAULT_X
	chamber(-31 + d, -11 + d, -80, -96, {"e": [-88.0]}, [], false)
	_adorn(-31 + d, -11 + d, -80, -96, {"e": [-88.0]}, true)
	_floor(-17 + d, -11 + d, -80, -96, 0.0, 8.0)
	_floor(-31 + d, -25 + d, -80, -96, -1.5, 6.5)
	_pit(-25 + d, -17 + d, -80, -96, [])
	_block(Vector3(16, 8, 1), Vector3(-24 + d, -4, -96.5), _stone_dark)
	_block(Vector3(16, 8, 1), Vector3(-24 + d, -4, -79.5), _stone_dark)
	_block(Vector3(1, 8, 18), Vector3(-31.5 + d, -4, -88), _stone_dark)
	_torch(Vector3(-11.6 + d, 3.0, -82.0))
	_torch(Vector3(-11.6 + d, 3.0, -94.0))
	zone(-17 + d, -11 + d, -80, -96, Vector3(-13 + d, 0.3, -88))
	zone(-31 + d, -25 + d, -80, -96, Vector3(-28 + d, -1.2, -84))
	_revives.append([_rect(-31 + d, -11 + d, -80, -96), Vector3(-13 + d, 0.3, -88)])
	_tablet(Vector3(-12.6 + d, 0, -84.2), -0.9, "Read the tablet", TALLY_TEXT)
	for e: Array in [["flame", -16.0], ["wing", -14.0], ["egg", -12.0]]:
		_wheel(str(e[0]), Vector3(float(e[1]) + d, 0, -94.6))
	# ---- what there is to count: all of it over there, in plain sight of the ledge
	_things_to_count(d)
	# the chain that asks the wheels
	_tally_ring = Node3D.new()
	_root.add_child(_tally_ring)
	_part(_tally_ring, MeshKit.tube(PackedVector3Array([Vector3(-14.5 + d, 5.2, -80.4), Vector3(-14.5 + d, 1.6, -80.4)]), [0.04, 0.04], 6), _gold, Vector3.ZERO)
	_part(_tally_ring, MeshKit.ring(0.20, 0.20, Vector2(0.045, 0.045), 18), _gold, Vector3(-14.5 + d, 1.42, -80.4)).rotation.x = PI / 2.0
	_block(Vector3(0.6, 0.4, 0.5), Vector3(-14.5 + d, 4.5, -80.25), _trim, false)
	var pull := Interactable.new("Pull the chain", 2.2, _pull_chain)
	pull.position = Vector3(-14.5 + d, 1.2, -80.8)
	pull.name = "TallyChain"
	_root.add_child(pull)
	_boss_chest = key_chest(Vector3(-28.0 + d, -1.5, -85.2), PI / 2.0, true, "bk")
	_stash(_boss_chest)
	_boss_chest.opened.connect(func() -> void:
		_home_statue.enabled = true
		GameState.set_objective("See what is behind the great door")
		GameState.show_message("Flick: \"That key is shaped like a feather! And look, the stone bird is waking up.\""))
	warp_statue(Vector3(-28.0 + d, -1.5, -81.6), PI, "Ride the ember back to the ledge", Vector3(-13 + d, 0.3, -88))
	_home_statue = warp_statue(Vector3(-30.2 + d, -1.5, -93.6), PI * 0.5, "Ride the ember back to the Gallery of Ages", Vector3(-7.5, 0.3, -88))
	_home_statue.enabled = false
	pots([Vector3(-12.2 + d, 0, -81.0), Vector3(-12.0 + d, 0, -92.2), Vector3(-26.0 + d, -1.5, -95.0), Vector3(-30.2 + d, -1.5, -83.6)])
	_when(_rect(-17 + d, -11 + d, -80, -96), func() -> void:
		GameState.show_message("Flick: \"This one is about counting. That should be easy!\"\n\nHe looks across the gap.\n\nFlick: \"The things we have to count are over there. I can see fires, birds, and some eggs in a nest.\""))
	_own_stone()


func _things_to_count(d: float) -> void:
	# fires: six bowls on chains over the gap, and four of them burning
	var cold := Mats.toon(Color(0.24, 0.20, 0.21), {"outline": 0.0, "grain": 0.5})
	for e: Array in [[-19.0, 3.9, -82.4, true], [-22.6, 3.1, -83.8, false], [-20.2, 4.5, -86.6, true], [-23.4, 3.9, -90.0, true], [-19.4, 3.3, -92.2, false], [-22.4, 4.7, -94.0, true]]:
		var at := Vector3(float(e[0]) + d, float(e[1]), float(e[2]))
		_chain(Vector3(at.x, 8.4, at.z), 8.4 - at.y - 0.75)
		_part(_root, MeshKit.column([[-0.34, 0.06, 0.06], [-0.26, 0.30, 0.30], [0.0, 0.52, 0.52], [0.10, 0.56, 0.56], [0.10, 0.46, 0.46], [-0.02, 0.40, 0.40]], 14), _gold, at)
		for k in 3:
			var a: float = TAU * k / 3.0
			_part(_root, MeshKit.tube(PackedVector3Array([at + Vector3(cos(a) * 0.52, 0.08, sin(a) * 0.52), at + Vector3(cos(a) * 0.2, 0.60, sin(a) * 0.2), at + Vector3(0, 0.86, 0)]), [0.03, 0.025, 0.03], 6), _gold, Vector3.ZERO)
		if e[3]:
			_flames(_root, 0.85).position = at
			_glow(at + Vector3(0, 0.6, 0), Color(1.0, 0.55, 0.2), 1.7, 6.0)
		else:
			_part(_root, MeshKit.blob(5, 0.3, 1.6, 0.4), cold, at + Vector3(0, 0.02, 0), Vector3(0.36, 0.12, 0.36))
	# birds: five of them on brackets along the far wall, and two with their wings open
	var stone_ := Mats.toon(Color(0.74, 0.64, 0.54), {"outline": 0.014, "grain": 0.2, "grain_scale": 3.0})
	for e: Array in [[1.7, -82.2, false], [3.3, -84.9, true], [1.9, -87.9, false], [3.5, -91.0, false], [2.0, -93.9, true]]:
		_wall_bird(Vector3(-30.2 + d, float(e[0]), float(e[1])), bool(e[2]), stone_)
	# eggs: a nest, tipped a little so that all of it is seen
	var twig := Mats.toon(Color(0.42, 0.26, 0.14), {"outline": 0.012, "grain": 0.4, "grain_scale": 8.0})
	var nest := Vector3(-27.4 + d, -1.5, -89.6)
	_part(_root, MeshKit.ring(1.25, 1.25, Vector2(0.28, 0.22), 22), twig, nest + Vector3(0, 0.18, 0))
	_part(_root, MeshKit.ring(1.05, 1.05, Vector2(0.22, 0.18), 20), twig, nest + Vector3(0, 0.40, 0)).rotation.y = 0.4
	for k in 22:
		var a: float = k * 2.4
		var o := Vector3(cos(a), 0, sin(a))
		_part(_root, MeshKit.tube(PackedVector3Array([o * 0.95 + Vector3(-o.z, 0.2, o.x) * 0.5, o * 1.3 + Vector3(0, 0.30 + 0.2 * (k % 3), 0), o * 1.35 + Vector3(o.z, 0.5, -o.x) * 0.7]), [0.03, 0.05, 0.015], 5), twig, nest)
	var shell := Mats.toon(Color(1.0, 0.93, 0.78), {"emission": Color(0.55, 0.40, 0.22), "spec": 0.5, "outline": 0.014})
	for k in int(TALLY["egg"]):
		# side by side as seen from the ledge, so none hides behind another
		_part(_root, _ball, shell, nest + Vector3(0.15 * absf(k - 1.0), 0.74, (k - 1.0) * 0.72), Vector3(0.33, 0.48, 0.33))
	_glow(nest + Vector3(0.6, 2.4, 0), Color(1.0, 0.8, 0.5), 3.0, 8.0)
	_glow(Vector3(-28.6 + d, 3.4, -84.0), Color(1.0, 0.82, 0.62), 1.8, 7.0)
	_glow(Vector3(-28.6 + d, 3.4, -93.0), Color(1.0, 0.82, 0.62), 1.8, 7.0)
	var nest_body := StaticBody3D.new()
	nest_body.position = nest
	WorldProps.cyl(nest_body, 1.4, 0.8)
	_root.add_child(nest_body)


## A stone phoenix on a bracket, looking out from the west wall: wings shut tight, or thrown wide open.
func _wall_bird(at: Vector3, open_: bool, stone_: Material) -> void:
	var hold := Node3D.new()
	hold.position = at
	hold.rotation.y = PI * 0.5
	_root.add_child(hold)
	_part(hold, MeshKit.tube(PackedVector3Array([Vector3(0, -0.85, -0.7), Vector3(0, -0.45, -0.45), Vector3(0, -0.10, 0.0)]), [Vector2(0.18, 0.18), Vector2(0.34, 0.26), Vector2(0.62, 0.40)], 10), _trim, Vector3.ZERO)
	_part(hold, MeshKit.round_box(Vector3(1.4, 0.16, 1.2), 0.05, 0.02), _gold, Vector3(0, 0.0, 0.0))
	var bird := PhoenixModel.new()
	bird.position = Vector3(0, 0.07, 0)
	bird.scale = Vector3.ONE * 2.9
	bird.process_mode = Node.PROCESS_MODE_DISABLED
	hold.add_child(bird)
	if open_:
		for w in bird.wings:
			w.visible = false
		for sx: float in [-1.0, 1.0]:
			for k in 6:
				var a: float = -0.25 + 0.30 * k
				var way := Vector3(sx * cos(a), sin(a), 0)
				var long: float = 1.55 - 0.10 * absf(k - 2.0)
				_part(hold, MeshKit.tube(MeshKit.bezier(Vector3(sx * 0.16, 0.86, 0.02), Vector3(sx * 0.16, 0.86, 0.02) + way * long * 0.35 + Vector3(0, 0.05, 0.03), Vector3(sx * 0.16, 0.86, 0) + way * long * 0.7, Vector3(sx * 0.16, 0.86, -0.08) + way * long, 7), MeshKit.taper(8, Vector2(0.05, 0.03), Vector2(0.15, 0.035), 0.6), 7, Vector3(-way.y, way.x, 0)), stone_, Vector3.ZERO)
	_petrify(bird, stone_)


## A counting wheel, set under a carving of the thing it counts. Up beside the carving a stroke is cut in the wall
## for every one she has counted so far, one to six.
func _wheel(id: String, pos: Vector3) -> void:
	var drum := _block(Vector3(1.1, 0.9, 0.9), pos + Vector3(0, 0.45, 0), _stone_dark)
	_part(drum, MeshKit.column([[-0.16, 0.44, 0.44], [0.12, 0.44, 0.44], [0.16, 0.38, 0.38]], 18), _gold, Vector3(0, 0.62, 0.05)).rotation.x = 0.35
	for k in 6:
		var a: float = TAU * k / 6.0
		_part(drum, MeshKit.column([[0.0, 0.05, 0.05], [0.20, 0.06, 0.06], [0.24, 0.03, 0.03]], 8), _trim, Vector3(cos(a) * 0.40, 0.66, 0.05 + sin(a) * 0.38))
	# the carving
	var panel := Node3D.new()
	panel.position = Vector3(pos.x, 2.35, -95.92)
	_root.add_child(panel)
	_part(panel, MeshKit.round_box(Vector3(1.72, 1.62, 0.16), 0.06, 0.03), _trim, Vector3.ZERO)
	_part(panel, MeshKit.round_box(Vector3(1.48, 1.38, 0.08), 0.05, 0.02), _stone_dark, Vector3(0, 0, 0.07))
	_picture(panel, id)
	# and the strokes over it
	var marks: Array = []
	_part(panel, MeshKit.round_box(Vector3(1.72, 0.86, 0.12), 0.05, 0.03), _stone_dark, Vector3(0, 1.32, -0.02))
	for i in 6:
		marks.append(_part(panel, MeshKit.round_box(Vector3(0.13, 0.58, 0.10), 0.04, 0.02, i), _pip_off, Vector3(-0.65 + i * 0.26, 1.32, 0.05)))
	var it := Interactable.new("", 1.5, func() -> void: _turn_wheel(id))
	it.position = pos + Vector3(0, 1.0, 0.8)
	_root.add_child(it)
	_wheels[id] = {"n": 1, "marks": marks, "inter": it}
	_show_wheel(id)


func _picture(on: Node3D, id: String) -> void:
	match id:
		"flame":
			var fire := Mats.toon(Color(1.0, 0.42, 0.08), {"color2": Color(1.0, 0.82, 0.30), "gradient": 1.0, "emission": Color(0.55, 0.20, 0.02), "outline": 0.012})
			for e: Array in [[0.0, 0.62, 0.17], [-0.24, 0.38, 0.12], [0.24, 0.42, 0.12]]:
				var x: float = e[0]
				_part(on, MeshKit.tube(MeshKit.bezier(Vector3(x * 0.6, -0.28, 0.12), Vector3(x + 0.14, -0.05, 0.14), Vector3(x - 0.10, float(e[1]) * 0.5, 0.14), Vector3(x * 1.1, float(e[1]) * 0.92, 0.12), 9), MeshKit.taper(10, Vector2(0.10, 0.04), Vector2(float(e[2]), 0.05), 0.35), 8, Vector3.RIGHT), fire, Vector3.ZERO)
			_part(on, MeshKit.tube(PackedVector3Array([Vector3(0, -0.56, 0.12), Vector3(0, -0.40, 0.12), Vector3(0, -0.28, 0.12)]), [Vector2(0.10, 0.05), Vector2(0.38, 0.06), Vector2(0.48, 0.06)], 10, Vector3.RIGHT), _gold, Vector3.ZERO)
		"wing":
			_part(on, MeshKit.tube(PackedVector3Array([Vector3(0, -0.46, 0.12), Vector3(0, -0.18, 0.13), Vector3(0, 0.12, 0.13), Vector3(0, 0.26, 0.13), Vector3(0, 0.38, 0.12)]), [Vector2(0.05, 0.03), Vector2(0.17, 0.06), Vector2(0.13, 0.06), Vector2(0.10, 0.06), Vector2(0.03, 0.03)], 10, Vector3.RIGHT), _gold, Vector3.ZERO)
			for sx: float in [-1.0, 1.0]:
				for k in 5:
					var a: float = -0.15 + 0.30 * k
					var way := Vector3(sx * cos(a), sin(a), 0)
					_part(on, MeshKit.tube(PackedVector3Array([Vector3(sx * 0.10, 0.02, 0.12), Vector3(sx * 0.10, 0.02, 0.13) + way * 0.32, Vector3(sx * 0.10, 0.02, 0.11) + way * 0.58]), [Vector2(0.03, 0.02), Vector2(0.075, 0.03), Vector2(0.015, 0.015)], 7, Vector3(-way.y, way.x, 0)), _gold, Vector3.ZERO)
		"egg":
			_part(on, MeshKit.shaped_column([[-0.44, 0.10, 0.05, 0.0], [-0.30, 0.30, 0.10, 0.0], [-0.05, 0.37, 0.12, 0.0], [0.22, 0.29, 0.10, 0.0], [0.44, 0.13, 0.06, 0.0], [0.50, 0.02, 0.02, 0.0]], 20), Mats.toon(Color(0.98, 0.92, 0.80), {"outline": 0.012, "spec": 0.5, "emission": Color(0.16, 0.12, 0.06)}), Vector3(0, 0.0, 0.10))
			_part(on, MeshKit.tube(MeshKit.bezier(Vector3(-0.56, -0.28, 0.13), Vector3(-0.30, -0.62, 0.20), Vector3(0.30, -0.62, 0.20), Vector3(0.56, -0.28, 0.13), 10), MeshKit.taper(11, Vector2(0.04, 0.04), Vector2(0.10, 0.06), 0.5), 7, Vector3.UP), Mats.toon(Color(0.42, 0.26, 0.14), {"outline": 0.012, "grain": 0.4, "grain_scale": 8.0}), Vector3.ZERO)


const TALLY_NAME := {"flame": "FIRES", "wing": "OPEN WINGS", "egg": "EGGS"}


func _show_wheel(id: String) -> void:
	var w: Dictionary = _wheels[id]
	var n: int = w["n"]
	var marks: Array = w["marks"]
	for i in marks.size():
		(marks[i] as MeshInstance3D).material_override = _pip_on if i < n else _pip_off
	(w["inter"] as Interactable).prompt = "Turn the wheel of %s (it shows %d)" % [TALLY_NAME[id], n]


func _turn_wheel(id: String) -> void:
	if _tally_done:
		return
	var w: Dictionary = _wheels[id]
	w["n"] = int(w["n"]) % 6 + 1
	Sfx.play("stone", -12.0, 2.2)
	_show_wheel(id)


func _pull_chain() -> void:
	if _tally_done:
		return
	var right := 0
	for id: String in TALLY:
		if int(_wheels[id]["n"]) == int(TALLY[id]):
			right += 1
	var tw := create_tween()
	tw.tween_property(_tally_ring, "position:y", -0.55, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if right < TALLY.size():
		_tally_misses += 1
		tw.tween_interval(0.25)
		tw.tween_property(_tally_ring, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
		Sfx.play("block", -6.0, 0.6)
		GameState.show_message(["The chain goes back up, and nothing happens.\n\nNone of the three numbers is right.", "The chain goes back up, and a bell rings once.\n\nONE of the three numbers is right.", "The chain goes back up, and a bell rings twice.\n\nTWO of the three numbers are right."][right])
		for k in right:
			get_tree().create_timer(0.3 + 0.35 * k, false).timeout.connect(func() -> void: Sfx.play("ring", -8.0, 0.8))
		if _tally_misses == 2:
			GameState.show_message("Flick: \"Wait, some of those bowls aren't burning. And some of the birds have their wings closed.\"")
		return
	_tally_done = true
	for id: String in _wheels:
		(_wheels[id]["inter"] as Interactable).enabled = false
	mark("tally")
	_reveal(_boss_chest, true)
	Sfx.play("block", -4.0, 0.5)
	_arrival()


## The right count: the strokes flare, the chain stays down, and the picture goes over to the island, where a chest
## comes up out of the floor.
func _arrival() -> void:
	var ember := _kept_player()
	var home: Camera3D = get_viewport().get_camera_3d()
	var at: Vector3 = _boss_chest.position
	_boss_chest._inter.enabled = false
	_boss_chest.position.y = at.y - 1.1
	if ember != null:
		ember.frozen = true
	GameState.set_prompt("")
	var hot := Mats.toon(Color(1.0, 0.85, 0.4), {"emission": Color(4.0, 2.2, 0.5), "outline": 0.0})
	for id: String in _wheels:
		for i in int(TALLY[id]):
			(_wheels[id]["marks"][i] as MeshInstance3D).material_override = hot
	var eye := Camera3D.new()
	eye.fov = 50.0
	add_child(eye)
	eye.look_at_from_position(Vector3(-14.0 + VAULT_X, 2.0, -89.8), Vector3(-14.0 + VAULT_X, 2.7, -96.0))
	eye.make_current()
	for k in 3:
		await get_tree().create_timer(0.28, false).timeout
		Sfx.play("ring", -6.0, 0.8 + 0.2 * k)
	await get_tree().create_timer(0.35, false).timeout
	eye.look_at_from_position(at + Vector3(4.4, 2.3, 2.6), at + Vector3(0, 0.35, 0))
	var beam := _glow(at + Vector3(0, 1.4, 0), Color(1.0, 0.82, 0.4), 0.0, 6.0)
	Sfx.play("stone", -2.0, 0.7)
	var up := create_tween().set_parallel()
	up.tween_property(_boss_chest, "position:y", at.y, 1.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.tween_property(beam, "light_energy", 5.0, 1.0)
	await up.finished
	Sfx.play("item", -6.0, 1.0)
	await get_tree().create_timer(0.8, false).timeout
	create_tween().tween_property(beam, "light_energy", 1.4, 1.0)
	_boss_chest.position = at
	_boss_chest._inter.enabled = not _boss_chest.taken
	if is_instance_valid(home):
		home.make_current()
	eye.queue_free()
	if ember != null and is_instance_valid(ember):
		ember.frozen = false
	GameState.show_message("Four fires, two birds with open wings, and three eggs. That is right!\n\nA chest rises out of the floor on the other side of the gap.")
	GameState.show_message("Flick: \"There's a chest over there now!\"")


## If this place goes while the picture is over there, she must not be left standing still.
func _exit_tree() -> void:
	if _tally_done and _boss_chest != null and is_instance_valid(_boss_chest) and not _boss_chest._inter.enabled and not _boss_chest.taken:
		var ember: Node = get_tree().get_first_node_in_group("player")
		if ember != null:
			ember.set("frozen", false)
