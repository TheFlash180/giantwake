"""The map screen's picture: the valley drawn in ink, with contour lines, woods and water."""
import numpy as np, json
from PIL import Image
from scipy.ndimage import zoom, gaussian_filter
D=__file__.rsplit('/',1)[0]+'/../game/assets/'; j=json.load(open(D+'world/world.json')); N=2048
r=np.asarray(Image.open(D+'world/height.png').convert('RGB')).astype(float); h=j['low']+(r[...,0]*256+r[...,1])*(j['high']-j['low'])/65535; c=np.asarray(Image.open(D+'world/control.png')).astype(float)/255
h=h[:N,:N]; c=c[:N,:N]; hs=gaussian_filter(h,2.2); gy,gx=np.gradient(hs,2.0); ss=lambda a,b,x:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
sh=np.clip((-gx*.6-gy*.6+1)/np.sqrt(1+gx**2+gy**2),0,1.6); rng=np.random.default_rng(2); pn=sum(gaussian_filter(rng.normal(size=(N,N)),s)*s*k for s,k in ((1,.5),(6,1.),(40,1.6)))
ink=np.array([.105,.118,.125]); pap=np.array([.40,.385,.335]); im=pap*(.42+.5*sh[...,None])*(1+pn[...,None]*.02)
im=im*(1-.35*ss(60,330,hs)[...,None]*0)+np.array([.35,.37,.38])*ss(190,300,hs)[...,None]*.7*sh[...,None]
def lines(st,w):
    v=hs/st; d=np.abs(v-np.round(v))*st/np.maximum(np.hypot(gx,gy)*2,.02); return 1-ss(w*.5,w*1.3,d)
im=im*(1-.28*lines(12,.7)[...,None]); im=im*(1-.4*lines(60,1.1)[...,None])
f=gaussian_filter(c[...,2],1.5); yy,xx=np.mgrid[:N,:N]; q=((xx%14-7)**2+((yy+7*((xx//14)%2))%14-7)**2*1.0); im=im*(1-(.30*ss(.3,.7,f)*(1-ss(6,14,q))+.10*ss(.3,.7,f))[...,None])
p=gaussian_filter(c[...,0],1.2); im=im*(1-.0)+np.array([.62,.55,.40])*(ss(.45,.8,p)*.30)[...,None]
wat=ss(30.6,29.4,h); rip=.5+.5*np.sin((hs-30)*5.2); im=im*(1-wat[...,None])+(np.array([.13,.22,.25])*(1+.25*rip[...,None]*ss(12,29,hs)[...,None]))*wat[...,None]; edge=np.clip(1-np.abs(h-30)/.7,0,1); im=im*(1-.5*edge[...,None])
u=np.hypot((xx-N/2)/(N/2),(yy-N/2)/(N/2)); im*= (1-ss(.80,1.12,u)*.85)[...,None]
Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)).save(D+'ui/map.webp',quality=88); print('map')
