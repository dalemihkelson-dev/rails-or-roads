"""Generate the made-up region "Kestrel Bay" (docs/region-2-design.md).

python3 tools/make_region_kestrel.py game/data/regions/gtha game/data/regions/kestrel

Reads the GTA tables only as a schema and for region-neutral constants (mode weights, hourly
profiles, presets layout, weather names). Every place, person, line and project is invented here.
Deterministic: the same script gives the same files.
"""
import json, math, os, random, sys

SRC, OUT = sys.argv[1], sys.argv[2]
rng = random.Random(20261205)
G = json.load(open(os.path.join(SRC, "tables.json")))

# ------------------------------------------------------------------ geography (km from centre)
LO0, LA0 = -79.40, 43.75          # map frame shared with the projection in world.gd
LON0, LAT1, K, KX = -80.62, 44.50, 793.6, 0.723 * 793.6


def ll(x, y):
    return [round(LO0 + x / (111.2 * 0.723), 5), round(LA0 + y / 111.2, 5)]


def wxy(x, y):
    lo, la = ll(x, y)
    return ((lo - LON0) * KX, (LAT1 - la) * K)


def enc(pts, sc, head=()):
    """Delta-encode world points like osm.json: head..., x0, y0, dx, dy, ..."""
    out = list(head)
    px = py = None
    for (x, y) in pts:
        ix, iy = int(round(x * sc)), int(round(y * sc))
        if px is None:
            out += [ix, iy]
        else:
            out += [ix - px, iy - py]
        px, py = ix, iy
    return out


def noisy(pts, amp, step=1.5):
    out = []
    for i in range(len(pts) - 1):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        n = max(1, int(math.hypot(x1 - x0, y1 - y0) / step))
        for k in range(n):
            t = k / n
            out.append((x0 + (x1 - x0) * t + rng.uniform(-amp, amp), y0 + (y1 - y0) * t + rng.uniform(-amp, amp)))
    out.append(pts[-1])
    return out


# sea to the south, a bay reaching north to the harbour, the Ash River from the north
SEA = [(-80, -18), (-34, -14), (-24, -10), (-14, -9), (-10, -2), (-6, 4), (-2, 6), (4, 6), (8, 2), (11, -6), (20, -12), (40, -15), (80, -16), (80, -80), (-80, -80)]
RIVER = [(-30, 70), (-14, 58), (-6, 48), (-8, 36), (-4, 24), (-3, 14), (-2, 7)]
MARSH = [(-30, -9), (-24, -6), (-20, -8), (-26, -12)]

ZONES = [  # id, name, x, y, pop (M), jobs (M), GTA analog for behaviour constants
    ("hf", "Harbourfront", 0, 9, 0.46, 0.60, "tey"),
    ("mg", "Millgate", -8, 16, 0.42, 0.20, "et"),
    ("nk", "North Kestrel", 4, 26, 0.58, 0.20, "ny"),
    ("pa", "Port Ashby", 16, -3, 0.36, 0.18, "hm"),
    ("ah", "Ashby Hills", 27, 9, 0.50, 0.12, "br"),
    ("fw", "Fenwick", 42, 24, 0.24, 0.07, "du"),
    ("lv", "Larch Valley", -6, 46, 0.36, 0.15, "gu"),
    ("sm", "Saltmarsh", -24, -2, 0.22, 0.06, "ni"),
]
ZI = {z[0]: i for i, z in enumerate(ZONES)}
GZ = {z["id"]: z for z in G["ZD"]}


def zxy(i):
    return ZONES[i][2], ZONES[i][3]


def nearest(x, y):
    return min(range(len(ZONES)), key=lambda i: (ZONES[i][2] - x) ** 2 + (ZONES[i][3] - y) ** 2)


# ------------------------------------------------------------------ zones and cities
ZD = []
for zid, name, x, y, pop, jobs, an in ZONES:
    g = dict(GZ[an])
    lo, la = ll(x, y)
    g.update({"id": zid, "name": name, "lo": lo, "la": la, "pop": pop, "jobs": jobs})
    ZD.append(g)
ZD[ZI["hf"]].update({"share": 0.34, "tti": 1.42})
ZD[ZI["sm"]]["green"] = 1

