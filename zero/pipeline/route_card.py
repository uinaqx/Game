"""Generate an independent, offline guide from keyboard inputs, never from a target list.
python pipeline/route_card.py /tmp/z02-guide
"""
import argparse, json, subprocess, os, re
from pathlib import Path
from release import ROOT,OUT
def build(folder,out):
    folder.mkdir(exist_ok=True,parents=True)
    sample=folder/'survey.json'
    run=subprocess.run([os.getenv('GODOT','godot'),'--headless','--path','game','--script','../pipeline/survey.gd','--',str(sample)],
                    capture_output=True,text=True,timeout=240,cwd=ROOT)
    if run.returncode or 'ERROR' in run.stderr+run.stdout:raise RuntimeError(run.stderr+run.stdout)
    data=json.loads(sample.read_text())
    assert len(data['decks'])==27 and len(data['hoists'])==2 and len(data['props'])==39
    assert len(data['runs'])==2
    for i,run in enumerate(data['runs']):
        assert 39<run['time']<48.
        assert len(run['jumps'])==24-2*i
        assert all(t<=run['time']+.001 and re.fullmatch('[WASDJ]*',keys) for t,x,z,y,v,keys,deck,on in run['samples'])
        assert [j[1] for j in run['jumps'] if j[1]>=25]==([25,26] if i else [])
    text=(ROOT/'pipeline'/'route_card.html').read_text()
    assert text.count('MEASURED_RUNS')==1 and not re.search(r'\b(?:src|href)=[\x22\x27](?!#)|\bfetch\(|window\.open|https?://',text)
    text=text.replace('MEASURED_RUNS',json.dumps(data,separators=(',',':')))
    out.mkdir(parents=True,exist_ok=True)
    dest=out/'零点二秒-天台路线图.html'
    dest.write_text(text,encoding='utf-8')
    print(dest,dest.stat().st_size,'bytes')
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('folder',type=Path)
    p.add_argument('--out',type=Path,default=OUT)
    o=p.parse_args()
    build(o.folder.resolve(),o.out.resolve())
