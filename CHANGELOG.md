# CHANGELOG.md

User-visible changes to Right of Way, newest first. Summarised from `git log` on `main`.

## Unreleased
- Physical industrial freight corridor: producers and factories exchange commodities through persistent inventories, trains load, carry and unload cargo, congestion responds to capacity, and successful deliveries improve industrial production. The Plan shows inventories, demand, capacity, congestion, revenue and profit; the 3D view shows loading, transit and unloading states.
- Freight rail reliability investment: the Plan now includes a rail reliability lever, the HUD tracks freight reliability, and advisors warn when industrial delivery is weak. Investment ramps in over three years and has no effect at 0%.
- Right of Way standalone GDScript tools now resolve simulation, UI, region, and map dependencies explicitly, fixing `check.gd` and `smoke.gd` compilation with Godot 4.7.2.
- Region data now lives in `game/data/regions/gtha/` (map, tables, names), and saves remember their region. Nothing the player sees changes.
- Groundwork for more regions: region names, map view buttons, the newspaper masthead and the glossary now come from `game/data/region.json`. Nothing the player sees changes.
- The line under the stats is now "What changed": it reports what moved since last year (approval, rush-hour delay, commute, population) instead of guessing a cause, and says when the cause is not isolated.
- Funding commitments: when your projects need more money than you have, every project gets the same share each year (slower, and a little more expensive) instead of the newest getting nothing. Funding into a fully booked budget asks first: borrow to cover it, fund anyway, or not now. The Capital box shows "70% funded" when you're overbooked.
- Playtest 6: projects you fund are paid oldest first, and now the game says so. The Fund reply, the Projects cards and the Capital box show when a project is waiting for money, its place in line and an honest opening year (including "after your game ends"). Proposals show "If funded now" before you click.
- Replies to what you just did (Funded, Undid, Game saved) always show; if the notice stack is full, the oldest notice moves to News instead of your reply.
- Playtest 5: tutorial step 3 card sits under the Projects tab and tutorial cards stay clear of the milestone banner; the year-2 "cutting service" advisor points to the Plan tab; new-tab unlock notes are one toast; "Capital this year" has a tooltip.
- Playtest 4: "Capital this year" box in the stats row; funding a project says its cost and opening year; a one-line "Why" under the stats when approval or rush-hour delay gets worse; all seven right-hand tabs fit at 1280 wide ("Your plan" is now "Plan"); the Undo button no longer widens the top bar.
- Calmer first year for new players; six key stats with More; Projects fund-first; tutorial card beside its target (PR #8).
- Settings keep saved window size and graphics quality.
- Rain-slick road reflections in the 3D city.

## 2026-12-04 to 2026-12-05
- Game renamed to Right of Way (PR #6).
- New-player friction fixes: top bar fits 1280-1600 wide windows; welcome starts the tutorial; plain-language KPI step (PR #5).
- Guided first-year tutorial using the advisors, with a Skip step button (PR #4).
- Trees show again; night windows dimmer in the distance; night screenshots are night; photo mode hides labels and speech.
- Festival sites sit on the nearest street.
- Trimmed release tooling: itch.io page kit built by CI (cover image, gameplay GIF, pitch).
