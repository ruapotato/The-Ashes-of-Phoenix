class_name KeeperBody
extends BossBody
## How a Warden of any sort stands and moves, for a body that is made elsewhere: it walks on two planted feet, rears up with
## both fists over its head, brings them down, and hangs there getting its breath with its breast open. A keeper of its own
## makes the parts (in _init) and says how its breast opens (part_doors) and what its fire is doing (kindle).

var hips: Node3D
var chest: Node3D
var head: Node3D
var jaw: Node3D
var arms: Array = []                   # [upper, lower], the +X one first
var shoulder := Vector3(0.98, 0.94, 0.0)
var upper := 1.02
var fore := 1.18
var stands := 1.30                     # how high its hips are carried
var reach_up := 4.3
var most := 8                          # the wounds it begins with
var wake_time := 1.15
var awake := 0.0                       # 0 a thing standing in a room, 1 up
var opened := 0.0
var fire := 0.0
var tremble := 0.0                     # shakes it (a blow landed, a phase begun), and dies away
var down := -1.0                       # seconds since its last wound
var push := Vector3.BACK
var _hand: Array[Vector3] = [Vector3(1.3, 1.0, 0.4), Vector3(-1.3, 1.0, 0.4)]
var _wounds := -1
var _dip := 0.0
var _said := false
var _roar := -1.0


func _parts() -> void:
	hips = FoeKit.pivot(self, Vector3(0, stands, 0))
	chest = FoeKit.pivot(hips, Vector3(0, 0.22, 0))


func add_arm() -> Array:
	var a: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	var b: Node3D = FoeKit.pivot(self, Vector3.ZERO)
	a.top_level = true
	b.top_level = true
	arms.append([a, b])
	return [a, b]


# ---------------------------------------------------------------- to override

## How far its breast is open, 0 to 1.
func part_doors(_k: float) -> void:
	pass


## What the fire in it, or whatever it has instead, is doing this frame.
func kindle(_delta: float, _state: String, _hurt: float) -> void:
	pass


## Whether it ought to be open now (each keeps its own rule).
func breast_open(state: String, left: float) -> float:
	return 1.0 - smoothstep(0.42, 0.0, left) if state == "recover" else 0.0


func on_wake() -> void:
	pass


func on_step() -> void:
	pass


## `past(t)` is true in the one frame when `s`, the seconds since its last wound, goes by t. Return false when it is over.
func fall_apart(_delta: float, _s: float, _past: Callable) -> bool:
	return false


# ---------------------------------------------------------------- the same for all of them

func roar() -> void:
	_roar = 0.0
	tremble = 1.0


func perish(from: Vector3) -> void:
	down = 0.0
	dying = true
	push = from
	host = null
	add_to_group("falling")


