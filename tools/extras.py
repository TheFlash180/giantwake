"""More pieces for the long and the tall giants: a pen that lays unbroken magnet roads, organ pipes, tines, sheaves, vines, lattice, rails."""
from legs import *
# every road a part lays is remembered, so tools/check_roads.py can walk them
_road=Part.road
def _logged(s,pts,nrm,*a,**k):
    n=np.asarray(nrm,float); n=np.repeat(n[None],len(pts),0) if n.ndim==1 else n
    if not hasattr(s,'roads'): s.roads=[]
    s.roads.append((np.asarray(pts,float),n)); return _road(s,pts,nrm,*a,**k)
Part.road=_logged
X,Y,Z=A([1.,0,0]),A([0,1.,0]),A([0,0,1.])
class Pen:
    """Lays a road by driving it: go, bend (+ up the wall, - over an edge), turn (+ left), roll. Nothing can come apart."""
    def __init__(s,p,t,n): s.p=A(p,float);s.t=unit(t);s.n=unit(A(n,float)-s.t*(A(n,float)@s.t));s.P=[s.p.copy()];s.N=[s.n.copy()]
    def move(s,d,bend=0.,turn=0.,roll=0.,step=None):
        a=abs(bend)+abs(turn); k=max(1,int(math.ceil(max(a/6.,abs(roll)/8.,d/(2.4 if a+abs(roll)==0 else 1.4)))))
        for i in range(k):
            for h in (0,1):   # half the bend, the step, half the bend
                b=np.cross(s.t,s.n); R=rot(b,bend/k/2)@rot(s.n,turn/k/2)@rot(s.t,roll/k/2); s.t=unit(R@s.t); s.n=R@s.n; s.n=unit(s.n-s.t*(s.n@s.t))
                if h==0: s.p=s.p+s.t*d/k
            s.P.append(s.p.copy());s.N.append(s.n.copy())
        return s
    def go(s,d): return s.move(d)
    def bend(s,deg,r,**k): return s.move(abs(math.radians(deg))*r,bend=deg,**k)
    def turn(s,deg,r,**k): return s.move(abs(math.radians(deg))*r,turn=deg,**k)
    def to(s,p,t,n,k1=1.,k2=1.,step=1.2,flip=0):
        """glide to a new place and lean"""
        p=A(p,float);t=unit(t);n=unit(A(n,float)-t*(A(n,float)@t)); L=np.linalg.norm(p-s.p); m=max(4,int(L*1.1/step)); u=np.linspace(0,1,m+1)[1:,None]
        a,b=s.t*L*k1,t*L*k2; h=lambda u:(2*u**3-3*u**2+1)*s.p+(u**3-2*u**2+u)*a+(3*u**2-2*u**3)*p+(u**3-u**2)*b
        q=h(u); e=1e-3; T=(h(np.clip(u+e,0,1))-h(np.clip(u-e,0,1))); T/=np.linalg.norm(T,axis=1,keepdims=True)
        # carry the lean along, then share out what is missing
        c=[];nn=s.n.copy()
        for v in T: nn=unit(nn-v*(nn@v)); c.append(nn)
        miss=math.degrees(math.atan2(np.cross(c[-1],n)@t,c[-1]@n))+flip
        for i in range(m): w=float(u[i,0]); w=w*w*(3-2*w)*.6+w*.4; s.P.append(q[i]); s.N.append(rot(T[i],miss*w)@c[i])
        s.p,s.t,s.n=p,t,unit(n); return s
    def helix(s,c,axis_y0,r,deg,rise,step=6):
        """round an upright drum (centre c in x,z): deg + = the way from +x to +z"""
        a0=math.atan2(s.p[2]-c[1],s.p[0]-c[0]); y0=s.p[1]; k=max(2,int(abs(deg)/step))
        for i in range(1,k+1):
            a=a0+math.radians(deg)*i/k; o=A([math.cos(a),0,math.sin(a)]); s.P.append(A([c[0],y0+rise*i/k,c[1]])+o*r); s.N.append(o)
        a=a0+math.radians(deg); g=math.copysign(1,deg); s.p=s.P[-1].copy(); s.n=s.N[-1].copy(); s.t=unit(A([-math.sin(a)*g*r*abs(math.radians(deg)),rise,math.cos(a)*g*r*abs(math.radians(deg))])); return s
    def lay(s,part,w=4.4,thick=.3,**k): part.road(s.P,A(s.N),w,thick=thick,**k); return s
