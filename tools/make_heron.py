"""Heron: a wader on two very long legs, with folded wings of copper slats, a neck you climb in a spiral and a lantern for a head. Carries the wind.
Paints: 0 bone white 1 copper red 2 pale teal 3 brass yellow 4 sailcloth 5 oxblood 6 dark 7 slate blue"""
from extras import *
OUT=__file__.rsplit('/',1)[0]+'/../game/assets/models/heron.glb'
W=4.4; TH,SH=44.,52.; HX,HZ=13.0,-4.0; BY=7.6; PAINTS=['f0eadb','b4633a','8eaaa6','c79a3e','f4ead2','a04c2e','3a4853','587782']
def slat(p,a,b,w,n,th=.22,layer=0,tint=0,tip=.55,rib=True,solid=False,curl=0.):
    """one long feather of sheet metal: folded along its spine, bright at the edges"""
    a=A(a,float);b=A(b,float);y=unit(b-a);n=unit(A(n,float)-y*(A(n,float)@y));x=np.cross(y,n);L=np.linalg.norm(b-a);k=max(3,int(L/4.5)); k_=dict(layer=layer,tint=tint)
    st=[(0,.72),(min(.12,1.2/L),1.)]+[(u,1+(tip-1)*u) for u in np.linspace(0,1-min(.10,.9/L),k+1)[1:]]+[(1,tip*.42)]
    E=[[a+y*L*u+x*w/2*h*g+n*(0 if g else w*.10) for g in (-1,0,1)] for u,h in st]
    for q0,q1 in zip(E[:-1],E[1:]):
        for g in (0,1):
            u,v,c,d=q0[g],q0[g+1],q1[g+1],q1[g]; m=unit(np.cross(v-u,d-u)); m=m if m@n>0 else -m
            for sg in (1,-1):
                q=[z+n*th/2*sg for z in (u,v,c,d)]; q=q if np.cross(q[1]-q[0],q[2]-q[0])@(m*sg)>0 else q[::-1]; p.tris([q[0],q[1],q[2],q[0],q[2],q[3]],[m*sg]*6,**k_)
        for g,sx in ((0,-1),(2,1)):
            m=x*sx; q=[q0[g]-n*th/2,q1[g]-n*th/2,q1[g]+n*th/2,q0[g]+n*th/2]; q=q if np.cross(q[1]-q[0],q[2]-q[0])@m>0 else q[::-1]; p.tris([q[0],q[1],q[2],q[0],q[2],q[3]],[m]*6,wear=1.,**k_)
    for q,m in ((E[0],-y),(E[-1],y)):
        for g in (0,1): z=[q[g]-n*th/2,q[g+1]-n*th/2,q[g+1]+n*th/2,q[g]+n*th/2]; z=z if np.cross(z[1]-z[0],z[2]-z[0])@m>0 else z[::-1]; p.tris([z[0],z[1],z[2],z[0],z[2],z[3]],[m]*6,wear=1.,**k_)
    if rib and L>6: beam(p,a+n*(w*.10+th*.6),a+y*L*.55+n*(w*.10+th*.6),.22,.2,layer=2 if layer==6 else 6,bevel=.04,up=n,solid=False)
    if solid: R=np.stack([x,y,n],1); c=(a+b)/2; p.solid([c+R@(A(v)*A([w*min(1,tip)/2+.0,L/2,th/2])) for v in _CUBE])
_CUBE=[q for a_,b_,d_,e_ in ((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)) for q in [((-1,1)[i>>2],(-1,1)[(i>>1)&1],(-1,1)[i&1]) for i in (a_,b_,d_,a_,d_,e_)]]
def prism(p,o,y0,y1,layer=3,tint=0,wear=.28):
    """an outline (x,z) pulled up; the top edge is worn"""
    o=[A([x,0,z],float) for x,z in o]; c=sum(o)/len(o); T=[]
    for i in range(len(o)):
        a,b=o[i],o[(i+1)%len(o)]; n=unit(np.cross(b-a,Y)); n=n if n@((a+b)/2-c)>0 else -n; ia,ib=c+(a-c)*.965,c+(b-c)*.965; v=.12
        p.quad(*((q if np.cross(q[1]-q[0],q[2]-q[0])@n>0 else q[::-1]) for q in [[a+Y*y0,b+Y*y0,b+Y*(y1-v),a+Y*(y1-v)]]).__next__(),n=n,layer=layer,tint=tint)
        q=[a+Y*(y1-v),b+Y*(y1-v),ib+Y*y1,ia+Y*y1]; m=unit(n+Y); q=q if np.cross(q[1]-q[0],q[2]-q[0])@m>0 else q[::-1]; p.quad(*q,n=m,layer=layer,tint=tint,wear=1.)
        for t,m in (([c+Y*y1,ia+Y*y1,ib+Y*y1],Y),([c+Y*y0,a+Y*y0,b+Y*y0],-Y)): t=t if np.cross(t[1]-t[0],t[2]-t[0])@m>0 else [t[0],t[2],t[1]]; p.tris(t,[m]*3,layer=layer,tint=tint); p.solid(t)
        q=[a+Y*y0,b+Y*y0,b+Y*y1,a+Y*y1]; q=q if np.cross(q[1]-q[0],q[2]-q[0])@n>0 else q[::-1]; p.solid([q[0],q[1],q[2],q[0],q[2],q[3]])
def cloth(p,f,nu,nv,layer=0,tint=4,solid=False):
    g=[[A(f(i/nu,j/nv),float) for j in range(nv+1)] for i in range(nu+1)]; T=[];N=[]
    nr=[[unit(np.cross(g[min(i+1,nu)][j]-g[max(i-1,0)][j],g[i][min(j+1,nv)]-g[i][max(j-1,0)])) for j in range(nv+1)] for i in range(nu+1)]
    for i in range(nu):
        for j in range(nv):
            for (u,v) in ((i,j),(i+1,j),(i+1,j+1),(i,j),(i+1,j+1),(i,j+1)): T.append(g[u][v]);N.append(nr[u][v])
    p.tris(T,N,layer=layer,tint=tint); T2=[T[k+j] for k in range(0,len(T),3) for j in (0,2,1)];N2=[-N[k+j] for k in range(0,len(N),3) for j in (0,2,1)]; p.tris(A(T2)+A(N2)*.05,N2,layer=layer,tint=tint)
    if solid: p.solid(T); p.solid(T2)
def oval(z,cy,hw,up,dn,flat=.62):
    a=[(-flat,1),(-.92,.62),(-1,.05),(-.86,-.5),(-.45,-.92),(.45,-.92),(.86,-.5),(1,.05),(.92,.62),(flat,1)]; return [(x*hw,cy+(y*up if y>0 else y*dn),z) for x,y in a]
