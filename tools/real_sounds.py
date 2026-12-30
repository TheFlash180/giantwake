"""Burr, its knocks, and the big machinery, built out of real recordings (tools/recordings, all CC0).

Burr is about 80 kg of iron, springs and rubber. A knock has layers, as a real one has: the contact, the weight (60-200 Hz),
the iron shell, which is damped and never sings, and loose parts that rattle a moment later.
What it lands on is a sound of its own (on_dirt, on_metal), played along with it, so the two never meet in the same way twice.
"""
from sound_parts import *
from foley import *

VISE, PLATE, BIGCASE = 386196, 164561, 386404
THUD = [164582, 164583, 164584, 164585]                      # knocks on something hollow and heavy
THUD_AT = [.2, .13, .16, .15]
FALL = [(346692, .09), (346693, .11), (346694, .09), (346695, .13)]      # a body falling
STEEL = [386215, 386218, 386214]                             # scrap thrown into the corner of the smithy
CRUNCH = [.09, .49, .83, 1.19, 1.66, 2.04, 2.40, 2.85, 3.24, 3.61, 4.03, 4.43, 4.82, 5.22, 6.04, 6.43, 6.86, 7.25, 7.68, 8.50, 8.89]      # running on gravel, 401346
DIRT = [.36, 2.29, 3.22, 4.19, 5.16]                         # on packed dirt, 353799
SOIL = [.38, .78, 1.12, 1.55, 1.89, 2.25, 2.95, 3.57, 3.99, 4.33, 4.68, 5.01]      # soft earth, 319224
DECK = [.20, .69, 1.02, 1.32, 1.93, 2.24, 2.59, 2.85, 3.24]  # heavy steps on a steel floor, 50724
BOOT = [.14, 1.15, 3.16, 4.39, 6.50, 7.34, 8.79]             # a boot on boards, 405112
RATTLE = [.24, .67, .91, 1.23, 1.54, 1.77, 2.24, 2.86, 3.21, 3.84, 5.55, 6.15, 7.26, 8.18, 9.43]      # bolts in a box, 400784


def weight(i, p=1.0, sec=.3, k=0):
    """The low part of a real thud."""
    if k % 2: a, t = FALL[i % 4]
    else: a, t = THUD[i % 4], THUD_AT[i % 4]
    return hit(a, t, sec, p, 'hp62:1 lp480 pk130:2:.8')


def shell(i, p=1.0, die=.14, spec='hp180 lp6500'):
    """Burr's own body struck: iron plate, but lined and bolted, so it stops at once."""
    a, t = [(164561, .15), (164562, .16), (164219, .16), (164220, .24)][i % 4]
    return hit(a, t, .3, p, spec, die)


def loose(r, p=1.0, sec=.4, spec='hp900 lp9000'):
    """Bolts, pins and hinges settling after a knock."""
    return hit(400784, RATTLE[r.integers(len(RATTLE))], sec, p * r.uniform(.9, 1.1), spec)


def puff(sec, p=1.0, spec='hp300 lp9000', a=.004):
    """Air let out of a cylinder: a real train brake, shut down quickly."""
    x = part(388568, .1, .1 + sec * p + .01, p, spec); t = np.arange(len(x)) / SR
    return x * (1 - np.exp(-t / a)) * np.exp(-t / (sec * .28))


# ------------------------------------------------------------ steps

@one('step_dirt', 8)
def _(i, r):
    g = hit(401346, CRUNCH[i * 2 % 21], .24, r.uniform(.72, .85), 'hp140 lp9000 pk3000:-3:.7')
    y = mixdown(.34, (g, .002, .55), (hit(319224, SOIL[i], .2, .8, 'hp60'), 0, .5), (weight(i, r.uniform(.95, 1.15), .16, i), 0, .75), (hit(VISE, .18, .08, .8, 'hp1500 lp8000'), .012, .05))
    return loud(y, -15.5)


@one('step_metal', 8)
def _(i, r):
    a, t = [(421134, .01), (50724, DECK[0]), (421147, .03), (50724, DECK[2]), (421141, .16), (50724, DECK[4]), (50724, DECK[6]), (422687, .39)][i]
    y = mixdown(.42, (hit(a, t, .36, r.uniform(.86, .98), 'hp60', .32), 0, .8), (weight(i + 1, 1.2, .14, i), 0, .4), (shell(i, r.uniform(1.1, 1.3), .09), .001, .22), (hit(VISE, .18, .07, r.uniform(.8, 1), 'hp1500 lp9000'), .01, .08))
    return loud(y, -15.5)


