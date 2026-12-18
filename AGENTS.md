# AGENTS.md: rules for any AI working in this repo

Right of Way is a Godot 4.7.2 desktop city and transport-planning sim. The repo also keeps a browser build in `reference/` as the parity baseline for the simulation.

## Roles
- **ChatGPT = President / coordinator.** Sets priorities, writes specs, assigns tasks, reviews, talks to the owner.
- **Claude = CTO.** Implements, tests, audits, reviews.
- **The owner** decides anything about public publishing, selling, spending, or accounts.

## Working rules
1. GitHub is the shared workspace. Everything that matters lives in the repo, issues, or PRs, not in a chat.
2. Claim a task before starting: open an issue or a draft PR that says what you are doing. Do not start work someone else has claimed.
3. Work on feature branches (`feat/...`, `fix/...`, `docs/...`, `chore/...`). Never push directly to `main`. Always branch from a fresh `origin/main`: the owner and other AI sessions push to `main` often.
4. Never overwrite or rewrite the other AI's unfinished work (no force-push to their branch, no reverting their commits). Ask in the PR instead.
5. Test before you ask for review (see Tests below). Say exactly what you ran.
6. The other AI reviews when available. Merge to `main` only after tests pass and a review happened, or the owner explicitly waives review.
7. Never claim a test, review, or approval that did not happen. If unsure, write "not tested".
8. Spend $0 extra: no paid services, no paid assets, no new subscriptions. Free, original or freely licensed assets only (see `game/assets/LICENSES.md`).
9. Public publishing, selling, store listings, domains, or ads need the owner's approval.
10. No personal data in this repo: no real names, family details, birthdays, photos, or contact details.
11. Log every finished unit of work in `AI_HANDOFF.md` using the template there, and update `CHANGELOG.md` for user-visible changes.

## Tests
Godot 4.7.2 must be installed. Run from the repository root:

```sh
godot --headless --path game -s res://tools/check.gd    # loads every game script
godot --headless --path game -s res://tools/smoke.gd    # opens the desktop scene, plays years, checks panels and 3D city
godot --headless --path game -s res://tools/career.gd   # scripted careers on several seeds in both regions: forecast, goals, deals, save/load
```

Simulation parity (Node.js 20+ and Python 3):

```sh
cd harness && npm ci && npm test          # short deterministic run against reference/, plus guard tests
npm run test:reference:long               # 100-year reference run (slower)
```

## Cautions
- **Sim changes must keep parity** with the browser reference in `reference/` (checked by `harness/`). If a change is intended to alter results, say so in the PR and explain the difference; do not silently update `harness/ref-*.json`.
- **Merging to `main` publishes.** Every push to `main` builds the Windows `.exe` and the web build and publishes the "latest" prerelease. Treat each merge as a release.
- The comparison guard rejects truncated or misaligned histories on purpose. Do not weaken it to make a check pass.
- CI renders in software. Frame-budget limits are in `game/tools/perf_budget.json`; raise them only with a reason in the PR.

## Files
`AI_HANDOFF.md` (handoff log) / `ROADMAP.md` (current focus and candidates) / `CHANGELOG.md` (user-visible changes) / `README.md` (how to run the checks).
