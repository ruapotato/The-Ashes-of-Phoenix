class_name FaceMesh
extends RefCounted
## Human heads. A head is one skin from the crown to the foot of the neck, given by how far out it is at a bearing `a`
## (0 = straight ahead, toward +X) and a height `y`; every feature is worked into that: brow, sockets, cheekbones, nose,
## lips, jaw, the cords of the neck. Eyes are balls set into the sockets, with lids that lie on them and can close.
## Metres, in face space: the origin in the middle of the skull, looking along +Z, the crown at y = 0.146.
## Used for the townspeople (FolkMesh) and for Ember (EmberModel).
##
## All shaping is done on one "master" face; a kind (KINDS) says how somebody's differs from it, and last of all moves its
## heights up or down ("y"), so that a child's eyes sit lower and a long face is long.
##
## What the vertices carry besides (UV2.x is the place in the palette, as in FolkMesh):
##   FACE  UV = (how much lip, how far it follows the jaw), COLOR = tint, COLOR.a = where a beard would grow
##   LID   UV = how far it goes along and out of the skin when the eye shuts, COLOR = tint
##   LASH  the same, in the lashes' colour
##   EYE   UV = place on the eyeball in its radii from the middle of the iris, COLOR.b = light left under the lid

enum { FACE = 16, LID = 17, LASH = 18 }

const EYE_Y := 0.010
const CHIN_Y := -0.104
const MOUTH_Y := -0.0580
const BALL := 0.0200              # radius of an eyeball (a little more than life, so that it fills the opening)
const LID_T := 0.0013             # how thick a lid is

## skull, zyg, jaw, chin: how wide the head is at the temples, cheekbones, jaw angles, chin. front: how deep the face is.
## nose: [length, width, how far out, tip up]; hump: on its bridge. eye: [width, upper, lower opening, tilt, how far apart].
## soft: 1 = padded cheeks (a child), -1 = hollow. fat: jowls and a second chin. old: lines. y: where chin, mouth, foot of the
## nose, eyes and brows really are.
const DEFAULT: Dictionary = {"skull": 1.0, "zyg": 1.0, "jaw": 1.0, "chin": 1.0, "chin_out": 0.0, "square": 0.0, "front": 0.0, "brow": 0.0, "soft": 0.0, "fat": 0.0,
	"nose": [1.0, 1.0, 1.0, 0.0], "hump": 0.0, "lips": 1.0, "mouth": 0.0232, "eye": [1.0, 1.0, 1.0, 0.0012, 1.0], "eye_in": 0.0, "old": 0.0, "neck": 1.0, "throat": 0.0, "ear": 1.0, "flare": 1.0, "foot": -1.0,
	"y": [-0.104, -0.058, -0.036, 0.010, 0.033]}
const KINDS: Dictionary = {
	"man": {"jaw": 1.08, "chin": 1.16, "square": 0.7, "brow": 0.85, "nose": [1.03, 1.10, 1.10, -0.1], "lips": 0.78, "mouth": 0.0245, "eye": [0.96, 0.80, 0.90, 0.0004, 1.0], "eye_in": 0.0012, "neck": 1.32, "throat": 1.0, "chin_out": 0.002, "ear": 1.06},
	"youth": {"jaw": 1.02, "chin": 1.05, "square": 0.35, "brow": 0.45, "nose": [0.98, 0.98, 1.02, 0.15], "lips": 0.88, "mouth": 0.0236, "eye": [0.98, 0.90, 0.95, 0.0008, 1.0], "eye_in": 0.0005, "neck": 1.16, "throat": 0.7, "ear": 1.08},
	"broad": {"skull": 1.03, "zyg": 1.05, "jaw": 1.18, "chin": 1.26, "square": 0.9, "brow": 1.0, "soft": 0.35, "fat": 0.45, "nose": [0.98, 1.32, 1.08, 0.1], "lips": 0.85, "mouth": 0.0255, "eye": [0.92, 0.74, 0.88, 0.0, 1.03], "eye_in": 0.0014, "neck": 1.46, "throat": 0.3, "ear": 1.08, "y": [-0.102, -0.057, -0.036, 0.010, 0.032]},
	"lean": {"skull": 0.98, "zyg": 0.98, "jaw": 0.97, "chin": 1.02, "square": 0.4, "brow": 0.8, "soft": -0.8, "nose": [1.08, 0.94, 1.24, -0.2], "hump": 0.7, "lips": 0.66, "mouth": 0.0240, "eye": [0.95, 0.78, 0.88, 0.0008, 0.98], "eye_in": 0.0018, "neck": 1.17, "throat": 1.5, "ear": 1.08, "y": [-0.107, -0.060, -0.037, 0.010, 0.032]},
	"rugged": {"skull": 1.0, "zyg": 1.04, "jaw": 1.12, "chin": 1.22, "square": 1.0, "brow": 1.35, "soft": -0.3, "nose": [1.06, 1.20, 1.18, -0.2], "hump": 1.0, "lips": 0.70, "mouth": 0.0250, "eye": [0.94, 0.70, 0.88, 0.0, 1.0], "eye_in": 0.0020, "old": 0.35, "neck": 1.42, "throat": 1.0, "chin_out": 0.003, "ear": 1.08},
	"woman": {"jaw": 0.96, "nose": [0.96, 0.90, 0.92, 0.25]},
	"round": {"skull": 1.02, "zyg": 1.07, "jaw": 1.17, "chin": 1.14, "soft": 1.0, "fat": 0.7, "nose": [0.93, 1.08, 0.88, 0.4], "lips": 1.05, "eye": [1.0, 0.96, 1.0, 0.0010, 1.02], "neck": 1.16, "y": [-0.099, -0.057, -0.0355, 0.009, 0.0325]},
	"long": {"skull": 0.97, "zyg": 0.96, "jaw": 0.93, "chin": 0.95, "soft": -0.4, "nose": [1.04, 0.88, 1.04, 0.0], "hump": 0.35, "lips": 0.95, "eye": [1.0, 0.96, 0.95, 0.0020, 0.98], "neck": 0.94, "y": [-0.108, -0.061, -0.0375, 0.010, 0.034]},
	"strong": {"zyg": 1.03, "jaw": 1.06, "chin": 1.06, "square": 0.25, "brow": 0.2, "soft": 0.1, "nose": [0.98, 0.98, 1.0, 0.1], "lips": 0.98, "mouth": 0.0240, "eye": [1.02, 0.94, 0.97, 0.0014, 1.0], "eye_in": 0.0003, "neck": 1.12, "chin_out": 0.001, "y": [-0.103, -0.0585, -0.0365, 0.010, 0.0325]},
	"fine": {"skull": 0.98, "jaw": 0.90, "chin": 0.88, "zyg": 1.0, "nose": [0.92, 0.84, 0.88, 0.5], "lips": 1.05, "mouth": 0.0218, "eye": [1.03, 1.05, 1.0, 0.0018, 1.0], "neck": 0.94, "y": [-0.102, -0.058, -0.036, 0.009, 0.0335]},
	"old_man": {"jaw": 1.03, "chin": 1.12, "square": 0.4, "brow": 1.2, "soft": -0.9, "fat": 0.25, "nose": [1.12, 1.24, 1.24, -0.5], "hump": 0.8, "lips": 0.45, "mouth": 0.0245, "eye": [0.92, 0.66, 0.84, -0.0010, 1.0], "eye_in": 0.0022, "old": 1.0, "neck": 1.14, "throat": 1.4, "ear": 1.24},
	"old_broad": {"skull": 1.02, "zyg": 1.05, "jaw": 1.17, "chin": 1.24, "square": 0.6, "brow": 1.0, "soft": 0.1, "fat": 1.0, "nose": [1.06, 1.45, 1.20, -0.2], "lips": 0.55, "mouth": 0.0255, "eye": [0.90, 0.64, 0.84, -0.0012, 1.03], "eye_in": 0.0016, "old": 0.85, "neck": 1.38, "ear": 1.24, "y": [-0.102, -0.057, -0.036, 0.010, 0.032]},
	"old_woman": {"jaw": 1.0, "chin": 1.0, "brow": 0.2, "soft": -0.2, "fat": 0.6, "nose": [1.04, 1.06, 1.04, -0.2], "lips": 0.55, "mouth": 0.0225, "eye": [0.95, 0.76, 0.86, -0.0006, 1.0], "eye_in": 0.0012, "old": 0.85, "neck": 0.98, "ear": 1.12},
	"old_thin": {"skull": 0.98, "zyg": 1.0, "jaw": 0.93, "chin": 0.95, "brow": 0.35, "soft": -1.0, "nose": [1.10, 0.94, 1.18, -0.35], "hump": 0.7, "lips": 0.48, "mouth": 0.0225, "eye": [0.95, 0.72, 0.86, 0.0002, 0.98], "eye_in": 0.0020, "old": 1.0, "neck": 0.92, "ear": 1.14, "y": [-0.106, -0.060, -0.037, 0.010, 0.032]},
	"child": {"skull": 1.07, "zyg": 1.05, "jaw": 1.07, "chin": 1.0, "chin_out": -0.002, "front": -0.001, "soft": 1.05, "fat": 0.15, "nose": [0.82, 0.92, 0.70, 0.9], "lips": 0.95, "mouth": 0.0200, "eye": [1.14, 1.30, 1.12, 0.0008, 1.04], "eye_in": -0.0008, "neck": 0.90, "ear": 1.06, "y": [-0.093, -0.0560, -0.0370, 0.0005, 0.0255]},
	"tot": {"skull": 1.10, "zyg": 1.09, "jaw": 1.13, "chin": 1.04, "chin_out": -0.003, "front": -0.002, "soft": 1.35, "fat": 0.3, "nose": [0.76, 0.92, 0.60, 1.0], "lips": 1.0, "mouth": 0.0192, "eye": [1.20, 1.40, 1.14, 0.0008, 1.06], "eye_in": -0.0010, "neck": 0.88, "ear": 1.08, "y": [-0.090, -0.0555, -0.0375, -0.0030, 0.0225]},
	"ember": {"zyg": 1.02, "jaw": 0.98, "chin": 0.95, "square": 0.0, "brow": 0.05, "soft": 0.42, "nose": [0.92, 0.85, 0.90, 0.6], "lips": 1.10, "mouth": 0.0216, "eye": [1.13, 1.15, 1.06, 0.0022, 1.0], "eye_in": -0.0004, "neck": 0.98, "flare": 0.35, "foot": -0.166, "y": [-0.0985, -0.0570, -0.0362, 0.0070, 0.0318]},
}

