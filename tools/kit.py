"""A construction kit for machines. Builds parts from chamfered plates, drums, tubes, panelled hulls and magnet roads,
shades them (soft shade and worn edges in the vertex colours) and writes a GLB. Godot axes: x right, y up, -z forward.

Vertex colour: r = soft shade, g = how worn (edges), b = texture layer / 8, a = paint number / 16.
Layers: 0 painted 1 green 2 dark rust 3 plate 4 masonry 5 planks 6 copper 7 mossy stone"""
import numpy as np, json, struct, sys, math
sys.path.insert(0,'/opt/bpy')
A=np.array
def unit(v): v=np.asarray(v,float); return v/(np.linalg.norm(v)+1e-12)
def look(z,up=(0,1,0)):
    """rotation whose columns are x,y,z with z along the given direction"""
    z=unit(z); up=A(up,float)
    if abs(z@unit(up))>.999: up=A([1,0,0.]) if abs(z[0])<.9 else A([0,0,1.])
    x=unit(np.cross(up,z)); return np.stack([x,np.cross(z,x),z],1)
def rot(axis,deg):
    a=unit(axis); t=math.radians(deg); c,s=math.cos(t),math.sin(t); K=A([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]); return np.eye(3)*c+s*K+(1-c)*np.outer(a,a)
