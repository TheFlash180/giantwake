"""The orchestra: notes in, finished stereo out. Used by make_music.py.

Instruments are the MIT-licensed FluidR3 soundfont played by fluidsynth, one stem each, always layered with our own
synthesis, then placed in our own reverb rooms. Everything is written on beats; tails are folded round for loops.
"""
import re, itertools
from fractions import Fraction
from audio_kit import *

PC = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
SCALE = [1, 2, 4, 6, 7, 9, 11]          # the one family every piece lives in: two sharps


def nn(s):
    m = re.match(r'([A-G])([#b]?)(-?\d)$', s)
    return PC[m[1]] + {'#': 1, 'b': -1, '': 0}[m[2]] + 12 * (int(m[3]) + 1)


def mel(txt, at=0, tr=0, v=.7, stretch=1.0, shape=.12):
    """'F#4:3 A4:1 | E5:4' -> notes. '-' rests, '^' after a note accents it. Phrases get a gentle arch."""
    out = []; b = at
    for w in txt.split():
        if w == '|':
            continue
        n, d = w.split(':'); acc = n.endswith('^'); n = n.rstrip('^'); d = float(d) * stretch
        if n != '-':
            out.append([b, d, nn(n) + tr, v + (.12 if acc else 0)])
        b += d
    L = max(b - at, 1e-6); hi = [n[2] for n in out]; mean = sum(hi) / max(1, len(hi))
    for n in out:
        n[3] += shape * (np.sin(np.pi * min(1, (n[0] - at) / L)) - .5) + .008 * (n[2] - mean)
    return [tuple(n) for n in out]


QUAL = {'': [0, 4, 7], 'm': [0, 3, 7], 'm7': [0, 3, 7, 10], 'maj7': [0, 4, 7, 11], '7': [0, 4, 7, 10], 'add9': [0, 4, 7, 2], 'madd9': [0, 3, 7, 2],
        'm9': [0, 3, 10, 2], 'maj9': [0, 4, 11, 2], 'sus4': [0, 5, 7], 'sus2': [0, 2, 7], '5': [0, 7], '6': [0, 4, 7, 9], 'm11': [0, 3, 10, 5],
        '7sus4': [0, 5, 7, 10], '69': [0, 4, 9, 2], 'm6': [0, 3, 7, 9]}


def chord(s):
    """-> (pitch classes with the root first, bass pitch class, index of the third or None)"""
    a, _, b = s.partition('/')
    m = re.match(r'([A-G])([#b]?)(.*)$', a)
    r = (PC[m[1]] + {'#': 1, 'b': -1, '': 0}[m[2]]) % 12
    q = QUAL[m[3]]
    pcs = [(r + i) % 12 for i in q]
    third = (r + q[1]) % 12 if q[1] in (3, 4) else None
    return pcs, (nn(b + '4') % 12 if b else r), third


def prog(txt, bpb, at=0):
    """'D A/C# | Bm7:2 G' -> [(beat, beats, name)]; each chord one bar unless ':bars'."""
    out = []; b = at
    for w in txt.replace('|', ' ').split():
        n, _, d = w.partition(':'); L = float(Fraction(d or 1) * bpb)
        out.append((b, L, n)); b += L
    return out


