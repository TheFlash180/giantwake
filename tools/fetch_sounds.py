#!/usr/bin/env python3
"""Fetches the recordings behind the sound effects and keeps the parts we use in tools/recordings (small, mono).

    python3 tools/fetch_sounds.py          only needed when TAKES changes: the recordings are kept with the code

They come from FSD50K, the collection the Freesound team at Universitat Pompeu Fabra published for anyone to download
(zenodo.org/records/4060432). Each recording in it has its own licence; this takes only those marked CC0, and stops otherwise.
"""
import csv, io, json, os, subprocess, urllib.request, zipfile
from audio_kit import ROOT, SR
OUT = os.path.join(ROOT, 'tools', 'recordings'); TMP = os.environ.get('GW_TAKES', '/tmp/giantwake_takes')
META = 'https://zenodo.org/api/records/4060432/files/FSD50K.metadata.zip/content'
CLIP = 'https://huggingface.co/datasets/Fhrozen/FSD50k/resolve/main/clips/%s/%s.wav'      # the same files, one by one

# number: (from, to) in seconds
TAKES = {
    # iron and tools: a smithy
    386119: (0, 1.5), 386122: (0, 1.5), 386117: (0, .8), 386105: (0, 2.5), 386111: (0, .8), 386114: (0, .8), 386196: (0, .8), 386195: (0, .8),
    386213: (0, .8), 386214: (0, .8), 386215: (0, .8), 386218: (0, .8), 386172: (0, .8), 386173: (0, .8),
    386203: (0, 1.5), 386206: (0, 1.5), 386208: (0, 6), 386209: (0, .8), 386402: (0, 1.5), 386404: (0, 1.5), 386406: (0, .8), 386182: (0, .8),
    386307: (0, 6), 386306: (0, .8), 386308: (0, .8), 386309: (0, .8), 386377: (0, 3),
    # fire
    386384: (.1, 1), 386163: (0, 2), 386162: (0, 1), 386165: (0, 1), 386379: (0, .8), 386385: (0, .8), 387924: (1, 9), 182359: (9, 20),
    # weight, thuds, doors
    400866: (0, 8.6), 400997: (0, 15), 401198: (0, 14.8), 164582: (0, .8), 164583: (0, .8), 164584: (0, .8), 164585: (0, .8), 346692: (.4, 1.4), 346693: (.7, 2),
    346694: (.4, 1.6), 346695: (.5, 1.6), 164561: (.1, .9), 164562: (.1, 1.4), 164219: (0, .7), 164220: (0, .8), 14222: (0, 5.6), 13874: (0, 1.7), 399453: (0, 3.4),
    418229: (.3, 1.2), 429130: (2.7, 5.2), 388552: (0, 2.7), 388553: (0, 3.7), 412401: (0, 13), 400784: (0, 12),
    # steps and ground
    401346: (0, 10.3), 353799: (0, 6.3), 398778: (.4, 8.7), 319224: (0, 11), 405112: (0, 9.3), 421134: (0, .4), 421141: (0, 1.3), 421147: (0, .4),
    50724: (.5, 5.2), 422687: (0, 2.5), 340534: (0, .4),
    # rolling, braking, turning
    187304: (0, 10), 187313: (2, 14), 353955: (5, 12), 131171: (.4, 3.8), 267904: (0, 1.1), 340608: (.3, 3), 340606: (.3, 1.7), 395042: (0, 6.8), 388568: (0, 3.7),
    # water
    164591: (0, 2), 164592: (0, 2), 164593: (0, 2), 164594: (0, 2), 164596: (0, 2),
}


def main():
    os.makedirs(TMP, exist_ok=True); os.makedirs(OUT, exist_ok=True); m = f'{TMP}/metadata.zip'
    if not os.path.exists(m): urllib.request.urlretrieve(META, m)
    info = {}
    with zipfile.ZipFile(m) as z:
        for s in ('dev', 'eval'):
            for k, v in json.load(io.TextIOWrapper(z.open(f'FSD50K.metadata/{s}_clips_info_FSD50K.json'), 'utf-8')).items(): info[k] = dict(v, set=s)
    rows = []
    for i, (a, b) in sorted(TAKES.items()):
        v = info[str(i)]
        assert 'publicdomain/zero' in v['license'], f'{i} is not CC0: {v["license"]}'
        f = f'{TMP}/{i}.wav'
        if not os.path.exists(f): urllib.request.urlretrieve(CLIP % (v['set'], i), f)
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', f, '-af', f'atrim={a}:{b},asetpts=N/SR/TB', '-ac', '1', '-ar', str(SR), '-sample_fmt', 's16', '-compression_level', '12',
                        '-map_metadata', '-1', '-fflags', '+bitexact', f'{OUT}/{i}.flac'], check=True)
        rows.append([i, v['title'].strip(), v['uploader'], f'https://freesound.org/s/{i}/', 'CC0 1.0'])
    with open(f'{OUT}/sources.csv', 'w', newline='') as o: w = csv.writer(o, lineterminator='\n'); w.writerow(['number', 'name', 'by', 'link', 'licence']); w.writerows(rows)
    for f in os.listdir(OUT):
        if f.endswith('.flac') and int(f[:-5]) not in TAKES: os.remove(f'{OUT}/{f}')
    print(len(rows), 'recordings by', len({r[2] for r in rows}), 'people')


if __name__ == '__main__': main()
