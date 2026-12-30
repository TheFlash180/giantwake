"""Wether: the bell-wether of the moor. Four bell-footed legs, a round back of shingles, a belfry on it,
great curled horns to ride, bells of all sizes, and the sun. Paints: 0 cream 1 burnt orange 2 heather 3 brass 4 umber 5 stone 6 slate 7 ivory"""
from ornaments import *
OUT=__file__.rsplit('/',1)[0]+'/../game/assets/models/wether.glb'
W=4.4; BR=11; ST=13; IV=15
hull=Part('hull',seed=21); g=hull.rng
HIPS=[(sx*21.,0,z) for z in (-16,24) for sx in (-1,1)]
# --- the body: a superquadric barrel, round on top, flatter below
PW=2.4; CY,CZ=3.0,4.0; HX,HU,HD,HZ=15.5,15.5,9.0,31.0
sp=lambda v:np.sign(v)*np.abs(v)**(2/PW)
def body(e,f):          # e: up from the waist, f: round from +x towards +z (degrees)
    e,f=math.radians(e),math.radians(f); c=sp(math.cos(e)); return A([HX*c*sp(math.cos(f)),CY+(HU if e>0 else HD)*sp(math.sin(e)),CZ+HZ*c*sp(math.sin(f))])
def norm(q):
    x,y,z=q[0]/HX,(q[1]-CY)/(HU if q[1]>CY else HD),(q[2]-CZ)/HZ; k=PW-1
    return unit([np.sign(x)*abs(x)**k/HX,np.sign(y)*abs(y)**k/(HU if q[1]>CY else HD),np.sign(z)*abs(z)**k/HZ])
def top(x,z): return CY+HU*max(0.,1-abs(x/HX)**PW-abs((z-CZ)/HZ)**PW)**(1/PW)
def fz(z): return max(0.,1-abs((z-CZ)/HZ)**PW)**(1/PW)
def section(z,a): f=fz(z); a=math.radians(a); s=math.sin(a); return A([HX*f*sp(math.cos(a)),CY+(HU if s>0 else HD)*f*sp(s),z])
ZS=[-26.6,-25,-22,-18,-13,-8,-3,2,6,11,16,21,26,30,33,34.6]; AN=list(range(0,360,18))
core=A([[section(z,a) for a in list(range(0,361,20))] for z in ZS[::2]+ZS[-1:]])
for i in range(len(core)-1):
    for j in range(18): q=[core[i,j],core[i,j+1],core[i+1,j+1],core[i+1,j]]; hull.quad(*q,n=norm(sum(q)/4)*1.,layer=2,cell=9); hull.solid([q[k] for k in (0,1,2,0,2,3)])
for c_,z_ in ((core[0],-1.),(core[-1],1.)): hull.tris([y for j in range(18) for y in (c_.mean(0),c_[j],c_[j+1])],[(0,0,z_)]*54,layer=2)
# belly: plates between brass ribs
lo=[-8,-30,-50,-68,-84]; lo=lo+[-180-a for a in lo[::-1]]
for i in range(1,len(ZS)-2):
    for j in range(len(lo)-1):
        q=[section(ZS[i],lo[j]),section(ZS[i],lo[j+1]),section(ZS[i+1],lo[j+1]),section(ZS[i+1],lo[j])]; c=sum(q)/4
        if g.random()<.04: continue
        if np.cross(q[2]-q[0],q[3]-q[1])@norm(c)<0: q=[q[1],q[0],q[3],q[2]]
        hull.plate(q,norm(c),.34,.16,layer=int(g.choice((0,0,0,1,3))),tint=int((0,1,1,2,1,2,1,1,0)[j] if i%3 else 0))
for z in (-18,-8,2,11,21): 
    P=[section(z,a)+norm(section(z,a))*.42 for a in np.linspace(2,-182,22)]; sweep(hull,P,[norm(q) for q in P],[(.42,.30)]*len(P),seg=8,layer=6,tint=BR)
# waist belt with studs
B=even([body(-1,f)+norm(body(-1,f))*.55 for f in np.linspace(0,360,140)],2.0); sweep(hull,B,[norm(b*A([1,0,1])+A([0,CY,0])) for b in B],[(.95,.36)]*len(B),seg=8,layer=6,tint=BR)
# --- the fleece: rows of overlapping shingles
e=6.; row=0; FLEECE=[]
el=np.linspace(0,89,300); Lm=np.r_[0,np.cumsum(np.linalg.norm(np.diff(A([body(a,0) for a in el]),axis=0),axis=1))]
for row,l in enumerate(np.arange(2.0,Lm[-1]-1.5,1.95)):
    e=np.interp(l,Lm,el); ring_=A([body(e,f) for f in np.linspace(0,360,500)]); pl=np.r_[0,np.cumsum(np.linalg.norm(np.diff(ring_,axis=0),axis=1))]; n=max(8,int(round(pl[-1]/2.75)))
    for k in range(n):
        d=((k+.5*(row%2)+.0)%n)/n*pl[-1]; q=A([np.interp(d,pl,ring_[:,i]) for i in range(3)]); x,y,z=q
        if abs(x)<7.4 and -3.2<z<11 and y>16: continue            # the tower stands here
        if z<-21 and abs(x)<5 and y<14.5: continue                # the neck
        N=norm(q); dn=body(max(e-4,0),0); dn=A([0,-1.,0]) if N[1]<.93 else unit(q-A([0,40,CZ]))*A([1,1,1]); 
        tint=1 if row%5==2 else (2 if (row%5==4 and k%2) else (3 if g.random()<.05 else 0)); hull_l=1 if tint in (1,2) else 0
        FLEECE.append((q+N*.12,N,dn,pl[-1]/n*1.04,2.9*g.uniform(.96,1.05),dict(th=.22,lift=.62,layer=hull_l,tint=tint,point=.4)))      # laid once the roads are there
hull.solid([y for i in range(18) for j in range(40) for q in [[body(a,f)+norm(body(a,f))*.55 for a,f in ((i*4.8,j*9),(i*4.8,j*9+9),(i*4.8+4.8,j*9+9),(i*4.8+4.8,j*9))]] for y in (q[0],q[1],q[2],q[0],q[2],q[3])])
# --- shoulders
for (x,_,z) in HIPS:
    s=np.sign(x)
    hull.box((s*18.2,1.755,z),(11.6,.8,12.4),layer=4,tint=ST,bevel=.2)
    hull.box((s*16.9,-1.0,z),(10.2,4.9,11.2),layer=0,tint=1,bevel=.6)
    turn(hull,(x,-4.4,z),(0,1,0),[(0,-1.0),(1.2,-.8),(2.6,.0),(3.6,1.0),(4.6,1.9),(4.75,2.6),(4.6,3.0),(0,3.0)],seg=28,layer=6,tint=BR,solid=True)
    for q in (-1,1):
        ram(hull,(s*10.5,-4.6,z+q*3.6),(s*18.6,-2.6,z+q*4.2),.5); hull.box((s*13.0,-4.4,z+q*5.0),(5.6,2.6,.9),R=rot((0,0,1),-s*20),layer=2,bevel=.15)
        for x0,x1 in (((14.0,15.9),(20.4,23.4)) if (z<0)==(q>0) else ((14.0,23.4),)):      # a low wall, open towards the galleries
            hull.box((s*(x0+x1)/2,3.0,z+q*6.6),(x1-x0,1.7,.7),layer=0,tint=0,bevel=.14); hull.box((s*(x0+x1)/2,3.95,z+q*6.6),(x1-x0+.4,.24,1.0),layer=6,tint=BR,bevel=.06)
    hull.bolts((s*23.95,1.75,z-5.2),(s*23.95,1.75,z+5.2),8,(s,0,0),r=.17)
    for k in range(5): [bar(hull,(s*(15.6+k*2.0),1.42,z+q*6.1),(s*(15.6+k*2.0),1.3,z+q*6.95),.16,.2) for q in (-1,1)]; bell(hull,(s*(15.6+k*2.0),1.2,z-6.75),.42+.12*(k%3),.95+.2*(k%3),seg=12,bands=False,tint=BR); bell(hull,(s*(15.6+k*2.0),1.2,z+6.75),.42+.12*((k+1)%3),.95+.2*((k+1)%3),seg=12,bands=False,tint=BR)
