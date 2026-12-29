#!/usr/bin/env python3
"""Every sound effect, loop and giant's call in Giantwake, built from nothing.

    python3 tools/make_sounds.py            all of them
    python3 tools/make_sounds.py step voice/heron loop/rain     only names starting so
Needs numpy, scipy, numba and ffmpeg.
"""
import sys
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


# ------------------------------------------------------------ Burr's body

@one('step_dirt', 5)
def _(i, r):
    p = r.uniform(.9, 1.12)
    y = mixdown(.34, (thump(170 * p, 78 * p, .11, .014), 0, .8),
                (burst(.07, r.integers(1e9), 'hp250 lp2600', .001, .05), 0, 1.0),
                (grains(.16, 70, r.integers(1e9), 700, 5200), .004, .5),
                (modal(1180 * p, IRON[:5], .06, i), .002, .05))
    return tailed(sat(y, 1.4), 'small', .10)


@one('step_metal', 5)
def _(i, r):
    p = r.uniform(.9, 1.13)
    pl = [(a * r.uniform(.98, 1.02), b * r.uniform(.5, 1.2), c * .34) for a, b, c in IRON]
    y = mixdown(.5, (thump(240 * p, 120 * p, .09, .01), 0, .75),
                (modal(395 * p, pl, .45, i, .0003), .0005, .26),
                (burst(.012, r.integers(1e9), 'hp1800 lp9000', .0002, .012), 0, .8),
                (modal(1480 * p, IRON[:6], .12, i + 9), .011, .05))
    return tailed(sat(y, 1.3), 'iron', .045)


@one('step_wood', 5)
def _(i, r):
    p = r.uniform(.88, 1.14)
    w = [(1, 1, .16), (2.35, .55, .09), (3.9, .4, .06), (5.8, .2, .04), (8.1, .1, .03)]
    y = mixdown(.4, (modal(212 * p, w, .3, i), 0, .7), (thump(150 * p, 92 * p, .1, .012), 0, .6),
                (burst(.03, r.integers(1e9), 'bp1300:0.8', .0004, .028), 0, .6),
                (grains(.07, 14, r.integers(1e9), 1500, 5000), .008, .25))
    return tailed(sat(y, 1.2), 'wood', .07)


@one('jump', 3)
def _(i, r):
    p = [1, 1.09, .94][i]
    y = mixdown(.62, (thump(120 * p, 210 * p, .16, .05), 0, .55),
                (servo(230 * p, 640 * p, .2, r.integers(1e9)), .0, .42),
                (modal(690 * p, [(1, 1, .22), (2.7, .5, .14), (5.1, .3, .08)], .25, i), .006, .3),
                (burst(.26, r.integers(1e9), 'hp500 lp5200', .03, .24, -3), .02, .6),
                (grains(.05, 14, r.integers(1e9), 1000, 5000), 0, .4))
    return tailed(sat(y, 1.2), 'small', .12)


@one('hop', 3)
def _(i, r):
    p = [1, 1.122, .944][i]
    n = int(.42 * SR); u = np.arange(n) / n
    air = noise(n, r.integers(1e9), -2)
    bands = sum(eq(air, f'bp{f}:1.6') * np.exp(-((u - c) / .16) ** 2) for f, c in [(500, .16), (900, .26), (1500, .36), (2400, .47)])
    t = T(.3); f = 440 * p * (1 + .5 * (t / .3) ** .6)
    wh = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / .3) ** 2
    y = mixdown(.8, (bands / np.abs(bands).max(), 0, .8), (wh, .0, .28), (tine([(0, 74 + 12, .5)], .5, i, .3), .03, .10 * p),
                (thump(260, 170, .08, .01), 0, .4))
    return tailed(y, 'wood', .14)


@one('land', 3)
def _(i, r):
    p = [1, .92, 1.08][i]
    y = mixdown(.6, (thump(190 * p, 62 * p, .2, .02), 0, 1), (burst(.1, r.integers(1e9), 'hp180 lp3000', .0008, .08), 0, .9),
                (modal(330 * p, IRON[:7], .3, i), .003, .12), (servo(520 * p, 260 * p, .16, r.integers(1e9)), .03, .25),
                (grains(.2, 60, r.integers(1e9), 700, 5000), .01, .4))
    return tailed(sat(y, 1.6), 'small', .12)


@one('land_hard', 2)
def _(i, r):
    p = [1, .9][i]
    y = mixdown(1.2, (thump(230 * p, 44 * p, .5, .035), 0, 1.2), (burst(.2, r.integers(1e9), 'hp120 lp4200', .0005, .16), 0, 1.1),
                (modal(214 * p, IRON, .8, i), .002, .3), (grains(.6, 190, r.integers(1e9), 500, 5200, 2), .01, .6),
                (modal(1230 * p, IRON[:5], .2, 4), .13, .07), (modal(1610 * p, IRON[:5], .2, 5), .21, .04))
    return tailed(sat(y, 2.0), 'iron', .14)


def ratchet(times, f, seed, g=.5):
    y = blank(max(times) + .12); r = rng(seed)
    for k, at in enumerate(times):
        put(y, mixdown(.1, (modal(f * r.uniform(.95, 1.05) * (1 + .05 * k), IRON[:8], .08, k), 0, .5), (burst(.08, r.integers(1e9), 'hp1200 lp8000', .0002, .012), 0, .8)),
            at * SR, g)
    return y


@one('fold', 2)
def _(i, r):
    p = [1, 1.07][i]
    y = mixdown(.7, (ratchet([0, .032, .06, .085, .106], 880 * p, r.integers(1e9)), 0, .6), (servo(300 * p, 900 * p, .15, 3), 0, .5),
                (thump(260 * p, 95 * p, .16, .014), .125, 1.1), (modal(505 * p, IRON, .5, i, .0003), .125, .22),
                (burst(.03, r.integers(1e9), 'hp700 lp7000', .0003, .025), .125, 1))
    return tailed(sat(y, 1.5), 'iron', .10)


@one('unfold', 2)
def _(i, r):
    p = [1, .95][i]
    y = mixdown(.7, (burst(.02, 7 + i, 'hp900 lp7000', .0002, .018), 0, .8), (modal(610 * p, IRON, .4, i, .0003), 0, .2),
                (servo(820 * p, 280 * p, .19, 4), .01, .5), (ratchet([0, .03, .066], 760 * p, r.integers(1e9)), .05, .45),
                (thump(180 * p, 110 * p, .1, .012), .19, .75), (thump(170 * p, 100 * p, .1, .012), .235, .6),
                (modal(900 * p, IRON[:6], .15, 3), .19, .08))
    return tailed(sat(y, 1.4), 'iron', .10)


@one('mag_on', 2)
def _(i, r):
    p = [1, .94][i]
    t = T(.5)
    hum = sum(np.sin(2 * np.pi * 73.4 * k * p * t + k) / k ** .8 for k in range(1, 9)) * env(len(t), .03, .42) * .4
    y = mixdown(.8, (burst(.1, r.integers(1e9), 'hp200 lp2000', .06, .1), 0, .25), (thump(150 * p, 68 * p, .24, .02), .055, 1.1),
                (modal(262 * p, IRON[:7], .3, i, .001), .055, .16), (hum, .05, .6))
    return tailed(sat(y, 1.5), 'iron', .12)


@one('mag_off', 1)
def _(i, r):
    t = T(.28); f = 146 * np.exp(-t * 2.6)
    ph = 2 * np.pi * np.cumsum(f) / SR
    hum = sum(np.sin(ph * k + k) / k for k in range(1, 9)) * env(len(t), .004, .28) * .5
    y = mixdown(.6, (hum, 0, .8), (modal(420, IRON[:7], .25, 2, .0005), .015, .16), (thump(120, 85, .1, .01), .01, .6))
    return tailed(sat(y, 1.3), 'iron', .12)


@one('kick', 3)
def _(i, r):
    p = [1, 1.06, .94][i]
    y = mixdown(1.0, (burst(.006, r.integers(1e9), 'hp2000 lp11000', .0001, .006), 0, 1.2),
                (thump(420 * p, 58 * p, .28, .018), .002, 1.5), (burst(.16, r.integers(1e9), 'hp300 lp4500', .001, .11), .002, .9),
                (modal(196 * p, IRON, .5, i, .0004), .003, .22),
                (np.sin(2 * np.pi * 88 * p * T(.35) + 5 * np.exp(-T(.35) * 26)) * env(len(T(.35)), .001, .3), .03, .4),
                (burst(.34, r.integers(1e9), 'hp1400 lp7000', .02, .3), .05, .2),
                (ratchet([0, .05], 990 * p, 5), .3, .13))
    return tailed(sat(y, 2.4), 'iron', .13)


