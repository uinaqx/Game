"""Make the separate Bridge scene into the active Blender workspace, without touching the user's session."""
from pathlib import Path
import bpy,tempfile,shutil
root=Path(__file__).resolve().parent
dest=root/'Skywhale.blend'
bpy.ops.wm.read_factory_settings(use_empty=True)
empty=bpy.context.scene
with tempfile.TemporaryDirectory(dir=root) as work:
    src=Path(work)/'model.blend'
    shutil.copyfile(dest,src)
    with bpy.data.libraries.load(str(src),link=False) as (source,target):
        target.scenes=[x for x in source.scenes if x.startswith('墨海')]
sc=target.scenes[0]
assert len(sc.objects)==5 and sc.camera
bpy.context.window.scene=sc
bpy.data.scenes.remove(empty)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        sp=area.spaces.active
        sp.shading.type='SOLID';sp.shading.color_type='VERTEX';sp.shading.light='STUDIO'
        sp.overlay.show_overlays=False
        sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=8
sc.camera.data.ortho_scale=78
sc.camera.location.z-=7
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
bpy.ops.wm.open_mainfile(filepath=str(dest))
assert bpy.context.scene.name.startswith("墨海")
print('Active scene',bpy.context.scene.name,'objects:',len(bpy.context.scene.objects))
