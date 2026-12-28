class_name FolkLooks
extends RefCounted
## What everybody in the towns looks like, filled in from the little a place says about them.
##
## A `look` has: robe, hair, skin (Colors), hat ("", "straw", "crest", "hood", "cap", "kerchief"), beard, staff, apron,
## basket (bools), scale (1 = grown; under 0.85 a child). Everything else can be left out. It is worked out from those, always
## the same for the same person, unless they are in PEOPLE below (known by the colours of their robe and hair), or the
## place says:
##   sex "f"/"m"    age "child"/"young"/"grown"/"old"    tall (metres to the crown)    build -1 (thin) .. 1 (stout)
##   do     hair: "short" "crop" "swept" "bald" "fringe" "mop" "curly" "curls" "bun" "topknot" "long" "wavy" "bob" "tail"
##          "braid" "side_braid" "pigtails"
##   face   "man" "youth" "broad" "lean" "rugged" "woman" "round" "long" "strong" "fine" "old_man" "old_broad" "old_woman"
##          "old_thin" "child" "tot" (FaceMesh.KINDS);  brow, mouth, eyes (Color)
##   whiskers  "full" "long" "short" "goatee" "moustache" "walrus"
##   wear   "gown" (one long dress), "skirt" (blouse, bodice, skirt), "tunic", "vest" (shirt, waistcoat, trousers), "robe",
##          "smock" (a child's or a workman's, over trousers)
##   sleeve "long" "rolled" "puff" "wide" "short";  over: "" "shawl" "mantle" "neckcloth"
##   shirt, legs, boots, trim, leather (Colors);  shoes "boot" "high" "shoe" "clog";  plaid, bib, pouch, sash (bools)
##   stand  how they wait: "sides" "hips" "hip" "clasped" "behind" "folded"