@one('step_wood', 6)
def _(i, r):
    y = mixdown(.36, (hit(405112, BOOT[i], .32, r.uniform(.8, .92), 'hp60'), 0, .9), (weight(i, 1.1, .16, i), 0, .35), (hit(VISE, .18, .06, .9, 'hp1500 lp8000'), .01, .04))
    return loud(y, -15.5)


# ------------------------------------------------------------ springs and legs

@one('jump', 4)
def _(i, r):
    # the feet push off, two springs let go, a breath of air, the legs swing
    p = [1, 1.07, .94, 1.02][i]
    y = mixdown(.5, (hit(418229, .18, .3, .8 * p, 'hp150 lp8000'), 0, .55), (weight(i, 1.25 * p, .14, 1), 0, .8), (hit(386182, .01, .1, .62 * p, 'hp90 lp5000'), .004, .45),
                (puff(.16, .8 * p, 'hp400 lp5000'), .012, .3), (loose(r, 1.1, .16), .05, .12))
    return loud(y, -13.5)


@one('hop', 4)
def _(i, r):
    # nothing to push against: two cylinders of air
    p = [1, 1.09, .93, 1.04][i]
    y = mixdown(.6, (hit(386182, .01, .1, .8 * p, 'hp140 lp6000'), 0, .5), (puff(.34, .72 * p, 'hp220 lp6000 pk900:4:.8', .006), .003, .8), (puff(.3, .9 * p, 'hp300 lp7000', .006), .045, .55),
                (weight(i, 1.5, .1, 1), 0, .35), (loose(r, 1.2, .14), .08, .08))
    return loud(y, -13.5)


@one('fold', 3)
def _(i, r):
    # the legs run in over their ratchets, the rim halves shut
    p = [.86, .93, .8][i]; x = hit(386209, .01, .42, 1.5 * p, 'hp250 lp5500 pk4000:-7:.7')
    y = mixdown(.7, (x, 0, .32), (hit(386172, .01, .3, .7 * p, 'hp200 lp6000'), .05, .14), (hit(BIGCASE, .03, .34, 1.15 * p, 'hp60 lp7000', .3), .15, .9), (shell(i, .95 * p, .12), .152, .4), (weight(i, 1.0, .2, 0), .15, .6),
                (loose(r, 1, .2), .19, .1))
    return loud(y, -13)


@one('unfold', 3)
def _(i, r):
    # a catch, the springs throw the legs out, two feet find the ground
    p = [1, .93, 1.06][i]
    y = mixdown(.7, (hit(386203, .01, .1, .8 * p, 'hp250 lp9000'), 0, .3), (hit(386406, .01, .26, 1.2 * p, 'hp90 lp7000'), .004, .55), (hit(418229, .18, .25, .9 * p, 'hp200 lp7000'), .03, .45),
                (weight(i, 1.2, .14, 1), .165, .7), (shell(i, 1.2 * p, .08), .166, .25), (weight(i + 1, 1.3, .13, 0), .222, .55), (shell(i + 1, 1.3 * p, .07), .223, .2), (loose(r, 1.1, .18), .2, .1))
    return loud(y, -13)


# ------------------------------------------------------------ coming down: how hard, and on what

@one('land_soft', 5)
def _(i, r):
    y = mixdown(.55, (weight(i, r.uniform(.95, 1.1), .34, i), 0, 1), (shell(i, r.uniform(1.0, 1.2), .09), .001, .4), (hit(418229, .41, .2, .8, 'hp200 lp5000'), .015, .16), (loose(r, 1.1, .3), .03, .08))
    return loud(y, -14)


@one('land', 5)
def _(i, r):
    p = r.uniform(.9, 1.02); q = [(400866, 0), (400866, 1.72), (400866, 3.50), (400866, 5.27), (400866, 7.12)][i]
    y = mixdown(.75, (weight(i, .85 * p, .45, i), 0, 1), (hit(*q, .4, 1.15 * p, 'hp70 lp5000', .34), 0, .55), (shell(i, .9 * p, .13), .001, .65), (hit(386402, .18, .3, .9, 'hp250 lp6000'), .03, .1), (loose(r, 1, .4), .035, .16))
    return loud(y, -12)


