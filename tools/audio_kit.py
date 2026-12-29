"""Shared audio tools for Giantwake: filters, reverb rooms, synths, loudness, saving.

Signals are numpy float64, mono shape (n,) or stereo (2, n), 44.1 kHz.
"""
import os, subprocess, hashlib
import numpy as np
from scipy import signal
from scipy.io import wavfile
from numba import njit

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'game', 'assets', 'audio')
TMP = os.environ.get('GW_AUDIO_TMP', '/tmp/giantwake_audio')
os.makedirs(TMP, exist_ok=True)
SF2 = '/usr/share/sounds/sf2/FluidR3_GM.sf2'


def db(x):
    return 10 ** (x / 20)


def rng(seed):
    if isinstance(seed, str):
        seed = int(hashlib.md5(seed.encode()).hexdigest()[:8], 16)
    return np.random.default_rng(seed)


def T(sec):
    return np.arange(int(round(sec * SR))) / SR


def midi_hz(m):
    return 440 * 2 ** ((np.asarray(m, float) - 69) / 12)


def interp(t, pts):
    """Breakpoint curve [(time, value), ...] with smooth (cosine) joins."""
    x = np.array([p[0] for p in pts], float)
    y = np.array([p[1] for p in pts], float)
    i = np.clip(np.searchsorted(x, t, side='right') - 1, 0, len(x) - 2)
    u = np.clip((t - x[i]) / np.maximum(x[i + 1] - x[i], 1e-9), 0, 1)
    u = u * u * (3 - 2 * u)
    return y[i] + (y[i + 1] - y[i]) * u


# ---------------------------------------------------------------- filters

def _rbj(kind, f, g=0.0, q=0.7071):
    f = min(f, SR * 0.49)
    A = 10 ** (g / 40)
    w = 2 * np.pi * f / SR
    c, s = np.cos(w), np.sin(w)
    al = s / (2 * q)
    if kind == 'hp':
        b = [(1 + c) / 2, -(1 + c), (1 + c) / 2]; a = [1 + al, -2 * c, 1 - al]
    elif kind == 'lp':
        b = [(1 - c) / 2, 1 - c, (1 - c) / 2]; a = [1 + al, -2 * c, 1 - al]
    elif kind == 'bp':
        b = [al, 0, -al]; a = [1 + al, -2 * c, 1 - al]
    elif kind == 'pk':
        b = [1 + al * A, -2 * c, 1 - al * A]; a = [1 + al / A, -2 * c, 1 - al / A]
    elif kind in ('ls', 'hs'):
        k = 2 * np.sqrt(A) * al
        sg = 1 if kind == 'ls' else -1
        b = [A * ((A + 1) - sg * (A - 1) * c + k), sg * 2 * A * ((A - 1) - sg * (A + 1) * c),
             A * ((A + 1) - sg * (A - 1) * c - k)]
        a = [(A + 1) + sg * (A - 1) * c + k, -sg * 2 * ((A - 1) + sg * (A + 1) * c),
             (A + 1) + sg * (A - 1) * c - k]
    b, a = np.array(b) / a[0], np.array(a) / a[0]
    return np.concatenate([b, a])


def sos_of(spec):
    """'hp80 ls200:-3 pk3000:2:1.4 hs8000:-4 lp12000' (freq:gain:q; hp/lp/bp take freq:q)."""
    rows = []
    for w in spec.split():
        k, rest = w[:2], w[2:].split(':')
        f = float(rest[0])
        if k in ('hp', 'lp', 'bp'):
            rows.append(_rbj(k, f, 0, float(rest[1]) if len(rest) > 1 else 0.7071))
        else:
            rows.append(_rbj(k, f, float(rest[1]), float(rest[2]) if len(rest) > 2 else 0.8))
    return np.array(rows)


def eq(x, spec):
    return signal.sosfilt(sos_of(spec), x + 1e-15, axis=-1) if spec else x      # the crumb keeps silence fast


def ceq(x, spec):
    """Circular EQ: for material that must loop."""
    n = x.shape[-1]
    w = np.fft.rfftfreq(n) * 2 * np.pi
    _, h = signal.sosfreqz(sos_of(spec), w)
    return np.fft.irfft(np.fft.rfft(x, axis=-1) * h, n, axis=-1)


# ---------------------------------------------------------------- noise and loops

