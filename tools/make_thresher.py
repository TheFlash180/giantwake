"""Thresher: a reaping machine, a reed organ and a centipede in one. Four bodies walk in line: a head with the reel and the organ crown,
two drum bodies with a cyclone each, and a tail with the great rake wheel. Carries growth.
Paints: 0 deep green 1 sage 2 straw 3 brass yellow 4 cream 5 barn red 6 dark 7 leaf"""
from extras import *
DIR=__file__.rsplit('/',1)[0]+'/../game/assets/models/'
W=4.4; HX=13.0; HZ=8.5; ZE=14.6; TH,SH=20.,26.
PAINTS=['2c5a3c','7f9a55','caa24a','b57a22','d8cfae','96402a','26302c','5f9a2e']
VAR=(0,0,0,0,1,3)
def side_sec(s,z,x0,x1,top,bot):
    q=[(s*x0,top,z),(s*x0,bot*.8,z),(s*(x0+.8),bot,z),(s*(x1-1.4),bot,z),(s*x1,bot*.35,z),(s*x1,top,z)]
    return q if s>0 else q[::-1]
def body_sec(z,hw,top,bot,ch=1.4):
    return [(-hw+ch*.5,top,z),(-hw,top-ch*.6,z),(-hw,bot*.35,z),(-hw*.72,bot*.85,z),(-hw*.3,bot,z),(hw*.3,bot,z),(hw*.72,bot*.85,z),(hw,bot*.35,z),(hw,top-ch*.6,z),(hw-ch*.5,top,z)]
def shoulder(p,s,z,tint=0,wall=8.2):
    p.box((s*11.2,-.6,z),(6.6,4.3,8.8),layer=0,tint=tint,bevel=.45); p.box((s*12.9,1.86,z),(9.6,.62,9.4),layer=3,bevel=.15)
    p.lathe((s*HX,-3.7,z),Y,[(0,0),(3.0,0),(4.1,1.0),(4.1,2.3),(0,2.3)],seg=24,layer=2)
    for q in (-1,1):
        beam(p,(s*8.4,-3.9,z+q*3.6),(s*14.2,-1.8,z+q*3.9),.9,layer=2); p.piston((s*7.4,-3.6,z+q*1.7),(s*12.6,-3.2,z+q*2.0),.38)
        beam(p,(s*8.3,1.95,z+q*4.45),(s*17.4,1.95,z+q*4.45),.5,.8,layer=0,tint=2,bevel=.1)
    p.bolts((s*17.3,2.2,z-4.1),(s*17.3,2.2,z+4.1),6,(0,1,0),r=.13); p.ring((s*HX,1.6,z),Y,4.9,.3,.5,layer=6,seg=30,solid=False)
    for i in range(5): p.box((s*17.75,1.7,z-3.6+i*1.8),(.35,.7,1.0),layer=0,tint=2 if i%2 else 6,bevel=.06,solid=False)   # warning stripes
def tines_down(p,s,z0,z1,x,y,n,L=3.6,layer=3):
    beam(p,(x,y,z0),(x,y,z1),.5,.6,layer=2)
    for z in np.linspace(z0+.3,z1-.3,n): tine(p,[(x,y,z),(x+s*1.1,y-L*.45,z+.1),(x+s*.9,y-L*.8,z+.35),(x+s*.1,y-L,z+.8)],r=.15,n=6,layer=layer)
def slot_rear(p):
    """the yoke at the back that takes the next body's drawbar: it may swing and rise"""
    for s in (-1,1):
        beam(p,(s*1.75,1.0,ZE-.4),(s*1.55,1.0,17.6),.6,1.0,layer=0,tint=2); beam(p,(s*2.2,-4.0,ZE-.6),(s*1.55,-5.3,17.6),.6,1.0,layer=0,tint=2)
        beam(p,(s*1.5,1.4,17.2),(s*1.5,-5.6,17.2),.7,1.3,layer=2,up=(0,0,1)); p.bolts((s*1.9,.5,17.2),(s*1.9,-4.8,17.2),6,(s,0,0),r=.13); p.box((s*1.12,-2.1,17.2),(.12,6.2,1.0),layer=6,bevel=.03,solid=False)
    p.cyl((-1.9,-5.5,17.2),(1.9,-5.5,17.2),.4,layer=2,seg=10); 
    p.lathe((0,-1.0,ZE-.3),Z,[(1.5,0),(1.5,.4),(2.0,.7),(2.45,1.9),(2.5,2.1),(2.35,2.1),(1.4,.9),(1.2,0)],seg=22,layer=6,tint=2,solid=False)
def bar_front(p):
    """the drawbar and the chaff bellows, pointing at the body ahead"""
    for s in (-1,1):
        beam(p,(s*3.6,-2.6,-ZE+.5),(s*.35,-2.2,-16.5),.6,.9,layer=0,tint=2); p.piston((s*4.4,-.4,-ZE+.4),(s*.7,-1.9,-16.2),.2)
        p.chain((s*4.6,1.0,-ZE),(s*4.9,-3.0,-ZE-.5),0,link=.5)
    p.cyl((-.95,-2.2,-17),(.95,-2.2,-17),.55,layer=6,seg=16); p.lathe((0,-2.2,-17),Y,[(0,-1.0),(.8,-.6),(1.0,0),(.8,.6),(0,1.0)],seg=14,layer=3,solid=False)
    bellows(p,(0,-1.0,-ZE+.2),(0,-1.0,-16.6),1.5,n=4)
def deck_end(p,sz,seed,x=8.2,z0=11.4):
    """planks at an end, and the low bumper you leap from"""
    a,b=sorted((sz*z0,sz*(ZE+.15))); planks(p,-x,x,a,b,2.32,along='z',seed=seed,w=1.3)
    beam(p,(-x-.1,1.75,sz*(ZE+.1)),(x+.1,1.75,sz*(ZE+.1)),.5,.8,layer=0,tint=3)
    for s in (-1,1): p.cyl((s*(x+.2),.8,sz*(ZE-.3)),(s*(x+.2),4.2,sz*(ZE-.3)),.15,layer=2,seg=10); bowl(p,(s*(x+.2),4.62,sz*(ZE-.3)),(0,0,sz),.42,seg=12); 
def vents(p,s,x,z0,z1,y,n=5):
    for i in range(n):
        z=z0+(z1-z0)*(i+.5)/n; p.box((x,y,z),(.3,1.9,(z1-z0)/n*.62),R=rot(Z,s*18),layer=2,bevel=.06,solid=False)
def coil(p,c,r,L,axis,n=5,layer=6):
    t=np.linspace(0,2*np.pi*n,n*10+1); R=look(axis); q=A(c,float)+(R@np.stack([np.cos(t)*r,np.sin(t)*r,t/(2*np.pi*n)*L])).T; p.tube(q,.13,seg=5,layer=layer)
