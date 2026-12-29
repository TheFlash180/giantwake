"""Burr: a one-eyed hub between two rims, on two legs."""
from kit import *
OUT=__file__.rsplit('/',1)[0]+'/../game/assets/models/burr.glb'
X=(1,0,0)
core=Part('core',seed=2)
core.lathe((-.2,0,0),X,[(0,0),(.17,0),(.25,.03),(.305,.09),(.32,.15),(.32,.25),(.305,.31),(.25,.37),(.17,.40),(0,.40)],seg=32,layer=0,tint=0,wear_steps=False)
for x in (-.085,.085): core.ring((x,0,0),X,.332,.02,.02,layer=6,seg=36,bevel=.005)
# brow plate, belly tank, back pack with the charge lights
core.box((0,.255,-.13),(.20,.05,.20),R=rot(X,-34),layer=0,tint=1,bevel=.015)
core.box((0,-.24,.05),(.18,.10,.22),R=rot(X,-10),layer=3,tint=0,bevel=.025)
core.box((0,.06,.31),(.19,.25,.09),layer=0,tint=1,bevel=.022)
for i in range(3): core.box((0,.135-i*.075,.36),(.115,.042,.02),mat='glow',tint=1,bevel=.006)
core.tube(smooth([(.10,-.05,.33),(.15,-.14,.26),(.13,-.23,.12)],10),.014,layer=2); core.tube(smooth([(-.10,-.05,.33),(-.15,-.14,.26),(-.13,-.23,.12)],10),.014,layer=2)
for s in (-1,1): core.lathe((s*.2,0,0),(s,0,0),[(.12,0),(.12,.05),(.09,.075),(0,.075)],seg=20,layer=6)
eye=Part('eye',seed=3)     # origin in the middle of the hub, looks along -z
eye.lathe((0,.03,-.22),(0,0,-1),[(.195,-.02),(.195,.085),(.18,.11),(.15,.115),(.14,.09),(0,.085)],seg=32,layer=2)
eye.lathe((0,.03,-.305),(0,0,-1),[(.135,0),(.125,.03),(.09,.055),(.045,.068),(0,.072)],seg=28,mat='glow',tint=0)
lid=Part('lid',seed=4)     # one half shutter, turned over the eye
lid.lathe((0,.03,-.23),(0,0,-1),[(.185,.075),(.178,.10),(.13,.145),(.06,.170),(0,.175)],seg=16,layer=0,tint=1,arc=(0,180),solid=False)
rim=Part('rim',seed=5)     # stands on the x axis, full size
rim.lathe((-.075,0,0),X,[(.44,.0),(.50,.0),(.535,.02),(.55,.05),(.55,.10),(.535,.13),(.50,.15),(.44,.15),(.425,.11),(.425,.04),(.44,.0)],seg=48,layer=2,tint=2)
for i in range(18):
    a=2*math.pi*i/18; d=A([0,math.cos(a),math.sin(a)]); rim.box(d*.545,(.13,.034,.10),R=look(np.cross(X,d),d),layer=2,bevel=.012)
for i in range(6):
    a=2*math.pi*i/6; d=A([0,math.cos(a),math.sin(a)]); rim.box(d*.30,(.055,.30,.075),R=look(np.cross(X,d),d),layer=0,tint=1,bevel=.015); rim.box(d*.40+A([.05,0,0]),(.02,.05,.03),R=look(np.cross(X,d),d),mat='glow',tint=2,bevel=.005)
rim.lathe((-.05,0,0),X,[(0,0),(.12,0),(.14,.02),(.14,.08),(.12,.11),(.05,.13),(0,.13)],seg=24,layer=6)
def bone(n,L,r,tint,seed):
    p=Part(n,seed=seed); p.box((0,0,-L/2),(r*1.7,r*2.0,L*.80),layer=0,tint=tint,bevel=.018,taper=(1,.86)); p.cyl((-r*1.25,0,0),(r*1.25,0,0),r*1.15,layer=6,seg=16,bevel=.012); p.piston((0,-r*1.25,-L*.12),(0,-r*1.0,-L*.86),.017); return p
thigh=bone('thigh',.40,.062,0,7); shin=bone('shin',.42,.045,1,8)
foot=Part('foot',seed=9); foot.box((0,-.005,-.055),(.13,.05,.21),layer=2,bevel=.018,taper=(.8,.8)); foot.box((0,.01,.06),(.085,.05,.09),layer=2,bevel=.018); foot.cyl((-.05,.03,0),(.05,.03,0),.04,layer=6,seg=12,bevel=.008)
mast=Part('mast',seed=10); mast.tube([(0,0,0),(0,.12,.01),(0,.25,.025),(0,.36,.05)],.0085,layer=2); mast.ring((0,.385,.055),(0,0,1),.036,.008,.014,layer=6,seg=16,bevel=.003); mast.lathe((0,.352,.055),(0,1,0),[(0,0),(.022,.008),(.03,.03),(.022,.055),(0,.064)],seg=14,mat='glow',tint=1)
P=[core,eye,lid,rim,thigh,shin,foot,mast]
shade(P,rays=48,reach=.5); write_glb(OUT,P)
import os
for e in ('.json','.solid'): os.remove(OUT.replace('.glb',e))
