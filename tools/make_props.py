"""Everything small: clamps, the gate, the heart, hooks, perches, sparks, mites, waystones, the gates of a timed run, the bench."""
from kit import *
OUT=__file__.rsplit('/',1)[0]+'/../game/assets/models/props.glb'
X,Y,Z=(1,0,0),(0,1,0),(0,0,1); P=[]
def new(n,seed): p=Part(n,seed=seed); P.append(p); return p
def stay(c,a,b):
    # a chain from an eye on the clamp to a stake driven into the deck: nothing hangs in the air, on a curved tank either
    c.chain(a,b,.05,link=.34); b=A(b,float); a=A(a,float)
    c.box((b[0],.03,b[2]),(.46,.10,.46),layer=2,bevel=.03,solid=False); c.cyl((b[0],-.7,b[2]),(b[0],.20,b[2]),.085,layer=2,seg=10,solid=False)
    c.ring((b[0],.20,b[2]),(0,0,1),.13,.05,.05,layer=6,seg=12,solid=False); c.box(a,(.26,.26,.26),layer=2,bevel=.05,solid=False)
# --- a clamp: a rusted yoke bitten into the plates, a screw through it, three lit bolts
c=new('clamp',21)
c.box((0,.16,0),(3.0,.32,2.2),layer=2,bevel=.1)
for s in (-1,1):
    c.box((s*1.12,.95,0),(.62,1.5,1.5),layer=0,tint=1,bevel=.14,taper=(.8,.8)); c.box((s*1.36,.55,0),(.3,.9,1.9),layer=2,bevel=.08); c.piston((s*1.55,.2,.8),(s*1.25,1.5,.35),.12); c.piston((s*1.55,.2,-.8),(s*1.25,1.5,-.35),.12)
    c.bolts((s*1.0,.32,-.9),(s*1.0,.32,.9),3,Y,r=.13,h=.12)
c.box((0,1.78,0),(2.9,.62,1.25),layer=0,tint=1,bevel=.16); c.box((0,1.78,0),(1.5,.8,1.4),layer=2,bevel=.12)
c.cyl((0,.3,0),(0,2.5,0),.34,layer=3,seg=20,bevel=.06)
for i in range(7): c.ring((0,.55+i*.13,0),Y,.42,.1,.06,seg=20,layer=6,solid=False,bevel=.02)
c.lathe((0,2.45,0),Y,[(0,0),(.62,0),(.7,.08),(.7,.3),(.6,.4),(0,.4)],seg=6,layer=6,smooth=False)
c.box((0,2.62,0),(2.6,.2,.26),layer=2,bevel=.06); 
for s in (-1,1): c.lathe((s*1.25,2.5,0),Y,[(0,0),(.16,.05),(.2,.2),(.12,.32),(0,.34)],seg=14,layer=6)
for s in (-1,1): stay(c,(s*1.4,1.9,.3),(s*2.0,.2,1.3)); stay(c,(s*1.4,1.9,-.3),(s*2.0,.2,-1.3))
b=new('bolt',22)      # one of the three lit bolts on a clamp's face, looks along +z
b.lathe((0,0,0),Z,[(0,0),(.27,0),(.3,.05),(.3,.16),(.22,.2)],seg=16,layer=6); b.lathe((0,0,.14),Z,[(.21,0),(.2,.08),(.12,.13),(0,.14)],seg=16,mat='glow',solid=False)
# --- the other clamps: the same rusted feet and lamps, but each shows what opens it
def feet(c,depth=2.2,jaws=True):
    c.box((0,.16,0),(3.0,.32,depth),layer=2,bevel=.1)
    for s in (-1,1):
        c.bolts((s*1.0,.32,-depth*.41),(s*1.0,.32,depth*.41),3,Y,r=.13,h=.12); stay(c,(s*1.4,1.7,.3),(s*2.0,.2,.5+depth*.36)); stay(c,(s*1.4,1.7,-.3),(s*2.0,.2,-.5-depth*.36))
        if jaws: c.box((s*1.12,.95,0),(.62,1.5,1.5),layer=0,tint=1,bevel=.14,taper=(.8,.8)); c.box((s*1.36,.55,0),(.3,.9,1.9),layer=2,bevel=.08); c.piston((s*1.55,.2,.8),(s*1.25,1.5,.35),.12); c.piston((s*1.55,.2,-.8),(s*1.25,1.5,-.35),.12)