# the heads' own measures: [height, ...], heights rising
const FRONT := [[-0.110, 0.0740], [-0.104, 0.0840], [-0.097, 0.0900], [-0.088, 0.0920], [-0.077, 0.0912], [-0.068, 0.0932], [-0.056, 0.0960], [-0.044, 0.0965], [-0.034, 0.0955], [-0.020, 0.0940], [-0.005, 0.0930], [0.012, 0.0935], [0.024, 0.0965], [0.036, 0.0990], [0.046, 0.0995]]
const WIDE := [[-0.110, 0.0240], [-0.104, 0.0300], [-0.095, 0.0385], [-0.085, 0.0462], [-0.070, 0.0555], [-0.055, 0.0635], [-0.040, 0.0695], [-0.020, 0.0750], [0.0, 0.0785], [0.018, 0.0808], [0.032, 0.0824], [0.046, 0.0830]]
const BACK := [[-0.110, 0.0580], [-0.070, 0.0680], [-0.050, 0.0790], [-0.030, 0.0910], [-0.005, 0.1030], [0.018, 0.1090], [0.034, 0.1110], [0.046, 0.1115]]
const JAWLINE := [[0.0, -0.1040], [0.25, -0.1040], [0.50, -0.1000], [0.80, -0.0890], [1.10, -0.0790], [1.32, -0.0690], [1.50, -0.0540], [1.68, -0.0420], [1.95, -0.0450], [2.4, -0.0520], [3.2, -0.0540]]
const JAWSOFT := [[0.0, 0.0065], [0.6, 0.0085], [1.1, 0.0190], [1.5, 0.0250], [2.0, 0.0240], [3.2, 0.0280]]
const RIDGE := [[-0.0410, 0.0], [-0.0385, 0.0036], [-0.0360, 0.0110], [-0.0332, 0.0175], [-0.0300, 0.0210], [-0.0260, 0.0216], [-0.0180, 0.0184], [-0.0060, 0.0128], [0.0040, 0.0084], [0.0130, 0.0056], [0.0210, 0.0040], [0.0300, 0.0018], [0.0400, 0.0]]
const RIDGE_IN := [[-0.040, 0.0010], [-0.030, 0.0012], [-0.020, 0.0018], [-0.005, 0.0028], [0.010, 0.0024], [0.040, 0.0040]]
const RIDGE_OUT := [[-0.040, 0.0125], [-0.030, 0.0125], [-0.020, 0.0112], [-0.005, 0.0100], [0.010, 0.0100], [0.022, 0.0130], [0.040, 0.0200]]

const ROWS: Array[float] = [-0.225, -0.195, -0.165, -0.142, -0.127, -0.119, -0.1145, -0.1108, -0.1075, -0.1040, -0.1000, -0.0950, -0.0890, -0.0830,
	-0.0775, -0.0735, -0.0705, -0.0680, -0.0658, -0.0636, -0.0614, -0.0597, -0.0580,
	-0.0565, -0.0550, -0.0533, -0.0515, -0.0495, -0.0470, -0.0445, -0.0420,
	-0.0400, -0.0382, -0.0366, -0.0350, -0.0332, -0.0312, -0.0288, -0.0260, -0.0225, -0.0180, -0.0130, -0.0080, -0.0030, 0.0020, 0.0070, 0.0120, 0.0170, 0.0220, 0.0270, 0.0320, 0.0375, 0.0450, 0.0560, 0.0700, 0.0860, 0.1020, 0.1160, 0.1275, 0.1365, 0.1425, 0.1453]
const LIP_ROW := 22                 # the row that runs along the mouth
const SPLIT_LO := 13                # the rows between which the mouth is a piece of its own (it differs with the mood)
const SPLIT_HI := 30
const COLS: Array[float] = [0.0, 0.020, 0.040, 0.060, 0.081, 0.103, 0.126, 0.150, 0.176, 0.204, 0.234, 0.268, 0.305, 0.345, 0.390, 0.440, 0.495, 0.560, 0.640, 0.730, 0.820, 0.910, 1.000, 1.090, 1.180, 1.270, 1.360, 1.460, 1.600, 1.760, 1.980, 2.230, 2.500, 2.800, PI]
const SPLIT_A := 17                 # ...and the column out to which


static func gauss(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x * x) / (sx * sx) - (y * y) / (sy * sy))


## A smooth line through [x, value] points.
static func curve(keys: Array, x: float) -> float:
	var n: int = keys.size()
	if x <= float(keys[0][0]):
		return keys[0][1]
	if x >= float(keys[n - 1][0]):
		return keys[n - 1][1]
	var i := 0
	while x > float(keys[i + 1][0]):
		i += 1
	var x0: float = keys[i][0]
	var x1: float = keys[i + 1][0]
	var y0: float = keys[i][1]
	var y1: float = keys[i + 1][1]
	var h: float = x1 - x0
	var m0: float = (y1 - float(keys[i - 1][1])) / (x1 - float(keys[i - 1][0])) if i > 0 else (y1 - y0) / h
	var m1: float = (float(keys[i + 2][1]) - y0) / (float(keys[i + 2][0]) - x0) if i + 2 < n else (y1 - y0) / h
	var t: float = (x - x0) / h
	var t2: float = t * t
	var t3: float = t2 * t
	return y0 * (2.0 * t3 - 3.0 * t2 + 1.0) + m0 * h * (t3 - 2.0 * t2 + t) + y1 * (3.0 * t2 - 2.0 * t3) + m1 * h * (t3 - t2)


