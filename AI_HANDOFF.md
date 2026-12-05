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