def lead(ch, n=4, lo=48, hi=76, top=None, seed=0):
    """Real part-writing: the smoothest set of voicings for a chord list, no parallel fifths or octaves,
    thirds not doubled, open below and closer above. top = wished-for highest note per chord (or None)."""
    V = []; C = []
    for k, (b, L, name) in enumerate(ch):
        pcs, bass, third = chord(name)
        cand = [p for p in range(lo, hi + 1) if p % 12 in pcs]
        vs = np.array([v for v in itertools.combinations(cand, n) if max(np.diff(v), default=0) <= 12 and min(np.diff(v), default=9) >= 2])
        c = np.zeros(len(vs)); m = vs % 12
        for j, p in enumerate(pcs):
            have = (m == p).sum(1)
            c += np.where(have == 0, 2.0 if (j == 2 and len(pcs) > 3) else 7, 0)
            if p == third: c += np.where(have > 1, 5, 0)
        c += ((vs[:, 1] - vs[:, 0] < 5) & (vs[:, 0] < 53)) * 5
        for i, j in itertools.combinations(range(n), 2):
            iv = vs[:, j] - vs[:, i]
            c += (iv == 13) * 16 + ((iv == 1) & (vs[:, i] < 62)) * 16
        c += np.abs(vs.mean(1) - (lo + hi) / 2) * .35
        if top and top[k]:
            c += np.abs(vs[:, -1] - top[k]) * 1.6
        V.append(vs); C.append(c)
    cost = C[0]; back = []
    for k in range(1, len(V)):
        A, B = V[k - 1], V[k]
        d = B[None] - A[:, None]
        ad = np.abs(d)
        t = ad.sum(-1) + .6 * (np.maximum(0, ad - 4) ** 1.5).sum(-1)
        for i, j in itertools.combinations(range(n), 2):
            ia = (A[:, j] - A[:, i]) % 12; ib = (B[:, j] - B[:, i]) % 12
            par = ((ia[:, None] == ib[None]) & ((ib[None] == 0) | (ib[None] == 7)) & (d[..., i] * d[..., j] > 0))
            t += par * 14
        t += (np.all(d > 0, -1) | np.all(d < 0, -1)) * 5
        tot = cost[:, None] + t
        back.append(tot.argmin(0)); cost = tot.min(0) + C[k]
    i = int(cost.argmin()); path = [i]
    for bk in reversed(back):
        i = int(bk[i]); path.append(i)
    path.reverse()
    return [V[k][path[k]].tolist() for k in range(len(V))]