# --- the two saddle roads: shoulder, flank, over the back, down the other flank
def saddle(z,name):
    f=fz(z); a,b=HX*f+1.05,HU*f+1.05; arcp=[]
    for t in np.linspace(0,180,241): u=math.radians(t); arcp.append((a*sp(math.cos(u)),CY+b*sp(math.sin(u))))
    arcp=A(arcp); r=2.7; y0=2.56
    # a quarter pipe from the shoulder deck that touches the flank
    from scipy.optimize import brentq
    fx=lambda xc:min(np.hypot(arcp[:120,0]-xc,arcp[:120,1]-(y0+r)))-r
    xc=brentq(fx,a+.2,a+6); j=int(np.argmin(np.hypot(arcp[:120,0]-xc,arcp[:120,1]-(y0+r)))); th=math.atan2(arcp[j,1]-(y0+r),arcp[j,0]-xc); th=th if th>0 else th+2*np.pi
    q=[(17.4,y0),(xc,y0)] if xc<17.3 else [(xc+.6,y0),(xc,y0)]; q+=[(xc+r*math.cos(v),y0+r+r*math.sin(v)) for v in np.linspace(-np.pi/2,th-2*np.pi if th>np.pi/2*3 else -(2*np.pi-th),40)[1:]] ; q=A(q)
    half=np.concatenate([q,arcp[j+1:121]]); full=np.concatenate([half,(half[::-1]*A([-1,1]))[1:]]); P=even(full,.28); t=np.gradient(P,axis=0); n=np.stack([t[:,1],-t[:,0]],1); n/=np.linalg.norm(n,axis=1,keepdims=True)
    print('  saddle',name,'fillet centre',round(xc,2),'crest',round(CY+b,2)); lay(hull,name,[(x,y,z) for x,y in P],[(x,y,0) for x,y in n],legs=.75,flow=0)
    return CY+b
for (x,_,z) in HIPS:                                                  # little ramps up to the road from both sides
    s=np.sign(x)
    for q in (-1,1): wedge(hull,(s*17.3,2.54,z+q*2.3),(s*15.6,2.54,z+q*2.3),(0,0,q*1.5),.4)
FC=saddle(-16,'saddle_front'); RC=saddle(24,'saddle_rear')
# --- the nave deck in front of the tower, and the way round it
def post(x,y,z,r=.3): hull.tube([(x,top(x,z)-.5,z),(x,y,z)],r,seg=8,layer=6,tint=BR); band(hull,(x,y-.35,z),(0,1,0),r,.3,.14,seg=8,tint=9)
planks(hull,(0,FC+.02,-13.5),(0,19.2,-9.4),7.4,tint=0)
hull.box((0,18.95,-6.4),(13,.5,6.4),layer=5,bevel=.08); hull.box((0,18.45,-6.4),(12.2,.6,5.8),layer=2,bevel=.1)
for x in (-6.1,6.1): 
    for z in (-9.3,-4.0): post(x,18.6,z,.42)
# no crawling in under it: the stone of the tower's foot comes forward to the ramp
hull.box((0,15.9,-6.35),(12.7,4.6,6.0),layer=4,tint=ST,bevel=.2); prism(hull,[(-3.55,FC-.32,-13.3),(-3.55,18.75,-9.3),(-3.55,14.0,-9.3),(-3.55,14.0,-13.3)],(-1,0,0),7.1,layer=4,tint=ST,solid=True)
hull.box((-12.6,18.95,4),(8.6,.5,13.6),layer=5,bevel=.08); hull.box((-12.4,18.4,4),(7.8,.6,12.6),layer=2,bevel=.1)      # west balcony
for z in (-1.6,3.9,9.4): hull.box((-12.9,16.6,z),(.7,5.0,.9),R=rot((0,0,1),38),layer=2,bevel=.12,solid=False); post(-15.0,18.3,z,.3) if top(-15,z)>8 else bar(hull,(-16.2,18.3,z),(-14.2,12.0,z),.45,layer=2)
hull.box((11.0,18.95,4),(5.2,.5,13.6),layer=5,bevel=.08); hull.box((10.8,18.4,4),(4.6,.6,12.6),layer=2,bevel=.1)          # east walk
for z in (-1.6,3.9,9.4): post(12.6,18.4,z,.34)
rail(hull,[(-16.7,19.2,-2.6),(-16.7,19.2,10.6)],tint=BR); rail(hull,[(13.4,19.2,-2.6),(13.4,19.2,10.6)],tint=BR)
for s in (-1,1):
    hull.box((s*8.0,18.95,-4.2),(4.2,.5,3.0),layer=5,bevel=.08)
    for k,(y,z) in enumerate(((18.5,12.9),(17.6,15.5),(16.6,18.1),(15.7,20.4))):     # stepping boards down to the rear saddle
        hull.box((s*10.4,y,z),(4.4,.4,1.9),layer=5,bevel=.08); post(s*9.0,y-.2,z,.28); post(s*11.8,y-.2,z,.28)
# rump gallery
hull.box((0,RC-.25,29.2),(10.5,.5,6.2),layer=5,bevel=.08); hull.box((0,RC-.85,29.0),(9.4,.7,5.4),layer=2,bevel=.12)
for x in (-4.4,4.4): post(x,RC-.6,31.4,.4); post(x,RC-.6,27.4,.34)
rail(hull,[(-5.1,RC,26.6),(-5.1,RC,32.1),(5.1,RC,32.1),(5.1,RC,26.6)],tint=BR)
# --- the tower ------------------------------------------------------------------------
TZ=4.; F0,F1,F2=19.2,28.0,40.0
def side(k): R=rot((0,1,0),90*k); return (lambda x,y,d:A([0,0,TZ])+R@A([x,y,-d])),R     # 0 front(-z) 1 west(-x) 2 rear 3 east
def tb(k,x,y,d,sz,**kw): f,R=side(k); kw.setdefault('lite',min(sz)<.45); hull.box(f(x,y,d),sz,R=R,**kw)
hull.box((0,16.4,TZ),(16.2,5.4,16.2),layer=4,tint=ST,bevel=.4); hull.box((0,19.02,TZ),(15.6,.34,15.6),layer=4,tint=ST,bevel=.1)
for k in range(4):
    f,R=side(k)
    # corner buttress in three steps
    for (y0,y1,w) in ((15.0,20.4,2.9),(20.4,25.2,2.45),(25.2,F1-.7,2.1)): tb(k,7.0,(y0+y1)/2,7.0,(w,y1-y0,w),layer=4,tint=ST,bevel=.18); tb(k,7.0,y1,7.0,(w+.22,.22,w+.22),layer=6,tint=BR,bevel=.06,solid=False)
    if k==0:
        for s in (-1,1): tb(k,s*4.4,(F0+27.3)/2,7.0,(3.7,27.3-F0,1.2),layer=4,tint=ST,bevel=.12,cell=1.5)
        tb(k,0,26.0,7.0,(5.2,2.6,1.2),layer=4,tint=ST,bevel=.1,cell=1.5); arch(hull,f(0,F0+3.0,7.7),2.55,.75,.5,axis=R@A([0,0,-1.]),n=11,layer=4,tint=8+0)
        for s in (-1,1): tb(k,s*2.95,F0+1.5,7.8,(.8,3.0,.6),layer=4,tint=8,bevel=.08); tb(k,s*2.95,F0+3.05,7.85,(1.0,.24,.8),layer=6,tint=BR,bevel=.05,solid=False)
        for s in (-1,1):                                           # spandrels, so the opening is round
            for a0,a1 in ((38,64),(64,90)): 
                q=[f(s*2.6*math.cos(math.radians(a)),F0+3.0+2.6*math.sin(math.radians(a)),7.45) for a in (a0,a1)]; hull.quad(*( [q[0],f(s*q[0][0]*s if False else s*2.6*math.cos(math.radians(a0)),F0+5.62,7.45),f(s*2.6*math.cos(math.radians(a1)),F0+5.62,7.45),q[1]]),n=R@A([0,0,-1.]),layer=4,tint=ST)
        sun(hull,f(0,26.45,7.75),R@A([0,0,-1.]),1.35,rays=12,tint=BR,raytint=BR,th=.22)
    else:
        tb(k,0,(F0+27.3)/2,7.0,(12.4,27.3-F0,1.2),layer=4,tint=ST,bevel=.1,cell=1.9)
        for x in (-4.35,4.35):
            tb(k,x,22.6,7.0,(1.05,4.4,1.34),mat='glow',bevel=.04,solid=False); arch(hull,f(x,24.7,7.55),.62,.34,.36,axis=R@A([0,0,-1.]),n=7,layer=4,tint=8,key=False)
            for q in (-.72,.72): tb(k,x+q,22.5,7.58,(.32,4.6,.36),layer=4,tint=8,lite=True,solid=False)
            tb(k,x,20.2,7.7,(2.1,.34,.7),layer=4,tint=8,bevel=.06,solid=False)
            for y in (21.6,22.9,24.2): tb(k,x,y,7.7,(1.1,.10,.12),layer=2,lite=True,solid=False)
            tb(k,x,22.6,7.7,(.10,4.3,.12),layer=2,lite=True,solid=False)
    # cornice with teeth, all round
    tb(k,0,27.45,7.55,(13.6,.42,1.4),layer=4,tint=8,bevel=.08,solid=False)
    for x in np.linspace(-6.0,6.0,11): 
        if not (k==1 and abs(x)<2.6): tb(k,x,27.05,7.95,(.6,.42,.6),layer=4,tint=8,lite=True,solid=False)
    # bell stage: corner piers, two slim columns and a great arch a side
    tb(k,6.95,(F1+F2-.9)/2,6.95,(2.1,F2-.9-F1,2.1),layer=4,tint=ST,bevel=.2)
    for y in (F1+.4,33.7,F2-1.3): tb(k,6.95,y,6.95,(2.5,.5,2.5),layer=4,tint=8,bevel=.1,solid=False)
    arch(hull,f(0,33.9,7.0),4.75,.95,1.3,axis=R@A([0,0,-1.]),n=15,layer=4,tint=8)
    for s in (-1,1):
        for q in (5.25,): turn(hull,f(s*q,F1,7.0),(0,1,0),[(0,0),(.62,0),(.62,.3),(.40,.55),(.36,2.9),(.36,5.0),(.46,5.3),(.66,5.7),(.66,5.95),(0,5.95)],seg=12,layer=6,tint=BR,solid=True)
        # infill above the arch
        for a0,a1 in ((18,42),(42,66),(66,90)):
            u=lambda a:(s*5.65*math.cos(math.radians(a)),33.9+5.65*math.sin(math.radians(a))); (x0,y0),(x1,y1)=u(a0),u(a1); yt=F2-.8
            for d,nn in ((7.4,-1),(6.6,1)): hull.quad(f(x0,min(y0,yt),d),f(x0,yt,d),f(x1,yt,d),f(x1,min(y1,yt),d),n=R@A([0,0,float(nn)]),layer=4,tint=ST)
    # crown of the tower: slab edge, parapet, corner spires
    tb(k,0,F2-1.0,8.2,(16.8,.4,1.2),layer=4,tint=8,bevel=.08,solid=False)
    for x in np.linspace(-6.6,6.6,9): tb(k,x,F2-1.5,8.35,(.6,.7,.8),layer=4,tint=8,bevel=.06,solid=False)
    if k!=2:
        for x in (-4.6,-2.3,0,2.3,4.6): tb(k,x,F2+.55,8.25,(1.3,1.1,.6),layer=4,tint=ST,bevel=.09)
        tb(k,0,F2+.16,8.25,(12.6,.34,.8),layer=4,tint=8,bevel=.06)
    c=f(7.9,F2,7.9); hull.box(c+A([0,1.0,0]),(2.3,2.0,2.3),R=R,layer=4,tint=ST,bevel=.16); pinnacle(hull,c+A([0,2.0,0]),1.15,7.5,layer=0,tint=1,balltint=BR,solid=True)
    for q in range(4): 
        for h in (2.2,3.8): dd=rot((0,1,0),90*q+45)@A([1.,0,0]); turn(hull,c+A([0,2.0+h,0])+dd*(1.22-h*.19),(dd[0],.7,dd[2]),[(0,0),(.22,.2),(0,.5)],seg=5,layer=6,tint=BR)
