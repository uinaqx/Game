"""Produce standalone gameplay recordings using Godot Movie Maker and FFmpeg.

Run this from a machine with OpenGL. For example, from zero/:
python pipeline/render.py /tmp/zero-film trial --width 1920
The output directory can be changed with --out. No footage goes into Toy.
"""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
from tempfile import TemporaryDirectory
from release import ROOT, OUT
LABEL={'trial':'天台竞速','trailer':'实机演示','range':'射击实机','story0':'剧情第一幕','story1':'剧情第二幕','story2':'剧情第三幕'}

def checked(cmd,wp,stream=True):
    print(*cmd,flush=True)
    with open(wp,'w') as f:
        with subprocess.Popen(cmd,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True) as p:
            for ln in p.stdout:
                f.write(ln)
                f.flush()
                if stream and ln.strip(): print(ln.rstrip(),flush=True)
    lines=wp.read_text()
    issues=[k for k in lines.splitlines() if re.search(r'ERROR:|SCRIPT ERROR| ERROR$|^FAILED|Parse Error:',k)]
    if issues or p.returncode:
        raise RuntimeError(wp,issues[:8],p.returncode)
    return lines

def record(at,kind,width,quality,preview,remix=False):
    g=os.getenv('GODOT','godot')
    player=os.getenv('GODOT_CAPTURE',g)
    height=width*9//16
    with TemporaryDirectory(prefix='z02-render-',dir=at) as scratch:
        folder=Path(scratch)
        shutil.copytree(ROOT/'game',folder/'game',ignore=shutil.ignore_patterns('.godot'))
        shutil.copytree(ROOT/'tests',folder/'tests',ignore=shutil.ignore_patterns('__pycache__'))
        (folder/'pipeline').mkdir()
        shutil.copyfile(ROOT/'pipeline/camera.gd',folder/'pipeline/camera.gd')
        cfg=folder/'game'/'project.godot'
        text=cfg.read_text()
        cfg.write_text(text.replace('width=1280','width='+str(width)).replace('height=720','height='+str(height))+'\n[editor]\nmovie_writer/mjpeg_quality=0.96\n')
        path=['--path',str(folder/'game')]
        # An interrupted font import on Linux can trip a glibc mutex
        # assertion on first load. Retry only this known import failure.
        imp=at/(kind+'.imp')
        cmd=[g,'--headless',*path,'--import','--quit']
        try:
            checked(cmd,imp,False)
        except RuntimeError:
            if 'Fatal glibc error: pthread_mutex_lock.c:' not in imp.read_text():raise
            imp.replace(imp.with_suffix('.first.imp'))
            checked(cmd,imp,False)
        if kind=='trial':
            checked([g,'--headless',*path,'--script','../tests/trial.gd','--',str(at)],at/(kind+'.keys'))
        opt=['--disable-vsync','--fixed-fps','30']
        if not preview:opt.extend(['--write-movie',str(at/(kind+'.avi'))])
        ctl=[str(at),kind,str(quality)]
        if preview:ctl+=['check']
        if remix:ctl+=['remix']
        checked([player,*path,'--resolution',f'{width}x{height}',*opt,'--script','../pipeline/camera.gd','--',*ctl],
                at/(kind+('.check' if preview else '.capture')))

def probe(source):
    return json.loads(subprocess.check_output(['ffprobe','-v','error','-of','json','-show_streams',str(source)]))['streams']

def seconds(path,kind):
    matches=re.findall('Finished '+kind+' ([0-9]+) frames',path.read_text())
    if not matches:raise RuntimeError('Incomplete Movie Maker run',path)
    return int(matches[-1])

