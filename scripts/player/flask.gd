class_name Flask
extends RefCounted
## Hot tea to take along. Three flasks in the whole world: Orra sells the first, Merrin in Slackwater the second, and Hettie
## at the Wind Camp gives the third away. Wherever tea is sold a flask can be filled (ShopMenu puts that on the counter by
## itself), and {drink} drinks one: four hearts back, once she has had time to swallow.
## Which ones she has are flags of their own; flags["flasks_full"] says how many of them hold anything.

const KINDS: Array[String] = ["orra", "merrin", "hettie"]
const HEARTS := 4
const TIME := 1.25          # seconds from reaching for it to having it away again...
const GULP := 0.80          # ...and when it does her good. Knocked out of her hands before that, nothing is lost


static func has(kind: String) -> bool:
	return GameState.flag("flask_" + kind)


static func owned() -> int:
	var n := 0
	for k in KINDS:
		n += 1 if has(k) else 0
	return n


static func full() -> int:
	return clampi(int(GameState.flags.get("flasks_full", 0)), 0, owned())


static func empties() -> int:
	return owned() - full()


## One more of them, and it comes with something in it.
static func gain(kind: String) -> void:
	if has(kind):
		return
	GameState.flags["flask_" + kind] = true
	GameState.flags["flasks_full"] = full() + 1
	GameState.items["flask"] = true
	GameState.changed.emit()


static func fill(n: int = 1) -> void:
	GameState.flags["flasks_full"] = mini(owned(), full() + n)
	GameState.changed.emit()


## Whether she could drink now; says why not, if it is something she would want to know.
static func ready_to_drink() -> bool:
	if owned() == 0:
		return false
	if full() == 0:
		GameState.toast("Your flask is empty. You can fill it wherever they sell tea." if owned() == 1 else "Your flasks are empty. You can fill them wherever they sell tea.")
		return false
	if GameState.whole():
		GameState.toast("You are not hurt. Save the tea for later.")
		return false
	return true


static func swallow() -> void:
	GameState.flags["flasks_full"] = full() - 1
	for q in HEARTS * 4:
		if not GameState.mend():
			break
	GameState.changed.emit()


## The line a tea shop gets on its counter as soon as she has something to put tea in.
static func offer(wares: Array) -> Array:
	if owned() == 0:
		return wares
	var out: Array = []
	for w: Dictionary in wares:
		out.append(w)
		if str(w["id"]) == "tea":
			out.append({"id": "fill", "name": "Fill a flask", "price": int(w["price"]), "pic": ShopPics.flask,
				"what": "Tea to take with you. Press {drink} to drink it when you need it. One flask gives you back four hearts.",
				"no": func() -> String: return "You have no empty flask. The one you have is still full." if empties() == 0 and owned() == 1 else ("All of your flasks are still full." if empties() == 0 else ""),
				"buy": func() -> String:
					fill()
					return "Your flask is full of hot tea now. Press {drink} to drink it when you need it."})
	return out
