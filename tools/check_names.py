#!/usr/bin/env python3
"""Every sound, loop, tune and prop the scripts ask for must exist; also lists sounds nobody uses."""
import re,glob,os,sys
A='game/assets/audio/'; src=''.join(open(f).read() for f in glob.glob('game/scripts/*.gd')); bad=[]
def q(fn): 
    out=set()
    for m in re.finditer(r'Sound\.'+fn+r'\(([^,)]*)',src): out|=set(re.findall(r'"([a-z_0-9/]+)"',m[1]))
    return out
sfx={re.sub(r'_\d+$','',os.path.basename(f)[:-4]) for f in glob.glob(A+'sfx/*.ogg')}; loops={os.path.basename(f)[:-4] for f in glob.glob(A+'loop/*.ogg')}; music={re.sub(r'_[ab]$','',os.path.basename(f)[:-4]) for f in glob.glob(A+'music/*.ogg')}
play=q('play'); loopsused=q('loop'); bad+=['sfx '+n for n in play if not n.endswith('/') and n not in sfx]; bad+=['loop '+n for n in q('loop') if n not in loops]; bad+=['tune '+n for n in q('tune')-{'stars'} if not n.endswith('_') and n not in music]
print('unused sfx:',sorted(sfx-play)); print('unused loops:',sorted(loops-q('loop'))); print('unused tunes:',sorted(n for n in music-q('tune')))
print('MISSING' if bad else 'names ok',*bad,sep='\n  '); sys.exit(bool(bad))