static var _kinds: Dictionary = {}

## Everything about a kind of face. mood: "smile", "firm", "wry", "small".
static func kind(id: String, mood: String = "firm") -> Dictionary:
	var key: String = id + mood
	if not _kinds.has(key):
		var k: Dictionary = DEFAULT.duplicate()
		k.merge(KINDS[id], true)
		k["id"] = id
		k["mood"] = mood
		var y: Array = k["y"]
		var at: Array = [[-0.40, -0.40 + float(y[0]) - CHIN_Y], [-0.130, -0.130 + float(y[0]) - CHIN_Y], [CHIN_Y, y[0]], [MOUTH_Y, y[1]], [-0.036, y[2]], [EYE_Y, y[3]], [0.033, y[4]], [0.080, 0.080 + (float(y[4]) - 0.033) * 0.45], [0.146, 0.146]]
		k["remap"] = at
		var eye: Array = k["eye"]
		k["ex"] = 0.0345 * float(eye[4])                   # the middle of the opening
		k["ehw"] = 0.0166 * float(eye[0])
		k["ball"] = Vector3(0.0325 * float(eye[4]), EYE_Y, 0.0872 - BALL + float(k["front"]) * 0.8 - float(k["eye_in"]))
		k["half"] = float(k["mouth"]) * (0.94 if mood == "small" else 1.0)
		_kinds[key] = k
	return _kinds[key]


static func high(k: Dictionary, y: float) -> float:
	return curve(k["remap"], y)


## The master height that ends up at y.
static func master(k: Dictionary, y: float) -> float:
	if not k.has("back"):            # (looked up often: a table of it)
		var list := PackedFloat32Array()
		for j in 257:
			var lo := -0.32
			var hi := 0.146
			var to: float = lerpf(-0.30, 0.146, j / 256.0)
			for i in 20:
				var m: float = (lo + hi) * 0.5
				if high(k, m) < to:
					lo = m
				else:
					hi = m
			list.append(lo)
		k["back"] = list
	var t: float = clampf((y + 0.30) / 0.446, 0.0, 1.0) * 256.0
	var n: int = mini(int(t), 255)
	return lerpf(k["back"][n], k["back"][n + 1], t - n)


## The line between the lips.
static func mouth_line(k: Dictionary, x: float) -> float:
	var u: float = clampf(x / float(k["half"]), -1.95, 1.95)
	var up: float = {"smile": 0.0048, "firm": 0.0004, "wry": 0.0018, "small": 0.0028, "ember": 0.0024}[k["mood"]]
	var side: float = 0.0016 if k["mood"] == "wry" else 0.0
	var at_corner: float = smoothstep(1.90, 1.0, absf(u))       # (outside the corners it comes back to level)
	var v: float = clampf(u, -1.0, 1.0)
	return MOUTH_Y - 0.0006 * exp(-pow(u / 0.28, 2.0)) + 0.0004 * exp(-pow((absf(u) - 0.42) / 0.25, 2.0)) * at_corner + (up * v * v + side * v - 0.0008 * float(k["old"]) * v * v) * at_corner


## What depends on the height alone.
static func ring(k: Dictionary, y: float) -> Array:
	var f: float = curve(FRONT, y) + float(k["front"])
	var w: float = curve(WIDE, y)
	var b: float = curve(BACK, y)
	var skull: float = k["skull"]
	var zyg: float = k["zyg"]
	var jaw: float = k["jaw"]
	w *= curve([[-0.104, k["chin"]], [-0.090, (float(k["chin"]) + jaw) * 0.5], [-0.066, jaw], [-0.040, (jaw + zyg) * 0.5], [-0.010, zyg], [0.012, zyg], [0.040, skull]], y)
	b *= lerpf(1.0, skull, 0.5)
	f += float(k["chin_out"]) * gauss(0.0, y + 0.092, 1.0, 0.014)
	if y > 0.046:                 # the dome
		var t: float = (y - 0.046) / 0.100
		f *= pow(maxf(0.0, 1.0 - pow(t, 2.7)), 0.47)
		w *= pow(maxf(0.0, 1.0 - pow(t, 2.4)), 0.48)
		b *= pow(maxf(0.0, 1.0 - pow(t, 2.2)), 0.50)
	var sq: float = k["square"]
	var n: float = curve([[-0.104, 2.0 + 0.45 * sq], [-0.080, 2.0 + 0.30 * sq], [-0.055, 2.0 + 0.20 * sq], [-0.030, 2.10], [0.0, 2.25], [0.040, 2.25], [0.090, 2.0]], y)
	# the neck: an upright oval set a little back, wider toward the shoulders
	var nk: float = k["neck"]
	var flare: float = smoothstep(-0.130, -0.230, y) * float(k["flare"])
	var neck: Array = [0.0425 * nk + 0.040 * flare, 0.0455 * lerpf(1.0, nk, 0.7) + 0.014 * flare, lerpf(-0.0040, -0.0130, smoothstep(-0.20, -0.105, y))]
	# the nose
	var ns: Array = k["nose"]
	var yn: float = (y - 0.020) / float(ns[0]) + 0.020
	yn -= 0.0030 * float(ns[3]) * gauss(0.0, yn + 0.030, 1.0, 0.010)
	var ridge: float = curve(RIDGE, yn) * float(ns[2]) + 0.0026 * float(k["hump"]) * gauss(0.0, yn - 0.001, 1.0, 0.0085)
	return [y, f, w, b, n, neck, ridge, curve(RIDGE_IN, yn) * float(ns[1]), curve(RIDGE_OUT, yn) * lerpf(1.0, float(ns[1]), 0.8), yn]


## How far the skin is from the upright line through the skull, at a bearing. lids: over the eyeball too, as if shut.
static func out(k: Dictionary, r: Array, a: float, lids: bool = true) -> float:
	var y: float = r[0]
	a = wrapf(a, -PI, PI)
	var hand: float = signf(a)              # (nothing but the mouth differs between left and right)
	a = absf(a)
	var s: float = sin(a)
	var c: float = cos(a)
	var deep: float = r[1] if c > 0.0 else r[3]
	var n: float = r[4] if c > 0.0 else 2.1
	var d: float = pow(pow(s / maxf(float(r[2]), 1e-5), n) + pow(absf(c) / maxf(deep, 1e-5), n), -1.0 / n)
	if y > 0.075:
		return d
	var x: float = d * s
	var old: float = k["old"]
	var soft: float = k["soft"]
	var fat: float = k["fat"]
	if c > 0.0:
		d += _face(k, r, x, y, old, soft, fat) + _lips(k, x * hand, y)
	if lids and c > 0.3 and absf(y - EYE_Y) < 0.024:
		var e: Vector3 = k["ball"]
		var rl: float = BALL + LID_T
		var b: float = s * e.x + c * e.z
		var q: float = b * b - (e.x * e.x + e.z * e.z + (y - e.y) * (y - e.y) - rl * rl)
		if q > 0.0:
			d = -SdfMesher.smin(-d, -(b + sqrt(q)), 0.0042)
	# under the jaw the neck takes over
	if y < 0.03:
		var edge: float = curve(JAWLINE, a) - 0.004 * fat * gauss(a - 0.75, 0.0, 0.5, 1.0)
		var h: float = curve(JAWSOFT, a)
		var t: float = smoothstep(edge - 1.7 * h, edge + 0.25 * h, y)
		if t < 1.0:
			d = lerpf(_neck(k, r, a, s, c, y), d, t)
	return d