@one('ready', 1)
def _(i, r):
    y = mixdown(.45, (modal(1480, IRON[:4], .05, 1), 0, .25), (tine([(0, 81, .7), (.035, 86, .8)], .4, 3, .28), .008, .5))
    return tailed(y, 'wood', .08)


@one('clang', 4)
def _(i, r):
    p = [1, .89, 1.122, .8][i]
    pl = [(a * r.uniform(.975, 1.025), b * r.uniform(.6, 1.3), c * 2.0) for a, b, c in IRON]
    y = mixdown(2.2, (burst(.01, r.integers(1e9), 'hp1500 lp10000', .0001, .008), 0, 1.1), (thump(330 * p, 74 * p, .3, .015), 0, 1.0),
                (modal(158 * p, pl, 2.1, i, .0003), 0, .42), (modal(158 * p * 1.007, pl[:5], 2.1, i + 3, .002), .0, .18),
                (modal(1130 * p, [(a, b, c * .55) for a, b, c in pl], 1.2, i + 6, .0002), 0, .30),
                (grains(.3, 30, r.integers(1e9), 1800, 6000), .01, .25))
    return tailed(sat(y, 1.8), 'giant', .10, 3.2)


@one('clamp_break', 2)
def _(i, r):
    p = [1, .9][i]
    y = blank(4.0)
    # it groans, gives, then the chain runs down
    t = T(.42); f = 92 * p * (1 + .7 * t / .42 + .05 * np.sin(2 * np.pi * 23 * t))
    groan = glide_tone(f, lambda k, fk: formant(fk, [(420, 1, 160), (1150, .5, 220), (2300, .2, 400)]) / k ** .3, i, 40, jitter=1) * np.sin(np.pi * t / .84) ** 2
    put(y, groan, 0, .28)
    at = .42 * SR
    put(y, burst(.02, r.integers(1e9), 'hp1200 lp11000', .0001, .015), at, 1.5)
    put(y, thump(360 * p, 38 * p, .8, .04), at, 1.7)
    put(y, burst(.5, r.integers(1e9), 'hp90 lp3200', .001, .35), at, 1.1)
    put(y, modal(118 * p, [(a, b, c * 2.6) for a, b, c in IRON], 2.4, i, .0004), at, .5)
    k = 0; tt = .62
    while tt < 2.7:
        v = np.exp(-(tt - .62) * 1.0) * r.uniform(.4, 1)
        put(y, mixdown(.25, (modal(r.uniform(620, 1500) * p, IRON[:7], .22, k), 0, .5), (burst(.03, r.integers(1e9), 'hp800 lp6000', .0003, .02), 0, .5)), tt * SR, .3 * v)
        put(y, thump(200, 120, .05, .01), tt * SR, .25 * v)
        tt += r.uniform(.03, .085) * (1 + .5 * (tt - .6)); k += 1
    put(y, thump(120 * p, 42 * p, .5, .03), 1.45 * SR, .7); put(y, burst(.3, 5, 'hp100 lp1500', .002, .25), 1.45 * SR, .5)
    return tailed(sat(y, 1.7), 'giant', .13, 4.6)


# ------------------------------------------------------------ good things

THEME4 = [78, 81, 86, 88]          # F# A D' E': the tune's own notes, rising


@one('spark', 4)
def _(i, r):
    m = THEME4[i]
    y = mixdown(1.5, (tine([(0, m - 12, .5), (.0, m, 1), (.07, m + 12, .3)], 1.4, i, .8), 0, .5),
                (grains(.35, 45, r.integers(1e9), 4500, 9500, 1.3, (.0005, .002)), 0, .12),
                (burst(.18, r.integers(1e9), 'hp2500 lp9000', .03, .15), 0, .07), (thump(230, 160, .07, .02), 0, .3))
    return tailed(y, 'hall', .16, 2.2)


@one('spark_all', 1)
def _(i, r):
    s = .115
    notes = [(0, 66, .6), (s, 69, .65), (2 * s, 74, .7), (3 * s, 76, .75), (4 * s, 78, .8), (5 * s, 81, .85), (6 * s, 86, .95), (8 * s, 88, 1), (10 * s, 90, 1.0),
             (10 * s, 78, .7), (10 * s, 74, .7), (10 * s, 62, .8), (10 * s, 69, .6)]
    pad = sum(pad_wave(midi_hz(m), 3.0, 'ah', m, 22, 0)[0] for m in (62, 69, 74, 78))
    pad = pad * interp(np.arange(len(pad)) / SR, [(0, 0), (1.1, 1), (1.6, .8), (3, 0)])
    y = mixdown(3.4, (tine(notes, 3.3, 1, 1.1), 0, .42), (pad, .1, .6), (grains(1.6, 160, 4, 4500, 9500, .8, (.0005, .002)), .1, .1),
                (thump(110, 73.4, .7, .03), 10 * s, .32))
    return tailed(y, 'hall', .2, 4.4)


@one('perch', 1)
def _(i, r):
    y = mixdown(2.6, (tine([(0, 69, .8), (.17, 76, 1)], 2.5, 2, 1.4), 0, .4), (tine([(0, 57, .5), (.17, 62, .5)], 2.5, 3, 1.3), 0, .35),
                (thump(140, 100, .1, .02), 0, .3))
    return tailed(eq(y, 'lp7000'), 'hall', .2, 3.4)


@one('medal', 1)
def _(i, r):
    s = .15
    n = [(0, 66, .8), (s, 69, .8), (2 * s, 76, 1), (4 * s, 74, .9), (4 * s, 66, .7), (4 * s, 62, .8), (4 * s, 57, .6), (4 * s, 78, .6)]
    br = blank(2.6)
    for at, m, v in [(0, 54, .5), (s, 57, .5), (2 * s, 64, .7), (4 * s, 50, .9), (4 * s, 57, .7), (4 * s, 62, .9), (4 * s, 66, .8)]:
        L = 1.7 if at > .5 else (.26 if at > .29 else .14)
        t = T(L)
        x = glide_tone(np.full(len(t), midi_hz(m)), lambda k, fk: 1 / k ** 1.25 / (1 + (fk / 2100) ** 2), m, 24, jitter=.3)
        put(br, x * adsr(len(t), .02, L * .7), at * SR, v)
    y = mixdown(3.2, (br, 0, .3), (tine(n, 3, 5, 1.2), 0, .3), (grains(.8, 70, 6, 5000, 10000, 1, (.0005, .002)), 4 * s, .1), (thump(150, 73.4, .5, .03), 4 * s, .7))
    return tailed(y, 'hall', .17, 4)


@one('recall', 2)
def _(i, r):
    n = int(.9 * SR); u = np.arange(n) / n
    p = [1, .944][i]
    rev = (tine([(0, 81, 1), (.05, 74, .8), (.1, 69, .6)], .9, i, .8))[::-1] * u ** 1.5
    air = eq(noise(n, 5 + i, -3), 'hp300 lp5000') * u ** 3
    y = mixdown(1.7, (rev, 0, .4 * p), (air, 0, .25), (thump(300 * p, 92 * p, .22, .02), .9, .9), (tine([(0, 74, .8), (.0, 62, .8)], .7, 4, .5), .9, .4),
                (modal(700 * p, IRON[:5], .15, 3), .9, .08))
    return tailed(y, 'wood', .16)


@one('tether_out', 2)
def _(i, r):
    p = [1, 1.08][i]
    n = int(.4 * SR); u = np.arange(n) / n
    wz = sum(eq(noise(n, 40 + i, -1), f'bp{f}:2') * np.exp(-((u - c) / .2) ** 2) for f, c in [(2600, .1), (1900, .3), (1300, .5), (900, .7)])
    y = mixdown(.8, (thump(480 * p, 130 * p, .12, .012), 0, 1.0), (burst(.02, 41 + i, 'hp900 lp8000', .0002, .018), 0, 1.0),
                (pluck(196 * p, .5, i, .4, .7), .004, .45), (wz / np.abs(wz).max(), .01, .55), (servo(900 * p, 500 * p, .3, 6), .03, .16))
    return tailed(sat(y, 1.4), 'wood', .10)


