class_name Festivals
## Festivals and big events around the region, on (approximately) their real dates.
## Desktop-only: they change what you see and where people go, not the yearly numbers.
## Day numbers count from Jan 1 = 0 (Aug 1 = 212, Sep 1 = 243, Oct 1 = 273).

## [id, name, place, [lon, lat], first day, days, kind, things people say]
const LIST := [
	["kempen", "Kempenfest", "Barrie waterfront", [-79.682, 44.385], 212, 4, "fair", ["Off to Kempenfest!", "Kempenfest on the bay, best weekend of the summer.", "Hunting for antiques at Kempenfest."]],
	["promenade", "Promenade Days", "Downtown Barrie", [-79.690, 44.389], 176, 3, "fair", ["Midway rides on Dunlop Street tonight.", "Promenade Days downtown!"]],
	["rib_burl", "Burlington Ribfest", "Spencer Smith Park", [-79.795, 43.322], 244, 4, "ribs", ["Ribfest in Burlington! Bringing wet wipes.", "Going for ribs by the lake.", "Ribfest, then a walk on the pier."]],
	["rib_tor", "Toronto Ribfest", "Centennial Park, Etobicoke", [-79.587, 43.652], 244, 4, "ribs", ["Toronto Ribfest today, can't wait.", "Ribs and a band at Centennial Park."]],
	["rib_pick", "Pickering Ribfest", "Esplanade Park", [-79.090, 43.836], 169, 3, "ribs", ["Father's Day ribs in Pickering!", "Taking Dad to Ribfest."]],
	["rib_whit", "Whitby Ribfest", "Iroquois Park", [-78.945, 43.862], 194, 3, "ribs", ["Ribfest in Whitby tonight.", "Going for ribs and the beer tent."]],
	["oktober", "Oktoberfest", "Kitchener-Waterloo", [-80.489, 43.451], 281, 9, "fair", ["Oktoberfest! Ein Prosit!", "Lederhosen are on, heading to the Festhallen.", "Taking the light rail to Oktoberfest."]],
	["supercrawl", "Supercrawl", "James Street North, Hamilton", [-79.867, 43.265], 253, 3, "music", ["Supercrawl on James North tonight.", "Art and bands at Supercrawl!"]],
	["danforth", "Taste of the Danforth", "Danforth Avenue", [-79.352, 43.678], 219, 3, "food", ["Souvlaki on the Danforth!", "Taste of the Danforth, taking the subway in."]],
	["hillside", "Hillside Festival", "Guelph Lake", [-80.245, 43.600], 199, 3, "music", ["Hillside this weekend, bringing the tent.", "Music at Guelph Lake!"]],
	["carabram", "CaraBram", "Downtown Brampton", [-79.760, 43.685], 192, 3, "culture", ["CaraBram tonight, food from everywhere.", "Off to the CaraBram pavilions."]],
	["grapewine", "Niagara Grape & Wine Festival", "Montebello Park, St. Catharines", [-79.245, 43.160], 263, 10, "food", ["Grape & Wine Festival in St. Catharines!", "Wine tasting weekend in Niagara."]],
	["musicfest", "Peterborough Musicfest", "Del Crary Park", [-78.317, 44.304], 179, 54, "music", ["Free concert at Del Crary Park tonight.", "Musicfest by the lake!"]],
	["shuffle", "Southside Shuffle", "Port Credit, Mississauga", [-79.584, 43.551], 251, 3, "music", ["Blues in Port Credit tonight.", "Southside Shuffle down by the lake."]],
	["markhamfair", "Markham Fair", "Markham Fairgrounds", [-79.291, 43.912], 274, 4, "fair", ["Markham Fair! Going to see the animals.", "Fair food and the demolition derby."]],
	["nuit", "Nuit Blanche", "Downtown Toronto", [-79.384, 43.652], 276, 1, "lights", ["Nuit Blanche, out all night looking at art.", "Art installations until sunrise!"]],
	["cne", "The Lakeside Exhibition", "Exhibition Place", [-79.418, 43.633], 228, 18, "fair", ["Going to the Ex! Tiny doughnuts.", "The Lakeside Exhibition today, taking the streetcar.", "The Ex, then the Air Show."]],
	["caribana", "Caribbean Carnival parade", "Lake Shore Boulevard", [-79.420, 43.632], 213, 1, "culture", ["Carnival parade day!", "Heading to the Caribana parade."]],
	["pride", "Pride Parade", "Yonge Street", [-79.381, 43.660], 178, 1, "culture", ["Pride Parade today!", "Going down to Yonge for Pride."]],
]

const ICON := {"ribs": "🍖", "music": "🎸", "fair": "🎡", "food": "🍷", "culture": "🎉", "lights": "✨"}


## This region's festivals: region.json "festivals" (same row shape), or the list above for region 1.
static func list() -> Array:
	return Region.data().get("festivals", LIST)


static func active(day: int) -> Array:
	var out = []
	for f in list():
		if day >= int(f[4]) and day < int(f[4]) + int(f[5]):
			out.append(f)
	return out


## Events starting in the next `within` days (or on now), soonest first.
static func upcoming(day: int, within: int) -> Array:
	var out = []
	for f in list():
		var d0 = int(f[4])
		var gap = posmod(d0 - day, 365)
		var on = day >= d0 and day < d0 + int(f[5])
		if on or gap <= within:
			out.append([0 if on else gap, f])
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out


static func date_text(f: Array) -> String:
	var a = _md(int(f[4]))
	var b = _md(int(f[4]) + int(f[5]) - 1)
	return a if int(f[5]) == 1 else "%s to %s" % [a, b]


static func _md(d: int) -> String:
	var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var lens = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	var m = 0
	d = posmod(d, 365)
	while d >= lens[m]:
		d -= lens[m]
		m += 1
	return "%s %d" % [months[m], d + 1]
