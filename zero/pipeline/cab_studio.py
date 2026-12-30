"""Export the three static Godot sets to Blender, or take geometry edits back.

python pipeline/cab_studio.py --make
python pipeline/cab_studio.py --apply

The animation rigs, lettering, atmospheric materials and shot logic stay in
Godot. This tool is for editing the named physical pieces of the film sets.
"""
from pathlib import Path
import argparse
import base64
import json
import math
import os
import subprocess
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
SCENES = {'wake': '01  指挥舱', 'home': '02  公寓', 'title': '03  码头'}
NAMES = ('灰漆', '拉丝金属', '软材', '发光件')
SWATCH = 'Set tint'
VERSION = 2
CAMERAS = {
    'wake': [
        ('席位', (-.474, 1.364, -2.32), (.086, .96, .01), 46),
        ('顶灯', (.001, 1.261, -.308), (.042, 2.40, -.307), 55),
        ('指挥台', (-.924, 1.496, -.084), (1.62, 1.352, .552), 52),
    ],
    'home': [
        ('空椅', (-.624, 1.144, -1.954), (.135, 1.019, -.01), 36),
        ('厨房', (-2.321, 1.233, -.92), (1., 1.05, -.837), 34),
        ('窗边', (-1.624, 1.614, -2.561), (.0, 1.041, -.489), 41),
    ],
    'title': [
        ('雨棚', (.348, 1.516, -1.432), (.079, 1.678, 2.508), 26),
        ('装卸线', (1.416, 2.135, -4.384), (.042, 1.028, 3.004), 46),
    ],
}


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    choose = ap.add_mutually_exclusive_group(required=True)
    choose.add_argument('--make', action='store_true', help='rebuild the editable .blend from the Godot set generators')
    choose.add_argument('--apply', action='store_true', help='replace the three game mesh libraries with edits from the .blend')
    ap.add_argument('--blend', type=Path, default=ROOT/'pipeline'/'cab_studio.blend')
    opts = ap.parse_args()
    path = opts.blend.resolve()
    bridge = [os.getenv('GODOT', 'godot'), '--headless', '--path', str(ROOT/'game'),
              '--script', '../pipeline/cab_edit.gd', '--']
    blender = [os.getenv('BLENDER', 'blender'), '-b', '--factory-startup', '--disable-autoexec', '-t', '1',
               '--python-exit-code', '1']
    with TemporaryDirectory(prefix='.cab_exchange_', dir=ROOT) as d:
        tmp = Path(d)/'geometry.json'
        command = blender + ([] if opts.make else [str(path)])
        command.extend(['--python', str(Path(__file__).resolve()), '--', 'make' if opts.make else 'apply', str(path), str(tmp)])
        if opts.make:
            subprocess.run(bridge + ['dump', str(tmp)], check=True)
        subprocess.run(command, check=True)
        if opts.apply:
            subprocess.run(bridge + ['install', str(tmp)], check=True)


if __name__ == '__main__' and '--' not in sys.argv:
    main()
    sys.exit(0)

# The functions below run in Blender's own Python environment.
import bpy
import numpy as np
from mathutils import Vector


def to_edit(points):
    return np.column_stack([points[:, 0], -points[:, 2], points[:, 1]])


def to_game(points):
    return np.column_stack([points[:, 0], points[:, 2], -points[:, 1]])


def linear(a):
    a = np.clip(np.asarray(a), 0., 1.)
    return np.where(a < .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)


def co(v):
    return Vector((v[0], -v[2], v[1]))


def material(i):
    m = bpy.data.materials.new('ZPT  /  '+NAMES[i])
    m['finish'] = i
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    nodes.clear()
    source = nodes.new('ShaderNodeVertexColor')
    source.layer_name = SWATCH
    source.location = (-290, 60)
    if i == 3:
        core = nodes.new('ShaderNodeEmission')
        links.new(source.outputs[0], core.inputs[0])
        core.inputs[1].default_value = 1.43
    else:
        core = nodes.new('ShaderNodeBsdfPrincipled')
        links.new(source.outputs[0], core.inputs['Base Color'])
        core.inputs['Metallic'].default_value = (.06, .52, .01)[i]
        core.inputs['Roughness'].default_value = (.68, .35, .91)[i]
    output = nodes.new('ShaderNodeOutputMaterial')
    output.location = (310, 60)
    links.new(core.outputs[0], output.inputs[0])
    return m


