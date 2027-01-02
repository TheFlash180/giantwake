"""What comes back to the valley when the giants wake: tin ducks, frogs, reeds, seed beetles, flowers, paper birds, bell sheep, and a small village. -> game/assets/life/life.glb
Creatures look along -z and stand on y=0. What moves is written in UV: x = which piece (0 body, 1/2 right and left wing or petal, 3/4 the two pairs of legs, 5 head), y = where its joint sits. game/shaders/life.gdshader does the moving."""
from kit import *
OUT=__file__.rsplit('/',1)[0]+'/../game/assets/life/life.glb'
X,Y,Z=(1,0,0),(0,1,0),(0,0,1); P=[]
def new(n,seed): p=Part(n,seed=seed); P.append(p); return p
class piece:
    """everything made inside belongs to one moving piece"""
    def __init__(s,p,code,at=0.): s.p,s.c,s.at=p,code,at
    def __enter__(s): s.n={k:len(s.p.m[k][3]) for k in s.p.m}
    def __exit__(s,*a):
        for k,n in s.n.items():
            for u in s.p.m[k][3][n:]: u[:,0]=s.c; u[:,1]=s.at
def egg(p,c,r,seg=12,rings=6,axis=Z,**k):
    """a riveted shell: r = (across, up) at its fattest, half length along the axis"""
    a=np.linspace(-90,90,rings+1); p.lathe(c,axis,[(max(0,math.cos(math.radians(t)))*r[0],math.sin(math.radians(t))*r[1]) for t in a],seg=seg,solid=False,wear_steps=False,**k)
def eye(p,at,d,r=.05): p.lathe(at,d,[(r*1.5,0),(r*1.5,r*.5),(r,r*.7)],seg=10,layer=6,solid=False); p.lathe(A(at)+unit(d)*r*.5,d,[(r,0),(r*.8,r*.5),(0,r*.8)],seg=8,mat='glow',solid=False)

# ================================================================ the lake
d=new('duck',1)      # floats with y=0 on the water
d.lathe((0,.1,.38),(0,.12,-1),[(0,0),(.16,.05),(.26,.2),(.3,.42),(.27,.62),(.16,.78),(0,.84)],seg=14,layer=0,tint=5,solid=False,wear_steps=False)
d.box((0,.2,.40),(.2,.05,.26),R=rot(X,28),layer=0,tint=1,bevel=.02,solid=False)
d.ring((0,.14,-.06),(0,.12,-1),.312,.03,.05,layer=6,seg=16,solid=False,bevel=.01)
for s,c in ((1,1),(-1,2)):
    with piece(d,c,.26): d.box((s*.29,.2,.06),(.05,.2,.42),R=rot(Y,-s*6),layer=0,tint=3,bevel=.02,solid=False,taper=(.8,.8)); d.box((s*.32,.17,.14),(.03,.12,.34),R=rot(Y,-s*6),layer=6,bevel=.01,solid=False)
with piece(d,5,.3):
    d.tube(smooth([(0,.2,-.24),(0,.38,-.34),(0,.52,-.36)],7),.075,seg=9,layer=6)
    egg(d,(0,.6,-.4),(.135,.17),layer=0,tint=3); d.box((0,.57,-.61),(.13,.035,.17),R=rot(X,-6),layer=6,bevel=.012,solid=False,taper=(.8,1)); d.box((0,.535,-.59),(.11,.025,.13),layer=2,bevel=.01,solid=False)
    for s in (-1,1): eye(d,(s*.105,.64,-.47),(s,.15,-.35),.026)
    d.lathe((0,.72,-.36),Y,[(.03,0),(.05,.02),(.012,.05),(.012,.12),(0,.12)],seg=8,layer=6,solid=False)      # its winding key

f=new('frog',2)
f.lathe((0,.12,.22),(0,.35,-1),[(0,0),(.13,.03),(.19,.14),(.19,.28),(.13,.4),(0,.45)],seg=12,layer=0,tint=3,solid=False,wear_steps=False)
f.lathe((0,.075,.18),(0,.2,-1),[(0,0),(.12,.03),(.17,.16),(.14,.32),(0,.38)],seg=10,layer=6,solid=False,wear_steps=False)
for s in (-1,1): f.lathe((s*.1,.29,-.1),(s*.35,.8,-.35),[(.06,-.03),(.06,.03),(.05,.05)],seg=10,layer=0,tint=3,solid=False); eye(f,(s*.115,.315,-.12),(s*.45,.5,-.7),.032)
with piece(f,3,.14):
    for s in (-1,1): f.box((s*.2,.13,.14),(.075,.1,.3),R=rot(X,-24),layer=0,tint=3,bevel=.02,solid=False); f.box((s*.23,.05,.12),(.05,.05,.32),R=rot(X,14),layer=2,bevel=.01,solid=False); f.box((s*.24,.015,.0),(.13,.025,.15),layer=6,bevel=.008,solid=False)