SOFT=1e-3      # as wear: grass and reeds, which never carry Burr however flat they bend
ROUND=30.      # sides of a round thing one metre in radius
class Part:
    def __init__(s,name,at=(0,0,0),seed=1):
        s.name=name; s.at=A(at,float); s.rng=np.random.default_rng(seed)
        s.m={k:[[],[],[],[]] for k in ('hull','mag','glow')}   # pos, normal, colour, uv : lists of (3n) triangle soup
        s.col=[]; s.magcol=[]; s.railcol=[]; s.marks={}
    # -- raw triangles
    def tris(s,P,N,layer=0,tint=0,wear=0.,mat='hull',uv=None):
        P=np.asarray(P,float).reshape(-1,3); N=np.asarray(N,float).reshape(-1,3); n=len(P)
        C=np.zeros((n,4)); C[:,0]=1; C[:,1]=wear; C[:,2]=(layer+.5)/8; C[:,3]=(tint+.5)/16
        m=s.m[mat]; m[0].append(P); m[1].append(N); m[2].append(C); m[3].append(np.zeros((n,2)) if uv is None else np.asarray(uv,float).reshape(-1,2))
    def quad(s,a,b,c,d,n=None,cells=1,**k):
        """a b c d counter-clockwise seen from outside"""
        a,b,c,d=[np.asarray(x,float) for x in (a,b,c,d)]
        if n is None: n=unit(np.cross(c-a,d-b))
        mx=k.pop('cell',2.6); nu=max(1,min(16,int(np.ceil(max(np.linalg.norm(b-a),np.linalg.norm(c-d))/mx)))); nv=max(1,min(16,int(np.ceil(max(np.linalg.norm(d-a),np.linalg.norm(c-b))/mx))))
        u=np.linspace(0,1,nu+1)[None,:,None]; v=np.linspace(0,1,nv+1)[:,None,None]
        g=(a*(1-u)+b*u)*(1-v)+(d*(1-u)+c*u)*v
        p0,p1,p2,p3=g[:-1,:-1],g[:-1,1:],g[1:,1:],g[1:,:-1]
        T=np.stack([p0,p1,p2,p0,p2,p3],2).reshape(-1,3); s.tris(T,np.repeat(n[None],len(T),0),**k)
    def solid(s,P,mag=False): (s.magcol if mag else s.col).append(np.asarray(P,float).reshape(-1,3))
    def guard(s,pts,h=1.12,th=.16,foot=.12):
        """an unseen low wall along a railing (or a drooping rope): it stops Burr on legs and as a wheel, and nothing else. One smooth strip, so nothing catches on a post"""
        P=[A(q,float) for q in pts]; Q=[P[0]]
        for i in range(1,len(P)-1):      # posts in a straight line make no corner
            if unit(P[i]-Q[-1])@unit(P[i+1]-P[i])<.9998: Q.append(P[i])
        Q.append(P[-1]); f=lambda v: unit(A([v[2],0,-v[0]])); d=[f(b-a) for a,b in zip(Q[:-1],Q[1:])]; shut=np.linalg.norm(Q[0]-Q[-1])<.01
        m=[]
        for i in range(len(Q)):
            a,b=(d[i-1] if i or shut else d[0]),(d[i] if i<len(d) else d[0] if shut else d[-1]); n=unit(a+b); m.append(n*min(2.,1/max(.3,n@b)))
        l=[q+n*th/2 for q,n in zip(Q,m)]; r=[q-n*th/2 for q,n in zip(Q,m)]; u=A([0,h,0]); w=A([0,foot,0]); T=[]
        F=lambda a,b,c,e,n: T.extend((a,b,c,a,c,e) if np.cross(b-a,c-a)@n>0 else (a,c,b,a,e,c))
        for i in range(len(d)):
            F(l[i]-w,l[i+1]-w,l[i+1]+u,l[i]+u,d[i]); F(r[i]-w,r[i+1]-w,r[i+1]+u,r[i]+u,-d[i]); F(l[i]+u,l[i+1]+u,r[i+1]+u,r[i]+u,A([0,1.,0]))
        if not shut: F(l[0]-w,r[0]-w,r[0]+u,l[0]+u,Q[0]-Q[1]); F(l[-1]-w,r[-1]-w,r[-1]+u,l[-1]+u,Q[-1]-Q[-2])
        s.railcol.append(A(T))
    def railing(s,pts,h=1.1,every=None,r=.07,layer=2,tint=0,post=2,knob=6,knobtint=0,mid=True,wall=True):
        """a finished handrail: feet on the floor, a second bar, a knob where it starts, turns and ends; solid for Burr.
        every: a post each so many metres (else one at every point)"""
        P=[A(q,float) for q in pts]; U=A([0,1.,0]); runs=[[P[0]]]; wall and s.guard(P,h+.04)
        for i in range(1,len(P)):
            runs[-1].append(P[i])
            if i<len(P)-1 and unit(P[i]-P[i-1])@unit(P[i+1]-P[i])<.93: runs.append([P[i]])      # a true corner
        ends=[]
        for q in runs:
            q=A(q)
            if every:
                L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]; n=max(1,int(round(L[-1]/every))); t=np.linspace(0,L[-1],n+1); at=np.stack([np.interp(t,L,q[:,i]) for i in range(3)],1)
            else: at=q
            line=q if len(q)>2 and unit(q[1]-q[0])@unit(q[-1]-q[-2])<.9999 else q[[0,-1]]
            s.tube(line+U*h,r,seg=8,layer=layer,tint=tint)
            if mid: s.tube(line+U*h*.54,r*.6,seg=4,layer=post)
            for p in at[1:-1]: s.tube([p-U*.04,p+U*h],r*.85,seg=5,layer=post); s.lathe(p,U,[(r*2.2,0),(r*2.0,.05),(r*.8,.09)],seg=6,layer=post,solid=False,smooth=False)
            for p in (at[0],at[-1]):
                if not any(np.linalg.norm(p-e)<.05 for e in ends): ends.append(p)
        for p in ends: s.tube([p-U*.04,p+U*(h-.02)],r*1.35,seg=7,layer=post); s.lathe(p,U,[(r*3.2,0),(r*3.0,.07),(r*1.3,.13)],seg=12,layer=knob,tint=knobtint,solid=False); s.lathe(p+U*(h-.12),U,[(r*1.4,0),(r*2.0,.04),(r*1.5,.09),(r*2.1,.17),(r*1.9,.26),(r*1.0,.32),(0,.34)],seg=12,layer=knob,tint=knobtint,solid=False)
        return s
    # -- shapes
    def box(s,c,size,R=None,bevel=.12,layer=0,tint=0,solid=True,mat='hull',taper=(1,1),cell=2.6,lite=False):
        """lite: no chamfers, 12 triangles; cell: how finely big faces are cut for the soft shade"""
        c=A(c,float); h=A(size,float)/2; R=np.eye(3) if R is None else R; b=0 if lite else min(bevel,h.min()*.9)
        def pt(sx,sy,sz,ax):   # corner of the face whose axis is ax
            q=A([sx,sy,sz],float)*h; q=q-A([sx,sy,sz])*b*(np.arange(3)!=ax)
            if taper!=(1,1) and sy>0: q=q*A([taper[0],1,taper[1]])
            return c+R@q
        S=(-1,1); k=dict(layer=layer,tint=tint,mat=mat,cell=cell)
        for ax in range(3):
            u,v=[(1,2),(2,0),(0,1)][ax]
            for sg in S:
                cs=[]
                for su,sv in ((-1,-1),(1,-1),(1,1),(-1,1)):
                    q=[0,0,0]; q[ax]=sg;q[u]=su;q[v]=sv; cs.append(pt(*q,ax))
                if sg<0: cs=cs[::-1]
                s.quad(*cs,**k)
        # chamfers, worn bright
        for ax in range(0 if lite else 3):
            u,v=[(1,2),(2,0),(0,1)][ax]
            for su in S:
                for sv in S:
                    def e(sa,on):
                        q=[0,0,0]; q[ax]=sa;q[u]=su;q[v]=sv; return pt(*q,on)
                    q=[e(-1,u),e(1,u),e(1,v),e(-1,v)]; n=np.zeros(3); n[u]=su;n[v]=sv; n=R@unit(n)
                    if np.cross(q[2]-q[0],q[3]-q[1])@n<0: q=q[::-1]
                    s.quad(*q,n=n,wear=1.,**k)
        k.pop('cell')
        for sx in (() if lite else S):
            for sy in S:
                for sz in S:
                    t=[pt(sx,sy,sz,i) for i in range(3)]; n=R@unit([sx,sy,sz])
                    if np.cross(t[1]-t[0],t[2]-t[0])@n<0: t=t[::-1]
                    s.tris(t,[n]*3,wear=1.,**k)
        if solid:
            q=[]
            for sx in S:
                for sy in S:
                    for sz in S:
                        z=A([sx,sy,sz])*h
                        if taper!=(1,1) and sy>0: z=z*A([taper[0],1,taper[1]])
                        q.append(c+R@z)
            f=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
            s.solid([q[i] for a,b,d,e in f for i in (a,b,d,a,d,e)])
        return s
    def lathe(s,o,axis,prof,seg=24,layer=0,tint=0,solid=True,mat='hull',mag=False,smooth=True,wear_steps=True,arc=(0,360)):
        """prof: (radius, distance along axis) pairs. Every step gets its own flat ring, so edges stay crisp."""
        if smooth and seg>=8: r_=max(q[0] for q in prof); seg=max(seg,int(min(48,ROUND*r_**.5)*(arc[1]-arc[0])/360))      # as many sides as its size asks for
        o=A(o,float); R=look(axis); full=arc==(0,360); th=np.radians(np.linspace(arc[0],arc[1],seg+1)); cs=np.stack([np.cos(th),np.sin(th)],1)
        P=lambda i,r,z:o+R@A([cs[i,0]*r,cs[i,1]*r,z])
        for (r0,z0),(r1,z1) in zip(prof[:-1],prof[1:]):
            l=math.hypot(r1-r0,z1-z0)
            if l<1e-6: continue
            nr,nz=(z1-z0)/l,-(r1-r0)/l; w=1. if (wear_steps and l<.45 and abs(nr)>.2 and abs(nz)>.2) else 0.
            nd=max(1,int(l/3)); T=[];N=[];U=[]
            for d in range(nd):
                ra,za=r0+(r1-r0)*d/nd,z0+(z1-z0)*d/nd; rb,zb=r0+(r1-r0)*(d+1)/nd,z0+(z1-z0)*(d+1)/nd
                for i in range(seg):
                    q=[P(i,ra,za),P(i+1,ra,za),P(i+1,rb,zb),P(i,rb,zb)]
                    if smooth: n=[R@A([cs[j,0]*nr,cs[j,1]*nr,nz]) for j in (i,i+1,i+1,i)]
                    else: a=(th[i]+th[i+1])/2; n=[R@A([math.cos(a)*nr,math.sin(a)*nr,nz])]*4
                    for j in (0,1,2,0,2,3): T.append(q[j]);N.append(n[j])
            s.tris(T,N,layer=layer,tint=tint,wear=w,mat=mat)
        if solid:
            sg=min(seg,18) if not mag else seg; th=np.radians(np.linspace(arc[0],arc[1],sg+1)); cs=np.stack([np.cos(th),np.sin(th)],1); T=[]
            for (r0,z0),(r1,z1) in zip(prof[:-1],prof[1:]):
                for i in range(sg):
                    q=[P(i,r0,z0),P(i+1,r0,z0),P(i+1,r1,z1),P(i,r1,z1)]; T+=[q[j] for j in (0,1,2,0,2,3)]
            s.solid(T,mag)
        return s
    def cyl(s,a,b,r,r2=None,bevel=.12,seg=20,**k):
        a=A(a,float);b=A(b,float);L=np.linalg.norm(b-a);r2=r if r2 is None else r2;v=min(bevel,r*.5,L*.3)
        return s.lathe(a,b-a,[(0,0),(r-v,0),(r,v),(r2,L-v),(r2-v,L),(0,L)],seg=seg,**k)
    def ring(s,c,axis,R,thick,width,bevel=.1,seg=32,**k):
        v=min(bevel,thick*.4,width*.4); w=width/2; q=R-thick
        return s.lathe(c,axis,[(q,-w),(R-v,-w),(R,-w+v),(R,w-v),(R-v,w),(q,w),(q,-w)],seg=seg,**k)
    def tube(s,pts,r,seg=8,layer=2,tint=0,solid=False,mat='hull'):
        pts=np.asarray(pts,float); t=np.gradient(pts,axis=0); up=A([0.,1,0]) if abs(unit(t[0])[1])<.9 else A([1.,0,0]); rings=[];nr=[]
        for p,d in zip(pts,t):
            R=look(d,up); up=R[:,1]; a=np.linspace(0,2*np.pi,seg+1); n=(R@np.stack([np.cos(a),np.sin(a),0*a])).T; rings.append(p+n*r); nr.append(n)
        T=[];N=[]
        for i in range(len(pts)-1):
            for j in range(seg):
                for (x,y) in ((i,j),(i,j+1),(i+1,j+1),(i,j),(i+1,j+1),(i+1,j)): T.append(rings[x][y]);N.append(nr[x][y])
        if r>.055 and np.linalg.norm(pts[0]-pts[-1])>r:      # a pipe has ends
            for i,e in ((0,-unit(t[0])),(-1,unit(t[-1]))):
                for j in range(1,seg-1): q=[rings[i][0],rings[i][j],rings[i][j+1]]; T+=q if np.cross(q[1]-q[0],q[2]-q[0])@e>0 else [q[0],q[2],q[1]]; N+=[e]*3
        s.tris(T,N,layer=layer,tint=tint,mat=mat)
        if solid: s.solid(T)
        return s
    def chain(s,a,b,sag,link=.9,layer=2):
        a=A(a,float);b=A(b,float);n=max(3,int(np.linalg.norm(b-a)/link)); t=np.linspace(0,1,n+1)[:,None]; p=a*(1-t)+b*t; p[:,1]-=sag*4*(t*(1-t))[:,0]
        for i in range(n):
            c=(p[i]+p[i+1])/2; d=p[i+1]-p[i]; R=look(d); q=R[:,0] if i%2 else R[:,1]
            a_=np.linspace(0,2*np.pi,9)[:,None]; s.tube(c+np.cos(a_)*unit(d)*link*.62+np.sin(a_)*q*link*.32,link*.11,seg=5,layer=layer)
        return s
    def loft(s,secs,layer=0,tint=0,panels=True,gap=.10,lift=.32,skip=.04,caps=True,solid=True,var=(0,0,0,1,2),tints=(0,),split=.35,under=2):
        """A hull through closed outlines (same number of points, counter-clockwise seen from the start looking along the hull).
        Every cell becomes a raised plate; some are split, some are gone and show the dark frame below."""
        S=np.asarray(secs,float); m,n=S.shape[:2]; mid=S.mean(1)
        for i in range(m-1):
            for j in range(n):
                a,b,c,d=S[i,j],S[i,(j+1)%n],S[i+1,(j+1)%n],S[i+1,j]; nm=np.cross(c-a,d-b); l=np.linalg.norm(nm)
                if l<1e-6: continue
                nm/=l; cen=(a+b+c+d)/4
                if nm@(cen-(mid[i]+mid[i+1])/2)<0: a,b,c,d=b,a,d,c; nm=-nm
                s.quad(a,b,c,d,layer=under,tint=tint)
                if solid: s.solid([a,b,c,a,c,d])
                if not panels: continue
                cells=[(0,1,0,1)]; r=s.rng.random()
                if r<split: q=s.rng.uniform(.35,.65); cells=[(0,q,0,1),(q,1,0,1)] if s.rng.random()<.5 else [(0,1,0,q),(0,1,q,1)]
                for u0,u1,v0,v1 in cells:
                    if s.rng.random()<skip: continue
                    f=lambda u,v:(a*(1-u)+b*u)*(1-v)+(d*(1-u)+c*u)*v
                    q=[f(u0,v0),f(u1,v0),f(u1,v1),f(u0,v1)]; s.plate(q,nm,lift*s.rng.uniform(.55,1.25),gap,layer=int(s.rng.choice(var)) if layer==0 else layer,tint=int(s.rng.choice(tints)))
        if caps:
            for sec,sg in ((S[0],-1),(S[-1],1)):
                c=sec.mean(0); T=[];ax=unit(mid[-1]-mid[0])*sg
                for j in range(n):
                    t=[c,sec[j],sec[(j+1)%n]]
                    if np.cross(t[1]-t[0],t[2]-t[0])@ax<0: t=[t[0],t[2],t[1]]
                    T+=t
                s.tris(T,[ax]*len(T),layer=3,tint=tint)
                if solid: s.solid(T)
        return s
    def plate(s,q,n,lift,gap,layer=0,tint=0,bev=.07):
        q=[np.asarray(x,float) for x in q]; c=sum(q)/4; ins=lambda p,g:p+(c-p)*min(.45,g/(np.linalg.norm(c-p)+1e-9)*1.4)
        lo=[ins(p,gap) for p in q]; hi=[ins(p,gap)+n*(lift-bev) for p in q]; tp=[ins(p,gap+bev*1.3)+n*lift for p in q]; k=dict(layer=layer,tint=tint)
        s.quad(*tp,n=n,**k)
        for i in range(4):
            j=(i+1)%4; sn=unit(np.cross(hi[j]-hi[i],n)); 
            if sn@(((q[i]+q[j])/2)-c)<0: sn=-sn
            for (e,f,g,h,nn,w) in ((lo[i],lo[j],hi[j],hi[i],sn,.0),(hi[i],hi[j],tp[j],tp[i],unit(sn+n),1.)):
                if np.cross(g-e,h-f)@nn<0: e,f,g,h=f,e,h,g
                s.quad(e,f,g,h,n=nn,wear=w,**k)
    def bolts(s,a,b,n,axis,r=.16,h=.12,layer=2):
        a=A(a,float);b=A(b,float)
        for t in np.linspace(0,1,n): p=a+(b-a)*t; s.lathe(p,axis,[(r,0),(r*.9,h),(0,h)],seg=6,layer=layer,solid=False,smooth=False)
        return s
    def piston(s,a,b,r,layer=2):
        a=A(a,float);b=A(b,float);m=a+(b-a)*.55
        s.cyl(a,m,r,layer=layer,seg=12); s.cyl(m,b,r*.55,layer=3,seg=10,solid=False); s.ring(m,b-a,r*1.22,r*.4,r*.6,layer=6,seg=12,solid=False)
        return s
    # -- the magnet road: a pale ribbon with raised kerbs
    def road(s,pts,nrm,width=4.4,thick=.35,kerb=True,v0=0.,end=True,flow=1):
        """flow: which way the lit arrows run. 1 from first point to last, -1 back again, 0 from both ends to the middle"""
        pts=np.asarray(pts,float); nrm=np.asarray(nrm,float); 
        if nrm.ndim==1: nrm=np.repeat(nrm[None],len(pts),0)
        t=np.gradient(pts,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True); nrm=nrm-t*(nrm*t).sum(1,keepdims=True); nrm/=np.linalg.norm(nrm,axis=1,keepdims=True)
        side=np.cross(t,nrm); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]+v0; w=width/2
        V=L if flow>0 else L[-1]-L if flow<0 else np.minimum(L,L[-1]-L); l,r=pts-side*w,pts+side*w; T=[];N=[];U=[]
        for i in range(len(pts)-1):
            for (P,a,u) in ((l,i,0.),(r,i,1.),(r,i+1,1.),(l,i,0.),(r,i+1,1.),(l,i+1,0.)): T.append(P[a]);N.append(nrm[a]);U.append((u,V[a]))
        q=np.cross(T[1]-T[0],T[2]-T[0])@N[0]
        if q<0: T=[T[k+j] for k in range(0,len(T),3) for j in (0,2,1)];N=[N[k+j] for k in range(0,len(N),3) for j in (0,2,1)];U=[U[k+j] for k in range(0,len(U),3) for j in (0,2,1)]
        s.tris(T,N,mat='mag',uv=U,layer=3)
        S=[]   # where a road twists, its two triangles lean apart and shake the wheel: more strips side by side there
        for i in range(len(pts)-1):
            a,b,c,d=l[i],r[i],r[i+1],l[i+1]; bend=math.degrees(math.acos(np.clip(unit(np.cross(b-a,c-a))@unit(np.cross(c-a,d-a)),-1,1))); k=1 if bend<5 else min(6,2+int(bend/8))
            for j in range(k):
                e,f,g,h=a+(b-a)*j/k,a+(b-a)*(j+1)/k,d+(c-d)*(j+1)/k,d+(c-d)*j/k; S+=[e,g,f,e,h,g] if q<0 else [e,f,g,e,g,h]
        s.solid(S,True)
        lb,rb=l-nrm*thick,r-nrm*thick
        def strip(P,Q,nn,layer,wear=0.):
            for i in range(len(pts)-1):
                a,b,c,d=P[i],P[i+1],Q[i+1],Q[i]; m=unit(nn[i]+nn[i+1])
                if np.cross(c-a,d-b)@m<0: a,b,c,d=b,a,d,c
                s.quad(a,b,c,d,n=m,layer=layer,wear=wear)
        strip(lb,rb,-nrm,2); s.solid([x for i in range(len(pts)-1) for x in ((lb[i],lb[i+1],rb[i+1],lb[i],rb[i+1],rb[i]))])
        for P,B,sg in ((l,lb,-1),(r,rb,1)):
            o=side*sg; k=.16; hh=.10
            if kerb:
                a0,a1,a2,a3=P,P+nrm*hh,P+nrm*hh+o*k,B+o*k
                strip(a0,a1,-o,6);strip(a1,a2,nrm,6,1.);strip(a2,a3,o,2);strip(a3,B,-nrm,2)
            else: strip(P,B,o,2)
        # both ends are closed: nobody looks into a road
        if np.linalg.norm(pts[0]-pts[-1])>.05:
            for i,e in ((0,-t[0]),(-1,t[-1])):
                c=[(lb[i],rb[i],r[i],l[i])]
                if kerb: c+=[(B[i],B[i]+side[i]*sg*.16,P[i]+nrm[i]*.10+side[i]*sg*.16,P[i]+nrm[i]*.10) for P,B,sg in ((l,lb,-1),(r,rb,1))]
                for q in c: s.quad(*(q if np.cross(q[1]-q[0],q[2]-q[0])@e>0 else q[::-1]),n=e,layer=2,cell=9.)
        return s
    def mark(s,name,p,fwd=(0,0,-1),up=(0,1,0),**extra): s.marks[name]=dict(p=[float(x) for x in p],f=[float(x) for x in unit(fwd)],u=[float(x) for x in unit(up)],**extra); return s