@one('tether_hit', 2)
def _(i, r):
    p = [1, .92][i]
    tw = pluck(147 * p, .9, 11 + i, .7, .75)
    y = mixdown(1.2, (thump(280 * p, 90 * p, .16, .013), 0, 1.0), (modal(700 * p, IRON[:8], .4, i, .0002), 0, .24), (burst(.012, i + 60, 'hp1500 lp9000', .0001, .01), 0, 1),
                (tw, .012, .5), (ratchet([0, .04], 1300 * p, 8), .02, .25))
    return tailed(sat(y, 1.5), 'iron', .12)


@one('tether_off', 1)
def _(i, r):
    n = int(.25 * SR); u = np.arange(n) / n
    y = mixdown(.7, (modal(980, IRON[:6], .2, 1, .0002), 0, .24), (pluck(294, .4, 3, .25, .6), .004, .5), (thump(190, 120, .08, .01), 0, .6),
                (eq(noise(n, 9, -2), 'bp1500:1') * np.sin(np.pi * u) ** 2, .01, .5))
    return tailed(sat(y, 1.2), 'wood', .1)


# ------------------------------------------------------------ trouble

@one('mite_hit', 3)
def _(i, r):
    p = [1, 1.12, .9][i]
    t = T(.13); f = 1500 * p * np.exp(-t * 7) * (1 + .12 * np.sign(np.sin(2 * np.pi * 61 * t)))
    sq = np.sin(2 * np.pi * np.cumsum(f) / SR + 1.6 * np.sin(2 * np.pi * np.cumsum(f * .5) / SR)) * env(len(t), .002, .12)
    y = mixdown(.5, (thump(340 * p, 110 * p, .12, .012), 0, 1.1), (modal(520 * p, IRON[:8], .22, i, .0003), 0, .3), (burst(.03, 80 + i, 'hp800 lp7000', .0002, .025), 0, .9),
                (sq, .018, .32))
    return tailed(sat(y, 1.6), 'small', .12)


@one('mite_die', 3)
def _(i, r):
    p = [1, 1.1, .88][i]
    t = T(.5); f = 1250 * p * np.exp(-t * 4.2) * (1 + .1 * np.sign(np.sin(2 * np.pi * (48 - 50 * t) * t)))
    sq = np.sin(2 * np.pi * np.cumsum(f) / SR + 1.8 * np.sin(2 * np.pi * np.cumsum(f * .51) / SR)) * env(len(t), .003, .5)
    y = mixdown(1.2, (thump(300 * p, 70 * p, .26, .02), 0, 1.1), (burst(.09, 90 + i, 'hp400 lp6000', .0003, .08), 0, 1), (sq, .015, .3),
                (modal(430 * p, IRON, .4, i, .0003), 0, .25), (ratchet(sorted(r.uniform(.1, .7, 7)), 1250 * p, i, .4), 0, .4), (grains(.5, 50, 95 + i, 1500, 6500), .02, .4))
    return tailed(sat(y, 1.6), 'small', .13)


@one('hurt', 2)
def _(i, r):
    p = [1, .92][i]
    t = T(.34); f = 620 * p * (1 - .42 * (t / .34)) * (1 + .03 * np.sin(2 * np.pi * 27 * t))
    v = glide_tone(f, lambda k, fk: (1 if k % 2 else .3) / k ** 1.1, i, 14) * env(len(t), .008, .4)
    y = mixdown(.9, (thump(260 * p, 62 * p, .3, .022), 0, 1.3), (modal(300 * p, IRON, .4, i, .0003), 0, .3), (burst(.06, 100 + i, 'hp300 lp5000', .0003, .05), 0, 1.1), (v, .03, .28),
                (grains(.25, 30, 101 + i, 3000, 8000, 1.2, (.0004, .002)), .02, .3))
    return tailed(sat(y, 1.8), 'small', .13)


def chirp(pts, dur, seed, vib=0.0, breath=.05, growl=0.0, bright=1.0):
    """Burr's voice: between a clarinet and a whistle. pts = [(time, midi note), ...]"""
    t = T(dur)
    m = interp(t, pts) + vib * np.sin(2 * np.pi * 6.5 * t) * np.clip(t / dur * 2 - .3, 0, 1)
    f = midi_hz(m)
    y = glide_tone(f, lambda k, fk: (1.0 if k % 2 else .16) / k ** (1.7 / bright) / (1 + (fk / 4200) ** 4), seed, 16, jitter=.25)
    if growl:
        y *= 1 + growl * np.sin(2 * np.pi * 34 * t)
    br = noise(len(t), seed + 5)
    # breath follows the note
    c = np.exp(-2j * np.pi * np.cumsum(f * 2) / SR)
    lp = signal.butter(2, 260, fs=SR, output='sos')
    bre = np.real(signal.sosfilt(lp, br * c) * np.conj(c))
    e = adsr(len(t), .016, min(.09, dur * .5), .6)
    pop = 1 + .7 * np.exp(-t / .018)
    return (y * pop + bre * breath * 10) * e


@one('bark', 6)
def _(i, r):
    y = blank(1.5)
    if i == 0:      # curious: "hm?"
        put(y, chirp([(0, 72), (.06, 71), (.24, 79)], .26, 1), 0, .8)
    elif i == 1:    # glad: two quick hops up
        put(y, chirp([(0, 74), (.09, 78)], .11, 2, bright=1.2), 0, .8)
        put(y, chirp([(0, 80), (.05, 81), (.2, 83)], .24, 3, .25, bright=1.2), .15 * SR, .9)
    elif i == 2:    # low, sorry for itself
        put(y, chirp([(0, 71), (.14, 72), (.5, 62)], .52, 4, .5, .08), 0, .8)
    elif i == 3:    # startled
        put(y, chirp([(0, 69), (.05, 88), (.1, 90), (.16, 85)], .17, 5, bright=1.3), 0, .8)
        put(y, chirp([(0, 78), (.05, 77)], .07, 6), .24 * SR, .45)
    elif i == 4:    # working it out: mm-mm-hm
        put(y, chirp([(0, 62), (.1, 61)], .11, 7, growl=.3), 0, .7)
        put(y, chirp([(0, 62), (.1, 61)], .11, 8, growl=.3), .17 * SR, .6)
        put(y, chirp([(0, 64), (.2, 69)], .22, 9), .35 * SR, .8)
    else:           # wonder: a small sung bit of the tune
        put(y, chirp([(0, 78), (.13, 78)], .15, 10, bright=.9), 0, .7)
        put(y, chirp([(0, 80), (.04, 81), (.13, 81)], .15, 11, bright=.9), .15 * SR, .75)
        put(y, chirp([(0, 85), (.07, 88), (.5, 88)], .55, 12, .35, .07, bright=.9), .3 * SR, .9)
    y = eq(y, 'hp200 pk900:3:1 pk3800:-3:1')
    return tailed(sat(y * .8, 1.1), 'wood', .09)


# ------------------------------------------------------------ menus

@one('ui_move', 2)
def _(i, r):
    p = [1, 1.06][i]
    return tailed(mixdown(.14, (modal(740 * p, [(1, 1, .07), (2.76, .4, .035), (5.4, .2, .02)], .1, i), 0, .6), (burst(.01, i, 'hp1500 lp6000', .0003, .008), 0, .4)), 'small', .1)


@one('ui_ok', 1)
def _(i, r):
    return tailed(mixdown(.9, (tine([(0, 69, .7), (.07, 76, 1)], .8, 1, .5), 0, .5), (thump(200, 146, .08, .01), 0, .5)), 'wood', .12)


@one('ui_back', 1)
def _(i, r):
    return tailed(mixdown(.7, (tine([(0, 69, .8), (.07, 62, .9)], .6, 1, .35), 0, .5), (thump(180, 110, .09, .01), 0, .5)), 'wood', .12)


@one('ui_open', 1)
def _(i, r):
    n = int(.35 * SR); u = np.arange(n) / n
    a = eq(noise(n, 3, -3), 'hp400 lp4000') * np.sin(np.pi * u ** .7) ** 2
    return tailed(mixdown(1.2, (a, 0, .3), (tine([(0, 62, .7), (.05, 69, .7), (.1, 74, .8)], 1.1, 1, .6), .04, .45), (thump(150, 98, .12, .015), 0, .6)), 'wood', .14)


# ------------------------------------------------------------ very big things

