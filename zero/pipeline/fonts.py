"""Collect Chinese/Latin glyphs from game strings only. Requires fonttools."""
from pathlib import Path
import os
from fontTools.ttLib import TTFont
from fontTools.subset import Subsetter,Options
game=Path(__file__).resolve().parents[1]/'game'
noto=Path(os.getenv('NOTO_FONTS','/usr/share/fonts/opentype/noto'))
mono=Path(os.getenv('ZERO_MONO','/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf'))
chars=set(range(32,127))
for p in list(game.rglob('*.gd'))+list(game.rglob('*.json')):
    chars.update(ord(x) for x in p.read_text(encoding='utf8') if ord(x)>=32)
chars.update(map(ord,'◀▶▲▼◆◇◎●○×→←↑↓±“”〔〕／・「」【】…，；。！？－、：—《》￥°＋（）％★＠～１２３４５６７８９０　·'))
for kind,p,file,name in [
    ('Regular',noto/'NotoSansCJK-Regular.ttc','display.otf','ZeroTwo Regular'),
    ('Bold',noto/'NotoSansCJK-Bold.ttc','body.otf','ZeroTwo Bold'),
    ('Mono',mono,'mono.ttf','ZeroTwo Mono')]:
    ff=TTFont(p,fontNumber=2 if kind!='Mono' else -1,recalcTimestamp=False)
    points=chars if kind!='Mono' else set(range(32,127))
    opt=Options()
    opt.layout_features=[]
    opt.drop_tables+=['vhea','vmtx','VORG','BASE','FFTM']
    opt.name_IDs=[0,1,2,3,4,5,6,13,14]
    ss=Subsetter(options=opt)
    available=set(ff.getBestCmap())
    if kind=='Bold':print('Not covered',''.join(map(chr,sorted(points-available))))
    ss.populate(unicodes=points)
    ss.subset(ff)
    for nid in [1,3,4,6]:
        ff['name'].setName(name.replace(' ','-') if nid==6 else name,nid,3,1,0x409)
    dest=game/'ui'/file
    ff.save(dest)
    print(file,dest.stat().st_size)