with piece(f,4,-.12):
    for s in (-1,1): f.tube([(s*.13,.15,-.12),(s*.18,.08,-.15),(s*.17,.02,-.2)],.024,seg=6,layer=2); f.box((s*.17,.012,-.23),(.09,.02,.09),layer=6,bevel=.006,solid=False)

r=new('reed',3)      # a clump: wire stems, tin blades, copper heads
g=np.random.default_rng(3)
for i in range(9):
    a=g.uniform(0,6.28); q=A([math.cos(a),0,math.sin(a)])*g.uniform(.05,.5); h=g.uniform(1.3,2.3); ln=A([math.cos(a),0,math.sin(a)])*h*.1
    p=[q+ln*t*t+A([0,h*t,0]) for t in np.linspace(-.35,1,5)]; r.tube(p,.014,seg=4,layer=0,tint=3)
    if i%3!=2: r.lathe(p[-1]-A([0,.05,0]),Y,[(0,0),(.045,.02),(.05,.2),(.03,.27),(.008,.29),(.006,.42),(0,.42)],seg=7,layer=6,solid=False,wear_steps=False)
for i in range(9):
    a=g.uniform(0,6.28); o=A([math.cos(a),0,math.sin(a)]); s=np.cross(o,A([0.,1,0]))*.028; q=o*g.uniform(.05,.45); h=g.uniform(.8,1.7); T=[q+o*h*.35*max(t,0)**2.2+A([0,h*t*(1-.22*t*t),0]) for t in np.linspace(-.3,1,5)]
    for j in range(4):
        w0,w1=1-max(0,j-1)/3.4,1-j/3.4
        for sg in (1,-1):
            n=unit(np.cross(s,T[j+1]-T[j]))*sg; k=[T[j]-s*w0,T[j]+s*w0,T[j+1]+s*w1*(j<3),T[j+1]-s*w1*(j<3)]; k=k if sg>0 else k[::-1]; r.tris([k[z] for z in (0,1,2,0,2,3)],[n]*6,layer=0,tint=3)

# ================================================================ the fields
b=new('beetle',4)      # carries a seed as big as itself
b.lathe((0,.3,.4),(0,.05,-1),[(0,0),(.2,.05),(.3,.22),(.3,.46),(.2,.62),(0,.66)],seg=12,layer=2,solid=False,wear_steps=False)
for s in (-1,1):
    b.lathe((s*.02,.34,.42),(0,.06,-1),[(0,0),(.22,.05),(.33,.24),(.33,.44),(.2,.6),(0,.62)],seg=10,layer=0,tint=1,solid=False,wear_steps=False,arc=(5,88) if s>0 else (92,175))
b.box((0,.66,.12),(.03,.03,.5),R=rot(X,-4),layer=6,bevel=.01,solid=False)
b.tube(smooth([(-.2,.6,.2),(-.18,.82,.16),(.18,.82,.16),(.2,.6,.2)],9),.018,seg=5,layer=6); b.tube(smooth([(-.2,.6,-.02),(-.18,.82,.02),(.18,.82,.02),(.2,.6,-.02)],9),.018,seg=5,layer=6)
b.lathe((0,.95,.36),(0,.1,-1),[(0,0),(.12,.04),(.2,.18),(.2,.34),(.1,.5),(0,.56)],seg=9,layer=5,solid=False,smooth=False)
with piece(b,5,.3):
    egg(b,(0,.32,-.34),(.17,.15),layer=0,tint=1)
    for s in (-1,1): eye(b,(s*.1,.38,-.44),(s*.5,.35,-.8),.035); b.tube(smooth([(s*.06,.42,-.42),(s*.14,.62,-.56),(s*.2,.66,-.74)],6),.01,seg=4,layer=2); b.lathe((s*.2,.66,-.74),(0,0,-1),[(0,-.03),(.03,0),(0,.03)],seg=6,layer=6,solid=False); b.box((s*.06,.24,-.52),(.03,.04,.14),R=rot(Y,s*18),layer=6,bevel=.01,solid=False)
