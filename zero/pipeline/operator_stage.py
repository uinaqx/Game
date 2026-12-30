"""Build or re-export the editable cast rig in Blender 4.3.
Run in background, for example
blender -b --factory-startup -t 2 --python-exit-code 1 --python pipeline/operator_stage.py -- --make
"""
from pathlib import Path
from collections import defaultdict
import argparse
import sys
import math
import functools

import bpy
from mathutils import Vector, Matrix
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import operator_bake as source
import face as heads

ROOT=Path(__file__).resolve().parents[1]
BONES=source.BONES
OWNER="ZeroPointTwo"
ATLAS=(0,.607,-.016)
SOURCE_MARKER="ZPTWardrobe"
STAGE_VERSION="Wardrobe 3 · Block cast"

# Matching shader finishes for material preview. Pigment already includes the
# local contact shade between layers. Reference heads use a neutral skin finish.
FINISHES=(
    ("防撕裂尼龙",.79,0.), ("橡胶",.64,0.), ("精钢",.38,.49), ("肌肤",.70,0.),
    ("光学镜片",.19,0.), ("黄铜",.32,.56), ("织带",.79,0.), ("反光织片",.52,0.),
    ("毛线",.89,0.), ("斜纹布",.79,0.), ("帆布",.79,0.), ("皮革",.55,0.),
    ("喷砂涂层",.47,.34), ("陶瓷",.50,0.), ("罗纹",.79,0.), ("缎面",.49,0.))
ROLES=source.ROLES+source.WEAPONS+['shield']
LABELS={
    'hero':'周恪 · 外勤', 'civil':'周恪 · 家中', 'commander':'严峥 · 指挥官', 'chief':'孟川 · 护卫长',
    'home':'许棠 · 家中', 'doctor':'许棠 · 实验室', 'guard':'巡防员', 'heavy':'重装防卫',
    'shield':'防护盾', 'rifle':'制式步枪', 'knife':'战术刀', 'pistol':'手枪'}
POSITION={
    'hero':(1.827,.0,2.09),'doctor':(.638,.0,2.09),'commander':(-.55,.0,2.09),'chief':(-1.739,.0,2.09),
    'civil':(1.827,.0,.0),'home':(.638,.0,.0),'guard':(-.55,.0,.0),'heavy':(-1.739,.0,.0),
    'rifle':(-2.904,.0,2.74),'pistol':(-3.1,.0,2.228),'knife':(-2.625,.0,2.101),'shield':(-2.866,.0,1.047)}

def co(v):
    x,y,z=v
    return (x,-z,y)
def from_blender(v):
    return np.column_stack([v[:,0],v[:,2],-v[:,1]])
def linear(s):
    a=np.clip(s,0.,1.)
    return np.where(a<.04045,a/12.92,((a+.055)/1.055)**2.4)
def srgb(a):
    return np.where(a<.0031308,a*12.92,1.055*np.maximum(0.,a)**(1./2.4)-.055)
def bones():
    result={
        'hip':(None,(0,0,0),(0,.145,0)),
        'chest':('hip',(0,0,0),(0,.507,0)),
        'head':('chest',ATLAS,(0,.826,-.016))}
    for s,suffix in [(-1,'_l'),(1,'_r')]:
        prev='chest'
        for label,h,low in [('shoulder',.465,.157),('elbow',.157,-.107),('wrist',-.107,-.192),
                            ('fingers',-.192,-.236),('tips',-.236,-.284)]:
            key=label+suffix
            result[key]=(prev,(s*.208,h,0),(s*.208,low,0))
            prev=key
        result['thumb'+suffix]=('wrist'+suffix,(s*.186,-.16,-.041),(s*.186,-.238,-.041))
        prev='hip'
        for label,h,low,z in [('thigh',0,-.448,0),('knee',-.448,-.89,0),('foot',-.89,-.913,-.187)]:
            key=label+suffix
            result[key]=(prev,(s*.092,h,0),(s*.092,low,z))
            prev=key
        result['coat'+suffix]=('thigh'+suffix,(s*.092,.0,0),(s*.107,-.327,0))
    result['weapon']=(None,(0.,0.,0.),(0.,0.,-.291))
    result['magazine']=('weapon',(0.,0.,0.),(0.,-.146,-.093))
    result['slide']=('weapon',(0.,0.,0.),(0.,.054,-.187))
    result['shield']=(None,(0.,0.,0.),(0.,.401,0.))
    return result

