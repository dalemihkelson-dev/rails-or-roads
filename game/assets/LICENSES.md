# Third-party notices

## Map data: OpenStreetMap

Map data from OpenStreetMap, © OpenStreetMap contributors.
The data is available under the Open Database License.
https://www.openstreetmap.org/copyright

The Greater Golden Horseshoe region (`gtha`) is drawn from OpenStreetMap: `data/regions/gtha/osm.json` (roads, rail, water, parks, rivers, buildings, stations and their names) and `data/regions/gtha/osm_tris.json` (water triangles made from it). Its `region.json` sets `"osm": true`, which turns the credit on in the game. Kestrel Bay is made up and has no OpenStreetMap data, so it leaves the flag off.

Players see the credit in the bottom-left corner of the map (2D, 3D and photo mode), on the welcome screen, and under Game > Data licences. The wording follows the OpenStreetMap Foundation attribution guidelines: https://osmfoundation.org/wiki/Licence/Attribution_Guidelines

## Art and fonts

The build fetches these free assets into `assets/ext/` (see `tools/fetch_assets.sh`).
The game runs without them and falls back to its own simple shapes and the built-in font.

| What | Source | Licence |
|---|---|---|
| Grass ground texture (`aerial_grass_rock`) | Poly Haven, https://polyhaven.com/a/aerial_grass_rock | CC0 1.0 (public domain) |
| Asphalt road texture (`asphalt_02`) | Poly Haven, https://polyhaven.com/a/asphalt_02 | CC0 1.0 (public domain) |
| Brick wall texture (`brick_wall_001`) | Poly Haven, https://polyhaven.com/a/brick_wall_001 | CC0 1.0 (public domain) |
| Stained concrete texture (`concrete_wall_003`), used as wall and roof weathering | Poly Haven, https://polyhaven.com/a/concrete_wall_003 | CC0 1.0 (public domain) |
| Roof tile texture (`roof_09`) | Poly Haven, https://polyhaven.com/a/roof_09 | CC0 1.0 (public domain) |
| Delivery truck and city models | Kenney, Starter Kit Racing and Starter Kit City Builder, https://github.com/KenneyNL | Models CC0 1.0 (public domain); kit code MIT |
| Trains (subway, double-deck, tram, high-speed) | Kenney, Train Kit, https://kenney.nl/assets/train-kit | CC0 1.0 (public domain) |
| Cars and delivery vans | Kenney, Car Kit, https://kenney.nl/assets/car-kit | CC0 1.0 (public domain) |
| Trees | Kenney, Nature Kit, https://kenney.nl/assets/nature-kit | CC0 1.0 (public domain) |
| Boats | Kenney, Watercraft Kit, https://kenney.nl/assets/watercraft-kit | CC0 1.0 (public domain) |
| City buildings (for upcoming slices) | Kenney, City Kit Commercial, Suburban, Industrial and Roads, https://kenney.nl/assets | CC0 1.0 (public domain) |
| Inter typeface | Rasmus Andersson, via Google Fonts, https://github.com/google/fonts/tree/main/ofl/inter | SIL Open Font Licence 1.1 |
| Noto Color Emoji | Google, via Google Fonts, https://github.com/google/fonts/tree/main/ofl/notocoloremoji | SIL Open Font Licence 1.1 |

CC0 needs no credit, but we credit the authors anyway with thanks.

## Rules for adding art
- Only licences that allow commercial redistribution with no fee: CC0, CC-BY (credit here), MIT, OFL.
- No AI-generated assets whose rights are unclear, nothing paid, nothing "free for personal use only".
- Add a row here in the same change that starts using the file, with the source page and licence.
- `tools/fetch_assets.sh` downloads everything listed; files under `assets/ext/` are not committed.