hull.box((.95,F1-.4,TZ),(14.7,.8,16.6),layer=4,tint=ST,bevel=.16); [hull.box((-7.3,F1-.4,TZ+q*5.4),(2.0,.8,5.8),layer=4,tint=ST,bevel=.16) for q in (-1,1)]; hull.box((0,F2-.4,TZ),(17.2,.8,17.2),layer=4,tint=ST,bevel=.16)
turn(hull,(0,F2-.02,TZ),(0,1,0),[(5.6,.0),(5.6,.08),(5.1,.08),(5.1,.05),(0,.05)],seg=40,layer=6,tint=BR)                       # brass ring let into the top floor
for i in range(12): a=2*np.pi*i/12; d=A([math.cos(a),0,math.sin(a)]); q=A([-d[2],0,d[0]]); c=A([0,F2+.09,TZ]); prism(hull,[c+d*1.7-q*.5,c+d*4.9,c+d*1.7+q*.5],(0,1,0),.1,layer=6,tint=BR if i%2 else 9)
# the cradle for the heart
turn(hull,(0,F0,TZ),(0,1,0),[(0,0),(3.4,0),(3.4,.22),(2.9,.24),(2.9,.5),(2.2,.52),(1.7,.75),(1.2,1.1),(1.15,1.3),(1.5,1.55),(1.35,1.62),(0,1.35)],seg=32,layer=6,tint=BR,solid=True)
for a in range(4): q=math.radians(a*90+45); d=A([math.cos(q),0,math.sin(q)]); p0=A([0,F0,TZ]); hull.tube(smooth([p0+d*4.6,p0+d*4.9+A([0,2.6,0]),p0+d*3.6+A([0,5.2,0]),p0+A([0,7.0,0])],14),.2,seg=7,layer=6,tint=BR); turn(hull,p0+d*4.6,(0,1,0),[(0,0),(.55,0),(.5,.3),(.25,.5),(0,.5)],seg=10,layer=2)
# west road: from the balcony, up the wall and in between the piers
P,n=bend([(-15.6,F0+.1,TZ),(-8.95,F0+.1,TZ),(-8.95,F1+.1,TZ),(-4.7,F1+.1,TZ)],[2.75,2.15],(0,1,0)); lay(hull,'tower_west',P,n,legs=.45,every=2.6)
# rear road: out of the belfry, up the sun mast
MZ=15.9; MT=47.6
P,n=bend([(0,F1+.1,TZ+3.4),(0,F1+.1,MZ),(0,MT-.2,MZ),(0,MT-.2,MZ+5.4)],[3.2,2.2],(0,1,0)); lay(hull,'mast',P,n,legs=.45,every=3.0)
truss(hull,(0,F1-.75,TZ+8.2),(0,F1-.75,MZ+1.0),3.4,1.2,t=.3)
for s in (-1,1):
    hull.box((s*1.9,(12+MT-.7)/2,MZ+1.1),(.75,MT-.7-12,.9),layer=0,tint=1,bevel=.12); hull.box((s*1.9,(12+MT-.7)/2,MZ+4.2),(.75,MT-.7-12,.9),layer=0,tint=1,bevel=.12)
    for i in range(11): 
        y=15+i*2.95; a,b=(MZ+1.4,MZ+3.9) if i%2 else (MZ+3.9,MZ+1.4); bar(hull,(s*1.9,y,a),(s*1.9,y+2.95,b),.28,layer=2); hull.box((s*1.9,y,MZ+2.65),(.5,.5,3.4),layer=2,lite=True,solid=False)
for i in range(11):
    y=15+i*2.95; hull.box((0,y,MZ+4.25),(3.6,.5,.5),layer=2,bevel=.08,solid=False); rod(hull,(-1.7,y,MZ+4.3),(1.7,y+2.95,MZ+4.3),.12,layer=3)
    if i%3==1: hull.box((0,y+1.4,MZ+4.2),(2.9,2.2,.3),layer=0,tint=0,bevel=.08,solid=False)
hull.box((0,(12+MT-1)/2,MZ+2.6),(3.0,MT-13,2.4),layer=2,mat='hull',bevel=.1) if False else hull.solid([A(v,float) for a,b,c,d in (((-2.2,12,MZ+.7),(2.2,12,MZ+.7),(2.2,MT-1,MZ+.7),(-2.2,MT-1,MZ+.7)),((-2.2,12,MZ+4.6),(2.2,12,MZ+4.6),(2.2,MT-1,MZ+4.6),(-2.2,MT-1,MZ+4.6))) for v in (a,b,c,a,c,d,a,c,b,a,d,c)])
# the nest on the mast
hull.box((0,MT+.25,MZ+8.85),(10.4,1.1,.3),layer=0,tint=1,bevel=.08); hull.box((0,MT+.85,MZ+8.85),(10.6,.16,.5),layer=6,tint=BR,lite=True)
hull.box((0,MT-.55,MZ+5.2),(10.4,.5,7.6),layer=5,bevel=.1); hull.box((0,MT-1.1,MZ+4.6),(7.2,.6,6.2),layer=2,bevel=.12)
for s in (-1,1): 
    bar(hull,(s*4.6,MT-1.0,MZ+4.0),(s*1.9,MT-6.2,MZ+4.0),.4,layer=2); bar(hull,(s*4.6,MT-1.0,MZ+7.6),(s*1.9,MT-6.2,MZ+4.3),.4,layer=2)
    rail(hull,[(s*5.0,MT-.3,MZ+2.6),(s*5.0,MT-.3,MZ+8.8),(s*1.2,MT-.3,MZ+8.8)],tint=BR)
    # the fork that carries the sun
    P=smooth([(s*2.2,MT-.6,MZ+7.2),(s*5.6,MT+2.6,MZ+7.6),(s*7.6,MT+7.6,MZ+7.7)],14); sweep(hull,P,[(0,0,1)]*14,[(.5-.012*i,.6-.015*i) for i in range(14)],seg=8,layer=6,tint=BR,solid=True)
    turn(hull,(s*7.6,MT+7.6,MZ+7.7),(s,0,0),[(0,-.7),(.8,-.7),(.9,0),(.6,.5),(0,.6)],seg=14,layer=2)
