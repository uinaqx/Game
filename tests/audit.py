"""Check the source data used by both Windows and the offline player. No third-party modules."""
from pathlib import Path
import argparse
import gzip
import hashlib
import json
import math
import re
import struct
import sys

root=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/'work'))
from build import atlas, geometry, pages, read

def require(ok, reason):
    if not ok:raise ValueError(reason)

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--save',type=Path)
    args=parser.parse_args()
    data=atlas()
    land,edges,instances=data
    require(len(land)==48 and len(edges)==65,'map extent')
    require(len(set(x[4] for x in land))==len(land),'duplicate place')
    require(len(set(tuple(sorted(pair)) for pair in edges))==len(edges),'duplicate bridge')
    accessible={0};length=0
    for a,b in edges:
        A,B=land[a],land[b]
        d=math.hypot(A[0]-B[0],A[2]-B[2])
        require(d>A[3]+B[3],'overlapping islands')
        require(abs(A[1]-B[1])/(d-A[3]-B[3]+1.64)<1.15,'incline')
        length+=d
        require(any(row[0]=='road%d_%d'%(a,b) for row in instances),'missing bridge mesh '+str((a,b)))
    for _ in land:
        for a,b in edges:
            if a in accessible or b in accessible:accessible.update((a,b))
    require(len(accessible)==len(land),'disconnected map')
    require(all(len(item)==8 and all(math.isfinite(v) for v in item[1:]) for item in instances),'bad transform')
    require(land[37][6]=='cache' and sorted(i for i,row in enumerate(land) if row[6] in ('flask','cache','relic'))==[5,9,14,15,21,28,37],'relic placement')
    require(sum(m[0]=='scroll' for m in instances)==len(land),'collectables')
    raw=gzip.decompress(geometry(data))
    offset=struct.unpack_from('<I',raw)[0]
    desc=json.loads(raw[4:4+offset]);count=(len(raw)-offset-4)//20
    for key,(n,pos,parent) in desc.items():
        require(n>0 and n%3==0 and all(math.isfinite(p) for p in pos),key+' vertex count')
        require(not parent or parent in desc, key+' parent '+str(parent))
    require(count==sum(v[0] for v in desc.values()),'packed vertices')
    volumes={k:pages(k) for k in ('scrolls','mail','history','people','field','voyages')}
    require({k:len(v) for k,v in volumes.items()}=={'scrolls':48,'mail':16,'history':12,'people':11,'field':16,'voyages':10},'volume count')
    for i,row in enumerate(volumes['scrolls']):
        require(land[i][4] in row[1],str(i)+' '+str(row[:2]))
    alltext=[s for rows in volumes.values() for row in rows for s in row]
    require(all(not re.search('[<>]',p) for p in alltext),'unexpected markup')
    characters=sum(len(re.findall('[\u3400-\u9fff]',s)) for rows in volumes.values() for row in rows for s in row[2:])
    cues=json.loads(read('voices/cue.json'))
    lines=[s.split('|') for s in read('chapters/voices.txt').splitlines() if s and not s.startswith('#')]
    require(len(cues)==len(lines) and {x[0] for x in lines}==set(cues),'spoken cues')
    require(all(len(row)>=3 and row[1] and row[2] and '<' not in row[2] for row in lines),'subtitle format')
    voice=root/'work'/'voices'
    require({p.stem for p in voice.glob('*.ogg')}==set(cues),'voice takes')
    music=list((root/'work'/'orchestra').glob('*.ogg'))
    for f in [*music,*voice.glob('*.ogg')]:
        with f.open('rb') as file:require(file.read(4)==b'OggS',f.name)
    mp3=sorted((root/'work'/'sound').glob('fx_*.mp3'))
    require(len(mp3)==9,'legacy effects')
    result={
      'locations':len(land),'bridges':len(edges),'centre_to_centre_metres':round(length,2),
      'placed_scenery':len(instances),'meshes':len(desc),'triangles_in_mesh_library':count//3,
      'volumes':{k:len(v) for k,v in volumes.items()},'body_hanzi':characters,
      'dialogue_hanzi':sum(len(re.findall('[\u3400-\u9fff]',s[2])) for s in lines),
      'lines':len(lines),'spoken_seconds':round(sum(q['duration'] for q in cues.values()),2),
      'pictures':len(list((root/'work'/'prints').glob('*.webp'))),
      'private_recordings':len(music)+len(cues)+len(mp3)+3,
      'legacy_sha256':{f.name:hashlib.sha256(f.read_bytes()).hexdigest() for f in mp3}}
    text=json.dumps(result,indent=2,ensure_ascii=False)
    print(text)
    if args.save:
        args.save.parent.mkdir(parents=True,exist_ok=True)
        args.save.write_text(text+'\n',encoding='utf8')
if __name__=='__main__':main()