def decode(data):
    for i, v, n, c, k in data:
        def unpack(s, width):
            return np.frombuffer(base64.b64decode(s), '<f4').reshape((-1, width))
        yield i, to_edit(unpack(v, 3)), to_edit(unpack(n, 3)), unpack(c, 4), np.frombuffer(base64.b64decode(k), '<i4')


def authored_polygons(k):
    # Retain the quads of the original spun rings and flat sheets. The two
    # triangles of each quad have a unique four-index run in the Godot mesh.
    i = 0
    while i < len(k):
        a,b,c = map(int, k[i:i+3])
        if i+5 < len(k) and a == k[i+3]:
            if b == a+1 and c == a+2 and k[i+4] == c and k[i+5] == a+3:
                yield [a,a+3,c,b]
                i += 6
                continue
            if b == a+2 and c == a+1 and k[i+5] == b and k[i+4] == a+3:
                yield [a,c,b,a+3]
                i += 6
                continue
        yield [a,c,b]
        i += 3


def make_props(folder, data, finishes):
    sheets = list(decode(data['surfaces']))
    folder['group'] = int(data['index'])
    folder['batch'] = data['batch']
    cuts = data['parts']
    for (name, start), (_, end) in zip(cuts, cuts[1:]):
        coords, faces, normals, colors, slots = [], [], [], [], []
        for i, v, n, c, indices in sheets:
            ix = indices[start[i]:end[i]]
            if not ix.size:
                continue
            for poly in authored_polygons(ix):
                slots.append(i)
                faces.append(len(poly))
                coords.extend(v[poly])
                normals.extend(n[poly])
                colors.extend(c[poly])
        if not coords:
            continue
        points, unique, where = np.unique(np.round(np.asarray(coords), 6), axis=0, return_index=True, return_inverse=True)
        points = np.asarray(coords)[unique]
        where = where.reshape(-1)
        center = (np.amin(points,axis=0)+np.amax(points,axis=0))*.5
        geometry = bpy.data.meshes.new(name)
        geometry.from_pydata(points-center, [], np.split(where, np.cumsum(faces)[:-1]))
        assert len(geometry.loops)==len(normals)
        for m in finishes:
            geometry.materials.append(m)
        for face, slot in zip(geometry.polygons, slots):
            face.material_index = slot
            face.use_smooth = True
        tint = geometry.color_attributes.new(name=SWATCH, type='BYTE_COLOR', domain='CORNER')
        tint.data.foreach_set('color_srgb', np.asarray(colors, dtype=np.float32).reshape(-1))
        geometry.color_attributes.active_color = tint
        geometry.normals_split_custom_set(np.asarray(normals).tolist())
        geometry.update()
        ob = bpy.data.objects.new(name, geometry)
        ob.location = center
        ob['group'] = int(data['index'])
        folder.objects.link(ob)


def displays(folder, panels):
    """Packed preview planes. The animated faces stay in the engine."""
    if not panels:
        return
    image = bpy.data.images.load(str(ROOT/'game'/'shots'/'cab_instruments.webp'))
    image.pack()
    image.filepath = '//../game/shots/cab_instruments.webp'
    plate = bpy.data.materials.new('ZPT  /  监测与路线')
    plate.use_nodes = True
    nodes, links = plate.node_tree.nodes, plate.node_tree.links
    nodes.clear()
    graphic = nodes.new('ShaderNodeTexImage')
    graphic.image = image
    graphic.location = (-390, 45)
    light = nodes.new('ShaderNodeEmission')
    light.inputs[1].default_value = 1.45
    sink = nodes.new('ShaderNodeOutputMaterial')
    sink.location = (240, 0)
    links.new(graphic.outputs['Color'], light.inputs['Color'])
    links.new(light.outputs[0], sink.inputs['Surface'])
    for name, center, u, v in panels:
        above = name=='Recording'
        mesh = bpy.data.meshes.new('心电屏 · 预览' if above else '路线图 · 预览')
        x, y = co(u), co(v)
        mesh.from_pydata([-x-y, x-y, x+y, -x+y], [], [[0, 1, 2, 3]])
        mesh.materials.append(plate)
        uv = mesh.uv_layers.new()
        lo = .5 if above else .0
        for i, pair in enumerate([(0,lo), (1,lo), (1,lo+.5), (0,lo+.5)]):
            uv.data[i].uv = pair
        color = mesh.color_attributes.new(name=SWATCH, type='BYTE_COLOR', domain='CORNER')
        for datum in color.data:
            datum.color_srgb = (.05, .14, .17, 1.)
        mesh.update()
        ob = bpy.data.objects.new(mesh.name, mesh)
        ob.location = co(center)
        ob['guide'] = name
        ob.hide_select = True
        folder.objects.link(ob)


