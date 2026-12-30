"""Makes the valley: heightmap, control map and routes, from numbers alone. Same seed, same valley.
Out: game/assets/world/height.bin (float32 2049x2049, metres), height.exr-free; control.png; routes.json"""
import numpy as np, json, os, sys
from numba import njit, prange
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt
from scipy.interpolate import CubicSpline
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'../game/assets/world'); os.makedirs(OUT,exist_ok=True)
N=2049; S=2.0; H=(N-1)*S/2
rng=np.random.default_rng(71)
ax=np.arange(N)*S-H; X,Z=np.meshgrid(ax,ax)
WATER=30.0
def vnoise(freq,seed):
    """smooth gradient noise over the whole map, `freq` cells per map"""
    r=np.random.default_rng(seed); g=r.uniform(0,2*np.pi,(freq+2,freq+2)); gx,gy=np.cos(g),np.sin(g)
    u=(X+H)/(2*H)*freq; v=(Z+H)/(2*H)*freq
    i=np.minimum(u.astype(int),freq-1); j=np.minimum(v.astype(int),freq-1); fu=u-i; fv=v-j
    s=lambda t:t*t*t*(t*(t*6-15)+10)
    d=lambda a,b:gx[j+b,i+a]*(fu-a)+gy[j+b,i+a]*(fv-b)
    a=d(0,0)+(d(1,0)-d(0,0))*s(fu); b=d(0,1)+(d(1,1)-d(0,1))*s(fu)
    return (a+(b-a)*s(fv))*1.5
def fbm(freq,octs,seed,gain=.5,ridge=False):
    t=0;a=1;w=0
    for o in range(octs):
        n=vnoise(int(freq*2**o),seed+o*17)
        if ridge: n=1-2*np.abs(n)
        t=t+n*a; w+=a; a*=gain
    return t/w
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def blob(x,z,r,p=1): return np.exp(-(((X-x)**2+(Z-z)**2)/(r*r))**p)
def spline(pts,closed=False,step=2.0):
    p=np.array(pts,float)
    if closed: p=np.vstack([p,p[:1]])
    t=np.r_[0,np.cumsum(np.hypot(*np.diff(p[:,:2],axis=0).T))]
    cs=CubicSpline(t,p,bc_type='periodic' if closed else 'natural')
    return cs(np.arange(0,t[-1],step))
def dist_to(line):
    """distance to a polyline and the index of its nearest point"""
    m=np.ones((N,N),bool); idx=np.zeros((N,N),int)
    i=np.clip(((line[:,0]+H)/S).round().astype(int),0,N-1); j=np.clip(((line[:,1]+H)/S).round().astype(int),0,N-1)
    m[j,i]=False; idx[j,i]=np.arange(len(line))
    d,(jj,ii)=distance_transform_edt(m,return_indices=True)
    return d*S, idx[jj,ii]
