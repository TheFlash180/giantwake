#!/usr/bin/env python3
"""The score of Giantwake.

    python3 tools/make_music.py            every piece (a few minutes; stems are cached)
    python3 tools/make_music.py marrow     one piece
    python3 tools/make_music.py check      read the score for wrong notes, without playing it
    python3 tools/make_music.py list       only rewrite list.json

One tune runs through everything: eight notes, F# A E' | D' B A | F# E. It starts on the third, throws itself up to
the ninth and settles by steps without ever quite landing, so it can sit on D (home), B minor (alone), E dorian
(growing), A (wind), G lydian (sun) and F# minor (snow) with not one note changed. The answering phrase is the one
that lands, on D. All pieces keep to the same seven notes, so any two can cross-fade.

Needs fluidsynth and fluid-soundfont-gm (MIT) besides numpy, scipy, numba and ffmpeg.
"""
import sys
from score_kit import *

# ------------------------------------------------------------ the material

T1 = 'F#4:3 A4:1 | E5:4 | D5:1.5 B4:.5 A4:2 | F#4:1 E4:3'                       # the call
T2 = 'F#4:3 A4:1 | E5:2 F#5:2 | D5:1.5 E5:.5 B4:2 | A4:1 D5:3'                  # the answer, which lands
TB = ('G4:2 B4:2 | D5:3 C#5:1 | B4:1.5 C#5:.5 A4:2 | F#4:4 | '
      'G4:2 B4:2 | E5:2 G5:2 | F#5:1.5 E5:.5 D5:1 B4:1 | D5:2 C#5:2')           # the climb between
W1 = 'F#4:2 A4:1 | E5:3 | D5:1.5 B4:.5 A4:1 | F#4:1 E4:2'                       # as a waltz
W2 = 'F#4:2 A4:1 | E5:1.5 F#5:1.5 | D5:1 E5:.5 B4:1.5 | A4:1 D5:2'
WB = ('G4:2 B4:1 | D5:2 C#5:1 | B4:1 C#5:.5 A4:1.5 | F#4:3 | G4:2 B4:1 | E5:2 G5:1 | F#5:1 E5:.5 D5:.5 B4:1 | D5:1.5 C#5:1.5')
J1 = 'F#4:4 A4:2 | E5:6 | D5:2 B4:1 A4:3 | F#4:2 E4:4'                          # in six-eight
J2 = 'F#4:4 A4:2 | E5:3 F#5:3 | D5:2 E5:1 B4:3 | A4:2 D5:4'
JB = ('G4:3 B4:3 | D5:5 C#5:1 | B4:2 C#5:1 A4:3 | F#4:6 | G4:3 B4:3 | E5:3 G5:3 | F#5:2 E5:1 D5:2 B4:1 | D5:3 C#5:3')
H1 = 'D A/C# Bm7 Gmaj7'
H2 = 'D/F# Bm7 Gmaj7 Asus4:.25 D:.75'
HB = 'Em7 Bm7 A/C# D/F# Em9 A7 Bm7 Asus4:.5 A:.5'
M1 = 'Bm7 A/C# Gmaj9 Em9'            # the same tune, alone
M2 = 'Bm7 F#m7/A Gmaj7 A:.25 Bm7:.75'

SCORE = {}


def piece(name, bpm, bpb, bars, loop=True, tail=0, **kw):
    def d(fn): SCORE[name] = (bpm, bpb, bars, loop, tail, fn, kw); return fn
    return d


def melb(txt, bar, bpb=4, **k):
    return mel(txt, at=bar * bpb, **k)


def octave(notes, v=.8):
    return notes + tr(notes, 12, v=v)


def orch(s, ch, vol=-6, lo=48, hi=77, layer='a', expr=None, seed=3, top=None, alive=.6, inst='strings', low=True, v=.6):
    """A string section: four real voices and the basses under them, with our own ensemble smeared behind."""
    P = parts(ch, 4, lo, hi, top, v, seed, alive)
    for i, (line, pan) in enumerate(zip(P, (.35, .15, -.2, -.45))):
        s.add(inst, line, vol - 4.5 + (1.0 if i == 3 else 0), pan, expr, layer, leg=1.03)
    s.pad([n for l in P for n in l], 'strings', vol - 5, 0, expr, layer, spec='hp120 pk320:-4:.8 lp6500')
    if low:
        b = bass(ch, 36, v)
        s.add('basses', tr(b, -12) if min(n[2] for n in b) >= 40 else b, vol - 3, .3, expr, layer)
        s.add('strings', b, vol - 5, .3, expr, layer, spec='lp1500')
    return P


# ------------------------------------------------------------ the valley

BONES_G = ('D A/C# Bm7 Gmaj7 D/F# Bm7 Gmaj7 Asus4:.5 A:.5 | Em9:2 Bm7:2 | ' + H1 + ' ' + H2 + ' | ' + HB +
           ' | Bm7 Gmaj7 D/F# A | Bm7 Gmaj7 Em9 Asus4 | Dadd9 G/D Dadd9 A7sus4')
BONES_S = ('Bm7 F#m7/A Gmaj7 Em9 Bm/D F#m7 Gmaj7 Em9 | Em9:2 Bm7:2 | Bm7 A/C# Gmaj9 Em9 Bm7 F#m7/A Gmaj7 Bm7 | Em7 Bm7 F#m7/A Bm/D Em9 Gmaj7 Bm7 F#m7'
           ' | Bm7 Gmaj7 Bm/D F#m7 | Bm7 Gmaj7 Em9 F#m7 | Bm7 G/D Bm7 F#m7')


@piece('valley_still', 60, 4, 40, lufs=-20.5)
def _(s):
    ch = prog(BONES_S, 4)
    # one piano in a very big room, playing as little as it can
    p = [n for t in (
        mel('F#4:3 A4:1 | E5:7 -:1 | F#4:1 E4:5 -:2', 0, v=.42),
        mel('D5:1.5 B4:.5 A4:6 | -:2 F#4:1 E4:5', 18, v=.36),
        mel('B4:1 D5:3 | -:4 | A4:1 B4:7', 34, v=.33),
        mel('F#4:3 A4:1 | E5:4 | D5:1.5 B4:.5 A4:2 | F#4:1 E4:3', 48, v=.46),
        mel('F#4:3 A4:1 | E5:4 | -:4 | D5:1 B4:7', 64, v=.42),
        mel('G4:2 B4:2 | D5:3 C#5:1 | A4:8', 80, v=.44), mel('G4:2 B4:2 | E5:2 G5:2 | F#5:6 -:2', 96, v=.46),
        mel('F#4:3 A4:1 | E5:7 -:1 | F#4:1 E4:3', 114, v=.36), mel('D5:1.5 B4:.5 A4:6', 132, v=.32), mel('F#5:1 E5:7', 146, v=.26)) for n in t]
    s.add('piano', p, 0, -.05)
    low = [(b, L * 1.0, pcs, v) for b, L, pcs, v in [(b, L, bass([(b, L, n)], 35)[0][2], .34) for b, L, n in ch] if int(b) % 8 == 0]
    s.add('piano', low + [(b + .02, d, p + 12, v * .6) for b, d, p, v in low if b % 16 == 0], -6, .05)
    # wind-thin strings: only fifths and seconds, thirds left out
    thin = []
    for b, L, n in ch:
        pcs, bs, th = chord(n)
        k = [x for x in range(62, 84) if x % 12 in pcs and x % 12 != th]
        thin += [(b, L, k[0], .4), (b, L, k[1], .35)]
    e = [(0, .25), (12, .7), (26, .3), (40, .65), (48, .3), (72, .75), (96, 1), (112, .5), (128, .7), (144, .3), (160, .25)]
    s.pad(thin, 'air', -9, 0, e, att=2.6, rel=3.5, val=.6)
    s.pad([(b, L, bass([(b, L, n)], 38)[0][2], .5) for b, L, n in ch], 'warm', -8, 0, e, att=2.5, rel=3)
    # a cello, far off, that knows the end of the tune
    s.add('cello', mel('D4:3 C#4:1 | B3:6 -:2', 40, v=.4) + mel('F#3:3 A3:1 | E4:6 F#4:2 | D4:8', 100, v=.45) + mel('B3:4 A3:2 F#3:6', 148, v=.35), -5, .35, spec='lp2600', wet=1.5)
    s.pad(mel('D4:3 C#4:1 | B3:6 -:2', 40) + mel('F#3:3 A3:1 | E4:6 F#4:2 | D4:8', 100) + mel('B3:4 A3:2 F#3:6', 148), 'strings', -10, .3, att=.5, rel=1.5)
    s.add('horn', mel('F#3:3 A3:1 | E4:8', 72, v=.3), -9, -.4, spec='lp1100', wet=2)
    # something metal, once in a while, touched by the wind
    for k, (b, m) in enumerate([(14, 93), (29.5, 90), (45, 97), (61.5, 88), (79, 93), (94.5, 98), (112, 90), (129, 93), (143.3, 85), (155, 97)]):
        s.fx(modal(midi_hz(m - 12), GLASS, 4, k, .002), b, -37, [-.6, .5, .2, -.3, .7][k % 5], val=1.6)


@piece('valley_green', 60, 4, 40, lufs=-17)
def _(s):
    ch = prog(BONES_G, 4)
    e = [(0, .45), (28, .7), (32, .5), (48, .6), (64, .8), (80, .7), (100, 1), (110, .95), (116, .7), (140, .55), (160, .45)]
    orch(s, ch, -6, expr=e, seed=11, alive=.8)
    h = arp(ch, [0, 2, 3, 4, 5, 4, 3, 2], .5, 45, 6, .5, accent=[1, .7, .75, .7, .9, .7, .75, .65], skip=.06, seed=2)
    s.add('harp', cut(h, 0, 32) + cut(h, 48, 144) + cut(arp(ch, [0, 2, 4, 5], 1, 45, 6, .4), 32, 48) + cut(arp(ch, [0, 2, 4, 5], 1, 45, 6, .4), 144, 160), -5, .3)
    s.add('flute', mel(T1, 0, tr=12, v=.6) + mel('F#5:3 A5:1 | E6:2 F#6:2 | D6:1.5 E6:.5 B5:2 | A5:3', 16, v=.62), -1, -.2)
    s.add('clar', mel('-:2 A4:1 B4:1 | C#5:3 B4:1 | F#4:2 G4:2 | B4:4', 16, v=.5) + mel('G4:1 A4:.5 B4:.5 D5:2 | F#5:3 E5:1 | D5:1.5 C#5:.5 B4:2 | A4:3', 32, v=.55), -4, .25)
    s.add('piano2', mel(T1, 48, v=.55) + mel(T2, 64, v=.6) + tr(mel(T1, 48, v=.4), 12) + tr(mel(T2, 64, v=.4), 12), -4, 0)
    s.add('violin', mel(T1, 48, v=.6) + mel(T2, 64, v=.68), -2, -.3)
    s.add('horn', mel('D4:3 F#4:1 | A4:4 | -:2 F#4:2 | B3:1 D4:3', 48, v=.5) + mel('A3:3 D4:1 | F#4:4 | G4:2 F#4:2 | E4:1 F#4:3', 64, v=.55) + mel('A4:3 G4:1 | F#4:4 | E4:4', 90, v=.6), -4, .3)
    # the climb: everyone
    s.add('strings', octave(mel(TB, 80, v=.7), .7), 2, -.25)
    s.add('oboe', mel(TB, 80, tr=0, v=.55), -3, .1)
    s.add('cello', mel('B3:2 D4:2 | F#4:3 E4:1 | C#4:4 | A3:3 F#3:1 | G3:2 B3:2 | C#4:2 E4:2 | D4:2 F#4:2 | E4:4', 80, v=.6), -3, .4)
    s.add('flute', mel('F#5:3 A5:1 | E6:4 | D6:1.5 B5:.5 A5:2 | C#6:4', 112, v=.55) + mel('F#5:1 A5:1 E5:6', 146, v=.4), -2, -.2)
    s.add('cello', mel('F#3:3 A3:1 | E4:4 | D4:1.5 B3:.5 A3:2 | F#3:1 E3:3', 128, v=.55), -2, .35)
    s.add('pizz', [(b, .5, p, v) for b, d, p, v in bass(ch, 38, .55, [(0, 1, 1), (2, 1, .6)]) if 48 <= b < 144], -8, .2)
    s.add('celesta', cut(arp(ch, [3, 5, 4], 1.5, 74, 6, .35, seed=4), 64, 144), -13, .5)
    s.add('glock', [(b, 2, m, .3) for b, m in ((52, 88), (68, 90), (80, 86), (100, 91), (112, 93))], -16, -.4)