def beam(p,a,b,w=.7,h=None,layer=2,tint=0,bevel=.1,solid=True,up=(0,1,0),**k):
    a=A(a,float);b=A(b,float);h=h or w;R=look(b-a,up)
    if solid or max(w,h)>.62: return p.box((a+b)/2,(w,h,np.linalg.norm(b-a)),R=R,layer=layer,tint=tint,bevel=bevel,solid=solid,**k)
    # thin ones are plain bars
    x,y=R[:,0]*w/2,R[:,1]*h/2; c=[-x-y,x-y,x+y,-x+y]
    for i in range(4):
        u,v=c[i],c[(i+1)%4]; n=unit(u+v); q=[a+u,a+v,b+v,b+u]; q=q if np.cross(q[1]-q[0],q[2]-q[0])@n>0 else q[::-1]; p.quad(*q,n=n,layer=layer,tint=tint,cell=5.)
    for e,n in ((a,-R[:,2]),(b,R[:,2])): q=[e+z for z in c]; q=q if np.cross(q[1]-q[0],q[2]-q[0])@n>0 else q[::-1]; p.quad(*q,n=n,layer=layer,tint=tint)
    return p
def _chain(s,a,b,sag,link=.9,layer=2):
    a=A(a,float);b=A(b,float);n=max(3,int(np.linalg.norm(b-a)/link)); t=np.linspace(0,1,n+1)[:,None]; p=a*(1-t)+b*t; p[:,1]-=sag*4*(t*(1-t))[:,0]
    for i in range(n):
        c=(p[i]+p[i+1])/2; d=p[i+1]-p[i]; R=look(d); q=R[:,0] if i%2 else R[:,1]; w=np.linspace(0,2*np.pi,7)[:,None]; s.tube(c+np.cos(w)*unit(d)*link*.64+np.sin(w)*q*link*.34,link*.13,seg=3,layer=layer)
    return s
Part.chain=_chain
def pole(p,a,b,r=.16,layer=2,seg=7,solid=False,tint=0): return p.tube([a,(A(a,float)+A(b,float))/2,b],r,seg=seg,layer=layer,solid=solid,tint=tint)
def cone(p,a,b,r,r2=.03,seg=6,layer=3,tint=0,solid=False,**k):
    a=A(a,float);b=A(b,float); return p.lathe(a,b-a,[(r,0),(r2,np.linalg.norm(b-a))],seg=seg,layer=layer,tint=tint,solid=solid,**k)
def tine(p,pts,r=.2,seg=5,layer=3,tint=0,n=8,solid=False):
    """a curved spike"""
    q=smooth(pts,n)
    for i in range(n-1): p.lathe(q[i],q[i+1]-q[i],[(r*(1-i/n*.85),0),(r*(1-(i+1)/n*.85) if i<n-2 else .02,np.linalg.norm(q[i+1]-q[i])+.03)],seg=seg,layer=layer,tint=tint,solid=solid)
def truss(p,a,b,w=1.6,h=1.6,n=6,r=.2,up=(0,1,0),layer=2,tint=0,solid=False):
    """a lattice girder"""
    a=A(a,float);b=A(b,float);R=look(b-a,up); c=[R@A([x*w/2,y*h/2,0]) for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))]
    for q in c: beam(p,a+q,b+q,r*1.7,layer=layer,tint=tint,bevel=.05,solid=solid,up=up)
    for i in range(n):
        for j in range(4):
            u,v=c[j],c[(j+1)%4]; s0,s1=a+(b-a)*i/n,a+(b-a)*(i+1)/n
            pole(p,s0+(u if i%2 else v),s1+(v if i%2 else u),r*.55,layer=layer,seg=5)
