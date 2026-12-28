class_name MapScreen
extends Control
## The map and errands screen (Tab / Back; also reached from the pause menu): an inked map of the whole land, or a close-up of
## the place Ember is in, with what she carries, what she has found and the errands she has taken on beside it.
##
## The sheet is made of layers, back to front: the paper, the sea and the land's washes (shaders/map_sheet.gdshader, from
## MapLand), the pen work (MapInk), the cloud over what she has not walked into, and last the names and marks (drawn here).
## Moving about only slides the layers; the pen work is drawn afresh when the scale has settled.

const INK := Color(0.27, 0.16, 0.09)
const PAPER := Color(0.89, 0.80, 0.61)
const GOLD := Color(1.0, 0.72, 0.2)
const CREAM := Color(1.0, 0.93, 0.7)
const DIM := Color(0.80, 0.70, 0.56)
const SEA_INK := Color(0.12, 0.29, 0.36)
const ITEM_NAMES := {"flask": "Flask - hot tea for later", "mirror": "Mirror plate - sends back what is thrown", "emberblade": "Emberblade", "wingshield": "Wingshield", "phoenix_plume": "Phoenix Plume - glide", "wand": "Sunstone Wand - fire", "ashform": "Ash Form", "egg": "Phoenix Egg - burn up, hatch there", "rekindle": "Rekindle - make one broken thing whole", "updraft": "Updraft - climb on her own wings", "breath": "Second Breath - heal, or raise the fallen"}
const ZOOM_MAX := 5.0
const VIEW_LO := Vector2(-338, -262)      # what the whole map shows
const VIEW_HI := Vector2(246, 246)

## How each name is written: [id in GameState.PLACES, rank, where its middle goes].
## Ranks: 0 a country, 1 a place, 2 a small place (only when she looks closer), 3 water.
const NAMES: Array = [
	["hearthvale", 0, Vector2(-256, 38)], ["northvale", 0, Vector2(-254, -108)], ["field", 0, Vector2(-62, 34)], ["sunreach", 0, Vector2(188, 41)], ["nestwood", 0, Vector2(138, 133)],
	["mount_pyre", 0, Vector2(0, -240)], ["ashlands", 0, Vector2(-222, 107)], ["far_shore", 0, Vector2(40, 238)], ["mirrormere", 3, Vector2(-34, 166)], ["gorge", 3, Vector2(-201, 73)],
	["roost", 1, Vector2(-250, -40)], ["hill_shrine", 1, Vector2(-286, -14)], ["circle", 1, Vector2(0, 13)], ["herons_watch", 1, Vector2(28, 113)], ["kite_hill", 1, Vector2(-80, 83)],
	["burnt_keep", 1, Vector2(-95, -79)], ["mill", 1, Vector2(95, -30)], ["canyon", 1, Vector2(85, -106)], ["pyre_pass", 1, Vector2(2, -118)], ["cinderford", 1, Vector2(0, -150)], ["mother_tree", 1, Vector2(166, 183)],
	["slackwater", 1, Vector2(40, 198)],
	["highbough", 2, Vector2(144, 162)], ["keep_grounds", 2, Vector2(-95, -72)], ["keep_inner", 2, Vector2(-95, -109)], ["keep_garden", 2, Vector2(-114, -96)], ["keep_graves", 2, Vector2(-76, -100)],
	["canyon_camp", 2, Vector2(70, -118)], ["canyon_garden", 2, Vector2(101, -122)], ["aerie_door", 2, Vector2(85, -137)], ["gorge_floor", 2, Vector2(-184, 14)], ["underbridge", 2, Vector2(-216, 9)],
	["gorge_head", 2, Vector2(-199, -50)], ["old_man", 2, Vector2(-184, -13)], ["wicket", 2, Vector2(-184, 32)], ["stoneyard", 2, Vector2(-218, 27)], ["lamp_row", 2, Vector2(-211, 133)],
	["the_snag", 2, Vector2(-229, 154)], ["dorcas", 2, Vector2(-192, 129)], ["lamp_rock", 2, Vector2(59, 200)], ["gannet_head", 2, Vector2(22, 211)], ["drowned_road", 2, Vector2(38, 214)],
	["two_sisters", 2, Vector2(56, 217)], ["the_throat", 2, Vector2(42, 229)], ["forge_door", 2, Vector2(16, -180)], ["pyre_crater", 2, Vector2(-22, -177)], ["pyre_workings", 2, Vector2(-16, -146)],
	["sanctum", 1, Vector2(-250, -139)],
	["sunreach_steps", 2, Vector2(196, -33)], ["sunreach_yards", 2, Vector2(212, 5)], ["sunreach_wash", 2, Vector2(188, 31)],
]
## The dungeons' seals: [area, where the seal goes, which seen place gives it away ("" = only having been, or being sent)].
const SEALS: Array = [
	["sanctum", Vector2(-250, -166), "sanctum"], ["shrine", Vector2(6, 136), ""], ["forge", Vector2(-9, -187), "forge_door"], ["heartwood", Vector2(177, 170), "mother_tree"],
	["keep", Vector2(-95, -112), "keep_inner"], ["aerie", Vector2(85, -174), "aerie_door"], ["understair", Vector2(166, -14), ""], ["thehollow", Vector2(-237, -6), ""],
]
## What the ways out of an area are called on its close-up.
const AREA_NAMES := {"village": "Hearthvale", "hollow": "Northvale", "field": "Sunreach Field", "town": "Sunreach", "nestwood": "Nestwood", "grounds": "The Keep's Grounds", "canyon": "The Rising Canyon", "pyre": "Mount Pyre",
	"shore": "The Far Shore", "ashlands": "The Ashlands", "gorge": "The Gorge Floor", "sanctum": "The Sanctum", "shrine": "Mirrormere Shrine", "forge": "The Forge", "heartwood": "The Heartwood", "keep": "The Burnt Keep",
	"aerie": "The Aerie", "understair": "The Under-Stair", "thehollow": "The Hollow", "barrow": "The Barrow", "glasshouse": "The Glasshouse", "mine": "Number Two", "seacave": "The Sea Cave", "home": "Ember's house",
	"smithy": "The smithy", "sr_star": "The star house", "sr_inn": "The Long Table", "sr_foundry": "The bell foundry", "sr_dyer": "The dye house", "afterhall": "The Ring", "house_maren": "Maren's house", "house_pip": "Hesta's house", "house_tolle": "Tolle's house"}

