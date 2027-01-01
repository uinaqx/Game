"""Import the creator's prepared Bailian game mix. No TTS, network or raw stems.

    python pipeline/voice_import.py /path/to/零点二秒1.9.1_百炼配音.zip
    python pipeline/voice_import.py /path/to/零点二秒1.9.1_百炼配音.zip.001
    python pipeline/voice_import.py --check

Run from zero/. Conversion requires Python, NumPy and FFmpeg with libvorbis.
The archive stays outside the game. Optional --report writes per-take QC as JSON.
"""
from __future__ import annotations

import argparse
import csv
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager
from hashlib import sha256
from io import BytesIO, StringIO
import json
import math
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import wave
import zipfile

from articulation import GAME, RATE, amplitude, check, encoded, game_manifest, payload

DEST = GAME / 'voice'
SHEET = GAME / 'sound' / 'voice_pack.json'
IGNORED = {'A019', 'silence'}
REUSED = {'tape0': 'rec_raw0'}
# The pause after 靶 falls at 0.903–1.248 s in this take only.
FIRST_SOURCE = '02f465c6ba2d86b96611b7af8d32915cae4229489bad7d0abe6d12bde20eea9f'
FIRST = '先别急着看靶。'


def require(valid, message):
    if not valid:
        raise ValueError(message)


@contextmanager
def delivery_archive(first):
    """Read the whole ZIP or 7-Zip's numbered, byte-split ZIP volumes.
    Reassemble only explicit numeric siblings, in order, outside the project.
    The caller gets the same validated ZipFile regardless of hand-off format.
    """
    first = Path(first)
    if not re.fullmatch(r'\.\d{3}', first.suffix):
        with zipfile.ZipFile(first) as archive:
            yield archive
        return
    require(first.suffix == '.001' and first.stem.lower().endswith('.zip'),
            '请指定 .zip.001，其他分卷放在同一目录')
    stem = first.stem + '.'
    parts = {}
    for f in first.parent.iterdir():
        if not f.name.startswith(stem):
            continue
        key = f.name[len(stem):]
        if re.fullmatch('[0-9]{3}', key):
            require(f.is_file() and not f.is_symlink(), f'无效的分卷 {f.name}')
            parts[int(key)] = f
    require(1 in parts and 0 not in parts, '需要 .zip.001 开始的连续分卷')
    require(max(parts) <= 128, '配音源包分卷数量异常')
    full = parts[1].stat().st_size
    require(0 < full <= 512*1024*1024, '配音源包分卷大小异常')
    size = 0
    with tempfile.TemporaryFile('w+b') as joined:
        for n in range(1, max(parts)+1):
            require(n in parts, f'缺少分卷 {stem}{n:03d}')
            f = parts[n]
            count = f.stat().st_size
            require(count == full or (n == max(parts) and 0 < count < full), f'分卷大小异常 {f.name}')
            size += count
            require(size <= 512*1024*1024, '配音源包总大小超限')
            with f.open('rb') as stream:
                shutil.copyfileobj(stream, joined, length=1024*1024)
            require(joined.tell() == size, f'分卷读取失败 {f.name}')
        joined.seek(0)
        require(zipfile.is_zipfile(joined), '压缩包不完整，请检查最后一卷是否已传完')
        joined.seek(0)
        with zipfile.ZipFile(joined) as archive:
            yield archive


