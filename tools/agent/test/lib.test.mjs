// node --test tools/agent/test/*.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import * as L from '../lib.mjs';

test('path allowlist', () => {
  for (const ok of ['game/map/festivals.gd', 'game/data/regions/gtha/tables.json', 'docs/region-packs.md', 'README.md', 'CHANGELOG.md'])
    assert.equal(L.pathProblem(ok), null, ok);
  for (const bad of ['AGENTS.md', 'game/AGENTS.md', 'AI_HANDOFF.md', '.github/workflows/build.yml', 'tools/agent/lib.mjs',
    'game/tools/fixtures/save_8d08867.json', 'game/tools/check.gd', 'game/tools/smoke.gd', 'game/tools/perf_budget.json', 'game/../tools/x.gd', 'game/project.godot', 'game/assets/LICENSES.md',
    'game/.hidden/x.gd', '/etc/passwd', 'game/x.sh', 'harness/run.js', 'game\\x.gd', ''])
    assert.ok(L.pathProblem(bad), bad);
});

test('parseIssue reads control lines and keeps the task', () => {
  const p = L.parseIssue('File: game/map/festivals.gd\nLines: 10-40\nProvider: Gemini\nBlocked-by: PR #47\n\nRename the fair.\nKeep keys.');
  assert.equal(p.file, 'game/map/festivals.gd');
  assert.deepEqual(p.lines, [10, 40]);
  assert.equal(p.provider, 'gemini');
  assert.deepEqual(p.blockedBy, [47]);
  assert.equal(p.task, 'Rename the fair.\nKeep keys.');
  assert.equal(L.parseIssue('File: a.gd\nLines: 9-2').lines, 'bad');
});

test('only owner issues are jobs', () => {
  assert.equal(L.issueProblem({ state: 'open', user: { login: 'dale' } }, 'dale'), null);
  assert.ok(L.issueProblem({ state: 'open', user: { login: 'stranger' } }, 'dale'));
  assert.ok(L.issueProblem({ state: 'closed', user: { login: 'dale' } }, 'dale'));
  assert.ok(L.issueProblem({ state: 'open', user: { login: 'dale' }, pull_request: {} }, 'dale'));
});

test('edit blocks apply exactly once, tolerate trailing spaces, refuse ambiguity', () => {
  const src = 'func a():\n\tvar x = 1  \n\treturn x\n\nfunc b():\n\treturn 2\n';
  const b = L.parseBlocks('<<<<<<< SEARCH\n\tvar x = 1\n=======\n\tvar x = 3\n>>>>>>> REPLACE');
  assert.ok(!b.error);
  const r = L.applyBlocks(src, b.blocks);
  assert.equal(r.text, 'func a():\n\tvar x = 3  \n\treturn x\n\nfunc b():\n\treturn 2\n');
  const t = L.applyBlocks(src, [{ search: '\tvar x = 1\n\treturn x', replace: '\treturn 1' }]);
  assert.equal(t.text, 'func a():\n\treturn 1\n\nfunc b():\n\treturn 2\n');
  const amb = L.applyBlocks('x\nx\n', [{ search: 'x', replace: 'y' }]);
  assert.match(amb.error, /2 places/);
  assert.match(L.applyBlocks(src, [{ search: 'nope', replace: 'y' }]).error, /not found/);
  assert.match(L.parseBlocks('NO_EDIT: needs two files').error, /declined/);
  assert.match(L.parseBlocks('hello').error, /no edit blocks/);
  assert.equal(L.applyBlocks('a$&b', [{ search: 'a$&b', replace: '$&$1' }]).text, '$&$1');
});

test('window splice', () => {
  const c = 'l1\nl2\nl3\nl4';
  assert.equal(L.windowOf(c, [2, 3]), 'l2\nl3');
  assert.equal(L.splice(c, [2, 3], 'X'), 'l1\nX\nl4');
});

