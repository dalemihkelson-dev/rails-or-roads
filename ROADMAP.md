# ROADMAP.md

## Current focus (from the owner)
Right of Way: **gameplay, presentation, performance, stability, replayability.**

## Candidates
These are suggestions derived from the README and code layout, not approved plans. The President sets the order.

- **Stability:** tutorial and first-year flow (`game/ui/tutorial.gd`, `game/ui/advisors.gd`); new-player smoke coverage in `game/tools/newplayer.gd`.
- **Performance:** keep the 3D city inside `game/tools/perf_budget.json` as systems grow (`game/map/city3d.gd`, `game/map/street_life.gd`, `game/map/citizens.gd`).
- **Presentation:** night and rain look (`game/map/shaders.gd`, `game/map/waterway.gd`), festivals (`game/map/festivals.gd`), harbour (`game/map/harbour.gd`).
- **Replayability:** saves and settings (`game/app/saves.gd`, `game/app/settings.gd`); more varied city starts in `game/data/`.
- **Parity:** keep `harness/` green as simulation code changes (`game/sim/`).

## Release
Every merge to `main` publishes the "latest" Windows prerelease. Before merging: `check.gd` and `smoke.gd` pass, parity `npm test` passes, and the other AI has reviewed (or the owner waived review).