def finish(at,kind,out):
    names=['story0','story1','story2'] if kind=='story' else [kind]
    name='完整剧情（含剧透）' if kind=='story' else LABEL[kind]
    address=out/('零点二秒-'+name+'.mp4')
    tmp=address.with_suffix('.part.mp4')
    inputs=[]
    filters=[]
    frames=0
    for i,r in enumerate(names):
        count=seconds(at/(r+'.capture'),r)
        frames+=count
        avi=at/(r+'.avi')
        v,a=probe(avi)[:2]
        assert count<=int(v['nb_frames'])<=count+2
        assert v['avg_frame_rate']=='30/1' and a['sample_rate']=='48000'
        print(r,count,int(v['width']),int(v['height']),flush=True)
        inputs+=['-i',str(avi)]
        filters+=[f'[{i}:v]trim=end_frame={count},settb=1/30,setpts=N,scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p[v{i}]',
                  f'[{i}:a]atrim=end_sample={count*1600},asetpts=PTS-STARTPTS[a{i}]']
    vjoin=''.join(f'[v{i}][a{i}]' for i in range(len(names)))
    filters+=[f'{vjoin}concat=n={len(names)}:v=1:a=1[joined][dry]']
    t=frames/30
    gain=2.1 if kind=='trial' else 1.63
    # Allow for inter-sample peaks on the short radio and metallic transients
    # after AAC encoding. Check the decoded mix, not just the PCM envelope.
    peak=0.68 if kind in ('story','range','trailer') else 0.9
    headroom=0.84 if kind!='trial' else 1.0
    filters+=[f'[joined]settb=1/30,setpts=N,fade=t=in:st=0:d=0.16,fade=t=out:st={t-.41:.6f}:d=0.41[v]',
              f'[dry]volume={gain},alimiter=limit={peak}:level=0:latency=1,volume={headroom},atrim=end_sample={frames*1600},afade=t=in:st=0:d=0.16,afade=t=out:st={t-.53:.6f}:d=0.53[a]']
    out.mkdir(parents=True,exist_ok=True)
    if kind=="story":
        # The story is largely held close-ups. Constrain long-run bitrate
        # to leave room for the dialogue in a portable copy of the film.
        encode=['-crf','18.75','-maxrate','1410k','-bufsize','3600k','-preset','slow','-threads','4']
    elif kind=="trailer":
        encode=['-crf','19.5','-maxrate','8400k','-bufsize','14M','-preset','medium','-threads','4']
        # Source shots start 2 frames before the previous caption is removed.
        # Hold the following clean frame instead. Nothing is shifted in time.
        jumps=[(86,88),(2365,2367)]
        filters[0]=filters[0].replace('format=yuv420p[v0]','format=yuv420p[cut0]')
        for n,(a,b) in enumerate(jumps):
            dest='v0' if n==len(jumps)-1 else 'cut'+str(n+1)
            filters.append(f'[cut{n}]split=2[orig{n}][held{n}];[orig{n}][held{n}]freezeframes=first={a}:last={b-1}:replace={b}[{dest}]')
    else:
        encode=['-crf','18.0','-maxrate','12M','-bufsize','17M','-preset','medium','-threads','4']
    subprocess.run(['ffmpeg','-nostdin','-hide_banner','-v','error','-y',*inputs,
        '-filter_complex',';'.join(filters),'-map','[v]','-map','[a]','-r','30','-fps_mode','cfr',
        '-c:v','libx264',*encode,'-pix_fmt','yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709',
        '-c:a','aac','-b:a','192k','-movflags','+faststart','-metadata','title=零点二秒 · '+name,str(tmp)],check=True)
    vid,aud=probe(tmp)[:2]
    assert int(vid['nb_frames'])==frames and vid['codec_name']=='h264' and aud['codec_name']=='aac',vid
    assert abs(float(aud['duration'])-t)<.04
    if vid['avg_frame_rate']!='30/1' or abs(float(vid['duration'])-t)>.0001:
        fixed=tmp.with_suffix('.fixed.mp4')
        subprocess.run(['ffmpeg','-nostdin','-v','error','-y','-i',str(tmp),'-map','0','-c','copy','-movflags','+faststart',str(fixed)],check=True)
        nv,na=probe(fixed)[:2]
        assert nv['avg_frame_rate']=='30/1' and abs(float(nv['duration'])-t)<.0001
        assert (nv['nb_frames'],na['nb_frames'])==(vid['nb_frames'],aud['nb_frames'])
        fixed.replace(tmp)
    tmp.replace(address)
    print('MP4',address,frames,'frames',t,'s',address.stat().st_size,'bytes',flush=True)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('folder',type=Path)
    p.add_argument('kind',choices=list(LABEL)+['story'])
    p.add_argument('--out',type=Path,default=OUT)
    p.add_argument('--width',type=int,default=1280)
    p.add_argument('--detail',type=int,choices=(0,1,2),default=2)
    p.add_argument('--only-encode',action='store_true')
    p.add_argument('--check',action='store_true')
    x=p.parse_args()
    at=x.folder.resolve()
    at.mkdir(parents=True,exist_ok=True)
    if x.width%32!=0:raise ValueError('Width must be a multiple of 32 for 16:9')
    if not x.only_encode:
        for cut in (['story0','story1','story2'] if x.kind=='story' else [x.kind]):
            record(at,cut,x.width,x.detail,x.check)
    if not x.check and x.kind in ['trial','trailer','story','range']:finish(at,x.kind,x.out)
