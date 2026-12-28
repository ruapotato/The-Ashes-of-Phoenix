class_name Minimap
extends Control
## The small round chart in the bottom right corner of the play screen. North is always up; Ember is the arrow in the middle,
## turning as she turns, and the pale wedge is what the camera looks at. The flame is the way to the goal.
##
## Under the open sky it is a window on the area's chart (AreaChart). Indoors it shows the rooms she has seen (RoomsChart).

const R := 80.0                       # the disc, in screen units
const PAD := Vector2(30.0, 34.0)      # from the corner of the screen to the rim
const INK := Color(0.27, 0.16, 0.09)
const GOLD := Color(1.0, 0.72, 0.2)
const DARK := Color(0.10, 0.05, 0.06)
const CREAM := Color(1.0, 0.93, 0.7)
const SLICE_US := 1100                # how long the chart may work in one frame...
const SLICE_DARK_US := 7000           # ...and while the screen is black between two areas

var hud: Hud
var main: Node
var area_id := ""
var chart: AreaChart                  # under the open sky
var rooms: RoomsChart                 # indoors
var turn := 0.0                       # what was north in the area's own directions is turned this far
var metres := 48.0                    # from the middle of the disc to its rim
var arrow := 0.0                      # which way the arrow points: 0 north, clockwise (radians)
var view_dir := 0.0                   # and the camera
var goal_at := Vector2(INF, INF)      # the goal in this area (x, z), or INF
var goal_dir := Vector2.ZERO          # which way it is on the disc
var _disc: TextureRect
var _mat: ShaderMaterial
var _marks: Marks
var _area: Node3D
var _t := 0.0
var _keep_t := 0.0
var _goal_t := 0.0
var _swell := 0.0
var _here := Vector2.ZERO
var _y := 0.0
var _kept := 0
var _ways: Array = []
var _ways_t := 0.0
var _hut := false             # inside one of the huts (one room: nothing worth keeping)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_disc = TextureRect.new()
	# (the shader paints every pixel itself; until the graphics card has it ready, a plain round of paper is seen)
	var paper := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var r: float = Vector2(x - 63.5, y - 63.5).length()
			paper.set_pixel(x, y, Color(0.86, 0.76, 0.56, clampf(63.5 - r, 0.0, 1.0)))
	_disc.texture = ImageTexture.create_from_image(paper)
	_disc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_disc.stretch_mode = TextureRect.STRETCH_SCALE
	_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_disc.size = Vector2(R, R) * 2.0
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/minimap.gdshader")
	_disc.material = _mat
	add_child(_disc)
	_marks = Marks.new()
	_marks.map = self
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marks)


func centre() -> Vector2:
	return size - PAD - Vector2(R, R)


## Everything it covers, letters and all (tests check that nothing else is written there).
func covers() -> Rect2:
	return Rect2(centre() - Vector2(R + 14.0, R + 22.0), Vector2(R * 2.0 + 28.0, R * 2.0 + 36.0))


## True when it should be on the screen.
func wanted() -> bool:
	return Settings.minimap and hud != null and not hud.title_mode and not hud.cards_on and not hud.map_open and not hud.pause_open and _area != null and is_instance_valid(_area)


## A place in the area -> on the disc, from its middle, in screen units.
func to_disc(p: Vector2) -> Vector2:
	return (p - _here).rotated(turn) * (R / metres)


func _exit_tree() -> void:
	MapLand.let_go()
	MapInk.let_go()