SUN=A([0,MT+7.6,MZ+7.7])
disc=Part('sundisc',seed=2); sun(disc,(0,0,0),(0,0,-1),6.0,rays=24,tint=BR,raytint=BR,th=.7); sun(disc,(0,0,.35),(0,0,1),5.4,rays=12,tint=9,raytint=9,th=.6); disc.ring((0,0,0),(0,0,1),5.55,.5,.9,seg=36,layer=6,tint=BR); turn(disc,(0,0,-.95),(0,0,-1),[(1.5,0),(1.25,.25),(.7,.45),(0,.5)],seg=20,mat='glow')
for a in (0,180): q=A([1. if a==0 else -1.,0,0]); disc.cyl(q*5.2,q*7.0,.3,layer=2,seg=8,solid=False)
# --- neck, bridge, head ------------------------------------------------------------------
NP=[A([0,7.2+.9*t+1.2*math.sin(t*3),-19-t*19]) for t in np.linspace(0,1,12)]; sweep(hull,NP,[(0,1,0)]*12,[(5.3-.5*t,5.6-.6*t) for t in np.linspace(0,1,12)],seg=18,layer=2,solid=True)
for r_,t in enumerate((.97,.84,.71,.58,.45)):                         # a ruff of shingles, each row over the one behind it
    c_=A([0,7.2+.9*t+1.2*math.sin(t*3),-19-t*19]); m_=17
    for k in range(m_): a=2*np.pi*(k+.5*(r_%2))/m_; d=A([math.cos(a),math.sin(a),0]); scale(hull,c_+d*A([5.3-.5*t,5.6-.6*t,0])*1.02,d,(0,-.12,1),2.2,3.6,th=.22,lift=1.0,layer=1 if r_ in(0,3) else 0,tint=(1,0,0,2,0)[r_] if r_!=3 or k%2 else 0,point=.42)
band(hull,A([0,7.2+.9*.98+1.2*math.sin(2.94),-19-.99*19]),(0,0,-1),5.5,1.0,.35,seg=26,tint=BR)
H=Part('hull',seed=8); H.name='hull*'; HS=A([0,0,-5.2])
HT=17.0
SEC=[(9,-31.5,0,4.4,5.2),(9,-34.5,0,6.0,7.0),(9,-40.5,0,6.6,7.5),(9,-45.2,6,6.3,7.4),(7.7,-49.0,27,5.3,6.3),(5.0,-52.4,44,4.5,5.1),(1.6,-55.4,49,4.0,4.3),(-1.7,-58.1,52,3.8,3.7),(-4.0,-59.8,54,3.1,2.8)]
def hs(i,x,y): cy,cz,t,w,h=SEC[i]; t=math.radians(t); return A([x*w,cy+y*h*math.cos(t),cz-y*h*math.sin(t)])
OL=[(-.60,1),(-.92,.72),(-1,.15),(-.88,-.55),(-.48,-1),(.48,-1),(.88,-.55),(1,.15),(.92,.72),(.60,1)]
H.loft([[hs(i,x,y) for x,y in OL] for i in range(5)],layer=0,tint=4,tints=(4,4,6),lift=.34,gap=.13,skip=0,var=(0,1,1),split=.25)
H.loft([[hs(i,x,y) for x,y in OL] for i in range(4,7)],layer=0,tint=4,tints=(4,),lift=.34,gap=.13,skip=0,var=(1,1,0),split=.15)
H.loft([[hs(i,x*k_,y*k_) for x,y in OL] for i,k_ in ((6,1.03),(7,1.06),(8,1.0))],layer=0,tint=0,tints=(0,),lift=.4,gap=.13,skip=0,var=(0,1,0),split=.1)   # a pale nose
planks(H,(0,HT,-33.6),(0,HT,-45.0),7.4,tint=0,beams=False); H.box((0,HT-.5,-39.4),(6.6,.6,11.4),layer=2,bevel=.1); planks(H,(0,HT,-45.1),(0,HT,-51.0),14.8,tint=0,beams=False); H.box((0,HT-.5,-48.0),(14.0,.6,5.4),layer=2,bevel=.1)
for s in (-1,1): H.box((s*5.6,HT-1.6,-48.4),(.7,2.4,.7),layer=2,bevel=.1,solid=False)
rail(H,[(-7.2,HT,-47.8),(-7.2,HT,-50.8),(7.2,HT,-50.8),(7.2,HT,-47.8)],tint=BR,every=1.6)
# the face
for s in (-1,1):
    e=hs(3,s*.99,.22)+A([0,0,-1.6]); ax=unit(A([s*.93,.06,-.36])); M_=look(ax); turn(H,e-ax*.7,ax,[(0,-.4),(2.0,-.4),(2.25,.3),(2.15,.9),(1.75,1.15),(1.6,.9),(0,.85)],seg=24,layer=6,tint=BR); turn(H,e,ax,[(1.55,.15),(1.3,.5),(.75,.75),(0,.82)],seg=20,mat='glow'); H.box(e+ax*.80,(2.3,.46,.24),R=M_,layer=2,lite=True,solid=False)
    H.box(e+ax*.35+A([0,1.75,0]),(4.9,.9,1.9),R=M_@rot((0,0,1),-s*13),layer=0,tint=4,bevel=.24,solid=False); H.box(e+ax*.45+A([0,2.25,0]),(4.4,.26,1.5),R=M_@rot((0,0,1),-s*13),layer=6,tint=BR,bevel=.07,solid=False); H.box(e+ax*.15+A([0,-1.95,.1]),(3.6,.6,1.3),R=M_@rot((0,0,1),s*8),layer=0,tint=4,bevel=.18,solid=False)
    # ear: a long drooping leaf, brass inside
    b=A([s*6.5,11.8,-39.4]); P=smooth([b,b+A([s*2.6,.9,.6]),b+A([s*5.0,-.8,1.2]),b+A([s*6.4,-4.2,1.6])],14); w_=[.7,1.15,1.5,1.75,1.9,1.95,1.9,1.75,1.55,1.3,1.0,.72,.42,.1]; sweep(H,P,[(s*.5,.85,0)]*14,[(w*1.0,.38) for w in w_],seg=10,layer=0,tint=0); sweep(H,P-A([0,.22,0])*1.0+A([0,0,-.05]),[(s*.5,.85,0)]*14,[(w*.72,.34) for w in w_],seg=8,layer=0,tint=1); H.cyl(b-A([s*1.0,.2,0]),b+A([s*.7,.2,.1]),.95,layer=2,seg=12,solid=False)
    # nostril, cheek and jaw
    q=hs(8,s*.62,.35); ax=unit(A([s*.5,-.35,-.8])); turn(H,q,ax,[(0,-.4),(.95,-.4),(1.05,.15),(.72,.34),(.55,.05),(0,-.15)],seg=14,layer=6,tint=BR)
    for i in (4,5,6): bar(H,hs(i,s*1.02,-.42),hs(i+1,s*1.02,-.42),.32,.5,layer=2)                # the line of the mouth
    turn(H,hs(3,s*.98,-.42)+A([0,0,-.6]),(s,0,-.1),[(0,0),(2.1,0),(2.2,.2),(1.8,.55),(1.1,.65),(.9,.95),(0,1.05)],seg=22,layer=6,tint=BR); ram(H,(s*4.8,2.2,-38.0),hs(4,s*.98,-.6),.42)
for i in range(4,8): bar(H,hs(i,0,1.05),hs(i+1,0,1.05),3.4-.35*(i-4),.7,layer=0,tint=0,bevel=.2,solid=True); bar(H,hs(i,0,1.05+.42/SEC[i][4]*1.0),hs(i+1,0,1.05+.42/SEC[i+1][4]),.8,.5,layer=6,tint=BR,bevel=.12)
q=[hs(i,x,-1.0) for i in (4,5,6,7) for x in (0,)]; H.loft([[c_+A([x*w_,y*1.5,0])+d_ for x,y in ((-1,.9),(-1.05,0),(-.7,-.9),(.7,-.9),(1.05,0),(1,.9))] for c_,w_,d_ in zip(q,(4.2,3.6,3.1,2.2),(A([0,-.4,.6]),A([0,-.5,.8]),A([0,-.6,.9]),A([0,-.2,.7])))],layer=0,tint=1,tints=(1,),lift=.26,gap=.12,skip=0,var=(0,1),split=.2)
def hb(t,x,y): i=int(t); f_=t-i; return hs(i,x,y)*(1-f_)+hs(i+1,x,y)*f_
for k in range(len(OL)):                                              # the halter: nose band, cheek straps, rosettes
    a_,b_=OL[k],OL[(k+1)%len(OL)]; k_=1.10; p0,p1=hb(5.75,a_[0]*k_,a_[1]*k_),hb(5.75,b_[0]*k_,b_[1]*k_); out=unit((p0+p1)/2-hb(5.75,0,0)); bar(H,p0,p1,1.5,.5,layer=6,tint=BR,up=out,bevel=.1); bar(H,p0+out*.2,p1+out*.2,.5,.34,layer=0,tint=1,up=out,bevel=.06)
