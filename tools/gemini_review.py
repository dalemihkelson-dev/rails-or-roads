#!/usr/bin/env python3
"""Advisory art and UI review of the game's screenshots by Google's Gemini API (free tier).

    GEMINI_API_KEY=... python3 tools/gemini_review.py <shots dir> [out.md]

Reads up to 8 PNG screenshots, asks Gemini for an art-direction and UI critique, and
writes Markdown (to out.md, or stdout). Exits 0 without calling anything when the key is
missing, so forks and runs without the secret skip cleanly. The review is advice only:
it never changes files, and a person or another AI decides what to act on.

GEMINI_MODEL picks the model; by default the newest "flash" model the key can use.
Only standard library modules, so CI needs no installs.
"""
import base64
import io
import json
import time
import os
import sys
import urllib.request

API = "https://generativelanguage.googleapis.com/v1beta"

PROMPT = """You are a senior art director for PC city-builder and transport games.
These are screenshots of "Right of Way", an original 3D transit-planning city sim made in
Godot 4 (Forward+). The team's goal is the visual polish and enjoyment of modern city
builders, with its own original look (no copying another game's art or UI).
Each image's file name says what it shows (region overview, downtown, golden hour, night,
street level, suburb, waterfront, countryside).

Give a frank, specific review in Markdown:
1. Overall score out of 10 for visual appeal, and one line on why.
2. The five changes that would most improve how good it looks, most important first.
   For each: what is wrong, where you see it (file name), and a concrete fix in Godot terms
   (lighting, environment, shader, materials, models, density, colour, camera, UI).
3. UI and readability problems (HUD, labels, overlapping text), with fixes.
4. Anything that looks broken (z-fighting, wrong scale, missing textures, flicker risk).
Keep it under 600 words. Do not praise without evidence."""


def _get(url: str, key: str) -> dict:
    req = urllib.request.Request(url, headers={"x-goog-api-key": key})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def pick_model(key: str) -> str:
    want = os.environ.get("GEMINI_MODEL", "").strip()
    if want:
        return want if want.startswith("models/") else "models/" + want
    names = []
    page = ""
    for _ in range(10):
        d = _get(f"{API}/models?pageSize=100" + (f"&pageToken={page}" if page else ""), key)
        for m in d.get("models", []):
            if "generateContent" in m.get("supportedGenerationMethods", []):
                names.append(m["name"])
        page = d.get("nextPageToken", "")
        if not page:
            break
    flash = [n for n in names if "flash" in n and "lite" not in n and "image" not in n
             and "tts" not in n and "live" not in n and "audio" not in n and "exp" not in n]
    stable = [n for n in flash if "preview" not in n] or flash
    if not stable:
        raise SystemExit("no Gemini flash model available to this key: " + ", ".join(names[:20]))

    def ver(n: str):
        import re
        nums = re.findall(r"\d+(?:\.\d+)?", n.split("/")[-1])
        return float(nums[0]) if nums else 0.0
    return sorted(stable, key=lambda n: (ver(n), "latest" in n), reverse=True)[0]


def shrink(path: str) -> tuple:
    """JPEG at most 1280 wide when Pillow is there (smaller request), else the PNG as is."""
    try:
        from PIL import Image
        im = Image.open(path).convert("RGB")
        im.thumbnail((1280, 1280))
        b = io.BytesIO()
        im.save(b, "JPEG", quality=82)
        return "image/jpeg", b.getvalue()
    except Exception:
        with open(path, "rb") as f:
            return "image/png", f.read()


def main() -> int:
    key = os.environ.get("GEMINI_API_KEY", "").strip()
    out = sys.argv[2] if len(sys.argv) > 2 else ""
    if not key:
        msg = "Gemini review skipped: no GEMINI_API_KEY secret (add it in the repo's Settings, Secrets and variables, Actions)."
        print(msg)
        if out:
            open(out, "w").write(msg + "\n")
        return 0
    d = sys.argv[1] if len(sys.argv) > 1 else "shots"
    files = sorted(f for f in os.listdir(d) if f.endswith(".png"))[:8]
    if not files:
        print("Gemini review skipped: no screenshots in " + d)
        return 0
    parts = [{"text": PROMPT}]
    for f in files:
        mime, data = shrink(os.path.join(d, f))
        parts.append({"text": "Screenshot: " + f})
        parts.append({"inline_data": {"mime_type": mime, "data": base64.b64encode(data).decode()}})
    model = pick_model(key)
    body = json.dumps({"contents": [{"role": "user", "parts": parts}],
                       "generationConfig": {"temperature": 0.4, "maxOutputTokens": 8192}}).encode()
    req = urllib.request.Request(f"{API}/{model}:generateContent", data=body, method="POST",
                                 headers={"x-goog-api-key": key, "content-type": "application/json"})
    try:
        res = None
        for attempt in range(4):
            try:
                with urllib.request.urlopen(req, timeout=180) as r:
                    res = json.load(r)
                break
            except urllib.error.HTTPError as e:
                # busy or rate-limited: wait and try again (30 s, 60 s, 120 s)
                if e.code not in (429, 503) or attempt == 3:
                    raise
                time.sleep(30 * 2 ** attempt)
            except (TimeoutError, urllib.error.URLError) as e:
                # a slow or dropped connection: same back-off
                if attempt == 3:
                    raise
                print(f"Gemini request attempt {attempt + 1} failed ({e}); retrying")
                time.sleep(30 * 2 ** attempt)
    except (urllib.error.HTTPError, urllib.error.URLError, TimeoutError) as e:
        # quota, model or network errors: report, don't fail the build (the review is advisory)
        if isinstance(e, urllib.error.HTTPError):
            msg = f"Gemini review failed: HTTP {e.code} {e.read()[:300].decode(errors='replace')}"
        else:
            msg = f"Gemini review failed: {e}"
        print(msg)
        if out:
            open(out, "w").write(msg + "\n")
        return 0
    text = "".join(p.get("text", "") for c in res.get("candidates", [])[:1]
                   for p in c.get("content", {}).get("parts", []))
    reason = (res.get("candidates") or [{}])[0].get("finishReason", "")
    if reason and reason != "STOP":
        text = text.rstrip() + f"\n\n(answer cut off: finishReason {reason})"
    md = f"## Gemini art and UI review (advisory)\n\nModel: `{model.split('/')[-1]}`, {len(files)} screenshots: {', '.join(files)}\n\n{text.strip() or '(empty answer)'}\n"
    if out:
        open(out, "w").write(md)
    print(md)
    return 0


if __name__ == "__main__":
    sys.exit(main())
