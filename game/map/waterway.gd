class_name Waterway
## The Trent-Severn Waterway: 386 km of rivers, lakes and canals from Trenton
## on Lake Ontario to Port Severn on Georgian Bay, with 44 locks (two of them
## hydraulic lift locks) and the Big Chute marine railway. Coordinates are
## approximate [lon, lat] points along the navigation channel.

const ROUTE := [
	[-77.577, 44.103], [-77.590, 44.150], [-77.600, 44.200], [-77.660, 44.250], [-77.740, 44.290], [-77.795, 44.305],
	[-77.880, 44.300], [-77.955, 44.310], [-78.010, 44.265], [-78.060, 44.215], [-78.150, 44.185], [-78.240, 44.190],
	[-78.285, 44.225], [-78.305, 44.265], [-78.300, 44.308], [-78.305, 44.350], [-78.270, 44.420], [-78.235, 44.480],
	[-78.210, 44.560], [-78.280, 44.565], [-78.350, 44.560], [-78.450, 44.555], [-78.540, 44.540], [-78.640, 44.530],
	[-78.740, 44.535], [-78.790, 44.560], [-78.850, 44.580], [-78.930, 44.570], [-78.980, 44.560], [-79.050, 44.520],
	[-79.120, 44.480], [-79.230, 44.500], [-79.330, 44.560], [-79.370, 44.600], [-79.400, 44.640], [-79.360, 44.700],
	[-79.330, 44.750], [-79.400, 44.790], [-79.500, 44.810], [-79.600, 44.850], [-79.670, 44.885], [-79.700, 44.830],
	[-79.720, 44.800],
]

## Notable locks: name, [lon, lat], kind ("lock", "lift" or "railway"), height of lift in metres.
const LOCKS := [
	["Lock 1 Trenton", [-77.580, 44.112], "lock", 6.0],
	["Frankford", [-77.600, 44.200], "lock", 5.5],
	["Ranney Falls, Campbellford", [-77.790, 44.302], "lock", 14.6],
	["Hastings", [-77.955, 44.310], "lock", 4.0],
	["Peterborough Lift Lock", [-78.3005, 44.3080], "lift", 19.8],
	["Lakefield", [-78.270, 44.420], "lock", 4.6],
	["Burleigh Falls", [-78.210, 44.560], "lock", 7.3],
	["Buckhorn", [-78.350, 44.560], "lock", 3.4],
	["Bobcaygeon (the first lock, 1833)", [-78.540, 44.540], "lock", 1.8],
	["Fenelon Falls", [-78.740, 44.535], "lock", 7.3],
	["Rosedale", [-78.790, 44.560], "lock", 1.2],
	["Kirkfield Lift Lock", [-78.980, 44.560], "lift", 15.2],
	["Gamebridge", [-79.120, 44.480], "lock", 4.6],
	["Couchiching, Atherley", [-79.370, 44.600], "lock", 0.9],
	["Swift Rapids", [-79.500, 44.810], "lock", 14.3],
	["Big Chute Marine Railway", [-79.670, 44.885], "railway", 17.7],
	["Port Severn", [-79.720, 44.800], "lock", 4.3],
]

## Lakes the channel crosses that are not in the base map: name, centre, half-size in km, angle.
const LAKES := [
	["Rice Lake", [-78.150, 44.190], [14.0, 2.6], -12.0],
	["Stony Lake", [-78.200, 44.555], [6.0, 1.8], 5.0],
	["Pigeon Lake", [-78.480, 44.560], [5.5, 2.2], 25.0],
	["Sturgeon Lake", [-78.680, 44.505], [7.0, 1.6], -35.0],
	["Balsam Lake", [-78.860, 44.590], [4.5, 3.0], 0.0],
	["Lake Couchiching", [-79.370, 44.690], [2.8, 7.0], 10.0],
]

## Boats sail from mid-May to mid-October (day of year).
const SEASON := [135, 285]
