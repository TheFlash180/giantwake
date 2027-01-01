"""What the oilers left standing in the valley: lamp posts with a tether hook, springboards, air vents. -> game/assets/yard/yard.glb"""
from kit import *
OUT=__file__.rsplit('/',1)[0]+'/../game/assets/yard/yard.glb'
X,Y,Z=(1,0,0),(0,1,0),(0,0,1); P=[]
def new(n,seed): p=Part(n,seed=seed); P.append(p); return p
# --- a lamp post, 15 high. The hook hangs from the arm at (3.4, 13, 0) (its ring is a prop of its own)
p=new('post',51)
p.box((0,.1,0),(2.3,1.0,2.3),layer=4,bevel=.14); p.box((0,.85,0),(1.6,.7,1.6),layer=4,bevel=.12,taper=(.86,.86))
p.lathe((0,1.1,0),Y,[(0,0),(.78,0),(.8,.16),(.62,.34),(.5,.6),(.46,1.2),(0,1.2)],seg=16,layer=2)
q=smooth([(0,2,0),(-.10,5,.03),(-.16,8.5,.05),(-.06,11.8,.02),(0,14.6,0)],26); p.tube(q,.30,seg=12,layer=0,tint=1,solid=True)
for y,r in ((3.2,.44),(6.6,.42),(10.2,.4),(12.9,.42)): p.lathe((float(np.interp(y,q[:,1],q[:,0])),y,0),Y,[(0,0),(r,0),(r+.05,.08),(r+.05,.26),(r,.34),(0,.34)],seg=16,layer=6 if y in(6.6,12.9) else 2,solid=False)
for i in range(22):      # rungs, for hands that are gone
    y=2.8+i*.45; x=float(np.interp(y,q[:,1],q[:,0])); p.box((x,y,.38),(.62,.06,.2),layer=2,lite=True,solid=False)
a=smooth([(0,13.05,0),(.9,14.1,0),(2.2,14.5,0),(3.15,14.25,0),(3.4,13.7,0)],22); p.tube(a,.15,seg=10,layer=2); p.tube(smooth([(0,11.6,0),(1.0,12.9,0),(2.2,14.4,0)],14),.08,layer=2); p.chain((-.05,12.2,.2),(3.3,13.8,.1),.55,link=.4)
p.lathe((0,14.5,0),Y,[(0,0),(.5,0),(.62,.1),(.62,.24),(.4,.3),(0,.3)],seg=8,layer=6,smooth=False,solid=False)
for i in range(4): t=math.radians(i*90+45); p.tube([(math.cos(t)*.44,14.8,math.sin(t)*.44),(math.cos(t)*.5,15.7,math.sin(t)*.5)],.045,layer=6)
p.lathe((0,15.66,0),Y,[(0,0),(.7,0),(.74,.08),(.42,.42),(.1,.62),(.07,.95),(0,1.05)],seg=8,layer=2,smooth=False,solid=False)
g=new('post_lamp',52); g.lathe((0,14.8,0),Y,[(0,0),(.3,.02),(.4,.3),(.4,.6),(.3,.86),(0,.88)],seg=16,mat='glow',solid=False)
s=new('post_leg',53)     # what stands under it in deep water
s.lathe((0,-20,0),Y,[(0,0),(1.5,0),(1.4,2),(1.15,12),(1.1,19.8),(0,19.8)],seg=12,layer=4)
for y in (-13,-7,-1.6): s.ring((0,y,0),Y,1.28,.16,.4,layer=2,seg=18,solid=False)
s.box((0,-.95,0),(3.3,2.3,3.3),layer=4,bevel=.22,taper=(.9,.9)); s.box((0,-3.0,0),(3.9,2.4,3.9),layer=4,bevel=.3,taper=(.9,.9))      # the head of the pier: stone that comes out of the water
for x in (-1,1):
    for z in (-1,1): s.cyl((x*1.2,-.1,z*1.2),(x*1.2,.42,z*1.2),.13,layer=2,seg=10,solid=False)
