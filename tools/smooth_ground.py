#!/usr/bin/env python3
"""tools/smooth_ground.py   takes the spikes out of the ground that can be walked and driven on (game/assets/world/height.png).
The rain that carved the valley left single points a metre above or below their neighbours; two metres apart, those are pyramids.
On gentle ground a point may differ from the middle of its neighbours by GENTLE metres; on cliffs by STEEP: mountains stay sharp.
Run it after gen_world.py; running it again changes next to nothing."""
import json, os, numpy as np
from PIL import Image
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../game/assets/world/'); GENTLE, STEEP, MOST = .10, 1.5, 1.2      # MOST: no point moves further than this
d = json.load(open(D + 'world.json')); im = np.asarray(Image.open(D + 'height.png').convert('RGB')).astype(np.float64); lo, hi = d['low'], d['high']
h0 = (im[..., 0] * 256 + im[..., 1]) / 65535 * (hi - lo) + lo; h = h0.copy()
def mid(a):      # the middle of the eight around
    p = np.pad(a, 1, mode='edge'); return (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 6 + (p[:-2, :-2] + p[:-2, 2:] + p[2:, :-2] + p[2:, 2:]) / 12
b = h.copy()
for _ in range(12): b = mid(b)
gz, gx = np.gradient(b, d['step']); sl = np.hypot(gx, gz)
for _ in range(5): p = np.pad(sl, 1, mode='edge'); sl = np.maximum.reduce([p[1:-1, 1:-1], p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]])      # the top of a ridge is no meadow
t = np.clip((sl - .55) / 1.0, 0, 1); lim = GENTLE + (STEEP - GENTLE) * t * t * (3 - 2 * t)
def count(a): e = np.abs(a - mid(a)); return int(((e > .35) & (t < .1)).sum())
print('spikes on gentle ground before', count(h))
for _ in range(40): e = h - mid(h); h = np.clip(h - .6 * (e - np.clip(e, -lim, lim)), h0 - MOST, h0 + MOST)
print('after', count(h), ' moved: middle %.2f m, 1 in 100 more than %.2f, most %.2f' % (np.median(np.abs(h - h0)), np.quantile(np.abs(h - h0), .99), np.abs(h - h0).max()))
q = np.round(np.clip((h - lo) / (hi - lo), 0, 1) * 65535).astype(np.uint16)
Image.fromarray(np.stack([q >> 8, q & 255, np.zeros_like(q)], -1).astype(np.uint8), 'RGB').save(D + 'height.png', optimize=True)
def at(a, x, z): u, v = (x + 2048) / 2, (z + 2048) / 2; i, j = int(u), int(v); return a[j, i]
print('on the giants\' own ways', {k: round(max(abs(at(h, p[0], p[2]) - at(h0, p[0], p[2])) for p in r['pts']), 2) for k, r in d['routes'].items()})
