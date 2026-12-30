"""Original cut silhouettes, visor, fold-away helmet, patrol and heavy shells.
Shape colour and stepped planes separate each person at gameplay distance.
"""
if __package__:from .blocks import shade
else:from blocks import shade
HAIR,LOCK,RUBBER,METAL,LENS,LAMP,CLOTH,GLINT,COMPOSITE=range(2,11)
PALE='b4d7dc'
def style(m,k):
    B=m.box; L=m.lock
    c,base,lit,gloss={
        'hero':('191c28','262736','373741','454451'),
        'doctor':('321e26','542e34','6a3939','874847'),
        'commander':('3c4149','585c62','80838a','afb0ac'),
        'chief':('181a1e','262429','393136','53454a')}[k]
    w={'hero':357,'doctor':351,'commander':355,'chief':364}[k]
    # An unbroken cap and a darker underlayer. From the rear these read
    # as a simplified haircut with an asymmetric split over the nape.
    B((0,240,1),(w,73,306),base,HAIR,7)
    B((0,142,111),(w-5,197,89),c,HAIR,6)
    B((0,179,143),(w-3,165,37),base,LOCK,5,2)
    for s in (-1,1):
        edge=s*(w/2-12)
        B((edge,174,19),(28,133,250),c,HAIR,5)
        B((edge+s*2,198,25),(33,107,243),base,HAIR,4,1)
        B((edge,134,-97),(27,97,69),c,HAIR,4,2)
        B((edge+s*3,172,-108),(32,93,56),base,LOCK,4,2)
        B((edge+s*8,151,81),(21,119,80),c,LOCK,4,1)
        B((edge+s*9,190,128),(20,117,51),lit,HAIR,3,0)
    if k=='hero':
        # Short crop over the left temple and a swept, offset three-step quiff.
        B((-63,268,0),(205,64,288),base,HAIR,6,3,(0,0,4))
        B((95,262,7),(153,49,306),lit,HAIR,5,2,(0,0,-4))
        L([(-177,258),(-93,308),(42,294),(82,246),(24,220),(-167,204)],-169,-53,base)
        L([(-155,237),(-28,300),(53,274),(-28,199),(-132,193)],-182,-148,lit,2)
        L([(-61,220),(68,289),(113,247),(19,198),(-63,184)],-190,-138,base)
        L([(-27,224),(39,289),(104,286),(49,231)],-186,-151,lit,2)
        L([(69,269),(112,274),(180,246),(173,155),(135,165)],-171,-71,c)
        L([(101,267),(141,269),(182,232),(175,196),(158,183)],-175,-87,base,1)
        L([(-173,233),(-127,226),(-130,137),(-166,149)],-154,-75,c)
        L([(-150,209),(-111,235),(-105,204),(-133,172)],-173,-143,base,1)
        L([(-145,247),(-66,283),(-32,284),(-105,249)],-184,-182.3,gloss,0)
        L([(13,260),(65,287),(78,282),(34,258)],-190,-186.5,gloss,0)
        B((-55,52,131),(181,60,41),c,HAIR,4,2)
        B((76,71,143),(117,82,28),c,LOCK,3,1)
        for i in range(5):
            B(((i-2)*61,142+(i%2)*18,161.4),(54,95-i*5,6),lit if i in (1,4) else base,LOCK,2,0,(0,0,-4))
    elif k=='doctor':
        # Claret bob with the left side tucked behind the ear, a small
        # brass barrette and a continuous angular curved-under silhouette.
        B((0,115,124),(366,285,87),base,HAIR,7)
        B((-59,263,0),(208,60,277),base,HAIR,6,3,(0,0,5))
        B((78,271,2),(182,55,275),lit,HAIR,6,2,(0,0,-6))
        B((153,116,19),(67,252,276),base,HAIR,5)
        B((161,90,-113),(47,250,102),c,LOCK,6,3,(0,0,2))
        B((-158,110,80),(60,270,124),c,LOCK,6)
        L([(-182,243),(-47,307),(26,291),(-47,220),(-136,163),(-179,175)],-168,-52,base)
        L([(-190,187),(-164,242),(-48,294),(-15,288),(-138,183)],-178,-145,lit,2)
        L([(-117,209),(-53,284),(66,298),(139,253),(105,217),(21,192)],-174,-98,lit)
        L([(-105,195),(-79,241),(39,289),(87,259),(14,207)],-186,-153,base,2)
        L([(36,285),(101,290),(177,252),(192,140),(126,190)],-181,-114,base)
        L([(123,239),(176,223),(186,23),(145,-41),(128,18)],-171,-67,lit,2)
        L([(145,201),(183,176),(182,27),(152,-19)],-176,-141,base,1)
        L([(-181,207),(-122,195),(-147,128),(-175,103)],-153,-78,c)
        B((-151,196,-176),(57,12,9),'bd8049',METAL,2,2,(0,0,36))
        B((-159,186,-181),(27,6,5),'f9d393',LAMP,1,1,(0,0,36))
        for i in range(7):
            x=(i-3)*49
            B((x,111,163+(i%2)*3),(51,277-abs(i-3)*11,23),lit if i in (1,5) else base,LOCK,4,1,(0,0,(i-3)*.67))
            B((x+3,181,180),(16,85-i*4,4),lit,LOCK,1,0,(0,0,-4))
        L([(-78,247),(22,283),(35,282),(5,265),(-65,245)],-187.7,-185,gloss,0)
        L([(119,222),(148,212),(154,199),(128,211)],-183,-178,lit,0)
    elif k=='commander':
        # Neat silver temples, square hairline and a high, sculpted part.
        B((7,275,-9),(304,57,286),lit,HAIR,7,3,(0,0,-3))
        L([(-173,237),(-149,288),(10,312),(91,297),(94,224),(-134,212)],-171,-76,lit)
        L([(-124,220),(-78,278),(82,293),(85,249),(9,220)],-181,-148,base,2)
        L([(104,281),(140,279),(178,252),(172,174),(131,189)],-168,-47,base)
        L([(-179,223),(-141,202),(-154,141),(-173,157)],-157,-55,base,1)
        for s in (-1,1):
            B((s*171,155,-58),(23,115,141),lit,LOCK,3,2)
            B((s*175,138,-84),(19,89,94),gloss,LOCK,2,1)
            B((s*143,195,-153),(37,34,17),lit,LOCK,2,1,(0,0,-s*21))
            for i in range(3):B((s*(176+i*2),138+i*16,-129),(19,7,10),base,LOCK,1,0)
        for i in range(3):
            B((-26+i*22,243+i*19,-182),(148-i*20,4,4),gloss,LOCK,1,0,(0,0,9))
        B((-26,189,161),(250,111,9),base,LOCK,3,1)
    else:
        # The chief's hair stays close to the skull so the combat shell can drop.
        B((0,268,-17),(334,37,252),base,HAIR,5)
        L([(-181,204),(-158,278),(136,278),(175,240),(164,187),(80,189)],-161,-116,base)
        B((0,256,-156),(286,48,18),lit,HAIR,4,2)
        for i in range(10):
            B((-146+i*32,222+i%3*4,-162),(28,35,8),c if i%2 else base,HAIR,2,1)
            B((-146+i*32,267,-165),(19,31,5),gloss,LOCK,2,0)
        for s in (-1,1):
            B((174*s,98,-68),(28,92,30),c,LOCK,3,2)
            B((169*s,99,-116),(22,86,25),base,LOCK,3,1)
    # Pixel-scale worn planes on the outer temple and crown, visible in close-ups.
    for s in (-1,1):
        for i in range(3):
            B((s*(w/2+5),205+i*12,-23+i*27),(3,6,58),lit,LOCK,.8,0,(-15,0,0))

