#!/usr/bin/env python3
"""Every sound effect, loop and giant's call in Giantwake, and where each is made.

Burr, knocks and machinery: tools/real_sounds.py, out of real recordings. Voices, bells, weather and menus: here, built from nothing.

    python3 tools/make_sounds.py            all of them
    python3 tools/make_sounds.py step voice/heron loop/rain     only names starting so
Needs numpy, scipy, numba and ffmpeg.
"""
import sys
from sound_parts import *
import real_sounds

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


# ------------------------------------------------------------ trouble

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


# loudness of each loop, LUFS: beds sit low, close things louder
LEVEL = dict(wind=-24, wind_high=-23, rain=-24, river=-24, forest=-26, night=-29, roll_dirt=-21, roll_metal=-21, roll_mag=-21,
             glide=-17, engine=-20, steam=-23, fire_heart=-20, tether_reel=-22, brake=-19)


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
