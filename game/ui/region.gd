class_name Region
extends RefCounted
## Region-specific names and text (data/region.json), so the game is not tied to one metro.
## Region 1 is the Greater Golden Horseshoe. Plan: docs/region-packs.md.
## Slice 1 covers UI text only; simulation text (news, letters) still lives in sim/ for parity.

const PATH := "res://data/region.json"
static var _d: Dictionary = {}


static func data() -> Dictionary:
	if _d.is_empty():
		var f = FileAccess.open(PATH, FileAccess.READ)
		var j = JSON.parse_string(f.get_as_text()) if f else null
		_d = j if j is Dictionary else {"names": {}, "paper": {}, "views": [], "glossary": []}
	return _d


## A region name by key, e.g. n("state") -> "Queen's Park".
static func n(key: String) -> String:
	return str(data().names.get(key, key))


## Fills {key} placeholders with region names: f("Cities, {state} and {nation}").
static func f(text: String) -> String:
	var out := text
	for k in data().names:
		out = out.replace("{%s}" % k, str(data().names[k]))
	return out


static func paper(key: String):
	return data().paper.get(key, "")


static func views() -> Array:
	return data().views


static func glossary() -> Array:
	return data().glossary
