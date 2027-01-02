extends RefCounted
## What a careful player does against each of the ordinary foes that are not beaten by simply hitting them
## (scripts/world/foe_*.gd, the lodger, the skimmer, the blinker), going only by what each one shows. The bots that
## play the dungeons and tools/test_fights share it, so there is one idea of how each is beaten.
##   const FoePlay := preload("res://tools/foe_play.gd")
##   if FoePlay.handles(foe): var m: Dictionary = FoePlay.step(foe, ember)
## m: aim (a way along the ground), fwd, block, atk, jump (then atk in the air: a jump strike); flare (frames to hold the wand for a burst, 0 for none),
## ash (turn to ash now).
## Cinderlings, moths and the elites (tools/elite_play.gd) are left to the bot itself.


static func flat(a: Vector3) -> Vector3:
	return Vector3(a.x, 0, a.z)


static func off(ember: EmberPlayer, d: Vector3) -> float:
	return absf(angle_difference(ember.rotation.y, atan2(d.x, d.z)))


static func handles(t: Node) -> bool:
	return t is FoeDoorman or t is FoeHuffer or t is FoeGloam or t is FoeHark or t is FoeSinker or t is FoeSkimmer \
		or t is ShoreFoeBlinker or t is ShoreFoeLodger or t is FoeDropnest or t is ForgeSpitter or t is FoeTwigling


## Foes a bot need not go after: they cannot reach her while she keeps out of the water (and one cannot be fought
## from the bank), or they never come to her at all.
static func leave_be(t: Node, ember: EmberPlayer) -> bool:
	if t is ShoreFoeBlinker:
		return true
	if t is FoeSkimmer:
		var s := t as FoeSkimmer
		return not (s.helpless() and absf(s.global_position.y - ember.global_position.y) < 1.2)
	if t is FoeSinker:
		# a patch of ash to walk round, until she can go down it as ash herself
		return not GameState.has_item("ashform")
	return false