# pull: three pins with rings, standing out of the bar like nails in a crate
c=new('clamp_pull',42); feet(c); c.box((0,1.7,0),(3.2,.62,1.25),layer=0,tint=1,bevel=.16); c.box((0,.95,0),(1.5,1.1,.9),layer=2,bevel=.1)
for i in range(3):
    d=A([(i-1)*.36,1,0]); o=A([(i-1)*1.02,1.95,0]); c.lathe(o,d,[(0,0),(.40,0),(.42,.06),(.34,.2),(.24,.22),(.24,.05),(0,.05)],seg=18,layer=6); c.box((o[0],1.7,0),(.62,.74,1.38),layer=2,bevel=.08,solid=False)
q=new('pin',43)     # stands on its socket, looks along +y; its ring is at y=1.25
q.lathe((0,-.75,0),Y,[(0,0),(.05,.05),(.17,.5),(.17,1.0),(.24,1.02),(.24,1.12),(.17,1.14),(.17,1.36),(.12,1.44),(0,1.44)],seg=14,layer=3,solid=False)
for i in range(5): q.ring((0,-.38+i*.13,0),Y,.185,.05,.05,seg=14,layer=2,solid=False,bevel=.015)
q.ring((0,1.25,0),Z,.56,.13,.17,layer=6,seg=30,solid=False,bevel=.04)
q=new('pin_glow',44); q.ring((0,1.25,0),Z,.42,.09,.10,mat='glow',seg=30,solid=False,bevel=.03)
# drive: a big ribbed roller between two cheeks, geared to a screw on top
c=new('clamp_drive',45); feet(c,1.15,False)
for s in (-1,1):
    c.lathe((s*1.12,.95,0),(s,0,0),[(0,0),(.86,0),(.92,.06),(.92,.26),(.84,.32),(.46,.32),(.44,.42),(.34,.46),(0,.46)],seg=28,layer=0,tint=1); c.box((s*1.27,.5,0),(.34,.9,1.1),layer=2,bevel=.08); c.box((s*1.27,1.95,0),(.34,.75,.7),layer=2,bevel=.08)
    for k in range(8): a=k*math.pi/4+.2; c.lathe((s*1.43,.95+math.sin(a)*.66,math.cos(a)*.66),(s,0,0),[(.09,0),(.08,.07),(0,.09)],seg=6,layer=6,solid=False,smooth=False)
c.box((0,2.2,0),(3.0,.46,.86),layer=0,tint=1,bevel=.12); c.box((0,2.46,0),(.95,.2,.75),layer=6,bevel=.05)
c.lathe((0,.95,0),X,[(0,-1.1),(.66,-1.1),(.66,1.1),(0,1.1)],seg=12,layer=2)      # what the roller hides, for the walls
q=new('roller',46)   # turns about x, its middle at nought
q.lathe((0,0,0),X,[(0,-1.08),(.70,-1.08),(.74,-1.02),(.74,1.02),(.70,1.08),(0,1.08)],seg=30,layer=3,solid=False)
for k in range(10):
    a=k*math.pi/5; v=A([0,math.sin(a),math.cos(a)]); t=np.cross(X,v); q.box(v*.76,(2.0,.12,.16),R=np.stack([A(X,float),v,t],1),layer=6 if k%5 else 1,bevel=.035,solid=False)
