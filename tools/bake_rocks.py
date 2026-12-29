"""Lightens the scanned rocks and plants to game size: PYTHONPATH=/opt/bpy python3 tools/bake_rocks.py"""
import bpy,os,mathutils
RAW=os.environ.get('RAW','/opt/raw'); OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets/models')
#            triangles, height in metres (None keeps the size), split into parts?
JOBS={'namaqualand_boulder_02':(5000,2.2,0),'boulder_01':(4000,1.6,0),'mountainside':(9000,None,0),'namaqualand_cliff_01':(8000,None,0),'rock_moss_set_01':(9000,None,1),'rock_face_02':(6000,None,0),'dead_tree_trunk_02':(4000,None,0),'fern_02':(6000,None,1),'shrub_03':(6000,None,1)}
for name,(tri,hgt,parts) in JOBS.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f'{RAW}/{name}/{name}.gltf')
    obs=[o for o in bpy.context.scene.objects if o.type=='MESH']
    tot=sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in obs)
    if not parts and len(obs)>1:
        bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active=obs[0]; bpy.ops.object.join(); obs=[obs[0]]
    for o in obs:
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
        r=min(1,tri/tot)
        if r<1:
            m=o.modifiers.new('d','DECIMATE'); m.ratio=r; bpy.ops.object.modifier_apply(modifier='d')
        vs=[v.co for v in o.data.vertices]; lo=mathutils.Vector([min(v[k] for v in vs) for k in range(3)]); hi=mathutils.Vector([max(v[k] for v in vs) for k in range(3)])
        s=hgt/(hi.z-lo.z) if hgt else 1; c=mathutils.Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
        for v in o.data.vertices: v.co=(v.co-c)*s
        print(name,o.name,len(o.data.polygons),[round((a-b)*s,2) for a,b in zip(hi,lo)])
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{name}.glb',export_format='GLB',export_image_format='JPEG',export_jpeg_quality=88,export_tangents=False)