# ------------------------------------------------------------ title

@piece('menu', 72, 4, 32, lufs=-17.5)
def _(s):
    ch = prog('Bm7:2 Gmaj7 Asus4 | ' + M1 + ' ' + H2 + ' | ' + HB + ' | ' + H1 + ' D/F# Bm7 Gmaj7 Em9 | Bm7 Gmaj7 Em9 A7sus4', 4)
    e = [(0, .25), (16, .45), (32, .6), (48, .65), (72, 1), (80, 1), (100, .9), (112, .5), (128, .25)]
    orch(s, ch, -7, expr=e, seed=5, alive=.7)
    s.pad([(b, L, chord(n)[1] + (36 if chord(n)[1] > 3 else 48), .6) for b, L, n in ch], 'ohh' if 0 else 'oo', -10, 0, e, att=2, rel=2.5)
    s.add('piano', mel('F#4:1 A4:7', 2, v=.45) + mel('F#4:1 A4:1 E5:6', 10, v=.45), -2, 0)
    s.add('piano', mel(T1, 16, v=.55) + mel(T2, 32, v=.6), 0, 0)
    s.add('piano', bass(cut(ch, 16, 48), 35, .4), -8, 0)
    s.add('cello', mel('-:4 | C#4:3 A3:1 | B3:4 | G3:2 B3:2 | A3:3 F#3:1 | B3:2 D4:2 | G4:2 F#4:2 | E4:1 F#4:3', 16, v=.5), -3, .35)
    s.add('harp', cut(arp(ch, [0, 2, 3, 4, 5, 4, 3, 2], .5, 45, 6, .45, accent=[1, .7, .75, .7, .9, .7, .75, .65], seed=7), 32, 112), -7, .35)
    s.add('strings', mel(TB, 48, v=.65) + tr(mel(TB, 48, v=.5), 12)[8:], -1, -.3)
    s.add('horn', mel('B3:4 | F#4:3 E4:1 | E4:4 | D4:2 A3:2 | B3:2 D4:2 | C#4:2 E4:2 | F#4:4 | E4:4', 48, v=.55), -4, .3)
    # the call itself, from the horns, across the whole width of the title
    s.add('horn', mel(T1, 80, v=.75) + mel('F#4:3 A4:1 | E5:2 F#5:2 | D5:1.5 E5:.5 B4:2 | A4:1 B4:3', 96, v=.7), 0, -.1)
    s.add('strings', tr(mel(T1, 80, v=.5), 12) + mel('A5:3 B5:1 | B5:2 A5:2 | F#5:2 G5:2 | F#5:1 G5:3', 96, v=.5), -5, -.4)
    s.add('timp', [(80, 1, 38, .6), (84, 1, 45, .35), (92, 1, 43, .4), (96, 1, 42, .45), (79, .5, 45, .3), (79.5, .5, 45, .4)], -10, .1)
    s.add('piano', mel('F#5:1 A5:1 E6:6', 114, v=.3) + mel('D5:1 B4:1 A4:5', 121, v=.3), -5, .1)
    s.fx(verb(thump_(41, 2.2), 'giant')[:, :6 * SR], 80, -22)


def thump_(m, L):
    t = T(L); f = midi_hz(m); return np.sin(2 * np.pi * np.cumsum(f * (1 + 1.4 * np.exp(-t / .05))) / SR) * np.exp(-6.91 * t / L) * (1 - np.exp(-t / .004))


# ------------------------------------------------------------ night

@piece('night', 63, 3, 42, lufs=-21)
def _(s):
    N = 'Gmaj9 D/F# Em9 Bm7'
    ch = prog(N + ' | Gmaj9 D/F# Em9 A7sus4 Gmaj7 F#m7 Em9 D | Gmaj9 A/G Bm7 F#m7 Gmaj9 D/F# Em7 A7sus4 | Em7 Bm7 A/C# D/F# Em9 A7 Bm7 A | Gmaj9 D/F# Em9 Bm7 Gmaj7 A/G D/F# Gmaj9 | Em9 D/F# Gmaj9 Gmaj9 Em9 A7sus4', 3)
    e = [(0, .4), (12, .6), (36, .7), (60, .7), (75, 1), (84, .75), (108, .5), (126, .4)]
    P = parts(ch, 4, 50, 74, None, .4, 8, .6)
    s.pad([n for l in P for n in l], 'warm', -5, 0, e, att=1.6, rel=2.4)
    s.pad([n for l in P[1:] for n in l], 'strings', -11, 0, e, att=2, rel=2.4, spec='hp200 lp3500')
    for l, p in zip(P, (.4, .2, -.2, -.4)): s.add('slow', l, -13, p, e, spec='lp3500')
    s.add('harp', arp(ch, [0, 2, 4, 5, 4, 2], .5, 43, 6, .36, accent=[1, .7, .8, .85, .7, .6], skip=.1, seed=5), -4, .3, spec='lp4500')
    s.add('box', tr(mel(W1, 12, v=.45), 12) + tr(mel(W2, 24, v=.45), 12) + tr(mel('F#4:2 A4:1 | E5:3 | D5:1 B4:.5 A4:1.5 | F#4:1 E4:5', 84, v=.4), 12) + mel('F#6:1 E6:2', 117, v=.25), -3, -.1, spec='lp5000')
    s.add('celesta', tr(mel(W1, 12, v=.3), 12) + tr(mel(W1, 84, v=.3), 24), -9, .2)
    s.add('clar', mel(W1, 36, v=.5) + mel(W2, 48, v=.5) + mel('B4:2 D5:1 | C#5:3 | A4:2 F#4:1 | B4:3', 96, v=.42), -1, .15, spec='lp3500')
    s.add('cello', mel('B3:3 | C#4:3 | D4:2 C#4:1 | A3:3 | B3:3 | A3:3 | G3:2 B3:1 | A3:3', 36, v=.4) + mel(WB, 60, tr=-12, v=.5), -3, .35, spec='lp3000')
    s.add('ocarina', mel(WB, 60, v=.45), -5, -.3, spec='lp3500')
    for k, b in enumerate((5, 20, 33, 47, 58, 71, 83, 98, 110, 122)):
        s.fx(modal(midi_hz([90, 93, 86, 97, 88][k % 5] - 12), GLASS, 3.5, k, .002), b, -40, [-.7, .6, -.2, .4, 0][k % 5], val=1.4)


# ------------------------------------------------------------ Marrow: low strings and harp

SPINE = 'B2:1.5 C#3:.5 D3:2 | F#3:3 E3:1 | D3:1.5 C#3:.5 A2:2 | B2:4'
CH_M = ('Bm:2 Gmaj7:2 Em9:2 F#m7:2 | ' + M1 + ' ' + M2 + ' | Em9 A7sus4 D/F# Gmaj7 Em9 F#m7 Gmaj9 Asus4:.5 A:.5 | ' + H1 + ' ' + H2 + ' | Bm7:2 Gmaj7 Em9 Bm7 Gmaj7 Em9 F#m7')


@piece('marrow', 84, 4, 40, lufs={'a': -17.5, 'b': -17})
def _(s):
    ch = prog(CH_M, 4)
    e = [(0, .4), (32, .55), (56, .7), (64, .6), (96, .9), (104, 1), (124, .9), (132, .6), (160, .4)]
    orch(s, ch, -7, lo=45, hi=72, expr=e, seed=21, alive=.7)
    s.add('cello', mel(SPINE, 0, v=.6) + mel('G2:1.5 A2:.5 B2:2 | D3:3 C#3:1 | B2:1.5 C#3:.5 E3:2 | F#3:4', 16, v=.62), 0, .3)
    s.pad(mel(SPINE, 0) + mel('G2:1.5 A2:.5 B2:2 | D3:3 C#3:1 | B2:1.5 C#3:.5 E3:2 | F#3:4', 16), 'strings', -6, .3, att=.4, rel=1)
    # harp: water finding its way down a long back
    h = arp(ch, [0, 2, 4, 3, 5, 4, 3, 2], .5, 47, 7, .5, accent=[1, .65, .75, .65, .9, .65, .7, .6], seed=9)
    s.add('harp', cut(h, 8, 160), -4, -.3)
    s.add('horn', mel(T1, 32, v=.5) + mel('F#4:3 A4:1 | E5:2 F#5:2 | D5:1.5 E5:.5 B4:2 | A4:1 B4:3', 48, v=.55), -1, -.25)
    s.add('cello', mel('-:2 F#3:2 | E3:3 C#3:1 | D3:4 | E3:2 G3:2 | F#3:4 | C#4:2 A3:2 | B3:3 G3:1 | A3:1 F#3:3', 32, v=.5), -3, .35)
    s.add('viola', mel('G3:1.5 A3:.5 B3:2 | D4:3 C#4:1 | A3:1.5 B3:.5 D4:2 | F#4:4 | G4:1.5 F#4:.5 E4:2 | A4:3 F#4:1 | B4:1.5 A4:.5 F#4:2 | E4:4', 64, v=.6), -2, 0)
    s.add('clar', mel('-:4 | E4:1.5 F#4:.5 G4:2 | -:4 | B4:1.5 A4:.5 F#4:2 | -:4 | C#5:1.5 B4:.5 A4:2 | D5:4 | D5:2 C#5:2', 64, v=.45), -6, .3)
    s.add('cello', tr(mel(T1, 96, v=.72), -12) + tr(mel(T2, 112, v=.76), -12), 3, .25)
    s.add('strings', mel(T1, 96, v=.55) + mel(T2, 112, v=.6), 0, -.3)
    s.add('horn', mel('-:4 | C#4:3 E4:1 | D4:4 | B3:2 D4:2 | A3:3 F#4:1 | F#4:2 A4:2 | G4:3 F#4:1 | E4:1 F#4:3', 96, v=.5), -5, -.4)
    s.add('cello', mel('F#3:3 A3:1 | E4:4 | D4:1.5 B3:.5 A3:2 | F#3:1 E3:3', 132, v=.5) + mel('D3:1.5 C#3:.5 A2:2 | C#3:4', 152, v=.45), 0, .3)
    s.add('harp', mel('B4:.5 D5:.5 F#5:.5 A5:.5 B5:2 | -:4 | B5:.5 F#5:.5 D5:.5 B4:.5 F#4:2', 128, v=.4) , -8, -.3)
    s.drum([(b, 1, 0, .5 if b % 8 else .7) for b in range(0, 160, 4)], 'heart', -11, 0)

    # layer b: she is awake and walking. Six feet: three and three across the bar
    lo = arp(ch, [0, 0, 1, 0, 0, 2, 1, 0], .5, 35, 4, .62, dur=.34, accent=[1.2, .7, .8, 1.1, .7, .9, 1, .7])
    lo = [(b, d, p if p < 52 else p - 12, v) for b, d, p, v in lo]
    s.add('spicc', lo, -3, .3, [(0, .7), (60, .85), (96, 1), (128, .9), (144, .65), (160, .7)], 'b')
    s.add('cello', [n for k, n in enumerate(lo) if k % 8 in (0, 3, 6)], -5, .2, None, 'b', spec='lp3500')
    s.drum(hits('X..x..x.X..x.ox.', .5, 0, 160, 0, .62), 'big', -4, -.1, 'b')
    s.add('taiko', hits('X..x..x.X..x.ox.', .5, 0, 160, 45, .62), -7, .1, None, 'b')
    s.drum(cut(hits('..o...x...o.x.oo', .5, 0, 160, 0, .5), 32, 144), 'frame', -9, .4, 'b')
    s.drum(cut(hits('o.oxo.ox', .25, 0, 160, 0, .5), 64, 128), 'shake', -17, -.45, 'b')
    s.drum([(b, 1, 0, .6) for b in (0, 32, 64, 96, 112, 128)], 'iron', -15, .5, 'b')
    s.add('bone', mel('B2:3 C#3:1 | D3:4 | -:8 | G2:3 A2:1 | B2:4 | -:8', 0, v=.6) + mel('B2:4 | C#3:4 | G2:4 | E2:4 | B2:4 | A2:4 | G2:4 | A2:1 B2:3', 32, v=.55), -6, .25, None, 'b')
    s.add('trem', [(b, L, p, .5) for (b, L, n), v in zip(cut(ch, 64, 128), lead(cut(ch, 64, 128), 3, 64, 84)) for p in v], -8, -.3, [(64, .3), (94, 1), (96, .7), (120, 1), (128, .3)], 'b')
    s.add('horn', octave(tr(mel(T1, 96, v=.8), 0), .0001)[:8] + mel(T2, 112, v=.85), -1, -.1, None, 'b')
    s.add('bone', tr(mel(T1, 96, v=.7), -12) + tr(mel(T2, 112, v=.75), -12), -4, .2, None, 'b')
    s.add('spicc', cut(arp(ch, [0, 1, 2, 3, 2, 1, 2, 1], .25, 62, 5, .5, dur=.2, accent=[1.1, .6, .7, .65, .95, .6, .7, .6]), 96, 128), -7, -.4, None, 'b')
    s.add('spicc', cut(arp(ch, [2, 1, 0, 1], .5, 57, 4, .5, dur=.3, accent=[1, .6, .8, .6]), 32, 96), -9, -.4, None, 'b')
    s.add('timp', [(b, 1, 35 if b % 32 else 38, .6) for b in (0, 32, 48)] + [(63 + i * .25, .3, 40, .35 + .1 * i) for i in range(4)] + [(94 + i * .25, .3, 45, .3 + .06 * i) for i in range(8)] + [(96, 1, 38, .8), (112, 1, 42, .7), (127, .5, 45, .5), (128, 1, 35, .7)], -8, 0, None, 'b')


