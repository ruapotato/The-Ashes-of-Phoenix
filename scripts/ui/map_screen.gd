class_name MapScreen
extends Control
## The map and errands screen (Tab / Back; also reached from the pause menu): a hand-inked parchment map of the world, with what Ember carries,
## what she has found and the errands she has taken on. Drawn entirely in code.

const INK := Color(0.30, 0.18, 0.10)
const PAPER := Color(0.87, 0.77, 0.57)
const LAND := Color(0.74, 0.74, 0.46)
const WATER := Color(0.42, 0.62, 0.70)
const GOLD := Color(1.0, 0.72, 0.2)
const MAP_MIN := Vector2(-335, -262)
const MAP_MAX := Vector2(245, 185)
const ITEM_NAMES := {"emberblade": "Emberblade", "wingshield": "Wingshield", "phoenix_plume": "Phoenix Plume - glide", "wand": "Sunstone Wand - fire", "ashform": "Ash Form", "egg": "Phoenix Egg - burn up, hatch there", "rekindle": "Rekindle - make one broken thing whole", "updraft": "Updraft - climb on her own wings", "breath": "Second Breath - heal, or raise the fallen"}
const CONTROLS_RAW := "Move {move}    Camera {cam}    Jump / Glide {jump}    Sword {attack}    Shield {block}    Wand {flare}    Ash {ash}    Flick {hint}    Use {interact}    Whistle {whistle}    Close map {map}    Pause menu {pause}    Music {mute_music}"

var _t := 0.0
var _origin := Vector2.ZERO
var _scale := 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _m(p: Vector2) -> Vector2:
	return _origin + (p - MAP_MIN) * _scale


## A wobbly closed outline: nothing on this map is a rectangle.
func _blob(c: Vector2, rx: float, ry: float, seed_: float, wob: float = 0.10, n: int = 48) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a: float = TAU * i / n
		var k: float = 1.0 + wob * (sin(a * 3.0 + seed_) * 0.5 + sin(a * 5.0 + seed_ * 2.3) * 0.3 + sin(a * 9.0 + seed_ * 0.7) * 0.2)
		pts.append(_m(c + Vector2(cos(a) * rx, sin(a) * ry) * k))
	return pts


func _outline(pts: PackedVector2Array, col: Color, width: float) -> void:
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, col, width, true)


func _region(c: Vector2, rx: float, ry: float, seed_: float, fill: Color, wob: float = 0.10) -> void:
	var pts := _blob(c, rx, ry, seed_, wob)
	draw_colored_polygon(pts, fill)
	_outline(pts, INK, 2.0)
	# a second, lighter stroke just inside, like a pen gone over twice
	_outline(_blob(c, rx * 0.965, ry * 0.965, seed_ + 0.4, wob), Color(INK, 0.25), 1.0)


func _dashed(a: Vector2, b: Vector2, col: Color, width: float, wig: float = 0.0) -> void:
	var n: int = maxi(2, int(a.distance_to(b) * _scale / 9.0))
	var side: Vector2 = (b - a).normalized().orthogonal()
	for i in n:
		if i % 2 == 1:
			continue
		var f0: float = float(i) / n
		var f1: float = float(i + 1) / n
		draw_line(_m(a.lerp(b, f0) + side * sin(f0 * 9.0) * wig), _m(a.lerp(b, f1) + side * sin(f1 * 9.0) * wig), col, width, true)


func _mountain(p: Vector2, s: float, smoke: bool = false) -> void:
	var c: Vector2 = _m(p)
	var k: float = s * _scale
	draw_colored_polygon(PackedVector2Array([c + Vector2(-k, k * 0.6), c + Vector2(-k * 0.15, -k * 0.8), c + Vector2(k * 0.1, -k * 0.7), c + Vector2(k, k * 0.6)]), Color(0.62, 0.52, 0.42))
	draw_polyline(PackedVector2Array([c + Vector2(-k, k * 0.6), c + Vector2(-k * 0.15, -k * 0.8), c + Vector2(k * 0.1, -k * 0.7), c + Vector2(k, k * 0.6)]), INK, 2.0, true)
	draw_line(c + Vector2(-k * 0.15, -k * 0.8), c + Vector2(-k * 0.3, k * 0.1), Color(INK, 0.5), 1.0, true)
	draw_line(c + Vector2(k * 0.1, -k * 0.7), c + Vector2(k * 0.35, k * 0.2), Color(INK, 0.5), 1.0, true)
	if smoke:
		draw_colored_polygon(PackedVector2Array([c + Vector2(-k * 0.15, -k * 0.8), c + Vector2(k * 0.1, -k * 0.7), c + Vector2(0, -k * 0.55)]), Color(0.95, 0.40, 0.10))
		for i in 4:
			draw_circle(c + Vector2(k * 0.05 + i * k * 0.16 + sin(_t * 0.8 + i) * 2.0, -k * 0.95 - i * k * 0.2), k * (0.10 + i * 0.04), Color(0.35, 0.30, 0.30, 0.55 - i * 0.1))


