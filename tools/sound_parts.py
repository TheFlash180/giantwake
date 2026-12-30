"""The register of all sounds, and the synthetic building blocks they share."""
from audio_kit import *

ONE, LOOP, VOICE = {}, {}, {}


def one(name, n):
    def d(fn): ONE[name] = (n, fn); return fn
    return d


def loop(name, sec):
    def d(fn): LOOP[name] = (sec, fn); return fn
    return d


# ------------------------------------------------------------ building blocks

def blank(sec): return np.zeros(int(sec * SR))


def env(n, a, d):
    """Fast attack, exponential fall to -60 dB after d seconds."""
    t = np.arange(n) / SR
    return (1 - np.exp(-t / max(a, 1e-5))) * np.exp(-6.91 * t / d)


def burst(sec, seed, spec, a=.0005, d=None, tilt=0):
    n = int(sec * SR)
    x = eq(noise(n, seed, tilt), spec)
    return x / (x.std() + 1e-9) * .3 * env(n, a, d or sec)


def thump(f0, f1, sec, sweep=.03, a=.001):
    """Body of a hit: a sine that drops in pitch."""
    t = T(sec)
    f = f1 + (f0 - f1) * np.exp(-t / sweep)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(t), a, sec)


def grains(sec, count, seed, lo, hi, shape=1.6, size=(.001, .006), q=2.5):
    """Grit: many tiny filtered ticks, dense at the start (shape > 1) and thinning out."""
    r = rng(seed); y = blank(sec + .05)
    for _ in range(count):
        at = r.random() ** shape * sec
        L = r.uniform(*size)
        n = int(L * 5 * SR)
        g = r.normal(size=n) * np.exp(-np.arange(n) / (L * SR))
        g = eq(g, f'bp{np.exp(r.uniform(np.log(lo), np.log(hi)))}:{q}')
        put(y, g, at * SR, r.uniform(.15, 1) ** 2 * (1 - .6 * at / sec))
    return y


def tine(notes, sec, seed, dec=1.0, spread=.0):
    """A small tuned bell used for every 'good' sound, so they belong together."""
    y = blank(sec); r = rng(seed)
    for at, m, v in notes:
        f = midi_hz(m)
        p = [(1, 1, 1.6 * dec), (2.0, .32, 1.0 * dec), (3.01, .12, .5 * dec), (4.16, .1 * v, .28 * dec), (6.7, .06 * v, .12 * dec)]
        b = modal(f, p, min(sec - at, 2.6 * dec), r.integers(1e9), strike=.0012)
        b += .5 * modal(f * 1.0021, p[:2], min(sec - at, 2.6 * dec), r.integers(1e9), strike=.004)
        put(y, b, at * SR, v)
    return y


def servo(f0, f1, sec, seed, bright=.5):
    """Small electric motor: a whine that glides, with gear noise."""
    t = T(sec); u = t / sec
    f = f0 * (f1 / f0) ** (u * u * (3 - 2 * u))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph) + .5 * np.sin(2 * ph + 1) + bright * .4 * np.sin(5 * ph) + bright * .25 * np.sin(7.02 * ph)
    n = eq(noise(len(t), seed), f'bp{f0 * 6}:1.5')
    y = y * (1 + .3 * np.sin(ph / 6)) + n * .5
    return y * np.sin(np.pi * np.clip(u, 0, 1)) ** .6 * .3


def tailed(x, rm, wet, extra=None):
    """Add a mono room tail."""
    w = verb_mono(x, rm)
    y = w * wet
    y[:len(x)] += x
    return y if extra is None else y[:int(extra * SR)]


def mixdown(sec, *layers):
    """layers = (signal, start seconds, level)."""
    y = blank(sec)
    for x, at, g in layers:
        put(y, x, at * SR, g)
    return y


def norm(x, rms_db):
    return x * db(rms_db) / (np.sqrt((x ** 2).mean()) + 1e-12)
