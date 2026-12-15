"""Offline verification of the distribution directory and optional companion packs.

Run from the project with Python 3.12 and ffprobe on PATH. Rebuild the source
archive first. No launch, install, extract, networking or account required.
"""
import argparse
from hashlib import file_digest, sha256
import json
from pathlib import Path, PurePosixPath
import re
import struct
import subprocess
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]


def require(ok, message):
    if not ok:
        raise ValueError(message)


def digest(path):
    with path.open('rb') as handle:
        return file_digest(handle, 'sha256').hexdigest()


def entries(text):
    seen = set()
    for line in text.strip().splitlines():
        value, name = line.split('  ', 1)
        p = PurePosixPath(name)
        require(re.fullmatch('[a-f0-9]{64}', value) and name and not p.is_absolute()
                and '..' not in p.parts and ':' not in name and '\\' not in name
                and name not in seen, 'Malformed manifest entry '+name)
        seen.add(name)
        yield name, value


def windows(folder):
    paths = list(entries((folder/'Windows.sha256').read_text('utf-8')))
    require({s for s, _ in paths} == {'AshenMoon.exe', 'AshenMoon-Win64.zip',
                                        'Windows/AshenMoon/AshenMoon.exe'}, 'Windows set')
    for s, value in paths:
        target = folder/s
        require(digest(target)==value, 'Modified '+s)
        if s.endswith('.exe'):
            with target.open('rb') as handle:
                require(handle.read(2)==b'MZ', 'DOS header '+s)
                handle.seek(60)
                handle.seek(struct.unpack('<I',handle.read(4))[0])
                require(handle.read(6)==b'PE\x00\x00\x64\x86', 'Expected PE x64 '+s)
    runtime = folder/'Windows'
    expected = {p.relative_to(runtime).as_posix():p for p in (runtime/'AshenMoon').rglob('*') if p.is_file()}
    with ZipFile(folder/'AshenMoon-Win64.zip') as package:
        ordered = [f.filename for f in package.infolist() if not f.is_dir()]
        require(set(ordered)==expected.keys() and len(ordered)==len(expected), 'Contents differ from Win64.zip')
        for name in ordered:
            with package.open(name) as stream:
                require(file_digest(stream,'sha256').hexdigest()==digest(expected[name]), 'Zip payload '+name)
    print('Windows', folder, 'both executables are x64, verified',len(expected),'payloads')


def companions(path):
    with ZipFile(path) as z:
        names = [f.filename for f in z.infolist() if not f.is_dir()]
        require(len(set(names))==len(names), 'Duplicate entries in '+path.name)
        manifests = [n for n in names if PurePosixPath(n).name in {'SOURCE.sha256','SHA256SUMS.txt'}]
        require(len(manifests)==1, 'Missing checksum list in '+path.name)
        manifest=manifests[0]
        prefix=PurePosixPath(manifest).parent
        files=set()
        for name, value in entries(z.read(manifest).decode('utf-8-sig')):
            member = (prefix/name).as_posix()
            with z.open(member) as f:
                require(file_digest(f, 'sha256').hexdigest()==value, 'Bad hash '+member)
            files.add(member)
        require(files==set(names)-{manifest}, 'Unverified members '+path.name)
        if 'Source' in path.name:
            require(sha256(z.read('outputs/烬月.html')).hexdigest()==digest(path.parent/'烬月.html'),
                    'Embedded game differs from standalone HTML')
            for name in files:
                if name=='outputs/烬月.html':
                    continue
                require((ROOT/name).is_file() and digest(ROOT/name)==sha256(z.read(name)).hexdigest(),
                        'Rebuild source archive after editing '+name)
        if 'Soundtrack' in path.name:
            require(sum(n.lower().endswith('.flac') for n in files)==11,'Expected eleven FLACs')
            require(not any(n.endswith(('.mp3','.ogg')) for n in files),'Unexpected non-album recordings')
        if 'Gallery' in path.name:
            require(sum('/frames/' in n and n.endswith('.jpg') for n in files)==16,'Missing gallery frames')
        print(path.name,len(files),'verified entries')