for s in (-1,1):
    c0=hb(5.75,s*1.1,.0); turn(H,c0,(s,.1,-.3),[(0,-.3),(1.25,-.3),(1.3,.35),(.95,.5),(.8,.38),(.45,.75),(0,.8)],seg=16,layer=6,tint=BR); bar(H,c0+A([s*.15,.3,.3]),hs(3,s*1.05,-.40)+A([s*.1,0,-1.6]),1.0,.34,layer=6,tint=BR,up=(s,0,0)); links(H,c0+A([0,-1.0,0]),c0+A([0,-3.0,0]),.57); bell(H,c0+A([0,-2.9,0]),.95,1.9,seg=14,bands=False,tint=BR)
sun(H,hs(4,0,1.0)+A([0,2.0,-1.0]),(0,.62,-.78),1.7,rays=12,tint=BR,raytint=BR,th=.3)
for r_ in range(3):                                                  # a woolly fringe over the brow
    for k in range(7 if r_%2 else 8):
        n_=7 if r_%2 else 8; x=(k-(n_-1)/2)*1.55; z=-49.8-r_*1.2; y=16.9-r_*.95-abs(x)**2*.030; scale(H,(x,y,z),unit(A([x*.07,.66,-.75])),(0,-.75,-.6),1.75,2.6,th=.24,lift=.7,layer=0,tint=(0,1,0)[r_],point=.45)
for k in range(9):                                                  # beard of little bells
    x=(-1.8,-1.2,-.6,0,.6,1.2,1.8,-.9,.9)[k]; z=-50-(k%3)*1.6; l=2.0+1.6*((k*7)%5)/4; links(H,(x,-1.8-(k%3)*1.4,z),(x,-3.3-l,z),0.57); bell(H,(x,-3.2-l,z),.42,.85,seg=10,bands=False,clapper=False,tint=BR)
# --- the horns ----------------------------------------------------------------------------
HC=A([0,8.6,-34.0]); TH=np.radians(np.linspace(-45,372,112)); U=(TH-TH[0])/(TH[-1]-TH[0])
Rt=10.2*(1-U)**1.0*1.0+U*5.9; rt=2.55-1.05*U; X=5.0+12.6*U**1.7
def horn(s,name):
    c=np.stack([s*X,HC[1]+Rt*np.cos(TH),HC[2]+Rt*np.sin(TH)],1); rad=np.stack([0*TH,np.cos(TH),np.sin(TH)],1)
    ridge=np.where(np.arange(len(TH))%3<2,1.0,.86); start=0
    sweep(H,c,rad,np.stack([rt*ridge*1.08,rt*ridge],1),seg=13,layer=4,tint=IV,solid=True)
    for k in range(6,len(TH)-6,12): t=unit(c[k+1]-c[k-1]); band(H,c[k],t,rt[k]*1.08,.6,.12,seg=14,tint=BR)
    road=c+rad*(rt+.62)[:,None]; P=even(road,.4)-A([0,.13,0])
    # normals from the spiral, square to the path; a kicker from the head deck leads in, a flat run leads out
    th=np.arctan2(P[:,2]-HC[2],P[:,1]-HC[1]); n=np.stack([0*th,np.cos(th),np.sin(th)],1); t=np.gradient(P,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True); n-=t*(n*t).sum(1,keepdims=True); n/=np.linalg.norm(n,axis=1,keepdims=True)
    t0=t[0]; flat=unit(t0*A([1,0,1])); a=math.acos(np.clip(t0@flat,-1,1)); r=3.6; o=P[0]+n[0]*r; k=max(4,int(math.degrees(a)/6)); pre=[];pn=[]
    for j in range(k): v=a*(j/k); d=-(np.array([0,1.,0])*math.cos(v)-flat*math.sin(v)); pre.append(o+d*r); pn.append(-d)
    print('  ',name,'starts at',pre[0].round(2),'slope',round(math.degrees(a)),'ends',P[-1].round(2),'n',n[-1].round(2))
    pre=[pre[0]-flat*1.6,pre[0]-flat*.8]+pre; pn=[A([0,1.,0])]*2+pn; P=np.concatenate([pre,P]); n=np.concatenate([pn,n]); lay(H,name,P,n,legs=.0)
    for i in range(16,len(P)-4,9): R_=np.stack([np.cross(t[max(0,i-len(pre))],n[i]),n[i],-t[max(0,i-len(pre))]],1); H.box(P[i]-n[i]*.5,(4.7,.36,.5),R=R_,layer=2,lite=True,solid=False)
    return c,P,n
HE={}
for s,nm in ((-1,'horn_left'),(1,'horn_right')):
    c,P,n=horn(s,nm); e=P[-1]; HE[s]=e; y=e[1]-.1; z=e[2]+4.2; x=e[0]+s*.4
    turn(H,(x,y-1.0,z),(0,1,0),[(0,-1.5),(1.0,-1.3),(1.6,-.7),(3.4,-.1),(4.7,.35),(4.9,.6),(4.8,1.0),(0,1.0)],seg=28,layer=6,tint=BR,solid=True); turn(H,(x,y-.02,z),(0,1,0),[(3.9,.0),(3.9,.05),(0,.05)],seg=28,layer=5)
    bar(H,(x,y-1.6,z),c[-1]+A([0,-.4,.2]),1.1,layer=2); bar(H,(x-s*1.5,y-1.2,z),c[int(len(c)*.27)],.9,layer=2,solid=True); bar(H,(x-s*1.5,y-1.0,z-1),c[78],.6,layer=2)
    parapet(H,(x,y,z),4.55,-25,205,tint=BR)
    for k in range(7): v=math.radians(k*360/7); q=A([x,y-.9,z])+A([math.cos(v),0,math.sin(v)])*4.0; bell(H,q,.36+.1*(k%2),.8+.2*(k%2),seg=10,bands=False,tint=BR)
for k_ in HE: HE[k_]=HE[k_]+HS
merge(hull,H,HS)
HT=17.0
# bridge over the neck: two gaps to hop
for a,b in ((-18.4,-23.4),(-25.2,-29.4),(-31.2,-34.2),(-35.9,-38.6)): planks(hull,(0,FC-.0-(a+18.4)*-.003,a),(0,FC,b),3.6,jitter=.12)
for z in (-20.2,-27.3,-32.6):
    for s in (-1,1): bar(hull,(s*1.7,FC-.3,z),(s*2.6,13.0,z),.34,layer=2); rod(hull,(s*1.7,FC-.3,z),(s*2.1,FC+1.4,z),.12)
for s in (-1,1): hull.tube(smooth([(s*2.1,FC+1.4,-20.2),(s*2.15,FC+1.0,-23.6),(s*2.1,FC+1.4,-27.3),(s*2.15,FC+1.05,-30.0),(s*2.1,FC+1.4,-32.6)],26),.07,seg=5,layer=5); hull.guard([(s*2.08,FC,-20.3),(s*2.08,FC,-32.5)],1.35); [turn(hull,(s*2.1,FC+1.3,z),(0,1,0),[(0,0),(.16,.02),(.2,.14),(.13,.28),(0,.34)],seg=8,layer=6,tint=BR) for z in (-20.2,-27.3,-32.6)]
# --- flank galleries, with gaps -------------------------------------------------------------
for s in (-1,1):
    for z0,z1 in ((-9.6,-6.8),(-5.0,-1.6),(.8,7.2),(9.6,12.4),(14.2,17.4)):
        planks(hull,(s*18.1,2.18,z0),(s*18.1,2.18,z1),4.2)
        for z in (z0+.5,z1-.5): bar(hull,(s*19.6,1.6,z),(s*14.6,-2.6,z),.42,layer=2)
    for zs in ((-9.35,-6.95,-4.75,-1.85,1.05,6.95,9.85,12.15,14.45,17.15),) if s<0 else ((-9.35,-6.95,-4.75,-1.85,1.05),(6.95,9.85,12.15,14.45,17.15)):      # a rope from post to post; on the right the road down to the belly goes through
        rp=[]
        for a,b in zip(zs[:-1],zs[1:]): rp+=[(s*20.05,3.3-.3*4*u*(1-u)*(1.4 if b-a>4 else 1),a+(b-a)*u) for u in np.linspace(0,1,6)[:-1]]
        hull.tube(rp+[(s*20.05,3.3,zs[-1])],.08,seg=6,layer=5); hull.guard([(s*20.05,2.18,zs[0]),(s*20.05,2.18,zs[-1])],1.1)
        for z in zs: hull.tube([(s*20.05,2.1,z),(s*20.05,3.36,z)],.1,seg=6,layer=2); turn(hull,(s*20.05,3.3,z),(0,1,0),[(0,0),(.17,.02),(.22,.14),(.14,.28),(0,.34)],seg=8,layer=6,tint=BR); turn(hull,(s*20.05,2.18,z),(0,1,0),[(.24,0),(.22,.07),(.1,.14)],seg=8,layer=2)
    for k,z in enumerate((-9.1,-7.5,-4.6,-3.2,-2.0,1.2,3.0,4.8,6.6,10.0,11.8,14.6,16.0,17.0)):
        if s>0 and 1.8<z<6.2: continue      # the road goes through here
        r=(.5,.75,.4,.95,.55)[k%5]; rod(hull,(s*20.0,2.0,z),(s*20.0,1.0-(k%3)*.5,z),.09); bell(hull,(s*20.0,1.15-(k%3)*.5,z),r,r*2,seg=14,bands=r>.7,tint=BR if k%3 else 9)