def skeleton(name,parent,at,equipment=False):
    rig=bpy.data.armatures.new(name+' · joints')
    obj=bpy.data.objects.new(name,rig)
    parent.objects.link(obj)
    obj.location=at
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.mode_set(mode='EDIT')
    for key,(link,start,end) in bones().items():
        if equipment!=(key in ('weapon','magazine','slide','shield')):continue
        bone=rig.edit_bones.new(key)
        bone.head=co(start)
        bone.tail=co(end)
        if link:bone.parent=rig.edit_bones[link]
    bpy.ops.object.mode_set(mode='OBJECT')
    obj.select_set(False)
    rig.display_type='STICK'
    obj.show_in_front=False
    obj.hide_render=True
    obj.hide_set(True)
    return obj

@functools.lru_cache(None)
def shader(tag):
    label,roughness,metallic=FINISHES[tag]
    mat=bpy.data.materials.new("Pigment · "+label)
    mat.use_nodes=True
    tree=mat.node_tree
    paint=tree.nodes.new("ShaderNodeVertexColor")
    paint.layer_name='Pigment'
    paint.location=(-382,198)
    principled=tree.nodes.get("Principled BSDF")
    tree.links.new(paint.outputs["Color"],principled.inputs["Base Color"])
    principled.inputs['Roughness'].default_value=roughness
    principled.inputs['Metallic'].default_value=metallic
    if tag in (0,6,8,9,10,14,15):
        principled.inputs['Sheen Weight'].default_value=.22 if tag==8 else .12
    if tag in (4,7):
        tree.links.new(paint.outputs['Color'],principled.inputs['Emission Color'])
        principled.inputs['Emission Strength'].default_value=.37
    return mat

def data_array(mesh,name,kind,value,field='value'):
    if kind=='FLOAT_COLOR':
        layer=mesh.color_attributes.new(name,kind,'POINT')
    else:layer=mesh.attributes.new(name,kind,'POINT')
    layer.data.foreach_set(field,np.asarray(value,dtype=np.float32).ravel())
    return layer

def mesh_obj(label,xyz,indices,pigment,normal,tags=None):
    mesh=bpy.data.meshes.new(label)
    mesh.from_pydata([co(v) for v in xyz],[],np.asarray(indices,int).tolist())
    mesh.update()
    mesh.shade_smooth()
    mesh.normals_split_custom_set_from_vertices([co(v) for v in normal])
    colors=np.column_stack((linear(pigment),np.ones(len(xyz))))
    data_array(mesh,'Pigment','FLOAT_COLOR',colors,'color')
    mesh.color_attributes.active_color_index=0
    if tags is None:
        mesh.materials.append(shader(source.SKIN))
    else:
        # Preserve face order and topology while giving every island a set
        # of editable named materials for preview under the user's HDRI.
        ids=np.asarray(tags,dtype=int)[np.asarray(indices,dtype=int)]
        if np.any(ids!=ids[:,:1]):raise RuntimeError(label+' has mixed material tags in a face')
        keys,slot_index=np.unique(ids[:,0],return_inverse=True)
        for key in keys:mesh.materials.append(shader(int(key)))
        mesh.polygons.foreach_set('material_index',slot_index.astype(np.int32))
    return mesh

def attach(obj,rig,group):
    obj.parent=rig
    group.objects.link(obj)
    modifier=obj.modifiers.new('Bind · '+rig.name,'ARMATURE')
    modifier.object=rig
    modifier.use_vertex_groups=True

def group_weights(obj,j):
    # Only two influences per vertex, mirrored by op_field.gdshader.
    bins=defaultdict(list)
    for i,(a,b) in enumerate(j):
        primary=int(a)
        secondary=int(b)
        w=float(b-secondary)
        if primary==secondary or w<.000001:
            bins[(primary,1.)].append(i)
        else:
            bins[(primary,1.-w)].append(i)
            bins[(secondary,w)].append(i)
    groups={}
    for (number,weight),indices in bins.items():
        if number not in groups:groups[number]=obj.vertex_groups.new(name=BONES[number])
        groups[number].add(indices,weight,'REPLACE')

def editable(m,rig,group):
    # Keep assembly islands separate so a strap or badge can be moved
    # independently in Blender. Preserve source order for stable rebuilds.
    def publish(seq,parts):
        label=parts[0][0]
        vs,ns,js,cs,ii=[],[],[],[],[]
        base=0
        for _,v,n,j,c,idx in parts:
            vs.append(v);ns.append(n);js.append(j);cs.append(c);ii.append(idx+base)
            base+=len(v)
        v,n,j,c,i=map(np.vstack,(vs,ns,js,cs,ii))
        ob_name=f'{m.name}.{seq:02d}.{label}'
        mesh=mesh_obj(ob_name,v,i,source.colors(c[:,:3]),n,c[:,3]*16.)
        data_array(mesh,'Surface','FLOAT',c[:,3]*16.)
        data_array(mesh,'Rest','FLOAT_VECTOR',v,'vector')
        data_array(mesh,'BindNormal','FLOAT_VECTOR',source.normals(n),'vector')
        data_array(mesh,'BindPair','FLOAT_VECTOR',np.column_stack((j,np.zeros(len(v)))),'vector')
        obj=bpy.data.objects.new(ob_name,mesh)
        attach(obj,rig,group)
        obj[SOURCE_MARKER]=m.name
        obj["Island"]=seq
        group_weights(obj,j)
    pending=[]
    ordinal=0
    for part in m.parts:
        if pending and pending[-1][0]!=part[0]:
            publish(ordinal,pending)
            pending=[];ordinal+=1
        pending.append(part)
    if pending:publish(ordinal,pending)

