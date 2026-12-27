class_name OpenSky
extends ShaderMaterial
## The sky over the open country (shaders/open_sky.gdshader). Main sets its colours by the hour and the weather.

var sky_top_color := Color.BLACK:
	set(v):
		sky_top_color = v
		set_shader_parameter("top", v)
var sky_horizon_color := Color.BLACK:
	set(v):
		sky_horizon_color = v
		set_shader_parameter("horizon", v)
var ground_horizon_color := Color.BLACK:
	set(v):
		ground_horizon_color = v
		set_shader_parameter("below_near", v)
var ground_bottom_color := Color.BLACK:
	set(v):
		ground_bottom_color = v
		set_shader_parameter("below", v)


func _init() -> void:
	shader = load("res://shaders/open_sky.gdshader")


## The sun or the moon: which, how plainly it is to be seen, and what colour.
func light(is_moon: bool, shown: float, disc: Color) -> void:
	set_shader_parameter("moon", 1.0 if is_moon else 0.0)
	set_shader_parameter("shown", shown)
	set_shader_parameter("disc", disc)


## A lid of cloud, 0 none .. 1 no blue left anywhere.
func overcast(cover: float, grey: Color) -> void:
	set_shader_parameter("cover", cover)
	set_shader_parameter("cloud", grey)