def noise(sec, seed, tilt=0.0, ch=1):
    """Coloured noise, periodic over its own length. tilt in dB/octave (-3 pink, -6 brown)."""
    n = int(round(sec * SR)) if isinstance(sec, float) else int(sec)
    r = rng(seed)
    f = np.fft.rfftfreq(n, 1 / SR)
    g = np.maximum(f, 20) / 1000
    g = g ** (tilt / 6.0206)
    g[f < 12] = 0
    X = (r.normal(size=(ch, len(f))) + 1j * r.normal(size=(ch, len(f)))) * g
    x = np.fft.irfft(X, n, axis=-1)
    x /= x.std() + 1e-12
    return x[0] if ch == 1 else x


def slow(n, seed, rate, ch=1):
    """Smooth random curve, about 0..1, periodic over n samples. rate = wiggles per second."""
    r = rng(seed)
    k = max(2, int(round(n / SR * rate)))
    F = np.zeros((ch, n // 2 + 1), complex)
    idx = np.arange(1, k + 1)
    F[:, 1:k + 1] = (r.normal(size=(ch, k)) + 1j * r.normal(size=(ch, k))) / np.sqrt(idx)
    x = np.fft.irfft(F, n, axis=-1)
    x = x / (x.std(axis=-1, keepdims=True) + 1e-12)
    x = 0.5 + 0.5 * np.tanh(x * 0.8)
    return x[0] if ch == 1 else x


def put(buf, x, at, gain=1.0, wrap=False):
    """Mix x into buf at sample `at`; with wrap the tail goes round to the start."""
    n = buf.shape[-1]; at = int(at)
    if x.ndim == 1 and buf.ndim == 2:
        x = np.stack([x, x]) if not np.isscalar(gain) else np.stack([x, x])
    g = np.asarray(gain, float)
    if g.ndim == 1:
        g = g[:, None]
    x = x * g
    if at < 0:
        if wrap:
            at %= n
        else:
            x = x[..., -at:]; at = 0
    while x.shape[-1] and at < n:
        m = min(n - at, x.shape[-1])
        buf[..., at:at + m] += x[..., :m]
        if not wrap:
            break
        x = x[..., m:]; at = 0
    return buf


def fold(x, n):
    """Wrap everything after n back onto the start."""
    y = np.zeros(x.shape[:-1] + (n,))
    for i in range(0, x.shape[-1], n):
        s = x[..., i:i + n]
        y[..., :s.shape[-1]] += s
    return y


# ---------------------------------------------------------------- reverb

_irs = {}


def room(name):
    """Impulse responses built from noise with its own decay in every band."""
    if name in _irs:
        return _irs[name]
    # seconds of decay low / mid / high, pre-delay ms, build-up ms, early reflections, their spread ms
    P = {
        'small': (0.35, 0.3, 0.18, 2, 2, 10, 22),
        'wood': (0.7, 0.8, 0.45, 6, 5, 14, 40),
        'hall': (2.6, 2.7, 1.3, 18, 22, 18, 80),
        'valley': (4.6, 4.8, 1.9, 32, 60, 14, 160),
        'giant': (7.0, 6.5, 2.2, 40, 120, 10, 240),
        'iron': (1.2, 1.9, 1.5, 3, 4, 16, 45),
    }[name]
    lo, mid, hi, pre, build, ner, spread = P
    n = int(max(lo, mid, hi) * 1.25 * SR)
    r = rng('room' + name)
    t = np.arange(n) / SR
    edges = [0, 90, 180, 350, 700, 1400, 2800, 5000, 8000, 12000, 22050]
    f = np.fft.rfftfreq(n, 1 / SR)
    out = np.zeros((2, n))
    for i in range(len(edges) - 1):
        a, b = edges[i], edges[i + 1]
        c = np.sqrt(max(a, 40) * b)
        rt = np.interp(np.log2(c), [np.log2(100), np.log2(800), np.log2(9000)], [lo, mid, hi])
        if c > 9000:
            rt *= 0.6
        mask = np.clip((f - a * 0.9) / (a * 0.2 + 1), 0, 1) * np.clip((b * 1.1 - f) / (b * 0.2), 0, 1)
        X = np.fft.rfft(r.normal(size=(2, n)), axis=-1) * mask
        out += np.fft.irfft(X, n, axis=-1) * 10 ** (-3 * t / rt)
    out *= 1 - np.exp(-t / (build / 1000))
    out = eq(out, 'hp110 hs4500:-5 pk300:-3:0.7')
    out /= np.sqrt((out ** 2).sum(-1).mean())
    e = np.zeros((2, n))
    for k in range(ner):
        d = int((0.004 + spread / 1000 * (k + r.random()) / ner) * SR)
        g = 0.5 * (1 - k / ner) ** 1.2 * r.choice([-1, 1])
        p = r.random()
        e[0, d] += g * np.sqrt(p); e[1, d] += g * np.sqrt(1 - p)
    e = eq(e, 'lp6500 hp150')
    out = np.concatenate([np.zeros((2, int(pre / 1000 * SR))), out], -1)
    out[:, :n] += e
    _irs[name] = out * 0.5
    return _irs[name]


def verb(x, name):
    """Wet signal only (2, n + tail)."""
    h = room(name)
    if x.ndim == 1:
        x = np.stack([x, x])
    return signal.oaconvolve(x, h, axes=-1)


def verb_mono(x, name):
    return signal.oaconvolve(x, room(name)[0])


# ---------------------------------------------------------------- synths

@njit(cache=True)
def _ks(ex, period, damp, bright, n):
    # Karplus-Strong string with fractional tuning
    L = int(period); fr = period - L
    buf = np.zeros(n)
    last = 0.0
    for i in range(n):
        v = ex[i] if i < len(ex) else 0.0
        j = i - L
        if j >= 1:
            s = (1 - fr) * buf[j] + fr * buf[j - 1]
            last = bright * s + (1 - bright) * last
            v += damp * last
        buf[i] = v
    return buf


def pluck(f, sec, seed=0, decay=3.0, bright=0.6, pick=0.17, soft=5000):
    n = int(sec * SR)
    lag = (1 - bright) / bright
    period = SR / f - lag
    r = rng(seed)
    e = r.uniform(-1, 1, int(SR / f) + 1)
    e = np.concatenate([e, np.zeros(400)])
    e = eq(e, f'lp{soft} hp{max(30, f * .5)}')
    d = max(1, int(pick * SR / f))
    e2 = e.copy(); e2[d:] -= e[:-d]
    damp = 10 ** (-3 / (decay * f))
    y = _ks(e2, max(period, 2.0), damp, bright, n)
    y = eq(y, 'hp30')
    return y / (np.abs(y).max() + 1e-9)


def modal(f0, partials, sec, seed=0, strike=0.0006):
    """Struck body: partials = [(ratio, amp, decay seconds), ...]."""
    t = T(sec); r = rng(seed)
    y = np.zeros(len(t))
    for ra, a, d in partials:
        f = f0 * ra
        if f > 18000:
            continue
        y += a * np.sin(2 * np.pi * f * t + r.uniform(0, 6.28) * 0.15) * np.exp(-6.91 * t / d)
    y *= 1 - np.exp(-t / strike)
    k = len(t) // 4
    y[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2      # never cut a ring short
    return y


BELL = [(0.5, .55, 5.5), (1, 1, 4.5), (1.003, .5, 4.2), (1.19, .55, 3.2), (1.5, .3, 2.6), (2, .75, 2.4),
        (2.01, .3, 2.0), (2.52, .28, 1.4), (3.01, .3, 1.1), (4.1, .22, .7), (5.4, .15, .45), (6.8, .1, .3)]
GLASS = [(1, 1, 3.5), (1.002, .6, 3.2), (2.76, .35, 1.6), (5.4, .16, .7), (8.9, .07, .3)]
IRON = [(1, 1, 1.0), (1.47, .7, .8), (1.93, .65, .9), (2.61, .6, .6), (3.37, .5, .5), (4.28, .45, .4),
        (5.63, .4, .3), (7.11, .3, .22), (9.2, .25, .16), (12.1, .2, .1)]


def formant(f, fs):
    """Resonance curve; fs = [(freq, amp, width), ...]"""
    y = np.zeros_like(f)
    for c, a, w in fs:
        y = y + a / (1 + ((f - c) / w) ** 2)
    return y


VOWEL = {
    'oo': [(330, 1, 90), (780, .28, 110), (2300, .025, 200), (3100, .015, 250)],
    'oh': [(430, 1, 110), (850, .5, 120), (2500, .04, 220), (3200, .02, 260)],
    'ah': [(680, 1, 140), (1120, .6, 150), (2550, .10, 240), (3300, .06, 280)],
    'mm': [(240, 1, 80), (900, .06, 150), (2200, .012, 250)],
}


def pad_wave(f0, sec, kind='strings', seed=0, bw=28, width=0.7):
    """One long, breathing ensemble note (PADsynth idea: every partial smeared, random phase).
    Loops on itself. Returns (2, n)."""
    n = int(sec * SR); n += n % 2
    f = np.fft.rfftfreq(n, 1 / SR)
    A = np.zeros(len(f))
    df = f[1]
    kmax = int(min(70, 14000 / f0))
    for k in range(1, kmax + 1):
        c = f0 * k
        if kind == 'strings':
            a = 1 / k ** 1.05 * (0.35 + formant(np.array([c]), [(290, .9, 120), (480, .7, 160), (1100, .5, 400), (2600, .45, 700)])[0])
            a *= 1 / (1 + (c / 4200) ** 3)
        elif kind == 'warm':
            a = 1 / k ** 1.7 / (1 + (c / 1600) ** 2)
        elif kind == 'air':
            a = 1 / k ** 1.2 / (1 + (c / 5000) ** 2) * (1 if k % 2 else .4)
        elif kind == 'organ':
            a = {1: 1, 2: .7, 3: .3, 4: .4, 6: .18, 8: .16}.get(k, 0)
        else:
            a = 1 / k ** 0.75 * (0.02 + formant(np.array([c]), VOWEL[kind])[0])
        s = c * (2 ** (bw / 1200) - 1) * (0.7 + 0.3 * k ** 0.4) / 2 + 0.35
        lo, hi = int(max(0, (c - 5 * s) / df)), int(min(len(f) - 1, (c + 5 * s) / df)) + 1
        g = np.exp(-0.5 * ((f[lo:hi] - c) / s) ** 2) / np.sqrt(s)
        A[lo:hi] += a * g
    r = rng(seed)
    P = np.exp(2j * np.pi * r.random((2, len(f)))) * A
    x = np.fft.irfft(P, n, axis=-1)
    y = np.stack([x[0] + width * x[1], x[0] - width * x[1]])
    return y / (y.std() + 1e-12) * 0.12


def adsr(n, a, r, curve=1.0):
    """Swell in over a seconds and out over r seconds (equal-power-ish)."""
    e = np.ones(n)
    na, nr = min(n, int(a * SR)), min(n, int(r * SR))
    if na: e[:na] *= np.sin(np.linspace(0, np.pi / 2, na)) ** (1 + curve)
    if nr: e[n - nr:] *= np.cos(np.linspace(0, np.pi / 2, nr)) ** (1 + curve)
    return e


def glide_tone(f, amp_at, seed=0, nharm=60, detune=0.0, jitter=0.0):
    """Additive voice. f = pitch curve (Hz per sample); amp_at(k, freq_curve) gives each partial's level curve."""
    r = rng(seed); n = len(f)
    f = f * 2 ** (detune / 1200)
    if jitter:
        f = f * 2 ** (jitter * (slow(n, r.integers(1e9), 7) - .5) / 600)
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.zeros(n)
    st = 32
    for k in range(1, nharm + 1):
        fk = f[::st] * k
        if fk.min() > 15000:
            break
        a = amp_at(k, fk) * np.clip((15000 - fk) / 3000, 0, 1)
        a = np.interp(np.arange(n), np.arange(len(a)) * st, a)
        y += a * np.sin(k * ph + r.uniform(0, 6.28))
    return y


def sat(x, drive=1.0):
    return np.tanh(x * drive) / np.tanh(drive) if drive > 0 else x


# ---------------------------------------------------------------- level

def lufs(x):
    """Integrated loudness, ITU-R BS.1770 with gating."""
    if x.ndim == 1:
        x = x[None]
    k = np.array([[1.53512485958697, -2.69169618940638, 1.19839281085285, 1, -1.69065929318241, 0.73248077421585],
                  [1.0, -2.0, 1.0, 1, -1.99004745483398, 0.99007225036621]])
    # coefficients are for 48 kHz: fine at 44.1 to within 0.1 dB
    y = signal.sosfilt(k, x + 1e-15, axis=-1) ** 2
    c = np.concatenate([np.zeros((y.shape[0], 1)), np.cumsum(y, -1)], -1)
    b, h = int(.4 * SR), int(.1 * SR)
    if x.shape[-1] < b:
        return -0.691 + 10 * np.log10(y.mean(-1).sum() + 1e-12)
    s = np.arange(0, x.shape[-1] - b + 1, h)
    p = ((c[:, s + b] - c[:, s]) / b).sum(0)
    l = -0.691 + 10 * np.log10(p + 1e-12)
    p1 = p[l > -70]
    if not len(p1): return -99.0
    g = -0.691 + 10 * np.log10(p1.mean()) - 10
    return -0.9 + 10 * np.log10(p[(l > -70) & (l > g)].mean())


@njit(cache=True)
def _smooth(g, att, rel):
    # gain follower: fast down, slow up
    y = np.empty(len(g)); v = 1.0
    for i in range(len(g)):
        c = att if g[i] < v else rel
        v = c * v + (1 - c) * g[i]
        y[i] = v
    return y


def limit_gain(x, ceil=0.84, look=0.004, rel=0.18):
    """Look-ahead limiter gain curve (counts 4x inter-sample peaks roughly by a small margin)."""
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    p = np.abs(x).max(0) if x.ndim == 2 else np.abs(x)
    g = np.minimum(1, ceil / np.maximum(p, 1e-9))
    n = int(look * SR)
    g = minimum_filter1d(g, 2 * n + 1)
    g2 = _smooth(g, 0.0, np.exp(-1 / (rel * SR)))
    g2 = np.minimum(g2, g)
    return uniform_filter1d(g2, n)


def comp_gain(x, thr_db, ratio=2.0, att=0.03, rel=0.3):
    p = (x ** 2).mean(0) if x.ndim == 2 else x ** 2
    e = np.sqrt(signal.lfilter([1 - np.exp(-1 / (.05 * SR))], [1, -np.exp(-1 / (.05 * SR))], p))
    l = 20 * np.log10(e + 1e-6)
    g = db(np.minimum(0, (thr_db - l) * (1 - 1 / ratio)))
    return _smooth(g, np.exp(-1 / (att * SR)), np.exp(-1 / (rel * SR)))


def circ(fn, x):
    """Run a gain-curve maker as if x looped for ever."""
    n = x.shape[-1]
    k = min(n, 12 * SR)
    y = np.concatenate([x[..., n - k:], x, x[..., :SR]], -1)
    return fn(y)[k:k + n]


# ---------------------------------------------------------------- saving

def save(x, rel, q=5):
    path = os.path.join(OUT, rel + '.ogg')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    x = np.asarray(x)
    ch = 1 if x.ndim == 1 else 2
    raw = (x if ch == 1 else x.T).astype('<f4').tobytes()
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', str(ch), '-i', '-',
                    '-c:a', 'libvorbis', '-q:a', str(q), '-map_metadata', '-1', '-fflags', '+bitexact', path],
                   input=raw, check=True)
    return path


def load(path):
    ch = int(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'stream=channels', '-of', 'csv=p=0', path],
                            capture_output=True, text=True).stdout.strip().split('\n')[0])
    b = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-f', 'f32le', '-ac', str(ch), '-'], capture_output=True).stdout
    x = np.frombuffer(b, '<f4').astype(float)
    return x if ch == 1 else x.reshape(-1, ch).T


def one_shot(x, rel, peak=-3.0, fade=0.03, q=5, trim=-62):
    """Finish a one-shot: no DC, tidy ends, set peak, mono file."""
    x = np.asarray(x, float)
    if x.ndim == 2:
        x = x.mean(0)
    x = signal.sosfiltfilt(signal.butter(2, 22, 'hp', fs=SR, output='sos'), np.concatenate([np.zeros(2000), x, np.zeros(2000)]))[2000:-2000]
    m = np.abs(x).max()
    e = np.where(np.abs(x) > m * db(trim))[0]
    x = x[:min(len(x), e[-1] + int(.02 * SR))].copy()
    a = 24
    x[:a] *= np.linspace(0, 1, a)
    k = min(len(x) // 3, int(fade * SR))
    x[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    x *= db(peak) / np.abs(x).max()
    save(x, rel, q)
    return x