for s in (-1,1): q.ring((s*.98,0,0),X,.76,.12,.12,layer=2,seg=30,solid=False,bevel=.03)
q=new('roller_glow',47)
for k in (0,5):
    a=k*math.pi/5; v=A([0,math.sin(a),math.cos(a)]); t=np.cross(X,v)
    for x in (-.55,0,.55): q.box(v*.83+A([x,0,0]),(.32,.06,.08),R=np.stack([A(X,float),v,t],1),mat='glow',bevel=.015,solid=False)
q=new('screw',48)    # climbs out of the top as the roller winds
q.cyl((0,-1.3,0),(0,.5,0),.2,layer=3,seg=16,bevel=.04,solid=False)
for i in range(11): q.ring((0,-1.1+i*.14,0),Y,.24,.07,.05,seg=16,layer=6,solid=False,bevel=.015)
q.lathe((0,.45,0),Y,[(0,0),(.40,0),(.46,.07),(.46,.22),(.38,.3),(0,.3)],seg=6,layer=6,smooth=False,solid=False); q.box((0,.6,0),(1.5,.14,.2),layer=2,bevel=.04,solid=False)
for s in (-1,1): q.lathe((s*.78,.5,0),Y,[(0,0),(.12,.04),(.15,.12),(.1,.22),(0,.24)],seg=12,layer=6,solid=False)
# toll: two jaws shut over a bell
c=new('clamp_toll',49); feet(c,2.2,False)
for s in (-1,1): c.box((s*1.42,1.3,0),(.26,2.3,.8),layer=2,bevel=.07); c.piston((s*1.62,.25,0),(s*1.5,2.2,0),.1)
c.box((0,2.52,0),(3.3,.42,.95),layer=0,tint=1,bevel=.12); c.box((0,2.78,0),(1.1,.16,.7),layer=6,bevel=.05); c.lathe((0,2.84,0),Y,[(0,0),(.3,0),(.2,.14),(.09,.3),(.14,.44),(0,.56)],seg=16,layer=6,solid=False)
t_=Part('x'); t_.box((0,1.25,0),(2.5,2.0,1.2)); c.solid(np.concatenate(t_.col))      # shut or open, nobody walks through it
for z in (-1,1): c.box((0,.42,z*.62),(2.6,.16,.12),layer=6,bevel=.03,solid=False)
q=new('toll_jaw',50)  # the left one, shut: from x=-1.3 to 0; the other is its twin turned round
q.box((-.64,1.28,0),(1.22,1.72,1.3),layer=0,tint=1,bevel=.16)
for y in (.72,1.28,1.84): q.box((-.68,y,0),(1.06,.2,1.42),layer=2,bevel=.05,solid=False); q.bolts((-1.05,y,.71),(-.35,y,.71),3,Z,r=.06,h=.06); q.bolts((-1.05,y,-.71),(-.35,y,-.71),3,(0,0,-1),r=.06,h=.06)
for i in range(5): q.box((-.02,.62+i*.33,0),(.2,.17,1.2),layer=3,bevel=.05,solid=False)
q=new('toll_bell',51) # hangs from y=2.3 and swings
q.cyl((0,-.28,0),(0,0,0),.07,layer=3,seg=10,solid=False); q.lathe((0,-1.52,0),Y,[(.70,0),(.74,.05),(.70,.12),(.56,.34),(.46,.66),(.42,.95),(.32,1.14),(.14,1.24),(0,1.26)],seg=30,layer=6,solid=False); q.lathe((0,-1.5,0),Y,[(.66,0),(.5,.34),(.38,.9),(0,1.1)],seg=24,layer=2,solid=False)
for y in (-1.32,-.72): q.ring((0,y,0),Y,.62 if y<-1 else .455,.05,.06,layer=3,seg=30,solid=False,bevel=.02)
q=new('toll_glow',52); q.ring((0,-1.02,0),Y,.545,.07,.13,mat='glow',seg=30,solid=False,bevel=.03); q.lathe((0,-1.72,0),Y,[(0,0),(.16,.05),(.2,.17),(.12,.32),(0,.36)],seg=16,mat='glow',solid=False)
# --- the gate: two leaves and a frame, 5 wide, 4.6 high, stands on y=0 and closes along x
g=new('gate_frame',23)
for s in (-1,1):
    g.box((s*2.95,2.4,0),(.9,4.9,1.3),layer=0,tint=0,bevel=.14); g.box((s*2.95,2.4,.72),(.4,4.4,.2),layer=6,bevel=.05,solid=False); g.bolts((s*3.2,.5,.66),(s*3.2,4.4,.66),7,Z,r=.09,h=.08); g.cyl((s*2.95,4.85,0),(s*2.95,5.7,0),.3,layer=6,seg=14); g.lathe((s*2.95,5.7,0),Y,[(.34,0),(.36,.3),(.26,.5),(0,.55)],seg=14,mat='glow',solid=False)
