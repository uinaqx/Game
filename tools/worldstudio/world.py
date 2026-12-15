"""Build the editable three-sea layout from the very same bytes as the offline game.

    blender -t 1 -b --factory-startup --python-exit-code 1 -P tools/worldstudio/world.py
    blender -t 1 -b outputs/AshenMoon-World.blend --python-exit-code 1 \
        -P tools/worldstudio/world.py -- --verify
"""
import argparse
import gzip
import hashlib
import json
import math
from pathlib import Path
import re
import struct
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(HERE))
from work.build import atlas, geometry
from chart import build_chart

WORLD = '01 · 墨海 · 三海联景'
CHART = '02 · 舆图 · 航线校核'
REGIONS = ['沉钟王国', '沉鲸列岛', '索海旧城']
BASES = {'isle', 'seabed', 'ark'}
LINK = re.compile(r'^(road|inset)(\d+)_(\d+)$')
NAMES = {
    'crystal':'晶簇', 'arcade':'拱廊', 'lantern':'天灯', 'maple':'红枫', 'drape':'幡幔',
    'grave':'石碑', 'monolith':'悬石', 'regalia':'冕座', 'isle':'岛基', 'camp':'余火',
    'shrineGate':'朱门', 'meadow':'草甸', 'fall':'悬瀑', 'buttress':'石柱', 'banner':'旗幡',
    'loft':'楼阁', 'inkPine':'墨松', 'chain':'垂索', 'votive':'供灯', 'belltower':'钟楼',
    'wheel':'时轮', 'keep':'王城', 'treasure':'遗物', 'arch':'石门', 'peak':'远峰',
    'sconce':'桥灯', 'chapel':'小殿', 'rail':'雕栏', 'moonShrine':'月祠', 'bellRock':'钟石',
    'gallery':'画廊', 'redShop':'朱楼', 'harborPost':'系缆桩', 'skyHouse':'高阁', 'fossil':'鲸骨',
    'tideShop':'潮铺', 'riddleBell':'分钟', 'press':'机坊', 'bamboo':'竹', 'lotus':'荷',
    'ark':'鲸背', 'deckTower':'背楼', 'junk':'帆船', 'scroll':'手札', 'seabed':'海床',
    'cenotaph':'碑石', 'iceFan':'冰珊瑚', 'kelp':'海藻', 'redFan':'红珊瑚', 'moonDoor':'月门',
    'stacks':'书架', 'mirrorTable':'镜灯', 'kiln':'窑', 'nacre':'螺钿', 'leviathan':'驮月鲸', 'crane':'纸鹤'
}
MATERIALS = ('青岩', '鎏金', '灯芯', '彩绘', '枫叶', '芦草', '悬瀑', '幔', '纱', '朱幡')
PIGMENT = 'Pigment'
EDITION = 'InkProof'
VERTEX = np.dtype([('pos','<3f4'), ('normal','3i1'), ('pad','u1'), ('rgb','3u1'), ('tag','u1')])
assert VERTEX.itemsize == 20


def game_point(pt):
    return (pt[0], -pt[2], pt[1])


def read_source():
    layout = atlas()
    # Includes the same pier shearing and inlay corrections as both shipping builds.
    raw = gzip.decompress(geometry(layout))
    offset = struct.unpack_from('<I',raw)[0]+4
    header = json.loads(raw[4:offset])
    selected = {p[0] for p in layout[2]} | {'leviathan','crane'}
    streams = {}
    for name,(count,pivot,parent) in header.items():
        if name in selected:
            assert count % 3 == 0 and not parent and not any(pivot)
            streams[name] = np.frombuffer(raw,VERTEX,count,offset)
        offset += count*20
    assert offset == len(raw) and set(streams)==selected
    assert [len(q) for q in layout] == [48,65,4143]
    digest = hashlib.sha256(raw).hexdigest()
    return layout, streams, digest


def group(parent,name,swatch='NONE'):
    collection=bpy.data.collections.new(name)
    collection.color_tag=swatch
    parent.children.link(collection)
    return collection


