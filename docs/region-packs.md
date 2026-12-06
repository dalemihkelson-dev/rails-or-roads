# Right of Way: region packs (plan)

The owner said on 2026-12-05 that Right of Way does not have to stay GTA-specific if that helps in the long run. This plan keeps the GTA as region 1 and makes other regions possible without a rewrite. Nothing here changes the game yet.

## What is already data
`game/data/regions/gtha/tables.json` holds most of the region: 17 zones (`ZD`, with population, jobs, travel times), 14 cities (`CITIES`, with leaders and leanings), 81 lines, 32 highways, 51 projects (`PJ`), parties (`PROV_PARTIES`, `FED_PARTIES`), hospitals, campuses, landmarks, festivals and the shoreline. `osm.json` and `osm_tris.json` in the same folder hold the map geometry. So a second region is mostly a second set of these files.

## What is still hard-coded (about 220 literal mentions in 20 scripts)
| Where | Count | What |
|---|---|---|
| sim/sim_core.gd | 42 | News and letter text, sports teams, Union Station / DVP flood, the Ontario election calendar |
| ui/places.gd | 30 | Place intros (Toronto neighbourhoods, GO stations) |
| sim/sim_v3.gd | 26 | Scenario text, the Queen's Park and Ottawa roles |
| app/panes.gd | 23 | "Queen's Park", "Metrolinx", Alto HSR card, Players tab labels |
| app/paper.gd | 15 | The Horseshoe Herald masthead, sports, classifieds |
| ui/ui.gd | 14 | Tooltips naming GO, Ontario |
| map/festivals.gd | 11 | Festival list (CNE, Caribana, Kempenfest) |
| others | ~60 | Citizens' names and places, 3D harbour and waterway, map title |

Two kinds of text need different care:
- **Sim text that feeds the parity check** (news in sim_core, sim_v3, sim_v4): moving it must produce byte-identical strings for the GTA, or the comparison with `reference/` breaks.
- **UI-only text** (panes, paper, places, ui, dialogs, main): free to move.

## Format
One folder per region: `game/data/regions/<id>/` with `tables.json`, `osm.json`, `osm_tris.json` and a new `region.json`:
```json
{"id": "gtha", "name": "Greater Golden Horseshoe", "paper": "The Horseshoe Herald",
 "gov": {"region": "Transportation Authority", "state": "Queen's Park", "state_long": "Government of Ontario",
         "nation": "Ottawa", "nation_long": "Government of Canada", "agency": "Metrolinx"},
 "commuter_rail": "GO", "card": "Presto", "teams": ["Leafs", "Raptors", "Blue Jays", "Argos"],
 "places": {}, "festivals": [], "moments": [], "letters": []}
```
Code reads names through one helper (`Region.t("gov.state")`) instead of literals. The default region is `gtha`, so existing saves (with no region field) load as GTA.

## Slices (each its own PR, tested, reviewed)
1. **Loader + UI strings**: add `region.json` for the GTA and the `Region` helper; move the UI-only text (panes, paper masthead, ui tooltips, dialogs, main). Output must not change: screenshot diff at 1280x720, and smoke.
2. **Sim text**: move news, letters, teams and festivals into region.json with the same strings. Gate: 100-year parity hist and news byte-identical.
   - 2a (done): government and agency names in generic sim sentences (elections, grants, cancellations, byName, hospital and power news, restructuring, premier role) use `Region.f`.
   - 2b (done): newspaper sports lines in region.json; `EVT` titles may hold `{placeholders}`, filled where shown (dialog, toast, news, chronicle).
   - Left for slice 3, because they drive sim logic: team names in the event calendar ("Jays" changes ridership), festivals, letters (with their numbers). MOMENTS is already in tables.json.
   - Region-unique content (407 ETR lease, Billy Bishop, de-amalgamation, Greenbelt, Toronto Island ferries, the opening news) stays as GTA features. A new region switches them off or replaces them with its own.
3. **Region-aware loading** (done): all four files live in `game/data/regions/gtha/` and load through `Region.file()`. Saves record `region`; a missing field means `gtha`. Export filters include `data/regions/*/*.json`.
4. **A second region**: either a small fictional region (cheapest; no real data licensing, good for a tutorial map) or another real metro built from OpenStreetMap (ODbL, attribution needed). The owner's call when we get there.
5. **Region picker** in New game.

## Risks
- Parity: slices 1 and 3 must not touch sim results. Slice 2 must be byte-identical for the GTA. A new region has no browser reference, so it needs its own regression fixtures (Codex).
- Real-world politics (party names, elections) are region data, and each new region needs its own believable set.
- Map data licensing: the Greater Golden Horseshoe map is OpenStreetMap. `region.json` sets `"osm": true`, and the game shows the credit only then. The notice is in `game/assets/LICENSES.md`. A region that is not from OpenStreetMap should leave the flag off.

## Recommendation
Do slices 1 and 2 now. They are pure refactors and make every later step cheap. Decide on slice 4 (fictional or real) after that.
