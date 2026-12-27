class_name ShopMenu
extends GameMenu
## The one shop screen of the game, on the same parchment as the pause menu: the wares in a list with a picture
## of each, the chosen one large beside it with its price and what it does, and the shopkeeper's words along the
## bottom. Worked by keyboard, mouse or controller. The world stands still while it is open, and starts again
## only once the button that closed it has been let go.
##
##   ShopMenu.open_shop(self, {"title": "ORRA'S SMITHY", "keeper": "Smith Orra", "greet": "...", "wares": [ ... ]})
##
## A ware is a Dictionary:
##   id, name       what it is called
##   price          sunstones
##   what           what it does (String)
##   pic            Callable(Node3D): builds the thing itself, any size (ShopPics has the common ones)
##   sold           Callable -> bool: there was one, and it has gone               (left out: never runs out)
##   gone           what is said if she asks for it then
##   no             Callable -> String: why she may not have it just now, or ""    (left out: always may)
##   poor           what is said when she cannot pay
##   buy            Callable -> String: hands it over and says so. The menu has already taken the sunstones.
##   closes         true: the shop shuts after the sale and the words are shown as a message in the world (for the
##                  things she holds up, and anything that gives a shard)
##   then           Callable, for one that closes: done after those words are up (GameState.add_shard has its own)

signal closed

static var current: ShopMenu

const ROW_H := 68.0
const NO_BUY := 0.3          # seconds after opening in which nothing can be bought by the press that opened it

var shop: Dictionary = {}
var wares: Array = []
var said := ""               # what the shopkeeper is saying now
var leaving := false
var _open_t := 0.0
var _shake := 0.0
var _glow := 0.0
var _thumbs: Array[SubViewport] = []
var _big: SubViewport
var _turn: Node3D
var _shown := -1
var _after: Array[String] = []
var _then := Callable()


## Opens a shop over the game. Returns null if one is open already.
static func open_shop(from: Node, p_shop: Dictionary) -> ShopMenu:
	if current != null and is_instance_valid(current):
		return null
	var tree: SceneTree = from.get_tree()
	var host: Node = null
	for n in tree.get_nodes_in_group("main"):
		if n.has_method("goto") and "hud" in n:
			host = n
			break
	var layer := CanvasLayer.new()
	layer.layer = 3
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var m := ShopMenu.new()
	m.shop = p_shop
	m.wares = Flask.offer(p_shop["wares"])
	current = m
	layer.add_child(m)
	(host if host != null else tree.root).add_child(layer)
	return m


static func is_open() -> bool:
	return current != null and is_instance_valid(current)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	mode = Mode.PAUSE
	page = "shop"
	for w: Dictionary in wares:
		_items.append({"id": str(w["id"]), "label": str(w["name"]), "kind": "ware"})
	_items.append(_btn("leave", "Leave"))
	# the first thing that can still be had is the one under her hand
	for i in wares.size():
		if state_of(i) != "sold":
			sel = i
			break
	said = _flat_text(shop.get("greet", ""))
	_stick = _stick_now()
	_stick_t = 0.6
	_pictures()
	GameState.set_prompt("")
	get_tree().paused = true
	visible = true
	_blip("pop", -14.0)


func _exit_tree() -> void:
	if current == self:
		current = null
		get_tree().paused = false
	_do_then()          # (paid for is paid for, even if the whole scene goes away in that half second)


# ---------------------------------------------------------------- what is for sale

## "ok", "sold", "no" (she may not have it just now) or "poor".
func state_of(i: int) -> String:
	var w: Dictionary = wares[i]
	if w.has("sold") and bool((w["sold"] as Callable).call()):
		return "sold"
	if w.has("no") and str((w["no"] as Callable).call()) != "":
		return "no"
	if GameState.sunstones < int(w["price"]):
		return "poor"
	return "ok"


func find(id: String) -> int:
	return item_ids().find(id)


## Buys the chosen ware, or says why not. Returns true if it changed hands.
func buy() -> bool:
	if sel >= wares.size() or leaving:
		return false
	var w: Dictionary = wares[sel]
	var price: int = int(w["price"])
	var st: String = state_of(sel)
	if st != "ok":
		match st:
			"sold":
				said = _flat_text(w.get("gone", "That one is sold."))
			"no":
				said = _flat_text((w["no"] as Callable).call())
			"poor":
				var short: int = price - GameState.sunstones
				said = _flat_text(w.get("poor", "")) if w.has("poor") else "That is %d sunstone%s more than you have." % [short, "" if short == 1 else "s"]
		_shake = 0.35
		_blip("block", -16.0)
		return false
	GameState.spend_sunstones(price)
	var text: String = str((w["buy"] as Callable).call())
	_blip("pickup", -7.0)
	_glow = 1.0
	if bool(w.get("closes", false)):
		for chunk: String in text.split("\n---\n"):
			if chunk != "":
				_after.append(chunk)
		_then = w.get("then", Callable())
		leave()
	else:
		said = _flat_text(text)
	return true


