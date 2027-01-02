"""WIDOW, the last of the five: three thin legs, a black drum, a crown that never stops turning, a comb and a veil of chains.
Polar measure: pol(r,y,a), a in degrees from the front (-z) towards +x. The legs stand at 0, 120 and 240."""
from ornaments import *
OUT=__file__.rsplit('/',1)[0]+'/../game/assets/models/widow.glb'
SV,PS,BL=8+2,8+7,8+4             # silver, pale silver, blue steel (bright metal in paint 2, 7 and 4)
WD=8+5                           # planks: grey-blue
LEGS=(0,120,240); HR=16.
def pol(r,y,a): a=math.radians(a); return A([r*math.sin(a),y,-r*math.cos(a)])
def way(a): return pol(1,0,a)
def side(a): return pol(1,0,a+90)
def rad(a): return np.stack([side(a),A([0,1.,0]),-way(a)],1)          # x: round, y: up, z: inward
HIPS=[tuple(pol(HR,0,a).round(4)) for a in LEGS]
hull=Part('hull',seed=11); crown=Part('crown',seed=12); g=np.random.default_rng(5)
def rbox(p,r,y,a,sz,**k): p.box(pol(r,y,a),sz,R=rad(a),**k)
def rev(prof,rads,a,n0=(0,1),phi=None,step=.5,last=None):
    """a road up, over or under a round body: a path (radius, height) with true arcs, at the angle a"""
    P,N=bend([(r,y,0) for r,y in prof],rads,(*n0,0),step=4.4); 
    if last: P[-1,1]+=last
    f=lambda q,i: pol(q[0],q[1],a if phi is None else a+phi(i/(len(P)-1)))
    return A([f(q,i) for i,q in enumerate(P)]),A([f(q,i) for i,q in enumerate(N)])
def deck(p,r0,r1,y,a0,a1,board=1.15,th=.24,layer=5,tint=WD,solid=True,gap=.10,off=(0,0)):
    """boards laid like the slats of a fan"""
    n=max(1,int(round(math.radians(a1-a0)*r1/board))); O=A([off[0],0,off[1]]); 
    for i in range(n):
        u,v=a0+(a1-a0)*i/n,a0+(a1-a0)*(i+1)/n; g1=math.degrees(gap/2/r1); g0=math.degrees(gap/2/max(r0,.6)); yy=y-.03*(i%3==1)
        prism(p,[O+pol(r0,yy,u+g0),O+pol(r1,yy,u+g1),O+pol(r1,yy,v-g1),O+pol(r0,yy,v-g0)],(0,1,0),th,layer=layer,tint=tint,back=True)
    if solid:
        m=max(1,int((a1-a0)/9))
        for i in range(m): u,v=a0+(a1-a0)*i/m,a0+(a1-a0)*(i+1)/m; _hull_box(p,[O+pol(r,h,q) for q in (u,v) for r in (r0,r1) for h in (y-th,y)])
from ornaments import _hull_box,_solid_lathe
def hoop(p,prof,seg=90,layer=0,tint=0,solid=True,at=(0,0,0),**k):
    turn(p,at,(0,1,0),prof,seg=seg,layer=layer,tint=tint,**k)
    if solid: _solid_lathe(p,A(at,float),look((0,1,0)),A(prof,float),min(seg,72))
def spike(p,b,ax,r,h,layer=3,tint=SV,seg=6,sharp=20):
    """a needle: collar, long taper, hair-thin end"""
    turn(p,b,ax,[(0,0),(r*1.5,0),(r*1.55,.10*r),(r*1.1,.5*r),(r,.8*r),(r*.72,h*.35),(r*.34,h*.72),(0,h)],seg=seg,layer=layer,tint=tint,sharp=sharp)
def lancet(p,c,R,w,h,frame=PS,depth=.5,mull=2):
    """a tall pointed window of ice light; R: x along the wall, y up, z out"""
    c=A(c,float); a=[(-w/2,-h/2),(w/2,-h/2),(w/2,h*.22),(w*.30,h*.39),(0,h/2),(-w*.30,h*.39),(-w/2,h*.22)]; f=lambda x,y,z=0.: c+R@A([x,y,z])
    P=[f(x,y,.06) for x,y in a]; T=[]
    for i in range(1,6): T+=[P[0],P[i],P[i+1]]
    n=R[:,2]; T=T if np.cross(T[1]-T[0],T[2]-T[0])@n>0 else [T[k+j] for k in range(0,len(T),3) for j in (0,2,1)]; p.tris(T,[n]*len(T),mat='glow')
    for i in range(7): bar(p,f(*a[i],depth*.35),f(*a[(i+1)%7],depth*.35),.24,depth,layer=6,tint=frame,up=n)
    for k in range(1,mull+1): x=-w/2+w*k/(mull+1); bar(p,f(x,-h/2,.16),f(x,h*.33,.16),.09,.14,layer=2,up=n)
    for y in (-h*.22,h*.05): bar(p,f(-w/2,y,.16),f(w/2,y,.16),.09,.14,layer=2,up=n)
# ================================================================ the body
DR=9.0; TY=13.5; COL=2.4
hoop(hull,[(DR-.3,1.6),(DR-.3,3.4),(DR-.55,3.9),(DR-.55,10.4),(DR-.2,11.4),(DR-.05,11.9),(DR-.9,TY-.02),(0,TY-.02)],seg=72,layer=0,tint=0,sharp=25)
for y,r,t in ((3.55,DR-.40,SV),(10.55,DR-.45,SV),(2.35,DR-.15,BL)):
    turn(hull,(0,y,0),(0,1,0),[(r-.2,-.24),(r+.16,-.12),(r+.20,.06),(r-.2,.26)],seg=60,layer=6,tint=t)
def near(a,b): return abs((a-b+180)%360-180)
for a in range(0,360,12):                                                       # slender shafts all round, a window in every other bay
    if min(near(a,q) for q in LEGS)<17: continue
    b=pol(DR-.55,3.9,a); turn(hull,b,(0,1,0),[(.42,0),(.42,.2),(.22,.5),(.20,5.6),(.30,6.0),(.44,6.35),(.44,6.6)],seg=8,layer=3,tint=SV if a%24 else BL)
for q in LEGS:
    for d in (24+6,60,90): lancet(hull,pol(DR-.50,7.2,q+d),rad(q+d)*A([1,1,-1])@np.diag([-1.,1,1]),1.35,5.0)
# --- the deck round its foot
hoop(hull,[(DR-1,2.18),(14.0,2.18),(14.75,1.65),(15.0,.5),(14.8,-.8),(14.0,-1.7),(12,-1.95),(6,-2.1)][::-1],seg=72,layer=1,tint=1,sharp=30)
turn(hull,(0,.45,0),(0,1,0),[(14.7,-.3),(15.24,-.18),(15.28,.14),(14.7,.3)],seg=72,layer=6,tint=SV)
for a in range(0,360,6):
    if min(near(a,q) for q in LEGS)<24 or near(a,60)<13: continue
    u=way(a); prism(hull,[pol(14.6,-1.3,a-2.7),pol(14.6,-1.3,a+2.7),pol(14.5,-2.9,a+2.5),pol(14.2,-4.4-(a%12==0)*1.3,a),pol(14.5,-2.9,a-2.5)],u,.14,layer=3,tint=SV if a%12 else BL,back=True)
    if a%12==0: rod(hull,pol(14.2,-5.5,a),pol(14.2,-6.6,a),.05,3); turn(hull,pol(14.2,-7.3,a),(0,1,0),[(0,0),(.2,.3),(.12,.6),(0,.8)],seg=5,mat='glow')