@one('land_hard', 5)
def _(i, r):
    p = r.uniform(.9, 1.0); q = [(400997, 3.13), (401198, 2.01), (400997, 6.03), (401198, 5.69), (400997, 11.08)][i]
    y = mixdown(.9, (hit(*q, .7, .95 * p, 'hp45 lp900', .7), 0, .9), (hit(400866, [0, 1.72, 3.5, 5.27, 7.12][i], .4, .85 * p, 'hp60 lp6000', .34), 0, .8), (shell(i, .72 * p, .2), .001, .85),
                (hit(STEEL[i % 3], .01, .4, .62 * p, 'hp250 lp6500'), .012, .2), (weight(i, 1, .2, 0), .16, .28), (shell(i + 1, .9, .08), .161, .13), (loose(r, .9, .35), .05, .24), (loose(r, 1.1, .3), .2, .12))
    return loud(y, -11, 9)


@one('land_crash', 4)
def _(i, r):
    # a fall that should have broken something
    p = r.uniform(.92, 1.0); q = [(400997, 8.80), (401198, 9.39), (400997, 13.56), (401198, 7.55)][i]
    y = mixdown(1.5, (hit(*q, .8, .78 * p, 'hp38 lp1200'), 0, .9), (hit(388553 if i % 2 else 388552, .02, .8, .95 * p, 'hp45 lp5000', .7), 0, .7), (shell(i, .6 * p, .3), .001, .95), (hit(STEEL[i % 3], .01, .7, .5 * p, 'hp180 lp7000'), .01, .34),
                (weight(i + 1, .8, .3, 1), .21, .45), (shell(i + 1, .75, .12), .212, .25), (hit(386213, .01, .6, .7, 'hp300 lp7000'), .1, .12), (loose(r, .8, .4), .06, .3), (loose(r, 1, .4), .3, .2), (loose(r, 1.2, .3), .52, .1))
    return loud(y, -9.5, 9)


@one('on_dirt', 6)
def _(i, r):
    # what the ground does: earth packed down, grit thrown out and raining back
    k = i * 3
    y = mixdown(.8, (hit(353799, DIRT[i % 5], .3, .62, 'hp60 lp7000'), 0, .75), (hit(401346, CRUNCH[k % 21], .32, .6, 'hp90 lp8000'), .002, .7), (hit(401346, CRUNCH[(k + 7) % 21], .3, .8, 'hp300'), .05, .3),
                (hit(398778, [.81, 1.45, 2.55, 3.18, 3.64, 4.26][i], .5, .9, 'hp500 lp9000'), .11, .22), (weight(i + 2, .8, .22, 1), 0, .5))
    return loud(y, -13.5)


@one('on_metal', 6)
def _(i, r):
    # a giant's deck: thick plate on ribs, a boom with a short iron edge
    a, t = [(421141, .16), (50724, DECK[1]), (13874, .01), (50724, DECK[5]), (421141, .16), (13874, .20)][i]; p = [.72, .7, .8, .66, .62, .7][i]
    y = mixdown(1.1, (hit(a, t, .8, p, 'hp45 lp6000', .75), 0, .9), (hit(400866, [0, 1.72, 3.5, 5.27, 7.12, 0][i], .6, .7, 'hp60 lp2500', .55), 0, .6), (hit(386404, .03, .6, .7 + .04 * i, 'hp120 lp5000', .5), .001, .3))
    return loud(tailed(y, 'iron', .02, 1.1), -13)


@one('splash', 5)
def _(i, r):
    a, t = [(164591, .92), (164592, .06), (164593, .13), (164594, .16), (164596, .53)][i]
    return loud(mixdown(1.1, (hit(a, t, .95, .72, 'hp70'), 0, 1), (weight(i, .9, .2, 1), 0, .3)), -13.5)


# ------------------------------------------------------------ the kick

@one('kick', 5)
def _(i, r):
    # only what Burr does: the catch lets go, the big spring and the piston run out and stop, air follows.
    # What it meets has its own sound: clang, mite_die, or nothing at all
    p = [1, 1.05, .95, 1.02, .97][i]; a, t = [(386307, 0), (386308, 0), (386307, 3.0), (386306, .01), (386309, 0)][i]
    y = mixdown(.7, (hit(386203, .01, .05, 1.1, 'hp800 lp10000'), 0, .22), (hit(429130, .65, .2, 1.35 * p, 'hp180 lp5000'), .001, .16), (hit(a, t, .125, .8 * p, 'hp80 lp7500'), .006, 1.0), (weight(i, 1.0 * p, .32, i), .018, 1.0),
                (hit(400866, [0, 1.72, 3.5, 5.27, 7.12][i], .16, 1.25 * p, 'hp80 lp5000', .12), .019, .5), (hit(386182, .01, .1, .7 * p, 'hp200 lp8000'), .022, .4), (puff(.5, .85 * p, 'hp500 lp8000'), .03, .3), (loose(r, 1, .22), .1, .1), (hit(386208, .19, .1, .9, 'hp400 lp8000'), .27, .05))
    return loud(y, -10.5, 9)