hull=p=Part('hull',seed=51)
# ------------------------------------------------ the body: a slim keel boat
B=[(-19.5,3.2,3.0,3.1,3.0),(-16,3.0,4.6,3.8,5.0),(-11.5,2.8,5.4,4.1,7.0),(-5,2.6,5.7,4.3,8.2),(2,2.6,5.6,4.3,8.4),(9,3.0,5.0,3.9,7.4),(15,3.7,4.2,3.2,5.2),(21,4.3,3.2,2.0,2.8)]
p.loft([oval(*b) for b in B],tint=0,tints=(0,0,0,7),lift=.28,gap=.11,skip=.04,var=(0,0,0,0,6),split=.5)
planks(p,-3.5,3.5,-13.6,14.6,BY,seed=2,w=1.25)
for s in (-1,1):
    p.tube([(s*3.62,BY+.12,z) for z in np.linspace(-9.4,13.8,14)],.16,layer=6)
    for i,(z0,z1) in enumerate(((-8.5,-3),(-2.6,3.2),(3.6,9.6))):      # ribs and pipes along the flank
        q=B[2+i]; p.tube(smooth([(s*(q[2]+.45),3.6,z0),(s*(q[2]+.7),2.2,(z0+z1)/2),(s*(q[2]+.3),3.4,z1)],10),.2,layer=6)
    for z,cy,hw,up,dn in B[2:7]: 
        q=[A(v)*A([1.055,1,1])+A([0,(-.25 if v[1]<cy else .0),0]) for v in oval(z,cy,hw,up,dn)[5:9]]
        for a,b in zip(q[:-1],q[1:]): beam(p,a*A([s,1,1]),b*A([s,1,1]),.5,.55,layer=6,bevel=.1,solid=False)
# keel
for a,b in zip(B[1:-1],B[2:]): beam(p,(0,a[1]-a[4]-.1,a[0]),(0,b[1]-b[4]-.1,b[0]),1.5,1.0,layer=6,bevel=.2) if a[0]<-6 else None
# ------------------------------------------------ shoulders: decks held out on struts, the leg turns behind them
for s in (-1,1):
    p.box((s*13,1.86,-7.4),(9.6,.62,4.6),layer=3,bevel=.15); p.box((s*11.6,-.6,-10.6),(9.6,3.7,9.6),layer=0,tint=0,bevel=.8)
    p.ring((s*HX,-1.0,HZ),Y,4.1,.7,.6,layer=6,seg=30,solid=False) if False else None
    p.cyl((s*HX,-4.5,HZ),(s*HX,-2.6,HZ),1.15,layer=6,seg=18,solid=False); beam(p,(s*HX,-4.0,HZ-.4),(s*(HX-.6),-2.4,-10.0),1.5,1.2,layer=0,tint=1); p.bolts((s*(HX-.7),-3.2,HZ-1.2),(s*(HX-.7),-2.4,-8.6),4,(-s,0,0),r=.16)
    for g in (-1,1): beam(p,(s*HX+g*4.0,1.4,-9.0),(s*HX+g*4.4,1.4,-5.3),.7,1.3,layer=6)
    planks(p,min(s*5.7,s*17.2),max(s*5.7,s*17.2),-16.6,-9.4,2.32,seed=4+s,along='z',w=1.25)
    p.box((s*11.5,1.2,-16.4),(11.6,.8,.6),layer=0,tint=1,bevel=.12); p.box((s*17.1,1.2,-11.0),(.6,.8,11.4),layer=0,tint=1,bevel=.12)
    for z in (-14.8,-9.6): beam(p,(s*4.4,-3.6,z*.92),(s*15.4,1.0,z),.8,1.0,layer=6); p.piston((s*4.9,-2.6,z+1.6),(s*13.0,-1.4,z+1.6),.34)
    beam(p,(s*4.0,-4.6,-6.0),(s*11.6,-3.0,-8.6),1.1,1.3,layer=6)
    if s<0: rail(p,[(s*17.0,2.32,z) for z in np.linspace(-6.0,-16.3,5)]+[(s*x,2.32,-16.3) for x in (13.6,10.2,7.2)])
    else: rail(p,[(17.0,2.32,-6.0),(17.0,2.32,-9.4)]); rail(p,[(17.0,2.32,-14.4),(17.0,2.32,-16.3)]+[(x,2.32,-16.3) for x in (13.6,10.2,7.2)])      # open where the warm air sets you down
    # over the shoulder on to the back
    Pen((s*9.4,2.42,-11.8),(-s,0,0),Y).go(9.4-(5.75+2.75)).bend(90,2.75).go(.26).bend(-90,2.15).go(.75).lay(p)
    # wind engines on the chest
    a,b=A([s*9.0,2.0,-15.6]),A([s*12.2,11.4,-16.6]); beam(p,a,b,1.0,1.3,layer=0,tint=0); beam(p,(s*15.8,2.0,-15.4),b-Y*.4,.6,layer=6); p.cyl((s*12.6,12.6,-14.2),(s*12.6,12.6,-17.4),1.15,.95,layer=6,seg=18); p.lathe((s*12.6,12.6,-14.2),Z,[(1.1,0),(1.1,.4),(.75,1.4),(.2,2.6),(0,2.7)],seg=16,layer=0,tint=1,solid=False)
    slat(p,(s*12.6,13.2,-13.4),(s*12.6,17.2,-9.6),2.2,X,layer=0,tint=0,tip=.7); 