# ==================================================================================== the drum body, used twice
def mid():
    p=Part('hull',seed=21); RD=8.0; CY=5.9
    zs=[-ZE,-12.6,-9.6,-5.2,0,5.2,9.6,12.6,ZE]; bt=[-2.6,-3.6,-4.2,-4.4,-4.5,-4.4,-4.2,-3.6,-2.6]
    for s in (-1,1):
        p.loft([side_sec(s,z,4.9,8.4,2.05,b) for z,b in zip(zs,bt)],tint=0,tints=(0,0,1),lift=.26,gap=.1,skip=.06,var=VAR,split=.6)
        planks(p,min(s*4.95,s*8.3),max(s*4.95,s*8.3),-11.4,11.4,2.32,seed=5+s)
        for z in (-HZ,HZ): shoulder(p,s,z,tint=1 if s*z>0 else 0)
        tines_down(p,s,-3.4,3.4,s*8.3,-3.0,7); vents(p,s,s*8.62,-3.2,3.2,-.6)
        p.tube(smooth([(s*8.75,1.2,-3.6),(s*9.0,.4,-1.2),(s*8.9,.7,1.4),(s*8.75,1.3,3.6)],12),.2,layer=6)
    # the two end blocks tie the sides together
    for q in (-1,1):
        S=[body_sec(z,5.4,2.05,b) for z,b in ((q*9.3,-3.7),(q*11.6,-3.9),(q*ZE,-2.8))]; p.loft(S if q>0 else S[::-1],tint=1,tints=(1,0),lift=.24,var=VAR,skip=.03)
        deck_end(p,q,3+q)
        # the ramp up to the drum
        Pen((0,2.42,q*14.0),(0,0,-q),Y).go(14.0-11.5).bend(90,3.35).lay(p)
        for s in (-1,1):
            for a in (12,38,64): v=math.radians(a); c=A([0,2.42+3.35,q*11.5]); beam(p,(s*2.55,2.0+1.4*(a>12)*(a/64),q*(11.6-(a/64)*1.3)),c+A([s*2.55,-math.cos(v)*3.7,-q*math.sin(v)*3.7]),.4,layer=2)
            pts=[A([s*2.62,2.42+3.35-math.cos(v)*3.62,q*(11.5-math.sin(v)*3.62)]) for v in np.radians(np.linspace(0,88,8))]
            for a,b in zip(pts[:-1],pts[1:]): beam(p,a,b+(b-a)*.06,.55,.5,layer=0,tint=2,bevel=.08,solid=False,up=(1,0,0))
            p.box((s*4.0,3.4,q*10.6),(1.5,2.2,1.6),layer=0,tint=5,bevel=.3); p.bolts((s*4.0,4.5,q*10.6),(s*4.0,4.5,q*10.6),1,Y,r=.4,h=.3)   # gear case
            p.cyl((s*3.3,4.0,q*10.6),(s*3.3,4.9,q*9.6),.22,layer=6,seg=8,solid=False)
    # the trough under the drum
    for i in range(9):
        a=math.radians(214+i*14); c=A([0,CY+math.sin(a)*9.45,math.cos(a)*9.45]); R=np.stack([X,A([0,math.sin(a),math.cos(a)]),np.cross(X,A([0,math.sin(a),math.cos(a)]))],1)
        p.box(c,(9.8,.3,2.42),R=R,layer=3 if i%2 else 0,tint=6,bevel=.06); 
        if i%2==0: p.box(c+A([0,math.sin(a),math.cos(a)])*.25,(10.2,.5,.6),R=R,layer=2,bevel=.1,solid=False)
    # bearings of the drum
    for s in (-1,1):
        beam(p,(s*5.35,2.0,-3.0),(s*5.2,CY+.4,-.4),.7,1.0,layer=0,tint=2); beam(p,(s*5.35,2.0,3.0),(s*5.2,CY+.4,.4),.7,1.0,layer=0,tint=2)
        p.cyl((s*4.75,CY,0),(s*5.75,CY,0),1.25,layer=6,seg=20); p.cyl((s*5.7,CY,0),(s*6.0,CY,0),.6,layer=2,seg=10)
        for k in range(6): v=k*math.pi/3; p.lathe((s*5.75,CY+math.cos(v)*.95,math.sin(v)*.95),(s,0,0),[(.14,0),(.12,.14),(0,.14)],seg=6,layer=2,solid=False,smooth=False)
    # ------------------ right: the cyclone, hung in its frame, with the road round it
    cx=10.2; r0=3.4; rr=3.95; y0=14.0
    p.lathe((cx,5.6,0),Y,[(0,0),(.75,0),(.8,.4),(1.0,.6),(r0-.1,7.2),(r0+.15,7.3),(r0+.15,7.8),(r0,7.9),(r0,18.6),(r0+.2,18.7),(r0+.2,19.2),(2.6,20.3),(1.3,20.7),(1.3,21.6),(1.75,21.7),(1.75,22.0),(0,22.3)],seg=30,layer=6,tint=0)
    for y in (15.8,20.9): p.ring((cx,y,0),Y,r0+.16,.3,.4,layer=2,seg=30,solid=False)
    p.tube(smooth([(cx,5.7,0),(cx,4.6,0),(cx-.6,3.4,.2),(cx-1.6,2.0,.3)],10),.62,seg=12,layer=6,solid=True)
    for a in (35,145,215,325):
        v=math.radians(a); t=A([cx+math.cos(v)*(r0+.1),13.1,math.sin(v)*(r0+.1)]); f=A([cx+(1.2 if math.cos(v)>0 else -1.1)*1.0,2.1,math.copysign(3.15,math.sin(v))]); beam(p,f,t,.5,layer=2); p.box(f+Y*.3,(1.2,.6,1.0),layer=0,tint=2,bevel=.1,solid=False)
    p.ring((cx,13.05,0),Y,r0+.62,.7,.7,layer=0,tint=5,seg=30)
    # the gallery beside the top of the drum
    planks(p,4.9,10.9,5.4,14.4,13.4,seed=9); beam(p,(4.9,12.75,5.4),(4.9,12.75,14.4),.35,.55,layer=0,tint=2,solid=False)
    for x,b_ in ((5.4,5.4),(10.2,7.9)): beam(p,(b_,2.1,13.9),(x,13.0,13.7),.55,layer=2); beam(p,(b_,8.4,13.8),(x-.1,12.8,8.2),.32,layer=2,solid=False)
    beam(p,(9.2,13.0,5.6),(cx+.6,12.9,3.4),.45,layer=2); truss(p,(10.2,12.3,5.6),(10.2,12.3,14.0),1.0,1.0,5,.13); beam(p,(5.2,12.6,13.7),(10.4,12.6,13.7),.35,.5,layer=2,solid=False)
    pole(p,(7.9,3.0,13.9),(5.4,12.4,13.8),.1); pole(p,(5.4,3.0,13.9),(10.1,12.4,13.8),.1); rail(p,[(10.85,13.4,5.6),(10.85,13.4,8.5),(10.85,13.4,11.4),(10.85,13.4,14.3),(8,13.4,14.3),(5.0,13.4,14.3)])
    pen=Pen((cx-rr,13.47,10.9),(0,0,-1),Y).to((cx-rr,16.0,0),(0,.235,-1),(-1,0,0)).helix((cx,0),0,rr,360,6.0).to((cx-rr-.3,23.9,-9.6),(0,0,-1),Y); pen.go(1.2).lay(p)
    top=24.1; planks(p,2.6,9.6,-17.2,-10.5,23.72,along='z',seed=12)
    for s,x in ((0,8.2),(1,4.4)): beam(p,(7.9,2.0,-12.6-s*1.4),(x,23.2,-11.6-s*3.2),.62,layer=0,tint=2)
    for k in range(5): u,v=(k+.5)/5.5,(k+1.2)/5.5; f=lambda u,s:A([7.9+((4.4 if s else 8.2)-7.9)*u,2+21.2*u,-12.6-s*1.4+((-14.8 if s else -11.6)+12.6+s*1.4)*u]); pole(p,f(u,0),f(v,1),.11); pole(p,f(u,1),f(v,0),.09)
    beam(p,(8.6,23.1,-11.4),(cx+.6,21.6,-3.0),.5,layer=2); beam(p,(4.2,23.2,-11.2),(8.8,21.0,-3.1),.45,layer=2); rail(p,[(2.7,23.7,-10.7),(2.7,23.7,-13.8),(2.7,23.7,-17.1),(6.1,23.7,-17.1),(9.5,23.7,-17.1),(9.5,23.7,-13.8),(9.5,23.7,-10.7)],h=1.0)
    # the chute that feeds the cyclone from over the drum
    duct=smooth([(cx+1.0,17.6,2.9),(cx+2.8,18.6,4.8),(cx+2.9,20.0,8.0),(cx-.4,20.6,11.2),(4.6,20.3,12.4),(-2.6,18.6,12.2),(-6.8,14.4,11.4)],26); p.tube(duct,.95,seg=14,layer=6,solid=False)
    for k in range(2,25,4): p.ring(duct[k],duct[k+1]-duct[k],1.12,.25,.3,layer=2,seg=14,solid=False)
    # ------------------ left: the reed organ
    p.box((-7.0,12.2,0),(3.0,2.0,18.6),layer=0,tint=5,bevel=.35); p.box((-7.0,13.35,0),(3.5,.35,19.2),layer=6,bevel=.1); p.box((-7.0,11.05,0),(3.4,.35,19.0),layer=2,bevel=.1)
    for i in range(9): p.box((-5.45,12.2,-8+i*2.0),(.2,1.3,1.35),layer=3 if i%2 else 1,tint=2,bevel=.08,solid=False)
    for z in (-12.6,-3.5,3.5,12.6): beam(p,(-7.4,2.0,z*.985),(-7.0,11.0,z*.7 if abs(z)>5 else z),.62,layer=2)
    for z in (-1,1): pole(p,(-7.4,2.6,z*3.5),(-7.0,10.8,z*8.8),.12); pole(p,(-7.2,6.5,z*3.5),(-7.2,6.5,-z*3.5),.12)
    H=[4.6,6.2,8.2,10.6,13.2,10.6,8.2,6.2,4.6]
    for i in range(9): pipe(p,(-6.7,13.5,-8+i*2.0),H[i],.82,face=(1,0,0),layer=[6,0][i%2],tint=[0,2][i%2],glow=i%4==0)
    for i in range(8): pipe(p,(-8.0,13.5,-7+i*2.0),H[i]*.5+H[i+1]*.5+2.4,.46,face=(-1,0,0),layer=[3,6][i%2],tint=4)
    p.tube([(-6.0,18.4,-9),(-5.7,18.4,0),(-6.0,18.4,9)],.2,layer=2); 
    # an arm over the drum with a hook on it, and a boom at the back
    q=smooth([(-7.0,13.4,10.4),(-5.6,20.4,9.8),(-1.5,24.2,8.4),(1.4,24.4,7.6)],14)
    for a,b in zip(q[:-1],q[1:]): beam(p,a,b+(b-a)*.05,.6,.75,layer=0,tint=2,bevel=.1,solid=False)
    hook(p,(1.4,21.6,7.4),q[-1]); pole(p,(-7.0,22.5,1.2),q[8],.09)
    # growth: beds along the end blocks, vines off the sides, sheaves waiting on the deck
    for (x,z,s) in ((-3.6,13.3,1),(3.7,-13.2,2)):
        p.box((x,2.75,z),(2.6,.9,1.7),layer=5,bevel=.1); p.box((x,3.2,z),(2.2,.1,1.3),layer=7,bevel=.02,solid=False); B_=(x-1.15,x+1.15,z-.7,z+.7); tuft(p,(x,3.2,z),1.0,.95,18,seed=s,tint=7,box=B_); tuft(p,(x+.4,3.2,z+.2),.8,1.3,9,seed=s+7,tint=2,layer=0,box=B_)
    for i,(x,y,z,L) in enumerate(((8.7,1.8,-3.3,3.6),(-8.7,1.8,1.0,4.2),(-8.7,11.4,5.4,4.0),(-8.8,11.4,-1.6,5.4),(10.9,12.9,9.6,5.0),(9.2,23.4,-14.6,6.0),(-5.4,1.9,-ZE-.2,3.0),(6.6,1.9,ZE+.2,3.4),(5.0,13.2,8.2,2.6))): vine(p,(x,y,z),L,seed=30+i,tint=7 if i%3 else 1,out=(.3*np.sign(x),0,0))
    sheaf(p,(-6.9,2.32,12.9),3.0,.8,1); sheaf(p,(-5.6,2.32,13.6),2.7,.7,2,lean=(-.18,0,0)); sheaf(p,(10.2,13.4,6.4),2.4,.6,3,lean=(-.12,0,.1))
    slot_rear(p); bar_front(p)
    # -- marks
    M=p.mark
    for i,(s,z) in enumerate(LEGS4): M(f'hip{i}',(s*HX,0,z),(s,0,0))
    M('perch_l',(-6.6,2.32,0),(0,0,1)); M('perch_r',(6.4,2.32,0),(0,0,1)); M('perch_rear',(3.4,2.32,13.4),(-.4,0,-1)); M('perch_front',(-3.6,2.32,-13.4),(.3,0,-1)); M('perch_gallery',(8.0,13.4,12.8),(-.3,0,-1))
    M('clamp_a',(6.1,23.72,-14.2),(0,0,-1)); M('anchor_drum',(1.4,21.6,7.4),(0,0,-1)); M('spark_under',(7.6,2.95,-.2),(1,0,0)); M('spark_top',(cx-rr+3.95,0,0),(1,0,0)) if False else None
    M('spark_organ',(-7.0,14.15,9.35),(0,0,1)); M('mite_ramp',(0,2.42,12.4),(0,0,-1)); k=len(pen.P)*46//100; M('mite_helix',pen.P[k],pen.P[k+1]-pen.P[k],pen.N[k]); M('jet_a',(7.9,2.4,4.2),(0,0,-1),(-.25,1,0)); M('drip',(0,-4,0))
    for i,(x,z) in enumerate(((-3.6,13.3),(3.7,-13.2))): M(f'tree{i}',(x,3.2,z))
    # -- the drum itself
    d=Part('drum',seed=4)
    d.ring((0,0,0),X,RD-.32,.5,8.3,layer=3,seg=40,bevel=.12)
    q,n=arc((0,0,0),RD,0,360,(0,0,1),(0,1,0),6); q[-1]=q[0]; n[-1]=n[0]; d.road(q,n,W,thick=.32)
    for s in (-1,1):
        d.ring((s*4.1,0,0),X,RD-.1,1.2,.5,layer=0,tint=2,seg=40); d.ring((s*3.9,0,0),X,2.3,1.3,.7,layer=0,tint=5,seg=24); d.cyl((0,0,0),(s*4.7,0,0),1.0,layer=6,seg=16)
        for k in range(10):
            a=k*math.pi/5; v=A([0,math.sin(a),math.cos(a)]); t=np.cross(X,v); beam(d,v*2.0+X*s*3.9,v*(RD-1.0)+X*s*4.1,.42,.7,layer=0,tint=1,up=(1,0,0),solid=False); d.lathe(v*(RD-1.3)+X*s*4.35,(s,0,0),[(.26,0),(.2,.18),(0,.18)],seg=6,layer=2,solid=False,smooth=False)
        for k in range(20):
            a=k*math.pi/10+.1*s; v=A([0,math.sin(a),math.cos(a)]); t=np.cross(X,v); c=v*(RD-.35)+X*s*3.2
            d.box(c,(1.7,.34,.5),R=np.stack([X,v,t],1),layer=2,bevel=.06,solid=False)
            for u in (-.5,.5): cone(d,c+X*u,c+X*u+v*1.05-t*.35,.17,.03,5,layer=3)
    d.lathe((-3.9,0,0),X,[(0,0),(RD-.9,0)],seg=30,layer=2,tint=6,solid=False); d.lathe((3.9,0,0),-X,[(0,0),(RD-.9,0)],seg=30,layer=2,tint=6,solid=False)
    w=[[3.4,2.32,13.4],[0,2.5,14.0,'r'],[0,5.4,8.3,'r'],[0,11.5,5.6,'r'],[0,13.9,.8,'r'],[3.0,12.9,3.8,'w'],[5.7,13.5,8.4,'j'],[6.2,13.5,11.6,'w']]+[[*map(float,q),'r'] for q in pen.P[1::3]]+[[6.1,23.72,-12.4,'w']]
    return p,[d],dict(drum=dict(p=[0,CY,0],axis=[1,0,0],rate=-.42)),dict(a=w)