# --- a springboard: a bed, a great coil, and a plate that lies down over it. -z is the way it throws
b=new('board',54); b.box((0,.22,.4),(5.2,.5,6.6),layer=4,bevel=.14)
for s_ in (-1,1): b.box((s_*2.35,.8,.4),(.5,.9,6.2),layer=0,tint=1,bevel=.1); b.bolts((s_*2.35,1.25,-2.2),(s_*2.35,1.25,3.0),7,Y,r=.1,h=.08); b.box((s_*2.0,1.0,3.0),(.7,1.5,.8),layer=2,bevel=.1)
for i in range(7): b.ring((0,.55+i*.1,-1.2),Y,1.0-i*.02,.13,.09,seg=26,layer=3,solid=False,bevel=.02)
b.cyl((-2.1,1.35,3.0),(2.1,1.35,3.0),.2,layer=6,seg=14,solid=False)
b=new('board_plate',55)  # turns about its own x: the hinge lies at (0,1.3,3.0)
b.box((0,.05,-2.9),(3.7,.22,5.6),layer=3,bevel=.06); b.box((0,-.12,-2.9),(.5,.2,5.6),layer=2,bevel=.05,solid=False)
for z in (-5.3,-3.9,-2.5,-1.1): b.box((0,.19,z),(3.4,.07,.3),layer=6,bevel=.02,solid=False)
b.ring((0,.17,-3.6),Y,1.0,.12,.08,layer=6,seg=30,solid=False)
b=new('latch',56)        # what has to be kicked: a stout pin in a shoe
b.box((0,.2,0),(1.7,.5,1.7),layer=4,bevel=.12); b.box((0,.95,0),(.95,1.3,.95),layer=0,tint=1,bevel=.12); b.box((0,1.0,0),(1.1,.3,1.1),layer=2,bevel=.06); b.lathe((0,1.58,0),Y,[(0,0),(.5,0),(.55,.1),(.5,.24),(.3,.32),(0,.32)],seg=6,layer=6,smooth=False,solid=False); b.box((0,.95,-.56),(.66,.8,.1),layer=3,bevel=.03,solid=False); b.box((0,.95,.56),(.66,.8,.1),layer=3,bevel=.03,solid=False)
g=new('latch_lamp',57)
for z in (-1,1): g.lathe((0,1.15,z*.6),(0,0,z),[(0,0),(.22,.02),(.2,.08),(0,.12)],seg=16,mat='glow',solid=False)
# --- an air vent: a grating in a stone curb, with a copper cowl on each side
v=new('vent',58)
for i in range(12): t=math.radians(i*30); v.box((math.cos(t)*4.1,.12,math.sin(t)*4.1),(1.0,.75,2.05),R=rot(Y,-i*30),layer=4,bevel=.1)
v.lathe((0,-.4,0),Y,[(0,0),(3.7,0),(3.7,.3),(0,.3)],seg=24,layer=2)
for i in range(-4,5): w=math.sqrt(3.6**2-(i*.8)**2); v.box((i*.8,.12,0),(.16,.24,2*w),layer=3,bevel=.03,solid=False)
v.ring((0,.14,0),Y,2.2,.18,.26,layer=6,seg=36,solid=False); v.ring((0,.14,0),Y,3.55,.2,.3,layer=6,seg=40,solid=False)
v.box((0,.0,0),(7.0,.3,7.0),layer=2,bevel=.02) if 0 else None
for t in (50,170,290):
    c,s_=math.cos(math.radians(t)),math.sin(math.radians(t)); v.tube(smooth([(c*5.3,-.4,s_*5.3),(c*5.35,1.0,s_*5.35),(c*5.0,1.9,s_*5.0),(c*4.3,2.1,s_*4.3)],14),.34,seg=12,layer=6,solid=True); v.lathe((c*4.35,2.1,s_*4.35),(-c,.1,-s_),[(.34,0),(.5,.2),(.72,.5),(.66,.5),(.3,.12),(0,.1)],seg=16,layer=6,solid=False)
if __name__=='__main__':
    shade(P,rays=28,reach=3.0); write_glb(OUT,P)
