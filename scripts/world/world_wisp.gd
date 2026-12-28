class_name WorldWisp
extends CharacterBody3D
## An ash wisp: a cold little light that only walks the field at night. It weaves toward warm things and
## stings them. One blow or one bolt snuffs it.

signal died

var hp := 1
var _t := 0.0
var _home := Vector3.ZERO
var _sting := 0.0
var _core: MeshInstance3D


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 1
	_core = WorldProps.part(self, WorldProps.ball(), Mats.toon(Color(0.75, 0.90, 1.0), {"emission": Color(1.2, 1.9, 2.6), "outline": 0.0, "rim": 1.0}), Vector3.ZERO, Vector3.ONE * 0.2)
	var veil := Mats.toon(Color(0.45, 0.55, 0.70), {"emission": Color(0.25, 0.45, 0.7), "outline": 0.0, "double_sided": true})
	for k in 3:
		WorldProps.part(self, MeshKit.tube(MeshKit.bezier(Vector3.ZERO, Vector3(0.1, -0.2, -0.1), Vector3(-0.1, -0.5, -0.25), Vector3(0.05, -0.85, -0.5), 6), MeshKit.taper(7, Vector2(0.12, 0.12), Vector2(0.15, 0.15), 0.3), 6), veil, Vector3.ZERO, Vector3.ONE, Vector3(0, k * 2.1, 0))
	for sx: float in [1.0, -1.0]:
		WorldProps.part(self, WorldProps.ball(), Mats.toon(Color(0.02, 0.03, 0.08), {"outline": 0.0}), Vector3(sx * 0.08, 0.03, 0.17), Vector3(0.035, 0.05, 0.03))
	var light := OmniLight3D.new()
	light.light_color = Color(0.55, 0.78, 1.0)
	light.light_energy = 1.4
	light.omni_range = 6.0
	add_child(light)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.32
	cs.shape = sh
	add_child(cs)
	_t = randf() * 10.0


func _ready() -> void:
	_home = global_position


func take_hit(from: Node3D, dmg: int) -> void:
	if hp <= 0:
		return
	hp -= dmg
	if hp > 0:
		return
	Sfx.play("wisp", -8.0, 1.3)
	var at: Vector3 = FoeDeath.floor_under(self, from)
	for i in randi_range(1, 2):
		var s := Sunstone.new()
		s.value = 5 if randf() < 0.25 else 1
		get_parent().add_child(s)
		s.global_position = FoeDeath.beside(self, at, 0.5)
	died.emit()
	FoeDeath.fall(self, from, "gutter")


func _physics_process(delta: float) -> void:
	if GameState.message_text != "":
		return      # the world holds its breath while she reads
	_t += delta
	_sting = maxf(0.0, _sting - delta)
	_core.scale = Vector3.ONE * (0.2 + sin(_t * 5.0) * 0.02)
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember == null:
		return
	var target: Vector3 = ember.global_position + Vector3(0, 1.0, 0)
	var to: Vector3 = target - global_position
	var want: Vector3
	if to.length() < 15.0 and _sting <= 0.0:
		# weave toward her, never in a straight line
		var side: Vector3 = to.cross(Vector3.UP).normalized()
		want = to.normalized() * 2.6 + side * sin(_t * 2.3) * 2.2 + Vector3(0, sin(_t * 3.1) * 0.8, 0)
	else:
		var perch: Vector3 = _home + Vector3(sin(_t * 0.5) * 3.0, sin(_t * 1.3) * 0.4, cos(_t * 0.4) * 3.0)
		want = (perch - global_position) * 1.2
		if _sting > 0.0:
			want = -to.normalized() * 3.0 + Vector3(0, 0.6, 0)
	velocity = velocity.move_toward(want, 9.0 * delta)
	move_and_slide()
	if velocity.length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(velocity.x, velocity.z), 1.0 - exp(-6.0 * delta))
	if _sting <= 0.0 and to.length() < 0.8:
		_sting = 1.6
		if ember.has_method("hurt"):
			ember.hurt(1, global_position)