def pipe(p,foot,h,r,axis=(0,1,0),face=(0,0,-1),layer=6,tint=0,cap=0,glow=False):
    """an organ pipe: cone foot, mouth with its lip, body, crown"""
    foot=A(foot,float);a=unit(axis);f=unit(A(face,float)-a*(A(face,float)@a)); ft=r*2.2
    p.lathe(foot,a,[(r*.32,0),(r*.32,.15),(r*.98,ft-.12),(r,ft),(r*.90,ft+.05),(r*.90,ft+r*.75),(r,ft+r*.8),(r,h-.5),(r*1.13,h-.45),(r*1.13,h-.18),(r*1.02,h),(r*.84,h),(r*.80,h-1.4),(0,h-1.4)],seg=14 if r>.6 else 10,layer=layer,tint=tint,solid=False)
    p.lathe(foot,a,[(r,0),(r,h),(0,h)],seg=7,layer=layer,solid=True) if False else p.solid(_tube_col(foot,a,r,h))
    R=look(f,a); m=foot+a*(ft+r*.4)
    p.box(m+f*r*.82,(r*1.15,r*.72,r*.22),R=R,layer=2 if not glow else 0,mat='glow' if glow else 'hull',bevel=.03,solid=False)
    p.box(m+f*r*.98+a*r*.62,(r*1.3,r*.55,r*.12),R=R@rot((1,0,0),-14),layer=3,bevel=.03,solid=False); p.box(m+f*r*.98-a*r*.5,(r*1.3,r*.22,r*.3),R=R,layer=3,bevel=.03,solid=False)
    if cap: p.lathe(foot+a*(h-.1),a,[(r*.9,0),(r*1.5,r*1.4),(r*1.7,r*1.7),(r*1.5,r*1.72),(r*.7,r*.3),(0,r*.3)],seg=14,layer=layer,tint=tint,solid=False)
def _tube_col(o,a,r,h,k=8):
    R=look(a); T=[]; c=[R@A([math.cos(i*2*math.pi/k)*r,math.sin(i*2*math.pi/k)*r,0]) for i in range(k)]; e=a*h
    for i in range(k): q=[o+c[i],o+c[(i+1)%k],o+c[(i+1)%k]+e,o+c[i]+e]; T+=[q[j] for j in (0,1,2,0,2,3)]; T+=[o+e,o+c[i]+e,o+c[(i+1)%k]+e]
    return A(T)
def leaf(p,a,d,L,w,n=None,layer=1,tint=1,bend=.35):
    """one leaf, seen from both sides"""
    a=A(a,float);d=unit(d);sd=unit(np.cross(d,Y+A([.01,0,.02]))) if n is None else unit(np.cross(d,n)); up=np.cross(sd,d); m=a+d*L*.45+up*L*.08; e=a+d*L-Y*L*bend
    T=[a,m-sd*w/2,m+sd*w/2,m-sd*w/2,e,m+sd*w/2]; nn=unit(up+Y*.4); T2=[T[i] for i in (0,2,1,3,5,4)]
    if np.cross(T[1]-T[0],T[2]-T[0])@nn<0: T,T2=T2,T
    p.tris(T,[nn]*6,layer=layer,tint=tint); p.tris(T2,[nn]*6,layer=layer,tint=tint)
