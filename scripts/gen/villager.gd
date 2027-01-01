class_name Villager
extends StaticBody3D
## A townsperson: somebody in particular, dressed for what they do, standing about or walking somewhere, who turns to
## Ember and talks. How they look comes from a few words (`look`: robe, hair, skin, hat, beard, staff, apron, basket, scale)
## that FolkLooks fills in; the pieces are FolkMesh's. A whole person is one skinned mesh and is moved from here.
## Give one a `routine` and it keeps hours: it walks to wherever the day says it should be.

var lines: Array
var heard := 0                  # how often she has listened to an ordinary line of theirs
var _line := 0
var _body: Node3D             # everything that is drawn
var _head: Node3D             # turn this to turn their head further than they would by themselves
var _t := 0.0
var _rest_yaw := 0.0
## [[hour, Vector2(x, z)], ...] in order of hour. The villager heads for the latest entry whose hour has passed.
var routine: Array = []
var indoors_at_night := false   # at night, once at the routine's spot, they go inside (vanish until morning)
var wander_radius := 0.0        # > 0: scampers about inside this circle around the routine spot (children at play)
var speed := 1.3
var walking := false
## Optional: asked before the ordinary lines every time. If it returns text, that is what is said (errands).
var lead: Callable
## Who this is in the long swap (scripts/world/trade.gd), "" until it has been looked up.
var trader := ""
var inside := false
var _inter: Interactable
var _shape: CollisionShape3D
var _wander_to := Vector2.ZERO
var _side := 1.0             # which way round things this one goes
var _round_t := 0.0          # how long it has been going round something
var _push_on := 0.0          # walking straight on regardless, for this much longer
var _wander_t := 0.0
var _stride := 0.0
var _idle := 0.0
var minds := true             # turns to Ember when she is near (not while busy with something)
var seat_h := 0.0             # > 0: sitting on something this high (metres), its front edge at their feet (see seat_on)
var style: Dictionary = {}    # their whole look, nothing left out (FolkLooks.full)
var tall := 1.75              # metres to the crown
var _skel: Skeleton3D
var _mat: ShaderMaterial
var _j: Array[Vector3] = []   # where each joint is when they stand straight
var _m: Dictionary = {}       # their measures, in the skeleton's own units
var _on_foot := 0.0           # still walking for this much longer
var _go := 0.0                # 0 standing .. 1 walking
var _say_t := 0.0             # how far into a page they are
var _say_n := 0
var _gest := 0.0
var _look_yaw := 0.0
var _look_pitch := 0.0
var _blink := 1.0
var _shut := 0.0
var _jaw := 0.0
var _turning := 0.0
var _owed := 0.0              # time that has gone by since they were last posed
var _head_was := Vector3.ZERO
var _seed := 0.0

static var _speaker := 0      # whose page is on the screen (an instance id)
static var _shader: Shader
static var _ink: ShaderMaterial


## Builds a line that changes with the story. variants: [[condition, text], ...]; the first whose condition
## holds is spoken. Conditions: "" (always), "night", "day", an item id, "flag:<id>", "q:<quest>=<state>",
## any of them with "!" in front to negate, several joined with "&".
static func by_story(variants: Array) -> Callable:
	return func() -> String:
		for v: Array in variants:
			if holds(str(v[0])):
				return str(v[1])
		return ""


static func holds(cond: String) -> bool:
	for c: String in cond.split("&", false):
		var want := true
		if c.begins_with("!"):
			want = false
			c = c.substr(1)
		var ok: bool
		if c == "night":
			ok = GameState.is_night()
		elif c == "day":
			ok = not GameState.is_night()
		elif c.begins_with("flag:"):
			ok = GameState.flag(c.substr(5))
		elif c.begins_with("q:"):
			var kv: PackedStringArray = c.substr(2).split("=")
			ok = GameState.quest(kv[0]) == int(kv[1])
		else:
			ok = GameState.has_item(c)
		if ok != want:
			return false
	return true


func _init(look: Dictionary = {}, p_lines: Array = []) -> void:
	lines = p_lines
	_t = randf() * 10.0
	style = FolkLooks.full(look)
	tall = style["tall"]
	_seed = fposmod((style["robe"] as Color).r * 37.0 + (style["hair"] as Color).g * 53.0 + tall * 91.0, 10.0)
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	_head = Node3D.new()
	_head.name = "Head"
	_body.add_child(_head)
	_measure()
	_dress()
	_pose()
	var small: bool = style["age"] == "child"
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.30 if small else 0.35
	cyl.height = tall - 0.04
	cs.shape = cyl
	cs.position.y = cyl.height * 0.5
	add_child(cs)
	_shape = cs
	if not lines.is_empty():
		var it := Interactable.new("Talk", 2.4, _talk)
		it.position = Vector3(0, 0.8 if small else 1.05, 0)
		add_child(it)
		_inter = it


# ---------------------------------------------------------------- what they are made of