# ------------------------------------------------ wings: an arm up to the wrist, a hand back to the tip, slats below
def wing(s,whole):
    n0=unit((s*.10,1,0)); w=[(s*2.2,BY+.12,-6.6),(s*4.4,BY+1.5,-1.0),(s*7.2,17.6,8.4),(s*9.2,20.4,15.6),(s*10.6,18.2,26.0),(s*11.2,15.2,37.0),(s*11.4,14.62,41.2)]
    q=smooth(w,44); d=np.gradient(q,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]
    lean=[(rot(d[i],-s*0)@Y)*1.0+X*s*.34*math.sin(min(1,L[i]/L[-1]*1.02)*math.pi)**1.0 for i in range(len(q))]; nr=[]
    for i in range(len(q)): v=A(lean[i]); v=v-d[i]*(v@d[i]); nr.append(unit(v))
    nr=A(nr); cut=(0,27) if whole else (0,25)
    if whole:        # the take-off kicks up a little and the landing dips, so a ride at speed carries over
        q=q.copy(); q[21:27]+=A([-.9,.6,0])*(np.linspace(0,1,6)**1.6)[:,None]; q[31:36]-=nr[31:36]*(np.linspace(1,0,5)**1.6*.45)[:,None]
        tq=np.gradient(q[:27],axis=0); nq=nr[:27]-tq*(np.sum(nr[:27]*tq,1)/np.sum(tq*tq,1))[:,None]; nr[:27]=nq/np.linalg.norm(nq,axis=1,keepdims=True)
    p.road(q[cut[0]:cut[1]],nr[cut[0]:cut[1]],W,thick=.3)
    g=31 if whole else 32; p.road(q[g:],nr[g:],W,thick=.3)        # a break to leap on the right, a longer one with a hook over it on the left
    # the spar below the road, in riveted lengths
    sp=q-nr*1.25; rad=lambda i:1.0-.45*i/len(q)
    for i in range(4,len(q)-1,2): j=min(i+2,len(q)-1); beam(p,sp[i],sp[j]+(sp[j]-sp[i])*.04,1.5*rad(i)+.5,1.6*rad(i)+.3,layer=[6,0,0][(i//2)%3],tint=[0,0,1][(i//2)%3],bevel=.18,up=nr[i],solid=not(not whole and 25<=i<32) or True)
    sd=np.cross(d,nr)
    for i in range(3,len(q),2):       # brackets that carry the road
        for g in (-1,1): beam(p,sp[i]-nr[i]*.2+sd[i]*g*.5,q[i]-nr[i]*.42+sd[i]*g*2.1,.26,.34,layer=2,solid=False,up=d[i])
    # the wrist: a big bearing
    k=21; p.cyl(sp[k]-X*1.7-Y*1.7,sp[k]+X*1.7-Y*1.7,1.9,layer=6,seg=26); [p.cyl(sp[k]+X*g*1.6-Y*1.7,sp[k]+X*g*2.0-Y*1.7,1.0,layer=2,seg=16) for g in (-1,1)]
    # flight feathers: two layers of slats, long below the hand
    out=X*s
    for i in range(17):
        u=i/16; k=int(12+u*(len(q)-15)); a=sp[k]-Y*.5+out*(.18*(i%2)); ln=[9.5,11.5,13,14,15,15.6,16,16.2,16.2,16,15.6,15,14.3,13.5,12.5,11.5,10.5][i]; v=unit(A([s*.05,-.92+.62*u,.42+.72*u])); lay=i%3
        slat(p,a,a+v*ln,2.75,out+Z*-.22,layer=6 if i%4==3 else 0,tint=0 if i%4==3 else 7 if i%2 else 2,tip=.6)
    for i in range(15):
        u=i/14; k=int(11+u*(len(q)-15)); a=sp[k]-Y*.2+out*.62; ln=5.2+1.6*math.sin(u*3.1); v=unit(A([s*.12,-.92+.62*u,.42+.72*u])); slat(p,a,a+v*ln,2.5,out+Z*-.3,layer=0,tint=4 if i%2 else 0,tip=.75,rib=i%2==0)
    # sailcloth from the arm to the back
    c0,c1=A([s*3.9,BY+.4,1.0]),A([s*4.1,BY+.2,13.8]); e0,e1=sp[8]-Y*.4,sp[19]-Y*.9
    cloth(p,lambda u,v:(c0*(1-u)+c1*u)*(1-v)+(e0*(1-u)+e1*u)*v+A([s*1.0*math.sin(v*math.pi)*math.sin(u*math.pi)**.6,-.4*math.sin(u*math.pi)*v,0]),10,8)
    for u in (.02,.26,.5,.74,.98): pole(p,(c0*(1-u)+c1*u)+X*s*.0,(e0*(1-u)+e1*u),.09,layer=6)
    return q,nr,d
qr,nrr,dr=wing(1,True); ql,nrl,dl=wing(-1,False)
def tipdeck(s,seed):
    z0,z1=40.6,48.2; c=s*11.4; y=14.5; planks(p,c-3.7,c+3.7,z0,z1,y,seed=seed,along='z'); p.box((c,y-.75,(z0+z1)/2),(1.6,.9,z1-z0),layer=6,bevel=.15)
    for g in (-1,1): beam(p,(c,y-3.4,z0-1.2),(c+g*3.2,y-.6,z1-1.6),.4,layer=2); beam(p,(c+g*3.6,y-.45,z0),(c+g*3.6,y-.45,z1),.35,.6,layer=0,tint=1)
    beam(p,(c-3.75,y-.14,z1+.04),(c+3.75,y-.14,z1+.04),.2,.42,layer=6,solid=False); rail(p,[(c-3.6,y,z1-3.4),(c-3.6,y,z1-.1),(c,y,z1-.1),(c+3.6,y,z1-.1),(c+3.6,y,z1-3.4)])
    q=smooth([(c+s*3.6,y-.4,z1-1.0),(c+s*4.6,y+5,z1+.8),(c+s*3.4,y+9.6,z1),(c+s*1.0,y+11.2,z1-2.4)],10)
    for a,b in zip(q[:-1],q[1:]): beam(p,a,b+(b-a)*.05,.42,.55,layer=0,tint=1,bevel=.08,solid=False)
    hook(p,(c+s*.6,y+8.6,z1-3.4),q[-1]); bowl(p,(c-s*3.6,y+1.7,z1),(0,0,1),.45,seg=12); return y
ty=tipdeck(1,31); tipdeck(-1,32)
# ------------------------------------------------ the neck
C=smooth([(0,1.8,-14),(0,4.4,-20.5),(0,11.0,-28.0),(0,20.5,-32.6),(0,30.5,-32.8),(0,39.5,-30.2),(0,46.5,-28.9),(0,54.0,-28.8)],160)
TC=np.gradient(C,axis=0); TC/=np.linalg.norm(TC,axis=1,keepdims=True); SC=np.r_[0,np.cumsum(np.linalg.norm(np.diff(C,axis=0),axis=1))]; LN=SC[-1]
nr0=lambda s:3.5-1.35*(s/LN)**.8
def on(s,phi,off=0.):
    """a point round the neck: phi 0 = behind, 90 = right, 180 = in front"""
    i=np.interp(s,SC,np.arange(len(SC))); k=int(min(i,len(C)-2)); c=C[k]+(C[k+1]-C[k])*(i-k); t=unit(TC[k]*(1-(i-k))+TC[k+1]*(i-k)); bk=unit(np.cross(X,t)); bk=bk if bk@A([0,.3,1])>0 else -bk; a=math.radians(phi); o=bk*math.cos(a)+X*math.sin(a); return c+o*(nr0(s)+off),o,t
SS=np.arange(3.0,LN-1.0,2.55)
p.tube(C[4:-6:5],1.7,seg=12,layer=2,solid=True)
for i,s in enumerate(SS):
    c,_,t=on(s,0,-nr0(s)); r=nr0(s); k=i%4
    p.lathe(c-t*.98,t,[(r*.55,-.05),(r*.90,0),(r,.16),(r*1.02,1.35),(r*.72,1.92)],seg=20,layer=[0,0,6,0][k],tint=[0,0,0,1][k],solid=True)
    for a in (60,180,300):
        P,o,t2=on(s,a+i*0,.0); p.box(P+o*.1,(.7,.55,1.5),R=look(t2,o),layer=2 if k else 6,bevel=.1,solid=False)
for a in (28,-28,152,208): p.tube([on(s,a,.32)[0] for s in np.linspace(4,LN-3,40)],.13,seg=5,layer=6) if a in(152,208) else None
# the road: up the back, once round over the drop, home at the top
S0,S1=10.0,LN-6.5; EZ=.25; _e=lambda u:(u*u/(2*EZ) if u<EZ else u-EZ/2 if u<1-EZ else 1-EZ-(1-u)**2/(2*EZ))/(1-EZ); ph=lambda s:360*_e(min(1,max(0,(s-S0)/(S1-S0))))
ss=np.arange(9.4,LN-1.8,.8); R0=[on(s,ph(s),.62) for s in ss]; P_=[r[0] for r in R0]; N_=[r[1] for r in R0]
i0=0; pen=Pen((0,BY+.10,-11.6),(0,0,-1),Y); a=P_[i0]; ta=unit(P_[i0+1]-P_[i0]); pen.to(a,ta,N_[i0],k1=.8,k2=.8); pen.P+=P_[1:]; pen.N+=N_[1:]
FY=57.4; pen.p,pen.t,pen.n=A(P_[-1]),unit(P_[-1]-P_[-2]),N_[-1]; ztop=pen.p[2]; need=FY+.1-pen.p[1]-2.3
pen.to(pen.p+Y*max(need,1.0),Y,Z).bend(-90,2.3).go(1.0).lay(p); neckP,neckN=A(pen.P),A(pen.N)
for i in range(10,len(P_)-2,3):      # brackets between the neck and its road
    s=ss[i]; P,o,t=R0[i]; sd=unit(np.cross(unit(P_[i+1]-P_[i-1]),o))
    for g in (-1,1): beam(p,P-o*1.5+sd*g*.8,P-o*.4+sd*g*2.0,.28,.4,layer=2,solid=False)
# breast plumes: long slats and chains at the root of the neck
for i in range(9):
    for s in (-1,1):
        c,o,t=on(6+i*1.5,180-s*(24+(i%2)*34),.1); slat(p,c,c+unit(-t*.75-Y*.55+o*.38)*(7.5-(i%3)*1.2),1.5,o,layer=0,tint=4 if i%2 else 0,tip=.35,rib=i%2==0)
# the gallery behind the neck
gs=next(s for s in np.arange(20,LN,.2) if ph(s)>196); gc,_,_=on(gs,0,-nr0(gs)); GY=float(round(gc[1],1)); gz=float(gc[2])
planks(p,-5.4,5.4,gz+3.1,gz+11.4,GY,seed=41); 
for s in (-1,1):
    planks(p,min(s*3.3,s*5.4),max(s*3.3,s*5.4),gz-1.2,gz+3.05,GY,seed=43+s)
    beam(p,(s*.9,GY-7.5,on(gs-7.4,0)[0][2]-.6),(s*4.4,GY-.5,gz+10.4),.6,.8,layer=6); beam(p,(s*5.3,GY-.5,gz-1.2),(s*5.3,GY-.5,gz+11.4),.4,.6,layer=0,tint=1); beam(p,(s*2.2,GY-.55,gz),(s*5.2,GY-.55,gz),.5,layer=2)
    rail(p,[(s*5.3,GY,z) for z in (gz-1.1,gz+2,gz+5,gz+8.3,gz+11.3)])
p.ring((0,GY-.4,gz),Y,nr0(gs)+.75,.6,.8,layer=6,seg=26,solid=False); beam(p,(-5.3,GY-.5,gz+11.3),(5.3,GY-.5,gz+11.3),.4,.6,layer=0,tint=1)
beam(p,(0,GY-.4,gz+11.2),(0,GY+3.6,gz+14.4),.35,layer=2); hook(p,(0,GY+3.0,gz+16.2),(0,GY+3.6,gz+14.4)); chainlets(p,(-4.6,GY-.6,gz+11.4),5,4.5,(2.3,0,0),seed=8)
# ------------------------------------------------ the head: a lantern room, a beak, a crest of plumes
HZc=-39.6; RL=5.5
p.lathe((0,FY-1.5,HZc),Y,[(0,-1.6),(3.4,-1.4),(6.4,0),(8.1,.7),(8.1,1.35),(7.9,1.5),(0,1.5)],seg=40,layer=6); p.ring((0,FY-.25,HZc),Y,8.35,.4,.4,layer=0,tint=1,seg=40,solid=False)
planks(p,-3.6,3.6,-33.2,-27.4,FY,seed=51); p.box((0,FY-.8,-31.4),(6.4,1.0,5.8),layer=0,tint=0,bevel=.3); p.box((0,FY-2.4,-31.0),(4.6,2.6,3.6),layer=0,tint=1,bevel=.5)
for s in (-1,1): beam(p,(s*2.0,FY-4.8,-29.4),(s*4.4,FY-1.4,-36.0),.8,1.0,layer=6); beam(p,(s*3.62,FY-.2,-33.2),(s*3.62,FY-.2,-27.3),.2,.46,layer=6,solid=False); rail(p,[(s*3.5,FY,-27.8),(s*3.5,FY,-30.2)]+[(s*3.5,FY,-32.5)]+[A([s*math.sin(math.radians(a))*7.8,FY,HZc+math.cos(math.radians(a))*7.8]) for a in range(36,150,14)])      # the porch and the walk round the lantern share one rail
for s in (-1,1): beam(p,(s*2.46,FY-.2,-27.32),(s*3.6,FY-.2,-27.32),.2,.46,layer=6,solid=False)      # not across the road
for i in range(12):
    a=math.radians(i*30+30); x,z=math.sin(a),math.cos(a)
    if i==11: continue                     # the doorway is behind, to +z
    if i in (0,10): x,z=math.sin(math.radians(34*(1 if i==0 else -1))),math.cos(math.radians(34))
    c=A([x*RL,0,HZc+z*RL]); p.cyl(c+Y*FY,c+Y*(FY+6.6),.3,.24,layer=6,seg=10); a2=math.radians(i*30+45)
    if i<10:
        m=A([math.sin(a2)*RL*.97,0,HZc+math.cos(a2)*RL*.97]); R=rot(Y,math.degrees(a2)); p.box(m+Y*(FY+5.35),(2.5,1.9,.12),R=R,mat='glow',bevel=.03,solid=False); p.box(m+Y*(FY+.5),(2.6,1.0,.3),R=R,layer=0,tint=1,bevel=.08)
        for g in (4.3,6.45): p.box(m+Y*(FY+g),(2.8,.22,.34),R=R,layer=6,bevel=.05,solid=False)
        p.box(m+Y*(FY+5.35),(.12,1.9,.24),R=R,layer=6,bevel=.03,solid=False)
RY=FY+6.6
p.lathe((0,RY,HZc),Y,[(0,.0),(RL+.2,0),(RL+1.2,-.35),(RL+1.3,-.1),(RL+.5,.6),(RL-.6,1.7),(RL-2.4,2.9),(1.6,3.9),(1.2,4.6),(1.5,4.8),(1.5,5.4),(.7,5.9),(0,6.0)],seg=36,layer=0,tint=0)
for i in range(12): a=math.radians(i*30+15); d=A([math.sin(a),0,math.cos(a)]); p.tube([d*r_+A([0,RY+y,HZc]) for r_,y in ((RL+1.1,.12),(RL+.4,.75),(RL-.7,1.85),(RL-2.4,3.0),(1.5,4.05))],.14,seg=5,layer=6)
p.lathe((0,FY,HZc),Y,[(0,0),(1.9,0),(1.9,.35),(1.3,.6),(1.1,1.2),(1.3,1.45),(1.0,1.5),(0,1.3)],seg=24,layer=6)
# cheeks with the eyes
for s in (-1,1):
    bowl(p,(s*6.9,FY+2.9,HZc-3.6),(s*.92,.02,-.4),1.75,seg=28); beam(p,(s*4.6,FY+2.9,HZc-2.9),(s*6.3,FY+2.9,HZc-3.4),1.2,layer=2)
    slat(p,(s*7.3,FY+4.9,HZc-6.2),(s*6.8,FY+5.8,HZc+3.6),1.5,(s*.9,.5,0),layer=0,tint=1,tip=.4)     # the dark stripe over the eye
# the beak: two long jaws, a little open, with a road along the top
def jaw(top,z0,z1,w0,secs=8):
    S=[]
    for i in range(secs+1):
        u=i/secs; z=z0+(z1-z0)*u; w=w0*(1-u)**.75+.28; c=FY-2.65-4.6*u**1.5; 
        if top: h=2.0*(1-u)**.8+.35; S.append([(-w*.55,c+h*.9,z),(-w,c+h*.35,z),(-w*.9,c,z),(w*.9,c,z),(w,c+h*.35,z),(w*.55,c+h*.9,z)])
        else: c-=.55+1.5*u; h=1.7*(1-u)**.8+.3; S.append([(-w*.85,c,z),(-w*.95,c-h*.3,z),(-w*.45,c-h,z),(w*.45,c-h,z),(w*.95,c-h*.3,z),(w*.85,c,z)])
    p.loft(S,tint=1 if top else 0,tints=(1,1,5) if top else (0,0,7),lift=.16,gap=.07,skip=0,split=.2,var=(0,0,0,6)); return S
z0,z1=HZc-6.6,HZc-34; jaw(True,z0,z1,3.6); jaw(False,z0,z1+1.5,3.2)
b=[]
for i in range(16): u=i/16*.86; z=(HZc-7.2)+(z1-HZc+7.2)*u; uu=(z-z0)/(z1-z0); uu=max(uu,0); b.append((0,FY-2.65-4.6*uu**1.5+(2.0*(1-uu)**.8+.35)*.9+.55,z))
b=A(b); b1=smooth(b[5:],20); g=np.gradient(b1,axis=0); bn=np.cross(X,g); bn=bn/np.linalg.norm(bn,axis=1,keepdims=True); bn*=np.sign(bn[:,1:2])
q=Pen((0,FY+.1,HZc-7.0),(0,0,-1),Y).to(b1[0],g[0],bn[0],k1=.9,k2=.9); q.P+=list(b1[1:]); q.N+=list(bn[1:]); q.lay(p,W*.82,thick=.26); b=smooth(q.P,26)
for i in range(3,24,3):
    for s in (-1,1): beam(p,b[i]+A([s*1.7,-.35,0]),b[i]+A([s*.7*(1-i/30),-1.1,0]),.22,.3,layer=2,solid=False)
bowl(p,(0,FY-8.2,z1+9),(0,-1,0),.95,seg=18); p.chain((0,FY-4.6,z1+9),(0,FY-7.2,z1+9),0,link=.45)
# the crest: three long plumes that stream back over the neck
for s,l,h in ((0,30,6.5),(-1,23,4.2),(1,23,4.2)):
    q=smooth([(s*2.2,RY+3.0,HZc+1.0),(s*3.4,RY+h,HZc+8),(s*4.8,RY+h+.8,HZc+l*.62),(s*6.0,RY+h-2.6,HZc+l)],18)
    for i in range(len(q)-1): k=1-i/19; beam(p,q[i],q[i+1]+(q[i+1]-q[i])*.05,1.7*k+.2,.34,layer=[0,0,6][i%3],tint=[7,1][i%2],bevel=.07,solid=False)
    for i in range(3,17,3): 
        for g in (-1,1): slat(p,q[i],q[i]+A([g*2.0,-.3,3.2]),.9,Y,th=.1,layer=0,tint=7,tip=.3,rib=False)
# ------------------------------------------------ the tail: a fan of slats on a long boom
TE=47.0
for i in range(8): z=19+i*3.35; k=1-i/9; beam(p,(0,4.6-.1*i,z),(0,4.5-.1*i,z+3.5),2.3*k+.7,1.9*k+.6,layer=[6,0][i%2],tint=0,bevel=.2)
for i in range(11):
    a=(i-5)*5.6; r=math.radians(a); d=A([math.sin(r),-.045-.004*abs(a),math.cos(r)]); o=A([math.sin(r)*3.0,5.05-.16*abs(i-5)-.1*(i%2),17.6]); L=(29.5 if abs(i-5)>1 else 25.4)-abs(a)*.16; slat(p,o,o+d*L,3.0,Y,th=.26,layer=6 if i%5==0 else 0,tint=0 if i in (0,5,10) else [7,0][i%2],tip=1.25,solid=True)
for s in (-1,1): p.tube(smooth([(0,3.4,31),(s*6,3.3,30.3),(s*11.2,2.9,28.6)],10),.2,layer=2); p.tube(smooth([(0,3.0,41),(s*7,2.9,40),(s*14,2.2,37.6)],10),.2,layer=2); p.piston((s*2.6,2.0,17),(s*8.0,3.4,29.8),.3)
# its road: off the back, along the fan, over the end and home below
q=Pen((0,BY+.1,13.6),(0,0,1),Y).to((0,6.15,26),(0,-.05,1),Y,k1=.8,k2=.8); q.to((0,5.35,43.6),(0,-.02,1),Y); q.move(math.pi*2.75,bend=-178.85); e=q.p.copy(); q.to((0,.15,31),(0,-.02,-1),-Y); q.to((0,-3.4,14.5),unit((0,-.32,-1)),(0,-1,.32),k1=.8,k2=.8).to((0,-6.1,1.0),(0,0,-1),-Y,k1=.9,k2=.9).go(3.0); tailP,tailN=A(q.P),A(q.N); p.road(tailP,tailN,W,thick=.3)
for i in range(4,len(tailP)-2,3):
    P,n=tailP[i],tailN[i]
    if n[1]<-.8:
        for s in (-1,1): beam(p,P-n*.35+X*s*1.9,P-n*(1.9 if P[2]>12 else 1.2)+X*s*.7,.26,.34,layer=2,solid=False,up=Z)
for s in (-1,1): p.cyl((s*2.6,2.6,45.4),(s*3.2,2.6,45.4),2.0,layer=6,seg=24); beam(p,(s*2.85,3.4,40),(s*2.85,2.9,45.6),.6,1.0,layer=0,tint=1)
# mast and hook over the root of the tail
qm=smooth([(-3.4,6.6,16.4),(-4.4,15,17.6),(-2.4,20.6,19.4),(0,21.8,20.6)],10)
for a,b_ in zip(qm[:-1],qm[1:]): beam(p,a,b_+(b_-a)*.05,.5,.6,layer=0,tint=1,bevel=.1,solid=False)
hook(p,(0,18.8,21.0),qm[-1]); pole(p,(3.4,7,13.6),qm[4],.09)
# a hook over the break in the left wing, on a jib from the wrist
k=28; gp=ql[k]; jb=ql[22]-nrl[22]*.8; hk=gp+A([-1.0,9.4,-.5]); mid_=jb+A([-3.8,8.6,1.0]); beam(p,jb+A([-3.0,-.6,0]),mid_,.5,layer=0,tint=1,solid=False); beam(p,jb+A([-.4,-.6,0]),jb+A([-3.2,-.5,0]),.6,layer=6); beam(p,mid_,hk+A([0,2.2,.0]),.42,layer=0,tint=1,solid=False); hook(p,hk,hk+A([0,2.2,0])); pole(p,ql[17]-nrl[17]*.8+A([-2.9,0,0]),mid_,.08); beam(p,ql[17]-nrl[17]*.9+A([-.4,0,0]),ql[17]-nrl[17]*.8+A([-3.0,0,0]),.3,layer=6,solid=False)
# a hook between the gallery and the head
beam(p,(3.4,FY-.8,-28.0),(4.6,FY+2.6,-24.6),.4,layer=2); hook(p,(4.6,FY+1.4,-22.6),(4.6,FY+2.6,-24.6))
# little things on the back: a chart box, coils, lamps
p.box((-2.6,BY+.55,9.6),(1.4,1.1,2.2),layer=5,bevel=.12); p.box((2.7,BY+.4,-9.0+18),(1.2,.8,1.6),layer=0,tint=7,bevel=.12)
for s in (-1,1): p.cyl((s*3.3,BY,14.2),(s*3.3,BY+2.4,14.2),.16,layer=6,seg=8); bowl(p,(s*3.3,BY+2.84,14.2),(0,0,1),.42,seg=12); bowl(p,(s*16.6,3.9,-16.2),(0,0,-1),.42,seg=12); vine(p,(s*17.3,1.2,-12),3.0,seed=70+s,tint=2,out=(s*.4,0,0))
chainlets(p,(-9,2.4,38.2),4,3.2,(2.0,.05,.4),seed=5); chainlets(p,(9,2.4,38.2),4,3.2,(-2.0,.05,.4),seed=6)
# ------------------------------------------------ marks
M=p.mark
for i,s in enumerate((-1,1)): M(f'hip{i}',(s*HX,0,HZ),(s,0,0))
for s,n in ((-1,'l'),(1,'r')): M('perch_'+n,(s*13.6,2.32,-12.6),(-s,0,0)); M('perch_tip'+n,(s*11.4,14.5,43.0),(0,0,-1))
M('perch_back',(0,BY,4.0),(0,0,-1)); M('perch_gallery',(3.2,GY,gz+8.0),(-.3,0,-1)); M('perch_porch',(-2.4,FY,-29.6),(.2,0,-1)); M('perch_tail',(2.7,BY,12.6),(-.4,0,1))
M('clamp_a',(11.4,14.5,45.4),(0,0,1)); M('clamp_b',(0,GY,gz+7.0),(0,0,-1)); k=int(np.argmin(abs(tailP[:,2]-29)+100*(tailN[:,1]>0))); M('clamp_c',tailP[k],(0,0,-1),tailN[k])
M('gate',(0,FY,-34.3),(0,0,-1)); M('heart',(0,FY+1.8,HZc),(0,0,1))
M('anchor_collar',(0,GY+3.0,gz+16.2)); M('anchor_tipr',(12.0,23.1,44.8)); M('anchor_tipl',(-12.0,23.1,44.8)); M('anchor_tail',(0,18.8,21.0)); M('anchor_gap',hk); M('anchor_head',(4.6,FY+1.4,-22.6))
k=20; M('spark_crest',qr[k]+nrr[k]*.6,dr[k],nrr[k]); M('spark_tipl',(-13.6,15.1,46.8)); M('spark_beak',b[23]+Y*.65,(0,0,-1)); k=len(tailP)-3; M('spark_belly',tailP[k]+tailN[k]*.6,(0,0,-1),tailN[k])
M('spark_shoulder',(-16.2,2.92,-15.4)); M('spark_lantern',(6.7,FY+.6,HZc+.4)); k=int(np.argmin(abs(neckP[:,1]-(GY-9)))); M('spark_neck',neckP[k]+neckN[k]*.6,neckP[k+1]-neckP[k],neckN[k]); M('spark_gallery',(-4.4,GY+.6,gz-.6))
for i,(P,N,k) in enumerate(((neckP,neckN,int(len(neckP)*.42)),(qr,nrr,36),(tailP,tailN,int(len(tailP)*.78)),(neckP,neckN,int(len(neckP)*.8)))): M(f'mite_{i}',P[k],P[k+1]-P[k],N[k])
M('jet_a',(-5.4,2.4,-9.6),(0,0,-1),(-.5,1,.1)); M('jet_b',(-5.5,GY-6,gz+1.0),(0,0,1),(-1,.2,.2)); M('drip',(0,-7.5,0)); M('ears',(0,FY+5,HZc)); M('tree0',(3.0,BY,6))
# ------------------------------------------------ what the wind turns
def rotor(name,R,n,tint,s=1):
    d=Part(name,seed=3); d.lathe((0,0,.9),-Z,[(0,-.2),(1.2,0),(1.25,.8),(.9,1.6),(.3,2.4),(0,2.5)],seg=18,layer=6,solid=False)
    for i in range(n):
        a=i*2*math.pi/n; v=A([math.cos(a),math.sin(a),0]); t=A([-math.sin(a),math.cos(a),0]); slat(d,v*1.0,v*R,R*.42,unit(Z*.8*s+t*.6),th=.14,layer=[0,0,6][i%3],tint=[tint,4,0][i%3],tip=1.35,rib=i%2==0)
    d.ring((0,0,0),Z,R+.12,.24,.4,layer=6,seg=36,solid=False); return d
cups=Part('cups',seed=2); cups.cyl((0,0,0),(0,2.6,0),.16,layer=6,seg=8,solid=False)
for i in range(4): a=i*math.pi/2; v=A([math.cos(a),0,math.sin(a)]); t=A([-math.sin(a),0,math.cos(a)]); pole(cups,Y*2.4,Y*2.4+v*2.4,.09); cups.lathe(Y*2.4+v*2.6,t,[(0,-.2),(.3,-.15),(.6,.1),(.75,.55)],seg=20,layer=6,solid=False); cups.lathe(Y*2.4+v*2.6,t,[(.72,.55),(.55,.14),(.3,-.06),(0,-.12)],seg=12,layer=0,tint=5,solid=False)
def pennant(name,L,seed,tint):
    d=Part(name,seed=seed); d.chain((0,0,0),(0,-L,0),0,link=.55)
    for i in range(int(L/1.7)): 
        y=-1.0-i*1.7; k=1-i*1.7/L*.45; d.tris(*(lambda T:(T+[T[0],T[2],T[1]],[Z]*3+[-Z]*3))([A([0,y+.55,0]),A([0,y-.75,0]),A([1.9*k*(1 if i%2 else -1),y-.2,.25])]),layer=0,tint=[tint,4][i%2])
    d.lathe((0,-L-.9,0),Y,[(0,0),(.5,.08),(.58,.4),(.25,1.0),(0,1.05)],seg=10,layer=6,solid=False); return d
spins=[rotor('rotor_l',5.6,10,1),rotor('rotor_r',5.6,10,1,-1),rotor('whirl',2.7,7,2),cups,pennant('pen_a',11,1,1),pennant('pen_b',13,2,7),pennant('pen_c',11,3,1)]
SPIN=dict(rotor_l=dict(p=[-12.6,12.6,-17.6],axis=[0,0,1],rate=.8),rotor_r=dict(p=[12.6,12.6,-17.6],axis=[0,0,1],rate=-.8),whirl=dict(p=[0,FY-6.4,-27.2],axis=[0,0,1],rate=1.7),cups=dict(p=[0,RY+5.6,HZc],axis=[0,1,0],rate=1.5),
 pen_a=dict(p=[-12.6,1.9,37.2],axis=[1,0,.3],amp=.22,freq=.9),pen_b=dict(p=[0,FY-6.4+3.0,-41.5],axis=[1,0,.2],amp=.16,freq=.7,off=1.0),pen_c=dict(p=[12.6,1.9,37.2],axis=[1,0,-.3],amp=.22,freq=.85,off=.6))
# ------------------------------------------------ legs: bird bones
def bone(name,L,seed,tint,drum,tongue_=False):
    r=2.4; d=Part(name,seed=seed); z0,z1=2.2,L-(1.6 if drum else 2.2); n=int((z1-z0)/4.6); S=[]
    for i in range(n+1):
        t=i/n; z=-(z0+(z1-z0)*t); k=1-.30*math.sin(t*math.pi)-.12*t; w=1.75*k; S.append([(-w,1.35,z),(-w*1.15,.1,z),(-w*.6,-1.9*k,z),(w*.6,-1.9*k,z),(w*1.15,.1,z),(w,1.35,z)])
    d.loft(S,tint=tint,tints=(tint,tint,1-tint if tint<2 else 0),lift=.2,gap=.08,skip=.03,split=.4,var=(0,0,0,6,3))
    m=int((z1-z0)/2.3)
    for i in range(m+1):       # ribs that carry the road
        z=-(z0+(z1-z0)*i/m); d.box((0,1.84,z),(4.5,.56,.42),layer=6 if i%3==0 else 2,bevel=.07,solid=False)
        for s in (-1,1): beam(d,(s*2.05,1.6,z),(s*1.15,-.5,z-.02),.24,.34,layer=2,solid=False,up=Z)
    for s in (-1,1): beam(d,(s*2.12,1.55,-z0),(s*2.12,1.55,-z1),.28,.42,layer=0,tint=1,bevel=.06,solid=False)
    end=-L if not tongue_ else -(L-1.4); zs=np.linspace(0,end,int(abs(end)/2.4)); d.road([(0,r,z) for z in zs],Y,W,flow=-1)
    if drum:
        q,nn=arc((0,0,-L),r,90,-125,(0,0,-1),(0,1,0),8); d.road(q,nn,W,thick=.3,flow=-1); d.cyl((-W/2-.9,0,-L),(W/2+.9,0,-L),r-.35,layer=2,bevel=.2,seg=28)
        for s in (-1,1):
            d.cyl((s*(W/2+.3),0,-L),(s*(W/2+1.1),0,-L),r+.55,layer=0,tint=0,bevel=.3,seg=30); d.ring((s*(W/2+1.1),0,-L),X,r+.2,.4,.3,layer=6,seg=30,solid=False); d.cyl((s*(W/2+1.0),0,-L),(s*(W/2+1.7),0,-L),1.0,layer=6,seg=16)
            for a in range(8): v=math.radians(a*45); beam(d,(s*(W/2+1.15),math.cos(v)*.9,-L+math.sin(v)*.9),(s*(W/2+1.1),math.cos(v)*2.4,-L+math.sin(v)*2.4),.3,.24,layer=6,solid=False,up=X)
            beam(d,(s*(W/2+.55),-.2,-L+5.6),(s*(W/2+.6),0,-L+1.2),.7,2.0,layer=0,tint=1,up=Y)
    # tendons: a long ram and cables over a small wheel, feathered cuffs at the thick end
    d.piston((0,-2.5,-3.6),(0,-2.5,-L*.52),.42); beam(d,(0,-.8,-L*.56+1.4),(0,-2.3,-L*.56),.55,layer=0,tint=1,solid=False); beam(d,(0,-1.0,-L*.56-1.4),(0,-2.3,-L*.56),.4,layer=2,solid=False); beam(d,(0,-1.0,-3.2),(0,-2.7,-3.7),.8,1.0,layer=6); beam(d,(0,-1.0,-L*.95+.6),(0,-1.9,-L*.95),.5,layer=6,solid=False); d.cyl((-.5,-2.2,-L*.56),(.5,-2.2,-L*.56),.85,layer=6,seg=16,solid=False)
    for s in (-.35,.35): d.tube([(s,-2.9,-L*.56),(s,-2.35,-L*.75),(s,-1.6,-L*.95)],.08,seg=5,layer=2)
    for i in range(7):
        for s in (-1,1): c=A([s*1.95,.7,-3.2-i*1.9]); slat(d,c,c+A([s*.75,-1.6,-3.4]),1.5,(s,.35,.1),layer=0,tint=[0,4,1][i%3],tip=.35,rib=False,th=.14)
    return d
def claw():
    d=Part('foot',seed=9); d.lathe((0,-3.2,0),Y,[(0,.2),(2.6,.2),(3.2,.6),(3.0,1.2),(2.2,1.9),(1.7,2.8),(1.7,3.4),(0,3.4)],seg=26,layer=6); d.ring((0,-2.2,0),Y,3.3,.4,.4,layer=0,tint=1,seg=26,solid=False); d.lathe((0,-.4,0),Y,[(1.4,.02),(2.25,0),(2.3,.05),(2.3,.6),(1.5,1.4),(0,1.6)],seg=20,layer=0,tint=0)
    for a,L in ((0,9.5),(-42,8.4),(42,8.4),(118,5.0),(-118,5.0)):      # +z is the way it walks: three long toes, two spurs
        v=A([math.sin(math.radians(a)),0,math.cos(math.radians(a))]); q=smooth([v*1.6-Y*1.4,v*L*.35-Y*1.0,v*L*.72-Y*2.3,v*L-Y*2.75],8)
        for i in range(7): k=1-i/9; d.box((q[i]+q[i+1])/2,(1.7*k+.1,1.25*k+.1,np.linalg.norm(q[i+1]-q[i])+.12),R=look(q[i+1]-q[i]),layer=[0,6][i%2],tint=0,bevel=.16)
        cone(d,q[-1],q[-1]+v*1.7-Y*.55,.42,.04,8,layer=2); d.piston(v*1.4+Y*.2,q[3]+Y*.7,.2)
        if abs(a)<50: slat(d,v*2.0-Y*.1,q[4]+Y*.75,1.2,Y,layer=0,tint=1,tip=.5,th=.14,rib=False)
    return d
def hipjoint():
    r=2.4; d=Part('coxa',seed=1); an=np.radians(np.linspace(-14,194,22)); o=[(math.cos(a)*4.6,math.sin(a)*4.6) for a in an]; prism(d,o,.9,2.18,layer=3)
    for a in an[1:-1:3]: d.lathe((math.cos(a)*4.1,2.18,math.sin(a)*4.1),Y,[(.2,0),(.17,.05),(0,.05)],seg=6,layer=2,solid=False,smooth=False)
    q=[A([math.cos(a)*4.66,1.5,math.sin(a)*4.66]) for a in an]; d.tube(q,.2,seg=6,layer=6)
    d.road([(0,r,4.8),(0,r,2.4),(0,r,0)],Y,W,flow=-1); q,nn=arc((0,0,0),r,90,-100,(0,0,-1),(0,1,0),8); d.road(q,nn,W,thick=.3,flow=-1); d.cyl((-W/2-1.1,0,0),(W/2+1.1,0,0),r-.35,layer=2,bevel=.2,seg=28)
    for s in (-1,1):
        d.cyl((s*(W/2+.35),0,0),(s*(W/2+1.4),0,0),r+.7,layer=0,tint=0,bevel=.3,seg=30); d.ring((s*(W/2+1.4),0,0),X,r+.3,.45,.3,layer=6,seg=30,solid=False); d.cyl((s*(W/2+1.3),0,0),(s*(W/2+2.0),0,0),1.2,layer=6,bevel=.2,seg=16)
        for a in range(8): v=math.radians(a*45+22); beam(d,(s*(W/2+1.45),math.cos(v)*1.1,math.sin(v)*1.1),(s*(W/2+1.42),math.cos(v)*2.4,math.sin(v)*2.4),.3,.24,layer=6,solid=False,up=X)
        beam(d,(s*(W/2+.9),.6,2.2),(s*(W/2+.9),.9,4.2),1.0,1.4,layer=0,tint=1); beam(d,(s*1.0,-1.8,0),(s*1.0,.8,3.4),.7,.9,layer=2)
    return d
legs=[hipjoint(),bone('thigh',TH,5,0,True),bone('shin',SH,6,0,False,True),claw(),tongue('tongue',tint=0)]
W_=lambda P,a,b,k:[[*map(float,q),'r'] for q in P[a:b:k]]
WAYS=dict(a=[[0,BY,-9.0],[2.2,BY,-6.9,'w']]+W_(qr,1,26,3)+W_(qr,33,44,3)+[[11.4,14.5,44.2,'w']],
 b=[[0,BY,-6]]+W_(neckP,1,int(np.argmin(abs(neckP[:,1]-(GY+6.5)))),4)+[[2.6,GY,gz+6.0,'d',2.4]],
 head=[[0,BY,-6]]+W_(neckP,1,len(neckP),4)+[[0,FY,-33,'w'],[0,FY,-36.6,'w']],
 c=[[0,BY,10]]+W_(tailP,1,int(np.argmin(abs(tailP[:,2]-29)+100*(tailN[:,1]>0)))+1,4),
 over=[[13.6,2.32,-11.8],[9.2,2.4,-11.8,'r'],[5.75,5.3,-11.8,'r'],[2.0,BY,-11.8,'r',2.2]])
BODIES={'heron':([hull]+spins+legs,dict(thigh=TH,shin=SH,ankle=3.2,r=2.4,curl=5.0,hips=[(s*HX,0,HZ) for s in (-1,1)],outs=[[s*.34,.94] for s in (-1,1)],paints=PAINTS,spin=SPIN,ways=WAYS,look=dict(clean=.62,moss=.22),walk=dict(stand=74,rest=20,reach=20,rest_reach=50,stride=34,swing=.36,lift=14,speed=5.0,splay=1.0,offs=[0,.5])))}
if __name__=='__main__':
    ps,ex=BODIES['heron']; shade(ps,rays=28,home=True); write_glb(OUT,ps,ex)