def arc(c,r,a0,a1,plane_u,plane_v,step=6):
    """points and outward normals round a circle, angles in degrees"""
    n=max(2,int(abs(a1-a0)/step)+1); a=np.radians(np.linspace(a0,a1,n))[:,None]; u=A(plane_u,float);v=A(plane_v,float); d=np.cos(a)*u+np.sin(a)*v; return A(c,float)+d*r,d
def smooth(p,n=40):
    from scipy.interpolate import CubicSpline
    p=np.asarray(p,float); t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]; return CubicSpline(t,p)(np.linspace(0,t[-1],n))
# ---- nothing may hang loose in the air ------------------------------------------------
def tree(T):
    import bpy; from mathutils.bvhtree import BVHTree; T=np.asarray(T,float).reshape(-1,3); return BVHTree.FromPolygons([tuple(v) for v in T],[(i,i+1,i+2) for i in range(0,len(T),3)],all_triangles=True)
def groups(T,far=.05):
    """which triangles hang together (touch, or nearer than far); the biggest group first"""
    from mathutils import Vector
    _,ix=np.unique(np.round(T.reshape(-1,3)*400).astype(np.int64),axis=0,return_inverse=True); ix=ix.reshape(-1,3); up=list(range(ix.max()+1))
    def f(i):
        while up[i]!=i: up[i]=up[up[i]]; i=up[i]
        return i
    for a,b,c in ix: r=f(a); up[f(b)]=r; up[f(c)]=r
    r=ix[:,0]; full=tree(T); first=A([f(i) for i in r])
    for a,b in full.overlap(full):
        if first[a]!=first[b]: up[f(r[a])]=f(r[b])
    main=np.bincount(A([f(i) for i in r])).argmax()
    for i in range(len(T)):      # those that touch nothing may still be a hair away
        if f(r[i])==f(main): continue
        for q in (*T[i],T[i].mean(0)):
            for h in full.find_nearest_range(Vector(q),far):
                if h[2] is not None: up[f(r[i])]=f(r[h[2]])
    # and the other way round: a corner of the big piece near the middle of a loose one
    loose=[i for i in range(len(T)) if f(r[i])!=f(main)]
    if loose:
        small=tree(T[loose]); lo,hi=T[loose].min((0,1))-far,T[loose].max((0,1))+far
        for i in range(len(T)):
            if f(r[i])!=f(main): continue
            for q in (*T[i],T[i].mean(0),*((T[i][j]*(1-u)+T[i][(j+1)%3]*u) for j in range(3) for u in (.25,.5,.75))):
                if (q<lo).any() or (q>hi).any(): continue
                for h in small.find_nearest_range(Vector(q),far):
                    if h[2] is not None: up[f(r[loose[h[2]]])]=f(main)
    c=A([f(i) for i in r]); _,c=np.unique(c,return_inverse=True); return full,sorted([np.where(c==k)[0] for k in range(c.max()+1)],key=lambda l:-len(l))