static func step(t: Node3D, ember: EmberPlayer) -> Dictionary:
	var d: Vector3 = flat(t.global_position - ember.global_position)
	var dist: float = d.length()
	var up: float = t.global_position.y - ember.global_position.y
	var m: Dictionary = {"aim": d, "fwd": dist > 1.4 or off(ember, d) > 0.3, "block": false, "atk": dist < 2.1 and off(ember, d) < 0.7, "jump": false, "flare": 0, "ash": false}
	if t is FoeDoorman:
		# keep in front of him till he lets the door fall, then go round to where he is bent over it
		var st: String = (t as FoeDoorman).state
		m["atk"] = false
		if st in ["rear", "fall"] and dist < 3.6:
			m["aim"] = -d + d.cross(Vector3.UP) * 0.8
			m["fwd"] = true
		elif st == "heave":
			m["atk"] = dist < 2.2 and off(ember, d) < 1.0
		else:
			var facing: bool = (ember.global_position - t.global_position).normalized().dot(t.global_basis.z) > 0.2
			if facing and dist < 4.0:
				# round him, on the side he is slow to turn to
				m["aim"] = flat(t.global_position - t.global_basis.z * 1.5 - ember.global_position) + d.cross(Vector3.UP) * 1.2
				m["fwd"] = true
			else:
				m["atk"] = dist < 2.2 and off(ember, d) < 1.0
	elif t is FoeHuffer:
		var h := t as FoeHuffer
		m["block"] = (h.state == "breathe" or h.state == "blow") and dist < FoeHuffer.RANGE + 1.0
		m["fwd"] = dist > 1.5
		m["atk"] = dist < 2.1 and up < 2.0 and off(ember, d) < 0.7 and not m["block"]
	elif t is FoeGloam:
		var g := t as FoeGloam
		if g.state in ["up", "pinned", "rise"]:
			m["atk"] = dist < 2.2 and off(ember, d) < 0.8
		elif g.state == "tell" and dist < FoeGloam.GRAB + 0.4:
			# it has stopped under her and gathers itself: out of its reach before it stands up
			m["aim"] = -d if dist > 0.1 else ember.global_basis.z
			m["fwd"] = true
			m["atk"] = false
		else:
			m["atk"] = false
			if dist < 3.4 and ember._flare_cd <= 0.0 and ember.is_on_floor() and GameState.has_item("wand"):
				m["flare"] = 32
			elif dist < 3.0 and ember.is_on_floor() and off(ember, d) < 0.4:
				m["jump"] = true            # and the blade in the air: a jump strike pins it
			elif not ember.is_on_floor():
				m["atk"] = off(ember, d) < 0.8
	elif t is FoeHark:
		var k := t as FoeHark
		if k.unaware():
			# creep up behind the shield, and one blow it never heard
			m["block"] = dist > 1.7
			m["fwd"] = dist > 1.6
			m["atk"] = dist < 2.0 and off(ember, d) < 0.6
		else:
			# stand still behind the shield: nothing to hear, and its claws stop there
			m["fwd"] = false
			m["block"] = off(ember, d) < (0.95 if ember.guarding else 0.45) or not ember.guarding
			m["atk"] = false
	elif t is FoeSinker:
		var s := t as FoeSinker
		if s.state in ["belly", "choke", "stuck"]:
			m["fwd"] = ember._ash <= 0.0 and dist > 1.5
			m["atk"] = ember._ash <= 0.0 and dist < 2.3 and off(ember, d) < 0.8
		elif s.state in ["drag", "stir", "snap"]:
			m["ash"] = ember._ash <= 0.0 and ember._ash_cd <= 0.0 and GameState.has_item("ashform")
			m["fwd"] = true
			m["atk"] = false
		else:
			m["fwd"] = ember._ash <= 0.0      # walk on to it: it has to show itself
			m["atk"] = false
	elif t is FoeSkimmer:
		var sk := t as FoeSkimmer
		m["atk"] = sk.helpless() and dist < 2.1 and off(ember, d) < 0.8
		m["fwd"] = sk.helpless() and dist > 1.4
		m["block"] = ember.swimming and sk.state in ["line", "dash"]       # under, and it goes over
	elif t is ShoreFoeLodger:
		var l := t as ShoreFoeLodger
		if l.state == "tumbled":
			m["atk"] = dist < 2.1 and off(ember, d) < 0.8
		elif l.state == "idle":
			pass                     # walk up and knock: it wakes
		elif not ember.is_on_floor():
			# in the air over it: the blade comes down on the rim, and over it goes
			m["atk"] = ember.jump_attack == 0 and off(ember, d) < 0.9
			m["fwd"] = true
		elif l.state in ["wind", "snatch"] and dist < 3.6:
			# the claw is coming: a shield only sends it back, but it spares her a heart
			m["block"] = true
			m["fwd"] = off(ember, d) > 0.35
			m["atk"] = false
		else:
			# its claw is a door and its sides are a bucket: come down on it from above
			m["atk"] = false
			m["fwd"] = dist > 2.2 or off(ember, d) > 0.3
			m["jump"] = dist < 2.9 and off(ember, d) < 0.3 and ember.jump_attack == 0
	elif t is FoeDropnest:
		var st2: String = (t as FoeDropnest).state
		if st2 == "dazed":
			m["fwd"] = dist > 1.5
			m["atk"] = dist < 2.3 and off(ember, d) < 0.7
		elif st2 == "tell" or st2 == "drop":
			m["aim"] = -d if dist > 0.3 else ember.global_basis.x
			m["fwd"] = true
			m["atk"] = false
		else:
			m["fwd"] = dist > 0.3           # stand under it to bring it down
			m["atk"] = false
	elif t is ForgeSpitter:
		m["atk"] = dist < 2.1 and off(ember, d) < 0.7
	elif t is FoeTwigling:
		# whoever holds the coal
		var tw := t as FoeTwigling
		if tw.pack_ != null and tw.pack_.coal != null and is_instance_valid(tw.pack_.coal) and tw.pack_.coal.mode == "shot":
			m["aim"] = flat(tw.pack_.coal.global_position - ember.global_position)
			m["block"] = m["aim"].length() < 6.0
			m["fwd"] = false
			m["atk"] = false
	# a shield stays facing the way it went up, and raising it turns the camera, not her: to bring it round to
	# something she lowers it and steps toward the thing first
	if m["block"] and off(ember, m["aim"]) > (0.9 if ember.guarding else 0.5):
		m["block"] = false
		m["fwd"] = true
	return m


## The one of a pack of twiglings to go for: the holder of the coal, if it is near.
static func holder(t: FoeTwigling) -> FoeTwigling:
	if t.pack_ == null:
		return t
	for f: FoeTwigling in t.pack_.living():
		if t.pack_.coal != null and is_instance_valid(t.pack_.coal) and t.pack_.coal.mode == "held" and t.pack_.coal.to_who == f:
			return f
	return t
