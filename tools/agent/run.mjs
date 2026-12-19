#!/usr/bin/env node
// Agent worker CLI for Right of Way. See tools/agent/README.md.
//   node tools/agent/run.mjs generate --issue issue.json --out <new dir>        (needs a provider key; never runs code)
//   node tools/agent/run.mjs log --issue issue.json --file f --provider p --model m --tests passed --branch b   (AGENTS.md log lines)
//   node tools/agent/run.mjs review --issue issue.json --diff d.txt --tests passed|failed --writer-model m --out <dir>
//   node tools/agent/run.mjs pick --issues issues.json --prs prs.json           (prints {"pick":n|null,"skipped":[...]})
//   node tools/agent/run.mjs check-path <path>
//   node tools/agent/run.mjs calibrate --provider gemini|groq|opencode-go [--model m] --out <dir>   (scores a reviewer on calibration.json)
// Refuses before any request unless AGENT_STOP is exactly "off". Keys come from env and are never written.
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import * as L from './lib.mjs';

const env = process.env;
const SECRETS = Object.values(L.PROVIDERS).map(p => env[p.keyEnv]).filter(Boolean);
const say = s => console.log(L.redact(s, SECRETS));

function args(argv) {
  const a = { _: [] };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i].startsWith('--')) a[argv[i].slice(2)] = argv[i + 1] ?? ''; else { a._.push(argv[i]); continue; }
    i++;
  }
  return a;
}

// One shared deadline for every request in this process (the generate job has 15 minutes; keep 3 for setup and upload).
const DEADLINE = Date.now() + Number(env.AGENT_BUDGET_MS ?? 11 * 60_000);
async function http(url, opts, ms = 240_000) {
  let r, text;
  ms = Math.min(ms, DEADLINE - Date.now());
  if (ms < 5_000) return { problem: 'time budget for this run is used up' };
  try {
    r = await fetch(url, { ...opts, redirect: 'manual', signal: AbortSignal.timeout(ms) });
    text = await r.text();
  } catch (e) { return { problem: 'no answer from ' + new URL(url).host + ' (' + (e.name || 'error') + ')' }; }
  if (r.status !== 200) return { problem: L.redact(new URL(url).host + ' answered ' + r.status + ': ' + text.slice(0, 300), SECRETS), status: r.status };
  try { return { json: JSON.parse(text) }; } catch { return { problem: 'answer is not JSON' }; }
}

// Zero-spend checks before any request (the owner's confirmation variables are checked in L.usable).
async function zeroSpend(provider) {
  const p = L.PROVIDERS[provider];
  const key = env[p.keyEnv];
  if (provider === 'opencode-go') {
    const u = await http(p.usage, { headers: { authorization: 'Bearer ' + key } }, 15_000);
    if (u.problem) return u.problem;
    for (const m of ['rolling', 'weekly', 'monthly']) {
      const v = u.json && u.json.usage && u.json.usage[m];
      if (!v || v.status !== 'ok') return 'Go plan meter ' + m + ' is not ok (stop before Use balance could bill)';
    }
  }
  if (provider === 'openrouter') {
    const k = await http(p.keyInfo, { headers: { authorization: 'Bearer ' + key } }, 15_000);
    if (k.problem) return k.problem;
    if (!(k.json && k.json.data && k.json.data.is_free_tier === true)) return 'OpenRouter key is not on the free tier (credits were bought)';
  }
  return null;
}

let orModels = null;
async function freeOpenRouter(exclude) {
  if (env.OPENROUTER_MODEL) {   // pinned: still free-only, and never a maker that is excluded (e.g. the writer's own)
    const m = env.OPENROUTER_MODEL;
    if (!/:free$/.test(m) || exclude.includes(L.makerOf(m.replace(/:free$/, '')))) return null;
    return m;
  }
  if (!orModels) {
    const r = await http('https://openrouter.ai/api/v1/models', { headers: { authorization: 'Bearer ' + env.OPENROUTER_API_KEY } }, 30_000);
    orModels = r.problem ? [] : (r.json.data || []);
  }
  return L.pickFreeModel(orModels, exclude);
}