for i in range(3):
    for s in (-1,1):
        z=-.14+i*.2
        with piece(b,3 if (i+(s>0))%2 else 4,z): b.tube([(s*.22,.3,z),(s*.44,.36,z+(i-1)*.06),(s*.54,.0,z+(i-1)*.12)],.024,seg=5,layer=2); b.box((s*.55,.02,z+(i-1)*.12-.02),(.07,.04,.1),layer=6,bevel=.01,solid=False)

g=np.random.default_rng(9)
for name,seed,tint,n,cup in (('flower_a',5,1,6,.17),('flower_b',6,5,5,.13),('flower_c',7,7,8,.2)):      # tin petals round a brass heart; three to a clump
    w=new(name,seed)
    for i in range(3):
        a=i*2.1+g.uniform(-.4,.4); q=A([math.cos(a),0,math.sin(a)])*g.uniform(.1,.26); h=[.62,.46,.34][i]*g.uniform(.9,1.15); top=q*1.35+A([0,h,0])
        w.tube([q*.8+A([0,-.08,0]),q*1.05+A([0,h*.5,0]),top],.011,seg=4,layer=0,tint=3)
        w.lathe(top,Y,[(0,-.02),(.03,0),(.036,.025),(0,.045)],seg=7,layer=6,solid=False,wear_steps=False)
        for j in range(n):      # petals lie open here; the shader folds them up about their root
            b_=2*math.pi*j/n+i; o=A([math.cos(b_),0,math.sin(b_)]); s=np.cross(o,A([0.,1,0])); c=top+A([0,.012,0])
            K=[c+o*.02-s*.012,c+o*.02+s*.012,c+o*cup*.6+s*cup*.36+A([0,.015,0]),c+o*cup+A([0,-.012,0]),c+o*cup*.6-s*cup*.36+A([0,.015,0])]
            for sg in (1,-1):
                T=[K[z] for z in ((0,1,2,0,2,4,4,2,3) if sg<0 else (0,2,1,0,4,2,4,3,2))]
                nn=unit(np.cross(T[1]-T[0],T[2]-T[0])); w.tris(T,[nn]*9,layer=0,tint=tint)
                w.m['hull'][3][-1][:]=[[1+(b_%(2*math.pi))/6.2832*.99,np.dot(t-c,o)] for t in T]      # which way the petal points, and how far out along it
        l=np.cross(unit(q),A([0.,1,0])); w.tris([q-l*.02,q+l*.02,q*2.0+A([0,h*.42,0]),q+l*.02,q-l*.02,q*2.0+A([0,h*.42,0])],[A([0.,1,0])]*6,layer=0,tint=3)

# ================================================================ the air
v=new('bird',8)      # folded paper over tin ribs
def sheet(p,q,layer=0,tint=7):
    for k in (q,q[::-1]):
        n=unit(np.cross(k[1]-k[0],k[2]-k[0])); T=[k[0],k[1],k[2]]+([k[0],k[2],k[3]] if len(k)>3 else []); p.tris(T,[n]*len(T),layer=layer,tint=tint)
V=lambda *a:A(a,float)
sheet(v,[V(0,.03,-.42),V(.07,.02,.02),V(0,-.09,.12)]); sheet(v,[V(0,.03,-.42),V(-.07,.02,.02),V(0,-.09,.12)]); sheet(v,[V(.07,.02,.02),V(0,.03,.42),V(0,-.09,.12)],tint=7); sheet(v,[V(-.07,.02,.02),V(0,.03,.42),V(0,-.09,.12)])
sheet(v,[V(0,.03,.3),V(.16,.05,.62),V(0,.02,.54),V(-.16,.05,.62)],tint=1)
v.tube([(0,.03,-.4),(0,.0,-.52),(0,.0,-.58)],.014,seg=4,layer=6); v.lathe((0,.03,-.36),Z,[(0,-.06),(.05,-.02),(.045,.04),(0,.08)],seg=7,layer=0,tint=1,solid=False)
for s,c in ((1,1),(-1,2)):
    with piece(v,c,.05): sheet(v,[V(s*.05,.03,-.18),V(s*.5,.05,-.2),V(s*.46,.05,.12),V(s*.05,.03,.2)]); v.tube([(s*.05,.035,-.18),(s*.5,.055,-.2)],.011,seg=4,layer=6)
    with piece(v,c+.4,.5): sheet(v,[V(s*.5,.05,-.2),V(s*1.02,.04,.1),V(s*.72,.05,.1),V(s*.46,.05,.12)],tint=5); v.tube([(s*.5,.055,-.2),(s*1.02,.045,.1)],.008,seg=4,layer=6)