LEGS4=[(-1,-HZ),(1,-HZ),(-1,HZ),(1,HZ)]
# ==================================================================================== the head
def head():
    p=Part('hull',seed=31)
    S=[body_sec(z,w,2.05,b) for z,w,b in ((ZE,7.8,-2.6),(11,8.3,-3.8),(6,8.4,-4.6),(0,8.0,-4.9),(-5,7.4,-4.6),(-10.5,6.6,-3.6))][::-1]
    p.loft(S,tint=0,tints=(0,0,1),lift=.28,gap=.11,skip=.05,var=VAR,split=.5)
    for s in (-1,1): shoulder(p,s,HZ,tint=1 if s>0 else 0); tines_down(p,s,-4.5,3.2,s*8.0,-3.0,8); vents(p,s,s*8.2,-4,3,-.4,6)
    planks(p,-8.2,8.2,6.4,ZE+.15,2.32,along='z',seed=2,w=1.3); beam(p,(-8.3,1.75,ZE+.1),(8.3,1.75,ZE+.1),.5,.8,layer=0,tint=3)
    for s in (-1,1):
        p.cyl((s*8.4,.8,ZE-.3),(s*8.4,4.2,ZE-.3),.15,layer=2,seg=10); bowl(p,(s*8.4,4.62,ZE-.3),(0,0,1),.42,seg=12)
        planks(p,min(s*5.9,s*8.7),max(s*5.9,s*8.7),-9.5,6.4,2.32,seed=8+s); rail(p,[(s*8.65,2.32,z) for z in np.linspace(3.2,-9.0,6)])
    # the tower: a bellows chest that carries the organ
    tw=[(5.9,4.9),(1.5,5.6),(-3,5.7),(-7.0,5.2),(-9.6,3.9)]
    T=[]
    for y,k in ((2.0,1.0),(5.2,1.02),(8.4,.98),(12.1,1.05)):
        q=[(x*k,y,z) for z,x in tw]+[(-x*k,y,z) for z,x in tw[::-1]]; T.append(q)
    p.loft(T,tint=5,tints=(5,5,0),lift=.26,gap=.12,skip=.02,var=(0,0,0,0,3),split=.55,caps=True)
    for y in (5.2,8.4): 
        for a,b in zip(tw[:-1],tw[1:]):
            for s in (-1,1): beam(p,(s*a[1]*1.07,y,a[0]),(s*b[1]*1.07,y,b[0]),.6,.45,layer=6,solid=False)
    # crown floor, porch
    CZ=-3.2; FY=13.4
    p.lathe((0,12.0,CZ),Y,[(0,0),(5.6,0),(6.5,.7),(6.5,1.15),(6.3,1.4),(0,1.4)],seg=36,layer=3); planks(p,-4.2,4.2,2.4,5.0,FY,seed=7); p.box((0,12.5,3.8),(8.8,.9,3.6),layer=2,bevel=.2)
    for s in (-1,1): p.piston((s*3.6,8.6,5.9),(s*3.7,12.1,5.0),.3) ; rail(p,[(s*4.15,FY,2.6),(s*4.15,FY,4.9)])
    # the wall ride
    Pen((0,2.42,13.6),(0,0,-1),Y).go(13.6-9.75).bend(90,3.35).go(5.45).bend(-90,2.2).go(.9).lay(p)
    for y in (5.5,7.6,9.8,11.6):
        for s in (-1,1): p.box((s*2.5,y,6.15),(.5,.5,.7),layer=2,bevel=.08,solid=False)
    for s in (-1,1):
        pts=[A([s*2.62,2.42+3.35-math.cos(v)*3.62,9.75-math.sin(v)*3.62]) for v in np.radians(np.linspace(0,88,8))]
        for a,b in zip(pts[:-1],pts[1:]): beam(p,a,b+(b-a)*.06,.55,.5,layer=0,tint=2,bevel=.08,solid=False,up=(1,0,0))
        beam(p,(s*2.6,2.0,8.4),(s*2.6,3.5,7.3),.4,layer=2)
    # the crest of pipes: a mitre round the chamber, tallest in front
    for i in range(15):
        a=math.radians(-90+(i-7)*18.2); e=abs(i-7)/7; x,z=math.cos(a)*6.0,math.sin(a)*6.0; h=17.5*(1-e)**1.15+4.6+(1.2 if i%2 else 0); d=A([math.cos(a),0,math.sin(a)])
        pipe(p,(x,FY-.1,CZ+z),h,.88 if i%2==0 else .74,face=d,axis=Y+d*.05,layer=[6,0,6,3][i%4],tint=[0,2,0,4][i%4],glow=i in(1,4,7,10,13),cap=i in(0,14))
    q=[A([math.cos(a)*6.15,FY+3.4,CZ+math.sin(a)*6.15]) for a in np.radians(np.linspace(-90-127,-90+127,30))]; p.tube(q,.24,layer=2); p.tube([x+Y*(5.6*(1-abs(i-14.5)/14.5)+.6)+0 for i,x in enumerate(q)],.18,layer=6)
    for i in range(24): a=math.radians(-90+(i-11.5)*11); d=A([math.cos(a),0,math.sin(a)]); pipe(p,A([0,11.4,CZ])+d*7.0,3.4+2.2*(1-abs(i-11.5)/12),.34,face=d,axis=Y+d*.16,layer=[3,6][i%2])
    # the heart's cradle
    p.lathe((0,FY,CZ),Y,[(0,0),(1.9,0),(1.9,.35),(1.3,.6),(1.1,1.2),(1.3,1.45),(1.0,1.5),(0,1.3)],seg=24,layer=6)
    # --- the brow: from the tower's front down to the header's top
    BY=4.6; planks(p,-12.2,12.2,-13.6,-9.7,BY,along='z',seed=17,w=1.4)
    for s in (-1,1):
        for k in range(3): p.box((s*7.3,2.6+k*.75,-7.4-k*.85),(2.6,.45,1.0),layer=5,bevel=.08)      # steps
        beam(p,(s*7.6,-2,-8.5),(s*11.4,4.0,-12.4),.9,layer=0,tint=2); beam(p,(s*4.5,1.6,-10.2),(s*5.0,4.2,-12.6),.7,layer=2)
        bowl(p,(s*3.7,8.6,-10.0),(s*.32,-.05,-1),1.75,seg=28); beam(p,(s*3.2,8.4,-8.4),(s*3.7,8.6,-9.6),1.3,layer=2)
        for k,(x,y,r) in enumerate(((5.9,7.0,.62),(6.7,8.5,.5),(2.0,6.5,.55))): bowl(p,(s*x,y,-9.3+(x>5)*1.4),(s*(.6 if x>5 else .1),0,-1),r,seg=14); beam(p,(s*x*.9,y,-8.2+(x>5)*2.2),(s*x,y,-9.1+(x>5)*1.4),.4,layer=2,solid=False)
        # long lashes above the lamps
        for k in range(5): tine(p,[(s*(2.4+k*.75),10.3,-9.4),(s*(2.7+k*1.0),11.6,-11.0),(s*(3.0+k*1.25),11.4,-12.8)],r=.14,n=6,layer=6)
        tb_=smooth([(s*2.1,10.15,-9.35),(s*3.9,10.4,-9.55),(s*5.7,10.15,-9.35)],8); p.tube(tb_,.2,seg=8,layer=2)      # the brow they grow from
    # --- the header: back wall, table, dividers, reel arms
    RC=A([0,.4,-20.6]); HW=13.0
    for i in range(8):
        a=math.radians(8+i*17.5-90); a=math.radians(-8-i*17.0); R_=7.4; c=A([0,RC[1]+math.sin(a)*R_*.86,RC[2]+math.cos(a)*R_]); a2=math.radians(-8-(i+1)*17.0); d2=A([0,RC[1]+math.sin(a2)*R_*.86,RC[2]+math.cos(a2)*R_]); m=(c+d2)/2; up=unit(np.cross(d2-c,X))
        if i>5: continue
        p.box(m,(HW*2,.4,np.linalg.norm(d2-c)+.15),R=look(d2-c,up),layer=3 if i%2 else 0,tint=6 if i%2 else 0,bevel=.08)
        for x in np.linspace(-HW+.6,HW-.6,9): p.box(m-up*.4+X*x,(.45,.6,np.linalg.norm(d2-c)+.2),R=look(d2-c,up),layer=2,bevel=.08,solid=False)
    p.box((0,3.1,-13.0),(HW*2+.6,2.6,.9),layer=0,tint=0,bevel=.2); p.box((0,4.0,-13.55),(HW*2+.8,.7,.6),layer=0,tint=2,bevel=.14)
    for i in range(14): p.box((-12.2+i*1.877,2.6,-13.55),(1.2,1.3,.3),layer=[0,3][i%2],tint=1,bevel=.08,solid=False)
    p.cyl((-HW+.6,-3.4,-17.6),(HW-.6,-3.4,-17.6),.7,layer=3,seg=14,solid=False)                                 # the auger
    for s in (-1,1):
        t=np.linspace(0,1,60); q=np.stack([s*(12.2-t*11.2),-3.4+np.sin(t*50)*1.15,-17.6+np.cos(t*50)*1.15],1); p.tube(q,.17,seg=4,layer=6)
    p.box((0,-5.6,-21.6),(HW*2,.5,5.4),layer=2,bevel=.12); 
    for i in range(26): cone(p,(-12.5+i*1.0,-5.6,-24.1),(-12.5+i*1.0,-5.5,-25.6),.3,.05,5,layer=3)
    for x in (-13.4,-6.7,0,6.7,13.4):          # five long dividers, like teeth
        big=abs(x)>13; mid_=x==0; L=11.5 if big else 13.0 if mid_ else 9.0; k_=1.5 if mid_ else 1.; tp=.85 if mid_ else .5; secs=[]; 
        for u,w,h in ((0,1.25,2.6 if big else 1.6),(.3,1.2,2.4 if big else 1.6),(.6,.85,1.5 if big else 1.15),(.85,.42,.75),(1,.12,.2)):
            z=-19.5-u*L; y=-5.4+(1-u)**1.4*.8; w*=k_; secs.append([(x-w*tp,y+h,z),(x-w,y+h*.3,z),(x-w*.6,y-.5*(1-u*.7),z),(x+w*.6,y-.5*(1-u*.7),z),(x+w,y+h*.3,z),(x+w*tp,y+h,z)])
        p.loft(secs,tint=2 if big else 1,tints=(2,2,3) if big else (0,1,2),lift=.14,gap=.05,skip=0,split=.1,var=(0,)); cone(p,secs[-1][0]*A([1,1,1])*0+A([x,secs[-1][0][1]-.1,-19.4-L]),(x,secs[-1][0][1]-.15,-20.6-L),.24,.04,8,layer=6)
    for s in (-1,1):
        ck=[(13.0,4.3,-12.6),(13.0,5.4,-15.5),(13.0,4.2,-20.0),(13.0,-1.2,-22.4),(13.0,-5.2,-22.6),(13.0,-5.6,-17.0),(13.0,-2.0,-12.6)]
        c=[A([s*(x+.05),y,z]) for x,y,z in ck]; o=[q+X*s*.5 for q in c]; cen=sum(c)/len(c)
        for face,n in ((c,-X*s),(o,X*s)):
            T=[]
            for i in range(len(c)): t=[face[i],face[(i+1)%len(c)],cen+(X*s*.5 if face is o else 0*X)]; t=t if np.cross(t[1]-t[0],t[2]-t[0])@n>0 else [t[0],t[2],t[1]]; T+=t
            p.tris(T,[n]*len(T),layer=0,tint=1); p.solid(T)
        for i in range(len(c)): beam(p,(c[i]+o[i])/2,(c[(i+1)%len(c)]+o[(i+1)%len(c)])/2,.8,.45,layer=0,tint=2,up=(1,0,0),solid=False)
        for k in range(4): p.ring((s*13.62,-.4,-17.6),X,1.0+k*.75,.16,.12,layer=6 if k%2 else 2,seg=26,solid=False)
        beam(p,(s*12.2,4.4,-12.4),(s*14.6,4.6,-14.0),.8,layer=2); beam(p,(s*14.7,4.9,-13.4),(s*14.5,RC[1],RC[2]),.85,1.2,layer=0,tint=5); p.piston((s*14.75,.4,-13.8),(s*14.7,1.2,-18.2),.34); p.box((s*14.2,-.2,-13.4),(1.6,2.2,1.2),layer=2,bevel=.2)
        p.cyl((s*12.6,RC[1],RC[2]),(s*15.2,RC[1],RC[2]),.85,layer=6,seg=16)
    # beard of chaff tines under the chin, plants on the brow
    tines_down(p,1,-10.0,-9.9,0,-4.2,1) if False else None
    for s in (-1,1):
        p.box((s*10.6,BY+.35,-10.5),(2.6,.8,1.3),layer=5,bevel=.1); B_=(s*10.6-1.2,s*10.6+1.2,-11.05,-9.95); tuft(p,(s*10.6,BY+.75,-10.5),1.1,1.0,26,seed=5+s,tint=7,box=B_); tuft(p,(s*10.2,BY+.75,-10.4),.8,1.35,10,seed=9+s,tint=2,layer=0,box=B_)
        sheaf(p,(s*5.6,2.32,13.4),3.0,.8,4+s)
    for i,(x,y,z,L) in enumerate(((6.8,13.0,-2.0,6.5),(-6.8,13.0,-4.4,8.0),(-6.4,13.0,.6,4.0),(6.0,13.0,-7.4,5.0),(8.7,1.8,1.0,4.0),(-8.7,1.8,-6.0,4.5),(12.6,4.2,-13.7,3.4),(-9.0,4.2,-13.9,3.0),(-3.0,4.2,-13.9,2.6),(4.3,13.1,4.8,3.6),(-6.0,1.9,ZE+.2,3.2))): vine(p,(x,y,z),L,seed=60+i,tint=7 if i%3 else 1,out=(.3*np.sign(x),0,-.3 if z<-13 else 0))
    # chimney and hook over the porch
    q=smooth([(-5.0,12.2,4.6),(-6.6,18,6.4),(-4.2,22.6,7.8),(0,23.4,7.6)],12)
    for a,b in zip(q[:-1],q[1:]): beam(p,a,b+(b-a)*.05,.55,.7,layer=0,tint=2,bevel=.1,solid=False)
    hook(p,(0,20.6,7.6),q[-1])
    beam(p,(11.0,4.4,-10.6),(11.4,11.5,-12.0),.5,layer=2); hook(p,(10.6,10.2,-14.6),(11.4,11.5,-12.0)); 
    slot_rear(p); M=p.mark
    for i,s in enumerate((-1,1)): M(f'hip{i}',(s*HX,0,HZ),(s,0,0))
    M('perch_rear',(5.0,2.32,11.6),(-.4,0,-1)); M('perch_brow',(6.6,BY,-11.6),(-1,0,-.2)); M('perch_porch',(2.9,FY,4.2),(-.2,0,-1)); M('perch_side',(-7.2,2.32,3.2),(0,0,-1))
    M('gate',(0,FY,2.0),(0,0,-1)); M('heart',(0,FY+1.8,CZ),(0,0,1)); M('anchor_porch',(0,20.6,7.6),(0,0,-1)); M('anchor_brow',(10.6,10.2,-14.6),(0,0,-1))
    M('spark_brow',(-11.2,BY+.6,-12.2),(1,0,0)); y=-5.4+.8*(1-.6)**1.4+1.15; M('spark_tooth',(0,y+.75,-27.3),(0,0,-1)); M('mite_wall',(0,8.4,6.4),(0,1,0),(0,0,1))
    M('drip',(0,-5,0)); M('ears',(0,9,-6)); M('jet_brow',(-9.6,2.2,-9.2),(0,0,-1),(-.5,.8,0)); M('tree0',(-10.6,BY+.75,-10.5)); M('tree1',(10.6,BY+.75,-10.5))
    # -- the reel
    d=Part('reel',seed=9); RR=5.0; d.cyl((-12.4,0,0),(12.4,0,0),.75,layer=3,seg=16)
    for x in (-12.0,-7.4,-2.9,2.9,7.4,12.0):
        for k in range(6):
            a=k*math.pi/3; v=A([0,math.sin(a),math.cos(a)]); w=A([0,math.sin(a+math.pi/3),math.cos(a+math.pi/3)]); beam(d,v*.6+X*x,v*RR+X*x,.3,.55,layer=0,tint=2,up=(1,0,0),solid=False); beam(d,v*RR*.62+X*x,w*RR*.62+X*x,.22,.3,layer=2,up=(1,0,0),solid=False)
        d.ring((x,0,0),X,1.4,.6,.5,layer=0,tint=5,seg=16,solid=False)
    for k in range(6):
        a=k*math.pi/3; v=A([0,math.sin(a),math.cos(a)]); t=np.cross(X,v)
        for s in (-1,1):
            beam(d,v*RR+X*s*2.7,v*RR+X*s*12.3,.42,.6,layer=0,tint=3,up=v)
            for x in np.arange(3.1,12.2,.82): tine(d,[v*RR+X*s*x,v*(RR+.8)-t*.25+X*s*x,v*(RR+1.5)-t*.95+X*s*x],r=.12,n=4,seg=4)
    d.ring((0,0,0),X,RR-.3,.5,5.0,layer=3,seg=30); q,n=arc((0,0,0),RR,0,360,(0,0,1),(0,1,0),7.5); q[-1]=q[0];n[-1]=n[0]; d.road(q,n,W,thick=.3)
    for s in (-1,1): d.lathe((s*2.45,0,0),X*s,[(0,0),(RR-.5,0),(RR-.5,.15),(RR-1.4,.15),(RR-1.6,.02),(0,.02)],seg=30,layer=0,tint=5,solid=False)
    w=dict(heart=[[5,2.32,11.6],[0,2.5,12.6,'r'],[0,6,6.7,'r'],[0,10.5,6.7,'r'],[0,13.4,3.4,'r'],[0,13.4,.6,'w']],
      tooth=[[-7.2,2.32,3.2],[-7.2,2.32,-5.8,'w'],[-7.3,4.6,-10.6,'j'],[0,4.6,-12.0,'w'],[0,5.4,-20.6,'j',1.6],[0,4.4,-23.6,'w'],[0,float(y)+.3,-27.0,'d',1.3]])
    return p,[d],dict(reel=dict(p=list(map(float,RC)),axis=[1,0,0],rate=-.5)),w