@one('footfall', 4)
def _(i, r):
    p = [1, .92, 1.07, .85][i]
    y = blank(3.2)
    put(y, thump(120 * p, 31 * p, 1.5, .07, .003), 0, 1.6)
    put(y, thump(210 * p, 58 * p, .6, .035, .002), .004 * SR, 1.0)
    put(y, burst(.9, r.integers(1e9), 'hp45 lp700', .003, .7, -3), 0, 1.2)
    put(y, burst(.12, r.integers(1e9), 'hp300 lp3200', .001, .1), 0, .7)
    put(y, modal(83 * p, [(a, b, c * 1.7) for a, b, c in IRON[:9]], 1.8, i, .002), .012 * SR, .2)
    put(y, grains(1.5, 420, r.integers(1e9), 250, 3600, 1.5, (.002, .012)), .03 * SR, .8)
    # weight settling a moment later
    put(y, thump(70 * p, 36 * p, .8, .06, .02), .27 * SR, .6)
    t = T(.7); g = glide_tone(66 * p * (1 - .15 * t / .7), lambda k, fk: formant(fk, [(300, 1, 110), (820, .5, 160), (1500, .15, 300)]), i, 30, jitter=1.5)
    put(y, g * np.sin(np.pi * t / .7) ** 2, .3 * SR, .07)
    return tailed(sat(y, 1.7), 'giant', .10, 3.6)


@one('thunder', 3)
def _(i, r):
    L = 7.0
    n = int(L * SR); t = np.arange(n) / SR
    far = [0, .5, 1][i]
    y = np.zeros(n)
    if far < 1:
        for k in range(int(9 - 6 * far)):
            put(y, burst(.35, r.integers(1e9), f'hp{200} lp{r.uniform(3500, 10000) * (1 - .6 * far)}', .0006, r.uniform(.05, .3)), r.uniform(0, .35) * SR, r.uniform(.8, 2.2) * (1 - .5 * far))
    # rolling: the sound arriving from along the whole flash
    e = np.zeros(n)
    for k in range(16):
        at = r.gamma(2, .75) * (.8 + .3 * far) + .05
        e += r.uniform(.3, 1) * np.exp(-at * .28) * np.where(t > at, np.exp(-(t - at) / r.uniform(.25, .8)) * (1 - np.exp(-(t - at) / r.uniform(.015, .12))), 0)
    e *= np.clip((L - t) / 2.5, 0, 1) ** 1.5
    low = eq(noise(n, r.integers(1e9), -6), 'hp28 lp260'); low /= low.std()
    mid = eq(noise(n, r.integers(1e9), -4), 'hp110 lp1500'); mid /= mid.std()
    y += low * e * .5 + mid * e ** 1.6 * .28 * (1 - .4 * far)
    put(y, thump(80, 32, 2.2, .12, .01), .06 * SR, .9)
    return tailed(sat(y * .8, 1.6), 'giant', .12, 8.5)


@one('gong', 2)
def _(i, r):
    f = [73.42, 146.83][i]
    L = [6.5, 3.6][i]
    P = [(1, 1, 1), (1.503, .5, .9), (2.005, .8, .8), (2.41, .5, .62), (2.997, .6, .55), (3.62, .45, .45), (4.21, .4, .38), (5.06, .35, .3), (6.13, .3, .22), (7.4, .25, .16), (8.9, .2, .12), (11.2, .12, .08)]
    t = T(L); y = blank(L)
    for k, (ra, a, d) in enumerate(P):
        bloom = 1 - np.exp(-t / (.002 + .035 * k * (1 if i == 0 else .25)))
        y += a * np.sin(2 * np.pi * f * ra * t) * bloom * np.exp(-6.91 * t / (d * L * .95))
        y += .45 * a * np.sin(2 * np.pi * f * ra * 1.0045 * t + 1) * bloom * np.exp(-6.91 * t / (d * L * .85))
    q = rng(77 + i)      # the bright crowd of high modes that rises after the stroke
    for _ in range(70):
        ff = np.exp(q.uniform(np.log(f * 9), np.log(5200))); d = 2.6 * (900 / ff) ** .5 * [1.3, .8][i]
        y += .075 * q.uniform(.3, 1) * np.sin(2 * np.pi * ff * t + q.uniform(0, 6)) * (1 - np.exp(-t / [.12, .02][i])) * np.exp(-6.91 * t / d)
    put(y, thump(170, f, .3, .02), 0, 1.0); put(y, burst(.04, 4 + i, 'hp150 lp1500', .002, .035), 0, .8)
    return tailed(sat(y * .5, 1.3), 'giant', .10, L + 1)


@one('wake', 1)
def _(i, r):
    L = 8.0; hit = 4.6
    n = int(L * SR); t = np.arange(n) / SR
    y = np.zeros(n)
    # heart stumbling, then racing
    at = .15; gap = .95
    while at < hit - .1:
        v = .35 + .65 * at / hit
        put(y, thump(95, 46, .3, .03, .004), at * SR, 1.0 * v); put(y, thump(80, 42, .25, .03, .004), (at + gap * .26) * SR, .6 * v)
        put(y, burst(.12, int(at * 1000), 'hp300 lp2500', .004, .1), at * SR, .12 * v)
        at += gap; gap *= .80 if gap > .26 else 1
    # the rise: open fifths climbing out of the ground
    u = np.clip(t / hit, 0, 1)
    for k, m in enumerate((38, 45, 50, 57, 62, 66)):
        f = midi_hz(m - 12 + 12 * u ** 1.6)
        x = glide_tone(f, lambda q, fk: 1 / q ** 1.1 / (1 + (fk / (300 + 3200 * u[::32] ** 2)) ** 3), k, 40, detune=r.uniform(-6, 6), jitter=.6)
        put(y, x * (np.clip((u - k * .1) / .5, 0, 1) ** 2) * np.where(t < hit, 1, np.exp(-(t - hit) / .05)), 0, .12)
    air = eq(noise(n, 77, -2), 'hp700 lp7000') * u ** 5 * np.where(t < hit, 1, np.exp(-(t - hit) / .25))
    y += air * .22
    # ignition
    put(y, thump(210, 36.7, 2.2, .06, .002), hit * SR, 2.0)
    put(y, burst(1.2, 78, 'hp60 lp2600', .002, .8, -2), hit * SR, 1.4)
    put(y, modal(73.4, BELL, 3.3, 1), hit * SR, .3)
    for k, m in enumerate((38, 50, 57, 62, 66, 69, 74)):
        w = pad_wave(midi_hz(m), 3.4, 'strings' if k % 2 else 'ah', 200 + k, 20, 0)[0]
        put(y, w * adsr(len(w), .05, 2.6), hit * SR, .9)
    put(y, tine([(.05, 78, .7), (.2, 81, .7), (.35, 88, .9)], 3, 8, 1.3), hit * SR, .16)
    put(y, grains(2.2, 160, 79, 2500, 7500, 1.5, (.0005, .003)), hit * SR, .3)
    return tailed(sat(y * .55, 1.5), 'giant', .10, 9)[:int(8 * SR)] * interp(np.arange(int(8 * SR)) / SR, [(0, 1), (6.3, 1), (8, 0)])


# ------------------------------------------------------------ the giants' voices

def call(f_pts, a_pts, dur, seed, fm, harm=60, slope=.8, growl=0., gr_rate=21, breath=.1, voices=3, spread=9, sub=.3, vib=0., vr=4.2):
    """One enormous throat: gliding partials through a moving mouth, with breath, growl and a sub-octave."""
    t = T(dur); n = len(t); r = rng(seed)
    f = np.exp(interp(t, [(a, np.log(b)) for a, b in f_pts])) * 2 ** (vib * np.sin(2 * np.pi * vr * t + r.random()) / 12)
    a = interp(t, a_pts)
    y = np.zeros(n)

    def mouth(k, fk):
        tt = t[::32]
        lv = np.zeros(len(fk))
        for c_pts, g, w in fm:
            c = interp(tt, c_pts) if isinstance(c_pts, list) else c_pts
            lv = lv + g / (1 + ((fk - c) / w) ** 2)
        return (lv + .015) / k ** slope
    for v in range(voices):
        y += glide_tone(f, mouth, seed * 7 + v, harm, detune=(v - (voices - 1) / 2) * spread, jitter=.8 + .4 * v)
    if sub:
        y += sub * voices * glide_tone(f / 2, mouth, seed * 7 + 91, harm, jitter=1.2)
    if growl:
        g = np.abs(np.sin(np.pi * np.cumsum(gr_rate * (.85 + .3 * slow(n, seed + 3, 3))) / SR))
        y *= 1 - growl * (1 - g) * (.4 + .6 * a)
    y /= y.std() + 1e-9
    b = noise(n, seed + 4, -3)
    fb = eq(b, 'bp420:0.8') + .5 * eq(b, 'bp1300:0.9')
    y += breath * fb / fb.std() * (.5 + .5 * slow(n, seed + 6, 9))
    return y * a ** 1.6 * .2


