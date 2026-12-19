# Agent worker (Right of Way)

Free AI models do small, single-file jobs from owner-written issues and open PRs. This repo is public, so
GitHub Actions minutes are free here; every model call is $0 (a free tier or the owner's existing plan).
Agents never merge: the owner reviews and merges. Adapted from the studio's family-game worker.

## Writing a job

Open an issue (only issues opened by the repo owner are jobs) like this:

```
File: game/map/festivals.gd
Lines: 10-40            (optional: only this window is sent and may change)
Provider: gemini        (optional: gemini | opencode-go | groq | openrouter; default: first one set up)
Model: kimi-k3          (optional)
Blocked-by: #47         (optional: waits until those PRs are closed)
Changelog: Festivals use made-up names.   (optional: the CHANGELOG.md line; "none" for no player-visible change; default: the title)

What to change, in plain words. Say what must NOT change (ids, keys, save fields).
```

Then add the label `agent:queued` (the queue starts it within 30 minutes) or `agent:ready` (starts now).

Rules the worker enforces (`tools/agent/lib.mjs`):
- every agent PR also adds its AGENTS.md log lines: an AI_HANDOFF.md entry and a CHANGELOG.md line, written from the issue (never by the model);
- one existing, tracked file under `game/` or `docs/`, or the top-level README/ROADMAP/CHANGELOG;
  extensions `.gd .json .md .txt`; never AGENTS/CLAUDE/AI_HANDOFF/licence files, `game/tools/` (the test scripts that judge the edit, and save fixtures), workflows or tools;
- a busy writer (HTTP 429/5xx) is tried once more after 20 s, then the next writer (Gemini, then OpenRouter's free DeepSeek/GLM/Qwen, then Go, then Groq) takes the job;
- a cut-off model answer is never applied, even if part of it parses (one retry asks for shorter blocks);
- the queue skips a job while any open PR changes the same file, so agent PRs never clash with other branches;
- the edit must apply exactly (each SEARCH matches once); edited JSON must parse; one retry with the error.

## What happens

`agent-queue.yml` (every 30 min, and after each run) picks the oldest ready job and dispatches `agent-worker.yml`:

| job | has | does |
|---|---|---|
| generate | writer key, read-only token | one model request (one retry), applies the edit; runs nothing |
| test | no secrets | Godot `check.gd` + `smoke.gd` on the edited file |
| publish | write token, no keys | only if tests pass: revalidates the one file, opens the PR, dispatches `build.yml` on it |
| review | reviewer keys, read-only token | two calibrated reviewers from model makers other than the writer's (never Anthropic) read the diff |
| report | write token, no keys | posts the verdict on the PR (`agent:review-accept/changes/missing`), updates the issue, starts the next job |

Failures go back to the issue with `agent:failed`; fix the text and add `agent:queued` again to retry.

Reviewers come from the studio's calibration (suite v3, Dec 18 2026): Grok 4.7, Kimi K3 and GLM 5.4 on the
owner's OpenCode Go plan, and Groq's gpt-oss-120b (routine PRs). "accept" needs two accepts from two makers.

## Owner controls (Settings > Secrets and variables > Actions)

| name | kind | meaning |
|---|---|---|
| `AGENT_STOP` | variable | must be exactly `off` or nothing runs |
| `GEMINI_API_KEY` | secret | Google AI Studio key (writer) |
| `GEMINI_FREE_TIER_CONFIRMED` | variable | `yes` = the key's project has no billing account |
| `OPENCODE_GO_API_KEY` | secret | owner's Go plan key (reviewers; also a writer) |
| `GO_USE_BALANCE_OFF` | variable | `yes` = Use balance is OFF; each call also checks every plan meter is ok |
| `GROQ_API_KEY` | secret | optional; Groq Free plan |
| `GROQ_FREE_PLAN_CONFIRMED` | variable | `yes` = Groq org on the Free plan, no card |
| `OPENROUTER_API_KEY` | secret | optional; only `:free` models (price 0, chosen at run time: DeepSeek, then GLM, then Qwen), key must report `is_free_tier`; free tier = 50 requests a day. A writer, and an advisory reviewer that never counts toward the verdict (not calibrated) |
| `OPENROUTER_MODEL` | variable | optional; pin one `:free` model id |
| `AGENT_QUEUE_DAILY_MAX` | variable | optional, default 24 runs a day |
| `GEMINI_MODEL` | variable | optional; default is the newest stable Gemini flash model |

Also needed once: Settings > Actions > General > "Allow GitHub Actions to create and approve pull requests"
(the publish job opens PRs with the workflow token; it never approves anything).

Keys stay in Actions secrets; the worker redacts them from every log, comment and receipt.

## Tests

```sh
node --test tools/agent/test/*.test.mjs
node tools/ci-guard.mjs
```

## Reviewer calibration (this repo's own suite)

`tools/agent/calibration.json` holds 19 small changes of the kind the worker makes (10 with a planted problem, 9
clean), simplified from this repo's code. It is public on purpose, so it may be sent to any provider, including ones
that may train on what they are sent. The studio's main calibration suite lives in a private repo and is never sent
to such providers.

The owner scores a reviewer with Actions > agent-calibrate > Run workflow (provider, optional model). The job runs
from main only, with a read-only token and only that provider's key, asks one request per case with the same prompt
as a real review, and prints the score. Nothing is posted.

A reviewer passes when it objects to at least 8 of the 10 planted problems, objects to at most 1 of the 9 clean
changes, and answers every case (`calibrationGap` in `lib.mjs`). A score is good for 90 days and for this suite
version only.

A passing run does not make a reviewer count. That needs a reviewed pull request that adds its score line and adds
it to the reviewer list. Until then the reviewer list above is unchanged. Limits: 19 cases is a small sample; the
suite is public, so a model may one day have seen it (replace cases and raise `version` when that is suspected); it
measures small one-file changes only, not workflow or security review.
