"""The map screen's picture: the valley painted from above as it looks awake. The game takes the colour out where a giant still sleeps (shaders/map.gdshader)."""
import numpy as np, json
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
D=__file__.rsplit('/',1)[0]+'/../game/assets/'; j=json.load(open(D+'world/world.json')); N=2560; SPAN=3400.
r=np.asarray(Image.open(D+'world/height.png').convert('RGB')).astype(float); H=j['low']+(r[...,0]*256+r[...,1])*(j['high']-j['low'])/65535; C=np.asarray(Image.open(D+'world/control.png')).astype(float)/255
M=min(H.shape[0],C.shape[0]); m=SPAN/N; ax=((np.arange(N)+.5)*m-SPAN/2)/j['step']+(j['size']-1)/2; yy,xx=np.meshgrid(ax,ax,indexing='ij')
at=lambda a:map_coordinates(a[:M,:M],[yy,xx],order=1,mode='nearest'); ss=lambda a,b,x:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
h=at(gaussian_filter(H,1.1)); c=np.stack([at(C[...,i]) for i in range(4)],-1); g=np.random.default_rng(4)
def fbm(*sc): return sum(gaussian_filter(g.normal(size=(N,N)),s,mode='wrap')*s*k for s,k in sc)
# light from the north west, and a second, wider one so that whole hills stand out and not only their edges
def light(s,k): q=gaussian_filter(h,s); gy,gx=np.gradient(q,m); return (gx*.62+gy*.62)*k,np.hypot(gx,gy)
l1,_=light(1.2,1.0); l2,sl=light(7,1.6); lit=1.0-l1*.50-l2*.36; lit=np.where(lit<1,.50+.50*np.exp((lit-1)*1.25),1+.45*(1-np.exp(-(lit-1)*1.7)))      # soft in the shadows: nothing goes black
hollow=np.clip((gaussian_filter(h,26)-h)/30,-.5,1)                                       # valleys lie in shade
n1=fbm((3,.5),(14,.8),(60,1.4)); n1/=n1.std(); n2=fbm((1.,1.)); n2/=n2.std()
mix=lambda a,b,t:a*(1-t[...,None])+np.array(b)*t[...,None]
im=np.ones((N,N,3))*np.array([.53,.565,.30]); im=mix(im,[.66,.61,.34],ss(-.4,1.4,n1)*.8); im=mix(im,[.40,.50,.25],ss(.3,1.6,-n1)*.7)
x,z=np.meshgrid((np.arange(N)+.5)*m-SPAN/2,(np.arange(N)+.5)*m-SPAN/2); near=lambda X,Z,a,b:ss(b,a,np.hypot(x-X,z-Z)+n1*45)
im=mix(im,[.60,.47,.52],near(250,1080,120,470)*ss(-.9,.9,n1)*.55)                       # heather on the moor
im=mix(im,[.74,.55,.36],near(880,60,150,620)*.62)                                       # the red rock of the mesas
steep=ss(.42,1.0,sl+n1*.05); im=mix(im,[.50,.46,.42],np.maximum(steep,ss(210,330,h+n1*14))*.92); im=mix(im,[.62,.44,.32],steep*near(880,60,200,640)*.75)
snow=np.maximum(ss(235,330,h+n1*22),ss(-760,-980,z+n1*40)*ss(1100,820,np.abs(x+40)))*ss(1.15,.55,sl); im=mix(im,[.93,.95,.97],snow)
im*=lit[...,None]**np.array([1.0,.97,.90]); im*=(1-np.clip(hollow,0,1)*.26)[...,None]; im*=(1+n2*.012)[...,None]
# contour lines: fine, and every fifth stronger
q=gaussian_filter(h,3.0); gy,gx=np.gradient(q,m); gr=np.maximum(np.hypot(gx,gy),.03)
def lines(st,w): v=q/st; return 1-ss(w*.5,w*1.5,np.abs(v-np.round(v))*st/gr)
im*=(1-.13*lines(15,1.3)*ss(0,.16,gr)-.17*lines(75,2.0)*ss(0,.16,gr))[...,None]
# the giants' roads and the tracks: a pale way with a dark edge
p=gaussian_filter(c[...,0],1.0); im*=(1-.40*ss(.16,.34,p)*(1-ss(.42,.62,p)))[...,None]; im=mix(im,[.88,.79,.58],ss(.36,.62,p)*.88)
# water: deep in the middle, pale at the shore, with the rings a map maker draws
wat=ss(30.5,29.6,h); dp=np.clip((30-h)/14,0,1); ring=.5+.5*np.sin(gaussian_filter(np.clip(30-h,0,20),2)*4.4); w=mix(np.ones((N,N,3))*np.array([.40,.66,.68]),[.10,.32,.43],dp**.55)*(1+.10*(ring*ss(.62,.0,dp))[...,None]); im=im*(1-wat[...,None])+w*wat[...,None]; im*=(1-.55*np.clip(1-np.abs(h-30)/.55,0,1)*ss(.01,.05,gr))[...,None]
# woods: every tree is drawn, with its shadow, back to front
F=np.clip(gaussian_filter(c[...,2],1.6),0,1)*(1-wat)*(1-ss(.2,.5,p))*(1-snow*.0); im=mix(im,[.20,.31,.18],ss(.10,.55,F)*.62); st=9.5; pts=[]
for a in np.arange(4,N-6,st*.72):
    for b in np.arange(4,N-6,st): X=b+(int(a/(st*.72))%2)*st/2+g.uniform(-2.4,2.4); Y=a+g.uniform(-1.8,1.8); f=F[int(min(Y,N-1)),int(min(X,N-1))]; f>g.uniform(.16,.62) and pts.append((Y,X,g.uniform(.82,1.25),snow[int(min(Y,N-1)),int(min(X,N-1))],g.uniform(-1,1)))
pts.sort(); Yg,Xg=np.mgrid[-13:6,-7:11]
for Y,X,s,sn,t in pts:
    iy,ix=int(Y),int(X); a=slice(iy-13,iy+6),slice(ix-7,ix+11)
    if iy<14 or ix<8 or iy>N-7 or ix>N-12: continue
    u=(Xg-(X-ix))/s; v=(Yg-(Y-iy))/s; sh=np.clip(1.4-np.hypot((u-3.2)/4.6,(v-1.2)/2.0)*1.3,0,1)*.42; up=(-v+1.5)/12.5; body=np.clip((4.6*(1-up)*(1+.13*np.sin(up*19))-np.abs(u))*1.2+.5,0,1)*(up>0)*(up<1)
    k=np.array([.17,.33,.19]) if t>-.1 else np.array([.24,.38,.17]); k=k*(1+.12*t); col=k*np.where(u<-.3,1.5,.82)[...,None]; col=col*(1-sn*.55)+np.array([.86,.90,.93])*sn*.55*(np.where(u<.4,1.,.72)[...,None])
    q_=im[a]*(1-sh[...,None]); im[a]=q_*(1-body[...,None])+col*body[...,None]
im*=.97+.03*np.clip(fbm((.8,1.),(2.,1.5))/2,-2,2)[...,None]
Image.fromarray((np.clip(im,0,1)**.96*255).astype(np.uint8)).save(D+'ui/map.webp',quality=90); print('map',len(pts),'trees')
