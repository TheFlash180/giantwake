"""Is anything on a giant loose in the air, and do its railings stand where they should? python3 tools/check_pieces.py [marrow heron ...] [--far=.05]
Loose: a piece (or a few that only touch each other) nearer than `far` to nothing else. Marks: how far perches, clamps and the heart stand over the floor that is seen.
Railings: their unseen walls stand on a floor, clear of every road, clamp, lamp and landing place."""
import sys,json,struct,os
sys.path.insert(0,os.environ.get('BPY','/opt/bpy')); import bpy,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from kit import unit,groups,gap,tree; from mathutils.bvhtree import BVHTree; from mathutils import Vector
HERE=os.path.dirname(os.path.abspath(__file__))+'/../game/assets/models/'; A=np.array
ALL=['marrow','heron','thresher_head','thresher_mid','thresher_tail','wether','widow']; far=float(next((x[6:] for x in sys.argv if x.startswith('--far=')),.05)); ids=[x for x in sys.argv[1:] if x[0]!='-'] or ALL
# where lifts.gd and yard.gd set a player down, in hull space
LAND=dict(wether=[(-18.9,5.6,4.0)],widow=[(-10,26.35,33.3)],thresher_tail=[(7.2,3.4,8.5)])
def load(n):
    b=open(HERE+n+'.glb','rb').read(); l=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+l]); o=28+l; out={}
    def acc(i): a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; t={5126:'<f4',5125:'<u4',5123:'<u2'}[a['componentType']]; k=dict(SCALAR=1,VEC3=3)[a['type']]; return np.frombuffer(b,t,a['count']*k,o+v['byteOffset']+a.get('byteOffset',0)).reshape(-1,k)
    for m in g['meshes']: out[m['name']]=np.concatenate([acc(p['attributes']['POSITION'])[acc(p['indices'])[:,0]].reshape(-1,3,3).astype(float) for p in m['primitives']])
    return out
def loose(T,name):
    full,g=groups(T,far); print(f'  {name}: {sum(1 for _ in g)-1} loose')
    for l in g[1:]:
        P=T[l].reshape(-1,3); w=gap(full,T,np.concatenate(g[1:]),l); print('     !! loose at',P.mean(0).round(1),'size',np.ptp(P,axis=0).round(1),'%d triangles, %.2f m from the rest'%(len(l),np.linalg.norm(w) if w is not None else 99))
    return full,len(g)-1
def hollow(T,name,eyes,rays=60000):
    """where a visitor would look through a surface: rays from near the machine whose first hit is the back of a face (backs are not drawn)"""
    g=np.random.default_rng(1); full=tree(T); lo,hi=T.reshape(-1,3).min(0)-6,T.reshape(-1,3).max(0)+6; C=T.mean(1); ar=np.linalg.norm(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]),axis=1); N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0])/(ar[:,None]+1e-12); seen={}
    aim=g.choice(len(T),rays,p=np.sqrt(ar)/np.sqrt(ar).sum()); n=0
    for i,k in enumerate(aim):
        w=g.dirichlet((1,1,1))@T[k]; o=eyes[g.integers(len(eyes))]+g.normal(0,1.2,3) if len(eyes) and i%2 else w+unit(g.normal(size=3))*g.uniform(3,25); d=w-o; L=np.linalg.norm(d)
        if L<.4: continue
        d/=L; h=full.ray_cast(Vector(o),Vector(d),L+.05)
        if h[0] is None: continue
        # an eye inside something closed sees only backs: ask the other way whether it stands in the open
        if N[h[2]]@d>.08:
            if any(A(x[1])@d<-.08 for x in full.find_nearest_range(h[0],.03)): continue      # a leaf has two faces, one on the other
            b=full.ray_cast(Vector(o),Vector((0,1,0)),200); c=full.ray_cast(Vector(o),Vector(-d),200)
            if (b[0] is not None and N[b[2]][1]>0) or (c[0] is not None and N[c[2]]@-d>0): continue
            q=tuple((np.round(A(h[0])/1.5)*1.5).tolist()); seen[q]=seen.get(q,0)+1; n+=1
    print(f'  {name}: {n} of {rays} looks meet the back of a face'); [print('     ?? see-through at',k,v) for k,v in sorted(seen.items(),key=lambda x:-x[1])[:int(next((x[7:] for x in sys.argv if x.startswith('--show=')),12))] if v>5]
