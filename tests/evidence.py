"""Collect verification logs for this build. Reject mismatched HTML or incomplete suites."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import tempfile
from zipfile import ZipFile, ZIP_DEFLATED
from verify import SUITES, ROOT
from delivery import digest, require, companions


def collect(profile, title, game, required, packet, screenshots):
    report=(profile/'report.txt').read_text('utf-8').splitlines()
    require(report[0]=='HTML SHA256 '+digest(game), 'Run verification on the supplied '+title+' build')
    passed=[]
    packet[title+'/report.txt']=('\n'.join(report)+'\n').encode()
    for entry in report[1:]:
        match=re.fullmatch(r'PASS  (\S+)  [0-9.]+s',entry)
        require(match, 'Failure or incomplete result in '+title+' '+entry)
        name=match[1]
        log=name.replace('/','-')+'.log'
        data=(profile/log).read_bytes()
        require(data and data.startswith(b'ready '), 'Missing browser start '+log)
        passed.append(name)
        packet[title+'/logs/'+log]=data
        if screenshots:
            folder=profile/'pictures'/name.replace('/','-')
            for image in sorted(folder.glob('*')):
                if image.is_file() and image.suffix in {'.jpg','.png'}:
                    packet[title+'/pictures/'+folder.name+'/'+image.name]=image.read_bytes()
    require(len(set(passed))==len(passed) and set(passed)==set(required), 'Wrong test set '+title)
    return len(passed)


def validate_full(packet):
    text=lambda case:packet['game/logs/'+case+'.log'].decode('utf8')
    travels=[json.loads(s) for s in text('long-tides').splitlines() if s.startswith('{')]
    require(len(travels)==22, 'Incomplete voyage history')
    for tier in [False,True]:
        journey=[x['report'] for x in travels if x['tier']==tier]
        require([r['turn'] for r in journey]==list(range(9,100,9)), 'Missing checkpoints')
        require(journey[-1]['result']=='won' and not journey[-1]['checkpoint'], 'Voyage incomplete')
    require('routes: 2256' in text('footpaths'), 'Set ALL_FOOTPATHS=1 for full coverage')
    require('high-res PNG 3840 2160' in text('fieldguide-output'), '4K output')
    cost=json.loads(text('scene-cost').splitlines()[-1])
    require(len(cost['images'])==9 and all(c['mismatches']==0 for c in cost['images']), 'Run with SCENE_PIXELS=1')
    require('No issues' in text('subtitles') or text('subtitles').count('issues: []')==4,'Caption layout')
    require('"isles":48' in text('work-rays'),'World coverage')
    print('Long journeys',[(t['tier'],t['seed'],t['report']['score']) for t in travels if t['group']==10])
    print('Render logging',cost['drawComparisons'],'paired visibility passes and',len(cost['images']),'paired image comparisons')


def pack(base, out, include_images):
    main=ROOT/'outputs/烬月.html'
    bank={}
    checks=[test for group in SUITES.values() for test in group]+['long-tides']
    n=collect(base/'release-qa','game',main,checks,bank,include_images)
    m=collect(base/'clean-final','original-only',ROOT/'outputs/original-only/烬月.html',
              ['ship','preferences','systems','audio','audio-ui','audio-score','audio-air','audio-levels'],bank,False)
    collect(base/'release-alt','alternate',main,['first-route'],bank,False)
    validate_full(bank)
    for name in ('storage','desktop'):
        data=(base/('rc3-'+name+'.log')).read_bytes()
        marker=b'pass 23' if name=='storage' else b'photo IPC and relaunch passed'
        require(marker in data,'Missing desktop result '+name)
        bank['desktop/'+name+'.log']=data
    bank['assets.json']=(base/'rc3-metrics.json').read_bytes()
    if (base/'blender-audit.json').is_file():
        bank['models.json']=(base/'blender-audit.json').read_bytes()
    for name in ('rc3-boot','rc3-menu','rc3-travel','rc3-F1','rc3-map','rc3-lens','rc3-pause','rc3-no-impact','clean-dialog'):
        shot=base/(name+'.jpg')
        if include_images and shot.exists():
            bank['desktop/wine/'+shot.name]=shot.read_bytes()
    bank['Windows.sha256']=(ROOT/'outputs/Windows.sha256').read_bytes()
    bank['original-only/Windows.sha256']=(ROOT/'outputs/original-only/Windows.sha256').read_bytes()
    pictures=sum(name.endswith(('.png','.jpg')) for name in bank)
    note=f'''烬月 · 墨海绘卷　｜　0.9.0 私测核对记录

game 下的 report.txt 记录当前单文件游戏的 SHA-256 和 {n} 个脚本的运行结果。
logs 包含程序数据。全包共 {pictures} 张测试画面，含浏览器截图和 Wine 窗口存照。部分画面采用低画质、
极端窗口、预置存档、指定相机或单项图形测试。成品图录另见 AshenMoon-Gallery.zip。
alternate 为同一新手路线错过处决时的独立回放。original-only 是排除九段旧录音后
运行的 {m} 项检查。desktop 收录本地存储和 Electron 应用归档重启测试。
assets.json 是关卡、文字、模型与音频索引统计。每个 Windows 版本另附文件摘要。

渲染使用 Linux Chromium 和软件 WebGL。移动路线与战斗用脚本步进游戏，手柄为标准
布局模拟。日志时间受共享机器负载影响，不能换算成玩家帧率、难度或通关用时。
Windows 兼容测试和待验收范围见交付目录的验证记录。没有连接或提交 Steam。
'''
    bank['使用说明.txt']=note.encode()
    out.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=out.parent) as temp:
        path=Path(temp)/out.name
        with ZipFile(path,'w',compression=ZIP_DEFLATED,compresslevel=5) as archive:
            for name,data in sorted(bank.items()):
                archive.writestr(name,data)
            manifest=''.join(sha256(data).hexdigest()+'  '+name+'\n' for name,data in sorted(bank.items()))
            archive.writestr('SHA256SUMS.txt',manifest)
        companions(path)
        path.replace(out)
    print(n,'main checks,',m,'audio edition checks,',pictures,'screens,',out.stat().st_size,'bytes')


if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('logs',type=Path,help='Parent of release-qa, release-alt and clean-final')
    cli.add_argument('--output',type=Path,default=ROOT/'outputs'/'AshenMoon-Checks.zip')
    cli.add_argument('--no-images',action='store_true')
    args=cli.parse_args()
    pack(args.logs,args.output,not args.no_images)