def setup_scene(scene, tag, data):
    scene.name = SCENES[tag]
    scene['set_id'] = tag
    scene['schema'] = VERSION
    scene.unit_settings.system='METRIC'
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 80
    scene.cycles.use_denoising = False
    scene.render.resolution_x, scene.render.resolution_y = 1600, 900
    scene.render.resolution_percentage = 100
    scene.render.fps = 30
    scene.view_settings.view_transform = 'AgX'
    scene.view_settings.exposure = .82 if tag=='wake' else .58
    scene.render.filepath = '//frames/'+tag+'_'
    world = bpy.data.worlds.new('环境光 · '+scene.name)
    world.use_nodes = True
    back = world.node_tree.nodes.get('Background')
    back.inputs[0].default_value = tuple(linear(data['sky']))+(1.,)
    back.inputs[1].default_value = 1.14 if tag=='title' else 1.53
    scene.world = world
    def section(name):
        collection = bpy.data.collections.new(name)
        scene.collection.children.link(collection)
        return collection
    for layer in data['layers']:
        make_props(section(layer['batch']), layer, FINISHES)
    guide = section('机位与照明 · '+scene.name)
    displays(guide, data['panels'])
    for i, (kind, position, direction, color, strength, angle) in enumerate(data['lights']):
        light = bpy.data.lights.new(('投射' if kind=='SPOT' else '实光')+str(i+1), kind)
        light.color = linear(color)
        light.energy = strength * (48. if kind=='SPOT' else 21.)
        light.shadow_soft_size = .13 if kind=='SPOT' else .065
        if angle:
            light.spot_size = min(math.radians(2*angle), math.pi)
            light.spot_blend = .66
        ob = bpy.data.objects.new(light.name,light)
        guide.objects.link(ob)
        ob.location = co(position)
        ob.rotation_euler = co(direction).to_track_quat('-Z','Y').to_euler()
    for i,(name,position,aim,fov) in enumerate(CAMERAS[tag]):
        cam = bpy.data.cameras.new(name)
        cam.sensor_fit = 'VERTICAL'
        cam.sensor_height = 24.
        cam.lens = 12./math.tan(math.radians(fov*.5))
        cam.clip_start = .014
        cam.display_size = .184
        ob = bpy.data.objects.new(name,cam)
        guide.objects.link(ob)
        ob.location = co(position)
        ob.rotation_euler = (co(aim)-ob.location).to_track_quat('-Z','Y').to_euler()
        if not i:
            scene.camera = ob


def make(path, src):
    global FINISHES
    docs = json.loads(src.read_text(encoding='utf8'))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    FINISHES=[material(i) for i in range(4)]
    for i,tag in enumerate(SCENES):
        setup_scene(bpy.context.scene if not i else bpy.data.scenes.new(tag),tag,docs[tag])
    for screen in bpy.data.screens:
        for a in screen.areas:
            for space in a.spaces:
                if space.type=='FILE_BROWSER' and space.params:
                    space.params.directory=b'//'
            if a.type!='VIEW_3D':
                continue
            view=a.spaces.active
            view.shading.type='SOLID'
            view.shading.color_type='VERTEX'
            view.shading.show_cavity=True
            view.shading.show_shadows=True
            view.shading.curvature_ridge_factor=1.37
            view.shading.light='STUDIO'
            view.overlay.show_overlays=False
            view.region_3d.view_perspective='CAMERA'
            view.region_3d.view_camera_zoom=12.
            view.clip_start=.01
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.view_layer.update()
    readme=bpy.data.texts.new('布景说明')
    readme.write('零点二秒 · 片场\n\n右上角的场景菜单可以切换指挥舱、公寓与码头。零件按用途和空间分组。\n'
                 '布景使用顶点颜色 Set tint，保留各个网格的 group 属性和四个材质槽。\n'
                 '仪表屏为内嵌预览，回写时灯光、摄像机、人物、屏显及动态效果以 Godot 中的设置为准。\n'
                 '详见工程中的 pipeline/cab_models.md。\n')
    assert not bpy.utils.blend_paths(), 'Unexpected linked assets'
    count = sum(1 for ob in bpy.data.objects if ob.type=='MESH' and 'group' in ob)
    print('Sets',len(bpy.data.scenes),'editable pieces',count,
          'lights',len(bpy.data.lights),'cameras',len(bpy.data.cameras),
          'polygon count',sum(len(m.polygons) for m in bpy.data.meshes))
    bpy.ops.wm.save_as_mainfile(filepath=str(path), compress=True)


