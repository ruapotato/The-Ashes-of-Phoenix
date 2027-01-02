extends RefCounted
## What a careful player does against one of the signature elites (scripts/world/elite_*.gd) and the two slam bosses
## (the Pyre Sentinel, the Striker), going only by what they show. Each is beaten its own way; the bots that play the
## dungeons share this, so there is one idea of how each is beaten.
##   const ElitePlay := preload("res://tools/elite_play.gd")
##   var m: Dictionary = ElitePlay.step(foe, ember)        # aim, fwd, block, atk, jump, and the tools:
##   flare, egg, ash, rekindle (each true on the frames to press it: they come and go, so a hold of them is a tap),
##   breath (held), leap (test_foes only)
##   ElitePlay.warden(boss, ember)                          # the same for the Sentinel and the Striker

const TOOLS: Array[String] = ["flare", "egg", "ash", "rekindle", "breath"]


static func flat(a: Vector3) -> Vector3:
	return Vector3(a.x, 0, a.z)


static func off(ember: EmberPlayer, d: Vector3) -> float:
	return absf(angle_difference(ember.rotation.y, atan2(d.x, d.z)))


## A press that lets go every other frame: held, it is a string of taps.
static func tap() -> bool:
	return Engine.get_physics_frames() % 2 == 0


static func _blank(aim: Vector3) -> Dictionary:
	var m: Dictionary = {"aim": aim, "fwd": false, "block": false, "atk": false, "jump": false}
	for k: String in TOOLS:
		m[k] = false
	return m


static func step(t: FoeElite, ember: EmberPlayer) -> Dictionary:
	var m: Dictionary = _plain(t, ember)
	if t is EliteStilt:
		_stilt(t as EliteStilt, ember, m)
	elif t is EliteTemper:
		_temper(t as EliteTemper, ember, m)
	elif t is EliteMantis:
		_mantis(t as EliteMantis, ember, m)
	elif t is EliteFiredog:
		_firedog(t as EliteFiredog, ember, m)
	elif t is EliteVane:
		_vane(t as EliteVane, ember, m)
	elif t is EliteSexton:
		_sexton(t as EliteSexton, ember, m)
	if m["fwd"] and not m["block"] and not m["jump"] and t.global_position.y > ember.global_position.y + 0.4 and ember.is_on_floor():
		m["jump"] = true          # she is down in a gutter
	return m


## The plain answer to what it shows: the shield for what a shield stops, out of the way of what it does not, the blade
## while it is open. (The Kilnguard and the Mourner need no more than this.)
static func _plain(t: FoeElite, ember: EmberPlayer) -> Dictionary:
	var to: Vector3 = flat(t.soft_spot() - ember.global_position)
	var body: Vector3 = flat(t.global_position - ember.global_position)
	var dist: float = to.length()
	var m: Dictionary = _blank(to if dist > 0.1 else body)
	var coming: String = t.coming()
	if coming == "dodge":
		m["aim"] = flat(t.way_out(ember))
		m["fwd"] = true
	elif coming == "jump":
		m["jump"] = true
		m["aim"] = body
	elif coming == "shield":
		m["aim"] = flat(t.blow_from() - ember.global_position)
		# (the shield stays where it was raised: to bring it round she lowers it, turns, and raises it again)
		m["block"] = off(ember, m["aim"]) < (0.95 if ember.guarding else 0.45)
		m["fwd"] = not m["block"]
	elif t.is_open(ember):
		_cut(t, ember, m, to)
	else:
		# nothing to hit yet: keep it in front of her, the shield up, a pace out of its reach
		m["aim"] = body
		m["block"] = body.length() < 7.0 and off(ember, body) < (0.8 if ember.guarding else 0.4)
		m["fwd"] = body.length() > t.girth() + 2.0 or not m["block"]
	return m


static func _cut(t: FoeElite, ember: EmberPlayer, m: Dictionary, to: Vector3) -> void:
	var dist: float = to.length()
	m["aim"] = to
	m["block"] = false
	m["fwd"] = dist > t.girth() + 0.95 or off(ember, to) > 0.35
	m["atk"] = dist < t.girth() + 1.55 and off(ember, to) < 0.6
	if t.wants_leap() and dist > 1.4 and dist < 3.4 and off(ember, to) < 0.35:
		m["leap"] = true


## Round to its back, not through it: by a point off its shoulder on whichever side she is.
static func _round_back(t: FoeElite, ember: EmberPlayer, m: Dictionary) -> void:
	var rel: Vector3 = ember.global_position - t.global_position
	var side: float = signf(t.global_basis.x.dot(rel))
	if side == 0.0:
		side = 1.0
	var behind: bool = t.global_basis.z.dot(flat(rel).normalized()) < -0.15
	var goal: Vector3 = t.soft_spot()
	if not behind:
		goal = t.global_position + t.global_basis.x * side * (t.girth() + 1.3) - t.global_basis.z * 0.9
		m["aim"] = flat(goal - ember.global_position)
		m["fwd"] = true
		m["block"] = false
		return
	_cut(t, ember, m, flat(goal - ember.global_position))


