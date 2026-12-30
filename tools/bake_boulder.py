"""The round boulder's scan is in thousands of loose bits, so nothing could lighten it: 27 000 triangles, even as a dot in the distance.
This makes three whole, lighter ones for far away; tools/bake_stones.gd puts them into one model with the first. PYTHONPATH=/opt/bpy python3 tools/bake_boulder.py /tmp/boulder.glb"""
import bpy,os,sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform
A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets')
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'{A}/models/boulder_01.glb')
src=[o for o in bpy.context.scene.objects if o.type=='MESH'][0]; src.data.materials.clear(); src.data.calc_loop_triangles(); tris=src.data.loop_triangles; old=src.data.uv_layers[0].data; tree=BVHTree.FromPolygons([v.co for v in src.data.vertices],[tuple(t.vertices) for t in tris])
for i,(n,size) in enumerate([(5000,.045),(1400,.09),(400,.2)]):
    o=src.copy(); o.data=src.data.copy(); o.name=f'far{i}'; bpy.context.collection.objects.link(o); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    def do(kind,**k):
        m=o.modifiers.new('m',kind); [setattr(m,a,b) for a,b in k.items()]; bpy.ops.object.modifier_apply(modifier='m')
    do('REMESH',mode='VOXEL',voxel_size=size); do('DECIMATE',ratio=min(1,n/sum(len(p.vertices)-2 for p in o.data.polygons)))
    do('SHRINKWRAP',target=src); bpy.ops.object.shade_smooth()
    uv=o.data.uv_layers.new(name='UVMap') if not o.data.uv_layers else o.data.uv_layers[0]
    for p in o.data.polygons:      # each corner asks the nearest triangle of the scan, from a little inside, so that a seam falls between two faces
        for l in p.loop_indices:
            v=o.data.vertices[o.data.loops[l].vertex_index].co; at,_,f,_=tree.find_nearest(v.lerp(p.center,.15)); t=tris[f]; q=barycentric_transform(at,*[src.data.vertices[k].co for k in t.vertices],*[Vector((*old[k].uv,0)) for k in t.loops]); uv.data[l].uv=q.xy
    print('far',i,len(o.data.vertices),len(o.data.polygons))
bpy.data.objects.remove(src); bpy.ops.export_scene.gltf(filepath=sys.argv[1],export_format='GLB',export_materials='NONE',export_tangents=True)
