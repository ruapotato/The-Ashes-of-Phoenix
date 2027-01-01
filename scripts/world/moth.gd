class_name Moth
extends CharacterBody3D
## An ash moth: hangs in the air out of easy reach, then dives. One clean hit puts it out,
## but you have to time it - or raise your shield and let it break itself on that.

signal died

var hp: int = 1
var _t := 0.0
var _dive := 0.0          # > 0 while diving
var _wait := 0.0
var _home := Vector3.ZERO
var _wings: Array[Node3D] = []
var _bite := 0.0
var dormant := false      # hanging in its room before she comes in, wings slowly going (FoeKit.hold)


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 5
	var ash := Mats.toon(Color(0.36, 0.33, 0.36), {"outline": 0.012, "rim": 0.6})
	var ember := Mats.toon(Color(1.0, 0.5, 0.1), {"emission": Color(2.4, 0.9, 0.1), "outline": 0.0})
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	_p(self, ball, ash, Vector3.ZERO, Vector3(0.14, 0.14, 0.30))
	_p(self, ball, ember, Vector3(0, 0.02, 0.24), Vector3(0.09, 0.08, 0.08))
	for sx: float in [1.0, -1.0]:
		var w := Node3D.new()
		w.position = Vector3(sx * 0.10, 0.04, 0.0)
		add_child(w)
		_wings.append(w)
		for k in 2:
			var tip := Vector3(sx * (0.55 - k * 0.15), 0.05, -0.10 - k * 0.25)
			_p(w, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, tip * 0.3 + Vector3(0, 0.1, 0), tip * 0.7 + Vector3(0, 0.08, 0), tip, 6), MeshKit.taper(7, Vector2(0.02, 0.01), Vector2(0.16, 0.012), 0.5), 6, Vector3.BACK), ash)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.32
	cs.shape = sh
	add_child(cs)
	_wait = randf_range(1.0, 2.5)
	_t = randf() * 6.0


func _p(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)


func _ready() -> void:
	_home = global_position


func take_hit(from: Node3D, dmg: int) -> void:
	if hp <= 0:
		return
	if dormant and from != null and absf(from.global_position.y - global_position.y) > 4.0:
		return          # (from another floor: see FoeKit.take_hit)
	hp -= dmg
	dormant = false
	if hp <= 0:
		if randf() < 0.35:
			var h := HeartPickup.new()
			get_parent().add_child(h)
			h.global_position = FoeDeath.floor_under(self, from)
		died.emit()
		FoeDeath.fall(self, from, "flutter")


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return      # the world holds its breath while she reads
	_t += delta
	_bite = maxf(0.0, _bite - delta)
	var flap: float = sin(_t * 22.0)
	_wings[0].rotation.z = 0.3 + flap * 0.7
	_wings[1].rotation.z = -0.3 - flap * 0.7
	var nix: Node3D = get_tree().get_first_node_in_group("player")
	if nix == null:
		return
	if dormant:
		# it hangs where it was put, turning a little
		global_position = _home + Vector3(0, sin(_t * 1.3) * 0.12, 0)
		rotation.y += delta * 0.4
		return
	var target: Vector3 = nix.global_position + Vector3(0, 1.0, 0)
	var to: Vector3 = target - global_position
	if _dive > 0.0:
		_dive -= delta
		velocity = velocity.move_toward(to.normalized() * 9.0, 30.0 * delta)
		if _dive <= 0.0:
			_wait = randf_range(1.6, 2.6)
	else:
		# drift back up to a perch near where it started, circling
		var perch: Vector3 = _home + Vector3(sin(_t * 0.9) * 2.0, sin(_t * 1.7) * 0.3, cos(_t * 0.9) * 2.0)
		velocity = velocity.move_toward((perch - global_position) * 2.5, 12.0 * delta)
		_wait -= delta
		if _wait <= 0.0 and Vector2(to.x, to.z).length() < 12.0:
			_dive = 1.1
	move_and_slide()
	if velocity.length() > 0.5:
		rotation.y = lerp_angle(rotation.y, atan2(velocity.x, velocity.z), 1.0 - exp(-10.0 * delta))
	if _bite <= 0.0 and to.length() < 0.75:
		_bite = 0.8
		_dive = 0.0
		_wait = 1.8
		velocity = -to.normalized() * 6.0 + Vector3(0, 3.0, 0)
		if nix.has_method("hurt"):
			nix.hurt(1, global_position)
