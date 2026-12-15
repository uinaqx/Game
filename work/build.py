"""Build a self-contained copy or a split, on-demand desktop asset directory."""
import argparse,base64,gzip,json,re,struct
from pathlib import Path
if __package__:
    from .studio.bridge_clearance import settle_piers
else:
    from studio.bridge_clearance import settle_piers
p=Path(__file__).resolve().parent
def read(name):return (p/name).read_text('utf-8-sig')
def jsonstr(value):
    return json.dumps(value,ensure_ascii=False,separators=(',',':')).replace('</','<\\/')
def b64(b):return base64.b64encode(b).decode('ascii')
def atlas():
    land,paths,props=json.loads(read('layout.json'))
    for chapter in ['south','undertow']:
        more=json.loads(read(chapter+'.json'))
        removed=set(more['suppress'])
        props=[x for i,x in enumerate(props) if i not in removed]+more['add']
        land.extend(more['lands'])
        paths.extend(more['paths'])
    return [land,paths,props]
def pages(name):
    entries=[]
    for item in read('chapters/'+name+'.txt').strip().split('# '):
        if not item.strip():continue
        head,*paras=item.strip().splitlines()
        idx,title,by=head.split('|')
        assert int(idx)==len(entries) and paras and title and by,name
        entries.append([title,by,*[s for s in paras if s]])
    return entries
def geometry(layout):
    mesh={};chunks=[]
    for name in ['scene.bin','kingdom','beasts','myth','South','Couriers','Undertow','Guardians','Course','Citizens','Keepsakes','FieldGuide','distance']:
        a=gzip.decompress((p/(name+'.gz')).read_bytes())
        h=struct.unpack_from('<I',a)[0];entries=json.loads(a[4:4+h])
        assert not set(mesh)&set(entries),f'Duplicate mesh names in {name}'
        assert sum(m[0] for m in entries.values())*20==len(a)-h-4
        mesh.update(entries);chunks.append(settle_piers(layout,entries,a[4+h:]))
    missing={v[0] for v in layout[2]}-set(mesh)
    if missing:raise ValueError(f'Missing models {missing}')
    header=jsonstr(mesh).encode()
    return gzip.compress(struct.pack('<I',len(header))+header+b''.join(chunks),6,mtime=0)