var label_spots: Array[Rect2] = []      # where names were last written (tests look for overlaps)
var shown: Array[String] = []           # and which
var _kept_off: Array[Rect2] = []        # ground names keep off: the title, the compass, her mark, the seals
var zoom := 1.0
var middle := Vector2.ZERO              # what the sheet is centred on, in map units
var close := false                      # the close-up of where she is, instead of the whole land
var close_zoom := 1.0
var close_middle := Vector2.ZERO        # in the area's own metres
var close_ready := false
var hud: Hud
var _t := 0.0
var _clip: Control
var _sheet: ColorRect
var _ink: MapInk
var _cloud: ColorRect
var _near: ColorRect
var _names: Layer
var _frame: Layer
var _settle := 0.0
var _drag := false
var _big: FontVariation
var _mid: FontVariation
var _small: FontVariation
var _slant: FontVariation


class Layer extends Control:
	var pen: Callable

	func _draw() -> void:
		pen.call(self)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud = get_parent() as Hud
	_big = _font(0.75, 3, 0.0)
	_mid = _font(0.55, 0, 0.0)
	_small = _font(0.25, 0, 0.0)
	_slant = _font(0.35, 1, 0.22)
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_sheet = _rect("res://shaders/map_sheet.gdshader")
	_ink = MapInk.new()
	_clip.add_child(_ink)
	_cloud = _rect("res://shaders/map_sheet.gdshader")
	(_cloud.material as ShaderMaterial).set_shader_parameter("cloud", true)
	_near = _rect("res://shaders/minimap.gdshader")
	(_near.material as ShaderMaterial).set_shader_parameter("whole", true)
	_names = _layer(_draw_names, _clip)
	_frame = _layer(_draw_frame, self)
	visibility_changed.connect(_opened)


func _font(bold: float, gap: int, lean: float) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_embolden = bold
	f.spacing_glyph = gap
	f.variation_transform = Transform2D(Vector2(1, 0), Vector2(lean, 1), Vector2.ZERO)
	return f


func _rect(shader: String) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	r.material = m
	_clip.add_child(r)
	return r


func _layer(pen: Callable, parent: Node) -> Layer:
	var l := Layer.new()
	l.pen = pen
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


# ---------------------------------------------------------------- opening, moving about

func _opened() -> void:
	if not visible or not is_inside_tree():
		return
	Medal.catch_up()
	MapLand.ensure()
	for r: ColorRect in [_sheet, _cloud]:
		var m: ShaderMaterial = r.material
		m.set_shader_parameter("land", MapLand.land_tex)
		m.set_shader_parameter("wash", MapLand.wash_tex)
		m.set_shader_parameter("lo", MapLand.LO)
		m.set_shader_parameter("extent", Vector2(MapLand.NX, MapLand.NY) * MapLand.CELL)
	zoom = 1.0
	middle = (VIEW_LO + VIEW_HI) * 0.5
	_drag = false
	_errand_from = 0
	_near_begin()
	close = close_ready and hud != null and hud.minimap.rooms != null and not hud.minimap._area is Interior
	_place()
	_ink.set_scale_px(scale_px())
	_ink.queue_redraw()           # (the rockslide may have gone since)


## Where the sheet is on the screen.
func sheet_rect() -> Rect2:
	return Rect2(26.0, 24.0, size.x - panel_width() - 64.0, size.y - 74.0)


func panel_width() -> float:
	return clampf(size.x * 0.27, 316.0, 400.0)


## The part of the sheet inside its border.
func inner() -> Rect2:
	return sheet_rect().grow(-15.0)


func scale_px() -> float:
	var v: Vector2 = inner().size
	var all: Vector2 = VIEW_HI - VIEW_LO
	return minf(v.x / all.x, v.y / all.y) * zoom


## Map units -> the names' layer.
func on_sheet(p: Vector2) -> Vector2:
	return inner().size * 0.5 + (p - middle) * scale_px()


func _place() -> void:
	var r: Rect2 = inner()
	_clip.position = r.position
	_clip.size = r.size
	_frame.size = size
	_names.size = r.size
	for c: ColorRect in [_sheet, _cloud, _near]:
		c.size = r.size
	var k: float = scale_px()
	var half: Vector2 = r.size * 0.5 / k
	# nobody can pan off the edge of the world
	for i in 2:
		var lo: float = VIEW_LO[i] + half[i]
		var hi: float = VIEW_HI[i] - half[i]
		middle[i] = (VIEW_LO[i] + VIEW_HI[i]) * 0.5 if lo > hi else clampf(middle[i], lo, hi)
	for c: ColorRect in [_sheet, _cloud]:
		var m: ShaderMaterial = c.material
		m.set_shader_parameter("view_lo", middle - half)
		m.set_shader_parameter("view_size", half * 2.0)
		m.set_shader_parameter("pixels", r.size)
	(_cloud.material as ShaderMaterial).set_shader_parameter("fog", MapLand.fog())
	_ink.scale = Vector2.ONE * (k / _ink.s)
	_ink.position = r.size * 0.5 - (middle - MapLand.LO) * k
	_sheet.visible = not close
	_ink.visible = not close
	_cloud.visible = not close
	_near.visible = close
	if close:
		_near_place()


var _errand_from := 0          # the first errand shown, when there are more than fit
var _errand_next := 0          # ...and where the list goes on from (0: it was all shown)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var pan := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_forward", "move_back"))
	var lens: float = Input.get_axis("cam_down", "cam_up")
	if Input.is_key_pressed(KEY_EQUAL) or Input.is_key_pressed(KEY_KP_ADD) or Input.is_joy_button_pressed(GameState.pad_device, JOY_BUTTON_RIGHT_SHOULDER):
		lens = 1.0
	elif Input.is_key_pressed(KEY_MINUS) or Input.is_key_pressed(KEY_KP_SUBTRACT) or Input.is_joy_button_pressed(GameState.pad_device, JOY_BUTTON_LEFT_SHOULDER):
		lens = -1.0
	if absf(lens) > 0.2:
		zoom_by(pow(3.2, lens * delta), inner().size * 0.5)
	if pan.length() > 0.2:
		slide(pan * 620.0 * delta)
	_place()
	# the pen work is drawn afresh once the scale has stood still for a moment
	if absf(_ink.scale.x - 1.0) > 0.01 and not close:
		_settle += delta
		if _settle > 0.16:
			_ink.set_scale_px(scale_px())
			_place()
	else:
		_settle = 0.0
	queue_redraw()
	_names.queue_redraw()
	_frame.queue_redraw()