# --- under the belly --------------------------------------------------------------------------
P,n=bend([(16.6,2.28,4),(22.6,2.28,4),(22.6,-2.4,4),(15.6,-2.4,4),(9.4,-7.0,4),(7.0,-7.0,4)],[2.2,2.2,7,3.5],(0,1,0)); lay(hull,'under',P,n)
for x,y in ((20.4,-1.5),(16.9,-1.6)): bar(hull,(x,1.8,2.4),(x,y,2.4),.4,layer=2); bar(hull,(x,1.8,5.6),(x,y,5.6),.4,layer=2)
for x,y in ((13.0,-3.5),(9.6,-5.8)): 
    for z in (2.6,5.4): bar(hull,(x,y,z),(x-.8,y+2.4,z),.36,layer=2)
hull.box((6.4,-7.4,4),(.5,2.6,5.4),layer=0,tint=1,bevel=.15); hull.box((6.4,-6.6,4),(.7,.5,5.8),layer=6,tint=BR,bevel=.1); [ram(hull,(5.0,-5.6,z),(6.2,-7.6,z),.26) for z in (2.2,5.8)]   # a buffer: stop, then let go
def hang(c,R,rods,dy=.0,tint=0):          # a round platform on rods from the belly
    c=A(c,float); turn(hull,c-A([0,1.1,0]),(0,1,0),[(0,-.9),(.8,-.7),(1.4,-.2),(R*.7,.25),(R-.1,.6),(R,.75),(R-.1,1.02),(0,1.02)],seg=24,layer=6,tint=BR,solid=True); turn(hull,c-A([0,.1,0]),(0,1,0),[(R*.84,.0),(R*.84,.1),(0,.1)],seg=24,layer=5)
    for a in rods:
        v=math.radians(a); q=c+A([math.cos(v),0,math.sin(v)])*(R-.35); t=A([q[0]*.72,0,q[2]+(c[2]-q[2])*.2]); f=max(0.,1-abs(t[0]/HX)**PW-abs((t[2]-CZ)/HZ)**PW)**(1/PW); t[1]=CY-HD*f+.2; links(hull,t,q,0.94); turn(hull,q-A([0,.2,0]),(0,1,0),[(0,0),(.4,0),(.4,.3),(.2,.6),(0,.6)],seg=8,layer=2)
P1,P2,P3=A([9.4,-12.2,4]),A([5.0,-11.0,-10.5]),A([-9.9,-13.5,1.0])
hang(P1,4.4,(30,-30,150)); hang(P2,2.6,(20,140,260)); hang(P3,5.0,(60,150,215,300))
def yoke(x,y,z,l,r):                      # bearings for a swinging bell; the axle runs along x
    for s in (-1,1): hull.box((x+s*l,y+.5,z),(.7,2.6,1.6),layer=2,bevel=.15,solid=False,taper=(1,1.5)); turn(hull,(x+s*(l+.3),y,z),(s,0,0),[(0,0),(.7,0),(.6,.25),(.25,.4),(0,.4)],seg=12,layer=6,tint=BR)
SP={}; bells=[]
def swing(name,p,R,H,amp,freq,off=0.,axis=(1,0,0),drop=1.0,layer=6,tint=BR,seg=20,solid=True,l=None,**k):
    b=Part(name,seed=3); l=l or R*.62; ax=A(axis,float); u=A([0,1.,0])
    if l: b.cyl(-ax*l,ax*l,R*.09+.1,layer=2,seg=10,solid=False); b.box((0,-.05,0),(R*.95,R*.26,R*.30),R=look(np.cross(ax,u)),layer=5,bevel=.08,solid=False); [b.box(ax*q*R*.3+A([0,-drop*.45,0]),(R*.10,drop+R*.2,R*.36),R=look(np.cross(ax,u)),layer=2,bevel=.05,solid=False) for q in (-1,1)]
    bell(b,(0,-drop,0),R,H,layer=layer,tint=tint,seg=seg,solid=solid,**k); crown_loops(b,(0,-drop,0),R*.9); bells.append(b); SP[name]=dict(p=[float(x) for x in p],axis=list(map(float,axis)),amp=amp,freq=freq,off=off); return b
big=swing('bell_big',(0,-6.4,4),4.7,9.0,.16,.85,drop=1.0,liptint=9,l=3.4,seg=28)
for i in range(16):                       # the great bell wears suns and bosses
    a=2*np.pi*i/16; d=A([math.cos(a),0,math.sin(a)]); turn(big,A([0,-1-9*.50,0])+d*4.7*.625,d,[(0,0),(.36,0),(.28,.2),(0,.28)],seg=8,layer=6,tint=9)
for a in (0,90,180,270): v=math.radians(a); d=A([math.cos(v),0,math.sin(v)]); sun(big,A([0,-1-9*.33,0])+d*4.7*.60,unit(d+A([0,.12,0])),.85,rays=8,tint=9,raytint=9,th=.16,ring=False,face=False)
yoke(0,-6.4,4,3.4,.7)
swing('bell_belfry',(0,37.4,TZ),3.1,6.9,.30,1.15,drop=1.2,liptint=9,l=4.4)
for s in (-1,1): hull.box((s*4.6,37.6,TZ),(1.0,1.6,2.0),layer=2,bevel=.15,solid=False); hull.box((s*4.6,38.7,TZ),(.8,1.2,13.0),layer=5,bevel=.1,solid=False)
swing('bell_neck',(0,2.0,-27.5),2.7,5.4,.24,1.3,.8,drop=.9,l=2.2); yoke(0,2.0,-27.5,2.2,.6)
bar(hull,(-2.6,2.7,-27.5),(2.6,2.7,-27.5),.9,1.2,layer=2)
swing('bell_mid',(-4.4,-5.9,-11.5),2.2,4.4,.30,1.45,1.9,drop=.8,liptint=9); yoke(-4.4,-5.9,-11.5,1.45,.5)
swing('bell_aft',(3.0,-5.6,17.0),2.6,5.0,.26,1.3,3.1,drop=.9); yoke(3.0,-5.6,17.0,1.65,.5)
# tail: a stub of rings with a swag of bells
TP=smooth([(0,8.5,33.0),(0,8.6,36.4),(0,6.2,39.2),(0,2.0,40.4)],14); sweep(hull,TP,[(0,1,.4)]*14,[(2.3-.09*i+(.3 if i%2 else 0),)*2 for i in range(14)],seg=16,layer=0,tint=0,solid=True)
swing('bell_tail',(0,2.0,40.4),1.9,3.8,.35,1.6,.4,drop=.4,l=0)
# small bells still hanging under the hull
for k,(x,z) in enumerate(((-9,14),(-6.6,17.6),(8.6,15),(10.0,-9.5),(-10.2,-12),(7.5,22),(-5,24),(0,27.0),(-11.5,8.5),(9.2,-15.5),(-1.5,-17.5))):
    f=max(0.,1-abs(x/HX)**PW-abs((z-CZ)/HZ)**PW)**(1/PW); y=CY-HD*f; r=(.9,1.3,1.1,.8,1.5)[k%5]; l=(1.4,.6,2.2,1.0)[k%4]; links(hull,(x,y+.3,z),(x,y-l,z),0.68); bell(hull,(x,y-l+.05,z),r,r*2.0,seg=18,tint=BR if k%3 else 9)
# --- davits and other hooks for the tether ------------------------------------------------------
def davit(b,t,name=None):
    b=A(b,float);t=A(t,float); m=(b+t)/2+A([0,2.2,0]); P=smooth([b,b*.35+m*.65+A([0,.6,0]),m*.4+t*.6+A([0,1.6,0]),t+A([0,1.0,0])],14); hull.tube(P,.26,seg=8,layer=6,tint=BR); rod(hull,b+A([0,.2,0]),P[8],.12); hull.cyl(b-A([0,.6,0]),b+A([0,.6,0]),.5,layer=2,seg=10,solid=False)
    hook(t)
    if name: hull.mark(name,t)
