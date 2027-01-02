class_name Words
## Every word on the screen passes through t(). English is written in the code and is its own key; the other languages are game/lang/<code>.json.
## What is not in a table stays English. Files meant for the maker (speed.txt, speed_test.txt, trouble.txt) are always English.
## Names of giants are names: they are the same everywhere.

const CODES := ["en", "af", "de", "fr", "es", "pt"]
const NAMES := ["English", "Afrikaans", "Deutsch", "Français", "Español", "Português"]      # each in its own words, so it can be found
static var lang := "en"
static var table := {}
static var asked := {}              # in the test language: every key that was looked up

## "" means: what the computer speaks, if the game speaks it too
static func use(want: String) -> void:
	lang = want if want != "" else ("en" if Game.testing else OS.get_locale_language())
	if not lang in CODES and lang != "xx": lang = "en"
	table = {}
	if lang in ["en", "xx"]: return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://lang/%s.json" % lang))
	if d is Dictionary: table = d

static func t(s: String) -> String: return s if lang == "en" or s == "" else _odd(s) if lang == "xx" else table.get(s, s)

## a word in the middle of a sentence; German keeps its capitals
static func low(s: String) -> String: return s if lang == "de" or s == "" else s.left(1).to_lower() + s.substr(1)

## the test language: an accent on every vowel, and a third longer, so that a test can see what was forgotten and what does not fit
static func _odd(s: String) -> String:
	for v in "áéíóúÁÉÍÓÚ": if v in s: return s
	asked[s] = true
	var out := ""; var skip := false; var n := 0; const PLAIN := "aeiouAEIOU"; const ODD := "áéíóúÁÉÍÓÚ"
	for i in s.length():
		var c: String = s[i]; var k: int = PLAIN.find(c)
		if c == "{": skip = true
		if k >= 0 and not skip and not (i > 0 and s[i - 1] == "%"):
			c = ODD[k]
			if k < 5: n += 1
			if k < 5 and n % 2 == 0: c += c
		if s[i] == "}": skip = false
		out += c
	return out