def gear(m,k):
    B=m.box;L=m.lock
    dark='15202a'; seam='0e151e'; soft='243642'; alloy='536978'
    if k=='visor':
        # Three lens panes meet on a dark joint. A notch along the underside
        # and a pair of inset amber sensors form the operator's optical kit.
        B((0,105,-173),(347,90,32),dark,RUBBER,6)
        B((0,105,-187),(320,76,13),'1b4251',LENS,4)
        B((0,146,-182),(325,8,13),'637584',METAL,2)
        B((0,63,-181),(292,8,12),'1d3442',METAL,2)
        B((0,64,-192),(52,14,9),dark,RUBBER,2)
        B((0,69,-196),(19,3,3),'9fb7be',METAL,.5)
        for s in (-1,1):
            B((171*s,102,-159),(38,78,62),soft,METAL,6,3,(0,s*11,0))
            B((170*s,104,-191),(32,52,8),dark,RUBBER,2)
            B((169*s,99,-195),(17,10,3),'eb993a',LAMP,1)
            B((184*s,106,-56),(28,49,200),dark,RUBBER,4)
            B((188*s,115,93),(21,34,172),dark,RUBBER,3)
            B((192*s,109,-64),(31,62,122),alloy,METAL,4)
            B((205*s,110,-66),(12,42,62),soft,COMPOSITE,2)
            B((211*s,110,-59),(4,18,27),'92dbec',LAMP,1)
            for i in range(3):B((s*210,105+i*9,-105),(4,4,17),seam,RUBBER,.6)
        B((0,114,169),(373,34,14),dark,RUBBER,2)
        B((0,115,175),(84,46,16),soft,METAL,3)
        B((0,114,184),(50,6,4),'70bdc3',LAMP,1)
        return
    if k=='earpiece':
        for s in (-1,1):
            B((s*192,96,-12),(36,96,80),seam,RUBBER,7)
            B((s*211,93,-12),(22,77,60),'465761',METAL,3)
            B((s*222,98,-12),(9,51,42),dark,COMPOSITE,3)
            B((s*227,102,-12),(3,9,22),'ed853c',LAMP,1)
        B((181,57,-78),(14,14,130),soft,METAL,2,3,(0,-21,0))
        B((134,42,-147),(73,14,16),soft,METAL,2,3,(0,13,16))
        B((96,32,-157),(53,21,26),dark,RUBBER,4)
        return
    chief=k=='helmet';big=k=='heavy'
    shell='263441' if big else '344b5b' if chief else '606c62'
    rim='465666' if big else '586879' if chief else '819183'
    stripe='e66743' if big else 'ffb54d' if chief else 'f29a44'
    if not chief:
        B((0,102,0),(350,306,301),dark,RUBBER,7)
        B((0,127,-147),(359,138,37),seam,RUBBER,5)
        B((0,110,-164),(330,79,17),'294655',LENS,4)
        B((0,43,-160),(344,53,36),shell,COMPOSITE,5)
        B((0,4,-161),(319,95,44),soft,COMPOSITE,6)
        B((0,9,-179),(168,78,31),shell,COMPOSITE,4)
        B((0,-28,-148),(267,37,48),dark,RUBBER,6)
        for s in (-1,1):
            B((s*129,29,-177),(58,83,24),shell,COMPOSITE,4,3,(0,0,s*12))
            B((s*161,108,-173),(29,82,18),soft,METAL,3)
            B((s*139,99,-172),(17,12,6),stripe,LAMP,1)
        for i in range(4):
            B((0,31-13*i,-195),(114-i*6,6,6),seam,RUBBER,.9)
        if big:
            B((0,11,-198),(26,76,13),alloy,METAL,2)
            for s in (-1,1):
                B((s*107,107,-175),(20,60,9),seam,METAL,2)
                B((s*134,-4,-185),(37,65,44),dark,METAL,3)
                for i in range(3): B((134*s,12-i*14,-209),(22,5,5),rim,METAL)
    height=268 if not chief else 304
    B((0,height-35,0),(378,100,341),shell,COMPOSITE,8)
    B((0,height+4,0),(323,39,307),rim,COMPOSITE,6)
    B((0,height-68,-153),(392,30,82),dark,RUBBER,5)
    B((0,height-58,-159),(387,29,87),shell,COMPOSITE,4)
    B((0,height-39,-170),(110,66,32),dark,RUBBER,4)
    B((0,height-36,-184),(76,46,17),rim,METAL,3)
    B((0,height-37,-193),(42,20,5),soft,METAL,1)
    for s in (-1,1):
        B((181*s,height-98,17),(30,150,257),shell,COMPOSITE,5)
        B((193*s,height-92,47),(19,70,175),rim,METAL,4)
        B((194*s,height-97,-122),(17,111,34),shell,METAL,3)
        B((196*s,height-90,-127),(19,29,40),stripe,COMPOSITE,3)
        B((132*s,height-47,-172),(86,15,7),stripe,COMPOSITE,1)
        for j in range(3):B((203*s,height-86,-12+j*39),(4,21,19),dark,COMPOSITE)
    B((0,height-78,131),(367,164,93),shell,COMPOSITE,6)
    B((0,height-86,178),(208,44,12),dark,RUBBER,3)
    B((0,height-85,185),(75,8,4),stripe,LAMP,1)
