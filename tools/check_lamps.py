"""Does every lamp's plate lie flat on a floor, clear of walls, columns and roads? python3 tools/check_lamps.py [giant ...]   For one that doesn't: the nearest places that would do."""
import sys,json,struct,os
sys.path.insert(0,os.environ.get('BPY','/opt/bpy')); import bpy,numpy as np
from mathutils.bvhtree import BVHTree; from mathutils import Vector as V
H=os.path.dirname(os.path.abspath(__file__))+'/../game/assets/models/'
def load(p):
    b=open(p+'.glb','rb').read(); l=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+l]); o=28+l
    def acc(i): a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; t={5126:'<f4',5125:'<u4',5123:'<u2'}[a['componentType']]; k=dict(SCALAR=1,VEC3=3)[a['type']]; return np.frombuffer(b,t,a['count']*k,o+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
    return {m['name']:np.concatenate([acc(q['attributes']['POSITION'])[acc(q['indices'])[:,0]].reshape(-1,3,3).astype(float) for q in m['primitives']]) for m in g['meshes']}
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from kit import lamp_fits
bad=0
for n in sys.argv[1:] or ['marrow','heron','thresher_head','thresher_mid','thresher_tail','wether','widow']:
    M=load(H+n); J=json.load(open(H+n+'.json'))['parts']; S=np.frombuffer(open(H+n+'.solid','rb').read(),'<f4')
    for part,a in J.items():
        ks=[k for k in a.get('marks',{}) if k.startswith('perch')]
        if not ks: continue
        T=M[part]; t=BVHTree.FromPolygons(T.reshape(-1,3).tolist(),[(i*3,i*3+1,i*3+2) for i in range(len(T))]); mag=None
        if 'mag' in a: C=S[a['mag'][0]:a['mag'][0]+a['mag'][1]].reshape(-1,3); mag=BVHTree.FromPolygons(C.tolist(),[(i*3,i*3+1,i*3+2) for i in range(len(C)//3)])
        for k in ks:
            q=a['marks'][k]; c,u,f=V(q['p']),V(q['u']),V(q['f']); f=(f-u*f.dot(u)).normalized(); hips=[v['p'] for h,v in a['marks'].items() if h.startswith('hip')]; w,m=lamp_fits(t,mag,hips,c,u,f)
            if not w: print('  ok  ',n,k); continue
            bad+=1; o=[]
            for x in np.arange(-6,6.1,.5):
                for y in np.arange(-6,6.1,.5):
                    e=c+f.cross(u)*x+f*y; w2,m2=lamp_fits(t,mag,hips,e,u,f)
                    if not w2 and abs(m2)<.5: o.append((round(float(np.hypot(x,y)),1),[round(v,1) for v in e]))
            print('  LOOK',n,k,[round(v,1) for v in c],', '.join(w),'| better:',*sorted(o)[:4])
print('RESULT',bad)
