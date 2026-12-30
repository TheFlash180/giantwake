"""Marrow: six legs, a long low back with a cistern on it, and a ribcage of arches. Carries the rain."""
from legs import *
_c=Part.chain
from extras import pole
Part.chain=_c
def boards(p,x0,x1,z0,z1,y,n,th=.14,along='x',trim=0,seed=1):
    """loose boards over a solid floor: every one a little different, their ends not quite in line. Only to be seen"""
    g=np.random.default_rng(seed)
    for i in range(n):
        q=g.uniform(-.09,.05,2); d=-abs(g.normal(0,.012))
        if along=='x': w=(z1-z0)/n; p.box(((x0+x1)/2+(q[1]-q[0])/2,y-th/2+d,z0+w*(i+.5)),(x1-x0+q[0]+q[1],th,w-.07),layer=5,tint=2,bevel=.035,solid=False,cell=5.3)
        else: w=(x1-x0)/n; p.box((x0+w*(i+.5),y-th/2+d,(z0+z1)/2+(q[1]-q[0])/2),(w-.07,th,z1-z0+q[0]+q[1]),layer=5,tint=2,bevel=.035,solid=False,cell=5.3)
def slab(p,c,s,**k):      # the solid of a box and nothing to see
    q=Part('x'); q.box(c,s,bevel=0,lite=True); p.solid(np.concatenate(q.col))
OUT=__file__.rsplit('/',1)[0]+'/../game/assets/models/marrow.glb'
r=2.4; W=4.4
hull=Part('hull',seed=11); T=0
# --- the body
def sec(z,hw,top,bot): 
    return [(-hw*.82,top,z),(-hw,top-2.2,z),(-hw,0,z),(-hw*.78,bot*.62,z),(-hw*.34,bot,z),(hw*.34,bot,z),(hw*.78,bot*.62,z),(hw,0,z),(hw,top-2.2,z),(hw*.82,top,z)]
ZS=[-37,-33,-28,-22,-16,-11,-5,0,5,11,16,22,28,33,38]
def prof(z):
    t=abs(z)/38; hw=7.6 if abs(z)<30 else 7.6-(abs(z)-30)*.28; return hw,12.0,-7.5+2.8*t*t
S=[sec(z,*prof(z)) for z in ZS]
hull.loft(S,layer=0,tint=0,tints=(0,0,0,1),lift=.3,gap=.12,skip=.05,var=(0,0,0,0,1,3))
# the deck: planks laid over the top plates
for i,z in enumerate(np.arange(-34,35,3.4)):
    slab(hull,(0,12.42,z),(10.6,.22,3.1)); boards(hull,-5.3,5.3,z-1.7,z+1.7,12.53,3,th=.2,seed=i)
    for s in (-1,1): hull.box((s*4.2,12.2,z),(.4,.36,3.42),layer=2,bevel=.05,solid=False)      # the bearers they lie on
for sx in (-1,1):
    hull.box((sx*6.05,12.75,0),(.7,1.1,70),layer=2,bevel=.12)                                   # gunwales
    for z in ZS[1:-1:2]: hull.bolts((sx*7.9,-1.5,z),(sx*7.9,8.5,z),6,(sx,0,0),r=.17)
# --- shoulders
HIPS=[(sx*14.5,0,z) for z in (-22,0,22) for sx in (-1,1)]
for (x,_,z) in HIPS:
    s=np.sign(x)
    hull.box((s*11.2,-.6,z),(8.6,4.4,11.4),layer=0,tint=1,bevel=.45)
    hull.box((s*12.6,1.87,z),(9.2,.62,11.8),layer=3,tint=0,bevel=.15)
    hull.lathe((x,-3.6,z),(0,1,0),[(0,0),(3.4,0),(4.3,.9),(4.3,2.2),(0,2.2)],seg=28,layer=2)
    for q in (-1,1):
        hull.box((s*8.6,-4.3,z+q*3.8),(3.2,6.0,1.1),R=rot((0,0,1),-s*28),layer=2,bevel=.15)
        hull.piston((s*7.4,-5.5,z+q*2.0),(s*13.2,-2.6,z+q*2.6),.42)
    hull.bolts((s*16.9,2.2,z-5.2),(s*16.9,2.2,z+5.2),7,(0,1,0),r=.14)
# --- roads from the shoulders over the gunwale (front and rear pairs)
def over(s,z):
    a=[(s*x,2.55,z) for x in (10.6,10.2)]; n=[(0,1,0)]*2
    q,d=arc((s*10.25,4.55,z),2.05,-90,-180,(s,0,0),(0,1,0),9); a+=list(q); n+=list(-d)
    a+=[(s*8.2,y,z) for y in (6.5,8.5,10.3)]; n+=[(s,0,0)]*3
    q,d=arc((s*5.6,10.55,z),2.62,0,90,(s,0,0),(0,1,0),9); a+=list(q); n+=list(d)
    a+=[(s*4.6,13.17,z),(s*3.4,12.95,z)]; n+=[(0,1,0)]*2
    hull.road(a,A(n,float),W,thick=.3)
