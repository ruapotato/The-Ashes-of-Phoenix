class_name ForgeSpitter
extends CharacterBody3D
## A Slag Spitter: a squat clinker chimney that has learned to hate. It does not move. It turns to
## face Ember, swells and glows (the tell), then spits a gob of slag in a straight line. Three hits
## put it out; a raised shield turns the gob, and the wand reaches it where the sword cannot.

signal died

var hp: int = 3
var reach := 17.0
var _mat: ShaderMaterial
var _mouth: ShaderMaterial
var _body: Node3D
var _timer := 0.0
var _tell := -1.0
var _hurt := 0.0


func _init() -> void:
	add_to_group("enemy")
	collision_mask = 5
	_mat = Mats.toon(Color(0.22, 0.16, 0.15), {"emission": Color(0.25, 0.06, 0.0), "rim": 0.8, "rim_color": Color(1.0, 0.4, 0.1), "outline": 0.014, "grain": 0.4, "grain_scale": 3.0})
	_mouth = Mats.toon(Color(1.0, 0.5, 0.1), {"emission": Color(1.6, 0.5, 0.05), "outline": 0.0})
	_body = Node3D.new()
	add_child(_body)
	var trunk := MeshInstance3D.new()
	trunk.mesh = MeshKit.column([[0.0, 0.62, 0.62], [0.25, 0.50, 0.50], [0.85, 0.40, 0.40], [1.05, 0.50, 0.50], [1.2, 0.42, 0.42]], 9)
	trunk.material_override = _mat
	_body.add_child(trunk)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	var maw := MeshInstance3D.new()
	maw.mesh = ball
	maw.material_override = _mouth
	maw.position = Vector3(0, 0.72, 0.36)
	maw.scale = Vector3(0.22, 0.20, 0.14)
	_body.add_child(maw)
	for sx: float in [1.0, -1.0]:
		var e := MeshInstance3D.new()
		e.mesh = ball
		e.material_override = _mouth
		e.position = Vector3(sx * 0.2, 1.0, 0.42)
		e.scale = Vector3(0.07, 0.05, 0.05)
		_body.add_child(e)
	var crown := MeshInstance3D.new()
	crown.mesh = MeshKit.ring(0.44, 0.44, Vector2(0.05, 0.06), 14)
	crown.material_override = ForgeProps.iron()
	crown.position.y = 1.18
	_body.add_child(crown)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.5
	cyl.height = 1.5          # as tall as its crown: a wand bolt flies at chest height and must not skim over it
	cs.shape = cyl
	cs.position.y = 0.75
	add_child(cs)
	_timer = randf_range(1.2, 2.4)


func take_hit(from: Node3D, dmg: int) -> void:
	if _hurt > 0.0 or hp <= 0:
		return
	hp -= dmg
	_hurt = 0.25
	_tell = -1.0
	_timer = maxf(_timer, 1.2)
	if hp <= 0:
		for i in randi_range(1, 3):
			var s := Sunstone.new()
			s.value = 1
			get_parent().add_child(s)
			s.global_position = global_position + Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6))
		if randf() < 0.4:
			var h := HeartPickup.new()
			get_parent().add_child(h)
			h.global_position = global_position
		died.emit()
		FoeDeath.fall(self, from, "topple")


func _physics_process(delta: float) -> void:
	_hurt = maxf(0.0, _hurt - delta)
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity = Vector3.ZERO
	move_and_slide()
	var glow: float = 0.25
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	if ember and GameState.message_text == "":
		var aim: Vector3 = ember.global_position + Vector3(0, 0.9, 0) - (global_position + Vector3(0, 0.75, 0))
		var flat := Vector3(aim.x, 0, aim.z)
		if flat.length() < reach and absf(aim.y) < 7.0:
			rotation.y = lerp_angle(rotation.y, atan2(flat.x, flat.z), 1.0 - exp(-5.0 * delta))
			if _tell >= 0.0:
				_tell += delta
				glow = 0.25 + _tell * 4.0
				if _tell >= 0.6:
					_tell = -1.0
					_timer = 2.3
					var g := ForgeGob.new()
					g.dir = aim.normalized()
					g.owner_body = self
					get_parent().add_child(g)
					g.global_position = global_position + Vector3(0, 0.75, 0) + g.dir * 0.7
					Sfx.play("flare", -12.0, 0.7)
			else:
				_timer -= delta
				if _timer <= 0.0:
					_tell = 0.0
		else:
			_tell = -1.0
	var swell: float = 1.0 + maxf(_tell, 0.0) * 0.3
	_body.scale = Vector3(swell, 1.0 / swell, swell)
	_mat.set_shader_parameter("emission", Color(2.0, 1.2, 0.6) if _hurt > 0.0 else Color(glow, glow * 0.25, 0.0))
	_mouth.set_shader_parameter("emission", Color(1.6 + glow * 1.5, 0.5 + glow * 0.4, 0.05))
