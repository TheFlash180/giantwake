"""Legs shared by the giants. Limb space: x is the joint axis, +y the road side, -z runs down the bone."""
from kit import *
def casing(p,sx,x0,x1,R,tint,o=(0,0,0),seg=28):
    """the round housing of a joint, which the road passes at arm's length: a rolled rim, a dark seam, steel bands and bolts round it"""
    a=A(o)+A([sx*x0,0,0]); L=x1-x0; v=.34; m=L*.5;
    rim=[(R-v*(1-math.sin(math.radians(t))),v*(1-math.cos(math.radians(t)))) for t in (0,22,45,68,90)]
    prof=[(0,0)]+rim+[(R,m-.10),(R-.10,m-.06),(R-.10,m+.06),(R,m+.10)]+[(r,L-z) for r,z in rim[::-1]]+[(R-v-.5,L),(R-v-.58,L-.07),(0,L-.07)]
    p.lathe(a,(sx,0,0),prof,seg=seg,layer=1,tint=tint,wear_steps=False,solid=False)
    for z in (v+.07,L-v-.07): p.ring(a+A([sx*z,0,0]),(1,0,0),R+.045,.12,.13,bevel=.03,layer=6,seg=seg,solid=False)
    for i in range(12):
        q=math.radians(i*30+9); d=A([0,math.cos(q),math.sin(q)]); p.lathe(a+d*(R-.1)+A([sx*m,0,0]),d,[(.15,0),(.15,.13),(.11,.19),(0,.19)],seg=6,layer=2,solid=False,smooth=False)
    t=Part('solid'); t.cyl(a,a+A([sx*L,0,0]),R,bevel=.35 if L>1 else .32,seg=seg); p.col+=t.col      # what Burr touches stays a plain drum
def coxa(name,r=2.4,w=4.4,disc=4.6,seed=1,tint=0,inner=4.8):
    p=Part(name,seed=seed)
    # turntable, flush with the shoulder deck
    p.lathe((0,r-1.5,0),(0,1,0),[(0,0),(disc-.3,0),(disc,.3),(disc,1.1),(disc-.15,1.28),(0,1.28)],seg=36,layer=3,tint=tint)
    p.ring((0,r-.35,0),(0,1,0),disc+.02,.5,.35,layer=6,seg=36,solid=False)
    n=[(0,1,0)]*2
    p.road([(0,r,inner),(0,r,0)],A([0,1.,0]),w,flow=-1)
    pts,d=arc((0,0,0),r,90,-100,(0,0,-1),(0,1,0),8); p.road(pts,d,w,thick=.3,flow=-1)
    p.cyl((-w/2-1.1,0,0),(w/2+1.1,0,0),r-.35,layer=2,bevel=.2,seg=28)
    for sx in (-1,1):
        casing(p,sx,w/2+.35,w/2+1.5,r+.75,tint)
        p.cyl((sx*(w/2+1.4),0,0),(sx*(w/2+1.95),0,0),1.25,layer=6,bevel=.2,seg=16)
        for a in range(8): q=math.radians(a*45+20); p.lathe((sx*(w/2+1.45),math.cos(q)*2.1,math.sin(q)*2.1),(sx,0,0),[(.24,0),(.2,.2),(0,.2)],seg=6,layer=2,solid=False,smooth=False)
        p.box((sx*(w/2+.95),-.2,1.9),(1.1,3.4,3.6),layer=0,tint=tint,bevel=.18)
    return p
