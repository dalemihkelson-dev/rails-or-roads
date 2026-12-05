"""Compare yearly history from the browser game (node harness) and the Godot port.

Usage: python3 compare.py ref.json godot.json
The two runs must cover the same years; a truncated history is a failed comparison.
"""
import json
import math
import sys


def load_history(path):
    with open(path, encoding="utf-8") as source:
        payload = json.load(source)
    history = payload.get("hist") if isinstance(payload, dict) else None
    if not isinstance(history, list) or not history:
        raise ValueError(f"{path}: expected a non-empty 'hist' array")
    return history


def compare(browser, godot):
    if len(browser) != len(godot):
        raise ValueError(
            f"history length mismatch: browser has {len(browser)} years, "
            f"Godot has {len(godot)} years"
        )

    for index, (left, right) in enumerate(zip(browser, godot)):
        year_left, year_right = left.get("y"), right.get("y")
        if year_left != year_right:
            raise ValueError(
                f"year mismatch at history row {index}: browser {year_left!r}, "
                f"Godot {year_right!r}"
            )

    keys = [key for key, value in browser[0].items()
            if isinstance(value, (int, float)) and not isinstance(value, bool)]
    worst = {}
    first_bad = None

    for ha, hb in zip(browser, godot):
        for key in keys:
            va, vb = ha.get(key), hb.get(key)
            if va is None or vb is None:
                continue
            if (not isinstance(vb, (int, float)) or isinstance(vb, bool)
                    or not math.isfinite(va) or not math.isfinite(vb)):
                raise ValueError(f"non-finite or non-numeric value for {key!r} in year {ha.get('y')}")
            difference = abs(va - vb) / max(1e-9, abs(va), abs(vb))
            if difference > worst.get(key, (0, 0))[0]:
                worst[key] = (difference, ha["y"])
            if difference > 1e-6 and first_bad is None:
                first_bad = (ha["y"], key, va, vb)

    return first_bad, worst


def main():
    if len(sys.argv) != 3:
        print("Usage: python3 compare.py ref.json godot.json", file=sys.stderr)
        return 2
    try:
        browser = load_history(sys.argv[1])
        godot = load_history(sys.argv[2])
        first_bad, worst = compare(browser, godot)
    except (OSError, json.JSONDecodeError, ValueError) as error:
        print(f"comparison failed: {error}", file=sys.stderr)
        return 2

    print("years compared:", len(browser))
    if first_bad:
        print("first difference > 1e-6: year %s, %s: browser %r vs Godot %r" % first_bad)
    else:
        print("all values match within 1e-6")
    for key, (difference, year) in sorted(worst.items(), key=lambda item: -item[1][0])[:12]:
        print("  %-12s max rel diff %.2e (year %s)" % (key, difference, year))
    return 0 if first_bad is None or first_bad[0] > 2046 else 1


if __name__ == "__main__":
    sys.exit(main())