deck(hull,DR-.4,13.85,2.215,0,360,board=1.2,th=.12,solid=False)      # boards on the old drum, a coat of them: Burr stands on the drum
for q in LEGS:                                                                  # the three shoulders
    R=rad(q); f=lambda x,y,r: pol(r,y,q)+side(q)*x
    hull.box(f(0,1.76,13.2),(11.4,.8,4.8),R=R,layer=0,tint=0,bevel=.2); hull.box(f(0,-.6,12.6),(9.4,4.0,5.4),R=R,layer=0,tint=1,bevel=.8)
    turn(hull,pol(HR,-5.6,q),(0,1,0),[(0,-2.6),(.12,-2.2),(.5,-1.2),(1.3,-.2),(2.3,.6),(3.1,1.3),(3.3,1.9),(3.1,2.2),(0,2.2)],seg=26,layer=3,tint=BL,solid=True); turn(hull,pol(HR,-3.8,q),(0,1,0),[(3.1,-.2),(3.5,-.1),(3.5,.15),(3.1,.3)],seg=26,layer=6,tint=SV); hull.cyl(pol(HR,-4.2,q),pol(HR,.4,q),1.7,layer=2,seg=16,bevel=.1); hull.box(f(0,-3.0,13.0),(5.0,2.2,5.6),R=R,layer=0,tint=1,bevel=.5)
    turn(hull,pol(HR,-8.6,q),(0,1,0),[(0,-.6),(.35,-.1),(.4,.4),(0,1.0)],seg=8,mat='glow')
    for s in (-1,1):
        hull.box(f(s*5.4,2.85,14.2),(.5,1.5,3.6),R=R,layer=0,tint=0,bevel=.12); hull.box(f(s*5.4,3.68,14.2),(.8,.2,3.8),R=R,layer=6,tint=SV,bevel=.06)
        for r in (12.6,16.0): hull.box(f(s*5.4,3.0,r),(.95,1.9,.95),R=R,layer=3,tint=BL,bevel=.12); spike(hull,f(s*5.4,3.95,r),(0,1,0),.36,4.6 if r>15 else 3.0)
        for r in (14.3,): prism(hull,[f(s*5.68,y,r+x) for x,y in ((-.8,2.3),(.8,2.3),(.8,2.9),(0,3.5),(-.8,2.9))],side(q)*s,.06,layer=6,tint=PS,back=False)
        ram(hull,f(s*3.6,-4.4,10.5),f(s*3.6,-1.8,15.4),.34)
        wedge(hull,f(s*2.3,2.54,12.1),f(s*2.3,2.54,9.9),side(q)*s*1.4,.38)
    P,N=rev([(12.3,2.55),(DR+.5,2.55),(DR+.5,TY+.25),(5.0,TY+.25)],[2.7,2.1],q,last=-.14); lay(hull,'wall%d'%(q//120),P,N,legs=0)
    for y in (5.0,7.4,9.8): rbox(hull,DR-.1,y,q,(4.9,.4,.9),layer=2,solid=False,lite=True)
# --- the terrace, the column and its stools
for i,q in enumerate(LEGS):
    deck(hull,COL+.3,10.3,TY+.06,q+17,q+103); rail(hull,[pol(10.1,TY+.06,a) for a in range(q+18,q+103,6)],layer=6,tint=SV,every=2.6)
    for a in range(q+24,q+100,12): bar(hull,pol(8.4,11.0,a),pol(10.0,TY-.3,a),.26,.4,layer=2)
turn(hull,(0,TY,0),(0,1,0),[(3.3,0),(3.3,.3),(COL+.25,.7),(COL,1.3),(COL,8.6),(COL+.2,9.2),(COL+.9,10.2),(4.6,11.2),(7.4,12.3),(9.2,12.9),(9.5,13.1),(9.5,13.46),(0,13.46)],seg=36,layer=0,tint=0,sharp=30)
_solid_lathe(hull,A([0,TY,0]),look((0,1,0)),A([(3.3,0),(3.3,.3),(COL,1.3),(COL,8.6),(COL+.9,10.2),(4.6,11.2),(9.2,12.9),(9.5,13.4),(0,13.4)],float),24)
for a in range(0,360,30): q=smooth([pol(COL+.1,TY+1.3,a),pol(COL+.1,TY+8.6,a),pol(COL+1.0,TY+10.2,a),pol(4.75,TY+11.25,a),pol(9.4,TY+12.95,a)],12); hull.tube(q,.13,seg=5,layer=3,tint=SV)
turn(hull,(0,26.75,0),(0,1,0),[(9.3,-.3),(9.8,-.2),(9.84,.1),(9.4,.3)],seg=48,layer=6,tint=SV)
ST=[]
for q in (60,180,300):                                                          # two stools, for whoever wants to catch a passing spoke
    for r,y,a in ((7.2,TY+1.75,q-14),(6.6,TY+3.3,q+10)):
        b=pol(r,TY,a); turn(hull,b,(0,1,0),[(.9,0),(.95,.2),(.42,.5),(.34,(y-TY)*.6),(.7,y-TY-.55),(1.5,y-TY-.28),(1.62,y-TY-.1),(1.55,y-TY),(0,y-TY)],seg=20,layer=3,tint=BL,solid=True); turn(hull,b+A([0,y-TY-.12,0]),(0,1,0),[(1.5,-.1),(1.7,-.04),(1.7,.05),(1.5,.09)],seg=20,layer=6,tint=PS); ST.append(b+A([0,y-TY,0]))
# --- the heart's platform: a small observatory, one eye
PY=27.0; DZ=1.8; RW=6.2; N_=14; dv=lambda r,y,a: pol(r,y,a)+A([0,0,DZ])
deck(hull,0.02,9.6,PY,0,360,board=1.3,solid=False); hull.cyl((0,PY-.4,0),(0,PY-.07,0),9.6,seg=40,layer=2,bevel=.01); _solid_lathe(hull,A([0,PY-.3,0]),look((0,1,0)),A([(9.6,0),(9.6,.29),(0,.29)],float),36)
W=360/N_
for k in range(N_):
    a=(k+.5)*W
    if near(a,0)<W: continue
    rc=RW*math.cos(math.radians(W/2)); w=2*RW*math.sin(math.radians(W/2)); R=rad(a)
    hull.box(dv(rc,PY+2.8,a),(w+.1,5.6,.45),R=R,layer=0,tint=0,bevel=.06)
    if k%2: lancet(hull,dv(rc+.22,PY+2.9,a),rad(a)*A([1,1,-1])@np.diag([-1.,1,1]),1.15,3.9,mull=1)
    else: hull.box(dv(rc+.27,PY+2.7,a),(1.6,3.8,.14),R=R,layer=3,tint=BL,bevel=.05,solid=False); turn(hull,dv(rc+.33,PY+3.3,a),way(a),[(0,0),(.55,0),(.55,.1),(.3,.16),(0,.3)],seg=10,layer=6,tint=PS)
for k in range(N_+1):                                                           # corner shafts, ribs of the dome
    a=k*W
    if near(a,0)<W*.5: continue
    turn(hull,dv(RW+.05,PY,a),(0,1,0),[(.5,0),(.5,.3),(.24,.6),(.22,4.7),(.42,5.2),(.48,5.6),(0,5.7)],seg=8,layer=3,tint=SV)
    if k<N_: hull.tube([dv(RW*1.02*math.cos(t),PY+5.7+RW*.95*math.sin(t),a) for t in np.linspace(0,1.42,9)],.13,seg=5,layer=6,tint=PS); spike(hull,dv(RW+.25,PY+5.8,a),(0,1,0),.22,2.0,seg=5)
for k in range(N_):
    for j in range(4):
        t0,t1=j*.355,(j+1)*.355; f=lambda t,a: dv(RW*math.cos(t),PY+5.6+RW*.95*math.sin(t),a); a0,a1=k*W+.8,(k+1)*W-.8
        if k in (0,N_-1) and j<3: a0,a1=(a0+9.,a1) if k==0 else (a0,a1-9.)
        P=[f(t0,a0),f(t0,a1),f(t1,a1),f(t1,a0)]; c=sum(P)/4; prism(hull,P,c-A([0,PY+5.6,DZ]),.18,layer=0,tint=(0,1,0,3)[(k+j)%4],solid=j<3)
turn(hull,(0,PY+5.6,DZ),(0,1,0),[(RW-.3,-.1),(RW+.55,0),(RW+.6,.2),(RW-.1,.4)],seg=56,layer=6,tint=SV)
eye=lambda t,x: (lambda q: q)(dv((RW+.12)*math.cos(t),PY+5.6+(RW+.12)*.95*math.sin(t),math.degrees(x/(RW*math.cos(t)))))      # the eye: a long slit over the brow of the dome
ts=np.linspace(.08,1.13,13); wd=[.95*math.sin(np.pi*min(1,max(0,(t-.02)/1.17)))**.7 for t in ts]
T=[];NN=[]
for i in range(12):
    q=[eye(ts[i],-wd[i]),eye(ts[i],wd[i]),eye(ts[i+1],wd[i+1]),eye(ts[i+1],-wd[i+1])]; n=unit(sum(q)/4-A([0,PY+5.6,DZ])); t=[q[0],q[1],q[2],q[0],q[2],q[3]]; t=t if np.cross(t[1]-t[0],t[2]-t[0])@n>0 else [q[0],q[2],q[1],q[0],q[3],q[2]]; T+=t; NN+=[n]*6
hull.tris(T,NN,mat='glow')
for s in (-1,1): hull.tube([eye(t,s*(w+.12))+way(0)*.1 for t,w in zip(ts,wd)],.2,seg=6,layer=6,tint=PS); hull.tube([eye(t,s*(w+.75))+way(0)*.05 for t,w in zip(ts[:-1],wd)],.12,seg=5,layer=3,tint=BL)
hull.tube([eye(t,0)+way(0)*.12 for t in ts],.17,seg=5,layer=2)
top=A([0,PY+5.6+RW*.95,DZ]); turn(hull,top-A([0,.5,0]),(0,1,0),[(1.5,0),(1.4,.5),(.6,.9),(.5,1.3),(.8,1.7),(.3,2.1),(0,2.2)],seg=16,layer=6,tint=SV)      # the armillary
for ax,r in (((0,1,.35),2.1),((1,.2,0),1.85),((.3,.2,1),1.6)): hull.ring(top+A([0,3.7,0]),ax,r,.12,.18,seg=26,layer=6,tint=PS,solid=False,bevel=.03)
turn(hull,top+A([0,3.0,0]),(0,1,0),[(0,0),(.5,.25),(.7,.7),(.5,1.15),(0,1.4)],seg=12,mat='glow'); spike(hull,top+A([0,4.4,0]),(0,1,0),.3,9.0)
turn(hull,(0,PY,DZ),(0,1,0),[(2.3,0),(2.3,.18),(1.9,.3),(1.8,.55),(.7,.7),(.5,.95),(.9,1.0),(1.0,1.12),(0,1.12)],seg=28,layer=3,tint=BL,solid=True); turn(hull,(0,PY+.3,DZ),(0,1,0),[(1.8,0),(2.05,.04),(2.05,.14),(1.8,.2)],seg=28,layer=6,tint=PS)
for a in range(8): v=pol(5.35,PY,a*45+22.5)+A([0,0,DZ]); hull.tube(smooth([v,v+A([0,3.8,0]),dv(4.2,PY+7.6,a*45+22.5),dv(.6,PY+10.6,a*45+22.5)],9),.14,seg=5,layer=6,tint=SV)
# no railing here: the gangways of the crown land all along this edge as it turns
# --- below: the lantern belly, its road, and the flat glass of its floor
BY=-13.2; BR_=7.5
hoop(hull,[(6.5,-2.0),(BR_-.1,-2.6),(BR_,-3.4),(BR_,-10.6),(BR_-.6,-12.2),(BR_-1.9,BY),(0,BY)][::-1],seg=60,layer=0,tint=3,sharp=30)
for a in range(0,360,15):
    if near(a,60)<20: continue
    hull.tube([pol(BR_+.1,-2.4,a),pol(BR_+.12,-10.6,a),pol(BR_-.45,-12.3,a),pol(BR_-1.9,BY-.1,a)],.16,seg=5,layer=3,tint=SV)
for a in range(0,360,30):
    if near(a+7.5,60)<24 or min(near(a+7.5,q) for q in (0,180,300))<20: continue
    lancet(hull,pol(BR_+.02,-6.9,a+7.5),rad(a+7.5)*A([1,1,-1])@np.diag([-1.,1,1]),1.25,6.0,frame=BL,mull=1)
for q in (0,180,300):                                                           # the mark on a widow's belly
    f=lambda x,y,z=0.: pol(BR_*1.0+z,y,q+math.degrees(x/BR_))
    for sg in (-1,1):
        T=[f(0,-6.9,.12),f(sg*0-1.9,-6.9+sg*3.0,.12),f(0,-6.9+sg*3.0,.12),f(1.9,-6.9+sg*3.0,.12)]; n=way(q)
        for t in ((T[0],T[1],T[2]),(T[0],T[2],T[3])): t=t if np.cross(t[1]-t[0],t[2]-t[0])@n>0 else (t[0],t[2],t[1]); hull.tris(list(t),[n]*3,mat='glow')
        for u,v in (((0,-6.9),(-2.0,-6.9+sg*3.15)),((0,-6.9),(2.0,-6.9+sg*3.15)),((-2.05,-6.9+sg*3.15),(0,-6.9+sg*3.35)),((2.05,-6.9+sg*3.15),(0,-6.9+sg*3.35))): bar(hull,f(*u,.2),f(*v,.2),.3,.4,layer=6,tint=PS,up=n)
        for w_ in (-.65,.65): bar(hull,f(w_*.35,-6.9+sg*1.0,.2),f(w_*1.6,-6.9+sg*3.1,.2),.09,.14,layer=2,up=n)
    turn(hull,f(0,-6.9,.1),way(q),[(0,0),(.55,0),(.55,.25),(.3,.4),(0,.6)],seg=10,layer=6,tint=SV)
for y in (-3.0,-11.1): turn(hull,(0,y,0),(0,1,0),[(BR_-.2,-.25),(BR_+.32,-.12),(BR_+.32,.12),(BR_-.2,.25)],seg=60,layer=6,tint=SV)
P,N=rev([(10.0,2.30),(12.2,2.55),(15.42,2.55),(15.42,-2.35),(BR_+.42,-2.35),(BR_+.42,BY-.35),(3.7,BY-.35)],[6,2.2,2.2,2.7,2.4],60,last=0); lay(hull,'under',P,N)
for s in (-1,1): wedge(hull,pol(10.5,2.6,60)+side(60)*s*2.3,pol(13.0,2.54,60)+side(60)*s*2.3,side(60)*s*1.4,.4)
fl=[pol(r,BY-.35,60) for r in (3.7,1.2,-1.2,-3.8)]; fl=A([A([x*1.,y,z]) for x,y,z in fl]); hull.road(fl,A([0,-1.,0]),10.6,thick=.3); ROADS['floor']=dict(on='hull',p=[pol(r,BY-.35,60).round(3).tolist() for r in (3.7,2.8,1.9)],n=[[0,-1,0]]*3)      # as far as the clamp, which stands in the middle of it
for a in range(0,360,30):
    if near(a,60)>40: turn(hull,pol(BR_-.9,BY-.2,a),(0,-1,0),[(0,-.3),(.3,0),(.36,.6),(.1,2.0),(0,4.2)],seg=5,layer=3,tint=PS)
for a in (100,150,210,260,315,350): lamp(hull,pol(12.0,-5.4,a),.75,2.0,hang=2.0,tint=SV)
# ================================================================ the crown: it turns
R0,R1=21.55,25.45; Y0,Y1=18.4,26.5; BYY=20.7; SP_A=[k*72 for k in range(5)]
hoop(crown,[(R0,Y0),(R1,Y0),(R1,25.3),(24.5,Y1),(22.5,Y1),(R0,25.3),(R0,Y0)],seg=90,layer=0,tint=0,sharp=20)
for y,r0,r1 in ((Y0+.05,R0-.25,R1+.4),): turn(crown,(0,y,0),(0,1,0),[(R0,-.5),(r1-.5,-.55),(r1,-.3),(r1,.1),(R1,.3)],seg=90,layer=6,tint=SV); turn(crown,(0,y,0),(0,1,0),[(R0,.3),(r0,.1),(r0,-.3),(R0+.5,-.55)],seg=90,layer=6,tint=SV)
hoop(crown,[(2.6,17.3),(3.7,17.3),(4.1,17.9),(4.1,18.4),(3.8,18.96),(2.6,18.96)],seg=36,layer=3,tint=BL); turn(crown,(0,18.2,0),(0,1,0),[(4.0,-.2),(4.36,-.1),(4.36,.12),(4.0,.25)],seg=36,layer=6,tint=PS)
for k,a in enumerate(SP_A):
    y0,y1=19.0,21.5; A0,A1=pol(3.7,y0,a),pol(18.3,y1,a); planks(crown,A0,A1,3.6,th=.26,board=1.2,layer=5,tint=WD,beams=False)
    Rm=look(A1-A0); f=lambda u,x,y: A0+(A1-A0)*u+Rm@A([x,y,0])
    for s in (-1,1): bar(crown,f(0,s*1.85,-.24),f(1.0,s*1.85,-.24),.22,.5,layer=6,tint=SV); crown.tube([f(0,s*.5,-.9),f(.25,s*.6,-1.5),f(.6,s*.6,-1.5),f(1.0,s*.8,-1.2),pol(R0,Y0+.5,a)+side(a)*s*.8],.16,seg=5,layer=3,tint=BL)
    for u in (.12,.3,.48,.66,.84):
        for s in (-1,1): rod(crown,f(u,s*1.8,-.4),f(u,s*.6,-1.45),.08,4,3,SV); rod(crown,f(u,s*1.8,-.4),f(min(1,u+.18),s*.6,-1.42),.05,3,2)
    P,N=rev([(17.5,21.78),(R0-.35,21.78),(R0-.35,Y1+.48),(R1+.40,Y1+.48),(R1+.40,21.6 if k else 24.7)],[2.8,2.1,2.1],a); P[0,1]-=.2
    if k==0:                                                                    # this one leans into the bend by itself and runs half way round
        th=np.radians(np.linspace(0,90,24)); ye=P[-1,1]; rt=ye-BYY; X=np.degrees(rt*(1-np.cos(th))/(R1+.4)); Q=[(x,ye-rt*math.sin(t)) for x,t in zip(X,th)][1:]+[(x,BYY) for x in np.linspace(X[-1],167,34)[1:]]; print('   turn radius %.2f'%rt); P,N=join((P,N),(A([pol(R1+.4,y,x) for x,y in Q]),A([way(x) for x,y in Q])))
    lay(crown,f'cross{k}' if k else 'ride',P,N)
    crown.box(pol(19.3,21.2,a),(4.7,.5,3.9),R=rad(a),layer=2,bevel=.08)
    for s in (-1,1): crown.box(pol(20.4,21.0,a)+side(a)*s*2.0,(.4,2.4,2.4),R=rad(a),layer=3,tint=BL,bevel=.08,solid=False)
    for d,y in ((10.6,23.4),(15.6,25.05)):                                       # two steps up from the spoke to the walk
        for sg in (1,):
            c=pol(20.35,y,a+sg*d); turn(crown,c,(0,1,0),[(0,-1.6),(.3,-1.2),(.5,-.6),(1.25,-.3),(1.3,-.1),(1.22,0),(0,0)],seg=16,layer=3,tint=BL,solid=True); turn(crown,c-A([0,.12,0]),(0,1,0),[(1.2,-.1),(1.4,-.04),(1.4,.05),(1.2,.09)],seg=16,layer=6,tint=PS); bar(crown,c-A([0,.5,0]),pol(R0+.1,y-.9,a+sg*d),.5,.4,layer=2)
    # the top walk between this strip and the next, with its peak of needles
    deck(crown,21.7,25.55,Y1+.12,a+6.4,a+65.6)
    for d,h in ((13,5.5),(21.5,8.5),(36,15.0),(50.5,8.5),(59,5.5)):
        b=pol(22.4,Y1+.1,a+d); ax=unit(way(a+d)*.10+A([0,1,0])); r=.34+.024*h; spike(crown,b,ax,r,h,seg=8,tint=SV if d!=36 else PS); turn(crown,b+ax*(h*.30),ax,[(0,-.5),(r*1.25,-.3),(r*1.5,0),(r*1.25,.3),(0,.5)],seg=8,layer=6,tint=PS)
        if h>8: turn(crown,b+ax*(h*.46),ax,[(0,-.55),(.42*r/.5,-.1),(.42*r/.5,.25),(0,.8)],seg=6,mat='glow') if d==36 else None
    q=[(pol(22.45,Y1+y,a+d)) for d,y in ((13,3.0),(17,2.2),(21.5,4.6),(28.5,3.5),(36,8.0),(43.5,3.5),(50.5,4.6),(55,2.2),(59,3.0))]; crown.tube(smooth(q,30),.09,seg=4,layer=6,tint=PS); crown.tube(smooth([x+A([0,-.9,0]) for x in q],30),.05,seg=3,layer=6,tint=SV)
    # inner face: lancets of ice; outer face: studs
    for d in (15,25.5,36,46.5,57): lancet(crown,pol(R0-.02,22.1,a+d),rad(a+d),1.5,4.4,frame=SV,depth=.4,mull=1)
    for d in (20.2,30.7,41.3,51.8): turn(crown,pol(R0-.1,19.6,a+d),(0,1,0),[(.3,0),(.16,.4),(.15,4.6),(.32,5.1),(0,5.2)],seg=6,layer=3,tint=PS)
    for d in np.arange(9,64,4.5): turn(crown,pol(R1-.02,24.3,a+d),way(a+d),[(0,0),(.3,0),(.26,.12),(0,.3)],seg=6,layer=6,tint=PS)
    for d in (18,54): lamp(crown,pol(23.5,15.9,a+d),.62,1.8,hang=.6,tint=SV,seg=8)
    for d in (27,45): spike(crown,pol(23.5,Y0-.4,a+d),(0,-1,0),.26,2.6,seg=5)
    spike(crown,pol(23.5,Y0-.4,a+36),(0,-1,0),.45,5.0,seg=6)
GA=(30,174)
for a in GA:                                                                    # two gangways to the heart
    b0,b1=pol(21.9,Y1+.12,a),pol(9.75,PY+.05,a); planks(crown,b0,b1,2.5,th=.24,board=1.2,tint=WD,beams=False); Rm=look(b1-b0)
    for s in (-1,1):
        bar(crown,b0+Rm@A([s*1.3,-.25,0]),b1+Rm@A([s*1.3,-.25,0]),.18,.46,layer=6,tint=SV); q=smooth([b0+Rm@A([s*1.35,.1,0]),b0*.75+b1*.25+Rm@A([s*1.35,1.5,0]),b0*.35+b1*.65+Rm@A([s*1.35,1.2,0]),b1+Rm@A([s*1.35,.2,0])],14); crown.tube(q,.08,seg=6,layer=6,tint=PS); w_=lambda u: b0*(1-u)+b1*u+Rm@A([s*1.33,0,0]); crown.guard([w_(.06),w_(.97)],1.15); [turn(crown,x-A([0,.05,0]),(0,1,0),[(0,0),(.16,.02),(.2,.14),(0,.3)],seg=8,layer=6,tint=PS) for x in (q[0],q[-1])]
        for i in (3,6,9): rod(crown,q[i],A([q[i][0],27.0,q[i][2]]),.045,3)
        crown.tube(smooth([b0+Rm@A([s*.8,-4.4,0]),b0*.7+b1*.3+Rm@A([s*.7,-1.6,0]),b0*.35+b1*.65+Rm@A([s*.6,-.5,0])],8),.15,seg=5,layer=3,tint=BL)
CA=180
def ringroad(name,a0,a1,y,w=4.4,r=R1+.37,kerb=False):
    n=max(3,int(abs(a1-a0)/5.5)+1); t=np.linspace(a0,a1,n); lay(crown,name,[pol(r,y,q) for q in t],[way(q) for q in t],width=w,kerb=kerb)
ringroad('outer',5,-(CA-13),BYY); ringroad('seat',CA-13.05,CA+13.05,21.8,w=6.6)
for a in (CA-13.6,CA+13.6): rbox(crown,R1+.1,21.8,a,(.5,7.0,.5),layer=6,tint=PS,bevel=.08,solid=False)
for y in (18.3,25.3): crown.tube([pol(R1+.35,y,a) for a in np.linspace(CA-13.6,CA+13.6,9)],.2,seg=5,layer=6,tint=PS)
# ================================================================ the comb behind the crown, and its ledge
LY=26.5
deck(hull,27.45,33.0,LY,180-25,180+25,board=1.25); rail(hull,[pol(32.8,LY,a) for a in np.linspace(155.3,172.5,8)],layer=6,tint=SV); [rail(hull,[pol(32.8,LY,a) for a in q],layer=6,tint=SV) for q in ((187.5,189.9,192.3),(201.1,204.7))]      # open where the lift comes up
for s in (-1,1): rail(hull,[pol(r,LY,180+s*24.7) for r in (28.0,30.4,32.6)],layer=6,tint=SV)
for r in (28.2,32.2): hull.tube([pol(r,LY-.55,a) for a in np.linspace(155,205,12)],.24,seg=5,layer=3,tint=BL)
TIPS={}
for d,h,w in ((14,50,1.0),(25,43,.88),(37,35,.75)):
    for s in (-1,1):
        a=180+s*d; dr=0 if d<30 else .6
        c=smooth([pol(8.0,6.5,180+s*d*1.0),pol(15,7.0,a),pol(24,10.5,a),pol(31.0,17.5,a),pol(33.9+dr,25.5,a),pol(35.3+dr,(26+h)/2,a),pol(34.8+dr,h,a)],26); u=np.linspace(0,1,26); rr=w*(1-.9*np.clip((u-.45)/.55,0,1)**1.2); nn=np.repeat(side(a)[None],26,0)
        sweep(hull,c,nn,np.stack([rr*1.25,rr*.55],1),seg=8,layer=0,tint=0); hull.tube([x+unit(np.cross(side(a),np.gradient(c,axis=0)[i]))*rr[i]*1.25*(1) for i,x in enumerate(c)],.12,seg=4,layer=6,tint=PS); spike(hull,c[-1]-unit(c[-1]-c[-2])*.2,c[-1]-c[-2],.2,5.0,seg=5); TIPS[s*d]=c[-1]
        for t in (15,18,21): bar(hull,c[t],c[t]+side(a)*s*2.2+A([0,1.5,0]),.18,.3,layer=6,tint=SV) if d<30 else None
        if d<30: bar(hull,c[13],pol(29,LY-.6,a),.35,.5,layer=2); hull.solid([y for i in range(17,25) for y in (c[i]+side(a)*rr[i],c[i]-side(a)*rr[i],c[i+1])])
for s in (-1,1):                                                                # tracery between the teeth of the comb
    for (d0,d1,y) in ((14,25,38),(25,37,31)):
        P=[pol(35.0,y+3.2*math.sin(np.pi*t),180+s*(d0+(d1-d0)*t)) for t in np.linspace(0,1,9)]; hull.tube(P,.13,seg=4,layer=6,tint=PS); m=P[4]; hull.ring(m-A([0,1.7,0]),way(180),1.25,.14,.2,seg=18,layer=6,tint=SV,solid=False,bevel=.03); turn(hull,m-A([0,2.3,0]),(0,1,0),[(0,0),(.35,.4),(.2,.9),(0,1.3)],seg=6,mat='glow')
# --- the spire: a needle with a road wound once round it
SZ=36.0; SR=2.95; YT=55.0
b=pol(0,0,0)+A([0,0,SZ]); hoop(hull,[(0,9.0),(.3,12.),(1.1,17.),(2.1,21.5),(2.55,25.),(2.55,YT-1.2),(0,YT-1.2)][::1],seg=20,at=(0,0,SZ),layer=0,tint=0,sharp=25)
for y in (25.2,31.0,37.0,43.0,49.0): turn(hull,(0,y,SZ),(0,1,0),[(2.5,-.16),(2.63,-.1),(2.63,.1),(2.5,.16)],seg=20,layer=6,tint=SV)
sp_=smooth([(0,5.5,8.0),(0,5.6,17),(0,8.5,26),(0,14.0,32.5),(0,20.5,SZ)],20); sweep(hull,sp_,np.repeat(A([[1.,0,0]]),20,0),np.stack([np.linspace(1.6,1.0,20),np.linspace(.8,.7,20)],1),seg=8,layer=0,tint=1); hull.tube(sp_+A([0,-1.5,0])*np.linspace(1,.6,20)[:,None],.16,seg=5,layer=6,tint=PS)
P0,N0=bend([(0,LY+.12,28.9),(0,LY+.12,SZ-SR),(0,LY+3.4,SZ-SR)],2.7,(0,1,0))
y0=LY+3.4; y1=YT+.2-2.1
def wind(pm,n=240,bl=6.5):
    y=y0;f=0.;Q=[(0.,y0)];
    while y<y1:
        k=min(1,(y-y0)/bl,(y1-y)/bl+.02); k=k*k*(3-2*k); ps=math.pi/2-(math.pi/2-pm)*k; ds=.35; y+=ds*math.sin(ps); f+=ds*math.cos(ps)/SR; Q.append((f,min(y,y1)))
    return Q
lo,hi=.5,1.5
for _ in range(40):
    m=(lo+hi)/2; lo,hi=(m,hi) if wind(m)[-1][0]>2*np.pi else (lo,m)
Q=wind(lo); PH=A([(SR*math.sin(f),y,SZ-SR*math.cos(f)) for f,y in Q]); NH=A([(math.sin(f),0,-math.cos(f)) for f,y in Q]); print('   spire slope %.0f deg'%math.degrees(lo))
P2,N2=bend([(PH[-1][0],y1,SZ-SR),(0,YT+.2,SZ-SR),(0,YT+.2,SZ+.6)],2.1,(0,0,-1)); P2[-1,1]-=.14
P,N=join((P0,N0),(PH,NH),(P2,N2)); lay(hull,'spire',P,N,ang=4.2)
TZ=SZ+4.6                                                                       # the last floor of all
hoop(hull,[(0,YT-6.5),(.5,YT-5.0),(1.6,YT-2.6),(4.6,YT-.9),(5.3,YT-.5),(5.35,YT-.22),(0,YT-.22)],seg=36,at=(0,0,TZ+.5),layer=0,tint=0,sharp=25); deck(hull,.02,5.4,YT,-150,150,board=1.2,off=(0,TZ+.5),solid=False); hull.box((0,YT-.2,SZ+.1),(6.0,.4,1.8),layer=5,tint=WD,bevel=.05); hull.cyl((0,YT-.3,TZ+.5),(0,YT-.07,TZ+.5),5.4,seg=30,layer=2,bevel=.01); _solid_lathe(hull,A([0,YT-.3,TZ+.5]),look((0,1,0)),A([(5.4,0),(5.4,.29),(0,.29)],float),30)
turn(hull,(0,YT-.3,TZ+.5),(0,1,0),[(5.2,-.2),(5.62,-.1),(5.62,.16),(5.2,.3)],seg=36,layer=6,tint=PS)
for a in range(60,301,24): b=pol(5.2,YT,a)+A([0,0,TZ+.5]); h=4.0+ (6.0 if a==180 else 0)+ (2.2 if a%48==36 else 0); spike(hull,b,unit(way(a)*.16+A([0,1,0])),.26+.02*h,h,seg=6)
rail(hull,[pol(5.15,YT,a)+A([0,0,TZ+.5]) for a in range(60,301,12)],layer=6,tint=SV,every=2.6)
spike(hull,(0,YT,TZ+6.6),(0,1,0),.62,17,seg=8,tint=PS); bar(hull,(0,YT-.4,TZ+5.2),(0,YT+.3,TZ+6.8),.5,.6,layer=3,tint=BL); hull.ring((0,YT+7.2,TZ+6.6),(0,0,1),1.7,.2,.3,seg=28,layer=6,tint=PS,solid=False,bevel=.05); turn(hull,(0,YT+6.2,TZ+6.6),(0,1,0),[(0,0),(.75,.45),(.9,1.0),(.75,1.55),(0,2.0)],seg=12,mat='glow')
# ================================================================ the veil: two wings of fine chain, stirring a little
veils=[]
for s,nm in ((-1,'veil_l'),(1,'veil_r')):
    v=Part(nm,seed=20+s); veils.append(v); O=A([0,46.,38.]); hang=[A([s*3.0,YT-1.2,TZ+3.6]),TIPS[s*14 if s*14 in TIPS else -s*14],TIPS[s*25],TIPS[s*37]]
    # the comb's teeth on this side (+x is a < 180)
    hang=[hang[0]]+[pol(35.2,y,180-s*d) for d,y in ((14,49.6),(25,42.6),(37,34.7))]
    tops=[]
    for i in range(3):
        n=(6,6,6)[i]
        for t in np.linspace(0,1,n,endpoint=False): q=hang[i]*(1-t)+hang[i+1]*t; q=q+A([0,-4*t*(1-t)*2.2,0]); tops.append(q)
    tops.append(hang[3]); C=[]
    for i,q in enumerate(tops):
        u=i/(len(tops)-1); L=(q[1]-(4.+7.5*u+2.6*(i%3==1)+1.2*math.sin(i*1.7))); out=unit(A([q[0]*.35,0,q[2]-20])); w=np.linspace(0,1,13)
        c=[q-O+A([0,-L*x,0])+out*(4.4*math.sin(x*1.9)+.5*math.sin(x*7+i*.8)) for x in w]; C.append(c); v.tube(c,.08,seg=3,layer=6,tint=PS)
        for k in range(1,13): turn(v,c[k]-A([0,.12,0]),(0,1,0),[(0,0),(.16 if k%3 else .26,.18),(0,.42)],seg=4,layer=6,tint=SV if k%3 else PS)
        turn(v,c[-1]-A([0,1.1,0]),(0,1,0),[(0,0),(.22,.4),(.10,.8),(0,1.1)],seg=5,mat='glow') if i%3==1 else spike(v,c[-1],(0,-1,0),.14,1.5,seg=4)
    v.tube(smooth([q-O for q in tops],36),.12,seg=4,layer=6,tint=SV)
    for k in (2,4,6,8,10,12):                                                   # the cross threads of the web
        for i in range(len(C)-1): a_,b_=C[i][k],C[i+1][k]; m=(a_+b_)/2-A([0,.9,0]); v.tube([a_,a_*.35+m*.65+b_*0,m,b_*.35+m*.65,b_],.05,seg=3,layer=6,tint=SV)
# ================================================================ marks
M=hull.mark
for i,(h,q) in enumerate(zip(HIPS,LEGS)): M(f'hip{i}',h,way(q))
crown.mark('clamp_a',pol(R1+.37,21.7,CA),(0,1,0),way(CA)); M('clamp_b',(0,BY-.35,0),way(240),(0,-1,0)); M('clamp_c',(0,YT,TZ+1.2),(0,0,1))
M('gate',(0,PY,DZ-5.75),(0,0,1)); M('heart',(0,PY+1.12+1.35,DZ),(0,0,-1)); M('drip',(0,BY-1,0)); M('ears',(0,PY+7,-4))
for i,q in enumerate(LEGS): M(f'perch_{i}',pol(12.6,2.2,q+29),-way(q))
M('perch_terrace',pol(6.4,TY+.08,34),side(34)); M('perch_heart',(-3.6,PY+.02,-6.9),(0,0,1)); M('perch_ledge',pol(30.4,LY+.02,193),way(180)); M('perch_spire',(3.4,YT+.02,TZ+.2),(0,0,1)); M('perch_back',pol(12.6,2.2,180),(0,0,-1))
hook=lambda n,p,b: (M('anchor_'+n,p),hull.tube(smooth([b,(A(b)+A(p))/2+A([0,1.3,0]),A(p)+A([0,.6,0])],8),.17,seg=5,layer=3,tint=BL))
hook('terrace',pol(12.6,16.2,300),pol(10.1,TY+.1,300)); hook('dome',(0,PY+7.6,-7.0),(0,PY+6.6,-3.4)); hook('ledge_l',pol(30.2,34.2,196),pol(35.0,33.2,194)); hook('ledge_r',pol(30.2,34.2,164),pol(35.0,33.2,166)); hook('rim',pol(19.0,4.7,158),pol(14.6,1.75,158)); hook('belly',pol(18.0,5.4,60),pol(14.6,2.2,70)); turn(hull,pol(14.55,1.5,158),(0,1,0),[(0,0),(.46,0),(.46,.3),(.28,.44),(0,.44)],seg=10,layer=6,tint=SV)
for i,(p_,w_) in enumerate([(pol(5.4,TY+.66,270),hull),(ST[3]+A([0,.6,0]),hull),(pol(24.6,Y1+.72,108),crown),((0,PY+.6,8.75),hull),(pol(15.0,2.8,136),hull),(pol(31.2,LY+.6,158),hull),((0,YT+.6,TZ+4.6),hull),(pol(11.0,20.8,216)+A([0,0,0]),crown)]): w_.mark(f'spark_{i}',p_)
def onroad(name,road,f):
    r=ROADS[road]; i=int(f*(len(r['p'])-2)); p_=A(r['p'][i]); M(name,p_,unit(A(r['p'][i+1])-p_),r['n'][i])
for nm,r,f in (('mite_a','wall1',.5),('mite_b','under',.62),('mite_c','spire',.4),('mite_d','wall2',.45)): onroad(nm,r,f)
M('jet_a',pol(12.4,2.2,284),(0,0,-1),(0,1,0)); M('jet_b',pol(31.6,LY,170),(0,0,-1),(0,1,0)); M('jet_c',pol(12.4,2.2,40),(0,0,-1),(0,1,0))
for a,r,y in ((284,12.4,2.18),(40,12.4,2.18),(170,31.6,LY)): turn(hull,pol(r,y,a),(0,1,0),[(.8,0),(.8,.12),(.55,.2),(.45,.1),(0,.05)],seg=14,layer=6,tint=BL)
# ================================================================ the limbs: blades, bows and claws
def blade(p,L,z0,z1,hw,dep,n,bow=0.):
    secs=[]
    for z in np.linspace(z0,z1,n+1):
        t=(z-z0)/(z1-z0); w=hw[0]+(hw[1]-hw[0])*t; d=dep[0]+(dep[1]-dep[0])*t+bow*math.sin(np.pi*t); secs.append([(-w,1.85,z),(-w*1.04,.9,z),(-w*.34,-d,z),(w*.34,-d,z),(w*1.04,.9,z),(w,1.85,z)])
    p.loft(secs,layer=0,tint=0,tints=(0,0,1),lift=.16,gap=.07,skip=0,var=(0,),split=.25); S=A(secs)
    for j in (1,2,3,4): p.tube(S[:,j]+A([(-.12,-.1,.1,.12)[j-1],(0,-.12,-.12,0)[j-1],0]),.13,seg=5,layer=6,tint=PS if j in (1,4) else SV)
    return S
thigh=limb_core('thigh',42,seed=5,cap=0,captint=0,axle=6,axletint=SV,rams=False); S=blade(thigh,42,-2.4,-38.4,(2.1,1.7),(1.5,1.4),9,.5)
B=smooth([(0,-1.7,-4),(0,-4.6,-12),(0,-5.6,-21),(0,-4.6,-30),(0,-1.7,-38)],20)
for s in (-1,1): thigh.tube(B+A([s*.45,0,0]),.17,seg=6,layer=3,tint=SV)
for i in (4,7,10,13,16)[0:5]: z=B[i-1][2]; bar(thigh,(0,-1.8,z),B[i-1],.5,.24,layer=2); [rod(thigh,(s*.6,-1.6,z+3.4),B[i-1]+A([s*.45,0,0]),.06,4,3,SV) for s in (-1,1)]; [rod(thigh,(s*.6,-1.6,z-3.4),B[i-1]+A([s*.45,0,0]),.06,4,3,SV) for s in (-1,1)]
for s in (-1,1):                                                                # the long horns at the knee
    q=smooth([(s*3.7,.4,-41.0),(s*4.2,3.6,-42.4),(s*4.5,8.0,-42.2),(s*4.3,13.5,-40.5)],14); sweep(thigh,q,np.repeat(A([[s*1.,0,0]]),14,0),np.linspace(.95,.05,14)**1.0,seg=7,layer=3,tint=SV); q=smooth([(s*3.7,-.6,-43.4),(s*4.0,-1.8,-46.2),(s*4.0,-1.4,-49.5)],10); sweep(thigh,q,np.repeat(A([[s*1.,0,0]]),10,0),np.linspace(.7,.04,10),seg=6,layer=3,tint=BL)
    turn(thigh,(s*3.9,0,-42),(s,0,0),[(1.1,-.05),(1.15,.35),(.8,.5),(.6,.4),(0,.7)],seg=14,mat='hull',layer=6,tint=PS); turn(thigh,(s*4.2,0,-42),(s,0,0),[(0,0),(.5,.2),(.4,.42),(0,.5)],seg=10,mat='glow')
    for z in (-7,-14,-21,-28,-35): spike(thigh,(s*1.9,.2,z),(s*.75,-.1,-.65),.17,2.2,seg=5,tint=SV)
shin=limb_core('shin',50,seed=6,drum=False,tongue=True,rams=False); blade(shin,50,-2.6,-47.6,(2.0,1.15),(1.9,1.0),10,.3)
for s in (-1,1):
    for i,z in enumerate(np.linspace(-7,-41,9)): spike(shin,(s*(1.95-.8*i/9),.1,z),(s*.7,-.2,.68 if i%2 else -.68),.20,2.9-.16*i,seg=5,tint=SV if i%2 else PS)
    q=smooth([(s*.5,-2.0,-4),(s*.6,-3.6,-11),(s*.5,-2.6,-22),(s*.3,-1.6,-33)],14); shin.tube(q,.15,seg=5,layer=3,tint=BL)
for z in (-12.6,-23.8,-35.1,-44.0): t=(-z-2.6)/45; w=2.0-.85*t; band_=[(-w-.14,1.7,z),(-w-.2,.9,z),(-w*.34-.1,-(1.9-.9*t)-.5,z),(w*.34+.1,-(1.9-.9*t)-.5,z),(w+.2,.9,z),(w+.14,1.7,z)]; [bar(shin,band_[k],band_[k+1],.7,.2,layer=6,tint=SV,up=unit((A(band_[k])+A(band_[k+1]))/2-A([0,.3,z]))) for k in range(5)]
foot_=Part('foot',seed=7)
turn(foot_,(0,-3.2,0),(0,1,0),[(0,0),(1.3,0),(1.7,.3),(1.5,1.0),(1.0,2.0),(1.05,2.7),(1.7,3.1),(1.9,3.5),(1.3,4.0),(0,4.2)],seg=20,layer=3,tint=BL,solid=True); foot_.solid([y for a in range(0,360,30) for y in (pol(3.0,-3.0,a),pol(3.0,-3.0,a+30),A([0,-1.6,0]))]); turn(foot_,(0,-1.0,0),(0,1,0),[(1.0,-.2),(1.45,-.1),(1.45,.12),(1.0,.24)],seg=20,layer=6,tint=PS)
for k in range(6):                                                              # six claws, set down like fingertips
    a=k*60+30; w=way(a); q=smooth([w*.9+A([0,-.6,0]),w*2.6+A([0,.5,0]),w*4.1+A([0,-.7,0]),w*4.75+A([0,-3.2,0])],12); sweep(foot_,q,np.repeat(side(a)[None],12,0),np.stack([np.linspace(.36,.10,12),np.linspace(.62,.12,12)],1),seg=7,layer=0,tint=0); foot_.tube(q+A([0,.0,0])+A([unit(np.cross(side(a),t_))*-.0 for t_ in np.gradient(q,axis=0)])+A([0,.42,0])*np.linspace(1,.2,12)[:,None],.09,seg=4,layer=6,tint=PS)
cx=coxa('coxa',seed=3,tint=0,disc=2.7)
for s in (-1,1): turn(cx,(s*3.9,0,0),(s,0,0),[(0,0),(2.75,0),(2.8,.12),(2.5,.24),(1.9,.2),(1.4,.45),(1.35,.7),(.7,.85),(.55,1.1),(0,1.2)],seg=24,layer=6,tint=SV); turn(cx,(s*4.95,0,0),(s,0,0),[(0,0),(.42,.1),(.36,.32),(0,.42)],seg=10,mat='glow')
parts=[hull,crown,*veils,cx,thigh,shin,foot_,tongue('tongue',seed=9,tint=1)]
RATE=.11
SP=dict(crown=dict(p=[0,0,0],axis=[0,1,0],rate=RATE),veil_l=dict(p=[0,46.,38.],axis=[1,0,0],amp=.030,freq=.55),veil_r=dict(p=[0,46.,38.],axis=[1,0,0],amp=.030,freq=.55,off=.8))
sk=lambda r,a: pol(r,19.0+(r-3.7)/14.6*2.5,a).tolist()
CREST=(int(np.argmax(A(ROADS['ride']['p'])[:,1]))+1.5)/len(ROADS['ride']['p'])
ROUTES=dict(
  up=[(pol(12.6,2.3,29)).tolist(),['walk',pol(12.2,2.55,0).tolist()],['road','wall0']],
  catch=[pol(6.0,TY+.3,40).tolist(),['walk',(ST[0]+pol(2.9,-1.75,20)).tolist()],['hop',ST[0].tolist()],['hop',ST[1].tolist()],['until','crown',sk(6.6,0),(ST[1]+side(70)*3.4+A([0,2.2,0])).tolist(),1.0],['hop',sk(6.9,0),'crown'],['walk',sk(16.6,0),'crown']],
  a=['catch',['road','ride'],['part','seat',.45]],
  top=['catch',['walk',pol(16.7,21.4,3.4).tolist(),'crown'],['hop',pol(20.35,23.4,10.6).tolist(),'crown'],['hop',pol(20.35,25.05,15.6).tolist(),'crown'],['hop',pol(22.9,Y1+.12,17.6).tolist(),'crown'],['walk',pol(23.9,Y1+.12,21).tolist(),'crown'],['walk',pol(23.9,Y1+.12,28).tolist(),'crown'],['walk',pol(21.9,Y1+.12,30).tolist(),'crown'],['walk',pol(12,PY+.1,30).tolist(),'crown'],['until','crown',pol(9.75,PY+.1,30).tolist(),pol(9.75,PY+.1,20).tolist(),1.2],['walk',pol(8.4,PY,18).tolist()],['walk',(0,PY,-7.2)]],
  b=[pol(12.0,2.4,75).tolist(),['walk',(pol(10.6,2.2,60)+side(60)*3.4).tolist()],['walk',pol(10.35,2.5,60).tolist()],['walk',pol(11.7,2.55,60).tolist()],['road','under'],['road','floor']],
  c=[(0,PY+.3,9.0),['until','crown',pol(9.75,PY+.1,30).tolist(),(0,PY+.1,9.8),1.0],['walk',pol(13,PY+.1,30).tolist(),'crown'],['walk',pol(23.9,Y1+.12,30).tolist(),'crown'],['until','crown',pol(25,Y1+.12,30).tolist(),(0,Y1+.1,25),1.5],['hop',(0,LY,28.6)],['walk',(0,LY,27.6)],['walk',(0,LY,28.7)],['road','spire']])
for k,v in ROUTES.items():
    if v[0]=='catch': ROUTES[k]=ROUTES['catch']+v[1:]
if __name__=='__main__':
    finish(OUT,parts,dict(thigh=42,shin=50,ankle=3.2,r=2.4,curl=5.0,hips=HIPS,outs=[[math.sin(math.radians(a)),-math.cos(math.radians(a))] for a in LEGS],spin=SP,routes=ROUTES,
        paints=['20305a','2f4573','a6b6cd','1b2745','4d6394','7387a6','0d121e','dbe6f4'],lamps='9fdcff',moss=.0,clean=.8,
        walk=dict(stand=66,rest=23,reach=30,rest_reach=41,stride=21,swing=.30,lift=10,speed=5.0,splay=1.0,offs=[0,.333,.667])))