func _process(delta: float) -> void:
	if main == null:
		main = get_tree().get_first_node_in_group("main")
		if main == null:
			return
	var a: Node3D = main.get("area") as Node3D if is_instance_valid(main.get("area")) else null
	if a != _area or (a != null and str(main.get("area_name")) != area_id):
		_enter(a, str(main.get("area_name")))
	visible = wanted()
	if _area == null or not is_instance_valid(_area):
		return
	if chart != null and not chart.ready_ and not get_tree().paused:
		chart.work(SLICE_DARK_US if hud.fade > 0.6 else SLICE_US)
	elif not hud.title_mode and not get_tree().paused:
		MapLand.get_ready()          # (the big map, behind play)
		MapInk.get_ready()
	if rooms != null:
		rooms.refresh(delta)
		_keep_t -= delta
		if _keep_t <= 0.0:
			_keep_t = 2.0
			_keep()
	if not visible:
		return
	_t += delta
	_swell = maxf(0.0, _swell - delta)
	var her: Node3D = main.get("player")
	_here = Vector2(her.global_position.x, her.global_position.z)
	_y = her.global_position.y
	# facing (0, 1) in x, z is south; on the disc y runs down, so the same vector can be used as it stands
	var face := Vector2(sin(her.rotation.y), cos(her.rotation.y)).rotated(turn)
	arrow = atan2(face.x, -face.y)
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		var look: Vector3 = -cam.global_transform.basis.z
		var flat := Vector2(look.x, look.z)
		if flat.length() > 0.02:
			flat = flat.rotated(turn)
			view_dir = atan2(flat.x, -flat.y)
	_goal_t -= delta
	if _goal_t <= 0.0:
		_goal_t = 0.5
		goal_at = GoalFinder.heading(area_id)
	goal_dir = to_disc(goal_at).normalized() if is_finite(goal_at.x) else Vector2.ZERO
	_disc.position = centre() - Vector2(R, R)
	_marks.position = centre()
	_mat.set_shader_parameter("turn", -turn)
	_mat.set_shader_parameter("glow", clampf(_swell, 0.0, 1.0))
	if chart != null:
		_mat.set_shader_parameter("ready", chart.ready_)
		_mat.set_shader_parameter("middle", chart.uv(_here))
		_mat.set_shader_parameter("span", metres * 2.0 / chart.span)
	elif rooms != null:
		var lv: int = RoomsChart.storey(_y)
		_mat.set_shader_parameter("ready", true)
		_mat.set_shader_parameter("middle", (_here + Vector2(RoomsChart.HALF, RoomsChart.HALF)) / RoomsChart.SIZE)
		_mat.set_shader_parameter("span", metres * 2.0 / RoomsChart.SIZE)
		_mat.set_shader_parameter("seen", rooms.picture(lv))
		_mat.set_shader_parameter("near_up", rooms.picture(lv + 1))
		_mat.set_shader_parameter("near_down", rooms.picture(lv - 1))
	_marks.queue_redraw()


func _physics_process(_delta: float) -> void:
	if rooms == null or _area == null or not is_instance_valid(_area) or not _area.is_inside_tree() or main == null or not Settings.minimap or get_tree().paused:
		return
	var her: CharacterBody3D = main.get("player")
	rooms.look(her.get_world_3d().direct_space_state, her.global_position, [her.get_rid()] as Array[RID])


## A new goal has been set: the rim glows for a moment.
func notice() -> void:
	_swell = 2.5
	_goal_t = 0.0


func _enter(a: Node3D, id: String) -> void:
	_keep()
	if chart != null:
		chart.queue_free()
	chart = null
	rooms = null
	_area = a
	_ways = []
	_hut = a is Interior
	area_id = id
	_goal_t = 0.0
	if a == null:
		return
	turn = GoalFinder.turn_of(id)
	var book: Dictionary = _book()
	(book["been"] as Dictionary)[id] = true
	if AreaChart.open_air(a):
		chart = AreaChart.new(a, id)
		add_child(chart)
		metres = 74.0 if id == "field" or id == "ashlands" else (40.0 if chart.span < 200.0 or id == "town" else 56.0)
		_mat.set_shader_parameter("rooms", false)
		_show_chart.call_deferred()
	else:
		rooms = RoomsChart.new()
		var kept: Variant = (book["rooms"] as Dictionary).get(id)
		if kept is Dictionary:
			rooms.unpack(kept)
		_kept = rooms.count
		metres = 9.0 if _hut else 27.0
		_mat.set_shader_parameter("rooms", true)


func _show_chart() -> void:
	while chart != null and chart.picture() == null:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if chart != null:
		_mat.set_shader_parameter("chart", chart.picture())


## Where she has been and the rooms she has seen, kept with the save: flags["chart"].
static func _book() -> Dictionary:
	var b: Variant = GameState.flags.get("chart")
	if not b is Dictionary or not (b as Dictionary).has("rooms"):
		b = {"been": {}, "rooms": {}}
		GameState.flags["chart"] = b
	return b


static func been(id: String) -> bool:
	return (_book()["been"] as Dictionary).has(id)


func _keep() -> void:
	if rooms != null and rooms.count != _kept and not _hut:
		_kept = rooms.count
		(_book()["rooms"] as Dictionary)[area_id] = rooms.pack()


## The ways out worth marking here: [where, the area it leads to].
func ways() -> Array:
	if _ways.is_empty() or _t - _ways_t > 1.0 or _t < _ways_t:
		_ways_t = _t
		_ways = _look_for_ways()
	return _ways