def ivy(p,a,d,L,w,out,layer,tint):
    """a real leaf: broad near the stalk, drawn to a point, folded along its rib, the tip hanging"""
    a=A(a,float); d=unit(d); sd=unit(np.cross(d,A(out,float)+A([.01,.02,0]))); up=unit(np.cross(sd,d)); up=up if up@A(out,float)>0 else -up
    R_=[a+d*L*u-up*L*b for u,b in ((0,0),(.30,-.03),(.66,.03),(1.,.16))]; W_=(.10,.5,.34,0)
    for s_ in (-1,1):
        E=[r+sd*s_*w*k+up*w*k*.38 for r,k in zip(R_,W_)]
        for T in ((R_[0],E[0],E[1]),(R_[0],E[1],R_[1]),(R_[1],E[1],E[2]),(R_[1],E[2],R_[2]),(R_[2],E[2],R_[3])):
            n=unit(np.cross(T[1]-T[0],T[2]-T[0])); T=T if n@up>0 else T[::-1]; n=n if n@up>0 else -n
            p.tris(T,[unit(n+up*.5)]*3,layer=layer,tint=tint,wear=SOFT); p.tris(T[::-1],[unit(up*.6-n*.5)]*3,layer=layer,tint=tint,wear=SOFT)
def vine(p,a,L,seed=0,tint=1,out=(0,0,0),dense=5.5,size=.46):
    """a trailing plant: a thin stem, leaves left and right of it, smaller towards the tip, and here and there a side shoot"""
    g=np.random.default_rng(seed); o=A(out,float)
    def run(a,L,o,g,r):
        a=A(a,float); k=max(4,int(L/.45)); t=np.linspace(0,1,k+1)[:,None]; w=np.cumsum(g.normal(0,.07,(k+1,3)),0)*A([1,0,1]); q=a+o*np.sqrt(t)-Y*t**1.15*L+w
        p.tube(q,r,seg=5,layer=1,tint=tint); an=g.random()*6.283
        for i in range(int(L*dense)):
            v=(i+g.random()*.6)/(L*dense); u=v*k; j=min(int(u),k-1); c=q[j]+(q[j+1]-q[j])*(u-j); an+=2.4+g.uniform(-.5,.5); h=A([math.cos(an),0,math.sin(an)]); z=size*g.uniform(.7,1.2)*(1-.55*v)
            ivy(p,c+h*r*.6,h*g.uniform(.6,1.)-Y*g.uniform(.35,1.1),z,z*.82,h*.5+Y,1,tint if g.random()<.75 else (tint+1 if tint<7 else tint))
        return q
    q=run(a,L,o,g,.035)
    for m in range(int(L/1.6)):
        c=q[int(g.uniform(.1,.6)*(len(q)-1))]; an=g.random()*6.283; run(c,L*g.uniform(.25,.45),A([math.cos(an),0,math.sin(an)])*.35,g,.022)
def blade_(p,a,d,L,w,out,tint,layer,fall):
    """a reed: a narrow blade folded along its middle, which bends outward under its own weight"""
    a=A(a,float); d=unit(d); out=A(out,float); sd=unit(np.cross(d,out)); u=(0,.38,.72,1.); Q=[a+d*L*v+out*L*fall*v**2.2-Y*L*fall*.5*v**3 for v in u]; W_=(w*.8,w,w*.62,.0)
    for i in range(3):
        for s_ in (-1,1):
            m=-out*.22*w; q=[Q[i]+m*(i>0),Q[i]+sd*s_*W_[i]/2,Q[i+1]+sd*s_*W_[i+1]/2,Q[i+1]+m]; t=unit(Q[i+1]-Q[i]); n=unit(np.cross(sd,t)); n=n if n@(Y+out*.01)>0 else -n; n=unit(n+sd*s_*.35)
            for T in ([q[0],q[1],q[2]],[q[0],q[2],q[3]]):
                if i==2 and T[1] is q[2]: T=[q[0],q[1],q[3]]
                elif i==2: continue
                T=T if np.cross(T[1]-T[0],T[2]-T[0])@n>0 else T[::-1]; p.tris(T,[n]*3,layer=layer,tint=tint,wear=SOFT); p.tris(T[::-1],[unit(n+Y*.8)]*3,layer=layer,tint=tint,wear=SOFT)
