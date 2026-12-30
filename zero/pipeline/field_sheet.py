"""Export unreleased and conditional field captions for the recording team.
Run from zero with python pipeline/field_sheet.py or add --check to verify.
The script is read-only for game/ and never adds audio to a build.
"""
from pathlib import Path
from collections import Counter
import argparse
import csv
import io
import json
import re

HERE = Path(__file__).resolve().parent
GAME = HERE.parent / 'game'
FRONT = GAME / 'front'
CSV = HERE / '小队通话.csv'
HEAD = ['通话ID','地点','出现条件','角色','台词','默认显示秒数','大字显示秒数','建议文件名','原文位置']
EVENT = {'opening':'进入现场','help':'接敌提醒','first':'完成第一项协作','second':'完成第二项协作',
         'heavy':'重装兵出现','heavy_down':'重装兵倒下','escort':'空中掩护到达','rest1':'从第一次协作后恢复',
         'rest2':'从第二次协作后恢复','leave':'撤出前','bridge':'主线衔接','prep':'队友准备协作',
         'order':'队友接令或回应','aid':'中弹或求援'}

def rows():
    def read(p):
        return p.read_text(encoding='utf-8')

    names = json.loads(re.search(r'const TITLES:=(\[.*\])',read(FRONT/'routes.gd'))[1])
    script = json.loads(read(FRONT/'field_script.json'))
    op = read(FRONT / 'operation.gd')
    prep = json.loads(re.search(r'const PREP:=(\[.*?\]\])',op,re.S)[1])
    handoff = dict(re.findall(r'if sim.index==(\d+):field_radio.bridge\((.*?)\)',read(GAME/'main.gd')))
    assert len(names)==len(script)==len(prep) and len(handoff)==2
    result = []
    counts = Counter()

    def emit(site,kind,actor,line,src):
        tag = f'f{site}_{kind}'
        counts[tag] += 1
        uid = f'{tag}_{counts[tag]:02}'
        place = names[int(site)-14] if site != 'XX' else '小队行动通用'
        span = min(4.62,max(1.82,.84+.149*len(line))) * (.87 if kind=='order' else 1.)
        result.append([uid,place,EVENT[kind],actor,line,f'{span:.3f}',f'{span*1.13:.3f}',uid+'.wav',src])

    for i,site in enumerate(script):
        assert int(site)==i+14
        if site in handoff:
            emit(site,'bridge',*json.loads('['+handoff[site]+']'),'main.gd')
        for key,lines in script[site].items():
            for actor,line in lines:
                emit(site,key,actor,line,'front/field_script.json')
        for line in prep[i]:
            emit(site,'prep','邵宁',line,'front/operation.gd')
    for actor,line in re.findall(r'radio.emit\("([^"]+)","([^"]+)"\)',op):
        emit('XX','aid' if '拉我一把' in line else 'order',actor,line,'front/operation.gd')
    for expr in re.findall(r'_say\(sim,(.+)\)',read(FRONT/'partner.gd')):
        for line in re.findall('"([^"]*?[一-龥][^"]*)"',expr):
            emit('XX','aid' if '拉我一把' in line or '中弹了' in line else 'order','邵宁',line,'front/partner.gd')
    assert len({r[0] for r in result})==len(result)
    assert len([r for r in result if r[-1].endswith('json')])==109
    return result

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--check',action='store_true')
    opt=p.parse_args()
    lines=rows()
    buf=io.StringIO(newline='')
    csv.writer(buf).writerows([HEAD,*lines])
    raw=buf.getvalue().encode('utf-8-sig')
    if opt.check:
        if raw!=CSV.read_bytes():raise SystemExit('Run python pipeline/field_sheet.py to update the field transcript')
    else:
        CSV.write_bytes(raw)
    print(f'{len(lines)} field cues, {dict(Counter(r[3] for r in lines))}')

if __name__=='__main__':main()