# ================================================================ the moor
s_=new('sheep',10)
s_.lathe((0,.78,.52),(0,0,-1),[(0,0),(.26,.03),(.36,.2),(.38,.5),(.36,.8),(.27,.98),(0,1.02)],seg=14,layer=2,solid=False,wear_steps=False)
g=np.random.default_rng(12)      # the fleece: curls of tin, each a little bowl
for i in range(8):
    for j in range(7):
        a=math.radians(-32+j*244/6+ (i%2)*18); z=.46-i*.128; rr=.36+.03*math.sin(i*.9+.4); n=A([math.cos(a),math.sin(a),(3.5-i)*.09]); n=unit(n); s_.lathe(A([math.cos(a)*rr,.80+math.sin(a)*rr*.98,z])+n*-.01,n,[(.105,-.03),(.10,.035),(.05,.075),(0,.05)],seg=6,layer=0,tint=7 if g.random()<.84 else 4,solid=False,wear_steps=False,smooth=False)
s_.lathe((0,.86,.52),(0,.2,1),[(.07,0),(.09,.1),(0,.18)],seg=7,layer=0,tint=7,solid=False)
with piece(s_,5,1.0):
    s_.tube(smooth([(0,.92,-.42),(0,1.06,-.58),(0,1.13,-.68)],6),.1,seg=9,layer=2)
    s_.loft([[(x*k,1.13+y*k2+o,zz) for x,y in ((-.09,-.1),(.09,-.1),(.13,.02),(.08,.12),(-.08,.12),(-.13,.02))] for k,k2,o,zz in ((1.05,1.05,.02,-.62),(1.0,1.0,.0,-.78),(.72,.72,-.05,-.96),(.5,.5,-.07,-1.02))][::-1],layer=0,tint=6,panels=False,solid=False)
    for s in (-1,1):
        eye(s_,(s*.115,1.17,-.8),(s,.2,-.5),.028); s_.box((s*.2,1.17,-.68),(.2,.035,.1),R=rot(Z,-s*22),layer=0,tint=6,bevel=.012,solid=False)
        q=[(s*(.09+.1*math.sin(t*2.2)+.05*t),1.25+.09*math.sin(t*3.6+.6)-.05*t,-.66+.11*(1-math.cos(t*3.4))) for t in np.linspace(0,1.5,11)]; s_.tube(q,.032,seg=6,layer=6)
    s_.ring((0,1.02,-.55),(0,-.55,-.8),.17,.03,.05,layer=1,tint=1,seg=14,solid=False,bevel=.01)
    s_.lathe((0,.72,-.66),Y,[(0,.0),(.10,.0),(.105,.02),(.075,.09),(.06,.15),(.02,.18),(0,.18)],seg=12,layer=6,solid=False,wear_steps=False); s_.lathe((0,.69,-.66),Y,[(0,0),(.028,.02),(0,.05)],seg=6,layer=3,solid=False)
for x,z,c in ((1,-.3,3),(-1,.32,3),(-1,-.3,4),(1,.32,4)):
    with piece(s_,c,z): s_.tube([(x*.18,.62,z),(x*.19,.34,z+.03),(x*.19,.08,z)],.042,seg=7,layer=2); s_.lathe((x*.19,.34,z+.03),X,[(0,-.05),(.055,-.05),(.055,.05),(0,.05)],seg=8,layer=6,solid=False); s_.lathe((x*.19,0,z),Y,[(0,0),(.075,0),(.055,.12),(0,.13)],seg=8,layer=3,solid=False)

# ================================================================ the village: built by the keepers out of what fell off the giants
def beam(p,a,b,w=.22,layer=5,**k): a=A(a,float);b=A(b,float); L=b-a; p.box((a+b)/2,(w,w,np.linalg.norm(L)),R=look(L,(0,1,0) if abs(unit(L)[1])<.9 else (0,0,1)),layer=layer,bevel=.03,solid=False,cell=9,**k)
def window(p,c,n,w=.9,h=1.1,sill=True):
    c=A(c,float); n=unit(n); x=np.cross(A([0.,1,0]),n); R=np.stack([x,A([0.,1,0]),n],1)
    p.box(c+n*.02,(w,h,.06),R=R,mat='glow',bevel=.01,solid=False,cell=9)
    for s in (-1,1): p.box(c+x*s*(w/2+.06)+n*.04,(.14,h+.26,.18),R=R,layer=5,bevel=.02,solid=False,cell=9); p.box(c+A([0,s*(h/2+.06),0])+n*.04,(w+.26,.14,.18),R=R,layer=5,bevel=.02,solid=False,cell=9)
    p.box(c+n*.07,(.05,h,.05),R=R,layer=2,lite=True,solid=False,cell=9); p.box(c+n*.07,(w,.05,.05),R=R,layer=2,lite=True,solid=False,cell=9)
    if sill:
        for s in (-1,1): p.box(c+x*s*(w*.5+.38)+n*.06,(w*.5,h+.1,.06),R=R@rot(Y,s*-14),layer=1,tint=1,bevel=.015,solid=False,cell=9)
