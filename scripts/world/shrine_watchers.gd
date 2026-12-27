class_name ShrineWatchers
extends Node3D
## The Hall of the Four Watchers in the Mirrormere Shrine: four stone animals that have been waiting to be
## shown the way. Wake one and it steps down and follows, each at its own gait; she walks it to the place on
## the compass where the verse says it keeps its vigil. In the wrong place it will not stay, and shows why.
## The heron stalks, the frog goes in hops, the fish swims through the air, and the owl will not fly while
## it is being looked at. Whoever loses sight of her goes back to its stone.

const C := Vector3(0, 0, -24.0)
const SEATS: Array[Vector3] = [Vector3(0, 0, -19.75), Vector3(6.3, 0, -24.0), Vector3(0, 0, -30.4), Vector3(-6.3, 0, -24.0)]     # south, east, north, west: as in Shrine.VIGIL
const LOST := 8.0                    # farther than this from her, and it goes home
const NEAR := 1.8                    # how close it keeps
const NOTES := {"heron": 1.35, "frog": 0.80, "fish": 1.0, "owl": 0.62}

const WAKE := {
	"heron": "The stone heron wakes up and steps down. It walks slowly, and it will follow you.",
	"frog": "The stone frog wakes up and lands next to you with a thump. It will hop along behind you.",
	"fish": "The stone fish wakes up and floats in the air by your shoulder. It will follow you.",
	"owl": "The stone owl opens one eye. It will follow you, but only when you are not looking at it.",
}
const WRONG := {
	"heron": "This is not the right place for the heron. It wants to go where the sun rises.",
	"frog": "This is not the right place for the frog. It sings at the END of the day, when the sun goes down.",
	"fish": "This is not the right place for the fish. It wants to go where the river goes, to the sea.",
	"owl": "This is not the right place for the owl. It wants to watch the star that never moves.",
}
const HOME := {
	"heron": "The heron looks toward the sunrise and turns back to stone. That was the right place.",
	"frog": "The frog looks toward the sunset and turns back to stone. That was the right place.",
	"fish": "The fish looks down the river, toward the sea, and turns back to stone. That was the right place.",
	"owl": "The owl looks toward the star that never moves and turns back to stone. That was the right place.",
}

var sh: Shrine
var who := ""                        # the one that is following her
var _told := -1                      # the seat it has already shaken its head at
var _t := 0.0
var _hop := 0.0
var _rings: Array[MeshInstance3D] = []
var _glow: ShaderMaterial


func _init(shrine: Shrine) -> void:
	sh = shrine


func build() -> void:
	var inlay := Mats.toon(Color(1.0, 0.72, 0.2), {"spec": 0.8, "emission": Color(0.25, 0.12, 0.0), "outline": 0.0})
	_glow = Mats.toon(Color(0.5, 0.9, 1.0), {"emission": Color(0.8, 1.8, 2.4), "outline": 0.0})
	for i in 4:
		var n := Node3D.new()
		n.position = SEATS[i]
		n.rotation.y = i * PI / 2.0          # +Z looks out of the hall
		add_child(n)
		sh._part(n, MeshKit.column([[-0.1, 1.24, 1.24], [0.05, 1.22, 1.22], [0.09, 1.12, 1.12], [0.09, 0.01, 0.01]], 28), sh._trim, Vector3.ZERO)
		_rings.append(sh._part(n, MeshKit.ring(1.0, 1.0, Vector2(0.05, 0.02), 40), inlay, Vector3(0, 0.10, 0)))
		match i:
			0:            # water
				for k in 3:
					var pts := PackedVector3Array()
					for s in 9:
						pts.append(Vector3(-0.64 + s * 0.16, 0.10, -0.36 + k * 0.36 + 0.09 * sin(s * PI * 0.5)))
					sh._part(n, MeshKit.tube(pts, [0.02, 0.045, 0.05, 0.05, 0.05, 0.05, 0.05, 0.045, 0.02], 6, Vector3.UP), inlay, Vector3.ZERO)
			2:            # the star
				for k in 4:
					var a: float = TAU * k / 4.0
					var far: float = 0.80 if k == 1 else 0.52
					sh._part(n, MeshKit.tube(PackedVector3Array([Vector3(0, 0.10, 0), Vector3(cos(a) * far, 0.10, sin(a) * far)]), [Vector2(0.15, 0.03), Vector2(0.01, 0.01)], 6, Vector3.UP), inlay, Vector3.ZERO)
			_:            # half a sun on a line: coming up, or going down
				sh._part(n, MeshKit.tube(PackedVector3Array([Vector3(-0.78, 0.10, 0.30), Vector3(0.78, 0.10, 0.30)]), [0.045, 0.045], 6, Vector3.UP), inlay, Vector3.ZERO)
				var arc := PackedVector3Array()
				var fat: Array = []
				for s in 11:
					arc.append(Vector3(cos(PI * s / 10.0) * 0.34, 0.10, 0.30 - sin(PI * s / 10.0) * 0.34))
					fat.append(0.045)
				sh._part(n, MeshKit.tube(arc, fat, 6, Vector3.UP), inlay, Vector3.ZERO)
				for k in 5:
					var a: float = PI * (0.1 + 0.2 * k)
					sh._part(n, MeshKit.tube(PackedVector3Array([Vector3(cos(a) * 0.46, 0.10, 0.30 - sin(a) * 0.46), Vector3(cos(a) * 0.74, 0.10, 0.30 - sin(a) * 0.74)]), [0.045, 0.015], 6, Vector3.UP), inlay, Vector3.ZERO)


func seated() -> int:
	var n := 0
	for k: String in sh._watchers:
		if sh._watchers[k]["seated"]:
			n += 1
	return n