## Lengths and widths for somebody of this height, age and build.
func _measure() -> void:
	var man: bool = style["sex"] == "m"
	var build: float = style["build"]
	var m: Dictionary = {}
	if style["age"] == "child":
		var t: float = clampf((tall - 1.05) / 0.27, 0.0, 1.0)          # four years old .. nine
		m = {"trunk": "child", "leg": lerpf(0.475, 0.625, t), "body": lerpf(0.68, 0.80, t), "head": lerpf(0.89, 0.93, t), "wide": lerpf(0.72, 0.80, t) * (1.0 + build * 0.12),
			"arm": lerpf(0.60, 0.73, t), "limb": lerpf(0.70, 0.76, t) * (1.0 + build * 0.12), "hand": lerpf(0.62, 0.74, t), "foot": lerpf(0.66, 0.78, t)}
	else:
		var k: float = tall / 1.766
		m = {"trunk": ("stout" if build > 0.5 else "man") if man else ("matron" if build > 0.38 else "woman"), "leg": 1.0, "body": 1.0, "head": (1.0 if man else 0.97) * (1.0 + 0.3 * (k - 1.0)) / k,
			"arm": 1.0, "hand": 1.04 if man else 0.90, "foot": 1.10 if man else 0.96}
		m["wide"] = 1.0 + 0.11 * (build - (0.7 if m["trunk"] == "stout" or m["trunk"] == "matron" else 0.0))
		m["limb"] = (1.03 if man else 0.90) * (1.0 + 0.10 * build)
		if style["age"] == "old":
			m["limb"] *= 0.94
	var foot: float = m["foot"]
	var leg: float = m["leg"]
	var body: float = m["body"]
	var wide: float = m["wide"]
	var hip: float = (FolkMesh.LEG_DROP + FolkMesh.THIGH + FolkMesh.SHIN) * leg + FolkMesh.ANKLE * foot
	var arm_x: float = (float(FolkMesh.girth(m["trunk"], 0.38)[0]) - 0.006) * wide
	m["hip"] = hip
	m["arm_x"] = arm_x
	m["waist"] = FolkMesh.girth(m["trunk"], 0.06)
	m["scale"] = tall / (hip + FolkMesh.NECK_Y * body + FolkMesh.CROWN * float(m["head"]))
	_m = m
	_j.resize(FolkMesh.BONES)
	_j[FolkMesh.HIPS] = Vector3(0, hip, 0)
	_j[FolkMesh.CHEST] = Vector3(0, hip + FolkMesh.CHEST_Y * body, 0)
	_j[FolkMesh.HEAD] = Vector3(0, hip + FolkMesh.NECK_Y * body, 0)
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var arm := Vector3(sx * arm_x, hip + FolkMesh.ARM_Y * body, -0.004)
		_j[FolkMesh.ARM_L + i * 2] = arm
		_j[FolkMesh.FORE_L + i * 2] = arm - Vector3(0, FolkMesh.UPPER * float(m["arm"]), 0)
		var l := Vector3(sx * FolkMesh.LEG_X * lerpf(wide, 1.0, 0.4 if tall > 1.4 else 0.0), hip - FolkMesh.LEG_DROP * leg, 0)
		_j[FolkMesh.LEG_L + i * 3] = l
		_j[FolkMesh.SHIN_L + i * 3] = l - Vector3(0, FolkMesh.THIGH * leg, 0)
		_j[FolkMesh.FOOT_L + i * 3] = l - Vector3(0, (FolkMesh.THIGH + FolkMesh.SHIN) * leg, 0)
	_j[FolkMesh.PROP] = _held_at()


## Where the hand is that has hold of something: a staff planted on the ground, a stick, a basket's handle.
func _held_at() -> Vector3:
	var hip: float = _m["hip"]
	if style["basket"]:
		return Vector3(float(_m["arm_x"]) + (0.13 if style["wear"] in ["tunic", "vest"] else 0.215) * (0.75 if tall < 1.4 else 1.0), hip - 0.010, 0.050)
	return Vector3(-float(_m["arm_x"]) - 0.115, 0.80 if style["stick"] else 0.98, 0.215)