@one('ready', 3)
def _(i, r):
    # the catch falls in behind the spring
    a, t = [(386203, .01), (386208, 1.5), (386206, .01)][i]
    return loud(mixdown(.2, (hit(a, t, .1, .8, 'hp250 lp7000 pk5000:-4:.8'), 0, .6), (hit(VISE, .18, .07, .5, 'hp200 lp4000'), .004, .4), (weight(i, 1.8, .06, 0), .004, .25)), -16)


@one('ratchet', 6)
def _(i, r):
    a, t = [(386208, 0), (386208, .19), (386208, 1.65), (386208, 3.03), (386208, 3.20), (386208, 4.55)][i]
    return loud(mixdown(.24, (hit(a, t, .12, .55, 'hp200 lp7000'), 0, .7), (shell(i, 1.4, .06), .001, .35), (weight(i, 1.6, .08, 0), 0, .3)), -15.5)


FORGE = [386119, 386122, 386117, 386119, 386122, 386117]


@one('clang', 6)
def _(i, r):
    # a hammer on hot iron on an anvil, slowed until it is as big as a clamp: loud and heavy, over in a second
    p = [.52, .47, .56, .43, .60, .50][i]
    y = mixdown(1.9, (hit(FORGE[i], .003, 1.5, p, 'hp70 lp9500', [1.1, 1.3, 1.0, 1.2, .9, 1.1][i]), 0, 1.25), (hit(FORGE[(i + 1) % 6], .003, .7, p * 1.7, 'hp300 lp9000', .4), .0005, .4), (hit(164562 if i % 2 else 164561, .16, .5, .5 + .03 * i, 'hp70 lp4000', .5), 0, .5),
                (hit(400866, [0, 1.72, 3.5, 5.27, 7.12, 1.72][i], .5, .8, 'hp60 lp1500'), 0, .5), (weight(i, .8, .35, i), 0, .5), (hit(386105, .003, 1.2, .40 + .02 * i, 'hp300 lp3500', .8), .001, .16),
                (hit(STEEL[i % 3], .01, .5, .75, 'hp500 lp7000'), .03, .13), (loose(r, .8, .3), .06, .1))
    return loud(tailed(y, 'giant', .045, 2.4), -10, 9)


@one('clamp_break', 3)
def _(i, r):
    p = [1, .92, 1.05][i]; y = blank(4.0); at = .42 * SR
    # it groans, gives, then the chain runs down
    g = part(399453, .3 + .5 * i, .3 + .5 * i + .44 * .62, .62 * p, 'hp90 lp4500'); g *= np.linspace(.15, 1, len(g)) ** 1.6
    put(y, g, 0, .34); put(y, hit(386195, .09, .3, .5, 'hp200 lp5000'), .16 * SR, .16)
    put(y, hit(FORGE[i], .003, 1.6, .38 * p, 'hp45 lp8000', 1.4), at, 1.0); put(y, hit(386218, .01, 1.0, .5 * p, 'hp150 lp8000'), at, .55)
    put(y, hit([400997, 401198, 400997][i], [8.8, 9.39, 13.56][i], 1.0, .6 * p, 'hp28 lp900'), at, 1.2); put(y, hit(388553, .02, 1.6, .7 * p, 'hp40 lp4000'), at, .7); put(y, weight(i, .7, .4, 1), at, .7)
    tt = .60; k = 0
    while tt < 2.5:      # links over the edge, faster than they can be told apart, then fewer
        v = np.exp(-(tt - .6) * .9) * r.uniform(.4, 1); a, t = [(386213, .01), (386172, .14), (386173, .25), (386213, .13), (386172, .29)][r.integers(5)]
        put(y, hit(a, t, .3, r.uniform(.42, .7) * p, 'hp160 lp6500'), tt * SR, .36 * v)
        if k % 3 == 0: put(y, weight(k, 1.3, .1, 0), tt * SR, .22 * v)
        tt += r.uniform(.035, .10) * (1 + .6 * (tt - .6)); k += 1
    put(y, hit(386215, .01, .8, .45 * p, 'hp90 lp6000'), 1.42 * SR, .4); put(y, hit(401198, 3.86, .6, .7 * p, 'hp35 lp1200'), 1.42 * SR, .7); put(y, loose(r, .7, .5), 1.5 * SR, .2)
    return loud(tailed(y, 'giant', .06, 4.3), -10, 9)


