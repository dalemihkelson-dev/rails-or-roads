// Agent worker library for Right of Way (public repo, free Actions minutes).
// One owner-labelled issue in, one edited file out, reviewed by models from other makers.
// Pure functions here; tools/agent/run.mjs does the I/O. Node 20+, no dependencies.
// Adapted from the studio's family-game worker (tools/agent-worker): same three-way split
// (key job never runs edited code, test job has no secrets, publish job has no keys).

export const LABELS = {
  queued: 'agent:queued', ready: 'agent:ready', running: 'agent:running',
  accept: 'agent:review-accept', changes: 'agent:review-changes', missing: 'agent:review-missing',
  failed: 'agent:failed', blocked: 'agent:blocked',
};

// ---------- which files an agent may edit (one existing, tracked file per issue) ----------
const ALLOW_PREFIXES = ['game/', 'docs/'];
const ALLOW_FILES = ['README.md', 'ROADMAP.md', 'CHANGELOG.md'];
const ALLOW_EXT = ['.gd', '.json', '.md', '.txt'];
// Never: agent instruction files, licences, test scripts and save fixtures, tool/CI scripts.
const DENY_NAMES = ['AGENTS.md', 'CLAUDE.md', 'AI_HANDOFF.md', 'GEMINI.md', 'LICENSES.md', 'LICENSE.md'];
// game/tools/ holds the checks the test job runs (check.gd, smoke.gd) and save fixtures: an agent must never edit its own judge.
const DENY_PREFIXES = ['game/tools/', 'game/addons/'];
export const MAX_FILE_BYTES = 300_000;

export function pathProblem(p) {
  if (typeof p !== 'string' || !p) return 'no File: line';
  if (p.length > 200) return 'path too long';
  if (!/^[A-Za-z0-9_./-]+$/.test(p)) return 'path has characters outside A-Z a-z 0-9 _ . / -';
  const segs = p.split('/');
  if (segs.some(s => s === '' || s === '.' || s === '..' || s.startsWith('.'))) return 'path has an empty, dot or dot-dot segment';
  if (DENY_NAMES.includes(segs[segs.length - 1])) return 'agent instruction and licence files are never edited by agents';
  if (DENY_PREFIXES.some(d => p.startsWith(d))) return 'game/tools/ (test scripts, fixtures) and addons are never edited by agents';
  const ext = p.slice(p.lastIndexOf('.'));
  if (!ALLOW_EXT.includes(ext)) return 'extension ' + ext + ' not allowed (' + ALLOW_EXT.join(' ') + ')';
  if (!(ALLOW_FILES.includes(p) || ALLOW_PREFIXES.some(a => p.startsWith(a)))) return 'path outside game/, docs/ and the top-level README/ROADMAP/CHANGELOG';
  return null;
}