@functools.lru_cache(None)
def facial_geometry(variation):
    m=heads.reference(variation)
    xyz=np.asarray(m.verts)*.001+ATLAS
    return mesh_obj('Portrait · '+variation,xyz,np.asarray(m.indices)[:,::-1],
                    np.asarray(m.colors)[:,:3]/255.,np.asarray(m.norm))

def portrait(role,rig,group):
    variations=[{'civil':'hero','home':'doctor'}.get(role,role)]
    if role=='chief':variations.append('helmet')
    if role=='hero':variations.append('visor')
    if role in ('chief','heavy','guard'):variations.append('earpiece')
    for key in variations:
        mesh=facial_geometry(key)
        obj=bpy.data.objects.new('REF · '+role+' · '+key,mesh)
        obj['ReferenceOnly']=True
        attach(obj,rig,group)
        obj.vertex_groups.new(name='head').add(list(range(len(mesh.vertices))),1.,'REPLACE')

def make(path):
    if not bpy.app.background:raise RuntimeError('Use a fresh background Blender invocation to build the rig.')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene[SOURCE_MARKER]=STAGE_VERSION
    scene.name='零点二秒 · 方块角色与道具'
    scene.unit_settings.system='METRIC'
    scene.render.engine='BLENDER_WORKBENCH'
    scene.render.resolution_x=1920
    scene.render.resolution_y=1200
    scene.render.resolution_percentage=100
    for model in source.generate():
        name=model.name
        label=LABELS[name]
        group=bpy.data.collections.new(label)
        scene.collection.children.link(group)
        person=name in source.ROLES
        x,y,z=POSITION[name]
        scale=.941 if name in ('home','doctor') else 1.
        rig=skeleton(label,group,(x,y,z+.974*scale*person),not person)
        rig.scale=(scale,)*3
        if name in ('rifle','pistol'):
            rig.rotation_euler.z=math.pi*.5
            rig.rotation_euler.y=math.pi*.31
        elif name=='knife':
            rig.rotation_euler.z=math.pi*.5
        elif person:
            # Slight spread in the editor's rest display to free the sleeves
            # from the pouches. This is pose-only and is never exported.
            for side,s in [('_l',-1),('_r',1)]:
                for segment,angle in [('shoulder',.198),('thigh',.069)]:
                    pb=rig.pose.bones[segment+side]
                    basis=pb.bone.matrix_local.to_3x3()
                    pb.rotation_mode='QUATERNION'
                    pb.rotation_quaternion=(basis.inverted()@Matrix.Rotation(-s*angle,3,'Y')@basis).to_quaternion()
            rig.rotation_euler.z=(.081 if name in ('hero','guard','civil','doctor') else -.102)
        editable(model,rig,group)
        if person:portrait(name,rig,group)
        print(label,len(group.objects),'parts',flush=True)
    camera=bpy.data.objects.new('陈列机位',bpy.data.cameras.new('陈列机位'))
    camera.data.type='ORTHO'
    camera.data.ortho_scale=7.13
    scene.collection.objects.link(camera)
    camera.location=(-.46,12.,3.08)
    focus=Vector((-.46,0.,1.944))
    camera.rotation_euler=(focus-camera.location).to_track_quat('-Z','Y').to_euler()
    camera.hide_set(True)
    scene.camera=camera
    for name,at,target,span in (
        ('周恪 · 右肩', (2.85,-2.75,3.68),(1.827,0.,3.34),1.18),
        ('许棠 · 实验室',(.01,2.9,3.49),(.638,0.,3.31),1.20),
        ('陈列背面',(.36,-12.,3.13),(-.46,0.,1.944),7.38)):
        detail=bpy.data.objects.new(name,bpy.data.cameras.new(name))
        detail.data.type='ORTHO'
        detail.data.ortho_scale=span
        detail.location=at
        detail.rotation_euler=(Vector(target)-detail.location).to_track_quat('-Z','Y').to_euler()
        scene.collection.objects.link(detail)
        detail.hide_set(True)
    scene.view_settings.view_transform='Standard'
    scene.view_settings.exposure=1.02
    scene.world=bpy.data.worlds.new('Slate')
    scene.world.color=(.052,.067,.087)
    def settings(shade):
        shade.light='STUDIO'
        shade.color_type='VERTEX'
        shade.background_type='WORLD'
        shade.show_shadows=True
        shade.show_cavity=True
        shade.cavity_type='WORLD'
        shade.show_specular_highlight=False
        shade.cavity_ridge_factor=.45
        shade.cavity_valley_factor=.7
    settings(scene.display.shading)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type!='VIEW_3D':continue
            sp=area.spaces.active
            sp.overlay.show_overlays=False
            sp.shading.type='SOLID'
            settings(sp.shading)
            sp.region_3d.view_perspective='ORTHO'
            sp.region_3d.view_rotation=camera.rotation_euler.to_quaternion()
            sp.region_3d.view_location=focus
            sp.region_3d.view_distance=5.88
    # The source preview does not alter any game face mesh.
    note=bpy.data.texts.new("编辑指南")
    note.write('''零点二秒 · 方块角色衣装台

每个角色都有自己的可动骨架和部件。可在右侧列表中打开骨架的眼睛并切到姿态模式。
在网格编辑模式中调整衣服、护具和武器。顶点色层 Pigment 已含离线织物遮蔽。
材质预览按 Surface 编号区分十六种面料与装备。切换摄影机可检查陈列背面、周恪右肩和许棠白衣。
请保留原来的顶点拓扑、分组、绑定及 Surface 等自定义属性。
REF 开头的方头为参考，眼口颜色为中性表情的近似。游戏内头部由 pipeline/face.py 单独生成。
游戏动作由 Godot 脚本运算，编辑器骨架姿态与柜台上的摆放位置不会写回。
从 Blender 导出衣装的方法见 pipeline/operator.md。''')
    bpy.context.preferences.filepaths.save_version=0
    path.parent.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(path.resolve()),compress=True,check_existing=False)