CITIES = [
    {"id": "kestrel", "name": "City of Kestrel", "zones": ["hf", "mg", "nk"], "model": "opus", "leader": "Mayor Ines Varga", "lean": 0.72, "tax": 0.6, "nimby": 0.45, "grow": 0.5, "blurb": "Transit-friendly council that worries about the harbour's old piers and its bus budget."},
    {"id": "ashby", "name": "Town of Ashby", "zones": ["pa", "ah"], "model": "sonnet", "leader": "Mayor Rob Tolland", "lean": 0.38, "tax": 0.35, "nimby": 0.5, "grow": 0.7, "blurb": "Port jobs and fast-growing car suburbs. Wants the bay bridge, wary of new taxes."},
    {"id": "fenwick", "name": "Fenwick", "zones": ["fw"], "model": "haiku", "leader": "Mayor Dana Okoro", "lean": 0.45, "tax": 0.4, "nimby": 0.55, "grow": 0.6, "blurb": "Farm-edge town betting on the commuter line."},
    {"id": "larch", "name": "Larch Valley", "zones": ["lv"], "model": "sonnet", "leader": "Mayor Priyanka Sohal", "lean": 0.66, "tax": 0.55, "nimby": 0.5, "grow": 0.5, "blurb": "University town that wants a fast link downtown and fewer student cars."},
    {"id": "saltmarsh", "name": "Saltmarsh", "zones": ["sm"], "model": "haiku", "leader": "Mayor Glen Harrow", "lean": 0.5, "tax": 0.45, "nimby": 0.7, "grow": 0.3, "blurb": "Beach town that fills up every summer weekend and guards its marsh."},
]

N = len(ZONES)
DIST = [[0.0] * N for _ in range(N)]
MID = [[0] * N for _ in range(N)]
for i in range(N):
    for j in range(N):
        (x0, y0), (x1, y1) = zxy(i), zxy(j)
        d = math.hypot(x1 - x0, y1 - y0) * 1.25   # network detour
        DIST[i][j] = 4 if i == j else d
        MID[i][j] = nearest((x0 + x1) / 2, (y0 + y1) / 2)


def zkeyed(name):
    return {z[0]: G[name][z[6]] for z in ZONES}


# ------------------------------------------------------------------ lines and highways
def line(id_, name, kind, color, status, pts, proj=None):
    L = {"id": id_, "name": name, "kind": kind, "color": color, "status": status, "pts": [ll(x, y) for x, y in pts]}
    L["zs"] = [nearest(x, y) for x, y in pts]
    if proj:
        L["proj"] = proj
    return L


LINES = [
    line("harb", "Harbour Line", "subway", "#1e88e5", "open", [(-1, 8), (0, 11), (1, 14), (2, 18), (3, 22), (4, 26), (5, 30)]),
    line("loop", "Downtown streetcar loop", "streetcar", "#e53935", "open", [(-3, 7), (3, 7), (4, 11), (-2, 12), (-3, 7)]),
    line("avl", "Ash Valley Line", "go", "#43a047", "open", [(0, 8), (-4, 18), (-6, 30), (-6, 46)]),
    line("bsl", "Bayshore Line", "go", "#8e24aa", "open", [(0, 8), (10, 8), (16, -2), (26, 8), (42, 24)]),
    line("xb", "Cross-Bay Line", "subway", "#fb8c00", "proposed", [(-24, -2), (-12, 0), (-4, 5), (0, 9), (8, 6), (16, -3)], "k_xb"),
    line("palrt", "Port Ashby LRT", "lrt", "#00897b", "proposed", [(16, -3), (20, 2), (27, 9), (32, 14)], "k_palrt"),
    line("lvbrt", "Larch Valley BRT", "brt", "#6d4c41", "proposed", [(5, 30), (0, 38), (-6, 46)], "k_lvbrt"),
    line("nkx", "Harbour Line north extension", "subway", "#1e88e5", "proposed", [(5, 30), (6, 36)], "k_nkx"),
    line("smsh", "Saltmarsh beach shuttle", "bus", "#f9a825", "proposed", [(-4, 5), (-14, 0), (-24, -2)], "k_smsh"),
    line("fwx", "Fenwick express rail", "go", "#8e24aa", "proposed", [(26, 8), (42, 24)], "k_fwx"),
    line("mgl", "Millgate streetcar", "streetcar", "#e53935", "proposed", [(-2, 12), (-8, 16), (-10, 22)], "k_mgl"),
]


def segs(pts):
    out = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        L = math.hypot(x1 - x0, y1 - y0)
        n = max(1, math.ceil(L / 2))
        for k in range(n):
            t = (k + .5) / n
            out.append([nearest(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t), L / n])
    return out


def hw(id_, name, lanes, pts, status="open", proj=None):
    h = {"id": id_, "name": name, "lanes": lanes, "pts": [ll(x, y) for x, y in pts], "status": status, "seg": segs(pts)}
    if proj:
        h["proj"] = proj
    return h