def door(p,c,n,tint=3):
    c=A(c,float); n=unit(n); x=np.cross(A([0.,1,0]),n); R=np.stack([x,A([0.,1,0]),n],1)
    p.box(c+A([0,1.05,0])+n*.03,(1.1,2.1,.12),R=R,layer=0,tint=tint,bevel=.03,solid=False); p.box(c+A([0,2.2,0])+n*.08,(1.5,.2,.26),R=R,layer=5,bevel=.03,solid=False)
    for s in (-1,1): p.box(c+x*s*.65+A([0,1.05,0])+n*.06,(.18,2.2,.2),R=R,layer=5,bevel=.03,solid=False)
    for y in (.45,1.65): p.box(c+A([0,y,0])+n*.1,(1.0,.1,.04),R=R,layer=2,bevel=.01,solid=False)
    p.lathe(c+x*.38+A([0,1.05,0])+n*.09,n,[(.02,0),(.02,.05),(.05,.07),(0,.11)],seg=8,layer=6,solid=False); p.box(c+n*.55+A([0,-.1,0]),(1.6,.3,.9),R=R,layer=4,bevel=.05)
def gable(p,w,l,y0,y1,rise,wall=4,wt=15,roof=0,rt=1,over=.55,x=0,z=0):
    """walls from y0 to y1, ridge along z"""
    p.box((x,(y0+y1)/2,z),(w,y1-y0,l),layer=wall,tint=wt,bevel=.06,cell=1.6); p.box((x,.05,z),(w+.35,.7,l+.35),layer=4,bevel=.08); p.box((x,y0/2-.2,z),(w+.3,abs(y0)+.4,l+.3),layer=4,bevel=.05,solid=False,cell=9)
    for s in (-1,1):
        T=[(x-w/2,y1,z+s*l/2),(x+w/2,y1,z+s*l/2),(x,y1+rise,z+s*l/2)]; p.tris(T if s>0 else T[::-1],[(0,0,s)]*3,layer=wall,tint=wt); p.solid(T if s>0 else T[::-1])
        for q in ((x-w/2,z),(x+w/2,z)): beam(p,(q[0],.3,z+s*l/2),(q[0],y1,z+s*l/2),.26)
        beam(p,(x-w/2,y1,z+s*l/2),(x+w/2,y1,z+s*l/2)); 
    an=math.degrees(math.atan2(rise,w/2)); sl=math.hypot(rise,w/2)+over; n=5
    for s in (-1,1):
        R=rot(Z,-s*an); c=A([x,y1+rise,z])+R@A([s*sl/2,.07,0]); p.box(c,(sl,.14,l+over*2),R=R,layer=2,bevel=.02,cell=9)
        for i in range(n):      # sheets of old plate, laid like tiles, no two alike
            m=int(round((l+over*2)/1.25))
            for j in range(m):
                dz=(j+.5)*(l+over*2)/m-(l+over*2)/2; t=int(p.rng.choice([rt,rt,rt,0,2])); lay=int(p.rng.choice([roof,roof,1]))
                p.box(A([x,y1+rise,z])+R@A([s*(i+.5)*sl/n,.19+.02*p.rng.random(),dz]),(sl/n*1.16,.05,(l+over*2)/m*.985),R=R@rot(Z,-s*3.2)@rot(Y,p.rng.uniform(-1.4,1.4)),layer=lay,tint=t,bevel=.015,solid=False,cell=9)
    p.tube([(x,y1+rise+.2,z-l/2-over),(x,y1+rise+.2,z+l/2+over)],.13,seg=8,layer=6)
def chimney(p,at,h,name):
    x,y,z=at; p.box((x,y+h/2,z),(.95,h,.95),layer=4,bevel=.05); p.box((x,y+h+.08,z),(1.2,.22,1.2),layer=4,bevel=.05); p.lathe((x,y+h+.18,z),Y,[(.22,0),(.26,.1),(.22,.5),(.3,.6),(.24,.62),(.16,.3)],seg=12,layer=6,solid=False); p.mark(name,(x,y+h+.8,z))