# ---------------------------------------------------------------- one by one

## THE STILT: stay out where it likes to dive at her; once the shadow stops, out of it; the beak in the floor, cut.
static func _stilt(t: EliteStilt, ember: EmberPlayer, m: Dictionary) -> void:
	if t.committed() or t.is_open(ember):
		return
	var body: Vector3 = flat(t.global_position - ember.global_position)
	if t.landing() != Vector3.INF:
		# the shadow is under her: stand and let it settle, facing it
		m["aim"] = body
		m["fwd"] = false
		m["block"] = false
		return
	if t.coming() != "":
		return
	if body.length() < 4.6:
		m["aim"] = -body
		m["fwd"] = true
		m["block"] = false


## THE JOURNEYMAN: never under the hammer (sideways, or through it as ash), then round to the bellows while it hauls.
static func _temper(t: EliteTemper, ember: EmberPlayer, m: Dictionary) -> void:
	var body: Vector3 = flat(t.global_position - ember.global_position)
	if ember._ash > 0.0:
		# a cloud of ash, straight through it to the far side
		var past: Vector3 = t.global_position - t.global_basis.z * 1.7
		m["aim"] = flat(past - ember.global_position)
		m["fwd"] = m["aim"].length() > 0.3
		m["block"] = false
		m["atk"] = false
		return
	if t.state == "lift" and GameState.has_item("ashform") and ember._ash_cd <= 0.0 and body.length() < 3.6 and t.in_front(-body, 0.5):
		m["ash"] = tap()
		m["aim"] = body
		m["fwd"] = false
		return
	if t.state == "bedded":
		_round_back(t, ember, m)


## THE OLD PRAYER: set the egg down and stand off; when it kneels over it, be born out of it; cut it on its back.
static func _mantis(t: EliteMantis, ember: EmberPlayer, m: Dictionary) -> void:
	if t.is_open(ember) or not GameState.has_item("egg") or ember.hatching:
		return
	var egg: PhoenixEgg = PhoenixEgg.out(ember.get_tree())
	var body: Vector3 = flat(t.global_position - ember.global_position)
	if egg == null:
		var from_home: Vector3 = flat(ember.global_position - t.home)
		if (from_home.length() > t.roam - 0.5 or _afloat_here(ember)) and t.coming() == "":
			# out where it will not come for it, or in sap or water that would carry the egg away: in a little first
			m["aim"] = -from_home
			m["fwd"] = true
			m["block"] = false
		elif t.coming() == "" and ember.is_on_floor() and body.length() > 2.2 and t.state != "idle":
			m["egg"] = tap()
			m["fwd"] = false
			m["block"] = false
		return
	var from_egg: Vector3 = flat(ember.global_position - egg.global_position)
	if egg.afloat:
		# it has gone into sap or water and drifts off: call it back to her hand rather than be born out of it there
		m["egg"] = true
		m["fwd"] = false
		m["block"] = false
		return
	if t.state == "cradle":
		if from_egg.length() > 1.9:
			m["egg"] = tap()
			m["fwd"] = false
			m["block"] = false
		else:
			m["aim"] = from_egg
			m["fwd"] = true
		return
	if t.egg_wanted() == Vector3.INF:
		# it will not go to it where it lies (or it lies in another room): call it back to her hand (a long press)
		m["egg"] = true
		m["fwd"] = false
		return
	if t.coming() == "" and from_egg.length() < 4.0:
		m["aim"] = from_egg
		m["fwd"] = true
		m["block"] = false


## Would an egg set down at her feet float (and drift off on a current)?
static func _afloat_here(ember: EmberPlayer) -> bool:
	var f: Vector3 = Vector3(ember.global_basis.z.x, 0, ember.global_basis.z.z).normalized()
	for p: Vector3 in [ember.global_position, ember.global_position + f * 0.7, ember.global_position + f * 1.4]:
		for a: Node in ember.get_tree().get_nodes_in_group("swim_area"):
			if not a.is_queued_for_deletion() and a.has_method("water_level") and float(a.call("water_level", p)) > p.y - 0.1:
				return true
	return false