HW = [
    hw("ring", "Kestrel Ring Road", 6, [(-12, 12), (-8, 30), (8, 32), (14, 18), (12, 8)]),
    hw("m1", "Motorway 1 (Harbour–Fenwick)", 6, [(12, 8), (26, 10), (42, 22), (60, 30)]),
    hw("m2", "Motorway 2 (Larch Valley)", 4, [(-8, 30), (-8, 46), (-12, 60)]),
    hw("coast", "Coast Road", 4, [(-12, 12), (-20, 2), (-30, -6)]),
    hw("x_bb", "Bay Bridge", 4, [(-8, 2), (4, -4), (16, -3)], "proposed", "k_bb"),
    hw("x_ringw", "Ring Road widening", 8, [(-12, 12), (-8, 30)], "proposed", "k_ringw"),
]

PJ = [
    {"id": "k_xb", "name": "Cross-Bay Line", "side": "t", "by": "mx", "cost": 5.8, "yrs": 10, "risk": 1.1, "opex": 0.09, "line": "xb", "desc": "A second subway from Saltmarsh to Port Ashby, through a tunnel under the bay mouth."},
    {"id": "k_palrt", "name": "Port Ashby LRT", "side": "t", "by": "mx", "cost": 1.6, "yrs": 6, "risk": 0.7, "opex": 0.04, "line": "palrt", "desc": "Light rail from the port up into the fast-growing Ashby Hills."},
    {"id": "k_lvbrt", "name": "Larch Valley BRT", "side": "t", "by": "mx", "cost": 0.6, "yrs": 4, "risk": 0.5, "opex": 0.02, "line": "lvbrt", "desc": "Busway from the end of the Harbour Line to the university."},
    {"id": "k_nkx", "name": "Harbour Line north extension", "side": "t", "by": "mx", "cost": 1.9, "yrs": 7, "risk": 0.9, "opex": 0.03, "line": "nkx", "desc": "Two more stations into North Kestrel's big post-war suburbs."},
    {"id": "k_smsh", "name": "Saltmarsh beach shuttle", "side": "t", "by": "mx", "cost": 0.15, "yrs": 2, "risk": 0.3, "opex": 0.01, "line": "smsh", "desc": "Frequent summer buses to the beaches, so fewer cars park on the marsh."},
    {"id": "k_fwx", "name": "Fenwick express rail", "side": "t", "by": "mx", "cost": 1.2, "yrs": 5, "risk": 0.6, "opex": 0.03, "line": "fwx", "desc": "All-day trains every 15 minutes between Ashby Hills and Fenwick."},
    {"id": "k_mgl", "name": "Millgate streetcar", "side": "t", "by": "mx", "cost": 0.9, "yrs": 5, "risk": 0.6, "opex": 0.02, "line": "mgl", "desc": "Streetcar through the old rail yards, where thousands of new homes are planned."},
    {"id": "k_bb", "name": "Bay Bridge", "side": "r", "by": "prov", "cost": 3.4, "yrs": 8, "risk": 1.0, "hwy": "x_bb", "desc": "A four-lane bridge across the bay mouth. Port Ashby loves it; Saltmarsh fears the traffic."},
    {"id": "k_ringw", "name": "Ring Road widening", "side": "r", "by": "prov", "cost": 1.1, "yrs": 4, "risk": 0.6, "hwy": "x_ringw", "desc": "Two more lanes on the busiest stretch of the Ring Road."},
]
for p in PJ:
    p["costTxt"] = "≈$%sB" % p["cost"]

PROV_PARTIES = {
    "HER": {"name": "Heritage Party", "w": 0.45, "split": 0.4, "cap": 0.35, "bans": {"toll": 1, "cordon": 1}, "hwy": ["k_bb", "k_ringw"], "mx": ["k_nkx", "k_fwx"], "blurb": "Roads and the bay bridge first; no tolls."},
    "COM": {"name": "Commonwealth Party", "w": 0.42, "split": 0.6, "cap": 0.4, "bans": {}, "hwy": ["k_ringw"], "mx": ["k_xb", "k_palrt", "k_lvbrt"], "blurb": "Transit-leaning, open to pricing if the money stays local."},
    "GRN": {"name": "Green Coast", "w": 0.13, "split": 0.8, "cap": 0.3, "bans": {}, "hwy": [], "mx": ["k_lvbrt", "k_smsh", "k_mgl"], "blurb": "Small, cheap and green: buses, bikes and the marsh."},
}
for k, v in PROV_PARTIES.items():
    for extra in G["PROV_PARTIES"]["PC"]:
        v.setdefault(extra, G["PROV_PARTIES"]["PC"][extra] if extra not in ("hwy", "mx", "bans") else v.get(extra))