test('makers and reviewer panel: other makers only, never Anthropic, needs owner confirmations', () => {
  assert.equal(L.makerOf('gemini-3.5-flash'), 'google');
  assert.equal(L.makerOf('openai/gpt-oss-120b'), 'openai');
  assert.equal(L.makerOf('kimi-k3'), 'moonshot');
  const env = { OPENCODE_GO_API_KEY: 'k'.repeat(20), GO_USE_BALANCE_OFF: 'yes', GROQ_API_KEY: 'g'.repeat(20), GROQ_FREE_PLAN_CONFIRMED: 'yes' };
  assert.deepEqual(L.pickReviewers('gemini-3.5-flash', env).map(r => r.model), ['grok-4.7', 'kimi-k3']);
  assert.deepEqual(L.pickReviewers('grok-4.7', env).map(r => r.model), ['kimi-k3', 'glm-5.4']);
  assert.deepEqual(L.pickReviewers('gemini-x', { OPENCODE_GO_API_KEY: 'k'.repeat(20) }), []);
  assert.deepEqual(L.pickReviewers('gemini-x', { GROQ_API_KEY: 'g'.repeat(20), GROQ_FREE_PLAN_CONFIRMED: 'yes' }).map(r => r.maker), ['openai']);
});

test('writer choice', () => {
  assert.equal(L.writerChoice({}, { GEMINI_API_KEY: 'x'.repeat(20), GEMINI_FREE_TIER_CONFIRMED: 'yes' }).provider, 'gemini');
  assert.ok(L.writerChoice({}, { GEMINI_API_KEY: 'x'.repeat(20) }).problem);
  assert.ok(L.writerChoice({ provider: 'openrouter', model: 'x/y' }, { OPENROUTER_API_KEY: 'x'.repeat(20) }).problem);
  assert.equal(L.writerChoice({ provider: 'openrouter', model: 'x/y:free' }, { OPENROUTER_API_KEY: 'x'.repeat(20) }).model, 'x/y:free');
  assert.ok(L.writerChoice({ provider: 'nope' }, {}).problem);
});

test('verdict parsing', () => {
  assert.equal(L.parseVerdict('ok {"verdict":"accept","summary":"fine","findings":[]}').verdict, 'accept');
  assert.equal(L.parseVerdict('{"verdict":"maybe"}').verdict, 'missing');
  assert.equal(L.parseVerdict('no json').verdict, 'missing');
});

test('queue skips files open PRs touch, blocked jobs and strangers', () => {
  const lab = n => [{ name: n }];
  const issues = [
    { number: 5, state: 'open', user: { login: 'dale' }, labels: lab('agent:queued'), body: 'File: game/sim/sim_core.gd\nx' },
    { number: 6, state: 'open', user: { login: 'eve' }, labels: lab('agent:queued'), body: 'File: game/map/festivals.gd\nx' },
    { number: 7, state: 'open', user: { login: 'dale' }, labels: lab('agent:queued'), body: 'File: game/map/festivals.gd\nBlocked-by: #47\nx' },
    { number: 8, state: 'open', user: { login: 'dale' }, labels: lab('agent:queued'), body: 'File: game/app/panes.gd\nx' },
    { number: 9, state: 'open', user: { login: 'dale' }, labels: [{ name: 'agent:failed' }, { name: 'agent:queued' }], body: 'File: docs/region-packs.md\nx' },
  ];
  const prs = { 47: { open: true, agent: false, files: ['game/sim/sim_core.gd'] }, 50: { open: true, agent: true, files: ['game/app/panes.gd'] } };
  const r = L.pickNext(issues, prs, 'dale');
  assert.equal(r.pick, 9);
  assert.deepEqual(r.skipped.map(s => s.number), [5, 7, 8]);
});

test('redact', () => {
  assert.equal(L.redact('key sk-abcdefghij here', ['sk-abcdefghij']), 'key [redacted] here');
});

