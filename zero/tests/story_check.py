"""Validate the saved film, dialogue/audio bindings and the distribution data."""
from pathlib import Path
from collections import Counter
from hashlib import sha256
import json, sys, re, subprocess
root=Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root/'pipeline'))
from screenplay import full
game=root/'game'
book=json.loads((game/'story/route.json').read_text())
assert book==json.loads(json.dumps(full()))
keys=[q['id'] for q in book['cuts']]
s={q['id']:q for q in book['cuts']}
jobs=[q['id'] for q in s.values() if q['kind']=='job']
assert jobs==['roofs','skiff','gondola','bells','mirrors','overwatch']
assert len(s)==len(keys)==93
assert not any(q['kind']=='draft' for q in s.values())
assert [q['id'] for q in s.values() if q['kind']=='passage']==['service_stair','infirmary']
for enter, passage, leave in [('f03','service_stair','roofs'),('kit','infirmary','skiff')]:
    i=keys.index(passage)
    assert keys[i-1:i+2]==[enter, passage, leave]
assert [q['id'] for q in s.values() if q['kind']=='choice']==['watch']
assert [q['index'] for q in s.values() if q['kind']=='fight']==list(range(12))
assert [q["index"] for q in s.values() if q["kind"]=="operation"]==[14,20,15,16,17,18,21,22,19]
assert not any('pigeon' in tag or '飞鸽' in tag for tag in keys)
for names in (['holdfire','corner_a','habit','jam','strike','awake','kit','skiff','reload','corner_b','wire','iris','open','threat','trigger','clear','lighter','take','needle','awake2','cover','scar','pocket','reply','black','credits'],):
    timeline=[keys.index(z) for z in names]
    assert timeline==sorted(timeline)
idx=json.loads((game/'voice/index.json').read_text())
rows=[k for row in book['cuts']+book['records'] for k in row.get('lines',[])]
assert len(rows)==len({t['uid'] for t in rows})==106
assert [t['uid'] for t in rows if t.get('hold')]==['silence']
lines={k['uid']:k for k in rows if not k.get('hold')}
vdir=game/'voice'
assert {f.stem for f in vdir.glob('*.ogg')}=={'v'+k for k in idx}
assert not {"A019","silence","tape0"} & set(idx)
assert lines['jam0']['text']=='停手！不是我杀的——她根本没死！他们给你戴的是——'
assert lines['reply0']['text']=='明白了，长官。下一个目标是谁？'
v2=json.loads((game/'story/lines18.json').read_text(encoding='utf8'))
assert len(v2)==291 and len({key.lower() for key in v2})==291
assert v2["bridge_warning"]["text"]=="小心，前方有敌人。"
assert [key for key,line in v2.items() if not line['seconds']]==['silence']
extra=json.loads((game/'story/coast_lines.json').read_text(encoding='utf8'))
assert len(extra)==127 and not (set(v2)&set(extra))
v2.update(extra)
illustrated=json.loads((game/'story/comic_lines.json').read_text(encoding='utf8'))
assert len(illustrated)==21 and not set(illustrated)&set(v2)
v2.update(illustrated)
assert len(v2)==439
for key,line in v2.items():
    assert line['text'] and line['who'],key
    if key!='silence':assert len(line['text'])<=8.5*line['seconds']+.001,key
for row in rows:
    origin=v2[row['uid']]
    assert row['text']==origin['text'] and row['who']==origin['who'] and row['read']==origin['note']
    if not row.get('hold'):assert row['seconds']==origin['seconds']
assert [t['uid'] for t in s['kit']['lines']]==['A023','A024','A025']
assert s['kit']['lead']==3.1 and s['kit']['fx'][-1][0]==2.4
assert [s['f%02d'%n]['air'] for n in (0,1,2,3,4,5,6,10,11)]==[
    v2[k]['text'] for k in ('air0','air1','air2','chief-seen','air4','air5','air6','air10','air11')]
assert len(book['clues'])==7 and len(book['records'])==7
assert '在药房楼上' in book['records'][0]['excerpt'] or '到药房楼上' in book['records'][0]['excerpt']
assert '黄漆' in book['clues'][3][2] and '这把枪' in lines['report4']['text']
assert lines['iris0']['text']=='虹膜及生物特征匹配。欢迎回家。'
story_ui=(game/'ui/story.gd').read_text()
assert '【高危预警：手持式自毁引爆器！立刻击毙！】' in story_ui
assert '"habit"' not in story_ui.split('const SFX_LABEL',1)[1].split('}',1)[0]
assert [f[1] for f in s['habit']['fx']]==['lighter','shut','lighter','shut']
assert s['trigger']['fx'][:2]==[[0.,'red',.94],[.2,'finalshot',1.]]
assert s['open']['lines'][0]['uid']=='door_answer'
assert [line['uid'] for line in book['records'][4]['lines']][-2:]==['rec_return2','rec_return3']
assert s['pocket']['fx'][0]==[2.44,'lighter',.35]
assert s['awake']['span']==s['awake2']['span'] and s['awake']['fx']==s['awake2']['fx']
assert all(not s[q]['music'] for q in ('breathe','cover','scar','pocket','reply'))
# The worksheet covers only film and archives. Validate the field, air and
# training recordings against the same published script as those captions.
assert all(n in lines for n in ['jam0','wire0','dinner4','proof2','reply0','iris0'])
assert len(lines)==105 and all(len(t['text'])>0 and t['seconds']>=.25 for t in lines.values())
from articulation import game_manifest, check as check_dub
check_dub(game_manifest(book),vdir,idx,json.loads((vdir/'articulation.json').read_text()),
          {f.stem[1:]:f for f in vdir.glob('*.ogg')},subtitle_only='--subtitle-only' in sys.argv)