# Federal parties: same keys and numbers as region 1 (the sim reads them), made-up names.
FED_PARTIES = {k: dict(v) for k, v in G["FED_PARTIES"].items()}
FED_PARTIES["LIB"].update({"name": "Union", "blurb": "Keeps the federal transit fund going."})
FED_PARTIES["CPC"].update({"name": "National", "blurb": "Ties transit money to housing and spends more on highways."})
FED_PARTIES["NDP"].update({"name": "Labor", "blurb": "A bigger transit fund."})

# ------------------------------------------------------------------ the rest of the tables
T = dict(G)
T.update({
    "ZD": ZD, "CITIES": CITIES, "LINES": LINES, "HW": HW, "PJ": PJ, "DIST": DIST, "MID": MID,
    "PROV_PARTIES": PROV_PARTIES, "FED_PARTIES": FED_PARTIES,
    "EXPO": zkeyed("EXPO"), "HUB": zkeyed("HUB"), "SEC": zkeyed("SEC"), "WS0": zkeyed("WS0"), "EMS0": zkeyed("EMS0"), "BB0": zkeyed("BB0"),
    "PMIN0": {"kestrel": 1, "ashby": 0.5, "fenwick": 0.3, "larch": 0.4, "saltmarsh": 0.3},
    "FN": ["Ines", "Tomas", "Mira", "Owen", "Lena", "Arjun", "Sofia", "Kofi", "Hana", "Pavel", "Rosa", "Eli", "Nadia", "Jun", "Clara", "Marek", "Ayo", "Freya", "Sami", "Leo"],
    "LN": ["Varga", "Holm", "Okafor", "Brandt", "Castell", "Ng", "Ferris", "Duarte", "Lind", "Maalouf", "Quinn", "Sato"],
    "MOMENTS": [["A seal hauls out on the Harbourfront ferry ramp and delays the 8:10 boat.", 0.0, 0], ["Fog closes the bay for a morning; the Harbour Line sets a ridership record.", 0.3, 0], ["The herring festival packs the piers for a weekend.", 0.2, 0], ["A student regatta on the Ash River backs up the Larch Valley bridges.", -0.2, 0]],
    "CAMPUS": [["Larch Valley University", ll(-6, 47)[0], ll(-6, 47)[1], "lv", 38, "u"], ["Kestrel Polytechnic", ll(1, 10)[0], ll(1, 10)[1], "hf", 14, "c"]],
    "HOSP": [["Kestrel General", ll(0, 12)[0], ll(0, 12)[1], "hf", 900, None], ["Ashby Regional", ll(18, 0)[0], ll(18, 0)[1], "pa", 420, None], ["Larch Valley Health", ll(-5, 45)[0], ll(-5, 45)[1], "lv", 300, None]],
    "JOBSITE": [["Harbourfront offices", ll(0, 8)[0], ll(0, 8)[1], "hf", 120, "office"], ["Port of Ashby", ll(15, -5)[0], ll(15, -5)[1], "pa", 30, "port"], ["Millgate yards", ll(-7, 15)[0], ll(-7, 15)[1], "mg", 15, "industry"]],
    # The power model is state-wide and reads these ids (darl, pick, bruce, smr, beck, gas, wind, stor, imp), so keep them and give them local names.
    "PLANT": [[r[0], {"darl": "Cape Holm Nuclear", "pick": "Ashby Point Nuclear (old units)", "bruce": "Northmere Nuclear (off map, up the coast)", "smr": "Cape Holm small reactors (4 units)",
                     "beck": "Ash River hydro dams", "gas": "Gas plants (Ashby, Kestrel Harbour & others)", "wind": "Wind & solar (dependable share)", "stor": "Battery storage",
                     "imp": "Imports from neighbouring states"}[r[0]], *(({"darl": ll(52, 4), "pick": ll(24, -4), "smr": ll(53, 5), "beck": ll(-14, 52), "gas": ll(19, -6)}.get(r[0]) or [None, None])), *r[4:]] for r in G["PLANT"]],
    "LM": [["Old Harbour Lighthouse", ll(-1, 5)[0], ll(-1, 5)[1], "tower"], ["Kestrel Bay Arena", ll(2, 9)[0], ll(2, 9)[1], "arena"]],
    "REG": [{"id": "kbr", "name": "Kestrel Bay Region", "zones": ["hf", "mg"], "budget": 1.2, "transit": False, "svc": "water and sewer, paramedics, social housing"}],
    "SHORE": [ll(x, y) for x, y in SEA[:13]],
    "SIMCOE": [],
    "GB": [[ll(x, y) for x, y in [(-40, 30), (-20, 30), (-20, 60), (-40, 60)]]],
    "FAMILY": {"zone": "ah", "name": "The Holm-Okafor household", "desc": "two working adults and a teenager in Ashby Hills; one commutes to Harbourfront, one to the port"},
    "GOEX": ["avl", "bsl"],
    "GDP0": round(G["GDP0"] * 3.1 / 10.0),
    "BENCH": [["Transit rides per year", None, "≈180M", "Invented region: no real benchmark."]],
    "WHATIF": {
        "today": {"label": "2026, as it is", "desc": "Today's network."},
        "bb90": {"label": "1990: the Bay Bridge gets built", "desc": "The Bay Bridge, shelved in a 1990 budget fight, was built after all.", "open": ["k_bb"]},
        "xb02": {"label": "2002: the Cross-Bay Line is finished", "desc": "The Cross-Bay subway, dug halfway in 2002 and then filled in, was finished.", "open": ["k_xb"]},
        "mg61": {"label": "1961: Millgate keeps its streetcars", "desc": "Millgate never tore up its streetcar tracks.", "open": ["k_mgl"]},
        "lrt12": {"label": "2012: the Port Ashby LRT goes ahead", "desc": "The 2012 Port Ashby light rail plan survived the election and is running.", "open": ["k_palrt"]},
    },
})
T["PRESETS"] = {k: dict(v, build=[]) for k, v in G["PRESETS"].items()}
T["PRESETS"]["roads"]["build"] = ["k_bb", "k_ringw"]
T["PRESETS"]["transit"]["build"] = ["k_xb", "k_palrt", "k_lvbrt", "k_fwx"]
T["PRESETS"]["pricing"]["build"] = ["k_lvbrt"]