def build(target,desktop=False,original_only=False):
    target.parent.mkdir(exist_ok=True,parents=True)
    if desktop and original_only and any((target.parent/'assets').glob('fx_*.mp3')):
        raise ValueError('Use a clean staging directory for a build without the legacy recordings.')
    def asset(name,data):
        if not desktop:return b64(data)
        path=target.parent/'assets'/name
        path.parent.mkdir(exist_ok=True)
        path.write_bytes(data)
        return './assets/'+name
    layout=atlas()
    cues=json.loads(read('voices/cue.json'))
    lines=[]
    for raw in read('chapters/voices.txt').splitlines():
        if not raw or raw.startswith('#'):continue
        tag,who,caption=raw.split('|')[:3]
        cue=cues[tag]
        lines.append([tag,cue['sid'],who,caption,cue['duration']])
    if len(cues)!=len(lines) or len({r[0] for r in lines})!=len(lines):
        raise ValueError('Voice index and screenplay are out of sync')
    data=asset('scenes.bin',geometry(layout))
    names={x[0] for x in lines}
    music=[p/'sound'/(name+'.ogg') for name in ('pursuit','estuary','coronation')]
    music+=sorted((p/'orchestra').glob('*.ogg'))
    if not original_only:music+=sorted((p/'sound').glob('fx_*.mp3'))
    for name in sorted(names):
        music.append(p/'voices'/(name+'.ogg'))
    sounds={f.stem:asset(f.name,f.read_bytes()) for f in music}
    assert len(sounds)==len(music) and all(name in sounds for name in names)
    if not original_only:assert len([n for n in sounds if n.startswith('fx_')])==9
    assets='const DATA='+jsonstr(data)+',layout='+jsonstr(layout)+',lines='+jsonstr(lines)+',sounds='+jsonstr(sounds)+',splitAssets='+jsonstr(desktop)+';'
    prints={f.stem:asset(f.name,f.read_bytes()) for f in sorted((p/'prints').glob('*.webp'))}
    books={f.stem:pages(f.stem) for f in sorted((p/'chapters').glob('*.txt')) if f.stem!='voices'}
    assets+='const prints='+jsonstr(prints)+',books='+jsonstr(books)+';'
    translated=p/'subtitles'/'en.json'
    sub=json.loads(read('subtitles/en.json')) if translated.is_file() else None
    if sub and (set(sub.get('lines',()))!=names or any(row[2] not in sub['cast'] for row in lines)):
        raise ValueError('Check translations against the voice index')
    assets+='const translations='+jsonstr(sub)+';'
    # Retain the font and asset notices in the HTML file even when it travels alone.
    license_root=p.parent/'distribution'/'licenses'
    titles={'Barlow-OFL':'Barlow', 'Kokoro-model-Apache-2.0':'Kokoro', 'Ma-Shan-Zheng-OFL':'马善政毛笔楷书',
            'Noto-Serif-CJK-OFL':'Noto Sans 与 Noto Serif CJK', 'Zhi-Mang-Xing-OFL':'志莽行书', 'meshoptimizer-MIT':'meshoptimizer'}
    notices=[[title,(license_root/(key+'.txt')).read_text('utf-8-sig')] for key,title in titles.items()]
    assets+='const assetNotices='+jsonstr(notices)+';'
    page=read('ui.html')
    for ext in ['css','js']:
        for file in sorted(p.glob('*.'+ext)):
            marker='/*'+file.stem+'*/'
            if marker not in page:
                raise ValueError('Missing template hook for '+file.name)
            page=page.replace(marker,read(file.name))
    pending=re.findall(r'/\*([A-Za-z][A-Za-z0-9]+)\*/',page)
    if pending!=['assets']:raise ValueError('Unresolved template hooks: '+str(pending))
    # A resting pointer can be above an unrelated action when a dialog opens or the
    # controller moves. Only real pointer motion changes the selected menu item.
    before,after=page.split('</style>',1)
    page=before.replace(':hover',':hover:where(:not(.menuTarget),.sel)')+'</style>'+after
    for file in sorted((p/'fonts').glob('*.woff2')):
        loc=asset(file.name,file.read_bytes())
        page=page.replace('@@'+file.stem+'@@',loc if desktop else 'data:font/woff2;base64,'+loc)
    for file in sorted((p/'interface').glob('*.webp')):
        loc=asset('ui_'+file.name,file.read_bytes())
        page=page.replace('@@'+file.stem+'@@',loc if desktop else 'data:image/webp;base64,'+loc)
    if re.search(r'@@[a-zA-Z]+@@',page):
        raise ValueError('Missing font or interface resource')
    page=page.replace('/*assets*/',assets)
    if desktop:
        start,end=page.index('<script>'),page.index('</script>')
        (target.parent/'game.js').write_text(page[start+8:end],encoding='utf-8')
        page=page[:start]+'<script src="./game.js"></script>'+page[end+9:]
    target.write_text(page,encoding='utf-8')
    print(target,target.stat().st_size,'bytes,',len(layout[0]),'islands,',len(sounds),'recordings')
if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--desktop',type=Path,metavar='DIRECTORY')
    parser.add_argument('--output',type=Path,help='Write the standalone game to this path')
    parser.add_argument('--original-only',action='store_true',help='Omit the nine legacy recordings')
    args=parser.parse_args()
    if args.desktop and args.output:parser.error('Choose either --desktop or --output')
    dest=p.parent/'outputs'
    if args.original_only:dest=dest/'original-only'
    target=args.desktop/'index.html' if args.desktop else args.output or dest/'烬月.html'
    build(target,bool(args.desktop),args.original_only)