def voice(name):
    def d(fn): VOICE[name] = fn; return fn
    return d


@voice('marrow')
def _(i, r):
    # a cello as long as a street, played by something that breathes
    F = [([(0, 170), (1.8, 300), (4.6, 150)], 1, 90), ([(0, 420), (1.8, 660), (4.6, 380)], .55, 130), (1080, .22, 200), (2300, .06, 350)]
    if i == 0:
        a = call([(0, 49), (.5, 55), (2.2, 73.4), (3.4, 69), (4.8, 48)], [(0, 0), (.9, .8), (2.2, 1), (3.3, .8), (4.8, 0)], 4.8, 1, F, growl=.35, vib=.18)
        hi = call([(0, 220), (1.4, 294), (2.0, 277), (3.2, 185)], [(0, 0), (1.2, 1), (2, .7), (3.2, 0)], 3.2, 2, [([(0, 500), (1.4, 900), (3.2, 420)], 1, 200)], 30, 1.1, sub=0, vib=.3, breath=.15)
        y = mixdown(5, (a, 0, 1), (hi, .9, .30))
    elif i == 1:
        a = call([(0, 58), (.8, 49), (2.0, 61.7), (3.1, 82.4), (3.9, 92.5), (4.6, 88)], [(0, 0), (.7, .6), (1.7, .55), (3.2, 1), (4.6, 0)], 4.6, 3, F, growl=.25, vib=.2)
        hi = call([(0, 247), (1.0, 330), (1.7, 370), (2.4, 349)], [(0, 0), (1.3, 1), (2.4, 0)], 2.4, 4, [([(0, 450), (1.6, 1000)], 1, 200)], 30, 1.1, sub=0, vib=.35, breath=.15)
        y = mixdown(5, (a, 0, 1), (hi, 2.0, .28))
    else:
        a = call([(0, 73.4), (.7, 73.4), (1.3, 55), (2.0, 55)], [(0, 0), (.5, 1), (1.2, .8), (2.0, 0)], 2.0, 5, F, growl=.4, vib=.12)
        b = call([(0, 49), (.8, 61.7), (2.2, 46), (3.3, 36.7)], [(0, 0), (.7, .9), (1.8, .8), (3.3, 0)], 3.3, 6, F, growl=.5, vib=.2)
        hi = call([(0, 294), (1, 220), (2.4, 147)], [(0, 0), (.6, 1), (2.4, 0)], 2.4, 7, [([(0, 800), (2.4, 350)], 1, 180)], 30, 1.1, sub=0, vib=.3, breath=.2)
        y = mixdown(5.6, (a, 0, .9), (b, 2.0, 1), (hi, 2.4, .25))
    return y


def rattle(dur, seed, rate_pts, a_pts):
    """Dry seed heads and loose blades shaking."""
    y = blank(dur); r = rng(seed); t = 0
    while t < dur - .05:
        rt = interp(np.array([t]), rate_pts)[0]; g = interp(np.array([t]), a_pts)[0]
        put(y, burst(.05, r.integers(1e9), f'bp{r.uniform(900, 3400)}:1.6', .0005, r.uniform(.012, .04)) + modal(r.uniform(300, 520), [(1, 1, .05), (2.7, .5, .03)], .05, 1) * .5,
            t * SR, g * r.uniform(.4, 1))
        t += 1 / rt * r.uniform(.8, 1.2)
    return y


@voice('thresher')
def _(i, r):
    # a bank of reeds the size of barns, answering each other down the chain
    reed = [([(0, 700), (1.5, 1250), (4, 800)], 1, 260), (1900, .35, 300), (420, .55, 150)]
    y = blank(5.4)
    if i == 0:
        for k, (m, at, L) in enumerate([(40, 0, 3.4), (47, .35, 3.2), (52, .75, 3.0), (54, 1.2, 2.7), (59, 1.7, 2.4)]):
            f = midi_hz(m)
            put(y, call([(0, f * .94), (.25, f), (L * .8, f), (L, f * .93)], [(0, 0), (.3, .8), (L * .6, 1), (L, 0)], L, 20 + k, reed, 50, .55, .3, 27 + k * 3, .1, 2, 14, .15), at * SR, .55)
        put(y, rattle(4.4, 31, [(0, 9), (2.2, 24), (4.4, 7)], [(0, .1), (2.2, 1), (4.4, 0)]), 0, .16)
    elif i == 1:
        for k, (m, at, L) in enumerate([(52, 0, .8), (47, .5, .9), (55, 1.0, .9), (50, 1.5, 1.0), (52, 2.1, 2.4), (40, 2.1, 2.6), (59, 2.2, 2.2)]):
            f = midi_hz(m)
            put(y, call([(0, f * .9), (.12, f), (L * .7, f), (L, f * .9)], [(0, 0), (.12, 1), (L * .5, .8), (L, 0)], L, 40 + k, reed, 50, .55, .35, 25 + k * 2, .1, 2, 14, .15), at * SR, .6)
        put(y, rattle(4.6, 32, [(0, 18), (2, 12), (3, 28), (4.6, 8)], [(0, .7), (2, .3), (3, 1), (4.6, 0)]), 0, .16)
    else:
        for k, (m, at, L) in enumerate([(59, 0, 2.6), (54, .5, 2.6), (50, 1.0, 2.7), (47, 1.5, 2.8), (40, 2.0, 2.9)]):
            f = midi_hz(m)
            put(y, call([(0, f * 1.03), (.3, f), (L * .6, f * .99), (L, f * .80)], [(0, 0), (.25, .9), (L * .5, .8), (L, 0)], L, 60 + k, reed, 50, .55, .4, 24 + k * 2, .12, 2, 16, .2), at * SR, .55)
        put(y, rattle(5, 33, [(0, 26), (5, 6)], [(0, .8), (3, .4), (5, 0)]), 0, .16)
    return y


@voice('heron')
def _(i, r):
    # two-tone horn across the mesas: a foghorn that has learned to sing
    horn = [([(0, 220), (.8, 380), (3, 250)], 1, 130), ([(0, 500), (.8, 760), (3, 560)], .6, 200), (1350, .22, 260), (2500, .07, 400)]
    two = [[(45, 0, 2.0), (52, 1.75, 3.2)], [(57, 0, 1.7), (50, 1.5, 3.3)], [(45, 0, 1.3), (52, 1.15, 1.3), (57, 2.3, 2.9)]][i]
    y = blank(5.4)
    for k, (m, at, L) in enumerate(two):
        f = midi_hz(m); last = k == len(two) - 1
        bend = .985 if not last else [.97, .94, 1.0][i]
        put(y, call([(0, f * .93), (.22, f), (L * .75, f), (L, f * bend)], [(0, 0), (.3, .85), (L * .55, 1), (L, 0)], L, 70 + 5 * i + k, horn, 50, .75, .12, 17, .10, 3, 6, .25, .10 if last else 0, 4.6), at * SR, 1)
        # its own fifth, faint, whistling through the bones
        put(y, call([(0, f * 5.6), (.5, f * 6), (L, f * 5.8)], [(0, 0), (L * .5, 1), (L, 0)], L, 170 + 5 * i + k, [(f * 6, 1, 300)], 4, 1, 0, 17, .5, 2, 8, 0, .2, 5), at * SR, .055)
    return y


