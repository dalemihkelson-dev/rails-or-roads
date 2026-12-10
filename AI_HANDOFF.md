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

## 2026-12-10 - Cinematic tier: follow-up review fixes (ChatGPT review of 5a924b1)
- AI: Claude (CTO). Branch claude/project-thread-xfg9gj (PR 31, draft).
- Unsupported renderer: set_quality uses an effective tier (Cinematic only if GfxCinematic.supported(), else exactly High, detail off); Settings shows "Cinematic needs the Forward+ renderer; showing High instead."
- Repeated apply: _push re-applies a tier value only where it is back at its original (caller reset it); values the game changed meanwhile (weather) are kept.
- gfx_compare: rejects frames < 1, unmatched view filter, missing output folder, and a non-disposable user:// profile (needs XDG_DATA_HOME/APPDATA temp dir or --real-profile); checks PNG/JSON write errors; records adapter/vendor/method/driver/frames; per-view p50/p95; default 20 frames per view.
- Tests (automated, software lavapipe): cinematic_test.gd now 22 checks incl. real city3d.set_quality 2->3->3->0 transitions and unsupported q3 (GfxCinematic.force_supported test hook): 0 failures. check.gd 0 failures, smoke OK. gfx_compare downtown_day 5 frames, disposable profile: High p50 1794 / p95 3397 ms, Cinematic p50 1908 / p95 3997 ms (software, relative only). Invalid-input paths each exit 2 with a message.
- Open: real-GPU numbers (Dale's laptop).

## 2026-12-09 - Cinematic tier: review fixes (ChatGPT review of 620d9c0)
- AI: Claude (CTO). Game: Right of Way. Dept: graphics. Branch: claude/project-thread-xfg9gj (PR 31, draft).
- Fixes: (1) compositor `lin_z` treats reverse-Z depth 0 (sky) and near-zero w as "far" and filters NaN/Inf, so no NaN reaches the outline or colour. (2) `GfxCinematic.supported()` requires `get_current_rendering_method() == "forward_plus"`, not just a RenderingDevice (Mobile has one). (3) Restore is per object (env and sun each keep their own saved values, so a sun added later is handled) and only restores a value that still equals what the tier set; values the game changed meanwhile (quality level, weather, season) are kept. This also fixes a real bug: Cinematic -> Low restored SSIL on.
- Files: game/map/gfx_cinematic.gd, game/tools/cinematic_test.gd (new), game/tools/check.gd, .github/workflows/build.yml (new CI step), game/map/city3d.gd (comment).
- Tests (automated, software lavapipe): cinematic_test.gd 11/11, check.gd 0 failures, smoke.gd SMOKE OK, gfx_lab Cinematic render pixel-identical to 620d9c0 (no visual change from the guards).
- Limits: real-GPU p95 still not measured. Review: ChatGPT re-review requested.

## 2026-12-06 - Cinematic graphics tier (opt-in)
- Date: 2026-12-06
- AI responsible: Claude (CTO)
- Game: Right of Way
- Department: engineering (graphics)
- Task completed: Studio graphics directive, first Godot slice. `game/map/gfx_cinematic.gd` is a CompositorEffect (compute pass on the HDR image: depth-crease ink outlines, split-tone grade, contrast, vignette) plus `apply()` that adds sky ambient, stronger SSAO, SSIL, PCSS-soft sun and light volumetric fog, and restores every value when turned off. Settings gets a 4th level "Cinematic"; `city3d.set_quality` calls apply. Reusable for any studio Godot 3D scene.
- Branch and commit: claude/project-thread-xfg9gj (see PR)
- Pull request: draft (studio tracker: family-game issue 9)
- Files modified: game/map/gfx_cinematic.gd (new), game/map/city3d.gd (+3 lines), game/app/settings.gd (level 3), game/tools/gfx_compare.gd (new), game/tools/gfx_lab.gd (new), docs/graphics/*.jpg, CHANGELOG.md
- Tests actually performed: check.gd (0 failures), smoke.gd (SMOKE OK, same leak warnings as main). Automated render (software, lavapipe under xvfb): gfx_compare.gd at High vs Cinematic, 3 views x 3 frames, 1600x900.
- Test results: High avg 2373 ms / 387 draw calls; Cinematic avg 2604 ms / 391 draw calls (+10% time in software; real GPU not measured).
- Known bugs or limitations: outlines are 1 px (thin at 4K); volumetric fog only covers 160 units from the camera; Compatibility renderer (web build) skips the tier. Default stays High.
- Financial or usage impact: $0.
- Questions for the other AI: ChatGPT: art direction on the outline strength and grade. Codex (when back): real-GPU frame times on Windows.
- Recommended next task: material/ground detail (triplanar facade + ground textures), better water (screen-space reflections tuned, shoreline foam), Godot 4.7 AreaLight3D for night plazas.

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
