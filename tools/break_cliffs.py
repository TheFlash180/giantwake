#!/usr/bin/env python3
"""tools/break_cliffs.py <the height.png to start from>   gives the two river canyons in the mountains real rock walls.
gen_world.py cuts them smooth and its rain then combs them into straight, equal grooves, like a curtain. Here the grooves are ironed out along the
wall, and the rock is broken into buttresses of uneven size, clefts and ledges. Only steep ground, far from every giant's road and every way.
Run once, after gen_world.py and smooth_ground.py, on their height.png: a second run on its own result would break it further."""
import json, os, sys, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../game/assets/world/'); d = json.load(open(D + 'world.json')); lo, hi, S = d['low'], d['high'], d['step']; N = d['size']; H = (N - 1) * S / 2
im = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(np.float64); h0 = (im[..., 0] * 256 + im[..., 1]) / 65535 * (hi - lo) + lo
ax = np.arange(N) * S - H; X, Z = np.meshgrid(ax, ax); ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def noise(size, seed):      # smooth, about -1 to 1, one bump every <size> metres
    g = np.random.default_rng(seed).normal(size=(int(2 * H / size) + 4,) * 2); return np.clip(map_coordinates(g, [(Z + H) / size + 1, (X + H) / size + 1], order=3) * .8, -1.4, 1.4)
def far(lines): m = np.ones((N, N), bool); p = np.concatenate(lines); m[np.clip(((p[:, 1] + H) / S).round().astype(int), 0, N - 1), np.clip(((p[:, 0] + H) / S).round().astype(int), 0, N - 1)] = False; return distance_transform_edt(m) * S
def line(q): q = np.array(q, float); return np.concatenate([np.linspace(a, b, 200) for a, b in zip(q[:-1], q[1:])])
canyon = far([line([(120, -2040), (120, -1750), (70, -1560)]), line([(-560, 1350), (-700, 1700), (-800, 2040)])])
road = far([np.array(r['pts'])[:, [0, 2]] for r in d['routes'].values()])
b = gaussian_filter(h0, 14); gz, gx = np.gradient(b, S); sl = np.hypot(gx, gz)
where = ss(330, 210, canyon + noise(130, 4) * 50) * ss(110, 200, road) * ss(.45, .95, gaussian_filter(np.hypot(*np.gradient(h0, S)), 5))
where = gaussian_filter(where, 9)
flat = gaussian_filter(h0, 9)
# buttresses: ridges of the noise, pulled out of true by another, of three sizes; no two alike
def ridge(size, seed): return 1 - 2 * np.abs(noise(size, seed))
big = ridge(170, 11) * 30 + ridge(74, 12) * 15 * (1 + .7 * noise(200, 13)) + ridge(33, 14) * 6 * (1 + .7 * noise(120, 16)) + noise(13, 15) * 1.5
steep = ss(.5, 1.6, sl); n = flat + big * steep
# ledges: the rock wears back in steps that rise and fall along the wall and run out
for size, share, seed in ((62, .85, 21), (23, .6, 31)):
    y = n / size + noise(210, seed) * .8 + noise(60, seed + 1) * .22; f = y - np.floor(y); n += (ss(.3, .75, f) - f) * size * share * steep * ss(-.7, .3, noise(120, seed + 2)) * np.where(Z > 0, 1, .16)      # the northern peak stands free: with shelves all round it looks like a pagoda
h = h0 * (1 - where) + n * where
# a tenth of the first rain, on rock that is no longer even: it finds the clefts, and joins them
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'gen_world.py')).read(); from numba import njit, prange
exec(src[src.index('@njit(cache=True)\ndef erode'):src.index('h=h.astype(np.float64)')].replace('cache=True', 'cache=False'))
r = h.copy(); erode(r, 260000, 9, 5.0, .12, .28, .012, 1.2, .06, .008, 60); talus(r, 6, 3.6); r = h + np.clip(r - h, -14, 14); where2 = where * ss(1.7, .9, gaussian_filter(sl, 3)); h = h * (1 - where2) + r * where2;      # not down the steepest walls: there it only scratches lines
h = np.clip(h, lo, hi)
q = np.round((h - lo) / (hi - lo) * 65535).astype(np.uint16); Image.fromarray(np.stack([q >> 8, q & 255, np.zeros_like(q)], -1).astype(np.uint8), 'RGB').save(D + 'height.png', optimize=True)
m = np.abs(h - h0); print('moved more than 1 m: %.1f%% of the map, most %.0f m; nearest to a road %.0f m' % ((m > 1).mean() * 100, m.max(), road[m > .05].min()))
if len(sys.argv) > 2:      # a picture of both, light from the side
    def sh(a): z, x = np.gradient(a, S); n = np.stack([-x, np.ones_like(a), -z], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); return np.clip(n @ np.array([-.66, .6, -.45]), 0, 1) * 255
    j, i = int((1650 + H) / S), int((-680 + H) / S); c = np.s_[j - 260:N, i - 300:i + 300]; Image.fromarray(np.hstack([sh(h0)[c], sh(h)[c]]).astype(np.uint8)).save(sys.argv[2])