@voice('wether')
def _(i, r):
    # low men humming inside a carillon
    men = [([(0, 200), (1.8, 420), (4.6, 220)], 1, 110), (820, .4, 130), (2500, .07, 260)]
    ch = [[(38, 45, 50, 54), (43, 47, 50, 55)], [(43, 50, 55, 59), (38, 50, 57, 62)], [(45, 52, 57, 61), (38, 50, 54, 57)]][i]
    y = blank(6)
    for c, at, L in ((ch[0], 0, 2.7), (ch[1], 2.3, 3.4)):
        for k, m in enumerate(c):
            f = midi_hz(m)
            put(y, call([(0, f * .97), (.35, f), (L, f * .995)], [(0, 0), (.7, .9), (L * .6, 1), (L, 0)], L, 90 + m + 100 * i, men, 40, .5, .08, 13, .06, 3, 11, .2 if k == 0 else 0, .12, 4.8), at * SR, .42)
    for at, m, v in [[(0, 62, 1), (.5, 69, .6), (2.3, 55, 1), (2.8, 74, .5), (3.4, 71, .5)], [(0, 67, .9), (.7, 71, .6), (2.3, 50, 1), (2.6, 78, .5), (3.2, 74, .6)], [(0, 57, 1), (.4, 73, .5), (1.2, 76, .5), (2.3, 62, 1), (3, 66, .7)]][i]:
        put(y, modal(midi_hz(m), BELL, 3.4, m, .001), at * SR, .085 * v)
    return y


@voice('widow')
def _(i, r):
    # wet glass, and someone singing very far up the mountain
    y = blank(6)
    sing = [([(0, 700), (1.5, 1050), (4, 650)], 1, 260), (2700, .10, 400)]
    L = [5.0, 4.4, 5.2][i]
    line = [[(0, 73), (.5, 74), (1.5, 78), (2.6, 78), (3.1, 76), (5.0, 73.6)], [(0, 81), (1.0, 80.5), (1.6, 78), (2.6, 74), (4.4, 73)], [(0, 66), (1.2, 73), (1.5, 73), (2.4, 81), (3.6, 80.7), (5.2, 78)]][i]
    env_ = [(0, 0), (.9, .7), (L * .5, 1), (L * .75, .7), (L, 0)]
    put(y, call([(a, midi_hz(b)) for a, b in line], env_, L, 110 + i, sing, 14, 1.0, 0, 17, .22, 2, 7, 0, .28, 5.2), 0, .62)
    put(y, call([(a, midi_hz(b - 12)) for a, b in line], env_, L, 120 + i, sing, 20, 1.1, 0, 17, .15, 2, 9, 0, .2, 4.8), .06 * SR, .32)
    # bowed glass underneath, tones a cold half-step rub apart
    for k, m in enumerate([(47, 54, 61, 62), (42, 54, 59, 61), (43, 54, 62, 66)][i]):
        f = midi_hz(m); t = T(L)
        x = glide_tone(np.full(len(t), f) * (1 + .002 * np.sin(2 * np.pi * (.6 + k * .23) * t)), lambda q, fk: {1: 1, 2: .35, 3: .22, 4: .12, 5: .08}.get(q, 0) * np.ones(len(fk)), 130 + k + 9 * i, 5, jitter=.4)
        e = interp(t, [(0, 0), (.8 + .3 * k, 1), (L * .7, .8), (L, 0)]) * (.7 + .3 * np.sin(2 * np.pi * (5 + k * .7) * t) * .5)
        put(y, x * e, 0, .075 if k else .08)
        put(y, eq(noise(len(t), 140 + k), f'bp{f * 4}:9') * e, 0, .03)
    for at, m in [(1.5, 90), (2.0, 97), (3.2, 93)]:
        put(y, modal(midi_hz(m), GLASS, 2.0, m, .002), at * SR, .02)
    return y


# ------------------------------------------------------------ loops (all built circular, so there is no seam)

def norm(x, rms_db):
    return x * db(rms_db) / (np.sqrt((x ** 2).mean()) + 1e-12)


def gusts(n, seed, bands, tilt, ch=2, rate=.25, depth=1.0):
    """Moving air: bands of noise that swell on their own; the high ones follow the low."""
    base = slow(n, seed, rate)
    out = np.zeros((ch, n))
    for k, (f, q, g) in enumerate(bands):
        x = ceq(noise(n, seed + k + 1, tilt, 2)[:ch] if ch == 2 else noise(n, seed + k + 1, tilt)[None], f'bp{f}:{q}')
        x /= x.std()
        e = np.clip(.55 * np.roll(base, k * 2500) + .45 * slow(n, seed + 50 + k, rate * 2.2, ch), 0, 1)
        out += x * g * (1 - depth + depth * e ** (1.2 + .5 * k))
    return out if ch == 2 else out[0]


def add_wet(x, rm, wet):
    n = x.shape[-1]
    return x + wet * fold(verb(x, rm), n)


@loop('wind', 20)
def _(n):
    x = gusts(n, 1, [(150, .7, .7), (330, .9, .8), (620, 1.2, .5), (1250, 1, .22), (2600, .8, .08)], -3)
    return ceq(x, 'hp50 ls180:-4 lp7000')


@loop('wind_high', 20)
def _(n):
    x = gusts(n, 21, [(260, .8, .5), (560, 1.2, .6), (1100, 1.3, .4), (2300, 1, .18), (4600, .8, .07)], -2.5, rate=.4)
    # cables and edges singing: narrow whistles that drift, in tune with the music
    t = np.arange(n) / SR
    for k, m in enumerate((62, 69, 76, 81)):
        c = np.exp(-2j * np.pi * np.cumsum(midi_hz(m) * 2 ** ((slow(n, 60 + k, .3) - .5) * .12)) / SR)
        nz = noise(n, 70 + k, 0, 2)
        b = nz * c
        F = np.fft.fft(b, axis=-1); fr = np.abs(np.fft.fftfreq(n, 1 / SR)); F *= np.exp(-(fr / 14) ** 2)
        w = np.real(np.fft.ifft(F, axis=-1) * np.conj(c))
        x += w / w.std() * (.13 - .02 * k) * slow(n, 80 + k, .35) ** 2.5
    return ceq(x, 'hp90 lp9000 pk4000:-3:.8')


def drops(n, count, seed, lo, hi, g=(.1, 1), ch=2):
    y = np.zeros((2, n)); r = rng(seed)
    for _ in range(count):
        f = np.exp(r.uniform(np.log(lo), np.log(hi))); L = r.uniform(.006, .03)
        t = T(L * 3)
        x = np.sin(2 * np.pi * f * (t + 5 * t * t)) * np.exp(-t / L * 2.2) * (1 - np.exp(-t / .0004))
        p = r.random(); v = r.uniform(*g) ** 2.2
        put(y, x, r.integers(n), [v * np.sqrt(p), v * np.sqrt(1 - p)], True)
    return y


@loop('rain', 20)
def _(n):
    bed = noise(n, 5, -1.5, 2) * (.8 + .4 * slow(n, 6, .4, 2))
    bed = ceq(bed, 'hp350 lp9500 pk4000:-4:.7'); bed /= bed.std()
    near = np.zeros((2, n)); r = rng(9)
    for _ in range(2600):
        L = r.uniform(.0007, .003); m = int(L * 6 * SR)
        x = eq(r.normal(size=m) * np.exp(-np.arange(m) / (L * SR)), f'bp{r.uniform(900, 6000)}:1')
        p = r.random(); v = r.random() ** 3
        put(near, x, r.integers(n), [v * np.sqrt(p), v * np.sqrt(1 - p)], True)
    near /= near.std()
    dr = drops(n, 260, 7, 500, 2200); dr /= dr.std()
    low = ceq(noise(n, 8, -4, 2), 'hp80 lp400'); low /= low.std()
    return bed * .6 + near * .38 + add_wet(dr, 'small', .5) * .14 + low * .28


@loop('river', 16)
def _(n):
    bed = ceq(noise(n, 11, -3, 2), 'hp120 lp5500 pk500:3:.7'); bed *= .75 + .5 * slow(n, 12, .8, 2); bed /= bed.std()
    # bubbles: short rising sines, thousands of them
    b = np.zeros((2, n)); r = rng(13)
    for _ in range(3800):
        f = np.exp(r.normal(np.log(620), .5)); L = r.uniform(.008, .05)
        t = T(L); x = np.sin(2 * np.pi * f * (t + r.uniform(1, 7) * t * t)) * np.sin(np.pi * t / L) ** 1.2
        p = r.random(); v = r.random() ** 2 * (400 / f) ** .3
        put(b, x, r.integers(n), [v * np.sqrt(p), v * np.sqrt(1 - p)], True)
    b *= .6 + .8 * slow(n, 14, .7); b /= b.std()
    return bed * .55 + add_wet(b, 'small', .4) * .55


