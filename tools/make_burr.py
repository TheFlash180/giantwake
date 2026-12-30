"""Burr: a helmet with a bright-eyed visor between two rims, on two legs."""
from kit import *
OUT=__file__.rsplit('/',1)[0]+'/../game/assets/models/burr.glb'
X=(1,0,0)
core=Part('core',seed=2)
core.lathe((-.2,0,0),X,[(0,0),(.16,0),(.225,.03),(.27,.09),(.285,.15),(.285,.25),(.27,.31),(.225,.37),(.16,.40),(0,.40)],seg=32,layer=0,tint=0,wear_steps=False)
for x in (-.085,.085): core.ring((x,0,0),X,.297,.02,.02,layer=6,seg=36,bevel=.005)
# belly tank, back pack with the charge lights
core.box((0,-.24,.05),(.18,.10,.22),R=rot(X,-10),layer=3,tint=0,bevel=.025)
core.box((0,.06,.31),(.19,.25,.09),layer=0,tint=1,bevel=.022)
for i in range(3): core.box((0,.135-i*.075,.36),(.115,.042,.02),mat='glow',tint=1,bevel=.006)
core.tube(smooth([(.10,-.05,.33),(.15,-.14,.26),(.13,-.23,.12)],10),.014,layer=2); core.tube(smooth([(-.10,-.05,.33),(-.15,-.14,.26),(-.13,-.23,.12)],10),.014,layer=2)
for s in (-1,1): core.lathe((s*.2,0,0),(s,0,0),[(.12,0),(.12,.05),(.09,.075),(0,.075)],seg=20,layer=6)
# the head: a smooth helmet with a wide dark visor. Origin in the middle of the hub, looks along -z. The eyes are drawn on the visor by shaders/face.gdshader
eye=Part('eye',seed=3); visor=Part('visor',seed=4)
C=A([0,.045,-.035]); AX=A([.212,.315,.335]); PW=2.35
def skin(d,k=1.): return C+d*((np.abs(d/AX)**PW).sum(-1,keepdims=True)**(-1/PW))*k
VX,VY,V0=.172,.112,-.035                      # half width, half height and middle of the visor, seen from the front
def rimdir(phi,k):                             # a direction through the edge of the visor (k=1), further out or in
    c,s_=np.cos(phi),np.sin(phi); e=3.2; r=(np.abs(c/VX)**e+np.abs(s_/VY)**e)**(-1/e)*k
    return unitv(np.stack([c*r,V0-C[1]+s_*r,-np.full_like(c,.29)],-1))
def unitv(v): return v/np.linalg.norm(v,axis=-1,keepdims=True)
def patch(p,G,**k):                            # rows x columns of points, smooth, seen from outside
    d1=np.gradient(G,axis=0); d2=(np.roll(G,-1,1)-np.roll(G,1,1)); N=unitv(np.cross(d2,d1)); f=np.sign(((G-C)*N).sum(-1).mean()); N=N*f
    a,b=slice(None,-1),slice(1,None); r=lambda X:np.roll(X,-1,1)
    q=lambda X:np.stack([X[a],r(X)[a],r(X)[b],X[a],r(X)[b],X[b]],2).reshape(-1,3); T,M=q(G),q(N)
    n=np.cross(T[1::3]-T[0::3],T[2::3]-T[0::3]); bad=(n*M[0::3]).sum(-1)<0; T=T.reshape(-1,3,3); M=M.reshape(-1,3,3); T[bad]=T[bad][:,::-1]; M[bad]=M[bad][:,::-1]; p.tris(T.reshape(-1,3),M.reshape(-1,3),**k)
ph=np.linspace(0,2*np.pi,72,endpoint=False)
# out from the visor: inner wall, a raised round lip, then the smooth dome to its back edge
rows=[skin(rimdir(ph,k),h) for k,h in ((.985,.93),(.99,.985),(1.02,1.022),(1.07,1.035),(1.13,1.026),(1.17,1.004))]
patch(eye,np.stack(rows[:]),layer=2)
d0=rimdir(ph,1.17); back=A([0,.0,1.]); th0=np.arccos(np.clip(-d0[:,2],-1,1)); az=np.arctan2(d0[:,1],d0[:,0])
top=np.clip(np.sin(az),0,1); end=np.radians(74+44*top**1.6-4*np.clip(-np.sin(az),0,1)); G=[]
for t in np.linspace(0,1,22):
    th=th0*(1-t)+end*t; G.append(skin(np.stack([np.sin(th)*np.cos(az),np.sin(th)*np.sin(az),-np.cos(th)],-1)))
G.append(C+(G[-1]-C)*.975+A([0,0,.012])); G.append(C+(G[-1]-C)*.90)
patch(eye,np.stack(G),layer=0,tint=0)
# a painted stripe over the crown, two round sensors, small vents: a face, not a ball
def on(x,y,k=1.0): return skin(unitv(A([[x,y-C[1],-.29]])),k)[0]
for sx in (-1,1):
    o=on(sx*.105,.21,.995); n=unit((o-C)/AX**2); eye.lathe(o,n,[(.030,-.01),(.030,.008),(.024,.012),(.020,.006),(0,.006)],seg=20,layer=6); eye.lathe(o+n*.004,n,[(.019,0),(.012,.006),(0,.008)],seg=16,mat='glow',tint=1)
    o=on(sx*.062,.118,1.0); n=unit((o-C)/AX**2); eye.box(o,(.052,.011,.012),R=look(n,(0,1,0)),layer=2,bevel=.004)
st=[]
for a in np.radians(np.linspace(44,112,16)): st.append(skin(A([[0,math.sin(a),-math.cos(a)]]),1.012)[0])
for a,b in zip(st[:-1],st[1:]):
    n=unit(((a+b)/2-C)/AX**2); eye.box((a+b)/2,(.062,.010,np.linalg.norm(b-a)*1.12),R=look(unit(b-a),n),layer=0,tint=1,bevel=.0035)
eye.box(on(0,-.208,.99),(.075,.018,.03),layer=2,bevel=.006)      # a little chin
visorR=[skin(rimdir(ph,k),.965+.014*(1-k*k)) for k in (1.03,.9,.75,.6,.45,.3,.15,.0001)]
patch(visor,np.stack(visorR),mat='glow')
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
P=[core,eye,visor,rim,thigh,shin,foot,mast]
shade(P,rays=48,reach=.5); write_glb(OUT,P)
import os
for e in ('.json','.solid'): os.remove(OUT.replace('.glb',e))