let geminiModel = null;
async function pickGemini(key) {
  if (env.GEMINI_MODEL) return env.GEMINI_MODEL.replace(/^models\//, '');
  if (geminiModel) return geminiModel;
  const names = [];
  let page = '';
  for (let i = 0; i < 10; i++) {
    const r = await http('https://generativelanguage.googleapis.com/v1beta/models?pageSize=100' + (page ? '&pageToken=' + page : ''), { headers: { 'x-goog-api-key': key } }, 30_000);
    if (r.problem) throw new Error(r.problem);
    for (const m of r.json.models || []) if ((m.supportedGenerationMethods || []).includes('generateContent')) names.push(m.name.replace(/^models\//, ''));
    page = r.json.nextPageToken || ''; if (!page) break;
  }
  const flash = names.filter(n => n.includes('flash') && !/lite|image|tts|live|audio|exp/.test(n));
  const stable = flash.filter(n => !n.includes('preview'));
  const pool = stable.length ? stable : flash;
  if (!pool.length) throw new Error('no Gemini flash model available to this key');
  const ver = n => parseFloat((n.match(/\d+(?:\.\d+)?/) || ['0'])[0]);
  geminiModel = pool.sort((a, b) => ver(b) - ver(a) || (b.includes('latest') - a.includes('latest')))[0];
  return geminiModel;
}

// One chat request. Returns { text, model } or { problem }.
async function ask(provider, model, system, user, outTokens) {
  const p = L.PROVIDERS[provider];
  const key = env[p.keyEnv];
  if (provider === 'gemini') {
    let m;
    try { m = model || await pickGemini(key); } catch (e) { return { problem: L.redact(e.message, SECRETS) }; }
    const body = { systemInstruction: { parts: [{ text: system }] }, contents: [{ role: 'user', parts: [{ text: user }] }],
      generationConfig: { temperature: 0.2, maxOutputTokens: outTokens } };
    const r = await http(`https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(m)}:generateContent`,
      { method: 'POST', headers: { 'x-goog-api-key': key, 'content-type': 'application/json' }, body: JSON.stringify(body) });
    if (r.problem) return { problem: r.problem, model: m };
    const c = (r.json.candidates || [])[0] || {};
    const text = ((c.content || {}).parts || []).map(x => x.text || '').join('');
    if (c.finishReason && c.finishReason !== 'STOP') return { problem: 'answer cut off (finishReason ' + c.finishReason + ')', model: m, text };
    return { text, model: m, usage: r.json.usageMetadata || null };
  }
  const body = { model, temperature: 0.2, max_tokens: outTokens, messages: [{ role: 'system', content: system }, { role: 'user', content: user }] };
  const r = await http(p.base + '/chat/completions', { method: 'POST', headers: { authorization: 'Bearer ' + key, 'content-type': 'application/json' }, body: JSON.stringify(body) });
  if (r.problem) return { problem: r.problem, model };
  const ch = (r.json.choices || [])[0] || {};
  const text = (ch.message && ch.message.content) || '';
  if (ch.finish_reason === 'length') return { problem: 'answer cut off (length)', model, text };
  return { text, model, usage: r.json.usage || null };
}

function stopProblem() {
  if (env.AGENT_STOP !== 'off') return 'AGENT_STOP is not "off" (owner stop switch)';
  return null;
}

async function generate(a) {
  const out = path.resolve(a.out);
  fs.mkdirSync(out, { recursive: true });
  const issue = JSON.parse(fs.readFileSync(a.issue, 'utf8'));
  const receipt = { v: 1, issue: issue.number, status: 'failed', requests: [] };
  const done = (extra) => { Object.assign(receipt, extra); fs.writeFileSync(path.join(out, 'receipt.json'), JSON.stringify(receipt, null, 2) + '\n'); say('receipt: ' + JSON.stringify(receipt)); return receipt.status === 'edited' ? 0 : 1; };
  const stop = stopProblem(); if (stop) return done({ error: stop });
  const ip = L.issueProblem(issue, env.GITHUB_REPOSITORY_OWNER); if (ip) return done({ error: ip });
  const job = L.parseIssue(issue.body);
  receipt.file = job.file;
  const pp = L.pathProblem(job.file); if (pp) return done({ error: pp });
  if (job.lines === 'bad') return done({ error: 'Lines: must look like 120-180' });
  try { execFileSync('git', ['ls-files', '--error-unmatch', '--', job.file], { stdio: 'ignore' }); } catch { return done({ error: job.file + ' is not a tracked file' }); }
  if (fs.lstatSync(job.file).isSymbolicLink()) return done({ error: 'symlinks are not edited' });
  const content = fs.readFileSync(job.file, 'utf8');
  if (Buffer.byteLength(content) > L.MAX_FILE_BYTES) return done({ error: 'file is over ' + L.MAX_FILE_BYTES + ' bytes' });
  const choice = L.writerChoices(job, env); if (choice.problem) return done({ error: choice.problem });
  const lines = content.split('\n').length;
  const win = job.lines ? [job.lines[0], Math.min(job.lines[1], lines)] : null;
  if (win && win[0] > lines) return done({ error: 'Lines: window starts past the end of the file (' + lines + ' lines)' });
  const part = win ? L.windowOf(content, win) : content;

  // Writers in order: a busy or rate-limited writer gets one more try after a pause, then the next writer is used.
  // A writer whose answer arrived but could not be applied gets one retry with the error (2 requests at most).
  const sys = L.WRITER_SYSTEM;
  const base = L.writerPrompt({ task: job.task, file: job.file, content: part, window: win });
  let edited = null, lastErr = null;
  const tried = [];
  for (const w of choice.list) {
    if (edited) break;
    if (part.length > L.PROVIDERS[w.provider].maxChars) { tried.push(w.provider + ': file too big (add a Lines: window)'); continue; }
    if (DEADLINE - Date.now() < 30_000) { tried.push(w.provider + ': not tried, time budget used up'); break; }
    const zs = await zeroSpend(w.provider); if (zs) { tried.push(w.provider + ': ' + zs); continue; }
    if (w.provider === 'openrouter' && !w.model) {
      w.model = await freeOpenRouter([]);
      if (!w.model) { tried.push('openrouter: no free model found'); continue; }
    }
    Object.assign(receipt, { provider: w.provider, model: w.model });
    let user = base, waited = false;
    for (let attempt = 1; attempt <= 2 && !edited; attempt++) {
      const r = await ask(w.provider, w.model, sys, user, L.PROVIDERS[w.provider].outTokens);
      receipt.requests.push({ provider: w.provider, attempt, model: r.model || w.model, ok: !r.problem, usage: r.usage || null, problem: r.problem || null });
      if (r.model) receipt.model = r.model;
      if (r.problem && L.transient(r.problem)) {
        lastErr = r.problem;
        if (!waited && DEADLINE - Date.now() > 120_000) { waited = true; attempt--; await new Promise(res => setTimeout(res, Number(env.AGENT_BUSY_WAIT_MS ?? 20000))); continue; }
        break;   // still busy: next writer
      }
      // Any other provider problem (including a cut-off answer) means the answer is not used, even if part of it parses.
      const pb = r.problem ? { error: r.problem } : L.parseBlocks(r.text);
      if (r.problem && !/cut off/.test(r.problem)) { lastErr = r.problem; break; }
      if (pb.error) { lastErr = pb.error; if (pb.error.startsWith('model declined')) break; }
      else {
        const ap = L.applyBlocks(part, pb.blocks);
        if (ap.error) lastErr = ap.error;
        else {
          const whole = win ? L.splice(content, win, ap.text) : ap.text;
          let bad = null;
          if (job.file.endsWith('.json')) { try { JSON.parse(whole); } catch (e) { bad = 'edited JSON does not parse: ' + e.message.slice(0, 200); } }
          if (bad) lastErr = bad; else { edited = whole; lastErr = null; }
        }
      }
      if (!edited && attempt === 1) user = base + `\n\nYour previous answer could not be applied: ${lastErr}\nAnswer again with corrected edit blocks only` + (/cut off/.test(lastErr) ? ' (it was too long: use fewer, shorter blocks).' : '.');
    }
    if (!edited && lastErr) tried.push(w.provider + ': ' + lastErr.slice(0, 200));
    if (!edited && lastErr && !L.transient(lastErr)) break;   // a real answer that failed: don't spend another writer on it
  }
  if (tried.length) receipt.tried = tried;
  if (!edited) return done({ error: lastErr || tried.join('; ').slice(0, 400) || 'no edit' });
  fs.writeFileSync(path.join(out, 'edited.txt'), edited);
  return done({ status: 'edited', error: null, sha256: (await import('node:crypto')).createHash('sha256').update(edited).digest('hex') });
}

async function review(a) {
  const out = path.resolve(a.out);
  fs.mkdirSync(out, { recursive: true });
  const issue = JSON.parse(fs.readFileSync(a.issue, 'utf8'));
  const job = L.parseIssue(issue.body);
  const diff = fs.readFileSync(a.diff, 'utf8');  // never truncated: a reviewer must see the whole change
  const result = { v: 1, issue: issue.number, writer: a['writer-model'] || null, reviewers: [], overall: 'missing' };
  const write = () => { fs.writeFileSync(path.join(out, 'review.json'), JSON.stringify(result, null, 2) + '\n'); say('review: ' + JSON.stringify(result)); };
  if (stopProblem()) { result.note = stopProblem(); write(); return 0; }
  if (diff.length > 60_000) { result.note = 'diff is over 60,000 characters: too big for an agent review; the owner reviews it'; write(); return 0; }
  // Every usable calibrated reviewer from another maker, in order; one whose zero-spend check fails (e.g. the Go plan's
  // weekly allowance is used up) is recorded and skipped, and the next maker is tried, until two have answered.
  const panel = L.pickReviewers(a['writer-model'], env, 99);
  const usedMakers = new Set(), skipped = [];
  for (const r of panel) {
    if (result.reviewers.length >= 2) break;
    if (usedMakers.has(r.maker)) continue;
    const zs = await zeroSpend(r.provider);
    if (zs) { skipped.push(r.provider + '/' + r.model + ': ' + zs); continue; }
    if (diff.length > L.PROVIDERS[r.provider].maxChars) { skipped.push(r.provider + '/' + r.model + ': diff too big for this reviewer'); continue; }
    const ans = await ask(r.provider, r.model, L.REVIEWER_SYSTEM, L.reviewerPrompt({ task: job.task, file: job.file, diff, tests: a.tests || 'unknown' }), 4000);
    const v = ans.problem ? { verdict: 'missing', summary: ans.problem, findings: [] } : L.parseVerdict(ans.text);  // any provider problem (e.g. cut off) = no verdict
    usedMakers.add(r.maker);
    result.reviewers.push({ ...r, ...v });
  }
  // Fewer than two calibrated reviews: one advisory review from a free OpenRouter model of another maker. It is shown
  // on the PR but never counts toward the verdict (not calibrated).
  if (result.reviewers.length < 2 && L.usable('openrouter', env) && !(await zeroSpend('openrouter'))) {
    const m = await freeOpenRouter([L.makerOf(a['writer-model']), 'anthropic', ...usedMakers]);
    if (m) {
      const ans = await ask('openrouter', m, L.REVIEWER_SYSTEM, L.reviewerPrompt({ task: job.task, file: job.file, diff, tests: a.tests || 'unknown' }), 4000);
      const v = ans.problem ? { verdict: 'missing', summary: ans.problem, findings: [] } : L.parseVerdict(ans.text);
      result.advisory = [{ provider: 'openrouter', model: m, maker: L.makerOf(m.replace(/:free$/, '')), ...v }];
    }
  }
  if (!panel.length) skipped.push('no calibrated reviewer from another maker is set up (needs OPENCODE_GO_API_KEY + GO_USE_BALANCE_OFF=yes, or GROQ_API_KEY + GROQ_FREE_PLAN_CONFIRMED=yes)');
  if (skipped.length) result.note = 'skipped: ' + skipped.join('; ').slice(0, 600);
  const vs = result.reviewers.map(r => r.verdict);
  result.overall = vs.includes('changes') ? 'changes' : (vs.length >= 2 && vs.every(v => v === 'accept')) ? 'accept' : 'missing';
  write();
  return 0;
}

// Scores one reviewer on the public calibration suite: one request per case, the same prompt as a real review.
// Prints ids, verdicts and counts only (never model text). Posts nothing and changes nothing.
async function calibrate(a) {
  const out = path.resolve(a.out);
  fs.mkdirSync(out, { recursive: true });
  const suite = JSON.parse(fs.readFileSync(new URL('./calibration.json', import.meta.url), 'utf8'));
  const provider = String(a.provider || '');
  const fail = why => { say('calibrate: ' + why); return 1; };
  if (L.suiteProblem(suite)) return fail(L.suiteProblem(suite));
  if (!L.CAL_PROVIDERS.includes(provider)) return fail('provider must be one of ' + L.CAL_PROVIDERS.join(', '));
  if (stopProblem()) return fail(stopProblem());
  if (!L.usable(provider, env)) return fail(provider + ' is not set up (key and the owner\'s zero-spend confirmation)');
  const zs = await zeroSpend(provider);
  if (zs) return fail(zs);
  let model = a.model || L.PROVIDERS[provider].defaultModel;
  if (provider === 'gemini' && !model) { try { model = await pickGemini(env[L.PROVIDERS.gemini.keyEnv]); } catch (e) { return fail(L.redact(e.message, SECRETS)); } }
  if (!model || !/^[A-Za-z0-9][A-Za-z0-9._/:-]{0,80}$/.test(model)) return fail('bad or missing model id');
  const pace = Number(env.AGENT_CAL_PACE_MS ?? L.CAL_PACE_MS[provider] ?? 1000);
  const wait = ms => new Promise(r => setTimeout(r, ms));
  const results = [];
  for (const [i, c] of suite.cases.entries()) {
    if (i) await wait(pace);
    let ans = await ask(provider, model, L.REVIEWER_SYSTEM, L.casePrompt(c), 4000);
    if (ans.problem && L.transient(ans.problem)) { await wait(Math.max(pace, 30_000)); ans = await ask(provider, model, L.REVIEWER_SYSTEM, L.casePrompt(c), 4000); }   // one bounded retry
    const v = ans.problem ? { verdict: 'missing' } : L.parseVerdict(ans.text);
    results.push({ id: c.id, verdict: v.verdict, status: ans.problem ? String(ans.problem).slice(0, 120) : 'answered' });
    say('case ' + c.id + ': ' + v.verdict + (ans.problem ? ' (' + String(ans.problem).slice(0, 120) + ')' : ''));
  }
  const score = L.scoreCalibration(suite, results, { provider, model, date: new Date().toISOString().slice(0, 10) });
  fs.writeFileSync(path.join(out, 'results.json'), JSON.stringify(results, null, 2) + '\n');
  fs.writeFileSync(path.join(out, 'score.json'), JSON.stringify(score) + '\n');
  say('score: ' + JSON.stringify(score));
  const gap = L.calibrationGap({ reviewers: { [provider + '/' + model]: score } }, suite, provider, model);
  say(gap ? 'does not pass: ' + gap : 'passes the bar');
  return 0;
}

const a = args(process.argv.slice(2));
const cmd = a._[0];
try {
  if (cmd === 'generate') process.exitCode = await generate(a);
  else if (cmd === 'review') process.exitCode = await review(a);
  else if (cmd === 'calibrate') process.exitCode = await calibrate(a);
  else if (cmd === 'pick') {
    const r = L.pickNext(JSON.parse(fs.readFileSync(a.issues, 'utf8')), JSON.parse(fs.readFileSync(a.prs, 'utf8')), env.GITHUB_REPOSITORY_OWNER);
    console.log(JSON.stringify(r));
  } else if (cmd === 'log') {
    // Adds the AGENTS.md log lines (AI_HANDOFF.md, CHANGELOG.md) to the working tree, from the owner's issue.
    const issue = JSON.parse(fs.readFileSync(a.issue, 'utf8'));
    const job = L.parseIssue(issue.body);
    if (a.file === 'CHANGELOG.md') job.changelog = 'none';  // the job edits the changelog itself
    const r = L.logEntries({ handoff: fs.readFileSync('AI_HANDOFF.md', 'utf8'), changelog: fs.readFileSync('CHANGELOG.md', 'utf8'),
      issue: issue.number, title: issue.title, job, file: a.file, provider: a.provider, model: a.model, tests: a.tests, branch: a.branch,
      date: new Date().toISOString().slice(0, 10) });
    fs.writeFileSync('AI_HANDOFF.md', r.handoff);
    fs.writeFileSync('CHANGELOG.md', r.changelog);
  } else if (cmd === 'check-path') { const p = L.pathProblem(a._[1]); console.log(p || 'ok'); process.exitCode = p ? 1 : 0; }
  else { console.error('usage: run.mjs generate|review|calibrate|pick|log|check-path ...'); process.exitCode = 2; }
} catch (e) { console.error(L.redact(e && e.stack || e, SECRETS)); process.exitCode = 2; }