h=new('house_a',21)      # the low one: a boiler shed leans on it, so there is a way up over the crates
gable(h,6.4,8.4,-1.6,3.0,2.3); door(h,(0,.35,4.2),Z); window(h,(-2.1,1.75,4.2),Z); window(h,(2.1,1.75,4.2),Z); window(h,(-3.2,1.75,-1.6),(-1,0,0)); window(h,(-3.2,1.75,1.5),(-1,0,0)); window(h,(0,1.8,-4.2),(0,0,-1)); window(h,(0,3.75,4.2),Z,.6,.7,False)
h.box((4.5,1.0,-1.0),(2.7,4.4,4.2),layer=0,tint=2,bevel=.08); h.box((4.55,3.3,-1.0),(3.1,.16,4.7),R=rot(Z,-7),layer=1,tint=0,bevel=.03)
h.box((4.6,.55,2.0),(1.3,1.3,1.3),layer=5,bevel=.05); h.box((4.2,.9,1.75),(.9,2.2,.8),layer=5,bevel=.05,solid=False) if 0 else None
h.box((4.3,1.35,1.55),(1.1,2.3,.9),R=rot(Y,8),layer=5,bevel=.05); h.lathe((5.8,-.1,1.9),Y,[(0,0),(.42,0),(.48,.45),(.42,1.0),(.36,1.0),(.36,.9),(0,.9)],seg=14,layer=5)
chimney(h,(1.7,3.6,-2.7),2.7,'smoke')

h=new('house_b',22)      # the tall one, an outside stair and a balcony
h.box((0,1.4,0),(5.6,3.4,5.6),layer=4,tint=0,bevel=.08,cell=1.6); h.box((0,-1.1,0),(5.9,2.8,5.9),layer=4,bevel=.08,cell=9)
gable(h,6.4,6.4,3.1,6.0,2.6,wall=0,wt=7,rt=3); h.box((0,3.05,0),(6.8,.25,6.8),layer=5,bevel=.04)
door(h,(-1.3,.35,2.8),Z,1); window(h,(1.4,1.75,2.8),Z); window(h,(-1.5,4.6,3.2),Z); window(h,(1.5,4.6,3.2),Z); window(h,(-3.2,4.6,0),(-1,0,0),1.2); window(h,(0,4.6,-3.2),(0,0,-1),1.2); window(h,(0,6.9,3.2),Z,.7,.7,False); window(h,(-2.8,1.75,0),(-1,0,0))
for i in range(9): h.box((4.15,.25+i*.36,3.4-i*.62),(1.4,.12,.66),layer=5,bevel=.02,cell=9)
for s in (3.5,4.8): beam(h,(s,.1,3.6),(s,3.2,-2.0),.16)
h.box((4.0,3.1,-2.9),(2.0,.16,2.2),layer=5,bevel=.03); 
for x,z in ((4.85,-1.9),(4.85,-3.9)): beam(h,(x,-1.4,z),(x,4.3,z),.18)
beam(h,(4.85,4.2,-1.9),(4.85,4.2,-3.9),.1); h.guard([(4.85,3.18,-1.9),(4.85,3.18,-3.9)],h=1.05); door(h,(3.2,3.2,-2.4),X,3)
h.box((4.4,3.85,-3.6),(.95,1.35,.7),layer=5,bevel=.04)                                             # a chest on the landing: the first step to the roof
h.box((3.55,5.35,-3.9),(1.5,.14,1.3),layer=2,bevel=.03); beam(h,(3.2,4.3,-4.2),(4.1,5.3,-4.2),.1,layer=2)   # the shelf of a hoist, the second
chimney(h,(-1.8,6.6,-1.6),2.9,'smoke'); h.mark('find',(0,9.75,1.2))

