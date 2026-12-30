"""Solid outcrops for the slopes: slabs of rock lying on each other, broken along their joints. Closed all round, so they look right from every side
(the scanned cliff faces used before were hollow behind). PYTHONPATH=/opt/bpy python3 tools/make_crags.py   then tools/bake_stones.gd (the solids)"""
import bpy,os,math,random
import numpy as np
from mathutils import Vector,Matrix,noise
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets/models/crags.glb')
bpy.ops.wm.read_factory_settings(use_empty=True)
def crag(name,seed,wide,deep,high,layers,lean,tris,solid,vox=.11,rough=1.0,round_=2):
    R=random.Random(seed); import bmesh; bm=bmesh.new()
    def block(c,s,rot,dip):
        """a broken block: the hull of a box with its corners knocked about and cut off"""
        m=Matrix.Rotation(rot,3,'Z')@Matrix.Rotation(dip,3,'Y'); pts=[]
        for z in(-1,1):
            for x,y in((-1,-1),(1,-1),(1,1),(-1,1)):
                q=[x*R.uniform(.62,1),y*R.uniform(.62,1),z*R.uniform(.7,1)]; k=R.uniform(.55,.85)
                for j in range(3): t=list(q); t[j]*=k; pts.append(t)
        vs=[bm.verts.new(Vector(c)+m@Vector((t[0]*s[0],t[1]*s[1],t[2]*s[2]))) for t in pts]; r=bmesh.ops.convex_hull(bm,input=vs); bmesh.ops.delete(bm,geom=[e for e in r['geom_interior']+r['geom_unused'] if isinstance(e,bmesh.types.BMVert)],context='VERTS')
    # a root deep in the ground, one or two masses, and what has split off them
    block((0,0,-high*.25),(wide*.56,deep*.56,high*.42),0,lean); block((-wide*.1,0,high*.22),(wide*.36,deep*.44,high*.62),R.uniform(-.3,.3),lean); block((wide*.2,deep*.05,high*.1),(wide*.3,deep*.4,high*.46),R.uniform(-.3,.3),lean*1.4)
    for k in range(layers): t=R.uniform(0,6.28); f=R.uniform(.3,.46); g=R.uniform(.5,1.1); block((math.cos(t)*wide*f,math.sin(t)*deep*f,high*R.uniform(-.1,.22)),(wide*.17*g,deep*.24*g,high*.24*g),R.uniform(0,3),R.uniform(-.5,.5)+lean)
    me=bpy.data.meshes.new(name); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    def do(kind,**k):
        m=o.modifiers.new('m',kind); [setattr(m,a,b) for a,b in k.items()]; bpy.ops.object.modifier_apply(modifier='m')
    do('REMESH',mode='VOXEL',voxel_size=vox); do('SMOOTH',factor=.5,iterations=round_)
    # weather it: broad dents, then beds worn back along the layers, then grain
    me=o.data; me.update(); ns=[v.normal.copy() for v in me.vertices]; off=Vector((seed*7.3,seed*3.1,0)); bed=Matrix.Rotation(-lean,3,'Y')
    for v,n in zip(me.vertices,ns):
        p=v.co+off; q=bed@v.co; w=q.z*1.05+.5*noise.noise(p*.25); st=noise.noise(Vector((q.x*.06,q.y*.06,w*1.3+seed)))+.5*noise.noise(Vector((q.x*.15,q.y*.15,w*3.4))); side=math.sqrt(max(0,1-n.z*n.z))
        c=noise.voronoi(Vector((p.x*.3,p.y*.3,p.z*.16)))[0]; crack=max(0,.07-(c[1]-c[0]))
        v.co+=n*(.5*noise.noise(p*.36)+.22*noise.noise(p*.95)+.09*noise.noise(p*2.3)+.30*st*side-crack*3.0)*rough
    do('DECIMATE',ratio=min(1,tris/sum(len(p.vertices)-2 for p in me.polygons)))
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(48))
    # how deep each corner lies between others: darkens the joints
    me=o.data; from mathutils.bvhtree import BVHTree; tree=BVHTree.FromObject(o,bpy.context.evaluated_depsgraph_get()); col=me.color_attributes.new('Color','FLOAT_COLOR','POINT'); dirs=[Vector((math.cos(i*2.4)*math.sqrt(1-((i+.5)/24)**2),math.sin(i*2.4)*math.sqrt(1-((i+.5)/24)**2),(i+.5)/24)) for i in range(24)]
    for i,v in enumerate(me.vertices):
        rot=Vector((0,0,1)).rotation_difference(v.normal); s=0
        for d in dirs:
            h=tree.ray_cast(v.co+v.normal*.03,rot@d,2.2); s+=1 if h[0] is None else min(1,h[3]/2.2)
        k=(s/24)**1.4; col.data[i].color=(k,k,k,1)
    q=o.copy(); q.data=o.data.copy(); q.name='solid_'+name[5:]; bpy.context.collection.objects.link(q); bpy.context.view_layer.objects.active=q; m=q.modifiers.new('m','DECIMATE'); m.ratio=solid/len(me.polygons); bpy.ops.object.modifier_apply(modifier='m')      # what Burr runs into
    print(name,len(me.polygons),'size',[round(x,1) for x in o.dimensions])
crag('crag_a',3,10.5,5.6,6.4,5,.10,6000,420); crag('crag_b',8,7.0,5.2,8.6,6,-.13,6000,420); crag('crag_c',14,12.5,6.2,4.2,3,.17,6000,420); crag('crag_d',21,5.6,4.8,5.0,4,-.06,4500,340)
for i,q in enumerate([(3.0,2.5,2.0),(2.6,2.2,2.3),(3.5,2.3,1.7)]): crag('crag_s%d'%i,31+i*5,*q,1,.1*i-.1,1500,130,.055,.34,14)      # and loose stones for the open ground
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=True)
# a look at them, from two sides
if os.environ.get('LOOK'):
    for o in [o for o in bpy.context.scene.objects if o.name.startswith('solid')]: bpy.data.objects.remove(o)
    S=bpy.context.scene; S.render.engine='CYCLES'; S.cycles.samples=10; S.render.resolution_x=1500; S.render.resolution_y=760; w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.45,.5,.6,1)
    for i,o in enumerate([o for o in bpy.context.scene.objects if o.type=='MESH' and o.name.startswith('crag')]):
        o.location=(i*13,0,0); q=o.copy(); bpy.context.collection.objects.link(q); q.location=(i*13,0,-13); q.rotation_euler=(0,0,2.6)
    c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=80; co=bpy.data.objects.new('c',c); bpy.context.collection.objects.link(co); co.location=(32,-60,8); co.rotation_euler=(math.radians(78),0,0); S.camera=co
    l=bpy.data.lights.new('s','SUN'); l.energy=3.5; lo=bpy.data.objects.new('s',l); bpy.context.collection.objects.link(lo); lo.rotation_euler=(.8,.5,0); S.render.filepath=os.environ['LOOK']; bpy.ops.render.render(write_still=True)
