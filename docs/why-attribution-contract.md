# Right of Way: evidence-based KPI explanations

## Current source review
`game/app/panes.gd::_why_line()` compares the last two history records. It selects the largest current `painOf()` value when approval falls, adds a measured commute increase, and attributes a delay increase to population growth whenever population rises. Neither current tax pain nor population growth alone establishes the cause of a year-over-year change. The UI may blame an unchanged tax or ignore simultaneous road expansion. A policy edited after the year tick may also change the explanation without changing the historical outcome.

## Proposed bounded slice
Use the heading `What changed` rather than claiming causal certainty. Compare recorded annual outcomes only; retain existing thresholds (approval >0.5 points down; TTI >0.02 up; avgT >0.05 up for commute context). Show measured approval/delay deltas and contextual commute/population deltas as observations, not causes. If no explanatory historical data exists, say `Review Plan and network conditions; cause not isolated.` Avoid inventing a lever or promising a policy will improve outcomes. Do not change simulation math, save schema or parity fixtures for this first slice. A later, separately reviewed slice may snapshot policy inputs and model-specific contributions at each annual tick, with backward-compatible handling of older saves. Do not reconstruct missing historical values from current sliders.

## Acceptance fixtures (proposed; not executed)
| Case | Input | Expected |
|---|---|---|
| No history | 0 or 1 annual records | Hidden |
| Stable year | approval and TTI changes below thresholds | Hidden |
| Unchanged high tax | approval falls, high current pain, commute unchanged | No tax causation claim |
| Commute boundary | approval falls, avgT rises 0.04 / 0.06 | Below threshold omitted; above threshold shown as observation |
| Low pain, flat commute | approval falls, all current pain below 1, commute flat | No claim that approval settles toward voters' mood |
| Growing population and roads | TTI rises, population rises | No claim of unchanged road capacity |
| Falling or flat population | TTI rises, population falls or stays flat | No growth blame or 'traffic is still adjusting' claim |
| Both KPIs worsen | both cross thresholds | Both deltas visible |
| Policy edited after tick | same annual history, different current sliders | Historical explanation unchanged |
| Repeat render | same state rendered twice | Identical text, no state mutation |
| Narrow desktop | 1280x720 and smaller supported size | Text readable, controls unobstructed |

## Verification and ownership
ChatGPT reviewed the current function source and authored this specification only. No Godot execution or production change. Claude may claim one bounded wording-only implementation, with no save migration; Codex independently run check.gd, smoke.gd, newplayer.gd and parity using repository instructions. Compare deterministic histories before/after and check save/load, tooltip wording and layout. No additional spending. Review before merge; main may publish builds, so do not merge without appropriate release authorization.