## [robe, hair, more]
const PEOPLE: Array = [
	# Hearthvale
	[Color(0.62, 0.12, 0.10), Color(0.9, 0.9, 0.86), {"who": "Elder Cael", "sex": "m", "skin": Color(0.96, 0.75, 0.62), "age": "old", "tall": 1.80, "build": -0.3, "face": "old_man", "do": "long", "whiskers": "long", "brow": "bushy", "wear": "robe", "sleeve": "wide", "over": "mantle", "trim": Color(0.90, 0.30, 0.10), "eyes": Color(0.42, 0.56, 0.66), "mouth": "smile", "sash": true, "shirt": Color(0.86, 0.78, 0.62)}],
	[Color(0.34, 0.58, 0.38), Color(0.85, 0.55, 0.20), {"who": "Maren", "sex": "f", "skin": Color(0.98, 0.75, 0.61), "tall": 1.69, "build": 0.35, "face": "round", "do": "side_braid", "wear": "skirt", "sleeve": "rolled", "apron": true, "trim": Color(0.93, 0.78, 0.42), "shirt": Color(0.95, 0.90, 0.78), "eyes": Color(0.42, 0.62, 0.30), "mouth": "smile", "stand": "clasped"}],
	[Color(0.70, 0.52, 0.22), Color(0.15, 0.10, 0.10), {"who": "Pip", "sex": "m", "tall": 1.27, "do": "mop", "wear": "vest", "sleeve": "rolled", "legs": Color(0.34, 0.38, 0.46), "shirt": Color(0.90, 0.84, 0.70), "skin": Color(0.86, 0.62, 0.46), "eyes": Color(0.42, 0.24, 0.10), "stand": "hips", "over": "neckcloth", "trim": Color(0.78, 0.22, 0.14)}],
	[Color(0.50, 0.70, 0.55), Color(0.92, 0.78, 0.40), {"who": "Wren", "sex": "f", "skin": Color(0.99, 0.79, 0.68), "tall": 1.12, "do": "pigtails", "wear": "gown", "sleeve": "puff", "apron": true, "trim": Color(0.92, 0.42, 0.26), "eyes": Color(0.30, 0.56, 0.72)}],
	[Color(0.42, 0.30, 0.55), Color(0.55, 0.50, 0.48), {"who": "Old Tolle", "sex": "m", "skin": Color(0.90, 0.66, 0.52), "age": "old", "tall": 1.71, "build": -0.5, "face": "old_man", "do": "fringe", "whiskers": "walrus", "brow": "bushy", "wear": "vest", "sleeve": "rolled", "legs": Color(0.36, 0.33, 0.30), "shirt": Color(0.80, 0.78, 0.70), "shoes": "high", "boots": Color(0.24, 0.20, 0.18), "stand": "behind", "eyes": Color(0.46, 0.58, 0.62), "mouth": "wry", "pouch": true, "over": "neckcloth", "trim": Color(0.72, 0.52, 0.20)}],
	[Color(0.78, 0.36, 0.42), Color(0.30, 0.18, 0.30), {"who": "Ysolde", "sex": "f", "age": "young", "skin": Color(0.95, 0.72, 0.58), "tall": 1.74, "build": -0.35, "face": "fine", "do": "long", "wear": "gown", "sleeve": "puff", "trim": Color(0.96, 0.86, 0.66), "eyes": Color(0.52, 0.36, 0.62), "mouth": "smile", "stand": "clasped", "belt": true}],
	[Color(0.30, 0.22, 0.20), Color(0.85, 0.35, 0.10), {"who": "Orra", "sex": "f", "tall": 1.80, "build": 0.45, "face": "strong", "do": "topknot", "wear": "tunic", "sleeve": "short", "bib": true, "apron_c": Color(0.52, 0.30, 0.18), "legs": Color(0.30, 0.26, 0.26), "shoes": "high", "brow": "thick", "mouth": "firm", "trim": Color(0.78, 0.32, 0.14), "eyes": Color(0.40, 0.52, 0.32), "stand": "hip", "arms": 1.18}],
	[Color(0.30, 0.36, 0.52), Color(0.25, 0.16, 0.10), {"who": "Brandt", "sex": "m", "skin": Color(0.90, 0.65, 0.49), "tall": 1.84, "build": 0.15, "face": "rugged", "do": "short", "whiskers": "short", "wear": "tunic", "sleeve": "long", "over": "mantle", "trim": Color(0.78, 0.66, 0.38), "legs": Color(0.32, 0.28, 0.26), "shoes": "high", "mouth": "firm", "brow": "thick", "stand": "behind", "eyes": Color(0.36, 0.30, 0.22)}],
	[Color(0.66, 0.36, 0.22), Color(0.40, 0.24, 0.14), {"who": "Dalla", "sex": "f", "age": "young", "tall": 1.65, "build": 0.05, "face": "round", "do": "tail", "wear": "skirt", "sleeve": "rolled", "trim": Color(0.94, 0.78, 0.34), "shirt": Color(0.95, 0.88, 0.72), "shoes": "boot", "stand": "hips", "eyes": Color(0.50, 0.30, 0.12), "mouth": "smile", "skin": Color(0.92, 0.66, 0.50)}],
	[Color(0.45, 0.42, 0.52), Color(0.90, 0.90, 0.88), {"who": "Granny Iseult", "sex": "f", "skin": Color(0.98, 0.78, 0.68), "age": "old", "tall": 1.60, "build": 0.25, "face": "old_woman", "do": "bun", "hat": "", "wear": "gown", "sleeve": "long", "over": "shawl", "trim": Color(0.66, 0.30, 0.34), "eyes": Color(0.44, 0.52, 0.66), "mouth": "smile", "stick": true}],
	[Color(0.52, 0.40, 0.26), Color(0.60, 0.58, 0.55), {"who": "Bram", "sex": "m", "tall": 1.83, "build": 0.75, "face": "broad", "do": "short", "whiskers": "full", "wear": "vest", "sleeve": "rolled", "shirt": Color(0.93, 0.88, 0.78), "mouth": "smile", "legs": Color(0.40, 0.34, 0.28), "stand": "folded"}],
	[Color(0.55, 0.35, 0.50), Color(0.20, 0.13, 0.12), {"who": "Hesta", "sex": "f", "tall": 1.70, "build": -0.1, "face": "woman", "do": "bun", "wear": "skirt", "sleeve": "rolled", "shirt": Color(0.92, 0.87, 0.82), "trim": Color(0.88, 0.70, 0.40), "skin": Color(0.86, 0.62, 0.46), "eyes": Color(0.36, 0.20, 0.10), "stand": "clasped"}],
	[Color(0.52, 0.44, 0.60), Color(0.70, 0.66, 0.62), {"who": "Granny Hesta", "face": "old_woman", "sex": "f", "age": "old", "do": "bun", "over": "shawl"}],
	# Sunreach
	[Color(0.25, 0.45, 0.50), Color(0.80, 0.30, 0.12), {"who": "Vessa / Voss"}],
	[Color(0.86, 0.80, 0.66), Color(0.45, 0.30, 0.20), {"who": "Oda", "sex": "f", "build": 0.7, "face": "round", "do": "bun", "hat": "kerchief", "wear": "gown", "sleeve": "rolled", "bib": true, "trim": Color(0.80, 0.42, 0.30), "mouth": "smile"}],
	[Color(0.30, 0.42, 0.55), Color(0.20, 0.20, 0.24), {"who": "Brill", "sex": "m", "build": 0.55, "face": "broad", "do": "crop", "wear": "tunic", "sleeve": "rolled", "bib": true, "whiskers": "full", "brow": "thick", "mouth": "firm", "stand": "folded"}],
	[Color(0.62, 0.30, 0.20), Color(0.92, 0.82, 0.50), {"who": "Fruiterer Pell", "sex": "m", "age": "young", "build": -0.4, "face": "youth", "do": "short", "wear": "vest", "sleeve": "rolled"}],
	[Color(0.55, 0.40, 0.66), Color(0.25, 0.16, 0.10), {"who": "Draper Lune", "sex": "f", "build": -0.45, "face": "long", "do": "wavy", "wear": "gown", "sleeve": "long", "trim": Color(0.90, 0.80, 0.50), "mouth": "wry", "skin": Color(0.62, 0.41, 0.29), "eyes": Color(0.40, 0.24, 0.10)}],
	[Color(0.70, 0.44, 0.26), Color(0.60, 0.58, 0.55), {"who": "Potter Hask", "sex": "m", "age": "old", "build": -0.2, "face": "old_man", "do": "fringe", "whiskers": "moustache", "wear": "smock", "sleeve": "rolled", "mouth": "firm"}],
	[Color(0.85, 0.25, 0.20), Color(0.15, 0.10, 0.10), {"who": "Quill", "sex": "m", "build": 0.1, "face": "lean", "do": "swept", "whiskers": "moustache", "wear": "vest", "sleeve": "long", "plaid": true, "trim": Color(0.95, 0.78, 0.30), "mouth": "smile", "brow": "raised", "over": "neckcloth", "stand": "hips"}],
	[Color(0.22, 0.22, 0.34), Color(0.85, 0.85, 0.85), {"who": "Harrow", "sex": "m", "age": "old", "tall": 1.84, "build": -0.55, "face": "old_man", "do": "long", "whiskers": "long", "brow": "bushy", "wear": "robe", "sleeve": "wide", "trim": Color(0.68, 0.56, 0.34), "mouth": "firm", "sash": true}],
	[Color(0.75, 0.20, 0.16), Color(0.3, 0.2, 0.12), {"who": "Gate Guard", "sex": "m", "tall": 1.85, "build": 0.2, "face": "man", "do": "crop", "whiskers": "", "wear": "tunic", "sleeve": "long", "over": "mantle", "shoes": "high", "trim": Color(0.88, 0.70, 0.30), "mouth": "firm", "plaid": false, "stand": "behind"}],
	[Color(0.75, 0.20, 0.16), Color(0.2, 0.15, 0.12), {"who": "Gate Guard", "sex": "m", "tall": 1.83, "build": 0.45, "face": "broad", "do": "short", "whiskers": "walrus", "wear": "tunic", "sleeve": "long", "over": "mantle", "shoes": "high", "trim": Color(0.88, 0.70, 0.30), "mouth": "firm", "plaid": false, "stand": "behind"}],
	[Color(0.40, 0.56, 0.40), Color(0.50, 0.28, 0.14), {"who": "Anwen", "sex": "f", "build": 0.3, "face": "round", "do": "curls", "wear": "skirt", "sleeve": "puff", "mouth": "smile", "over": "shawl", "trim": Color(0.90, 0.62, 0.28)}],
	[Color(0.50, 0.38, 0.26), Color(0.20, 0.14, 0.10), {"who": "Carter Bram", "sex": "m", "build": 0.9, "face": "broad", "do": "crop", "whiskers": "short", "wear": "vest", "sleeve": "rolled", "skin": Color(0.66, 0.44, 0.31), "eyes": Color(0.34, 0.20, 0.09)}],
	[Color(0.86, 0.50, 0.20), Color(0.30, 0.18, 0.10), {"who": "Tibb", "sex": "m", "do": "mop", "wear": "smock"}],
	[Color(0.40, 0.60, 0.80), Color(0.85, 0.55, 0.20), {"who": "Sorrel", "sex": "f", "do": "braid", "wear": "gown"}],
	[Color(0.72, 0.24, 0.16), Color(0.32, 0.18, 0.10), {"who": "Petra", "sex": "f", "build": 0.0, "face": "fine", "do": "tail", "wear": "tunic", "sleeve": "long", "load": "letters", "trim": Color(0.95, 0.80, 0.36), "legs": Color(0.24, 0.26, 0.38), "mouth": "smile", "pouch": true}],
	[Color(0.42, 0.46, 0.34), Color(0.90, 0.90, 0.88), {"who": "Old Abel", "sex": "m", "age": "old", "tall": 1.66, "build": -0.4, "face": "old_man", "do": "fringe", "whiskers": "full", "brow": "bushy", "wear": "vest", "sleeve": "long", "stick": true, "mouth": "smile", "over": "neckcloth"}],
	[Color(0.55, 0.22, 0.42), Color(0.18, 0.12, 0.12), {"who": "Sella", "sex": "f", "build": -0.2, "face": "woman", "do": "side_braid", "hat": "kerchief", "wear": "gown", "sleeve": "rolled", "skin": Color(0.72, 0.49, 0.35), "eyes": Color(0.36, 0.20, 0.09), "bib": true, "apron_c": Color(0.40, 0.50, 0.72)}],
	[Color(0.36, 0.50, 0.66), Color(0.74, 0.44, 0.20), {"who": "Magda", "sex": "f", "build": 0.6, "face": "round", "do": "bun", "wear": "gown", "sleeve": "rolled", "bib": true, "stand": "hips"}],
	[Color(0.24, 0.36, 0.42), Color(0.40, 0.28, 0.18), {"who": "Corwin", "sex": "m", "build": 0.25, "face": "man", "do": "wavy", "whiskers": "full", "wear": "vest", "sleeve": "rolled", "shoes": "high", "mouth": "smile", "over": "neckcloth"}],
	[Color(0.90, 0.72, 0.25), Color(0.20, 0.12, 0.08), {"who": "Kit", "sex": "m", "do": "curly", "wear": "vest", "sleeve": "rolled", "skin": Color(0.58, 0.38, 0.26), "eyes": Color(0.30, 0.17, 0.08)}],
	[Color(0.40, 0.62, 0.40), Color(0.82, 0.46, 0.18), {"who": "Dill", "sex": "f", "do": "bob", "wear": "smock"}],
	[Color(0.30, 0.46, 0.62), Color(0.52, 0.30, 0.14), {"who": "Wim", "sex": "m", "do": "mop", "wear": "smock", "stand": "sides"}],
	[Color(0.42, 0.62, 0.66), Color(0.70, 0.56, 0.30), {"who": "Tobias", "sex": "m", "build": -0.3, "face": "youth", "do": "short", "whiskers": "goatee", "wear": "tunic", "sleeve": "rolled", "bib": true, "apron_c": Color(0.46, 0.32, 0.22)}],
	[Color(0.56, 0.38, 0.22), Color(0.26, 0.18, 0.12), {"who": "Rolf", "sex": "m", "tall": 1.84, "build": 0.7, "face": "rugged", "do": "crop", "whiskers": "full", "wear": "vest", "sleeve": "rolled", "bib": true, "apron_c": Color(0.44, 0.28, 0.18), "brow": "thick"}],
	[Color(0.50, 0.44, 0.40), Color(0.64, 0.62, 0.60), {"who": "Odger", "sex": "m", "age": "old", "build": 0.4, "face": "old_broad", "do": "fringe", "whiskers": "moustache", "wear": "vest", "sleeve": "long", "stand": "behind"}],
	[Color(0.34, 0.52, 0.28), Color(0.58, 0.36, 0.18), {"who": "Lorcan", "sex": "m", "build": -0.35, "face": "youth", "do": "wavy", "whiskers": "short", "wear": "tunic", "sleeve": "rolled", "mouth": "smile"}],
	[Color(0.66, 0.54, 0.70), Color(0.86, 0.84, 0.80), {"who": "Mrs Amble", "sex": "f", "age": "old", "build": 0.3, "face": "old_woman", "do": "curly", "wear": "gown", "sleeve": "long", "over": "shawl", "mouth": "smile"}],
	[Color(0.22, 0.20, 0.24), Color(0.80, 0.34, 0.12), {"who": "Nettie", "sex": "f", "age": "young", "tall": 1.64, "build": -0.5, "face": "fine", "do": "curls", "wear": "vest", "sleeve": "rolled", "trim": Color(0.76, 0.22, 0.16), "mouth": "wry", "over": "neckcloth", "stand": "hips"}],
	[Color(0.50, 0.26, 0.18), Color(0.30, 0.16, 0.10), {"who": "Greta", "sex": "f", "tall": 1.79, "build": 0.75, "face": "strong", "do": "topknot", "wear": "tunic", "sleeve": "short", "bib": true, "apron_c": Color(0.50, 0.32, 0.20), "mouth": "smile", "stand": "hips", "arms": 1.2}],
	[Color(0.18, 0.22, 0.44), Color(0.88, 0.86, 0.94), {"who": "Isolde", "sex": "f", "build": -0.5, "face": "fine", "do": "long", "wear": "robe", "sleeve": "wide", "trim": Color(0.88, 0.80, 0.52), "sash": true, "eyes": Color(0.52, 0.56, 0.80), "skin": Color(0.96, 0.80, 0.72)}],
	[Color(0.24, 0.44, 0.38), Color(0.78, 0.40, 0.16), {"who": "Bettina", "sex": "f", "build": 0.35, "face": "round", "do": "curls", "wear": "skirt", "sleeve": "puff", "mouth": "smile"}],
	[Color(0.50, 0.44, 0.56), Color(0.92, 0.90, 0.88), {"who": "Granny Ines", "sex": "f", "age": "old", "tall": 1.60, "face": "old_thin", "do": "bun", "wear": "gown", "sleeve": "long", "over": "shawl", "mouth": "smile"}],
	# the field, the ranch, the road
	[Color(0.30, 0.52, 0.30), Color(0.92, 0.62, 0.20), {"who": "Tansy", "sex": "f", "tall": 1.76, "build": 0.6, "face": "strong", "do": "side_braid", "wear": "vest", "sleeve": "rolled", "shoes": "high", "mouth": "smile", "stand": "hips"}],
	[Color(0.30, 0.55, 0.78), Color(0.92, 0.80, 0.40), {"who": "Jory", "sex": "m", "age": "young", "build": -0.6, "face": "youth", "do": "swept", "wear": "vest", "sleeve": "rolled", "mouth": "smile", "brow": "raised"}],
	[Color(0.60, 0.50, 0.30), Color(0.70, 0.68, 0.64), {"who": "Hobb", "sex": "m", "age": "old", "build": 0.8, "face": "old_broad", "do": "fringe", "whiskers": "walrus", "wear": "smock", "sleeve": "rolled", "stoop": 0.03}],
	[Color(0.50, 0.30, 0.45), Color(0.15, 0.12, 0.12), {"who": "Idris", "sex": "m", "build": 0.0, "face": "man", "do": "short", "whiskers": "full", "wear": "robe", "sleeve": "wide", "skin": Color(0.55, 0.36, 0.25), "eyes": Color(0.32, 0.18, 0.08), "trim": Color(0.90, 0.68, 0.26), "sash": true}],
	[Color(0.36, 0.44, 0.30), Color(0.55, 0.50, 0.46), {"who": "Ansel", "sex": "m", "build": -0.35, "face": "lean", "do": "short", "whiskers": "short", "wear": "tunic", "sleeve": "long", "shoes": "high", "pouch": true}],
	[Color(0.70, 0.46, 0.20), Color(0.20, 0.16, 0.14), {"who": "Pell the pedlar", "sex": "m", "build": -0.3, "face": "lean", "do": "tail", "whiskers": "goatee", "wear": "vest", "sleeve": "long", "plaid": true, "pouch": true, "skin": Color(0.74, 0.50, 0.36), "eyes": Color(0.36, 0.22, 0.10)}],
	[Color(0.36, 0.40, 0.50), Color(0.45, 0.36, 0.24), {"who": "Plum", "sex": "m", "build": 0.5, "face": "broad", "do": "fringe", "whiskers": "moustache", "wear": "vest", "sleeve": "long", "mouth": "firm", "brow": "raised", "pouch": true}],
	# Highbough, the wind camp
	[Color(0.26, 0.40, 0.28), Color(0.80, 0.80, 0.78), {"who": "Nestwarden Ysolde", "sex": "f", "age": "old", "tall": 1.70, "build": -0.5, "face": "old_thin", "do": "braid", "wear": "robe", "sleeve": "wide", "mouth": "firm", "trim": Color(0.72, 0.58, 0.30)}],
	[Color(0.62, 0.36, 0.20), Color(0.32, 0.18, 0.10), {"who": "Hob", "sex": "m", "build": 1.0, "face": "broad", "do": "curly", "whiskers": "", "wear": "vest", "sleeve": "rolled", "bib": true, "mouth": "smile"}],
	[Color(0.34, 0.44, 0.58), Color(0.70, 0.62, 0.50), {"who": "Old Fenn", "sex": "m", "age": "old", "build": -0.4, "whiskers": "long", "wear": "tunic"}],
	[Color(0.80, 0.46, 0.22), Color(0.22, 0.12, 0.08), {"who": "Linnet", "sex": "f", "do": "bob", "wear": "smock"}],
	[Color(0.48, 0.34, 0.46), Color(0.60, 0.28, 0.12), {"who": "Corrie", "sex": "f", "age": "young", "build": -0.3, "face": "fine", "do": "wavy", "wear": "skirt", "sleeve": "puff"}],
	[Color(0.62, 0.26, 0.18), Color(0.82, 0.80, 0.76), {"who": "Hettie", "sex": "f", "age": "old", "build": 0.35, "face": "old_woman", "do": "braid", "wear": "skirt", "sleeve": "rolled", "mouth": "smile"}],
	[Color(0.22, 0.44, 0.50), Color(0.18, 0.13, 0.11), {"who": "Gil", "sex": "m", "build": -0.2, "face": "man", "do": "short", "whiskers": "short", "wear": "vest", "sleeve": "rolled", "mouth": "wry", "skin": Color(0.60, 0.40, 0.28), "eyes": Color(0.36, 0.22, 0.10)}],
	[Color(0.80, 0.58, 0.24), Color(0.40, 0.18, 0.10), {"who": "Nance", "sex": "f", "build": 0.1, "face": "strong", "do": "topknot", "wear": "vest", "sleeve": "rolled", "mouth": "firm", "stand": "hips"}],
	[Color(0.40, 0.42, 0.30), Color(0.70, 0.52, 0.30), {"who": "Barney", "sex": "m", "build": 0.1, "face": "lean", "do": "swept", "whiskers": "moustache", "wear": "vest", "sleeve": "long", "brow": "raised", "plaid": true}],
	[Color(0.92, 0.72, 0.28), Color(0.16, 0.10, 0.08), {"who": "Sukie", "sex": "f", "do": "pigtails", "wear": "gown", "skin": Color(0.62, 0.41, 0.29), "eyes": Color(0.32, 0.18, 0.08)}],
	[Color(0.46, 0.34, 0.44), Color(0.90, 0.88, 0.84), {"who": "Old Fenn of the camp", "sex": "m", "age": "old", "tall": 1.64, "build": -0.6, "face": "old_man", "do": "fringe", "whiskers": "long", "brow": "bushy", "wear": "robe", "sleeve": "wide", "stick": true}],
	# Cinderford
	[Color(0.56, 0.24, 0.16), Color(0.30, 0.22, 0.18), {"who": "Marta", "sex": "f", "tall": 1.74, "build": 0.15, "face": "strong", "do": "crop", "wear": "vest", "sleeve": "rolled", "shoes": "high", "mouth": "firm", "stand": "folded", "pouch": true}],
	[Color(0.34, 0.44, 0.26), Color(0.72, 0.70, 0.66), {"who": "Otho", "sex": "m", "age": "old", "build": 0.5, "face": "old_broad", "do": "fringe", "whiskers": "full", "wear": "smock", "mouth": "smile"}],
	[Color(0.30, 0.50, 0.56), Color(0.76, 0.40, 0.20), {"who": "Dilly", "sex": "f", "build": 0.85, "face": "round", "do": "curls", "wear": "gown", "sleeve": "short", "mouth": "smile", "stand": "hips"}],
	[Color(0.62, 0.50, 0.28), Color(0.20, 0.16, 0.14), {"who": "Cuthbert", "sex": "m", "build": -0.55, "face": "lean", "do": "swept", "wear": "vest", "sleeve": "long", "mouth": "firm", "brow": "raised", "stand": "clasped"}],
	[Color(0.48, 0.28, 0.42), Color(0.86, 0.84, 0.80), {"who": "Mrs Winnow", "sex": "f", "age": "old", "build": 0.75, "face": "old_woman", "do": "bun", "wear": "gown", "sleeve": "rolled", "mouth": "smile", "bib": true}],
	[Color(0.36, 0.34, 0.40), Color(0.90, 0.88, 0.85), {"who": "Enoch", "sex": "m", "age": "old", "tall": 1.66, "build": 0.2, "face": "old_man", "do": "bald", "whiskers": "full", "wear": "vest", "sleeve": "rolled", "shoes": "high", "mouth": "wry"}],
	[Color(0.70, 0.62, 0.52), Color(0.44, 0.26, 0.16), {"who": "Rhoda", "sex": "f", "build": 0.3, "face": "strong", "do": "bun", "hat": "kerchief", "wear": "skirt", "sleeve": "rolled", "mouth": "firm", "brow": "raised"}],
	[Color(0.24, 0.30, 0.42), Color(0.60, 0.44, 0.24), {"who": "Silas", "sex": "m", "age": "old", "build": -0.4, "face": "old_man", "do": "short", "whiskers": "short", "wear": "tunic", "sleeve": "long"}],
	[Color(0.82, 0.48, 0.18), Color(0.24, 0.15, 0.10), {"who": "Perkin", "sex": "m", "do": "mop", "wear": "vest"}],
	# Slackwater and the shore
	[Color(0.18, 0.34, 0.52), Color(0.82, 0.82, 0.84), {"who": "Ishbel", "sex": "f", "age": "old", "tall": 1.75, "build": 0.2, "face": "old_thin", "do": "braid", "wear": "robe", "sleeve": "wide", "over": "shawl", "mouth": "firm"}],
	[Color(0.50, 0.36, 0.26), Color(0.92, 0.90, 0.86), {"who": "Corm", "sex": "m", "age": "old", "build": 0.3, "face": "old_man", "do": "fringe", "whiskers": "full", "wear": "tunic", "sleeve": "long", "shoes": "high"}],
	[Color(0.66, 0.24, 0.30), Color(0.20, 0.13, 0.12), {"who": "Merrin", "sex": "f", "build": 0.0, "face": "long", "do": "bob", "wear": "gown", "sleeve": "rolled", "mouth": "wry", "skin": Color(0.74, 0.50, 0.36), "eyes": Color(0.38, 0.22, 0.10), "stand": "folded"}],
	[Color(0.34, 0.32, 0.36), Color(0.52, 0.30, 0.16), {"who": "Dob", "sex": "m", "age": "young", "tall": 1.85, "build": 0.6, "face": "youth", "do": "short", "wear": "vest", "sleeve": "rolled", "shoes": "high", "mouth": "smile", "arms": 1.15}],
	[Color(0.90, 0.72, 0.36), Color(0.70, 0.34, 0.16), {"who": "Hessie", "sex": "f", "build": 0.55, "face": "round", "do": "curls", "wear": "skirt", "sleeve": "puff", "mouth": "smile"}],
	[Color(0.30, 0.60, 0.44), Color(0.85, 0.62, 0.28), {"who": "Tuck", "sex": "m", "do": "mop", "wear": "vest"}],
	[Color(0.86, 0.46, 0.34), Color(0.18, 0.12, 0.12), {"who": "Nell", "sex": "f", "do": "bob", "wear": "smock", "skin": Color(0.74, 0.50, 0.36), "eyes": Color(0.36, 0.20, 0.08)}],
	[Color(0.24, 0.30, 0.34), Color(0.66, 0.60, 0.54), {"who": "Halden", "sex": "m", "build": -0.3, "face": "rugged", "do": "short", "whiskers": "full", "wear": "tunic", "sleeve": "long", "shoes": "high"}],
	[Color(0.82, 0.58, 0.20), Color(0.32, 0.18, 0.12), {"who": "Moll", "sex": "f", "build": 0.45, "face": "round", "do": "wavy", "wear": "tunic", "sleeve": "long", "shoes": "high", "mouth": "smile"}],
	[Color(0.20, 0.36, 0.42), Color(0.88, 0.86, 0.80), {"who": "Eben", "sex": "m", "age": "old", "build": -0.55, "face": "old_man", "do": "long", "whiskers": "long", "wear": "robe", "sleeve": "wide"}],
	# the gorge, the Ashlands, the Keep
	[Color(0.42, 0.20, 0.26), Color(0.88, 0.87, 0.84), {"who": "Dorrit", "sex": "f", "age": "old", "build": 0.1, "face": "old_thin", "do": "bun", "wear": "gown", "sleeve": "long", "over": "shawl", "mouth": "firm"}],
	[Color(0.30, 0.36, 0.30), Color(0.36, 0.28, 0.22), {"who": "Clem", "sex": "m", "tall": 1.85, "build": 0.4, "face": "rugged", "do": "short", "whiskers": "walrus", "wear": "vest", "sleeve": "rolled", "shoes": "high", "brow": "raised"}],
	[Color(0.76, 0.52, 0.20), Color(0.40, 0.26, 0.16), {"who": "Bea", "sex": "f", "do": "side_braid", "wear": "smock"}],
	[Color(0.28, 0.34, 0.48), Color(0.46, 0.40, 0.36), {"who": "Ambrose of the gorge", "sex": "m", "build": 0.2, "face": "man", "do": "wavy", "whiskers": "full", "wear": "tunic", "sleeve": "long", "mouth": "smile"}],
	[Color(0.72, 0.34, 0.20), Color(0.82, 0.80, 0.77), {"who": "Dorcas", "sex": "f", "age": "old", "build": 0.0, "face": "old_thin", "do": "bun", "hat": "kerchief", "wear": "gown", "sleeve": "rolled", "mouth": "firm", "bib": true}],
	[Color(0.22, 0.30, 0.46), Color(0.72, 0.50, 0.26), {"who": "Ned", "sex": "m", "age": "young", "build": -0.55, "face": "youth", "do": "short", "wear": "tunic", "sleeve": "long", "brow": "raised", "pouch": true, "stand": "clasped"}],
	[Color(0.34, 0.42, 0.32), Color(0.60, 0.57, 0.52), {"who": "Ambrose the painter", "sex": "m", "age": "old", "build": -0.2, "face": "old_man", "do": "wavy", "whiskers": "goatee", "wear": "smock", "sleeve": "rolled"}],
	[Color(0.33, 0.36, 0.50), Color(0.84, 0.82, 0.80), {"who": "Agnes", "sex": "f", "age": "old", "build": 0.4, "face": "old_woman", "do": "bun", "wear": "gown", "sleeve": "rolled", "mouth": "smile"}],
]