# ==================================================================================== the tail
def tail():
    p=Part('hull',seed=41); HC=A([0,11.3,4.6]); RH=9.0
    S=[body_sec(z,w,2.05,b) for z,w,b in ((-ZE,7.6,-2.6),(-11.5,8.3,-3.8),(-7.5,8.5,-4.4),(-4.0,8.5,-4.4))]; p.loft(S,tint=0,tints=(0,0,1),lift=.28,gap=.11,skip=.05,var=VAR,split=.5)
    zs=[-4.0,0,4.5,9.0,13.0,16.0]; b=[-4.4,-4.2,-3.9,-3.4,-2.6,-1.4]
    for s in (-1,1):
        p.loft([side_sec(s,z,3.7,8.5-max(0,z-9)*.28,2.05,bb) for z,bb in zip(zs,b)],tint=1 if s>0 else 0,tints=(0,0,1),lift=.26,gap=.1,skip=.05,var=VAR,split=.6); shoulder(p,s,-HZ,tint=1 if s<0 else 0); tines_down(p,s,-2.6,8.6,s*8.2,-2.6,12); vents(p,s,s*8.65,-2.5,7,-.4,8)
        planks(p,min(s*3.75,s*8.4),max(s*3.75,s*8.4),-3.4,13.2,2.32,seed=20+s)
    p.loft([body_sec(z,w,2.05,bb) for z,w,bb in ((13.4,6.4,-2.6),(16,5.6,-1.6),(18.2,4.0,-.4))],tint=1,tints=(1,0),lift=.24,skip=0,var=VAR); planks(p,-5.8,5.8,13.2,17.4,2.32,along='z',seed=23)
    planks(p,-8.3,8.3,-ZE-.15,-3.4,2.32,along='z',seed=3,w=1.3); beam(p,(-8.4,1.75,-ZE-.1),(8.4,1.75,-ZE-.1),.5,.8,layer=0,tint=3)
    for s in (-1,1): p.cyl((s*8.4,.8,-ZE+.3),(s*8.4,4.2,-ZE+.3),.15,layer=2,seg=10); bowl(p,(s*8.4,4.62,-ZE+.3),(0,0,-1),.42,seg=12)
    # rollers the wheel stands on, and the two frames that hold it
    for a in (-128,-52): 
        v=A([0,math.sin(math.radians(a)),math.cos(math.radians(a))]); c=HC+v*(RH+1.55)
        for s in (-1,1): p.cyl(c+X*s*2.0,c+X*s*3.0,.62,layer=6,seg=16); beam(p,c+X*s*2.9,(s*4.2,c[1]-.2,c[2]),.5,layer=2)
    # right: the pylon, its arm reaches the hub floor
    for z in (-1.6,10.8): beam(p,(7.2,2.0,z),(5.9,HC[1]-1.4,HC[2]+np.sign(z-4.6)*1.3),1.0,1.4,layer=0,tint=2)
    beam(p,(6.8,5.4,.6),(6.8,5.4,8.6),.6,.8,layer=2); p.cyl((4.1,HC[1]-1.6,HC[2]),(6.9,HC[1]-1.6,HC[2]),1.7,layer=6,seg=24); p.cyl((6.8,HC[1]-1.6,HC[2]),(7.3,HC[1]-1.6,HC[2]),1.0,layer=2,seg=14)
    FY=HC[1]-1.4
    p.box((1.6,FY-.75,HC[2]),(5.6,.9,2.6),layer=2,bevel=.2); planks(p,-3.0,3.4,HC[2]-3.3,HC[2]+3.3,FY,along='z',seed=31)
    for z in (-1,1): beam(p,(3.0,FY-.6,HC[2]+z*2.9),(5.6,FY-2.4,HC[2]+z*.9),.45,layer=2)
    for (x,z) in ((-2.8,-3.1),(-2.8,3.1),(3.2,-3.1),(3.2,3.1)): p.cyl((x,FY,HC[2]+z),(x,FY+.9,HC[2]+z),.16,layer=6,seg=8,solid=False)
    # left: a slim frame with guide rollers
    for a in (35,145):
        v=A([0,math.sin(math.radians(a)),math.cos(math.radians(a))]); c=HC+v*(RH+.5)
        for s in (-1,1): e=A([s*4.0,c[1],c[2]]); beam(p,(s*6.6,2.0,HC[2]+(9.6 if a<90 else -7.4)),e,.55,layer=2); p.cyl(e-X*s*.75-v*.2,e+X*s*.1-v*.2,.6,layer=6,seg=14)
    # boards to step from the sides on to the wheel
    for s in (-1,1): p.box((s*3.55,2.2,HC[2]),(.5,.24,5.4),layer=6,bevel=.06)
    # the tail: a fan of long combs over a spine, and spreader plates
    sp=smooth([(0,.6,17.6),(0,1.2,21),(0,3.6,25),(0,7.6,28.6),(0,12.6,31)],16)
    for i,(a,b_) in enumerate(zip(sp[:-1],sp[1:])): k=1-i/18; beam(p,a,b_+(b_-a)*.08,2.6*k+.5,1.9*k+.3,layer=0 if i%2 else 1,tint=0 if i%2 else 2,bevel=.18)
    for i in range(1,15):
        c=sp[i]; d=unit(sp[i+1]-sp[i]) if i<15 else unit(sp[i]-sp[i-1]); L=9.5*math.sin((i+2)/17*math.pi)**.8+1.5
        for s in (-1,1): tine(p,[c,c+A([s*L*.45,0,0])+d*L*.22,c+A([s*L*.85,.2,0])+d*L*.62,c+A([s*L,.4,0])+d*L*1.05],r=.26,n=9,layer=[3,6][i%2],seg=6)
    for s in (-1,1): p.tube([sp[i]+A([s*(9.5*math.sin((i+2)/17*math.pi)**.8+1.5)*.62,.1,0])+unit(sp[i+1]-sp[i])*(9.5*math.sin((i+2)/17*math.pi)**.8+1.5)*.36 for i in range(1,15)],.13,layer=2)
    bowl(p,sp[-1]+A([0,.4,.5]),(0,.5,1),.9,seg=18); chainlets(p,sp[4]-Y*1.2,4,2.6,(0,1.0,1.3),seed=3)
    # a little organ on the front, stacks, plants
    for i in range(6): pipe(p,(6.9,2.3,-13.2+i*1.25),4.2+3.4*(i/5)**1.3,.55,face=(-1,0,0),layer=[6,3][i%2]) if i<1 else None
    for s in (-1,1):
        for i in range(5): pipe(p,(s*(7.6-.0*i),2.3,-2.6+i*1.15),3.2+i*1.35,.5,face=(s,0,0),layer=[6,0][i%2],tint=2) if s<0 else None
    for i,(x,y,z,L) in enumerate(((8.8,1.8,4.0,4.0),(-8.8,1.8,8.0,4.6),(-6.0,1.9,-ZE-.2,3.0),(3.0,FY-.4,HC[2]-3.4,3.4),(-3.1,FY-.4,HC[2]+1.5,4.2),(5.0,1.8,17.6,3.2),(-5.2,1.8,17.2,3.6),(0,5.6,27.4,4.0),(7.9,1.9,13.0,3.4))): vine(p,(x,y,z),L,seed=90+i,tint=7 if i%3 else 1,out=(.3*np.sign(x+.01),0,0))
    for (x,z,s) in ((6.6,-12.8,1),(-4.6,15.8,2),(4.5,15.9,3)):
        p.box((x,2.75,z),(2.6,.9,1.7),layer=5,bevel=.1); B_=(x-1.15,x+1.15,z-.7,z+.7); tuft(p,(x,3.2,z),1.0,.95,24,seed=s,tint=7,box=B_); tuft(p,(x+.3,3.2,z),.8,1.3,10,seed=s+7,tint=2,layer=0,box=B_)
    for i,(x,z) in enumerate(((-6.8,-13.0),(-5.4,-13.6),(-6.2,-11.7))): sheaf(p,(x,2.32,z),3.0-i*.2,.8,40+i,lean=(.1*(i-1),0,.05))
    # masts with hooks
    beam(p,(7.6,2.2,13.0),(8.4,17.5,14.6),.6,layer=0,tint=2); beam(p,(8.4,17.5,14.6),(3.4,23.4,12.8),.5,layer=0,tint=2); pole(p,(5.4,2.4,16.0),(8.3,17.0,14.5),.12); hook(p,(-.4,17.2,17.0),(3.4,23.4,12.8))
    bar_front(p); M=p.mark
    for i,s in enumerate((-1,1)): M(f'hip{i}',(s*HX,0,-HZ),(s,0,0))
    M('perch_front',(2.4,2.32,-12.4),(0,0,1)); M('perch_wheel',(-6.0,2.32,HC[2]),(1,0,0)); M('perch_stern',(0,2.32,15.4),(0,0,-1)); M('perch_right',(5.6,2.32,-2.4),(-.3,0,1))
    M('clamp_c',(.2,FY,HC[2]),(0,0,1)); M('spark_tail',sp[7]+Y*1.75,(0,0,1)); M('spark_hub',(6.0,2.92,9.6),(0,0,1)); M('jet_t',(-7.6,2.4,11.4),(0,0,1),(-.2,1,.1)); M('drip',(0,-4,-8))
    M('anchor_stern',(-.4,17.2,17.0),(0,0,-1)); M('tree0',(6.6,3.2,-12.8)); M('tree1',(4.5,3.2,15.9))
    # -- the great wheel
    d=Part('wheel',seed=6); q,n=arc((0,0,0),RH,0,360,(0,0,1),(0,1,0),6); q[-1]=q[0]; n[-1]=n[0]; d.road(q,-n,W,thick=.3)
    d.ring((0,0,0),X,RH+.9,.52,5.0,layer=3,seg=48,bevel=.1)
    for s in (-1,1): d.ring((s*2.72,0,0),X,RH+.95,1.0,.55,layer=0,tint=5,seg=48); d.ring((s*2.72,0,0),X,RH+.2,.3,.7,layer=6,seg=48,solid=False)
    for x in (-1.75,1.75): d.ring((x,0,0),X,RH+1.12,.3,.35,layer=6,seg=48,solid=False)
    for k in range(28):
        a=(k+.5)*2*math.pi/28; v=A([0,math.sin(a),math.cos(a)]); t=np.cross(X,v); R=np.stack([X,v,t],1)
        for x in (-2.15,0,2.15): d.box(v*(RH+.93)+X*x,(.62 if x else 2.9,.16,1.5),R=R,layer=[0,1,0,3][k%4],tint=[0,2,5,0][k%4],bevel=.05,solid=False)
        a=k*2*math.pi/28; v=A([0,math.sin(a),math.cos(a)]); t=np.cross(X,v); R=np.stack([X,v,t],1); d.box(v*(RH+1.0),(5.6,.4,.7),R=R,layer=0 if k%2 else 2,tint=2,bevel=.08,solid=False)
        for x in (-1.2,0,1.2): tine(d,[v*(RH+1.0)+X*x,v*(RH+2.2)+t*.3+X*x*1.1,v*(RH+3.2)+t*1.3+X*x*1.15],r=.17,n=5,seg=5)
        for s in (-1,1): d.lathe(v*(RH+.45)+X*s*3.0,(s,0,0),[(.2,0),(.16,.14),(0,.14)],seg=6,layer=2,solid=False,smooth=False)
    w=dict(c=[[2.4,2.32,-12.4],[-5.6,2.32,-3.0,'w'],[-5.8,2.32,3.6,'w'],[0,2.6,5.2,'r'],[0,5,11,'r'],[0,11,13.4,'r'],[0,17,11.2,'r'],[0,20,6.2,'r'],[.2,FY,HC[2]+1.6,'d']])
    return p,[d],dict(wheel=dict(p=[float(x) for x in HC],axis=[1,0,0],rate=.30)),w