static func _neck(k: Dictionary, r: Array, a: float, s: float, c: float, y: float) -> float:
	var nk: Array = r[5]
	var rx: float = nk[0]
	var rz: float = nk[1]
	var b: float = 1.0 / sqrt(s * s / (rx * rx) + c * c / (rz * rz)) + float(nk[2]) * c
	# the cords from behind the ears down to the notch between the collar bones
	var t: float = clampf((-0.060 - y) / 0.150, 0.0, 1.0)
	var at: float = lerpf(1.75, 0.20, pow(t, 0.85))
	b += (0.0030 + 0.0016 * absf(minf(float(k["soft"]), 0.0)) + 0.0010 * float(k["old"])) * exp(-pow((a - at) / 0.20, 2.0)) * smoothstep(-0.055, -0.090, y)
	b -= 0.0022 * exp(-pow(a / 0.16, 2.0)) * smoothstep(-0.165, -0.200, y)
	b += 0.0042 * float(k["throat"]) * exp(-pow(a / 0.16, 2.0) - pow((y + 0.146) / 0.010, 2.0))
	b += 0.012 * float(k["fat"]) * exp(-pow(a / 0.75, 2.0)) * gauss(0.0, y + 0.116, 1.0, 0.014)
	return b


static func _face(k: Dictionary, r: Array, x: float, y: float, old: float, soft: float, fat: float) -> float:
	var d := 0.0
	var brow: float = k["brow"]
	# brows: a ridge over each eye, and what is between them
	d += (0.0012 + 0.0040 * brow) * gauss(x - 0.031, y - 0.0315 + 0.10 * absf(x - 0.031), 0.019, 0.0075)
	d += 0.0022 * brow * gauss(x, y - 0.034, 0.012, 0.008)
	d -= 0.0016 * brow * gauss(x, y - 0.056, 0.05, 0.010)
	# sockets, deepest by the nose
	d -= (0.0085 + 0.5 * float(k["eye_in"])) * gauss(x - 0.0330, y - 0.0085, 0.0165, 0.0135)
	d -= 0.0030 * gauss(x - 0.0165, y - 0.0125, 0.0065, 0.0080)
	# temples; cheekbones, and what is under them
	d -= 0.0022 * (1.0 - 0.6 * soft) * gauss(x - 0.071, y - 0.030, 0.014, 0.018)
	d += (0.0030 - 0.0008 * soft) * gauss(x - 0.052, y + 0.014, 0.018, 0.0125)
	d -= maxf(0.0, 0.0016 - 0.0034 * soft) * gauss(x - 0.050, y + 0.046, 0.013, 0.018)
	d += 0.0052 * maxf(0.0, soft) * gauss(x - 0.040, y + 0.040, 0.021, 0.021)
	d += 0.0018 * gauss(x - 0.031, y + 0.024, 0.012, 0.011)
	# the angle of the jaw
	d += 0.0022 * (0.4 + float(k["square"])) * gauss(x - 0.056, y + 0.066, 0.012, 0.013)
	d += 0.0050 * fat * gauss(x - 0.038, y + 0.082, 0.016, 0.013)
	# the mound the mouth sits on, and the fold from the nose past it
	d += 0.0020 * gauss(x, y + 0.055, 0.023, 0.019)
	if y < -0.022 and y > -0.092:
		var t: float = (-0.028 - y) / 0.040
		var fx: float = lerpf(0.0185, 0.0325, clampf(t, 0.0, 1.4))
		var on: float = smoothstep(-0.15, 0.10, t) * (1.0 - smoothstep(0.55, 1.05, t))
		d -= (0.0007 + 0.0017 * old + 0.0004 * maxf(0.0, soft)) * on * exp(-pow((x - fx) / lerpf(0.0042, 0.0032, old), 2.0))
		d += (0.0006 + 0.0016 * old) * on * exp(-pow((x - fx - 0.0075) / 0.0065, 2.0))
	if old > 0.0:
		d -= 0.0016 * old * gauss(x - 0.0275 - (-0.064 - y) * 0.10, y + 0.076, 0.0028, 0.0100)       # down from the corners of the mouth
		d -= 0.0022 * old * gauss(x - 0.0330, y + 0.0125 - pow((x - 0.033) / 0.016, 2.0) * 0.006, 0.0150, 0.0024)   # and under the eyes
		d += 0.0016 * old * gauss(x - 0.0330, y + 0.0070, 0.0130, 0.0040)
		d -= 0.0011 * old * gauss(x - 0.0065, y - 0.034, 0.0016, 0.0070)
	# the chin
	d -= 0.0022 * gauss(x, y + 0.0755, 0.018, 0.0052)
	d += 0.0022 * gauss(x, y + 0.0915, 0.0155 * float(k["chin"]), 0.0095)
	d -= 0.0012 * float(k["square"]) * gauss(x, y + 0.094, 0.0026, 0.0080)
	# the nose: ridge, tip, wings, nostrils
	var ns: Array = k["nose"]
	var yn: float = r[9]
	var nw: float = ns[1]
	var no: float = ns[2]
	d += float(r[6]) * (1.0 - smoothstep(float(r[7]), float(r[8]), x))
	d += 0.0016 * no * gauss(x, yn + 0.0275, 0.0062 * nw, 0.0052)
	d += 0.0076 * lerpf(1.0, no, 0.5) * gauss(x - 0.0118 * nw, yn + 0.0322, 0.0038 * nw, 0.0048)
	d -= 0.0014 * gauss(x - 0.0176 * nw, yn + 0.0315, 0.0024, 0.0062)
	d -= 0.0042 * gauss(x - 0.0066 * nw, yn + 0.0366, 0.0030 * nw, 0.0019)
	return d


static func _lips(k: Dictionary, x: float, y: float) -> float:
	if y > -0.036 or y < -0.080:
		return 0.0
	var d := 0.0
	var u: float = x / float(k["half"])
	var full: float = k["lips"]
	var t: float = y - mouth_line(k, x)
	if y > -0.053:            # the groove under the nose
		d -= 0.0011 * exp(-pow(x / 0.0026, 2.0)) * gauss(0.0, y + 0.045, 1.0, 0.0050)
		d += 0.0006 * exp(-pow((x - 0.0052) / 0.0022, 2.0)) * gauss(0.0, y + 0.046, 1.0, 0.0055)
	var side: float = pow(maxf(0.0, 1.0 - u * u), 0.65)
	var hu: float = upper_lip(k, u)
	var hl: float = lower_lip(k, u)
	if t >= 0.0:
		var s: float = t / maxf(hu, 0.0006)
		d += (0.0008 + 0.0022 * full) * side * (sin(minf(s, 1.0) * PI * 0.62 + 0.20) if s < 1.0 else 0.745 * exp(-(s - 1.0) * 3.2))
	else:
		var s2: float = -t / maxf(hl, 0.0006)
		d += (0.0008 + 0.0026 * full) * side * (sin(minf(s2, 1.0) * PI * 0.74 + 0.20) if s2 < 1.0 else 0.545 * exp(-(s2 - 1.0) * 3.4))
	d -= 0.0021 * exp(-pow(t / 0.0014, 2.0)) * (1.0 - smoothstep(0.80, 1.15, absf(u)))
	d -= 0.0016 * gauss(absf(x) - float(k["half"]) - 0.0018, t, 0.0032, 0.0040)
	return d


## How tall the red of the lips is, u = 0 in the middle .. 1 at the corner.
static func upper_lip(k: Dictionary, u: float) -> float:
	u = absf(u)
	return 0.0062 * lerpf(0.35, 1.0, float(k["lips"])) * pow(maxf(0.0, 1.0 - u * u), 0.80) * (1.0 - 0.16 * exp(-pow(u / 0.16, 2.0)) + 0.06 * exp(-pow((u - 0.26) / 0.16, 2.0)))


static func lower_lip(k: Dictionary, u: float) -> float:
	return 0.0078 * lerpf(0.35, 1.0, float(k["lips"])) * pow(maxf(0.0, 1.0 - u * u), 0.70)


## The skin at a bearing and a master height.
static func skin(k: Dictionary, a: float, y: float, push: float = 0.0, lids: bool = true) -> Vector3:
	var d: float = out(k, ring(k, y), a, lids) + push
	return Vector3(sin(a) * d, high(k, y), cos(a) * d)


## The bearing at which the front of the face is x to the side, at a master height.
static func bearing(k: Dictionary, x: float, y: float, lids: bool = true) -> float:
	var r: Array = ring(k, y)
	var a: float = asin(clampf(x / 0.09, -0.98, 0.98))
	for i in 7:
		a = lerpf(a, asin(clampf(x / out(k, r, a, lids), -0.99, 0.99)), 0.85)
	return a