# ------------------------------------------------------------ magnet and rope

def coil(sec, f=100, seed=0):
    """A mains coil: hum of even harmonics with iron laminations buzzing in it."""
    t = T(sec); r = rng(seed); y = sum(a * np.sin(2 * np.pi * f * k * t + r.uniform(0, 6)) for k, a in ((1, 1), (2, .55), (3, .4), (4, .12), (5, .2), (6, .22), (8, .1), (11, .08)))
    return eq(np.tanh(y * 1.6) + .12 * noise(len(t), seed) * (.5 + .5 * np.sin(2 * np.pi * f * t)), 'hp70 lp3500')


@one('mag_on', 3)
def _(i, r):
    # the coil takes hold and a rim's weight of iron is pulled flat against the plate
    p = [1, .94, 1.05][i]; h = coil(.5, 100, i); h *= env(len(h), .02, .5)
    y = mixdown(.75, (hit(14222, [1.54, 2.93, 3.6][i], .14, .8 * p, 'hp50 lp4500'), .03, .7), (hit(BIGCASE, .03, .3, .95 * p, 'hp60 lp5000', .22), .03, .55), (weight(i, .9, .26, 0), .03, .7), (shell(i, .8 * p, .1), .031, .3), (h, 0, .10), (loose(r, 1, .14), .05, .06))
    return loud(y, -13)


@one('mag_off', 3)
def _(i, r):
    p = [1, 1.07, .94][i]; h = coil(.16, 100, 7 + i); h *= env(len(h), .002, .16)
    y = mixdown(.45, (h, 0, .10), (hit(386402, .18, .22, .85 * p, 'hp120 lp6000', .2), .012, .5), (shell(i + 1, 1.1 * p, .08), .013, .35), (weight(i, 1.3, .15, 1), .012, .55), (hit(418229, .41, .16, .9, 'hp200 lp6000'), .01, .2))
    return loud(y, -14.5)


@one('tether_out', 3)
def _(i, r):
    # a charge of air throws the hook, the cable pays out behind it
    p = [1, 1.07, .94][i]
    y = mixdown(.65, (hit(386182, .01, .1, .7 * p, 'hp90 lp8000'), 0, .9), (weight(i, 1.4, .12, 1), 0, .6), (puff(.2, .9 * p), .004, .4), (hit(386209, .01, .3, 2.6 * p, 'hp700 lp9000'), .02, .16), (hit(386173, .04, .36, 1.7 * p, 'hp500 lp8000'), .04, .22), (hit(386172, .01, .3, 1.9 * p, 'hp500 lp8000'), .16, .14))
    return loud(y, -13)


@one('tether_hit', 3)
def _(i, r):
    p = [1, .92, 1.06][i]
    y = mixdown(.8, (hit(386111 if i != 1 else 386114, .003, .35, .6 * p, 'hp180 lp7000', .3), 0, .4), (shell(i, .9 * p, .16), 0, .6), (weight(i, 1.1, .3, 0), 0, .7), (hit(386203, .01, .08, .9 * p, 'hp400 lp8000'), .035, .3), (hit(340534, .13, .2, .7 * p, 'hp300 lp7000'), .05, .18))
    return loud(y, -12)


@one('tether_off', 3)
def _(i, r):
    p = [1, 1.08, .93][i]
    y = mixdown(.5, (hit(386208, [.19, 1.65, 3.2][i], .1, .75 * p, 'hp250 lp8000'), 0, .5), (shell(i, 1.3 * p, .07), .001, .35), (weight(i, 1.7, .09, 0), 0, .3), (hit(386173, .25, .3, 1.8 * p, 'hp600 lp8000'), .02, .2))
    return loud(y, -14)


# ------------------------------------------------------------ mites, and being hurt

@one('mite_hit', 4)
def _(i, r):
    # a tin thing the size of a dog runs into Burr's shell
    p = [1, 1.1, .92, 1.04][i]
    y = mixdown(.5, (hit(386402, .18, .22, 1.25 * p, 'hp160 lp8000', .2), 0, .6), (shell(i, 1.0 * p, .13), 0, .65), (weight(i, 1.1, .26, i), 0, .7), (hit(386214, .01, .25, .8 * p, 'hp500 lp8000'), .004, .22), (loose(r, 1.3, .35), .03, .2))
    return loud(y, -11.5)


