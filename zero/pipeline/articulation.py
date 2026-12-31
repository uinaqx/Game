"""Validate shipping dialogue or prepare the creator's own local recordings.

  python pipeline/articulation.py --check
  python pipeline/articulation.py --recordings /path/to/lines
  python pipeline/voice_import.py /path/to/零点二秒1.9.1_百炼配音.zip

Use v<uid>.wav or v<uid>.ogg for a manual override of a single known line. Add a
single line or a folder at once. Supply finished audio, with any intended
radio effect already mixed. This importer never records, synthesizes, time-
stretches or uploads a voice. Only the named lines are replaced. --check
uses Python's standard library, importing also needs a local FFmpeg.
"""
from __future__ import annotations

import argparse
from array import array
from dataclasses import dataclass
import json
import math
from pathlib import Path
import re
import subprocess
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[1]
GAME=ROOT/'game'
RATE=24000
STEP=RATE//25


@dataclass(frozen=True)
class Cue:
    speaker: str
    text: str
    allocated: float
    visible: bool


def manifest(route):
    cues={}
    for page in route['cuts']+route['records']:
        for row in page.get('lines',[]):
            if row.get('hold'):continue
            key=row['uid']
            if not re.fullmatch(r'[0-9a-zA-Z_]+',key) or key in cues:
                raise ValueError(f'无效或重复的台词编号 {key!r}')
            room=row['seconds']
            if page.get('span',0)>0:
                room=min(room,page['span']-max(0,row['at'])-.025)
            if room<=0 or not row['text']:
                raise ValueError(f'{key} 缺少台词或有效时长')
            cues[key]=Cue(row['who'],row['text'],room,
                          page.get('kind')=='shot' and not row['channel'] and row['role']!='gate')
    return cues


def game_manifest(route=None):
    """All independent voice slots. Keep manifest() for the film-only worksheet."""
    if route is None:
        route=encoded(GAME/'story'/'route.json')
    cues=manifest(route)
    lines=encoded(GAME/'story'/'lines18.json')
    lines.update(encoded(GAME/'story'/'coast_lines.json'))
    lines.update(encoded(GAME/'story'/'comic_lines.json'))
    for uid,row in lines.items():
        if uid in ('A019','silence','tape0'):continue
        if not re.fullmatch(r'[a-zA-Z0-9_-]+',uid):
            raise ValueError(f'无效的台词编号 {uid!r}')
        if uid in cues:
            if (row['who'],row['text'])!=(cues[uid].speaker,cues[uid].text):
                raise ValueError(f'{uid} 过场与剧本不一致')
            continue
        cues[uid]=Cue(row['who'],row['text'],row['seconds'],False)
    # One take is also used in a street recording with a shorter window.
    tape=lines['tape0']
    raw=cues['rec_raw0']
    if (tape['who'],tape['text'])!=(raw.speaker,raw.text):
        raise ValueError('录音机回放与档案中的原录音不匹配')
    cues['rec_raw0']=Cue(raw.speaker,raw.text,min(raw.allocated,tape['seconds']),raw.visible)
    return cues


def encoded(path):
    return json.loads(path.read_text('utf-8'))


def payload(index):
    return json.dumps(index,sort_keys=True,ensure_ascii=False,separators=(',',':'))+'\n'


def check(cues,folder,index,motion,files,subtitle_only=False):
    if not isinstance(index,dict) or not isinstance(motion,dict):
        raise ValueError('两份配音索引都应为 JSON 对象')
    unexpected=set(index)-set(cues)
    if unexpected:
        raise ValueError('台词编号不在当前剧本中 '+', '.join(sorted(unexpected)))
    if set(motion)!={k for k in index if cues[k].visible}:
        raise ValueError('面部动画与当前镜头中的说话人不匹配')
    if {f.name for f in files.values()}!={'v'+k+'.ogg' for k in index}:
        raise ValueError('目录中的录音与配音索引不一致')
    if subtitle_only and (index or motion or files or any(
            f.is_file() and f.name not in ('index.json','articulation.json') for f in folder.rglob('*'))):
        raise ValueError('字幕版不得包含配音或录音口型数据')
    for key,take in index.items():
        if not isinstance(take,list) or len(take)!=4 or type(take[2]) not in (int,float):
            raise ValueError(f'{key} 的录音索引无效，请重新导入这一句')
        who,text,seconds,curve=take
        cue=cues[key]
        if (who,text)!=(cue.speaker,cue.text):
            raise ValueError(f'{key} 的台词或角色有变动，请重新导入这一句')
        if not .08<=seconds<=cue.allocated+.002:
            raise ValueError(f'{key} 录音 {seconds:.3f} 秒，可用 {cue.allocated:.3f} 秒')
        if not isinstance(curve,list) or len(curve)!=math.ceil(seconds*25.-.0002):
            raise ValueError(f'{key} 响度时间轴与录音不匹配')
        if not all(isinstance(v,int) and 0<=v<=99 for v in curve):
            raise ValueError(f'{key} 的响度幅值应在 0 至 99 范围内')
        if cue.visible:
            frames=motion[key]
            if not isinstance(frames,list) or len(frames)!=(len(curve)*2+1)*4 or not all(isinstance(v,int) and 0<=v<=99 for v in frames):
                raise ValueError(f'{key} 的动画帧与录音不匹配')
        with files[key].open('rb') as f:
            if f.read(4)!=b'OggS':
                raise ValueError(f'{key} 缺少 Ogg 文件头')