func _dress() -> void:
	var m: Dictionary = _m
	var trunk: String = m["trunk"]
	var wide: float = m["wide"]
	var body: float = m["body"]
	var leg: float = m["leg"]
	var hip: float = m["hip"]
	var child: bool = style["age"] == "child"
	var on_body := Transform3D(Basis.from_scale(Vector3(wide, body, wide)), Vector3(0, hip, 0))
	var below := Transform3D(Basis.from_scale(Vector3(wide, leg, wide)), Vector3(0, hip + 0.10 * (body - leg), 0))
	var hs: float = m["head"]
	var on_head := Transform3D(Basis.from_scale(Vector3.ONE * hs), Vector3(0, hip + FolkMesh.NECK_Y * body + FolkMesh.FACE_Y * hs, 0))
	var kind: String = style["face"]
	var hat: String = style["hat"]
	var wear: String = style["wear"]
	var list: Array = []
	# the head
	var man: bool = style["sex"] == "m"
	var old: bool = style["age"] == "old"
	list.append([FolkMesh.head(kind), on_head])
	list.append([FolkMesh.features(kind, "big" if child else "old" if old else "narrow" if man else "wide", style["brow"], style["mouth"]), on_head])
	var capped: bool = hat != "" and hat != "crest"
	if hat == "hood":                      # (what shows under it: the rest is tucked away)
		list.append([FolkMesh.hair("crop", kind, true), on_head])
	elif hat == "kerchief":
		list.append([FolkMesh.hair("braid" if str(style["do"]) in ["braid", "long", "tail"] else str(style["do"]) if str(style["do"]) == "side_braid" else "crop", kind, true), on_head])
	else:
		list.append([FolkMesh.hair("fringe" if capped and style["do"] == "bald" else style["do"], kind, capped), on_head])
	if style["whiskers"] != "":
		list.append([FolkMesh.beard(style["whiskers"], kind), on_head])
	if hat == "crest":
		list.append([FolkMesh.crest(), on_head])
	elif hat != "":
		list.append([FolkMesh.hat(hat), on_head])
	# from the shoulders to the hips
	var top: int = FolkMesh.SHIRT if wear == "vest" or wear == "skirt" else FolkMesh.CLOTH
	list.append([FolkMesh.trunk(trunk, top), on_body])
	var over: String = style["over"]
	var cut: String = {"gown": "gown", "skirt": "skirt", "tunic": "tunic", "vest": "jerkin", "robe": "robe", "smock": "smock"}[wear]
	if child and (cut == "gown" or cut == "skirt"):
		cut = "calf"
	var skirted: bool = cut in ["gown", "skirt", "calf", "robe"]
	var bib: bool = style["bib"] and not child
	list.append([FolkMesh.skirt(cut, trunk, FolkMesh.LEGS if wear == "vest" else FolkMesh.CLOTH, wear != "vest"), below])
	if wear == "vest":
		list.append([FolkMesh.vest(trunk, FolkMesh.CLOTH, 0.075, -0.13), on_body])
	elif wear == "skirt":
		list.append([FolkMesh.bodice(trunk, FolkMesh.CLOTH), on_body])
	if over != "mantle" and hat != "hood":
		list.append([FolkMesh.collar("turn" if wear == "vest" else "lace" if wear == "tunic" or wear == "smock" else "ruff" if wear == "gown" and int(_seed * 7.0) % 3 == 0 else "band", trunk, FolkMesh.SHIRT if wear != "smock" and wear != "robe" else FolkMesh.TRIM), on_body])
	if over == "neckcloth":
		list.append([FolkMesh.neckcloth(trunk), on_body])
	elif over != "":
		list.append([FolkMesh.wrap(over, trunk, FolkMesh.TRIM if over == "shawl" else FolkMesh.CLOTH), on_body])
	if hat == "hood" and over != "mantle" and over != "shawl":
		list.append([FolkMesh.wrap("cowl", trunk, FolkMesh.CLOTH), on_body])
	if style["apron"]:
		list.append([FolkMesh.apron(cut, trunk, bib, 0.16 if skirted else 0.19), below])
	var strap: float = 0.019 if style["apron"] or wear == "vest" else 0.009
	if style["sash"]:
		list.append([FolkMesh.belt(trunk, false, strap, true), on_body])
	elif style["belt"]:
		list.append([FolkMesh.belt(trunk, not style["apron"], strap, false), on_body])
	if style["pouch"]:
		list.append([FolkMesh.pouch(trunk, -1.0 if style["basket"] else 1.0, strap), on_body])
	# arms and legs
	var sleeve: String = style["sleeve"]
	var sleeve_of: int = FolkMesh.SHIRT if wear == "vest" or wear == "skirt" else FolkMesh.CLOTH
	var limb: float = m["limb"]
	var al: float = m["arm"]
	var at: float = limb * (float(style["arms"]) if sleeve == "short" or sleeve == "rolled" else 1.0)
	var hand: float = m["hand"]
	var foot: float = m["foot"]
	var shoes: String = style["shoes"]
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var arm: Vector3 = _j[FolkMesh.ARM_L + i * 2]
		var on_arm := Transform3D(Basis.from_scale(Vector3(at, al, at)), arm)
		if sleeve == "rolled" or sleeve == "short" or sleeve == "wide":
			list.append([FolkMesh.forearm(sx), on_arm])
		list.append([FolkMesh.sleeve(sx, sleeve, sleeve_of), on_arm])
		var grips: bool = style["basket"] and i == 0 or (style["staff"] or style["stick"]) and i == 1
		var wrist := Vector3(0, -(FolkMesh.UPPER + FolkMesh.FORE), 0)
		list.append([FolkMesh.hand(sx, grips), Transform3D(Basis.IDENTITY, arm + wrist * al) * Transform3D(Basis.from_scale(Vector3.ONE * hand), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -wrist)])
		var lt: float = limb * (0.80 if skirted else 1.0)
		list.append([FolkMesh.leg(sx, not skirted and shoes != "high", {"boot": 0.235, "high": 0.36}.get(shoes, 0.0) * foot / leg), Transform3D(Basis.from_scale(Vector3(lt, leg, lt)), _j[FolkMesh.LEG_L + i * 3])])
		list.append([FolkMesh.boot(sx, shoes), Transform3D(Basis.from_scale(Vector3.ONE * foot), _j[FolkMesh.FOOT_L + i * 3])])
	if style["basket"]:
		list.append([FolkMesh.basket(style["load"]), Transform3D(Basis.IDENTITY if not child else Basis.from_scale(Vector3.ONE * 0.75), _j[FolkMesh.PROP])])
	elif style["staff"] or style["stick"]:
		list.append([FolkMesh.staff("stick" if style["stick"] else "staff"), Transform3D(Basis.IDENTITY, _j[FolkMesh.PROP])])
	# the skeleton it all hangs on
	_skel = Skeleton3D.new()
	_skel.name = "Bones"
	_skel.scale = Vector3.ONE * float(m["scale"])
	var names: Array[String] = ["hips", "chest", "head", "arm_l", "fore_l", "arm_r", "fore_r", "leg_l", "shin_l", "foot_l", "leg_r", "shin_r", "foot_r", "prop"]
	var skin := Skin.new()
	for b in FolkMesh.BONES:
		_skel.add_bone(names[b])
		var up: int = PARENT[b]
		if up >= 0:
			_skel.set_bone_parent(b, up)
		_skel.set_bone_rest(b, Transform3D(Basis.IDENTITY, _j[b] - (_j[up] if up >= 0 else Vector3.ZERO)))
		skin.add_bind(b, Transform3D(Basis.IDENTITY, -_j[b]))
	_skel.reset_bone_poses()
	_body.add_child(_skel)
	var mi := MeshInstance3D.new()
	mi.name = "Person"
	mi.mesh = FolkMesh.join(list)
	mi.custom_aabb = AABB(Vector3(-0.75, -0.15, -0.75), Vector3(1.5, 2.35, 1.5))
	mi.skin = skin
	mi.material_override = _paint()
	_skel.add_child(mi)
	mi.skeleton = NodePath("..")


const PARENT: Array[int] = [-1, 0, 1, 1, 3, 1, 5, 0, 7, 8, 0, 10, 11, -1]