func wake(id: String) -> void:
	var w: Dictionary = sh._watchers[id]
	if w["seated"] or sh.done("watchers") or who == id:
		return
	if who != "":
		_go_home(who)
	who = id
	_told = -1
	_hop = 0.0
	(w["inter"] as Interactable).enabled = false
	(w["shape"] as CollisionShape3D).set_deferred("disabled", true)
	Sfx.play("stone", -10.0, 1.8)
	GameState.show_message(WAKE[id])
	if not sh.done("watchers_woke"):
		sh.mark("watchers_woke")
		GameState.show_message("Flick: \"It's coming with us! What does the poem say? Where does this one have to go?\"")


func _go_home(id: String) -> void:
	var w: Dictionary = sh._watchers[id]
	if who == id:
		who = ""
	var node: Node3D = w["node"]
	var tw := create_tween()
	tw.tween_property(node, "position", w["home"], clampf(node.position.distance_to(w["home"]) / 6.0, 0.3, 2.0)).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(node, "rotation:y", float(w["yaw"]), 0.5)
	tw.tween_callback(func() -> void:
		if who != id:
			(w["inter"] as Interactable).enabled = true
			(w["shape"] as CollisionShape3D).disabled = false)


## It has found its place. `now`: put back as she left it, with nothing said.
func settle(id: String, now: bool = false) -> void:
	var w: Dictionary = sh._watchers[id]
	if who == id:
		who = ""
	w["seated"] = true
	(w["inter"] as Interactable).enabled = false
	var i: int = int(Shrine.VIGIL[id])
	var node: Node3D = w["node"]
	var at: Vector3 = SEATS[i] + Vector3(0, 0.09, 0)
	_rings[i].material_override = _glow
	if now:
		node.position = at
		node.rotation.y = i * PI / 2.0
		(w["shape"] as CollisionShape3D).disabled = false
		return
	var tw := create_tween()
	tw.tween_property(node, "position", at, 0.45).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(node, "rotation:y", node.rotation.y + angle_difference(node.rotation.y, i * PI / 2.0), 0.45)
	Sfx.play("bell", -8.0, float(NOTES[id]))
	GameState.show_message(HOME[id])
	if seated() == 4:
		sh.watchers_done()


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return
	_t += delta
	var ember: EmberPlayer = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	# a seated one is solid again once she has stepped away from its place
	for k: String in sh._watchers:
		var s: Dictionary = sh._watchers[k]
		if s["seated"] and (s["shape"] as CollisionShape3D).disabled and _flat(ember.global_position, (s["node"] as Node3D).global_position) > 1.3:
			(s["shape"] as CollisionShape3D).disabled = false
	if who == "":
		return
	var w: Dictionary = sh._watchers[who]
	var node: Node3D = w["node"]
	var p: Vector3 = ember.global_position
	var gap: float = _flat(p, node.position)
	if gap > LOST or absf(p.x) > 10.4 or p.z > -13.6 or p.z < -34.4:
		var id := who
		_go_home(id)
		GameState.show_message("The %s has lost you, and it goes back to where it was." % id)
		return
	_walk(who, node, ember, gap, delta)
	# has she brought it to a place on the compass?
	var here := -1
	for i in 4:
		if _flat(p, SEATS[i]) < 1.35:
			here = i
	if here < 0:
		if _told >= 0 and _flat(p, SEATS[_told]) > 2.4:
			_told = -1
	elif gap < 2.5 and here != _told:
		if here == int(Shrine.VIGIL[who]):
			settle(who)
		else:
			_told = here
			Sfx.play("stone", -14.0, 2.2)
			GameState.show_message(WRONG[who])


func _walk(id: String, node: Node3D, ember: EmberPlayer, gap: float, delta: float) -> void:
	var to: Vector3 = ember.global_position - node.position
	to.y = 0.0
	var dir: Vector3 = to.normalized() if to.length() > 0.01 else Vector3.FORWARD
	var speed := 0.0
	var high := 0.05
	var far: bool = gap > NEAR
	match id:
		"heron":
			speed = 3.1 if far else 0.0
			high = 0.05 + (0.07 * absf(sin(_t * 5.0)) if far else 0.0)
			node.rotation.z = 0.05 * sin(_t * 5.0) if far else 0.0
		"frog":
			# half a second of hop, and a breath
			if _hop <= 0.0 and far:
				_hop = 0.85
				Sfx.play("step_stone", -8.0, 0.8)
			_hop = maxf(0.0, _hop - delta)
			if _hop > 0.35:
				speed = 7.4
				high = 0.05 + 0.75 * sin(PI * (0.85 - _hop) / 0.5)
		"fish":
			speed = 4.6 if far else 0.0
			high = 0.62 + 0.12 * sin(_t * 2.2)
			node.rotation.z = 0.10 * sin(_t * 3.1)
		"owl":
			var seen: bool = ember.global_basis.z.dot(-dir) > 0.35
			speed = 6.2 if far and not seen else 0.0
			high = 1.15 + (0.16 * sin(_t * 7.0) if speed > 0.0 else 0.03 * sin(_t * 2.0))
	node.position += dir * minf(speed * delta, maxf(0.0, gap - NEAR * 0.9))
	node.position.y = move_toward(node.position.y, high, delta * (6.0 if id == "frog" else 3.0))
	node.rotation.y = lerp_angle(node.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-6.0 * delta))
	# round the plinths, not through them
	for k: String in sh._watchers:
		var h: Vector3 = sh._watchers[k]["home"]
		var off := Vector3(node.position.x - h.x, 0, node.position.z - h.z)
		if off.length() < 1.35 and node.position.y < 0.9 and (k != id or gap < 6.0) and off.length() > 0.02:
			node.position += off.normalized() * minf(1.35 - off.length(), delta * 6.0)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