# ------------------------------------------------------------------ map geometry (osm.json)
sea = noisy(SEA[:13], 0.4) + SEA[13:]
osm = {"water": [], "parks": [], "parkNames": [], "rivers": [], "labels": [], "prot": [], "esc": [], "trk": []}
osm["water"].append(enc([wxy(x, y) for x, y in sea], 10, (1,)))
osm["water"].append(enc([wxy(x, y) for x, y in noisy(MARSH + MARSH[:1], 0.3)], 10, (1,)))
osm["rivers"].append(enc([wxy(x, y) for x, y in noisy(RIVER, 0.5)], 10))
for name, (x, y, r) in {"Harbour Green": (1, 13, 1.2), "Ash River Park": (-5, 30, 2.0), "Hill Woods": (30, 16, 2.5), "Saltmarsh Reserve": (-26, -4, 3.0), "Larch Commons": (-7, 49, 1.5)}.items():
    poly = [(x + r * math.cos(a / 10 * math.tau) * rng.uniform(.8, 1.2), y + r * math.sin(a / 10 * math.tau) * rng.uniform(.8, 1.2)) for a in range(10)]
    osm["parks"].append(enc([wxy(*p) for p in poly + poly[:1]], 10, (len(osm["parkNames"]),)))
    osm["parkNames"].append(name)

# roads and buildings come from their own random stream, so the tables above never change with them
grng = random.Random(77)
SEA_POLY = sea  # noisy coastline used for the water mesh


def _pip(x, y, poly):
    inside = False
    n = len(poly)
    for i in range(n):
        (x0, y0), (x1, y1) = poly[i], poly[(i + 1) % n]
        if (y0 > y) != (y1 > y) and x < (x1 - x0) * (y - y0) / (y1 - y0) + x0:
            inside = not inside
    return inside