## Their own palette over the one shader everybody shares.
func _paint() -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://shaders/folk.gdshader")
		_ink = ShaderMaterial.new()
		_ink.shader = load("res://shaders/folk_outline.gdshader")
	var skin: Color = style["skin"]
	var robe: Color = style["robe"]
	var pal := PackedColorArray()
	pal.resize(16)
	pal[FolkMesh.SKIN] = skin
	pal[FolkMesh.HAIR] = style["hair"]
	pal[FolkMesh.CLOTH] = robe
	pal[FolkMesh.SHIRT] = style["shirt"]
	pal[FolkMesh.LEGS] = style["legs"]
	pal[FolkMesh.BOOT] = style["boots"]
	pal[FolkMesh.BELT] = style["leather"]
	pal[FolkMesh.METAL] = Color(0.94, 0.70, 0.26)
	pal[FolkMesh.APRON] = style["apron_c"]
	pal[FolkMesh.INK] = Color(0.15, 0.06, 0.05)
	pal[FolkMesh.EYE] = style["eyes"]
	pal[FolkMesh.LIP] = Color(0.80, 0.36, 0.34).lerp(skin, 0.46 if style["sex"] == "f" and style["age"] != "old" else 0.58)
	pal[FolkMesh.STRAW] = Color(0.88, 0.72, 0.42)
	pal[FolkMesh.WOOD] = Color(0.46, 0.30, 0.18)
	pal[FolkMesh.TRIM] = style["trim"]
	pal[FolkMesh.GLOW] = Color(1.0, 0.58, 0.14)
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("pal", pal)
	_mat.set_shader_parameter("iris_dark", (style["eyes"] as Color).darkened(0.62))
	_mat.set_shader_parameter("droop", 0.20 if style["age"] == "old" else 0.06 if style["sex"] == "m" and style["age"] != "child" else 0.0)
	if style["sex"] == "m" and style["age"] != "child":       # shaved this morning, or not
		_mat.set_shader_parameter("stubble", 0.9 if style["whiskers"] != "" else 0.10 + 0.55 * fposmod(_seed * 3.7, 1.0) * (0.3 if style["age"] == "young" else 1.0))
	_mat.set_shader_parameter("plaid", 1.0 if style["plaid"] else 0.0)
	_mat.next_pass = _ink
	return _mat


## Puts something on them that goes where they go: bone "head", "chest" ... `n` is then in metres from that joint
## (the neck; the waist), upright, facing the way they do.
func wear(bone: String, n: Node3D) -> void:
	var at := BoneAttachment3D.new()
	at.bone_name = bone
	_skel.add_child(at)
	at.bone_idx = _skel.find_bone(bone)
	var hold := Node3D.new()
	hold.scale = Vector3.ONE / _skel.scale.x
	at.add_child(hold)
	hold.add_child(n)


# ---------------------------------------------------------------- how they move

## Somebody else has moved them along (Slackwater's boards): they walk for it.
func strode(way: float) -> void:
	_stride += way * 5.0
	_on_foot = 0.12