for page in book['cuts']+book['records']:
    previous_end=-1.
    for t in page.get('lines',[]):
        assert len(t['text'])<=8.5*t['seconds']+.001,('reading time',t['uid'])
        if t['at']>=0.:
            assert t['at']>=previous_end and t['at']+t['seconds']<=page['span']-.024,('shot bounds',t['uid'])
            previous_end=t['at']+t['seconds']

for k,(who,text,sec,envelope) in idx.items():
    t=lines.get(k,v2[k])
    assert (who,text)==(t['who'],t['text']),k
    assert abs(sec-len(envelope)/25)<.085 and all(0<=y<=99 for y in envelope)
    assert (vdir/('v'+k+'.ogg')).read_bytes()[:4]==b'OggS'
    if t.get('at',-1)>=0:
        part=next(q for q in s.values() if t in q.get('lines',[]))
        assert sec+t['at']<part['span']+.02,(k,sec,t['at'])
print('Story',len(lines),'lines,',len(idx),'voiced,',round(sum(x[2] for x in idx.values()),2),'seconds')
print('Playable',len(jobs),'distinct jobs,',len(s),'beats,',len(book['records']),'logs')
f=game/'sound/mix.gd'
sound_names={f.stem for f in (game/'sound').glob('*.ogg')}
cues=set(re.findall(r'"(\w+)":\s*\[',f.read_text().split('const VOICES')[0]))
aliases=set(re.findall(r'"(\w+)":',f.read_text().split('const ALIAS:=')[1].split('\n')[0]))
assert cues<=sound_names,cues-sound_names
scene_map=f.read_text().split('const SCENES:=',1)[1].split('\n}',1)[0]
loops=set(re.findall(r'"(\w+)"\s*:\s*[.0-9]',scene_map))
assert loops==sound_names-cues,loops^(sound_names-cues)
all_fx={a[1] for t in s.values() for a in t.get('fx',[])}
for script in game.rglob('*.gd'):
    all_fx.update(re.findall(r'(?:cue.emit|play_cue|_cue)\(\s*"(\w+)"',script.read_text()))
# The platoon mixer gives each gun a separate polyphony budget. Resolve
# those runtime keys to the raw clips and test every model and variant.
if 'line_' in all_fx:
    group=(game/'combat/soundscape.gd').read_text().split('static func platoon_report',1)[1]
    assert 'sim.cue.emit("line_"+key' in group and 'trim_prefix("line_")' in f.read_text()
    all_fx.remove('line_')
    all_fx.update({gun+str(i) for gun in ('carbine','sidearm','lightmg','compact') for i in (1,2,3)}|{'shotgun','sniper'})
assert not all_fx-cues-aliases,all_fx-cues-aliases
print('SFX',len(cues),'loops',len(sound_names-cues))
retained={'parry': 'a448e08ecb4d85f2abc0a661da64d15c32652f32e5fc0286c812c40e73099163', 'red': 'e467d236ea3374ad5515045aea0b27614861498ab75c8d763238376bd016b19f', 'charge': '2dacba6795180bf44acca9530db0446a36d57822cc2f58b5e79c15b3f4fc4ea3'}
def signatures(folder):
    return {f.stem:sha256(f.read_bytes()).hexdigest() for f in folder.glob("*.ogg")}
new=signatures(game/'sound')
assert {k:new[k] for k in retained}==retained,"original alerts changed"
assert len(set(new.values()))==len(new),"duplicate cue"
if (root.parent/'toy/sound').is_dir():
    old=signatures(root.parent/'toy/sound')
    assert set(old.values())&set(new.values())==set(retained.values()),"unexpected legacy sounds"
    print("Only the three intended sound files match the old release.")
print("Retained parry, red and charge files match exactly")
if '--decode' in sys.argv:
    import numpy as np
    import concurrent.futures
    def decode(path):
        f=subprocess.check_output(['ffmpeg','-nostdin','-v','error','-threads','1','-i',path,'-ar','24000','-f','f32le','pipe:1'])
        x=np.frombuffer(f,'<f4')
        rms=np.mean(x*x)**.5
        assert rms>.001 and np.max(abs(x))<1.19,(path.name,rms,np.max(abs(x)))
        if path.stem in sound_names-cues and path.parent.name=='sound':
            y=x.reshape(-1,2)
            delta=max(abs(y[0]-y[-1]))
            q=np.quantile(np.abs(np.diff(y,axis=0)),.998)
            assert delta<q*2,(path.stem,delta,q)
        if path.parent.name=='voice':assert abs(len(x)/24000-idx[path.stem[1:]][2])<.03
        return len(x)
    files=sorted(game.rglob('*.ogg'))
    with concurrent.futures.ThreadPoolExecutor(2) as work:frames=sum(work.map(decode,files))
    print('Decoded',len(files),'files,',frames,'samples')
