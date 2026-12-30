class_name GameSim
extends "res://sim/sim_v10.gd"
## The complete simulation. Create one with GameSim.new(), then newGame(seed,
## horizon) and step() once per year. All state lives in `st`.


## Everything needed to resume a game later.
func save_data() -> Dictionary:
	return {"v": 1, "st": st, "hosp": HOSP, "region": Region.id}


func load_data(d: Dictionary) -> void:
	# saves from before region packs have no region field: they are the default region
	var reg: String = str(d.get("region", Region.DEFAULT))
	if reg != Region.id:
		# the caller picks the region first (region_of), because tables load in GameSim.new()
		push_warning("Save is from region '%s' but '%s' is loaded; loading it anyway." % [reg, Region.id])
	_reset_tables()
	st = d.st
	HOSP = d.get("hosp", HOSP)
	for g in st.get("gen", []):
		registerGen(g)
	v10Ensure()


func save_to(path: String) -> void:
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(save_data()))


## Which region a save file belongs to (the default region if it has none, or this build lacks it).
static func region_of(path: String) -> String:
	if not FileAccess.file_exists(path):
		return Region.DEFAULT
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	var reg := str(d.get("region", Region.DEFAULT)) if d is Dictionary else Region.DEFAULT
	return reg if Region.available().has(reg) else Region.DEFAULT


func load_from(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY or not d.has("st"):
		return false
	load_data(d)
	return true
