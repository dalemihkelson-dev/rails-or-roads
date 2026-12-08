class_name GameSim
extends "res://sim/sim_v7.gd"
## The complete simulation. Create one with GameSim.new(), then newGame(seed,
## horizon) and step() once per year. All state lives in `st`.


## Everything needed to resume a game later.
func save_data() -> Dictionary:
	return {"v": 1, "st": st, "hosp": HOSP, "region": Region.id}


func load_data(d: Dictionary) -> void:
	# saves from before region packs have no region field: they are the default region
	var reg: String = str(d.get("region", Region.DEFAULT))
	if reg != Region.id:
		push_warning("Save is from region '%s' but '%s' is loaded; loading it anyway." % [reg, Region.id])
	_reset_tables()
	st = d.st
	if st.get("pol") and not st.pol.has("freight"):
		st.pol.freight = 0.0
	if st.get("v3") and st.v3.get("fr"):
		if not st.v3.fr.has("corridor"):
			st.v3.fr.corridor = {
				"production": 18.0,
				"demand": 16.0,
				"source_inventory": 2.0,
				"destination_inventory": 1.0,
				"loaded": 0.0,
				"in_transit": 0.0,
				"unloaded": 0.0,
				"delivered": 0.0,
				"capacity": 14.0,
				"congestion": 0.0,
				"revenue": 0.0,
				"opex": 0.0,
				"profit": 0.0,
				"industrial_growth": 0.0,
				"trains": 2,
				"year_delivered": []
			}
	HOSP = d.get("hosp", HOSP)
	for g in st.get("gen", []):
		registerGen(g)


func save_to(path: String) -> void:
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(save_data()))


func load_from(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY or not d.has("st"):
		return false
	load_data(d)
	return true