def parse_delivery(archive, sheet, cues):
    """Match both delivered placement tables to the shipped recording brief."""
    names = {p.filename for p in archive.infolist()}
    require(len(names) == len(archive.infolist()), '压缩包中存在同名文件')
    table = [name for name in names if name.split('/')[-1] == '工程定位_417.json']
    require(len(table) == 1, '压缩包必须包含一份工程定位_417.json')
    root = table[0].removesuffix('工程定位_417.json')

    def read(name):
        # Only these declared members ever enter memory. No ZIP extraction.
        path = root + name
        require(path in names, f'缺少 {name}')
        info = archive.getinfo(path)
        require(0 < info.file_size <= 4194304, f'文件大小超限 {name}')
        return archive.read(info)

    script = encoded(GAME / 'story' / 'lines18.json')
    script.update(encoded(GAME / 'story' / 'coast_lines.json'))
    grid = json.loads(read('工程定位_417.json'))['cues']
    csv_rows = list(csv.DictReader(StringIO(read('逐条放置表_417.csv').decode('utf-8-sig'))))
    require(len(sheet) == 414 and len(grid) == len(csv_rows) == 417, '台词数不符')
    require({r['uid'] for r in grid} == set(sheet) | IGNORED | set(REUSED), '字幕 ID 不完整')
    expected = {root + '游戏用/' + row[3] for row in sheet.values()}
    actual = {name for name in names if name.startswith(root+'游戏用/') and name.lower().endswith('.wav')}
    require(expected == actual, '游戏用 WAV 文件清单与配音台本不符')
    for i, (row, cell) in enumerate(zip(grid, csv_rows), 1):
        key = row['uid']
        item = script[key]
        require(row['index'] == int(cell['序号']) == i and cell['字幕ID'] == key, f'{key} 排序有误')
        require(row['speaker'] == cell['角色'] == item['who'] and row['text'] == cell['字幕'],
                f'{key} 表格台词与角色不一致')
        require(row['text'] == item['text'] or key == 'A001' and item['text'] == FIRST,
                f'{key} 游戏已改词，无法直接导入旧录音')
        if key in IGNORED:
            require(row['decision'] == 'skip' and not cell['游戏用文件'] and not cell['录音ID'],
                    f'{key} 必须留空')
            continue
        uid = REUSED.get(key, key)
        who, line, limit, output, _ = sheet[uid]
        rel = '游戏用/' + output
        require(uid in cues and row['take_id'] == cell['录音ID'] == uid, f'{key} 录音 ID 不符')
        require(row['output_path'] == output and row['game'] == cell['游戏用文件'] == rel,
                f'{key} 文件名不匹配')
        require(who == row['speaker'] and line == row['text'] and row['limit_ms'] == int(cell['上限毫秒']) == limit,
                f'{key} 与交付清单不符')
        require(abs(row['ms'] - float(cell['实长毫秒'])) < .01, f'{key} 实测时长记录不符')
        if key in REUSED:
            require(row['decision'] == 'reuse' and row['ms'] <= limit, f'{key} 原录音复用失败')
            continue
        require(row['decision'] == 'synthesize' and row['spoken_text'] == cell['实际送读文本'] ==
                line.replace('S+', '艾斯加'), f'{key} 送读文本有出入')
        require(abs(row['window_ms']-item['seconds']*1000) <= .51 or key == 'A001',
                f'{key} 字幕窗口有变化')
        yield key, read(rel), row


def pcm(key, raw, row, cue):
    import numpy as np
    with wave.open(BytesIO(raw), 'rb') as wav:
        require((wav.getframerate(), wav.getnchannels(), wav.getsampwidth()) == (RATE, 1, 2),
                f'{key} 期望 24 kHz 单声道 PCM16')
        audio = np.frombuffer(wav.readframes(wav.getnframes()), dtype='<i2').astype(float)/32768
    ms = 1000*len(audio)/RATE
    require(abs(row['ms']-ms) < .05 and ms <= row['limit_ms']+.01, f'{key} 原音频时长不符')
    if key == 'A001' and cue.text == FIRST:
        require(sha256(raw).hexdigest() == FIRST_SOURCE, '教学首句不是已审核的录音，不可沿用原剪点')
        start, end = int(.939*RATE), int(1.075*RATE)
        audio = audio[:end]
        audio[start:] *= .5 + .5*np.cos(np.linspace(0, math.pi, end-start))
        # Slow only the trainer's first sentence, preserving pitch. Pad the
        # final silence so WSOLA can flush its last analysis window.
        duration = round(len(audio) / .85)
        cmd = ['ffmpeg','-nostdin','-v','error','-f','f32le','-ar',str(RATE),'-ac','1',
               '-i','pipe:0','-af','apad=pad_dur=0.12,atempo=0.85','-f','f32le','pipe:1']
        slower = subprocess.check_output(cmd, input=np.asarray(audio,dtype='<f4').tobytes())
        audio = np.frombuffer(slower,dtype='<f4')[:duration]
        require(len(audio)==duration, '教学首句变速后不完整')
    require(.08 <= len(audio)/RATE <= cue.allocated+.0001, f'{key} 超过游戏窗口')
    return audio