# --- the big shapes ---------------------------------------------------------
warp=fbm(5,3,900)*160; warp2=fbm(5,3,950)*160
R=np.hypot((X+warp)*.95,(Z+warp2))
hills=fbm(9,6,1)*34+fbm(4,3,40)*26
ridges=fbm(7,7,200,.52,True)
rim=ss(1050,2000,R)
h=62+hills
h=h+rim*(150+ridges*380)
# northern highlands, where the snow giant sleeps
hn=ss(-520,-1250,Z+warp*.6)*(1-ss(900,1500,np.abs(X)))
h=h+hn*(95+ridges*120)
# ...on a high, wide snowfield
pl=1-ss(.62,1.25,np.hypot((X-50+warp*.4)/660,(Z+1225+warp2*.4)/430)); h=h*(1-pl)+(212+fbm(9,5,820)*34)*pl
# eastern mesas: terraces with cliffs
e=ss(430,820,X+warp2*.7)*(1-ss(500,950,np.abs(Z-60)))
t=(fbm(8,4,320)*.5+.5)*150*e; stepn=30.0
terr=np.floor(t/stepn)*stepn+stepn*ss(.62,.95,(t/stepn)%1)
h=h+terr
# western forest folds
h=h+blob(-900,150,520)*(fbm(11,4,510)*30+18)
# southern moor: low and flat
moor=blob(120,980,520,2); h=h*(1-moor*.75)+(44+fbm(22,4,610)*7)*moor*.75
# the lake
lake=blob(-60,150,390,1.6); h=h*(1-lake)+(12+fbm(12,4,700)*5)*lake
isle=blob(-120,110,62,1.5); h=h+isle*34
river=spline([(120,-1750),(60,-1350),(190,-1000),(20,-700),(110,-420),(-30,-130)]); d,i=dist_to(river)
bed=np.linspace(210,24,len(river))**1.0; bed=np.minimum(bed, 24+ (np.linspace(1,0,len(river))**1.6)*190)
w=np.exp(-(d/70)**2); h=h*(1-w)+np.minimum(h,bed[i]+d*.25)*w
out=spline([(-60,420),(-190,640),(-420,860),(-520,1200),(-700,1700)]); d2,i2=dist_to(out)
bed2=np.linspace(25,8,len(out)); w=np.exp(-(d2/75)**2); h=h*(1-w)+np.minimum(h,bed2[i2]+d2*.22)*w
# --- rain and gravity -------------------------------------------------------
@njit(cache=True)
def erode(h,n,seed,cap,dep,ero,evap,grav,inert,minslope,life):
    np.random.seed(seed); N=h.shape[0]; flow=np.zeros_like(h); sed=np.zeros_like(h)
    for _ in range(n):
        x=np.random.random()*(N-4)+1; y=np.random.random()*(N-4)+1; dx=dy=0.0; sp=1.0; wa=1.0; s=0.0
        for _k in range(life):
            i=int(x); j=int(y); u=x-i; v=y-j
            a=h[j,i];b=h[j,i+1];c=h[j+1,i];d=h[j+1,i+1]
            gx=(b-a)*(1-v)+(d-c)*v; gy=(c-a)*(1-u)+(d-b)*u
            ho=a*(1-u)*(1-v)+b*u*(1-v)+c*(1-u)*v+d*u*v
            dx=dx*inert-gx*(1-inert); dy=dy*inert-gy*(1-inert); l=(dx*dx+dy*dy)**.5
            if l<1e-6: break
            dx/=l; dy/=l; x+=dx; y+=dy
            if x<1 or y<1 or x>=N-2 or y>=N-2: break
            i2=int(x); j2=int(y); u2=x-i2; v2=y-j2
            hn=h[j2,i2]*(1-u2)*(1-v2)+h[j2,i2+1]*u2*(1-v2)+h[j2+1,i2]*(1-u2)*v2+h[j2+1,i2+1]*u2*v2
            dh=hn-ho; flow[j,i]+=wa
            c_=max(-dh,minslope)*sp*wa*cap
            if s>c_ or dh>0:
                am=min(dh,s) if dh>0 else (s-c_)*dep
                s-=am; sed[j,i]+=am
                h[j,i]+=am*(1-u)*(1-v); h[j,i+1]+=am*u*(1-v); h[j+1,i]+=am*(1-u)*v; h[j+1,i+1]+=am*u*v
            else:
                am=min((c_-s)*ero,-dh)
                # spread the bite so it doesn't leave pits
                for q in range(-1,2):
                    for p in range(-1,2):
                        wt=.25 if (p==0 and q==0) else (.125 if p==0 or q==0 else .0625)
                        h[j+q,i+p]-=am*wt
                s+=am; sed[j,i]-=am
            sp=max(0.05,(sp*sp-dh*grav))**.5
            if sp>6: sp=6.0
            wa*=1-evap
    return flow,sed
@njit(cache=True,parallel=True)
def talus(h,it,mx):
    N=h.shape[0]
    for _ in range(it):
        o=h.copy()
        for j in prange(1,N-1):
            for i in range(1,N-1):
                a=0.0
                for q,p in ((0,1),(0,-1),(1,0),(-1,0)):
                    d=o[j+q,i+p]-o[j,i]
                    if d>mx: a+=(d-mx)*.2
                    elif d<-mx: a+=(d+mx)*.2
                h[j,i]+=a
h=h.astype(np.float64); before=h.copy()
flow,sed=erode(h,1100000,5,5.0,.12,.28,.012,1.2,.06,.008,90)
talus(h,14,3.4)
h=np.where(np.abs(h-before)>45,before+np.sign(h-before)*45,h)
flow=gaussian_filter(np.log1p(flow),1.0)
# --- the giants' roads -------------------------------------------------------
ROUTES={
 # x,z control points, the width of the flat, how strongly it is smoothed
 'marrow':dict(pts=[(-330,560),(40,660),(360,560),(480,260),(420,-60),(210,-260),(-120,-330),(-420,-190),(-560,90),(-520,380)],closed=True,width=34),
 'heron':dict(pts=[(760,-520),(1010,-330),(1080,20),(960,380),(700,560),(560,330),(640,40),(600,-280)],closed=True,width=26),
 'thresher':dict(pts=[(-1150,-280),(-800,-420),(-700,-90),(-760,240),(-690,520),(-980,640),(-1240,380),(-1280,20)],closed=True,width=24),
 'widow':dict(pts=[(-420,-1180),(-60,-980),(330,-1080),(520,-1330),(160,-1480),(-250,-1440)],closed=True,width=30),
 'wether':dict(pts=[(-160,900),(140,820),(480,900),(640,1130),(400,1330),(60,1290),(-150,1130)],closed=True,width=30),
}
paths=np.zeros((N,N)); routes={}
for name,r in ROUTES.items():
    L=spline(r['pts'],True); hs=map_coordinates(h,[(L[:,1]+H)/S,(L[:,0]+H)/S],order=1)
    k=len(hs); hs=gaussian_filter(hs,45,mode='wrap'); hs=np.maximum(hs,WATER+2.5)
    d,i=dist_to(L); w=1-ss(r['width']*.5,r['width']*2.6,d)
    n=fbm(260,2,777)*.35
    h=h*(1-w)+(hs[i]+n)*w
    paths=np.maximum(paths,(1-ss(r['width']*.25,r['width']*.75,d+fbm(120,3,31)*14)))
    routes[name]=dict(closed=True,width=r['width'],pts=[[round(float(a),2),round(float(c),2),round(float(b),2)] for a,b,c in zip(L[::4,0],L[::4,1],hs[::4])])