bad=0
for n in ids:
    print(n); M=load(n); J=json.load(open(HERE+n+'.json')); S=np.frombuffer(open(HERE+n+'.solid','rb').read(),'<f4'); seen=None
    for k in M:
        if k in ('coxa','thigh','shin','foot','tongue') and n not in ('marrow','heron','wether','widow','thresher_tail'): continue
        t,b=loose(M[k],k); bad+=b; seen=t if k=='hull' else seen
    if '--hollow' in sys.argv:
        for k in M: hollow(M[k],k,[A(m['p'])+A([0,1.6,0]) for q,m in J['parts'][k]['marks'].items() if q.split('_')[0] in ('perch','clamp','gate','heart','mite','spark')] if k in J['parts'] else [])
    get=lambda k,w: (lambda r: S[r[0]:r[0]+r[1]].reshape(-1,3,3).astype(float) if r else None)(J['parts'][k].get(w)); marks=J['parts']['hull']['marks']
    for k,m in marks.items():
        kind=k.split('_')[0]
        if kind=='anchor':      # a hook is no use inside a beam: most ways out of it must be free (from 1 m off, past its own ring)
            w=[(np.cos(i*2.4)*(1-q*q)**.5,q,np.sin(i*2.4)*(1-q*q)**.5) for i,q in enumerate(np.linspace(-.99,.99,120))]; o=np.mean([seen.ray_cast(Vector(A(m['p'])+A(v)),Vector(v),9)[0] is None for v in w]); s='' if o>.4 else '  !! buried'; bad+=bool(s); print(f'    {k}: {o*100:.0f}% open{s}')
        if kind not in ('perch','clamp','gate'): continue
        p,f,u=A(m['p']),A(m['f']),A(m['u']); r=np.cross(f,u); w=dict(perch=(1.2,1.2),clamp=(1.4,1.0),gate=(3.2,.6))[kind]; pts=[(0,0)]+[(np.cos(a)*w[0],np.sin(a)*w[1]) for a in np.arange(0,6.2,.785)]+([(1.35,0)] if kind=='perch' else []); g=[]
        down=lambda x,z: (lambda h: round(h[3]-.6,2) if h[0] is not None else 9.)(seen.ray_cast(Vector(p+r*x+f*z+u*.6),Vector(-u),3))
        for x,z in pts: q=down(x,z); g.append(q if q<=.22 else min(q,max(down(x-.12,z),down(x+.12,z)),max(down(x,z-.12),down(x,z+.12))))      # a gap between two boards is no hole: there is floor on both sides of it
        s='' if max(g)<=.22 and min(g)>-.12 else '  !!'; bad+=bool(s); print(f'    {k}: floor {min(g):+.2f} to {max(g):+.2f} m below its foot{s}')
    for part in J['parts']:
        W=get(part,'rail')
        if W is None: continue
        col=tree(get(part,'col')); mag=get(part,'mag'); road=tree(mag) if mag is not None else None; top=W[:,:,1].max(); up=[]; run=0.
        for q in W:      # the upright faces of the walls: walk along each
            nr=np.cross(q[1]-q[0],q[2]-q[0]); a=np.linalg.norm(nr)
            if a<1e-6 or abs(nr[1])/a>.6: continue
            up.append(q)
        up=A(up); hits={}
        for q in up:
            lo=q[np.argsort(q[:,1])]; k=max(1,int(np.linalg.norm(np.ptp(q[:,[0,2]],axis=0))/.4)); w=np.random.default_rng(1).dirichlet((1,1,1),k*3)@q
            if mag is not None:
                for p in w:
                    for c,nn,_,_ in road.find_nearest_range(Vector(p),1.6):
                        v=A(c)-p; dd=abs(v@A(nn)); side=np.linalg.norm(v-(v@A(nn))*A(nn))
                        if side<.35 and dd<1.4: hits['road',tuple((np.round(p/2)*2).tolist())]=round(float(dd),2)
            foot=q[q[:,1]<q[:,1].min()+.3].mean(0); nn=unit(np.cross(q[1]-q[0],q[2]-q[0])*A([1,0,1])); hs=[h[3]-.5 for k in (A([.6,0,0]),A([-.6,0,0]),A([0,0,.6]),A([0,0,-.6]),0*nn) for h in [col.ray_cast(Vector(foot+k+A([0,.5,0])),Vector((0,-1,0)),6)] if h[0] is not None]
            if not hs or min(hs)>.35: hits['no floor beside',tuple(foot.round(1).tolist())]=round(min(hs),2) if hs else 9
            for nm,p,rr in [(k,A(m['p']),{'perch':.9,'clamp':1.9,'gate':2.6,'spark':.45,'heart':2.,'anchor':0}.get(k.split('_')[0],0)) for k,m in marks.items()]+[('landing',A(p,float),2.0) for p in LAND.get(n,[])]:
                if rr and part=='hull' and q[:,1].min()-1.<p[1]<q[:,1].max()+.5:
                    dd=np.linalg.norm((w-p)[:,[0,2]],axis=1).min()
                    if dd<rr: hits[nm,'near']=min(round(float(dd),2),hits.get((nm,'near'),9))
        print(f'    railings on {part}: {len(up)//2} faces',*(f'\n     !! {k}: {v}' for k,v in list(hits.items())[:40])); bad+=len(hits)
print('RESULT','ok' if not bad else f'{bad} to look at'); sys.exit(bool(bad))
