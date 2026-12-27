class_name AfterWords
extends RefCounted
## What people say once the game has been finished. Nobody knows exactly what she did; most of them have noticed something.
## Villager._talk asks here with what it was about to say, and is given these instead, one after another, the last one from
## then on. Errands, shops and anything a `lead` says come first, as always: only ordinary lines are replaced.
## The key is the name as it stands before the colon. "area:Name" is somebody who shares a name with somebody elsewhere.

const WORDS := {
	# Hearthvale
	"Maren": ["Maren: \"There you are, dear! Come and look at the garlands. Everybody helped. Pip fell off the ladder twice, and he's very proud of it.\"",
		"Maren: \"I woke up early that morning, and the whole sky was gold. I don't know what you did down there, Ember, but I'm so glad you came home.\""],
	"Bram": ["Bram: \"I baked twelve loaves today and they're all gone already. Nobody in this village had any appetite for years. I never noticed until now.\"",
		"Bram: \"There's always a loaf here for you. You don't have to ask.\""],
	"Pip": ["Pip: \"The quiet man is gone! I looked for him three nights in a row. I think he went home. Do you know where he lived?\"",
		"Pip: \"When I grow up, I want to have hair like yours.\""],
	"Wren": ["Wren: \"We have a new game now. Nobody has to be the ash anymore! We're all phoenixes, and we just run around.\"",
		"Wren: \"I saw a really big bird, Ember. Bigger than our house! Mum says I dreamed it, but Pip saw it too.\""],
	"Old Tolle": ["Old Tolle: \"I caught something today! It was a boot, but still. It's a start.\"",
		"Old Tolle: \"I wrote in my log this morning. For forty years I've written: nothing today. Today I wrote: something. I couldn't think of a better word.\""],
	"Ysolde": ["Ysolde: \"You look tired, and you look happy. I haven't seen you look like both before. Sit down for a minute, will you?\"",
		"Ysolde: \"I grew those white flowers from seed, year after year, and they never came up. Then they all came up in one night.\""],
	"Granny Iseult": ["Granny Iseult: \"I slept the whole night through, and I dreamed about you. You were very old in the dream, much older than me. And you were laughing.\"",
		"Granny Iseult: \"You won't be off again too soon, will you? No, don't answer that. Just come and sit with me sometimes.\""],
	"Hesta": ["Hesta: \"Both of my children slept until nine this morning. NINE! Whatever you did, Ember, thank you.\"",
		"Hesta: \"Pip drew a new picture for you. It's outside, on his slate. He used all of my orange chalk.\""],
	"Watchman Brandt": ["Watchman Brandt: \"The north gate stays open now. I still stand here, though. I like it, and somebody has to say good morning to people.\"",
		"Watchman Brandt: \"I tell everybody that I was the one who let you through that gate. I hope you don't mind.\""],
	"Henkeeper Dalla": ["Henkeeper Dalla: \"I took the lock off the pen, and they all came back for dinner anyway. I'm not crying, I have straw in my eye.\""],
	"Smith Orra": ["Smith Orra: \"Look at that shield! It has a dent for every place you've been. Don't let me fix them. I think you should keep them.\""],
	# Sunreach
	"Bellwarden Harrow": ["Bellwarden Harrow: \"I rang the bell the morning the sky turned gold. Nobody told me to. My family has waited nine hundred years for a good reason, and I thought that was one.\"",
		"Bellwarden Harrow: \"She told us to ring it until she came back. So now I'm wondering whether I can stop. But I think I'll keep ringing it. I've got used to it.\""],
	"Draper Lune": ["Draper Lune: \"I've started selling red cloth again. I sold all of it in one morning! Everybody said the same thing: it just felt like the right day for it.\""],
	"Potter Hask": ["Potter Hask: \"I made a pot with a bird on it, and I've never made such a good one. Please don't break that one.\""],
	"Fruiterer Pell": ["Fruiterer Pell: \"The apple trees at Millbrook are blossoming, and they still have apples on them! Hobb says he has never seen anything like it.\""],
	"Marketgoer Anwen": ["Marketgoer Anwen: \"They say the bridge at Hearthvale is still broken, but people wave to each other across it now. I went there just to wave.\""],
	"Carter Bram": ["Carter Bram: \"I drove home in the dark last night, and for once I wasn't scared. I sang the whole way. I'm not sure the horse liked it.\""],
	"Tibb": ["Tibb: \"A giant bird flew over the square! My hat blew off! It was the best day of my LIFE!\""],
	"Sorrel": ["Sorrel: \"I found a feather in the fountain, and it's still warm. I'm not giving it to anybody. You can hold it for a bit, if you want.\""],
	# the field
	"Miller Hobb": ["Miller Hobb: \"There's been no light in the keep at night, not for days. I looked. I've started to leave my curtains open.\""],
	"Caravaner Idris": ["Caravaner Idris: \"I've been on this road for forty years, and this is the first time that I haven't wanted to be somewhere else. Will you have some tea?\""],
	# Cinderford
	"Mrs Winnow": ["Mrs Winnow: \"There's a pie on the table with your name on it, love. A whole one. I remembered what my great-gran told me about that girl, and I just felt like baking it.\""],
	"Old Enoch": ["Old Enoch: \"I'm ninety-one, and this morning I went down the Ash Run on a tray. Don't tell Dilly.\""],
	"Perkin": ["Perkin: \"The whole sky was on FIRE, but in a nice way! Did you see it? Where were you?\""],
	# the Wind Camp
	"Hettie": ["Hettie: \"All of the kites pulled toward your village that morning, every single one. We just stood there and held on to the strings. It was lovely.\""],
	"canyon:Old Fenn": ["Old Fenn: \"My grandfather's grandfather saw a girl jump off that ledge, and she never came down. I always thought that was a sad story. I don't think so anymore.\""],
	"Nance": ["Nance: \"I'm sewing a new girl on the big kite. I can't get the face right. Could you hold still for a minute? Just like that. Thank you.\""],
	# Highbough
	"Hob": ["Hob: \"There were nine birds on my deck this morning, and they ate all my mushrooms. I was so happy that I made some more.\""],
	"Linnet": ["Linnet: \"There's a real nest right outside my window! I say good night to them, and one of them says something back.\""],
	# Slackwater
	"Dob": ["Dob: \"We don't put out the lanterns anymore. Everybody has come home. Well, we did it last night, but only because it's pretty.\""],
	"Nell": ["Nell: \"I saw a bird on FIRE fly over the sea! It wasn't hurt, though. It was just like that.\""],
	# Underbridge and the Ashlands (said from their own files, when their errands are done)
	"gorge:Clem": ["Clem: \"I saw it from under the bridge. It was a big gold light, up there in the gap, and all the posts went tonng at the same time. I nearly fell in the river!\""],
	"gorge:Bea": ["Bea: \"I made a boat for you! It has a bird on the front. I put it in the river, and it didn't come back, so I think it's a very good one.\""],
	"gorge:Dorrit": ["Dorrit: \"Something warm came down the river that morning. All the ice in my kettle melted. I thought about my mother, and it didn't hurt for once.\""],
	"ashlands:Dorcas": ["Dorcas: \"It rained yesterday! Real rain, for the first time in thirty-one years. There's something green next to my step. I don't know what it is, but I've put a little fence around it.\""],
	"ashlands:Ned": ["Ned: \"I have a new letter to deliver, and it's for you! Well, it was. It got wet, and all I can read is: thank you.\""],
}
## These are only at home, asleep or shut at night, and say so.
const NOT_AT_NIGHT: Array[String] = ["Bram", "Hesta", "Pip", "Fruiterer Pell", "Carter Bram", "Henkeeper Dalla", "Smith Orra", "Watchman Brandt"]


static func lines_for(who: String, area: String) -> Array:
	return WORDS.get(area + ":" + who, WORDS.get(who, []))


## `text` is what somebody was about to say; what they say instead, if it is all over.
static func instead(v: Node, text: String) -> String:
	if not GameState.flag("game_done") or v.has_meta("after_own") or not text.contains(": \""):
		return text
	var who: String = text.get_slice(":", 0)
	if GameState.is_night() and who in NOT_AT_NIGHT:
		return text
	var said: Array = lines_for(who, _area(v))
	if said.is_empty():
		return text
	var n: int = int(v.get_meta("after_n", 0))
	v.set_meta("after_n", n + 1)
	return str(said[mini(n, said.size() - 1)])


## The first time she talks to somebody after coming here: their line, once; "" from then on. For those with other business.
static func once(v: Node, who: String) -> String:
	if not GameState.flag("game_done") or v.has_meta("after_n") or GameState.is_night() and who in NOT_AT_NIGHT:
		return ""
	v.set_meta("after_n", 1)
	return str(lines_for(who, _area(v))[0])


static func _area(v: Node) -> String:
	var main: Node = v.get_tree().get_first_node_in_group("main") if v.is_inside_tree() else null
	return str(main.area_name) if main != null else ""
