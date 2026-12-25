class_name WorldBars
extends StaticBody3D
## An iron grate. Solid to flesh; ash drifts straight through (it sits on collision layer 3, like the dungeons' bars).

func _init(width: float = 2.0, height: float = 2.6) -> void:
	collision_layer = 4
	collision_mask = 0
	var iron := WorldProps.mat("iron")
	var n: int = int(width / 0.28)
	for k in n + 1:
		WorldProps.part(self, WorldProps.mesh("bar_%d" % int(height * 10.0), func() -> Mesh: return MeshKit.column([[0.0, 0.035, 0.035], [height, 0.035, 0.035]], 6)), iron, Vector3(-width * 0.5 + k * width / n, 0, 0))
	for y: float in [0.25, height - 0.2]:
		WorldProps.box(self, Vector3(width + 0.1, 0.09, 0.09), Vector3(0, y, 0), iron, Vector3.ZERO, false, 0.0)
	WorldProps.collider(self, Vector3(width, height, 0.3), Vector3(0, height * 0.5, 0))
