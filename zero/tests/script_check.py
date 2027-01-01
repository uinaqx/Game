"""Check the silent cut and the corresponding live-action recording sheet.

Usage from zero/: python -B tests/script_check.py [--csv /path/to/配音台本.csv]
"""
import argparse
import csv
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT/'pipeline'))
from articulation import manifest
from recording_list import ROUTE, FIELDS, PAGES, write_sheet


def validate(path, route):
    with path.open('r', newline='', encoding='utf-8-sig') as source:
        data = list(csv.DictReader(source))
    clips = {s['id']: s for s in route['cuts']}
    docs = {s['id']: s for s in route['records']}
    assert [s['id'] for s in route['cuts'] if s['kind'] == 'logs'] == ['cache']
    assert set(PAGES) == set(docs)
    assert set(FIELDS) == set(data[0])
    cues = manifest(route)
    assert len(cues) == len(data) == len({r['台词ID'] for r in data}) == 103
    assert sum(r['出现条件'] == '在北楼保留了现场录音' for r in data) == 1
    assert 'silence' not in cues
    pause = clips['explain']['lines'][1]
    assert [t['uid'] for t in clips['explain']['lines']] == [
        'explain0','silence','explain1','explain2','explain3','explain4']
    assert pause['hold'] and pause['role']=='he' and pause['who']=='周恪'
    assert pause['text']=='……' and pause['spoken']=='' and pause['seconds']>0
    assert len({r['角色'] for r in data}) == 7
    assert sum(r['建议文件名'] == 'vwire_armor.wav' for r in data) == 1
    for seq, r in enumerate(data, 1):
        uid = r['台词ID']
        cue = cues[uid]
        assert r['建议文件名'] == f'v{uid}.wav'
        assert int(r['顺序']) == seq
        assert r['角色'] == cue.speaker and r['台词'] == cue.text, uid
        assert r['录制读法'] and r['情绪与动作'] and r['声源']
        assert r['录制读法'] == r['台词'] or 'S+' in r['台词']
        if 'S+' in r['台词']:
            assert '艾斯加' in r['录制读法']
        assert abs(float(r['可用时长（秒）']) - cue.allocated) < .0001, uid
        assert 0 < float(r['建议最长（秒）']) < cue.allocated
        assert r['出现条件'] == ('在北楼保留了现场录音' if r['镜头ID']=='cache/raw' else '主线')
        assert all(not v.startswith(('=', '+', '-', '@', '\t')) for v in r.values())
    expected = []
    speed = []
    for shot in clips.values():
        if shot['kind'] == 'logs':
            for key in PAGES:
                expected += docs[key]['lines']
        else:
            expected += shot.get('lines', [])
    assert [t for t in expected if t.get('hold')] == [pause]
    assert [t['uid'] for t in expected if not t.get('hold')] == [r['台词ID'] for r in data]
    by_key = {r['台词ID']: r for r in data}
    for shot in list(clips.values()) + list(docs.values()):
        is_doc = 'excerpt' in shot
        if not shot.get('lines'):
            continue
        cursor, last = .26 if is_doc else shot['lead'], 0.
        for t in shot['lines']:
            assert t['text'].endswith(('。', '！', '？', '……', '——')), t
            start = t['at'] if t['at'] >= 0 else cursor
            assert start >= last
            if not t.get('hold'):
                item = by_key[t['uid']]
                assert abs(start - float(item['镜内起点（秒）'])) < .0001
                assert item['镜头ID'] == ('cache/' if is_doc else '') + shot['id']
            assert len(t['text'])/t['seconds'] <= 8.5, t
            if t['text'].endswith('——'):assert t['uid']=='jam0'
            last = start + t['seconds']
            cursor = last + (.35 if is_doc else .263)
        if shot.get('span'):
            assert last <= shot['span']-.024, shot['id']
        if is_doc:
            assert len(shot['title']) != 4, shot['title']
            # The entire transcript, including the summary paragraph, is visible.
            # Count all punctuation, not only pronounced syllables.
            chars = len(shot['excerpt']) + sum(len(t['text']) for t in shot['lines'])
            speed.append(chars/max(cursor+.57,chars/6.5+.6))
    assert max(speed) < 6.5
    assert clips['awake']['span'] == clips['awake2']['span']
    assert clips['trigger']['fx'][1][:2] == [.2, 'finalshot']
    assert clips['wire']['span'] == 5.76 and clips['reply']['lines'][0]['at'] == 2.2
    assert [clips['f%02d'%i]['place'] for i in range(6, 12)] == [
        '潮闸码头','七号转运廊','装卸井大厅','下层泵站','内环走廊','密室前厅']
    assert '交火' in clips['f06']['hint'] and '警报' in clips['f06']['hint']
    print(f"Dub sheet {len(data)} lines, {len(docs)} reports, "
          f"peak reading speed {max(speed):.3f} chars/s including report summaries")


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--csv', type=Path)
    args = parser.parse_args()
    route = json.loads(ROUTE.read_text('utf-8'))
    with TemporaryDirectory() as tmp:
        target = Path(tmp) / '配音台本.csv'
        write_sheet(target, route)
        validate(target, route)
        if args.csv:
            assert args.csv.read_bytes() == target.read_bytes(), 'outdated recording sheet'