## The front of the face at x and a master height.
static func at(k: Dictionary, x: float, y: float, push: float = 0.0, lids: bool = true) -> Vector3:
	return skin(k, bearing(k, x, y, lids), y, push, lids)


static func normal(k: Dictionary, a: float, y: float) -> Vector3:
	var ea := 0.006
	var ey := 0.0007
	var da: Vector3 = skin(k, a + ea, y) - skin(k, a - ea, y)
	var dy: Vector3 = skin(k, a, minf(y + ey, 0.1459)) - skin(k, a, y - ey)
	return da.cross(dy).normalized()


# ================================================================ what the skin is painted with

static func _mix(c: Color, to: Color, t: float) -> Color:
	return Color(c.r * lerpf(1.0, to.r, t), c.g * lerpf(1.0, to.g, t), c.b * lerpf(1.0, to.b, t), c.a)

const WARM := Color(1.0, 0.74, 0.70)
const SHADE := Color(0.72, 0.58, 0.56)

static func tint(k: Dictionary, a: float, y: float) -> Color:
	var c := Color(1, 1, 1, 0)
	var x: float = absf(sin(a)) * out(k, ring(k, y), a)
	var old: float = k["old"]
	if cos(a) > 0.0:
		var ns: Array = k["nose"]
		var soft: float = maxf(0.0, float(k["soft"]))
		c = _mix(c, WARM, (0.42 + 0.22 * soft + 0.10 * old) * gauss(x - 0.045, y + 0.022, 0.020 + 0.004 * soft, 0.016))
		c = _mix(c, WARM, (0.36 + 0.20 * old) * gauss(x, y + 0.028, 0.013, 0.010))
		c = _mix(c, WARM, 0.14 * gauss(x, y + 0.092, 0.018, 0.012))
		# light does not reach everywhere: beside the bridge, in the sockets, under nose, lip and cheekbone
		c = _mix(c, SHADE, 0.42 * gauss(x - 0.0165, y - 0.0140, 0.0075, 0.0100))
		c = _mix(c, SHADE, (0.20 + 0.10 * old + 0.10 * float(k["brow"])) * gauss(x - 0.035, y - 0.0200, 0.018, 0.0060))
		c = _mix(c, SHADE, 0.13 * gauss(x - 0.033, y + 0.0050, 0.014, 0.0050))
		c = _mix(c, SHADE, 0.16 * gauss(x - 0.0125 * float(ns[1]), y + 0.008, 0.0045, 0.016))
		c = _mix(c, SHADE, 0.34 * gauss(x - 0.0180 * float(ns[1]), y + 0.0320, 0.0028, 0.0055))
		c = _mix(c, SHADE, 0.38 * gauss(x, y + 0.0385, 0.0125, 0.0024))
		c = _mix(c, SHADE, 0.16 * gauss(x, y + 0.0450, 0.0030, 0.0050))
		c = _mix(c, SHADE, 0.34 * gauss(x, y + 0.0730, 0.0140, 0.0040))
		c = _mix(c, SHADE, maxf(0.05, 0.13 - 0.14 * float(k["soft"])) * gauss(x - 0.052, y + 0.046, 0.013, 0.016))
		c = _mix(c, Color(0.20, 0.09, 0.08), 0.95 * minf(1.0, 1.25 * gauss(x - 0.0066 * float(ns[1]), float(ring(k, y)[9]) + 0.0362, 0.0026 * float(ns[1]), 0.0017)))
		c = _mix(c, SHADE, 0.45 * gauss(x - float(k["half"]) - 0.0008, y - mouth_line(k, x * signf(a)), 0.0024, 0.0020))
		if old > 0.0:
			var t: float = (-0.028 - y) / 0.040
			var on: float = smoothstep(-0.05, 0.15, t) * (1.0 - smoothstep(0.6, 1.05, t))
			c = _mix(c, SHADE, 0.75 * old * on * exp(-pow((x - lerpf(0.0185, 0.0325, clampf(t, 0.0, 1.4))) / 0.0022, 2.0)))
			c = _mix(c, SHADE, 0.58 * old * gauss(x - 0.0275 - (-0.064 - y) * 0.10, y + 0.076, 0.0024, 0.0090))
			c = _mix(c, SHADE, 0.60 * old * gauss(x - 0.0330, y + 0.0130 - pow((x - 0.033) / 0.016, 2.0) * 0.006, 0.0130, 0.0022))
		# where a beard would grow
		var by: float = lerpf(-0.040, -0.030, smoothstep(0.0, 0.03, x)) if x < 0.030 else lerpf(-0.050, 0.004, smoothstep(0.030, 0.076, x))
		var lip: float = red(k, x, y)
		c.a = smoothstep(by + 0.004, by - 0.006, y) * smoothstep(-0.128, -0.106, y) * (1.0 - lip) * smoothstep(1.62, 1.45, absf(a))
	# the neck lies in the shade of the jaw
	c = _mix(c, SHADE, 0.40 * smoothstep(curve(JAWLINE, absf(a)) - 0.002, curve(JAWLINE, absf(a)) - 0.028, y) * smoothstep(maxf(-0.185, float(k["foot"]) + 0.008), -0.110, y) * smoothstep(1.15, 0.45, absf(a)))
	return c


static func red(k: Dictionary, x: float, y: float) -> float:
	if y > -0.045 or y < -0.075:
		return 0.0
	var u: float = x / float(k["half"])
	var t: float = y - mouth_line(k, x)
	var hold: float = 1.0 - smoothstep(0.93, 1.03, absf(u))
	return hold * (1.0 - smoothstep(1.02, 1.25, t / maxf(upper_lip(k, u), 0.0012)) if t >= 0.0 else 1.0 - smoothstep(1.02, 1.22, -t / maxf(lower_lip(k, u), 0.0012)))


## How far a point goes with the lower jaw.
static func jaw(k: Dictionary, x: float, y: float) -> float:
	var t: float = y - mouth_line(k, x)
	if t > 0.0 or y < -0.150:
		return 0.0
	var u: float = absf(x) / float(k["half"])
	var near: float = maxf(0.0, 1.0 - u * u)
	return lerpf(near, 1.0, smoothstep(0.0, 0.022, -t)) * exp(-pow(x / 0.040, 2.0)) * lerpf(1.0, 0.45, smoothstep(-0.066, -0.088, y)) * smoothstep(-0.140, -0.104, y)


static func _ink(k: Dictionary, a: float, y: float, line: float) -> float:
	# (a fine line round what is in the face, and none by the eyes; a stronger one round the head)
	a = absf(wrapf(a, -PI, PI))
	var inner: float = (1.0 - smoothstep(0.62, 0.95, a)) * smoothstep(-0.100, -0.088, y) * (1.0 - smoothstep(0.036, 0.055, y))
	return lerpf(line, minf(line, 0.0011), inner)


# ================================================================ putting it on a sheet

static func _bones(p: Vector3) -> Array:
	var w: float = smoothstep(-0.180, -0.112, p.y)
	return [FolkMesh.HEAD, w, FolkMesh.CHEST, 1.0 - w]


static func _put(s: FolkMesh.Sheet, p: Vector3, n: Vector3, uv: Vector2, slot: int, ink: float, c: Color) -> int:
	s.use(slot, ink, c)
	s.ink = ink
	s.add(p, uv)
	s.n.append(n)
	return s.v.size() - 1