def gap(full,T,own,l,most=4.):
    """the shortest way from a loose group (l) to anything that is not loose itself (own: all that is)"""
    from mathutils import Vector
    own=set(int(i) for i in own); best=None; bd=most
    for i in l[::max(1,len(l)//400)]:
        for q in (*T[i],T[i].mean(0)):
            for d in (.15,.5,1.5,most):
                if d>bd*2.5 and best is not None: break
                hit=[h for h in full.find_nearest_range(Vector(q),min(d,bd)) if h[2] is not None and h[2] not in own]
                if hit: h=min(hit,key=lambda h:h[3]); best=A(h[0])-q; bd=max(h[3],1e-3); break
    return best
def settle(p,most=.45):
    """what hangs a little way off is pushed home; a rivet with nothing behind it goes. Roads never move"""
    ks=[k for k in p.m if p.m[k][0]]
    if not ks: return
    for k in ks: p.m[k]=[[np.concatenate(x)] for x in p.m[k]]
    n=[len(p.m[k][0][0])//3 for k in ks]; T=np.concatenate([p.m[k][0][0] for k in ks]).reshape(-1,3,3); road=np.concatenate([np.full(c,k=='mag') for k,c in zip(ks,n)]); gone=np.zeros(len(T),bool); moved=0
    for turn in range(5):
        full,g=groups(T,.03); again=False; adrift=np.concatenate(g[1:]) if len(g)>1 else []
        for l in g[1:]:
            if road[l].any() or gone[l].any(): continue
            w=gap(full,T,adrift,l); d=np.linalg.norm(w) if w is not None else 9; big=np.ptp(T[l].reshape(-1,3),axis=0).max()
            if d<most*(1 if big>.7 else 1.8): T[l]+=w*(1+.04/max(d,.04)); moved+=1; again=True
            elif big<.7: gone[l]=True; T[l]=T[g[0][0]][0]
        if not again: break
    i=0
    for k,c in zip(ks,n): keep=np.repeat(~gone[i:i+c],3); p.m[k]=[[T[i:i+c].reshape(-1,3)[keep]]]+[[x[0][keep]] for x in p.m[k][1:]]; i+=c
    if moved or gone.any(): print(f'  {p.name}: {moved} pieces pushed home, {int(gone.sum())} loose triangles dropped')
def fights(T,near=.003):
    """faces that lie in one another: pairs of flat faces (number of each triangle's face, pairs with the shared area in m2). Two such faces flicker over who is seen"""
    from mathutils import Vector
    X=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); l=np.linalg.norm(X,axis=1); ar=l/2; N=X/np.maximum(l,1e-12)[:,None]
    _,ix=np.unique(np.round(T.reshape(-1,3)*500).astype(np.int64),axis=0,return_inverse=True); ix=ix.reshape(-1,3); up=list(range(len(T)))
    def f(i):
        while up[i]!=i: up[i]=up[up[i]]; i=up[i]
        return i
    at={}      # triangles that share a corner and look the same way are one face
    for i in range(len(T)):
        if ar[i]<1e-6: continue
        for v in ix[i]:
            for j in at.setdefault(v,[]):
                if N[i]@N[j]>.9998: up[f(i)]=f(j); break
            else: at[v].append(i)
    F=A([f(i) for i in range(len(T))]); full=tree(T); pairs={}
    for i in np.where(ar>.004)[0]:
        k=int(min(6,max(1,math.ceil(math.sqrt(ar[i])/.35)))); a,b,c=T[i]; w=ar[i]/(k*k)
        for u in range(k):
            for v in range(2*(k-u)-1):      # the middle of each of k*k equal parts
                q=v//2; s1,s2=((u+1/3)/k,(q+1/3)/k) if v%2==0 else ((u+2/3)/k,(q+2/3)/k); pt=a+(b-a)*s1+(c-a)*s2; got=set()
                for h in full.find_nearest_range(Vector(pt),near):
                    j=h[2]
                    if F[j]!=F[i] and N[j]@N[i]>.9995 and F[j] not in got: got.add(F[j]); e=(min(F[i],F[j]),max(F[i],F[j])); pairs[e]=pairs.get(e,0)+w/2
    return F,N,ar,pairs
def part_fights(p,lift=.006):
    """of two faces in one plane the smaller is lifted a hair, in looks only"""
    ks=[k for k in p.m if p.m[k][0]]
    if not ks: return
    for k in ks: p.m[k]=[[np.concatenate(x)] for x in p.m[k]]
    was=None; lift*=min(1.,np.ptp(np.concatenate([p.m[k][0][0] for k in ks]),axis=0).max()/3)      # less on a small thing
    for turn in range(9):
        n=[len(p.m[k][0][0])//3 for k in ks]; T=np.concatenate([p.m[k][0][0] for k in ks]).reshape(-1,3,3); F,N,ar,pairs=fights(T); pairs={e:a for e,a in pairs.items() if a>.003}
        if was is None: was=(len(pairs),sum(pairs.values()))
        if not pairs: break
        size=np.bincount(F,ar,minlength=len(T)); up={}
        for a,b in sorted(pairs,key=lambda e:-max(size[e[0]],size[e[1]])): s,g=(a,b) if (size[a],a)<(size[b],b) else (b,a); up[s]=max(up.get(s,0),up.get(g,0)+1)
        i=0
        h=A([up.get(f,0) for f in F]).clip(0,4)*lift*(1+.37*turn); T=T+(N*h[:,None])[:,None]
        for k,c in zip(ks,n): p.m[k][0]=[T[i:i+c].reshape(-1,3)]; i+=c
    print(f'  {p.name}: {was[0]} pairs of faces in one plane ({was[1]:.1f} m2), {len(pairs)} left ({sum(pairs.values()):.2f} m2)')
# ---- shade and write -------------------------------------------------------------
def shade(parts,rays=40,reach=9.,groups=None,home=False):
    """soft shade: how much sky each corner sees, against its own part only (parts move)"""
    import bpy; from mathutils.bvhtree import BVHTree; from mathutils import Vector
    g=np.random.default_rng(3); d=g.normal(size=(rays,3)); d/=np.linalg.norm(d,axis=1,keepdims=True)
    for p in parts:
        if home: settle(p)
        T=[np.concatenate(p.m[k][0]) for k in p.m if p.m[k][0]]
        if not T: continue
        V=np.concatenate(T); bvh=BVHTree.FromPolygons([tuple(x) for x in V],[(i,i+1,i+2) for i in range(0,len(V),3)],all_triangles=True)
        for k in p.m:
            if k=='glow' or not p.m[k][0]: continue
            P=np.concatenate(p.m[k][0]);N=np.concatenate(p.m[k][1]);C=np.concatenate(p.m[k][2]);U=np.concatenate(p.m[k][3])
            key=np.round(np.concatenate([P,N],1),3); uq,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); ao=np.zeros(len(uq))
            for i,j in enumerate(ix):
                o=P[j]+N[j]*.06; h=0.;w=0.
                for q in d:
                    c=q@N[j]; q2=q if c>0 else -q; c=abs(c); w+=c
                    hit=bvh.ray_cast(Vector(o),Vector(q2),reach)
                    if hit[0] is not None: h+=c*(1-hit[3]/reach)**.6
                ao[i]=1-h/w
            C[:,0]=ao[inv.reshape(-1)]; p.m[k]=[[P],[N],[C],[U]]
def floors(p,far=.33,deep=1.6):
    """what looks like a floor is one: faces that look up, with the solid well under them and nothing over them, carry Burr too. Not over the roads, and not single bolts and trims"""
    from mathutils import Vector
    if not p.col or not p.m['hull'][0]: return
    T=np.concatenate(p.m['hull'][0]).reshape(-1,3,3); C=np.concatenate(p.col); t=tree(C); mag=tree(np.concatenate(p.magcol)) if p.magcol else None; N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); ar=np.linalg.norm(N,axis=1); soft=np.concatenate(p.m['hull'][2])[::3,1]==SOFT; up=np.where((ar>1e-4)&~soft&(N[:,1]>.6*np.maximum(ar,1e-9)))[0]; pick=[]
    for i in up:
        for w in ((1/3,1/3,1/3),(.7,.15,.15),(.15,.7,.15),(.15,.15,.7)):
            q=Vector(A(w)@T[i])
            if t.find_nearest(q,far-.03)[0] is not None: continue
            d=t.ray_cast(q,Vector((0,-1,0)),deep); m=mag.ray_cast(q,Vector((0,-1,0)),3.) if mag else (None,)
            if m[0] is None and mag: m=mag.find_nearest(q,.9)
            if d[0] is None or m[0] is not None or t.ray_cast(q,Vector((0,1,0)),.9)[0] is not None: continue
            pick.append(i); break
    if not pick: return
    pick=np.array(pick); c=T[pick].mean(1); a=ar[pick]/2; keep=[i for i,q,k in zip(pick,c,range(len(pick))) if a[np.linalg.norm(c-q,axis=1)<1.1].sum()>.5]
    if keep: p.solid(T[keep].reshape(-1,3)); print('   floors:',p.name,len(keep),'faces, %.0f m2'%(ar[keep].sum()/2))
LAMP=[(0,0)]+[(r*math.cos(a),r*math.sin(a)) for r in (.6,1.22) for a in np.arange(0,6.28,.39)]
def lamp_fits(t,mag,hips,c,u,f):
    """what is wrong with a lamp's round plate here, and how far under c the floor lies"""
    from mathutils import Vector
    r=f.cross(u); hs=np.array([9. if h[0] is None else h[3]-.6 for h in (t.ray_cast(c+r*x+f*y+u*.6,-u,2.0) for x,y in LAMP)]); m=float(np.median(hs)); why=[]
    if (np.abs(hs-m)>.07).mean()>.04: why.append('uneven %.2f..%.2f'%(hs.min(),hs.max()))
    b=c-u*m; hit=sum(t.ray_cast(b+u*q,r*math.cos(a)+f*math.sin(a),1.22)[0] is not None for q in (.25,.8,1.6,2.4) for a in np.arange(0,6.28,.52))
    if hit: why.append('%d things in the way'%hit)
    if mag and any(mag.find_nearest(b+r*x+f*y,.12)[0] is not None for x,y in LAMP): why.append('on a road')
    if any((Vector(h)-c).length<4.6 for h in hips): why.append('where a leg turns')
    return why,m
def lamps(p,far=4.):
    """every lamp stands flat and clear: if not where it was put, then on the nearest spot that is"""
    from mathutils import Vector
    ks=[k for k in p.marks if k.startswith('perch')]
    if not ks: return
    t=tree(np.concatenate([np.concatenate(p.m[k][0]) for k in ('hull','mag') if p.m[k][0]])); mag=tree(np.concatenate(p.magcol)) if p.magcol else None; hips=[A(m['p']) for k,m in p.marks.items() if k.startswith('hip')]
    for k in ks:
        q=p.marks[k]; c,u,f=[Vector(A(q[i])) for i in 'puf']; f=(f-u*f.dot(u)).normalized(); w,_=lamp_fits(t,mag,hips,c,u,f)
        if not w: continue
        r=f.cross(u); at=sorted(((x*x+y*y)**.5,x,y) for x in np.arange(-far,far+.1,.25) for y in np.arange(-far,far+.1,.25))
        for d,x,y in at:
            if d>far: print('   LAMP',p.name,k,[round(v,1) for v in c],', '.join(w),': no room near'); break
            e=c+r*x+f*y; w2,m2=lamp_fits(t,mag,hips,e,u,f)
            if not w2 and abs(m2)<.45: q['p']=[float(v) for v in e]; print('   lamp %s moved %.1f m to %s: %s'%(k,d,[round(v,1) for v in e],', '.join(w))); break
def write_glb(path,parts,extra=None):
    from mathutils import Vector
    for p in parts:
        if p.name in ('hull','thigh','shin','foot','coxa','crown','mill','house_a','house_b','house_c'): floors(p)
    for p in parts: lamps(p)
    for p in parts:      # the plate of a perch lies on the floor that is seen, wherever the mark is
        for n,m in p.marks.items():
            if not n.startswith('perch'): continue
            t=tree(np.concatenate([np.concatenate(p.m[k][0]) for k in ('hull','mag') if p.m[k][0]])); q,u,f=A(m['p']),A(m['u']),A(m['f']); r=np.cross(f,u); hs=[]
            for a,w in [(0,0)]+[(a,w) for w in (.6,1.2) for a in np.arange(0,6.2,.785)]:
                h=t.ray_cast(Vector(q+r*math.cos(a)*w+f*math.sin(a)*w+u*.5),Vector(-u),1.3)
                if h[0] is not None: hs.append(h[3]-.5)
            d=float(np.percentile(hs,20)); d=min(x for x in hs if x>d-.2)-.01      # over a kerb or a board that stands a little higher, not through it
            m['drop']=round(float(np.clip(d,-.12,.6)),3)
    buf=bytearray();views=[];acc=[];meshes=[];nodes=[]
    mats=[dict(name=n,pbrMetallicRoughness=dict(metallicFactor=0)) for n in ('hull','mag','glow')]
    def put(a,typ,comp,target=34962,norm=False):
        while len(buf)%4: buf.append(0)
        views.append(dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes,target=target)); buf.extend(a.tobytes())
        q=dict(bufferView=len(views)-1,componentType=comp,count=len(a),type=typ)
        if norm: q['normalized']=True
        if typ=='VEC3': q['min']=[float(x) for x in a.min(0)];q['max']=[float(x) for x in a.max(0)]
        acc.append(q); return len(acc)-1
    for p in parts: part_fights(p)
    tot=0
    for p in parts:
        pr=[]
        for mi,k in enumerate(('hull','mag','glow')):
            if not p.m[k][0]: continue
            P,N,C,U=[np.concatenate(p.m[k][i]) for i in range(4)]
            key=np.round(np.concatenate([P*500,N*100,C*255,U*200],1)).astype(np.int64); _,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1); tot+=len(inv)//3
            at=dict(POSITION=put(P[ix].astype('<f4'),'VEC3',5126),NORMAL=put(N[ix].astype('<f4'),'VEC3',5126),COLOR_0=put((np.clip(C[ix],0,1)*255).round().astype(np.uint8),'VEC4',5121,norm=True),TEXCOORD_0=put(U[ix].astype('<f4'),'VEC2',5126))
            pr.append(dict(attributes=at,indices=put(inv.astype('<u4'),'SCALAR',5125,34963),material=mi))
        if pr: meshes.append(dict(name=p.name,primitives=pr)); nodes.append(dict(name=p.name,mesh=len(meshes)-1,translation=[float(x) for x in p.at]))
    while len(buf)%4: buf.append(0)
    g=dict(asset=dict(version='2.0',generator='giantwake kit'),scene=0,scenes=[dict(nodes=list(range(len(nodes))))],nodes=nodes,meshes=meshes,materials=mats,buffers=[dict(byteLength=len(buf))],bufferViews=views,accessors=acc)
    j=json.dumps(g,separators=(',',':')).encode(); j+=b' '*(-len(j)%4)
    open(path,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(buf))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(buf),0x4E4942)+bytes(buf))
    # solids and marks go in a small file next to it: plain numbers, read straight into physics shapes
    out=dict(parts={},extra=extra or {}); blob=bytearray()
    for p in parts:
        e=dict(at=[float(x) for x in p.at],marks=p.marks)
        for nm,l in (('col',p.col),('mag',p.magcol),('rail',p.railcol)):
            if l: a=np.concatenate(l).astype('<f4'); e[nm]=[len(blob)//4,a.size]; blob.extend(a.tobytes())
        out['parts'][p.name]=e
    base=path.rsplit('.',1)[0]; json.dump(out,open(base+'.json','w'),separators=(',',':')); open(base+'.solid','wb').write(blob)
    print(path.split('/')[-1],tot,'triangles',round(len(buf)/1e6,1),'MB, solids',round(len(blob)/1e6,2),'MB')
