# Re-export shared mesh edits, plus placement changes made in the Kingdom scene.
# Run Blender -b work/Kingdom.blend --python work/export_kingdom.py
from pathlib import Path
import bpy, json, math
root=Path(__file__).resolve().parent
path=root/'layout.json'
lands,roads,items=json.loads(path.read_text('utf-8-sig'))
seen={}
for item in items:
    key=item[0];i=seen.get(key,0);seen[key]=i+1
    instance=key+'_linked'+(('.%03d'%i) if i else '')
    ob=bpy.data.objects.get(instance)
    if not ob:raise ValueError('Missing '+instance+'. Keep linked object names.')
    if max(ob.scale)-min(ob.scale)>.0001 or abs(ob.rotation_euler.x)+abs(ob.rotation_euler.y)>.0001:
        raise ValueError('Only uniform scaling and vertical axis rotation supported on '+instance)
    x,y,z=ob.location
    values=[x,z,-y,ob.scale.x,ob.rotation_euler.z]
    for j,val in enumerate(values):
        if abs(item[j+1]-val)>.00002:item[j+1]=round(val,5)
# Format and normals are identical to the actor exporter.
src=(root/'export_scene.py').read_text('utf-8-sig').replace('scene.bin.gz','kingdom.gz')
exec(src)
path.write_text(json.dumps([lands,roads,items],ensure_ascii=False),encoding='utf-8')
print('Updated',len(items),'placements')

