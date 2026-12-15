"""Export the existing game objects after editing and saving AshMoon.blend or Bestiary.blend."""
import struct, gzip, json, sys
from pathlib import Path
import bpy
import numpy as np
root=Path(__file__).resolve().parent
out=root/('beasts.gz' if 'hart_body' in bpy.data.objects else 'scene.bin.gz')
with gzip.open(out,'rb') as f:
    head=json.loads(f.read(struct.unpack('<I',f.read(4))[0]))
chunks=[]
for name,entry in head.items():
    ob=bpy.data.objects[name]
    me=ob.data
    me.calc_loop_triangles()
    n=len(me.loop_triangles)
    assert n>0,name
    vertices=np.empty((len(me.vertices),3),np.float32)
    normals=np.empty((n,3),np.float32)
    idx=np.empty((n,3),np.int32)
    loops=np.empty((n,3),np.int32)
    materials=np.empty(n,np.int32)
    me.vertices.foreach_get('co',vertices.ravel())
    me.loop_triangles.foreach_get('normal',normals.ravel())
    me.loop_triangles.foreach_get('vertices',idx.ravel())
    me.loop_triangles.foreach_get('loops',loops.ravel())
    me.loop_triangles.foreach_get('material_index',materials)
    colors=me.color_attributes['Pigment']
    assert colors.domain=='CORNER',name
    arr=np.zeros((len(colors.data),4),np.float32)
    colors.data.foreach_get('color_srgb',arr.ravel())
    p=vertices[idx.ravel()][:,[0,2,1]]
    p[:,2]*=-1
    normals=normals[:,[0,2,1]]
    normals[:,2]*=-1
    data=np.zeros((3*n,20),np.uint8)
    data[:,:12]=np.ascontiguousarray(p).view(np.uint8)
    data[:,12:15]=np.repeat((normals*127).astype(np.int8),3,axis=0)
    data[:,16:19]=np.clip(np.rint(255*arr[loops.ravel(),:3]),0,255).astype(np.uint8)
    data[:,19]=np.repeat(materials.astype(np.uint8),3)
    chunks.append(data.tobytes())
    entry[0]=3*n
payload=json.dumps(head).encode()
temp=out.with_suffix('.tmp')
with gzip.open(temp,'wb',compresslevel=6) as f:
    f.write(struct.pack('<I',len(payload)))
    f.write(payload)
    for chunk in chunks:f.write(chunk)
temp.replace(out)
print('Exported',len(head),'parts,',sum(v[0] for v in head.values())//3,'triangles.')