def element(col,name,data):
    obj=bpy.data.objects.new(name,data)
    col.objects.link(obj)
    return obj


def style(name,kind):
    mat=bpy.data.materials.new(f'{kind:02d} · {name}')
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    bs=nodes.get('Principled BSDF')
    bs.inputs['Roughness'].default_value=.41 if kind==1 else .78
    bs.inputs['Metallic'].default_value=.34 if kind==1 else .0
    swatch=nodes.new('ShaderNodeVertexColor')
    swatch.layer_name=EDITION
    swatch.label='纸墨预览'
    swatch.location=(-345,310)
    raw=nodes.new('ShaderNodeVertexColor')
    raw.layer_name=PIGMENT
    raw.label='原始顶点色'
    raw.location=(-345,40)
    mat.node_tree.links.new(swatch.outputs['Color'],bs.inputs['Base Color'])
    if kind==2:
        mat.node_tree.links.new(swatch.outputs['Color'],bs.inputs['Emission Color'])
        bs.inputs['Emission Strength'].default_value=1.4
    return mat


def palette(data):
    # Workbench has no access to the game's fragment shader. This second
    # attribute preserves the three-value palette; Pigment remains untouched.
    rgb=data['rgb'].astype(np.float32)/255.
    kind=data['tag']
    luminance=(rgb[:,0]*.27+rgb[:,1]*.53+rgb[:,2]*.20)
    def ramp(col1,col2,values):
        a=np.array(col1,dtype=np.float32)
        return a+(np.array(col2,dtype=np.float32)-a)*np.clip(values[:,None],0,1)
    out=rgb.copy()
    for ident in np.unique(kind):
        sel=kind==ident
        q=luminance[sel]
        if ident==0:
            out[sel]=ramp((.055,.097,.154),(.608,.694,.693),(q-.058)*1.89)
        elif ident==1:
            metal=(rgb[sel,0]-rgb[sel,2])>.085
            out[sel]=np.where(metal[:,None],
                   ramp((.38,.149,.072),(1,.819,.411),q*1.37),
                   ramp((.046,.115,.178),(.896,.925,.882),q))
        elif ident==2:
            out[sel]=rgb[sel]*1.27+np.array((.12,.07,.018))
        elif ident==4:
            out[sel]=ramp((.507,.036,.108),(1,.442,.113),(q-.128)*3.52)
        elif ident==5:
            out[sel]=ramp((.102,.283,.298),(.86,.704,.419),(q-.217)*3.)
        elif ident==6:
            out[sel]=ramp((.196,.541,.634),(.726,.899,.812),q)
        elif ident in {7,8,9}:
            out[sel]=ramp((.572,.054,.084),(.95,.274,.098),q)
    return np.clip(out,0,1)


def attribute(mesh,name,colors):
    attr=mesh.color_attributes.new(name=name,type='BYTE_COLOR',domain='CORNER')
    rgb=np.ones((len(colors),4),np.float32)
    rgb[:,:3]=colors
    attr.data.foreach_set('color_srgb',rgb.reshape(-1))
    mesh.color_attributes.active_color_index=len(mesh.color_attributes)-1
    return attr


def weld(p):
    # Weld matching positions while keeping independent UV-like corner colour.
    # Exact duplicate triangles and closed cone tips need independent vertices.
    # Preserve their source corners rather than silently dropping a triangle.
    xyz,index=np.unique(np.ascontiguousarray(p),axis=0,return_inverse=True)
    faces=index.reshape(-1,3)
    order=np.sort(faces,axis=1)
    seen=np.unique(order,axis=0,return_index=True)[1]
    duplicate=np.ones(len(faces),dtype=bool)
    duplicate[seen]=False
    duplicate|=np.any(order[:,1:]==order[:,:-1],axis=1)
    count=int(duplicate.sum())
    if count:
        extra=p.reshape(-1,3,3)[duplicate].reshape(-1,3)
        faces[duplicate]=np.arange(len(xyz),len(xyz)+len(extra)).reshape(-1,3)
        xyz=np.concatenate((xyz,extra))
    return xyz,faces


