"""Download the CC0 source assets from Poly Haven into $RAW (default /opt/raw). Not kept in the repo; see docs/ASSETS.md."""
import json,os,sys,urllib.request,concurrent.futures as cf
RAW=os.environ.get('RAW','/opt/raw')
TEX={'2k':['leafy_grass','sparse_grass','rocky_terrain_02','forrest_ground_01','rock_face_03','cliff_side','brown_mud_rocks_01','snow_02','coast_sand_rocks_02','gravel_floor_02','aerial_grass_rock','withered_grass',
 'rusty_painted_metal','green_metal_rust','rusty_metal_04','metal_plate_02','rock_pitted_mossy','brown_planks_09','castle_wall_slates','rust_coarse_01','mossy_rock','rusty_metal_grid','bark_brown_02']}
MODELS={'1k':['fir_sapling','fern_02','shrub_03','rock_moss_set_01','namaqualand_boulder_02','namaqualand_cliff_01','mountainside','boulder_01','rock_face_02','dead_tree_trunk_02'],}
def get(u,p=None,tries=4):
    for i in range(tries):
        try:
            d=urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'asset-fetch/1.0'}),timeout=120).read()
            if p is None:return d
            os.makedirs(os.path.dirname(p),exist_ok=True);open(p,'wb').write(d);return
        except Exception as e:
            if i==tries-1: print('FAILED',u,e)
jobs=[]
def plan(a,res,model):
    f=json.loads(get('https://api.polyhaven.com/files/'+a))
    out=[]
    if model:
        g=f['gltf'][res]['gltf'];out.append((g['url'],f'{RAW}/{a}/{a}.gltf'))
        for k,v in g['include'].items(): out.append((v['url'],f'{RAW}/{a}/{k}'))
    else:
        for m in ('Diffuse','nor_gl','arm','Displacement'):
            if m in f and res in f[m]: out.append((f[m][res]['jpg']['url'],f'{RAW}/tex/{a}_{m}.jpg'))
    return out
with cf.ThreadPoolExecutor(8) as ex:
    fs=[ex.submit(plan,a,r,False) for r,l in TEX.items() for a in l]+[ex.submit(plan,a,r,True) for r,l in MODELS.items() for a in l]
    for x in fs:
        try: jobs+=x.result()
        except Exception as e: print('plan failed',e)
    jobs=[j for j in jobs if not os.path.exists(j[1])]
    print(len(jobs),'files'); list(ex.map(lambda j:get(*j),jobs))
