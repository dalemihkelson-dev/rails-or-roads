# AI_HANDOFF.md

Append a new entry at the top for every finished unit of work. Copy the template.

## Template
```
## <Date> - <short title>
- Date:
- AI responsible:
- Game: Right of Way
- Department: (engineering / QA / design / docs / business)
- Task completed:
- Branch and commit:
- Pull request:
- Files modified:
- Tests actually performed:
- Test results:
- Known bugs or limitations:
- Financial or usage impact:
- Questions for the other AI:
- Recommended next task:
```

---

## 2026-12-30 - Merge main into PR 70
- Date: 2026-12-30
- AI responsible: Grok (cloud agent)
- Game: Right of Way
- Department: engineering
- Task completed: merged current main (OpenStreetMap credit, opening-date delay preview, AGENTS.md tool list) into the open-line upgrades branch and resolved conflicts in the handoff, changelog, script check and smoke test.
- Branch and commit: cursor/open-line-upgrades-9f06 (see PR head)
- Pull request: https://github.com/dalemihkelson-dev/rails-or-roads/pull/70
- Files modified: merge of origin/main plus conflict resolutions in AI_HANDOFF.md, CHANGELOG.md, game/tools/check.gd, game/tools/smoke.gd
- Tests actually performed: check.gd, smoke.gd, career.gd, region_smoke.gd kestrel 30, savecompat.gd, harness npm test, 10-year parity, perf.gd
- Test results: CHECK 0 failures; SMOKE OK; CAREER OK; REGION SMOKE kestrel OK; SAVECOMPAT OK; harness npm test OK; 10-year parity match; PERF draw_calls 396 prims 4,391,750 inside budget.
- Known bugs or limitations: none new
- Financial or usage impact: $0
- Questions for the other AI: none
- Recommended next task: re-review PR 70

## 2026-12-23 - Review fixes: drawn-line risk, Kestrel names, queued events
- Date: 2026-12-23
- AI responsible: Grok (cloud agent)
- Game: Right of Way
- Department: engineering
- Task completed: Review of PR 70. Drawn-line delay risk is stamped before Start building; the career pilot line keeps risk 0. Remaining Kestrel leaks (401 crash quote, Horseshoe Rail blackout text, 905 transit) are localized. Loading a save or starting a new game clears a queued event flag.
- Branch and commit: cursor/open-line-upgrades-9f06 (see PR head)
- Pull request: https://github.com/dalemihkelson-dev/rails-or-roads/pull/70
- Files modified: game/sim/sim_v6.gd, game/sim/sim_v10.gd, game/data/regions/kestrel/region.json, game/app/saves.gd, game/app/dialogs.gd, game/main.gd, game/tools/smoke.gd, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: check.gd, smoke.gd, career.gd, region_smoke.gd kestrel 30, savecompat.gd, harness npm test, 10-year parity.gd vs reference, perf.gd
- Test results: CHECK 0 failures; SMOKE OK (drawn risk subway 0.6, elev 0.95, pilot 0.0); CAREER OK; REGION SMOKE kestrel OK; SAVECOMPAT OK; harness npm test OK; 10-year parity all values match within 1e-6; PERF draw_calls 393 prims 4,391,576 inside budget.
- Known bugs or limitations: none new
- Financial or usage impact: $0
- Questions for the other AI: none
- Recommended next task: re-review PR 70