# ------------------------------------------------------------ Thresher: wood, skin and reeds, link by link

CHAIN = 'E4:.75 F#4:.75 A4:.5 B4:1 A4:.5 F#4:.5'
CH_T = ('Em7:2 A/E:2 Em7:2 Gmaj7 A | Em9 A/C# Gmaj9 Em9 Em9 A Gmaj7 Asus4:.25 D:.75 | Em7 G A Bm7 Em7 G A Bm7 | ' + HB +
        ' | Em9 A/C# Gmaj7 Em9 D/F# Bm7 Gmaj7 Asus4:.25 D:.75 | Em7:2 A/E Em7')


@piece('thresher', 100, 4, 44, lufs={'a': -17.5, 'b': -17})
def _(s):
    ch = prog(CH_T, 4)
    # two marimbas share one tune, a five-note figure crossing the bars
    m = arp(ch, [0, 2, 1, 3, 2], .25, 52, 6, .5, dur=.3, accent=[1.1, .6, .8, .7, .6], cont=True)
    s.add('marimba', [n for k, n in enumerate(m) if k % 2 == 0], -3, -.55, [(0, .55), (32, .75), (128, 1), (160, .8), (176, .55)])
    s.add('marimba', [n for k, n in enumerate(m) if k % 2 and (n[0] >= 16)], -4, .55, [(0, .4), (32, .7), (128, 1), (160, .7), (176, .4)])
    s.add('pizz', bass(ch, 38, .55, [(0, 1, 1), (1.5, .5, .6), (2.5, .5, .7)]), -5, .1)
    s.add('kalimba', arp(ch, [3, -1, 5, -1, 4, -1, -1, 2], .5, 64, 6, .4, seed=3), -11, -.2)
    e = [(0, .3), (28, .5), (60, .7), (96, .7), (126, 1), (158, .9), (176, .3)]
    P = parts(ch, 4, 50, 74, None, .5, 31, .6)
    s.pad([n for l in P for n in l], 'strings', -11, 0, e, att=.8, rel=1.2, spec='hp150 pk350:-4:.8')
    for l, p in zip(P, (.4, .2, -.2, -.4)): s.add('strings', l, -13, p, e)
    s.add('bassoon', mel(CHAIN, 8, tr=-12, v=.55) + mel(CHAIN, 16, tr=-12, v=.55), -2, .3)
    s.add('clar', mel(CHAIN + ' | D4:.75 E4:.75 F#4:.5 A4:2', 24, v=.55), -2, -.3)
    s.add('flute', mel(T1, 32, tr=12, v=.6), 0, -.2)
    s.add('clar', mel('-:4 | A4:.75 B4:.75 C#5:.5 E5:2 | -:4 | B4:.75 A4:.75 F#4:.5 E4:2', 32, v=.5) + mel(T2, 48, v=.6), -1, .3)
    s.add('flute', mel('-:4 | C#5:.75 E5:.75 F#5:.5 A5:2 | -:4 | A5:1 F#5:3', 48, v=.5), -4, -.35)
    # the chain passes down the line: bassoon, clarinet, oboe, flute, each a bar later and a step higher
    for k, (ins, t, pan) in enumerate((('bassoon', -12, .45), ('clar', 0, .15), ('oboe', 0, -.15), ('flute', 12, -.45))):
        tx = [CHAIN, 'G4:.75 A4:.75 B4:.5 D5:1 B4:.5 A4:.5', 'A4:.75 B4:.75 C#5:.5 E5:1 C#5:.5 B4:.5', 'F#4:.75 A4:.75 B4:.5 D5:1 C#5:.5 B4:.5']
        n = [x for r_ in range(8) if r_ >= k for x in mel(tx[r_ % 4], 64 + 4 * r_, tr=t, v=.42 + .02 * r_)]
        s.add(ins, [x for x in n if (x[0] - 64) // 4 % 2 == k % 2 or x[0] >= 80], -4, pan)
    s.add('oboe', mel(TB, 96, v=.6), -1, -.1)
    s.add('cello', mel('B3:2 D4:2 | F#4:3 E4:1 | C#4:4 | A3:3 F#3:1 | G3:2 B3:2 | C#4:2 E4:2 | D4:2 F#4:2 | E4:4', 96, v=.55), -4, .4)
    s.add('flute', mel(T1, 128, tr=12, v=.68) + mel(T2, 144, tr=12, v=.7), 0, -.25)
    s.add('clar', mel(T1, 128, v=.6) + mel(T2, 144, v=.6), -3, .25)
    s.add('bassoon', mel(CHAIN, 160, tr=-12, v=.5) + mel('E3:.75 D3:.75 B2:.5 A2:2', 168, v=.45), -2, .3)
    s.drum(hits('x..o..x.', .5, 0, 176, 0, .5), 'frame', -9, -.1)
    s.drum(cut(hits('..o...o.', .5, 0, 176, 0, .45), 32, 160), 'shake', -19, .4)

    # b: hands on every skin there is
    k = lambda pat, m_, v, a=0, z=176: cut(hits(pat, .25, 0, 176, m_, v), a, z)
    s.add('kit', k('X..o..x...o.x.oo', 64, .75) + k('..x..o..x.x..o..', 63, .6) + k('....x.....,.x.,.', 62, .6, 16), -3, -.35, None, 'b')
    s.add('kit', k('o.x.o,x.o.x.oox.', 60, .5, 32) + k('..o...x...o...x.', 61, .5, 32), -8, .5, None, 'b')
    s.drum(hits('X.....x...x.....', .25, 0, 176, 0, .65), 'big', -6, 0, 'b')
    s.drum(k('x.ooX.oox.ooX.oo', 0, .5, 64, 160), 'shake', -16, .3, 'b')
    s.drum(k('....X.......X..o', 0, .55, 32, 160), 'slap', -11, .2, 'b')
    s.add('kit', k('..............x.', 76, .5) + k('......x.........', 77, .5), -14, .6, None, 'b')
    lo = arp(ch, [0, -1, 0, 0, 2, -1, 0, 1], .25, 40, 4, .62, dur=.2, accent=[1.15, 1, .7, .8, 1, 1, .8, .9])
    s.add('spicc', lo, -4, .25, [(0, .75), (64, .9), (128, 1), (176, .75)], 'b')
    s.add('marimba', arp(ch, [0, 1, 0, 2, 0, 1], .5, 40, 4, .6, dur=.4, cont=True), -7, 0, None, 'b')
    s.add('strings', [n for l in parts(cut(ch, 128, 160), 3, 62, 84, None, .7, 5, .4) for n in l], -8, -.3, None, 'b')
    s.add('horn', tr(mel(T1, 128, v=.75), 0) + mel(T2, 144, v=.78), -3, -.2, None, 'b')
    s.add('picc', mel('-:3.5 F#5:.125 G5:.125 A5:.125 B5:.125 | C#6:.5 B5:.5 A5:3 | -:4 | -:3 E5:.25 F#5:.25 A5:.25 B5:.25 | D6:.5 C#6:.5 A5:3 | -:4 | B5:.5 A5:.5 F#5:.5 D5:.5 E5:2 | A5:1 D6:3', 128, v=.5), -8, -.5, None, 'b')
    s.add('spicc', cut(arp(ch, [2, 1, 3, 1], .25, 62, 5, .5, dur=.2, accent=[1, .6, .85, .6]), 96, 160), -9, -.45, None, 'b')
    s.add('timp', [(b, 1, m_, .6) for b, m_ in ((32, 40), (64, 40), (96, 40), (128, 40), (144, 42), (158, 45), (159, 38))], -10, 0, None, 'b')


# ------------------------------------------------------------ Heron: open fifths, a flute, a horn, two enormous steps

CH_H = ('A5:4 D5/A:4 | D/A:2 A:2 G/A:2 D/A:2 | D/F#:2 A:2 G:2 Asus4:1/2 D:3/2 | Gmaj9:2 D/F#:2 Em9:2 A7sus4:2 | Em7:2 Bm7:2 A/C#:2 D/F#:2 | '
        'Em9:2 A7:2 Bm7:2 Asus4 A | D:2 A/C#:2 Bm7:2 Gmaj7:2 | D/F#:2 Bm7:2 Gmaj7:2 Asus4:1/2 D:3/2 | G/A:2 D/A:2 G/A:2 A5:2')


@piece('heron', 120, 3, 72, lufs={'a': -18, 'b': -17})
def _(s):
    ch = prog(CH_H, 3); S = 1.5
    e = [(0, .3), (24, .5), (70, .65), (96, .6), (120, .8), (142, 1), (190, .95), (200, .5), (216, .3)]
    # hollow strings: roots and fifths far apart, thirds only as they pass
    P = parts(ch, 4, 50, 81, None, .5, 41, .5)
    s.pad([(b, L, p, .5) for b, L, n in ch for p in (chord(n)[1] + (36 if chord(n)[1] > 5 else 48), chord(n)[0][0] + 48, chord(n)[0][2 if len(chord(n)[0]) > 2 else 1] + 60)], 'air', -9, 0, e, att=1.8, rel=2.6, val=.6)
    for l, p in zip(P, (.4, .15, -.2, -.45)): s.add('slow', l, -10, p, e)
    s.add('basses', bass(ch, 36, .5), -8, .2, e)
    call_ = 'A3:1.5 E4:7.5'
    s.add('horn', mel(call_, 0, v=.6) + mel('A3:1.5 D4:7.5', 12, v=.55) + mel('E4:1.5 A4:7.5', 204, v=.5), 0, -.45, wet=1.6)
    s.add('horn', mel('-:1 A3:1.5 E4:5', 3, v=.28) + mel('-:1 A3:1.5 D4:5', 15, v=.25), -11, .7, wet=2.5, spec='lp1200')     # the mesa answers
    s.add('flute', mel(T1, 24, tr=12, v=.6, stretch=S) + mel(T2, 48, tr=12, v=.62, stretch=S), 0, .1, wet=1.3)
    s.add('flute', mel('F#5:2 G5:.5 F#5:.5 D5:3 | A5:4 F#5:2 | G5:1 F#5:.5 E5:.5 B4:4 | D5:1 E5:1 A5:4', 72, v=.6), 0, .1, wet=1.3)
    s.add('horn', mel('D4:3 A3:3 | A3:3 D4:3 | B3:3 E4:3 | D4:6', 72, v=.45), -4, -.4)
    s.add('horn', mel(cutbars(TB, 0, 4), 96, v=.6, stretch=S), -1, -.3)
    s.add('flute', mel('E5:.5 F#5:.5 G5:5 | F#5:.5 E5:.5 D5:5 | E5:.5 F#5:.5 A5:5 | A5:.5 F#5:.5 D5:5', 96, v=.5), -4, .3)
    s.add('flute', mel(cutbars(TB, 4, 8), 120, tr=12, v=.62, stretch=S), 0, .1)
    s.add('violin', mel(cutbars(TB, 4, 8), 120, v=.6, stretch=S), -3, -.3)
    s.add('strings', octave(mel(T1, 144, v=.65, stretch=S) + mel(T2, 168, v=.68, stretch=S), .7), 3, -.2)
    s.add('flute', tr(mel(T1, 144, v=.6, stretch=S) + mel(T2, 168, v=.62, stretch=S), 12), -2, .15)
    s.add('horn', mel('A3:3 D4:3 | E4:6 | F#4:3 D4:3 | B3:3 D4:3 | A3:3 D4:3 | F#4:6 | G4:3 D4:3 | E4:1.5 F#4:4.5', 144, v=.6), -7, .35)
    s.add('flute', mel('F#5:1.5 A5:1.5 E5:9', 192, v=.45), -2, .15, wet=1.5)
    s.add('harp', arp(cut(ch, 24, 204), [0, 2, 4, 5, 4, 2], 1, 45, 6, .4, accent=[1, .7, .8, .85, .7, .65], skip=.1, seed=6), -8, .4)
    s.drum([(b, 1, 0, .55) for b in range(0, 216, 6)], 'heart', -13, -.5); s.drum([(b, 1, 0, .5) for b in range(3, 216, 6)], 'heart', -14, .5)

    # b: the wind in the strings
    f1 = arp(ch, [0, 1, 2, 3, 4, 3, 2, 3, 4, 3, 2, 1], .25, 57, 6, .5, dur=.2, accent=[1.15, .6, .7, .65, 1, .6, .7, .65, 1, .6, .7, .6])
    x = [(0, .5), (22, .75), (44, .6), (70, .85), (94, .7), (143, 1), (190, .9), (216, .5)]
    s.add('spicc', f1, -2, -.45, x, 'b')
    s.add('spicc', cut(tr(arp(ch, [2, 1, 0, 1, 2, 1], .25, 64, 5, .5, dur=.2, accent=[1, .6, .8, .6, .9, .6]), 0), 72, 192), -6, -.1, x, 'b')
    s.add('spicc', arp(ch, [0, 2, 1, 2, 1, 2], .5, 45, 4, .6, dur=.36, accent=[1.2, .7, .7, 1, .7, .9]), -5, .4, x, 'b')
    s.drum([(b, 1, 0, .8) for b in range(0, 216, 6)], 'big', -5, -.55, 'b'); s.drum([(b, 1, 0, .74) for b in range(3, 216, 6)], 'big', -6, .55, 'b')
    s.drum(cut(hits('..x.o...x.xo', .5, 0, 216, 0, .5), 24, 204), 'frame', -9, .1, 'b')
    s.drum(cut(hits('o.x.o.o.x.oo', .25, 0, 216, 0, .45), 72, 192), 'shake', -17, .4, 'b')
    s.add('horn', mel(T1, 24, tr=0, v=.55, stretch=S)[:3] + mel(T1, 144, v=.8, stretch=S) + mel(T2, 168, v=.85, stretch=S), -1, -.25, None, 'b')
    s.add('bone', mel('D3:6 | A3:6 | B3:6 | G3:3 B3:3 | A3:6 | F#3:6 | G3:6 | A3:1.5 D3:4.5', 144, v=.65), -5, .3, None, 'b')
    s.add('trumpet', mel('-:3 A4:3 | A4:6 | -:3 D5:3 | -:6 | -:3 A4:3 | F#4:3 A4:3 | B4:6 | A4:1.5 F#4:4.5', 144, v=.5), -9, .1, None, 'b')
    s.add('timp', [(b, 1, 45 if b % 48 else 38, .55) for b in range(24, 204, 24)] + [(141 + i * .25, .3, 45, .3 + .045 * i) for i in range(12)] + [(144, 1, 38, .8)], -8, 0, None, 'b')
    s.add('trem', [(b, L, p, .5) for (b, L, n), v in zip(cut(ch, 96, 192), lead(cut(ch, 96, 192), 3, 66, 86)) for p in v], -8, -.3, [(96, .3), (120, .5), (143, 1), (146, .5), (188, .8), (192, .3)], 'b')


def cutbars(txt, a, b):
    return ' | '.join(txt.split('|')[a:b])


# ------------------------------------------------------------ Wether: bells, plucked strings, men singing on a hill

CH_W = ('D G/D D G/D D G/D Em7 A | ' + H1 + ' D/F# Bm7 Gmaj7 Asus4:1/3 D:2/3 | ' + H1 + ' D/F# Bm7 Gmaj7 Asus4:1/3 D:2/3 | ' + HB.replace(':.5', ':1/2') +
        ' | Gmaj9 A/G Gmaj9 A/G Em9 F#m7 Gmaj7 A | ' + H1 + ' D/F# Bm7 Gmaj7 Asus4:1/3 D:2/3 | D G/D D G/D Em9 D/F# Gmaj7 A7sus4')

CH_W = CH_W.replace('Gmaj7', 'Gadd9')


def bells(s, notes, vol, pan=0, layer='a', dec=1.0, val=.9):
    """Our own cast bells."""
    s.log += [('bell', layer, b, d, m, v, vol) for b, d, m, v in notes]
    if s.dry: return
    buf = np.zeros((2, s.N))
    for k, (b, d, m, v) in enumerate(notes):
        x = modal(midi_hz(m), [(r, a * (1 if r < 2.2 else v ** .7), t * dec) for r, a, t in BELL], 4.5 * dec, k % 7, .0009)
        p = np.clip(pan + .7 * np.sin(k * 2.4), -1, 1)
        put(buf, np.stack([x * np.sqrt((1 - p) / 2), x * np.sqrt((1 + p) / 2)]) * v ** 1.3, max(0, float(s.sec(b)) * SR + rng(k).normal() * 200))
    s._mix(layer, buf, 0, vol, 0, 0, val, .2, 'hp120 hs5000:-3')


@piece('wether', 180, 6, 56, lufs={'a': -17.5, 'b': -17})
def _(s):
    ch = prog(CH_W, 6)
    e = [(0, .5), (40, .55), (96, .75), (144, .8), (188, 1), (196, .6), (238, .9), (244, 1), (286, .95), (300, .55), (336, .5)]
    bells(s, [(0, 6, 62, .9), (6, 6, 69, .5), (12, 6, 74, .7), (15, 6, 71, .45), (24, 6, 62, .8), (30, 6, 67, .5), (33, 6, 69, .5), (36, 6, 71, .6), (42, 6, 69, .6)] +
          [(b, 6, m, .55) for b, m in ((48, 62), (72, 66), (96, 62), (108, 71), (120, 66), (132, 67), (144, 64), (168, 64), (186, 69))] +
          mel('B4:3 A4:3 | C#5:3 A4:3 | B4:3 D5:3 | E5:3 C#5:3 | G4:3 B4:3 | A4:3 F#4:3 | B4:3 D5:3 | E5:6', 192, v=.55) +
          [(b, 6, m, .7) for b, m in ((240, 62), (246, 69), (252, 66), (258, 67), (264, 66), (270, 69), (276, 71), (284, 62), (288, 74), (300, 71), (312, 66), (318, 69), (330, 64))], -4)
    s.add('guitar', arp(ch, [0, 2, 3, 4, 3, 2], 1, 45, 6, .5, dur=2, accent=[1, .7, .75, .9, .7, .65], skip=.04, seed=8), -5, .35, [(0, .5), (48, .8), (336, .5)])
    s.add('harp', cut(arp(ch, [5, 4, 3, 2, 3, 4], 1, 57, 7, .4, accent=[.9, .6, .7, .8, .6, .7]), 96, 288), -10, -.35)
    s.add('dulcimer', mel(J1, 48, v=.6) + mel(J2, 72, v=.62), 2, -.15)
    s.add('clar', mel(J1, 48, v=.5) + mel(J2, 72, v=.52), 0, -.05)
    s.add('flute', mel('-:6 | A5:2 F#5:1 E5:3 | -:6 | B5:2 A5:1 F#5:3 | -:6 | F#5:3 A5:3 | G5:2 F#5:1 D5:3 | E5:2 F#5:4', 48, v=.45), -6, .3)
    # the men: four real parts
    M = parts(ch, 4, 40, 62, None, .6, 51, .7)
    s.pad([n for l in M for n in l], 'mm', -7, 0, [(0, .8), (48, .6), (96, .5), (336, .8)], att=.7, rel=1.2, val=.6, spec='hp70 pk240:-3:.8')
    s.pad([n for l in M for n in l], 'oh', -9, 0, [(0, .3), (90, .6), (188, 1), (240, 1), (290, .7), (336, .3)], att=.5, rel=1.1, val=.55, spec='hp80 pk300:-2:.8')
    s.add('ohh', [n for l in M for n in l], -8, 0, e)
    tune = tr(mel(J1, 96, v=.7) + mel(J2, 120, v=.72), -12)
    s.pad(tune, 'oh', -2, -.05, att=.12, rel=.6, val=.5, width=.5); s.add('ahh', tune, -4, 0)
    s.add('cello', tr(mel(JB, 144, v=.55), -12), -3, .3)
    s.add('dulcimer', mel(JB, 144, v=.55), -4, -.2); s.pad(tr(mel(JB, 144, v=.6), -12), 'ah', -5, 0, att=.15, rel=.6, val=.5)
    S_ = parts(cut(ch, 144, 300), 3, 57, 79, None, .5, 7, .6)
    for l, p in zip(S_, (.3, -.1, -.4)): s.add('strings', l, -9, p, e)
    s.add('strings', octave(mel(J1, 240, v=.66) + mel(J2, 264, v=.7), .7), 2, -.25)
    s.add('horn', mel('F#4:6 | C#4:3 E4:3 | D4:6 | B3:3 D4:3 | A3:3 D4:3 | F#4:6 | D4:3 G4:3 | E4:2 F#4:4', 240, v=.55), -4, .35)
    s.add('dulcimer', mel(J1, 240, v=.6) + mel(J2, 264, v=.6), -5, -.1)
    s.add('basses', bass(ch, 38, .5, [(0, 5, 1)]), -7, .2)
    s.add('dulcimer', mel('F#4:4 A4:2 | E5:6', 312, v=.42), -4, -.15)

    # b: feet in the grass
    s.drum(hits('X.oxo.x.oxoo', 1, 0, 336, 0, .66), 'frame', -7, -.15, 'b')
    s.drum(hits('X.....x..o..', 1, 0, 336, 0, .66), 'big', -6, .1, 'b')
    s.drum(cut(hits('..x..x', 1, 0, 336, 0, .5), 48, 336), 'slap', -13, .4, 'b')
    s.add('kit', cut(hits('xoxxox', 1, 0, 336, 54, .45), 96, 312), -20, -.5, None, 'b', spec='lp9000')
    st = []
    for (b, L, n), v in zip(ch, lead(ch, 4, 57, 78)):
        t = 0
        while t < L - .01:
            g = [1, 0, .6, .85, .45, .65][int(b + t) % 6]
            if g: st += [(b + t + .035 * i, .8, p, .55 * g) for i, p in enumerate(v if (b + t) % 2 < 1 else v[::-1])]
            t += 1
    s.add('mandolin', st, -5, -.5, [(0, .6), (48, .8), (240, 1), (300, .6)], 'b')
    s.add('guitar', [(b, d, p - 12, v) for b, d, p, v in st if b % 3 < 1], -7, .5, None, 'b')
    s.add('pizz', bass(ch, 38, .62, [(0, 1, 1), (3, 1, .75), (5, .8, .5)]), -7, .1, None, 'b')
    f = ('F#5:1 E5:1 D5:1 A4:3 | E5:1 F#5:1 E5:1 C#5:3 | D5:1 C#5:1 B4:1 F#5:3 | G5:1 F#5:1 E5:1 D5:3 | '
         'A5:1 F#5:1 D5:1 F#5:3 | B5:1 A5:1 F#5:1 D5:3 | G5:1 F#5:1 D5:1 B4:3 | A4:2 D5:4')
    s.add('violin', mel(f, 96, v=.6) + mel(f, 240, v=.7), -3, .3, None, 'b')
    s.add('violin', mel('D5:3 B4:2 A4:1 | C#5:6 | D5:3 G5:2 F#5:1 | E5:6 | B4:3 E5:2 F#5:1 | A5:6 | G5:3 F#5:2 D5:1 | C#5:3 E5:3', 192, v=.62), -3, .3, None, 'b')
    s.pad([n for l in parts(cut(ch, 240, 288), 4, 57, 78, None, .7, 5, .3) for n in l], 'ah', -4, 0, None, 'b', att=.15, rel=.6)
    s.add('horn', mel(J1, 240, v=.7) + mel(J2, 264, v=.75), -4, -.3, None, 'b')
    s.add('timp', [(b, 1, 38, .6) for b in (48, 96, 240, 264)] + [(234 + i * .5, .5, 45, .25 + .05 * i) for i in range(12)], -9, 0, None, 'b')


# ------------------------------------------------------------ Widow: glass, cold strings, one voice

CH_S = ('F#m7 Gmaj7 F#m7 Gmaj7 | F#m7 A Gmaj7 F#m7 F#m7/A Bm7 Gmaj7 Em9:.25 Bm:.75 | Em7 Bm7 F#m7/A F#m7 Em9 A7 Bm7 Bm:.5 F#m7:.5 | ' + H1 + ' ' + H2 +
        ' | Bm7 Gmaj7 F#m7 Em9 Gmaj7 F#m7 Gmaj7 F#m7')


@piece('widow', 80, 4, 36, lufs={'a': -18.5, 'b': -17})
def _(s):
    ch = prog(CH_S, 4)
    e = [(0, .3), (16, .45), (48, .6), (78, .85), (82, 1), (112, .8), (124, .5), (144, .3)]
    # five against four: the crown turns at its own speed
    s.add('celesta', arp(ch, [3, 5, 4, 2, 1], .5, 62, 7, .42, dur=1.2, accent=[1, .7, .8, .65, .75], cont=True, skip=.05, seed=3), -3, -.3)
    s.add('box', arp(cut(ch, 16, 144), [4, -1, -1, 2, -1, -1, 5, -1], .5, 74, 6, .3, dur=1, cont=True), -12, .6)
    P = parts(ch, 4, 54, 83, None, .5, 61, .7)
    for l, p in zip(P, (.45, .2, -.2, -.5)): s.add('slow', l, -8, p, e, spec='pk600:-2:1 hs4000:2')
    s.pad([n for l in P for n in l], 'air', -10, 0, e, att=2, rel=2.6, val=.6)
    s.pad([(b, L, chord(n)[1] + (36 if chord(n)[1] > 3 else 48), .6) for b, L, n in ch], 'warm', -9, 0, e, att=1.8, rel=2.2)
    s.sing(mel(T1, 16, v=.6) + mel(T2, 32, v=.66), 0, .05, vowel='oo', val=.75)
    s.sing(mel(TB, 48, v=.72), 0, .05, vowel='ah', val=.75, seed=6)
    s.sing(tr(mel(T1, 80, v=.8) + mel(T2, 96, v=.8), 0), -1, .05, vowel='ah', val=.75, seed=7)
    s.sing(mel('F#4:1 A4:1 E5:6 | -:4 | D5:1 B4:1 A4:6', 116, v=.45), -3, .05, vowel='oo', val=.9, seed=8)
    s.add('violin', tr(mel(T1, 80, v=.5) + mel(T2, 96, v=.55), 12), -5, -.35, spec='hs5000:-3')
    s.add('cello', mel('-:4 | A3:3 C#4:1 | B3:4 | A3:3 F#3:1 | C#4:4 | D4:2 F#3:2 | B3:2 G3:2 | G3:1 F#3:3', 16, v=.42) + mel('F#3:2 A3:2 | C#4:4 | D4:2 F#4:2 | B3:2 D4:2 | A3:4 | B3:2 D4:2 | G3:2 D4:2 | E4:1 F#4:3', 80, v=.6), -4, .4)
    s.add('glock', [(b, 2, m, .35) for b, m in ((0, 90), (9.5, 97), (30, 93), (46, 90), (64, 90), (80, 93), (96, 90), (112, 98), (126, 93), (138, 97))], -15, .4)
    for k, b in enumerate((3, 11, 22, 37, 52, 69, 77, 93, 107, 118, 130, 141)):
        s.fx(modal(midi_hz([90, 85, 97, 93, 88][k % 5] - 12), GLASS, 4, k, .003), b, -38, [-.7, .6, -.3, .4, 0][k % 5], val=1.5)

    # b: three legs, 3+3+2, and the snow moving
    s.drum(hits('X..x..o.', .5, 0, 144, 0, .65), 'big', -5, 0, 'b')
    s.add('taiko', hits('x..x..x.x..x..xo', .5, 0, 144, 43, .55), -10, -.3, None, 'b')
    s.add('spicc', arp(ch, [0, 0, 1, 0, 0, 1, 2, 1], .5, 42, 4, .6, dur=.32, accent=[1.2, .6, .7, 1.1, .6, .7, 1.05, .7]), -4, .35, [(0, .7), (80, 1), (112, .9), (144, .7)], 'b')
    tk = arp(ch, [0, 2, 1, 3, 2], .25, 74, 5, .4, dur=.3, accent=[1, .5, .7, .5, .6], cont=True)
    s.add('celesta', tk, -8, .45, None, 'b', spec='hp400'); s.add('spicc', tr(tk, -12), -8, -.4, [(0, .5), (48, .7), (80, 1), (116, .7), (144, .5)], 'b')
    s.drum(cut(hits('o.oxo.oo', .25, 0, 144, 0, .45), 32, 128), 'shake', -18, -.4, 'b')
    s.add('trem', [(b, L, p, .5) for (b, L, n), v in zip(ch, lead(ch, 3, 62, 84)) for p in v], -5, -.2, [(0, .3), (15, .8), (17, .4), (46, .9), (50, .5), (79, 1), (84, .7), (112, .8), (118, .35), (144, .3)], 'b')
    s.add('ahh', [n for l in parts(cut(ch, 48, 116), 4, 54, 76, None, .6, 5, .5) for n in l], -5, 0, [(48, .4), (78, 1), (112, .8), (116, .4)], 'b')
    s.pad([n for l in parts(cut(ch, 48, 116), 4, 54, 76, None, .6, 5, .5) for n in l], 'ah', -6, 0, [(48, .4), (78, 1), (112, .8), (116, .4)], 'b', att=.6, rel=1.3)
    s.add('horn', mel(T1, 80, v=.75) + mel(T2, 96, v=.8), -3, -.25, None, 'b')
    s.add('bone', mel('F#2:4 | G2:4 | F#2:4 | G2:4', 0, v=.5) + mel('D3:4 | C#3:4 | B2:4 | G2:4 | F#2:4 | B2:4 | G2:4 | A2:1 D3:3', 80, v=.62), -6, .3, None, 'b')
    s.add('timp', [(b, 1, m, .55) for b, m in ((0, 42), (16, 42), (48, 40), (80, 38), (96, 42), (112, 35))] + [(77 + i * .25, .3, 45, .25 + .05 * i) for i in range(12)], -9, 0, None, 'b')


# ------------------------------------------------------------ Chase: against the clock

CH_C = ('Bm7:2 Gmaj7:2 Bm7:2 Em7 F#m7 | ' + M1 + ' D/F# Bm7 Gmaj7 A:.25 Bm7:.75 | Gmaj7 A Bm7 D Gmaj7 A F#m7 Bm7 | ' + HB + ' | ' + H1 + ' ' + H2 + ' | Bm7 Gmaj7 Em7 F#m7 Bm7 Gmaj7 Em7 A')


@piece('chase', 147, 4, 48, lufs=-15.5)
def _(s):
    ch = prog(CH_C, 4)
    x = [(0, .6), (30, .85), (64, .8), (96, .75), (126, 1), (160, .95), (164, .6), (190, .8)]
    s.add('spicc', arp(ch, [0, 0, 1, 0, 2, 0, 1, 0], .5, 45, 4, .65, dur=.32, accent=[1.2, .65, .85, .65, 1.1, .65, .9, .7]), -3, .35, x)
    s.add('spicc', cut(arp(ch, [0, 1, 2, 3, 2, 1], .5, 62, 5, .55, dur=.32, accent=[1, .6, .7, .9, .6, .7], cont=True), 32, 192), -5, -.45, x)
    s.add('pizz', bass(ch, 38, .7, [(0, .5, 1), (1.5, .5, .8), (3, .5, .85)]), -2, .05)
    s.add('basses', bass(ch, 36, .7, [(0, 1, 1), (1.5, 1, .8), (3, .8, .85)]), -6, .1)
    s.add('marimba', arp(ch, [2, -1, 3, 1, -1, 2, 0, -1], .5, 57, 6, .55, dur=.4), -6, -.15)
    s.drum(hits('X..x..x.X..x..xo', .5, 0, 192, 0, .7), 'big', -5, 0)
    s.drum(hits('..X...X...X...Xo', .5, 0, 192, 0, .55)[: 90], 'slap', -9, .15)
    s.drum(cut(hits('xoxoxoxx', .5, 0, 192, 0, .5), 16, 192), 'shake', -15, .45)
    s.drum(cut(hits('x.ox.oxo', .5, 0, 192, 0, .55), 32, 192), 'tom', -9, -.4)
    s.add('horn', mel(T1, 32, v=.7) + mel('F#4:3 A4:1 | E5:2 F#5:2 | D5:1.5 E5:.5 B4:2 | A4:1 B4:3', 48, v=.72), -1, -.2)
    s.add('clar', mel('B4:.5 C#5:.5 D5:1 B4:.5 D5:.5 G5:1 | E5:.5 C#5:.5 A4:1 -:2 | D5:.5 E5:.5 F#5:1 D5:.5 B4:.5 F#4:1 | A4:2 D5:2 | B4:.5 C#5:.5 D5:1 G5:2 | E5:.5 F#5:.5 A5:3 | A5:.5 F#5:.5 E5:1 C#5:2 | D5:1 B4:3', 64, v=.65), -1, .2)
    s.add('flute', mel('B5:.5 C#6:.5 D6:1 B5:.5 D6:.5 G5:1 | E5:.5 C#5:.5 A5:1 -:2 | D6:.5 E6:.5 F#6:1 D6:.5 B5:.5 F#5:1 | A5:2 D6:2 | B5:.5 C#6:.5 D6:1 G5:2 | E6:.5 F#6:.5 A5:3 | A5:.5 F#5:.5 E5:1 C#6:2 | D6:1 B5:3', 64, v=.5), -4, -.25)
    s.add('strings', octave(mel(TB, 96, v=.7), .75), -1, -.3)
    s.add('horn', mel('B3:4 | F#4:3 E4:1 | E4:4 | D4:2 A3:2 | B3:2 D4:2 | C#4:2 E4:2 | F#4:4 | E4:4', 96, v=.65), -4, .35)
    s.add('trumpet', mel(T1, 128, v=.75) + mel(T2, 144, v=.78), -2, .1)
    s.add('horn', mel(T1, 128, v=.8) + mel(T2, 144, v=.8), -2, -.3); s.add('strings', tr(mel(T1, 128, v=.65) + mel(T2, 144, v=.68), 12), -3, -.35)
    s.add('bone', mel('D3:3 D3:1 | C#3:4 | B2:3 B2:1 | G2:2 B2:2 | F#2:3 A2:1 | B2:4 | G2:3 G2:1 | A2:1 D3:3', 128, v=.65), -5, .4)
    s.add('kit', cut(hits('x.......', .5, 0, 192, 49, .6), 0, .1) + [(b, 2, 49, .7) for b in (32, 96, 128, 160)], -13, .3)
    s.add('timp', [(b, .5, m, .6) for b, m in ((0, 35), (1.5, 35), (32, 35), (64, 43), (96, 40), (128, 38), (144, 42), (160, 35))] + [(126 + i * .25, .3, 45, .35 + .06 * i) for i in range(8)], -9, 0)


# ------------------------------------------------------------ the Round: all five

CH_R = ('Bm:2 Gmaj7 A Bm7 A/C# Gmaj9 Em9 | Em7 A Em7 A Em9 A/C# Gmaj7 A | D5/A:2 G/A:2 D/A A G/A Asus4:.5 A:.5 | D G/D D G/D ' + H1 +
        ' | F#m7 Gmaj7 F#m7 Gmaj7 F#m7 A Bm7 Asus4:.5 A:.5 | ' + H1 + ' ' + H2)


@piece('round', 90, 4, 48, lufs={'a': -17, 'b': -16.5})
def _(s):
    ch = prog(CH_R, 4)
    e = [(0, .5), (32, .6), (64, .5), (96, .7), (128, .5), (156, .9), (161, 1), (190, .95)]
    orch(s, ch, -7, expr=e, seed=71, alive=.7)
    # 1 Marrow
    s.add('cello', mel(SPINE, 0, v=.65), 0, .3); s.add('harp', cut(arp(ch, [0, 2, 4, 3, 5, 4, 3, 2], .5, 47, 7, .5, accent=[1, .65, .75, .65, .9, .65, .7, .6]), 0, 32), -5, -.3)
    s.add('cello', tr(mel(T1, 16, v=.65), -12), 1, .3)
    # 2 Thresher
    m = cut(arp(ch, [0, 2, 1, 3, 2], .25, 52, 6, .5, dur=.3, accent=[1.1, .6, .8, .7, .6], cont=True), 32, 64)
    s.add('marimba', m[::2], -4, -.55); s.add('marimba', m[1::2], -5, .55)
    s.add('bassoon', mel(CHAIN, 32, tr=-12, v=.55), -2, .3); s.add('clar', mel('A4:.75 B4:.75 C#5:.5 E5:1 C#5:.5 B4:.5', 36, v=.55), -2, .1); s.add('oboe', mel(CHAIN, 40, v=.5), -3, -.1)
    s.add('flute', mel('A5:.75 B5:.75 C#6:.5 E6:1 C#6:.5 A5:.5', 44, v=.5) + mel(T1, 48, tr=12, v=.62), -1, -.25)
    s.add('pizz', cut(bass(ch, 38, .55, [(0, 1, 1), (1.5, .5, .6), (2.5, .5, .7)]), 32, 64), -6, .1)
    # 3 Heron
    s.add('horn', mel('A3:2 E4:6', 64, v=.65) + mel('B3:2 D4:6', 72, v=.62), 0, -.45, wet=1.6)
    s.add('flute', mel(T1, 80, tr=12, v=.66)[:-2] + mel('E5:1 F#5:1 E5:2', 92, v=.6), 0, .1, wet=1.3)
    # 4 Wether, still in his six-eight over everyone's four
    bells(s, [(96, 4, 62, .9), (100, 4, 71, .5), (102, 4, 69, .5), (104, 4, 74, .7), (108, 4, 67, .5), (110, 4, 69, .5)] + [(b, 4, x, .55) for b, x in ((112, 62), (116, 64), (120, 66), (124, 67))], -4)
    s.add('guitar', cut(arp(ch, [0, 2, 3, 4, 3, 2], 2 / 3, 45, 6, .5, dur=1.4, accent=[1, .7, .75, .9, .7, .65]), 96, 128), -5, .35)
    men = tr(mel(T1, 112, v=.7), -12); s.pad(men, 'oh', -2, 0, att=.12, rel=.6, val=.5, width=.5); s.add('ahh', men, -4, 0)
    s.pad([n for l in parts(cut(ch, 96, 128), 4, 40, 62, None, .6, 51, .7) for n in l], 'mm', -8, 0, att=.6, rel=1)
    # 5 Widow
    s.add('celesta', cut(arp(ch, [3, 5, 4, 2, 1], .5, 62, 7, .42, dur=1.2, accent=[1, .7, .8, .65, .75], cont=True, skip=.05), 128, 160), -4, -.3)
    s.sing(mel('F#4:3 A4:1 | G4:4 | F#4:3 A4:1 | B4:4 | F#4:3 A4:1 | E5:4 | D5:1.5 E5:.5 F#5:2 | D5:2 C#5:2', 128, v=.65), 0, .05, vowel='ah', val=.75)
    # everybody: the tune, and each giant's own figure fitted round it
    s.add('strings', octave(mel(T1, 160, v=.72) + mel(T2, 176, v=.76), .8), 0, -.3)
    s.add('horn', mel(T1, 160, v=.75) + mel(T2, 176, v=.8), -2, -.1)
    s.add('cello', mel('D3:1.5 E3:.5 F#3:2 | E3:3 C#3:1 | D3:1.5 C#3:.5 B2:2 | B2:2 G2:2 | F#3:1.5 E3:.5 D3:2 | F#3:3 D3:1 | G3:1.5 F#3:.5 D3:2 | E3:1 D3:3', 160, v=.65), -3, .35)
    m = cut(arp(ch, [0, 2, 1, 3, 2], .25, 57, 6, .5, dur=.3, accent=[1.1, .6, .8, .7, .6], cont=True), 160, 192); s.add('marimba', m, -8, .5)
    s.sing(mel('A4:4 | A4:2 C#5:2 | F#5:4 | F#5:2 D5:2 | A4:4 | D5:2 F#5:2 | G5:4 | E5:1 F#5:3', 160, v=.7), -5, .1, vowel='ah', seed=9)
    bells(s, [(b, 4, x, .8) for b, x in ((160, 62), (164, 69), (168, 66), (172, 67), (176, 66), (180, 71), (184, 67), (189, 62))], -7)
    s.add('celesta', cut(arp(ch, [3, 5, 4, 2, 1], .5, 69, 7, .4, cont=True), 160, 192), -12, -.5)
    s.drum([(b, 1, 0, .55) for b in range(0, 192, 4)], 'heart', -12)

    # b: nineteen legs
    s.drum(hits('X..x..x.X..x.ox.', .5, 0, 192, 0, .7), 'big', -4, -.1, 'b')
    s.add('taiko', hits('X..x..x.X..x.oxx', .5, 0, 192, 45, .65), -7, .15, None, 'b')
    s.drum(cut(hits('x.ox.oxox.oxx.oo', .25, 0, 192, 0, .55), 32, 192), 'tom', -9, .4, 'b')
    s.drum(cut(hits('x.ooX.ox', .25, 0, 192, 0, .5), 32, 192), 'shake', -16, -.4, 'b')
    s.drum([(b, 1, 0, .6) for b in (0, 32, 64, 96, 128, 160, 176)], 'iron', -14, .5, 'b')
    s.add('spicc', arp(ch, [0, 0, 1, 0, 0, 2, 1, 0], .5, 42, 4, .64, dur=.32, accent=[1.2, .7, .8, 1.1, .7, .9, 1, .7]), -3, .35, [(0, .75), (128, .8), (160, 1)], 'b')
    s.add('spicc', cut(arp(ch, [0, 1, 2, 3, 4, 3, 2, 1], .25, 57, 6, .52, dur=.2, accent=[1.1, .6, .7, .65, 1, .6, .7, .6]), 64, 192), -5, -.45, [(64, .7), (96, .8), (126, .7), (160, 1)], 'b')
    s.add('bone', mel('B2:3 D3:1 | F#3:4 | G2:4 | A2:3 C#3:1 | B2:4 | C#3:4 | G2:4 | E3:4', 0, v=.62) + mel('D3:4 | C#3:4 | B2:4 | G2:4 | F#2:4 | B2:4 | G2:4 | A2:1 D3:3', 160, v=.75), -5, .3, None, 'b')
    s.add('horn', mel('A4:2 E4:2 | A4:2 E4:2 | B4:2 A4:2 | A4:4', 80, v=.6) + mel('F#4:4 | G4:4 | F#4:2 A4:2 | B4:4 | A4:4 | C#5:4 | D5:4 | D5:2 C#5:2', 128, v=.62), -4, -.3, [(64, 1), (128, .4), (156, 1), (192, 1)], 'b')
    s.add('trumpet', mel(T1, 160, v=.78) + mel(T2, 176, v=.82), -3, .1, None, 'b')
    C = [n for l in parts(cut(ch, 160, 192), 4, 57, 79, None, .75, 5, .4) for n in l]
    s.add('ahh', C, -4, 0, None, 'b'); s.pad(C, 'ah', -4, 0, None, 'b', att=.12, rel=.6)
    s.add('trem', [(b, L, p, .5) for (b, L, n), v in zip(cut(ch, 128, 160), lead(cut(ch, 128, 160), 3, 62, 84)) for p in v], -5, -.2, [(128, .25), (159, 1)], 'b')
    s.add('orch', [(160, 3, 49, .9), (176, 3, 57, .7), (0, 3, 57, .5)], -11, .1, None, 'b')
    s.add('timp', [(b, 1, x, .65) for b, x in ((0, 35), (32, 40), (64, 45), (96, 38), (128, 42), (160, 38), (164, 45), (176, 42), (188, 45), (189, 38))] + [(156 + i * .25, .3, 45, .2 + .04 * i) for i in range(16)], -8, 0, None, 'b')


# ------------------------------------------------------------ the end

CH_E = ('Dadd9:2 Gmaj7 Asus4 | ' + H1 + ' ' + H2 + ' | Bm7 A/C# Gmaj7 A7sus4 | ' + HB + ' | ' + H1 + ' ' + H2 + ' | Gmaj9 A/G Em9 A7sus4 | ' + M1 + ' D/F# Bm7 Gmaj7 A7sus4 | Gmaj9 Em9 Asus4:.5 A:.5 Dadd9:1')


@piece('end', 72, 4, 48, loop=False, tail=9, lufs=-17.5, fade_out=3)
def _(s):
    ch = prog(CH_E, 4)
    e = [(0, .2), (16, .3), (48, .6), (64, .7), (92, 1), (128, 1), (134, .6), (146, .35), (176, .4), (192, .35)]
    s.add('piano', mel('F#4:1 A4:3 | -:4 | F#4:1 A4:1 E5:2 | E5:1 D5:3', 0, v=.42) + mel(T1, 16, v=.55) + mel(T2, 32, v=.58), 0, -.05)
    s.add('piano', cut(arp(ch, [0, 2, 3, 4], 1, 38, 6, .36, dur=1.8, accent=[1, .7, .75, .7]), 16, 64), -7, .05)
    orch(s, cut(ch, 32, 180), -6, expr=e, seed=81, alive=.85)
    s.pad([(b, L, p, .5) for b, L, n in ch for p in (chord(n)[1] + (36 if chord(n)[1] > 3 else 48), chord(n)[0][0] + 48, chord(n)[0][min(2, len(chord(n)[0]) - 1)] + 48)], 'warm', -10, 0, e, att=1.8, rel=2.5)
    s.add('cello', mel('B2:1.5 C#3:.5 D3:2 | E3:3 C#3:1 | D3:1.5 E3:.5 F#3:2 | G3:2 E3:2', 48, v=.6) + mel('B3:2 D4:2 | F#4:3 E4:1 | C#4:4 | A3:3 F#3:1 | G3:2 B3:2 | C#4:2 E4:2 | D4:2 F#4:2 | E4:4', 64, v=.6), -1, .35)
    s.add('harp', cut(arp(ch, [0, 2, 3, 4, 5, 4, 3, 2], .5, 45, 6, .46, accent=[1, .7, .75, .7, .9, .7, .75, .65]), 48, 176), -6, .3)
    s.add('oboe', mel(cutbars(TB, 0, 4), 64, v=.6), -1, -.1); s.add('strings', mel(cutbars(TB, 4, 8), 80, v=.7) + tr(mel(cutbars(TB, 4, 8), 80, v=.55), 12), 0, -.3)
    # everything comes home
    s.add('strings', octave(mel(T1, 96, v=.75) + mel(T2, 112, v=.8), .8), 1, -.3)
    s.add('horn', mel(T1, 96, v=.72) + mel(T2, 112, v=.76), -1, .05)
    s.add('horn', mel('D4:3 F#4:1 | C#4:3 E4:1 | F#4:4 | D4:2 B3:2 | D4:4 | D4:2 F#4:2 | G4:4 | E4:1 F#4:3', 96, v=.6), -5, .35)
    s.add('bone', mel('D3:4 | C#3:4 | B2:4 | G2:4 | F#2:4 | B2:4 | G2:4 | A2:1 D3:3', 96, v=.6), -6, .3)
    C = [n for l in parts(cut(ch, 80, 128), 4, 55, 78, None, .65, 5, .6) for n in l]
    s.pad(C, 'ah', -5, 0, [(80, .2), (96, .9), (128, .6)], att=.3, rel=1.4); s.add('ahh', C, -6, 0, [(80, .2), (96, .9), (128, .6)])
    s.add('timp', [(92 + i * .25, .3, 45, .15 + .035 * i) for i in range(16)] + [(96, 1, 38, .75), (104, 1, 35, .5), (112, 1, 42, .6), (124, 1, 45, .5), (125, 1, 38, .65)], -9, 0)
    s.add('orch', [(96, 3, 49, .7)], -14, .1); s.drum([(b, 1, 0, .6) for b in range(96, 128, 4)], 'big', -10)
    # each of them says goodbye
    s.add('marimba', cut(arp(ch, [0, 2, 1, 3, 2], .25, 57, 6, .34, dur=.3, cont=True), 128, 136), -9, .5)
    s.add('clar', mel('E4:.75 F#4:.75 A4:.5 B4:2', 128, v=.45), -4, .3); s.add('horn', mel('A3:1 E4:5', 134, v=.45), -3, -.45, wet=1.8)
    bells(s, [(136, 4, 62, .6), (138, 4, 69, .4), (140, 4, 64, .5), (142, 4, 69, .4)], -7)
    s.add('celesta', cut(arp(ch, [3, 5, 4, 2, 1], .5, 62, 7, .36, dur=1.2, cont=True, skip=.05), 144, 176), -7, -.35)
    s.sing(mel(T1, 144, v=.6) + mel('F#4:3 A4:1 | E5:2 F#5:2 | D5:1.5 E5:.5 B4:2 | A4:4', 160, v=.6), 0, .05, vowel='oo', val=.8)
    # and the tune, slower, lands at last
    s.add('piano', mel('F#4:2 A4:2 | E5:4 | D5:2 C#5:2 | D5:8', 176, v=.45) + [(188.02, 8, 38, .4), (188.05, 8, 50, .3), (188.1, 8, 57, .32), (188.16, 8, 66, .32), (190, 6, 81, .22), (191, 5, 86, .2)], 0, -.05)
    s.pad([(188, 9, p, .5) for p in (38, 50, 57, 62, 66)], 'warm', -8, 0, att=1.5, rel=4)
    s.add('slow', [(176, 4, 59, .4), (180, 4, 59, .4), (184, 2, 57, .4), (186, 2, 57, .4), (188, 8, 57, .4), (176, 8, 66, .4), (184, 2, 62, .4), (186, 2, 61, .4), (188, 8, 62, .4)], -9, -.2, [(176, .6), (188, .7), (197, 0)])


# ------------------------------------------------------------ the wakes

def boom(root=38):
    """The arrival itself: ground, iron and air at one instant."""
    n = int(5 * SR); t = np.arange(n) / SR; y = np.zeros((2, n))
    low = thump_(root - 12, 3.6) * 1.0; put(y, low, 0, 1.0)
    f = 58 + 150 * np.exp(-t / .05); put(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-6.91 * t / 1.6), 0, .8)
    nz = noise(n, 'boom', -2, 2); nz = eq(nz, 'hp60 lp5000'); y += nz / nz.std() * .16 * np.exp(-6.91 * t / 1.3)
    cr = eq(noise(n, 'crash', 0, 2), 'hp2500 lp13000 pk4000:-4:1'); y += cr / cr.std() * .07 * (1 - np.exp(-t / .002)) * np.exp(-6.91 * t / 4.5)
    put(y, modal(midi_hz(root), BELL, 5, 3), 0, .16); put(y, modal(midi_hz(root + 12), IRON[:8], 2, 4), 0, .07)
    return y


def wake(name, bpm, bpb, bars, tail, intro, chords, tunes, colour, at_bar):
    """12 seconds of something enormous deciding to wake, then all of it at once."""
    @piece('wake_' + name, bpm, bpb, bars, loop=False, tail=tail, lufs=-14, glue=False, fade_out=5)
    def _(s):
        A = at_bar * bpb; assert abs(float(s.sec(A)) - 12.0) < 1e-9
        bt = lambda sec: sec * SR / s.spb
        ci = prog(intro, bpb); ch = prog(chords, bpb, A); Z = ch[-1][0] + ch[-1][1]
        colour(s, A, ci, ch, bt)
        # the heart finds its beat
        t = .4; gap = 1.55; hb = []
        while t < 11.4:
            v = .4 + .45 * t / 12; hb += [(bt(t), 1, 0, v), (bt(t + min(.3, gap * .33)), 1, 0, v * .75)]; t += gap; gap = max(.46, gap * .9)
        s.drum(hb, 'heart', -11, 0, val=.4)
        # held breath: low fifths, then every string in the hall leaning upward
        x0 = [(0, .12), (bt(5), .3), (bt(9), .6), (bt(11.6), 1), (bt(11.8), .5), (bt(12), 0)]
        lo = [(b, L, chord(n)[1] + (36 if chord(n)[1] > 3 else 48), .6) for b, L, n in ci]
        s.pad(lo + [(b, L, p + 7 if (p + 7) % 12 in SCALE else p + 12, .4) for b, L, p, v in lo], 'strings', -10, 0, x0, att=1.2, rel=.35)
        s.pad(lo, 'warm', -9, 0, x0, att=1.2, rel=.35)
        half = [c for c in ci if c[0] + c[1] > A / 2 - .01]
        half = [(max(b, A / 2), b + L - max(b, A / 2), n) for b, L, n in half]
        s.add('trem', [(b, L * .97, p, .6) for (b, L, n), v in zip(half, lead(half, 4, 55, 84, [66 + i * 3 for i in range(len(half))])) for p in v], -9, 0, [(0, .05), (A / 2, .08), (bt(11.7), 1), (bt(11.85), .4), (A, 0)])
        r = np.linspace(0, 1, int(3.4 * SR))
        sw = eq(noise(len(r), 'swell', -1, 2), 'hp500 lp11000'); sw = sw / sw.std() * r ** 4 * np.clip((1 - r) / .012, 0, 1) * .10
        s.fx(sw, bt(12 - 3.45), -13, width=.5)
        s.add('timp', [(bt(9.0 + i * .11), .2, 45, .12 + .75 * (i / 26) ** 1.8) for i in range(26)], -10, 0, wet=.6)

        # 12.000 s
        s.fx(boom(), A, -1, val=.45)
        # one chord from the floor to the roof, struck and left to ring under the tune
        r0 = chord(ch[0][2]); W = [p for p in range(38, 92) if p % 12 in r0[0] and not (p < 57 and p % 12 == r0[2])]
        s.pad([(A, bt(3.2), p, 1 if p < 60 else .8) for p in W], 'strings', 1, 0, att=.012, rel=2.6, val=.6)
        s.pad([(A, bt(3.2), p, .8) for p in W if 54 < p < 82], 'ah', 0, 0, att=.02, rel=2.6, val=.6)
        s.add('bone', [(A, bt(2.6), p, 1) for p in W if p < 63], -1, .2, tight=True); s.add('trumpet', [(A, bt(2.2), p, .9) for p in W if 60 < p < 82], -5, 0, tight=True)
        s.add('strings', [(A, bt(3), p, 1) for p in W if p > 60], -2, 0, tight=True)
        s.add('orch', [(A, 4, 49, 1), (A, 4, 57, .9)], -8, .1, tight=True)
        tune = [n for tx, bar, kw in tunes for n in mel(tx, A + bar * bpb, **kw)]
        end = max(b + d for b, d, _, _ in tune)
        v = lambda g: [(b, d, p, min(1, x * g)) for b, d, p, x in tune]
        s.add('horn', v(1.2), 1, -.15); s.add('trumpet', v(1.05), -3, .15)
        s.add('strings', octave(v(1.1), .9), 1, -.35); s.pad(octave(v(1), .7), 'strings', -5, -.1, att=.1, rel=.8)
        f = [(A, .8), (A + (end - A) * .4, .75), (A + (end - A) * .7, .95), (end, .7), (bt(float(s.sec(end)) + 4), .3), (Z + 12, .15)]
        orch(s, ch, -3, 47, 79, expr=f, seed=len(name), alive=.7, v=.8)
        C = [n for l in parts(ch, 4, 54, 79, None, .8, 9, .5) for n in l]
        s.add('ahh', C, -3, 0, f); s.pad(C, 'ah', -2, 0, f, att=.06, rel=1.6, val=.5)
        B = bass(ch, 35, .85); s.add('bone', [(b, d, p if p > 40 else p, x) for b, d, p, x in B if b < end], -3, .3); s.add('tuba', [n for n in B if n[0] < end], -3, .1); s.pad([(b, d, p, x) for b, d, p, x in B], 'warm', -2, 0, f, att=.05, rel=1)
        s.drum([(A + k * bpb, 1, 0, 1 if k % 4 == 0 else .75) for k in range(int((end - A) / bpb) - 1)], 'big', -4, 0)
        s.add('timp', [(b, 1, p if p > 37 else p + 12, .85 if b == A else .55) for b, d, p, x in B if b < end - bpb], -9, 0, tight=True)
        s.add('harp', arp([c for c in ch if c[0] < end], [0, 2, 3, 4, 5, 6, 5, 4], .5 if bpb != 6 else 1, 45, 8, .6), -8, .4)
        # glow
        g = max(end, ch[-1][0])
        s.pad([(g - bpb * .5, Z - g + bpb * .5, p, .5) for p in (50, 57, 62, 66, 69)], 'oo', -9, 0, att=2, rel=6, val=.6)
        u = bt(1.0)
        s.add('celesta', [(g + u * .8, u * 2, 78, .4), (g + u * 1.3, u * 2, 81, .42), (g + u * 1.8, u * 4, 88, .45), (g + u * 4.4, u * 4, 86, .3)], -8, .1, wet=1.6)
        s.add('piano', [(g + u * .8, u * 2, 66, .4), (g + u * 1.3, u * 2, 69, .42), (g + u * 1.8, u * 4, 76, .45), (g + u * 4.4, u * 5, 74, .34)], -6, -.1, wet=1.6)
    return _


def col_marrow(s, A, ci, ch, bt):
    s.add('cello', mel('B2:1.5 C#3:.5 D3:2 | F#3:3 E3:1 | G3:1.5 A3:.5 B3:2 | C#4:3 -:1', 0, v=.5), -6, .25, [(0, .4), (A, 1)])
    s.add('harp', mel('F#4:.5 A4:.5 E5:3', 5, v=.35) + mel('F#4:.5 A4:.5 E5:3', 9, v=.45), -9, -.3)
    s.add('cello', tr(mel(T1, A, v=.8) + mel(T2, A + 16, v=.8), -12), -3, .3)


def col_thresher(s, A, ci, ch, bt):
    m = arp(ci, [0, 2, 1, 3, 2], .25, 52, 6, .5, dur=.3, accent=[1.1, .6, .8, .7, .6], cont=True)
    s.add('marimba', [n for n in m if n[0] >= 4 and n[0] < A - .4][::2], -8, -.5, [(0, .1), (A, 1)]); s.add('marimba', [n for n in m if n[0] >= 8 and n[0] < A - .4][1::2], -9, .5, [(0, .1), (A, 1)])
    s.add('clar', mel('F#4:1 A4:1 E5:4', 5, v=.4), -7, .2); s.add('flute', mel('F#5:1 A5:1 E6:3', 12, v=.45), -7, -.2)
    m = arp(ch, [0, 2, 1, 3, 2], .25, 57, 6, .6, dur=.3, accent=[1.1, .6, .8, .7, .6], cont=True); m = [n for n in m if n[0] < A + 44]
    s.add('marimba', m[::2], -5, -.55, [(A, 1), (A + 32, .9), (A + 44, .2)]); s.add('marimba', m[1::2], -5, .55, [(A, 1), (A + 32, .9), (A + 44, .2)])
    s.add('kit', [n for q, p, v in (('X..o..x...o.x.oo', 64, .8), ('..x..o..x.x..o..', 63, .6), ('o.x.o,x.o.x.oox.', 60, .5)) for n in hits(q, .25, A, 32, p, v)], -7, -.3)
    s.add('flute', mel('E5:.75 F#5:.75 A5:.5 B5:2 | A5:.75 B5:.75 C#6:.5 E6:2 | D6:1 B5:1 A5:2', A + 32, v=.55), -4, -.2)


def col_heron(s, A, ci, ch, bt):
    s.add('horn', mel('A3:1.5 E4:6', 1.5, v=.45) + mel('A3:1.5 D4:1.5 A4:6', 12, v=.6), -4, -.4, wet=1.6)
    s.add('horn', mel('A3:1.5 E4:5', 4.5, v=.2), -14, .7, wet=2.5, spec='lp1200')
    s.add('flute', mel('F#5:1.5 A5:1.5 E6:5', 10, v=.42), -7, .2, wet=1.4)
    f = arp(ch, [0, 1, 2, 3, 4, 3, 2, 3, 4, 3, 2, 1], .25, 57, 6, .6, dur=.2, accent=[1.15, .6, .7, .65, 1, .6, .7, .65, 1, .6, .7, .6]); s.add('spicc', [n for n in f if n[0] < A + 46], -4, -.4, [(A, 1), (A + 36, .8), (A + 46, .3)])
    s.add('spicc', [n for n in arp(ci, [0, 1, 2, 3, 2, 1], .25, 57, 5, .5, dur=.2) if A / 2 <= n[0] < A - .5], -9, -.4, [(A / 2, .15), (A, 1)])


def col_wether(s, A, ci, ch, bt):
    bells(s, [(0, 6, 62, .4), (9, 6, 69, .35), (15, 6, 74, .4), (21, 6, 76, .45), (27, 6, 78, .5), (30, 6, 81, .55), (33, 6, 83, .6)], -8)
    M = [n for l in parts(ci, 4, 40, 62, None, .6, 51, .5) for n in l]
    s.pad([(b, d * .98, p, v) for b, d, p, v in M], 'mm', -6, 0, [(0, .2), (A * .9, 1), (A - .5, .6), (A, 0)], att=1, rel=.3, val=.5)
    s.add('dulcimer', mel('F#4:1 A4:2 E5:6', 12, v=.4), -7, -.2)
    bells(s, [(A + 3 * k, 6, m, .8) for k, m in enumerate((74, 69, 76, 73, 74, 66, 71, 67, 66, 69, 74, 71, 67, 71, 69, 74, 79, 74, 81, 76, 78, 74, 76, 73))], -4, dec=.8)
    s.add('guitar', [n for n in arp(ch, [0, 2, 3, 4, 3, 2], 1, 45, 6, .6, dur=2) if n[0] < A + 72], -9, .4)


def col_widow(s, A, ci, ch, bt):
    s.add('celesta', [n for n in arp(ci, [3, 5, 4, 2, 1], .5, 62, 7, .36, dur=1, cont=True) if n[0] < A - .5], -8, -.3, [(0, .3), (A, 1)])
    s.sing(mel('F#4:1 A4:1 E5:4', 5, v=.4), -5, .05, vowel='oo', val=1.0)
    s.add('celesta', [n for n in arp(ch, [3, 5, 4, 2, 1], .25, 74, 7, .5, dur=.6, cont=True) if n[0] < A + 32], -8, .4)
    s.sing(mel('D5:4 | C#5:2 E5:2 | F#5:4 | A5:2 F#5:2 | D5:2 F#5:2 | F#5:2 A5:2 | G5:4 | E5:1 F#5:5', A, v=.85), -1, .05, vowel='ah', val=.7, seed=12)
    s.add('glock', [(A + k * 2, 2, m, .5) for k, m in enumerate((90, 93, 88, 93, 86, 90, 88, 85, 90, 93, 95, 90, 86, 88, 86, 90))], -12, -.4)


LAST = ' Gmaj9 A/G Dadd9:2'
wake('marrow', 80, 4, 14, 2, 'Bm Bm Gmaj7 A7sus4', H1 + ' ' + H2 + ' Gmaj7/D Dadd9', [(T1, 0, {'v': .75}), (T2, 4, {'v': .78})], col_marrow, 4)
wake('thresher', 100, 4, 17, 2, 'Em7 Em7 Em7 Gmaj7 A7sus4', H1 + ' D/F# Bm7 Gmaj7 Asus4:.25 D:.75 Gmaj9 A/G Gmaj9 Dadd9', [(T1, 0, {'v': .75}), (T2, 4, {'v': .78})], col_thresher, 5)
wake('heron', 120, 3, 28, 1, 'A5:4 D/A:2 A7sus4:2', 'D:2 A/C#:2 Bm7:2 Gmaj7:2 D/F#:2 Bm7:2 Gmaj7:2 Asus4:1/2 D:3/2 Gmaj7/D:2 Dadd9:2', [(T1, 0, {'v': .75, 'stretch': 1.5}), (T2, 8, {'v': .78, 'stretch': 1.5})], col_heron, 8)
wake('wether', 180, 6, 20, 3, 'D G/D D G/D Em9 A7sus4', H1.replace('Gmaj7', 'Gadd9') + ' D/F# Bm7 Gmaj7 Asus4:1/3 D:2/3 Em9 A7 Gmaj9 Asus4:1/3 D:2/3 G/D Dadd9',
     [(J1, 0, {'v': .75}), (J2, 4, {'v': .78}), ('G4:3 B4:3 | E5:3 G5:3 | F#5:3 D5:2 B4:1 | A4:2 D5:4', 8, {'v': .8})], col_wether, 6)
# the last of the five opens on G, not D: the same first note is now the bright seventh, and home comes only at the end
wake('widow', 80, 4, 14, 2, 'F#m7 Gmaj7 F#m7 A7sus4', 'Gmaj7 A Bm7 F#m7 Gmaj7 Bm7 Gmaj7 Asus4:.25 D:.75 Gmaj7/D Dadd9', [(T1, 0, {'v': .75}), (T2, 4, {'v': .78})], col_widow, 4)


# ------------------------------------------------------------ run

def build(name):
    bpm, bpb, bars, loop, tail, fn, kw = SCORE[name]
    s = Song(name, bpm, bpb, bars, loop, tail)
    fn(s)
    layers = sorted({k[0] for k in s.bus})
    names = {L: f'{name}_{L}' for L in layers} if len(layers) > 1 else None
    s.finish(kw.pop('lufs', -16), layers, names, **kw)


def check(name):
    """Reads the score without playing it: wrong notes and held semitone rubs, bar by bar."""
    bpm, bpb, bars, loop, tail, fn, kw = SCORE[name]
    s = Song(name, bpm, bpb, bars, loop, tail); s.dry = True
    fn(s)
    for n in s.log:
        if n[4] % 12 not in SCALE: print(f'  {name} bar {n[2] // bpb + 1:.0f}: {n[0]} plays {n[4]}, outside the family')
        if loop and n[2] >= bars * bpb: print(f'  {name}: {n[0]} starts after the end (beat {n[2]})')
    seen = {}
    lg = [n for n in s.log if n[3] >= .9]
    for i, x in enumerate(lg):
        for y in lg[i + 1:]:
            ov = min(x[2] + x[3], y[2] + y[3]) - max(x[2], y[2])
            iv = abs(x[4] - y[4])
            if ov >= 1 and iv in (1, 13) and (iv == 13 or min(x[4], y[4]) < 62):
                k = (int(max(x[2], y[2]) // bpb) + 1, min(x[4], y[4]), max(x[4], y[4]))
                seen.setdefault(k, set()).update((x[0], y[0]))
    print(f'{name}: {len(s.log)} notes, {len(seen)} rubs')
    for k, w in sorted(seen.items()): print(f'  bar {k[0]}: {k[1]} against {k[2]}  {sorted(w)}')


def write_list():
    """list.json, measured from the files themselves."""
    import glob, json
    secs = lambda f: round(np.atleast_2d(load(f)).shape[-1] / SR, 4)
    out = {'sfx': {}, 'loop': {}, 'voice': {}, 'music': {}}
    for k in ('sfx', 'voice'):
        for f in sorted(glob.glob(f'{OUT}/{k}/*.ogg')):
            n = os.path.basename(f)[:-4].rsplit('_', 1)[0]; out[k][n] = out[k].get(n, 0) + 1
    for f in sorted(glob.glob(f'{OUT}/loop/*.ogg')): out['loop'][os.path.basename(f)[:-4]] = secs(f)
    for name, (bpm, bpb, bars, loop, tail, fn, kw) in SCORE.items():
        for f in sorted(glob.glob(f'{OUT}/music/{name}.ogg') + glob.glob(f'{OUT}/music/{name}_[ab].ogg')):
            L = secs(f); bar = bpb * 60 / bpm
            assert abs(L - bar * bars - tail) < 1e-4, f'{f} is {L} s'
            out['music'][os.path.basename(f)[:-4]] = {'len': L, 'bpm': bpm if bpb != 6 else bpm // 3, 'loop': loop, 'bar': round(bar, 6)}
    json.dump(out, open(OUT + '/list.json', 'w'), indent=1)
    print({k: len(v) for k, v in out.items()})


if __name__ == '__main__':
    a = sys.argv[1:]
    if a == ['list']:
        write_list(); sys.exit()
    if a and a[0] == 'check':
        for n in SCORE:
            if len(a) == 1 or n in a: check(n)
        sys.exit()
    for n in SCORE:
        if not a or n in a:
            build(n)
    write_list()