## Moves the view by so many screen units.
func slide(by: Vector2) -> void:
	if close:
		close_middle += by.rotated(-_turn()) / near_px()
	else:
		middle += by / scale_px()


## Closer (or further off), keeping what is under `at` (on the sheet) where it is.
func zoom_by(f: float, at: Vector2) -> void:
	var off: Vector2 = at - inner().size * 0.5
	if close:
		var a: Vector2 = off.rotated(-_turn()) / near_px()
		close_zoom = clampf(close_zoom * f, 1.0, ZOOM_MAX)
		close_middle += a - off.rotated(-_turn()) / near_px()
	else:
		var a: Vector2 = off / scale_px()
		zoom = clampf(zoom * f, 1.0, ZOOM_MAX)
		middle += a - off / scale_px()


func toggle_close() -> void:
	if not close and not close_ready:
		_near_begin()
		if not close_ready:
			return
	close = not close
	Sfx.play("chirp", -16.0, 1.3)
	_place()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("interact"):
		toggle_close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("jump") and not event.is_echo() and (_errand_next > 0 or _errand_from > 0):
		# more errands than the panel has room for: the list is turned like a page
		_errand_from = _errand_next
		Sfx.play("pop", -20.0)
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			_drag = b.pressed and sheet_rect().has_point(b.position)
		elif b.pressed and (b.button_index == MOUSE_BUTTON_WHEEL_UP or b.button_index == MOUSE_BUTTON_WHEEL_DOWN) and sheet_rect().has_point(b.position):
			zoom_by(1.18 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18, b.position - inner().position)
	elif event is InputEventMouseMotion and _drag:
		slide(-(event as InputEventMouseMotion).relative)


# ---------------------------------------------------------------- the close-up

func _turn() -> float:
	return hud.minimap.turn if hud != null else 0.0


func _near_begin() -> void:
	close_ready = false
	var mm: Minimap = hud.minimap if hud != null else null
	if mm == null or mm._area == null or not is_instance_valid(mm._area):
		return
	if mm.chart != null and not mm.chart.ready_:
		return
	close_ready = true
	close_zoom = 1.0
	var her: Vector3 = (mm.main.get("player") as Node3D).global_position
	close_middle = Vector2(her.x, her.z)
	var m: ShaderMaterial = _near.material
	m.set_shader_parameter("ready", true)
	m.set_shader_parameter("rooms", mm.rooms != null)
	if mm.chart != null:
		close_middle = Vector2.ZERO
		m.set_shader_parameter("chart", mm.chart.picture())
	else:
		mm.rooms.refresh(1.0)
		var lv: int = RoomsChart.storey(her.y)
		m.set_shader_parameter("seen", mm.rooms.picture(lv))
		m.set_shader_parameter("near_up", mm.rooms.picture(lv + 1))
		m.set_shader_parameter("near_down", mm.rooms.picture(lv - 1))


## Screen units to a metre in the close-up.
func near_px() -> float:
	var mm: Minimap = hud.minimap
	var v: Vector2 = inner().size
	if mm.chart != null:
		return minf(v.x, v.y) / mm.chart.span * close_zoom
	return minf(v.x, v.y) / (16.0 if mm._area is Interior else 92.0) * close_zoom


func on_near(p: Vector2) -> Vector2:
	return inner().size * 0.5 + (p - close_middle).rotated(_turn()) * near_px()


func _near_place() -> void:
	var mm: Minimap = hud.minimap
	var m: ShaderMaterial = _near.material
	var v: Vector2 = inner().size
	var whole: float = mm.chart.span if mm.chart != null else float(RoomsChart.SIZE)
	if mm.chart != null:
		var half: Vector2 = v * 0.5 / near_px()
		for i in 2:
			var room: float = maxf(0.0, whole * 0.5 - half[i])
			close_middle[i] = clampf(close_middle[i], -room, room)
		m.set_shader_parameter("middle", mm.chart.uv(close_middle))
	else:
		m.set_shader_parameter("middle", (close_middle + Vector2(RoomsChart.HALF, RoomsChart.HALF)) / RoomsChart.SIZE)
	m.set_shader_parameter("turn", -_turn())
	m.set_shader_parameter("aspect", v / v.y)
	m.set_shader_parameter("span", v.y / near_px() / whole)


# ---------------------------------------------------------------- lettering

func _seen(id: String) -> bool:
	return bool(GameState.flags.get("seen_" + id, false))


func _written(l: Control, f: Font, c: Vector2, text: String, fs: int, col: Color, halo: float = 0.85) -> void:
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := Vector2(c.x - w * 0.5, c.y + fs * 0.36)
	l.draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(PAPER.lightened(0.12), halo))
	l.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Finds room for a name near where it wants to be, writes it, and remembers the place. False if there is none.
func _name(l: Control, f: Font, c: Vector2, text: String, fs: int, col: Color, must: bool = false) -> bool:
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var page := Rect2(Vector2(4, 4), l.size - Vector2(8, 8))
	var reach: Array = [Vector2.ZERO, Vector2(0, 11), Vector2(0, -11), Vector2(0, 21), Vector2(0, -21), Vector2(w * 0.35, 8), Vector2(-w * 0.35, 8), Vector2(w * 0.35, -8), Vector2(-w * 0.35, -8), Vector2(0, 32), Vector2(0, -32)]
	if must:
		reach.append_array([Vector2(0, 44), Vector2(0, -44), Vector2(w * 0.6, 0), Vector2(-w * 0.6, 0)])
	for o: Vector2 in reach:
		var r := Rect2(c.x + o.x - w * 0.5, c.y + o.y - fs * 0.52, w, fs * 1.04)
		if not page.encloses(r) or label_spots.any(func(q: Rect2) -> bool: return q.grow_individual(9.0, 2.0, 9.0, 2.0).intersects(r)) or _kept_off.any(func(q: Rect2) -> bool: return q.intersects(r)):
			continue
		label_spots.append(r)
		shown.append(text)
		_written(l, f, c + o, text, fs, col)
		return true
	return false


