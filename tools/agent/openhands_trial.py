#!/usr/bin/env python3
"""One-task trial of the OpenHands agent SDK (open source, MIT) as a backup coding agent.

Runs the agent on one owner issue inside the CI checkout, then writes what it did to OUT_DIR:
  receipt.json  model, seconds, requests, tokens, exit status (no model text)
  agent.log     the agent's own log (model text; never echo it to the Actions log unguarded)
The workflow turns the working-tree diff into a patch; this script never commits or pushes.

Env: LLM_API_KEY, LLM_MODEL (e.g. gemini/gemini-3.8-flash), ISSUE_JSON, OUT_DIR, MAX_STEPS.
"""
import json
import os
import sys
import threading
import time

RULES = """You are working in a checkout of the Right of Way repository (Godot 4.7.2 game).
Do the task below with the smallest correct change.
Rules:
- Edit only files the task names. Never edit anything under .github/ or tools/agent/.
- Do not run git commit, git push, or any network command. Do not install packages.
- Do not print or write environment variables.
- When the edit is done, check it (for JSON: python3 -m json.tool FILE > /dev/null), then finish.

Task (GitHub issue #{n}: {title}):
{body}
"""


def main() -> int:
    out = os.environ["OUT_DIR"]
    os.makedirs(out, exist_ok=True)
    issue = json.load(open(os.environ["ISSUE_JSON"]))
    prompt = RULES.format(n=issue["number"], title=issue["title"], body=issue.get("body") or "")
    model = os.environ["LLM_MODEL"]
    receipt = {"agent": "openhands-sdk", "model": model, "issue": issue["number"], "status": "error"}

    from openhands.sdk import LLM, Conversation
    from openhands.tools.preset.default import get_default_agent

    key = os.environ.pop("LLM_API_KEY")
    # Groq rejects the OpenAI-only prompt_cache_key parameter the SDK sends by default (run 50504078149).
    llm = LLM(model=model, api_key=key, usage_id="trial", drop_params=True,
              capability_overrides={"supports_prompt_cache_key": False})
    agent = get_default_agent(llm=llm, cli_mode=True)
    trace = []  # event kind + tool name + seconds only; no model text
    t0 = time.time()
    path = os.path.join(out, "receipt.json")

    def save():
        m = llm.metrics
        u = m.accumulated_token_usage
        lat = [round(getattr(x, "latency", 0), 1) for x in m.response_latencies]
        receipt.update(seconds=round(time.time() - t0, 1), requests=len(m.token_usages),
                       prompt_tokens=u.prompt_tokens, completion_tokens=u.completion_tokens,
                       cost_usd_reported=m.accumulated_cost, llm_latencies_s=lat[-60:], trace=trace[-80:])
        json.dump(receipt, open(path, "w"), indent=1)

    def on_event(ev):
        trace.append([round(time.time() - t0, 1), type(ev).__name__, getattr(ev, "tool_name", None) or ""])
        save()

    conv = Conversation(agent=agent, workspace=os.getcwd(), visualizer=None, callbacks=[on_event],
                        max_iteration_per_run=int(os.environ.get("MAX_STEPS", "40")))
    deadline = float(os.environ.get("DEADLINE_S", "720"))

    def work():
        try:
            conv.send_message(prompt)
            conv.run()
            receipt["status"] = "finished"
        except Exception as e:  # noqa: BLE001 - recorded, not re-raised
            receipt["error"] = type(e).__name__ + ": " + str(e).replace(key, "***").replace("\n", " ")[:300]

    th = threading.Thread(target=work, daemon=True)
    th.start()
    th.join(deadline)
    if th.is_alive():
        receipt["status"] = "deadline"
        try:
            conv.pause()
        except Exception:  # noqa: BLE001
            pass
        th.join(30)
    save()
    os._exit(0)  # do not wait for a stuck tool thread
    return 0


if __name__ == "__main__":
    sys.exit(main())
