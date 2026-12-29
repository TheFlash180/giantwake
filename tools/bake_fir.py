"""Photographs the scanned fir saplings flat on, as branch cards: colour+alpha and normals. Run: PYTHONPATH=/opt/bpy python3 tools/bake_fir.py"""
import bpy,math,os,sys
RAW=os.environ.get('RAW','/opt/raw'); OUT='/opt/raw/fir_cards'; os.makedirs(OUT,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=f'{RAW}/fir_sapling/fir_sapling.gltf')
obs=[o for o in bpy.context.scene.objects if o.type=='MESH']
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.use_denoising=False; sc.cycles.max_bounces=1
sc.render.film_transparent=True; sc.render.resolution_x=768; sc.render.resolution_y=1024; sc.view_settings.view_transform='Raw' if 'Raw' in [v.name for v in sc.view_settings.bl_rna.properties['view_transform'].enum_items] else 'Standard'
sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'
def emit(kind):
    for m in bpy.data.materials:
        if not m.use_nodes: continue
        nt=m.node_tree; out=[n for n in nt.nodes if n.type=='OUTPUT_MATERIAL'][0]; b=[n for n in nt.nodes if n.type=='BSDF_PRINCIPLED']
        if not b: continue
        b=b[0]; e=nt.nodes.new('ShaderNodeEmission')
        if kind=='a':
            l=b.inputs['Base Color'].links; 
            if l: nt.links.new(l[0].from_socket,e.inputs[0])
        else:
            g=nt.nodes.new('ShaderNodeNewGeometry'); t=nt.nodes.new('ShaderNodeVectorTransform'); t.vector_type='NORMAL'; t.convert_from='WORLD'; t.convert_to='CAMERA'
            s=nt.nodes.new('ShaderNodeVectorMath'); s.operation='MULTIPLY_ADD'; s.inputs[1].default_value=(.5,.5,-.5); s.inputs[2].default_value=(.5,.5,.5)
            nt.links.new(g.outputs['Normal'],t.inputs[0]); nt.links.new(t.outputs[0],s.inputs[0]); nt.links.new(s.outputs[0],e.inputs[0])
        nt.links.new(e.outputs[0],out.inputs[0])
import mathutils
for kind in 'an':
    emit(kind)
    for i,o in enumerate(obs):
        for q in obs: q.hide_render=q is not o
        bb=[o.matrix_world@mathutils.Vector(c) for c in o.bound_box]; lo=[min(b[k] for b in bb) for k in range(3)]; hi=[max(b[k] for b in bb) for k in range(3)]
        if kind=='a': print('sapling',i,[round(b-a,2) for a,b in zip(lo,hi)])
        cx,cy=(lo[0]+hi[0])/2,(lo[1]+hi[1])/2; hgt=hi[2]-lo[2]
        cam.data.ortho_scale=hgt*1.02; cam.location=(cx,lo[1]-5,lo[2]+hgt/2); cam.rotation_euler=(math.pi/2,0,0)
        sc.render.filepath=f'{OUT}/{kind}{i}.png'; bpy.ops.render.render(write_still=True)