def bird(kind, seed):
    r = rng(seed); y = blank(2.2)
    if kind == 0:      # thrush: slow fluted phrases, in key
        at = 0
        for m in r.choice([86, 88, 90, 93, 95, 98], r.integers(3, 6)):
            L = r.uniform(.1, .26); t = T(L)
            f = midi_hz(m + r.uniform(-1, 1) * (t / L) + .5 * np.sin(2 * np.pi * r.uniform(8, 25) * t))
            put(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / L) ** 1.3, at * SR, r.uniform(.5, 1)); at += L + r.uniform(.02, .12)
    elif kind == 1:    # tit: see-saw
        for k in range(r.integers(3, 6)):
            for j, f0 in enumerate((4300, 3400)):
                t = T(.075); f = f0 * (1 + .06 * np.sin(np.pi * t / .075))
                put(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / .075), (k * .21 + j * .1) * SR, .5)
    elif kind == 2:    # wren-ish trill, falling
        at = 0; f0 = r.uniform(4000, 4800)
        for k in range(r.integers(12, 22)):
            t = T(.032); f = f0 * (1 - .012 * k) * (1.12 - .24 * t / .032)
            put(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / .032), at * SR, .35 * min(1, k / 5 + .3)); at += .05
    else:              # dove, far away
        for at, L, v in ((0, .22, .6), (.3, .55, 1), (1.0, .3, .7), (1.4, .3, .6)):
            t = T(L); f = 500 * (1 + .07 * np.sin(np.pi * t / L))
            put(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / L) ** 1.2, at * SR, v)
    return y


@loop('forest', 30)
def _(n):
    lv = gusts(n, 31, [(500, .7, .4), (1500, .7, .5), (3400, .7, .32), (6500, .8, .15)], -1.5, rate=.25, depth=.85)
    lv = ceq(lv, 'hp200 pk3500:-3:.8'); lv /= lv.std()
    d = np.zeros((2, n)); w = np.zeros((2, n)); r = rng(35)
    # each bird keeps its own branch and answers itself
    for b, (kind, times, pan, far) in enumerate([(0, (1.2, 5.8, 13.1, 21.5), .25, .5), (1, (3.6, 10.4, 24.2), .8, .6), (2, (7.6, 18.0), .62, .8), (3, (9.0, 15.8, 26.4), .1, 1.0), (0, (3.0, 16.6, 27.6), .9, 1.1), (1, (20.2,), .35, 1.0)]):
        for k, at in enumerate(times):
            x = bird(kind, 300 + b * 10 + k); x = eq(x, f'lp{9000 - 4500 * min(1, far)}')
            g = .6 / (1 + 1.5 * far)
            p = [g * np.sqrt(1 - pan), g * np.sqrt(pan)]
            put(d, x, at * SR, p, True); put(w, x, at * SR, [q * (0.4 + far) for q in p], True)
    birds = d + fold(verb(w, 'hall'), n) * .5
    birds /= birds.std()
    low = ceq(noise(n, 36, -5, 2), 'hp60 lp300'); low /= low.std()
    return lv * .5 + birds * .30 + low * .12


@loop('night', 30)
def _(n):
    t = np.arange(n) / SR
    air = gusts(n, 41, [(180, .7, .6), (420, .8, .45), (1000, .8, .16)], -4, rate=.15, depth=.7); air /= air.std()
    cr = np.zeros((2, n))
    # crickets: three-pulse chirps, each a little slower or faster, slightly out of step
    for k, (f, period, pan, g) in enumerate([(3950, .5, .15, 1), (4180, .625, .85, .7), (3720, .75, .6, .45), (4400, .4, .35, .25)]):
        nrep = int(round(30 / period)); step = n / nrep; r = rng(50 + k)
        on = slow(n, 55 + k, .12)
        for j in range(nrep):
            x = blank(.075)
            for q in range(3):
                u = T(.014); put(x, np.sin(2 * np.pi * f * u) * np.sin(np.pi * u / .014) ** 2, q * .021 * SR, 1)
            at = j * step + r.normal() * 300
            v = g * np.clip(on[int(at) % n] * 2 - .5, 0, 1)
            put(cr, x, at, [v * np.sqrt(1 - pan), v * np.sqrt(pan)], True)
    cr /= cr.std()
    ow = np.zeros((2, n)); r = rng(60)
    for at, pan, base in ((4.0, .2, 340), (5.9, .2, 340), (17.2, .82, 300), (19.6, .82, 300)):
        for q, (dt, L, v) in enumerate(((0, .35, .8), (.55, .14, .5), (.75, .14, .5), (.98, .6, 1))):
            u = T(L); f = base * (1 + .05 * np.sin(np.pi * u / L))
            put(ow, (np.sin(2 * np.pi * np.cumsum(f) / SR) + .12 * np.sin(4 * np.pi * np.cumsum(f) / SR)) * np.sin(np.pi * u / L) ** 1.1, (at + dt) * SR, [v * (1 - pan), v * pan], True)
    ow = fold(verb(ow, 'valley'), n) + ow[:, :n] * .4; ow /= ow.std()
    fr = np.zeros((2, n))
    for at in (1.5, 1.95, 2.4, 11.0, 11.5, 12.0, 12.5, 23.3, 23.8):
        u = T(.17); f = 520 + 160 * u / .17
        put(fr, np.sin(2 * np.pi * np.cumsum(f) / SR) * (0.5 + .5 * np.sin(2 * np.pi * 62 * u)) * np.sin(np.pi * u / .17), at * SR, [.5, .8], True)
    fr = add_wet(fr, 'hall', .6); fr /= fr.std()
    return air * .6 + add_wet(cr, 'hall', .25) * .10 + ow * .16 + fr * .05


@loop('roll_dirt', 4)
def _(n):
    t = np.arange(n) / n
    x = norm(ceq(noise(n, 81, -4), 'hp45 lp420'), 0) * .8 + norm(ceq(noise(n, 82, -1), 'hp500 lp3200'), 0) * .28
    rot = 28     # turns per loop
    x *= 1 + .22 * np.sin(2 * np.pi * rot * t) + .12 * np.sin(2 * np.pi * rot * 2 * t + 1)
    g = np.zeros(n); r = rng(83)
    for _ in range(900):
        L = r.uniform(.001, .006); m = int(L * 5 * SR)
        put(g, eq(r.normal(size=m) * np.exp(-np.arange(m) / (L * SR)), f'bp{np.exp(r.uniform(6.2, 8.4))}:2'), r.integers(n), r.random() ** 3, True)
    for k in range(18):
        put(g, thump(190, 90, .06, .01), r.integers(n), r.uniform(.2, .7), True)
    return x + norm(g, 0) * .45


@loop('roll_metal', 4)
def _(n):
    t = np.arange(n) / n; rot = 28
    x = norm(ceq(noise(n, 84, -4), 'hp60 lp500'), 0) * .55
    ring = norm(ceq(noise(n, 85, 0), 'bp390:14') + .8 * ceq(noise(n, 86, 0), 'bp735:18') + .6 * ceq(noise(n, 87, 0), 'bp1240:20') + .4 * ceq(noise(n, 88, 0), 'bp2130:20'), 0) * .5
    hum = sum(np.sin(2 * np.pi * rot * 4 * k * t + k) / k for k in range(1, 7)) * .22
    x = (x + ring) * (1 + .25 * np.sin(2 * np.pi * rot * t)) + hum
    g = np.zeros(n); r = rng(89)
    for k in range(rot):   # tread blocks and the odd rivet
        put(g, modal(620, IRON[:6], .06, k % 3), (k + r.normal() * .04) * n / rot, .5, True)
        if r.random() < .3: put(g, modal(980, IRON[:7], .12, k), r.integers(n), .8, True)
    return x + norm(g, 0) * .22


@loop('roll_mag', 4)
def _(n):
    t = np.arange(n) / n
    c = 294      # 73.5 Hz: D
    y = np.zeros(n)
    for k in range(1, 40):
        f = c / 4 * k
        a = 1 / k ** .9 * (1 + 2.2 * np.exp(-((f - 440) / 160) ** 2) + 1.2 * np.exp(-((f - 1300) / 300) ** 2)) / (1 + (f / 2600) ** 3)
        y += a * np.sin(2 * np.pi * c * k * t + k * k * .7) * (1 + .3 * np.sin(2 * np.pi * (3 + k % 5) * t + k))
    y += .35 * sum(np.sin(2 * np.pi * (c * 2 + 3) * k * t) / k for k in range(1, 5))
    buzz = ceq(noise(n, 90, 0), 'hp1200 lp5000') * np.clip(np.sin(2 * np.pi * c * t), 0, 1) ** 6
    y = norm(y, 0) + norm(buzz, 0) * .16 + norm(ceq(noise(n, 91, -4), 'hp60 lp400'), 0) * .22
    return y * (1 + .10 * np.sin(2 * np.pi * 28 * t))