func _look_for_ways() -> Array:
	var out: Array = []
	# a second way to the same place (the keep's great gate, once it is open)
	if chart != null and is_instance_valid(_area) and "_ways" in _area:
		for w: Array in _area.get("_ways"):
			var at := Vector2((w[0] as Vector3).x, (w[0] as Vector3).z)
			var to: String = w[2]
			if (not to in GoalFinder.QUIET or GoalFinder.known(to)) and at.distance_to(GoalFinder.LINKS.get(area_id, {}).get(to, at)) > 20.0:
				out.append([at, to])
	for to: String in (GoalFinder.LINKS.get(area_id, {}) as Dictionary):
		if not to in GoalFinder.QUIET or GoalFinder.known(to):
			out.append([GoalFinder.LINKS[area_id][to], to])
	if rooms != null and out.is_empty() and _area != null and is_instance_valid(_area) and _area.has_method("spawn_for"):
		var s: Vector3 = _area.call("spawn_for", "")[0]
		out.append([Vector2(s.x, s.z), "out"])
	return out


# ---------------------------------------------------------------- what is written on it

class Marks extends Control:
	var map: Minimap

	## The hour: a band of sky over the top half of the rim. The sun goes along it by day, the moon by night, from the
	## left end to the right, and it has the colour the real sky has just now. At noon the sun stands behind the N.
	func _sky() -> void:
		var t: float = GameState.time_of_day
		var day: float = GameState.daylight()
		var col: Color = Color(0.09, 0.11, 0.30).lerp(Color(0.36, 0.62, 0.92), day)
		var glow: float = 1.0 - absf(day * 2.0 - 1.0)          # dawn and dusk
		var mid: float = R + 13.0
		draw_arc(Vector2.ZERO, mid, PI, TAU, 48, DARK, 13.0, true)
		draw_arc(Vector2.ZERO, mid, PI + 0.02, TAU - 0.02, 48, col, 9.0, true)
		if glow > 0.02:
			var warm := Color(1.0, 0.52, 0.18, glow * 0.9)
			var from: float = PI + 0.02 if t < 12.0 else TAU - 0.95
			for i in 6:       # low light at the end of the sky where the sun is
				var k: float = (i if t < 12.0 else 5 - i) / 6.0
				draw_arc(Vector2.ZERO, mid, from + i * 0.155, from + (i + 1) * 0.155 + 0.01, 6, Color(warm, warm.a * (1.0 - k)), 9.0, true)
		if day < 0.6:
			for i in 9:
				var a: float = PI + PI * (0.07 + 0.107 * i)
				draw_circle(Vector2(cos(a), sin(a)) * (mid + (1.8 if i % 2 == 0 else -1.6)), 0.9, Color(1.0, 1.0, 0.9, (0.6 - day) * 1.4), true, -1.0, true)
		for e: float in [PI, TAU]:
			draw_circle(Vector2(cos(e), sin(e)) * mid, 6.5, DARK, true, -1.0, true)
			draw_circle(Vector2(cos(e), sin(e)) * mid, 4.4, Color(0.62, 0.40, 0.14), true, -1.0, true)
		# the sun is up from 5.5 to 19.5, the moon the rest of the time
		var sun: float = (t - 5.5) / 14.0
		var up: bool = sun >= 0.0 and sun <= 1.0
		var at_: float = PI + PI * lerpf(0.05, 0.95, sun if up else fposmod(t - 19.5, 24.0) / 10.0)
		var p := Vector2(cos(at_), sin(at_)) * mid
		if up:
			for k in 10:
				var ra: float = TAU * k / 10.0 + t * 0.6
				var d := Vector2(cos(ra), sin(ra))
				draw_line(p + d * 7.0, p + d * 10.5, DARK, 3.4, true)
				draw_line(p + d * 7.0, p + d * 10.0, Color(1.0, 0.82, 0.28), 1.8, true)
			draw_circle(p, 8.0, DARK, true, -1.0, true)
			draw_circle(p, 6.6, Color(1.0, 0.74, 0.18), true, -1.0, true)
			draw_circle(p, 4.4, Color(1.0, 0.94, 0.58), true, -1.0, true)
		else:
			draw_circle(p, 8.0, DARK, true, -1.0, true)
			draw_circle(p, 6.6, Color(0.92, 0.95, 1.0), true, -1.0, true)
			draw_circle(p + Vector2(2.8, -1.8), 4.9, Color(0.16, 0.19, 0.42), true, -1.0, true)

	func _bezel() -> void:
		draw_arc(Vector2.ZERO, R + 3.5, 0.0, TAU, 72, DARK, 9.0, true)
		draw_arc(Vector2.ZERO, R + 3.5, 0.0, TAU, 72, Color(0.62, 0.40, 0.14), 5.0, true)
		draw_arc(Vector2.ZERO, R + 4.6, PI * 1.05, PI * 1.75, 40, Color(1.0, 0.80, 0.38), 2.0, true)
		draw_arc(Vector2.ZERO, R + 0.2, 0.0, TAU, 72, Color(0.20, 0.10, 0.05), 1.6, true)
		for i in 32:
			var a: float = TAU * i / 32.0
			var d := Vector2(sin(a), -cos(a))
			draw_line(d * (R + 1.4), d * (R + (5.8 if i % 4 == 0 else 3.6)), Color(0.20, 0.10, 0.05, 0.9), 1.3, true)

	func _letter(d: Vector2, t: String) -> void:
		var font: Font = ThemeDB.fallback_font
		var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var at: Vector2 = d * (R - 9.5) + Vector2(-w * 0.5, 4.8)
		draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0.92, 0.83, 0.63, 0.92))
		draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)

	## North: a red point standing out of the rim, with its letter on a medallion. Nothing is ever drawn over it.
	func _north() -> void:
		var font: Font = ThemeDB.fallback_font
		var c := Vector2(0, -R - 4.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 11), c + Vector2(0, 23), c + Vector2(9, 11)]), DARK)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 11), c + Vector2(0, 19.5), c + Vector2(6, 11)]), Color(0.90, 0.22, 0.10))
		draw_circle(c, 14.5, DARK, true, -1.0, true)
		draw_circle(c, 12.6, GOLD, true, -1.0, true)
		draw_circle(c, 10.6, Color(0.70, 0.12, 0.06), true, -1.0, true)
		var w: float = font.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string_outline(font, c + Vector2(-w * 0.5, 6.6), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 2, CREAM)
		draw_string(font, c + Vector2(-w * 0.5, 6.6), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, CREAM)

	func _door(p: Vector2, open: Color) -> void:
		var arch := PackedVector2Array()
		for i in 9:
			var a: float = PI + PI * i / 8.0
			arch.append(p + Vector2(cos(a) * 4.6, sin(a) * 4.6 - 1.0))
		arch.append(p + Vector2(4.6, 5.0))
		arch.append(p + Vector2(-4.6, 5.0))
		var ring := arch.duplicate()
		ring.append(arch[0])
		draw_polyline(ring, Color(0.96, 0.88, 0.68), 4.4, true)
		draw_colored_polygon(arch, open)
		draw_polyline(ring, INK, 1.5, true)

	func _flame(c: Vector2, s: float, a: float = 1.0) -> void:
		var fl := PackedVector2Array()
		var fi := PackedVector2Array()
		for i in 20:
			var t: float = TAU * (i + 0.5) / 20.0
			var v := Vector2(sin(t) * pow(sin(t * 0.5), 1.5) * s * 0.92, -cos(t) * s)
			fl.append(c + v)
			fi.append(c + Vector2(0, s * 0.28) + v * 0.56)
		var ring := fl.duplicate()
		ring.append(fl[0])
		draw_polyline(ring, Color(0.98, 0.92, 0.74, a), 3.6, true)
		draw_colored_polygon(fl, Color(0.80, 0.18, 0.04, a))
		draw_colored_polygon(fi, Color(1.0, 0.80, 0.25, a))

	func _draw() -> void:
		if map.main == null or map._area == null or not is_instance_valid(map._area):
			return
		var her: Node3D = map.main.get("player")
		var inside: float = R - 7.0
		# what the camera sees
		var cone := PackedVector2Array([Vector2.ZERO])
		var cols := PackedColorArray([Color(1.0, 0.97, 0.80, 0.50)])
		for i in 13:
			var a: float = map.view_dir + (i / 12.0 - 0.5) * 1.15
			cone.append(Vector2(sin(a), -cos(a)) * R * 0.62)
			cols.append(Color(1.0, 0.97, 0.80, 0.0))
		draw_polygon(cone, cols)
		# ways out
		for w: Array in map.ways():
			var p: Vector2 = map.to_disc(w[0])
			if p.length() < inside:
				_door(p, Color(0.42, 0.25, 0.14) if map.rooms == null else Color(0.36, 0.52, 0.60))
		# doors with a lock on them
		if map._area is Dungeon:
			for e: Dictionary in (map._area as Dungeon)._locks:
				if not is_instance_valid(e["door"]) or not is_instance_valid(e["inter"]):
					continue
				var d: Node3D = e["door"]
				var it: Interactable = e["inter"]
				if not it.enabled or absf(d.global_position.y - map._y) > 7.0:
					continue
				var at := Vector2(d.global_position.x, d.global_position.z)
				var p: Vector2 = map.to_disc(at)
				if p.length() > inside or not _near_seen(at, d.global_position.y):
					continue
				var big: bool = e["boss"]
				draw_circle(p, 5.6, INK, true, -1.0, true)
				draw_circle(p, 4.2, Color(0.95, 0.35, 0.12) if big else GOLD, true, -1.0, true)
				draw_circle(p + Vector2(0, -0.8), 1.4, INK)
				draw_line(p, p + Vector2(0, 2.6), INK, 1.3)
		# people, and her mount
		if map.chart != null:
			for who: Variant in map.chart.folk:
				if not is_instance_valid(who):
					continue
				var f: Node3D = who
				if f.is_visible_in_tree() and absf(f.global_position.y - map._y) < 9.0:
					var p: Vector2 = map.to_disc(Vector2(f.global_position.x, f.global_position.z))
					if p.length() < inside:
						draw_circle(p, 3.3, Color(0.97, 0.92, 0.78), true, -1.0, true)
						draw_circle(p, 2.3, Color(0.22, 0.38, 0.52), true, -1.0, true)
		var bug := get_tree().get_first_node_in_group("earwig") as Node3D
		if bug != null and bug.is_visible_in_tree() and her.global_position.distance_to(bug.global_position) > 2.5:
			var p: Vector2 = map.to_disc(Vector2(bug.global_position.x, bug.global_position.z))
			if p.length() < inside:
				draw_circle(p + Vector2(0, 0.8), 5.0, Color(0.97, 0.92, 0.78), true, -1.0, true)
				draw_circle(p + Vector2(0, 1.4), 3.2, Color(0.56, 0.24, 0.10), true, -1.0, true)
				for sx: float in [-1.0, 1.0]:
					draw_arc(p + Vector2(sx * 1.7, -2.4), 2.0, PI * 0.9 if sx > 0.0 else PI * 0.1, (PI * 0.9 if sx > 0.0 else PI * 0.1) + PI * 1.0, 6, Color(0.56, 0.24, 0.10), 1.4, true)
		_letter(Vector2(1, 0), "E")
		_letter(Vector2(0, 1), "S")
		_letter(Vector2(-1, 0), "W")
		_sky()
		_bezel()
		# the goal: a flame where it is or, further off than the disc reaches, a flame and a pointer on the rim
		if map.goal_dir != Vector2.ZERO:
			var at: Vector2 = map.to_disc(map.goal_at)
			var beat: float = 0.5 + 0.5 * sin(map._t * 4.0)
			if at.length() < R - 14.0:
				draw_arc(at, 9.0 + beat * 4.0, 0.0, TAU, 24, Color(1.0, 0.55, 0.12, 0.75 - beat * 0.5), 2.0, true)
				_flame(at + Vector2(0, -2), 9.0)
			else:
				var d: Vector2 = map.goal_dir
				# it never hides the N: due north it sits just inside the medallion's point
				var out: float = R - 13.0
				if d.y < 0.0 and absf(d.x) < 0.34:
					out = R - 13.0 - 17.0 * (1.0 - absf(d.x) / 0.34)
				var c: Vector2 = d * out
				var s: Vector2 = d.orthogonal()
				var tip: Vector2 = c + d * (16.0 + beat * 1.5)
				draw_colored_polygon(PackedVector2Array([tip + d * 2.5, c + d * 7.5 + s * 9.0, c + d * 7.5 - s * 9.0]), Color(0.98, 0.92, 0.74))
				draw_colored_polygon(PackedVector2Array([tip, c + d * 9.0 + s * 6.0, c + d * 9.0 - s * 6.0]), Color(0.80, 0.18, 0.04))
				_flame(c, 9.5)
		_north()
		# Ember
		var f := Vector2(sin(map.arrow), -cos(map.arrow))
		var r: Vector2 = f.orthogonal()
		draw_colored_polygon(PackedVector2Array([f * 14.0, r * 9.5 - f * 9.5, -f * 4.5, -r * 9.5 - f * 9.5]), Color(0.99, 0.94, 0.78))
		draw_colored_polygon(PackedVector2Array([f * 11.0, -f * 3.2, -r * 6.8 - f * 7.2]), Color(0.93, 0.32, 0.08))
		draw_colored_polygon(PackedVector2Array([f * 11.0, r * 6.8 - f * 7.2, -f * 3.2]), Color(0.70, 0.13, 0.03))

	func _near_seen(p: Vector2, y: float) -> bool:
		for d: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
			if map.rooms.has_seen(p.x + d.x, p.y + d.y, y - 1.0) or map.rooms.has_seen(p.x + d.x, p.y + d.y, y + 1.0):
				return true
		return false
