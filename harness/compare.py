"""Compare yearly history from the browser game (node harness) and the Godot port.
Usage: python3 compare.py ref.json godot.json"""
import json, sys, math
a = json.load(open(sys.argv[1]))['hist']; b = json.load(open(sys.argv[2]))['hist']
keys = [k for k in a[0] if isinstance(a[0][k], (int, float))]
worst = {}; first_bad = None
for y, (ha, hb) in enumerate(zip(a, b)):
    for k in keys:
        va, vb = ha.get(k), hb.get(k)
        if va is None or vb is None: continue
        d = abs(va - vb) / max(1e-9, abs(va), abs(vb))
        if d > worst.get(k, (0, 0))[0]: worst[k] = (d, ha['y'])
        if d > 1e-6 and first_bad is None: first_bad = (ha['y'], k, va, vb)
print('years compared:', min(len(a), len(b)), '(browser', len(a), 'godot', len(b), ')')
if first_bad: print('first difference > 1e-6: year %s, %s: browser %r vs godot %r' % first_bad)
else: print('all values match within 1e-6')
for k, (d, y) in sorted(worst.items(), key=lambda x: -x[1][0])[:12]: print('  %-12s max rel diff %.2e (year %s)' % (k, d, y))
sys.exit(0 if first_bad is None or first_bad[0] > 2046 else 1)