h=new('house_c',23)      # a boiler off a giant, stood on end
h.lathe((0,-1.6,0),Y,[(0,0),(3.5,0),(3.5,1.9),(3.3,2.0),(3.3,2.28),(3.3,2.75),(3.3,3.6),(3.3,4.5),(3.3,5.2),(3.42,5.25),(3.42,5.5),(3.3,5.55),(3.3,6.0),(0,6.0)],seg=22,layer=0,tint=0)
for y in (.5,3.8): h.ring((0,y,0),Y,3.47,.2,.3,layer=2,seg=24,solid=False)
for a in range(0,360,15): c,s=math.cos(math.radians(a)),math.sin(math.radians(a)); h.lathe((c*3.45,3.8,s*3.45),(c,0,s),[(.07,0),(.06,.07),(0,.09)],seg=6,layer=6,solid=False)
h.lathe((0,4.3,0),Y,[(3.95,-.12),(3.95,0),(2.6,1.05),(1.1,2.05),(.5,2.3),(.5,2.7),(0,2.75)],seg=16,layer=1,tint=2,smooth=False)
for i in range(16): a=math.radians(i*22.5); h.tube([(math.cos(a)*r_,y,math.sin(a)*r_) for r_,y in ((3.97,4.28),(2.6,5.4),(1.1,6.4))],.05,seg=5,layer=6)
door(h,(0,.35,3.36),Z,1)
for a in (38,142,205,270,335): c,s=math.cos(math.radians(a)),math.sin(math.radians(a)); h.lathe((c*3.26,2.1,s*3.26),(c,0,s),[(.62,0),(.62,.16),(.48,.2),(.46,.1)],seg=16,layer=6,solid=False); h.lathe((c*3.26,2.1,s*3.26),(c,0,s),[(.48,0),(.46,.09),(0,.12)],seg=14,mat='glow',solid=False)
h.lathe((0,6.9,0),Y,[(.3,0),(.34,.1),(.28,.9),(.44,1.05),(.36,1.1),(.2,.8)],seg=12,layer=6,solid=False); h.mark('smoke',(0,8.2,0))

h=new('mill',24)      # a wind pump that is also the look-out. A stair winds up round it
h.box((0,-.6,0),(5.0,2.0,5.0),layer=4,bevel=.1)
for sx in (-1,1):
    for sz in (-1,1): beam(h,(sx*1.9,.3,sz*1.9),(sx*1.0,11.0,sz*1.0),.34)
for y0,y1 in ((.4,3.6),(3.6,7.0),(7.0,10.6)):
    k=lambda y:1.9-.9*(y-.3)/10.7
    for sx,sz,tx,tz in ((1,1,-1,1),(-1,1,-1,-1),(-1,-1,1,-1),(1,-1,1,1)): beam(h,(sx*k(y0),y0,sz*k(y0)),(tx*k(y1),y1,tz*k(y1)),.12,layer=2); beam(h,(sx*k(y1),y1,sz*k(y1)),(tx*k(y1),y1,tz*k(y1)),.2)
h.box((0,.0,4.5),(1.9,.84,1.3),layer=4,bevel=.06)      # the first step, from the grass
n=30
for i in range(n):
    a=math.radians(90+i*21); R=rot(Y,-(90+i*21)); y=.75+i*.36; h.box((math.cos(a)*3.3,y,math.sin(a)*3.3),(1.7,.12,1.5),R=R,layer=5,bevel=.02,cell=9)
    beam(h,(math.cos(a)*1.2,y-.5,math.sin(a)*1.2),(math.cos(a)*4.05,y-.1,math.sin(a)*4.05),.1,layer=2)
    if i%2==1: beam(h,(math.cos(a)*4.1,y,math.sin(a)*4.1),(math.cos(a)*4.1,y+1.0,math.sin(a)*4.1),.07,layer=2)
h.tube([(math.cos(math.radians(90+i*21))*4.1,1.75+i*.36,math.sin(math.radians(90+i*21))*4.1) for i in range(1,n-1)],.05,seg=6,layer=6)
h.guard([(math.cos(math.radians(90+i*21))*4.06,.81+i*.36,math.sin(math.radians(90+i*21))*4.06) for i in range(1,n)],h=1.05,foot=.3)      # from the second step on: the way in is as wide as the step      # felt as well as seen: nobody rolls through the handrail
h.lathe((0,.4,0),Y,[(0,0),(.3,0),(.22,10.8),(0,10.8)],seg=8,layer=2)
h.lathe((0,11.35,0),Y,[(0,-.2),(2.3,-.2),(2.4,-.1),(2.3,0),(0,0)],seg=16,layer=5)      # the look-out floor, a step up from the last stair
for i in range(12):
    a=math.radians(i*30+15)
    if i not in (10,11): beam(h,(math.cos(a)*2.2,11.3,math.sin(a)*2.2),(math.cos(a)*2.2,12.2,math.sin(a)*2.2),.09,layer=2)