func _tree(p: Vector2, s: float, col: Color) -> void:
	var c: Vector2 = _m(p)
	var k: float = s * _scale
	draw_line(c, c + Vector2(0, -k * 0.8), INK, 1.5)
	draw_circle(c + Vector2(0, -k * 1.2), k * 0.7, INK)
	draw_circle(c + Vector2(0, -k * 1.2), k * 0.7 - 1.3, col)


var label_spots: Array[Rect2] = []      # where names were last written (tests look for overlaps)


func _label(p: Vector2, text: String, fs: int = 14, dy: float = 0.0) -> void:
	var font: Font = ThemeDB.fallback_font
	var c: Vector2 = _m(p)
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := Vector2(c.x - tw * 0.5, c.y + dy)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(PAPER, 0.9))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)


func _seen(id: String) -> bool:
	return bool(GameState.flags.get("seen_" + id, false))


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var w: float = size.x
	var h: float = size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.02, 0.03, 0.82))
	var panel_w: float = clampf(w * 0.29, 300.0, 400.0)
	var sheet := Rect2(24.0, 22.0, w - panel_w - 60.0, h - 82.0)
	# the parchment: torn-edged, blotched
	var edge := PackedVector2Array()
	var per: int = 30
	for i in per:
		edge.append(sheet.position + Vector2(sheet.size.x * i / per, sin(i * 2.7) * 3.0 + sin(i * 0.9) * 2.0))
	for i in per:
		edge.append(sheet.position + Vector2(sheet.size.x + sin(i * 3.1) * 3.0, sheet.size.y * i / per))
	for i in per:
		edge.append(sheet.position + Vector2(sheet.size.x * (1.0 - float(i) / per), sheet.size.y + sin(i * 2.2) * 3.0 + cos(i * 0.7) * 2.0))
	for i in per:
		edge.append(sheet.position + Vector2(sin(i * 2.9) * 3.0, sheet.size.y * (1.0 - float(i) / per)))
	draw_colored_polygon(edge, PAPER)
	for i in 26:
		var bp := sheet.position + Vector2(fposmod(i * 197.3, sheet.size.x), fposmod(i * 131.7, sheet.size.y))
		draw_circle(bp, 30.0 + fposmod(i * 17.0, 50.0), Color(0.62, 0.48, 0.28, 0.06))
	_outline(edge, Color(0.45, 0.30, 0.15), 3.0)
	_scale = minf((sheet.size.x - 30.0) / (MAP_MAX.x - MAP_MIN.x), (sheet.size.y - 30.0) / (MAP_MAX.y - MAP_MIN.y))
	_origin = sheet.position + (sheet.size - (MAP_MAX - MAP_MIN) * _scale) * 0.5

	# ---- land
	_region(Vector2(-255, -2), 66, 62, 1.0, LAND)                       # Hearthvale
	_region(Vector2(-255, -122), 56, 52, 4.2, LAND.lerp(Color(0.80, 0.62, 0.36), 0.3))   # Northvale
	_field_ground()                                                     # Sunreach Field (a third of its true size on this sheet)
	# the trail between Hearthvale and Northvale
	_dashed(Vector2(-250, -50), Vector2(-250, -84), INK, 1.5, 2.0)
	# the gorge: a jagged crack with hatching, and the broken bridge
	var crack := PackedVector2Array()
	for i in 15:
		crack.append(_m(Vector2(-193.0 + sin(i * 2.4) * 4.0 + (i % 2) * 3.0, -66.0 + i * 9.5)))
	draw_polyline(crack, INK, 3.0, true)
	for i in 14:
		draw_line(crack[i], crack[i] + Vector2(6.0, 3.0), Color(INK, 0.6), 1.0, true)
	draw_line(_m(Vector2(-204, 0)), _m(Vector2(-197, 0)), INK, 3.0)
	draw_line(_m(Vector2(-189, 0)), _m(Vector2(-184, 0)), INK, 3.0)
	# roads
	_field_roads()
	_dashed(Vector2(-240, 0), Vector2(-204, 0), Color(0.50, 0.32, 0.18), 2.0, 1.0)
	# the Millbrook
	var brook := PackedVector2Array()
	for q: Vector2 in FieldLand.STREAM:
		brook.append(_m(q / 3.0))
	draw_polyline(brook, INK, 4.0, true)
	draw_polyline(brook, WATER, 2.4, true)
	# Mirrormere and its island
	var lake := _blob(FieldLand.LAKE / 3.0, 15, 14, 3.3, 0.05)
	draw_colored_polygon(lake, WATER)
	_outline(lake, INK, 2.0)
	for i in 5:
		var wp: Vector2 = _m(Vector2(-60.0 + i * 26.0, 163.0 + sin(i * 2.0) * 5.0))
		draw_arc(wp, 4.0, PI * 1.1, PI * 1.9, 6, Color(1, 1, 1, 0.5), 1.0, true)
	var isle := _blob(FieldLand.ISLE / 3.0, 3.6, 3.2, 0.6, 0.12, 20)
	draw_colored_polygon(isle, LAND)
	_outline(isle, INK, 1.5)
	# mountains along the north, Mount Pyre smoking above them
	for i in 9:
		if i == 4:
			continue
		_mountain(Vector2(-150.0 + i * 38.0 + sin(i * 1.7) * 6.0, -160.0 + cos(i * 2.1) * 6.0), 15.0 + fposmod(i * 3.7, 6.0))
	_mountain(Vector2(0, -200), 30.0, true)
	# the Rising Canyon: a notch in the range
	var cy := _m(Vector2(85, -128))
	draw_polyline(PackedVector2Array([cy + Vector2(-7, 10), cy + Vector2(-3, -14), cy + Vector2(3, -14), cy + Vector2(7, 10)]), INK, 2.0, true)
	for i in 3:
		draw_arc(cy + Vector2(0, 2.0 - i * 6.0 - fposmod(_t * 4.0, 6.0)), 3.0, PI * 1.15, PI * 1.85, 5, Color(INK, 0.5), 1.0, true)
	# Sunreach: a walled round town
	var town := _blob(Vector2(182, 0), 45, 45, 5.0, 0.03, 40)
	draw_colored_polygon(town, Color(0.80, 0.70, 0.55))
	_outline(town, INK, 3.0)
	for i in 10:
		var a: float = TAU * i / 10.0 + 0.3
		var tp: Vector2 = _m(Vector2(182, 0) + Vector2(cos(a), sin(a)) * 45.0)
		draw_rect(Rect2(tp - Vector2(3, 3), Vector2(6, 6)), INK)
	for i in 9:
		var hp: Vector2 = _m(Vector2(182.0 + cos(i * 2.4) * (12.0 + i * 3.0), sin(i * 2.4) * (12.0 + i * 3.0)))
		draw_colored_polygon(PackedVector2Array([hp + Vector2(-4, 0), hp + Vector2(0, -5), hp + Vector2(4, 0)]), Color(0.70, 0.22, 0.16))
		draw_rect(Rect2(hp + Vector2(-3, 0), Vector2(6, 4)), Color(0.93, 0.86, 0.72))
	draw_rect(Rect2(_m(Vector2(137, 0)) - Vector2(3, 5), Vector2(6, 10)), Color(0.40, 0.25, 0.15))
	# Nestwood
	for i in 13:
		_tree(Vector2(124.0 + fposmod(i * 23.0, 44.0), 124.0 + fposmod(i * 37.0, 42.0)), 5.0 + (i % 3), Color(0.30, 0.50, 0.22) if i % 4 else Color(0.85, 0.42, 0.12))
	# the Burnt Keep
	var kp := _m(Vector2(-95, -92))
	draw_colored_polygon(PackedVector2Array([kp + Vector2(-9, 6), kp + Vector2(-9, -6), kp + Vector2(-5, -9), kp + Vector2(-3, -3), kp + Vector2(2, -3), kp + Vector2(3, -12), kp + Vector2(8, -8), kp + Vector2(9, 6)]), Color(0.32, 0.28, 0.28))
	draw_arc(kp + Vector2(0, 8), 13.0, 0.1, PI - 0.1, 10, Color(INK, 0.6), 1.0, true)
	# Kite Hill
	var kh := _m(Vector2(-80, 70))
	draw_arc(kh + Vector2(0, 6), 14.0, PI * 1.1, PI * 1.9, 10, INK, 2.0, true)
	draw_arc(kh + Vector2(0, 9), 20.0, PI * 1.2, PI * 1.8, 10, Color(INK, 0.5), 1.0, true)
	var kite: Vector2 = kh + Vector2(12.0 + sin(_t) * 2.0, -20.0 + cos(_t * 1.3) * 1.5)
	draw_line(kh + Vector2(0, -8), kite, Color(INK, 0.6), 1.0, true)
	draw_colored_polygon(PackedVector2Array([kite + Vector2(0, -5), kite + Vector2(4, 0), kite + Vector2(0, 6), kite + Vector2(-4, 0)]), Color(0.80, 0.20, 0.12))
	# Millbrook Farm: a windmill
	var ml := _m(Vector2(92, -44))
	draw_rect(Rect2(ml - Vector2(2.5, 0), Vector2(5, 9)), INK)
	for k in 4:
		var sa: float = _t * 0.6 + k * PI * 0.5
		draw_line(ml, ml + Vector2(cos(sa), sin(sa)) * 9.0, INK, 1.5, true)
	# the Sunstone Circle, Heron's Watch
	for k in 9:
		var sa: float = TAU * k / 9.0
		draw_circle(_m(Vector2(sin(sa), cos(sa)) * 11.0), 1.8, INK)
	draw_circle(_m(Vector2.ZERO), 3.0, GOLD)
	var hw := _m(FieldLand.TOWER / 3.0)
	draw_rect(Rect2(hw - Vector2(3, 9), Vector2(6, 9)), Color(0.72, 0.68, 0.60))
	draw_rect(Rect2(hw - Vector2(3, 9), Vector2(6, 9)), INK, false, 1.5)
	draw_circle(hw + Vector2(0, -11), 2.0, Color(1.0, 0.5, 0.1))
	# Hearthvale: the Roost and huts, the hill shrine; the Sanctum gate in Northvale
	var rp := _m(Vector2(-250, -12))
	draw_line(rp + Vector2(0, 6), rp + Vector2(0, -4), INK, 3.0)
	draw_circle(rp + Vector2(0, -9), 9.0, INK)
	draw_circle(rp + Vector2(0, -9), 7.5, Color(0.92, 0.40, 0.10))
	for k in 6:
		var ha: float = TAU * k / 6.0 + 0.4
		var hp2: Vector2 = _m(Vector2(-250, 6) + Vector2(cos(ha) * 22.0, sin(ha) * 16.0))
		draw_colored_polygon(PackedVector2Array([hp2 + Vector2(-4, 0), hp2 + Vector2(0, -5), hp2 + Vector2(4, 0)]), Color(0.78, 0.58, 0.28))
		draw_circle(hp2 + Vector2(0, 2), 2.5, Color(0.93, 0.86, 0.72))
	var sh := _m(Vector2(-282, -24))
	draw_arc(sh + Vector2(0, 4), 8.0, PI * 1.1, PI * 1.9, 8, INK, 1.5, true)
	for k in 3:
		draw_line(sh + Vector2(-4 + k * 4, 0), sh + Vector2(-4 + k * 4, -6), INK, 1.5)
	var sg := _m(Vector2(-250, -158))
	draw_arc(sg, 6.0, PI, TAU, 8, INK, 2.5, true)
	draw_line(sg + Vector2(-6, 0), sg + Vector2(-6, 5), INK, 2.5)
	draw_line(sg + Vector2(6, 0), sg + Vector2(6, 5), INK, 2.5)
	for i in 8:
		_tree(Vector2(-292.0 + fposmod(i * 31.0, 84.0), -150.0 + fposmod(i * 47.0, 62.0)), 3.5, Color(0.88, 0.45, 0.12) if i % 2 else Color(0.30, 0.50, 0.22))
	# compass
	var cp := sheet.position + Vector2(sheet.size.x - 46.0, sheet.size.y - 52.0)
	draw_colored_polygon(PackedVector2Array([cp + Vector2(0, -22), cp + Vector2(5, 0), cp + Vector2(0, 22), cp + Vector2(-5, 0)]), INK)
	draw_colored_polygon(PackedVector2Array([cp + Vector2(0, -22), cp + Vector2(5, 0), cp + Vector2(-5, 0)]), Color(0.75, 0.15, 0.10))
	draw_line(cp + Vector2(-16, 0), cp + Vector2(16, 0), INK, 1.5)
	draw_string(font, cp + Vector2(-5, -27), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)

	_field_fog()

	# ---- names: only what she has seen
	var label_off := {"roost": -24.0, "hearthvale": 34.0, "hill_shrine": 20.0, "gorge": 82.0, "northvale": 10.0, "sanctum": -12.0, "field": 10.0, "circle": -10.0, "herons_watch": -18.0, "mirrormere": 14.0, "kite_hill": 26.0, "burnt_keep": 22.0, "mill": 24.0, "nestwood": 42.0, "canyon": 28.0, "pyre_pass": 16.0, "mount_pyre": 36.0, "sunreach": 70.0}
	# the big names first, where they belong; the small ones step aside for whatever is already written
	const BIG := ["hearthvale", "northvale", "field", "sunreach", "mirrormere", "mount_pyre", "nestwood"]
	var taken: Array[Rect2] = []
	var ids: Array = GameState.PLACES.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return (a in BIG) and not (b in BIG))
	for id: String in ids:
		var place: Dictionary = GameState.PLACES[id]
		var dy: float = label_off.get(id, 16.0)
		var seen: bool = _seen(id)
		if not seen and id in ["hearthvale", "field", "northvale"]:
			continue
		var fs: int = 15 if id in BIG else (12 if seen else 14)
		var text: String = str(place["title"]) if seen else "?"
		var tw3: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var c3: Vector2 = _m(place["pos"])
		var at := Rect2()
		for step: float in [0.0, 13.0, -13.0, 26.0, -26.0, 39.0, -39.0, 52.0]:
			at = Rect2(c3.x - tw3 * 0.5, c3.y + dy + step - fs * 0.8, tw3, fs)
			if not taken.any(func(r: Rect2) -> bool: return r.grow(1.0).intersects(at)):
				dy += step
				break
		taken.append(at)
		if seen:
			_label(place["pos"], text, fs, dy)
		else:
			draw_string(font, c3 + Vector2(-4.0, dy), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(INK, 0.35))
	label_spots = taken

	# ---- Ember
	var me: Vector2 = _m(GameState.map_pos.clamp(MAP_MIN + Vector2(6, 6), MAP_MAX - Vector2(6, 6)))
	var pulse: float = 0.5 + 0.5 * sin(_t * 5.0)
	draw_circle(me, 10.0 + pulse * 5.0, Color(1.0, 0.45, 0.1, 0.30 - pulse * 0.15))
	var flame := PackedVector2Array()
	for i in 16:
		var a: float = TAU * i / 16.0
		flame.append(me + Vector2(sin(a) * 6.0 * (0.6 + 0.4 * absf(cos(a))), -cos(a) * 9.0 + (3.0 if cos(a) < 0.0 else 0.0)))
	draw_colored_polygon(flame, Color(0.45, 0.05, 0.0))
	var core := PackedVector2Array()
	for v in flame:
		core.append(me + Vector2(0, 1.5) + (v - me) * 0.65)
	draw_colored_polygon(core, Color(1.0, 0.35 + pulse * 0.3, 0.1))

	# title cartouche
	var hrs: int = int(GameState.time_of_day)
	var mins: int = int((GameState.time_of_day - hrs) * 60.0)
	var part: String = "Night" if GameState.is_night() else ("Dawn" if GameState.time_of_day < 7.0 else ("Morning" if GameState.time_of_day < 12.0 else ("Afternoon" if GameState.time_of_day < 18.0 else "Dusk")))
	draw_string(font, sheet.position + Vector2(22, 34), "HEARTHVALE AND THE FIELD", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
	draw_string(font, sheet.position + Vector2(22, 54), "%s, %02d:%02d" % [part, hrs, mins], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(INK, 0.8))

	# ---- side panel
	var px: float = w - panel_w - 22.0
	var panel := Rect2(px, 22.0, panel_w, h - 82.0)
	draw_rect(panel.grow(3), GOLD)
	draw_rect(panel, Color(0.10, 0.05, 0.06, 0.97))
	var tx: float = px + 18.0
	var tw: float = panel_w - 36.0
	var y: float = panel.position.y + 34.0
	var cream := Color(1.0, 0.93, 0.7)
	var dim := Color(0.78, 0.68, 0.55)
	draw_string(font, Vector2(tx, y), "EMBER", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, GOLD)
	draw_string(font, Vector2(tx + tw - 70.0, y), "paused", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, dim)
	y += 26.0
	for i in GameState.max_hearts:
		_heart(Vector2(tx + 10.0 + i * 24.0, y), 9.0, Color(0.95, 0.16, 0.12) if i < GameState.hearts else Color(0.35, 0.12, 0.12))
	y += 26.0
	for i in 4:
		var c := Vector2(tx + 8.0 + i * 15.0, y - 5.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(5, 0), c + Vector2(0, 7), c + Vector2(-5, 0)]), Color(1.0, 0.55, 0.12) if i < GameState.shards % 4 else Color(0.30, 0.14, 0.10))
	draw_string(font, Vector2(tx + 70.0, y), "ember shards  %d of 4" % (GameState.shards % 4), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cream)
	y += 22.0
	var gc := Vector2(tx + 8.0, y - 5.0)
	draw_colored_polygon(PackedVector2Array([gc + Vector2(0, -8), gc + Vector2(5, -1), gc + Vector2(5, 1), gc + Vector2(0, 8), gc + Vector2(-5, 1), gc + Vector2(-5, -1)]), GOLD)
	draw_string(font, Vector2(tx + 22.0, y), "%d sunstones" % GameState.sunstones, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cream)
	y += 22.0
	var freed: int = 0
	var caches: int = 0
	for k: String in GameState.flags:
		if k.begins_with("freed_") and GameState.flags[k]:
			freed += 1
		elif k.begins_with("cache_") and GameState.flags[k] and not WorldFinds.SITES.any(func(e: Array) -> bool: return "cache_" + str(e[0]) == k):
			caches += 1
	draw_string(font, Vector2(tx, y), "Caged phoenixes freed  %d of %d" % [freed, GameState.CAGES], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cream)
	y += 20.0
	draw_string(font, Vector2(tx, y), "Secrets found  %d of %d     Field finds  %d of %d" % [caches, GameState.CACHES, WorldFinds.total_found(), WorldFinds.SITES.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cream)
	y += 14.0
	draw_line(Vector2(tx, y), Vector2(tx + tw, y), Color(GOLD, 0.5), 1.0)
	y += 22.0
	draw_string(font, Vector2(tx, y), "CARRYING", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
	y += 19.0
	var have: Array[String] = []
	for id: String in ITEM_NAMES:
		if GameState.has_item(id):
			have.append(str(ITEM_NAMES[id]))
	var errand_things: Array[String] = []
	if GameState.flags.get("has_rod", false):
		errand_things.append("Tolle's fishing rod")
	if int(GameState.flags.get("fish", 0)) > 0:
		errand_things.append("Mirrormere fish x%d" % int(GameState.flags.get("fish", 0)))
	if GameState.flags.get("has_parcel", false):
		errand_things.append("Voss's parcel")
	if GameState.flags.get("chick_carried", false):
		errand_things.append("A tiny true phoenix")
	have.append_array(errand_things)
	if have.is_empty():
		draw_string(font, Vector2(tx, y), "Nothing yet but her hair.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, dim)
		y += 18.0
	for i in have.size():
		var wide: bool = i == have.size() - 1 and i % 2 == 0
		var col: int = i % 2
		draw_circle(Vector2(tx + 5.0 + col * tw * 0.5, y - 5.0), 3.0, Color(1.0, 0.55, 0.12))
		draw_string(font, Vector2(tx + 14.0 + col * tw * 0.5, y), have[i], HORIZONTAL_ALIGNMENT_LEFT, (tw if wide else tw * 0.5) - 16.0, 13, cream)
		if col == 1 or i == have.size() - 1:
			y += 18.0
	y -= 4.0
	draw_line(Vector2(tx, y), Vector2(tx + tw, y), Color(GOLD, 0.5), 1.0)
	y += 22.0
	draw_string(font, Vector2(tx, y), "GOAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
	y += 18.0
	var goal: String = GameState.objective if GameState.objective != "" else "Wander."
	draw_multiline_string(font, Vector2(tx, y), goal, HORIZONTAL_ALIGNMENT_LEFT, tw, 14, 3, cream)
	y += font.get_multiline_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, tw, 14, 3).y + 6.0
	draw_line(Vector2(tx, y), Vector2(tx + tw, y), Color(GOLD, 0.5), 1.0)
	y += 22.0
	draw_string(font, Vector2(tx, y), "ERRANDS", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
	y += 19.0
	var bottom: float = panel.position.y + panel.size.y - 10.0
	var any := false
	var done: Array[String] = []
	for id: String in GameState.QUESTS:
		var q: Dictionary = GameState.QUESTS[id]
		var state: int = GameState.quest(id)
		if state == 2:
			done.append(str(q["title"]))
		if state != 1:
			continue
		any = true
		var what: String = str(q["what"])
		var wh: float = font.get_multiline_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, tw - 14.0, 12, 3).y
		if y + wh + 18.0 > bottom - 20.0:
			draw_string(font, Vector2(tx, y), "...and more.", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, dim)
			y += 16.0
			break
		draw_rect(Rect2(tx, y - 10.0, 9.0, 9.0), cream, false, 1.5)
		draw_string(font, Vector2(tx + 16.0, y), str(q["title"]), HORIZONTAL_ALIGNMENT_LEFT, tw - 16.0, 14, cream)
		y += 16.0
		draw_multiline_string(font, Vector2(tx + 16.0, y), what, HORIZONTAL_ALIGNMENT_LEFT, tw - 14.0, 12, 3, dim)
		y += wh + 6.0
	for title: String in done:
		if y + 4.0 > bottom:
			break
		any = true
		draw_rect(Rect2(tx, y - 10.0, 9.0, 9.0), GOLD, false, 1.5)
		draw_polyline(PackedVector2Array([Vector2(tx + 1.0, y - 6.0), Vector2(tx + 4.0, y - 2.0), Vector2(tx + 11.0, y - 13.0)]), GOLD, 2.0, true)
		draw_string(font, Vector2(tx + 16.0, y), title, HORIZONTAL_ALIGNMENT_LEFT, tw - 16.0, 13, Color(GOLD, 0.85))
		y += 17.0
	if not any:
		draw_string(font, Vector2(tx, y), "None yet. People will ask.", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, dim)

	# ---- controls
	var cs: int = 13
	var CONTROLS: String = GameState.keys_text(CONTROLS_RAW)
	var cw: float = font.get_string_size(CONTROLS, HORIZONTAL_ALIGNMENT_LEFT, -1, cs).x
	if cw > w - 40.0:
		cs = 11
	draw_multiline_string(font, Vector2(20.0, h - 34.0), CONTROLS, HORIZONTAL_ALIGNMENT_CENTER, w - 40.0, cs, 2, Color(1.0, 0.93, 0.7, 0.9))


func _heart(center: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 30:
		var t: float = TAU * i / 30.0
		pts.append(center + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * s / 17.0)
	draw_colored_polygon(pts, col)


# ---------------------------------------------------------------- Sunreach Field, drawn from FieldLand

## Field metres -> this sheet (the field is drawn at a third of its size; see main.MAP_FRAME).
func _f(p: Vector2) -> Vector2:
	return _m(p / 3.0)


## What the ground is: the open mere along the south, the fen, the burnt slopes, the Eaves, the farm's strips,
## the Windscar's cliff.
func _field_ground() -> void:
	# the land: square-shouldered, a kilometre a side
	var land := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 72:
		var a: float = TAU * i / 72.0
		var k: float = 1.0 + 0.02 * (sin(a * 5.0 + 2.1) * 0.5 + sin(a * 9.0 + 0.7) * 0.3 + sin(a * 13.0) * 0.2)
		var q := Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.55), signf(sin(a)) * pow(absf(sin(a)), 0.55)) * 176.0 * k
		land.append(_m(q))
		inner.append(_m(q * 0.972))
	draw_colored_polygon(land, LAND)
	# Mirrormere's open water along the south, running off the edge of the land
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	for i in 44:
		var x: float = (-486.0 + i * 20.0) / 3.0
		var edge: float = 171.0 * pow(maxf(0.0, 1.0 - pow(absf(x) / 173.0, 3.6)), 1.0 / 3.6)
		var sz: float = FieldLand.shore_z(x * 3.0) / 3.0
		if sz < edge - 1.5:
			top.append(_m(Vector2(x, sz)))
			bottom.append(_m(Vector2(x, edge)))
	if top.size() > 2:
		var sea := top.duplicate()
		for i in bottom.size():
			sea.append(bottom[bottom.size() - 1 - i])
		draw_colored_polygon(sea, WATER)
		draw_polyline(top, INK, 2.0, true)
	_outline(land, INK, 2.0)
	_outline(inner, Color(INK, 0.22), 1.0)
	# the fen: reeds
	for i in 26:
		var p: Vector2 = _f(Vector2(-190.0 + fposmod(i * 97.0, 420.0), 330.0 + fposmod(i * 53.0, 96.0)))
		for k in 3:
			draw_line(p + Vector2(k * 2.5 - 2.5, 0), p + Vector2(k * 2.5 - 2.5 + (k - 1), -5.0), Color(0.30, 0.42, 0.22, 0.8), 1.0, true)
	# the Cinder Slopes: burnt ground under the mountains
	draw_colored_polygon(_blob(Vector2(4, -100), 62, 34, 6.0, 0.10, 30), Color(0.36, 0.28, 0.26, 0.42))
	# the Eaves of Nestwood
	for i in 46:
		var q: Vector2 = Vector2(82.0 + fposmod(i * 29.0, 86.0), 52.0 + fposmod(i * 43.0, 112.0))
		if FieldLand.wood_at(q.x * 3.0, q.y * 3.0) > 0.6:
			_tree(q, 3.4 + (i % 3) * 0.6, Color(0.24, 0.44, 0.22) if i % 5 else Color(0.80, 0.42, 0.14))
	# the farm's strips
	for i in 7:
		var fp: Vector2 = _f(FieldLand.FARM + Vector2(-70.0 + (i % 4) * 44.0, 20.0 + (i / 4) * 44.0 - (i % 2) * 66.0))
		draw_rect(Rect2(fp, Vector2(11, 8)), Color(0.86, 0.72, 0.30, 0.55) if i % 2 else Color(0.50, 0.36, 0.22, 0.45))
		draw_rect(Rect2(fp, Vector2(11, 8)), Color(INK, 0.4), false, 1.0)
	# the Windscar: a line of cliff with its teeth pointing downhill
	var a: Vector2 = Vector2(240, -356)
	var b: Vector2 = Vector2(440, -156)
	draw_line(_f(a), _f(b), INK, 2.0, true)
	for i in 14:
		var t: Vector2 = _f(a.lerp(b, (i + 0.5) / 14.0))
		draw_line(t, t + Vector2(-3.0, 3.0), Color(INK, 0.7), 1.0, true)
	# hills worth climbing
	for h: Array in FieldLand.HILLS:
		if float(h[2]) < 12.0:
			continue
		var hp: Vector2 = _f(h[0])
		draw_arc(hp + Vector2(0, 4), 7.0, PI * 1.15, PI * 1.85, 8, Color(INK, 0.55), 1.2, true)


func _field_roads() -> void:
	FieldLand.ensure()
	for r in FieldLand.ROAD_DEFS.size():
		var pts := PackedVector2Array()
		for q: Vector2 in FieldLand.roads[r]:
			if absf(q.x) < 500.0 and q.y > FieldLand.PASS_Z - 6.0:
				pts.append(_f(q))
		var strength: float = FieldLand.ROAD_DEFS[r][2]
		if pts.size() > 1:
			draw_polyline(pts, Color(0.50, 0.32, 0.18, 0.95 if strength >= 1.0 else 0.6 * strength + 0.2), 2.6 if strength >= 1.0 else 1.5, true)
	# the two bridges
	for bq: Vector2 in [FieldLand.BRIDGE, FieldLand.FOOTBRIDGE]:
		draw_rect(Rect2(_f(bq) - Vector2(3.5, 2.5), Vector2(7, 5)), PAPER)
		draw_rect(Rect2(_f(bq) - Vector2(3.5, 2.5), Vector2(7, 5)), INK, false, 1.2)


## Regions she has not walked into are still cloud on the sheet; the rest show their name and what has been
## found in them. Every discovery made is a small gold mark where it was.
func _field_fog() -> void:
	var font: Font = ThemeDB.fallback_font
	var open: Array[bool] = []
	var all_open := true
	for r: Array in FieldLand.REGIONS:
		var seen: bool = GameState.flag("region_" + str(r[0]))
		open.append(seen)
		all_open = all_open and seen
	if not all_open:
		var step: float = 30.0
		var x: float = -510.0
		while x <= 510.0:
			var z: float = -500.0
			while z <= 510.0:
				if not open[FieldLand.region(x, z)] and Vector2(x, z).length() < 560.0 and x < FieldLand.TOWN_X - 4.0:
					draw_circle(_f(Vector2(x, z)), step / 3.0 * _scale * 0.78, Color(0.80, 0.71, 0.53, 1.0))
				z += step
			x += step
	var tally: Dictionary = WorldFinds.tally()
	for i in FieldLand.REGIONS.size():
		var r2: Array = FieldLand.REGIONS[i]
		var at: Vector2 = _f((r2[2] as Vector2) + ([Vector2(0, 96), Vector2(-30, -40), Vector2(-60, 96), Vector2(-30, -70), Vector2(0, 76), Vector2(60, 118), Vector2(20, -60), Vector2(150, 62)][i] as Vector2))
		if not open[i]:
			draw_string(font, at + Vector2(-4, 5), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(INK, 0.4))
			continue
		var t: Array = tally.get(r2[0], [0, 0])
		var text: String = "%s  %d/%d" % [r2[1], t[0], t[1]]
		var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string_outline(font, at + Vector2(-tw * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(PAPER, 0.9))
		draw_string(font, at + Vector2(-tw * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.52, 0.24, 0.08) if int(t[0]) < int(t[1]) else Color(0.20, 0.42, 0.16))
	for s: Array in WorldFinds.SITES:
		if WorldFinds.is_found(s[0]):
			var c: Vector2 = _f(s[3])
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(3, 0), c + Vector2(0, 4), c + Vector2(-3, 0)]), GOLD)
			draw_polyline(PackedVector2Array([c + Vector2(0, -4), c + Vector2(3, 0), c + Vector2(0, 4), c + Vector2(-3, 0), c + Vector2(0, -4)]), INK, 1.0, true)
