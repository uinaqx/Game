"""Export the field captions by ID, using the same authored cues as the game.
Run python pipeline/field_sheet.py --check to check a distribution transcript.
"""
from collections import Counter
from pathlib import Path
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

def rows():
    names = json.loads(re.search(r'const TITLES:=(\[.*\])',(FRONT / 'routes.gd').read_text(encoding='utf-8'))[1])
    groups = json.loads((FRONT / 'field_script.json').read_text(encoding='utf-8'))
    script = json.loads((GAME / 'story/lines18.json').read_text(encoding='utf-8'))
    groups.update(json.loads((FRONT/'coast_channels.json').read_text(encoding='utf-8')))
    expansion=json.loads((GAME/'story/coast_lines.json').read_text(encoding='utf-8'))
    script.update(expansion)
    assert set(groups) == {'XX'} | {str(i+14) for i in range(len(names))}
    places = {}
    for site, scene in groups.items():
        for group in scene.values():
            for uid in group:
                assert uid in script and uid not in places,uid
                places[uid] = names[int(site)-14] if site!='XX' else '小队行动通用'
    for uid in expansion:
        if uid.startswith('eye_'):places[uid]='空中掩护'
    cues = {k for k in script if k.startswith('eye_') or re.match(r'f(1[4-9]|2[0-2]|XX)_',k)}
    assert set(places) == cues | {"bridge_warning"} | {f'A{i:03}' for i in [*range(7,15),21,22]}
    result = []
    for uid, line in script.items():
        if uid not in places:continue
        span = line['seconds']
        assert span>0 and line['who'] and line['text'],uid
        result.append([uid,places[uid],line['when'],line['who'],line['text'],f'{span:.3f}',
                       f'{span*1.13:.3f}',uid+'.wav','story/coast_lines.json' if uid in expansion else 'story/lines18.json'])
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
