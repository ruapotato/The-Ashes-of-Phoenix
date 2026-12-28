class_name MeadowLand
extends RefCounted
## The mountains that close Northvale in, made the way Hearthvale's are (VillageLand): a foot that wanders, with spurs
## coming down into the valley and bays between them; behind the foot always a face too steep to walk (13 m or more), which
## is what keeps her in; above the face the ridges do as they like, and go on past the edge of the ground (`beyond`).
## North is -z. tools/test_hearthvale (northvale) walks the whole ring looking for a way up.

const HALF := 90.0

## Bearing (degrees from north, clockwise) -> [where the foot is, how high the first face is, how high the crests behind it].
const RING: Array = [
	[0.0, 66.0, 15.0, 44.0], [20.0, 63.0, 15.0, 50.0], [38.0, 67.0, 16.0, 40.0], [55.0, 61.0, 14.0, 30.0], [72.0, 66.0, 15.0, 36.0], [90.0, 62.0, 14.0, 27.0],
	[108.0, 67.0, 15.0, 33.0], [124.0, 60.0, 16.0, 44.0], [141.0, 65.0, 14.0, 34.0], [158.0, 59.0, 15.0, 29.0], [180.0, 56.0, 15.0, 26.0], [202.0, 60.0, 14.0, 31.0],
	[219.0, 66.0, 15.0, 38.0], [236.0, 61.0, 17.0, 48.0], [254.0, 66.0, 15.0, 35.0], [270.0, 62.0, 14.0, 29.0], [288.0, 67.0, 16.0, 42.0], [304.0, 61.0, 15.0, 52.0],
	[322.0, 66.0, 16.0, 46.0], [341.0, 62.0, 15.0, 54.0], [360.0, 66.0, 15.0, 44.0]]

static var _rough: FastNoiseLite
static var _back: FastNoiseLite


static func _ready() -> void:
	if _rough == null:
		var n := FastNoiseLite.new()
		n.seed = 1907
		n.frequency = 0.02
		n.fractal_octaves = 3
		var b := FastNoiseLite.new()
		b.seed = 1911
		b.frequency = 0.02
		b.fractal_octaves = 2
		b.fractal_gain = 0.34
		_back = b
		_rough = n


## The ring at a bearing: Vector3(foot, face, crest).
static func ring(deg: float) -> Vector3:
	for k in range(1, RING.size()):
		if deg <= float(RING[k][0]):
			var u: float = smoothstep(float(RING[k - 1][0]), float(RING[k][0]), deg)
			return Vector3(lerpf(RING[k - 1][1], RING[k][1], u), lerpf(RING[k - 1][2], RING[k][2], u), lerpf(RING[k - 1][3], RING[k][3], u))
	return Vector3(66, 15, 44)


static func _ridge(x: float, z: float, f: float) -> float:
	var r: float = 1.0 - absf(_rough.get_noise_2d(x * f, z * f)) * 2.2
	return r * r if r > 0.0 else 0.0


## A mountain's back: a crest with a rounded top and long even flanks, where _ridge has a knife's edge.
static func _broad(x: float, z: float, f: float) -> float:
	var v: float = _back.get_noise_2d(x * f, z * f)
	return maxf(0.0, 1.0 - (sqrt(v * v + 0.004) - 0.063) * 1.9)


## The road home goes out between two crags in the south: 1 on the road, 0 clear of it.
static func way(x: float, z: float) -> float:
	return (1.0 - smoothstep(5.0, 11.0, absf(x))) * smoothstep(34.0, 54.0, z)


## How high the mountains stand here over the valley's own ground (0 anywhere she walks).
static func mountain(x: float, z: float) -> float:
	return _stand(x, z) * (1.0 - way(x, z))


static func _stand(x: float, z: float) -> float:
	var d: float = Vector2(x, z).length()
	if d < 40.0:
		return 0.0
	_ready()
	# the line of the foot is broken twice over: big shoulders, and gullies cut into them
	var wx: float = x + 5.0 * _rough.get_noise_2d(x * 1.1 + 300.0, z * 1.1)
	var wz: float = z + 5.0 * _rough.get_noise_2d(x * 1.1, z * 1.1 + 300.0)
	var r: Vector3 = ring(fposmod(rad_to_deg(atan2(wx, -wz)), 360.0))
	var s: float = Vector2(wx, wz).length() - r.x
	if s < -9.0:
		return 0.0
	var deep: float = _ridge(x + 80.0, z - 40.0, 1.5)
	s -= (6.5 * deep + 2.6 * _ridge(x - 30.0, z + 60.0, 3.6)) * smoothstep(-4.0, 5.0, s) * (1.0 - smoothstep(24.0, 46.0, s))
	if s < -9.0:
		return 0.0
	var fans: float = _rough.get_noise_2d(x * 1.7, z * 1.7 + 90.0)
	var h: float = (1.9 + 4.4 * maxf(0.0, fans)) * pow(smoothstep(-9.0, 1.5, s), 2.0)      # scree and turf banked against it
	h += r.y * (1.06 + 0.75 * _rough.get_noise_2d(x * 1.3 + 700.0, z * 1.3)) * smoothstep(0.0, 7.6, s)
	var back: float = maxf(0.0, s - 6.0)
	if back > 0.0:
		var crests: float = 0.18 + 0.72 * _broad(x, z, 0.55) + 0.10 * _ridge(x + 500.0, z, 1.7)
		h += (r.z - r.y) * 1.25 * crests * smoothstep(0.0, 34.0, back)
		h += 1.4 * _rough.get_noise_2d(x * 6.0, z * 6.0) * smoothstep(0.0, 8.0, back)
	return h


## Past the edge of the ground she can walk: the same mountains going on, and a higher range behind them with snow on it.
## The pass goes on south and is closed by the next hill.
static func beyond(x: float, z: float) -> float:
	_ready()
	var d: float = Vector2(x, z).length()
	var far: float = smoothstep(105.0, 260.0, d)
	var w: float = way(x, z)
	var h: float = _stand(x, z) * (1.0 - 0.35 * far)
	var high: float = 0.10 + 0.82 * _broad(x, z + 700.0, 0.26) + 0.14 * _broad(x + 900.0, z, 0.8)          # broad backs, not needles
	h += 108.0 * high * far
	return h * (1.0 - w * (1.0 - smoothstep(96.0, 150.0, z))) - 0.4 * smoothstep(HALF, HALF + 5.0, maxf(absf(x), absf(z)))