R0=arc((0,12.2,0),2.2,15,285,X,Z,9)[0]; h.tube(R0,.05,seg=6,layer=6); h.guard([q-A([0,.85,0]) for q in A(R0)],h=.95)      # open where the stair arrives
e=[(math.cos(math.radians(350))*r_,11.19,math.sin(math.radians(350))*r_) for r_ in (4.1,2.4)]; h.tube([A(q)+A([0,1.0,0]) for q in e],.05,seg=6,layer=6); beam(h,e[0],A(e[0])+A([0,1.0,0]),.07,layer=2); h.guard(e,h=1.05,foot=.1)      # and the stair ends in a rail, not in the air
for s in (-1,1): beam(h,(s*.5,11.3,0),(s*.12,15.4,0),.16)
h.lathe((0,15.3,-.9),Z,[(0,0),(.3,0),(.34,.1),(.34,1.5),(.26,1.7),(0,1.7)],seg=12,layer=6,solid=False)
h.box((0,15.3,2.4),(.06,.9,1.5),layer=1,tint=1,bevel=.02,solid=False,taper=(1,.7)); beam(h,(0,15.3,.8),(0,15.3,2.0),.1,layer=2)
h.mark('find',(0,12.5,.0)); h.mark('axle',(0,15.3,-1.15)); 
w=new('mill_sails',25)      # turns about z
w.lathe((0,0,-.2),Z,[(0,0),(.24,.04),(.3,.16),(.3,.34),(0,.36)],seg=14,layer=6,solid=False); w.ring((0,0,0),Z,2.35,.06,.06,layer=2,seg=36,solid=False,bevel=.01); w.ring((0,0,0),Z,1.2,.05,.05,layer=2,seg=28,solid=False,bevel=.01)
for i in range(12): a=i*30; R=rot(Z,a); w.box(R@A([1.5,0,0]),(1.75,.5,.035),R=R@rot(X,28),layer=0,tint=[1,7,7,5][i%4],bevel=.01,solid=False,cell=9)

l=new('lamp',26)      # a lantern on a crooked pole
l.tube(smooth([(0,-.4,0),(.03,1.2,0),(-.02,2.3,0),(.15,2.85,0),(.5,2.95,0)],14),.05,seg=7,layer=2); l.lathe((0,-.1,0),Y,[(0,0),(.2,0),(.17,.25),(.08,.32)],seg=10,layer=4,solid=False); l.tube([(.5,2.95,0),(.5,2.72,0)],.015,seg=4,layer=2)
l.lathe((.5,2.28,0),Y,[(0,.02),(.12,.02),(.14,.06)],seg=10,layer=6,solid=False); l.lathe((.5,2.58,0),Y,[(.17,0),(.1,.1),(.03,.15),(0,.15)],seg=10,layer=6,solid=False)
for i in range(4): a=i*math.pi/2; l.tube([(.5+math.cos(a)*.13,2.3,math.sin(a)*.13),(.5+math.cos(a)*.14,2.6,math.sin(a)*.14)],.009,seg=4,layer=6)
l.lathe((.5,2.31,0),Y,[(0,0),(.09,.02),(.11,.13),(.08,.25),(0,.27)],seg=10,mat='glow',solid=False)
w=new('well',27)
w.lathe((0,-.8,0),Y,[(0,0),(1.25,0),(1.25,1.55),(1.15,1.65),(.95,1.65),(.9,1.55),(.9,1.2),(0,1.2)],seg=16,layer=4)
for s in (-1,1): beam(w,(s*1.1,.6,0),(s*1.1,2.6,0),.16)
w.cyl((-1.2,2.1,0),(1.2,2.1,0),.12,layer=5,solid=False); w.tube([(1.2,2.1,0),(1.45,2.1,0),(1.45,1.8,0),(1.65,1.8,0)],.03,seg=5,layer=2); w.tube([(0,2.0,0),(0,1.2,0)],.02,seg=4,layer=2)
for s in (-1,1): w.box((0,2.85,s*.45),(2.9,.08,1.15),R=rot(X,s*32),layer=1,tint=1,bevel=.02,cell=9)
w=new('fence',28)      # two metres of it, along x
for x in (-1,0): w.box((x,.45,0),(.13,1.3,.13),R=rot(Z,3 if x else -4),layer=5,bevel=.02,solid=False,cell=9)
for y,a in ((.45,1.5),(.85,-2)): w.box((0,y,.09),(2.1,.13,.05),R=rot(Z,a),layer=5,bevel=.015,solid=False,cell=9)
w.guard([(-1.05,0,0),(1.05,0,0)],h=1.0,th=.2,foot=.5)
if __name__=='__main__':
    import os; os.makedirs(os.path.dirname(OUT),exist_ok=True); shade(P,rays=32,reach=2.5); write_glb(OUT,P)
    for p in P: print('  ',p.name,sum(sum(len(a) for a in p.m[k][0]) for k in p.m)//3,end='')
    print()
