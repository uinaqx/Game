"""Update sound in a deterministic live capture when only the assets change.

Run from zero/. The raw AVI is never overwritten. The original picture and
the new real-time mixer output are muxed without re-encoding either stream.
For a complete cut, also run render.py --only-encode on the output folder.
"""
from pathlib import Path
from render import record, probe, seconds, checked
import argparse, shutil, re, subprocess

def timing(text):
    return [ln for ln in text.splitlines() if re.match(r'^(Frame |Trial: |Story |Finished |[0-9]+ (?!frames at ))',ln)]
def remix(original,folder,kind,quality,existing=False):
    folder.mkdir(exist_ok=True,parents=True)
    output=folder/(kind+'.avi')
    assert original.resolve()!=folder.resolve() and (original/output.name).is_file()
    before=original/(kind+'.capture')
    expected=seconds(before,kind)
    scratch=folder/'soundcheck'
    scratch.mkdir(exist_ok=True)
    if not existing:record(scratch,kind,192,quality,False,True)
    fresh=scratch/(kind+'.capture')
    assert expected==seconds(fresh,kind)
    a,b=timing(before.read_text()),timing(fresh.read_text())
    if a!=b:
        raise RuntimeError('Movie timing has changed. Re-render.',[(x,y) for x,y in zip(a,b) if x!=y][:5])
    v=original/output.name
    au=scratch/output.name
    ov,oa=probe(v)[:2]
    nv,na=probe(au)[:2]
    for field in ['nb_frames','sample_rate','channels','codec_name']:
        assert oa[field]==na[field],(field,oa[field],na[field])
    assert nv['nb_frames']==ov['nb_frames']
    assert ov['avg_frame_rate']==nv['avg_frame_rate']=='30/1'
    subprocess.run(['ffmpeg','-nostdin','-y','-loglevel','error','-i',str(v),'-i',str(au),'-map','0:v:0','-map','1:a:0','-c','copy',str(output)],check=True)
    v2,a2=probe(output)[:2]
    assert v2['nb_frames']==ov['nb_frames'] and a2['nb_frames']==oa['nb_frames']
    for ext in ['.capture','.jsonl']:
        src=scratch/(kind+ext)
        if src.exists():shutil.copyfile(src,folder/src.name)
    print('Replaced audio, frame match',expected,'video frames',na['nb_frames'],'samples',flush=True)
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('original',type=Path)
    p.add_argument('folder',type=Path)
    p.add_argument('kind',choices=['trial','trailer','story0','story1','story2'])
    p.add_argument('--detail',type=int,default=2)
    p.add_argument('--existing',action='store_true',help='Use an already rendered soundtrack for this take')
    o=p.parse_args()
    remix(o.original.resolve(),o.folder.resolve(),o.kind,o.detail,o.existing)