@loop('glide', 8)
def _(n):
    x = gusts(n, 95, [(300, .8, .5), (700, 1.1, .5), (1500, 1, .28), (3200, .8, .10)], -2, rate=.8, depth=.55)
    t = np.arange(n) / SR
    fl = norm(ceq(noise(n, 97, -3, 2), 'hp90 lp600'), 0) * (.5 + .5 * np.sin(2 * np.pi * 11 * t + 1.5 * np.sin(2 * np.pi * .5 * t))) ** 3
    hum = sum(pad_wave(midi_hz(m), 8, 'air', m, 30, .6)[:, :n] for m in (62, 69, 76))
    return norm(x, 0) * .7 + fl * .35 + norm(hum, 0) * .28 * (.5 + .5 * slow(n, 98, .5))


@loop('engine', 12)
def _(n):
    # one slow turn = 3 s: lift, hold, fall; wheels inside wheels. Mono, stands in the world
    t = np.arange(n) / SR
    low = norm(ceq(noise(n, 101, -5), 'hp38 lp170'), 0) * (.55 + .45 * np.sin(2 * np.pi * t / 3) ** 2)
    f = 36.75     # deep D
    drone = sum(np.sin(2 * np.pi * f * k * t + k) / k ** .75 / (1 + (f * k / 700) ** 2) for k in range(1, 24)) * (.7 + .3 * np.sin(2 * np.pi * t / 1.5 + 1))
    whirr = np.sin(2 * np.pi * 220 * t + 26 * np.sin(2 * np.pi * t / 3)) + .4 * np.sin(2 * np.pi * 441 * t + 52 * np.sin(2 * np.pi * t / 3) + 1)
    e = np.zeros(n); r = rng(102)
    for c in range(4):
        b = c * 3 * SR
        v = r.uniform(.85, 1.1)
        put(e, thump(120, 46, .8, .05, .006), b, 1.3 * v, True); put(e, modal(131 * v, [(a, g, d * 1.4) for a, g, d in IRON[:8]], 1.2, c), b, .16, True)
        put(e, thump(100, 52, .5, .04, .006), b + 1.5 * SR, .8, True); put(e, modal(175 * v, IRON[:7], .9, c + 5), b + 1.5 * SR, .09, True)
        h = int(.9 * SR); put(e, eq(noise(h, 103 + c), 'hp500 lp3800') * np.sin(np.pi * np.arange(h) / h) ** 2, b + 1.62 * SR, .11, True)
        for q in range(12):
            put(e, modal(900 + 60 * (q % 4), IRON[:5], .06, q), b + q * .25 * SR + r.normal() * 200, .05 * (1 + (q % 3 == 0)), True)
    y = low * .3 + norm(drone, 0) * .42 + norm(whirr, 0) * .06 + e * .55
    w = fold(verb_mono(y, 'iron'), n)
    return y + w * .16


@loop('steam', 6)
def _(n):
    x = norm(ceq(noise(n, 111, -1), 'hp500 lp8000 pk1700:4:.8 pk4000:-4:.8'), 0) * (.75 + .5 * slow(n, 112, 1.2))
    x += norm(ceq(noise(n, 113, -4), 'hp90 lp400'), 0) * .3 * (.6 + .6 * slow(n, 114, 2))
    fl = norm(ceq(noise(n, 115, 0), 'bp1150:5'), 0) * .22 * slow(n, 116, 6)
    return x + fl


@loop('fire_heart', 8)
def _(n):
    t = np.arange(n) / SR
    beat = np.zeros(n)
    for k in range(8):
        put(beat, thump(88, 48, .34, .035, .008), k * SR, 1, True); put(beat, thump(76, 44, .3, .035, .01), (k + .27) * SR, .6, True)
    pulse = np.zeros(n)
    u = np.arange(int(.98 * SR)) / SR
    for k in range(8):
        put(pulse, np.exp(-u / .33) * (1 - np.exp(-u / .05)) * np.clip((.98 - u) / .2, 0, 1), k * SR, 1, True)
    glow = sum(g * pad_wave(midi_hz(m), 8, 'warm' if m < 60 else 'oo', 120 + m, 18, 0)[0][:n] for m, g in ((38, .8), (45, .7), (50, 1), (57, .8), (62, .5), (66, .35)))
    fl = norm(ceq(noise(n, 121, -5), 'hp50 lp500'), 0) * (.4 + .8 * slow(n, 122, 6))
    g = np.zeros(n); r = rng(123)
    for _ in range(120):
        L = r.uniform(.0006, .004); m = int(L * 6 * SR)
        put(g, eq(r.normal(size=m) * np.exp(-np.arange(m) / (L * SR)), f'bp{r.uniform(900, 4500)}:1.5'), r.integers(n), r.random() ** 3, True)
    return beat * .8 + norm(glow, 0) * .34 * (.45 + .8 * pulse) + fl * .13 + norm(g, 0) * .05


@loop('tether_reel', 2)
def _(n):
    t = np.arange(n) / n; x = np.zeros(n); r = rng(131)
    for k in range(48):
        put(x, mixdown(.04, (modal(1250 * (1 + .02 * (k % 3)), IRON[:6], .03, k % 4), 0, .5), (burst(.012, 132 + k % 5, 'hp1200 lp7000', .0002, .008), 0, .6)), k * n / 48 + r.normal() * 25, r.uniform(.7, 1), True)
    wh = np.sin(2 * np.pi * 640 * t + 3 * np.sin(2 * np.pi * 4 * t)) + .4 * np.sin(2 * np.pi * 1280 * t) + .5 * np.sin(2 * np.pi * 320 * t)
    return norm(x, 0) * .5 + norm(wh, 0) * .28 + norm(ceq(noise(n, 133, -2), 'hp200 lp2500'), 0) * .3


# loudness of each loop, LUFS: beds sit low, close things louder
LEVEL = dict(wind=-24, wind_high=-23, rain=-24, river=-24, forest=-26, night=-29, roll_dirt=-21, roll_metal=-21, roll_mag=-21,
             glide=-23, engine=-20, steam=-23, fire_heart=-20, tether_reel=-22)


def main(args):
    want = lambda n: not args or any(n.startswith(a) for a in args)
    for name, (n, fn) in ONE.items():
        if want(name) or want('sfx/' + name):
            for i in range(n):
                x = one_shot(fn(i, rng(f'{name}{i}')), f'sfx/{name}_{i + 1}', q=5)
                print(f'sfx/{name}_{i + 1}  {len(x) / SR:.2f}s', flush=True)
    for name, fn in VOICE.items():
        if want('voice/' + name):
            for i in range(3):
                y = fn(i, rng(f'{name}{i}'))
                y = eq(y, 'hp32 pk300:-2:.8 pk3800:-2:1')
                y = y / np.abs(y).max()
                y = tailed(sat(y, .8), 'giant', .24)
                x = one_shot(y, f'voice/{name}_{i + 1}', fade=1.2, q=5, trim=-38)
                print(f'voice/{name}_{i + 1}  {len(x) / SR:.2f}s', flush=True)
    for name, (sec, fn) in LOOP.items():
        if want('loop/' + name):
            x = fn(int(sec * SR))
            e = np.convolve((ceq(np.atleast_2d(x).sum(0), 'hp200') ** 2), np.ones(4410) / 4410, 'same')
            x = np.roll(x, -int(e[4410:-4410].argmin() + 4410), axis=-1)       # put the join at the quietest moment
            x = x - x.mean(axis=-1, keepdims=True)
            x = x * db(LEVEL[name] - lufs(x))
            x = x * circ(lambda y: limit_gain(y, db(-3)), x)
            save(x, f'loop/{name}', 5 if name in ('roll_mag', 'fire_heart', 'engine') else 4)
            print(f'loop/{name}  {sec}s peak {20 * np.log10(np.abs(x).max()):.1f}', flush=True)


if __name__ == '__main__':
    main(sys.argv[1:])