static func _flat_text(t: Variant) -> String:
	var s: String = str((t as Callable).call()) if t is Callable else str(t)
	return s.replace("\n---\n", "  ").replace("\n\n", "  ").replace("\n", " ")


## Puts the wares away. The game goes on once the buttons have been let go.
func leave() -> void:
	if leaving:
		return
	leaving = true
	queue_redraw()
	_later(_finish)


func _finish() -> void:
	current = null
	get_tree().paused = false
	var ember := get_tree().get_first_node_in_group("player") as EmberPlayer
	if ember != null:
		ember._ignore_input = maxf(ember._ignore_input, 0.2)
	for t: String in _after:
		GameState.show_message(t)
	_do_then()
	closed.emit()
	get_parent().queue_free()


func _do_then() -> void:
	var cb: Callable = _then
	_then = Callable()
	if cb.is_valid():
		cb.call()


# ---------------------------------------------------------------- pictures

func _pictures() -> void:
	for w: Dictionary in wares:
		_thumbs.append(_stage(Vector2i(144, 144), w.get("pic", Callable())))
	_big = _stage(Vector2i(640, 440), Callable())
	_big.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_show_big()


## A little lit stage of its own with one thing on it.
func _stage(px: Vector2i, pic: Callable) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = px
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.78, 0.74)
	env.ambient_light_energy = 0.62
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.80)
	sun.light_energy = 1.2
	sun.rotation_degrees = Vector3(-42, 34, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.name = "Cam"
	cam.fov = 26.0
	cam.near = 0.02
	vp.add_child(cam)
	if pic.is_valid():
		var holder := Node3D.new()
		vp.add_child(holder)
		pic.call(holder)
		_frame(holder, cam, 0.5)
	return vp


func _show_big() -> void:
	if _big == null or _shown == sel:
		return
	_shown = sel
	if _turn != null:
		_turn.queue_free()
		_turn = null
	if sel >= wares.size() or not (wares[sel] as Dictionary).has("pic"):
		return
	_turn = Node3D.new()
	_big.add_child(_turn)
	var inner := Node3D.new()
	_turn.add_child(inner)
	(wares[sel]["pic"] as Callable).call(inner)
	var b: AABB = _bounds(inner, Transform3D.IDENTITY)
	inner.position = -b.get_center()
	_frame(_turn, _big.get_node("Cam") as Camera3D, 0.5)
	_turn.rotation.y = 0.35


## Stands the camera back until the whole thing is in the picture.
func _frame(holder: Node3D, cam: Camera3D, yaw: float) -> void:
	var b: AABB = _bounds(holder, Transform3D.IDENTITY)
	var r: float = maxf(0.05, b.size.length() * 0.5)
	var away := Vector3(sin(yaw) * 0.94, 0.34, cos(yaw) * 0.94).normalized()
	var c: Vector3 = b.get_center()
	cam.far = r * 40.0
	cam.look_at_from_position(c + away * r * 4.1, c, Vector3.UP)


static func _bounds(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var any := false
	for c in n.get_children():
		if not c is Node3D or not (c as Node3D).visible:
			continue
		var t: Transform3D = xf * (c as Node3D).transform
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var a: AABB = t * (c as MeshInstance3D).mesh.get_aabb()
			out = out.merge(a) if any else a
			any = true
		var sub: AABB = _bounds(c, t)
		if sub.size != Vector3.ZERO:
			out = out.merge(sub) if any else sub
			any = true
	return out


# ---------------------------------------------------------------- input

func _process(delta: float) -> void:
	_open_t += delta
	_shake = maxf(0.0, _shake - delta)
	_glow = maxf(0.0, _glow - delta * 1.6)
	if leaving:
		_wait_for_hands(delta)
		return
	_t += delta
	if _turn != null:
		_turn.rotation.y = 0.35 + sin(_t * 0.7) * 0.75
	var s: Vector2i = _stick_now()
	if s != _stick:
		_stick = s
		_stick_t = 0.38
		_nudge(s)
	elif s != Vector2i.ZERO:
		_stick_t -= delta
		if _stick_t <= 0.0:
			_stick_t = 0.13
			_nudge(s)
	_show_big()
	queue_redraw()


## Nothing that closed the shop may also be a jump, a swing or a spark.
func _wait_for_hands(delta: float) -> void:
	_pending_t += delta
	var held := false
	for a: String in ["jump", "attack", "interact", "flare", "block", "ash", "pause", "map"]:
		held = held or Input.is_action_pressed(a)
	if (not held and Engine.get_physics_frames() > _pending_frame + 1) or _pending_t > 1.0:
		var cb: Callable = _pending
		_pending = Callable()
		if cb.is_valid():
			cb.call()


func _nudge(d: Vector2i) -> void:
	if d.y != 0:
		_move(d.y)


func _adjust(_d: int) -> void:
	pass


func _back() -> void:
	_blip()
	leave()


func _activate() -> void:
	if _open_t < NO_BUY:
		return
	if selected_id() == "leave":
		_blip("pickup", -16.0)
		leave()
	else:
		buy()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	# everything stops here, also while the last press is being let go
	get_viewport().set_input_as_handled()
	if leaving:
		return
	if event is InputEventMouseMotion:
		for i in _rects.size():
			if _rects[i].has_point((event as InputEventMouseMotion).position) and i != sel:
				sel = i
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed:
			return
		match mb.button_index:
			MOUSE_BUTTON_LEFT:
				if _buy_rect().has_point(mb.position):
					_activate()
					return
				for i in _rects.size():
					if _rects[i].has_point(mb.position):
						sel = i
						_activate()
						return
			MOUSE_BUTTON_RIGHT:
				_back()
			MOUSE_BUTTON_WHEEL_UP:
				_move(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_move(1)
	elif event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.alt_pressed:
			return
		match k.physical_keycode:
			KEY_UP, KEY_W, KEY_LEFT, KEY_A:
				_move(-1)
			KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D:
				_move(1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				if not k.echo:
					_activate()
			KEY_ESCAPE, KEY_BACKSPACE, KEY_TAB:
				if not k.echo:
					_back()
	elif event is InputEventJoypadButton:
		var jb := event as InputEventJoypadButton
		if not jb.pressed:
			return
		match jb.button_index:
			JOY_BUTTON_DPAD_UP:
				_move(-1)
			JOY_BUTTON_DPAD_DOWN:
				_move(1)
			JOY_BUTTON_A:
				_activate()
			JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_BACK:
				_back()


# ---------------------------------------------------------------- drawing

func _sheet() -> Rect2:
	var sz := Vector2(minf(size.x - 60.0, 1060.0), minf(size.y - 56.0, 652.0))
	return Rect2((size - sz) * 0.5 + Vector2(0, -8), sz)


func _layout() -> void:
	_rects.clear()
	var sh: Rect2 = _sheet()
	var y0: float = sh.position.y + 104.0
	var room: float = sh.size.y - 104.0 - 158.0
	var h: float = minf(ROW_H, room / maxf(1.0, wares.size() + 0.75))
	for i in wares.size():
		_rects.append(Rect2(sh.position.x + 34.0, y0 + i * h, sh.size.x * 0.52 - 34.0, h - 6.0))
	_rects.append(Rect2(sh.position.x + 34.0, y0 + wares.size() * h + 4.0, sh.size.x * 0.52 - 34.0, h * 0.70))


func _side() -> Rect2:
	var sh: Rect2 = _sheet()
	return Rect2(sh.position.x + sh.size.x * 0.52 + 22.0, sh.position.y + 104.0, sh.size.x * 0.48 - 56.0, sh.size.y - 104.0 - 158.0)


func _buy_rect() -> Rect2:
	var s: Rect2 = _side()
	return Rect2(s.position.x, s.end.y - 46.0, s.size.x, 44.0)


func _stone(c: Vector2, s: float) -> void:
	var p := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.62, -s * 0.15), c + Vector2(s * 0.62, s * 0.15), c + Vector2(0, s), c + Vector2(-s * 0.62, s * 0.15), c + Vector2(-s * 0.62, -s * 0.15)])
	draw_colored_polygon(p, Color(0.45, 0.2, 0.0))
	var q := PackedVector2Array()
	for v in p:
		q.append(c + (v - c) * 0.8)
	draw_colored_polygon(q, Color(1.0, 0.72, 0.12))
	draw_colored_polygon(PackedVector2Array([q[0], q[1], c, q[5]]), Color(1.0, 0.92, 0.5))


## `quarters` of it, clockwise from the top.
func _heart_at(c: Vector2, s: float, col: Color, quarters: int = 4) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var t: float = TAU * i / 32.0
		pts.append(c + Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))) * s / 17.0)
	if quarters >= 4:
		draw_colored_polygon(pts, col)
		return
	var cut := PackedVector2Array([c])
	for k in quarters * 2 + 1:
		var a: float = -PI * 0.5 + k * PI * 0.25
		cut.append(c + Vector2(cos(a), sin(a)) * s * 3.0)
	for piece: PackedVector2Array in Geometry2D.intersect_polygons(pts, cut):
		draw_colored_polygon(piece, col)


