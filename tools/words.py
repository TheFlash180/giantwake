"""The tables of words: game/lang/<code>.json. English in the code is the key.
  python3 tools/words.py <keys.json>      writes game/lang/keys.json: what the lang test met (--keys=...) and what is said only in play
  python3 tools/words.py                  checks every table: nothing missing, nothing left over, the same {buttons} and %numbers in the same order"""
import json,re,sys,glob,os
H=os.path.dirname(os.path.abspath(__file__))+'/../game/'; L=H+'lang/'
LIT=r'"((?:[^"\\]|\\.)*)"'
def in_play():
    """what stands in the code inside Words.t("...") or is handed to a label, a note, a title, a prompt or the like"""
    out=[]
    for f in sorted(glob.glob(H+'scripts/*.gd')+glob.glob(H+'scripts/works/*.gd')):
        s=open(f).read()
        if f.endswith(('story.gd','words.gd','bench.gd','gauge.gd','trouble.gd','guide.gd')): continue
        for m in re.finditer(r'(?:Words\.t|\bnote|\btitle|\bprompt|\bspeak|show_toast|Ui\.label|Ui\.button|_say|_b|_again|_pick|_slide|_info|_head|_row|PackedStringArray|names_)\(',s):
            d=1; i=m.end(); q=False
            while d and i<len(s):
                c=s[i]
                if c=='\\' and q: i+=2; continue
                if c=='"': q=not q
                elif not q: d+=(c in '([{')-(c in ')]}')
                i+=1
            out+=re.findall(LIT,s[m.end():i])
        for m in re.finditer(r'\breturn '+LIT,s): out.append(m[1])
        for m in re.finditer(r'\breturn '+LIT+r' if [^\n]* else \(?'+LIT,s): out+=[m[1],m[2]]
    return [json.loads('"'+x+'"') for x in out]
EXTRA="Hook for the tether|Springboard or warm air|Asleep|Clamps left|Fastest climb|All five giants walk together. The last ride goes over all of them.|Ride it|Five marks at most. Take one away first.|Mark|Choose one, then press its new button. If another move had it, the two swap.|Up|Down|Closer|Wider|Tilt|Blur|Take|Done|Move|Look|Sit a while at the keeper's chair|Select|or right click: mark|finished|bronze|silver|gold|Bronze|Silver|Gold|None yet|Left click|Right click|Middle click|Begin|A stone you have not read yet|Something large".split('|')
GIFT=('Quick spring:','Long tether:','Second hop:','Oiled hub:','Soft landing:')      # cut in two at the colon
plain=lambda x:not re.search(r'[a-z]{2}|^Go$|^On$',x) or x.lower() in ('marrow','thresher','heron','wether','widow','burr','space','shift','ctrl') or re.match(r'Giantwake [0-9%]',x) and ' is ' not in x
SKIP=('Odile','Mouse %d')
shape=lambda s:re.findall(r'\{\w+\}|%%|%[-0-9.]*[sdf]',s)
if len(sys.argv)>1:
    K=[k for k in json.load(open(sys.argv[1])) if not plain(k)]; n=len(K)
    for x in in_play()+EXTRA:
        if x not in K and x not in SKIP and not plain(x) and re.search(r'[A-Za-z]{2}',x) and not re.fullmatch(r'[a-z0-9_/%.]+',x): K.append(x)
    os.makedirs(L,exist_ok=True); json.dump(K,open(L+'keys.json','w'),ensure_ascii=False,indent=0); print(n,'met on screens,',len(K)-n,'more from the code:'); print('\n'.join(map(repr,K[n:])))
else:
    K=json.load(open(L+'keys.json')); bad=0
    for f in sorted(glob.glob(L+'*.json')):
        if f.endswith('keys.json'): continue
        T=json.load(open(f)); c=os.path.basename(f)[:2]
        for k in K:
            if k not in T: print(c,'missing:',repr(k)); bad+=1
            elif shape(k)!=shape(T[k]): print(c,'other places for buttons or numbers:',repr(k),'->',repr(T[k])); bad+=1
            elif k.count('\n')!=T[k].count('\n') or k[:1].isspace()!=T[k][:1].isspace() or k.startswith(GIFT) and T[k].count(':')!=1: print(c,'other lines, spaces or colon:',repr(k),'->',repr(T[k])); bad+=1
        for k in T:
            if k not in K: print(c,'not in the game any more:',repr(k)); bad+=1
    print('tables','FAIL %d'%bad if bad else 'ok'); sys.exit(bool(bad))
