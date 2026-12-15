"""Refresh the six embedded vector glyphs from the offline title lettering (optional)."""
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from pathlib import Path
import json
here=Path(__file__).resolve().parent
fonts=here.parents[1]/'work'/'fonts'
out={}
for source,letters in [('Title','烬月'),('Brush','墨海绘卷')]:
    font=TTFont(fonts/(source+'.woff2'))
    chars=font.getBestCmap()
    glyphs=font.getGlyphSet()
    assert font['head'].unitsPerEm==1000
    for ch in letters:
        pen=SVGPathPen(glyphs,ntos=lambda x:f"{x:g}")
        glyphs[chars[ord(ch)]].draw(pen)
        out[ch]=pen.getCommands()
text='// Six static logotype glyphs from work/fonts (see Title.LICENSE and Brush.LICENSE).\n'
text+='// Regenerate with tools/keyart/outline.py, fonttools and brotli.\n'
text+='module.exports='+json.dumps(out,ensure_ascii=False,indent=2)+';\n'
(here/'glyphs.cjs').write_text(text,encoding='utf-8')