const SKINS: Array[Color] = [Color(0.98, 0.74, 0.60), Color(0.96, 0.72, 0.58), Color(0.93, 0.68, 0.53), Color(0.99, 0.79, 0.68), Color(0.86, 0.62, 0.46), Color(0.74, 0.50, 0.36), Color(0.58, 0.38, 0.26)]
const IRISES: Array[Color] = [Color(0.44, 0.26, 0.11), Color(0.52, 0.34, 0.14), Color(0.36, 0.54, 0.66), Color(0.38, 0.54, 0.30), Color(0.46, 0.50, 0.52)]
const TRIMS: Array[Color] = [Color(0.92, 0.76, 0.40), Color(0.78, 0.28, 0.18), Color(0.26, 0.42, 0.58), Color(0.90, 0.84, 0.70), Color(0.42, 0.54, 0.30), Color(0.62, 0.34, 0.50)]
const LINENS: Array[Color] = [Color(0.94, 0.90, 0.80), Color(0.88, 0.82, 0.70), Color(0.84, 0.86, 0.84), Color(0.92, 0.84, 0.74)]
const TROUSERS: Array[Color] = [Color(0.36, 0.30, 0.25), Color(0.30, 0.32, 0.38), Color(0.44, 0.38, 0.28), Color(0.30, 0.25, 0.24), Color(0.38, 0.40, 0.34)]
const HIDES: Array[Color] = [Color(0.36, 0.20, 0.12), Color(0.28, 0.17, 0.12), Color(0.46, 0.29, 0.16), Color(0.24, 0.19, 0.18)]