def articulation_track(x, envelope):
    """Approximate the four existing face controls from the final dry/wet mix.

    40 ms Hann windows at a 20 ms hop observe vowel energy, rounding, lip
    separation and sibilants. Mouth movement follows recorded pauses, not
    the arbitrary spacing or punctuation of written characters. These are
    acoustic visemes, not a speech recognizer's phoneme labels.
    """
    import numpy as np
    hop = RATE//50
    count = len(envelope)*2+1
    x = np.pad(x, (hop, count*hop+hop-len(x)))
    blocks = np.lib.stride_tricks.sliding_window_view(x, hop*2)[::hop][:count]
    y = np.abs(np.fft.rfft(blocks*np.hanning(hop*2)))**2
    freqs = np.fft.rfftfreq(hop*2, 1/RATE)

    def band(a, b):
        return np.sqrt(y[:,(freqs>=a) & (freqs<b)].sum(1))

    def norm(s):
        return np.clip((s/(np.quantile(s,.88)+1e-6)-.025)*1.07,0,1)

    def smooth(s):
        return np.convolve(s, [.07,.24,.38,.24,.07], mode='same')

    body = band(120,1150)
    front = band(1350,3400)
    high = band(4100,9500)
    hiss = smooth(norm(high)*np.clip(high/(body+front+.001)*2.4, 0, 1))
    voice = smooth(norm(body+front*.58)**.67)
    activity = smooth(norm(band(90,9700))**.52)
    formant = smooth((front-body*.57)/(front+body*.57+.001))
    opened = np.clip(voice*.71 + activity*.12 - hiss*.15, 0, .83)
    rounded = np.clip(-formant*activity*.56, -.5,.62)
    teeth = activity*np.clip(formant*.51+hiss*.38+.02, 0,.6)
    out = np.stack([opened,.5+rounded*.5,teeth,hiss*.55],axis=1)
    out[[0,-2,-1]]=[0,.5,0,0]
    return np.rint(out*99).clip(0,99).astype(int).ravel().tolist()


def encode(target, audio):
    import numpy as np
    command = ['ffmpeg','-nostdin','-y','-v','error','-threads','1','-f','f32le','-ar',str(RATE),
               '-ac','1','-i','pipe:0','-map_metadata','-1','-c:a','libvorbis','-q:a','6',
               '-fflags','+bitexact','-flags:a','+bitexact','-page_duration','100000',str(target)]
    subprocess.run(command, input=np.asarray(audio,dtype='<f4').tobytes(), check=True)


def inspect(target):
    import numpy as np
    command = ['ffmpeg','-nostdin','-hide_banner','-nostats','-loglevel','info','-threads','1',
               '-i',str(target),'-af','ebur128=peak=true','-ac','1','-ar',str(RATE),'-f','f32le','pipe:1']
    out = subprocess.run(command, capture_output=True, check=True)
    samples = np.frombuffer(out.stdout,dtype='<f4')
    summary = out.stderr.decode('utf8','replace').split('Summary:')[-1]
    loud = float(re.search(r'I:\s+([-0-9.]+) LUFS',summary)[1])
    peak = float(re.search(r'Peak:\s+([-0-9.]+) dBFS',summary)[1])
    require(np.isfinite(samples).all() and -34. < loud < -10., f'{target.name} 音量异常 {loud} LUFS')
    return samples, loud, peak