# ==================================================================================== legs, one set for all
def legset():
    th=limb('thigh',TH,tint=1,seed=5,style=1,taper=.86); sh=limb('shin',SH,tint=0,seed=6,drum=False,tongue=True,taper=.74,style=1)
    for s in (-1,1):
        beam(th,(s*3.05,-1.0,-3.8),(s*2.95,-1.0,-TH+4.8),.3,.5,layer=0,tint=2,solid=False)
        for i in range(9): z=-4.4-i*1.35; tine(th,[(s*3.0,-1.1,z),(s*3.7,-2.0,z-.2),(s*3.6,-3.2,z-.8)],r=.13,n=5,seg=5)
        for i in range(12): z=-3.6-i*1.45; k=1-i*.02; tine(sh,[(s*2.7*k,-.9,z),(s*3.5*k,-1.7,z-.3),(s*3.5*k,-2.8,z-1.0)],r=.12,n=5,seg=5)
    for z in (-6,-12.5): vine(th,(0,-2.4,z),2.6,seed=int(-z),tint=7)
    return [coxa('coxa',tint=0,inner=4.8),th,sh,foot('foot',R=3.7,tint=1,toes=5),tongue('tongue',tint=0)]
OFFS={'thresher_head':[0,.5],'thresher_mid':[.18,.68,.36,.86],'thresher_tail':[.54,.04]}
def build():
    L=legset(); out={}
    for n,f,hz in (('thresher_head',head,[HZ]),('thresher_mid',mid,[-HZ,HZ]),('thresher_tail',tail,[-HZ])):
        p,sp,sd,wy=f(); hips=[(s*HX,0,z) for z in hz for s in (-1,1)]
        out[n]=([p]+sp+L,dict(thigh=TH,shin=SH,ankle=3.2,r=2.4,curl=5.0,hips=hips,paints=PAINTS,spin=sd,ways=wy,walk=dict(stand=24,rest=11.5,reach=17,rest_reach=23.5,stride=17,swing=.36,lift=6,speed=4.2,splay=1.12,offs=OFFS[n])))
    return out
BODIES=build()
if __name__=='__main__':
    import copy; done=False; want=sys.argv[1:]
    for n,(ps,ex) in BODIES.items():
        if want and n not in want: continue
        shade(ps if not done else [q for q in ps if q.name not in('coxa','thigh','shin','foot','tongue')],rays=28,home=True); done=True; write_glb(DIR+n+'.glb',ps,ex)