def mesh_block(name,stream,materials):
    pos=stream['pos'][:,[0,2,1]].copy()
    pos[:,1]*=-1
    assert np.isfinite(pos).all(),name
    verts,faces=weld(pos)
    m=bpy.data.meshes.new(name)
    m.vertices.add(len(verts))
    m.vertices.foreach_set('co',np.ascontiguousarray(verts,dtype=np.float32).ravel())
    m.loops.add(len(stream))
    m.polygons.add(len(faces))
    m.loops.foreach_set('vertex_index',np.ascontiguousarray(faces,dtype=np.int32).ravel())
    m.polygons.foreach_set('loop_start',np.arange(0,len(stream),3,dtype=np.int32))
    m.update(calc_edges=True)
    assert len(m.loops)==len(stream)
    for mat in materials:
        m.materials.append(mat)
    tags=stream['tag'].reshape(-1,3)
    assert np.all(tags==tags[:,:1])
    m.polygons.foreach_set('material_index',tags[:,0].astype(np.int32))
    attribute(m,PIGMENT,stream['rgb']/255.)
    ink=palette(stream)
    if name=='peak':ink=ink*.37+np.array([.39,.463,.471])
    attribute(m,EDITION,ink)
    m['game_id']=name
    m['triangles']=len(faces)
    return m