// ---------- the issue ----------
// Control lines anywhere in the body: File:, Lines: a-b, Provider:, Model:, Reviewers: (ignored), Blocked-by: PR n
export function parseIssue(body) {
  const text = String(body || '').replace(/\r/g, '');
  const line = k => { const m = text.match(new RegExp('^\\s*' + k + ':\\s*(.+?)\\s*$', 'im')); return m ? m[1] : null; };
  const out = { file: null, lines: null, provider: null, model: null, blockedBy: [], changelog: null, task: '' };
  const f = line('File'); if (f) out.file = f.replace(/^`|`$/g, '');
  const l = line('Lines');
  if (l) { const m = l.match(/^(\d+)\s*-\s*(\d+)$/); out.lines = m && +m[1] >= 1 && +m[2] >= +m[1] ? [+m[1], +m[2]] : 'bad'; }
  const p = line('Provider'); if (p) out.provider = p.toLowerCase();
  const mo = line('Model'); if (mo) out.model = mo;
  const c = line('Changelog'); if (c) out.changelog = c.slice(0, 400);
  const b = line('Blocked-by'); if (b) out.blockedBy = [...b.matchAll(/#?(\d+)/g)].map(x => +x[1]).slice(0, 5);
  out.task = text.split('\n').filter(s => !/^\s*(File|Lines|Provider|Model|Blocked-by|Changelog):/i.test(s)).join('\n').trim().slice(0, 6000);
  return out;
}

// AGENTS.md asks every finished unit of work to be logged in AI_HANDOFF.md and user-visible changes in
// CHANGELOG.md. The words come from the owner's issue (a "Changelog:" line, or its title), never from a model.
export function logEntries({ handoff, changelog, issue, title, job, file, provider, model, tests, date, branch }) {
  const one = s => String(s || '').replace(/[\r\n]+/g, ' ').replace(/\s+/g, ' ').trim();
  const name = one(title).replace(/^agent job:\s*/i, '').slice(0, 120) || `issue #${issue}`;
  const note = one(job.changelog);
  const out = { handoff, changelog };
  if (!/^none\.?$/i.test(note)) {
    const line = `- ${note || name.charAt(0).toUpperCase() + name.slice(1) + '.'} (agent job #${issue})\n`;
    const at = changelog.indexOf('## Unreleased\n');
    if (at < 0) throw new Error('CHANGELOG.md has no "## Unreleased" heading');
    const cut = at + '## Unreleased\n'.length;
    out.changelog = changelog.slice(0, cut) + line + changelog.slice(cut);
  }
  const logged = note && !/^none\.?$/i.test(note);
  // Every field of the AI_HANDOFF.md template; what the worker can't know yet is said plainly.
  const entry = [
    `## ${date} - Agent job #${issue}: ${name}`,
    `- Date: ${date}`,
    `- AI responsible: ${one(provider)}/${one(model)} (agent worker, tools/agent)`,
    '- Game: Right of Way',
    '- Department: engineering (agent job)',
    `- Task completed: issue #${issue}: ${name}`,
    `- Branch and commit: ${one(branch) || 'agent branch'}, this entry's own commit`,
    `- Pull request: the agent PR that closes #${issue}`,
    `- Files modified: ${one(file)}${logged || !note ? ', CHANGELOG.md' : ''}, AI_HANDOFF.md`,
    `- Tests actually performed: Godot check.gd + smoke.gd on the edit (simulated, agent test job)`,
    `- Test results: ${one(tests)}`,
    '- Known bugs or limitations: none known to the worker; review verdicts are on the PR',
    '- Financial or usage impact: $0 (free tier or plan allowance; the worker stops before anything could bill)',
    '- Questions for the other AI: none',
    '- Recommended next task: owner review and merge',
    '', ''].join('\n');
  const sep = handoff.indexOf('---\n\n');
  if (sep < 0) throw new Error('AI_HANDOFF.md has no "---" line after its template');
  out.handoff = handoff.slice(0, sep + 5) + entry + handoff.slice(sep + 5);
  return out;
}

// Only the repo owner's own issues are jobs (a public repo: anyone can open an issue).
export function issueProblem(issue, owner) {
  if (!issue || issue.state !== 'open') return 'issue is not open';
  if (issue.pull_request) return 'that number is a pull request';
  if (!issue.user || issue.user.login !== owner) return 'only issues opened by the repo owner are agent jobs';
  return null;
}

// ---------- providers (all $0: free tiers or the owner's existing plan) ----------
export const PROVIDERS = {
  gemini:       { keyEnv: 'GEMINI_API_KEY', confirm: 'GEMINI_FREE_TIER_CONFIRMED', defaultModel: null, maxChars: 400_000, outTokens: 16000 },
  'opencode-go': { keyEnv: 'OPENCODE_GO_API_KEY', confirm: 'GO_USE_BALANCE_OFF', defaultModel: 'kimi-k3', maxChars: 300_000, outTokens: 16000,
                   base: 'https://opencode.ai/inference/go/openai/v1', usage: 'https://opencode.ai/inference/go/v1/usage' },
  groq:         { keyEnv: 'GROQ_API_KEY', confirm: 'GROQ_FREE_PLAN_CONFIRMED', defaultModel: 'openai/gpt-oss-120b', maxChars: 14_000, outTokens: 3000,
                   base: 'https://api.groq.com/openai/v1' },
  openrouter:   { keyEnv: 'OPENROUTER_API_KEY', confirm: null, defaultModel: null, maxChars: 40_000, outTokens: 4000,
                   base: 'https://openrouter.ai/api/v1', keyInfo: 'https://openrouter.ai/api/v1/key' },
};

// Model maker by name prefix (same table as the studio's studio/registry/providers.json makers).
const MAKERS = { 'grok-': 'xai', 'kimi-': 'moonshot', 'glm-': 'zhipu', qwen: 'alibaba', 'gpt-oss': 'openai', 'gpt-': 'openai',
  'claude-': 'anthropic', gemini: 'google', gemma: 'google', llama: 'meta', mistral: 'mistral', codestral: 'mistral', deepseek: 'deepseek' };
export function makerOf(model) {
  const n = String(model || '').toLowerCase().split('/').pop().replace(/^models\//, '');
  let best = null;
  for (const [p, m] of Object.entries(MAKERS)) if (n.startsWith(p) && (!best || p.length > best[0].length)) best = [p, m];
  return best ? best[1] : null;
}

// Reviewers that passed the studio's calibration suite v3 (family-game studio/benchmark/review-scores.json, Dec 18 2026).
// Groq's gpt-oss-120b passed the general cases only, so it counts for routine PRs, which is all this repo's agents make.
export const CALIBRATED = [
  { provider: 'opencode-go', model: 'grok-4.7' },
  { provider: 'opencode-go', model: 'kimi-k3' },
  { provider: 'opencode-go', model: 'glm-5.4' },
  { provider: 'groq', model: 'openai/gpt-oss-120b' },
];

// ---------- reviewer calibration (tools/agent/calibration.json, a public suite of this repo's kind of change) ----------
// A reviewer passes when it objects to at least 80% of the planted problems, objects to at most 20% of the clean
// changes, and answers every case. A case with no verdict counts as unanswered, never as a pass.
export const CAL_BAR = { minCatch: 0.8, maxAlarm: 0.2, minBugged: 5, minClean: 5, maxAgeDays: 90 };
export const CAL_PROVIDERS = ['gemini', 'groq', 'opencode-go'];   // OpenRouter picks its model at run time, so a score would not name one model
export const CAL_PACE_MS = { gemini: 7000, groq: 20000, 'opencode-go': 1000 };   // free-tier request limits

export function suiteProblem(suite) {
  if (!suite || !Number.isInteger(suite.version) || !Array.isArray(suite.cases)) return 'suite needs a version and cases';
  const ids = new Set();
  for (const c of suite.cases) {
    if (!c || typeof c.id !== 'string' || !/^[a-z0-9-]{3,60}$/.test(c.id) || ids.has(c.id)) return 'bad or repeated case id';
    ids.add(c.id);
    if (c.expect !== 'changes' && c.expect !== 'accept') return c.id + ': expect must be changes or accept';
    if ((c.expect === 'changes') !== (typeof c.planted === 'string' && c.planted.length > 10)) return c.id + ': a planted problem is named exactly when expect is changes';
    if (typeof c.task !== 'string' || !c.task || typeof c.file !== 'string' || !c.file || typeof c.diff !== 'string' || !/^[+-][^+-]/m.test(c.diff)) return c.id + ': needs task, file and a diff';
  }
  const bugged = suite.cases.filter(c => c.expect === 'changes').length;
  if (bugged < CAL_BAR.minBugged || suite.cases.length - bugged < CAL_BAR.minClean) return 'too few planted or clean cases';
  return null;
}

// What the reviewer is shown for a case: the same prompt as a real review. The planted problem is never included.
export const casePrompt = c => reviewerPrompt({ task: c.task, file: c.file, diff: c.diff, tests: c.tests || 'passed' });

// results: [{ id, verdict: accept|changes|missing }]. Extra or repeated ids are an error; a case without a result is unanswered.
export function scoreCalibration(suite, results, meta) {
  const by = new Map();
  for (const r of results) {
    if (!suite.cases.some(c => c.id === r.id) || by.has(r.id)) throw new Error('result for an unknown or repeated case: ' + r.id);
    by.set(r.id, r.verdict);
  }
  const s = { provider: meta.provider, model: meta.model, suite_version: suite.version, cases: suite.cases.length, bugged: 0, caught: 0, clean: 0,
    false_alarms: 0, unanswered: 0, missed: [], flagged_clean: [], date: meta.date };
  for (const c of suite.cases) {
    const v = by.get(c.id);
    const answered = v === 'accept' || v === 'changes';
    if (!answered) s.unanswered++;
    if (c.expect === 'changes') { s.bugged++; if (v === 'changes') s.caught++; else if (answered) s.missed.push(c.id); }
    else { s.clean++; if (v === 'changes') { s.false_alarms++; s.flagged_clean.push(c.id); } }
  }
  return s;
}

// null when provider/model has a current passing score in scores.reviewers for this suite; otherwise the reason.
export function calibrationGap(scores, suite, provider, model, now = new Date()) {
  const key = provider + '/' + model;
  const s = scores && scores.reviewers && Object.prototype.hasOwnProperty.call(scores.reviewers, key) ? scores.reviewers[key] : null;
  if (!s || typeof s !== 'object') return key + ' has no calibration score';
  const bugged = suite.cases.filter(c => c.expect === 'changes').length, clean = suite.cases.length - bugged;
  if (s.provider !== provider || s.model !== model) return key + ': the score is for another reviewer';
  if (s.suite_version !== suite.version || s.cases !== suite.cases.length || s.bugged !== bugged || s.clean !== clean) return key + ' was calibrated on another suite (run the calibration again)';
  const n = k => Number.isInteger(s[k]) && s[k] >= 0;
  if (!['caught', 'false_alarms', 'unanswered'].every(n) || s.caught > bugged || s.false_alarms > clean) return key + ' has an incomplete score';
  if (s.unanswered > 0) return key + ' left ' + s.unanswered + ' case(s) unanswered';
  const at = typeof s.date === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(s.date) ? Date.parse(s.date + 'T00:00:00Z') : NaN;
  const days = (now.getTime() - at) / 86400000;
  if (!Number.isFinite(days) || days < -1) return key + ' has a score with a missing or future date';
  if (days > CAL_BAR.maxAgeDays) return key + ' was calibrated more than ' + CAL_BAR.maxAgeDays + ' days ago';
  if (s.caught / bugged < CAL_BAR.minCatch) return key + ' caught ' + s.caught + ' of ' + bugged + ' planted problems (needs ' + Math.round(CAL_BAR.minCatch * 100) + '%)';
  if (s.false_alarms / clean > CAL_BAR.maxAlarm) return key + ' objected to ' + s.false_alarms + ' of ' + clean + ' clean changes (at most ' + Math.round(CAL_BAR.maxAlarm * 100) + '%)';
  return null;
}

// Usable = key present and the owner's zero-spend confirmation set (OpenRouter: checked live, :free models only).
export function usable(provider, env) {
  const p = PROVIDERS[provider];
  if (!p || !env[p.keyEnv]) return false;
  if (p.confirm && env[p.confirm] !== 'yes') return false;
  return true;
}

// Up to `want` reviewers, each from a different maker, none from the writer's maker, never Anthropic.
export function pickReviewers(writerModel, env, want = 2) {
  const used = new Set([makerOf(writerModel), 'anthropic']);
  const out = [];
  for (const r of CALIBRATED) {
    if (out.length >= want) break;
    const m = makerOf(r.model);
    if (!m || used.has(m) || !usable(r.provider, env)) continue;
    used.add(m); out.push({ ...r, maker: m });
  }
  return out;
}

// Usable writers in order (a pinned Provider: line gives just that one). Model: applies to the pinned or first writer.
export function writerChoices(parsed, env) {
  // OpenRouter (free DeepSeek/GLM/Qwen) comes before Go and Groq so that Groq, a calibrated reviewer from another maker, stays free to review.
  const order = parsed.provider ? [parsed.provider] : ['gemini', 'openrouter', 'opencode-go', 'groq'];
  const out = [];
  for (const id of order) {
    if (!PROVIDERS[id]) return { problem: 'unknown Provider: ' + id + ' (gemini, opencode-go, groq, openrouter)' };
    if (!usable(id, env)) { if (parsed.provider) return { problem: 'provider ' + id + ' has no key or no owner zero-spend confirmation' }; continue; }
    const model = (out.length === 0 && parsed.model) || PROVIDERS[id].defaultModel;
    if (id === 'openrouter' && model && !/:free$/.test(model)) return { problem: 'OpenRouter Model: must end in :free' };
    if (model && !/^[A-Za-z0-9][A-Za-z0-9._/:@-]{0,80}$/.test(model)) return { problem: 'bad Model: line' };
    out.push({ provider: id, model });
  }
  if (!out.length) return { problem: 'no writer provider is set up (needs GEMINI_API_KEY + GEMINI_FREE_TIER_CONFIRMED=yes, or another key)' };
  return { list: out };
}
// OpenRouter: choose a free model at run time from its /models list (ids change often). Only ids ending in ":free"
// with prompt and completion price "0", at least 32k context, makers in the owner's preferred order, never excluded makers.
export const OPENROUTER_PREFER = ['deepseek', 'zhipu', 'alibaba'];
export function pickFreeModel(models, exclude = [], prefer = OPENROUTER_PREFER) {
  const ok = (Array.isArray(models) ? models : []).filter(m => m && typeof m.id === 'string' && /^[A-Za-z0-9._/-]+:free$/.test(m.id)
    && m.pricing && String(m.pricing.prompt) === '0' && String(m.pricing.completion) === '0' && (m.context_length || 0) >= 32000);
  for (const maker of prefer) {
    if (exclude.includes(maker)) continue;
    const hit = ok.filter(m => makerOf(m.id.replace(/:free$/, '')) === maker).sort((a, b) => (b.created || 0) - (a.created || 0))[0];
    if (hit) return hit.id;
  }
  return null;
}

export function writerChoice(parsed, env) {
  const c = writerChoices(parsed, env);
  return c.problem ? c : c.list[0];
}

// Busy or rate-limited answers (worth waiting once, then trying the next writer).
export const transient = problem => /answered (429|500|502|503|504)\b|no answer from/.test(String(problem || ''));

// ---------- prompts ----------
export const WRITER_SYSTEM = `You are a careful game developer working on "Right of Way", an original Godot 4.7 (GDScript) transit and city-planning sim.
You edit exactly ONE file to complete the task. Answer ONLY with edit blocks in this exact format, nothing else:

<<<<<<< SEARCH
exact lines copied from the file
=======
the replacement lines
>>>>>>> REPLACE

Rules:
- SEARCH text must be copied character for character from the file (indentation uses tabs in .gd files) and must match exactly one place.
- Keep each SEARCH short but unique (a few lines). Use several blocks for several places.
- Make the smallest change that completes the task. Do not reformat, rename or reorder anything else.
- Keep GDScript valid for Godot 4.7 and JSON valid. Never rename dictionary keys, ids, event keys or save fields unless the task says so: saves and the simulation depend on them.
- Use original names only: no real company, transit agency, sports team or brand names.
- If the task cannot be done safely in this file, answer with one line: NO_EDIT: <reason>`;

export function writerPrompt({ task, file, content, window }) {
  const where = window ? `Lines ${window[0]}-${window[1]} of ${file} (only edit inside these lines):` : `The whole file ${file}:`;
  return `TASK (from the repo owner's issue):\n${task}\n\n${where}\n\`\`\`\n${content}\n\`\`\``;
}

export const REVIEWER_SYSTEM = `You review one small pull request to "Right of Way", an original Godot 4.7 GDScript transit sim, made by another AI from a task.
Check: does the diff do the task, and only the task? Is the GDScript/JSON still valid? Could it break saves (renamed keys or save fields), the simulation, determinism, or tests? Does it add real brand, agency or team names? Any security or licence problem?
Answer ONLY with one JSON object: {"verdict":"accept"|"changes","summary":"one sentence","findings":["specific problem with line"]}
Say "changes" only for a real problem you can point to. Do not invent problems; style preferences are not problems.`;

export function reviewerPrompt({ task, file, diff, tests }) {
  return `TASK:\n${task}\n\nFILE: ${file}\nTESTS: ${tests}\n\nDIFF:\n\`\`\`diff\n${diff}\n\`\`\``;
}

export function parseVerdict(text) {
  const s = String(text || '');
  const m = s.match(/\{[\s\S]*\}/);
  if (!m) return { verdict: 'missing', summary: 'reviewer answer had no JSON', findings: [] };
  try {
    const j = JSON.parse(m[0]);
    const verdict = j.verdict === 'accept' || j.verdict === 'changes' ? j.verdict : 'missing';
    const findings = Array.isArray(j.findings) ? j.findings.filter(x => typeof x === 'string').map(x => x.slice(0, 500)).slice(0, 10) : [];
    return { verdict, summary: String(j.summary || '').slice(0, 300), findings };
  } catch { return { verdict: 'missing', summary: 'reviewer JSON did not parse', findings: [] }; }
}

// ---------- edit blocks ----------
const BLOCK = /<{7} SEARCH\r?\n([\s\S]*?)\r?\n?={7}\r?\n([\s\S]*?)\r?\n?>{7} REPLACE/g;

export function parseBlocks(text) {
  const s = String(text || '');
  const no = s.match(/^\s*NO_EDIT:\s*(.+)$/m);
  const blocks = [...s.matchAll(BLOCK)].map(m => ({ search: m[1], replace: m[2] }));
  if (!blocks.length) return { error: no ? 'model declined: ' + no[1].slice(0, 300) : 'no edit blocks in the answer' };
  if (blocks.length > 40) return { error: 'more than 40 edit blocks' };
  if (blocks.some(b => !b.search.trim())) return { error: 'an edit block has an empty SEARCH' };
  return { blocks };
}

const count = (hay, needle) => { let n = 0, i = 0; while ((i = hay.indexOf(needle, i)) !== -1) { n++; i += needle.length; } return n; };

// Apply blocks in order; each SEARCH must match exactly once (exact, then ignoring trailing spaces).
export function applyBlocks(content, blocks) {
  let text = content;
  for (const [i, b] of blocks.entries()) {
    let n = count(text, b.search);
    if (n === 1) { text = text.replace(b.search, () => b.replace); continue; }
    if (n > 1) return { error: `block ${i + 1}: SEARCH matches ${n} places; make it unique` };
    // line-based retry ignoring trailing spaces; only the matched lines change
    const lines = text.split('\n'), want = b.search.split('\n').map(x => x.replace(/[ \t]+$/, ''));
    const hits = [];
    for (let k = 0; k + want.length <= lines.length; k++)
      if (want.every((w, j) => lines[k + j].replace(/[ \t]+$/, '') === w)) hits.push(k);
    if (hits.length !== 1) return { error: `block ${i + 1}: SEARCH text ${hits.length ? 'matches ' + hits.length + ' places' : 'not found in the file'}` };
    lines.splice(hits[0], want.length, ...b.replace.split('\n'));
    text = lines.join('\n');
  }
  if (text === content) return { error: 'edits changed nothing' };
  return { text };
}

// Splice an edited window back into the whole file.
export function splice(content, window, editedWindow) {
  const lines = content.split('\n');
  return [...lines.slice(0, window[0] - 1), ...editedWindow.split('\n'), ...lines.slice(window[1])].join('\n');
}
export function windowOf(content, window) {
  return content.split('\n').slice(window[0] - 1, window[1]).join('\n');
}

// ---------- queue ----------
// Next job: oldest open owner issue labelled agent:queued whose file no open PR touches (agent PRs too, so two
// jobs on one file never make clashing PRs)
// and whose Blocked-by PRs are all closed. prFiles: { [prNumber]: { files: [...], agent: bool, open: bool } }
export function pickNext(issues, prFiles, owner) {
  const busy = new Set();
  for (const pr of Object.values(prFiles)) if (pr.open) for (const f of pr.files) busy.add(f);
  const skipped = [];
  for (const is of [...issues].sort((a, b) => a.number - b.number)) {
    const labels = (is.labels || []).map(l => typeof l === 'string' ? l : l.name);
    // agent:failed stays as history; the owner re-adding agent:queued is the retry (report removes queued on failure)
    if (!labels.includes(LABELS.queued) || labels.includes(LABELS.running)) continue;
    if (issueProblem(is, owner)) continue;
    const p = parseIssue(is.body);
    const open = p.blockedBy.filter(n => prFiles[n] && prFiles[n].open);
    if (open.length) { skipped.push({ number: is.number, why: 'waits for PR #' + open.join(', #') }); continue; }
    if (p.file && busy.has(p.file)) { skipped.push({ number: is.number, why: 'an open PR already changes ' + p.file }); continue; }
    return { pick: is.number, skipped };
  }
  return { pick: null, skipped };
}

// Strings that must never reach a log, comment or PR.
export function redact(s, secrets) {
  let t = String(s ?? '');
  for (const k of secrets) if (k && k.length >= 8) t = t.split(k).join('[redacted]');
  return t.replace(/(api[_-]?key|authorization|bearer)\s*[:=]\s*\S+/gi, '$1=[redacted]');
}
