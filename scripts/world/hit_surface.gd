class_name HitSurface
extends RefCounted
## What the blade has met, when it meets something that does not give: "stone" (the ring of steel on stone), "wood"
## (a dull thunk), "metal" (a ring of its own), "earth" (a soft thud), "plant" (a rustle) or "cloth" (a muffled flump).
## Read from the body's meta "surf" if it has one (a word, or [[box in the body's space, word], ...] that `note` left
## there before its meshes were merged away), else from what its own meshes are made of nearest the spot
## (Mats.toon marks every material "made_of"; other shaders are known by their name).

const SOUND: Dictionary = {
	"stone": ["clang", -9.0, 1.0],
	"wood": ["thock", -6.0, 0.92],
	"metal": ["ting", -8.0, 1.0],
	"earth": ["thud", -5.0, 1.0],
	"plant": ["rustle", -3.0, 1.15],
	"cloth": ["flump", -5.0, 1.0],
}


## The word for a material.
static func of_material(m: Material) -> String:
	if m == null:
		return ""
	if m.has_meta("made_of"):
		match str(m.get_meta("made_of")):
			"wood", "paint", "bark", "wicker", "char":
				return "wood"
			"metal":
				return "metal"
			"earth", "sand", "turf", "ground":
				return "earth"
			"thatch", "straw":
				return "plant"
			"cloth", "rug", "rope", "net", "leather":
				return "cloth"
			"none":
				return ""
		return "stone"
	if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
		var path: String = (m as ShaderMaterial).shader.resource_path.get_file()
		if path.contains("leaves") or path.contains("leaf") or path.contains("fern") or path.contains("plant") or path.contains("grass") or path.contains("weed"):
			return "plant"
		if path.contains("bark") or path.contains("rings"):
			return "wood"
		if path.contains("ground") or path.contains("ash"):
			return "ground"           # (earth where it lies easy, rock where it is steep: see at())
		if path.contains("cloth"):
			return "cloth"
	return ""


## Leaves on a body, before its meshes are taken away to be merged, what each part of it is made of.
## meshes: [[MeshInstance3D, its transform in the body's parent's space], ...] (WorldProps.merge_static's list).
static func note(b: Node3D, meshes: Array) -> void:
	if b.has_meta("surf"):
		return
	var parts: Array = []
	var words: Dictionary = {}
	var inv: Transform3D = b.transform.affine_inverse()
	for e: Array in meshes:
		var mi: MeshInstance3D = e[0]
		var w: String = of_material(mi.material_override)
		if w == "":
			continue
		words[w] = true
		parts.append([(inv * (e[1] as Transform3D)) * mi.mesh.get_aabb(), w])
	if words.size() == 1:
		b.set_meta("surf", words.keys()[0])
	elif words.size() > 1:
		b.set_meta("surf", parts)


## What is at `at` (a point on `body`, in the world), whose face there looks along `normal`.
static func at(body: Object, at_: Vector3, normal: Vector3 = Vector3.ZERO) -> String:
	var n := body as Node3D
	if n == null:
		return "stone"
	var w: String = ""
	var local: Vector3 = n.global_transform.affine_inverse() * at_
	if n.has_meta("wooden") and bool(n.get_meta("wooden")):
		w = "wood"
	elif n.has_meta("surf"):
		var s: Variant = n.get_meta("surf")
		w = str(s) if s is String else _nearest(s as Array, local)
	else:
		var parts: Array = []
		_gather(n, Transform3D.IDENTITY, parts, 0)
		var words: Dictionary = {}
		for e: Array in parts:
			words[e[1]] = true
		if words.size() == 1:
			w = str(words.keys()[0])
		elif words.size() > 1:
			w = _nearest(parts, local)
	if w == "ground":
		w = "stone" if normal.y < 0.5 else "earth"
	return w if SOUND.has(w) else "stone"


## The word of the part whose box holds the spot (the smallest, if several do), or else of the nearest box.
static func _nearest(parts: Array, p: Vector3) -> String:
	var best := ""
	var best_d := INF
	for e: Array in parts:
		var box: AABB = (e[0] as AABB).grow(0.06)
		var d: float
		if box.has_point(p):
			d = -1.0 / maxf(box.get_volume(), 1e-5)     # (inside: the smaller the box, the surer)
		else:
			d = (p - p.clamp(box.position, box.end)).length()
		if d < best_d:
			best_d = d
			best = e[1]
	return best


static func _gather(n: Node, xf: Transform3D, out: Array, depth: int) -> void:
	if depth > 3:
		return
	for c in n.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			if mi.mesh != null and mi.visible:
				var w: String = of_material(mi.material_override)
				if w != "":
					out.append([(xf * mi.transform) * mi.mesh.get_aabb(), w])
		elif c is Node3D and not (c is CollisionObject3D):
			_gather(c, xf * (c as Node3D).transform, out, depth + 1)


## The sound of the blade meeting it.
static func sound(word: String) -> void:
	var e: Array = SOUND.get(word, SOUND["stone"])
	Sfx.play(str(e[0]), float(e[1]), float(e[2]) * randf_range(0.92, 1.07))


## Whether the blade springs back off it with sparks (stone and metal), rather than stopping dead in it.
static func rings(word: String) -> bool:
	return word == "stone" or word == "metal"
