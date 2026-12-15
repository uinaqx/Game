"""Load the four sculpture meshes created by Blender Bridge. Regenerate their game data."""
from pathlib import Path
import bpy,struct,json,gzip
root=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(root/'Skywhale.blend'))
names=['leviathan','moonShrine','shrineGate','bellRock']
assert all(bpy.data.objects.get(n) is not None and bpy.data.objects[n].type=='MESH' for n in names)
head={n:[0,[0,0,0],''] for n in names}
src=(root/'export_scene.py').read_text('utf-8-sig')
out=root/'myth.gz'
import numpy as np
exec(src[src.index('chunks=[]'):])