static var _known: Dictionary = {}


static func _id(robe: Color, hair: Color) -> String:
	return robe.to_html(false) + hair.to_html(false)


## Everything about somebody, nothing left out. The place's own words win over PEOPLE, and those over chance.
static func full(look: Dictionary) -> Dictionary:
	if _known.is_empty():
		for e: Array in PEOPLE:
			_known[_id(e[0], e[1])] = e[2]
	var robe: Color = look.get("robe", Color(0.30, 0.50, 0.65))
	var hair: Color = look.get("hair", Color(0.45, 0.25, 0.12))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_id(robe, hair) + str(look.get("hat", "")) + str(look.get("scale", 1.0)))
	var o: Dictionary = look.duplicate()
	var known: Dictionary = _known.get(_id(robe, hair), {})
	# (the two who share a robe and red hair: the stallholder has her apron, the peddler his straw hat)
	if known.get("who", "") == "Vessa / Voss":
		known = {"sex": "f", "build": -0.1, "face": "woman", "do": "wavy", "wear": "skirt", "sleeve": "puff", "mouth": "wry", "stand": "hip"} if look.get("apron", false) else {"sex": "m", "build": 0.4, "face": "broad", "do": "curly", "whiskers": "full", "wear": "vest", "sleeve": "rolled", "mouth": "smile", "pouch": true}
	for k: String in known:
		# (hats and aprons said by the place stand, except where somebody is known never to wear one)
		if not look.has(k) or k == "hat":
			o[k] = known[k]
	var pick := func(list: Array) -> Variant: return list[rng.randi() % list.size()]
	var say := func(k: String, v: Variant) -> void:
		if not o.has(k):
			o[k] = v
	var size: float = look.get("scale", 1.0)
	say.call("robe", robe)
	say.call("hair", hair)
	say.call("hat", "")
	for k2: String in ["beard", "staff", "apron", "basket", "bib", "pouch", "plaid", "sash", "stick"]:
		if k2 != "plaid" and k2 != "pouch":
			say.call(k2, false)
	var grey: bool = minf(hair.r, minf(hair.g, hair.b)) > 0.47 and maxf(hair.r, maxf(hair.g, hair.b)) - minf(hair.r, minf(hair.g, hair.b)) < 0.16
	say.call("age", "child" if size < 0.85 else "old" if grey else "grown")
	say.call("sex", "m" if o["beard"] else pick.call(["f", "m"]))
	var child: bool = o["age"] == "child"
	var old: bool = o["age"] == "old"
	var man: bool = o["sex"] == "m"
	if child:
		say.call("tall", clampf(remap(size, 0.68, 0.82, 1.08, 1.30), 1.05, 1.32))
	else:
		say.call("tall", clampf((1.79 if man else 1.69) * (1.0 + (size - 1.0) * 0.35) + rng.randf_range(-0.04, 0.04) - (0.04 if old else 0.0), 1.60, 1.85))
	say.call("build", rng.randf_range(-0.25, 0.25) if child else rng.randf_range(-0.6, 0.75))
	say.call("face", ("tot" if float(o["tall"]) < 1.17 else "child") if child else pick.call(["old_man", "old_man", "old_broad"]) if old and man else pick.call(["old_woman", "old_thin"]) if old else pick.call(["man", "broad", "lean", "rugged", "youth"]) if man else pick.call(["woman", "round", "long", "strong", "fine"]))
	say.call("do", pick.call(["mop", "mop", "curly", "short"]) if child and man else pick.call(["pigtails", "bob", "braid", "side_braid", "curls"]) if child else pick.call(["fringe", "fringe", "short", "bald"]) if old and man else pick.call(["bun", "bun", "braid", "curly"]) if old else pick.call(["short", "swept", "crop", "curly", "tail"]) if man else pick.call(["bun", "long", "braid", "side_braid", "wavy", "curls", "tail", "bob"]))
	say.call("whiskers", "" if child or not man else pick.call(["full", "full", "long", "short"]) if o["beard"] else pick.call(["", "", "moustache", "short", ""]))
	say.call("brow", "thin" if not man or child else "bushy" if old else pick.call(["thick", "thick", "thin"]))
	say.call("mouth", "small" if child else pick.call(["smile", "smile", "firm", "wry"]))
	say.call("wear", pick.call(["vest", "smock", "tunic"]) if child and man else pick.call(["gown", "smock", "skirt"]) if child else "robe" if o["staff"] else pick.call(["tunic", "vest", "vest"]) if man else pick.call(["gown", "skirt", "skirt"]))
	say.call("sleeve", "wide" if o["wear"] == "robe" else pick.call(["long", "rolled"]) if man else pick.call(["puff", "long", "rolled"]))
	say.call("over", "shawl" if old and not man and rng.randf() < 0.6 else "neckcloth" if rng.randf() < 0.25 else "")
	if o["over"] == "shawl" and o["sleeve"] == "puff":       # (a puffed shoulder has no room under a shawl)
		o["sleeve"] = "long"
	say.call("skin", SKINS[mini(rng.randi() % 9, 6)] if hair.get_luminance() < 0.25 and not grey else SKINS[rng.randi() % 4])
	say.call("eyes", pick.call(IRISES))
	say.call("trim", pick.call(TRIMS))
	say.call("shirt", pick.call(LINENS))
	say.call("legs", pick.call(TROUSERS))
	say.call("leather", pick.call(HIDES))
	say.call("boots", pick.call(HIDES))
	say.call("shoes", "shoe" if (o["wear"] == "gown" or o["wear"] == "skirt") and rng.randf() < 0.6 else "boot")
	say.call("plaid", rng.randf() < 0.18)
	say.call("pouch", not child and (o["wear"] == "vest" or o["wear"] == "tunic") and rng.randf() < 0.4)
	say.call("belt", o["wear"] in ["tunic", "vest", "smock", "robe"])
	say.call("apron_c", pick.call([Color(0.95, 0.92, 0.84), Color(0.90, 0.84, 0.72), Color(0.82, 0.86, 0.86)]))
	say.call("load", pick.call(["fruit", "eggs", "fruit"]))
	say.call("stand", pick.call(["sides", "hips", "behind", "folded", "sides", "hip"]) if man else pick.call(["clasped", "sides", "hip", "clasped", "hips"]))
	say.call("stoop", 0.13 if old and man else 0.10 if old else 0.0)
	say.call("arms", 1.0)
	if o["whiskers"] == "" and look.get("beard", false):
		o["whiskers"] = "full"
	return o
