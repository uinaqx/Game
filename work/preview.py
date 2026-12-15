"""Blender 5.3: bake the exact WebGL part transforms into independent, editable action curves."""
import bpy, json
from math import sin,cos,pi,tau
from mathutils import Matrix,Vector
from pathlib import Path
root=Path(__file__).resolve().parent
frames=json.loads((root/'run-pose.json').read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
with bpy.data.libraries.load(str(root/'AshMoon.blend'),link=False) as (src,dst):
    dst.objects=['hero_'+k for k in frames[0]['parts']]
sc=bpy.context.scene
sc.name='烬月 · 披甲奔跑'
sc.render.fps=60
N=len(frames)
sc.frame_start=1;sc.frame_end=N*4
C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
import numpy as np
def drape(ob):
    me=ob.data
    xyz=np.empty((len(me.vertices),3),np.float32)
    me.vertices.foreach_get('co',xyz.ravel())
    x,y,z=xyz[:,0],xyz[:,2],-xyz[:,1]
    ribbon=np.zeros(len(x),bool)
    for f in me.polygons:
        if f.material_index==8:ribbon[list(f.vertices)]=True
    d=np.clip(np.where(ribbon,(z-.072)/1.05,-y/1.18),0.,1.)
    col=7+7*np.clip(x/(.218+.303*d),-1,1)
    row=d*16
    a=np.minimum(13,col.astype(int));b=np.minimum(15,row.astype(int))
    c=np.where(ribbon,255+(x>0).astype(int)*17+b,b*15+a)
    cells=np.stack([c,c+(~ribbon).astype(int),c+np.where(ribbon,1,15),c+np.where(ribbon,1,16)],axis=1)
    l,m=np.where(ribbon,0,col-a),row-b
    weights=np.stack([(1-l)*(1-m),l*(1-m),(1-l)*m,l*m],axis=1)[:,:,None]
    u=(col-7)/7
    zoff=z-(.065+.298*d+.089*d*d+.025*np.cos(13*u+d)-.053*u*u)
    yoff=y-.021+.486*d-.037*np.sin(6.8*d)
    for j in range(N):
        points=np.array(frames[j]['cloth']).reshape(-1,3)
        grid=points[:255].reshape(17,15,3)
        dy,dx=np.gradient(grid,axis=(0,1))
        normals=np.zeros_like(points)
        normals[:255]=np.cross(dy,dx).reshape(-1,3)
        normals/=np.maximum(.00001,np.linalg.norm(normals,axis=1,keepdims=True))
        mapped=(points[cells]*weights).sum(axis=1)
        sewn=(normals[cells]*weights).sum(axis=1)*zoff[:,None]
        up=np.array(frames[j]['parts']['cape']).reshape(4,4)[:3,1]
        sewn[ribbon]=yoff[ribbon,None]*up[None,:]
        mapped+=sewn
        out=np.ascontiguousarray(mapped[:,[0,2,1]],dtype=np.float32)
        out[:,1]*=-1
        assert np.isfinite(out).all()
        key=ob.shape_key_add(name='Silk %02d'%(j+1))
        key.data.foreach_set('co',out.ravel())
        for r in range(-1,5):
            for offs,val in ((-1,0),(0,1),(1,0)):
                fr=r*N+j+1+offs
                if 0<=fr<=N*4+2:
                    key.value=val;key.keyframe_insert(data_path='value',frame=fr)
        key.value=0
for ob in dst.objects:
    sc.collection.objects.link(ob)
    ob.parent=None;ob.rotation_mode='QUATERNION'
    ob.animation_data_clear()
    name=ob.name[5:]
    if name=='blade':
        for v in ob.data.vertices:
            b=max(0,min(1,(v.co.y-.18)/.18))
            v.co.y+=max(0,v.co.y-.18)*.244;v.co.z*=1+.39*b*b*(3-2*b)
    prev=None
    for j in range(4*N+1):
        data=frames[j%N]['parts'][name]
        m=C@Matrix([data[j:j+4] for j in (0,4,8,12)]).transposed()@C.inverted()
        q=m.to_quaternion()
        if prev is not None and q.dot(prev)<0:q.negate()
        ob.location=m.translation;ob.rotation_quaternion=q;prev=q
        ob.keyframe_insert(data_path='location',frame=j+1)
        ob.keyframe_insert(data_path='rotation_quaternion',frame=j+1)
    if name=='cape':
        ob.shape_key_add(name='Base')
        drape(ob)
sc.frame_set(1)
for j in range(4):
    sc.timeline_markers.new('右脚着地',frame=1+N*j)
    sc.timeline_markers.new('左脚着地',frame=15+N*j)
for screen in bpy.data.screens:
    for a in screen.areas:
        if a.type=='VIEW_3D':
            v=a.spaces.active;v.shading.color_type='VERTEX';v.shading.show_cavity=True
            v.shading.background_type='VIEWPORT';v.shading.background_color=(.055,.068,.089)
            v.overlay.show_overlays=False
            v.region_3d.view_distance=3.9;v.region_3d.view_location=(0,-.141,.91)
            v.region_3d.view_rotation=Vector((-1,.3,-.118)).to_track_quat('-Z','Y')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'RunCycle.blend'),compress=True)
bpy.ops.wm.open_mainfile(filepath=str(root/'RunCycle.blend'))
sc=bpy.context.scene
assert len(sc.objects['hero_cape'].data.shape_keys.key_blocks)==N+1
assert len(sc.objects)==14 and sc.frame_end==116
def pos(n):
    sc.frame_set(n);return sc.objects['hero_footR'].location.copy()
assert (pos(1)-pos(15)).length>.36 and (pos(1)-pos(30)).length<.0001
print('Verified in-place cycle:',len(sc.objects),'parts,',sc.frame_end,'frames')