def hook(t): t=A(t,float); hull.ring(t,(1,0,0),.62,.16,.2,seg=16,layer=6,tint=9,solid=False); rod(hull,t+A([0,.55,0]),t+A([0,1.2,0]),.12); turn(hull,t,(1,0,0),[(0,-.12),(.26,-.12),(.3,0),(.26,.12),(0,.12)],seg=10,mat='glow')
M=hull.mark
davit((-19.4,2.2,11.0),(-21.8,6.2,8.5),'anchor_left')
for nm,t in (('anchor_belly1',(5.4,-8.2,-9.2)),('anchor_belly2',(-9.6,-7.4,-.2))): 
    links(hull,(t[0],-4.6,t[2]),(t[0],t[1]+1.1,t[2]),0.81); hook(t); M(nm,t)
davit((9.6,F0-.3,10.4),(12.6,27.6,12.8),None) if False else None
bar(hull,(8.2,F1+.2,-3.6),(12.2,F1+2.0,-5.4),.45,layer=2); hook((12.2,F1+.7,-5.4)); M('anchor_tower',(12.2,F1+.7,-5.4))
bar(hull,(0,MT-1.2,MZ+.6),(0,MT-1.2,MZ-1.4),.1,layer=2) if False else None
for s in (-1,1): bar(hull,(s*8.2,F2-1.4,TZ-8.6),(s*8.9,F2-.2,TZ-11.6),.4,layer=2); hook((s*8.9,F2-1.5,TZ-11.6))
M('anchor_top',(8.9,F2-1.5,TZ-11.6)); M('anchor_top2',(-8.9,F2-1.5,TZ-11.6))
bar(hull,(0,MT-1.0,MZ+8.6),(0,MT+.2,MZ+11.4),.4,layer=2); hook((0,MT-1.2,MZ+11.4)); M('anchor_mast',(0,MT-1.2,MZ+11.4))
# pennants of heather cloth and garlands from the tower to the mast, the horns and the rump
def garland(a,b,sag,n=9,flags=True):
    a=A(a,float);b=A(b,float); t=np.linspace(0,1,24)[:,None]; P=a*(1-t)+b*t; P[:,1]-=sag*4*(t*(1-t))[:,0]; hull.tube(P,.06,seg=4,layer=5); d=unit((b-a)*A([1,0,1])); 
    for i in range(1,n):
        q=A([np.interp(i/n,t[:,0],P[:,k]) for k in range(3)])
        if flags and i%4: prism(hull,[q-d*.55,q+d*.55,q+d*.1+A([0,-1.5,0])],np.cross(d,(0,1,0)),.05,layer=1,tint=(2,1,0)[i%3])
        else: bell(hull,q,.34,.75,seg=10,bands=False,clapper=False,tint=BR)
for s in (-1,1):
    garland((s*7.9,F2+3.0,TZ-7.9),(s*7.4,18.2,-33.0) if False else (s*2.1,FC+1.4,-27.3),2.0,n=22); garland((s*7.9,F2+6.5,TZ+7.9),(s*4.9,MT+.8,MZ+3),1.2,n=8); garland((s*5.0,MT-.6,MZ+8.8),(s*5.1,RC+1.1,32.0),3.0,n=20)
bar(hull,(18.2,1.6,7.0),(18.2,1.6,9.8),.4,.3)
# censers that breathe steam, on the balcony and the rump
for nm,p_ in (('jet_a',(-16.0,F0,11.6)),('jet_b',(4.0,RC,33.0)),('jet_c',(18.2,2.2,8.4))):
    p_=A(p_,float); turn(hull,p_-A([0,.8,0]),(0,1,0),[(0,-.6),(.5,-.4),(.9,.2),(.75,.8),(.45,1.1),(.55,1.35),(.3,1.4),(.28,1.0),(0,1.0)],seg=14,layer=6,tint=BR,solid=True); M(nm,p_+A([0,.6,0]),(0,0,-1),(0,1,0))
# the fleece, cut back beside the roads: a shingle that would lie over one is made narrower from that side, or left out
RS=[(A(r['p'],float),A(r['n'],float)) for r in ROADS.values() if r['on']=='hull']; cut=left=0
def over(P):
    for p,n in RS:
        i=int(np.argmin(((p-P)**2).sum(1))); t=unit(p[min(i+1,len(p)-1)]-p[max(i-1,0)]); v=P-p[i]
        if abs(v@t)<1.6 and abs(v@np.cross(t,n[i]))<2.95 and -.4<v@n[i]<3.4: return True
    return False
def laid(at,N,dn,w,l,**kw):
    """a shingle that carries Burr: solid from its face right down into the body, so there is no slit to slip into, and a small slope off its lower edge"""
    scale(hull,at,N,dn,w,l,**kw); n=unit(N); d=unit(A(dn,float)-n*(A(dn,float)@n)); s=np.cross(n,d); L=kw['lift']; pt=kw['point']; f=lambda x,y,u=0.: A(at,float)+s*x*w+d*y*l+n*(.05+L*y-u)
    O=[(-.5,0),(.5,0),(.5,1-pt),(.30,1-pt*.32),(0,1),(-.30,1-pt*.32),(-.5,1-pt)]; T=[f(*q) for q in O]; c=sum(T)/7; m=[f(x*.96,y+.36,L*1.36) for x,y in O[2:]]
    def tri(a,b,e,o): hull.solid([a,b,e] if np.cross(b-a,e-a)@o>0 else [a,e,b])
    for i in range(7): tri(c,T[i],T[(i+1)%7],n)
    for i in range(4): a,b,e,h=T[i+2],T[i+3],m[i+1],m[i]; o=n+d*.3; tri(a,b,e,o); tri(a,e,h,o)
    for (a,b),o in (((T[1],T[2]),s),((T[2],m[0]),s),((T[0],T[6]),-s),((T[6],m[4]),-s)): q=[a,b,b-n*1.5,a-n*1.5]; tri(q[0],q[1],q[2],o); tri(q[0],q[2],q[3],o)
for at,N,dn,w,l,kw in FLEECE:
    n_=unit(N); d_=unit(A(dn,float)-n_*(A(dn,float)@n_)); s_=np.cross(n_,d_); xs=np.linspace(-.5,.5,13)
    ok=[not any(over(at+s_*x*w+d_*y*l+n_*(.2+kw['lift']*y)) for y in (0,.35,.7,1)) for x in xs]
    if all(ok): laid(at,N,dn,w,l,**kw); continue
    best=(0,0); i=0                                                           # the longest free stretch
    while i<13:
        if ok[i]:
            j=i
            while j<12 and ok[j+1]: j+=1
            if j-i>best[1]-best[0]: best=(i,j)
            i=j
        i+=1
    a_,b_=xs[best[0]],xs[best[1]]
    if (b_-a_)*w<.55: left+=1; continue
    cut+=1; laid(at+s_*(a_+b_)/2*w,N,dn,(b_-a_)*w,l,**kw)
print('fleece: %d cut, %d left out of %d'%(cut,left,len(FLEECE)))
# --- marks ------------------------------------------------------------------------------------------
for i,h in enumerate(HIPS): M(f'hip{i}',h,(np.sign(h[0]),0,0))
lx=HE[-1]; M('clamp_a',(lx[0]-.4,lx[1]-.08,lx[2]+5.6),(0,0,1)); M('clamp_b',(0,F2+.1,TZ-1.5),(0,0,-1)); M('clamp_c',P3+A([-2.2,.02,.6]),(-1,0,0))
M('gate',(0,F0+.0,-4.35),(0,0,1)); M('heart',(0,F0+1.85,TZ),(0,0,-1)); M('drip',(0,-6.4,-3)); M('ears',(0,12,-48)); M('sun',SUN,(0,0,-1))
M('perch_left',(-18.1,2.2,-3.4),(0,0,-1)); M('perch_right',(18.1,2.2,-3.4),(1,0,0)); M('perch_brow',(0,HT+.02,-42.0),(0,0,-1)); M('perch_nave',(0,F0+.02,-7.2),(0,0,1)); M('perch_west',(-13.6,F0+.02,.2),(0,0,1)); M('perch_bells',(-6.6,F1+.02,TZ-4.4),(0,0,1)); M('perch_nest',(3.6,MT-.28,MZ+3.2),(0,0,-1)); M('perch_rump',(0,RC+.02,28.6),(0,0,-1)); M('perch_belly',P1+A([.4,.02,0]),(-.3,0,-1)); M('perch_front',(0,FC+.1,-14.6),(0,0,1))
rx=HE[1]
for i,p_ in enumerate([(0,HT+.6,-54.8),(0,F0+.6,TZ+4.6),(rx[0]+.4,rx[1]+.5,rx[2]+6.4),(0,MT+.35,MZ+7.6),(3.6,RC+.6,30.8),(P2[0],P2[1]+.62,P2[2]),(10.8,F0+.6,9.2),(-18.1,2.8,16.2)]): M(f'spark_{i}',p_)
def onroad(name,road,f):
    r=ROADS[road]; i=int(f*(len(r['p'])-2)); p_=A(r['p'][i]); M(name,p_,unit(A(r['p'][i+1])-p_),r['n'][i])