def linked_layout(scene,layout,blocks):
    lands,edges,items=layout
    group_tags=['COLOR_01','COLOR_04','COLOR_05']
    regions=[group(scene.collection,f'{j+1:02d} · {label}',group_tags[j]) for j,label in enumerate(REGIONS)]
    islands=[group(regions[i//16],f'{i:02d} · {land[4]}') for i,land in enumerate(lands)]
    paths=group(scene.collection,'04 · 六十五座桥梁','COLOR_03')
    connectors=[group(paths,name) for name in ['王国桥梁','列岛廊桥','索海桥梁','跨海通路']]
    remote=group(scene.collection,'05 · 天际远景','COLOR_07')
    representatives={}
    for index,(name,x,y,z,s,yaw,far,rad) in enumerate(items):
        link=LINK.fullmatch(name)
        if link:
            a,b=map(int,link.groups()[1:])
            assert [a,b] in edges
            target=connectors[a//16 if a//16==b//16 else 3]
            title=('桥' if link.group(1)=='road' else '镶线')+f' {a:02d}－{b:02d} · {lands[a][4]} · {lands[b][4]}'
        else:
            i=min(range(len(lands)),key=lambda j:(lands[j][0]-x)**2+(lands[j][2]-z)**2)
            distance=math.hypot(lands[i][0]-x,lands[i][2]-z)
            target=islands[i] if distance<62 else remote
            title=f'{i:02d} · {NAMES[name]} · {index:04d}'
            if name in BASES:
                assert distance<.0001 and lands[i][1]==y and i not in representatives
                title=f'{i:02d} · {lands[i][4]} · {NAMES[name]}'
        obj=element(target,title,blocks[name])
        obj['placement']=index
        obj['game_id']=name
        obj['range_m']=float(far)
        obj['cull_radius_m']=float(rad)
        obj.location=game_point((x,y,z))
        obj.rotation_euler[2]=yaw
        obj.scale=(s,s,s)
        if link:
            obj['route']=[a,b]
        elif name in BASES:
            representatives[i]=obj
            obj['island']=i
            obj['place']=lands[i][4]
            obj['walkable_radius_m']=lands[i][3]
            obj['altitude_m']=y
            obj['links']=[a if b==i else b for a,b in edges if i in (a,b)]
    assert len(representatives)==48
    return representatives


def visitors(scene,blocks):
    # Rigid positions at t=0 using work/inksea.js. Fins and wings are in bind pose.
    t=0.
    col=group(scene.collection,'06 · 动景 · 首帧定位','COLOR_06')
    rx=lambda a:Matrix.Rotation(a,4,'X')
    ry=lambda a:Matrix.Rotation(a,4,'Z')
    rz=lambda a:Matrix.Rotation(-a,4,'Y')
    whale=element(col,'云上 · 驮月鲸',blocks['leviathan'])
    whale.location=game_point((19+12*math.cos(.763),20.4,86))
    whale.rotation_euler=(ry(.25)@rz(-.04)).to_euler()
    whale.scale=(1.12,)*3
    for group_no,(x0,y0,z0,phase) in enumerate([(0,14,110,.11),(-98,32,-53,4),(107,18,-16,1.77),(17,43,-164,.34)]):
        for n in range(9):
            side=-1 if n%2 else 1
            h=math.ceil(n/2)
            a=t*.236+phase-.077*h-.026*math.sin(t+n*1.73)
            xradius=38+h*side*1.091
            zradius=22+h*side*1.321
            x=x0+xradius*math.cos(a)
            z=z0+zradius*math.sin(a)
            y=y0+2.11*math.sin(2*a+.1*n)+.276*h+.381*math.sin(t*2+n)
            bank=-.173-.128*math.sin(t+phase+.87*n)
            yaw=math.atan2(xradius*math.sin(a),-zradius*math.cos(a))
            obj=element(col,f'鹤群 {group_no+1} · {n+1}',blocks['crane'])
            obj.location=game_point((x,y,z))
            obj.rotation_euler=(ry(yaw)@rx(.12*math.cos(2*a))@rz(bank)).to_euler()
            obj.scale=(.794+.163*math.cos(n),)*3


def floor_mesh(style,radius,materials):
    # floorFS draws a procedural disc in game. Model its major rings, courses
    # and inlays here so that the Blender viewport can also show the plaza.
    me=bpy.data.meshes.new(f'地纹 · {style} · {radius}m')
    ink,field,accent=[[(.035,.131,.173),(.288,.447,.491),(.745,.570,.268)],
                      [(.189,.119,.104),(.448,.279,.174),(.952,.732,.347)],
                      [(.045,.163,.186),(.196,.465,.431),(.958,.832,.495)],
                      [(.061,.131,.155),(.302,.362,.403),(.939,.586,.181)],
                      [(.032,.112,.173),(.098,.341,.384),(.468,.863,.82)]][style]
    vertices=[];faces=[];colors=[];types=[]
    def add(points,color,tag=3):
        start=len(vertices)
        vertices.extend(points);faces.append(tuple(range(start,len(vertices))))
        colors.extend([color]*len(points));types.append(tag)
    def ring(r,thickness,z,color,tag=1,pattern=None):
        n=144 if not pattern else 256
        def point(i,u):
            angle=2*math.pi*i/n
            rr=r+u+(pattern(angle) if pattern else 0)
            return (math.cos(angle)*rr,math.sin(angle)*rr,z)
        for i in range(n):
            add((point(i,0),point(i,thickness),point(i+1,thickness),point(i+1,0)),color,tag)
    def bar(x1,y1,x2,y2,d,z,color):
        n=math.hypot(x2-x1,y2-y1)
        a,b=d*(y1-y2)/n,d*(x2-x1)/n
        add([(x1-a,y1-b,z),(x2-a,y2-b,z),(x2+a,y2+b,z),(x1+a,y1+b,z)],color)
    add([(radius*math.cos(i*math.tau/128),radius*math.sin(i*math.tau/128),0) for i in range(128)],field)
    if style==1:
        for j in range(-int(radius/.606),int(radius/.606)+1):
            y=.606*j
            half=math.sqrt(max(radius**2-y*y,0))
            if half>.1:bar(-half,y,half,y,.012,.005,ink)
        for x in [-3.6,3.6]:
            bar(x,-radius+.68,x,radius-.68,.028,.009,accent)
    else:
        for j in range(1,int(radius/.79)+1):
            radius0=j*.79
            ring(radius0,.019,.0035,ink,3)
            sections=int(3.5*j+6)
            for k in range(sections):
                a=math.tau*(k-.417*j)/sections
                rr=min(radius,radius0+.79)
                bar(radius0*math.cos(a),radius0*math.sin(a),rr*math.cos(a),rr*math.sin(a),.009,.005,ink)
    for r in (1.421,3.277,7.494,10.365):
        ring(r,.022,.009,accent)
        ring(r+.114,.018,.009,accent)
    for i in range(48):
        a=i*math.tau/48;c=math.cos(a);s=math.sin(a)
        for r in (3.277,7.494,10.365):
            bar((r-.196)*c,(r-.196)*s,(r+.196)*c,(r+.196)*s,.021,.011,accent)
    if style in {2,4}:
        ring(5.2,.066,.012,accent,1,lambda a:2.46*math.cos(8*a+math.sin(4*a))+.19*math.sin(32*a))
        ring(9.6,.06,.012,accent,1,lambda a:1.55*math.sin(16*a))
    elif style==3:
        ring(7.2,.09,.012,accent,1,lambda a:.86 if math.cos(a*32)<0 else 0)
        ring(8.61,.084,.012,accent)
    else:
        for j in range(12):
            a=math.tau*j/12;c,s=math.cos(a),math.sin(a)
            for v in (-1,1):
                for d in (1.,.5):
                    bar(1.5*c-.718*d*s*v,1.5*s+.718*d*c*v,7.1*c,7.1*s,.013,.011,accent)
    me.from_pydata(vertices,[],faces);me.update()
    for mat in materials:me.materials.append(mat)
    me.polygons.foreach_set('material_index',np.array(types,np.int32))
    attribute(me,EDITION,colors)
    return me


def floors(scene,lands,materials):
    col=group(scene.collection,'07 · 铺地 · 着色器示意','COLOR_02')
    cached={}
    for i,l in enumerate(lands):
        style=4 if i>=32 else 1 if i in (16,18,23,24,28,31) else 2 if i in (25,26,27,29) else 3 if i in (20,21,22,30) else 0
        key=(style,l[3])
        if key not in cached:cached[key]=floor_mesh(*key,materials)
        obj=element(col,f'{i:02d} · 铺地 · {l[4]}',cached[key])
        obj['floor_for']=i
        obj.location=game_point(l)


def moon(scene,materials):
    # Convert the origin view's direction-space ink moon into an editable,
    # distant cut-out, outside the islands. Radii in skyFS are chord lengths.
    col=group(scene.collection,'09 · 朱月 · 出生地天幕','COLOR_01')
    eye=scene.camera.location.copy()
    direction=Vector((-.123,1.,.315)).normalized()
    right=direction.cross(Vector((0,0,1))).normalized()
    up=right.cross(direction).normalized()
    dist=2350.
    verts=[];faces=[];colors=[]
    def face(points,c):
        faces.append(tuple(range(len(verts),len(verts)+len(points))))
        verts.extend(points)
        colors.extend([c]*len(points))
    def xy(x,y,back=0):
        return eye+(dist+back)*(direction+x*right+y*up)
    def arc(a,r,back=0):
        f=math.tan(2*math.asin(r*.5))
        return xy(math.cos(a)*f,math.sin(a)*f,back)
    n=240
    def wave(a):
        return .00072*math.sin(a*18)+.00054*math.sin(a*27)+.00043*math.sin(a*62)
    for i in range(n):
        a=i*math.tau/n;b=(i+1)*math.tau/n
        face((xy(0,0),arc(a,.139+wave(a)),arc(b,.139+wave(b))),(1.,.132,.057))
        for loop in (0,1):
            if loop and math.sin(5*a)+.62*math.sin(11*a)<-.37:continue
            if not loop and math.sin(4*a)<-.93:continue
            def rad(t):
                return (.148+.0017*math.sin(4*t) if not loop else .159-.002*math.sin(2*t))+wave(t)*.54
            width=.00245+.0014*math.sin(3*a+.2) if not loop else .0018
            ra,rb=rad(a),rad(b)
            face((arc(a,ra),arc(a,ra+width),arc(b,rb+width),arc(b,rb)),(.958,.206,.116))
    # Broken ivory cloud streaks, each with a tapered edge.
    for i,(x,y,half,dy) in enumerate([(-.109,.077,.071,.003),(-.187,.053,.191,.0041),
                       (.132,.023,.109,.005),(.14,.014,.063,.0019),(.19,.08,.168,.0022)]):
        for j in range(30):
            def stroke(v,s):
                lift=.002*math.sin(v*4.2+i)+.00063*math.sin(v*34.98)
                return xy(x+v*half,y+lift+s*dy*(1-v*v),-16)
            a,b=j/15-1,(j+1)/15-1
            face((stroke(a,-1),stroke(b,-1),stroke(b,1),stroke(a,1)),(.99,.954,.824))
    mesh=bpy.data.meshes.new('天幕 · 朱月')
    mesh.from_pydata(verts,[],faces);mesh.update()
    mesh.materials.append(materials[3])
    attribute(mesh,EDITION,colors)
    obj=element(col,'朱月 · 天空方向参考',mesh)
    obj['note']='原点镜头的天空投影，仅为着色器参考。'


def fit_overview(scene,views):
    # Compose each orthographic view from scene bounds. Ignore the sky cut-out.
    bpy.context.view_layer.update()
    corners=[o.matrix_world @ Vector(a) for o in scene.objects if 'placement' in o for a in o.bound_box]
    for obj in views:
        inverse=obj.matrix_world.inverted()
        xy=np.array([tuple(inverse @ p) for p in corners])[:,:2]
        lo=xy.min(axis=0);hi=xy.max(axis=0)
        dx,dy=(hi+lo)*.5
        width,height=hi-lo
        obj.location+=obj.matrix_world.to_quaternion() @ Vector((dx,dy,0))
        obj.data.ortho_scale=max(width,height*16/9)*1.054


def camera_setup(scene,lands):
    cams=group(scene.collection,'08 · 机位与光线','COLOR_08')
    def camera(name,eye,target,length,ortho=False):
        cam=bpy.data.cameras.new(name)
        cam.clip_end=3600
        cam.clip_start=.05
        if ortho:cam.type='ORTHO';cam.ortho_scale=length
        else:cam.lens=length
        obj=element(cams,name,cam)
        obj.location=game_point(eye)
        obj.rotation_euler=(Vector(game_point(target))-obj.location).to_track_quat('-Z','Y').to_euler()
        obj.data.passepartout_alpha=1.
        return obj
    x,y,z=lands[0][:3];pitch=-.043
    eye=(x+.62,y+1.85-math.sin(pitch)*4.27,z+6.4+4.27)
    point=(eye[0],eye[1]+math.tan(pitch)*20,eye[2]-20)
    views=[
        camera('01 · 落日岬 · 出生视点',eye,point,36/(2*.595*16/9)),
        camera('02 · 王国 · 北望朱门',(10,29,183),(0,14,78),32),
        camera('03 · 鲸背长街 · 列岛',(76,98,554),(0,53,460),32),
        camera('04 · 潜书楼 · 索海',(583,7,70),(530,-16,10),32),
        camera('05 · 三海联景 · 轴测',(838,1220,972),(220,-12,72),1510,True),
        camera('06 · 北上 · 平面核对',(273,1600,87),(273,0,87),1410,True)
    ]
    fit_overview(scene,views[-2:])
    for n,obj in enumerate(views,1):
        marker=scene.timeline_markers.new(obj.name,frame=n)
        marker.camera=obj
    scene.frame_start=1;scene.frame_end=len(views);scene.camera=views[0]
    sun=bpy.data.lights.new('斜阳','SUN');sun.energy=3.2;sun.angle=.14;sun.color=(1,.879,.683)
    light=element(cams,'斜阳',sun);light.location=(-60,120,135)
    light.rotation_euler=Vector((.6,.43,-.79)).to_track_quat('-Z','Y').to_euler()


def setup(scene):
    scene.world=bpy.data.worlds.new('墨海 · 米白纸底')
    scene.world.color=(.86,.768,.567)
    scene.render.engine='BLENDER_WORKBENCH'
    scene.render.resolution_x=1920;scene.render.resolution_y=1080
    scene.render.resolution_percentage=100
    scene.unit_settings.system='METRIC'
    scene.display.render_aa='FXAA'
    scene.view_settings.view_transform='Standard'
    def shade(s):
        s.light='STUDIO';s.studio_light='paint.sl';s.color_type='VERTEX'
        s.show_shadows=False
        s.show_specular_highlight=False
        s.show_object_outline=True
        s.object_outline_color=(.018,.036,.063)
        s.show_cavity=True;s.cavity_type='SCREEN';s.curvature_ridge_factor=.47;s.curvature_valley_factor=.73
    shade(scene.display.shading)
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type!='VIEW_3D':continue
            a=area.spaces.active
            a.shading.type='SOLID';shade(a.shading)
            a.shading.background_type='WORLD'
            a.clip_start=.055;a.clip_end=3600
            a.overlay.show_overlays=False
            if screen==bpy.context.screen:
                a.region_3d.view_perspective='CAMERA';a.region_3d.view_camera_zoom=5


def build(save_to):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.name=WORLD
    layout,streams,digest=read_source()
    scene['geometry_sha256']=digest
    scene['static_instances']=len(layout[2])
    scene['road_count']=len(layout[1])
    scene['land_count']=len(layout[0])
    print('Reading',len(streams),'mesh streams',flush=True)
    mats=[style(label,n) for n,label in enumerate(MATERIALS)]
    blocks={name:mesh_block(name,arr,mats) for name,arr in streams.items()}
    print('Encoded',len(blocks),'linked data blocks',flush=True)
    linked_layout(scene,layout,blocks)
    visitors(scene,blocks)
    floors(scene,layout[0],mats)
    camera_setup(scene,layout[0])
    moon(scene,mats)
    setup(scene)
    build_chart(CHART,layout,ROOT)
    scene.frame_set(1)
    bpy.context.view_layer.update()
    for path,label in ((HERE/'README.md','00 · 工作台说明'),(ROOT/'work/fonts/Brush.LICENSE','OFL · Ma Shan Zheng'),(ROOT/'work/fonts/Song.LICENSE','OFL · Noto CJK')):
        note=bpy.data.texts.new(label);note.write(path.read_text('utf-8-sig'))
    bpy.context.preferences.filepaths.save_version=0
    save_to.parent.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(save_to),compress=True)
    print('Saved',save_to,save_to.stat().st_size,'bytes',flush=True)


def verify():
    scene=bpy.data.scenes[WORLD]
    sheet=bpy.data.scenes[CHART]
    layout,streams,digest=read_source()
    lands,edges,props=layout
    assert scene['geometry_sha256']==digest
    items={o['placement']:o for o in scene.objects if 'placement' in o}
    assert len(items)==len(props)==4143
    meshes={}
    for i,(name,x,y,z,s,a,far,radius) in enumerate(props):
        obj=items[i]
        assert name==obj['game_id']==obj.data['game_id']
        assert meshes.setdefault(name,obj.data)==obj.data
        # Deliberately independent of the conversion helpers above.
        matrix=np.array([[s*math.cos(a),-s*math.sin(a),0,x],[s*math.sin(a),s*math.cos(a),0,-z],[0,0,s,y],[0,0,0,1]])
        assert np.allclose(np.array(obj.matrix_world),matrix,rtol=1.e-5,atol=.0001),obj.name
    for collection in (scene, sheet):
        for obj in collection.objects:
            assert np.isfinite(np.array(obj.matrix_world)).all(),obj.name
    for mesh in bpy.data.meshes:
        p=np.empty(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get('co',p)
        assert np.isfinite(p).all(),mesh.name
        if not mesh.get('game_id'):continue
        arr=streams[mesh['game_id']]
        index=np.empty(len(mesh.loops),np.int32);mesh.loops.foreach_get('vertex_index',index)
        assert len(index)==len(arr)==len(mesh.polygons)*3
        xyz=p.reshape(-1,3)[index][:,[0,2,1]];xyz[:,2]*=-1
        assert np.array_equal(xyz,arr['pos']),mesh.name
        tag=np.empty(len(mesh.polygons),np.int32);mesh.polygons.foreach_get('material_index',tag)
        assert np.array_equal(tag,arr['tag'][::3]),mesh.name
        colors=np.empty(4*len(index),np.float32)
        mesh.color_attributes[PIGMENT].data.foreach_get('color_srgb',colors)
        assert np.array_equal(np.rint(255*colors.reshape(-1,4)[:,:3]).astype(np.uint8),arr['rgb']),mesh.name
    bases={o['island']:o for o in items.values() if 'island' in o}
    floors={o['floor_for']:o for o in scene.objects if 'floor_for' in o}
    nodes={o['atlas_index']:o for o in sheet.objects if 'atlas_index' in o}
    assert set(bases)==set(floors)==set(nodes)==set(range(len(lands)))
    for i,(x,y,z,radius,title,*_) in enumerate(lands):
        assert bases[i]['place']==title and bases[i]['walkable_radius_m']==radius
        assert all(np.allclose(q.location,(x,-z,y)) for q in (bases[i],floors[i]))
        assert np.allclose(nodes[i].location[:2],(x,-z))
    roads={tuple(o['route']):o for o in items.values() if o['game_id'].startswith('road')}
    assert sorted(roads)==sorted(map(tuple,edges))==sorted(tuple(o['atlas_route']) for o in sheet.objects if 'atlas_route' in o)
    for (a,b),ob in roads.items():
        p=np.empty(3*len(ob.data.vertices),np.float32);ob.data.vertices.foreach_get('co',p)
        x,y,z=p.reshape(-1,3).T
        start,end=lands[a],lands[b]
        d=math.hypot(end[0]-start[0],end[2]-start[2])
        u,v=(end[0]-start[0])/d,(end[2]-start[2])/d
        station=(x-start[0])*u+(-y-start[2])*v
        across=(-y-start[2])*u-(x-start[0])*v
        for height,edge in [(start[1],start[3]-.82),(end[1],d-end[3]+.82)]:
            ok=(np.abs(station-edge)<.19)&(np.abs(z-height)<.126)&(np.abs(across)<4.4)
            assert ok.any(),(ob.name,height,edge)
    assert len([o for o in scene.objects if o.type=='CAMERA'])==6
    assert sorted(mark.frame for mark in scene.timeline_markers)==list(range(1,7))
    assert all(mark.camera and mark.camera.type=='CAMERA' for mark in scene.timeline_markers)
    assert scene.camera.name.startswith('01') and sheet.camera.data.type=='ORTHO'
    assert all(o.data.color_attributes.get(EDITION) for o in sheet.objects if o.type=='MESH')
    labels=[o.data.body for o in sheet.objects if o.type=='FONT']
    assert all(land[4] in labels and f'{i:02d}' in labels for i,land in enumerate(lands))
    assert len(labels)==len(bpy.data.collections['图纸 · 题字轮廓 · 视图用'].objects)
    fonts={o.data.font for o in sheet.objects if o.type=='FONT'}
    assert len(fonts)==2 and all(f.packed_file and f.packed_file.size>10000 for f in fonts)
    result=dict(instances=len(items),templates=len(meshes),static_triangles=sum(len(m.polygons) for m in meshes.values()),
        placed_triangles=sum(len(o.data.polygons) for o in items.values()),islands=len(bases),links=len(roads),
        streams=len(streams),world_objects=len(scene.objects),atlas_objects=len(sheet.objects),source_hash=digest)
    print('VERIFIED',json.dumps(result,ensure_ascii=False),flush=True)


def main():
    options=argparse.ArgumentParser()
    options.add_argument('--verify',action='store_true')
    options.add_argument('--output',type=Path,default=ROOT/'outputs/AshenMoon-World.blend')
    args=options.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    if args.verify:verify()
    else:build(args.output.resolve())


if __name__=='__main__':main()
