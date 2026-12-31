"""Build the desktop voice_patch pickup sheet and one JSON object per new take.
The script reads the actual page order and skips takes already in the game.
"""
import argparse
import csv
import io
import json
import re
import zipfile
from collections import Counter
from pathlib import Path

GAME = Path(__file__).resolve().parents[1]/'game'
STORY = GAME/'story'
PROFILES = {
    '周恪': ('zhou_ke', 'qwen-audio-3.1-tts-plus', 'xunanchuan_v3.1',
           '男声，约三十岁。中低音，贴近说话，胸声结实，字头略带干涩，收尾短。',
           '受过训练的行动员，许棠的恋人。跟邵宁从小一起长大。'),
    '邵宁': ('shao_ning', 'qwen-audio-3.1-tts-flash', 'longshao_v3.1',
           '男声，约三十岁。明亮中音，口腔前部共鸣，辅音灵活，有点鼻腔笑意，带北方口语感。',
           '周恪的老搭档。知道什么时候该催他，什么时候该开个玩笑。'),
    '郑班长': ('zheng', 'qwen-audio-3.1-tts-flash', 'longhan_v3.1',
           '男声，四十岁上下。宽厚靠前的中低音，爆发力强，节奏有棱角，方位字特别清楚。',
           '指挥地面班组，协调岸上炮火。担心前线伤员，要尽快把人撤到渡轮上。'),
}
MOODS = {
    'panel_card':'郑重托付', 'panel_pocket':'安抚后催促', 'panel_watch':'压低声线，警惕',
    'panel_tower':'当机立断', 'bridge_warning':'突然察觉危险', 'panel_board':'故作轻松',
    'panel_medicine':'苦笑，有点走神', 'panel_nausea':'关切而熟稔', 'panel_head':'干脆利落',
    'panel_stairs':'气喘，试探着呼叫', 'panel_chase':'急切，回头叮嘱',
    'panel_stain':'诧异，慢慢放下戒心', 'panel_road':'着急，仍然镇定',
    'panel_join':'惦记伤员', 'panel_ride':'意会，笃定', 'panel_feed':'轻声拉他回神',
    'panel_reverse':'怔住，难以置信', 'panel_eyes':'带笑催人', 'panel_smoke':'突然警觉',
    'panel_answer':'亲近，带点安慰', 'panel_echo':'害怕，试着问出口', 'panel_rest':'温和，毫不犹豫',
}
ROUTE_NAMES = {
    'f14':'货运机场撤离，前往引航楼', 'f16':'离开早市，乘船前往干船坞',
    'roofs':'天台追击后，下消防梯与邵宁汇合', 'mirrors':'光路解锁后，进入海堤温室',
    'f18':'走出温室，加入撤离车队', 'overwatch':'空中掩护结束，抵达白塔渡场',
    'lift_up':'升降机到顶，抵达海岬雷达站',
}
FIELDS = {'uid':'台词编号','chapter':'幕次','scene':'场景','trigger':'触发与动作','start':'本页或事件起点后（秒）',
          'speaker':'角色','text':'只朗读此列','emotion':'语气','direction':'表演提示','pronunciation':'读音',
          'voice_profile':'音色','character':'人物关系','target_ms':'建议时长（毫秒）','max_ms':'交付上限（毫秒）',
          'model':'原配模型','voice':'原配音色名','output_path':'交付文件'}

def read(path):
    return json.loads(path.read_text(encoding='utf-8'))

def pages():
    src=(STORY/'interlude.gd').read_text(encoding='utf-8')
    def block(name):
        return json.loads(re.search(r'const '+name+r':=(\{.*?\n\})',src,re.S)[1])
    leaves=block('LEAVES')
    for origin,route in block('ROUTES').items():
        if origin=='f14':
            opening=read(GAME/'front'/'field_script.json')['15']['opening']
            yield 'f15','桥面救援 · 绞盘','踏上桥面，邵宁看见救援车旁的敌人',320,opening
        for no,key in enumerate(route['pages'],1):
            place,where,keys=leaves[key]
            yield key,place+' · '+where,ROUTE_NAMES.get(origin,'进入机场')+f'，第{no}页',150 if no==1 else 130,keys