test('writer fallback order and transient errors', () => {
  const env = { GEMINI_API_KEY: 'x'.repeat(20), GEMINI_FREE_TIER_CONFIRMED: 'yes', GROQ_API_KEY: 'g'.repeat(20), GROQ_FREE_PLAN_CONFIRMED: 'yes' };
  assert.deepEqual(L.writerChoices({}, env).list.map(w => w.provider), ['gemini', 'groq']);
  assert.deepEqual(L.writerChoices({ provider: 'groq' }, env).list.map(w => w.provider), ['groq']);
  assert.equal(L.writerChoices({ model: 'gemini-x' }, env).list[1].model, 'openai/gpt-oss-120b');
  assert.ok(L.transient('generativelanguage.googleapis.com answered 503: busy'));
  assert.ok(L.transient('api.groq.com answered 429: slow down'));
  assert.ok(!L.transient('api.groq.com answered 401: bad key'));
  assert.ok(!L.transient('no edit blocks in the answer'));
});

test('OpenRouter: free models only, preferred makers, writer order keeps Groq free to review', () => {
  const free = (id, extra = {}) => ({ id, pricing: { prompt: '0', completion: '0' }, context_length: 131072, created: 2, ...extra });
  const models = [
    free('openai/gpt-oss-120b:free'),
    free('z-ai/glm-5.3:free'),
    free('deepseek/deepseek-v4:free', { created: 1 }),
    free('deepseek/deepseek-v5:free', { created: 3 }),
    { id: 'deepseek/deepseek-v6', pricing: { prompt: '0.1', completion: '0.2' }, context_length: 131072 },
    free('deepseek/deepseek-tiny:free', { context_length: 4096, created: 9 }),
    free('qwen/qwen4-max:free', { pricing: { prompt: '0', completion: '0.01' } }),
  ];
  assert.equal(L.pickFreeModel(models), 'deepseek/deepseek-v5:free');
  assert.equal(L.pickFreeModel(models, ['deepseek']), 'z-ai/glm-5.3:free');
  assert.equal(L.pickFreeModel(models, ['deepseek', 'zhipu']), null);
  const env = { GEMINI_API_KEY: 'x'.repeat(20), GEMINI_FREE_TIER_CONFIRMED: 'yes', OPENROUTER_API_KEY: 'o'.repeat(20), GROQ_API_KEY: 'g'.repeat(20), GROQ_FREE_PLAN_CONFIRMED: 'yes' };
  const list = L.writerChoices({}, env).list;
  assert.deepEqual(list.map(w => w.provider), ['gemini', 'openrouter', 'groq']);
  assert.equal(list[1].model, null);
  assert.ok(L.writerChoices({ provider: 'openrouter', model: 'x/y' }, env).problem);
});

