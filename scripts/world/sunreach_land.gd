class_name SunreachLand
extends RefCounted
## The lie of the land outside Sunreach's old wall. The city outgrew its ring long ago and went on round it, on three
## sides, inside a newer wall. Bearings are in degrees, 0 = east, 90 = south, 270 = north; r is metres from the fountain.
##
##   the Steps   232..310   three terraces cut in the hill, 4, 8 and 12 m up, with houses on every one
##   the Yards   310..50    the old quarry the wall was cut from, 3 m down: foundry, glass kiln, cooperage
##   the Wash     50..128   level ground with a canal through it: the inn, the laundries, the dye yard
##
## The ground steps from level to level in the middle of a retaining wall THICK metres deep, which hides the slope.

const OLD := 56.0
const OUT := 108.0
const SIZE := 260.0
const THICK := 3.2
const WASH := Vector2(50.0, 128.0)
const STEPS := Vector2(232.0, 310.0)
const YARD_Y := -3.0
const WATER_Y := -0.45
const BED_Y := -3.7
const QUAY := 5.2                  # from the middle of the canal to where the ground drops (the middle of the quay wall)
const LEVELS: Array[float] = [0.0, 4.0, 8.0, 12.0]
## The boathouse over the water: bearing, and in its own frame (x along the quay, z toward the canal) how big its slip is.
const BOAT_A := 108.0
const BOAT_R := 73.6
const SLIP := Vector2(1.7, 7.0)


static func polar(a: float, r: float) -> Vector2:
	return Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * r


static func bearing(x: float, z: float) -> float:
	return fposmod(rad_to_deg(atan2(z, x)), 360.0)


static func quarter(a: float) -> String:
	if a >= WASH.x and a < WASH.y:
		return "wash"
	if a >= STEPS.x and a < STEPS.y:
		return "steps"
	return "yards" if a >= STEPS.y or a < WASH.x else ""


## Where the retaining wall of terrace k (1, 2, 3) runs.
static func edge(k: int, a: float) -> float:
	var q: float = deg_to_rad(a)
	match k:
		1:
			return 66.0 + 0.9 * sin(q * 9.0)
		2:
			return 78.5 + 0.9 * sin(q * 8.0 + 1.0)
		_:
			return 91.0 + 1.0 * sin(q * 7.0 + 2.0)


static func yard_edge(a: float) -> float:
	return 67.6 + 1.0 * sin(deg_to_rad(a) * 7.0)


## The canal's middle line: round the old wall, and out under the new one at either end.
static func canal_r(a: float) -> float:
	return 80.0 + 30.0 * smoothstep(14.0, 37.0, absf(a - 89.0))


## How far from the middle of the canal, about (it is measured along r and leaned by how the line runs).
static func canal_off(a: float, r: float) -> float:
	var rc: float = canal_r(a)
	var lean: float = (canal_r(a + 0.5) - canal_r(a - 0.5)) / (deg_to_rad(1.0) * rc)
	return (r - rc) / sqrt(1.0 + lean * lean)


## Metres in the boathouse's own frame.
static func boat_frame(x: float, z: float) -> Vector2:
	var out: Vector2 = polar(BOAT_A, 1.0)
	var p := Vector2(x, z)
	return Vector2(p.dot(Vector2(-out.y, out.x)), p.dot(out) - BOAT_R)


static func height(x: float, z: float) -> float:
	var r: float = Vector2(x, z).length()
	var a: float = bearing(x, z)
	var y := 0.0
	match quarter(a):
		"steps":
			for k in [1, 2, 3]:
				if r > edge(k, a):
					y = LEVELS[k]
		"yards":
			if r > yard_edge(a):
				y = YARD_Y
		"wash":
			if absf(canal_off(a, r)) < QUAY and r < OUT + 6.0:
				y = BED_Y
	if r > OUT + 4.0:
		# outside the walls the hill goes down to the plain
		y = lerpf(y, -15.0, smoothstep(OUT + 4.0, OUT + 24.0, r))
	return y


static func wet(x: float, z: float) -> bool:
	var a: float = bearing(x, z)
	if a < WASH.x or a > WASH.y:
		return false
	var r: float = Vector2(x, z).length()
	if r < OUT and absf(canal_off(a, r)) < QUAY - THICK * 0.5 + 0.1:
		return true
	var b: Vector2 = boat_frame(x, z)
	return absf(b.x) < SLIP.x and b.y > -SLIP.y * 0.5 and b.y < 8.0


## Left open in the ground mesh: the boathouse has a floor of its own, with a slip in it.
static func hole(x: float, z: float) -> bool:
	var b: Vector2 = boat_frame(x, z)
	return absf(b.x) < 2.6 and b.y > -4.4 and b.y < 6.2


## The colour of the streets out here: warm paving on the Steps, cinders and clay in the Yards, damp cobbles in the Wash,
## greener and darker along the foot of anything built.
static func tint(x: float, z: float, c: Color, noise: FastNoiseLite) -> Color:
	var r: float = Vector2(x, z).length()
	if r < OLD or r > OUT + 5.0:
		return c
	var a: float = bearing(x, z)
	var q: String = quarter(a)
	if q == "":
		return c
	var n: float = noise.get_noise_2d(x * 3.0, z * 3.0 + 50.0)
	var n2: float = noise.get_noise_2d(x * 1.1 + 300.0, z * 1.1)
	var foot: float = minf(r - OLD - 2.0, OUT - 2.0 - r)
	var weed: float = 0.0
	match q:
		"steps":
			c = Color(0.70, 0.60, 0.48).lerp(Color(0.58, 0.48, 0.40), smoothstep(-0.15, 0.25, n))
			for k in [1, 2, 3]:
				foot = minf(foot, absf(r - edge(k, a)) - THICK * 0.5)
			weed = 0.55
		"yards":
			c = Color(0.50, 0.42, 0.37).lerp(Color(0.33, 0.28, 0.28), smoothstep(-0.10, 0.22, n2)).lerp(Color(0.62, 0.48, 0.34), smoothstep(0.08, 0.30, n) * 0.7)
			# ruts from the ramp to the foundry and round to the kiln
			var arc_: float = absf(r - 80.0 - 3.0 * sin(deg_to_rad(a) * 5.0))
			c = c.lerp(Color(0.64, 0.55, 0.46), (1.0 - smoothstep(1.6, 3.0, arc_)) * 0.7)
			foot = minf(foot, absf(r - yard_edge(a)) - THICK * 0.5)
			weed = 0.8
		"wash":
			c = Color(0.60, 0.58, 0.53).lerp(Color(0.47, 0.46, 0.44), smoothstep(-0.12, 0.22, n))
			foot = minf(foot, absf(absf(canal_off(a, r)) - QUAY) - THICK * 0.5 + 0.4)
			weed = 0.75
	return c.lerp(Color(0.36, 0.45, 0.20), weed * (1.0 - smoothstep(0.2, 2.2, foot + n * 4.0)))
