extends RefCounted
## What a careful player does with a sword and a shield against one of the signature elites (scripts/world/elite_*.gd)
## going only by what it shows: shield up for what a shield will stop, out of the way of what it will not, and the
## blade while it is open. The bots that play the dungeons share this, so there is one idea of how each is beaten.
##   const ElitePlay := preload("res://tools/elite_play.gd")
##   var m: Dictionary = ElitePlay.step(foe, ember)        # aim, fwd, block, atk, jump


static func flat(a: Vector3) -> Vector3:
	return Vector3(a.x, 0, a.z)


static func off(ember: EmberPlayer, d: Vector3) -> float:
	return absf(angle_difference(ember.rotation.y, atan2(d.x, d.z)))


static func step(t: FoeElite, ember: EmberPlayer) -> Dictionary:
	var to: Vector3 = flat(t.soft_spot() - ember.global_position)
	var body: Vector3 = flat(t.global_position - ember.global_position)
	var dist: float = to.length()
	var m: Dictionary = {"aim": to if dist > 0.1 else body, "fwd": false, "block": false, "atk": false, "jump": false}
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
		m["fwd"] = dist > t.girth() + 0.95 or off(ember, to) > 0.35
		m["atk"] = dist < t.girth() + 1.55 and off(ember, to) < 0.6
		if t.wants_leap() and dist > 1.4 and dist < 3.4 and off(ember, to) < 0.35:
			m["leap"] = true
	else:
		# nothing to hit yet: keep it in front of her, the shield up, a pace out of its reach
		m["aim"] = body
		m["block"] = body.length() < 7.0 and off(ember, body) < (0.8 if ember.guarding else 0.4)
		m["fwd"] = body.length() > t.girth() + 2.0 or not m["block"]
	if m["fwd"] and not m["block"] and t.global_position.y > ember.global_position.y + 0.4:
		m["jump"] = ember.is_on_floor()          # she is down in a gutter
	return m