def _near_river(x, y, w):
    for (x0, y0), (x1, y1) in zip(RIVER, RIVER[1:]):
        dx, dy = x1 - x0, y1 - y0
        t = max(0, min(1, ((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy)))
        if math.hypot(x - x0 - t * dx, y - y0 - t * dy) < w:
            return True
    return False


def on_land(x, y, margin=0.25):
    if _pip(x, y, SEA_POLY) or _pip(x, y, MARSH):
        return False
    for ox, oy in ((margin, 0), (-margin, 0), (0, margin), (0, -margin)):
        if _pip(x + ox, y + oy, SEA_POLY):
            return False
    return not _near_river(x, y, 0.12)


DOWNTOWN = (0, 9.5)
road_names = ["Harbour Street", "Mill Road", "Ash Avenue", "Bay Road", "Larch Road", "Fen Lane", "Pier Street", "King's Road", "Quay Street", "Station Road",
              "Gull Street", "Ferry Road", "Chapel Street", "Orchard Road", "Beacon Avenue", "Tide Street", "Spruce Lane", "Market Street"]
classes = [[], [], [], []]
for h in HW:
    if h["status"] == "open":
        pts = [((lo - LON0) * KX, (LAT1 - la) * K) for lo, la in h["pts"]]
        classes[0].append(enc(pts, 10, (0,)))


def _clip_runs(pts):
    """Split a polyline into the runs that stay on land."""
    runs, cur = [], []
    for p in pts:
        if on_land(*p, 0.05):
            cur.append(p)
        else:
            if len(cur) > 1:
                runs.append(cur)
            cur = []
    if len(cur) > 1:
        runs.append(cur)
    return runs


# each town: a street grid (blocks of about 200 m), every fifth street a main street,
# turned a little per town so the region doesn't look stamped out
BLOCK = 0.2
towns = []
for i, (zid, name, zx, zy, pop, jobs, an) in enumerate(ZONES):
    R = 2.2 + pop * 5.0
    ang = math.radians(grng.uniform(-14, 14))
    towns.append((zx, zy, R, ang, pop))
    ca, sa = math.cos(ang), math.sin(ang)
    rot = lambda u, v: (zx + u * ca - v * sa, zy + u * sa + v * ca)
    n = int(R / BLOCK)
    for k in range(-n, n + 1):
        u = k * BLOCK
        half = math.sqrt(max(0, R * R - u * u))
        if half < BLOCK:
            continue
        main = k % 5 == 0
        for line_pts in ([rot(u, v) for v in [-half + j * 0.1 for j in range(int(2 * half / 0.1) + 1)]],
                         [rot(v, u) for v in [-half + j * 0.1 for j in range(int(2 * half / 0.1) + 1)]]):
            jit = [(x + grng.uniform(-.004, .004), y + grng.uniform(-.004, .004)) for x, y in line_pts]
            for run in _clip_runs(jit):
                classes[2 if main else 3].append(enc([wxy(*p) for p in run], 10, (grng.randrange(len(road_names)),)))
osm["roads"] = {"n": road_names, "r": classes}

# buildings: fill the blocks. Towers downtown, mid-rise near town centres and main streets, houses elsewhere.
bld = []
for (zx, zy, R, ang, pop) in towns:
    ca, sa = math.cos(ang), math.sin(ang)
    n = int(R / BLOCK)
    for i in range(-n, n):
        for j in range(-n, n):
            cu, cv = (i + .5) * BLOCK, (j + .5) * BLOCK
            dc = math.hypot(cu, cv)
            if dc > R - BLOCK * .5:
                continue
            # fewer buildings toward the edge of town
            if grng.random() > 0.72 - 0.5 * (dc / R) ** 2:
                continue
            x0, y0 = zx + cu * ca - cv * sa, zy + cu * sa + cv * ca
            if not on_land(x0, y0, 0.12):
                continue
            ddt = math.hypot(x0 - DOWNTOWN[0], y0 - DOWNTOWN[1])
            core = dc / R
            # lots in a 2x2 or 3x3 split of the block, set back from the streets
            split = 2
            cell = (BLOCK - 0.03) / split
            for a in range(split):
                for b in range(split):
                    if split == 3 and a == 1 and b == 1:
                        continue  # back yards
                    if grng.random() < 0.12:
                        continue
                    lu = cu - BLOCK / 2 + 0.015 + (a + .5) * cell
                    lv = cv - BLOCK / 2 + 0.015 + (b + .5) * cell
                    w = cell * grng.uniform(.55, .85)
                    h = cell * grng.uniform(.55, .85)
                    if ddt < 1.2 and grng.random() < 0.3 + 0.4 * (1 - ddt / 1.2):
                        height = int(grng.choice([40, 60, 80, 110, 140, 180, 230]) * grng.uniform(.7, 1.1))
                    elif ddt < 1.2:
                        height = int(grng.uniform(14, 45))
                    elif ddt < 2.5:
                        height = int(grng.uniform(18, 70))
                    elif core < .2 and pop > .3:
                        height = int(grng.uniform(12, 36))
                    elif core < .45:
                        height = int(grng.uniform(8, 16))
                    else:
                        height = int(grng.uniform(5, 10))
                    corners = [(lu - w / 2, lv - h / 2), (lu + w / 2, lv - h / 2), (lu + w / 2, lv + h / 2), (lu - w / 2, lv + h / 2)]
                    pts = [wxy(zx + u * ca - v * sa, zy + u * sa + v * ca) for u, v in corners]
                    bld.append(enc(pts + pts[:1], 100, (height, -1)))
osm["bld"] = {"b": bld, "n": []}

# stations and bus routes
stn_names, stns = [], []
kind_code = {"subway": 1, "streetcar": 3, "go": 2, "lrt": 1, "brt": 4, "bus": 5}
for L in LINES:
    if L["status"] != "open":
        continue
    for lo, la in L["pts"]:
        x, y = (lo - LON0) * KX, (LAT1 - la) * K
        nm = "%s %s" % (ZONES[nearest((lo - LO0) * 111.2 * .723, (la - LA0) * 111.2)][1], ["Station", "Square", "Cross", "Gate", "Park"][len(stn_names) % 5])
        stns.append([kind_code.get(L["kind"], 1), 0, int(x * 10), int(y * 10), len(stn_names)])
        stn_names.append(nm)
osm["stn"] = {"s": stns, "n": stn_names}
bus_lines = []
for i, (zid, name, zx, zy, pop, jobs, an) in enumerate(ZONES):
    for _ in range(3):
        a = (zx + rng.uniform(-4, 4), zy + rng.uniform(-4, 4))
        b = (zx + rng.uniform(-4, 4), zy + rng.uniform(-4, 4))
        pts = [p for p in noisy([a, b], 0.1, 0.8) if on_land(*p)]
        if len(pts) > 1:
            bus_lines.append(enc([wxy(*p) for p in pts], 10, (0,)))
osm["bus"] = {"a": [["Kestrel Transit", "#1e88e5", len(bus_lines)]], "l": bus_lines}
for L in LINES:
    if L["status"] == "open" and L["kind"] in ("go", "subway"):
        pts = [((lo - LON0) * KX, (LAT1 - la) * K) for lo, la in L["pts"]]
        osm["trk"].append(enc(pts, 10, (0, 0)))
osm["labels"] = [[int(wxy(-3, 0)[0]), int(wxy(-3, 0)[1]), "Kestrel Bay"], [int(wxy(-6, 34)[0]), int(wxy(-6, 34)[1]), "Ash River"]]

# ------------------------------------------------------------------ region.json
R = json.load(open(os.path.join(SRC, "region.json")))
R["id"] = "kestrel"
R["title"] = "Kestrel Bay, State of Northmere (made-up region)"
R["names"] = {"core_city": "Kestrel", "region_short": "Kestrel Bay", "region_long": "Kestrel Bay region", "province": "Northmere", "state": "the Northmere statehouse", "state_gov": "State of Northmere", "premier": "Governor of Northmere", "nation": "the federal government", "nation_long": "the federal government", "nation_gov": "Federal Government", "agency": "Northmere Transit", "sub_adj": "State", "sub_adj_lc": "state", "sub_noun": "state", "leader_title": "Governor", "fed_title": "President", "commuter": "regional rail", "commuter_trains": "Regional train", "fare_systems": "Kestrel Transit, regional rail and the town buses", "hsr": "Intercity rail", "hsr_desc": "No intercity high-speed rail is planned here yet.", "airport": "Kestrel Airport"}
# Region-1 names that shared sim news still uses; region 1 itself has no "local" map.
R["local"] = {
    "Pickering units 5-8": "Ashby Point's old units", "Refurbished Pickering units": "Refurbished Ashby Point units",
    "Wesleyville large nuclear (Port Hope)": "Holm Bay large nuclear", "Bruce C": "Northmere C",
    "The Bank of Canada": "The central bank", "A new Canada–US trade deal": "A new national trade deal", "across the 905": "across the region",
    "Washington raises tariffs on Canadian goods. Factories in Brampton, Oshawa, Hamilton and Windsor-bound supply chains feel it first.": "Overseas markets raise tariffs on the nation's goods. Factories around Port Ashby feel it first.",
    "the Don Valley Parkway and part of Union Station": "the Harbour Road underpass and part of Central Station",
    "A Line 2 signal failure shuts the subway east of Yonge": "A signal failure shuts the Loop Line east of downtown", "the Gardiner": "the Harbour Road viaduct",
    "GO Transit workers": "Commuter rail workers", "TTC workers": "Kestrel transit workers",
    "The Jays win": "The Gulls win", "The Raptors win": "The Bay Rovers win",
    "Landed at Pearson": "Landed at Kestrel Airport", "Took the UP Express and two buses": "Took the airport shuttle and two buses",
    "seniors' Presto card": "seniors' Bay Pass", "the Toronto Marathon": "the Kestrel Marathon",
    "on the Humber": "on the Ash River", "the Martin Goodman Trail": "the bay boardwalk", "the 501 Queen": "the Harbour Line",
    "take the UP Express": "take the airport shuttle"}
R["start"] = {"prov_party": "COM", "prov_leader": "Governor Ruth Calder", "fed_party": "LIB", "fed_leader": "President Elena Marsh"}
R["views"] = [["Region", ll(5, 15)[0], ll(5, 15)[1], 0, 300], ["Kestrel", ll(0, 10)[0], ll(0, 10)[1], 40, 22], ["Larch Valley", ll(-6, 46)[0], ll(-6, 46)[1], 30, 30]]
R["paper"] = {"masthead": "The Bay Courier", "towns": "Kestrel · Port Ashby · Fenwick · Larch Valley · Saltmarsh", "reader_town": "Kestrel",
              "classifieds": ["FOR SALE: dinghy, one oar. Bay views included.", "WANTED: anyone who has seen the 6:40 ferry leave on time.", "FREE: a box of herring festival hats.", "LOST: a Kestrel Transit pass, somewhere on the loop."],
              "teams": [["Kestrel Gulls", "win a hockey thriller in overtime"], ["Kestrel Gulls", "lose in the first round, and the harbour sighs"], ["Bay Rovers", "draw at home in the fog"]]}
# Made-up festivals: [id, name, place, [lon, lat], first day (Jan 1 = 0), days, kind, things people say]
R["festivals"] = [
    ["herring", "Herring Festival", "Kestrel piers", ll(1, 9), 200, 3, "food", ["Off to the Herring Festival!", "Smoked fish and a band on the piers.", "Taking the Harbour Line down to the piers."]],
    ["regatta", "Ash River Regatta", "Larch Valley riverbank", ll(-6, 46), 160, 2, "culture", ["Regatta day on the Ash River!", "Cheering for the student crews."]],
    ["lanterns", "Bay of Lanterns", "Harbourfront", ll(0, 10), 290, 1, "lights", ["Lanterns on the bay tonight.", "Out late for the Bay of Lanterns."]],
    ["fair", "Fenwick County Fair", "Fenwick fairgrounds", ll(48, 24), 240, 4, "fair", ["County fair! Going to see the animals.", "Fair food and the tractor pull."]],
]
# Starting 2D view: the zones' box plus a margin, in map units (world.gd P(): x = (lon + 80.62) * 0.723 * 793.6, y = (44.50 - lat) * 793.6)
_px = [(z["lo"] + 80.62) * 0.723 * 793.6 for z in ZD]
_py = [(44.50 - z["la"]) * 793.6 for z in ZD]
_m = 90
R["fit"] = [round(min(_px) - _m), round(min(_py) - _m - 80), round(max(_px) - min(_px) + 2 * _m), round(max(_py) - min(_py) + 2 * _m + 80)]
# 3D extras: where earned landmarks rise (downtown, by the harbour), marinas, the downtown charge zone
R["landmarks"] = {"hall": ll(0.3, 9.3), "tower": ll(1.2, 8.6), "wheel": ll(2.2, 7.4), "arena": ll(-1.2, 8.8), "dome": ll(-0.4, 11.4), "spire": ll(0.6, 10.2)}
R["marinas"] = [["Kestrel Harbour Marina", *ll(0.5, 6.6), [0, 1]], ["Port Ashby Marina", *ll(15, -5.5), [-0.3, 1]], ["Saltmarsh Marina", *ll(-22, -6.5), [0.2, 1]]]
R["cordon"] = [*ll(-1.6, 7.0), *ll(1.8, 12.0)]
R["lake_name"] = "the bay"
R["outer_challenge"] = {"zone": "lv", "title": "Larch Valley on board", "goal": "Get Larch Valley to a 10% transit share"}
R["airport_pax"] = 14   # millions a year in 2026; the sim default (46) is Pearson's
R["scenarios"] = {
    "carfree": {"label": "Car-light Kestrel", "desc": "Over 55% of trips in the City of Kestrel by transit, foot or bike by 2076."},
    "boom": {"label": "Kestrel Bay boom", "desc": "5.3 million people by 2076 with average homes under $1.3M.", "pop": 5.3},
    "frugal": {"desc": "Keep debt under $8B every year, and by 2076 commutes no longer than today.", "debt": 8},
}
R["features"] = ["3d"]   # GTA-only scripted features stay off here (see docs/region-2-design.md)
loc = {"GO": "Commuter rail: the regional trains (Ash Valley and Bayshore lines).", "Metrolinx": None, "Queen's Park": None, "HST": None, "Greenbelt": None, "400-series": None, "UP Express": None, "Wheel-Trans": None}
gl = []
for g in R["glossary"]:
    if g[0] in loc:
        if loc[g[0]]:
            gl.append(["regional rail", "regional rail", loc[g[0]]])
    elif g[0] == "fare integration":
        gl.append([g[0], g[1], "One fare across the region: no paying twice when you switch from a town bus to regional rail or the subway."])
    else:
        gl.append(g)
R["glossary"] = gl

os.makedirs(OUT, exist_ok=True)
json.dump(T, open(os.path.join(OUT, "tables.json"), "w"), ensure_ascii=False, separators=(",", ":"))
json.dump(osm, open(os.path.join(OUT, "osm.json"), "w"), separators=(",", ":"))
json.dump(R, open(os.path.join(OUT, "region.json"), "w"), ensure_ascii=False, indent=1)
print("kestrel:", len(ZD), "zones,", len(LINES), "lines,", len(PJ), "projects,", sum(len(c) for c in classes), "roads,", len(bld), "buildings")