func _draw_names(l: Control) -> void:
	label_spots = []
	_kept_off = []
	shown = []
	if close:
		_draw_near(l)
		return
	var k: float = scale_px()
	# the furniture of the sheet is already there: names keep off it
	for r: Rect2 in [_title_rect(), _rose_rect()]:
		_kept_off.append(r)
	var her: Vector2 = on_sheet(GameState.map_pos)
	_kept_off.append(Rect2(her - Vector2(11, 15), Vector2(22, 26)))
	var goal: Vector2 = GoalFinder.on_world(hud.minimap.main.MAP_FRAME) if hud != null and hud.minimap.main != null else GoalFinder.NOWHERE
	if goal != GoalFinder.NOWHERE:
		_kept_off.append(_flag_rect(on_sheet(goal)))
	# finds in the field, each a small gold lozenge
	for s: Array in WorldFinds.SITES:
		if WorldFinds.is_found(s[0]):
			var c: Vector2 = on_sheet((s[3] as Vector2) / 3.0)
			var g := PackedVector2Array([c + Vector2(0, -4.5), c + Vector2(3.4, 0), c + Vector2(0, 4.5), c + Vector2(-3.4, 0)])
			l.draw_colored_polygon(g, GOLD)
			g.append(g[0])
			g.append(g[1])
			l.draw_polyline(g, INK, 1.2, true)
	# seals first, then the names in order of rank
	for d: Array in SEALS:
		if knows(d[0]):
			var c: Vector2 = on_sheet(d[1])
			_seal(l, c, _done(d[0]))
			_kept_off.append(Rect2(c - Vector2(9, 9), Vector2(18, 18)))
	var fs0: int = int(clampf(15.0 + zoom * 2.0, 17.0, 23.0))
	for e: Array in NAMES:
		if int(e[1]) == 0 and _seen(e[0]):
			_name(l, _big, on_sheet(e[2]), str(GameState.PLACES[e[0]]["title"]).to_upper(), fs0, INK, true)
	for e: Array in NAMES:
		if int(e[1]) == 3 and _seen(e[0]):
			_name(l, _slant, on_sheet(e[2]), str(GameState.PLACES[e[0]]["title"]), fs0 - (0 if e[0] == "mirrormere" else 4), SEA_INK if e[0] == "mirrormere" else INK, true)
	for e: Array in NAMES:
		if int(e[1]) == 1 and _seen(e[0]):
			_name(l, _mid, on_sheet(e[2]), str(GameState.PLACES[e[0]]["title"]), int(clampf(12.0 + zoom, 13.0, 16.0)), INK, true)
	for d: Array in SEALS:
		if knows(d[0]) and not d[0] in ["sanctum", "keep"]:
			_name(l, _mid, on_sheet(d[1]) + Vector2(0, 17), str(AREA_NAMES[d[0]]), int(clampf(11.0 + zoom, 12.0, 15.0)), Color(0.58, 0.14, 0.05))
	# the field's own regions, with what has been found in each
	var tally: Dictionary = WorldFinds.tally()
	for i in FieldLand.REGIONS.size():
		var r2: Array = FieldLand.REGIONS[i]
		if not GameState.flag("region_" + str(r2[0])):
			continue
		var off: Vector2 = [Vector2(-60, -84), Vector2(-60, 40), Vector2(-60, 110), Vector2(-60, -60), Vector2(-90, 40), Vector2(90, 20), Vector2(-20, -90), Vector2(-150, 0)][i]
		var t: Array = tally.get(r2[0], [0, 0])
		_name(l, _slant, on_sheet(((r2[2] as Vector2) + off) / 3.0), "%s  %d/%d" % [r2[1], t[0], t[1]], int(clampf(11.0 + zoom * 0.8, 12.0, 15.0)), Color(0.50, 0.20, 0.06) if int(t[0]) < int(t[1]) else Color(0.16, 0.36, 0.12))
	if zoom >= 1.7:
		for e: Array in NAMES:
			if int(e[1]) == 2 and _seen(e[0]):
				_name(l, _small, on_sheet(e[2]), str(GameState.PLACES[e[0]]["title"]), 13, Color(INK, 0.95))
	# what is still cloud says so
	for z in MapLand.ZONES.size() + FieldLand.REGIONS.size():
		if not MapLand.open(z):
			var at: Vector2 = MapLand.ZONES[z][1] if z < MapLand.ZONES.size() else (FieldLand.REGIONS[z - MapLand.ZONES.size()][2] as Vector2) / 3.0
			var c: Vector2 = on_sheet(at)
			var w: float = _mid.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			l.draw_string(_mid, c + Vector2(-w * 0.5, 9), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(INK, 0.34))
	if goal != GoalFinder.NOWHERE:
		_goal_flag(l, on_sheet(goal))
	_you(l, her)
	_draw_title(l)
	_draw_rose(l, _rose_rect(), k)


## Whether a dungeon is on her map yet.
func knows(id: String) -> bool:
	if Minimap.been(id) or _done(id):
		return true
	for d: Array in SEALS:
		if d[0] == id:
			return d[2] != "" and _seen(d[2])
	return false


func _done(id: String) -> bool:
	for d: Array in GoalFinder.DUNGEONS:
		if d[0] == id:
			return GameState.flag(d[3])
	return false


# ---------------------------------------------------------------- marks

## A dungeon: a wax seal with a flame pressed in it - gold when it is done with.
func _seal(l: Control, c: Vector2, done: bool) -> void:
	var rim := PackedVector2Array()
	for i in 24:
		var a: float = TAU * i / 24.0
		rim.append(c + Vector2(cos(a), sin(a)) * (9.0 + 0.7 * sin(a * 5.0 + c.x)))
	l.draw_colored_polygon(rim, Color(0.95, 0.68, 0.18) if done else Color(0.66, 0.13, 0.08))
	rim.append(rim[0])
	rim.append(rim[1])
	l.draw_polyline(rim, INK, 1.4, true)
	l.draw_arc(c, 6.4, 0.0, TAU, 20, Color(INK, 0.35), 1.0, true)
	_flame(l, c + Vector2(0, -0.5), 5.4, Color(0.62, 0.20, 0.04) if done else Color(1.0, 0.82, 0.50), Color(0.95, 0.68, 0.18) if done else Color(0.66, 0.13, 0.08))


func _flame(l: Control, c: Vector2, r: float, outer: Color, core: Color) -> void:
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in 20:
		var t: float = TAU * (i + 0.5) / 20.0
		var v := Vector2(sin(t) * pow(sin(t * 0.5), 1.5) * r * 0.92, -cos(t) * r)
		a.append(c + v)
		b.append(c + Vector2(0, r * 0.30) + v * 0.54)
	l.draw_colored_polygon(a, outer)
	l.draw_colored_polygon(b, core)


func _flag_rect(c: Vector2) -> Rect2:
	return Rect2(c + Vector2(-6, -34), Vector2(34, 40))


