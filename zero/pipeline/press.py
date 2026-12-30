"""Build the separate media kit from actual, unedited game renders.
Example: python pipeline/press.py /tmp/zero02-action /tmp/zero02-action /tmp/zero02-tests
The first two arguments point to the folders containing trailer.avi and
trial.avi respectively. Each frame is copied from Godot MJPEG without
post-processing. Text is retrieved from the project's Chinese publication note.
"""
from pathlib import Path
import argparse, subprocess, zipfile, stat, hashlib, json
from collections import OrderedDict
from release import ROOT,OUT,MTIME
from render import probe
from captions import stamp

SHOW=[
 ('01-港北来电',114),
 ('02-打火机',44),
 ('03-港北检查站',288),
 ('04-偏开的枪口',423),
 ('05-战术强化',593),
 ('06-醒来',1334),
 ('07-快艇突入',1612),
 ('08-地下入口',1780),
 ('09-检修吊台',2117),
 ('10-光路门锁',2240),
]
RACE=[
 ('01-起跑',45),('02-空中变向',143),
 ('03-窄梁近路',487),('04-越过冷库',942),
 ('05-冲向值勤室',1383),('06-五段计时',1504)
]
EXTRA=[
 ('01-竖屏跳跃','touch/touch_390_30_300.jpg'),
 ('02-横屏登梁','touch/touch_844_45_450.jpg'),
 ('03-手机结算','touch/touch_844_45_finish.jpg'),
 ('04-通关彩蛋','ink/combat.jpg'),
 ('05-射击训练','range/free.jpg'),
 ('06-换肩瞄准','cameras/ads0-head.jpg'),
 ('07-低掩体','cover/01-crouch.jpg'),
 ('08-探身射击','cover/04-shot.jpg'),
 ('09-战术装填','cover/06-belt.jpg'),
 ('10-计时挑战','range/score.jpg')
]
def range_subtitles(out):
    # Trigger and shoulder inputs come from the same 30 Hz take as the MP4.
    tips=[
        (4,62,'按住鼠标右键举枪，左键点射'),
        (63,106,'按 C 切到左肩'),
        (107,150,'按 R 换弹'),
        (151,218,'按 X 换手枪，瞄准远处的靶子'),
        (223,295,'换回步枪，按 D 和 Shift 向右闪避'),
        (300,383,'按 E 开始 30 秒挑战'),
        (390,477,'身体 5 分，头部 10 分'),
        (485,576,'移动靶得分翻倍'),
        (592,709,'松开扳机再转向下一块靶牌'),
        (754,835,'步枪打空了，换手枪继续射击'),
        (893,978,'瞄准移动靶时跟着靶车转身'),
        (1006,1089,'按 X 换回步枪，继续射击'),
        (1110,1197,'最后三秒，先打有把握的靶子'),
        (1208,1280,'纪录自动保存，主线进度不变'),
    ]
    assert all(38<=b-a and a>=0 and b<=1290 for a,b,_ in tips)
    assert all(a[1]<=b[0] for a,b in zip(tips,tips[1:]))
    name='零点二秒-射击实机.zh-CN.srt'
    body=''.join(f'{i}\n{stamp(a)} --> {stamp(b)}\n{label}\n\n' for i,(a,b,label) in enumerate(tips,1))
    content=body.replace('\n','\r\n').encode('utf-8-sig')
    (out/name).write_bytes(content)
    return name,content
def race_subtitles(out):
    # The standalone film demonstrates free movement first, restarts
    # at frame 207 and starts this measured run at frame 219.
    html=(out/'零点二秒-天台路线图.html').read_text(encoding='utf-8')
    series=json.JSONDecoder().raw_decode(html.split('const m=',1)[1])[0]
    fast=series['runs'][1]
    assert len(fast['jumps'])==22 and abs(fast['time']-40.5667)<.001
    def launch(number):
        return 219+fast['jumps'][number-1][2]
    assert [launch(n) for n in (5,7,15,17,22)]==[476,629,990,1087,1383]
    finish=219+len(fast['samples'])-1
    hints=[
        (4,65,'从「独立训练」进入天台竞速'),
        (67,125,'站着按空格，原地跳'),
        (126,205,'空中按移动键也能改变落点'),
        (211,289,'按 R 重跑，按住 Shift 冲刺'),
        (302,398,'快到黄黑边沿再按住空格'),
        (launch(5)-54,launch(5)+30,'第一条近路，从水塔左边上窄梁'),
        (launch(6)-21,launch(6)+47,'跑到梁头，保持速度跳回屋顶'),
        (launch(7)-30,launch(8)+31,'瞄准吊板将要移到的位置'),
        (launch(10)-37,launch(11)+29,'落地后接着助跑，准备下一跳'),
        (launch(14)-34,launch(14)+24,'往左修正，准备上吊板'),
        (launch(15)-17,launch(16)+27,'跟着吊板横移，再往左前方跳'),
        (launch(17)-27,launch(17)+37,'第二条近路，直上青色窄梁'),
        (launch(18)-28,launch(18)+49,'长按跳跃，落上对面屋顶才算通过'),
        (launch(20)-18,launch(21)+3,'盯住两座水塔之间的空隙'),
        (launch(22)-37,finish,'最后一跳，直跑进值勤室'),
        (finish+24,1549,'两条窄梁，零落空，48 秒内冲线'),
    ]
    assert all(42<=e-s and s>=0 and e<=1560 for s,e,t in hints)
    assert all(a[1]<=b[0] for a,b in zip(hints,hints[1:]))
    body=''.join(f'{i}\n{stamp(s)} --> {stamp(e)}\n{t}\n\n' for i,(s,e,t) in enumerate(hints,1))
    title='零点二秒-天台竞速.zh-CN.srt'
    content=body.replace('\n','\r\n').encode('utf-8-sig')
    (out/title).write_bytes(content)
    return title,content