def waveform(path):
    # Restrict FFmpeg to an actual local waveform file and stop bad inputs
    # (e.g. an accidentally dropped feature-length track) after 60 seconds.
    with path.open('rb') as stream:
        header=stream.read(12)
    if not (header[:4]==b'OggS' or header[:4] in (b'RIFF',b'RF64') and header[8:12]==b'WAVE'):
        raise ValueError(f'{path.name} 不是 WAV 或 Ogg 文件')
    raw=subprocess.check_output(['ffmpeg','-nostdin','-v','error','-protocol_whitelist','file',
                                 '-i',str(path),'-map','0:a:0','-t','60','-ac','1','-ar',str(RATE),
                                 '-f','f32le','pipe:1'])
    values=array('f');values.frombytes(raw)
    if sys.byteorder!='little':values.byteswap()
    return raw,values


def amplitude(samples):
    blocks=[samples[i:i+STEP] for i in range(0,len(samples),STEP)]
    energy=[math.sqrt(sum(v*v for v in frame)/len(frame)) for frame in blocks]
    if not energy or not all(map(math.isfinite,energy)) or max(energy)<.002:
        raise ValueError('未检测到有效音量，请检查录音')
    reference=max(sorted(energy)[int(.91*(len(energy)-1))],max(energy)*.19)
    return [min(99,round(99*(max(.0,v/reference-.025)**.7))) for v in energy]


def motion_from_recording(envelope):
    """Follow the actual take. Keep quiet frames still across spoken pauses."""
    out=[]
    def level(i):return envelope[i] if 0<=i<len(envelope) else 0
    for i in range(len(envelope)*2+1):
        j=i//2
        v=(level(j-1)+2*level(j)+level(j+1))*.25
        if i%2:v=(v+level(j+1))*.5
        ramp=max(-1.,min(1.,(level(j+1)-level(j-1))*.013))
        strength=v/99.
        face=[round(v*.673),round(49.5+strength*ramp*12),
              round(strength*max(.0,ramp)*21),round(strength*max(.0,-ramp)*16)]
        if i<=0 or i>=len(envelope)*2-1:face=[0,50,0,0]
        out.extend(face)
    return out


def add_takes(cues,folder,source,index,motion,files):
    source=source.expanduser().resolve()
    if not source.is_dir() or source==folder.resolve():
        raise ValueError('请提供单独的本地录音目录，原始录音请保留在游戏工程之外')
    tasks={}
    for path in sorted(source.iterdir()):
        if not path.is_file() or path.suffix.lower() not in ('.wav','.ogg'):continue
        key=path.stem[1:] if path.stem.startswith('v') else ''
        if key not in cues:raise ValueError(f'{path.name} 与台本文件名不匹配')
        if key in tasks:raise ValueError(f'{path.name} 与 {tasks[key].name} 的编号重复')
        tasks[key]=path
    if not tasks:raise ValueError('目录中未找到台本对应的 WAV 或 Ogg 文件')
    # Make every conversion and validate the resulting full set before
    # replacing even one input. Running --check never changes a game asset.
    with tempfile.TemporaryDirectory(dir=folder.parent.parent,prefix='.voice-edit-') as tmp:
        tmp=Path(tmp)
        for key,path in tasks.items():
            cue=cues[key]
            raw,samples=waveform(path)
            seconds=len(samples)/RATE
            if not .08<=seconds<=cue.allocated+.002:
                raise ValueError(f'{path.name} 录音 {seconds:.3f} 秒，可用 {cue.allocated:.3f} 秒。请自行剪辑后再导入。')
            curve=amplitude(samples)
            f=tmp/('v'+key+'.ogg')
            subprocess.run(['ffmpeg','-nostdin','-v','error','-f','f32le','-ar',str(RATE),
                            '-ac','1','-i','pipe:0','-map_metadata','-1','-c:a','libvorbis',
                            '-q:a','6',str(f)],input=raw,check=True)
            files[key]=f
            index[key]=[cue.speaker,cue.text,round(seconds,5),curve]
            if cue.visible:motion[key]=motion_from_recording(curve)
            else:motion.pop(key,None)
        check(cues,folder,index,motion,files)
        for name,content in [('articulation.json',motion),('index.json',index)]:
            (tmp/name).write_text(payload(content),encoding='utf-8')
        for key in tasks:
            f=files[key]
            files[key]=f.replace(folder/f.name)
        for name in ['articulation.json','index.json']:
            (tmp/name).replace(folder/name)
    print(f'已导入 {len(tasks)} 句。请用 Godot 打开工程并重新导出。')


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    group=parser.add_mutually_exclusive_group()
    group.add_argument('--recordings',type=Path,metavar='FOLDER',help='导入你自己录制的台词')
    group.add_argument('--check',action='store_true',help='核对录音与剧本，不修改游戏文件')
    group.add_argument('--subtitle-only',action='store_true',help='确认发布版只含字幕')
    opt=parser.parse_args()
    cues=game_manifest()
    folder=GAME/'voice'
    index=encoded(folder/'index.json')
    motion=encoded(folder/'articulation.json')
    files={}
    for f in folder.glob('*.ogg'):
        if not re.fullmatch(r'v[0-9a-zA-Z_-]+',f.stem):
            raise ValueError(f'录音目录中有未知文件 {f.name}')
        files[f.stem[1:]]=f
    if opt.recordings:add_takes(cues,folder,opt.recordings,index,motion,files)
    check(cues,folder,index,motion,files,opt.subtitle_only)
    print(f'{len(cues)} 句可配音台词，{len(index)} 条录音，{len(motion)} 组个人录音口型')


if __name__=='__main__':
    try:main()
    except (ValueError,OSError,subprocess.CalledProcessError) as e:raise SystemExit(str(e)) from None