g.box((0,5.1,0),(6.6,.8,1.4),layer=0,tint=1,bevel=.16); g.lathe((0,5.1,.7),Z,[(0,0),(.8,0),(.85,.1),(.7,.2),(.62,.12),(0,.12)],seg=28,layer=6)
for i in range(3): a=math.radians(90+120*i); g.lathe((math.cos(a)*.42,5.1+math.sin(a)*.42,.8),Z,[(.15,0),(.13,.06),(0,.08)],seg=12,mat='glow',tint=1+i,solid=False)
for nm,s in (('gate_l',-1),('gate_r',1)):
    q=new(nm,24+s); q.box((s*1.27,2.35,0),(2.5,4.7,.5),layer=0,tint=3,bevel=.08)
    for y in (.6,1.9,3.2,4.3): q.box((s*1.27,y,.3),(2.4,.24,.16),layer=2,bevel=.04,solid=False); q.box((s*1.27,y,-.3),(2.4,.24,.16),layer=2,bevel=.04,solid=False); q.bolts((s*.4,y,.38),(s*2.2,y,.38),5,Z,r=.06,h=.06)
    q.ring((0,2.35,.3),Z,.75,.14,.16,layer=6,seg=28,solid=False) if s>0 else None
# --- the heart: a caged glass lantern the size of Burr
h=new('heart_core',26); h.lathe((0,-.75,0),Y,[(0,0),(.34,.08),(.6,.34),(.7,.7),(.62,1.08),(.38,1.38),(0,1.5)],seg=32,mat='glow',solid=False)
h=new('heart_cage',27)
for i in range(8):
    a=2*math.pi*i/8; d=A([math.cos(a),0,math.sin(a)]); q=smooth([d*.3+A([0,-1.05,0]),d*.72+A([0,-.7,0]),d*.92,d*.7+A([0,.75,0]),d*.25+A([0,1.08,0])],14); h.tube(q,.045,layer=6)