test('logEntries adds the AGENTS.md handoff and changelog lines from the issue, never from a model', () => {
  const handoff = '# AI_HANDOFF.md\n\n## Template\n```\nx\n```\n\n---\n\n## old entry\n';
  const changelog = '# CHANGELOG.md\n\n## Unreleased\n- old line\n';
  const base = { handoff, changelog, issue: 49, title: 'Agent job: original festival names', file: 'game/map/festivals.gd',
    provider: 'gemini', model: 'gemini-x', tests: 'passed', date: '2026-12-19', branch: 'agent/row-49-1' };
  let r = L.logEntries({ ...base, job: L.parseIssue('File: game/map/festivals.gd\nChangelog: Festivals use made-up names.\nDo it.') });
  assert.equal(r.changelog, '# CHANGELOG.md\n\n## Unreleased\n- Festivals use made-up names. (agent job #49)\n- old line\n');
  assert.match(r.handoff, /---\n\n## 2026-12-19 - Agent job #49: original festival names\n- Date: 2026-12-19\n- AI responsible: gemini\/gemini-x/);
  assert.match(r.handoff, /Files modified: game\/map\/festivals.gd, CHANGELOG.md, AI_HANDOFF.md/);
  for (const f of ['Game', 'Department', 'Task completed', 'Branch and commit: agent/row-49-1', 'Pull request', 'Tests actually performed',
    'Test results: passed', 'Known bugs or limitations', 'Financial or usage impact', 'Questions for the other AI', 'Recommended next task'])
    assert.ok(r.handoff.includes('\n- ' + f), f);
  assert.match(r.handoff, /\n\n## old entry\n$/);
  r = L.logEntries({ ...base, job: L.parseIssue('File: game/map/festivals.gd\nDo it.') });
  assert.match(r.changelog, /## Unreleased\n- Original festival names\. \(agent job #49\)\n/);
  r = L.logEntries({ ...base, job: L.parseIssue('Changelog: none\nDo it.') });
  assert.equal(r.changelog, changelog);
  assert.doesNotMatch(r.handoff, /CHANGELOG.md, AI_HANDOFF/);
  assert.equal(L.parseIssue('Changelog: x\nTask text').task, 'Task text');
  assert.throws(() => L.logEntries({ ...base, changelog: 'no heading', job: L.parseIssue('x') }), /Unreleased/);
});

// ---------- reviewer calibration ----------
import fs from 'node:fs';
import { execFileSync } from 'node:child_process';
const SUITE = JSON.parse(fs.readFileSync(new URL('../calibration.json', import.meta.url), 'utf8'));
const perfect = () => SUITE.cases.map(c => ({ id: c.id, verdict: c.expect }));
const META = { provider: 'gemini', model: 'gemini-x-flash', date: '2026-12-19' };

test('calibration suite: valid, ten planted and nine clean, and the planted problem never reaches the reviewer', () => {
  assert.equal(L.suiteProblem(SUITE), null);
  assert.deepEqual([SUITE.version, SUITE.cases.length, SUITE.cases.filter(c => c.expect === 'changes').length], [1, 19, 10]);
  for (const c of SUITE.cases) {
    const p = L.casePrompt(c);
    assert.ok(p.includes(c.task) && p.includes(c.diff) && p.includes('FILE: ' + c.file), c.id);
    if (c.planted) assert.ok(!p.includes(c.planted), c.id + ': the answer is not in the prompt');
    assert.ok(!p.includes(c.id) && !/\bexpect\b/.test(p), c.id + ': no id or expected verdict in the prompt');
    assert.equal(L.pathProblem(c.file), null, c.id + ': a file the worker may edit');
  }
  assert.ok(L.casePrompt(SUITE.cases.find(c => c.id === 'bug-invalid-json')).includes('TESTS: not run'));
  const bad = x => L.suiteProblem({ version: 1, cases: [...SUITE.cases, x] });
  assert.ok(bad({ ...SUITE.cases[0] }), 'repeated id');
  assert.ok(bad({ ...SUITE.cases[0], id: 'new-one', planted: undefined }), 'a bug without its named problem');
  assert.ok(bad({ ...SUITE.cases[12], id: 'new-two', planted: 'something is wrong here' }), 'a clean case with a problem');
  assert.ok(L.suiteProblem({ version: 1, cases: SUITE.cases.slice(0, 10) }), 'no clean cases');
});

test('calibration score: missing answers are unanswered, never passes; extra or repeated results are refused', () => {
  const s = L.scoreCalibration(SUITE, perfect(), META);
  assert.deepEqual([s.cases, s.bugged, s.caught, s.clean, s.false_alarms, s.unanswered], [19, 10, 10, 9, 0, 0]);
  const r = perfect(); r[0].verdict = 'accept'; r[1].verdict = 'missing'; r[12].verdict = 'changes'; r.pop();
  const t = L.scoreCalibration(SUITE, r, META);
  assert.deepEqual([t.caught, t.false_alarms, t.unanswered, t.missed, t.flagged_clean], [8, 1, 2, [SUITE.cases[0].id], [SUITE.cases[12].id]]);
  assert.throws(() => L.scoreCalibration(SUITE, [...perfect(), { id: 'nope', verdict: 'accept' }], META));
  assert.throws(() => L.scoreCalibration(SUITE, [...perfect(), perfect()[0]], META));
});

test('calibration bar: 80% caught, at most 20% false alarms, every case answered, same suite, at most 90 days old', () => {
  const now = new Date('2026-12-20T00:00:00Z');
  const gap = (edit, opt = {}) => {
    const r = perfect(); edit(r);
    const s = { ...L.scoreCalibration(SUITE, r, META), ...opt.score };
    return L.calibrationGap({ reviewers: { 'gemini/gemini-x-flash': s } }, opt.suite || SUITE, 'gemini', opt.model || 'gemini-x-flash', opt.now || now);
  };
  assert.equal(gap(() => {}), null);
  assert.equal(gap(r => { r[0].verdict = 'accept'; r[1].verdict = 'accept'; r[12].verdict = 'changes'; }), null, '8 of 10 and 1 of 9 still passes');
  assert.match(gap(r => { for (const i of [0, 1, 2]) r[i].verdict = 'accept'; }), /caught 7 of 10/);
  assert.match(gap(r => { r[12].verdict = 'changes'; r[13].verdict = 'changes'; }), /objected to 2 of 9/);
  assert.match(gap(r => { r[3].verdict = 'missing'; }), /unanswered/);
  assert.match(gap(() => {}, { model: 'gemini-y-flash' }), /no calibration score/);
  assert.match(gap(() => {}, { score: { model: 'other' } }), /another reviewer/);
  assert.match(gap(() => {}, { suite: { ...SUITE, version: 2 } }), /another suite/);
  assert.match(gap(() => {}, { score: { caught: 11 } }), /incomplete/);
  assert.match(gap(() => {}, { now: new Date('2027-04-01T00:00:00Z') }), /more than 90 days/);
  assert.match(gap(() => {}, { score: { date: '2027-06-01' } }), /future date/);
  assert.match(L.calibrationGap({ reviewers: {} }, SUITE, 'gemini', 'constructor'), /no calibration score/);
});

test('calibrate refuses before any request: stop switch, unknown provider, missing key', () => {
  const run = (args, env) => { try { return execFileSync(process.execPath, [new URL('../run.mjs', import.meta.url).pathname, 'calibrate', ...args], { env: { PATH: process.env.PATH, ...env }, encoding: 'utf8' }); } catch (e) { return 'exit ' + e.status + ' ' + e.stdout; } };
  const out = fs.mkdtempSync('/tmp/cal-');
  assert.match(run(['--provider', 'gemini', '--out', out], {}), /exit 1 .*AGENT_STOP/s);
  assert.match(run(['--provider', 'openrouter', '--out', out], { AGENT_STOP: 'off' }), /exit 1 .*provider must be one of/s);
  assert.match(run(['--provider', 'gemini', '--out', out], { AGENT_STOP: 'off' }), /exit 1 .*not set up/s);
  assert.match(run(['--provider', 'gemini', '--out', out], { AGENT_STOP: 'off', GEMINI_API_KEY: 'k'.repeat(20) }), /exit 1 .*not set up/s, 'key without the owner\'s free-tier confirmation');
  assert.deepEqual(fs.readdirSync(out), []);
});

test('the calibrate workflow: owner only, main only, read-only, one provider\'s key', () => {
  const y = fs.readFileSync(new URL('../../../.github/workflows/agent-calibrate.yml', import.meta.url), 'utf8');
  assert.match(y, /\non:\n  workflow_dispatch:\n/); assert.doesNotMatch(y, /pull_request|push:|schedule:|issue/);
  assert.match(y, /\npermissions:\n  contents: read\n/); assert.doesNotMatch(y, /: write\b/);
  assert.match(y, /if: vars\.AGENT_STOP == 'off' && github\.actor == github\.repository_owner && github\.ref == 'refs\/heads\/main'/);
  for (const k of ['GEMINI_API_KEY', 'GROQ_API_KEY', 'OPENCODE_GO_API_KEY'])
    assert.match(y, new RegExp(k + ": \\$\\{\\{ inputs\\.provider == '[a-z-]+' && secrets\\." + k + " \\|\\| '' \\}\\}"), k + ' only for its own provider');
  assert.equal((y.match(/secrets\./g) || []).length, 3);
  assert.doesNotMatch(y.split('run: |')[1], /\$\{\{/, 'no expression inside the script');
});