## The goal: a pennant on a staff.
func _goal_flag(l: Control, c: Vector2) -> void:
	var beat: float = 0.5 + 0.5 * sin(_t * 4.0)
	l.draw_arc(c, 8.0 + beat * 7.0, 0.0, TAU, 28, Color(0.82, 0.20, 0.04, 0.85 - beat * 0.6), 2.2, true)
	var top: Vector2 = c + Vector2(0, -30)
	var flag := PackedVector2Array([top, top + Vector2(12, 1.5 + sin(_t * 5.0) * 1.2), top + Vector2(25, -0.5 + sin(_t * 5.0 + 1.0) * 1.6), top + Vector2(19, 6.0), top + Vector2(25, 13.0 + sin(_t * 5.0 + 1.0) * 1.6), top + Vector2(12, 14.0 + sin(_t * 5.0) * 1.2), top + Vector2(0, 12.5)])
	l.draw_line(c, top + Vector2(0, -3), PAPER.lightened(0.2), 5.0, true)
	var ring := flag.duplicate()
	ring.append(flag[0])
	ring.append(flag[1])
	l.draw_polyline(ring, PAPER.lightened(0.2), 5.0, true)
	l.draw_line(c, top + Vector2(0, -3), INK, 2.2, true)
	l.draw_colored_polygon(flag, Color(0.80, 0.17, 0.05))
	l.draw_polyline(ring, INK, 1.4, true)
	_flame(l, top + Vector2(8.5, 7.0), 4.6, GOLD, Color(1.0, 0.95, 0.7))


## Ember: a flame in a ring, with "You" beside it, standing out from everything else.
func _you(l: Control, c: Vector2) -> void:
	var beat: float = 0.5 + 0.5 * sin(_t * 5.0)
	l.draw_circle(c, 13.0 + beat * 6.0, Color(1.0, 0.42, 0.08, 0.34 - beat * 0.22), true, -1.0, true)
	l.draw_circle(c, 10.6, INK, true, -1.0, true)
	l.draw_circle(c, 9.0, Color(1.0, 0.95, 0.80), true, -1.0, true)
	_flame(l, c, 7.8, Color(0.86, 0.20, 0.03), Color(1.0, 0.74 + beat * 0.1, 0.20))


func _title_rect() -> Rect2:
	# out of her way: if she stands under it, it hangs at the foot of the sheet instead
	var r := Rect2(10, 10, 272, 60)
	if close and r.grow(16.0).has_point(_her_near()):
		r.position.y = _clip.size.y - 74.0
	return r


func _her_near() -> Vector2:
	var p: Vector3 = (hud.minimap.main.get("player") as Node3D).global_position
	return on_near(Vector2(p.x, p.z))


func _draw_title(l: Control) -> void:
	var t: float = GameState.time_of_day
	var part: String = "Night" if GameState.is_night() else ("Dawn" if t < 7.0 else ("Morning" if t < 12.0 else ("Afternoon" if t < 18.0 else "Dusk")))
	_ribbon(l, _title_rect(), "THE LAND ABOUT HEARTHVALE" if not close else str(AREA_NAMES.get(hud.minimap.area_id, "")).to_upper(), "%s, %02d:%02d" % [part, int(t), int((t - int(t)) * 60.0)])