h.ring((0,0,0),Y,1.02,.1,.12,layer=6,seg=36,bevel=.03,solid=False); h.lathe((0,-1.35,0),Y,[(0,0),(.4,0),(.5,.1),(.34,.3),(.3,.4),(0,.4)],seg=20,layer=6,solid=False); h.lathe((0,.98,0),Y,[(.3,0),(.36,.08),(.2,.26),(.07,.4),(.09,.52),(0,.6)],seg=20,layer=6,solid=False)
# --- a hook for the tether
k=new('hook',28); k.lathe((0,.25,0),Y,[(.16,0),(.5,.05),(.55,.16),(.4,.3),(0,.34)],seg=18,layer=2,solid=False); k.cyl((0,-.25,0),(0,.35,0),.09,layer=3,seg=10,solid=False); k.ring((0,-.62,0),X,.5,.12,.14,layer=6,seg=26,solid=False,bevel=.03)
k=new('hook_glow',29); k.ring((0,-.62,0),X,.37,.07,.06,mat='glow',seg=26,solid=False,bevel=.02)
# --- a perch: a brass plate let into the floor and a lamp on a bent pole
r=new('perch',30); r.lathe((0,0,0),Y,[(0,-.62),(.34,-.6),(.5,-.5),(1.12,-.34),(1.2,-.3),(1.2,-.02),(1.3,-.015),(1.3,.02),(1.26,.045),(1.08,.05),(1.04,.02),(0,.02)],seg=48,layer=6,solid=False)
r.lathe((0,0,0),Y,[(.3,.02),(.27,.045),(0,.05)],seg=24,layer=3,solid=False)
for i in range(6): a=math.radians(i*60); r.box((math.cos(a)*.7,.028,math.sin(a)*.7),(.5,.04,.12),R=rot(Y,-i*60),layer=3,bevel=.015,solid=False); a+=math.radians(30); r.lathe((math.cos(a)*1.17,.045,math.sin(a)*1.17),Y,[(.05,0),(.04,.025),(0,.03)],seg=8,layer=2,solid=False)
r.box((1.27,-.17,0),(.5,.3,.44),layer=2,bevel=.05,solid=False)      # the foot of the lamp post is bolted to the plate
r.tube(smooth([(1.35,-.05,0),(1.4,1.0,0),(1.42,2.0,0),(1.2,2.66,0),(.96,2.80,0),(.75,2.76,0)],30),.055,seg=12,layer=2); r.lathe((1.35,-.02,0),Y,[(0,0),(.22,0),(.22,.07),(.17,.12),(.09,.17),(.075,.3),(0,.3)],seg=20,layer=2,solid=False); r.lathe((1.41,1.55,0),Y,[(.055,-.05),(.085,-.03),(.085,.03),(.055,.05)],seg=14,layer=6,solid=False)
r.lathe((.75,2.30,0),Y,[(.305,.02),(.33,0),(.345,.02),(.335,.05),(.29,.13),(.22,.21),(.14,.28),(.10,.34),(.10,.44),(.07,.48),(0,.49)],seg=32,layer=6,solid=False); r.lathe((.75,2.30,0),Y,[(0,.27),(.13,.26),(.21,.19),(.28,.11),(.305,.02)],seg=32,layer=6,tint=0,solid=False)      # a shade with an inside
r=new('perch_lamp',31); r.lathe((.75,2.17,0),Y,[(0,0),(.07,.012),(.13,.045),(.175,.095),(.198,.16),(.195,.22),(.17,.28),(.12,.33),(.09,.38),(0,.38)],seg=28,mat='glow',solid=False)
# --- a lost spark: a little glass star in a wire ring
s_=new('spark',32)
for i in range(6):
    d=A([[1,0,0],[-1,0,0],[0,1.45,0],[0,-1.45,0],[0,0,1],[0,0,-1]][i],float); s_.lathe((0,0,0),d,[(.13,0),(.08,.12),(0,.24*np.linalg.norm(d))],seg=4,mat='glow',solid=False,smooth=False)
