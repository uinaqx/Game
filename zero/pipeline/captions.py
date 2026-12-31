"""Derive cut-accurate zh-CN captions from camera.gd frame logs.

Pass a directory containing all three story logs and the trailer log. To prepare
them without making a movie, use --track. The action trailer omits the two
sub-frame flashes masked by the picture edit in render.py.
Use --script-only for the dialogue guide without capture-dependent timestamps.
"""
from pathlib import Path
import subprocess, json, argparse, os
from release import ROOT, OUT
from recording_list import PAGES

VIDEO=['story0','story1','story2']
FPS=30
def stamp(frame):
    ms=round(frame*1000/FPS)
    return '%02d:%02d:%02d,%03d'%(ms//3600000,(ms//60000)%60,(ms//1000)%60,ms%1000)

def read(folder,kind):
    data=[json.loads(ln) for ln in (folder/(kind+'.jsonl')).read_text().splitlines()]
    assert data[0][0]==0 and data[-1][1]=='end'
    assert all(b[0]>a[0] for a,b in zip(data,data[1:]))
    if kind=='trailer':
        # In the picture these two frames use the ensuing clean room tone.
        masked=[(start[0],end[0]) for start,end in zip(data,data[1:]) if start[2] in ['failure0','wire_armor']]
        assert masked==[(86,88),(2365,2367)]
        for ln in data:
            if ln[2] in ('failure0','wire_armor'):ln[2:]=['','','']
    return data
def assemble(folder,names):
    timeline=[]
    clock=0
    for name in names:
        items=read(folder,name)
        for start,end in zip(items,items[1:]):
            frame,scene,key,actor,words=start
            timeline.append((frame+clock,end[0]+clock,scene,key,actor,words))
        clock+=items[-1][0]
    return timeline,clock
def wrap(text):
    if len(text)<=21:return text
    # Split at a natural pause and always keep closing punctuation with its word.
    good='，。？！……、；——'
    choices=[k for k in range(5,len(text)-3) if text[k] not in good and text[k-1] not in '【「（“']
    k=min(choices,key=lambda j:abs(j-len(text)*.5)-(5 if text[j-1] in good else 0))
    return text[:k]+'\n'+text[k:]
def srt(timeline):
    chunks=[]
    for start,stop,_,key,actor,text in timeline:
        if not text:continue
        assert stop-start>=12 and '-->' not in text and key
        caption=f'{actor}　{wrap(text)}' if actor else text if key=='@target' else f'〔{text}〕'
        chunks.append(f'{len(chunks)+1}\n{stamp(start)} --> {stamp(stop)}\n{caption}\n\n')
    return ''.join(chunks)
def guide(timeline=None):
    book=json.loads((ROOT/'game/story/route.json').read_text())
    takes=json.loads((ROOT/'game/voice/index.json').read_text())
    cuts={x['id']:x for x in book['cuts']}
    files={'cache/'+x['id']:x for x in book['records']}
    script={t['uid']:t for c in [*cuts.values(),*files.values()] for t in c.get('lines',[])}
    shot_ids=[k for k,step in cuts.items() if step['kind']=='shot']
    timed=timeline is not None
    if not timed:
        timeline=[]
        for key in cuts:
            pages=['cache/'+name for name in PAGES] if key=='cache' else [key]
            for k in pages:
                page=files[k] if k in files else cuts[k]
                if not page.get('lines'):
                    timeline.append((None,None,k,'','',''))
                for row in page.get('lines',[]):
                    timeline.append((None,None,k,row['uid'],row['who'],row['text']))
    assert list(dict.fromkeys(x[2] for x in timeline if x[2] in shot_ids))==shot_ids
    assert sum(1 for x in timeline if x[4])==len(script)
    assert [k for k,t in script.items() if t.get('hold')]==['silence']
    assert 'silence' not in takes and not any(x[2]=='habit' and x[5] for x in timeline)
    assert {x[3] for x in timeline if x[4]}==set(script)
    assert all(script[uid]['who']==actor and script[uid]['text']==text for _,_,_,uid,actor,text in timeline if actor)
    times={}
    for a,b,scene,key,actor,text in timeline:times.setdefault(scene,a)
    def short(frame):return stamp(frame)[3:11].replace(',','.')
    def at(scene):return short(times[scene]) if timed else '`'+scene+'`'
    subsets = [json.loads((ROOT/'game/story'/name).read_text()) for name in ('lines18.json','coast_lines.json')]
    total = sum(len(group) for group in subsets)
    assert total==len(set.union(*(set(s) for s in subsets)))
    text=[
          '# 剧情核对 · 含结局',
          '',
          '下表按剧情连播的顺序列出镜头和七份记录。主线中，走近北楼的录音机可以保留一份现场录音。直接走过会少听到孟川的一句话，结局相同。',
          '',
          f'全流程包括训练、行进、小队、可选录音与结局。共 {total} 条带编号的字幕，见 [原台词](game/story/lines18.json) 和 [新增台词](game/story/coast_lines.json)。下文只收录固定剧情和缓存，含手动停顿。',
          '',
          '小队战场在主线中穿插出现，剧情连播跳过战斗。详细对话见 [小队通话表](pipeline/小队通话.csv)。表里也有重试、支援和求救时才会出现的短句。',
          '',
          '查验场之后，邵宁和周恪找到黄车的行车记录仪。他俩在引航楼分头瞄住两组哨兵，为车顶扎着床单的七号车放行。货梯里，邵宁敲了两下铁栏杆。两个人小时候隔着一面薄墙，就是这么确认对方还在。到桥头，他们帮救护车过桥，在早市联系上药房。天台追逐后，他们在车辆段看到许棠已经转移，经手人竟然写着周恪。光路门锁后，邵宁还记得两人在车站的约定。两人给温室里的伤员接通电源。七号车又回来了，司机说他把伤员送到了，回来再接一趟。路中间的小陆如果被救下，会在渡场帮忙报出第二辆炮车的位置。',
          '',
          '公路尽头，严峥让周恪打掉红框里的运兵车。切到光学镜头，车顶是那条白床单。周恪花了一秒才认出他护送了一路的七号车。于是他违抗命令，用侦察机护着两辆车去渡场。渡轮离开以后，邵宁从炮车里捡到的目镜上还写着「装甲运兵车」。',
          '',
          '到雷达站后，邵宁带走存有机场录像和转移单的卡，周恪独自下井。',
          '',
          '周恪决定下一次先把枪放下，让门后的人答话。军方却已经从接收器上看到了他换镜头花的时间。密室里他们只给了他零点二秒。训练场的警报再次响起时，他已经来不及等许棠说完了。',
          '',
          '## 核对镜头和动作',
          '',
          ('| 审片时间 |' if timed else '| 镜头编号 |')+' 画面与声音 |','| --- | --- |']
    for scene,event in [
        ('failure','周恪收到许棠的死讯，决定去北楼。'),
        ('holdfire','警卫先迟疑再抬高枪口，耳机里只有杂音。'),
        ('corner_a','记住七号仓的矮箱、风管高度和刮痕。'),
        ('habit','回忆里许棠摆弄打火机。开盖声响两次，画面上没有拟声字幕。'),
        ('dinner','一次没牵上的手，让「周半拍」有了来历。'),
        ('lift_down','两下敲击，邵宁等着周恪答「我在」。'),
        ('pin','周恪按住孟川。'),
        ('slash','左掌被划开。'),
        ('jam','短距干扰器起效，终于能听清孟川的警告。'),
        ('awake','第一次在指挥舱醒来。严峥称一切都在测试中发生。'),
        ('explain','严峥说许棠是系统编出来的。周恪沉默，主线中点击后继续。'),
        ('kit','换上实弹和目镜。严峥连邵宁的白袖标也用测试来解释。'),
        ('reload','第一处破绽。破手套下的刀口与之前重合。'),
        ('corner_b','第二处破绽。周恪走到七号转运廊的拐角。A07 箱边的风管上还有那道刮痕。'),
        ('lift_up','破目镜把七号救护车认成了运兵车。'),
        ('wire','第三处破绽。重甲卫兵扯断耳机线，许棠的那声「周半拍」终于传到了周恪耳中。'),
        ('iris','第四处破绽。生物特征匹配，门禁欢迎周恪回家。'),
        ('open','周恪先照着与邵宁的约定放低枪口。'),
        ('threat','门内的人举起右手。'),
        ('trigger','目镜显示「【高危预警：手持式自毁引爆器！立刻击毙！】」。0.2 秒后枪响，随后脉冲使滤镜失效。'),
        ('clear','白色研究服和避难实验室显现。'),
        ('lighter','金属块落地，盖子弹开，火苗晃了晃。'),
        ('proof','开门前的录音说明许棠为什么会举起打火机。'),
        ('cache/leave','七份记录讲清军方为什么抓走周恪，又为什么要派他去见许棠。'),
        ('grief','周恪抱着许棠，想起她向他伸手的约定。'),
        ('take','他把掉落的打火机收起来。'),
        ('needle','备用注射器启动，画面黑下去。'),
        ('awake2','以相同机位、时长和换气动作再次醒来。'),
        ('water','严峥递来水，声称刚才是第二阶段测试。'),
        ('scar','左掌伤口仍在。'),
        ('pocket','右手藏在阴影里，摸到带血的打火机。'),
        ('reply','周恪平静地问下一个目标。'),
        ('black','停在黑屏，随后出现片名与字幕。')]:
        text.append('| '+at(scene)+' | '+event+' |')
    text+=['','## 三个关键声音','',
           '以下时刻按脚本触发点计，视频按每秒 30 帧取样。' if timed else '以下时间从各自镜头的第一帧算起。','']
    for scene,fx,title in [('trigger','finalshot','本能开枪'),('trigger','emp','防卫脉冲'),('pocket','lighter','衣袋里很轻的一声咔哒')]:
        offset=next(v[0] for v in cuts[scene]['fx'] if v[1]==fx)
        point=short(times[scene]+offset*FPS) if timed else f'`{scene}` 第 {offset:.2f} 秒'
        text+=['- '+point+'　'+title]
    text+=['','## 逐句核对对白','',
           f'共 {len(script)-1} 句台词，另有一处无声停顿。周恪的「……」无需录音。逐句的表演提示、长度和建议录音文件名见[配音台本](pipeline/配音台本.csv)。','']
    chapter=-1
    prior=''
    count=0
    for t,e,key,uid,speaker,words in timeline:
        c=cuts['cache'] if key in files else cuts[key]
        if c['chapter']!=chapter:
            chapter=c['chapter']
            ch=book['chapters'][chapter]
            text+=['',f'### {chapter+1}　{ch[0]} · {ch[1]}','']
        if key=='grief' and prior in files:
            text+=['','*周恪看完记录，抱紧许棠。*','']
        if key in files and key!=prior:
            rec=files[key]
            text+=['','#### '+rec['stamp']+'　'+rec['source']+'　'+rec['title'],'',rec['excerpt'],'']
        elif speaker and key!=prior and not timed:
            text+=['','`'+key+'`','']
        prefix='- '+(short(t)+'　' if timed else '')
        if not speaker:
            if words:text+=[prefix+words]
        elif script[uid].get('hold'):
            text+=[prefix+f'{speaker}〔沉默〕　{words}']
        else:
            count+=1
            how='有声' if uid in takes else '字幕'
            text+=[prefix+f'{speaker}〔{how}〕　{words}']
        prior=key
    assert count==len(script)-1
    text+=['','## 行动记录里的七条日记','']
    for number,title,content,_,_ in book['clues']:
        text += [f'### {number}　{title}', '', content, '']
    return '\n'.join(text).strip().replace('\n\n\n','\n\n')+'\n'
def build(folder,out,track):
    folder.mkdir(parents=True,exist_ok=True)
    out.mkdir(parents=True,exist_ok=True)
    if track:
        for kind in [*VIDEO,'trailer']:
            cmd=[os.getenv('GODOT','godot'),'--headless','--path','game','--fixed-fps','30','--script','../pipeline/camera.gd','--',str(folder),kind,'1']
            resp=subprocess.run(cmd,cwd=ROOT,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=360)
            if resp.returncode or 'ERROR' in resp.stdout:raise RuntimeError(resp.stdout[-2400:])
    trailer,frames=assemble(folder,['trailer'])
    full,full_frames=assemble(folder,VIDEO)
    assert frames==2700 and full_frames>14000
    assert sum(bool(x[4]) for x in trailer)==7
    for name,data in [('实机演示',trailer),('完整剧情（含剧透）',full)]:
        result=srt(data)
        target=out/('零点二秒-'+name+'.zh-CN.srt')
        target.write_text(result,encoding='utf-8-sig',newline='\r\n')
        print(target.name,result.count('-->'),'subtitles')
    (ROOT/'剧情核对.md').write_text(guide(full))
    print('Story',full_frames,'frames, screenplay matched.')
if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder',type=Path,nargs='?')
    parser.add_argument('--out',type=Path,default=OUT)
    mode=parser.add_mutually_exclusive_group()
    mode.add_argument('--track',action='store_true')
    mode.add_argument('--script-only',action='store_true')
    opt=parser.parse_args()
    if opt.script_only:
        (ROOT/'剧情核对.md').write_text(guide(),encoding='utf-8')
    elif opt.folder:
        build(opt.folder.resolve(),opt.out.resolve(),opt.track)
    else:
        parser.error('请给出镜头日志目录，或用 --script-only 生成无时间码的对白表。')
