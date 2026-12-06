# Third-party notices

## OpenStreetMap

The Greater Golden Horseshoe region (`gtha`) uses map data derived from OpenStreetMap. `data/regions/gtha/region.json` sets `"osm": true`. The game shows the map credit only when that flag is set, so a later region that is not from OpenStreetMap is not credited as if it were.

| File | What it holds |
|---|---|
| `data/regions/gtha/osm.json` | Roads and road names, rail tracks, water, parks and park names, rivers, buildings and building names, bus routes, stations and station names, place labels, escarpment lines |
| `data/regions/gtha/osm_tris.json` | Water triangles derived from the water polygons in `osm.json` |

The desktop 2D map draws the roads, rail, water, parks, rivers, buildings, stations and place labels. The 3D city and the people moving on the streets use the same road network. The file also holds bus routes, park names and escarpment lines. The browser reference in `reference/rails-or-roads.html` embeds the same extract.

The Greenbelt polygons in the simulation tables are a separate hand-traced approximation. The reference source says they are not from OpenStreetMap.

Map data from OpenStreetMap, © OpenStreetMap contributors.
The data is available under the Open Database License.
https://www.openstreetmap.org/copyright

This follows the OpenStreetMap Foundation attribution guidelines (https://osmfoundation.org/wiki/Licence/Attribution_Guidelines). Attribution is to OpenStreetMap. "© OpenStreetMap contributors" is the historical form those guidelines accept. "Map data from OpenStreetMap" is their example when the data is drawn to someone else's design. Linking to openstreetmap.org/copyright is how the guidelines say to show that the data is available under the Open Database License.

The Windows build copies this file next to `RightOfWay.exe`. The export also packs this file into the game.

## Art and fonts

The build fetches these free assets into `assets/ext/` (see `tools/fetch_assets.sh`).
The game runs without them and falls back to its own simple shapes and the built-in font.

| What | Source | Licence |
|---|---|---|
| Grass ground texture (`aerial_grass_rock`) | Poly Haven, https://polyhaven.com/a/aerial_grass_rock | CC0 1.0 (public domain) |
| Asphalt road texture (`asphalt_02`) | Poly Haven, https://polyhaven.com/a/asphalt_02 | CC0 1.0 (public domain) |
| Delivery truck and city models | Kenney, Starter Kit Racing and Starter Kit City Builder, https://github.com/KenneyNL | Models CC0 1.0 (public domain); kit code MIT |
| Inter typeface | Rasmus Andersson, via Google Fonts, https://github.com/google/fonts/tree/main/ofl/inter | SIL Open Font Licence 1.1 |
| Noto Color Emoji | Google, via Google Fonts, https://github.com/google/fonts/tree/main/ofl/notocoloremoji | SIL Open Font Licence 1.1 |

CC0 needs no credit, but we credit the authors anyway with thanks.

`tools/fetch_assets.sh` also downloads these Kenney packs. No game script loads them. Each pack's page states CC0.

| What | Source | Licence |
|---|---|---|
| Car Kit | https://kenney.nl/assets/car-kit | CC0 1.0 |
| Watercraft Kit | https://kenney.nl/assets/watercraft-kit | CC0 1.0 |
| Nature Kit | https://kenney.nl/assets/nature-kit | CC0 1.0 |
| City Kit (Commercial) | https://kenney.nl/assets/city-kit-commercial | CC0 1.0 |

The fetch saves Inter's `OFL.txt` next to the font. It does not save the Noto Color Emoji OFL text. Neither font file is committed; both are fetched at build time.

## Browser reference fonts

`reference/rails-or-roads.html` loads these from Google Fonts. The font files are not in this repository. Each family's OFL file on GitHub was read for this notice.

| What | Copyright line read from the OFL file | Licence |
|---|---|---|
| Barlow | Copyright 2017 The Barlow Project Authors (https://github.com/jpt/barlow) | SIL Open Font License 1.1 |
| Barlow Condensed | Copyright 2017 The Barlow Project Authors (https://github.com/jpt/barlow) | SIL Open Font License 1.1 |
| Bitter | Copyright 2011 The Bitter Project Authors (https://github.com/solmatas/BitterPro), with Reserved Font Name "Bitter Pro" | SIL Open Font License 1.1 |
| Playfair Display | Copyright 2017 The Playfair Display Project Authors (https://github.com/clauseggers/Playfair-Display), with Reserved Font Name "Playfair Display" | SIL Open Font License 1.1 |

## Engine

Godot Engine 4.7.2. MIT License. https://godotengine.org/license

The 4.7.2 export-templates archive does not contain a copyright file (its only text file is `version.txt`). The Windows release build downloads `LICENSE.txt` and `COPYRIGHT.txt` from the `4.7.2-stable` tag of the Godot repository and saves them as `GODOT-LICENSE.txt` and `GODOT-COPYRIGHT.txt` beside the executable.

## Sound

Music and sound effects are synthesized in `ui/audio.gd`. There are no third-party audio files.

## Original art

`icon.svg` is original.

## Tools that are not in the game build

These are used to develop or test. Their licence texts are not copied here, and they are not shipped in the Windows or web build.

| What | Where |
|---|---|
| jsdom | `harness/` tests. Its own package carries its licence after `npm ci`. |
| numpy and mapbox-earcut | `tools/triangulate_osm.py`, which writes `osm_tris.json`. The script is not in the game. |