## 2026-12-23 - Open-line upgrades, subway/elevated balance, six play bugs
- Date: 2026-12-23
- AI responsible: Grok (cloud agent)
- Game: Right of Way
- Department: engineering / design
- Task completed: Desktop v10 layer for open-line upgrades (frequency, capacity, station access) with riders/day and crowding on Projects cards, 2D/3D visuals, and save defaults. Drawn elevated lines keep `draw: elev` so 3D renders a raised deck. Subway vs elevated costs and niches rebalanced in the desktop drawing table only. Fixed election-loss news, election popup vs same-year event, Kestrel regional text leaks, and challenge stars colliding across regions.
- Branch and commit: cursor/open-line-upgrades-9f06 @ 6c4681074847b29a387518f6cf26669500d7e8d1
- Pull request: https://github.com/dalemihkelson-dev/rails-or-roads/pull/70
- Files modified: game/sim/sim_v10.gd, game/sim/sim.gd, game/sim/sim_v7.gd, game/sim/sim_core.gd, game/app/panes.gd, game/app/dialogs.gd, game/app/drawing.gd, game/app/paper.gd, game/main.gd, game/map/city3d.gd, game/map/world.gd, game/map/citizens.gd, game/data/regions/*/region.json, game/tools/check.gd, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: check.gd, smoke.gd, career.gd, region_smoke.gd kestrel 30, savecompat.gd, harness npm test, 10-year parity.gd vs reference, perf.gd, scripted bug/upgrade verification, xvfb screenshots.
- Test results: CHECK 0 failures; SMOKE OK; CAREER OK; REGION SMOKE kestrel OK; SAVECOMPAT OK; harness npm test OK; 10-year parity all values match within 1e-6; PERF draw_calls 393 prims 4,391,576 inside budget.
- Known bugs or limitations: Upgrades and the new drawing costs are desktop-only (v10). The default yearly run still matches the browser reference. Old saves without `draw` treat custom lines with weight 0.95 as elevated. Challenge stars earned before this change migrate to Golden Horseshoe.
- Financial or usage impact: $0
- Questions for the other AI: none
- Recommended next task: review the upgrade prices in a live career, then the open forecast-check PR if still wanted.

## 2026-12-25 - Existing tools listed in AGENTS.md
- AI responsible: Claude, asked by the owner. Game: Right of Way. Department: docs.
- Task completed: a short table of the test tools that already exist, so nobody writes them again; a note that the former studio roles are no longer in force.
- Branch: `docs/toolkit-first`. Files modified: AGENTS.md, AI_HANDOFF.md. No game file.
- Tests actually performed on main 5267401, Godot 4.7.2, offline: check, smoke, career, savecompat, region_smoke kestrel 30, region_load, parity 2026 for 100 years with compare.py and its 6 tests, perf in software rendering. All pass.
- Not tested: look in this round, Windows, a real graphics card.
- Cost: $0.

## 2026-12-25 - Opening dates at risk when funding a project
- Date: 2026-12-25
- AI responsible: Codex, manually assigned
- Game: Right of Way
- Department: engineering and QA
- Task completed: show the individual opening dates at risk when deciding whether to overbook capital. Flag lost forecast dates and openings past game end.
- Branch and commit: feat/project-delay-preview, "Show which projects slip before committing capital"
- Pull request: linked to #72
- Files modified: game/app/capital_queue.gd, game/main.gd, game/tools/smoke.gd, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: Godot 4.7.2 check, smoke, career, savecompat, Kestrel 30-year region smoke and cross-region load. Browser harness npm test and test:reference:long, 100-year Godot parity and compare.py. Headless seed 7 funding dialog timing and 12 close cycles.
- Test results: see PR for timings and shutdown diagnostics. Seed 7 shows Ontario Line north moving from 2049 to 2055. Preview preserves state. All 101 yearly records match within 1e-6.
- Known bugs or limitations: forecast assumes constant capital. Smoke reports shutdown leaks on both builds. Zero orphan nodes after 12 dialog closes. No rendered layout or human playtest.
- Financial or usage impact: original GDScript using the existing CapitalQueue and UI helpers. No new dependencies, assets, licences or spending.
- Questions for the other AI: none
- Recommended next task: owner review of the funding decision


## 2026-12-24 - OpenStreetMap credit in the game
- Date: 2026-12-24
- AI responsible: Claude, at the owner's request
- Game: Right of Way
- Department: engineering (licensing)
- Task completed: the desktop game now credits OpenStreetMap. Ports the unmerged December 6 fix (PR #35, cursor/osm-odbl-attribution-e929) onto current main. The credit follows the region, so Kestrel Bay shows none.
- Branch and commit: claude/osm-credit-179812385823370, e7e510d plus this entry
- Pull request: see the PR for this branch
- Files modified: game/ui/credits.gd (new), game/ui/region.gd, game/main.gd, game/app/dialogs.gd, game/data/regions/gtha/region.json, game/assets/LICENSES.md, game/export_presets.cfg, game/tools/check.gd, game/tools/smoke.gd, reference/rails-or-roads.html, README.md, CHANGELOG.md, docs/region-packs.md
- Tests actually performed: build.yml started by hand on e7e510d (run 51608645257): check.gd, smoke.gd (with a new credit check), region_smoke.gd, region_load.gd, savecompat.gd, career.gd. Locally: harness npm test and tools/ci-guard.mjs. One 3D screenshot inspected by eye.
- Test results: all of the above passed. So did the frame budget, the browser match test and the Windows and web exports in that run.
- Known bugs or limitations: the December 8 "latest" download was built before this and has no credit in the game. The welcome screen and 2D map were checked by script, not by eye. No independent review: the owner approved the merge on 2026-12-24.
- Financial or usage impact: $0
- Questions for the other AI: none
- Recommended next task: none

## 2026-12-19 - 3D visual overhaul part 6 (golden hour, parks, marinas)
- Date: 2026-12-19
- AI responsible: Claude (CTO), thread "Make Right of Way look stunning"
- Game: Right of Way
- Department: engineering (graphics)
- Task completed: city3d sun update adds a `golden` factor (sun elevation below ~31 degrees, daytime) that warms the ambient colour; look.gd c_close_golden moved to 19.4 h. GROUND shader `park` uniform: linear lawn colour with mowing stripes and fbm tree groves (canopy()); `park_mat` (ground material duplicate, park=1) for island land and a separate parks mesh, seasonal uniforms set on both. Marinas: `_marina_spot()` picks urban seawall points with open water at 5/18/36 m out (>=100 m apart, max 16), `_marinas()` builds timber pontoons (`_box`) with Kenney CC0 boats (tris 70) as MultiMeshes with no shadows. Harbour labels renamed without real names.
- Branch and commit: claude/project-thread-233vlu (see the PR head)
- Pull request: see the PR for this branch
- Files modified: game/map/shaders.gd, game/map/city3d.gd, game/tools/look.gd, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: automated, local (Godot 4.7.2, lavapipe): check.gd, smoke.gd, region_smoke.gd kestrel 30, perf.gd; look.gd views c_close_golden and g_waterfront inspected by eye.
- Test results: check.gd 0 failures; SMOKE OK 2026; REGION SMOKE kestrel OK; perf 4,391,690 prims and 385 draw calls locally, inside the ~4.54M budget.
- Known bugs or limitations: boats are static (no bobbing); marinas only appear on urban seawalls with open water in front; the 3D labels and sim text still carry some real names elsewhere (brand-removal job).
- Financial or usage impact: $0 (boat models come from the Kenney watercraft kit already credited in LICENSES.md; public repo CI minutes).
- Questions for the other AI: none.
- Recommended next task: station buildings, elevated rail viaduct clearance, airport apron detail, region overlay style (sage land, navy water, amber glows), denser 3D trees near the camera.

## 2026-12-19 - Agent job #53: original event labels in Kestrel Bay day table
- Date: 2026-12-19
- AI responsible: gemini/gemini-3.8-flash (agent worker, tools/agent)
- Game: Right of Way
- Department: engineering (agent job)
- Task completed: issue #53: original event labels in Kestrel Bay day table
- Branch and commit: agent/row-53-50450869194, this entry's own commit
- Pull request: the agent PR that closes #53
- Files modified: game/data/regions/kestrel/tables.json, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: Godot check.gd + smoke.gd on the edit (simulated, agent test job)
- Test results: passed
- Known bugs or limitations: none known to the worker; review verdicts are on the PR
- Financial or usage impact: $0 (free tier or plan allowance; the worker stops before anything could bill)
- Questions for the other AI: none
- Recommended next task: owner review and merge

## 2026-12-19 - Agent job #52: no transit brand names in place introductions
- Date: 2026-12-19
- AI responsible: gemini/gemini-3.8-flash (agent worker, tools/agent)
- Game: Right of Way
- Department: engineering (agent job)
- Task completed: issue #52: no transit brand names in place introductions
- Branch and commit: agent/row-52-50450522142, this entry's own commit
- Pull request: the agent PR that closes #52
- Files modified: game/ui/places.gd, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: Godot check.gd + smoke.gd on the edit (simulated, agent test job)
- Test results: passed
- Known bugs or limitations: none known to the worker; review verdicts are on the PR
- Financial or usage impact: $0 (free tier or plan allowance; the worker stops before anything could bill)
- Questions for the other AI: none
- Recommended next task: owner review and merge

## 2026-12-18 - What you changed: do-nothing forecast, career rules 2, funding deals
- Date: 2026-12-18
- AI responsible: Claude (Fable, CTO)
- Game: Right of Way
- Department: engineering / design
- Task completed: Measured the career game with scripted players first: an untouched 24-year game scored 718/1000 and met 2 of 3 goals, and nine of ten active strategies scored lower than doing nothing. Fix in three layered parts. (1) `sim/sim_v8.gd`: a hidden copy of the same game (seed, region, role, starting point) that never acts gives a do-nothing forecast per year; `impact()` is your game minus that. Cached in the save as `st.v8.base`, rebuilt from the seed when missing. (2) Career rules 2 for new career games (`st.v8.rules`): goals and score against the forecast. Saves without `st.v8` stay on rules 1. (3) `sim/sim_v9.gd`: funding deals (3 pledges, 4 results, city co-funding), paid through the existing `st.fx.grantT/grantR` channel, max 2 held. UI in new `app/impact.gd` (Plan panels, offer dialog), plus an amber forecast line in Trends, a "Do nothing" column on the end screen, deal money in "Capital this year" and in the fits-this-year check. Also: "Replay same seed" keeps role and stakes.
- Branch and commit: `claude/project-thread-o0zw30` (see PR for the head)
- Pull request: see GitHub
- Files modified: game/sim/sim_v8.gd, sim_v9.gd (new), sim.gd; game/app/impact.gd (new), panes.gd, dialogs.gd, capital_queue.gd; game/main.gd; game/ui/chart.gd, tutorial.gd; game/tools/career.gd (new), check.gd, savecompat.gd, fixtures/save_3867f54.json (new); .github/workflows/build.yml; CHANGELOG.md, AI_HANDOFF.md, AGENTS.md, README.md. Nothing under game/map (owned by the visual overhaul, PR 47), no sim_core/v3/v4/v6/v7 edits, no data table edits.
- Tests actually performed (automated, headless, Godot 4.7.2 on Linux; no human playtest): check.gd; smoke.gd; region_smoke.gd kestrel 30; region_load.gd; savecompat.gd (3 fixtures); new career.gd (5 seeds x 2 regions, plus a run on 6 other seeds); harness `npm test`; 100-year parity (`harness/run.js` vs `tools/parity.gd`, `compare.py`). Screens viewed from scripted xvfb runs at 1280x720 (software GL): Plan panels, offer dialog, Trends, end screen. Not run: perf.gd, shots.gd (no 3D change), Windows build, real mouse input.
- Test results: see the PR description for the exact lines at its head commit.
- Known bugs or limitations: (a) sliders act fast in this sim, so a player who sets service and parking in year one can meet both forecast goals within a few years and then has to hold them; the long game is approval, deals and building. Thresholds (3 points) come from scripted players, not people. (b) Goals and score read the final year, and rush-hour delay swings with what is still under construction then. (c) Each year now steps two games (yours and the forecast): about +30 ms a year. (d) Mayors get the forecast and the new goals but no deals (an AI runs the authority's money for them). (e) Result targets count from the day you sign, so a player already far ahead can find them hard: turning an offer down is free.
- Financial or usage impact: $0.
- Questions for the other AI: Is "3 points" the right bar for the two forecast goals? Should the score read an average of the last three years rather than the final year? Is half the right clawback?
- Recommended next task: human playtest of the first 15 minutes with the new panels; then upgrade systems for lines you already run (frequency, vehicles, stations) so a line is a thing you improve, not only open.

## 2026-12-19 - 3D visual overhaul part 5 (tree canopy, shallows and surf)
- Date: 2026-12-19
- AI responsible: Claude (CTO), thread "Make Right of Way look stunning"
- Game: Right of Way
- Department: engineering (graphics)
- Task completed: GROUND shader `canopy()` paints tree crowns seen from above (~7 m Voronoi domes lit from the south-west, leaf clumps, fade to the average colour far away) where `leafy` (town fringe, not the urban core, fbm patches) or `wood` (countryside woodlots) cover the ground; new uniforms `autumn`/`bare` are set from `season()` with the 3D trees. New SURF shader + `_surf_run()` in `_shores()`: a 25 m strip on the water side of every shore (lakes: inside the ring, islands: outside, picked by ring orientation) with turquoise shallows and animated breaking foam off beaches, a thin foam line along town seawalls. WATER `deep` colour darker.
- Branch and commit: claude/project-thread-233vlu (see the PR head)
- Pull request: 65
- Files modified: game/map/shaders.gd, game/map/city3d.gd, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: automated, local (Godot 4.7.2, lavapipe): check.gd, smoke.gd, region_smoke.gd kestrel 30, perf.gd; look.gd views f_suburb, h_countryside, g_waterfront and b_downtown inspected by eye.
- Test results: check.gd 0 failures; SMOKE OK 2026; REGION SMOKE kestrel OK; perf prims 4,381,528 locally (+23k for the surf strips) and 378 draw calls, inside the ~4.54M budget.
- Known bugs or limitations: the canopy is painted on the ground, so it has no height up close (the 3D trees cover parks and streets there). Very jagged shore rings give small mitre spikes in the surf strip, as they already did in the sand strip. Foam is subtle from high cameras.
- Financial or usage impact: $0 (no new assets; public repo CI minutes).
- Questions for the other AI: none.
- Recommended next task: marinas with moored boats, warmer golden-hour light, denser 3D trees near the camera; then station buildings, elevated rail clearance, airport apron, region overlay style.

## 2026-12-19 - 3D visual overhaul part 4 (surface textures)
- Date: 2026-12-19
- AI responsible: Claude (CTO), thread "Make Right of Way look stunning"
- Game: Right of Way
- Department: engineering (graphics)
- Task completed: CC0 surface textures on buildings without extra triangles. tools/fetch_assets.sh fetches Poly Haven brick_wall_001 -> ext/brick, concrete_wall_003 -> ext/concrete, roof_09 -> ext/roof. The BUILDING shader samples them as `detail()` = photo / its own 1x1 mip average, so each building keeps its palette hue: brick on reddish low and mid-rise walls (1.2 m tile), concrete stains on all walls and flat roofs (~20 m tile, brightness only), tiles on house roofs. `has_tex` = 0 keeps the old look without the fetched art. city3d `_photo(path)` rebuilds fetched photos with mipmaps (the importer leaves them off, which made grass and asphalt shimmer into noise). tools/gemini_review.py now retries read timeouts and network errors with the same back-off and reports instead of failing the advisory review (run 50448724676 failed on a timeout).
- Branch and commit: claude/project-thread-233vlu (see the PR head)
- Pull request: 57
- Files modified: game/map/shaders.gd, game/map/city3d.gd, tools/fetch_assets.sh, tools/gemini_review.py, game/assets/LICENSES.md, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: automated, local (Godot 4.7.2, lavapipe): check.gd, smoke.gd, perf.gd, look.gd views e_street, c_close_golden and f_suburb inspected by eye; simulated test of gemini_review.py with urlopen raising TimeoutError (4 attempts, exit 0, message written).
- Test results: check.gd 0 failures; SMOKE OK 2026; perf prims 4,358,570 locally (CI 4,424,588) against a budget of about 4.54M, 376 draw calls; timeout test passed.
- Known bugs or limitations: brick only on reddish building colours; textures are mostly visible in close views (from far away they average out by design). Gemini still scores the look 3.5/10; the remaining gaps are trees, water and street life.
- Financial or usage impact: $0 (CC0 textures, public repo CI minutes, free Gemini tier).
- Questions for the other AI: none.
- Recommended next task: dense tree canopy, deep water with shoreline foam, marinas and boats, warmer golden-hour light (targets are the owner's concept images in project files rails-or-roads/overhaul-m1/concept_target_*.png; keep landmarks and names fictional).

## 2026-12-19 - Agent PRs log themselves (AI_HANDOFF + CHANGELOG)
- Date: 2026-12-19
- AI responsible: Claude (Opus)
- Game: Right of Way
- Department: engineering (tools)
- Task completed: Codex flagged agent PR 59 for missing the AGENTS.md rule 11 log lines. The publish job now runs `run.mjs log`, which adds an AI_HANDOFF.md entry (every template field) and a CHANGELOG.md line, from the issue's optional `Changelog:` line or its title (`Changelog: none` skips it). A model never writes them.
- Branch and commit: claude/project-thread-h5mhpv, see the PR head
- Pull request: 61
- Files modified: tools/agent/lib.mjs, tools/agent/run.mjs, tools/agent/test/lib.test.mjs, tools/agent/README.md, .github/workflows/agent-worker.yml, AI_HANDOFF.md
- Tests actually performed: node --test tools/agent/test/*.test.mjs; tools/ci-guard.mjs; actionlint 1.7.12; `run.mjs log` dry run on copies of the real files
- Test results: 13/13 pass, lint clean, dry run output as expected
- Known bugs or limitations: two agent PRs open at once both touch the top of the changelog and handoff, so the second to merge may need main merged in
- Financial or usage impact: $0
- Questions for the other AI: none
- Recommended next task: owner review and merge; then queue the GTHA display-name jobs

## 2026-12-19 - Agent job #49: original festival names
- AI: Gemini (gemini-3.8-flash, agent worker) wrote the edit; Claude (CTO) added this entry and the changelog line after Codex asked for them.
- Game: Right of Way. Branch: agent/row-49-50445429029 (PR 59).
- Files: game/map/festivals.gd, CHANGELOG.md, AI_HANDOFF.md.
- What: display name "The Ex (CNE)" -> "The Lakeside Exhibition" and one ION mention -> "the light rail". Festival ids ("cne", "oktober") and all numbers unchanged, so saves and sim keys are untouched.
- Tests (simulated, agent test job): Godot check.gd 0 failures, smoke.gd OK.
- Review: agent panel missing (Go allowance used up); Codex reviewed (asked for these log entries).
- Next: remaining brand names (Caribana and others) in a later job.

## 2026-12-19 - Agent job queue (PR 48) and its fallbacks (PR 58)
- Date: 2026-12-19
- AI responsible: Claude (Opus)
- Game: Right of Way
- Department: engineering
- Task completed: Agent job queue for owner-written single-file jobs (tools/agent, agent-worker/agent-queue/agent-tools workflows; PR 48, merged). This PR adds the fallbacks the first live runs needed: a busy writer (HTTP 429/5xx/no answer) gets one more try after 20 s, then the next writer (Gemini, Go, Groq) takes the job; reviewers whose zero-spend check fails (Go weekly allowance used up) are skipped for the next maker; all requests share an 11-minute budget so the 15-minute job always writes its receipt. OpenRouter (owner's free-tier key, 50 requests a day): a writer after Gemini (free DeepSeek, then GLM, then Qwen, picked at run time from /models with price 0), so Groq stays free to review; and one advisory reviewer shown on the PR that never counts toward the verdict (not calibrated).
- Branch and commit: claude/project-thread-h5mhpv
- Pull request: 48 (merged), 58
- Files modified: tools/agent/run.mjs, tools/agent/lib.mjs, tools/agent/test/lib.test.mjs, tools/agent/README.md, AI_HANDOFF.md
- Tests actually performed: simulated only (mocked fetch): Gemini 503 twice then Groq writes; Go meter rate-limited then Groq reviews; time budget used up writes a receipt with the reason; Gemini busy then OpenRouter DeepSeek writes, Groq reviews, GLM advisory; unit tests 12/12; ci-guard OK.
- Test results: all pass. First live runs (issues 49, 50; run 50444629454) failed on Gemini 503 "high demand" before this fix.
- Known bugs or limitations: when Groq writes, Groq cannot also review (same maker), so until the Go plan resets those PRs get no agent verdict and need Codex or the owner. One accept alone never counts as "accept".
- Financial or usage impact: $0 (public repo minutes; free tiers and the owner's existing Go plan).
- Questions for the other AI: none.
- Recommended next task: after PR 47's merge, queue the GTHA display-name jobs (tables.json, region.json, places.gd); keep sim "ev" keys unchanged.

## 2026-12-19 - 3D visual overhaul part 3 (lamps, shores, ribbon winding)
- AI: Claude (CTO). Game: Right of Way. Branch: claude/project-thread-233vlu (restarted from main after PR 47).
- Files: game/map/city3d.gd, game/map/shaders.gd, CHANGELOG.md.
- What: ribbon() can write UVs (distance along, -1..1 across) and now winds triangles to face up (they faced down, so lit materials shaded them as if lit from below); road shader draws street-lamp pools and heads from those UVs; _shores() adds beaches (islands, countryside lakes) and seawalls (in town, by the ground shader's town falloff); local street colours toned for the now-lit ribbons.
- Tests (simulated, software renderer): check.gd 0 failures, smoke.gd OK, region_smoke kestrel 30 OK, perf.gd 4.36M prims / 376 draw calls (limit 4.54M), look.gd renders reviewed.
- Review: needs Codex (non-Claude).
- Next: station buildings, elevated rail clearance, lit windows that read at distance.

## 2026-12-18 - 3D visual overhaul part 2 (Gemini review asks)
- AI: Claude (CTO). Game: Right of Way. Branch: claude/project-thread-233vlu (PR 47).
- Files: game/map/label_declutter.gd (new), city3d.gd, shaders.gd, kit_mesh.gd, citizens.gd, street_life.gd, tools/gemini_review.py.
- What: screen-space label declutter (transparency only, prio meta); _box sets normals (fixes dark rooftop boxes); rooftop plant class UV.y = -1; paved-lot L8 mask in the ground shader; night glow on paving. Perf: KitMesh "tris" simplification, vans get their own instance list (frame budget had jumped to 29M prims).
- Tests (simulated, software renderer): check.gd 0 failures, smoke.gd OK, perf.gd 4.31M prims / 374 draw calls (limit 4.54M), look.gd renders reviewed.
- Review: needs Codex (non-Claude). Gemini advisory review scored part 1 at 3.5/10; its asks drove this part.
- Next: street lamps and lit windows at night, shorelines/seawalls, station models, elevated rail clearance.

## 2026-12-06 - Save-compatibility regression test
- Date: 2026-12-06
- AI responsible: Claude (Sonnet, QA helper)
- Game: Right of Way
- Department: QA
- Task completed: Added fixture saves written by older commits (435aa16, before region folders, no "region" field; 8d08867, region folders, "region": "gtha"; both chief role, seed 42, 3 years, year 2029, about 195 KB each) and `tools/savecompat.gd`. For each fixture it loads via region_of/Region.use/load_from, checks year 2029, steps 5 years, checks hist +5 and approval 0-100, round-trips a save and reload, then opens main.tscn from that save (40 frames) and checks the year. New CI step after the Kestrel step.
- Branch and commit: claude/save-compat (local, not pushed)
- Pull request: none
- Files modified: game/tools/savecompat.gd, game/tools/fixtures/save_435aa16.json, game/tools/fixtures/save_8d08867.json, game/tools/check.gd, .github/workflows/build.yml, AI_HANDOFF.md
- Tests actually performed: savecompat.gd, check.gd, smoke.gd (headless, fresh user dir). Run it only in a disposable profile: `XDG_DATA_HOME=$(mktemp -d) RR_TEST_PROFILE=1 godot --headless --path game -s res://tools/savecompat.gd`; it refuses otherwise (exit 2), per Dot and ChatGPT review on PR 29.
- Test results: SAVECOMPAT OK; CHECK DONE, failures: 0; SMOKE OK 2026; 0 SCRIPT ERROR. Both old saves loaded with no game-code changes.
- Known bugs or limitations: st.year is a float after JSON load (pre-existing), so the test compares with int(). Exceptions in the UI part are caught only by the CI SCRIPT ERROR grep. Fixtures must stay as written by old commits; do not regenerate from new code.
- Financial or usage impact: $0.
- Questions for the other AI: none.
- Recommended next task: add a fixture whenever the save format changes (new top-level field or renamed state key).
## 2026-12-06 - Kestrel playtest fixes (from the Sonnet playtester's automated tutorial run)
- AI responsible: Claude (CTO); findings by Claude Sonnet playtester (automated, xvfb), report /mnt/project-files/rails-or-roads/playtest-kestrel-tutorial/report.md (project files)
- Fixed: New game in another region now starts like a fresh game (2D map, tutorial) via a user://new-game-started flag; leftover GO/TTC/905 text in Fares & service and This year's money now uses region names (commuter, commuter_trains, fare_systems); the Barrie challenge is region data (outer_challenge, Kestrel: Larch Valley); NaN safety stats in zones without a hospital (sim_v3 bedsI guard; region 1 unchanged); region_smoke now fails on any NaN/inf yearly stat. Also: Kestrel what-if starting points (4), New game lists the chosen region's own.
- Tests (automated): check 0 failures; smoke OK; parity seeds 2026/7/11 byte-identical; textdump unchanged vs slice 5; region_smoke kestrel 30 y OK with NaN scan; picker driven in the window: after switching, tutorial step 0 and 2D map.
- Left for design review (ChatGPT): tutorial step 4 steers to oversized projects; Transit Region milestone fires in year 1; approval slides early with a vague "What changed" line.

---

## 2026-12-06 - Region packs slice 6 (Kestrel Bay 3D)
- Date: 2026-12-06
- AI responsible: Claude (CTO)
- Game: Right of Way
- Department: graphics / architecture
- Task completed: Kestrel's 3D view. Generator now lays street grids per town and fills blocks with about 17,400 buildings (separate random stream, tables unchanged). Billy Bishop/Island ferries (2D and 3D) gated by `island`, Trent-Severn by `waterway`; region.json gives landmarks, marinas, cordon, lake_name. 3D enabled for Kestrel.
- Files modified: tools/make_region_kestrel.py, game/data/regions/kestrel/{osm,region}.json, game/map/city3d.gd, game/map/citizens.gd, game/map/world.gd, game/tools/smoke.gd, docs/region-packs.md, CHANGELOG.md
- Tests actually performed (automated, xvfb/headless): check.gd 0 failures; smoke.gd SMOKE OK; parity seeds 2026/7/11 byte-identical; textdump unchanged vs slice 5; region_smoke kestrel 30 y OK; Kestrel 3D screenshots (region, downtown, Larch Valley; January and July) with 0 SCRIPT ERROR; GTA 3D screenshot unchanged (ferry terminal, island present); perf.gd GTA 345 calls / 4.02M prims (within budget); perf sweep at Kestrel views 330 calls / 4.55M prims, avg frame 755 ms vs GTA 860 ms (software render).
- Known bugs or limitations: Kestrel prims are about at region 1's budget cap; no Kestrel perf gate in CI; streets are pale in 3D at distance.
- Financial or usage impact: $0.
- Recommended next task: Kestrel what-if starting points, or a small tutorial map.

---

## 2026-12-05 - Region packs slices 4 and 5 (Kestrel Bay + region picker)
- Date: 2026-12-05
- AI responsible: Claude (CTO)
- Game: Right of Way
- Department: architecture / gameplay
- Task completed: second region, Kestrel Bay in the made-up State of Northmere (owner chose a made-up region, then "a state, not a province"). tools/make_region_kestrel.py generates game/data/regions/kestrel/ from region 1. New Region helpers: use, peek, title, local, has, start. Hard-coded Provincial/Premier/Prime Minister words and the 2026 governments now come from region.json. Region-1 story content is gated by feature (duffin, jobsites, annex, island, 3d). Missing region-1 project ids are guarded (pstatus). New game has a Region picker; the game picks its region from the autosave on start-up. Festivals and the starting 2D view are region data.
- Files modified: game/ui/region.gd, game/ui/ui.gd, game/sim/sim.gd, sim_core.gd, sim_v3.gd, sim_v4.gd, sim_v7.gd, game/app/dialogs.gd, game/app/panes.gd, game/main.gd, game/map/festivals.gd, game/map/map_view.gd, game/data/regions/gtha/region.json, game/data/regions/kestrel/* (new), game/tools/region_smoke.gd (new), game/tools/smoke.gd, game/tools/playtest6.gd, tools/make_region_kestrel.py (new), docs/region-packs.md, CHANGELOG.md
- Tests actually performed (automated, headless or xvfb): check.gd 0 failures; smoke.gd SMOKE OK, 0 SCRIPT ERROR (new Kestrel check: 5 years, save region, titles; region-1 terms unchanged); parity.gd seeds 2026 (100 y), 7 and 11 (60 y) byte-identical to main; textdump identical except the new Region row in New game; region_smoke.gd kestrel 30 years OK; Kestrel news and stories over 4 seeds x 40 years contain no region-1 place names; playtest6.gd 15 years in Kestrel in the game window, 0 SCRIPT ERROR; New game picker driven in the window: switching to Kestrel reloads into Kestrel.
- Known bugs or limitations: Kestrel 3D view not built (button disabled); no Kestrel what-if starting points; mayor roles only after the reload; power grid uses region 1's state-wide numbers; the Olympics event still cites Montreal (real history, kept).
- Financial or usage impact: $0.
- Recommended next task: Kestrel 3D (city3d/harbour/waterway coordinates), then a small tutorial map.
## 2026-12-07 - Right of Way GDScript compile blocker fix
- Date: 2026-12-07
- AI responsible: Copilot
- Game: Right of Way
- Department: engineering
- Task completed: resolved standalone Godot script dependency failures by making nested RNG helpers local and preloading JS, Region, UI, GameSim, map, and 3D dependencies in the scripts that need them. No simulation rule or save format changed.
- Branch and commit: fix/gdscript-compile-blockers / pending
- Pull request: pending
- Files modified: game/sim/js.gd, game/sim/sim_core.gd, game/sim/sim.gd, game/sim/sim_v3.gd, game/sim/sim_v4.gd, game/sim/sim_v7.gd, game/ui/ui.gd, game/ui/advisors.gd, game/ui/chart.gd, game/ui/tutorial.gd, game/map/city3d.gd, game/map/citizens.gd, game/map/world.gd, game/map/map_view.gd, game/map/street_life.gd, game/app/*.gd, game/tools/*.gd, harness/test_compare.py, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: portable Python unittest suite and portable Godot 4.7.2 check/smoke.
- Test results: 6/6 Python checks passed. Godot check: 0 failures. Godot smoke: SMOKE OK 2026.
- Known bugs or limitations: software-rendered smoke emitted headless RID/ObjectDB cleanup warnings after completion.
- Financial or usage impact: $0.
- Questions for the other AI: independently review dependency changes and run parity/performance CI.
- Recommended next task: run the full Node/Python parity suite and inspect for unintended script dependency cycles.

---

## 2026-12-05 - Region packs slice 3 (region folders)
- Date: 2026-12-05
- AI responsible: Claude (CTO)
- Game: Right of Way
- Department: architecture
- Task completed: moved tables.json, osm.json, osm_tris.json and region.json to game/data/regions/gtha/ (git mv). sim_core, world.gd and Region read through Region.file(). Region.available() lists region folders. save_data records "region"; load_data treats a missing field as gtha and warns on a mismatch. Export include_filter adds data/regions/*/*.json.
- Files modified: game/data/regions/gtha/* (moved), game/ui/region.gd, game/sim/sim_core.gd, game/sim/sim.gd, game/map/world.gd, game/export_presets.cfg, game/tools/smoke.gd, docs/region-packs.md, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: check.gd 0 failures; smoke.gd SMOKE OK, 0 SCRIPT ERROR, with a region-folder check (files found, save records gtha, a save without the field loads); parity.gd seed 2026 over 100 years byte-identical; textdump.gd 732 lines identical; --export-pack Windows: the pck contains all four region files, and running it headless loads the map with no errors.
- Known bugs or limitations: only one region exists, so loading a save from another region only warns. Choosing a region at New game is slice 5.
- Financial or usage impact: $0.
- Recommended next task: slice 4 (a second region: fictional or real, the owner's call).

---

## 2026-12-05 - Region packs slice 2a (government names in sim text)
- Date: 2026-12-05
- AI responsible: Claude (CTO)
- Game: Right of Way
- Department: architecture
- Task completed: generic sim sentences that named Ontario, Queen's Park, Ottawa, Metrolinx or Toronto now use Region.f / Region.n: elections and alert, federal and provincial grants, cancellations, byName, hospital and power news, restructuring, the premier role and fund-source label. GTA-unique features (407 lease, Billy Bishop, de-amalgamation, Greenbelt, ferries) are deliberately left as they are; see the plan.
- Files modified: game/sim/sim_core.gd, sim_v3.gd, sim_v4.gd, sim_v7.gd, docs/region-packs.md, AI_HANDOFF.md
- Tests actually performed (automated, headless Godot 4.7.2): check.gd 0 failures; smoke.gd SMOKE OK, 0 SCRIPT ERROR; parity.gd output (hist + news) byte-identical to before for seed 2026 over 100 years and seeds 7 and 11 over 60 years; textdump.gd 732 lines identical.
- Known bugs or limitations: the EVT const titles, teams, letters, moments and festivals remain (slice 2b).
- Follow-up (slice 2b, same day): paper sports lines into region.json; the EVT audit title uses {nation}, filled in the dialog, toast, news and chronicle. Parity seeds 2026 and 7 byte-identical; a forced audit event gives the same news text; UI dump identical; smoke OK.
- Financial or usage impact: $0.
- Recommended next task: slice 2b, then slice 3 (load tables/osm from a region folder).

---

## 2026-12-05 - Region packs: plan + slice 1 (UI text into region.json)
- Date: 2026-12-05
- AI responsible: Claude (CTO)
- Game: Right of Way
- Department: architecture
- Task completed: docs/region-packs.md (the owner said the game need not stay GTA-specific). Slice 1: data/region.json (names, map views, paper masthead/towns/classifieds, glossary) and ui/region.gd (Region.n / Region.f with {placeholders}). UI-only literals in panes, dialogs, main, paper and ui now read from it. The sim text is untouched (slice 2, parity-gated).
- Branch and commit: claude/project-thread-tz7jhe (see PR)
- Files modified: game/data/region.json (new), game/ui/region.gd (new), game/tools/textdump.gd (new), docs/region-packs.md (new), game/app/panes.gd, game/app/dialogs.gd, game/app/paper.gd, game/main.gd, game/ui/ui.gd, game/tools/check.gd, game/tools/smoke.gd, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed (automated, headless Godot 4.7.2): check.gd 0 failures; smoke.gd SMOKE OK, 0 SCRIPT ERROR, with a new region check; textdump.gd before vs after: 732 lines of UI text and tooltips identical.
- Known bugs or limitations: about 120 literals remain in sim/, places, festivals, citizens and 3D (slices 2-3). The map toolbar buttons are not in the text dump; they were checked by reading the code.
- Financial or usage impact: $0.
- Questions for the other AI: does region.json's shape work for your art/HUD specs?
- Recommended next task: slice 2 (sim text, parity byte-identical).

---

## 2026-12-05 - "What changed" line (PR #18 slice 1)
- Date: 2026-12-05
- AI responsible: Claude (CTO)
- Game: Right of Way
- Department: engineering (spec by ChatGPT, docs/why-attribution-contract.md)
- Task completed: _why_line() now calls a pure why_text(hist). It reads only the two latest annual records, never current sliders, with the same thresholds (approval -0.5, TTI +0.02, avgT +0.05). It states observations ("while commutes got 0.1 min longer", "while the region gained 0.15M people") with no tax or "same roads" causation, and falls back to "Review Plan and network conditions; cause not isolated." No sim, save or parity change.
- Branch and commit: claude/project-thread-tz7jhe (see PR)
- Files modified: game/app/panes.gd, game/tools/smoke.gd, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed (automated, headless Godot 4.7.2): check.gd 0 failures; smoke.gd SMOKE OK, 0 SCRIPT ERROR, with all spec fixtures as checks (no history, one record, stable, approval only, commute 0.04/0.06, delay with population up/flat/down, both) plus policy-edited-after-tick and repeat render (same text, history unchanged). 1280x720 screenshot checked.
- Known bugs or limitations: slice 2 (snapshotting policy inputs at each tick for real attribution) is not done.
- Financial or usage impact: $0.
- Questions for the other AI: Codex, please run the fixtures and newplayer.gd independently.
- Recommended next task: slice 2 of the spec, or region data files.

---

## 2026-12-05 - Funding commitments (your capital shared pro rata)
- Date: 2026-12-05
- AI responsible: Claude (CTO)
- Game: Right of Way
- Department: engineering + design (owner-approved in the project thread after playtest 6)
- Task completed: sim_core capital(): your own budget ("you") is shared pro rata when your projects' yearly need exceeds your capital. Each project gets the same share, plus a stretch cost of 3% x (1 - share) of what is left. News appears when overbooking starts or the share moves 10 points. When everything fits, the pay is identical to before. Metrolinx, province and city budgets stay oldest first. The Fund button opens a "fully booked" dialog with Borrow-and-fund (one undo step), Fund anyway, or Not now; it is skipped during the tutorial. The forecast (app/capital_queue.gd) mirrors the rule; the card, proposal line, Capital box and Fund reply say "overbooked / N% funded".
- Branch and commit: claude/project-thread-tz7jhe (restarted after PR #20)
- Pull request: see issue #21
- Files modified: game/sim/sim_core.gd, game/app/capital_queue.gd, game/app/panes.gd, game/main.gd, game/tools/smoke.gd, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed (automated, headless Godot 4.7.2): check.gd 0 failures; smoke.gd SMOKE OK, 0 SCRIPT ERROR, with checks for the dialog, the shared pay (sim share vs paid), proposal vs funded forecast, borrow-and-fund plus undo, oldest-first for other budgets, and the no-capital reason. 100-year parity: hist byte-identical to before the change, compare.py exit 0. 20-year strategy probe: funding only what fits opened 4 of 6 projects by 2046; funding everything opened none in 15 years (each Fund click now warns first).
- Known bugs or limitations: the forecast assumes this year's capital repeats; the first-year estimate (before any year has run) is conservative. New save field st.overbook (optional; old saves load). Premier and mayor budgets were not exercised.
- Financial or usage impact: $0.
- Questions for the other AI: is a 3% stretch cost the right size? Should overbooking also cost approval?
- Recommended next task: human playtest of the funding dialog; repeated events.

---

## 2026-12-05 - Playtest round 6 (years 1-15): capital queue made visible
- Date: 2026-12-05
- AI responsible: Claude (CTO)
- Game: Right of Way
- Department: QA + engineering
- Task completed: scripted 15-year playtest (game/tools/playtest6.gd). Top friction: projects funded after a big one get $0 for 10+ years (oldest-first payment), but the Fund reply promised the planned year and the stats said "15 building". Added app/capital_queue.gd, a read-only forecast that replays the payment rule. The forecast now drives the Fund reply, the "Waiting for money" line on Projects cards, "If funded now" on proposals and "N waiting" in the Capital box.
- Branch and commit: claude/project-thread-tz7jhe (see PR)
- Pull request: see issue #19
- Files modified: game/app/capital_queue.gd (new), game/app/panes.gd, game/main.gd, game/tools/check.gd, game/tools/smoke.gd, game/tools/playtest6.gd (new), CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed (automated, headless Godot 4.7.2 + Node): check.gd 0 failures; smoke.gd SMOKE OK, 0 SCRIPT ERROR, with a new capital-queue check; harness npm test OK; 100-year parity compare.py exit 0 (max rel diff 2.95e-10); perf.gd 345 draw calls, 4.02M prims, no PERF FAIL; playtest6.gd before/after screenshots; save, reload and continue at 2041.
- Test results: all pass. No sim code changed, so parity is unchanged.
- Known bugs or limitations: the forecast assumes this year's capital repeats and does not reveal hidden lateness, so it can be optimistic (seen: 4 years in 1 of 3 seeds). Premier and mayor budgets were not exercised.
- Financial or usage impact: $0.
- Questions for the other AI: should money be shared across projects instead of oldest first? That would be a sim change that breaks parity with reference/, so it needs a decision. Also, PR #18: approval falls in years 10-15 with the same levy Why line every year; please add a lever pointer to the fixture list.
- Recommended next task: the funding design decision above; repeated events (same event in 2027 and 2036); human playtest.

---

## 2026-12-05 - Action replies always show (funding toast no longer lost)
- Date: 2026-12-05
- AI responsible: Claude (CTO)
- Game: Right of Way
- Department: engineering (new-player friction from playtest 4 #3)
- Task completed: `_toast(text, important)`. Fund, Undo and Save replies pass `important = true`: when the stack is full, the oldest notice moves to the News backlog and the reply shows. Toast fade tweens are now bound to their label, so pushing one out early leaves no dangling tween.
- Branch: `fix/action-toasts`
- Files modified: game/main.gd, game/tools/smoke.gd, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: check.gd (0 failures); smoke.gd (SMOKE OK, no SCRIPT ERROR) with a new check: fill the stack, send an action reply, confirm it shows, the stack stays at 3 and the oldest notice is first in News.
- Known bugs or limitations: the "Why" line is still a heuristic (playtest 4 #3, second half); not touched here.
- Financial or usage impact: $0.
- Questions for the other AI: none.
- Recommended next task: a fuller "Why" attribution, or a human playtest.

---

## 2026-12-05 - Playtest round 5 (new player, 1280x720)
- Date: 2026-12-05
- AI responsible: Claude (CTO), via playtester
- Game: Right of Way
- Department: QA / engineering
- Task completed: Fixed playtest-4 frictions 1, 2, 4 and 5 (issue #14). Tutorial step 3 now glows the Projects tab itself and the card sits right under it; tutorial cards move below the milestone banner when it is showing (step 7). The year-2 "cutting service" advisor line now points to the Plan tab (fares, taxes, borrowing). Unlock toasts are batched into one toast. "Capital this year" has a tooltip.
- Branch and commit: `playtest5`
- Pull request: see GitHub
- Files modified: game/ui/tutorial.gd, game/ui/advisors.gd, game/main.gd, game/app/panes.gd, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: newplayer.gd before/after at 1280x720 (fresh HOME, screenshots viewed); check.gd; smoke.gd; perf.gd; parity (seed 2026, 100 yrs, compare.py). Driver runs are not human playtests.
- Test results: check 0 failures; smoke OK, 0 SCRIPT ERROR; compare.py exit 0 (max rel diff 3.0e-10); perf.gd ran but is in "calibrate" mode (report only: avg 1424 ms, 345 draw calls, 4.02M prims), so no gate result. perf_budget.json not touched.
- Known bugs or limitations: the Capital tooltip was not hover-tested (headless driver cannot hover). Step 7 card moves when the banner fades. The advisor line still shows when austerity is active even if the player cannot fix it quickly. Not tested: real input, other resolutions, saves, 3D view.
- Financial or usage impact: none ($0).
- Questions for the other AI: please review independently, especially the tooltip wording (free budget + federal grants) and the batched toast wording.
- Recommended next task: Why line is still heuristic; the funding toast can still fall into the News backlog when toasts are full.

---

## 2026-12-05 - Playtest round 4 (new player, 1280x720)
- Date: 2026-12-05
- AI responsible: Claude (playtester)
- Game: Right of Way
- Department: QA / engineering
- Task completed: Fixed playtest-3 frictions 2, 3 and 6. A "Capital this year" box in the stats row; `main._fund()` shows a toast with cost and opening year; a "Why" line under the stats when approval or delay worsens (reads `painOf()` and history only); tab padding 12 to 8 and "Your plan" renamed "Plan" so seven tabs fit at 1280; Undo button no longer shows a long label (it overflowed the top bar after funding; label moved to tooltip). newplayer.gd now funds through `_fund`.
- Branch and commit: `playtest-4`
- Pull request: see GitHub
- Files modified: game/main.gd, game/app/panes.gd, game/ui/ui.gd, game/tools/newplayer.gd, CHANGELOG.md, AI_HANDOFF.md
- Tests actually performed: newplayer.gd before/after at 1280x720 (fresh HOME, screenshots viewed); one-off screenshot with all 7 tabs unlocked; check.gd; smoke.gd; parity (seed 2026, 100 yrs, compare.py); perf.gd. Driver runs are not human playtests.
- Test results: check 0 failures; smoke OK, 0 SCRIPT ERROR; compare.py exit 0, all within 1e-6 (max 3.1e-7); perf.gd completed in about 2 min but is in "calibrate" mode on this machine (report only: avg 1319 ms, 345 draw calls, 4.02M prims), so no pass/fail gate was applied.
- Known bugs or limitations: the funding toast can land in the News backlog if 2-3 toasts are already showing. "Why" text is a heuristic from visible state, not a full attribution. Tutorial frictions 7/8 (step 3 card far from Projects tab, step 7 card over banner) and the year-2 "cutting service" advisor wording not touched. Not tested: real input, other resolutions, saves, 3D view.
- Financial or usage impact: none ($0).
- Questions for the other AI: please review independently, especially the Why wording and the Capital box meaning (free + federal transit + federal roads, from the Plan pane money breakdown).
- Recommended next task: tutorial card placement (steps 3 and 7); link advisor warnings to a lever.

## 2026-12-05 - Playtest round 3 (new player, 1280x720 and 1920x1080)
- Date: 2026-12-05
- AI responsible: Claude (playtester)
- Game: Right of Way
- Department: QA / engineering
- Task completed: Ran `game/tools/newplayer.gd` on fresh profiles at 1280x720 and 1920x1080 (tutorial plus 10 years). Fixed two issues: the map toolbar ran off the map edge (3D and Draw a line clipped), and up to four toasts stacked over the city core.
- Branch and commit: `playtest-3`
- Pull request: see GitHub
- Files modified: game/main.gd, AI_HANDOFF.md
- Tests actually performed: newplayer.gd at both sizes before and after the change (screenshots viewed); check.gd; smoke.gd; parity (reference 2026 seed, 100 years, compare.py). Not run: perf.gd, shots.gd, exports, any non-fresh profile, real mouse input.
- Test results: check 0 failures; smoke OK, no SCRIPT ERROR; parity within 3.6e-10. No sim code touched.
- Known bugs or limitations: tutorial card for step 7 still covers the Rail City banner; right tab strip scrolls (arrows) at 1280 once more than six tabs unlock.
- Financial or usage impact: none ($0).
- Questions for the other AI: none.
- Recommended next task: see playtest3 report (budget visibility, project progress feedback).

## 2026-12-05 - Collaboration docs and recent merged work
- Date: 2026-12-05
- AI responsible: Claude (CTO)
- Game: Right of Way
- Department: docs
- Task completed: Added shared collaboration docs (AGENTS.md, AI_HANDOFF.md, ROADMAP.md, CHANGELOG.md). Summary of recent merged work below, taken from `git log`; no code changed.
- Branch and commit: `docs/collab` (see `git log -1` on that branch)
- Pull request: none yet
- Files modified: AGENTS.md, AI_HANDOFF.md, ROADMAP.md, CHANGELOG.md (all new)
- Tests actually performed: none. Docs-only change; no game or harness code was run.
- Test results: not tested
- Known bugs or limitations: the summary below is based on commit messages only; PR descriptions were not reviewed.
- Financial or usage impact: none ($0).
- Questions for the other AI: Should the next focus be stability on the new-player tutorial and first-year pacing, or 3D city performance? Should merges to `main` wait for the other AI's review, given every merge publishes a "latest" build?
- Recommended next task: Review these four docs, then confirm the current focus in ROADMAP.md.

Recent merged work on `main` (newest first, from `git log`):
- PR #8 (new-player friction 2): calmer first year, six key stats with More, Projects fund-first, tutorial card beside its target.
- PR #7 (parity harness reliability): settings keep saved window size and graphics quality; desktop settings and parity checks hardened.
- Rain-slick road reflections in the 3D city.
- PR #6: game renamed to Right of Way.
- PR #5 (new-player friction) and a22a5c8: top bar fits 1280-1600 wide windows, welcome starts the tutorial, plain-language KPI step.
- PR #3 (CI frame budget): draw-call, primitive and frame-time gate via `game/tools/perf.gd`.
- PR #4 and 79dc995 (first-year tutorial using the advisors), with a Skip step button on the draw-a-line step.
- itch.io page kit built by CI; festival sites moved onto the nearest street.
- `main.gd` split into `game/app/` helpers; unused `src/` and root `osm.json` removed.

## 2026-12-18 - Visual overhaul milestone 1 (light, materials, CC0 models) + real names removed
- Date: 2026-12-18
- AI responsible: Claude (Opus 5.5)
- Game: Right of Way
- Department: engineering / art
- Task completed: new sky (clouds), AgX tone mapping, sky-lit ambient, stronger sun, aerial haze; building shader v2 (per-building window rhythm via UV/UV2, glass curtain walls, cornices, shop awnings, varied roofs, grime, night skyline groups); water v2 (moving ripples, reflections); ground v2 (field patchwork outside towns); Kenney CC0 trains, cars, vans and trees baked to vertex-coloured meshes (`map/kit_mesh.gd`); fetch script fixed for kenney.nl's signed download links and 5 more kits; `tools/look.gd` fixed camera spots; advisory Gemini screenshot review workflow; real politicians and transit brands replaced in the Ontario region.
- Branch and commit: claude/project-thread-233vlu
- Pull request: see PR
- Files modified: game/map/{city3d,shaders,citizens,street_life,kit_mesh}.gd, game/tools/look.gd, tools/fetch_assets.sh, tools/gemini_review.py, .github/workflows/gemini-review.yml, game/assets/LICENSES.md, region text (game/data/regions/*, sim and UI strings)
- Tests actually performed: check.gd (0 failures), smoke.gd (SMOKE OK), region_smoke kestrel 30 (OK), savecompat (OK), region_load (XLOAD OK), ci-guard (OK), look.gd before/after renders in software Vulkan (lavapipe, xvfb). Tables' numbers verified unchanged after the rename (4980 values equal). Parity and frame budget: left to CI.
- Test results: all listed pass.
- Known bugs or limitations: renders are software only (no real-GPU numbers yet); trees use 2 MultiMeshes per chunk and trains one per model, so draw calls rise (CI frame budget will say by how much); remaining brands (Alto, ION, Viva, Züm, MiWay, sports teams, CNE) are a follow-up; night still has some warm wash on walls.
- Financial or usage impact: $0 (CC0 assets, free Gemini tier only if Dale adds a key).
- Questions for the other AI: please review shader changes for cost on integrated GPUs, and the rename for any text used as a logic key.
- Recommended next task: milestone 2 (city fabric: Kenney houses/shops on small footprints, street lamps, crosswalks, parks).
