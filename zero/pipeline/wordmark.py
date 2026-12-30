"""Create the split title from local OFL outlines with no runtime font dependency."""
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
import os
folder=Path(__file__).resolve().parents[1]/'game/ui'
noto=Path(os.getenv('NOTO_FONTS','/usr/share/fonts/opentype/noto'))
face=TTFont(noto/'NotoSansCJK-Bold.ttc',fontNumber=2)
glyphs=face.getGlyphSet()
pieces=['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 2000 470" width="2000" height="470">']
for i,c in enumerate('零点二秒'):
    pen=SVGPathPen(glyphs)
    glyphs[face.getBestCmap()[ord(c)]].draw(pen)
    offset=16+i*480
    x=int(offset+36)
    pieces.append('<g transform="matrix(.48 0 -.036 -.48 %d 414)">'%x)
    pieces.append('<path fill="white" stroke="white" stroke-width="16" stroke-linejoin="miter" d="'+pen.getCommands()+'"/>')
    pieces.append('</g>')
pieces.append('</svg>')
(folder/'title.svg').write_text('\n'.join(pieces))