def read_array(mesh,name,width,field='vector'):
    a=np.empty(len(mesh.vertices)*width,np.float32)
    if name=='':mesh.vertices.foreach_get(field,a)
    else:mesh.attributes[name].data.foreach_get(field,a)
    return a.reshape(-1,width)

def export(folder):
    if bpy.context.scene.get(SOURCE_MARKER)!=STAGE_VERSION:
        raise RuntimeError('Only the operator wardrobe stage can be exported.')
    grouped=defaultdict(list)
    for obj in bpy.context.scene.objects:
        if SOURCE_MARKER in obj:grouped[obj[SOURCE_MARKER]].append(obj)
    if set(grouped)!=set(ROLES):raise RuntimeError('Incomplete wardrobe')
    models=[]
    for role in ROLES:
        m=source.Model(role)
        for obj in sorted(grouped[role],key=lambda ob:ob['Island']):
            mesh=obj.data
            if any(poly.loop_total!=3 for poly in mesh.polygons):
                raise ValueError('Keep the triangular topology of '+obj.name)
            i=np.empty(len(mesh.polygons)*3,np.int32)
            mesh.polygons.foreach_get('vertices',i)
            i=i.reshape(-1,3)
            rest=read_array(mesh,'Rest',3)
            matrix=np.asarray(obj.matrix_local)
            v=read_array(mesh,'',3,'co')@matrix[:3,:3].T+matrix[:3,3]
            v=from_blender(v)
            n=read_array(mesh,'BindNormal',3)
            if np.max(abs(v-rest))>1.e-6:
                n=source.unit_rows(from_blender(read_array(mesh,'',3,'normal')@np.linalg.inv(matrix[:3,:3])))
            else:v=rest
            j=read_array(mesh,'BindPair',3)[:,:2]
            c=srgb(read_array(mesh,'Pigment',4,'color')[:,:3])
            tag=read_array(mesh,'Surface',1,'value')
            c=np.column_stack([c,tag/16.])
            m.parts.append((obj.name,v,n,j,c,i));m.v+=len(v);m.f+=len(i)
        models.append(m)
    source.pack(models,folder)

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    cmd=parser.add_mutually_exclusive_group(required=True)
    cmd.add_argument('--make',action='store_true')
    cmd.add_argument('--export',action='store_true')
    parser.add_argument('--output',type=Path)
    opt=parser.parse_args(sys.argv[sys.argv.index('--')+1:])
    if opt.make:make(opt.output or ROOT/'pipeline'/'operator_cast.blend')
    else:export(opt.output or ROOT/'game'/'cast')