## A strip of vellum with its ends turned under.
func _ribbon(l: Control, r: Rect2, title: String, under: String) -> void:
	for sx: float in [-1.0, 1.0]:
		var e := Vector2(r.position.x + (0.0 if sx < 0.0 else r.size.x), r.position.y)
		var tail := PackedVector2Array([e + Vector2(-sx * 20, 14), e + Vector2(sx * 4, 16), e + Vector2(-sx * 4, 36), e + Vector2(sx * 4, 57), e + Vector2(-sx * 20, 55)])
		l.draw_colored_polygon(tail, Color(0.72, 0.58, 0.38))
		tail.append(tail[0])
		l.draw_polyline(tail, INK, 1.5, true)
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 21:
		var f: float = i / 20.0
		var y: float = sin(f * PI) * -4.0
		top.append(r.position + Vector2(10.0 + f * (r.size.x - 20.0), 7.0 + y))
		low.append(r.position + Vector2(10.0 + f * (r.size.x - 20.0), 53.0 + y))
	var body := top.duplicate()
	for i in range(low.size() - 1, -1, -1):
		body.append(low[i])
	l.draw_colored_polygon(body, Color(0.96, 0.89, 0.73))
	body.append(body[0])
	l.draw_polyline(body, INK, 1.8, true)
	l.draw_polyline(_nudge(top, 3.5), Color(INK, 0.35), 1.0, true)
	l.draw_polyline(_nudge(low, -3.5), Color(INK, 0.35), 1.0, true)
	var fs: int = 15
	while fs > 10 and _big.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 34.0:
		fs -= 1
	var w: float = _big.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	l.draw_string(_big, r.position + Vector2((r.size.x - w) * 0.5, 26), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
	w = _slant.get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	l.draw_string(_slant, r.position + Vector2((r.size.x - w) * 0.5, 43), under, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(INK, 0.85))


func _nudge(pts: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(p + Vector2(0, by))
	return out


func _rose_rect() -> Rect2:
	var far: bool = zoom < 1.05 and not close
	return Rect2(_clip.size - (Vector2(128, 158) if far else Vector2(102, 128)), Vector2(120, 150) if far else Vector2(94, 120))


## The compass rose, and the scale under it.
func _draw_rose(l: Control, r: Rect2, k: float) -> void:
	var c: Vector2 = r.position + Vector2(r.size.x * 0.5, r.size.y * 0.44)
	var R: float = r.size.x * 0.358
	l.draw_circle(c, R + 1.0, Color(PAPER.lightened(0.15), 0.75), true, -1.0, true)
	for q: Array in [[R, 1.6], [R - 4.0, 0.9], [R * 0.52, 1.0]]:
		l.draw_arc(c, q[0], 0.0, TAU, 60, Color(INK, 0.9), q[1], true)
	for i in 32:
		var a: float = TAU * i / 32.0
		var d := Vector2(sin(a), -cos(a))
		if i % 2 == 0:
			l.draw_line(c + d * (R - 4.0), c + d * R, INK, 1.0, true)
	# sixteen points: each half pale and half dark, as an engraver cuts them
	for ring: Array in [[8, PI / 8.0, R * 0.52, 3.6], [4, PI / 4.0, R * 0.76, 6.0], [4, 0.0, R + 7.0, 8.4]]:
		for i in int(ring[0]):
			var a: float = TAU * i / float(ring[0]) + float(ring[1])
			var d := Vector2(sin(a), -cos(a))
			var s: Vector2 = d.orthogonal() * float(ring[3]) * R / 43.0
			var root: Vector2 = c + d * float(ring[3]) * R / 43.0
			var north: bool = float(ring[1]) == 0.0 and i == 0
			l.draw_colored_polygon(PackedVector2Array([c, root + s, c + d * float(ring[2])]), Color(0.98, 0.93, 0.80) if not north else Color(0.92, 0.40, 0.22))
			l.draw_colored_polygon(PackedVector2Array([c, root - s, c + d * float(ring[2])]), Color(0.36, 0.24, 0.15) if not north else Color(0.66, 0.10, 0.04))
			l.draw_polyline(PackedVector2Array([root + s, c + d * float(ring[2]), root - s]), INK, 1.0, true)
	l.draw_circle(c, 3.6, GOLD, true, -1.0, true)
	l.draw_arc(c, 3.6, 0.0, TAU, 14, INK, 1.1, true)
	for e: Array in [["N", Vector2(0, -R - 14.0), 19], ["E", Vector2(R + 11.0, 0), 12], ["S", Vector2(0, R + 11.0), 12], ["W", Vector2(-R - 12.0, 0), 12]]:
		_written(l, _big if e[0] == "N" else _mid, c + (e[1] as Vector2) + (Vector2(1.5, 0) if e[0] == "N" else Vector2.ZERO), e[0], e[2], Color(0.66, 0.10, 0.04) if e[0] == "N" else INK)
	# the scale: field paces on the big map, true ones close to
	var per: float = k / 3.0 if not close else near_px()
	var len_ := 500.0
	for v: float in [500.0, 200.0, 100.0, 50.0, 20.0, 10.0, 5.0, 2.0]:
		len_ = v
		if v * per <= 96.0:
			break
	var wide: float = len_ * per
	var o := Vector2(r.get_center().x - wide * 0.5, r.end.y - 18.0)
	for i in 4:
		var b := Rect2(o + Vector2(wide * i / 4.0, 0), Vector2(wide / 4.0, 4.5))
		l.draw_rect(b, INK if i % 2 == 0 else Color(0.97, 0.91, 0.76))
	l.draw_rect(Rect2(o, Vector2(wide, 4.5)), INK, false, 1.2)
	_written(l, _small, Vector2(r.get_center().x, r.end.y - 5.0), "%d paces" % int(len_), 11, INK)


# ---------------------------------------------------------------- names and marks of the close-up

func _draw_near(l: Control) -> void:
	var mm: Minimap = hud.minimap
	for r: Rect2 in [_title_rect(), _rose_rect()]:
		_kept_off.append(r)
	var her: Vector2 = _her_near()
	_kept_off.append(Rect2(her - Vector2(14, 14), Vector2(28, 28)))
	var g: Vector2 = GoalFinder.heading(mm.area_id)
	if g != GoalFinder.NOWHERE:
		_kept_off.append(_flag_rect(on_near(g)))
	var page := Rect2(Vector2(14, 14), l.size - Vector2(28, 28))
	var ways: Array = mm.ways()
	for w: Array in ways:
		var c: Vector2 = on_near(w[0])
		if page.has_point(c):
			_kept_off.append(Rect2(c - Vector2(9, 11), Vector2(18, 21)))
	if mm.chart != null and "places" in mm._area:
		for p: Array in mm._area.get("places"):
			var id: String = p[2]
			if _seen(id) and GameState.PLACES.has(id) and not shown.has(str(GameState.PLACES[id]["title"]).to_upper()):
				_name(l, _big, on_near(p[0]), str(GameState.PLACES[id]["title"]).to_upper(), 15, INK)
	for w: Array in ways:
		var c: Vector2 = on_near(w[0])
		if not page.has_point(c):
			continue
		_gate(l, c)
		var to: String = "The way out" if w[1] == "out" else str(AREA_NAMES.get(w[1], ""))
		if not shown.has(to.to_upper()):
			_name(l, _slant, c + Vector2(0, 21), to, 13, Color(0.50, 0.20, 0.06))
	if mm.area_id == "field":
		for i in FieldLand.REGIONS.size():
			if GameState.flag("region_" + str(FieldLand.REGIONS[i][0])):
				_name(l, _slant, on_near((FieldLand.REGIONS[i][2] as Vector2) + Vector2(0, 40)), str(FieldLand.REGIONS[i][1]), 14, Color(0.50, 0.20, 0.06))
	if g != GoalFinder.NOWHERE:
		_goal_flag(l, on_near(g))
	var f := Vector2(sin(mm.arrow), -cos(mm.arrow))
	var r_: Vector2 = f.orthogonal()
	var beat: float = 0.5 + 0.5 * sin(_t * 5.0)
	l.draw_circle(her, 17.0 + beat * 6.0, Color(1.0, 0.42, 0.08, 0.34 - beat * 0.22), true, -1.0, true)
	l.draw_colored_polygon(PackedVector2Array([her + f * 18.0, her + r_ * 12.0 - f * 12.0, her - f * 6.0, her - r_ * 12.0 - f * 12.0]), Color(1.0, 0.95, 0.80))
	l.draw_colored_polygon(PackedVector2Array([her + f * 14.0, her - f * 4.4, her - r_ * 8.8 - f * 9.4]), Color(0.93, 0.32, 0.08))
	l.draw_colored_polygon(PackedVector2Array([her + f * 14.0, her + r_ * 8.8 - f * 9.4, her - f * 4.4]), Color(0.70, 0.13, 0.03))
	_draw_title(l)
	_draw_rose(l, _rose_rect(), 1.0)


func _gate(l: Control, c: Vector2) -> void:
	var arch := PackedVector2Array()
	for i in 11:
		var a: float = PI + PI * i / 10.0
		arch.append(c + Vector2(cos(a) * 6.4, sin(a) * 6.4 - 1.5))
	arch.append(c + Vector2(6.4, 7.0))
	arch.append(c + Vector2(-6.4, 7.0))
	var ring := arch.duplicate()
	ring.append(arch[0])
	ring.append(arch[1])
	l.draw_polyline(ring, PAPER.lightened(0.2), 5.5, true)
	l.draw_colored_polygon(arch, Color(0.42, 0.25, 0.14))
	l.draw_polyline(ring, INK, 1.7, true)


# ---------------------------------------------------------------- the border of the sheet

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.02, 0.03, 0.86))
	# the sheet's own edge, cut by hand
	var r: Rect2 = sheet_rect()
	var edge := PackedVector2Array()
	for side in 4:
		var a: Vector2 = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)][side]
		var b: Vector2 = [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position][side]
		var n: Vector2 = (b - a).normalized().orthogonal()
		for i in 46:
			edge.append(a.lerp(b, i / 46.0) - n * (sin(i * 1.9 + side * 4.0) * 1.3 + sin(i * 0.63 + side) * 1.6 + (2.6 if (i * 7 + side * 3) % 23 == 0 else 0.0)))
	for i in 5:
		draw_colored_polygon(_shift(edge, Vector2(2.0 + i * 1.6, 3.0 + i * 1.8)), Color(0, 0, 0, 0.10))
	draw_colored_polygon(edge, Color(0.80, 0.68, 0.47))
	edge.append(edge[0])
	draw_polyline(edge, Color(0.42, 0.28, 0.15), 2.0, true)
	_draw_panel()