func look(delta: float) -> void:
	if down >= 0.0:
		var was: float = down
		down += delta
		var now: float = down
		tremble = maxf(0.0, tremble - delta * 1.6)
		_dip = maxf(0.0, _dip - delta * 1.6)
		if not fall_apart(delta, now, func(at_: float) -> bool: return was < at_ and now >= at_):
			queue_free()
		return
	var w := host as Warden
	if w == null or not is_instance_valid(w):
		return
	var state: String = w._state
	var left: float = w._timer
	if GameState.message_text == "" or awake > 0.02:
		awake = minf(1.0, awake + delta / wake_time)
	if awake > 0.04 and not _said:
		_said = true
		on_wake()
	if _wounds < 0:
		_wounds = w.hp
	if w.hp < _wounds:
		flash = 1.0
		tremble = maxf(tremble, 0.5)
		_dip = 0.35
		if w.hp * 2 <= most and _wounds * 2 > most:
			roar()
		_wounds = w.hp
		var by := get_tree().get_first_node_in_group("player") as Node3D
		shed(w.hp, (global_position - by.global_position) if by != null else -global_basis.z)
	var hurt: float = 1.0 - float(w.hp) / most
	tremble = maxf(0.0, tremble - delta * 1.6)
	_dip = maxf(0.0, _dip - delta * 1.7)
	if step(delta) > 0.0 and awake > 0.5:
		_dip = maxf(_dip, 0.16)
		on_step()
	var up: float = smoothstep(0.0, 1.0, awake)
	var breath: float = sin(t * (1.6 + hurt * 1.6))
	var pace: float = minf(1.0, absf(drift.z) * 0.6)
	var sway: float = sin(t * 2.6) * pace
	var low: float = stands + 0.02 * breath
	var lean := Vector3(0.06 + 0.05 * pace, 0.10 * sway, 0.05 * sway)
	var tip := Vector3(0.05, -0.16 * sway, -0.04 * sway)
	var nod := Vector3(-0.02, 0, 0)
	var bite := 0.06 + 0.03 * breath
	var rate := 9.0
	var s0 := shoulder.x + 0.44
	var ha := Vector3(s0, 0.98 + 0.06 * sway, 0.42 + 0.30 * sway)
	var hb := Vector3(-s0, 0.98 - 0.06 * sway, 0.42 - 0.30 * sway)
	match state:
		"windup":
			var k: float = clampf(1.0 - left / 0.9, 0.0, 1.0)
			var s: float = smoothstep(0.0, 0.55, k)
			low += 0.14 * s
			lean = Vector3(-0.22 * s, 0, 0)
			tip = Vector3(-0.24 * s, 0, sin(t * 60.0) * 0.010 * k)
			nod = Vector3(0.34 * s, 0, 0)
			bite = 0.42 * s
			ha = Vector3(s0, 0.98, 0.42).lerp(Vector3(0.44, reach_up, -0.25), s) + Vector3(0.9 * sin(s * PI), 0, 0.25 * sin(s * PI))
			hb = Vector3(-ha.x, ha.y, ha.z)
			rate = 15.0
		"slam":
			low = stands - 0.36
			lean = Vector3(0.40, 0, 0)
			tip = Vector3(0.48, 0, 0)
			nod = Vector3(-0.55, 0, 0)
			bite = 0.55
			ha = Vector3(0.48, 0.46, 1.70)
			hb = Vector3(-0.48, 0.46, 1.70)
			rate = 38.0
		"recover":
			var over: float = smoothstep(0.42, 0.0, left)
			var heave: float = sin(t * 6.2)
			low = lerpf(stands - 0.48 + 0.03 * heave, stands - 0.05, over)
			lean = Vector3(lerpf(0.16, 0.08, over), 0, 0)
			tip = Vector3(lerpf(0.10 + 0.05 * heave, 0.05, over), 0, 0)
			nod = Vector3(lerpf(0.26 + 0.07 * heave, 0.0, over), 0.10 * sin(t * 2.1), 0)
			bite = 0.36 + 0.12 * heave
			ha = Vector3(shoulder.x + 0.26, 0.42, 1.02).lerp(Vector3(s0, 1.0, 0.5), over)
			hb = Vector3(-ha.x, ha.y, ha.z)
			rate = 20.0 if left > 1.7 else 9.0
	if _roar >= 0.0:
		_roar += delta
		var r: float = smoothstep(0.0, 0.15, _roar) * smoothstep(1.4, 1.0, _roar)
		tip.x -= 0.30 * r
		nod.x = lerpf(nod.x, -0.5, r)
		bite = lerpf(bite, 0.75, r)
		tremble = maxf(tremble, 0.6 * r)
		if _roar > 1.4:
			_roar = -1.0
	if up < 1.0:
		lean *= up
		tip *= up
		ha = Vector3(shoulder.x + 0.10, 0.92, 0.18).lerp(ha, up)
		hb = Vector3(-shoulder.x - 0.10, 0.92, 0.18).lerp(hb, up)
		nod = Vector3(0.34, 0, 0).lerp(nod, up)
		bite *= up
	elif state != "recover":
		var her := get_tree().get_first_node_in_group("player") as Node3D
		if her != null:
			var to: Vector3 = chest.global_transform.affine_inverse() * (her.global_position + Vector3(0, 1.1, 0)) - head.position
			nod.y += clampf(atan2(to.x, to.z), -0.7, 0.7)
			if state == "chase":
				nod.x += 0.7 * clampf(-atan2(to.y, Vector2(to.x, to.z).length()), -0.25, 0.45)
	tip.z += sin(t * 55.0) * 0.022 * tremble
	stand(delta, rate, low - _dip * 0.35, lean, tip, nod, bite, breast_open(state, left) * up, ha, hb)
	kindle(delta, state, hurt)


func stand(delta: float, rate: float, low: float, lean: Vector3, tip: Vector3, nod: Vector3, bite: float, door: float, ha: Vector3, hb: Vector3) -> void:
	hips.position.y = lerpf(hips.position.y, low, 1.0 - exp(-rate * delta))
	FoeElite.bend(hips, lean, rate, delta)
	FoeElite.bend(chest, tip, rate, delta)
	FoeElite.bend(head, nod, rate * 0.9, delta)
	if jaw != null:
		FoeElite.bend(jaw, Vector3(bite * 0.7, 0, 0), 18.0, delta)
	opened = lerpf(opened, door, 1.0 - exp(-(16.0 if door > opened else 9.0) * delta))
	part_doors(opened)
	_hand[0] = ease_to(_hand[0], ha, rate, delta)
	_hand[1] = ease_to(_hand[1], hb, rate, delta)
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var from: Vector3 = chest.global_transform * Vector3(sx * shoulder.x, shoulder.y, shoulder.z)
		reach(arms[i][0], arms[i][1], from, global_transform * _hand[i], global_basis * Vector3(sx * 0.9, -0.15, -0.8 + 1.2 * smoothstep(2.2, 3.6, _hand[i].y)), upper, fore)