@one('mite_die', 4)
def _(i, r):
    # kicked in: the case folds, the works come out and scatter
    p = [1, 1.09, .9, 1.04][i]; y = blank(1.3)
    put(y, hit(386402, .18, .3, .95 * p, 'hp110 lp8000', .3), 0, .7); put(y, hit(386218, .01, .5, .8 * p, 'hp300 lp9000'), 0, .5); put(y, hit(386404, .03, .3, 1.3 * p, 'hp70 lp6000', .25), 0, .6); put(y, weight(i, .95, .26, i), 0, .9)
    put(y, puff(.2, 1.2), .02 * SR, .2)
    for k in range(9): put(y, hit(*[(386214, .01), (386208, .19), (386213, .13), (340534, .13)][r.integers(4)], .14, r.uniform(.9, 1.5), 'hp600 lp9000'), (.09 + .7 * r.random() ** 1.5) * SR, r.uniform(.08, .26))
    put(y, loose(r, 1.1, .5), .1 * SR, .34); put(y, loose(r, 1.3, .4), .3 * SR, .2)
    return loud(y, -11, 9)


@one('hurt', 4)
def _(i, r):
    p = [1, .93, 1.06, .97][i]
    y = mixdown(.8, (hit([400997, 401198, 400997, 401198][i], [3.13, 3.86, 6.03, 11.24][i], .4, .95 * p, 'hp50 lp900'), 0, .7), (hit(BIGCASE, .03, .36, .85 * p, 'hp60 lp7000', .3), 0, .6), (shell(i, .8 * p, .2), 0, .95), (hit(STEEL[i % 3], .01, .4, .7 * p, 'hp350 lp7500'), .006, .3),
                (hit(429130, .28, .3, 1.2 * p, 'hp250 lp5000'), .03, .1), (loose(r, .9, .55), .04, .34))
    return loud(y, -10.5, 9)


# ------------------------------------------------------------ very big things

@one('footfall', 6)
def _(i, r):
    # a pile driver across the town, slowed to a leg's weight; the plate under it; earth pushed aside, stones running after
    p = [1, .92, 1.06, .86, .97, 1.02][i]; y = blank(3.4)
    put(y, hit([400997, 401198, 400997, 401198, 400997, 401198][i], [8.8, 9.39, 13.56, 7.55, 3.13, 2.01][i], 1.7, .36 * p, 'hp22 lp600'), 0, 1.7)
    put(y, hit(400866, [0, 1.72, 3.5, 5.27, 7.12, 3.5][i], .9, .42 * p, 'hp30 lp1500'), .003 * SR, .7)
    put(y, hit(412401, [2.13, 4.24, 6.34, 8.45, 10.55, 4.24][i], 2.4, .42 * p, 'hp70 lp4500 pk330:-3:1', 2.0), 0, .42); put(y, hit(388553, .02, 1.8, .5 * p, 'hp35 lp3500'), 0, .6)
    put(y, hit(400997, [3.32, 6.18, 11.23, 13.71, 3.49, 6.18][i], 1.2, .4 * p, 'hp25 lp400'), .26 * SR, .55)      # the weight comes over it
    for k in range(26):
        at = .04 + 1.9 * r.random() ** 1.7; put(y, hit(401346, CRUNCH[r.integers(21)], .5, r.uniform(.3, .6), 'hp80 lp5000'), at * SR, .30 * r.uniform(.3, 1) * np.exp(-at * 1.1))
    for k in range(8): at = .3 + 1.5 * r.random(); put(y, hit(398778, [.81, 1.45, 2.55, 3.18, 3.64, 4.26][r.integers(6)], .5, r.uniform(.5, .8), 'hp300 lp6000'), at * SR, .16 * np.exp(-at))
    return loud(tailed(y, 'giant', .05, 3.6), -9.5, 9)


# ------------------------------------------------------------ the jets

@one('thrust', 3)
def _(i, r):
    # two small nozzles catch, one just after the other
    p = [1.25, 1.35, 1.15][i]; a, b = [(386163, 386385), (386162, 386385), (386165, 386379)][i]
    y = mixdown(.58, (hit(a, .01, .34, p, 'hp60 lp6000'), 0, .9), (hit(b, .02, .34, p * .95, 'hp80 lp7000'), .045, .7), (hit(386165, .01, .3, p * 1.25, 'hp90 lp6000'), .045, .4))
    t = np.arange(len(y)) / SR; h = cloud(len(y), [(182359, 6, 11), (388568, .1, 3.6)], 900 + i, .2, .9, 'hp900 lp9000')
    return loud(y + h * .10 * (1 - np.exp(-t / .03)) * np.clip((.56 - t) / .4, 0, 1) ** 1.5, -13)


