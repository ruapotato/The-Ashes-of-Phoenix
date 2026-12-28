class_name Timber
extends StaticBody3D
## Wood that is not coming down: the great trees, and any that something hangs on. A blade bites, and that is all.
## (WorldProps merges its meshes like those of any plain body.)

func take_hit(from: Node3D, _dmg: int) -> void:
	if from != null and is_instance_valid(from):
		Axe.thock(self, from)