for nm,r,f in (('mite_a','saddle_front',.36),('mite_b','horn_right',.45),('mite_c','saddle_rear',.62),('mite_d','horn_left',.6),('mite_e','under',.55)): onroad(nm,r,f)
# --- legs: fleece above, brass below, and bells for feet ------------------------------------------------
def fleece(p,L,r=2.4):
    secs=[]; zs=np.linspace(-2.4,-(L-4.2),12)
    for z in zs:
        t=(-z)/L; b=math.sin(min(1,max(0,(t-.02)/.9))*np.pi)**.6; hw=2.45+.55*b; lo=-(1.9+1.7*b*(1-.45*t)); secs.append([(-2.5,r-.5,z),(-hw,.4,z),(-hw*.93,lo*.5,z),(-hw*.55,lo*.9,z),(0,lo,z),(hw*.55,lo*.9,z),(hw*.93,lo*.5,z),(hw,.4,z),(2.5,r-.5,z)])
    p.loft(secs,layer=2,panels=False); S=A(secs)
    for i in range(1,len(zs)+0):
        m=S[i-1]; m2=S[i]
        for j in range(0,8):
            a,b=m[j],m[j+1]; c=(a+b)/2; nm=unit(np.cross(b-a,m2[j]-a)); nm=nm if nm@(c-m.mean(0))>0 else -nm; w=np.linalg.norm(b-a)
            if w<.5: continue
            for q in ((.5,) if w<2.2 else (.25,.75)): scale(p,a*(1-q)+b*q+nm*.05+A([0,0,.35]),nm,(0,0,-1),w*(1 if w<2.2 else .5)*1.16,(zs[0]-zs[1])*1.62,th=.16,lift=.42,layer=1 if (i%4==2) else 0,tint=1 if i%4==2 else (2 if i%4==0 and j%2 else 0),point=.45)
    return p
thigh=fleece(limb_core('thigh',32,seed=5,cap=0,captint=1,axletint=BR),32)
for sx in (-1,1): sun(thigh,(sx*3.75,0,-32),(sx,0,0),2.5,rays=16,tint=BR,raytint=BR,th=.3,face=False,ring=False)
shin=limb_core('shin',38,seed=6,drum=False,tongue=True)
SZ=np.linspace(-2.2,-35.6,11); shin.loft([[(-hw,1.85,z),(-hw*1.02,.2,z),(-hw*.66,lo,z),(hw*.66,lo,z),(hw*1.02,.2,z),(hw,1.85,z)] for z in SZ for t in [(-z-2.2)/33.4] for hw in [2.45*(1-.22*t)] for lo in [-(2.2-.7*t+.7*math.sin(t*np.pi)*(1-t))]],layer=0,tint=0,tints=(0,0,1),lift=.26,gap=.1,skip=.0,var=(0,0,1),split=.3)
for z in (-6,-13,-20,-27): t=(-z-2.2)/33.4; hw=2.45*(1-.22*t)+.42; [shin.box((sx*hw,.1,z),(.3,3.4,.7),layer=6,tint=BR,bevel=.08,solid=False) for sx in (-1,1)]; shin.box((0,-(2.75-.5*t),z),(2*hw,.5,.7),layer=6,tint=BR,bevel=.08,solid=False)
for i,z in enumerate((-30.0,-31.9,-33.8)):                                 # feathering above the hoof
    for a in np.linspace(-150,-30,6): v=math.radians(a); d=A([math.cos(v),math.sin(v),0]); scale(shin,A([d[0]*2.2,.3+d[1]*1.9,z]),d,(0,0,-1),1.35,2.6,th=.14,lift=.55,layer=0,tint=(0,1,0)[i],point=.45,back=True)
for sx in (-1,1):
    for k in range(3): links(shin,(sx*2.5,-1.7,-9.5-7*k),(sx*2.5,-1.7,-14.5-7*k),.8,sag=1.0); bell(shin,(sx*2.5,-2.8,-12-7*k),.42,.9,seg=10,bands=False,clapper=False,tint=BR,axis=(0,-.5,-1))
foot_=Part('foot',seed=7)
turn(foot_,(0,-3.2,0),(0,1,0),[(0,0),(4.1,0),(4.5,.12),(4.62,.42),(4.45,.8),(4.0,1.25),(3.55,1.75),(3.2,2.3),(2.95,2.85),(2.6,3.25),(2.0,3.5),(1.0,3.6),(0,3.6)],seg=36,layer=6,tint=BR,solid=True)
for y,r in ((.42,4.72),(1.35,4.02),(2.75,3.1)): foot_.ring((0,-3.2+y,0),(0,1,0),r,.3,.26,seg=36,layer=6,tint=9,solid=False,bevel=.06)
for i in range(12): a=2*np.pi*i/12; d=A([math.cos(a),0,math.sin(a)]); turn(foot_,d*3.62+A([0,-1.55,0]),unit(d+A([0,.75,0])),[(0,0),(.3,0),(.22,.18),(0,.24)],seg=8,layer=6,tint=9)
for s in (-1,1): foot_.box((s*1.5,-2.75,-3.9),(2.5,.95,2.6),R=rot((0,1,0),-s*12),layer=2,bevel=.3,taper=(.8,.7)); ram(foot_,(s*1.6,.1,-1.4),(s*1.7,-2.2,-3.7),.28)
turn(foot_,(0,.2,0),(0,1,0),[(0,0),(1.9,0),(1.8,.5),(1.2,1.1),(0,1.25)],seg=20,layer=2)
cx=coxa('coxa',tint=1); [sun(cx,(sx*4.18,0,0),(sx,0,0),2.7,rays=16,tint=BR,raytint=BR,th=.3,face=False,ring=False) for sx in (-1,1)]
parts=[hull,cx,thigh,shin,foot_,tongue('tongue',tint=1),disc]+bells
SP['sundisc']=dict(p=[float(x) for x in SUN],axis=[1,0,0],amp=.12,freq=.35)
ROUTES=dict(
  up=[[-18.1,2.4,-3.4],['hop',[-18.1,2.2,-7.6]],['walk',[-18.6,2.2,-9.4]],['walk',[-16.6,2.2,-11.6]],['walk',[-16.4,2.5,-16]],['back','saddle_front']],
  a=[[0,FC+.3,-19],['walk',[0,FC,-23]],['hop',[0,FC,-26]],['walk',[0,FC,-29]],['hop',[0,FC,-32]],['walk',[0,FC,-33.8]],['hop',[0,FC,-36.6]],['walk',[0,HT,-41]],['walk',[-1.6,HT,-51]],['walk',[-4.6,HT,-54.4]],['walk',[-5.0,HT,-53.0]],['road','horn_left'],['walk',[lx[0],lx[1],lx[2]+4]]],
  a_right=[[4.6,HT+.3,-55.0],['walk',[5.0,HT,-53.0]],['road','horn_right'],['walk',[rx[0],rx[1],rx[2]+4]]],
  b=[[0,F0+.3,-7.2],['walk',[-9.0,F0,-4.8]],['walk',[-11.6,F0,-1.4]],['walk',[-15.4,F0,3.2]],['road','tower_west'],['walk',[-6.2,F1,TZ+4.6]],['walk',[-1.6,F1,TZ+6.2]],['road','mast'],['walk',[3.6,MT-.3,MZ+4.0]],['walk',[3.6,MT-.3,MZ+1.8]],['hop',[2.4,F2,TZ+4]],['walk',[0,F2,TZ+1.5]]],
  c=[[18.1,2.4,-3.4],['hop',[18.1,2.2,1.6]],['road','under'],['walk',P1.tolist()],['walk',(P1+A([-1.2,0,-2.6])).tolist()],['line','anchor_belly1'],['hop',P2.tolist()],['walk',(P2+A([-1.6,0,.8])).tolist()],['line','anchor_belly2'],['hop',(P3+A([1.8,0,-.6])).tolist()]],
  c_out=[(P3+A([1.8,.2,-.6])).tolist(),['walk',(P3+A([1.2,0,2.6])).tolist()],['walk',(P3+A([-1.4,0,3.9])).tolist()],['line','anchor_left'],['hop',[-18.1,2.2,5.8]]],
  back=[[0,RC+.3,28.6],['walk',[-4.4,RC-.6,25]],['walk',[-8.4,15.2,23.0]],['hop',[-10.4,15.9,20.4]],['hop',[-10.4,16.8,18.1]],['hop',[-10.4,17.8,15.5]],['hop',[-10.4,18.7,12.9]],['hop',[-10.6,F0,9.4]]])
if __name__=='__main__':
    finish(OUT,parts,dict(thigh=32,shin=38,ankle=3.2,r=2.4,curl=5.0,hips=HIPS,spin=SP,routes=ROUTES,
        paints=['e6d5a6','b9551c','7d5a8c','cf9c3c','4a3527','cdb88d','3d5560','efe4c6'],lamps='ffb648',
        walk=dict(stand=42,rest=24,reach=22,rest_reach=37,stride=21,swing=.34,lift=8,speed=5.2,splay=1.12,offs=[0,.5,.77,.27])))