@loop('glide', 8)
def _(n):
    # two jets, a little apart and never quite steady, and the air going by
    j = [norm(cloud(n, [(386384, .08, .8), (387924, 0, 8)], 910 + k, .3, 1.5 + .2 * k, 'hp130 lp7000 pk420:3:.7'), 0) * (.88 + .24 * slow(n, 912 + k, 7)) for k in range(2)]
    h = norm(cloud(n, [(182359, 6, 11)], 914, .5, .8, 'hp1200 lp9500'), 0)
    a = np.stack([norm(cloud(n, [(182359, 0, 4), (387924, 0, 8)], 915 + k, .7, 1.25, 'hp350 lp4200 pk1100:4:.6'), 0) for k in range(2)]) * (.75 + .5 * slow(n, 918, .8, 2))
    low = norm(cloud(n, [(387924, 0, 8)], 917, .5, .9, 'hp45 lp220'), 0)
    return np.stack([j[0] + .45 * j[1], j[1] + .45 * j[0]]) * .5 + h * .16 + a * .5 + low * .3


# ------------------------------------------------------------ rolling

def turns(n, srcs, k, seed, g=.5, jit=.03):
    """Something that comes round k times in the loop."""
    y = np.zeros(n); r = rng(seed)
    for j in range(k): put(y, srcs[r.integers(len(srcs))], (j + r.normal() * jit) * n / k, g * r.uniform(.5, 1), True)
    return y


@loop('roll_dirt', 6)
def _(n):
    # an iron rim with a rubber tread over earth: a rumble, and hundreds of small stones pressed under it
    low = norm(cloud(n, [(187304, 0, 10)], 81, .5, .9, 'hp45 lp320'), 0)
    st = norm(even(cloud(n, [(401346, 0, 10.3)], 82, .16, .95, 'hp220 lp8000 pk3000:-2:.7', .15, 9), .05, .6), 0); so = norm(cloud(n, [(319224, 0, 11), (398778, 0, 8)], 83, .2, .8, 'hp90 lp3000', .15, 7), 0)
    bump = turns(n, [weight(i, 1.0, .12, i) for i in range(6)], 13, 84, .8, .25)
    return even(low * .75 + st * .40 + so * .45, .25, .5) + bump * .9


@loop('roll_metal', 6)
def _(n):
    # on a giant's plates: an underground train's rumble, a hard wheel, and a seam now and then
    low = norm(cloud(n, [(187304, 0, 10)], 85, .6, 1.0, 'hp50 lp900'), 0); wh = norm(even(cloud(n, [(353955, 0, 7)], 86, .3, .62, 'hp120 lp4500', .06, 6), .06, .6), 0)
    ring = norm(cloud(n, [(50724, 0, 3.6)], 87, .4, .8, 'hp120 lp2500', .1, 6), 0)
    t = turns(n, [hit(421134, .01, .16, .9, 'hp90 lp5000', .14), hit(421147, .03, .16, .85, 'hp90 lp5000', .14), shell(0, .8, .1), shell(3, .8, .1)], 21, 88, .8, .12)
    return low * .6 + wh * .42 + ring * .30 + t * .7


@loop('roll_mag', 6)
def _(n):
    # the same plates, held on by a coil: hum, laminations, iron pressed to iron
    t = np.arange(n) / n; c = 6 * 74      # 74 Hz: a D, as the music has it
    r = rng(90); y = sum(a * np.sin(2 * np.pi * c * k * t + r.uniform(0, 6)) for k, a in ((1, 1), (2, .8), (3, .35), (4, .45), (5, .12), (6, .3), (8, .16), (10, .1), (12, .08), (16, .05)))
    y = np.tanh(norm(y, -3) * 1.5); bz = ceq(noise(n, 90, 0), 'hp700 lp4500') * np.clip(np.sin(2 * np.pi * c * 2 * t), 0, 1) ** 4
    m = norm(cloud(n, [(187304, 0, 10), (50724, 0, 3.6)], 91, .4, 1.1, 'hp80 lp2600', .08, 6), 0); wh = norm(cloud(n, [(353955, 0, 7)], 92, .25, .8, 'hp300 lp5000', .06, 6), 0)
    return norm(y, 0) * .42 * (.9 + .2 * slow(n, 93, 3)) + norm(bz, 0) * .13 + m * .6 + wh * .25 + turns(n, [shell(i, 1, .07) for i in range(4)], 24, 94, .5, .06)


