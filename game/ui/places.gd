extends RefCounted
## Short introductions to each part of the region, for players who don't know the GTA.
## Shown the first time you look at a place in 3D, and at the top of the Place tab.

const INTRO := {
	"tey": "The old city of Toronto: the downtown towers, the PATH, Union Station and the waterfront. Most of the subway's busiest stations are here, and the streetcars are the oldest transit in the region.",
	"ny": "Toronto's second downtown grew up along Yonge Street north of the 401. Highway 401 through here is one of the busiest roads in North America.",
	"sc": "Toronto's eastern suburbs: big ravines, the Bluffs, and long bus rides. For years the Scarborough RT was the only rapid transit here; the Line 2 subway extension is under construction.",
	"et": "Toronto's west side, from the Humber River to Pearson's edge. Line 5 Eglinton and the Kitchener Horseshoe Rail line run through, and the Gardiner and 427 meet here.",
	"mi": "Canada's seventh-biggest city grew up around cars and Square One. Pearson Airport sits next door, and the Hazel McCallion LRT runs up Hurontario Street.",
	"br": "One of the fastest-growing cities in Canada, with young families and long commutes. Brampton Transit's Züm buses carry huge crowds; Caledon to the north is still mostly farms.",
	"va": "Suburbs and warehouses north of Toronto, with the Line 1 subway reaching Vaughan Metropolitan Centre since 2017. Canada's Wonderland is here.",
	"mk": "A tech hub and one of Canada's most diverse cities. Highway 407 runs through it, and the Stouffville Horseshoe Rail line is its main rail link to Toronto.",
	"rh": "The Yonge Street corridor north of Toronto: Richmond Hill, Aurora and Newmarket. The Yonge North subway extension and the Viva bus rapidways serve it.",
	"du": "East of Toronto along the lake: Pickering, Ajax, Whitby, Oshawa and farmland to the north. The Lakeshore East Horseshoe Rail line is the backbone; GM's Oshawa plant is here.",
	"ha": "Oakville, Burlington, Milton and Halton Hills, west of Mississauga. Commuters ride the Lakeshore West and Milton Horseshoe Rail lines; much of Milton was farmland not long ago.",
	"hm": "A steel city turned health and university city at the western end of Lake Ontario, with the Niagara Escarpment (the Mountain) running through it. A new LRT is coming to King Street.",
	"pb": "A university city in the Kawarthas on the Trent-Severn Waterway, home of the Peterborough Lift Lock. No Horseshoe Rail trains yet; the main link to Toronto is Highway 115 and the 401.",
	"ba": "A lakeside city on Kempenfelt Bay of Lake Simcoe, about 90 km north of Toronto. The Barrie Horseshoe Rail line and Highway 400 tie it to the GTA, and cottage traffic floods it every summer weekend.",
	"gu": "A university city with a historic stone downtown, west of the GTA. Horseshoe Rail trains to Toronto run on the Kitchener line.",
	"ni": "Niagara Falls, wineries and the Welland Canal. Daily Horseshoe Rail trains reach Niagara Falls now, and tourists pack the QEW on summer weekends.",
	"kw": "Kitchener, Waterloo and Cambridge: tech companies, two universities, and the ION light rail. Everyone wants all-day two-way Horseshoe Rail trains to Toronto.",
}


static func intro(zone_id: String) -> String:
	return INTRO.get(zone_id, "")