def parts(ch, n=4, lo=48, hi=76, top=None, v=.55, seed=1, alive=.5, tie=True):
    """Voices as lines: common tones held, thirds filled with passing notes, some steps down delayed as suspensions."""
    r = rng(seed); W = lead(ch, n, lo, hi, top); out = []
    for i in range(n):
        line = []
        for k, (b, L, name) in enumerate(ch):
            p = W[k][i]; s, e = b, b + L
            if line and tie and line[-1][2] == p and abs(line[-1][0] + line[-1][1] - s) < 1e-6 and line[-1][1] < 3 * L:
                line[-1][1] += L
            else:
                if line and 1 <= line[-1][2] - p <= 2 and r.random() < alive * .6 and L >= 2 and abs(line[-1][0] + line[-1][1] - s) < 1e-6:
                    h = min(1, L / 4); line[-1][1] += h; s += h; 
                line.append([s, e - s, p, v])
            if k + 1 < len(ch):
                q = W[k + 1][i]; gap = q - p
                if 3 <= abs(gap) <= 4 and r.random() < alive and line[-1][1] >= 2:
                    mid = [x for x in range(min(p, q) + 1, max(p, q)) if x % 12 in SCALE]
                    if mid:
                        h = min(1, L / 4); line[-1][1] -= h
                        line.append([e - h, h, mid[len(mid) // 2], v * .9])
        out.append([tuple(x) for x in line])
    return out


def bass(ch, lo=36, v=.6, rhythm=None):
    """Bass line: nearest octave to the last note, kept in lo..lo+14."""
    out = []; last = lo + 5
    for b, L, name in ch:
        pc = chord(name)[1]
        c = [p for p in range(lo, lo + 15) if p % 12 == pc]
        p = min(c, key=lambda x: abs(x - last)); last = p
        for s, d, g in (rhythm or [(0, L, 1)]):
            if s < L: out.append((b + s, min(d, L - s), p, v * g))
    return out


def arp(ch, pat, step, lo=50, n=6, v=.5, dur=None, accent=None, skip=None, seed=0, cont=False):
    """Broken chords. pat = indices into the chord's notes stacked up from lo; accent = levels per step."""
    out = []; r = rng(seed); k = 0          # cont: the figure runs on over the bar-lines
    for b, L, name in ch:
        pcs, _, _ = chord(name)
        st = [p for p in range(lo, lo + 40) if p % 12 in pcs][:max(pat) + 1 if max(pat) >= n else n]
        k = k if cont else 0; t = 0
        while t < L - 1e-6:
            q = pat[k % len(pat)]
            if q >= 0 and not (skip and r.random() < skip):
                out.append((b + t, dur or step * 1.6, st[q], v * (accent[k % len(accent)] if accent else 1)))
            k += 1; t += step
    return out


def hits(pat, step, at, L, pitch, v=.7):
    """'x..X.o' drum pattern repeated for L beats: X loud, x normal, o soft."""
    out = []; k = 0; t = 0
    while t < L - 1e-6:
        c = pat[k % len(pat)]
        if c != '.': out.append((at + t, step, pitch, v * {'X': 1.25, 'x': 1, 'o': .6, ',': .4}[c]))
        k += 1; t += step
    return out


def tr(notes, semis=0, at=0, v=1.0, stretch=1.0):
    return [(b * stretch + at, d * stretch, p + semis, g * v) for b, d, p, g in notes]


def cut(notes, a, b):
    return [n for n in notes if a <= n[0] < b]


# name: (program, bank, eq, valley send, hall send, width/pan spread, human ms, desks, vibrato, attack lead ms)
I = {
    'piano':   (0, 0, 'hp45 pk260:-2.5:.8 lp3400 hs2500:-4', .45, .25, .5, 9, 1, 0, 0),
    'piano2':  (0, 0, 'hp45 pk260:-2:.8 hs6000:-4', .28, .25, .6, 8, 1, 0, 0),
    'celesta': (8, 0, 'hp200 hs6000:-3', .35, .3, .5, 7, 1, 0, 0),
    'glock':   (9, 0, 'hp300 hs5000:-6', .4, .2, .4, 6, 1, 0, 0),
    'box':     (10, 0, 'hp200 hs5500:-5', .4, .2, .4, 8, 1, 0, 0),
    'vibes':   (11, 0, 'hp120 hs5000:-3', .35, .3, .5, 8, 1, 0, 0),
    'marimba': (12, 0, 'hp70 pk300:-2:1 pk2500:2:.8', .10, .28, .3, 5, 1, 0, 0),
    'tubular': (14, 0, 'hp90 hs5000:-5', .4, .2, .5, 8, 1, 0, 0),
    'dulcimer': (15, 0, 'hp120 pk3500:-3:1', .18, .3, .4, 7, 1, 0, 0),
    'guitar':  (24, 0, 'hp80 pk220:-3:1', .14, .3, .3, 9, 1, 0, 0),
    'mandolin': (25, 16, 'hp180 pk3500:-3:1', .14, .3, .3, 7, 1, 0, 0),
    'violin':  (40, 0, 'hp180 pk3200:-5:1 hs6000:-4', .35, .3, .2, 14, 1, 45, 40),
    'viola':   (41, 0, 'hp120 pk3000:-4:1 hs6000:-4', .3, .3, .2, 14, 1, 40, 40),
    'cello':   (42, 0, 'hp55 pk300:-2:1 pk2800:-4:1 hs6000:-4', .35, .3, .2, 14, 1, 45, 40),
    'basses':  (43, 0, 'hp32 lp1800', .2, .25, .3, 14, 2, 0, 40),
    'trem':    (44, 0, 'hp150 pk3000:-3:1 hs7000:-3', .3, .35, .8, 12, 2, 0, 20),
    'pizz':    (45, 0, 'hp70 pk300:-2:1', .14, .38, .7, 9, 2, 0, 0),
    'harp':    (46, 0, 'hp60 pk260:-2:1', .3, .35, .7, 9, 1, 0, 0),
    'timp':    (47, 0, 'hp35 pk220:-2:1', .3, .3, .3, 6, 1, 0, 0),
    'strings': (48, 0, 'hp60 pk320:-3:.9 pk3200:-2:.8 hs6500:2', .28, .38, .9, 16, 2, 0, 50),
    'slow':    (49, 0, 'hp60 pk320:-3:.9 pk3200:-1.5:.8 hs6500:2', .35, .38, .9, 18, 2, 0, 90),
    'spicc':   (48, 0, 'hp70 pk320:-4:.9 pk1800:2:.9', .10, .35, .8, 7, 2, 0, 25),
    'ahh':     (52, 0, 'hp90 pk400:-2:.8 pk3000:-4:.8 hs7000:-4', .5, .3, .9, 20, 2, 0, 60),
    'ohh':     (53, 0, 'hp80 pk400:-2:.8 lp5000', .5, .3, .9, 20, 2, 0, 60),
    'trumpet': (56, 0, 'hp180 pk3000:-4:1 hs6000:-4', .3, .35, .3, 9, 2, 0, 15),
    'bone':    (57, 0, 'hp60 pk300:-2:1 pk3000:-3:1', .28, .35, .5, 10, 2, 0, 20),
    'tuba':    (58, 0, 'hp35 lp2500', .25, .3, .2, 10, 1, 0, 25),
    'horn':    (60, 0, 'hp70 pk350:-2.5:1 pk2800:-2:1', .5, .3, .5, 13, 2, 0, 35),
    'oboe':    (68, 0, 'hp200 pk3000:-4:1', .3, .35, .2, 12, 1, 35, 25),
    'enghorn': (69, 0, 'hp150 pk2800:-3:1', .35, .35, .2, 13, 1, 35, 25),
    'bassoon': (70, 0, 'hp60 pk2500:-2:1', .2, .35, .2, 9, 1, 15, 20),
    'clar':    (71, 0, 'hp130 pk3000:-3:1', .3, .35, .2, 11, 1, 12, 20),
    'picc':    (72, 0, 'hp400 pk3500:-4:1 hs7000:-4', .3, .35, .2, 9, 1, 25, 15),
    'flute':   (73, 0, 'hp220 pk3200:-3:1 hs8000:-2', .45, .3, .2, 12, 1, 35, 25),
    'recorder': (74, 0, 'hp250 pk3200:-4:1', .3, .35, .2, 10, 1, 20, 15),
    'shaku':   (77, 0, 'hp220 pk3200:-3:1', .5, .2, .2, 14, 1, 20, 20),
    'ocarina': (79, 0, 'hp220 lp6000', .4, .3, .2, 12, 1, 25, 15),
    'kalimba': (108, 0, 'hp120', .2, .3, .4, 6, 1, 0, 0),
    'taiko':   (116, 0, 'hp32 pk250:-3:1', .25, .3, .5, 6, 2, 0, 0),
    'bdrum':   (116, 8, 'hp28 lp3000', .35, .2, .3, 5, 1, 0, 0),
    'kit':     (0, 128, 'hp60 pk4000:-3:.8', .10, .3, .4, 5, 1, 0, 0),
    'orch':    (48, 128, 'hp40 pk4000:-3:.8', .3, .3, .6, 4, 1, 0, 0),
}


def _vlq(x):
    b = [x & 127]
    while x > 127:
        x >>= 7; b.append((x & 127) | 128)
    return bytes(reversed(b))


def midi(ev, end):
    """ev = [(ms, bytes)] -> a one-track file with 1 tick = 1 ms."""
    ev = sorted(ev, key=lambda e: (e[0], e[1][0] & 0xF0 != 0x80))
    t = 0; d = b'\0\xff\x51\x03' + (500000).to_bytes(3, 'big')
    for ms, b in ev:
        d += _vlq(max(0, ms - t)) + b; t = max(t, ms)
    d += _vlq(max(1, end - t)) + b'\xb0\x7b\0' + b'\0\xff\x2f\0'
    return b'MThd' + (6).to_bytes(4, 'big') + bytes([0, 0, 0, 1]) + (500).to_bytes(2, 'big') + b'MTrk' + len(d).to_bytes(4, 'big') + d


def play(prog_, bank, notes, expr, vib, cents, end):
    """notes = [(sec, dur, midi, vel 0..1)], expr = fn(sec array) -> 0..1. Returns (2, n), cached on disk."""
    drum = bank == 128; ch = 9 if drum else 0
    ev = [(0, bytes([0xB0 | ch, 0, bank if not drum else 0])), (0, bytes([0xC0 | ch, prog_])), (0, bytes([0xB0 | ch, 7, 110])), (0, bytes([0xB0 | ch, 10, 64])),
          (0, bytes([0xB0 | ch, 91, 0])), (0, bytes([0xB0 | ch, 93, 0]))]
    pb = int(8192 + cents / 200 * 8192); ev.append((0, bytes([0xE0 | ch, pb & 127, pb >> 7])))
    t = np.arange(0, end, .03); e = np.clip(expr(t), 0.02, 1); last = -1
    for a, b in zip(t, e):
        c = int(round(127 * b ** .75))
        if c != last: ev.append((int(a * 1000), bytes([0xB0 | ch, 11, c]))); last = c
    byp = {}
    for s, d, p, v in sorted(notes):
        s = max(0, s); on = int(round(s * 1000)); off = int(round((s + max(d, .03)) * 1000)); p = int(p)
        if p in byp and byp[p][0] > on - 5:      # same key again: let go first
            ev[byp[p][1]] = (max(byp[p][2] + 10, on - 8), ev[byp[p][1]][1])
        ev.append((on, bytes([0x90 | ch, p, int(np.clip(v * 127, 1, 127))])))
        ev.append((off, bytes([0x80 | ch, p, 0]))); byp[p] = (off, len(ev) - 1, on)
        if vib and d > .5:
            ev.append((on, bytes([0xB0 | ch, 1, 0])))
            for q in range(6):
                w = s + .22 + q * min(.12, d / 10)
                if w < s + d - .05: ev.append((int(w * 1000), bytes([0xB0 | ch, 1, int(vib * (q + 1) / 6)])))
    m = midi(ev, int((end + 4) * 1000))
    h = hashlib.md5(m).hexdigest(); f = f'{TMP}/{h}'
    if not os.path.exists(f + '.npy'):
        open(f + '.mid', 'wb').write(m)
        subprocess.run(['fluidsynth', '-ni', '-q', '-R', '0', '-C', '0', '-g', '0.6', '-r', '44100', '-o', 'synth.polyphony=512', '-T', 'raw', '-O', 'float', '-F', f + '.raw', SF2, f + '.mid'],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        x = np.fromfile(f + '.raw', '<f4').reshape(-1, 2).T
        np.save(f + '.npy', x.astype(np.float32)); os.remove(f + '.raw'); os.remove(f + '.mid')
    return np.load(f + '.npy').astype(float)


_pads = {}


def pad_note(m, kind, L, seed):
    k = (m, kind)
    if k not in _pads:
        _pads[k] = pad_wave(midi_hz(m), 9.0, kind, f'pad{m}{kind}', {'strings': 26, 'warm': 14, 'air': 20, 'organ': 8}.get(kind, 34), .8)
    w = _pads[k]; o = rng(seed).integers(w.shape[1])
    return np.take(w, (np.arange(L) + o) % w.shape[1], axis=1)


class Song:
    def __init__(s, name, bpm, bpb, bars, loop=True, tail=0.0, swing=0.0):
        s.name, s.bpm, s.bpb, s.bars, s.loop = name, bpm, bpb, bars, loop
        s.spb = SR * 60 / bpm
        assert abs(s.spb - round(s.spb)) < 1e-6, f'{name}: beat is not a whole number of samples'
        s.n = int(round(s.spb * bpb * bars)) + int(tail * SR)
        s.N = s.n + 14 * SR
        s.bus = {}; s.seed = 0; s.log = []; s.dry = False       # dry: only write down the notes, for check_score

    def sec(s, b): return np.asarray(b, float) * s.spb / SR

    def _bus(s, layer, key):
        k = (layer, key)
        if k not in s.bus: s.bus[k] = np.zeros((2, s.N))
        return s.bus[k]

    def _mix(s, layer, x, at, vol, pan, width, val, hall, spec, rev=1.0, level=True):
        x = eq(x, spec) if spec else x
        if level: vol = vol - 23 - lufs(x)      # so `vol` always means loudness against the lead line
        m, d = (x[0] + x[1]) / 2, (x[0] - x[1]) / 2
        # width by a short decorrelating delay on the side, so it still sums to mono
        k = int(.011 * SR); dl = np.concatenate([np.zeros(k), m[:-k]]) if len(m) > k else m * 0
        sd = d + .55 * width * signal.lfilter([-.5, 1], [1, -.5], dl)
        l, r = m + sd, m - sd
        a = (pan + 1) * np.pi / 4
        y = np.stack([l * np.cos(a), r * np.sin(a)]) * 1.414 * db(vol)
        i = int(at)
        for key, g in (('dry', 1), ('valley', val * rev), ('hall', hall * rev)):
            if g: put(s._bus(layer, key), y, i, g)

    def add(s, inst, notes, vol=0, pan=0, expr=None, layer='a', leg=1.0, wet=1.0, spec=None, swell=None, tight=False, cents=0):
        """Play notes [(beat, beats, midi, vel)] on an instrument. expr = [(beat, 0..1)] ; swell = fn or None."""
        if not notes: return
        s.log += [(inst, layer, b, d, m, v, vol) for b, d, m, v in notes if I[inst][1] != 128 and inst not in ('taiko', 'bdrum')]
        if s.dry: s._bus(layer, 'dry'); return
        p, bank, e, val, hall, width, hum, desks, vib, early = I[inst]
        s.seed += 1
        for q in range(desks):
            r = rng(f'{s.name}{inst}{s.seed}{q}')
            dr = r.normal(size=400); dr = np.convolve(dr, np.ones(12) / 12, 'same') * 2
            ns = []
            for b, d, m, v in notes:
                t = s.sec(b); h = 0 if tight else (r.normal() * hum * .6 + dr[int(b) % 400] * hum * .5) / 1000
                t2 = t + h - (0 if tight else early / 1000)
                if s.loop and t2 < 0: t2 += s.n / SR
                ns.append((t2, float(s.sec(d)) * leg * r.uniform(.96, 1.01), m, np.clip(v * r.uniform(.93, 1.05), .02, 1)))
            if expr:
                xs = [(float(s.sec(b)), g) for b, g in expr]
                xs = [(-1, xs[0][1])] + xs + [(1e4, xs[-1][1])]
                fn = lambda t: interp(t, xs)
            else:
                fn = lambda t: np.ones(len(t))
            x = play(p, bank, ns, fn, vib, cents + ((q * 2 - 1) * 5 if desks > 1 else 0), max(a + b for a, b, _, _ in ns) + .5)[:, :s.N]
            s._mix(layer, x, 0, vol - (3 if desks > 1 else 0), np.clip(pan + (q * 2 - 1) * width * .45 if desks > 1 else pan, -1, 1), width * .6, val * wet, hall * wet,
                   e + (' ' + spec if spec else ''))

    def pad(s, notes, kind='strings', vol=0, pan=0, expr=None, layer='a', att=1.2, rel=1.8, spec=None, val=.35, hall=.2, width=1.0):
        """Our own smeared ensemble. att/rel in seconds; notes overlap so chords melt into each other."""
        if not notes: return
        s.log += [('pad ' + kind, layer, b, d, m, v, vol) for b, d, m, v in notes]
        if s.dry: return
        s.seed += 1
        buf = np.zeros((2, s.N))
        for k, (b, d, m, v) in enumerate(notes):
            L = int((float(s.sec(d)) + rel) * SR)
            x = pad_note(m, kind, L, f'{s.name}{s.seed}{k}') * adsr(L, min(att, L / SR * .45), min(rel * 1.3, L / SR * .5), .3) * v
            put(buf, x, float(s.sec(b)) * SR)
        if expr:
            xs = [(float(s.sec(b)), g) for b, g in expr]; xs = [(-1, xs[0][1])] + xs + [(1e4, xs[-1][1])]
            buf *= interp(np.arange(s.N) / SR, xs)
        m, d = (buf[0] + buf[1]) / 2, (buf[0] - buf[1]) / 2 * width
        s._mix(layer, np.stack([m + d, m - d]), 0, vol, pan, 0, val, hall, spec or 'hp50 pk300:-3:.8')

    def sing(s, notes, vol=0, pan=0, layer='a', vowel='ah', val=.6, hall=.2, vib=.32, breath=.10, seed=5):
        """A solo voice of our own: one breath per slur, sliding between notes, vibrato that arrives late."""
        s.log += [('voice', layer, b, d, m, v, vol) for b, d, m, v in notes]
        if s.dry: return
        s.seed += 1; buf = np.zeros(s.N)
        ph = []
        for n in sorted(notes):
            if ph and n[0] - (ph[-1][-1][0] + ph[-1][-1][1]) < .02: ph[-1].append(n)
            else: ph.append([n])
        F = VOWEL[vowel]
        for j, p in enumerate(ph):
            t0 = float(s.sec(p[0][0])); L = float(s.sec(p[-1][0] + p[-1][1])) - t0 + .5
            t = T(L); n = len(t)
            pts = [(0, p[0][2] - .7)]; amp = [(0, 0), (.16, p[0][3])]
            vb = np.zeros(n)
            for q, (b, d, m, v) in enumerate(p):
                a = float(s.sec(b)) - t0; e = a + float(s.sec(d))
                g = min(.09, (e - a) * .3)
                pts += [(a + g * (1 if q else .9), m), (max(a + g + .01, e - .05), m)]
                amp += [(a + max(.18, (e - a) * .45), v), (e - .02 if e - .02 > a + max(.18, (e - a) * .45) else a + max(.19, (e - a) * .46), v * .86)]
                vb += np.clip((t - a - .3) / .5, 0, 1) * (t >= a) * (t < e)
            pts.append((L, p[-1][2] - .4)); amp.append((L, 0))
            pts = sorted(set(pts)); amp = sorted(set(amp))
            m = interp(t, pts) + vib * signal.sosfiltfilt(signal.butter(1, 4, fs=SR, output='sos'), vb) * np.sin(2 * np.pi * np.cumsum(5.2 + .5 * slow(n, f'{seed}{j}', 1)) / SR)
            f = midi_hz(m); a = interp(t, amp)

            def tone(k, fk):
                # singers tune the mouth to the note when it goes high
                fs = [(np.maximum(F[0][0], f[::32][:len(fk)] * 1.02), F[0][1], F[0][2] * 1.3)] + [(c, g * 1.2, w) for c, g, w in F[1:]]
                return formant(fk, fs) / k ** .8
            y = sum(glide_tone(f, tone, f'{seed}{j}{q}', 22, detune=dt, jitter=.5) * g for q, (dt, g) in enumerate(((0, 1), (7, .35), (-8, .35))))
            nb = eq(noise(n, f'{seed}{j}b', -1), 'hp900 lp6500'); y = y / (y.std() + 1e-9) + breath * nb
            y = y * a ** 1.4 * .1
            put(buf, y, t0 * SR)
        s._mix(layer, np.stack([buf, buf]), 0, vol, pan, .1, val, hall, 'hp180 pk3200:-2:1')

    def fx(s, x, beat, vol=0, pan=0, layer='a', val=.3, hall=.2, spec=None, width=0, level=False):
        """Any signal of our own, placed on a beat to the sample."""
        if s.dry: return
        x = np.stack([x, x]) if x.ndim == 1 else x
        s._mix(layer, x, int(round(beat * s.spb)), vol, pan, width, val, hall, spec, level=level)

    def drum(s, notes, kind='big', vol=0, pan=0, layer='a', val=.3, hall=.25):
        """Our own skins: notes' pitch column is ignored, velocity counts."""
        if s.dry or not notes: return
        s.seed += 1; c = {}; buf = np.zeros((2, s.N))
        for k, (b, d, m, v) in enumerate(notes):
            key = k % 5
            if key not in c:
                p = 1 + (key - 2) * .015
                t = lambda f0, f1, L, sw: np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-T(L) / sw)) / SR) * np.exp(-6.91 * T(L) / L)
                nz = lambda L, spec, dd: eq(noise(int(L * SR), f'{kind}{key}'), spec) * np.exp(-6.91 * T(L) / dd)
                if kind == 'big':     # a drum the size of a room
                    x = t(130 * p, 43 * p, 1.5, .045); x += np.pad(t(260 * p, 88 * p, .5, .02) * .6 + nz(.5, 'hp150 lp2600', .09) * .55, (0, len(x) - int(.5 * SR)))
                elif kind == 'tom':
                    x = t(210 * p, 92 * p, .7, .03); x += np.pad(nz(.2, 'hp300 lp4000', .06) * .5, (0, len(x) - int(.2 * SR)))
                elif kind == 'frame':
                    x = t(210 * p, 98 * p, .4, .02) * .7; x += np.pad(nz(.3, 'hp500 lp6000', .11) * .55, (0, len(x) - int(.3 * SR)))
                elif kind == 'slap':
                    x = t(420 * p, 250 * p, .16, .01) * .5; x = x + nz(.16, 'hp900 lp6500', .06)[:len(x)] * .6
                elif kind == 'shake':
                    e = T(.11); x = eq(noise(len(e), f's{key}'), 'hp4200 lp11000') * np.sin(np.pi * np.clip(e / .11, 0, 1)) ** 1.5 * .45
                elif kind == 'heart':
                    x = t(82 * p, 45 * p, .5, .04); g = int(.012 * SR); x[:g] *= np.linspace(0, 1, g)
                elif kind == 'iron':
                    x = modal(210 * p, [(a, q, r_ * 1.2) for a, q, r_ in IRON], 1.2, key, .0004) * .3
                x[:20] *= np.linspace(0, 1, 20)
                c[key] = x
            r = rng(f'{s.name}{s.seed}{k}')
            x = c[key]
            if v < .75: x = eq(x, f'lp{1200 + 9000 * v ** 1.5}')
            t0 = float(s.sec(b)) * SR + (r.normal() * .004 * SR if k else 0)
            put(buf, x * v ** 1.5, max(0, t0))
        s._mix(layer, buf, 0, vol, pan, .3, val, hall, None)

    def finish(s, lufs_to=-16, layers=('a',), names=None, bright=0.0, peak=-1.2, glue=True, q=5, fade_out=0):
        mix = {}
        for L in layers:
            y = np.zeros((2, s.N))
            for (l, key), b in s.bus.items():
                if l == L: y += b if key == 'dry' else verb(b, key)[:, :s.N] * 1.0
            y = eq(y, f'hp28 ls110:-1 pk280:-1.5:.7 pk650:-1.5:.7 pk2000:1:.7 hs5000:{2.5 + bright}')
            y = fold(y, s.n) if s.loop else y[:, :s.n]
            if fade_out:
                k = int(fade_out * SR); y[:, -k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
            mix[L] = y
        run = (lambda f, x: circ(f, x)) if s.loop else (lambda f, x: f(x))
        t = lufs_to if isinstance(lufs_to, dict) else {L: lufs_to for L in layers}
        for _ in range(3):
            for L in layers: mix[L] = mix[L] * db(t[L] - lufs(mix[L]))
            if glue:
                for L in layers: mix[L] = mix[L] * run(lambda z: comp_gain(z, t[L] + 1, 1.7, .04, .35), mix[L])
            g = run(lambda z: limit_gain(z, db(peak)), sum(mix.values()))
            for L in layers: g = np.minimum(g, run(lambda z: limit_gain(z, db(peak)), mix[L]))
            for L in layers: mix[L] = mix[L] * g
            glue = False
        for L in layers:
            nm = (names or {}).get(L, s.name)
            save(mix[L], 'music/' + nm, q)
            print(f'{nm}: {s.n / SR:.3f}s {lufs(mix[L]):.1f} LUFS, limiter at most {20 * np.log10(g.min()):.1f} dB', flush=True)
        return mix