## THE FIREDOG: let it go by Rekindle, and put out the coal. Without Rekindle, the slow way: at its sides.
static func _firedog(t: EliteFiredog, ember: EmberPlayer, m: Dictionary) -> void:
	if t.coming() != "" or t.is_open(ember):
		return
	var body: Vector3 = flat(t.global_position - ember.global_position)
	if GameState.has_item("rekindle"):
		if t.can_let_go() and body.length() < 7.5:
			m["aim"] = body
			m["block"] = false
			m["fwd"] = false
			m["rekindle"] = tap()          # (it is the camera's look that picks out what is worked, not her feet)
		return
	if t.state in ["shaken", "panting", "stalk"]:
		var rel: Vector3 = ember.global_position - t.global_position
		var side: float = signf(t.global_basis.x.dot(rel))
		var spot: Vector3 = t.global_position + t.global_basis.x * (1.0 if side >= 0.0 else -1.0) * 1.7
		var go: Vector3 = flat(spot - ember.global_position)
		if t._flank(ember) and body.length() < 2.4:
			m["aim"] = body
			m["fwd"] = off(ember, body) > 0.35
			m["atk"] = off(ember, body) < 0.6
			m["block"] = false
		elif t.state != "stalk":
			m["aim"] = go
			m["fwd"] = true
			m["block"] = false


## THE WEATHERCOCK: when it blows up round itself, up into its wind with the wings open, and down on the spindle.
static func _vane(t: EliteVane, ember: EmberPlayer, m: Dictionary) -> void:
	if t.is_open(ember):
		return
	var body: Vector3 = flat(t.global_position - ember.global_position)
	var up: float = ember.global_position.y - t.global_position.y
	if not ember.is_on_floor() and up > 0.6 and (t.state == "gust" or up > EliteVane.TOP):
		# in its wind, or over it: drift in over the spindle, and come down on it
		m["aim"] = body
		m["block"] = false
		m["fwd"] = body.length() > 0.35 and (up > 1.5 or body.length() > 2.0)
		var over: bool = up > EliteVane.TOP + 0.5 and body.length() < 1.0
		m["jump"] = not over and (t.blowing_up() or up < EliteVane.TOP + 0.5)
		m["atk"] = over and ember.jump_attack == 0
		return
	if t.blowing_up():
		m["aim"] = body
		m["block"] = false
		m["fwd"] = body.length() > 2.0
		m["jump"] = body.length() < 2.25 and ember.is_on_floor()
		return
	if t.state == "gust":
		# it is spinning up: close in, not too close
		m["aim"] = body
		m["block"] = false
		m["fwd"] = body.length() > 2.6


## THE SEXTON: kill what he rings up, breathe one of them up again, and take the lantern while he is busy with it.
static func _sexton(t: EliteSexton, ember: EmberPlayer, m: Dictionary) -> void:
	if t.is_open(ember):
		_round_back(t, ember, m)
		return
	if t.coming() != "":
		return
	var tree: SceneTree = ember.get_tree()
	if GameState.has_item("breath") and ember.breath_left >= 1.0 and tree.get_nodes_in_group("raised").is_empty():
		var best: Remains = null
		var bd := 14.0
		for n in tree.get_nodes_in_group("remains"):
			var r := n as Remains
			# (one of the fight's own, not one the place has laid out for a riddle)
			if r != null and r.can_rise() and not r.lasting and r.global_position.distance_to(ember.global_position) < bd:
				best = r
				bd = r.global_position.distance_to(ember.global_position)
		if best != null:
			var to_r: Vector3 = flat(best.global_position - ember.global_position)
			# (the breath goes to the nearest that can rise: she stands over the one she means)
			var nearer: bool = tree.get_nodes_in_group("remains").any(func(n: Node) -> bool: return n != best and (n as Remains).can_rise() and (n as Node3D).global_position.distance_to(ember.global_position) < best.global_position.distance_to(ember.global_position) + 0.2)
			m["aim"] = to_r
			m["block"] = false
			m["fwd"] = to_r.length() > 1.0
			m["breath"] = to_r.length() < 1.6 and not nearer
			return
	# his risen, first
	var near: Node3D = null
	var nd := 9.0
	for c: Variant in t.risen:
		if FoeKit.on_its_feet(c) and (c as Node3D).global_position.distance_to(ember.global_position) < nd:
			near = c
			nd = (c as Node3D).global_position.distance_to(ember.global_position)
	if near != null:
		var to_c: Vector3 = flat(near.global_position - ember.global_position)
		m["aim"] = to_c
		m["block"] = false
		m["fwd"] = to_c.length() > 1.4 or off(ember, to_c) > 0.3
		m["atk"] = to_c.length() < 2.1 and off(ember, to_c) < 0.7
		return
	# nothing to do but keep clear of the spade until he rings
	var body: Vector3 = flat(t.global_position - ember.global_position)
	if body.length() < 4.2:
		m["aim"] = body
		m["block"] = true
		m["fwd"] = false


# ---------------------------------------------------------------- the two slam bosses

