# CHANGELOG.md

User-visible changes to Right of Way, newest first. Summarised from `git log` on `main`.

## Unreleased
- **What you changed.** The game now plays your same game a second time without you (same seed, weather, elections and shocks; no levers moved, nothing funded) and shows the difference. The Plan tab has a "What you changed" panel (you, the do-nothing forecast, the difference) for transit share, rush-hour delay, commute, CO₂, household cost, approval and debt. Trends draws the forecast as an amber line on every chart, and the end-of-game screen has a "Do nothing" column.
- **Career goals and score are measured against that forecast** in new career games. Before, an untouched game met two of the three goals and scored about 720 out of 1000, as much as most plans. Now the goals are transit share 3 points above the forecast, rush-hour delay 3 points below it, and debt under $25B (or 50% approval for a premier or mayor); doing nothing scores about 500 to 550 and careful play 700 to 850. Games already in progress keep the goals they started with.
- **Funding deals** (new career games as chief or premier). Each year you have a free hand, another government or group may offer money for your capital: a promise you keep every year (hold the fare, no new charges on drivers, frequent trains), a result judged at a deadline against the forecast (ridership, congestion, clean air, bike lanes; miss it and half the money comes back as debt), or a city paying 40% of a project you start there. You can hold two at once. The Plan tab shows each deal's standing and warns before a promise breaks.
- "Replay same seed" on the end screen now keeps your role and career rules (it used to start a no-stakes chief game).
- **The 3D city looks much better (visual overhaul, part 1).** A sky with drifting clouds, filmic colour, stronger sunlight with cool shade, and distant haze. Buildings have their own window rhythms, glass towers that reflect the sky, cornices, shopfront awnings and varied roofs (gravel, white membranes, green roofs). Lakes and rivers have moving ripples and reflections. The countryside is a patchwork of fields. At night the skyline is dark with lit floors instead of an even glow.
- **Visual overhaul, part 2.** Map labels no longer pile on top of each other: when two would overlap on screen, the less important one fades out, and each area's commute figure sits under its name. Apartment, office and shop buildings stand on paved lots and sidewalks instead of lawn, and those lots glow warmly at night. Roofs carry stair and lift cores, air handlers and small timber water tanks, and rooftop boxes no longer show up as dark smudges.
- Real 3D models from Kenney's free (CC0) kits: subway, double-deck, tram and high-speed trains on their lines, cars and delivery vans in traffic, and broadleaf and pine trees. Without the downloaded art the game still uses its own simple shapes.
- The Ontario region no longer names real politicians or transit brands: the premier, prime minister and mayors appear by title, and the regional agency, regional rail, city transit, fare card and airport train have made-up names. Nothing else about the game changes.
- Loading a save from the other region now switches region properly (it used to crash), and starting a new game in another region clears the old game's "Go back in time" years.
- Projects you can fund now say whether they fit this year's money: "✓ Fits: needs $0.26B/yr, $0.31B/yr uncommitted", comparing the yearly need with what projects already building leave free (never the total cost). Ones that fit are listed first, then by smallest yearly need. When nothing fits, the Projects tab explains why and points to the Plan tab's policies, which need no capital.
- Playtest 7: the Draw a line panel is on screen again at 1280x720 (it sat off the right edge); proposals no longer say "opens no opening date"; tutorial steps 4 and 5 match the screen (no "Proposed" label to find; pick a cheaper line type than Subway; the button is Start building); resident quotes in the newspaper's ALSO THIS YEAR keep who said them.
- Tutorial: the "Fund a project" step now names a project that fits this year's money, so your first project doesn't stall the budget.
- A second region: **Kestrel Bay, State of Northmere**, a made-up bay city with five towns, its own lines, projects, parties, festivals and newspaper. Pick it under Game > New game > Region. It has a 3D view too: street grids, a downtown of towers, marinas and its own landmarks. The Greater Golden Horseshoe plays exactly as before.
- Starting a new game in another region now opens on the 2D map with the tutorial, like any new game. Kestrel Bay has its own starting points ("1990: the Bay Bridge gets built" and more).
- Kestrel Bay's scenarios and run report use its own names and targets ("Car-light Kestrel", "Kestrel Bay boom" at 5.3 million people, "Kestrel Airport passengers") instead of Toronto ones.
- The year label no longer shows "2026.0" after loading a save.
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