def media(path,width,height,seconds=60):
    tracks=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams',
                      '-of','json',str(path)],text=True))['streams']
    video,sound=tracks
    require((video['width'],video['height'],video['codec_name'],int(video['nb_frames']),video['avg_frame_rate'])
            ==(width,height,'h264',seconds*24,'24/1'), 'Video format '+path.name)
    require((sound['codec_name'],sound['channels'],sound['sample_rate'])==('aac',2,'48000'),'Audio format')
    require(all(abs(float(track['duration'])-seconds)<.001 for track in tracks),'A/V duration')
    print(path.name,width,height,seconds*24,'frames at 24 fps,',seconds,'s, stereo AAC')


def subtitles(path):
    def ms(s):
        h,m,v,t=map(int,re.split('[:,]',s))
        return ((h*60+m)*60+v)*1000+t
    timings=[]
    last=0
    for i,record in enumerate(path.read_text('utf8').strip().split('\n\n'),1):
        number,times,*lines=record.splitlines()
        start,end=map(ms,times.split(' --> '))
        require(int(number)==i and last<=start<end<=60000 and lines and all(lines), 'Subtitle '+times)
        timings.append((start,end))
        last=end
    require(len(timings)==7, 'Spoken line count')
    return timings


def main():
    args=argparse.ArgumentParser(description=__doc__)
    args.add_argument('--out',type=Path,default=ROOT/'outputs')
    args.add_argument('--clean',action='store_true',help='Also verify the parallel original-only builds')
    args.add_argument('--write',action='store_true',help='Write SHA256SUMS.txt after all checks')
    settings=args.parse_args()
    folder=settings.out.resolve()
    windows(folder)
    files=['AshenMoon.exe','AshenMoon-Win64.zip','Windows.sha256','烬月.html']
    if settings.clean:
        other=folder/'original-only'
        windows(other)
        require('fx_confirm' not in (other/'烬月.html').read_text('utf-8').split('sounds=',1)[1].split('splitAssets=',1)[0],
                'Unexpected legacy audio in original-only HTML')
        files.extend(['original-only/'+s for s in files])
    for ext in ['Artwork','Soundtrack','Gallery','Source']:
        pack='AshenMoon-'+ext+'.zip'
        companions(folder/pack)
        files.append(pack)
    for label,w,h in [('',1600,900),('-720p',1280,720)]:
        name='AshenMoon-Teaser'+label+'.mp4'
        media(folder/name,w,h)
        files.append(name)
    a,b=['AshenMoon-Teaser.'+lang+'.srt' for lang in ('zh-CN','en')]
    require(subtitles(folder/a)==subtitles(folder/b),'Subtitle timing mismatch')
    files.extend([a,b])
    if (folder/'AshenMoon-Interface.mp4').exists():
        media(folder/'AshenMoon-Interface.mp4',1280,720,24)
        files.append('AshenMoon-Interface.mp4')
    for extra in ['AshenMoon-Checks.zip','AshenMoon-PressKit.zip']:
        if (folder/extra).is_file():
            companions(folder/extra)
            files.append(extra)
    for name in ['验证记录.md','AshenMoon-Guide.jpg','AshenMoon-Ink.jpg','AshenMoon-Natural.jpg','AshenMoon-Title.jpg','AshenMoon-Cape.jpg','AshenMoon-Interface.jpg','AshenMoon-Gallery.jpg',
                 'AshenMoon-World.blend','AshenMoon-Chart.png','AshenMoon-Workshop.png','AshenMoon-Overview.png']:
        if (folder/name).is_file():
            files.append(name)
    text=''.join(f'{digest(folder/f)}  {f}\n' for f in files)
    manifest=folder/'SHA256SUMS.txt'
    if settings.write:
        temp=manifest.with_suffix('.new')
        temp.write_text(text,encoding='utf-8',newline='\n')
        temp.replace(manifest)
    else:
        require(manifest.read_text('utf-8')==text,'Output manifest differs')
    print('Verified',len(files),'entries in',manifest)


if __name__=='__main__':
    main()