for z in (-22,22):
    for s in (-1,1): over(s,z)
# --- catwalks join the shoulders along each side, with gaps to hop
for s in (-1,1):
    for z in (-14.3,-11.0,-7.7,7.7,14.3): slab(hull,(s*10.4,2.0,z),(3.6,.4,2.5)); boards(hull,s*10.4-1.8,s*10.4+1.8,z-1.25,z+1.25,2.2,3,th=.2,seed=int(z*10+200)); [hull.box((s*x,1.88,z),(.3,.3,2.3),layer=2,bevel=.05,solid=False) for x in (9.2,11.7)]; hull.box((s*8.6,1.2,z),(2.6,.5,.5),R=rot((0,0,1),s*24),layer=2,bevel=.08,solid=False)
    hull.railing([(s*12.05,2.2,z) for z in (-15.4,-13.2,-12.1,-9.9,-8.8,-6.6)],h=1.1,r=.08)
# --- the hoop: right round the body, belly included
z=11.0; pts=[];nr=[]
def add(p,d): pts.extend(list(p)); nr.extend(list(d))
add([(x,13.2,z) for x in (0,-2.2,-4.2)],[(0,1,0)]*3)
q,d=arc((-5.0,10.0,z),3.2,90,180,(1,0,0),(0,1,0),9); add(q,d)
add([(-8.2,y,z) for y in (8,5,2,-1.4)],[(-1,0,0)]*4)
q,d=arc((-2.2,-2.0,z),6.0,180,270,(1,0,0),(0,1,0),7); q=q*A([1,1,1])+0; q[:,1]=-2.0+(q[:,1]+2.0)*1.05; add(q,d)
add([(0,-8.3,z)],[(0,-1,0)])
hm=[(-x,y,zz) for x,y,zz in pts[::-1][1:]]; hn=[(-a,b,c) for a,b,c in nr[::-1][1:]]
pts=pts+hm; nr=nr+hn
hull.road(pts,A(nr,float),W,thick=.3,flow=0)
# --- the cistern in its cradle, with the spiral
C=A([0,23.4,1.0]); CR=7.2; Z0,Z1=-13.0,15.0
hull.lathe((0,C[1],Z0),(0,0,1),[(0,0),(3.0,-.0),(5.2,.6),(6.6,1.9),(CR,3.6),(CR,24.4),(6.6,26.1),(5.2,27.4),(3.0,28),(0,28)],seg=40,layer=6,tint=3)
for z in (-9.6,-5.0,-.4,4.2,8.8,12.2): hull.ring((0,C[1],z),(0,0,1),CR+.24,.5,.55,layer=2,seg=40,solid=False)
for a in (-38,-14,14,38):       # sight glasses that glow as it fills
    d=A([math.sin(math.radians(a)),math.cos(math.radians(a)),0])
    for zc in (-7.3,-2.7,1.9,6.5): hull.box(C*A([1,1,0])+d*(CR+.02)+A([0,0,zc]),(1.0,.28,2.7),R=look((0,0,1),d),layer=2,bevel=.08,solid=False); hull.box(C*A([1,1,0])+d*(CR+.1)+A([0,0,zc]),(.55,.3,2.1),R=look((0,0,1),d),mat='glow',tint=1,bevel=.1,solid=False)
for z in (-9.5,2.0,12.0):
    for s in (-1,1):
        hull.box((s*5.6,15.6,z),(1.2,7.0,1.5),R=rot((0,0,1),-s*24),layer=2,bevel=.18); hull.piston((s*4.9,12.6,z+1.4),(s*6.9,19.6,z+1.4),.35)