def limb(name,L,r=2.4,w=4.4,seed=1,tint=0,taper=.8,drum=True,tongue=False,style=0):
    """thigh (drum at its far end) or shin (a curling tongue down to the ground)"""
    p=Part(name,seed=seed); z0,z1=2.2,L-(1.6 if drum else 2.2); n=max(3,int((z1-z0)/4.2)); secs=[]
    for i in range(n+1):
        t=i/n; z=-(z0+(z1-z0)*t); hw=(w/2+.35)*(1-(1-taper)*t); lo=-(r-.35)*(1.05-.32*math.sin(t*math.pi) if style==0 else 1-.25*t); hi=r-.55
        secs.append([(-hw,hi,z),(-hw*1.04,lo*.35,z),(-hw*.62,lo,z),(hw*.62,lo,z),(hw*1.04,lo*.35,z),(hw,hi,z)])
    p.loft(secs,layer=0,tint=tint,lift=.24,gap=.09,skip=.07,var=(0,0,0,1,3),split=.45)
    # frames and bolts
    for i in range(1,n,2):
        z=secs[i][0][2]; hw=abs(secs[i][0][0])
        for sx in (-1,1): p.box((sx*(hw+.22),-.1,z),(.4,r*1.7,.55),layer=2,bevel=.1,solid=False); p.bolts((sx*(hw+.42),-1.2,z),(sx*(hw+.42),1.1,z),4,(sx,0,0),r=.11)
    end=-L if not tongue else -(L-1.4)
    zs=np.linspace(0,end,max(3,int(abs(end)/2.5))); p.road([(0,r,z) for z in zs],A([0,1.,0]),w,flow=-1)
    if drum:
        q,d=arc((0,0,-L),r,90,-125,(0,0,-1),(0,1,0),8); p.road(q,d,w,thick=.3,flow=-1)
        p.cyl((-w/2-.9,0,-L),(w/2+.9,0,-L),r-.35,layer=2,bevel=.2,seg=28)
        for sx in (-1,1):
            casing(p,sx,w/2+.3,w/2+1.25,r+.55,tint,(0,0,-L)); p.cyl((sx*(w/2+1.2),0,-L),(sx*(w/2+1.7),0,-L),1.05,layer=6,bevel=.18,seg=14)
            p.box((sx*(w/2+.72),0,-L+3.0),(.8,2.6,4.6),layer=0,tint=tint,bevel=.16)
            for a in range(8): v=math.radians(a*45); p.lathe((sx*(w/2+1.2),math.cos(v)*2.0,-L+math.sin(v)*2.0),(sx,0,0),[(.2,0),(.17,.17),(0,.17)],seg=6,layer=2,solid=False,smooth=False)
    # rams along the underside
    for sx in (-1,1): p.piston((sx*1.0,-r*.9,-3.4),(sx*1.0,-r*1.18,-L*.62),.34); 
    p.tube(smooth([(-.2,-r*1.0,-2.5),(-.5,-r*1.35,-L*.3),(.4,-r*1.25,-L*.55),(0,-r*.7,-L*.85)],16),.16,layer=2)
    return p
def foot(name,R=4.4,seed=1,tint=0,toes=5):
    p=Part(name,seed=seed)
    p.lathe((0,-3.2,0),(0,1,0),[(0,0),(R-.4,0),(R,.3),(R-.25,.75),(R*.72,1.5),(R*.5,2.3),(R*.42,3.3),(0,3.3)],seg=30,layer=2,tint=tint)
    p.ring((0,-2.75,0),(0,1,0),R+.1,.4,.4,layer=1,tint=tint,seg=30,solid=False)
    p.lathe((0,-.4,0),(0,1,0),[(1.5,.02),(2.55,0),(2.6,.06),(2.5,.7),(1.7,1.5),(0,1.7)],seg=20,layer=6)
    for i in range(toes):
        a=math.radians(90+360/toes*(i+.5)); d=A([math.cos(a),0,-math.sin(a)]); R_=look(d); p.box(d*(R+.6)+A([0,-2.8,0]),(1.6,.8,2.0),R=R_,layer=0,tint=tint,bevel=.25,taper=(.7,.8)); p.piston(d*2.4+A([0,.3,0]),d*(R+.2)+A([0,-1.9,0]),.26)
    return p
def tongue(name,Rc=5.,w=4.4,seed=1,tint=0,sweep=60):
    """the way up: a quarter pipe that slides on the shin, so it always touches the ground. Origin: the middle of its circle."""
    p=Part(name,seed=seed); u,v=A([0,0,-1.]),A([0,1.,0])
    q,d=arc((0,0,0),Rc,-90,-90-sweep,u,v,5); e=unit(q[-1]-q[-2]); pts=[(0,-Rc-1.75,-3.3),(0,-Rc-.85,-2.4),(0,-Rc-.30,-1.5),(0,-Rc-.05,-.7)]+list(q)+[q[-1]+e*1.8,q[-1]+e*3.6]; nr=[(0,.7,-.7),(0,.8,-.6),(0,.9,-.4),(0,1,-.15)]+list(-d)+[-d[-1]]*2
    p.road(pts,A(nr,float),w,thick=.28)
    for sx in (-1,1):
        q2,d2=arc((sx*(w/2-.1),0,0),Rc+.5,-92,-90-sweep,u,v,6); p.tube(q2,.24,layer=6); p.box((sx*(w/2+.5),-Rc+.1,-.5),(.9,1.0,2.6),layer=0,tint=tint,bevel=.16,solid=False); p.piston((sx*(w/2+.45),-Rc+.5,-.2),(sx*(w/2+.45),q[-3][1],q[-3][2]),.2); p.bolts((sx*(w/2+.5),-Rc+.75,-1.8),(sx*(w/2+.5),-Rc+.75,0),3,(0,1,0),r=.1)
    return p
