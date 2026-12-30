"""More for the kit: smooth roads through corners, bells, shingles, sweeps, arches, trusses, sun-discs, lamps.
Paint numbers 8-15 on plate (3), masonry (4) and copper (6) mean bright metal or stone in paint 0-7."""
from legs import *
ROADS={}
# coarser shade cells than the kit's own 2.6 m: these giants have many more pieces
_q=Part.quad
def _quad(s,*a,**k): k.setdefault('cell',5.2); return _q(s,*a,**k)
Part.quad=_quad; Part.box.__defaults__=tuple(5.2 if d==2.6 else d for d in Part.box.__defaults__)
FAST='--fast' in sys.argv
def lay(p,name,pts,n,width=4.4,thick=.3,kerb=True,legs=0.,every=3.4,layer=2,ang=6.5,flow=1):
    """a magnet road that is remembered by name, so a robot can drive it. legs: props this long below it"""
    pts=np.asarray(pts,float); n=np.asarray(n,float); n=np.repeat(n[None],len(pts),0) if n.ndim==1 else n
    t=np.gradient(pts,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True); n=n-t*(n*t).sum(1,keepdims=True); n=n/np.linalg.norm(n,axis=1,keepdims=True)
    q_,m_=thin(pts,n,ang); p.road(q_,m_,width,thick=thick,kerb=kerb,flow=flow); ROADS[name]=dict(on=p.name,p=q_.round(3).tolist(),n=m_.round(4).tolist())
    if legs:
        L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]
        for d in np.arange(every*.6,L[-1]-every*.3,every):
            i=int(np.searchsorted(L,d)); sd=np.cross(t[i],n[i]); R=np.stack([sd,n[i],-t[i]],1); R[:,2]=np.cross(R[:,0],R[:,1])
            p.box(pts[i]-n[i]*(thick+.16),(width+.5,.34,.42),R=R,layer=layer,solid=False,lite=True)
            for s in (-1,1): p.box(pts[i]+sd*s*(width*.36)-n[i]*(thick+legs/2),(.42,legs,.36),R=R,layer=layer,solid=False,lite=True)
    return pts,n
def bend(cor,rad,n0,step=6.5,seg=2.2):
    """a path through corners, every corner a true arc; the normal turns with it. rad: one number or one per inner corner"""
    C=[A(c,float) for c in cor]; rad=[rad]*(len(C)-2) if np.isscalar(rad) else rad; P=[C[0]];T=[unit(C[1]-C[0])]; at=C[0]
    def line(b):
        nonlocal at
        d=b-at; l=np.linalg.norm(d); 
        if l<1e-6: return
        k=max(1,int(math.ceil(l/seg)))
        for i in range(1,k+1): P.append(at+d*i/k); T.append(d/l)
        at=b
    for i,r in enumerate(rad):
        a,b,c=C[i],C[i+1],C[i+2]; u,v=unit(b-a),unit(c-b); th=math.acos(np.clip(u@v,-1,1))
        if th<1e-4: line(b); continue
        t=r*math.tan(th/2); s=b-u*t
        if (s-at)@u<-1e-3: raise ValueError(f'corner {i+1}: no room for radius {r} (short by {-(s-at)@u:.2f})')
        line(s); w=unit(v-u*(u@v)); o=s+w*r; k=max(2,int(math.ceil(math.degrees(th)/step)))
        for j in range(1,k+1): q=th*j/k; P.append(o-w*r*math.cos(q)+u*r*math.sin(q)); T.append(u*math.cos(q)+w*math.sin(q))
        at=P[-1]
    line(C[-1]); n=unit(A(n0,float)); N=[]; t0=T[0]; n=unit(n-t0*(n@t0))
    for t in T:
        ax=np.cross(t0,t); l=np.linalg.norm(ax)
        if l>1e-9: n=rot(ax,math.degrees(math.atan2(l,t0@t)))@n
        N.append(n); t0=t
    return A(P),A(N)
def even(P,step=.8):
    P=np.asarray(P,float); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; k=max(3,int(L[-1]/step)+1); s=np.linspace(0,L[-1],k); return np.stack([np.interp(s,L,P[:,i]) for i in range(P.shape[1])],1)
def join(*q):
    """glue (points, normals) pieces that touch"""
    P,N=[q[0][0]],[q[0][1]]
    for p,n in q[1:]:
        k=1 if np.linalg.norm(p[0]-P[-1][-1])<.05 else 0; P.append(p[k:]);N.append(n[k:])
    return np.concatenate(P),np.concatenate(N)