def pickups():
    planned=read(STORY/'comic_lines.json')
    lines=read(STORY/'lines18.json')
    planned['bridge_warning']=lines['bridge_warning']
    lines.update(read(STORY/'coast_lines.json'))
    lines.update(planned)
    included=read(GAME/'voice'/'index.json')
    script=[]
    def context(key):
        return {'id':key,'speaker':lines[key]['who'],'line':lines[key]['text']}
    for page,scene,trigger,start,keys in pages():
        for n,key in enumerate(keys):
            row=lines[key]
            span=round(1000*row['seconds'])
            if key in planned and key not in included:
                actor=row['who']
                voice_key,model,voice,profile,role=PROFILES[actor]
                target,limit=round(span*.86),span-60
                text=row['text']
                mood=MOODS[key]
                note=row['note']+'。'
                speak='周恪读作 zhōu kè。' if '周恪' in text else ('阿宁读作 ā níng。' if '阿宁' in text else '')
                acting=f'普通话，{profile}{mood}。{note}{speak}建议约 {target/1000:.3f} 秒，控制在 {limit/1000:.3f} 秒以内。只录单人干声，保留自然气口。'
                script.append(dict(version='2.0.0',locale='zh-CN',uid=key,speaker=actor,voice_key=voice_key,
                    model=model,voice=voice,text=text,subtitle=text,
                    chapter='第一幕' if page in ('flyover','lookout','f15','market','quay','escape','yard') else '第三幕',
                    scene=scene,performance=acting,voice_profile=profile,character=role,emotion=mood,direction=note,
                    pronunciation=speak,target_ms=target,max_ms=limit,output_path=f'voice_patch/v{key}.wav',
                    channel_for_post='现场',trigger=trigger if page=='f15' else trigger+'，'+row['when'],start=f'{start/1000:.3f}',
                    timing=dict(clip_id=page,clip_in_ms=None,clip_out_ms=None,type='事件触发' if page=='f15' else '翻页触发',
                                window_ms=span,rehearsal_in_ms=start,rehearsal_out_ms=start+span),
                    context_before=context(keys[n-1]) if n else None,context_after=context(keys[n+1]) if n+1<len(keys) else None))
            start+=span+90
    if Counter(r['uid'] for r in script)!=Counter(set(planned)-set(included)):
        raise ValueError('漫画页与补录清单的台词编号不一致')
    return script

def build(dest):
    rows=pickups()
    buffer=io.StringIO(newline='')
    writer=csv.writer(buffer)
    writer.writerow(FIELDS.values())
    for row in rows:writer.writerow(row[k] for k in FIELDS)
    api=''.join(json.dumps(item,ensure_ascii=False,separators=(',',':'))+'\n' for item in rows)
    help_text=f'''《零点二秒》2.0.0  补录说明

本表只列游戏里尚无录音的 {len(rows)} 句。角色和音色沿用上一次百炼配音。游戏已内置原来的录音，补录时不用重做。

交给配音模型
把 takes.jsonl 交给负责调用配音 API 的模型，每行是一个独立的台词任务。只读 text。参考 speaker、model、voice、performance 和上下句，不要把说明、角色名、时间、标点念出来。沿用原声线，交付单人干声，不加音乐、底噪、无线电滤镜或混响。建议 24 kHz、单声道、16 位 PCM WAV。建议时长和交付上限都包含首尾留白。超时请重录。

时间
漫画由玩家翻页。时间从本页显示开始估算，首句稍等再播，回翻可重听，提前翻页会停止前一页。消防梯可能先等前一句现场通话讲完。桥头警告从桥面开场事件计算。不要按整局累计时间拼一条长音轨。

在 Windows 试听
按 output_path 的文件名保存到 voice_patch 文件夹。把整个文件夹放在游戏 EXE 同一级，重启游戏。也可以放在 %APPDATA%\\zero-point-two\\voice_patch 里，该位置优先。不需要覆盖游戏文件。可以先试一两句。支持同名 Ogg Vorbis，优先读取 .ogg，单文件不超过 4 MiB。缺失、超出游戏时窗或格式不支持的文件会保留字幕。移走补录文件并重启即可还原。

正式打包
在源码的 zero 目录内运行 python pipeline/articulation.py --recordings 录音目录，再运行 python pipeline/articulation.py --check。重新导入 Godot 工程并导出。网页发布包只能用重新导出的内置配音。
'''
    dest.parent.mkdir(parents=True,exist_ok=True)
    with zipfile.ZipFile(dest,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as f:
        f.writestr('补录说明.txt',help_text.replace('\n','\r\n').encode('utf-8-sig'))
        f.writestr('补录清单.csv',buffer.getvalue().encode('utf-8-sig'))
        f.writestr('takes.jsonl',api.encode('utf-8'))
        f.writestr('voice_patch/',b'')
    print(f'{len(rows)} pickups, {dict(Counter(r["speaker"] for r in rows))}')

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('out',type=Path)
    build(p.parse_args().out)
