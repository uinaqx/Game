"""Audit the archive as delivered and measure the complete album in order."""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import platform
import re
import subprocess
import zipfile
import numpy
import scipy

from edition import ARCHIVE, FONTS, LICENSES, PREFIX, TEXTURES, trackname
from master import FFMPEG, inventory, require, sha
from score import RATE, ROOT

SOURCE = ['work/score.py', *['work/studio/'+name+'.py' for name in
          ('instruments','soundtrack','under_score','cloudpost','quietcourt','chamber')]]


def summary(path, session):
    names = [trackname(x) for x in inventory()]
    verified=json.loads((session/'verified.json').read_text('utf-8'))
    require(len(verified)==len(names) and [trackname(x) for x in verified]==names,'Track list changed')
    listen=json.loads((session/'listen.json').read_text('utf-8'))
    require(listen['sequential']==names and len(listen['ended']['durations'])==11 and
            listen['ended']['errors']=='' and listen['external_requests']==0 and listen['ended']['stalls']==[],
            'Browser playback not verified')
    expected=set(names)|{'Cover.jpg','曲目与制作.txt','全曲.m3u8','听潮室.html','SHA256SUMS.txt'}
    expected|={'Art/'+name for name in LICENSES+TEXTURES}
    with zipfile.ZipFile(path) as z:
        def entry(name):
            return z.read(PREFIX+'/'+name)
        paths=z.namelist()
        require(len(paths)==len(expected) and set(paths)=={PREFIX+'/'+n for n in expected} and z.testzip() is None,
                'Archive members or CRC mismatch')
        sums=entry('SHA256SUMS.txt').decode('utf-8').splitlines()
        check={line[66:]:line[:64] for line in sums}
        require(set(check)==expected-{'SHA256SUMS.txt'} and len(sums)==len(check),'Incomplete hash list')
        for filename,checksum in check.items():
            require(sha(entry(filename))==checksum,'Wrong digest for '+filename)
        require(check['听潮室.html']==listen['html_sha256'],'Untested player revision')
        player=entry('听潮室.html').decode('utf-8')
        for name in FONTS:
            encoded=base64.b64encode((session/name).read_bytes()).decode('ascii')
            require(encoded in player, 'Missing local font '+name)
        require(check['Cover.jpg']==sha((session/'cover.jpg').read_bytes()),'Sleeve changed')
        require([x for x in entry('全曲.m3u8').decode('utf-8').splitlines() if not x.startswith('#')]==names,
                'Playlist does not match the game')
        # The 16-byte lossless STREAMINFO signature proves the ordered PCM
        # fed to the album meter matches the exact FLAC in the ZIP.
        command=[*FFMPEG,'-f','s16le','-ar',str(RATE),'-ac','2','-i','-',
                 '-af','ebur128=peak=true:framelog=verbose','-threads','1','-f','null','-']
        with subprocess.Popen(command,stdin=subprocess.PIPE,stderr=subprocess.PIPE) as encoder:
            for row,name in zip(verified,names,strict=True):
                raw=(session/'master'/(row['id']+'.pcm')).read_bytes()
                flac=entry(name)
                require(sha(raw)==row['pcm_sha256'] and sha(flac)==row['flac_sha256'] and
                        flac[26:42]==hashlib.md5(raw,usedforsecurity=False).digest(),'STREAMINFO mismatch')
                encoder.stdin.write(raw)
            encoder.stdin.close()
            log=encoder.stderr.read().decode('utf-8','replace')
            require(encoder.wait()==0,'Aggregate meter failed')
    def meter(name,unit):
        return float(re.findall(r'\b'+name+r':\s+(-?[\d.]+)\s+'+unit,log)[-1])
    total=sum(row['frames'] for row in verified)
    ff=subprocess.check_output(['ffmpeg','-version']).splitlines()[0].decode()
    result={'archive':path.name,'archive_sha256':sha(path.read_bytes()),'bytes':path.stat().st_size,
            'members':len(expected),'sha256_entries':len(check),'format':'FLAC, 16 bit stereo, 32000 Hz',
            'frames_per_channel':total,'seconds':total/RATE,'album_lufs':meter('I','LUFS'),
            'album_true_peak_dbtp':meter('Peak','dBFS'),'album_lra_lu':meter('LRA','LU'),
            'tools':dict(python=platform.python_version(),numpy=numpy.__version__,scipy=scipy.__version__,ffmpeg=ff),
            'notation_sha256':{s:sha((ROOT/s).read_bytes()) for s in SOURCE},
            'embedded_fonts_sha256':{name:sha((session/name).read_bytes()) for name in FONTS},
            'playback':listen,'tracks':verified,'files_sha256':check}
    print('ZIP',result['archive_sha256'],result['bytes'],'bytes',result['seconds'],'seconds',
          result['album_lufs'],'LUFS',result['album_true_peak_dbtp'],'dBTP',result['album_lra_lu'],'LU LRA')
    (session/'proof.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n','utf-8')


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('session',type=Path)
    p.add_argument('--archive',type=Path,default=ARCHIVE)
    args=p.parse_args()
    summary(args.archive,args.session)