func _shift(p: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v: Vector2 in p:
		out.append(v + by)
	return out


## Over the edge of the picture: a double rule, a chequered band, and a knot at each corner.
func _draw_frame(l: Control) -> void:
	var r: Rect2 = inner()
	l.draw_rect(r.grow(1.0), INK, false, 2.0)
	var o: Rect2 = r.grow(8.0)
	l.draw_rect(o, INK, false, 1.4)
	var nx: int = int(r.size.x / 34.0)
	var ny: int = int(r.size.y / 34.0)
	for i in nx:
		if i % 2 == 0:
			for y: float in [r.position.y - 6.6, r.end.y + 3.2]:
				l.draw_rect(Rect2(r.position.x + r.size.x * i / nx, y, r.size.x / nx, 3.4), Color(INK, 0.88))
	for i in ny:
		if i % 2 == 0:
			for x: float in [r.position.x - 6.6, r.end.x + 3.2]:
				l.draw_rect(Rect2(x, r.position.y + r.size.y * i / ny, 3.4, r.size.y / ny), Color(INK, 0.88))
	for c: Vector2 in [r.position + Vector2(-3, -3), Vector2(r.end.x + 3, r.position.y - 3), r.end + Vector2(3, 3), Vector2(r.position.x - 3, r.end.y + 3)]:
		l.draw_circle(c, 11.0, Color(0.88, 0.77, 0.56), true, -1.0, true)
		l.draw_arc(c, 11.0, 0.0, TAU, 28, INK, 1.7, true)
		for i in 8:
			var a: float = TAU * i / 8.0
			var d := Vector2(cos(a), sin(a))
			var s: Vector2 = d.orthogonal() * 2.3
			l.draw_colored_polygon(PackedVector2Array([c, c + d * 4.5 + s, c + d * (9.0 if i % 2 == 0 else 6.6), c + d * 4.5 - s]), Color(0.70, 0.20, 0.08) if i % 2 == 0 else INK)
		l.draw_circle(c, 2.2, GOLD, true, -1.0, true)
	# which buttons work it
	var g := GameState
	var words: String
	if g.pad_active:
		words = "Left stick: move     %s / %s: closer, further     %s: %s     %s: close the map" % [g.key_label("ash"), g.key_label("block"), g.key_label("interact"), "the whole land" if close else "where I am", g.key_label("map")]
	else:
		words = "Arrows or drag: move     Wheel or + / -: closer, further     %s: %s     %s: close the map" % [g.key_label("interact"), "the whole land" if close else "where I am", g.key_label("map")]
	l.draw_string(ThemeDB.fallback_font, Vector2(20.0, size.y - 18.0), words, HORIZONTAL_ALIGNMENT_CENTER, size.x - 40.0, 15, Color(CREAM, 0.92))


# ---------------------------------------------------------------- the side panel

var _y := 0.0


func _heading(x: float, w: float, text: String) -> void:
	_y += 9.0
	draw_line(Vector2(x, _y), Vector2(x + w, _y), Color(GOLD, 0.35), 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.5, _y - 4), Vector2(x + w * 0.5 + 6, _y), Vector2(x + w * 0.5, _y + 4), Vector2(x + w * 0.5 - 6, _y)]), Color(GOLD, 0.8))
	_y += 21.0
	draw_string(_big, Vector2(x, _y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
	_y += 20.0


## A line of the ledger: what, dots, how many.
func _count(x: float, w: float, what: String, n: String) -> void:
	var f: Font = ThemeDB.fallback_font
	draw_string(f, Vector2(x, _y), what, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CREAM)
	var a: float = x + f.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 8.0
	var nw: float = f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	while a < x + w - nw - 8.0:
		draw_circle(Vector2(a, _y - 3.0), 0.9, Color(DIM, 0.5))
		a += 6.0
	draw_string(f, Vector2(x + w - nw, _y), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GOLD)
	_y += 19.0


func _draw_panel() -> void:
	var font: Font = ThemeDB.fallback_font
	var pw: float = panel_width()
	var panel := Rect2(size.x - pw - 24.0, 24.0, pw, size.y - 74.0)
	draw_rect(panel.grow(4.0), Color(0.36, 0.20, 0.08))
	draw_rect(panel.grow(4.0), GOLD.darkened(0.1), false, 1.6)
	draw_rect(panel, Color(0.115, 0.060, 0.062))
	draw_rect(panel.grow(-5.0), Color(GOLD, 0.30), false, 1.0)
	for c: Vector2 in [panel.position, Vector2(panel.end.x, panel.position.y), panel.end, Vector2(panel.position.x, panel.end.y)]:
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)]), GOLD)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)]), Color(0.62, 0.14, 0.05))
	var x: float = panel.position.x + 20.0
	var w: float = pw - 40.0
	_y = panel.position.y + 34.0
	draw_string(_big, Vector2(x, _y), "EMBER", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, GOLD)
	# shards toward the next heart, on the same line
	for i in 4:
		var c := Vector2(x + w - 58.0 + i * 17.0, _y - 7.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(5.5, 0), c + Vector2(0, 8), c + Vector2(-5.5, 0)]), Color(1.0, 0.55, 0.12) if i < GameState.shards % 4 else Color(0.32, 0.15, 0.11))
	_y += 23.0
	var step: float = minf(25.0, w / maxi(1, GameState.max_hearts))
	for i in GameState.max_hearts:
		var c := Vector2(x + 10.0 + i * step, _y)
		HeartArt.draw(self, c, 9.5, 0 if i >= GameState.hearts else 4 - GameState.chips if i == GameState.hearts - 1 else 4)
	_y += 30.0
	var freed := 0
	var caches := 0
	for k: String in GameState.flags:
		if k.begins_with("freed_") and GameState.flags[k]:
			freed += 1
		elif k.begins_with("cache_") and GameState.flags[k] and not WorldFinds.SITES.any(func(e: Array) -> bool: return "cache_" + str(e[0]) == k):
			caches += 1
	_count(x, w, "Sunstones", str(GameState.sunstones))
	_count(x, w, "Caged phoenixes freed", "%d of %d" % [freed, GameState.CAGES])
	_count(x, w, "Secrets found", "%d of %d" % [caches, GameState.CACHES])
	_count(x, w, "Finds in the field", "%d of %d" % [WorldFinds.total_found(), WorldFinds.SITES.size()])
	# the medallions, and the places for the ones she has not got
	_y -= 8.0
	_heading(x, w, "MEDALLIONS")
	var each: float = w / Medal.ORDER.size()
	for i in Medal.ORDER.size():
		Medal.draw(self, Vector2(x + each * (i + 0.5), _y + 4.0), minf(each * 0.47, 17.0), Medal.ORDER[i], Medal.has(Medal.ORDER[i]))
	_y += 30.0
	_y -= 8.0
	_heading(x, w, "GOAL")
	var goal: String = GameState.keys_text(GameState.objective) if GameState.objective != "" else (hud.goal_text() if hud != null and hud.goal_text() != "" else "Wander.")
	_flame(self, Vector2(x + 6.0, _y - 5.0), 7.5, Color(0.86, 0.24, 0.05), GOLD)
	draw_multiline_string(font, Vector2(x + 20.0, _y), goal, HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 14, 3, CREAM)
	_y += font.get_multiline_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 14, 3).y - 14.0
	_heading(x, w, "CARRYING")
	var have: Array[String] = []
	for id: String in ITEM_NAMES:
		if GameState.has_item(id):
			have.append("Emberblade - mended, hits twice as hard" if id == "emberblade" and GameState.has_item("brightblade") else ("Flasks, %d of %d full" % [Flask.full(), Flask.owned()] if id == "flask" and Flask.owned() > 1 else str(ITEM_NAMES[id])))
	if Trade.carrying() != "":
		have.append(Trade.carrying().capitalize())
	if GameState.flags.get("has_rod", false):
		have.append("Tolle's fishing rod")
	if int(GameState.flags.get("fish", 0)) > 0:
		have.append("Mirrormere fish x%d" % int(GameState.flags.get("fish", 0)))
	if GameState.flags.get("has_parcel", false):
		have.append("Voss's parcel")
	if GameState.flags.get("chick_carried", false):
		have.append("A tiny true phoenix")
	if have.is_empty():
		draw_string(font, Vector2(x, _y), "Nothing yet.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DIM)
		_y += 17.0
	if have.size() > 8:
		# a full bag is written in two columns, names only, so that the errands keep their room
		var half: int = (have.size() + 1) / 2
		for i in have.size():
			var at := Vector2(x + (0.0 if i < half else w * 0.5), _y + (i if i < half else i - half) * 17.0)
			draw_circle(at + Vector2(4.0, -4.5), 2.6, Color(1.0, 0.55, 0.12), true, -1.0, true)
			draw_string(font, at + Vector2(14.0, 0), have[i].get_slice(" - ", 0), HORIZONTAL_ALIGNMENT_LEFT, w * 0.5 - 18.0, 13, CREAM)
		_y += half * 17.0
		have = []
	for t: String in have:
		# the thing, and what it is for in a quieter voice
		var a: String = t.get_slice(" - ", 0)
		draw_circle(Vector2(x + 4.0, _y - 4.5), 2.6, Color(1.0, 0.55, 0.12), true, -1.0, true)
		draw_string(font, Vector2(x + 14.0, _y), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CREAM)
		if t.contains(" - "):
			var at: float = 14.0 + font.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 8.0
			draw_string(font, Vector2(x + at, _y), t.get_slice(" - ", 1), HORIZONTAL_ALIGNMENT_LEFT, w - at, 12, DIM)
		_y += 17.0
	_y -= 9.0
	_heading(x, w, "ERRANDS")
	var bottom: float = panel.end.y - 12.0
	var any := false
	var done: Array[String] = []
	var begun: Array[String] = []
	for id: String in GameState.QUESTS:
		if GameState.quest(id) == 2:
			done.append(str(GameState.QUESTS[id]["title"]))
		elif GameState.quest(id) == 1:
			begun.append(id)
	if _errand_from >= begun.size():
		_errand_from = 0
	_errand_next = 0
	for n in range(_errand_from, begun.size()):
		var id: String = begun[n]
		var q: Dictionary = GameState.QUESTS[id]
		any = true
		var what: String = str(q["what"]) if id != "trade" else Trade.errand()
		var wh: float = font.get_multiline_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, w - 16.0, 12, 3).y
		if _y + wh + 16.0 + 14.0 > bottom and n > _errand_from:
			_errand_next = n
			draw_string(font, Vector2(x, bottom - 2.0), "...and more: %s" % GameState.key_label("jump"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
			return
		draw_rect(Rect2(x, _y - 10.0, 9.0, 9.0), CREAM, false, 1.5)
		draw_string(font, Vector2(x + 16.0, _y), str(q["title"]), HORIZONTAL_ALIGNMENT_LEFT, w - 16.0, 14, CREAM)
		_y += 15.0
		draw_multiline_string(font, Vector2(x + 16.0, _y), what, HORIZONTAL_ALIGNMENT_LEFT, w - 16.0, 12, 3, DIM)
		_y += wh + 5.0
	if _errand_from > 0:
		draw_string(font, Vector2(x, bottom - 2.0), "%s: the first ones again" % GameState.key_label("jump"), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
		return
	for title: String in done:
		if _y > bottom:
			break
		any = true
		draw_polyline(PackedVector2Array([Vector2(x + 1.0, _y - 6.0), Vector2(x + 4.0, _y - 2.0), Vector2(x + 10.0, _y - 11.0)]), GOLD, 2.0, true)
		draw_string(font, Vector2(x + 16.0, _y), title, HORIZONTAL_ALIGNMENT_LEFT, w - 16.0, 13, Color(GOLD, 0.80))
		_y += 17.0
	if not any and _y < bottom:
		draw_multiline_string(font, Vector2(x, _y), "None yet. Talk to people, and they will ask you for help.", HORIZONTAL_ALIGNMENT_LEFT, w, 13, 2, DIM)