## One vertex of the head's own net. half: 0, or which lip this is (the row between them is there twice).
static func _node(s: FolkMesh.Sheet, k: Dictionary, a: float, row: int, half: int, line: float) -> int:
	var y: float = ROWS[row]
	if row > SPLIT_LO and row < SPLIT_HI and absf(a) < COLS[SPLIT_A]:         # (rows bend with the mouth, and run along the edges of the lips)
		var x: float = sin(a) * 0.095
		var u: float = absf(x) / float(k["half"])
		var lips: float = 1.0 - smoothstep(1.0, 1.7, u)
		var t: float = y - MOUTH_Y
		var from: float = ROWS[LIP_ROW + 4] - MOUTH_Y if t > 0.0 else MOUTH_Y - ROWS[LIP_ROW - 4]
		var full: float = ROWS[SPLIT_HI] - MOUTH_Y if t > 0.0 else MOUTH_Y - ROWS[SPLIT_LO]
		var to: float = lerpf(from, maxf(0.0016, upper_lip(k, minf(u, 1.0)) if t > 0.0 else lower_lip(k, minf(u, 1.0))), lips)
		var far: float = absf(t)
		far = far * to / from if far <= from else lerpf(to, full, (far - from) / (full - from))
		y = MOUTH_Y + signf(t) * far + (mouth_line(k, x) - MOUTH_Y) * (1.0 - smoothstep(0.25, 1.0, far / full))
	var r: Array = ring(k, y)
	var d: float = out(k, r, a)
	var hx: float = sin(a) * d
	# behind the eye it steps back, to just under the ball
	if cos(a) > 0.3 and absf(y - EYE_Y) < 0.025:
		var e: Vector3 = k["ball"]
		var u: float = (absf(hx) - float(k["ex"])) / float(k["ehw"])
		var o: Vector2 = opening(k, u)
		var gap: float = maxf(maxf(y - o.x, o.y - y), (absf(u) - 1.0) * float(k["ehw"]))
		var back: float = 1.0 - smoothstep(0.0030, 0.0058, gap)
		if back > 0.0:
			var b: float = absf(sin(a)) * e.x + cos(a) * e.z
			var rl: float = BALL - 0.0014
			var q: float = b * b - (e.x * e.x + e.z * e.z + (y - e.y) * (y - e.y) - rl * rl)
			d = lerpf(d, minf(d, b + sqrt(maxf(q, 0.0))) - 0.0004, back)
	var p := Vector3(sin(a) * d, high(k, y), cos(a) * d)
	var c: Color = tint(k, a, y)
	var lip: float = red(k, hx, y)
	if row == LIP_ROW and absf(hx) < float(k["half"]):
		c = _mix(c, Color(0.46, 0.34, 0.36), 0.85)
	elif lip > 0.0:         # the upper lip looks down, the lower one up
		c = _mix(c, Color(0.80, 0.72, 0.74), lip * 0.65 * float(row > LIP_ROW))
	return _put(s, p, normal(k, a, y), Vector2(lip, jaw(k, hx, y - 1e-5) if half <= 0 and row <= LIP_ROW else 0.0), FACE, _ink(k, a, y, line), c)


## The head without the mouth.
static func head(s: FolkMesh.Sheet, k: Dictionary, line: float) -> void:
	s.set_bone(_bones)
	_net(s, k, line, false)
	for sx: float in [1.0, -1.0]:
		ear(s, k, sx, line)
	if float(k["old"]) > 0.5:
		_wrinkles(s, k)


## Fine lines, too fine for the net: across the forehead, and at the outer corners of the eyes.
static func _wrinkles(s: FolkMesh.Sheet, k: Dictionary) -> void:
	s.set_bone(FolkMesh.HEAD)
	s.use(FACE, 0.0, Color(0.74, 0.58, 0.55, 0.0))
	for l: Array in [[0.0460, 0.030], [0.0550, 0.036], [0.0645, 0.028]]:
		var pts := PackedVector3Array()
		for i in 11:
			var x: float = lerpf(-1.0, 1.0, i / 10.0) * float(l[1])
			var p: Vector3 = at(k, absf(x), float(l[0]) + 0.0016 * cos(x * 80.0) + 0.0006 * sin(x * 190.0), -0.0003)
			pts.append(Vector3(signf(x) * p.x, p.y, p.z))
		_line(s, pts, 0.0010)
	for sx: float in [1.0, -1.0]:
		for w: float in [-0.55, 0.0, 0.50]:
			var pts2 := PackedVector3Array()
			for i2 in 5:
				var t: float = i2 / 4.0
				var p2: Vector3 = at(k, 0.0545 + 0.0105 * t, EYE_Y - 0.0005 + (w * 0.0105 * t) + w * 0.004 - 0.0012 * t * t, -0.0003)
				pts2.append(Vector3(sx * p2.x, p2.y, p2.z))
			_line(s, pts2, 0.0008)


static func _line(s: FolkMesh.Sheet, pts: PackedVector3Array, thick: float) -> void:
	var from: int = s.v.size()
	s.tube(pts, MeshKit.taper(pts.size(), Vector2(0.0003, 0.0003), Vector2(0.0006, thick), 0.5, 0.0002), 4, Vector3.BACK)
	for i in range(from, s.v.size()):
		s.uv[i] = Vector2.ZERO


static func _net(s: FolkMesh.Sheet, k: Dictionary, line: float, mouth: bool) -> void:
	var cols: Array[float] = []
	for i in range(COLS.size() - 1, 0, -1):
		cols.append(-COLS[i])
	cols.append_array(COLS)
	var mid: int = COLS.size() - 1
	var at: Dictionary = {}
	var node := func(row: int, col: int, half: int) -> int:
		var id := Vector3i(row, col, half if row == LIP_ROW else 0)
		if not at.has(id):
			at[id] = _node(s, k, cols[col], row, half, line)
		return at[id]
	for row in ROWS.size() - 1:
		if ROWS[row] < float(k["foot"]):
			continue
		for col in cols.size() - 1:
			var inside: bool = row >= SPLIT_LO and row < SPLIT_HI and col >= mid - SPLIT_A and col < mid + SPLIT_A
			if inside != mouth:
				continue
			var a0: int = node.call(row, col, 1 if row == LIP_ROW else 0)
			var a1: int = node.call(row, col + 1, 1 if row == LIP_ROW else 0)
			var b0: int = node.call(row + 1, col, -1 if row + 1 == LIP_ROW else 0)
			var b1: int = node.call(row + 1, col + 1, -1 if row + 1 == LIP_ROW else 0)
			s.idx.append_array(PackedInt32Array([a0, b0, b1, a0, b1, a1]))
	if mouth:
		# the dark between the lips
		var last := Vector2i(-1, -1)
		for col2 in range(mid - SPLIT_A, mid + SPLIT_A + 1):
			var pair := Vector2i(-1, -1)
			for j in 2:
				var from: int = node.call(LIP_ROW, col2, 1 - 2 * j)
				if absf(s.v[from].x) > float(k["half"]) * 1.02:
					break
				var p: Vector3 = s.v[from] + Vector3(0, 0.0015 - 0.003 * j, 0) - s.n[from] * Vector3(1, 0, 1) * 0.0022
				pair[j] = _put(s, p, Vector3.BACK, Vector2(0, s.uv[from].y), FACE, 0.0, Color(0.15, 0.05, 0.05, 0.0))
			if last.x >= 0 and pair.y >= 0:
				s.idx.append_array(PackedInt32Array([last.y, last.x, pair.x, last.y, pair.x, pair.y]))
			last = pair if pair.y >= 0 else Vector2i(-1, -1)
	else:
		var top: int = _put(s, Vector3(0, 0.146, 0), Vector3.UP, Vector2.ZERO, FACE, line, Color(1, 1, 1, 0))
		for col3 in cols.size() - 1:
			s.idx.append_array(PackedInt32Array([node.call(ROWS.size() - 1, col3, 0), top, node.call(ROWS.size() - 1, col3 + 1, 0)]))