n=int(360*1.5/7); a=np.radians(np.linspace(-90,-90+540,n)); zz=np.linspace(11.0,-9.0,n); d=np.stack([np.cos(a),np.sin(a),0*a],1); sp=A([0,C[1],0])+d*(CR+.62); sp[:,2]=zz
# run up from the deck into the underside of the drum
hull.road(sp,d,W,thick=.34)
hull.mark('spiral_in',sp[0],(0,0,-1),d[0])
# a quarter pipe that throws you up into the spiral
q,dd=arc((0,17.4,14.6),4.3,-90,40,(0,0,-1),(0,1,0),8)
# --- arches along the back
for i,z in enumerate((-33,-27.5,19.5,25,30.5,35.5)):
    h=[21,24,30,27,23,19][i]; q=smooth([(-6.6,12,z),(-8.6,12+h*.28,z),(-6.4,12+h*.55,z),(0,12+h*.64,z),(6.4,12+h*.55,z),(8.6,12+h*.28,z),(6.6,12,z)],26)
    for k in range(len(q)-1):
        a,b=q[k],q[k+1]; m=(a+b)/2; hull.box(m,(1.5,np.linalg.norm(b-a)+.22,.95),R=look((0,0,1),b-a)@np.eye(3),layer=4 if k%6 in (0,) else 3,tint=4,bevel=.2,solid=True)
    for k in (4,12,20): hull.box(q[k],(2.1,1.5,1.5),R=look((0,0,1),q[k+1]-q[k]),layer=6,bevel=.22,solid=False)
    for k in (8,16): hull.chain(q[k],q[k]+A([0,-4.5-(i%3),0]),.0,link=.5); hull.lathe(q[k]+A([0,-5.6-(i%3),0]),(0,1,0),[(0,.12),(.44,.10),(.60,-.02),(.66,.02),(.60,.16),(.47,.34),(.40,.62),(.36,.86),(.26,1.02),(.12,1.10),(.10,1.24),(0,1.26)],seg=20,layer=6,solid=False); hull.lathe(q[k]+A([0,-5.75-(i%3),0]),(0,1,0),[(0,0),(.11,.05),(.14,.16),(.06,.28),(0,.3)],seg=10,layer=2,solid=False)
# rails to swing the eye along
for s in (-1,1): hull.tube(smooth([(s*8.6,18,-33),(s*8.9,19,-28),(s*9.3,17.5,-14),(s*9.3,17.5,10),(s*9.2,20,20),(s*8.8,19,30),(s*8.4,17.4,36)],50),.17,layer=2)
# --- tail: a stern gallery with the first clamp
slab(hull,(0,9.0,41.2),(11,1.0,7.4)); hull.box((0,8.92,41.2),(10.7,.84,7.1),layer=2,bevel=.1,solid=False); boards(hull,-5.5,5.5,37.5,44.9,9.5,7,th=.18,seed=4); hull.box((0,7.6,40.0),(8.6,2.2,5.4),layer=2,bevel=.3)
for s in (-1,1): hull.box((s*5.2,10.1,41.2),(.5,1.2,7.4),layer=2,bevel=.1); hull.piston((s*3.6,2.5,37.5),(s*4.4,7.4,43.4),.4)
for k,(x,y,zc) in enumerate(((3.0,11.2,36.8),(-3.0,10.2,37.6))): slab(hull,(x,y,zc),(3.4,.6,2.2)); boards(hull,x-1.7,x+1.7,zc-1.1,zc+1.1,y+.3,2,th=.18,seed=k); [hull.box((x+q*1.3,y-.08,zc),(.36,.4,2.0),layer=2,bevel=.06,solid=False) for q in (-1,1)]; [hull.box((x+q*1.3,(y+9.3)/2-.1,zc+.6),(.3,y-9.4,.3),layer=2,bevel=.05,solid=False) for q in (-1,1)]
# --- neck and head
for i in range(7):
    t=i/6; hull.box((0,8.8-t*1.2,-38.5-t*13),(8.2-t*1.4,6.6-t*1.2,2.5),layer=[0,1][i%2],tint=i%2,bevel=.5)
q=[(0,12.95,-33.4),(0,12.85,-36),(0,12.5,-39),(0,12.0,-43),(0,11.5,-47),(0,11.4,-49.8),(0,11.75,-51.4),(0,12.3,-53.0),(0,12.76,-54.4),(0,12.85,-55.4),(0,12.82,-56.4)]; hull.road(q,A([0,1.,0]),W,thick=.4)
hd=[(-52,4.2,10.4,3.0),(-55,6.6,11.6,.8),(-60,7.6,12.0,-.8),(-65,6.8,11.4,-.2),(-69,4.6,9.6,1.6),(-71.5,2.2,7.6,3.6)]
hull.loft([[(-w*.8,t,z),(-w,t-2.2,z),(-w,(t+b)/2-1,z),(-w*.6,b,z),(w*.6,b,z),(w,(t+b)/2-1,z),(w,t-2.2,z),(w*.8,t,z)] for z,w,t,b in hd],layer=0,tint=1,tints=(1,1,0),lift=.34,gap=.12,skip=0,var=(0,0,1,3))
for s in (-1,1):
    hull.lathe((s*5.9,7.0,-66.6),(s*.75,0,-1),[(0,-.8),(2.3,-.8),(2.5,.2),(2.5,.9),(2.05,1.0),(1.9,.5),(0,.5)],seg=26,layer=6)
    hull.lathe((s*5.9,7.0,-66.6),(s*.75,0,-1),[(1.85,.52),(1.5,.95),(0,1.15)],seg=22,mat='glow',tint=0,solid=False)
    # rain horns
    hp=smooth([(s*4.6,11,-60),(s*6.8,16,-58.5),(s*8.2,22,-60.5),(s*8.8,27,-64.5)],14)
    for k in range(len(hp)-1): hull.cyl(hp[k],hp[k+1],.95-.045*k,.95-.045*(k+1),seg=20,layer=6,bevel=.02)
    dv=unit(hp[-1]-hp[-2]); hull.lathe(hp[-1],dv,[(.45,-.2),(.7,.4),(1.5,1.6),(2.2,2.15),(2.7,2.5),(2.82,2.62),(2.75,2.75),(2.5,2.7),(2.0,2.2),(1.3,1.7),(.4,.6)],seg=36,layer=6)
