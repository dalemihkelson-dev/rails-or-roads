class_name Region
extends RefCounted
## Region-specific names and text (data/region.json), so the game is not tied to one metro.
## Region 1 is the Greater Golden Horseshoe. Plan: docs/region-packs.md.
## Each region is a folder data/regions/<id>/ with region.json, tables.json, osm.json, osm_tris.json.

const DEFAULT := "gtha"
static var id := DEFAULT
static var _d: Dictionary = {}


## Switch region (New game picker, or loading a save from another region).
static func use(rid: String) -> void:
	if rid == id:
		return
	id = rid
	_d = {}


## Another region's region.json, without switching to it (for the New game picker).
static func peek(rid: String) -> Dictionary:
	if rid == id:
		return data()
	var f = FileAccess.open("res://data/regions/%s/region.json" % rid, FileAccess.READ)
	var j = JSON.parse_string(f.get_as_text()) if f else null
	return j if j is Dictionary else {}


## A region's display name for the New game picker (its region.json "title").
static func title(rid: String) -> String:
	return str(peek(rid).get("title", rid))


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


## Swaps region-1 place names left in shared sim text for this region's own
## (region.json "local": {"Pickering": "Ashby Point"}). Region 1 has none, so its text is untouched.
static func local(text: String) -> String:
	var m: Dictionary = data().get("local", {})
	if m.is_empty():
		return text
	var out := text
	for k in m:
		out = out.replace(k, m[k])
	return out


## Region-1 story content (named plants, real job sites...) is gated by feature name.
## A region without a "features" list is region 1 and has them all.
static func has(feature: String) -> bool:
	var fs = data().get("features")
	return fs == null or fs.has(feature)


## Who governs at the start: start("prov_party", "PC"). Region 1's values are the defaults.
static func start(key: String, fallback = null):
	return data().get("start", {}).get(key, fallback)


static func paper(key: String):
	return data().paper.get(key, "")


static func views() -> Array:
	return data().views


static func glossary() -> Array:
	return data().glossary


## True when this region's map is drawn from OpenStreetMap data (region.json "osm": true).
## Made-up regions leave the flag off, so they are not credited as if they were.
static func uses_osm() -> bool:
	return bool(data().get("osm", false))