def tuft(p,c,r=1.,h=1.6,n=22,seed=0,tint=1,layer=1,spread=.7,box=None):
    """a clump of grass or reeds; box: (x0,x1,z0,z1), the planter it grows in"""
    g=np.random.default_rng(seed); c=A(c,float)
    for i in range(int(n*2.2)):
        an=g.random()*6.283; q=g.random()**.6*r; b=c+A([math.cos(an)*q,-.04,math.sin(an)*q]); b=b if box is None else A([np.clip(b[0],box[0],box[1]),b[1],np.clip(b[2],box[2],box[3])]); d=A([math.cos(an)*spread*g.uniform(.3,1),1.,math.sin(an)*spread*g.uniform(.3,1)]); blade_(p,b,d,h*g.uniform(.6,1.15),h*.05*g.uniform(.7,1.2),(math.cos(an),0,math.sin(an)),tint,layer,g.uniform(.1,.5))
def sheaf(p,c,h=3.4,r=.9,seed=0,tint=2,lean=(0,0,0)):
    """a tied sheaf of straw: stalk by stalk, drawn in at the band, with ears that hang over"""
    g=np.random.default_rng(seed); c=A(c,float); a=unit(Y+A(lean,float)); R=look(a); W=lambda q,d,z: c+R@A([math.cos(q)*d,math.sin(q)*d,z])
    p.lathe(c,a,[(r*.86,.02),(r*.52,h*.46),(r*.52,h*.52),(r*.66,h*.74),(0,h*.76)],seg=14,layer=2,solid=False)      # the dark between the stalks
    n=max(18,int(r*34))
    for k in range(n):
        q=k/n*math.tau+g.uniform(-.06,.06); tw=g.uniform(-.12,.12); e=g.uniform(.94,1.05); o=g.uniform(0,.05)*r
        P=[W(q-tw,r*(1.0+g.uniform(-.07,.05)),.0),W(q-tw*.4,r*.76+o,h*.24),W(q,r*.60+o,h*.48),W(q+tw*.4,r*.72+o,h*.66*e),W(q+tw,r*g.uniform(.84,1.06),h*.82*e)]
        p.tube(P,r*math.pi/n*.74,seg=5,layer=0,tint=tint)
        if k%2==0:      # an ear
            d=unit(P[-1]-P[-2]+R@A([math.cos(q),math.sin(q),0])*.12*r); p.lathe(P[-1]-d*.03,d,[(0,0),(r*.085,h*.04),(r*.10,h*.09),(r*.06,h*.15),(0,h*.20)],seg=6,layer=0,tint=tint,solid=False)
    for i in range(14): an=g.random()*math.tau; u=g.random()*r*.6; leaf(p,c+R@A([math.cos(an)*u,math.sin(an)*u,h*.72]),a+R@A([math.cos(an),math.sin(an),0])*.5,h*.36*g.uniform(.8,1.2),.12,n=R@A([-math.sin(an),math.cos(an),0]),layer=0,tint=tint,bend=.1)
    for z in (-.10,.10): p.ring(c+a*(h*.49+z*r),a,r*.74,.14*r,.15*r,bevel=.03,layer=2,seg=22,solid=False)      # the band, twice round
def rail(p,pts,h=1.1,layer=2,r=.07,every=None,**k): p.railing(pts,h,every,r,layer,post=2,**k)
def bowl(p,c,axis,r,layer=6,tint=0,glow=0,seg=24,depth=.6):
    """a lamp in its brass bowl"""
    seg=max(seg,30)
    p.lathe(c,axis,[(0,-r*.55*depth/.6),(r*.6,-r*.45*depth/.6),(r*.95,-r*.1),(r*1.08,r*.1),(r*1.08,r*.34),(r*.90,r*.38),(r*.84,r*.2),(0,r*.2)],seg=seg,layer=layer,tint=tint); p.lathe(c,axis,[(r*.82,r*.21),(r*.6,r*.42),(0,r*.52)],seg=seg,mat='glow',tint=glow,solid=False)
