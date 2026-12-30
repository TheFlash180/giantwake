"""Where would Burr sink into something that is only painted there? python3 tools/check_sink.py [wether life ...]
Samples every face that looks like a floor, and looks whether what is felt lies much lower: 0.35 to 1.6 m under it, with no solid floor at its own height."""
import sys,json,struct,os
sys.path.insert(0,os.environ.get('BPY','/opt/bpy')); import bpy,numpy as np
from mathutils.bvhtree import BVHTree; from mathutils import Vector
H=os.path.dirname(os.path.abspath(__file__))+'/../game/assets/'; W={'life':'life/life','yard':'yard/yard'}; ALL=['marrow','heron','thresher_head','thresher_mid','thresher_tail','wether','widow','props','life','yard']
def load(p):
    b=open(p+'.glb','rb').read(); l=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+l]); o=28+l
    def acc(i): a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; t={5126:'<f4',5125:'<u4',5123:'<u2'}[a['componentType']]; k=dict(SCALAR=1,VEC3=3)[a['type']]; return np.frombuffer(b,t,a['count']*k,o+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
    return {m['name']:np.concatenate([acc(q['attributes']['POSITION'])[acc(q['indices'])[:,0]].reshape(-1,3,3).astype(float) for q in m['primitives']]) for m in g['meshes']}
tree=lambda T:BVHTree.FromPolygons(T.reshape(-1,3).tolist(),[(i*3,i*3+1,i*3+2) for i in range(len(T))])
tot=0; g=np.random.default_rng(3)
for n in [x for x in sys.argv[1:] if x[0]!='-'] or ALL:
    p=H+W.get(n,'models/'+n); M=load(p); J=json.load(open(p+'.json'))['parts']; S=np.frombuffer(open(p+'.solid','rb').read(),'<f4')
    for k,T in M.items():
        if k not in J or 'col' not in J[k]: continue
        a=J[k]; C=np.concatenate([S[a[q][0]:a[q][0]+a[q][1]].reshape(-1,3,3) for q in ('col','mag') if q in a]).astype(float); t=tree(C); vis=tree(T)
        N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); ar=np.linalg.norm(N,axis=1); ok=(ar>1e-6)&(N[:,1]/np.maximum(ar,1e-9)>.6); I=np.where(ok)[0]
        if not len(I): continue
        m=int(min(60000,ar[I].sum()/2*3)); pick=g.choice(I,m,p=ar[I]/ar[I].sum()); w=g.dirichlet((1,1,1),m); P=np.einsum('ij,ijk->ik',w,T[pick]); bad=[]
        for q in P:
            if t.find_nearest(Vector(q),.3)[0] is not None: continue
            d=t.ray_cast(Vector(q),Vector((0,-1,0)),1.6)
            if d[0] is None: continue
            u=t.ray_cast(Vector(q),Vector((0,1,0)),1.0)          # no room to stand there at all
            if u[0] is not None: continue
            bad.append((*q,d[3]))
        if not bad: continue
        B=np.array(bad); area=len(B)/m*ar[I].sum()/2; tot+=area; cells={}
        for q in B: cells.setdefault(tuple((q[:3]//4*4+2).astype(int)),[]).append(q[3])
        print(f'{n}/{k}: {area:.1f} m2 of painted floor, mean {B[:,3].mean():.2f} m over the solid; worst places', *[f'{c} {len(v)/m*ar[I].sum()/2:.1f}m2 {np.mean(v):.2f}' for c,v in sorted(cells.items(),key=lambda x:-len(x[1]))[:7]],sep='\n    ' if area>4 else '  ')
print('total',round(tot,1))