s_=new('spark_ring',33); s_.ring((0,0,0),Z,.42,.035,.05,layer=6,seg=30,solid=False,bevel=.01)
for a in range(4): v=math.radians(a*90+45); s_.lathe((math.cos(v)*.4,math.sin(v)*.4,-.04),Z,[(0,0),(.05,.0),(.05,.08),(0,.08)],seg=8,layer=6,solid=False)
# --- a mite: a rust-eater. Body, legs (one each, mirrored in the game), eye
m=new('mite',34); m.lathe((0,.42,0),Y,[(.0,-.12),(.42,-.08),(.62,.02),(.6,.14),(.42,.3),(.16,.38),(0,.38)],seg=8,layer=0,tint=1,smooth=False,solid=False)
for i in range(8): a=math.radians(i*45+22.5); m.lathe((math.cos(a)*.42,.62,math.sin(a)*.42),(math.cos(a),1.1,math.sin(a)),[(.09,0),(.05,.16),(0,.34)],seg=6,layer=2,solid=False)
for s in (-1,1): m.box((s*.2,.42,-.68),(.1,.12,.34),R=rot(Y,s*20),layer=3,bevel=.03,solid=False)
m.lathe((0,.5,-.5),(0,.1,-1),[(.18,0),(.2,.08),(.15,.14)],seg=14,layer=6,solid=False)
m=new('mite_eye',35); m.lathe((0,.5,-.56),(0,.1,-1),[(.15,0),(.12,.07),(0,.1)],seg=14,mat='glow',solid=False)
m=new('mite_leg',36); m.box((.32,.14,0),(.7,.1,.13),R=rot(Z,24),layer=2,bevel=.03,solid=False); m.box((.72,.06,0),(.12,.5,.1),R=rot(Z,14),layer=3,bevel=.03,solid=False,taper=(1,1))
# --- a waystone: a leaning slab with a brass tongue that glows when read
w=new('stone',37); w.loft([[(-x*.9,y0,-.34),(-x,y0,0),(-x*.9,y0,.3),(x*.9,y0,.3),(x,y0,0),(x*.9,y0,-.34)] for y0,x in ((-1.2,.95),(0,.92),(1.1,.86),(2.0,.78),(2.7,.62),(3.05,.3))],layer=7,panels=False,under=4)
w.box((0,1.55,.33),(1.0,1.3,.08),layer=6,bevel=.03,solid=False); w.lathe((0,.02,0),Y,[(0,-.3),(1.7,-.3),(1.65,.08),(1.4,.14),(0,.14)],seg=9,layer=4,smooth=False)
w=new('stone_glow',38)
for i in range(5): w.box((-.05+[0,.06,-.08,.02,-.18][i],2.03-i*.235,.385),([.7,.55,.62,.72,.32][i],.055,.03),mat='glow',bevel=.01,solid=False)
w.ring((0,2.62,.22),Z,.17,.04,.06,mat='glow',seg=20,solid=False,bevel=.01)
# --- a gate for a timed run: a light hoop on two posts, 7 wide
t=new('hoop',39)
for s in (-1,1): t.lathe((s*3.7,-.6,0),Y,[(0,0),(.42,0),(.42,.55),(.3,.8),(.16,.9),(.13,3.4),(0,3.4)],seg=14,layer=2); t.ring((s*3.7,1.4,0),Y,.2,.06,.14,layer=6,seg=16,solid=False)
q,d=arc((0,2.7,0),3.7,0,180,X,Y,7); t.tube(q,.11,layer=6)
t=new('hoop_glow',40); q,d=arc((0,2.7,0),3.5,4,176,X,Y,5); t.tube(q,.06,mat='glow')
# --- the keeper's chair, without its wheels
n=new('chair',41); n.box((0,.62,0),(.62,.09,.6),layer=5,bevel=.02); n.box((0,1.1,.3),(.6,.9,.08),R=rot(X,10),layer=5,bevel=.02)
for s in (-1,1): n.tube(smooth([(s*.34,.1,-.42),(s*.34,.5,-.34),(s*.34,.62,.0),(s*.34,.7,.3),(s*.33,1.5,.42),(s*.33,1.62,.58)],18),.025,layer=6); n.box((s*.36,.9,-.02),(.07,.05,.5),layer=5,bevel=.015); n.tube([(s*.36,.9,-.24),(s*.35,.62,-.26)],.02,layer=6); n.lathe((s*.36,.55,.05),(s,0,0),[(.07,0),(.07,.05),(.04,.12),(0,.12)],seg=14,layer=6,solid=False); n.box((s*.16,.12,-.5),(.2,.03,.2),R=rot(X,-14),layer=3,bevel=.01)
n.tube([(-.34,.35,.05),(.34,.35,.05)],.03,layer=2)
if __name__=='__main__':
    shade(P,rays=32,reach=2.5); write_glb(OUT,P)