## An ear: a rim that curls round, a fold inside it, the hollow, the lobe.
static func ear(s: FolkMesh.Sheet, k: Dictionary, sx: float, line: float) -> void:
	var e: float = 0.86 * float(k["ear"])
	var y0: float = 0.0
	var root: Vector3 = skin(k, 1.62, y0)
	root.y = (high(k, 0.030) + high(k, -0.036)) * 0.5
	var back := Vector3(0.30, 0.0, -0.955).normalized()         # it stands off the head toward the back
	var up := Vector3(0.10, 0.985, -0.14).normalized()
	up = (up - back * up.dot(back)).normalized()
	var face: Vector3 = back.cross(up)
	if face.x < 0.0:
		face = -face
	var segs := 20
	var rings: Array = [0.0, 0.22, 0.42, 0.56, 0.68, 0.80, 0.90, 1.0, 0.97, 0.70]
	var from: int = s.v.size()
	for i in rings.size():
		var q: float = rings[i]
		for j in segs:
			var f: float = TAU * j / segs             # 0 = toward the back, a quarter = up
			var cf: float = cos(f)
			var sf: float = sin(f)
			# the outline: broad above, narrow at the lobe, nearly straight in front
			var wide: float = lerpf(0.0118, 0.0195, smoothstep(-0.9, 0.5, sf)) if cf > 0.0 else 0.0125
			var o := Vector2(cf * wide * q + 0.0125, sf * 0.0315 * q)
			var rim: float = smoothstep(-0.75, -0.35, sf) if cf > 0.0 else smoothstep(0.35, 0.8, sf)
			var h: float = 0.0
			if i < 8:
				h = 0.0010
				h += 0.0042 * rim * exp(-pow((q - 0.90) / 0.10, 2.0))                # helix
				h -= 0.0016 * rim * exp(-pow((q - 0.74) / 0.07, 2.0))
				h += 0.0030 * smoothstep(-0.8, -0.2, cf) * exp(-pow((q - 0.58) / 0.10, 2.0)) * smoothstep(-0.95, -0.6, sf)      # the fold inside it
				h -= 0.0058 * exp(-pow(q / 0.36, 2.0))                               # the hollow
				h += 0.0040 * exp(-pow((q - 0.52) / 0.22, 2.0)) * exp(-pow((f - PI - 0.25) / 0.36, 2.0))       # the flap before it
				h += 0.0016 * exp(-pow((sf + 0.92) / 0.2, 2.0)) * q                  # the lobe
			else:
				h = [-0.0030, -0.0060][i - 8]
			var p: Vector3 = root + (back * (o.x - 0.004) + up * o.y + face * (h + 0.0005)) * e
			var dark: float = 1.0 * exp(-pow(q / 0.36, 2.0)) + 0.70 * rim * exp(-pow((q - 0.75) / 0.09, 2.0)) if i < 8 else 0.35
			var c: Color = _mix(_mix(Color(1, 1, 1, 0), WARM, 0.42), SHADE, dark)
			p.x *= sx
			_put(s, p, Vector3.ZERO, Vector2.ZERO, FACE, 0.0016 if i > 5 else 0.0, c)
	var start: int = s.idx.size()
	for i2 in rings.size() - 1:
		for j2 in segs:
			var a0: int = from + i2 * segs + j2
			var a1: int = from + i2 * segs + (j2 + 1) % segs
			s.idx.append_array(PackedInt32Array([a0, a1 + segs, a0 + segs, a0, a1, a1 + segs] if sx > 0.0 else [a0, a0 + segs, a1 + segs, a0, a1 + segs, a1]))
	# (normals out of the triangles; turned over as a whole if they came out inside out)
	for i3 in range(start, s.idx.size(), 3):
		var t0: int = s.idx[i3]
		var t1: int = s.idx[i3 + 1]
		var t2: int = s.idx[i3 + 2]
		var n: Vector3 = (s.v[t2] - s.v[t0]).cross(s.v[t1] - s.v[t0])
		s.n[t0] += n
		s.n[t1] += n
		s.n[t2] += n
	var wrong: bool = s.n[from + 5 * segs].dot(Vector3(face.x * sx, face.y, face.z)) < 0.0
	for i4 in range(from, s.v.size()):
		s.n[i4] = s.n[i4].normalized() * (-1.0 if wrong else 1.0)
	if wrong:
		for i5 in range(start, s.idx.size(), 3):
			var keep: int = s.idx[i5]
			s.idx[i5] = s.idx[i5 + 1]
			s.idx[i5 + 1] = keep


# ================================================================ eyes

## The edges of the upper and lower lid, u = -1 by the nose .. 1 outside.
static func opening(k: Dictionary, u: float) -> Vector2:
	var eye: Array = k["eye"]
	var v: float = clampf(u, -1.0, 1.0)
	var mid: float = EYE_Y + float(eye[3]) * v
	var lid: float = 0.0082 * float(eye[1]) * pow(maxf(0.0, 1.0 - pow(absf(v + 0.10 * (1.0 - v * v)), 2.1)), 0.72)
	var low: float = 0.0050 * float(eye[2]) * pow(maxf(0.0, 1.0 - pow(absf(v - 0.14 * (1.0 - v * v)), 2.2)), 0.80)
	if v < -0.80:             # the corner by the nose dips
		mid -= 0.0008 * (absf(v) - 0.80) / 0.20
	return Vector2(mid + lid, mid - low)


## Ball, lids and lashes of one eye. lash: how heavy they are (a woman's 1). lined: 1 = a clear crease over the eye.
static func eye(s: FolkMesh.Sheet, k: Dictionary, sx: float, lash: float) -> void:
	s.set_bone(FolkMesh.HEAD)
	var e: Vector3 = k["ball"]
	var ex: float = k["ex"]
	var hw: float = k["ehw"]
	var wid: float = (k["eye"] as Array)[0]
	# the ball: only the front of it
	var from: int = s.v.size()
	var nx := 14
	var ny := 10
	for i in ny + 1:
		for j in nx + 1:
			var x: float = ex + lerpf(-hw - 0.0022, hw + 0.0022, float(j) / nx)
			var y: float = EYE_Y + lerpf(-0.0080, 0.0112, float(i) / ny)
			var dx: float = x - e.x
			var dy: float = y - e.y
			var z: float = sqrt(maxf(0.0, BALL * BALL - dx * dx - dy * dy))
			var u: float = (x - ex) / hw
			var under: float = opening(k, u).x - y
			var light: float = lerpf(0.52, 1.0, smoothstep(-0.0005, 0.0052, under)) * (1.0 - 0.30 * smoothstep(0.55, 1.0, absf(u)))
			_put(s, Vector3(sx * x, high(k, y), e.z + z), Vector3(sx * dx, dy, z).normalized(), Vector2(sx * (x - ex + 0.0006) / (BALL * wid), (y - EYE_Y - 0.0021) / (BALL * wid)), FolkMesh.EYE, -1.0, Color(1.0 if sx > 0.0 else 0.0, 0.0, light))
	for i2 in ny:
		for j2 in nx:
			var a0: int = from + i2 * (nx + 1) + j2
			var c0: int = a0 + nx + 1
			s.idx.append_array(PackedInt32Array([a0, c0, c0 + 1, a0, c0 + 1, a0 + 1] if sx > 0.0 else [a0, c0 + 1, c0, a0, a0 + 1, c0 + 1]))
	# the lids: rings round the opening, out to where they are lost in the skin
	var old: float = k["old"]
	var outs: Array = [0.0, 0.0, 0.0010, 0.0024, 0.0036, 0.0048, 0.0066, 0.0088, 0.0112]
	var follow: Array = [1.0, 1.0, 0.98, 0.90, 0.78, 0.62, 0.38, 0.14, 0.0]
	var half := 13
	var segs: int = half * 2
	var lid: int = s.v.size()
	for q in outs.size():
		for j3 in segs:
			var top: bool = j3 <= half
			var u2: float = -cos(PI * j3 / half) if top else cos(PI * (j3 - half) / half)
			var o: Vector2 = opening(k, u2)
			var edge := Vector2(ex + u2 * hw, o.x if top else o.y)
			var dir := Vector2(u2 * 0.9, (1.0 if top else -1.0) * sqrt(maxf(0.0, 1.0 - u2 * u2)) + 0.0001).normalized()
			var p: Vector2 = edge + dir * float(outs[q]) * (1.0 if top else 0.82)
			var near: float = 1.0 - u2 * u2
			var fold: float = 0.0
			if top:             # the crease of the upper lid; heavy with age
				fold = near * exp(-pow((float(outs[q]) - 0.0042) / 0.0012, 2.0))
			var push: float = 0.00035 - 0.0009 * fold - (0.0022 if q == outs.size() - 1 else 0.0006 if q == outs.size() - 2 else 0.0)
			if top:
				push += 0.0012 * old * near * exp(-pow((float(outs[q]) - 0.0066) / 0.0020, 2.0))
			if q == 0:
				push = -LID_T - 0.0002
			var pos: Vector3 = at(k, p.x, p.y, push)
			var a: float = atan2(pos.x, pos.z)
			var n: Vector3 = normal(k, a, p.y)
			var go := Vector2.ZERO
			if top and float(follow[q]) > 0.0:
				var shut: float = o.y + 0.0006 * near
				var to := Vector2(p.x, p.y - (o.x - shut) * float(follow[q]))
				var pos2: Vector3 = at(k, to.x, to.y, push)
				var along: Vector3 = (Vector3.UP - n * n.y).normalized()
				go = Vector2((pos2 - pos).dot(along), (pos2 - pos).dot(n))
			elif not top:
				go = Vector2(0.0006 * near * float(follow[q]), 0.0)
			var c: Color = tint(k, a, p.y)
			if q == 0:
				c = _mix(c, Color(0.92, 0.60, 0.58), 0.9)
			elif q == 1:
				c = _mix(c, Color(0.70, 0.48, 0.46), 0.45 if top else 0.30)
			c = _mix(c, Color(0.62, 0.45, 0.42), 0.75 * fold + (0.10 if top and q < 5 else 0.0))
			pos.x *= sx
			n.x *= sx
			_put(s, pos, n, go, LID, -1.0, c)      # (-1: no ink whatever: it would not shut with them)
	for q2 in outs.size() - 1:
		for j4 in segs:
			var b0: int = lid + q2 * segs + j4
			var b1: int = lid + q2 * segs + (j4 + 1) % segs
			s.idx.append_array(PackedInt32Array([b0, b0 + segs, b1 + segs, b0, b1 + segs, b1] if sx > 0.0 else [b0, b1 + segs, b0 + segs, b0, b1, b1 + segs]))
	# lashes: along the edge of the upper lid, longest outside; a thought of them below
	_lashes(s, k, sx, lid + segs, half, lash, true)
	if lash > 0.5:
		_lashes(s, k, sx, lid + segs, half, lash * 0.12, false)


