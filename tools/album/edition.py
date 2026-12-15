"""Press, verify and package the private, offline soundtrack edition."""
import argparse
import base64
import json
from pathlib import Path
import re
import shutil
import struct
import subprocess
import zipfile
import numpy as np

from master import ffprobe, inventory, sha, require, FFMPEG
from score import ROOT, RATE, PIECES

HERE = Path(__file__).resolve().parent
ALBUM = '烬月 · 墨海绘卷 游戏原声集'
PROJECT = '烬月 · 墨海绘卷'
PREFIX = 'Ashen Moon - Soundtrack'
ARCHIVE = ROOT/'outputs'/'AshenMoon-Soundtrack.zip'
NOTES = {
    'estuary':'潮声先到，低弦才落下。听大提琴唱完头两句，等到第二遍，更高的弦声会陪它一起走。',
    'harbor':'一串拨弦从左跳到右。每四小节，左边的钟就敲一回。第三声过后，听远处低了一层的和声。',
    'pursuit':'短弓把一拍切成两步，号声却故意拖长。数到每第四小节，最后一拍有四下急鼓。',
    'tempest':'把《千帆市》的八个小节倒着排，开头正好空出一句。先让鼓声冲过去，群鸟才追上来。',
    'coronation':'号角先唱《逐猎》，半途拐回《余潮》。落日岬那段温柔的低音，在王座前有了合唱的回声。',
    'letters':'《千帆市》的低音从末尾往回走。每隔一小节，右边的钟会晚一点，学左边的弦唱高八度。',
    'subsea':'第一声铃倒着响。水下的歌第二遍换成了吹管，进来时慢了小半拍，回声在左右两边来回穿过。',
    'undertow':'跟着重音数，三下、两下、再两下。每到第四小节，末尾多出的一拍，正好盖下一枚印。',
    'cloudpost':'琵琶和扬琴隔空相答。鼓手把六个小拍从两组换成三组。等鼓声停了，听弓弦从云间滑过去。',
    'quietcourt':'琴声在近处，箫声从右边来。院子另一头，几个轻得像水滴的泛音，只在主旋律换气时探头。',
    'sunward':'信局的旋律回来了。写《迟寄》时只敢轻拨的那一句，这一次有了管声、合唱，还有一路相送的鼓。'
}
# Filenames are short to keep extraction on Windows simple.
FONTS = ('Brush.woff2', 'Song.woff2')
LICENSES = ('Brush.LICENSE','Song.LICENSE','Title.LICENSE')
TEXTURES = ('indigo.webp','vellum.webp','redlake.webp')


def stamp(seconds):
    m,s=divmod(round(seconds),60)
    return f'{m}:{s:02d}'


def trackname(r):
    return f"Music/{r['number']:02d} {r['title']}.flac"


def prepare(dest):
    masters = json.loads((dest/'masters.json').read_text('utf-8'))
    require(tuple(NOTES)==PIECES and len(masters)==len(PIECES),'Incomplete track notes')
    for expected,row in zip(inventory(),masters,strict=True):
        require(all(row[k]==v for k,v in expected.items()),'Out-of-date masters manifest')
        require(sha((ROOT/row['ogg']).read_bytes())==row['ogg_sha256'],'Game music has changed')
    return masters


def attach(path, jpg):
    # Embed the actual cover as a standard type 3 FLAC PICTURE in each track.
    # STREAMINFO and frame bytes are not rewritten by a second encode.
    data = bytearray(path.read_bytes())
    require(data[:4]==b'fLaC','Invalid FLAC header')
    at = 4
    while True:
        header = data[at]
        length = int.from_bytes(data[at+1:at+4],'big')
        require(header & 127 != 6,'Unexpected picture block')
        if header & 128:
            data[at] &= 127
            at += length + 4
            break
        at += length + 4
    p = struct.pack('>II',3,10)+b'image/jpeg'+struct.pack('>IIIIII',0,720,720,24,0,len(jpg))+jpg
    block = bytes([0x86])+len(p).to_bytes(3,'big')+p
    path.write_bytes(data[:at]+block+data[at:])