## The joint between two bones of these lengths that run from a to b, bent toward `pole`.
static func _bend(a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var d: Vector3 = b - a
	var far: float = clampf(d.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.001)
	d = d.normalized()
	var x: float = (l1 * l1 - l2 * l2 + far * far) / (2.0 * far)
	var p: Vector3 = (pole - d * pole.dot(d)).normalized()
	return a + d * x + p * sqrt(maxf(0.0, l1 * l1 - x * x))


## A limb that hangs down -Y, turned to point along `dir` with its outer side kept toward `side`.
static func _aim(dir: Vector3, side: Vector3) -> Basis:
	var y: Vector3 = -dir.normalized()
	var x: Vector3 = side - y * side.dot(y)
	x = x.normalized() if x.length_squared() > 0.0004 else Vector3.RIGHT
	return Basis(x, y, x.cross(y))


## Where a hand is while they stand: [wrist, which way the elbow goes], in the skeleton's units. i: 0 left, 1 right.
func _rest_hand(i: int) -> Array:
	var sx: float = 1.0 if i == 0 else -1.0
	var ax: float = _m["arm_x"]
	var hip: float = _m["hip"]
	var arm: float = _m["arm"]
	var body: float = _m["body"]
	var wide: float = _m["wide"]
	var g: Array = _m["waist"]
	var front: float = float(g[1]) * wide
	var stand: String = style["stand"]
	if stand == "hip":
		stand = "hips" if i == (int(_seed) % 2) else "sides"
	if style["basket"] or style["staff"] or style["stick"]:
		stand = "sides"
	match stand:
		"hips":
			return [Vector3(sx * (float(g[0]) * wide + 0.052), hip + 0.135 * body, 0.030), Vector3(sx, 0.1, -0.55)]
		"clasped":
			return [Vector3(sx * 0.060, hip + (0.050 if i == 0 else 0.066) * body, front + 0.085), Vector3(sx, -0.4, -0.5)]
		"behind":
			return [Vector3(sx * 0.066, hip + (0.020 if i == 0 else 0.045) * body, -float(g[2]) * wide - 0.075), Vector3(sx, 0.0, -0.8)]
		"folded":
			return [Vector3(-sx * 0.012 * wide, hip + (0.255 if i == 0 else 0.215) * body, front + (0.125 if i == 0 else 0.085)), Vector3(sx * 0.8, -0.8, 0.1)]
	var hang: float = (FolkMesh.UPPER + FolkMesh.FORE) * arm
	return [Vector3(sx * (ax + 0.072 + 0.05 * maxf(0.0, float(style["build"]))), hip + FolkMesh.ARM_Y * body - hang * 0.955, 0.035), Vector3(sx * 0.35, 0, -1)]


# what hands do while somebody talks: [side's hand forward, up, out] from the shoulder, and how the other one goes
const SAYS: Array = [
	[Vector3(0.09, -0.20, 0.30), Vector3(0.10, -0.24, 0.27)],
	[Vector3(-0.02, -0.12, 0.31), Vector3.ZERO],
	[Vector3(-0.10, -0.12, 0.16), Vector3.ZERO],
	[Vector3(0.15, -0.16, 0.24), Vector3(0.13, -0.18, 0.24)],
	[Vector3(0.04, -0.05, 0.32), Vector3.ZERO],
]


## Sits them down on a bench (or anything `h` metres high) that is behind where they stand now: they stay put, facing
## the way they face, and only their head turns to whoever comes.
func seat_on(h: float) -> void:
	seat_h = h
	minds = false
	routine = []
	_rest_yaw = rotation.y
	_pose()


## Sitting: hips down and back over the seat, thighs level, shins down to the ground, hands in the lap.
func _pose_seated() -> void:
	var m: Dictionary = _m
	var sc: float = m["scale"]
	var leg: float = m["leg"]
	var body: float = m["body"]
	var t: float = _t + _seed
	var breath: float = sin(t * 1.7)
	var stoop: float = style["stoop"]
	var thigh: float = FolkMesh.THIGH * leg
	var hips := Vector3(0.0, (seat_h + 0.075) / sc, -0.27 / sc)
	var hb := Basis.from_euler(Vector3(-0.10, 0.0, 0.0))             # (the seat tips the pelvis back a little)
	var cb: Basis = hb * Basis.from_euler(Vector3(0.18 + stoop * 0.6 + 0.010 * breath + 0.02 * _gest * sin(t * 1.3), 0.05 * _look_yaw, 0.0))
	var chest: Vector3 = hips + hb * Vector3(0, FolkMesh.CHEST_Y * body, 0)
	_skel.set_bone_pose_position(FolkMesh.HIPS, hips)
	_skel.set_bone_pose_rotation(FolkMesh.HIPS, hb.get_rotation_quaternion())
	_skel.set_bone_pose_rotation(FolkMesh.CHEST, (hb.inverse() * cb).get_rotation_quaternion())
	var nod: float = _gest * (0.05 * sin(t * 2.9) + 0.03 * sin(t * 4.7))
	var hd := Basis.from_euler(Vector3(_look_pitch + nod + 0.012 * sin(t * 0.7) - 0.10, _look_yaw + 0.05 * sin(t * 0.31) * (1.0 - _gest), 0.035 * sin(t * 0.53)))
	if _head.rotation != Vector3.ZERO:
		hd = Basis.from_euler(_head.rotation)
	_skel.set_bone_pose_rotation(FolkMesh.HEAD, (cb.inverse() * hd).get_rotation_quaternion())
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var b: int = FolkMesh.LEG_L + i * 3
		var at: Vector3 = _j[b + 2]
		var top: Vector3 = hips + hb * (_j[b] - _j[FolkMesh.HIPS])
		var foot := Vector3(at.x * 1.25, at.y, hips.z + thigh * (0.93 if i == 0 else 0.86))
		var knee: Vector3 = _bend(top, foot, thigh, FolkMesh.SHIN * leg, Vector3(sx * 0.12, 0.6, 1))
		var side := Vector3(cos(sx * 0.10), 0, -sin(sx * 0.10))
		var tb: Basis = _aim(knee - top, side)
		var sb: Basis = _aim(foot - knee, side)
		_skel.set_bone_pose_rotation(b, (hb.inverse() * tb).get_rotation_quaternion())
		_skel.set_bone_pose_rotation(b + 1, (tb.inverse() * sb).get_rotation_quaternion())
		_skel.set_bone_pose_rotation(b + 2, (sb.inverse() * Basis.from_euler(Vector3(0, sx * 0.10, 0))).get_rotation_quaternion())
	if style["staff"] or style["stick"]:         # it leans on her knee, its foot out to the side
		var tip: float = 0.22
		var grip := Vector3(-float(m["arm_x"]) - 0.10, _j[FolkMesh.PROP].y * cos(tip), hips.z + thigh * 0.80)
		_skel.set_bone_pose_position(FolkMesh.PROP, grip)
		_skel.set_bone_pose_rotation(FolkMesh.PROP, Quaternion(Vector3.BACK, tip))
	var ua: float = FolkMesh.UPPER * float(m["arm"])
	var fa: float = FolkMesh.FORE * float(m["arm"])
	for i2 in 2:
		var sx2: float = 1.0 if i2 == 0 else -1.0
		var b2: int = FolkMesh.ARM_L + i2 * 2
		var sh: Vector3 = chest + cb * (_j[b2] - _j[FolkMesh.CHEST])
		# one hand over the other in her lap, on her thighs
		var wrist := Vector3(sx2 * 0.045 + 0.02, hips.y + 0.13 + (0.012 if i2 == 0 else 0.0), hips.z + thigh * (0.52 if i2 == 0 else 0.46))
		var pole := Vector3(sx2 * 0.8, -0.3, -0.6)
		if _gest > 0.0:                  # a hand lifts a little off her lap as she talks
			var k: float = _gest * smoothstep(0.0, 0.3, sin(t / 2.3 * PI) * 0.5 + 0.5) * (1.0 if i2 == int(_seed) % 2 else 0.0)
			wrist += Vector3(sx2 * 0.05, 0.10, 0.06) * k
		var elbow: Vector3 = _bend(sh, wrist, ua, fa, pole)
		var ab: Basis = _aim(elbow - sh, Vector3.RIGHT)
		var fb: Basis = _aim(wrist - elbow, Vector3.RIGHT)
		_skel.set_bone_pose_rotation(b2, (cb.inverse() * ab).get_rotation_quaternion())
		_skel.set_bone_pose_rotation(b2 + 1, (ab.inverse() * fb).get_rotation_quaternion())


func _pose() -> void:
	if seat_h > 0.0:
		_pose_seated()
		return
	var m: Dictionary = _m
	var hip: float = m["hip"]
	var body: float = m["body"]
	var leg: float = m["leg"]
	var small: bool = tall < 1.4
	var w: float = _go
	var t: float = _t + _seed
	var ph: float = _stride * (1.45 if small else 1.0)
	var s: float = sin(ph)
	# the weight goes from one foot to the other every few seconds
	var lean: float = smoothstep(-0.35, 0.35, sin(t * 0.42) + 0.35 * sin(t * 0.93)) * 2.0 - 1.0
	lean *= 1.0 - w
	var breath: float = sin(t * (1.7 if not small else 2.3))
	var stoop: float = style["stoop"]
	var hips := Vector3(lean * 0.022 + 0.012 * s * w, hip - 0.010 - 0.022 * w - 0.10 * stoop + 0.012 * absf(cos(ph)) * w - 0.004 * absf(lean), 0.0)
	var hb := Basis.from_euler(Vector3(0.03 * w, 0.09 * s * w, lean * 0.030 + 0.025 * s * w))
	var cb: Basis = hb * Basis.from_euler(Vector3(stoop + 0.035 * w + 0.010 * breath + 0.02 * _gest * sin(t * 1.3), -0.17 * s * w + 0.05 * _look_yaw * (1.0 - w) + 0.04 * _gest * sin(t * 1.1), -lean * 0.045 - 0.030 * s * w))
	var chest: Vector3 = hips + hb * Vector3(0, FolkMesh.CHEST_Y * body, 0)
	_skel.set_bone_pose_position(FolkMesh.HIPS, hips)
	_skel.set_bone_pose_rotation(FolkMesh.HIPS, hb.get_rotation_quaternion())
	_skel.set_bone_pose_rotation(FolkMesh.CHEST, (hb.inverse() * cb).get_rotation_quaternion())
	# the head: level, whatever the back does, and toward what they look at
	var nod: float = _gest * (0.05 * sin(t * 2.9) + 0.03 * sin(t * 4.7))
	var hd := Basis.from_euler(Vector3(_look_pitch + nod + 0.012 * sin(t * 0.7) + stoop * 0.25, _look_yaw + 0.05 * sin(t * 0.31) * (1.0 - _gest), 0.035 * sin(t * 0.53) - lean * 0.02 + _gest * 0.04 * sin(t * 1.7)))
	if _head.rotation != Vector3.ZERO:
		hd = Basis.from_euler(_head.rotation) * Basis.from_euler(Vector3(stoop * 0.2, 0, 0))
	_skel.set_bone_pose_rotation(FolkMesh.HEAD, (cb.inverse() * hd).get_rotation_quaternion())
	# legs: the feet are put down where they are to be, and stay there
	var reach: float = 0.314 * (0.69 if small else 1.0) / float(m["scale"])
	for i in 2:
		var sx: float = 1.0 if i == 0 else -1.0
		var b: int = FolkMesh.LEG_L + i * 3
		var at: Vector3 = _j[b + 2]
		var u: float = fposmod(ph / TAU + (0.25 if i == 0 else 0.75), 1.0)
		var step := Vector3(at.x * 0.82, at.y, 0.0)
		var toe := 0.0
		if u < 0.5:
			var v: float = u * 2.0
			step.z = lerpf(reach, -reach, v)
			toe = 0.40 * smoothstep(0.70, 1.0, v) - 0.16 * smoothstep(0.16, 0.0, v)
			step.y += 0.055 * leg * smoothstep(0.70, 1.0, v)
		else:
			var v2: float = (u - 0.5) * 2.0
			step.z = lerpf(-reach, reach, smoothstep(0.0, 1.0, v2) * 0.55 + v2 * 0.45)
			toe = lerpf(0.40, -0.16, smoothstep(0.0, 0.85, v2))
			step.y += leg * (0.055 * (1.0 - v2) + 0.075 * sin(v2 * PI))
		var still := Vector3(at.x * 1.10, at.y, (0.028 if (i == 0) == (int(_seed * 3.0) % 2 == 0) else -0.018) * leg)
		if _turning > 0.0:            # little steps on the spot, to come round
			still.y += 0.030 * _turning * maxf(0.0, sin(t * 11.0 + i * PI)) * leg
		var foot: Vector3 = still.lerp(step, w)
		toe *= w
		var out: float = sx * lerpf(0.16, 0.05, w)
		var top: Vector3 = hips + hb * (_j[b] - _j[FolkMesh.HIPS])
		var knee: Vector3 = _bend(top, foot, FolkMesh.THIGH * leg, FolkMesh.SHIN * leg, Vector3(sx * 0.10, 0, 1))
		var side := Vector3(cos(out), 0, -sin(out))
		var tb: Basis = _aim(knee - top, side)
		var sb: Basis = _aim(foot - knee, side)
		_skel.set_bone_pose_rotation(b, (hb.inverse() * tb).get_rotation_quaternion())
		_skel.set_bone_pose_rotation(b + 1, (tb.inverse() * sb).get_rotation_quaternion())
		_skel.set_bone_pose_rotation(b + 2, (sb.inverse() * Basis.from_euler(Vector3(toe, out, 0))).get_rotation_quaternion())
	# arms
	var ua: float = FolkMesh.UPPER * float(m["arm"])
	var fa: float = FolkMesh.FORE * float(m["arm"])
	var holds: int = 0 if style["basket"] else 1 if style["staff"] or style["stick"] else -1
	var beat: float = t / 2.3
	var which: int = int(beat) % SAYS.size()
	var now: float = smoothstep(0.0, 0.22, fposmod(beat, 1.0)) * (1.0 - smoothstep(0.78, 1.0, fposmod(beat, 1.0)))
	for i2 in 2:
		var sx2: float = 1.0 if i2 == 0 else -1.0
		var b2: int = FolkMesh.ARM_L + i2 * 2
		var sh: Vector3 = chest + cb * (_j[b2] - _j[FolkMesh.CHEST])
		var rest: Array = _rest_hand(i2)
		# (hands rest on the body, so they go where it goes)
		var wrist: Vector3 = hips + cb * ((rest[0] as Vector3) - _j[FolkMesh.HIPS])
		var pole: Vector3 = rest[1]
		if i2 == holds:
			var grip: Vector3 = _j[FolkMesh.PROP]
			if holds == 1:
				var lift: float = maxf(0.0, sin(ph + 0.6)) * w
				grip += Vector3(0, 0.05 * lift, 0.11 * sin(ph - 0.9) * w)
				wrist = grip + Vector3(0.012, -0.006, -0.082 * float(m["hand"]))
				pole = Vector3(-0.5, -1.0, -0.4)
			else:
				grip = hips + (grip - _j[FolkMesh.HIPS]) + Vector3(0, 0, 0.05 * s * w)
				wrist = grip + Vector3(0, 0.074 * float(m["hand"]), 0)
				pole = Vector3(0.6, 0, -1)
			_skel.set_bone_pose_position(FolkMesh.PROP, grip)
			if holds == 0:
				_skel.set_bone_pose_rotation(FolkMesh.PROP, Quaternion(Vector3.RIGHT, -0.10 * s * w) * Quaternion(Vector3.UP, PI * 0.5))
			else:
				_skel.set_bone_pose_rotation(FolkMesh.PROP, Quaternion(Vector3.RIGHT, 0.10 * sin(ph - 0.9) * w))
		else:
			var swing: float = -s * sx2
			var down := Vector3(sh.x + sx2 * 0.055, sh.y - (ua + fa) * (0.945 - 0.05 * absf(swing)), sh.z + 0.05 + 0.17 * swing * leg)
			wrist = wrist.lerp(down, w)
			pole = pole.lerp(Vector3(sx2 * 0.30, 0, -1), w)
			var g: Vector3 = SAYS[which][0 if i2 != int(_seed) % 2 or holds >= 0 else 1]
			if g != Vector3.ZERO and _gest > 0.0:
				var to: Vector3 = sh + Vector3(sx2 * g.x + 0.012 * sin(t * 3.1 + i2), g.y + 0.018 * sin(t * 4.3 + i2), g.z + 0.015 * sin(t * 2.7)) * float(m["arm"])
				var k: float = now * _gest * (1.0 - w)
				wrist = wrist.lerp(to, k) + Vector3(0, 0, 0.09 * sin(k * PI))
				pole = pole.lerp(Vector3(sx2 * 0.7, -0.8, -0.5), k)
		var elbow: Vector3 = _bend(sh, wrist, ua, fa, pole)
		var up: Vector3 = Vector3.RIGHT
		var ab: Basis = _aim(elbow - sh, up)
		var fb: Basis = _aim(wrist - elbow, up)
		_skel.set_bone_pose_rotation(b2, (cb.inverse() * ab).get_rotation_quaternion())
		_skel.set_bone_pose_rotation(b2 + 1, (ab.inverse() * fb).get_rotation_quaternion())


## Turns head and eyes, opens the mouth, shuts the eyes now and then.
func _alive(delta: float, ember: Node3D, dist: float, near: bool) -> void:
	var speaks: bool = _speaker == get_instance_id() and GameState.message_text != ""
	if speaks:
		if GameState.message_text.length() != _say_n:
			_say_n = GameState.message_text.length()
			_say_t = 0.0
		_say_t += delta
		speaks = not GameState.message_text.begins_with("Flick") and _say_t < 0.6 + _say_n * 0.062
	_gest = move_toward(_gest, 1.0 if speaks else 0.0, delta * 2.5)
	var yaw := 0.0
	var pitch := 0.0
	if near and ember:
		var d: Vector3 = ember.global_position - global_position
		yaw = clampf(wrapf(atan2(d.x, d.z) - rotation.y, -PI, PI), -1.05, 1.05)
		pitch = clampf(atan2(tall * 0.93 - 1.62 - d.y, maxf(0.6, Vector2(d.x, d.z).length())), -0.55, 0.45)
	else:                              # a look round, now and then
		var g: float = _t * 0.21 + _seed
		yaw = 0.55 * (smoothstep(0.35, 0.60, sin(g * 2.0)) - smoothstep(0.35, 0.60, sin(g * 1.37 + 2.0))) * (1.0 - _go)
	_look_yaw = lerpf(_look_yaw, yaw, 1.0 - exp(-5.0 * delta))
	_look_pitch = lerpf(_look_pitch, pitch, 1.0 - exp(-5.0 * delta))
	if dist > 16.0:
		return
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(1.6, 5.0) if randf() > 0.15 else 0.28
	var shut: float = clampf(1.0 - absf(_blink - 0.09) / 0.09, 0.0, 1.0) if _blink < 0.18 else 0.0
	if shut != _shut:
		_shut = shut
		_mat.set_shader_parameter("blink", shut)
	var jaw: float = _gest * clampf(0.45 + 0.55 * sin(_t * 17.0) * sin(_t * 7.3 + 1.0) + 0.25 * sin(_t * 23.0), 0.0, 1.0) if speaks else 0.0
	if jaw != _jaw:
		_jaw = jaw
		_mat.set_shader_parameter("jaw", jaw)


func _ready() -> void:
	_rest_yaw = rotation.y
	Trade.dress(self)
	# arrive already where the hour says (nobody should be caught walking home at noon)
	if not routine.is_empty():
		var at: Vector2 = spot_at(GameState.time_of_day)
		position.x = at.x
		position.z = at.y
		var host: Node = get_parent()
		if host and host.has_method("height_at"):
			position.y = host.height_at(at.x, at.y)
		_wander_to = at


## What the button says when she stands by this one ("Talk", unless there is more to it: a shop).
func prompt(words: String) -> void:
	if _inter:
		_inter.prompt = words


func talk() -> void:
	_talk()


func _talk() -> void:
	_speaker = get_instance_id()
	if Trade.meet(self):
		return
	if lead.is_valid():
		var first: String = lead.call()
		if first != "":
			if first.strip_edges() != "":       # " " = the errand has already said its piece
				GameState.show_message(first)
			return
	var entry: Variant = lines[_line]
	_line = mini(_line + 1, lines.size() - 1)
	heard += 1
	# a line may be plain text, or a Callable that returns the text (so it can react to progress)
	var text: String = AfterWords.instead(self, entry.call() if entry is Callable else str(entry))
	if text != "":
		GameState.show_message(text)


## Where the routine says this villager should be at the given hour.
func spot_at(hour: float) -> Vector2:
	var e: Array = routine[routine.size() - 1]
	for r: Array in routine:
		if float(r[0]) <= hour:
			e = r
	return e[1]


func _set_inside(v: bool) -> void:
	if inside == v:
		return
	inside = v
	visible = not v
	_shape.disabled = v
	if _inter:
		_inter.enabled = not v


## The way to go to get past whatever stands in the way: a stall, a cart, somebody else. Keeps to one side until it is
## past. After ten seconds of that it gives up and walks straight on, so nobody is ever late for good.
func _round_things(dir: Vector2, far: float, delta: float) -> Vector2:
	_push_on = maxf(0.0, _push_on - delta)
	if _push_on > 0.0:
		return dir
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from: Vector3 = global_position + Vector3(0, 0.6, 0)
	var turns: Array[float] = [0.0, 0.45, 0.9, 1.35, 1.8, 2.3, -0.45, -0.9, -1.35, -1.8]
	for t: float in turns:
		var way: Vector2 = dir.rotated(t * _side)
		var ahead := Vector3(way.x, 0, way.y)
		var free := true
		for off: float in [-0.3, 0.3]:             # (as wide as she is, not a line)
			var o: Vector3 = from + Vector3(-way.y, 0, way.x) * off
			var q := PhysicsRayQueryParameters3D.create(o, o + ahead * minf(1.0, far + 0.3), 1, [get_rid()])
			var hit: Dictionary = space.intersect_ray(q)
			if not hit.is_empty() and absf((hit["normal"] as Vector3).y) < 0.5 and not hit["collider"] is EmberPlayer:
				free = false
				break
		if free:
			if t == 0.0:
				_round_t = maxf(0.0, _round_t - delta)
			else:
				_round_t += delta
				if t < 0.0:
					_side = -_side
				if wander_radius > 0.0 and _round_t > 1.0:
					_wander_t = 0.0                # (a child at play simply runs somewhere else)
			if _round_t > 10.0:
				_round_t = 0.0
				_push_on = 3.0
			return way
	_push_on = 1.0
	return dir


func _process(delta: float) -> void:
	_t += delta
	var ember: Node3D = get_tree().get_first_node_in_group("player")
	var dist: float = ember.global_position.distance_to(global_position) if ember else 1000.0
	# far-off villagers who have nowhere to be are left standing (they are checked again every half second)
	if dist > 60.0 and not walking and _head.rotation == _head_was:
		_idle -= delta
		if _idle > 0.0:
			return
		_idle = 0.5
	var near: bool = dist < 5.5
	walking = false
	if not routine.is_empty():
		var goal: Vector2 = spot_at(GameState.time_of_day)
		var night: bool = GameState.is_night()
		if wander_radius > 0.0 and not night:
			_wander_t -= delta
			if _wander_t <= 0.0:
				_wander_t = randf_range(0.8, 2.2)
				var a: float = randf() * TAU
				_wander_to = goal + Vector2(sin(a), cos(a)) * randf_range(0.3, 1.0) * wander_radius
				if dist < 45.0:
					var ball := SphereShape3D.new()
					ball.radius = 0.4
					var look := PhysicsShapeQueryParameters3D.new()
					look.shape = ball
					look.transform = Transform3D(Basis.IDENTITY, Vector3(_wander_to.x, global_position.y + 0.9, _wander_to.y))
					look.collision_mask = 1
					look.exclude = [get_rid()]
					if not get_world_3d().direct_space_state.intersect_shape(look, 1).is_empty():
						_wander_to = Vector2(position.x, position.z)
						_wander_t = 0.1
			goal = _wander_to
		var here := Vector2(position.x, position.z)
		var to: Vector2 = goal - here
		if inside and not (indoors_at_night and night):
			_set_inside(false)
		if to.length() > 0.25 and not inside:
			var chatting: bool = near and ember.global_position.distance_to(global_position) < 2.4 and wander_radius <= 0.0
			if not chatting:
				walking = true
				var pace: float = speed * (2.3 if wander_radius > 0.0 else 1.0)
				var dir: Vector2 = to.normalized()
				if dist < 45.0:
					dir = _round_things(dir, to.length(), delta)
				var step: Vector2 = dir * minf(pace * delta, to.length())
				position.x += step.x
				position.z += step.y
				var host: Node = get_parent()
				if host and host.has_method("height_at"):
					position.y = host.height_at(position.x, position.z)
				_rest_yaw = atan2(dir.x, dir.y)
				_stride += delta * pace * 5.0
		elif indoors_at_night and night and wander_radius <= 0.0:
			_set_inside(true)
		elif indoors_at_night and night and to.length() <= 0.25:
			_set_inside(true)
	_on_foot = maxf(0.0, _on_foot - delta)
	var moves: bool = walking or _on_foot > 0.0
	_go = move_toward(_go, 1.0 if moves else 0.0, delta * 4.0)
	if walking:
		rotation.y = lerp_angle(rotation.y, _rest_yaw, 1.0 - exp(-8.0 * delta))
	elif _on_foot <= 0.0:
		var want: float = _rest_yaw
		if near and minds:
			var to3: Vector3 = ember.global_position - global_position
			want = atan2(to3.x, to3.z)
		var off: float = absf(angle_difference(rotation.y, want))
		_turning = move_toward(_turning, 1.0 if off > 0.12 else 0.0, delta * 5.0)
		rotation.y = lerp_angle(rotation.y, want, 1.0 - exp(-4.0 * delta))
	_alive(delta, ember, dist, near)
	# the further off, the less often they are moved
	_owed += delta
	if not is_visible_in_tree():
		return
	if _head.rotation == _head_was and _owed < (0.0 if dist < 14.0 else 0.03 if dist < 26.0 else 0.07 if dist < 45.0 or moves else 0.4):
		return
	_owed = 0.0
	_head_was = _head.rotation
	_pose()
