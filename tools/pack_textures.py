"""Packs the downloaded CC0 textures into texture-array sheets (4x2). a: colour+height, n: normal xy+rough+ao."""
import os,numpy as np
from PIL import Image
from concurrent.futures import ProcessPoolExecutor
RAW=os.environ.get('RAW','/opt/raw')+'/tex/'; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets/tex/')
SETS={'ground':['rocky_terrain_02','withered_grass','coast_sand_rocks_02','rock_face_03','brown_mud_rocks_01','snow_02','gravel_floor_02','mossy_rock'],
      'hull':['rusty_painted_metal','green_metal_rust','rusty_metal_04','metal_plate_02','castle_wall_slates','brown_planks_09','rust_coarse_01','mossy_rock']}
Z=2048
def im(n,m,mode): return np.asarray(Image.open(f'{RAW}{n}_{m}.jpg').convert(mode).resize((Z,Z),Image.LANCZOS))
def go(a):
    s,names=a
    A=np.zeros((2*Z,4*Z,4),np.uint8);B=A.copy()
    for i,n in enumerate(names):
        y,x=i//4*Z,i%4*Z; arm=im(n,'arm','RGB'); nor=im(n,'nor_gl','RGB'); d=im(n,'Displacement','L').astype(float)
        lo,hi=np.percentile(d,[1,99]); d=np.clip((d-lo)/(hi-lo+1e-6),0.004,1)*255
        A[y:y+Z,x:x+Z,:3]=im(n,'Diffuse','RGB'); A[y:y+Z,x:x+Z,3]=d
        B[y:y+Z,x:x+Z,:2]=nor[...,:2]; B[y:y+Z,x:x+Z,2]=arm[...,1]; B[y:y+Z,x:x+Z,3]=np.maximum(arm[...,0],2)
        print(s,i,n,'mean colour',im(n,'Diffuse','RGB').reshape(-1,3).mean(0).round())
    Image.fromarray(A).save(f'{OUT}{s}_a.webp',quality=92,method=4,exact=True); Image.fromarray(B).save(f'{OUT}{s}_n.webp',quality=94,method=4,exact=True)
if __name__=='__main__':
    with ProcessPoolExecutor(2) as e: list(e.map(go,SETS.items()))
