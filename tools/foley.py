"""Real recordings for the sound effects: reading, cutting, layering, and textures without a seam.

The takes are in tools/recordings (public domain, CC0; see its sources.csv). tools/fetch_sounds.py put them there.
"""
from functools import lru_cache
from scipy.ndimage import maximum_filter1d
from audio_kit import *

REC = os.path.join(ROOT, 'tools', 'recordings')


@lru_cache(None)
def rec(i):
    x = np.atleast_2d(load(f'{REC}/{i}.flac')).mean(0)
    return x - x.mean()


def speed(x, p):
    """Play it faster (> 1) or slower. Slower also sounds bigger, as it does with a tape."""
    if p == 1: return x
    n = int(len(x) / p); at = np.arange(n) * p
    if p > 1: x = signal.sosfiltfilt(signal.butter(6, min(.99, .92 / p), output='sos'), x)
    return np.interp(at, np.arange(len(x)), x) if p < .5 else signal.resample_poly(x, 200, int(round(200 * p)))[:n]


def hit(i, at, sec, p=1.0, spec=None, die=0, pre=.003):
    """One blow out of a recording: starts just before the loudest rise within 50 ms of `at`, sec long (as heard),
    level 1. die = damping (seconds to -60 dB)."""
    x = rec(i); a = max(0, int((at - .05) * SR)); b = int((at + .06) * SR)
    e = maximum_filter1d(np.abs(x[a:b]), 60); w = int(.004 * SR); pad = np.concatenate([np.zeros(w), e])
    k = int((e - pad[:len(e)]).argmax()); s = max(0, a + k - int(pre * SR))
    y = x[s:s + int(sec * p * SR) + 2].copy(); m = min(int(.001 * SR), s)
    if m: y[:m] *= np.linspace(0, 1, m)
    y = speed(y, p)
    if spec: y = eq(y, spec)
    k = np.arange(len(y)) / SR; y *= np.exp(-6.91 * k / (die or sec * 1.7))      # by the end it has died away by itself, not been cut
    f = min(len(y) // 2, int(.4 * sec * SR)); y[-f:] *= np.cos(np.linspace(0, np.pi / 2, f)) ** 2
    return y / (np.abs(y).max() + 1e-9)


def part(i, a, b, p=1.0, spec=None):
    """A stretch of a recording, level = 1 at its loudest, soft at both ends."""
    y = speed(rec(i)[int(a * SR):int(b * SR)], p)
    if spec: y = eq(y, spec)
    f = min(len(y) // 4, int(.03 * SR)); y = y.copy(); y[:f] *= np.linspace(0, 1, f); y[-f:] *= np.linspace(1, 0, f)
    return y / (np.abs(y).max() + 1e-9)


def cloud(n, srcs, seed, size=.35, p=1.0, spec=None, wob=.04, over=4):
    """An endless texture: overlapping pieces of real takes, taken from random places, laid round a circle.
    srcs = [(id, from, to), ...]. Steady power, no seam, and nothing in it repeats before the loop does."""
    r = rng(seed); L = int(size * SR); k = max(4, int(round(n * over / L))); y = np.zeros(n); w = np.sin(np.pi * (np.arange(L) + .5) / L)
    ss = [rec(i)[int(a * SR):int(b * SR)] for i, a, b in srcs]; ss = [s / (s.std() + 1e-9) for s in ss]
    for j in range(k):
        s = ss[r.integers(len(ss))]; q = p * (1 + r.uniform(-wob, wob)); m = int(L * q) + 4
        if m >= len(s): m = len(s) - 1
        a = r.integers(len(s) - m); g = speed(s[a:a + m], q); g = g[:L]
        put(y, g * w[:len(g)] if len(g) == L else g * np.sin(np.pi * (np.arange(len(g)) + .5) / len(g)), (j + r.uniform(-.3, .3)) * n / k, 1, True)
    if spec: y = ceq(y, spec)
    return y / (y.std() + 1e-12)


def even(x, att=.02, amount=.8):
    """Take the swell out of a loop's level, so that the game can turn it up and down by itself."""
    from scipy.ndimage import uniform_filter1d
    e = np.sqrt(uniform_filter1d(x ** 2, int(att * SR), mode='wrap')) + 1e-6
    return x * (e.mean() / e) ** amount


def loud(x, want, most=6.5):
    """Squeeze the peaks (at most `most` dB) until a sound with its peak at -3 dB is `want` loud (100 ms, dB)."""
    def L(y):
        k = eq(y, 'hp60 hs1600:4'); w = int(.1 * SR); c = np.cumsum(np.concatenate([np.zeros(w), k ** 2, np.zeros(w)]))
        return 10 * np.log10(((c[w:] - c[:-w]) / w).max() + 1e-12) - 20 * np.log10(np.abs(y).max()) - 3
    x = x / np.abs(x).max(); y = x
    for d in np.arange(0, most + .1, .75):
        if L(y) >= want: break
        z = x * db(d); y = np.tanh(z * limit_gain(z, .9, .0012, .05))
    return np.concatenate([np.zeros(48), y / np.abs(y).max()])      # a millisecond of quiet, so it cannot click
