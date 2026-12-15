"""Subset the open UI and lettering fonts for the offline build.
Pass a directory containing the .ttf and .LICENSE named below. Requires fonttools and brotli.
"""
import sys
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.subset import Subsetter,Options
root=Path(__file__).resolve().parents[1]
assets=Path(sys.argv[1]);target=root/'fonts'
corpus=''.join(p.read_text('utf-8-sig') for p in [*root.glob('*.js'),root/'ui.html',root/'subtitles'/'en.json',*root.glob('*.json'),*(root/'chapters').glob('*'),*root.glob('*.css')] if p.is_file() and p.suffix in ('.json','.txt','.js','.html','.css'))
corpus+=(root/'build.py').read_text('utf-8')
corpus+=''.join(chr(n) for n in range(32,127))+'　—〈〉《》〇一二三四五六七八九十百千卷点亮钟录岛图鉴输入前后符第集影图航海、～↑↓←→…╱╲◆◇✦・⌘'
def make(name,font,letters):
    opt=Options();opt.layout_features=[];opt.recalc_timestamp=False;opt.name_IDs=[0,1,2,3,4,5,6,13,14]
    s=Subsetter(options=opt);s.populate(text=''.join(sorted(set(letters))));s.subset(font)
    for rec in font['name'].names:
        if rec.nameID in (1,3,4,6):
            rec.string=('InkSea'+name).encode(rec.getEncoding())
    font.flavor='woff2';file=target/(name+'.woff2')
    font.save(file);print(name,len(font.getBestCmap()),file.stat().st_size,flush=True)
for src,dst,chars in [('zhimangxing','Title','烬月墨海绘卷万家灯火'),('mashanzheng','Brush',corpus)]:
    make(dst,TTFont(assets/(src+'.ttf'),recalcTimestamp=False),chars)
    (target/(dst+'.LICENSE')).write_bytes((assets/(src+'.LICENSE')).read_bytes())
make('Song',TTFont(sys.argv[2] if len(sys.argv)>2 else '/usr/share/fonts/opentype/noto/NotoSerifCJK-Regular.ttc',fontNumber=2,recalcTimestamp=False),corpus)
for src,dst in [('Regular','Sans'),('Bold','SansBold')]:
    path=Path(sys.argv[3] if len(sys.argv)>3 else '/usr/share/fonts/opentype/noto')/('NotoSansCJK-'+src+'.ttc')
    make(dst,TTFont(path,fontNumber=2,recalcTimestamp=False),corpus)
for src,dst in [('SemiBold','Air'),('ExtraBoldItalic','Rush')]:
    make(dst,TTFont(assets/('Barlow-'+src+'.ttf'),recalcTimestamp=False),''.join(chr(n) for n in range(32,127))+'×◆′″↑↓−—←→°·')