def planks(p,x0,x1,z0,z1,y,along='x',w=1.15,gap=.09,th=.24,seed=0,layer=5,joist=True):
    """a floor of planks, top at y"""
    g=np.random.default_rng(seed); a0,a1=(z0,z1) if along=='x' else (x0,x1); k=max(1,round((a1-a0)/w)); d=(a1-a0)/k
    for i in range(k):
        c=a0+d*(i+.5); e=g.uniform(-.12,.12,2) if along=='x' else g.uniform(-.12,.12,2); q=g.uniform(-.025,.0)
        if along=='x': p.box(((x0+x1)/2+(e[0]+e[1])/2,y-th/2+q,c),(x1-x0+e[1]-e[0],th,d-gap),layer=layer,bevel=.04,solid=False)
        else: p.box((c,y-th/2+q,(z0+z1)/2+(e[0]+e[1])/2),(d-gap,th,z1-z0+e[1]-e[0]),layer=layer,bevel=.04,solid=False)
    p.solid(_boxcol((x0,y-th,z0),(x1,y,z1)))
    if joist:
        for u in (.18,.82):
            if along=='x': p.box((x0+(x1-x0)*u,y-th-.16,(z0+z1)/2),(.34,.32,z1-z0-.1),layer=2,bevel=.05,solid=False)
            else: p.box(((x0+x1)/2,y-th-.16,z0+(z1-z0)*u),(x1-x0-.1,.32,.34),layer=2,bevel=.05,solid=False)
def _boxcol(a,b):
    q=[A([(a,b)[i][0],(a,b)[j][1],(a,b)[k][2]],float) for i in (0,1) for j in (0,1) for k in (0,1)]; f=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
    return A([q[i] for a_,b_,d,e in f for i in (a_,b_,d,a_,d,e)])
def bellows(p,a,b,r,n=6,layer=2,sq=False):
    a=A(a,float);b=A(b,float);L=np.linalg.norm(b-a);d=L/n;pr=[(r*.72,0)]
    for i in range(n): pr+=[(r,d*(i+.35)),(r,d*(i+.55)),(r*.80,d*(i+1)-.02),(r*.80,d*(i+1))]
    p.lathe(a,b-a,pr,seg=22,layer=layer,solid=False,wear_steps=False); p.solid(_tube_col(a,unit(b-a),r,L,10))
    for i in range(0,n+1,max(1,n//2)): p.ring(a+(b-a)*i/n,b-a,r*1.05,r*.2,.3,layer=6,seg=22,solid=False)
def hook(p,at,arm):
    """what a tether takes hold of: a brass eye with a small lamp; the mark sits at `at`"""
    at=A(at,float); a=A(arm,float); d=unit(at-a); pole(p,a,at-d*.75,.17); p.ring(at,np.cross(d,Y) if abs(d[1])<.9 else X,.95,.26,.34,layer=6,seg=16,solid=False); p.cyl(at-d*1.15,at-d*.85,.42,layer=6,seg=10,solid=False)
    p.lathe(at-d*1.0,(0,1,0),[(0,.25),(.32,.42),(.32,.6),(0,.75)],seg=8,mat='glow',solid=False) if abs(d[1])<.7 else None
def chainlets(p,a,n,L,step,seed=0,weight=True,link=.5):
    """hanging chains in a row"""
    g=np.random.default_rng(seed); a=A(a,float)
    for i in range(n):
        q=a+A(step,float)*i; l=L*g.uniform(.6,1.15); p.chain(q,q-Y*l,0,link=link)
        if weight: p.lathe(q-Y*(l+.7),(0,1,0),[(0,0),(.34,.05),(.4,.3),(.18,.7),(0,.75)],seg=8,layer=6,solid=False)
