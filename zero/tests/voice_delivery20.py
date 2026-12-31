"""Exercise the documented volume handoff and patch naming without external files."""
from collections import Counter
import csv
import io
import json
from pathlib import Path
import sys
import tempfile
import zipfile

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT/'pipeline'))
from voice_import import delivery_archive
import voice_addendum as add
from articulation import game_manifest

def fail_zip(base):
    try:
        with delivery_archive(base):
            pass
    except (ValueError,zipfile.BadZipFile):
        return
    raise AssertionError(base)

def verify_volumes(tmp):
    # Simulate byte-split ZIP uploads. A missing middle or final volume must
    # never be accepted just because the .001 file has a valid ZIP header.
    whole=tmp/'交付.zip'
    with zipfile.ZipFile(whole,'w') as z:
        z.writestr('人声/测试.txt','校验用的本地临时文件。'*240)
    raw=whole.read_bytes()
    step=(len(raw)+3)//4
    def read(file):
        with delivery_archive(file) as z:
            assert z.testzip() is None
            return z.read('人声/测试.txt')
    full=read(whole)
    names=[tmp/(whole.name+f'.{n+1:03d}') for n in range(4)]
    for i,name in enumerate(names):
        name.write_bytes(raw[i*step:(i+1)*step])
    assert read(names[0])==full
    fail_zip(names[1])
    for n in (1,2,3):
        s=names[n].read_bytes()
        names[n].unlink()
        fail_zip(names[0])
        names[n].write_bytes(s)
    names[1].write_bytes(raw[:7])
    fail_zip(names[0])

def verify_sheet(tmp):
    dst=tmp/'补录.zip'
    add.build(dst)
    with zipfile.ZipFile(dst) as z:
        assert z.testzip() is None
        rows=[json.loads(line) for line in z.read('takes.jsonl').decode().splitlines()]
        human=list(csv.DictReader(io.StringIO(z.read('补录清单.csv').decode('utf-8-sig'))))
    cues=game_manifest()
    built=add.read(add.GAME/'voice'/'index.json')
    original=add.read(add.GAME/'sound'/'voice_pack.json')
    assert len(cues)==436 and len(original)==414 and set(original)<=set(built)
    missing=set(cues)-set(built)
    assert Counter(x['uid'] for x in rows)==Counter(missing)
    assert len(human)==len(rows)
    assert all(x not in missing for x in ('silence','tape0','A019'))
    pages={}
    for row,card in zip(rows,human):
        uid=row['uid']
        cue=cues[uid]
        assert (cue.speaker,cue.text)==(row['speaker'],row['text'])
        assert row['subtitle']==card['只朗读此列']==row['text']
        assert card['台词编号']==uid and card['角色']==cue.speaker
        assert row['voice_key'] and row['voice'] and row['model'] and row['performance']
        assert row['output_path']==card['交付文件']==f'voice_patch/v{uid}.wav'
        assert 0<row['target_ms']<row['max_ms']<round(1000*cue.allocated)
        t=row['timing']
        assert t['rehearsal_out_ms']-t['rehearsal_in_ms']==t['window_ms']==round(1000*cue.allocated)
        assert pages.get(t['clip_id'],0)<t['rehearsal_in_ms']
        pages[t['clip_id']]=t['rehearsal_out_ms']
        assert t['type']==('事件触发' if uid=='bridge_warning' else '翻页触发')
    print(f'Split volume checks, {len(cues)} independent takes, {len(built)} embedded, {len(missing)} open rows')

if __name__=='__main__':
    with tempfile.TemporaryDirectory() as d:
        verify_volumes(Path(d))
        verify_sheet(Path(d))
