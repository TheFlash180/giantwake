#!/usr/bin/env python3
"""Measures everything in game/assets/audio and draws spectrograms.

    python3 tools/check_audio.py table [name...]      one line per file, with warnings
    python3 tools/check_audio.py takes                only: is every sound there
    python3 tools/check_audio.py pic out.png name...  spectrogram sheet
"""
import sys, glob
from audio_kit import *

BANDS = [(20, 80), (80, 200), (200, 400), (400, 1000), (1000, 3000), (3000, 5000), (5000, 16000)]


# how many takes the game expects of each (docs/AUDIO.md); sound.gd looks for 8 at most
WANT = dict(step_dirt=8, step_metal=8, step_wood=6, jump=4, hop=4, fold=3, unfold=3, land_soft=5, land=5, land_hard=5, land_crash=4, on_dirt=6, on_metal=6, splash=5, kick=5, ready=3, ratchet=6, clang=6, clamp_break=3,
            mag_on=3, mag_off=3, tether_out=3, tether_hit=3, tether_off=3, mite_hit=4, mite_die=4, hurt=4, thrust=3, footfall=6, spark=4, spark_all=1, perch=1, recall=2, bark=6, ui_move=2, ui_ok=1, ui_back=1, ui_open=1,
            thunder=3, gong=2, medal=1, wake=1)
LOOPS = 'wind wind_high rain river forest night roll_dirt roll_metal roll_mag brake glide engine steam fire_heart tether_reel'.split()


def takes():
    """Every sound is there, with all its takes and none left over."""
    want = {f'sfx/{k}_{i + 1}' for k, n in WANT.items() for i in range(n)} | {'loop/' + k for k in LOOPS}
    have = {f[len(OUT) + 1:-4] for f in glob.glob(OUT + '/sfx/*.ogg') + glob.glob(OUT + '/loop/*.ogg')}
    for f in sorted(want - have): print('MISSING', f)
    for f in sorted(have - want): print('NOT IN THE LIST', f)
    return want == have


def files(names):
    a = sorted(glob.glob(OUT + '/*/*.ogg'))
    return [f for f in a if not names or any(f[len(OUT) + 1:].startswith(n) for n in names)]


def seam(x):
    """Join of a loop against the same measure at 200 other places: 1 = like everywhere else."""
    x = np.atleast_2d(x); n = x.shape[-1]; w = 512
    y = np.concatenate([x[:, -4096:], x[:, :4096]], -1)
    hp = lambda s: signal.sosfilt(signal.butter(4, 6000, 'hp', fs=SR, output='sos'), s, axis=-1)
    def m(s, c): return np.abs(np.diff(s[:, c - 3:c + 3])).max(), np.sqrt((hp(s)[:, c - w // 2:c + w // 2] ** 2).mean())
    a = m(y, 4096)
    r = np.random.default_rng(0)
    o = np.array([m(x[:, p - 4096:p + 4096], 4096) for p in r.integers(4096, n - 4096, 200)])
    return a[0] / (np.percentile(o[:, 0], 95) + 1e-9), a[1] / (np.percentile(o[:, 1], 95) + 1e-9)


def table(names):
    for f in files(names):
        x = load(f); nm = f[len(OUT) + 1:-4]; m = np.atleast_2d(x); warn = []
        pk = 20 * np.log10(np.abs(m).max() + 1e-9); L = lufs(x)
        F = (np.abs(np.fft.rfft(m, axis=-1)) ** 2).sum(0); fr = np.fft.rfftfreq(m.shape[-1], 1 / SR)
        b = [10 * np.log10(F[(fr >= lo) & (fr < hi)].sum() / F.sum() + 1e-9) for lo, hi in BANDS]
        dc = np.abs(m.mean(-1)).max()
        if dc > .002: warn.append(f'DC {dc:.4f}')
        if pk > -0.3: warn.append('HOT')
        if np.abs(m[:, :3]).max() > .03 and not nm.startswith(('loop', 'music')): warn.append('starts loud')
        if np.abs(m[:, -3:]).max() > .003 and not nm.startswith(('loop', 'music')): warn.append('ends loud')
        w = ''
        if len(m) == 2:
            mid, sd = m.sum(0) / 2, (m[0] - m[1]) / 2
            w = f'width {np.sqrt((sd ** 2).mean() / (mid ** 2).mean()):.2f} corr {np.corrcoef(m)[0, 1]:+.2f}'
        s = ''
        if nm.startswith(('loop', 'music')) and 'wake' not in nm and nm != 'music/end':
            j = seam(x); s = f'seam {j[0]:.2f}/{j[1]:.2f}'
            if max(j) > 1.6: warn.append('SEAM')
        print(f'{nm:26s} {m.shape[-1] / SR:7.2f}s pk {pk:5.1f} L {L:6.1f} | ' + ' '.join(f'{v:4.0f}' for v in b) + f' | {w} {s} {" ".join(warn)}', flush=True)


def pic(out, names):
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    fs = files(names); c = min(4, len(fs)); r = -(-len(fs) // c)
    fig, ax = plt.subplots(r, c, figsize=(5 * c, 2.9 * r), squeeze=False)
    for a, f in zip(ax.flat, fs):
        x = np.atleast_2d(load(f)).mean(0)
        nf = 4096 if len(x) > 3 * SR else 1024
        fr, t, S = signal.spectrogram(x, SR, nperseg=nf, noverlap=nf - max(nf // 8, len(x) // 1200))
        a.pcolormesh(t, fr[1:], 10 * np.log10(S[1:] + 1e-14), vmin=-110, vmax=-35, cmap='magma', shading='auto', rasterized=True)
        a.set_yscale('log'); a.set_ylim(30, 16000); a.set_title(f[len(OUT) + 1:-4], fontsize=9)
        b = a.twinx(); k = max(1, len(x) // 800); e = np.abs(x[:len(x) // k * k]).reshape(-1, k).max(1)
        b.plot(np.arange(len(e)) * k / SR, 20 * np.log10(e + 1e-5), 'c', lw=.6); b.set_ylim(-60, 60); b.set_yticks([])
    for a in ax.flat[len(fs):]: a.axis('off')
    plt.tight_layout(); plt.savefig(out, dpi=70)


def curve(names):
    """Loudness every few seconds: shows the shape of a piece."""
    for f in files(names):
        x = np.atleast_2d(load(f)); n = x.shape[-1] / SR; st = 2 if n < 60 else max(4, n / 26)
        v = [lufs(x[:, int(a * SR):int((a + st) * SR)]) for a in np.arange(0, n - st / 2, st)]
        print(f'{f[len(OUT) + 1:-4]:22s} every {st:.1f}s range {np.percentile(v, 95) - np.percentile(v, 10):4.1f} | ' + ' '.join(f'{a:.0f}' for a in v))


if sys.argv[1] == 'curve': curve(sys.argv[2:])
elif sys.argv[1] == 'pic': pic(sys.argv[2], sys.argv[3:])
elif sys.argv[1] == 'takes': sys.exit(not takes())
else: takes(); table(sys.argv[2:])