# the start: a hollow in the bank of the dry river, where Burr wakes. A worn way leads up over a lip, and only from there is Marrow seen
sx,sz=-322,838
def seg(a,b):
    """how far along a line, and how far off it"""
    d=np.subtract(b,a); L=np.hypot(*d); u=((X-a[0])*d[0]+(Z-a[1])*d[1])/L; return u/L,np.abs((X-a[0])*d[1]-(Z-a[1])*d[0])/L,np.maximum(np.maximum(-u,u-L),0)
box=(np.abs(X+270)<110)&(np.abs(Z-800)<110)
k,o,off=seg((-272,776),(-226,838)); w=np.exp(-((o/15)**2+(off/14)**2)); lip=52+fbm(300,2,731)*.8; h=np.where(box,h*(1-w)+np.maximum(h,lip)*w,h)        # the lip
w=1-ss(9,24,np.hypot(X-sx,Z-sz)); h=h*(1-w)+(36.0+fbm(400,2,733)*.5)*w                                                                        # the hollow
k,o,off=seg((sx,sz),(-256,794)); w=(1-ss(4.5,15,o))*(1-ss(0,8,off)); up=36+16.2*ss(.24,1.0,k); h=h*(1-w)+up*w                                      # the way up
k2,o2,e2=seg((-256,794),(-190,748)); w=(1-ss(5,16,o2))*(1-ss(0,12,e2)); down=52.2-(52.2-44)*ss(0,1,k2); h=np.where(box,h*(1-w)+down*w,h)             # and down again, towards her
for q,v in ((o+off*2,1.0),(o2+e2*2,.9)): paths=np.maximum(paths,np.where(box,v*(1-ss(2.2,6.5,q+fbm(160,3,37)*5)),0))
# --- what lies on top ---------------------------------------------------------
gy,gx=np.gradient(h,S); slope=np.hypot(gx,gy)
curv=gaussian_filter(h,6)-h
wet=np.clip((flow-2.2)/2.6,0,1)*ss(.9,.3,slope); wet=np.maximum(wet,1-ss(WATER-1,WATER+5,h))
forest=ss(-.12,.35,fbm(10,4,1200)+blob(-900,150,620)*.9+blob(-300,-700,300)*.4-blob(-60,150,420)*1.4-e*.9-moor*.8)
forest*=ss(.75,.45,slope)*ss(WATER+3,WATER+9,h)*(1-ss(230,330,h))*(1-np.clip(paths*2,0,1))
rock=np.clip(ss(.55,.95,slope)+np.clip(-curv*.15,0,.4),0,1)
ctl=np.stack([paths,wet,forest,rock],-1)
Image.fromarray((np.clip(ctl,0,1)*255).astype(np.uint8),'RGBA').save(f'{OUT}/control.png')
h.astype('<f4').tofile('/opt/raw/height.f32')
lo,hi=float(h.min()),float(h.max())
# 16 bits split over two channels of an ordinary PNG: exact, small, and every tool can read it
q=np.round((h-lo)/(hi-lo)*65535).astype(np.uint16)
Image.fromarray(np.stack([q>>8,q&255,np.zeros_like(q)],-1).astype(np.uint8),'RGB').save(f'{OUT}/height.png',optimize=True)
json.dump(dict(size=N,step=S,low=lo,high=hi,water=WATER,routes=routes,start=[sx,sz]),open(f'{OUT}/world.json','w'))
print('height',lo,hi,{k:len(v['pts']) for k,v in routes.items()})
# a picture to look at
l=np.array([-.6,.65,-.45]); l/=np.linalg.norm(l); nrm=np.stack([-gx,np.ones_like(h),-gy],-1); nrm/=np.linalg.norm(nrm,axis=-1,keepdims=True); sh=np.clip((nrm*l).sum(-1),0,1)
c=np.array([.36,.42,.2])*np.ones((N,N,3)); mix=lambda c,k,m:c*(1-m[...,None])+np.array(k)*m[...,None]
c=mix(c,[.1,.2,.09],forest); c=mix(c,[.42,.4,.37],rock); c=mix(c,[.5,.42,.3],paths); c=mix(c,[.93,.95,1],ss(200,260,h)*ss(1.1,.6,slope)); c=mix(c,[.12,.3,.42],(h<WATER)*1.)
Image.fromarray((np.clip(c*(sh[...,None]*1.2+.2),0,1)*255).astype(np.uint8)).resize((1024,1024)).save('/opt/raw/world.png')