## The Pyre Sentinel and the Striker. aim, fwd, block, atk, jump, flare.
static func warden(w: Warden, ember: EmberPlayer) -> Dictionary:
	if w is SanctumSentinel:
		return _sentinel(w as SanctumSentinel, ember)
	if w is ForgeStriker:
		return _striker(w as ForgeStriker, ember)
	var to: Vector3 = flat(w.global_position - ember.global_position)
	var m: Dictionary = _blank(to)
	m["fwd"] = to.length() > 2.6
	m["atk"] = w._state == "recover" and to.length() < 2.9
	m["block"] = w._state != "recover"
	return m


## Behind one of its pyres, so that its fists come down on it; back out of reach as they go up; over the ring; and in
## at the heart while it kneels.
static func _sentinel(w: SanctumSentinel, ember: EmberPlayer) -> Dictionary:
	var p: Vector3 = ember.global_position
	var to: Vector3 = flat(w.global_position - p)
	var m: Dictionary = _blank(to)
	var due: float = w.fire_due(p)
	if due >= 0.0 and due < 0.2 and ember.is_on_floor():
		m["jump"] = true
	if w.heart_open():
		# round the pyre it fell on, and at it
		var side: Vector3 = w.global_position + w.global_basis.x * (1.0 if w.global_basis.x.dot(p - w.global_position) >= 0.0 else -1.0) * 2.0
		if to.length() > 2.7:
			m["aim"] = _round_pyres(w, p, flat(side - p))
			m["fwd"] = true
		else:
			m["aim"] = to
			m["fwd"] = to.length() > 2.2 or off(ember, to) > 0.3
			m["atk"] = off(ember, to) < 0.6
		return m
	var pyre: Node3D = null
	var pd := 1e9
	for n: Node3D in w.pyres.filter(func(q: Variant) -> bool: return is_instance_valid(q) and (q as SanctumSentinel.Pyre).standing()):
		var d: float = n.global_position.distance_to(w.global_position) + n.global_position.distance_to(p) * 0.5
		if d < pd:
			pyre = n
			pd = d
	if w._state == "windup":
		# out of reach of the fists, straight back
		m["aim"] = to
		m["fwd"] = false
		if to.length() < 4.3:
			m["aim"] = -to
			m["fwd"] = true
		return m
	if pyre == null or w._state != "chase":
		m["block"] = w._state != "recover" and to.length() < 5.0
		m["fwd"] = to.length() > 4.5
		return m
	# the far side of the pyre from it, a step off
	var line: Vector3 = flat(pyre.global_position - w.global_position)
	var spot: Vector3 = pyre.global_position + line.normalized() * 1.35
	var go: Vector3 = flat(spot - p)
	if go.length() > 0.45:
		# (round the pyre, not into it)
		var past: Vector3 = flat(pyre.global_position - p)
		if past.length() < 1.6 and past.normalized().dot(go.normalized()) > 0.5:
			go = go.rotated(Vector3.UP, 1.2 if past.cross(go).y > 0.0 else -1.2)
		m["aim"] = go
		m["fwd"] = true
	else:
		m["aim"] = to
	return m


## A way toward `go` that does not walk her into one of the pyres.
static func _round_pyres(w: SanctumSentinel, p: Vector3, go: Vector3) -> Vector3:
	for q: Variant in w.pyres:
		if not is_instance_valid(q) or not (q as SanctumSentinel.Pyre).standing():
			continue
		var rel: Vector3 = flat((q as Node3D).global_position - p)
		if rel.length() < 1.9 and rel.normalized().dot(go.normalized()) > 0.2:
			return rel.rotated(Vector3.UP, 1.35 if rel.cross(go).y > 0.0 else -1.35)
	return go


## The Striker: a bolt in at the open grate while it rears, then the blade while it chokes.
static func _striker(w: ForgeStriker, ember: EmberPlayer) -> Dictionary:
	var to: Vector3 = flat(w.global_position - ember.global_position)
	var m: Dictionary = _blank(to)
	var dist: float = to.length()
	if w._ring_r >= 0.0 and dist - w._ring_r > 0.0 and dist - w._ring_r < 1.5 and ember.is_on_floor():
		m["jump"] = true          # its shockwave, coming across the floor
	if w.choked and w._state == "recover":
		m["fwd"] = dist > 2.5 or off(ember, to) > 0.3
		m["atk"] = dist < 2.95 and off(ember, to) < 0.5
		return m
	if w._state == "windup":
		m["fwd"] = false
		if w.grate_open() and off(ember, to) < 0.12:
			m["flare"] = tap()
		elif w._timer < 0.35 and dist < 4.2:
			# the bolt did not go in: get clear of the fists
			m["aim"] = -to
			m["fwd"] = true
		return m
	if w._state == "chase":
		m["fwd"] = dist > 3.0 or off(ember, to) > 0.3
		return m
	m["block"] = dist < 5.0
	return m