def jpeg(avi,frame):
    result=subprocess.check_output(['ffmpeg','-loglevel','error','-nostdin','-ss',f'{frame/30:.8f}','-i',str(avi),
        '-map','0:v','-frames:v','1','-c:v','copy','-f','image2pipe','pipe:1'])
    return result
def main(trailer,trial,tests,out):
    files=OrderedDict()
    note=(ROOT/'B站发布说明.md').read_text(encoding='utf-8')
    clean=note.split('## 可用标题\n',1)[1].strip().replace('## 可用简介','简介').replace('## 可用置顶评论','置顶评论').replace('## 标签建议','标签建议')
    message='游戏上传请单独选择「零点二秒-Toy.zip」。本文件夹提供封面、配图、字幕、文案和跑线图。\n\n横版与竖版封面来自游戏内镜头。实机画面使用 Godot 渲染，录制时使用脚本输入，计时成绩不代表真人纪录。素材不包含最终反转，部分画面涉及第一次醒来。\n\n将「零点二秒-天台路线图.html」解压后用浏览器打开。切换路线时会保留前进距离，选好跳次后可以四分之一速重看。此文件供练习和解说使用，可独立运行，无需传入 Toy。\n\n预告已带中文字幕，单独的 SRT 可按需用作校对或播放器字幕。\n\n'+note.split('## 上传前先确认\n')[1].split('## 可用标题')[0].strip().replace('详见[声音清单](制作与校验.md#声音和授权)。','')
    message+='\n\n天台竞速和射击实机的 SRT 是可选的操作讲解字幕。按键已经显示在游戏画面里。建议把播放器字幕移到画面上部，避免挡住按键。'
    for k,v in [('00-使用说明',message),('01-投稿文案','标题\n\n'+clean)]:
        files[k+'.txt']=('\ufeff'+v.rstrip()+'\n').replace('\n','\r\n').encode('utf-8')
    for suffix in ['横版封面.jpg','竖版封面.jpg','实机演示.zh-CN.srt','天台路线图.html']:
        name='零点二秒-'+suffix
        files[name]=(out/name).read_bytes()
    name,content=race_subtitles(out)
    files[name]=content
    name,content=range_subtitles(out)
    files[name]=content
    for directory,name,list0,title,count in [(trailer,'trailer',SHOW,'实机画面',2700),(trial,'trial',RACE,'天台竞速',1560)]:
        media=directory/(name+'.avi')
        if media.is_file():
            v=probe(media)[0]
            assert (v['codec_name'],v['width'],v['height'],v['avg_frame_rate'])==('mjpeg',1920,1080,'30/1')
            assert int(v['nb_frames']) in [count,count+1,count+2]
            for slug,at in list0:
                files[title+'/'+slug+'.jpg']=jpeg(media,at)
        else:
            # A --check preview saves these exact moments from the live
            # 30 Hz run, with no movie required for the screenshot kit.
            assert name=='trailer'
            run=(directory/'trailer.check').read_text()
            assert 'Planned trailer (1920, 1080)' in run and 'Finished trailer 2700 frames' in run
            assert 'FAILED' not in run and 'ERROR:' not in run
            for slug,at in list0:
                files[title+'/'+slug+'.jpg']=(directory/f'trailer-{at:05d}.jpg').read_bytes()
    for label,file in EXTRA:
        files['补充截图/'+label+'.jpg']=(tests/file).read_bytes()
    destination=out/'零点二秒-投稿素材.zip'
    temp=destination.with_suffix('.part.zip')
    with zipfile.ZipFile(temp,'w') as z:
        for key,block in files.items():
            if key.endswith('.jpg'):
                assert block.startswith(b'\xff\xd8') and block.endswith(b'\xff\xd9') and len(block)>16000,key
            meta=zipfile.ZipInfo(key,MTIME)
            meta.create_system=3
            meta.external_attr=(stat.S_IFREG|0o644)<<16
            z.writestr(meta,block,zipfile.ZIP_DEFLATED,compresslevel=9)
    with zipfile.ZipFile(temp) as z:
        assert z.testzip() is None and list(z.namelist())==list(files)
        assert len({hashlib.sha256(z.read(k)).digest() for k in files})==len(files)
        print(len(files),'members,',sum(k.endswith('.jpg') for k in files),'images')
    temp.replace(destination)
    print(destination,destination.stat().st_size,'bytes')
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    for name in ('trailer','trial','tests'):p.add_argument(name,type=Path)
    p.add_argument('--out',default=OUT,type=Path)
    o=p.parse_args()
    main(o.trailer,o.trial,o.tests,o.out)