@loop('brake', 3)
def _(n):
    # rubber and iron held against the turn: the drum judders, the rim scrapes, a low squeal comes and goes
    t = np.arange(n) / n; dr = norm(cloud(n, [(131171, .2, 3.2)], 141, .4, .85, 'hp55 lp2500', .03), 0)
    sc = norm(cloud(n, [(340608, .3, 2.6), (340606, 0, 1.2)], 142, .35, .42, 'hp180 lp6000 pk3500:-3:.8', .08), 0); sq = norm(cloud(n, [(267904, .1, 1)], 143, .5, .42, 'hp350 lp3500', .02), 0); tr = norm(cloud(n, [(187313, 2, 12)], 144, .6, .35, 'bp1500:.7', .02), 0)
    jud = 1 + .28 * np.sin(2 * np.pi * 57 * t + 1.5 * np.sin(2 * np.pi * 2 * t))
    return (dr * .55 + sc * .5) * jud + sq * .72 * (.6 + .8 * slow(n, 145, 2)) + tr * .12


@loop('tether_reel', 3)
def _(n):
    # a drum winding cable, tooth by tooth
    x = np.zeros(n); r = rng(131); c = [hit(386208, a, .1, .9, 'hp250 lp8000 pk5000:-5:.8') for a in (.0, .19, 1.65, 3.03, 3.20, 4.55)] + [shell(i, 1.6, .05) for i in range(4)]
    for k in range(60): put(x, c[k % 6] * .6 + np.pad(c[6 + k % 4], (0, max(0, len(c[k % 6]) - len(c[6 + k % 4]))))[:len(c[k % 6])] * .5, k * n / 60 + r.normal() * 60, r.uniform(.6, 1), True)
    m = norm(cloud(n, [(395042, 0, 6.8)], 133, .3, 1.2, 'hp120 lp5000'), 0); ch = norm(cloud(n, [(386173, 0, .75), (386172, 0, .75)], 134, .2, .9, 'hp300 lp7000'), 0)
    return norm(x, 0) * .6 + m * .35 + ch * .25


# ------------------------------------------------------------ a giant's works

@loop('engine', 12)
def _(n):
    # one slow turn is 3 s. An old crank machine, four turns, slowed; a belt hammer far inside; the hull humming with it
    x = rec(395042); x = signal.resample(x[:int(6.72 * SR)], n); m = int(.05 * SR); x[:m] *= np.linspace(0, 1, m); x[-m:] *= np.linspace(1, 0, m)
    crank = norm(ceq(x, 'hp50 lp3500'), 0); b = rec(386377); q = np.zeros(n)
    for k in range(16): put(q, hit(386377, [.41, .78, 1.14, 1.51, 1.87, 2.23, 2.60][k % 7], .7, .42, 'hp35 lp3000'), k * n / 16, 1 if k % 4 else 1.5, True)
    e = np.zeros(n)
    for k in range(8): put(e, hit(388553 if k % 2 else 388552, .02, 1.4, .42 + .02 * (k % 3), 'hp30 lp2000'), k * n / 8, 1 if k % 2 == 0 else .55, True); put(e, hit(401198, [2.01, 3.86, 5.69, 9.39][k % 4], .8, .5, 'hp28 lp500'), k * n / 8, .9 if k % 2 == 0 else .5, True)
    t = np.arange(n) / SR; low = norm(cloud(n, [(187304, 0, 10)], 101, 1.2, .5, 'hp36 lp300'), 0) * (.7 + .3 * np.sin(2 * np.pi * t / 3))
    hum = sum(np.sin(2 * np.pi * 36.75 * k * t + k) / k ** .9 for k in range(1, 9)); y = low * .42 + norm(hum, 0) * .14 + crank * .30 + norm(q, 0) * .22 + norm(e, 0) * .5
    return y + fold(verb_mono(y, 'iron'), n) * .10


@loop('steam', 6)
def _(n):
    x = norm(cloud(n, [(182359, 5, 11), (388568, .1, 3.6)], 111, .6, .85, 'hp250 lp9000 pk5000:-3:.8'), 0) * (.8 + .4 * slow(n, 112, 1.2))
    return x + norm(cloud(n, [(387924, 0, 8)], 113, .5, .8, 'hp60 lp500'), 0) * .35 * (.6 + .7 * slow(n, 114, 3))