# ---- shapes ------------------------------------------------------------------------
def turn(p,o,axis,prof,seg=24,layer=0,tint=0,solid=False,mat='hull',wear=0.,sharp=38,wave=None):
    """like lathe, but rounded: normals run smoothly over the profile, except at corners sharper than `sharp` degrees"""
    if seg>=8 and wave is None: seg=max(seg,int(min(44,24*max(x[0] for x in prof)**.5)))      # as many sides as its size asks for
    o=A(o,float); R=look(axis); th=np.radians(np.linspace(0,360,seg+1)); q=A(prof,float); d=np.diff(q,axis=0); l=np.hypot(*d.T); ok=l>1e-6; f=np.stack([d[:,1],-d[:,0]],1)/np.maximum(l,1e-6)[:,None]
    na,nb=f.copy(),f.copy()
    for i in range(len(f)-1):
        if f[i]@f[i+1]>math.cos(math.radians(sharp)): m=f[i]+f[i+1]; m/=np.hypot(*m); nb[i]=m; na[i+1]=m
    cs=np.stack([np.cos(th),np.sin(th)],1); T=[];N=[]
    def at(i,r,z): k=1. if wave is None else wave(th[i%seg],z); return o+R@A([cs[i,0]*r*k,cs[i,1]*r*k,z])
    for i in range(len(f)):
        if not ok[i]: continue
        (r0,z0),(r1,z1)=q[i],q[i+1]
        for j in range(seg):
            P=[at(j,r0,z0),at(j+1,r0,z0),at(j+1,r1,z1),at(j,r1,z1)]; n=[R@A([cs[a,0]*m[0],cs[a,1]*m[0],m[1]]) for a,m in ((j,na[i]),(j+1,na[i]),(j+1,nb[i]),(j,nb[i]))]
            for k in ((0,1,2) if r1<1e-6 else ((0,2,3) if r0<1e-6 else (0,1,2,0,2,3))): T.append(P[k]);N.append(n[k])
    p.tris(T,N,layer=layer,tint=tint,mat=mat,wear=wear)
    if solid: p.lathe(o,axis,prof,seg=min(seg,18),solid=False) if False else _solid_lathe(p,o,R,q,min(seg,18))
def _solid_lathe(p,o,R,q,sg):
    th=np.radians(np.linspace(0,360,sg+1)); T=[]
    for (r0,z0),(r1,z1) in zip(q[:-1],q[1:]):
        for i in range(sg):
            c=[o+R@A([math.cos(th[a])*r,math.sin(th[a])*r,z]) for a,r,z in ((i,r0,z0),(i+1,r0,z0),(i+1,r1,z1),(i,r1,z1))]; T+=[c[j] for j in (0,1,2,0,2,3)]
    p.solid(T)