def encode(a, kind='<f4'):
    return base64.b64encode(np.asarray(a,kind).tobytes()).decode('ascii')


def install(path):
    docs={}
    for scene in bpy.data.scenes:
        tag=scene.get('set_id')
        if tag not in SCENES:continue
        assert scene.get('schema')==VERSION and tag not in docs
        layers=sorted((int(c['group']),c['batch']) for c in scene.collection.children if 'group' in c)
        if not layers or [i for i,n in layers]!=list(range(len(layers))):
            raise ValueError('Incomplete set collections '+scene.name)
        grouped={i:{j:[] for j in range(4)} for i,n in layers}
        bpy.context.window.scene=scene
        deps=bpy.context.evaluated_depsgraph_get()
        for ob in scene.objects:
            if ob.type!='MESH' or 'group' not in ob:continue
            obj=ob.evaluated_get(deps)
            mat=obj.matrix_world
            geo=obj.to_mesh(preserve_all_data_layers=True,depsgraph=deps)
            try:
                geo.calc_loop_triangles()
                n=len(geo.loop_triangles)
                if not n:continue
                vertex=np.empty(len(geo.vertices)*3,np.float32)
                geo.vertices.foreach_get('co',vertex)
                loops=np.empty(n*3,np.int32)
                slots=np.empty(n,np.int32)
                geo.loop_triangles.foreach_get('loops',loops)
                geo.loop_triangles.foreach_get('material_index',slots)
                if mat.to_3x3().determinant()>0:
                    loops=loops.reshape((-1,3))[:,[0,2,1]].reshape(-1)
                ids=np.empty(len(geo.loops),np.int32)
                geo.loops.foreach_get('vertex_index',ids)
                norm=np.empty(len(geo.loops)*3,np.float32)
                geo.corner_normals.foreach_get('vector',norm)
                points=vertex.reshape((-1,3)) @ np.asarray(mat.to_3x3()).T + np.asarray(mat.translation)
                nrm=norm.reshape((-1,3)) @ np.asarray(mat.to_3x3().inverted())
                nrm/=np.maximum(1e-9,np.linalg.norm(nrm,axis=1)[:,None])
                color=geo.color_attributes.get(SWATCH)
                if color is None or color.domain!='CORNER':raise ValueError('Missing Set tint corners on '+ob.name)
                tint=np.empty(len(geo.loops)*4,np.float32)
                color.data.foreach_get('color_srgb',tint)
                xyz=to_game(points[ids[loops]])
                surface=np.column_stack((xyz,to_game(nrm[loops]),tint.reshape((-1,4))[loops]))
                if not np.isfinite(surface).all():
                    raise ValueError('Nonfinite mesh attribute '+ob.name)
                for slot in np.unique(slots):
                    finish=int(geo.materials[slot]['finish'])
                    grouped[int(ob['group'])][finish].append(surface[np.repeat(slots==slot,3)])
            finally:
                obj.to_mesh_clear()
        docs[tag]=[]
        for i,name in layers:
            surfaces=[]
            for j,chunks in grouped[i].items():
                if not chunks:continue
                rows,idx=np.unique(np.vstack(chunks).astype(np.float32),axis=0,return_inverse=True)
                surfaces.append([j,encode(rows[:,:3]),encode(rows[:,3:6]),encode(rows[:,6:]),encode(idx,'<i4')])
            if not surfaces:raise ValueError('Empty batch '+name)
            docs[tag].append(dict(index=i,batch=name,surfaces=surfaces))
    assert set(SCENES)==set(docs)
    path.write_text(json.dumps(docs),encoding='utf8')


if __name__ == '__main__':
    operation,file,transfer=sys.argv[sys.argv.index('--')+1:]
    if operation=='make':
        make(Path(file),Path(transfer))
    else:
        install(Path(transfer))
