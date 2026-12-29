"""Walks every magnet road of a model and says where it is rough, blocked, or ends in nothing. PYTHONPATH=/opt/bpy python3 tools/check_roads.py thresher_mid"""
import sys,importlib; sys.path.insert(0,__file__.rsplit('/',1)[0])
from extras import *
def soup(l): return np.concatenate(l).reshape(-1,3) if l else np.zeros((0,3))
def tree(T):
    from mathutils.bvhtree import BVHTree; return BVHTree.FromPolygons([tuple(x) for x in T],[(i,i+1,i+2) for i in range(0,len(T),3)],all_triangles=True)
def check(parts,spin={},hips=(),name=''):
    import bpy; from mathutils import Vector as V
    bad=[0]
    def say(*a): bad[0]+=1; print('  !!',*a)
    hull=next(p for p in parts if p.name=='hull'); bv={p.name:tree(np.concatenate([soup(p.col),soup(p.magcol)])) for p in parts if p.name=='hull' or p.name in spin}; mg=tree(soup(hull.magcol)) if hull.magcol else None
    ends=[]
    for p in parts:
        if p.name not in bv: continue
        for i,(P,N) in enumerate(getattr(p,'roads',[])):
            d=np.diff(P,axis=0); L=np.linalg.norm(d,axis=1); t=np.gradient(P,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True); n=N-t*(N*t).sum(1,keepdims=True); n/=np.linalg.norm(n,axis=1,keepdims=True)
            u=d/L[:,None]; bn=np.degrees(np.arccos(np.clip((u[1:]*u[:-1]).sum(1),-1,1))); sd=np.cross(t,n); tw=np.degrees(np.arcsin(np.clip((np.cross(sd[:-1],sd[1:])*u).sum(1),-1,1)))/L
            # curvature radius towards / away from the normal
            k=((u[1:]-u[:-1])*n[1:-1]).sum(1)/((L[1:]+L[:-1])/2); mr=lambda m:1/m if m>1e-3 else 999
            s=f'{p.name} road {i}: {L.sum():.0f} m, step {L.max():.2f}, kink {bn.max() if len(bn) else 0:.0f} deg, inner r {mr(k.max() if len(k) else 0):.1f}, outer r {mr(-k.min() if len(k) else 0):.1f}, twist {abs(tw).max():.0f}/m'; print(' ',s)
            if bn.size and bn.max()>13: say('kink at',P[1+bn.argmax()].round(1))
            if k.size and k.max()>1/2.5: say('too tight inside at',P[1+k.argmax()].round(1))
            if k.size and -k.min()>1/1.95: say('too tight outside at',P[1+k.argmin()].round(1))
            if abs(tw).max()>13: say('twists fast at',P[abs(tw).argmax()].round(1))
            at=lambda q,m:A([0,0,0.])+q
            for j in range(len(P)):
                for w in (-1.9,-1.,0,1.,1.9):
                    o=P[j]+sd[j]*w+n[j]*.25
                    for nm,b in bv.items():
                        off=A(spin[nm]['p'],float) if nm in spin else 0*X; me=A(spin[p.name]['p'],float) if p.name in spin else 0*X
                        if (nm in spin)!=(p.name in spin) or (nm!=p.name): 
                            if p.name in spin and nm=='hull': continue   # it turns: looked at below
                        h=b.ray_cast(V(o+me-off),V(n[j]),1.4)
                        if h[0] is not None: say(f'blocked by {nm} {h[3]+.25:.2f} m above',(P[j]+sd[j]*w).round(1)); break
                    else: continue
                    break
            closed=np.linalg.norm(P[0]-P[-1])<.05
            if p.name=='hull' and not closed: ends+=[(i,'start',P[0],n[0],-t[0]),(i,'end',P[-1],n[-1],t[-1])]
    hb=bv['hull']
    for i,w,q,n,t in ends:
        h=hb.ray_cast(V(q+t*.9+n*1.0),V(-n),2.5); f=None if h[0] is None else h[3]-1.0
        e=min((np.linalg.norm(q-q2) for j,w2,q2,*_ in ends if (j,w2)!=(i,w)),default=99); sp=[k for k,v in spin.items() if any(np.linalg.norm(P+A(v['p'])-q,axis=1).min()<1.3 for P,_ in getattr(next(p for p in parts if p.name==k),'roads',[]))]
        co=min((abs(np.linalg.norm((q-A(z))[[0,2]])-4.8)+abs(q[1]-2.4) for z in hips),default=99)
        print(f'   road {i} {w} at {q.round(1)}: '+(f'another road {e:.2f} m on' if e<.6 else f'drum {sp[0]}' if sp else f'a leg {co:.1f}' if co<1 else f'floor {f:.2f} below' if f is not None else 'NOTHING beyond'))
    for k,m in hull.marks.items():
        P,U=A(m['p']),A(m['u'])
        if k.startswith(('clamp','perch','spark','mite','gate','heart')):
            h=hb.ray_cast(V(P+U*.5),V(-U),4.); f=None if h[0] is None else h[3]-.5; want={'spark':(.45,.8),'heart':(.2,2.2)}.get(k.split('_')[0],(-.1,.45))
            if f is None: say(k,P,'has nothing under it')
            elif not want[0]<=f<=want[1]: say(k,P.round(1),f'stands {f:.2f} above')
            if k.startswith('mite'):
                q=mg.ray_cast(V(P+U*.5),V(-U),2.)
                if q[0] is None: say(k,'is not on a road')
            up=hb.ray_cast(V(P+U*.4),V(U),2.2)
            if up[0] is not None and not k.startswith(('gate',)): say(k,P.round(1),f'only {up[3]+.4:.1f} m of room')
            if k.startswith('clamp'):   # room to kick it from
                F=A(m['f']);S=np.cross(F,U); r=[]
                for a in range(0,360,30):
                    d=F*math.cos(math.radians(a))+S*math.sin(math.radians(a)); l=0
                    for g in np.arange(1.5,6,.5):
                        h=hb.ray_cast(V(P+d*g+U*1.2),V(-U),2.0)
                        if h[0] is None: break
                        l=g
                    r.append(l)
                print('   ',k,'flat room every 30 degrees',r)
        if k.startswith('anchor'):
            pass
    print(name,'ROADS',f'{bad[0]} faults' if bad[0] else 'ok'); return bad[0]
if __name__=='__main__':
    for n in sys.argv[1:]:
        m=importlib.import_module('make_'+n.split('_')[0]); b=m.BODIES[n]; check(b[0],b[1].get('spin',{}),b[1]['hips'],n)
