"""Portable HTML builder. Python standard library."""
from pathlib import Path
import json,struct,gzip,base64
p=Path(__file__).resolve().parent
def read(n):return (p/n).read_text('utf-8-sig')
def b64(b):return base64.b64encode(b).decode()
mesh={};chunks=[]
for name in ['scene.bin.gz','kingdom.gz','beasts.gz','myth.gz']:
    a=gzip.decompress((p/name).read_bytes())
    h=struct.unpack_from('<I',a)[0]
    mesh.update(json.loads(a[4:4+h]));chunks.append(a[4+h:])
header=json.dumps(mesh).encode()
data=gzip.compress(struct.pack('<I',len(header))+header+b''.join(chunks),3,mtime=0)
sounds={k.stem:b64(k.read_bytes()) for k in sorted([*(p/'sound').glob('*.ogg'),*(p/'sound').glob('fx_*.mp3')])}
assets='const DATA="'+b64(data)+'",layout='+read('layout.json')+',lines='+read('lines.json')+',sounds='+json.dumps(sounds)+';'
page=read('ui.html').replace('/*print*/',read('print.css'))
for k in ['lighting','engine','inksea','audio','anim','game','arts','realm','squad','tempest','fauna','runclip','stride','mantle','hunt','main']:
    page=page.replace('/*'+k+'*/',read(k+'.js'))
page=page.replace('/*assets*/',assets)
target=p.parent/'outputs'/'烬月.html';target.parent.mkdir(exist_ok=True)
target.write_text(page,encoding='utf-8')
print(target,target.stat().st_size)

