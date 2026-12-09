"""Bounded, versioned inputs shared by production and validation."""

import json
from pathlib import Path
import re


SIZE = 384
ANIMATION_FRAMES = (1, 7, 13, 19, 25)
MODELS = {"station", "bridge", "train", "pines"}


def load_queue():
    jobs = json.loads(Path(__file__).with_name("queue.json").read_text(encoding="utf-8"))
    if not isinstance(jobs, list) or not 1 <= len(jobs) <= 8:
        raise ValueError("Queue must contain 1 to 8 assignments")
    ids = set()
    for job in jobs:
        if not isinstance(job, dict) or set(job) != {"id", "model", "paint"}:
            raise ValueError("Each assignment needs exactly id, model and paint")
        name, model, paint = job["id"], job["model"], job["paint"]
        if not isinstance(name, str) or not re.fullmatch(r"[a-z][a-z0-9-]{0,47}", name) or name in ids:
            raise ValueError(f"Invalid or duplicate asset ID: {name!r}")
        if not isinstance(model, str) or model not in MODELS:
            raise ValueError(f"Unknown model: {model!r}")
        if not isinstance(paint, list) or len(paint) != 3 or any(
            type(channel) not in (int, float) or not 0 <= channel <= 1 for channel in paint
        ):
            raise ValueError(f"Invalid RGB paint for {name}")
        ids.add(name)
    return jobs