def process(target, cues, task):
    import numpy as np
    key, raw, row = task
    cue = cues[key]
    clip = pcm(key, raw, row, cue)
    out = target / f'v{key}.ogg'
    # Preserve the supplied mixing choices. Reserve headroom only for
    # codec overshoots, always re-encode from original PCM and check again.
    gain = 0.
    for _ in range(4):
        encode(out, clip * 10**(gain/20))
        decoded,loud,peak = inspect(out)
        if peak <= -.7:
            break
        gain -= peak+1.2
    require(peak <= -.7, f'{key} 真实峰值超限')
    require(abs(len(decoded)-len(clip)) <= 1, f'{key} 编码前后时长不符 {len(clip)} vs {len(decoded)}')
    seconds = len(decoded)/RATE
    curve = amplitude(decoded.tolist())
    motion = articulation_track(decoded,curve) if cue.visible else None
    detail = dict(uid=key,speaker=cue.speaker,ms=round(seconds*1000,3),window_ms=round(cue.allocated*1000,3),
                  lufs=loud,peak_dbtp=peak,gain_db=round(gain,2),rms_db=round(10*math.log10(float(np.mean(decoded**2))),2),
                  source=row['output_path'],output=out.name,lip=cue.visible)
    return key, [cue.speaker, cue.text, round(seconds,6), curve], motion, detail


def verify(folder):
    index = encoded(folder/'index.json')
    motion = encoded(folder/'articulation.json')
    files = {p.stem[1:]:p for p in folder.glob('*.ogg')}
    sheet = encoded(SHEET)
    require(len(sheet)==414 and set(sheet) <= set(index), '未完整导入 414 段百炼录音')
    require(len(motion)==73, '73 段镜内口型有缺失')
    for key, (_, _, ms, _, _) in sheet.items():
        require(index[key][2]*1000 <= ms+.01, f'{key} 录音超出交付窗口')
    check(game_manifest(),folder,index,motion,files)
    print(f'{len(index)} 段独立录音，{len(motion)} 段镜内口型，合计 {sum(x[2] for x in index.values()):.3f} 秒。')


def build(src, jobs, report=None):
    sheet = encoded(SHEET)
    cues = game_manifest()
    with tempfile.TemporaryDirectory(prefix='zero-dub-') as tmp:
        temp = Path(tmp)
        index, motion, details = {}, {}, []
        # A later, separately recorded line (such as the bridge warning)
        # must survive a repeated import of this specific delivery.
        for key, prev in encoded(DEST/'index.json').items():
            if key in sheet:
                continue
            require(key in cues, f'{key} 没有对应的游戏台词')
            index[key] = prev
            shutil.copyfile(DEST/f'v{key}.ogg',temp/f'v{key}.ogg')
            if cues[key].visible:
                motion[key] = encoded(DEST/'articulation.json')[key]
        with delivery_archive(src) as z:
            tasks = list(parse_delivery(z,sheet,cues))
        with ThreadPoolExecutor(max_workers=jobs) as workers:
            for key,take,lips,qc in workers.map(lambda x:process(temp,cues,x),tasks):
                index[key]=take
                if lips:
                    motion[key]=lips
                details.append(qc)
                if len(details)%60==0:
                    print(f'已核对 {len(details)} / {len(sheet)}',flush=True)
        for name, obj in [('articulation.json',motion),('index.json',index)]:
            (temp/name).write_text(payload(obj), encoding='utf-8')
        verify(temp)
        # Validate the complete delivery before replacing any game file.
        # Staging may reside on a RAM disk, so use same-folder atomic renames.
        for path in [*sorted(temp.glob('*.ogg')), temp/'articulation.json',temp/'index.json']:
            output=DEST/path.name
            if output.exists() and output.read_bytes()==path.read_bytes():
                continue
            scratch = output.with_suffix(output.suffix+'.pending')
            shutil.copyfile(path,scratch)
            scratch.replace(output)
        if report:
            report.write_text(payload(details),encoding='utf-8')


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archive',type=Path,nargs='?')
    parser.add_argument('--check',action='store_true',help='只校验已安装的录音与口型')
    parser.add_argument('--report',type=Path,help='另存录音时长和最终响度核对表')
    parser.add_argument('--jobs',type=int,default=2,choices=range(1,5))
    opt=parser.parse_args()
    if opt.check:
        if opt.archive or opt.report:
            parser.error('--check 不会写入或导入录音')
    elif not opt.archive:
        parser.error('请提供百炼配音 ZIP、.zip.001 分卷或 --check')
    else:
        build(opt.archive,opt.jobs,opt.report)
    verify(DEST)


if __name__ == '__main__':
    try:
        main()
    except (OSError,ValueError,KeyError,subprocess.CalledProcessError,zipfile.BadZipFile,wave.Error) as err:
        raise SystemExit(str(err)) from None
