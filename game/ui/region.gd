class_name Region
extends RefCounted
## Region-specific names and text (data/region.json), so the game is not tied to one metro.
## Region 1 is the Greater Golden Horseshoe. Plan: docs/region-packs.md.
## Each region is a folder data/regions/<id>/ with region.json, tables.json, osm.json, osm_tris.json.

const DEFAULT := "gtha"
static var id := DEFAULT
static var _d: Dictionary = {}


## Path of one of the current region's data files, e.g. file("tables.json").
static func file(name: String) -> String:
	return "res://data/regions/%s/%s" % [id, name]


## The regions that exist (folders under data/regions/).
static func available() -> Array:
	var out := []
	var d = DirAccess.open("res://data/regions")
	if d:
		for n in d.get_directories():
			out.append(n)
	out.sort()
	return out


static func data() -> Dictionary:
	if _d.is_empty():
		var f = FileAccess.open(file("region.json"), FileAccess.READ)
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


## True when this region's map geometry is derived from OpenStreetMap.
## A region that does not set "osm": true is not given the OpenStreetMap credit.
static func uses_osm() -> bool:
	return bool(data().get("osm", false))