def encode(dest, rows):
    stage=dest/'edition'
    (stage/'Music').mkdir(parents=True,exist_ok=True)
    front = (dest/'tag.jpg').read_bytes()
    for row in rows:
        filename = stage/trackname(row)
        pcm = (dest/'master'/(row['id']+'.pcm')).read_bytes()
        require(len(pcm)==row['frames']*4 and sha(pcm)==row['pcm_sha256'], 'Master changed')
        fields = {'title':row['title'],'album':ALBUM,'artist':PROJECT,'album_artist':PROJECT,
                  'genre':'游戏原声','track':str(row['number']),'TRACKTOTAL':str(len(rows)),
                  'disc':'1','DISCTOTAL':'1','comment':row['scene']+' · 听潮室重演版'}
        tags=[v for k,value in fields.items() for v in ('-metadata',k+'='+value)]
        command=[*FFMPEG,'-loglevel','error','-f','s16le','-ar',str(RATE),'-ac','2','-i','-',
                 '-c:a','flac','-compression_level','8','-threads','1',*tags,'-y',str(filename)]
        subprocess.run(command,input=pcm,check=True)
        attach(filename,front)
        print('Encoded',filename.name,flush=True)


def check_track(path, row, jpg):
    probe=ffprobe(path)
    s=probe['streams']
    require(len(s)==2 and s[0]['codec_name']=='flac' and s[0]['channels']==2 and
            s[0]['sample_fmt']=='s16' and int(s[0]['sample_rate'])==RATE and
            s[0]['duration_ts']==row['frames'] and s[0]['time_base']==f'1/{RATE}' and
            s[1]['codec_name']=='mjpeg' and s[1]['disposition']['attached_pic']==1 and
            s[1]['width']==720 and s[1]['height']==720,'Codec, cover size or timing mismatch '+str(path))
    tags={k.lower():v for k,v in probe['format']['tags'].items()}
    require(tags['album']==ALBUM and tags['title']==row['title'] and tags['artist']==PROJECT and
            tags['album_artist']==PROJECT and int(tags['track'])==row['number'] and int(tags['tracktotal'])==11
            and row['scene'] in tags['comment'], 'Metadata mismatch '+str(tags))
    require(path.read_bytes().count(jpg)==1, 'Front cover bytes changed')
    # Measure the actual delivery, and decode the same FLAC for a bit-exact
    # comparison with the signed 16-bit master.
    command=[*FFMPEG,'-xerror','-i',str(path),'-map','0:a:0','-vn','-af',
             'ebur128=peak=true:framelog=verbose','-threads','1','-f','s16le','-']
    result=subprocess.run(command,capture_output=True,check=True)
    require(sha(result.stdout)==row['pcm_sha256'], 'PCM mismatch for '+str(path))
    log=result.stderr.decode('utf-8','replace')
    def stat(token,unit):
        return float(re.findall(r'\b'+token+r':\s+(-?[\d.]+)\s+'+unit,log)[-1])
    integrated,peak,lra=stat('I','LUFS'),stat('Peak','dBFS'),stat('LRA','LU')
    require(abs(row['target_lufs']-integrated)<=.26 and peak<=-2,'Unacceptable loudness or true peak')
    pcm=np.frombuffer(result.stdout,dtype='<i2').reshape(-1,2)
    frame=RATE//20
    require(np.max(abs(pcm[:24]))==np.max(abs(pcm[-24:]))==0, 'Edge not silent')
    require(np.max(abs(pcm))<32767, 'Clipping')
    def db(rms):
        return round(float(20*np.log10(max(float(rms),.0001)/32768)),2)
    balance=db(np.std(pcm[:,0]))-db(np.std(pcm[:,1]))
    mono=db(np.std(pcm.mean(axis=1)))-db(np.std(pcm))
    levels=np.sqrt(np.mean(np.square(pcm[:len(pcm)//frame*frame].reshape(-1,frame,2),dtype=np.float32),axis=(1,2)))
    sounding=np.flatnonzero(levels>32768*.001)
    silence=round(len(pcm)/RATE-(sounding[-1]+1)*.05,4)
    require(abs(balance)<2.5 and mono>-5 and db(np.std(pcm[-frame:]))< -72, 'Stereo or tail error')
    require(silence>.1 and silence<5, 'Abrupt or unusually long tail')
    numbers={'seconds':round(len(pcm)/RATE,6),'lufs':integrated,'true_peak_dbtp':peak,
             'lra_lu':lra,'balance_lr_db':round(balance,2),'mono_fold_db':round(mono,2),
             'tail_50ms_dbfs':db(np.std(pcm[-frame:])), 'tail_below_minus60_s':float(silence),
             'flac_sha256':sha(path.read_bytes()), 'embedded_cover_sha256':sha(jpg)}
    print(f"{row['number']:02d}",row['title'],stamp(len(pcm)/RATE),integrated,'LUFS',peak,'dBTP',
          round(balance,2),'LR',round(mono,2),'mono',silence,'tail',flush=True)
    return numbers


def verify(dest, rows):
    jpg=(dest/'tag.jpg').read_bytes()
    data=[]
    for row in rows:
        info=check_track(dest/'edition'/trackname(row),row,jpg)
        data.append({**row,**info})
    levels=[x['lufs'] for x in data]
    require(max(levels)-min(levels)<=1.8 and max(abs(b-a) for a,b in zip(levels,levels[1:]))<=1.6,
            'Level shifts exceed mastering tolerance')
    (dest/'verified.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n','utf-8')


def booklet(rows):
    total=stamp(sum(x['frames'] for x in rows)/RATE)
    listed='\n\n'.join(f"{x['number']:02d}　{x['title']}　{stamp(x['frames']/RATE)}\n　　{x['scene']}\n　　{NOTES[x['id']]}" for x in rows)
    return f"""烬月 · 墨海绘卷
听潮室　游戏原声集

十一曲　{total}　｜　私人试听版　｜　简体中文

先将压缩包完整解压。双击「听潮室.html」，轻点封面下的播放键，或直接点曲名。
也可以用本地播放器打开「全曲.m3u8」。Music 目录里是十一首独立的 FLAC。
页面完全离线，建议用近期的 Edge 或 Chrome。移动文件时请保留原有目录结构。

听潮室的按键

空格　播放或暂停　　　　左右方向键　快退或快进五秒
上页键　上一曲　　　　　下页键　下一曲
M　静音或恢复　　　　　R　切换顺序、全曲循环与单曲循环
焦点停在按钮或滑杆上时，空格或方向键也可操作当前控件。


卷一　乐声从何处来

地图上，落日岬与信局隔着许多岛。沿着旋律走，它们离得近得多。
《余潮》里的船，到了王座前仍没有解缆。《迟寄》里那封没有回执的信，
到终章才有了回音。若想听清那一声回答，可以把第六曲和第十一曲接起来听。


卷二　曲目

{listed}


卷三　关于这张唱片

曲名与顺序沿用游戏藏卷阁的听潮室。时长按实际音频四舍五入到秒。
本版由项目内的原谱重新合成，保留了开头的弱起与末尾的空间回声。
《逐猎》《群鸟回旋》《蚀日加冕》《落印》《衔风九渡》《灯火入海》
原本会回到开头。这里沿用各曲的乐器，补写了短短的落点。

所有乐器、鼓、合唱与水声般的音色，都由程序根据乐谱和包络合成。
前几曲用不同音高的泛音模拟弦与管，后几曲加入了琴弦、竹笛与鼓皮的细微起伏。
没有真人演唱或乐团实录。专辑未收录对白、游戏实况或战斗音效。
音乐文件中的艺人栏使用项目名，便于播放器归在一处。

音频从 32 kHz 双声道浮点混音一次量化至 16 位，使用 FLAC 保存。
原游戏的循环音频只用来核对旋律和长度。专辑与游戏的配器细节和混响略有不同。
封面由游戏实际场景另设机位渲染，题字和纹样取自游戏的美术设计。


卷末　鸣谢

感谢 NumPy 与 SciPy 在乐器合成和空间处理上的支持，感谢 FFmpeg 提供的编码和测量工具。
题字使用 Zhi Mang Xing 与 Ma Shan Zheng，正文使用 Noto Serif CJK。
随附字体的版权声明及许可请见 Art 目录。

本套文件供本次私测离线试听。SHA256SUMS.txt 列出了其余各文件的校验值。
"""


def put(path,text,windows=False):
    path.write_bytes((b'\xef\xbb\xbf' if windows else b'')+text.replace('\n','\r\n').encode('utf-8'))


def layout(dest, rows):
    stage=dest/'edition'
    art=stage/'Art'
    art.mkdir(parents=True,exist_ok=True)
    for name in LICENSES:
        shutil.copyfile(ROOT/'work'/'fonts'/name,art/name)
    for name in TEXTURES:
        shutil.copyfile(ROOT/'work'/'interface'/name,art/name)
    shutil.copyfile(dest/'cover.jpg',stage/'Cover.jpg')
    put(stage/'曲目与制作.txt',booklet(rows),True)
    playlist=['#EXTM3U']
    tracks=[]
    for x in rows:
        duration=x['frames']/RATE
        playlist.extend([f"#EXTINF:{round(duration)},{PROJECT} - {x['title']}",trackname(x)])
        tracks.append({'title':x['title'],'scene':x['scene'],'note':NOTES[x['id']].replace('琵琶和扬琴','左边的拨弦和右边的扬琴').replace('箫声从右边来','竹管的气声从右边来'),
                       'src':trackname(x),'length':duration})
    put(stage/'全曲.m3u8','\n'.join(playlist)+'\n')
    page=(HERE/'player.html').read_text('utf-8')
    # Embedded fonts keep the booklet independent of file-origin font CORS.
    for name in FONTS:
        binary=(ROOT/'work'/'fonts'/name).read_bytes()
        # Retain the precise subset used by this print, even if ongoing
        # game development adds characters before the audit finishes.
        (dest/name).write_bytes(binary)
        page=page.replace('@@'+name+'@@','data:font/woff2;base64,'+base64.b64encode(binary).decode('ascii'))
    page=page.replace('@@TRACKS@@',json.dumps(tracks,ensure_ascii=False).replace('<','\\u003c'))
    page=page.replace('@@TOTAL@@',stamp(sum(x['frames'] for x in rows)/RATE))
    require('@@' not in page,'Missing player template replacement')
    put(stage/'听潮室.html',page)
    print('Listening room and booklet ready',flush=True)


def package(dest, rows):
    stage=dest/'edition'
    report=json.loads((dest/'verified.json').read_text('utf-8'))
    require(len(report)==len(rows),'Missing delivery checks')
    expected={'Cover.jpg','曲目与制作.txt','全曲.m3u8','听潮室.html','SHA256SUMS.txt'}
    expected|={'Art/'+name for name in LICENSES+TEXTURES}
    tracks=[trackname(x) for x in rows]
    for row,filename,info in zip(rows,tracks,report,strict=True):
        require(info['pcm_sha256']==row['pcm_sha256'] and info['flac_sha256']==sha((stage/filename).read_bytes()),
                'Music changed since validation')
        require(info['embedded_cover_sha256']==sha((dest/'tag.jpg').read_bytes()),'Cover changed since validation')
    expected|=set(tracks)
    playlist=(stage/'全曲.m3u8').read_text('utf-8')
    require([x for x in playlist.splitlines() if not x.startswith('#')]==tracks,'Wrong playlist order')
    playercheck=json.loads((dest/'listen.json').read_text('utf-8'))
    require(playercheck['sequential']==tracks and playercheck['html_sha256']==sha((stage/'听潮室.html').read_bytes())
            and playercheck['external_requests']==0,'Offline playback verification missing')
    checks={p:sha((stage/p).read_bytes()) for p in sorted(expected) if p!='SHA256SUMS.txt'}
    (stage/'SHA256SUMS.txt').write_text(''.join(f'{v}  {k}\n' for k,v in checks.items()),'utf-8',newline='\n')
    require({p.relative_to(stage).as_posix() for p in stage.rglob('*') if p.is_file()}==expected,
            'Unexpected asset in edition')
    temp=dest/'Soundtrack.zip'
    with zipfile.ZipFile(temp,'w') as z:
        for name in sorted(expected):
            info=zipfile.ZipInfo(PREFIX+'/'+name,date_time=(2026,1,1,0,0,0))
            info.external_attr=0o100644<<16
            info.compress_type=zipfile.ZIP_DEFLATED if name.endswith(('html','txt','LICENSE','m3u8')) else zipfile.ZIP_STORED
            z.writestr(info,(stage/name).read_bytes())
    with zipfile.ZipFile(temp) as z:
        require(z.testzip() is None and len(z.infolist())==len(expected),'Bad archive')
        for name,digest in checks.items():
            require(sha(z.read(PREFIX+'/'+name))==digest,'Checksum mismatch '+name)
    ARCHIVE.parent.mkdir(exist_ok=True,parents=True)
    shutil.copyfile(temp,ARCHIVE)
    digest=sha(temp.read_bytes())
    require(sha(ARCHIVE.read_bytes())==digest,'Delivery copy mismatch')
    print(len(expected),'entries',sum(x['frames'] for x in rows)/RATE,'seconds',
          ARCHIVE.stat().st_size,'bytes',digest,flush=True)


if __name__=='__main__':
    actions={'encode':encode,'verify':verify,'layout':layout,'package':package}
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('session',type=Path)
    p.add_argument('steps',nargs='+',choices=actions)
    args=p.parse_args()
    rows=prepare(args.session)
    for name in args.steps:
        actions[name](args.session,rows)