func _band(r: Rect2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(6, 0), r.position + Vector2(r.size.x - 6, 0), r.position + Vector2(r.size.x, r.size.y * 0.5), r.end - Vector2(6, 0), r.position + Vector2(6, r.size.y), r.position + Vector2(0, r.size.y * 0.5)]), col)


## The red stamp across something that has gone.
func _stamp(c: Vector2, fs: int) -> void:
	var font: Font = ThemeDB.fallback_font
	var tw: float = font.get_string_size("SOLD", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_set_transform(c, -0.10)
	draw_rect(Rect2(-tw * 0.5 - 8.0, -fs * 0.62, tw + 16.0, fs * 1.24), Color(0.96, 0.90, 0.74, 0.85))
	draw_rect(Rect2(-tw * 0.5 - 8.0, -fs * 0.62, tw + 16.0, fs * 1.24), Color(0.72, 0.12, 0.08), false, 2.0)
	draw_string(font, Vector2(-tw * 0.5, fs * 0.36), "SOLD", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.72, 0.12, 0.08))
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if leaving:
		return
	var font: Font = ThemeDB.fallback_font
	_layout()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.02, 0.03, 0.62))
	var sh: Rect2 = _sheet()
	_parchment(sh)
	_heading(sh, str(shop.get("title", "SHOP")))
	# her purse and her hearts, in the corners
	var purse := Vector2(sh.end.x - 118.0, sh.position.y + 52.0)
	_stone(purse, 17.0 + _glow * 5.0)
	draw_string(font, purse + Vector2(20, 10), str(GameState.sunstones), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, INK)
	draw_string(font, purse + Vector2(-26, 32), "in your purse", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(INK, 0.75))
	for i in GameState.max_hearts:
		var hc: Vector2 = sh.position + Vector2(48.0 + (i % 10) * 21.0, 46.0 + (i / 10) * 20.0)
		_heart_at(hc, 9.0, Color(INK, 0.30))
		if i < GameState.hearts:
			_heart_at(hc, 9.0, Color(0.86, 0.14, 0.10), 4 - GameState.chips if i == GameState.hearts - 1 else 4)
	for i in wares.size():
		_ware_row(i)
	_leave_row()
	_draw_side()
	# what the shopkeeper says
	var talk := Rect2(sh.position.x + 34.0, sh.end.y - 146.0, sh.size.x - 68.0, 100.0)
	draw_rect(talk, Color(0.24, 0.12, 0.07, 0.94))
	draw_rect(talk.grow(-4.0), Color(GOLD, 0.55), false, 1.0)
	draw_multiline_string(font, talk.position + Vector2(20, 30), GameState.keys_text(said), HORIZONTAL_ALIGNMENT_LEFT, talk.size.x - 40.0, 18, 4, Color(1.0, 0.95, 0.85))
	var hint: String
	if GameState.pad_active:
		hint = "%s: buy     %s: leave" % [_pad("A"), _pad("B")]
	else:
		hint = "Up / Down: choose     Enter or click: buy     Esc: leave"
	_centered(font, Vector2(sh.position.x + sh.size.x * 0.5, sh.end.y - 22.0), hint, 14, Color(INK, 0.8))