## A dark band that stands out from the edge of a lid (whose vertices begin at `edge`).
static func _lashes(s: FolkMesh.Sheet, k: Dictionary, sx: float, edge: int, half: int, much: float, top: bool) -> void:
	var from: int = s.v.size()
	for j in half + 1:
		var i: int = edge + (j if top else (half + j) % (half * 2))
		var u: float = -cos(PI * j / half) if top else cos(PI * j / half)
		var p: Vector3 = s.v[i]
		var n: Vector3 = s.n[i]
		var go: Vector2 = s.uv[i]
		var big: float = much * smoothstep(-1.05, 0.55, u) * (1.0 - 0.25 * smoothstep(0.8, 1.0, u))
		var up: float = 1.0 if top else -1.0
		var thick: float = ((0.0007 if top else 0.0003) + 0.0011 * big) * (sqrt(maxf(0.0, 1.0 - pow(u, 6.0))) + 0.15)
		var outward := Vector3(sx * (0.35 + 0.65 * maxf(u, 0.0)) * u, up * 0.55, 0.0)
		var tip: Vector3 = p + n * (0.0006 + 0.0024 * big) + outward * (0.0004 + 0.0030 * big)
		for v: Vector3 in [p + n * 0.0002 + Vector3(0, up * thick, 0), tip, p + n * 0.0003 - Vector3(0, up * 0.0003, 0) - n * 0.0010]:
			_put(s, v, n, go, LASH, -1.0, Color.WHITE)
	for j2 in half:
		for q in 2:
			var a: int = from + j2 * 3 + q
			s.idx.append_array(PackedInt32Array([a, a + 1, a + 4, a, a + 4, a + 3, a, a + 4, a + 1, a, a + 3, a + 4]))      # (seen from both sides)


## Closed eyes that show only if the eyes themselves are hidden: a line of lashes on the skin behind the ball.
static func closed(s: FolkMesh.Sheet, k: Dictionary) -> void:
	for sx: float in [1.0, -1.0]:
		var pts := PackedVector3Array()
		var e: Vector3 = k["ball"]
		for i in 11:
			var u: float = lerpf(-0.98, 1.04, i / 10.0)
			var x: float = float(k["ex"]) + u * float(k["ehw"])
			var y: float = opening(k, u).y + 0.0004
			var z: float = e.z + sqrt(maxf(0.0, pow(BALL - 0.0012, 2.0) - pow(x - e.x, 2.0) - pow(y - e.y, 2.0)))
			pts.append(Vector3(sx * x, high(k, y), z))
		s.use(LASH, 0.0)
		var from: int = s.v.size()
		s.tube(pts, MeshKit.taper(11, Vector2(0.0004, 0.0004), Vector2(0.0011, 0.0008), 0.6, 0.0003), 5, Vector3.BACK)
		for i2 in range(from, s.v.size()):
			s.uv[i2] = Vector2.ZERO


# ================================================================ brows

## Hair by hair along the ridge. thick: 1 = a woman's; raised: 1 = lifted; set_: 1 = drawn down toward the nose.
static func brow(s: FolkMesh.Sheet, k: Dictionary, thick: float, raised: float, set_: float, wild: float, slot: int, shade: float) -> void:
	s.set_bone(FolkMesh.HEAD)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var line: Array = [[0.0, 0.0268 - 0.0016 * set_], [0.30, 0.0300 - 0.0004 * set_], [0.62, 0.0326], [0.82, 0.0322], [1.0, 0.0282]]
	var many: int = 11 + int(wild * 4.0)
	for sx: float in [1.0, -1.0]:
		var spot := func(t: float, up: float, push: float) -> Vector3:
			var y: float = curve(line, clampf(t, 0.0, 1.0)) + raised * (0.0030 + 0.0020 * sin(t * PI)) + up - maxf(0.0, t - 1.0) * 0.012
			var p: Vector3 = at(k, lerpf(0.0125, 0.0555, t), y, push)
			p.x *= sx
			return p
		var wide := func(t: float) -> float: return 0.0021 * thick * smoothstep(-0.25, 0.30, t) * (1.0 - 0.78 * smoothstep(0.45, 1.05, t))
		# the body of it, thin, close to the skin
		var pts := PackedVector3Array()
		var radii: Array = []
		for i in 9:
			var t: float = lerpf(0.01, 1.0, i / 8.0)
			pts.append(spot.call(t, 0.0, 0.0002))
			radii.append(Vector2(0.0006 + 0.0002 * thick, float(wide.call(t)) * (0.55 if i == 0 else 0.92)))
		s.use(slot, 0.0, FolkMesh.grey(shade * 0.94))
		s.tube(pts, radii, 5, Vector3.BACK)
		for i2 in many:                # and the hairs over it, sweeping up by the nose, outward after that
			var t2: float = (i2 + 0.3) / many
			var w: float = wide.call(t2)
			var lift: float = lerpf(1.1, -0.25, smoothstep(0.0, 0.75, t2))
			var long: float = lerpf(0.10, 0.17, smoothstep(0.0, 0.4, t2)) * (1.0 + 0.5 * wild)
			var low: float = rng.randf_range(-0.65, 0.1) * w
			var stand: float = 0.0006 + 0.0016 * wild * rng.randf()
			var hair := PackedVector3Array([spot.call(t2 - 0.02, low, 0.0004), spot.call(t2 + long * 0.5, low + w * lift * 0.9, 0.0008 + stand), spot.call(t2 + long, low + w * lift * 1.6, 0.0003 + stand)])
			s.use(slot, 0.0, FolkMesh.grey(shade * rng.randf_range(0.86, 1.14)))
			s.tube(hair, [Vector2(0.0004, 0.0007 * thick), Vector2(0.0006, 0.0010 * lerpf(1.0, thick, 0.6)), 0.0002], 4, Vector3.BACK)
