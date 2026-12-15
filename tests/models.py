"""Inspect the editable art without saving or executing any embedded scripts.
Use Blender 5.3.1 (or its bpy wheel under Python 3.13) to read all 13 source files.
"""
from pathlib import Path
import argparse
import gzip
import json
import math
import struct
import sys

import bpy
import numpy as np

ART = Path(__file__).resolve().parents[1]/'work'
NAMES = {'AshMoon':'scene.bin','Bestiary':'beasts','Kingdom':'kingdom','Skywhale':'myth'}
FILES = list(NAMES) + ['South','Couriers','Course','Citizens','FieldGuide','Keepsakes','Undertow','Guardians','RunCycle']


def check(ok, label):
    if not ok:
        raise ValueError(label)


def inspect(stem):
    p=ART/(stem+'.blend')
    result=bpy.ops.wm.open_mainfile(filepath=str(p),load_ui=False,use_scripts=False)
    check('FINISHED' in result,'Cannot load '+p.name)
    data=bpy.data
    check(not data.libraries,'Linked objects require other files in '+p.name)
    check(all(math.isfinite(x) for ob in data.objects for v in ob.matrix_world for x in v),'Placement '+p.name)
    # An appended ID's weak library marker is not a link and needs no file.
    weak=set()
    for kind in dir(data):
        records=getattr(data,kind)
        if not isinstance(records,bpy.types.bpy_prop_collection):
            continue
        for record in records:
            w=getattr(record,'library_weak_reference',None)
            if w:
                weak.add(w.filepath)
    files=set(bpy.utils.blend_paths(packed=False))-weak
    check(not files,'External media not packed in '+p.name)
    info={'source':p.name,'format':list(data.version),'objects':len(data.objects),
          'meshes':len(data.meshes),'actions':len(data.actions),'exported':0,'triangles':0}
    if stem=='RunCycle':
        check(info['actions']>=1 and info['meshes']>=1 and bpy.context.scene.frame_end>=100,'Invalid movement preview')
        return info
    resource=ART/(NAMES.get(stem,stem)+'.gz')
    with gzip.open(resource,'rb') as stream:
        meta=json.loads(stream.read(struct.unpack('<I',stream.read(4))[0]))
        for name,entry in meta.items():
            n=entry[0]
            label=p.name+' / '+name
            obj=data.objects.get(name)
            check(obj and obj.type=='MESH',label+' missing')
            mesh=obj.data
            mesh.calc_loop_triangles()
            check(3*len(mesh.loop_triangles)==n and n>0,label+' triangle count')
            raw=stream.read(n*20)
            check(len(raw)==n*20,label+' vertex record')
            game=np.ndarray((n,3),dtype='<f4',buffer=raw,strides=(20,4))
            src=np.empty((len(mesh.vertices),3),np.float32)
            mesh.vertices.foreach_get('co',src.ravel())
            coords=src[:,[0,2,1]]
            coords[:,2]*=-1
            check(np.isfinite(coords).all() and np.isfinite(game).all(),label+' coordinates')
            for operation in [np.min,np.max]:
                err=np.max(np.abs(operation(coords,axis=0)-operation(game,axis=0)))
                check(err<.0005,label+' local bounds '+str(err))
            check('Pigment' in mesh.color_attributes,label+' colour layer')
            info['exported']+=1
            info['triangles']+=n//3
        check(not stream.read(1),'Unused vertex data in '+resource.name)
    return info


def main():
    args=argparse.ArgumentParser(description=__doc__)
    args.add_argument('--save',type=Path)
    argv=sys.argv
    options=args.parse_args(argv[argv.index('--')+1:] if '--' in argv else argv[1:] if bpy.app.binary_path=='' else [])
    rows=[]
    for stem in FILES:
        row=inspect(stem)
        print(stem, row['exported'],'game meshes,',row['actions'],'actions')
        rows.append(row)
    report={'runtime':bpy.app.version_string,'files':rows,'assets':sum(x['exported'] for x in rows),
            'triangles':sum(x['triangles'] for x in rows)}
    if options.save:
        options.save.parent.mkdir(exist_ok=True,parents=True)
        options.save.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    print('Verified',len(rows),'sources and',report['assets'],'exported near meshes')


if __name__=='__main__':
    main()