# the crown: a round floor with the heart's cradle
hull.lathe((0,11.6,-60.5),(0,1,0),[(0,0),(5.6,0),(5.9,.3),(5.9,.9),(5.7,1.1),(0,1.1)],seg=36,layer=3,tint=0)
for a in range(0,360,45):
    v=math.radians(a+22.5); x,zc=math.cos(v)*5.4,math.sin(v)*5.4
    if zc>3.9 and abs(x)<3: continue
    hull.box((x,14.2,-60.5+zc),(.8,3.4,.8),R=rot((0,1,0),-a-22.5),layer=4,tint=4,bevel=.15); hull.box((x*.97,16.1,-60.5+zc*.97),(1.1,.6,1.1),R=rot((0,1,0),-a-22.5),layer=6,bevel=.14)
hull.lathe((0,12.7,-60.5),(0,1,0),[(0,0),(1.9,0),(1.9,.35),(1.3,.6),(1.1,1.2),(1.3,1.45),(1.0,1.5),(0,1.3)],seg=36,layer=6)
# --- marks: what the game needs to find
M=hull.mark
for i,h in enumerate(HIPS): M(f'hip{i}',h,(np.sign(h[0]),0,0))
M('perch_sl',(-11.5,2.4,5.2),(1,0,0));M('perch_sr',(11.5,2.4,5.2),(-1,0,0));M('perch_deck',(0,12.6,19.0),(0,0,-1));M('perch_neck',(0,13.0,-31),(0,0,-1));M('perch_stern',(0,9.6,40.2),(0,0,1))
for s in (-1,1):
    M(f'perch_f{s}',(s*11.5,2.4,-27.0),(-s,0,0)); M(f'perch_r{s}',(s*11.5,2.4,27.0),(-s,0,0))
M('clamp_a',(0,9.5,42.6),(0,0,1),(0,1,0));M('clamp_b',(0,-8.3,11.0),(1,0,0),(0,-1,0));k=int(n*.985);M('clamp_c',(0,C[1]+CR+.3,-9.0),(0,0,-1),(0,1,0))
M('gate',(0,11.3,-49.6),(0,0,-1));M('heart',(0,14.2,-60.5),(0,0,1))
for i,p in enumerate(((0,13.3,30.5),(3.2,10.2,43.2),(0,31.7,4.0),(-10.4,2.9,-11.0),(0,33.0,19.5),(3.7,13.4,-63.2),(0,11.2,-69.0),(10.4,2.9,14.3))): M(f'spark_{i}',p)
for i,(t,fz) in enumerate(((.36,1),(.72,1))): k=int(n*t); M(f'mite_{i}',sp[k],unit(sp[k+1]-sp[k]),d[k])
M('mite_2',(-8.2,3.5,11.0),(0,1,0),(-1,0,0));M('mite_3',(8.2,3.5,11.0),(0,1,0),(1,0,0))
M('drip',(0,-7,0));M('horn_l',hp[-1]*A([-1,1,1]),(0,.4,-1));M('horn_r',hp[-1],(0,.4,-1))
for i,(x,y,zc) in enumerate(((-4.6,12.6,-29.5),(4.4,12.6,-17.5),(-4.5,12.6,27.6),(4.6,12.6,33.2),(-3.5,12.6,-15.5))): M(f'tree{i}',(x,y,zc))
parts=[hull,coxa('coxa',tint=1),limb('thigh',30,tint=0,seed=5),limb('shin',38,tint=1,seed=6,drum=False,tongue=True,taper=.72),foot('foot',tint=0),tongue('tongue',tint=1)]
if __name__=='__main__':
    shade(parts,home=True); write_glb(OUT,parts,dict(thigh=30,shin=38,ankle=3.2,r=r,curl=5.0,hips=HIPS,walk=dict(stand=40,rest=13,reach=20,rest_reach=33,stride=20,swing=.36,lift=8,speed=5.5,splay=1.18,offs=[0,.5,.54,.04,.08,.58])))