func _ware_row(i: int) -> void:
	var font: Font = ThemeDB.fallback_font
	var w: Dictionary = wares[i]
	var r: Rect2 = _rects[i]
	var on: bool = i == sel
	var st: String = state_of(i)
	if on:
		_band(r, Color(0.24, 0.12, 0.07))
		draw_line(r.position + Vector2(10, r.size.y - 3), r.position + Vector2(r.size.x - 10, r.size.y - 3), Color(GOLD, 0.9), 1.5)
	else:
		draw_line(r.position + Vector2(8, r.size.y + 2), r.position + Vector2(r.size.x - 8, r.size.y + 2), Color(INK, 0.18), 1.0)
	var side: float = r.size.y - 8.0
	var frame := Rect2(r.position + Vector2(12, 4), Vector2(side, side))
	draw_rect(frame, Color(0.97, 0.91, 0.76) if on else Color(0.93, 0.85, 0.67))
	draw_texture_rect(_thumbs[i].get_texture(), frame, false, Color.WHITE if st != "sold" else Color(0.55, 0.5, 0.45, 0.45))
	draw_rect(frame, Color(INK, 0.55), false, 1.5)
	var col: Color = CREAM if on else INK
	if st == "sold":
		col = Color(col, 0.55)
	var tx: float = frame.end.x + 16.0
	var mid: float = r.position.y + r.size.y * 0.5
	draw_string(font, Vector2(tx, mid + (8.0 if st in ["ok", "sold"] else 0.0)), str(w["name"]), HORIZONTAL_ALIGNMENT_LEFT, r.end.x - 118.0 - tx, 21, col)
	if st == "poor":
		draw_string(font, Vector2(tx, mid + 19.0), "not enough sunstones", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.62, 0.42) if on else Color(0.68, 0.16, 0.08))
	elif st == "no":
		draw_string(font, Vector2(tx, mid + 19.0), "not needed now", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(col, 0.75))
	if st == "sold":
		_stamp(Vector2(r.end.x - 56.0, mid), 19)
		return
	_stone(Vector2(r.end.x - 86.0, mid), 14.0)
	draw_string(font, Vector2(r.end.x - 68.0, mid + 9.0), str(w["price"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, (Color(1.0, 0.55, 0.35) if on else Color(0.68, 0.16, 0.08)) if st == "poor" else col)


func _leave_row() -> void:
	var r: Rect2 = _rects[wares.size()]
	var on: bool = sel == wares.size()
	if on:
		_band(r, Color(0.24, 0.12, 0.07))
		_flame(r.position + Vector2(26, r.size.y * 0.5 + 1.0 + sin(_t * 7.0) * 0.8), 10.0, Color(0.75, 0.2, 0.05), GOLD)
	_centered(ThemeDB.fallback_font, Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5 + 7.0), "Leave", 20, CREAM if on else INK)


## The chosen thing, large.
func _draw_side() -> void:
	var font: Font = ThemeDB.fallback_font
	var s: Rect2 = _side()
	if sel >= wares.size():
		_centered(font, s.position + Vector2(s.size.x * 0.5, s.size.y * 0.45), "That's all, thank you.", 20, Color(INK, 0.8))
		return
	var w: Dictionary = wares[sel]
	var st: String = state_of(sel)
	var pic := Rect2(s.position, Vector2(s.size.x, clampf(s.size.y - 176.0, 90.0, 260.0)))
	draw_rect(pic, Color(0.95, 0.88, 0.71))
	for k in 5:
		draw_circle(pic.get_center(), pic.size.y * (0.50 - k * 0.07), Color(1.0, 0.94, 0.74, 0.22))
	var tex: Texture2D = _big.get_texture()
	var k2: float = minf(pic.size.x / tex.get_width(), pic.size.y / tex.get_height())
	var ts := Vector2(tex.get_width(), tex.get_height()) * k2
	draw_texture_rect(tex, Rect2(pic.get_center() - ts * 0.5, ts), false, Color.WHITE if st != "sold" else Color(0.6, 0.55, 0.5, 0.5))
	draw_rect(pic, Color(INK, 0.6), false, 2.0)
	if st == "sold":
		_stamp(pic.get_center(), 40)
	var y: float = pic.end.y + 30.0
	draw_string(font, Vector2(s.position.x, y), str(w["name"]), HORIZONTAL_ALIGNMENT_LEFT, s.size.x, 24, INK)
	draw_multiline_string(font, Vector2(s.position.x, y + 27.0), GameState.keys_text(str(w["what"])), HORIZONTAL_ALIGNMENT_LEFT, s.size.x, 17, 3, Color(INK, 0.9))
	# the button
	var b: Rect2 = _buy_rect()
	if _shake > 0.0:
		b.position.x += sin(_shake * 60.0) * 14.0 * _shake
	var label: String = {"ok": "Buy for %d" % int(w["price"]), "sold": "Sold", "no": "Not needed now", "poor": "%d more needed" % (int(w["price"]) - GameState.sunstones)}[st]
	_band(b, Color(0.80, 0.34, 0.08) if st == "ok" else Color(INK, 0.30))
	var lw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	_centered(font, b.get_center() + Vector2(-8.0 if st != "sold" else 0.0, 8.0), label, 21, Color(1.0, 0.96, 0.84) if st == "ok" else Color(1.0, 0.95, 0.85, 0.85))
	if st in ["ok", "poor"]:
		_stone(b.get_center() + Vector2(lw * 0.5 + 10.0, 0), 13.0)