def bell(p,top,R,H,layer=6,tint=8,seg=28,solid=False,bands=True,clapper=True,axis=(0,-1,0),lip=6,liptint=None):
    """a bell hanging with its crown at `top`"""
    if R<1.35 and not solid: return tinkler(p,top,R,H,layer,tint,axis)
    top=A(top,float); ax=unit(axis); k=R; pr=[(0,0),(.30*k,.0),(.42*k,.02*H),(.50*k,.07*H),(.545*k,.15*H),(.57*k,.28*H),(.60*k,.42*H),(.65*k,.56*H),(.73*k,.70*H),(.84*k,.83*H),(.96*k,.94*H),(1.0*k,.985*H),(.985*k,H),(.92*k,H),(.80*k,.88*H),(.66*k,.70*H),(.56*k,.45*H),(.48*k,.18*H),(0,.10*H)]
    turn(p,top,ax,pr,seg=seg,layer=layer,tint=tint)
    if solid: _solid_lathe(p,top,look(ax),A(pr[:13]+[(.5*k,.55*H),(0,.5*H)]),min(seg,20))
    if bands:
        lt=tint if liptint is None else liptint
        for h,r in ((.16,.552),(.62,.685),(.90,.915)): band(p,top+ax*H*h,ax,r*k,.05*H+.04,.04*k+.02,seg=seg,layer=lip,tint=lt)
    if clapper: 
        p.cyl(top+ax*H*.12,top+ax*H*.86,.05*k,seg=6,layer=2,solid=False,bevel=.01); turn(p,top+ax*H*.80,ax,[(0,0),(.12*k,.02*H),(.17*k,.08*H),(.14*k,.15*H),(.06*k,.19*H),(.05*k,.24*H),(0,.25*H)],seg=max(8,seg//2),layer=2)
def tinkler(p,top,R,H,layer=6,tint=8,axis=(0,-1,0)):
    """a small bell for the hundred places where only its shape counts"""
    k=R; pr=[(0,0),(.46*k,.05*H),(.62*k,.45*H),(1.0*k,H),(0,.62*H)] if R<.8 else [(0,0),(.40*k,.02*H),(.56*k,.14*H),(.64*k,.50*H),(.80*k,.80*H),(1.0*k,H),(.62*k,.72*H),(0,.55*H)]
    turn(p,top,axis,pr,seg=8 if R<.5 else (10 if R<.8 else 14),layer=layer,tint=tint); turn(p,A(top)+unit(axis)*H*.84,axis,[(0,0),(.2*k,.1*H),(0,.22*H)],seg=4,layer=2)
def ram(p,a,b,r):
    """a cheap piston"""
    a=A(a,float);b=A(b,float);L=np.linalg.norm(b-a); turn(p,a,b-a,[(0,0),(r,.02*L),(r,.52*L),(r*1.25,.53*L),(r*1.25,.57*L),(r*.55,.58*L),(r*.55,L)],seg=9,layer=2)
def links(p,a,b,link=.6,layer=2,sag=0.,thick=.14,step=1.):
    """a cheap chain: open six-sided links, one turned to the next"""
    a=A(a,float);b=A(b,float); n=max(2,int(round(np.linalg.norm(b-a)/link/step/1.2))); t=np.linspace(0,1,n+1)[:,None]; q=a*(1-t)+b*t; q[:,1]-=sag*4*(t*(1-t))[:,0]; an=np.linspace(0,2*np.pi,6)[:,None]
    for i in range(n):
        d=q[i+1]-q[i]; l=np.linalg.norm(d); R=look(d); w=R[:,i%2]; p.tube((q[i]+q[i+1])/2+np.cos(an)*d*.60+np.sin(an)*w*l*.34,l*thick,seg=3,layer=layer)
def thin(P,N,ang=6.5,far=2.4):
    """fewer points: only where the way bends or has gone on for long"""
    keep=[0]; t=np.gradient(P,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True); c=math.cos(math.radians(ang))
    for i in range(1,len(P)-1):
        j=keep[-1]
        if t[i+1]@t[j]<c or N[i+1]@N[j]<c or np.linalg.norm(P[i+1]-P[j])>far: keep.append(i)
    return P[keep+[len(P)-1]],N[keep+[len(P)-1]]
def band(p,c,axis,R,w,out=.12,seg=20,layer=6,tint=8):
    """a hoop round something: three faces, no hidden ones"""
    turn(p,c,axis,[(R-out*.3,-w/2),(R+out,-w*.32),(R+out,w*.32),(R-out*.3,w/2)],seg=seg,layer=layer,tint=tint)
def crown_loops(p,top,R,layer=2):
    """the loops a big bell hangs from"""
    top=A(top,float)
    for a in range(0,180,60): q=math.radians(a); d=A([math.cos(q),0,math.sin(q)]); p.tube([top+d*R*.34*math.cos(b)+A([0,R*.30*math.sin(b),0]) for b in np.linspace(0,np.pi,9)],R*.07,seg=6,layer=layer)
def bar(p,a,b,t=.3,t2=None,layer=2,tint=0,up=(0,1,0),solid=False,bevel=.05):
    a=A(a,float);b=A(b,float); p.box((a+b)/2,(t,t2 or t,np.linalg.norm(b-a)),R=look(b-a,up),layer=layer,tint=tint,bevel=bevel,solid=solid,cell=9,lite=t<.36)
def rod(p,a,b,r=.1,seg=5,layer=2,tint=0): p.tube([A(a,float),A(b,float)],r,seg=seg,layer=layer,tint=tint)
def truss(p,a,b,w,h,t=.28,n=None,up=(0,1,0),layer=2,tint=0,taper=1.,solid=False,web=3):
    """a lattice beam: four chords and their diagonals"""
    a=A(a,float);b=A(b,float); R=look(b-a,up); L=np.linalg.norm(b-a); n=n or max(2,int(L/max(w,h)/1.05)); c=lambda i,sx,sy: a+(b-a)*(i/n)+R@A([sx*w/2,sy*h/2,0])*(1+(taper-1)*i/n)
    for sx in (-1,1):
        for sy in (-1,1): bar(p,c(0,sx,sy),c(n,sx,sy),t,layer=layer,tint=tint,up=R[:,1],solid=False)
    for i in range(n):
        for k,(s0,s1) in enumerate((((-1,-1),(-1,1)),((1,-1),(1,1)),((-1,1),(1,1)),((-1,-1),(1,-1)))): 
            q=(s0,s1) if i%2 else (s1,s0); rod(p,c(i,*q[0]),c(i+1,*q[1]),t*.34,seg=5,layer=web,tint=tint)
    if solid: bx=[a+R@A([sx*w/2,sy*h/2,0]) for sx in (-1,1) for sy in (-1,1)]+[b+R@A([sx*w/2*taper,sy*h/2*taper,0]) for sx in (-1,1) for sy in (-1,1)]; _hull_box(p,bx)
def _hull_box(p,q): p.solid([q[i] for f in ((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)) for i in (f[0],f[1],f[2],f[0],f[2],f[3])])
def prism(p,pts,n,th,layer=0,tint=0,solid=False,wear=1.,back=True,hide=()):
    """a flat plate with any outline (counter-clockwise seen against n), `th` thick below its face"""
    P=[A(x,float) for x in pts]; n=unit(n); c=sum(P)/len(P); k=len(P); T=[];
    for i in range(k): T+=[c,P[i],P[(i+1)%k]]
    if np.cross(T[1]-T[0],T[2]-T[0])@n<0: P=P[::-1]; hide=[(k-2-h)%k for h in hide]; T=[y for i in range(k) for y in (c,P[i],P[(i+1)%k])]
    p.tris(T,[n]*len(T),layer=layer,tint=tint); B=[(c-n*th,P[(i+1)%k]-n*th,P[i]-n*th) for i in range(k)]; back and p.tris([y for t in B for y in t],[-n]*3*k,layer=layer,tint=tint)
    for i in range(k):
        if i in hide: continue
        a,b=P[i],P[(i+1)%k]; m=unit(np.cross(b-a,n)); p.tris([a,a-n*th,b-n*th,a,b-n*th,b],[m]*6,layer=layer,tint=tint,wear=wear*.7)
    if solid: p.solid(T); p.solid([y for t in B for y in t]); p.solid([y for i in range(k) for y in (P[i],P[i]-n*th,P[(i+1)%k]-n*th,P[i],P[(i+1)%k]-n*th,P[(i+1)%k])])
def sun(p,c,axis,R,rays=16,layer=6,tint=8,raylayer=6,raytint=8,ring=True,th=.35,face=True,spoke=0):
    """a sun-disc: hub, rim and pointed rays"""
    c=A(c,float); M=look(axis); z=M[:,2]; at=lambda r,a,h=0.: c+M@A([math.cos(a)*r,math.sin(a)*r,h])
    if face: turn(p,c-z*th*.7,z,[(0,0),(R*.52,0),(R*.55,th*.4),(R*.52,th*1.3),(R*.40,th*1.5),(R*.36,th*1.25),(R*.16,th*1.5),(R*.10,th*2.2),(0,th*2.4)],seg=32,layer=layer,tint=tint)
    if ring: p.ring(c,z,R*.80,R*.07,th*1.6,seg=40,layer=layer,tint=tint,solid=False,bevel=.05)
    for i in range(rays):
        a=2*np.pi*i/rays; w=np.pi/rays*.62; long=i%2==0; r0,r1=R*.55,R*(1.22 if long else 1.02); m=R*.86
        for s in (1,-1): prism(p,[at(r0,a-w*.55,s*th*.25),at(m,a-w*.62,s*th*.2),at(r1,a,0),at(m,a+w*.62,s*th*.2),at(r0,a+w*.55,s*th*.25)],z*s,th*.2,layer=raylayer,tint=raytint if long else tint)
def sweep(p,P,N,rad,sec=None,seg=16,layer=0,tint=0,solid=False,rings=None,caps=True):
    """a tube of changing size along a path; rad: (across, along the normal) for each point"""
    P=np.asarray(P,float); N=np.asarray(N,float); t=np.gradient(P,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True); N=N-t*(N*t).sum(1,keepdims=True); N/=np.linalg.norm(N,axis=1,keepdims=True); S=np.cross(t,N); a=np.linspace(0,2*np.pi,seg+1); rad=np.asarray(rad,float); rad=np.stack([rad,rad],1) if rad.ndim==1 else rad
    V=P[:,None]+S[:,None]*(np.cos(a)[None,:,None]*rad[:,None,None,0])+N[:,None]*(np.sin(a)[None,:,None]*rad[:,None,None,1]); D=S[:,None]*np.cos(a)[None,:,None]/rad[:,None,None,0]+N[:,None]*np.sin(a)[None,:,None]/rad[:,None,None,1]; D/=np.linalg.norm(D,axis=2,keepdims=True)
    # lean of the surface along the path
    g=np.gradient(rad.mean(1))/np.maximum(np.linalg.norm(np.gradient(P,axis=0),axis=1),1e-6); D=D-t[:,None]*g[:,None,None]; D/=np.linalg.norm(D,axis=2,keepdims=True)
    T=[];M=[]
    i0,i1=np.arange(len(P)-1)[:,None],np.arange(seg)[None]
    q=[(i0,i1),(i0+1,i1+1),(i0,i1+1),(i0,i1),(i0+1,i1),(i0+1,i1+1)]; V6=np.stack([V[a_+0*i1,b_+0*i0] for a_,b_ in q],2).reshape(-1,3); N6=np.stack([D[a_+0*i1,b_+0*i0] for a_,b_ in q],2).reshape(-1,3)
    if np.cross(V6[1]-V6[0],V6[2]-V6[0])@N6[0]<0: ix=np.arange(len(V6)).reshape(-1,3)[:,[0,2,1]].reshape(-1); V6,N6=V6[ix],N6[ix]
    p.tris(V6,N6,layer=layer,tint=tint)
    if solid: p.solid(V6)
def arch(p,c,R,wide,deep,axis=(0,0,1),n=11,a0=0,a1=180,layer=4,tint=0,solid=False,key=True,gap=.06):
    """stones round an opening. wide: ring thickness, deep: along the axis"""
    c=A(c,float); z=unit(axis); u=unit(np.cross((0,1,0),z)); v=A([0,1.,0])
    for i in range(n):
        a=math.radians(a0+(a1-a0)*(i+.5)/n); d=u*math.cos(a)+v*math.sin(a); l=math.radians(abs(a1-a0)/n)*(R+wide/2)-gap; big=key and i==n//2
        p.box(c+d*(R+wide/2),(l*(1.1 if big else 1),wide*(1.4 if big else 1),deep*(1.25 if big else 1)),R=np.stack([np.cross(d,z),d,z],1),layer=layer,tint=tint,bevel=.09,solid=solid,lite=wide<.5,cell=9)
def pinnacle(p,b,r,h,layer=0,tint=0,seg=4,ball=True,balltint=8,solid=False,band=True):
    b=A(b,float); s2=1/math.cos(math.pi/seg)
    p.lathe(b,(0,1,0),[(0,0),(r*s2,0),(r*s2,h*.10),(r*.72*s2,h*.14),(r*.72*s2,h*.20),(r*.86*s2,h*.23),(r*.80*s2,h*.27),(r*.42*s2,h*.58),(r*.10,h*.93),(0,h*.94)],seg=seg,layer=layer,tint=tint,smooth=seg>8,solid=solid,wear_steps=True)
    if ball: turn(p,b+A([0,h*.90,0]),(0,1,0),[(0,0),(r*.16,.02*h),(r*.24,.05*h),(r*.16,.08*h),(r*.05,.10*h),(0,.2*h)],seg=10,layer=6,tint=balltint)
def lamp(p,c,r,h,hang=0.,tint=8,layer=6,glow=0,seg=10,cage=True):
    """a hanging lamp of ice or glass; c is the middle of the glass"""
    c=A(c,float)
    if hang: links(p,c+A([0,h*.75+hang,0]),c+A([0,h*.75,0]),max(.4,r*.7))
    turn(p,c-A([0,h/2,0]),(0,1,0),[(0,-h*.28),(r*.35,-h*.02),(r*.92,h*.26),(r,h*.5),(r*.82,h*.8),(r*.45,h),(0,h)],seg=seg,mat='glow',tint=glow,sharp=60)
    turn(p,c+A([0,h*.40,0]),(0,1,0),[(0,0),(r*1.18,-.0),(r*1.22,h*.05),(r*.7,h*.17),(r*.28,h*.30),(r*.16,h*.38),(0,h*.38)],seg=seg,layer=layer,tint=tint)
    if cage:
        for a in range(4): q=math.radians(a*90+45); d=A([math.cos(q),0,math.sin(q)]); p.tube([c+d*r*1.12+A([0,h*.42,0]),c+d*r*1.16,c+d*r*.62+A([0,-h*.42,0]),c+A([0,-h*.80,0])],r*.055,seg=4,layer=2)
def rail(p,pts,h=1.1,every=2.2,layer=6,tint=0,r=.07,**k): p.railing(pts,h,every,r,layer,tint,knobtint=tint,**k)
def planks(p,a,b,w,th=.22,board=1.1,gap=.09,layer=5,tint=0,up=(0,1,0),beams=True,solid=True,jitter=.0,skip=()):
    """a boardwalk from a to b, boards across; its top is on the line a-b"""
    a=A(a,float);b=A(b,float); R=look(b-a,up); L=np.linalg.norm(b-a); n=max(1,int(round(L/board))); l=L/n
    for i in range(n):
        if i in skip: continue
        j=p.rng.uniform(-jitter,jitter) if jitter else 0; p.box(a+(b-a)*(i+.5)/n+R@A([j,-th/2,0]),(w,th,l-gap),R=R,layer=layer,tint=tint,bevel=.05,solid=False,cell=9)
    if beams:
        for s in (-1,1): bar(p,a+R@A([s*w*.36,-th-.18,.05]),b+R@A([s*w*.36,-th-.18,-.05]),.3,.36,layer=2,up=up)
    if solid: _hull_box(p,[x+R@A([sx*w/2,y,0]) for x in (a,b) for sx in (-1,1) for y in (-th,0)])
def wedge(p,a,b,out,drop,layer=5,tint=0):
    """a small ramp along the line a-b (its upper edge), sloping down over `out`"""
    a,b,out=A(a,float),A(b,float),A(out,float); c,d=a+out-A([0,drop,0]),b+out-A([0,drop,0]); n=np.cross(b-a,out-A([0,drop,0])); n=unit(n if n[1]>0 else -n); q=[a,b,d,c]
    if np.cross(q[1]-q[0],q[2]-q[0])@n<0: q=q[::-1]
    p.quad(*q,n=n,layer=layer,tint=tint); p.solid([q[i] for i in (0,1,2,0,2,3)])
    for u,v in ((a,c),(b,d)): m=unit(np.cross(v-u,(0,1,0))); m=m if m@(u-(a+b)/2)>0 else -m; w=A([u[0],v[1],u[2]]); t=[u,v,w]; t=t if np.cross(t[1]-t[0],t[2]-t[0])@m>0 else t[::-1]; p.tris(t,[m]*3,layer=2)
def ways(routes,marks,step=2.4):
    """the routes to the clamps as points for tests/ways.gd: [x,y,z,mode,near?,part?,waiting place?]"""
    f=lambda q:[round(float(v),3) for v in q]; out={}
    for k,rt in routes.items():
        w=[f(rt[0])]
        for s in rt[1:]:
            m=s[0]
            if m in ('road','back','part'):
                if w[-1][3:4]==['w']: w[-1][4]=.35      # stand well before setting off
                r=ROADS[s[1]]; P,N=A(r['p'],float),A(r['n'],float)
                if m=='back': P,N=P[::-1],N[::-1]
                if m=='part': j=int(len(P)*s[2]); P,N=P[:j],N[:j]
                Q=P+N*.56; i=next((i for i in range(len(P)) if np.linalg.norm(Q[i]-Q[0])>1.2),len(P)-1); at,n0,ls=None,N[i],0.
                while i<len(P):
                    if at is not None: ls+=np.linalg.norm(Q[i]-Q[i-1])
                    if at is None or ls>=step or N[i]@n0<.90 or i==len(P)-1: w.append(f(Q[i])+['r',1.0 if N[i]@n0<.93 else 1.6,r['on']]); at,n0,ls=i,N[i],0.
                    i+=1
            elif m=='until': w.append(f(s[2])+['u',s[4],s[1],f(s[3])])
            elif m=='line': w[-1][4]=.4; w.append(f(marks[s[1]]['p'])+['t',2.2])
            elif m in ('walk','hop','roll'): w.append(f(s[1])+[dict(walk='w',hop='s',roll='r')[m],1.6 if m=='roll' else .7]+([s[2]] if len(s)>2 else []))
            else: raise ValueError(m)
        out[k]=w
    return out
def finish(out,parts,extra):
    extra['roads']=ROADS; extra['ways']=ways(extra['routes'],parts[0].marks); verify(parts,extra); shade(parts,rays=8 if FAST else 40,home=True); write_glb(out,parts,extra)
    for p in parts: print('  ',p.name,sum(len(x) for k in p.m for x in p.m[k][0])//3,end='')
    print()
def merge(to,frm,off):
    """put everything made in one part into another, moved by off"""
    off=A(off,float)
    for k in frm.m: to.m[k][0]+=[P+off for P in frm.m[k][0]]; [to.m[k][i].extend(frm.m[k][i]) for i in (1,2,3)]
    to.col+=[P+off for P in frm.col]; to.magcol+=[P+off for P in frm.magcol]; to.railcol+=[P+off for P in frm.railcol]
    for k,m in frm.marks.items(): to.marks[k]=dict(m,p=(A(m['p'])+off).tolist())
    for r in ROADS.values():
        if r['on']==frm.name: r['p']=(A(r['p'])+off).round(3).tolist(); r['on']=to.name
def parapet(p,c,R,a0,a1,h=1.15,layer=6,tint=8,n=None,cap=9):
    """a low solid wall round part of a round floor, so speed ends there"""
    c=A(c,float); n=n or max(3,int(abs(a1-a0)/18)); a=np.radians(np.linspace(a0,a1,n+1)); q=[c+A([math.cos(x),0,math.sin(x)])*R for x in a]
    for i in range(n):
        d=q[i+1]-q[i]; p.box((q[i]+q[i+1])/2+A([0,h/2,0]),(.28,h,np.linalg.norm(d)+.05),R=look(d),layer=layer,tint=tint,bevel=.07); p.box((q[i]+q[i+1])/2+A([0,h+.05,0]),(.46,.14,np.linalg.norm(d)+.1),R=look(d),layer=6,tint=cap,lite=True,solid=False)
    for x in q: turn(p,x+A([0,h,0]),(0,1,0),[(0,0),(.26,.02),(.30,.2),(.18,.42),(0,.5)],seg=8,layer=6,tint=cap)
# ---- limbs with the proven road, drum and rams, but no body yet ----------------------
def limb_core(name,L,r=2.4,w=4.4,seed=1,tint=0,drum=True,tongue=False,cap=1,captint=0,axle=6,axletint=8,rams=True):
    p=Part(name,seed=seed); end=-L if not tongue else -(L-1.4)
    zs=np.linspace(0,end,max(3,int(abs(end)/2.5))); p.road([(0,r,z) for z in zs],A([0,1.,0]),w,flow=-1)
    for z in np.arange(-4.4,end+3.4,-4.2): p.box((0,r-.48,z),(w-.3,.46,.42),layer=2,solid=False,lite=True)      # sleepers between the bone and its road
    if drum:
        q,d=arc((0,0,-L),r,90,-125,(0,0,-1),(0,1,0),8); p.road(q,d,w,thick=.3,flow=-1); p.cyl((-w/2-.9,0,-L),(w/2+.9,0,-L),r-.35,layer=2,bevel=.2,seg=28)
        for sx in (-1,1):
            p.cyl((sx*(w/2+.3),0,-L),(sx*(w/2+1.25),0,-L),r+.55,layer=cap,tint=captint,bevel=.32,seg=26); turn(p,(sx*(w/2+1.2),0,-L),(sx,0,0),[(0,0),(1.7,0),(1.72,.12),(1.45,.3),(1.2,.32),(1.0,.55),(.5,.72),(0,.76)],seg=20,layer=axle,tint=axletint)
            p.box((sx*(w/2+.72),0,-L+3.0),(.8,2.6,4.6),layer=cap,tint=captint,bevel=.16)
            for a in range(10): v=math.radians(a*36); p.lathe((sx*(w/2+1.2),math.cos(v)*2.25,-L+math.sin(v)*2.25),(sx,0,0),[(.2,0),(.17,.17),(0,.17)],seg=6,layer=2,solid=False,smooth=False)
    if rams:
        for sx in (-1,1): ram(p,(sx*1.0,-r*.9,-3.4),(sx*1.0,-r*1.18,-L*.62),.34)
    return p
def scale(p,at,n,down,w,l,th=.16,lift=.3,layer=0,tint=0,point=.35,back=False):
    """one shingle: `at` is the middle of its upper edge, `down` the way it hangs; its lower edge stands off the surface"""
    n=unit(n); d=unit(A(down,float)-n*(A(down,float)@n)); s=np.cross(n,d); f=lambda x,y: A(at,float)+s*x*w+d*y*l+n*(.05+lift*y)
    prism(p,[f(-.5,0),f(.5,0),f(.5,1-point),f(.30,1-point*.32),f(0,1),f(-.30,1-point*.32),f(-.5,1-point)],unit(n-d*lift/l),th,layer=layer,tint=tint,back=back,hide=(0,))
# ---- does it hold together? -------------------------------------------------------------
def verify(parts,extra,room=1.6):
    """roads: bends, twists, headroom. marks: do they stand on something? prints what is wrong"""
    import bpy; from mathutils.bvhtree import BVHTree; from mathutils import Vector
    at={k:A(v['p'],float) for k,v in extra.get('spin',{}).items()}; legs=('coxa','thigh','shin','foot','tongue'); bad=0
    def tree(ps,key='col'): 
        T=[np.concatenate(l)+at.get(p.name,0) for p in ps for l in (getattr(p,key),) if l]
        if not T: return None
        V=np.concatenate(T); return BVHTree.FromPolygons([tuple(x) for x in V],[(i,i+1,i+2) for i in range(0,len(V),3)],all_triangles=True)
    body=[p for p in parts if p.name not in legs]; still=tree([p for p in body if p.name not in at]); own={p.name:tree([p]) for p in body}; mag=tree(body,'magcol')
    def say(*a): nonlocal bad; bad+=1; print('  !!',*a)
    for nm,r in ROADS.items():
        o=at.get(r['on'],0); P=A(r['p'])+o; N=A(r['n']); d=np.diff(P,axis=0); l=np.linalg.norm(d,axis=1); t=d/l[:,None]
        for i in range(len(t)-1):
            a=math.degrees(math.acos(np.clip(t[i]@t[i+1],-1,1))); s=(l[i]+l[i+1])/2; b=t[i+1]-t[i]; side=np.cross(t[i],N[i]); k=b/s; kn=k@N[i+1]; ks=k@side
            if a>9.5: say(nm,'sharp step',round(a,1),'deg at',P[i+1].round(1))
            if kn<-1/1.85: say(nm,'convex radius',round(-1/kn,2),'at',P[i+1].round(1))
            if kn>1/2.45: say(nm,'concave radius',round(1/kn,2),'at',P[i+1].round(1))
            if abs(ks)>1/3.8: say(nm,'side turn radius',round(abs(1/ks),2),'at',P[i+1].round(1))
            m=t[i+1]; n0=unit(N[i]-m*(N[i]@m)); n1=unit(N[i+1]-m*(N[i+1]@m)); tw=math.degrees(math.acos(np.clip(n0@n1,-1,1)))/l[i]
            if tw>12.5: say(nm,'twist',round(tw,1),'deg/m at',P[i+1].round(1))
        hit=[]
        for i in range(1,len(P)-1):
            sd=np.cross(t[min(i,len(t)-1)],N[i])
            for u in (-1.7,-.8,0,.8,1.7):
                q=P[i]+sd*u+N[i]*.12
                for key,tr in (('still',still),('own',own[r['on']])):
                    h=tr.ray_cast(Vector(q),Vector(N[i]),room) if tr else (None,)*4
                    if h[0] is not None: hit.append((round(h[3]+.12,2),P[i].round(1).tolist())); break
        if hit: say(nm,'headroom',len(hit),'rays; worst',min(hit),'from',hit[0][1],'to',hit[-1][1])
        print('   road',nm,'%.0f m'%l.sum())
    for p in body:
        for k,m in p.marks.items():
            if k.split('_')[0] in ('perch','clamp','spark','mite','gate','jet'):
                q=A(m['p'])+at.get(p.name,0); u=A(m['u']); h=[tr.ray_cast(Vector(q+u*.4),Vector(-u),3) for tr in (still,own[p.name],mag) if tr]; h=[x[3]-.4 for x in h if x[0] is not None]
                if not h: say('mark',k,'stands on nothing',q.round(1))
                elif not {'spark':(.35,.9),'mite':(-.1,.3),'clamp':(-.35,.45),'perch':(-.1,.35),'gate':(-.3,.3),'jet':(-.6,1.)}[k.split('_')[0]][0]<=min(h)<=dict(spark=.9,mite=.3,clamp=.45,perch=.35,gate=.3,jet=1.)[k.split('_')[0]]: say('mark',k,'is',round(min(h),2),'m above its floor')
    n=sum(k.startswith('spark') for p in body for k in p.marks); say(n,'sparks') if n!=8 else None
    print('  verify:',bad or 'no','complaints')
