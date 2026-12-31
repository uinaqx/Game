"""Export the dub sheet for the current local route. No recordings are needed.

From zero/ run python pipeline/recording_list.py --out /path/to/配音台本.csv
Times are relative to each cut or archive page. The optional field recording
plays between filter and captain. Pauses add time without a recording slot.
"""
from __future__ import annotations

import argparse
import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ROUTE = ROOT / 'game' / 'story' / 'route.json'
FIELDS = ('顺序', '章节', '镜头ID', '镜头', '台词ID', '角色', '台词', '录制读法', '情绪与动作',
          '声源', '镜内起点（秒）', '可用时长（秒）', '建议最长（秒）', '建议文件名', '出现条件')
SOURCES = {'': '现场', 'leak': '串入的通讯', 'mask': '面罩', 'radio': '无线电', 'archive': '录音回放'}
PAGES = ('leave', 'filter', 'raw', 'captain', 'chair', 'return', 'lock')
DESCRIPTIONS = {
    'open': '把枪放下', 'subject': '她在哪儿', 'farewell': '约定', 'doubt': '临死那句话',
    'relief': '松一口气', 'calm': '扶手', 'kneel': '熟悉的拐角',
    'plan': '测试地图', 'call': '谁在叫我', 'hold': '看我一眼', 'water': '递水',
}


def pages(route):
    """Match main.gd's chronological play order, including the optional page."""
    archive = {s['id']: s for s in route['records']}
    if set(archive) != set(PAGES):
        raise ValueError('缓存页有变，请核对游戏中出现的先后顺序。')
    for shot in route['cuts']:
        chapter = f"{shot['chapter']+1:02d} · {route['chapters'][shot['chapter']][0]}"
        if shot['id'] == 'cache':
            for key in PAGES:
                yield chapter, archive[key]
        elif shot.get('lines'):
            yield chapter, shot


def rows(route):
    serial = 0
    for chapter, page in pages(route):
        clip = page['id']
        archive = 'excerpt' in page
        local = .26 if archive else page['lead']
        label = page['title'] if archive else page['tag'] or DESCRIPTIONS.get(clip, clip)
        for line in page['lines']:
            key = line['uid']
            if line['at'] >= 0:
                local = line['at']
            duration = line['seconds']
            if page.get('span', 0) > 0:
                duration = min(duration, page['span'] - local - .025)
            if duration <= 0:
                raise ValueError(f'{key} 没有可用录音时间')
            start = local
            local += duration + (.35 if archive else .263)
            if line.get('hold'):
                continue
            serial += 1
            source = '实验室门禁' if line['role'] == 'gate' else SOURCES[line['channel']]
            # Leave at least 60 ms for codec rounding and end-of-take release.
            yield dict(zip(FIELDS, (
                serial, chapter, ('cache/' if archive else '') + clip, label, key, line['who'],
                line['text'], line['spoken'], line['read'], source,
                f'{start:.3f}', f'{duration:.3f}', f'{duration-.06:.3f}', f'v{key}.wav',
                '在北楼保留了现场录音' if clip == 'raw' else '主线',
            )))


def write_sheet(path, route):
    table = list(rows(route))
    if len({r['建议文件名'] for r in table}) != len(table):
        raise ValueError('重复的录音文件名')
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open('w', encoding='utf-8-sig', newline='') as fp:
        writer = csv.DictWriter(fp, fieldnames=FIELDS)
        writer.writeheader()
        writer.writerows(table)
    return len(table)


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--out', type=Path, default=ROOT / 'outputs' / '配音台本.csv')
    args = cli.parse_args()
    if args.out.suffix.lower() != '.csv':
        cli.error('输出文件名须以 .csv 结尾。')
    count = write_sheet(args.out, json.loads(ROUTE.read_text(encoding='utf-8')))
    print(f'配音台本共 {count} 句，镜内起点从每个镜头或缓存页开头算起。')
