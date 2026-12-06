# Right of Way — desktop game

Right of Way is a desktop city-building and transport-planning game built with the free Godot 4 engine.

- `game/` is the Godot desktop application: simulation in `game/sim`, 3D city and map in `game/map`, interface in `game/ui` and `game/app`.
- `harness/` runs deterministic checks against the browser version, which is retained only as a reference for simulation parity.
- `reference/` contains that browser reference build.

Every push to `main` builds a Windows `.exe` (see the Releases page, "latest"). The Windows zip includes `LICENSES.md` next to the executable.

## Map data

The Greater Golden Horseshoe map is derived from OpenStreetMap. The files are `game/data/regions/gtha/osm.json` (roads, rail, water, parks, rivers, buildings, stations and their names) and `game/data/regions/gtha/osm_tris.json` (water triangles made from that extract). The 2D map and the 3D city draw this geometry. The browser reference embeds the same extract.

Map data from OpenStreetMap, © OpenStreetMap contributors.
The data is available under the Open Database License.
https://www.openstreetmap.org/copyright

That wording follows the OpenStreetMap Foundation attribution guidelines: https://osmfoundation.org/wiki/Licence/Attribution_Guidelines

Other third-party credits are in `game/assets/LICENSES.md`.

## Desktop developer checks

Install Godot 4.7.2 and run these from the repository root:

```sh
godot --headless --path game -s res://tools/check.gd
godot --headless --path game -s res://tools/smoke.gd
```

The script check loads every game script. The smoke test opens the desktop scene, advances simulation years, exercises the panels and settings, and checks the 3D city systems.

## Simulation parity checks

Node.js 20+ and Python 3 are required. From the repository root:

```sh
cd harness
npm ci
npm test
```

`npm test` runs a short deterministic browser-reference simulation and regression tests for the comparison guard. Use `npm run test:reference:long` for a 100-year reference run.

The comparison rejects truncated or misaligned yearly histories rather than silently comparing only the overlapping portion. This protects the desktop simulation check from false passes.
