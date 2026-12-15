"""Jointed masks, sea creatures and couriers. See also work/southern.js.
Blender coordinates are generated from the same parent-relative joints used by the game.
"""
from pathlib import Path
exec((Path(__file__).parent/'library.py').read_text('utf-8'))
pack='Couriers'
r.seed(93241)
lr=[(-1,'L'),(1,'R')]
def joint(tag,pt=(0,0,0),parent='body'):
    start(prefix+'_'+tag,tuple(pt),prefix+'_'+parent if parent else '')
def pupil(p,w,c=fire):
    x,y,z=p
    orb(p,(w*1.36,w*.96,w*.87),gold,1)
    orb((x,y,z-w*.27),(w*1.27,w*.87,w*.87),ink,3)
    orb((x,y,z-w*.66),(w*.72,w*.65,w*.72),c,2)
    orb((x,y,z-w*1.27),(w*.13,w*.46,w*.18),void)
    orb((x-w*.22,y+w*.31,z-w*1.23),(w*.124,)*3,pearl,2,6,3)
def bossSeal(h,d):
    joint('aureole',(0,h,d))
    seal(o,1.16,fire)
    for j in range(16):
        a=j*T/16;v=pt(cos(a),sin(a),0)
        spike(v*1.22,v*(1.69 if j%4==0 else 1.39),.057,gold)
        orb(v*1.164,(.068,)*3,celadon,2,5,3)

# 铎, the dockmaster. Bell on the back, eight stilt legs, two hinged shell claws.
prefix='carapace'
joint('body',(0,1.52,0),'')
lathe(o,[(-.68,.78,.63),(-.49,1.35,1.03),(-.21,1.63,1.27),(-.16,1.75,1.28),(.01,1.75,1.32),(.11,1.72,1.34),(.3,1.64,1.21),(.76,1.13,.96),(.89,.7,.75)],[iron,indigo,gold,bronze,fire,lacquer,red,russet],3,18,.045)
for j in range(20):
    a=j*T/20;p=pt(sin(a)*1.74,.105,cos(a)*1.32)
    orb(p,(.071,)*3,gold,1,6,4)
    if abs(sin(a))>.62:
        horn(p,p+pt(.23*sin(a),.49,.22),p+pt(.69*sin(a),.71,.69),.179,gold,1,5,5)
for s,l in lr:
    for k in range(4):
        z=.717*k-1.07
        p=pt(s*(1.31-.061*abs(z)),.147,z)
        rod(p,p+pt(-.56*s,.53,.16),.063,gold,1,5)
joint('head',(0,.224,-1.14))
lathe(o,[(-.49,.37,.21),(-.22,.58,.29),(.26,.61,.43),(.61,.391,.26),(.67,.114,.18)],[bronze,ink,jade,gold],3,12)
for s,l in lr:
    p=pt(.54*s,.37,-.24);q=p+pt(s*.231,.36,-.072)
    rod(p,q,.117,gold,1,7)
    pupil(q,.192,celadon)
    horn((s*.19,-.14,-.38),(s*.76,-.41,-.67),(s*.21,-.79,-.78),.143,gold)
    horn((s*.22,.47,-.38),(s*.68,1.47,-.55),(s*1.41,1.13,-1.09),.034,fire,2,9,4)
    for j in range(3):rod((s*(.069+.088*j),-.16,-.31),(s*.03,-.459-j*.047,-.47),.042,pearl,3,5,.025)
seal((0,.232,-.445),.282,celadon)
joint('gong',(0,.714,.127))
lathe(o,[(0,.86),(.12,.87),(.2,.724),(.93,.603),(1,.6),(1.25,.39),(1.34,.31),(1.52,.09)],[gold,bronze,jade,gold,bronze,gold,iron],1,16)
for j in range(12):
    a=T*j/12
    rod(polar(a,.741,.197),polar(a,.616,.94),.032,celadon,2,4)
    orb(polar(a,.66,.641),(.051,)*3,ink,3,6,3)
hoop((0,1.63,0),.31,.058,gold,1,20)
for s,l in lr:
    for j in range(4):
        code=l+str(j)
        z=(j-1.5)*.59
        joint('coxa'+code,(s*(1.16-.054*abs(z)),-.16,z))
        base=pt(s*(1.11-.079*abs(z)),.426,z*.76)
        rod(o,base,.182,bronze,1,7,.117)
        rod(o+up*.092,base+up*.131,.151,red,3,6,.102)
        orb(base,(.216,)*3,gold,1,7,5)
        joint('tibia'+code,base,'coxa'+code)
        end=pt(s*.38,-1.802,z*.36)
        horn(o,end*.6+pt(s*.243,0,.11),end,.213,indigo,3,6,6)
        rod(o,end*.78,.073,gold,1,5,.028)
        horn(o+pt(0,0,-.18),end*.568+pt(s*.226,0,-.103),end,.028,celadon,2,5,4)
    joint('shoulder'+l,(s*1.177,-.068,-.73))
    rod(o,(s*1.024,.246,-.794),.282,bronze,1,9,.347)
    for j in range(4):
        orb((s*(.271+j*.182),.09+j*.06,-.19-j*.141),(.276,.34,.294),lacquer,3,8,5)
    orb((s*1.024,.246,-.794),(.346,.389,.353),gold,1)
    joint('claw'+l,(s*1.024,.246,-.794),'shoulder'+l)
    orb((0,.117,-.479),(.625,.748,.796),red,3,14,9)
    for j in range(4):
        a=pt(s*.157,.137+j*.161,-.626)
        horn(a,a+pt(s*.604,.1,0),a+pt(s*.873,.427,.18),.181-j*.019,gold,1,5,5)
    horn((0,.312,-.776),(s*.31,1.31,-2.042),(-s*.23,.147,-2.371),.439,lacquer,3,10,9)
    horn((s*.058,.099,-.756),(s*.231,.75,-1.682),(-s*.23,.147,-2.371),.145,pearl,1,8,6)
    for j in range(4):
        q=pt(s*.01,.391,-1.271-j*.224)
        spike(q,q-pt(s*.091,.227,.098),.085,gold,1)
    seal((0,.188,-1.231),.436,celadon)
    joint('jaw'+l,(0,-.215,-.797),'claw'+l)
    horn(o,(0,-.628,-.842),(-.17*s,.069,-1.353),.297,bronze,1,9,7)
    horn((0,.084,0),(0,-.309,-.814),(-.17*s,.069,-1.353),.183,pearl,3,7,6)

# 缄, the keeper of letters. Folded porcelain, crimson seals, seven freely posed brushes.
prefix='vixen'
joint('body',(0,1.46,.235),'')
lathe(o,[(-.61,.318,.79),(-.42,.616,1.372),(.09,.746,1.416),(.51,.648,1.214),(.725,.326,.793)], [indigo,pearl,white,pearl],3,16,.027)
for s,l in lr:
    for k in range(5):
        a=pt(.486*s,.42-k*.18,-.833)
        feather(a,a+pt(.403*s,.24,.41),a+pt(.372*s,.12,.91),.201,indigo,gold,up,jade,True,5)
    for k in range(4):feather((0,.42,-1.11),(.583*s,.1,-1.64),(.49*s,-.683-k*.044,-1.26),.162,pearl,red,east,white,False,5)
joint('neck',(0,.24,-.89))
lathe(o,[(-.426,.568,.531),(-.063,.8,.669,-.08),(.46,.591,.592,-.247),(.88,.379,.448,-.423)], [white,pearl,indigo],3,14)
for j in range(12):
    a=T*j/12;p=polar(a,.51,.243)
    feather(p,p+polar(a,.429,-.067),p+polar(a,.581,-.6)+south*.256,.273,pearl,red,polar(a+pi/2,1),white,False)
    orb(p+polar(a,.326,-.094),(.084,)*3,gold,1,6,4)
chainbell((0,.28,-1.01),1.69,.221)
joint('head',(0,.867,-.47),'neck')
lathe(o,[(-.374,.166,.17,-.51),(-.244,.38,.491,-.341),(-.031,.572,.66,-.142),(.284,.632,.634,.01),(.51,.346,.431),(.61,.11,.11)], [gold,pearl,white,pearl,red],3,14)
lathe((0,0,-.54),[(-.32,.15,.33,-.13),(-.224,.311,.39,-.173),(-.11,.299,.471,-.091),(.038,.19,.342)],[pearl,white,pearl],3)
orb((0,-.191,-1.045),(.127,.084,.081),ink,3,8,4)
for s,l in lr:
    feather(pt(s*.237,.341,0),pt(s*.632,.971,.383),pt(s*.636,1.553,.549),.307,pearl,red,east,white,True)
    feather(pt(s*.324,.423,-.172),pt(s*.595,.887,.207),pt(s*.634,1.379,.403),.162,russet,lacquer,east,red)
    a=pt(s*.245,.093,-.743);b=pt(s*.507,.22,-.47)
    rod(a,b,.069,ink,3,6,.109)
    rod(a+pt(0,.013,-.039),b+pt(0,.006,-.065),.029,ember,2,5,.052)
    horn(b+up*.012,b+pt(s*.22,.1,0),b+pt(s*.24,.39,.19),.084,red,3,7,5)
    for j in range(3):
        horn((s*.122,-.063-.069*j,-.748),(s*.424,-.091-.084*j,-.63),(s*.602,-.015-.066*j,-.323),.028,red,3,4,4)
        feather((s*.436,.165-j*.12,-.139),(s*1.038,.263-j*.16,.062),(s*(1.242-j*.123),.51-.267*j,.62),.181,pearl,red,up,white,True,6)
    chainbell((s*.608,-.172,-.256),.69,.38)
shard((0,.018,-.816),(0,.564,-.493),.137,lacquer,3)
shard((0,.158,-.757),(0,.428,-.63),.061,fire,2)
joint('jaw',(0,-.217,-.396),'head')
lathe(o,[(-.176,.159,.285,-.235),(-.081,.253,.382,-.21),(0,.214,.312,-.258)], [pearl,ink],3)
for s,l in lr:
    for back in [0,1]:
        code=('h' if back else 'f')+l
        z= .93 if back else -.816
        joint('leg'+code,(s*.409,0,z))
        lathe(o,[(-.619,.157,.135, .16 if not back else -.18),(-.378,.202,.204),(-.12,.251,.29),(.263,.196,.237)], [red,white,pearl],3,8)
        joint('hock'+code,(0,-.601,.16 if not back else -.18),'leg'+code)
        lathe(o,[(-.659,.091),(-.489,.116,.136,.123 if back else 0),(-.466,.141,.145,.119 if back else 0),(-.22,.099,.135,.183 if back else 0),(0,.151)], [ink,gold,red,indigo],3,9)
        feather(o,pt(.144*s,-.269,.47),pt(.167*s,-.283,.71),.11,red,gold,up,lacquer,True,5)
        joint('paw'+code,(0,-.647,0),'hock'+code)
        orb((0,-.054,-.168),(.169,.123,.271),pearl,3)
        for k in (-1,0,1):spike((k*.098,-.085,-.28),(k*.117,-.172,-.491),.06,bronze)
for j in range(7):
    for k in range(3):
        tag='brush%d%d'%(j,k)
        origin=pt(.114*(j-3),.21,1.053) if not k else pt(0,0,1.184)
        joint(tag,origin,'body' if not k else 'brush%d%d'%(j,k-1))
        w=[.164,.342,.426][k];b=[.369,.437,.034][k]
        rod(o,(0,0,1.24),w,pearl if k!=1 else white,3,10,b)
        if k==0:
            rod(o,(0,0,.434),.227,red,3,9,.305)
            rod((0,0,.396),(0,0,.47),.312,gold,1,9)
        if k==2:
            rod((0,0,.692),(0,0,1.39),.243,red,3,9,.023)
            chainbell((0,-.288,.518),.67,.21)
        for h in range(5):
            v=polar(T*h/5,1)
            v=pt(v.x,v.z,0)
            tip=pt(0,0,1.28)+v*b*1.18
            feather(v*w*.92,pt(0,0,.794)+v*(w+.213),tip,.17 if k==2 else .211,pearl if k<2 else lacquer,gold,pt(-v.y,v.x,0),white if k<2 else red,k==2,4)
bossSeal(.962,.98)

# 翎, the drowned archivist. Hinged wings, two fan layers, spine, trailing streamers.
def bird(tag,small=False):
    global prefix
    prefix=tag
    dark=ink if small else red;light=jade if small else lacquer;bright=celadon if small else fire
    joint('body',(0,1.59 if small else 2.17,0),'')
    lathe(o,[(-.92,.38,.39,.19),(-.53,.73,.751,.012),(.086,.812,1.03),(.69,.526,.834,-.05),(.837,.319,.47,-.147)], [dark,indigo,light,dark],3,14,.042)
    for s,l in lr:
        for k in range(4):
            feather((s*.117,.274,-.981),(s*.732,.149,-.708),(s*.518,-.721,-.071+k*.201),.21,light,gold,east,dark,not small,5)
        horn((s*.21,-.521,-.261),(s*.31,-.971,-.38),(s*.24,-1.12,.17),.142,gold,1,5,6)
        for k in (-1,0,1):horn((s*.24,-1.1,.16),(s*(.24+k*.12),-1.22,.23),(s*(.23+k*.12),-1.27,.049),.045,bronze,1,4,4)
    seal((0,-.024,-1.051),.418,bright)
    joint('neck',(0,.41,-.49))
    lathe(o,[(-.12,.417),(.37,.466,.453,-.114),(.66,.363,.391,-.281),(.981,.283,.293,-.467)], [light,dark,light],3,12)
    for j in range(9):
        a=j*T/9;v=polar(a,.416,.426)-south*.117
        feather(v,v+polar(a,.273,-.214),v+polar(a,.327,-.638),.188,indigo,gold,polar(a+pi/2,1),light)
    joint('head',(0,.928,-.448),'neck')
    orb(o,(.496,.452,.589),pearl if not small else ink,3,14,8)
    horn((0,-.021,-.373),(0,.074,-.94),(0,-.269,-1.256),.213,gold if not small else bronze,1,7,7)
    joint('jaw',(0,-.165,-.413),'head')
    horn(o,(0,-.174,-.42),(0,-.079,-.647),.131,gold,1,6,6)
    joint('crown',(0,.109,.04),'head')
    for s,l in lr:
        pupil(pt(s*.289,-.027,-.473),.127,bright)
        horn((s*.075,.041,-.56),(s*.478,.067,-.43),(s*.715,.281,.068),.077,red if small else indigo,3,7,6)
        for j in range(3):feather((s*.185,.141,0),(s*(.51+j*.097),.647-j*.149,.63),(s*(.44+j*.152),1.21-j*.419,1.33),.154,light,bright,up,dark,not small)
        chainbell((s*.427,-.13,0),.67,.17)
    feather((0,.147,-.23),(0,1.13,.46),(0,1.073,1.344),.185,light,gold,east,dark,True)
    for s,l in lr:
        joint('wing'+l,(s*.593,.345,.027))
        tip=pt(1.878*s,.52,-.07)
        rod(o,tip,.267,dark,3,10,.205)
        rod(up*.151,tip+up*.17,.083,gold,1,7,.072)
        for j in range(10):
            f=j/10;p=tip*f
            for k in range(2):
                feather(p+up*(.176*k),p+pt(.47*s,-.61,.913),p+pt((.86+.29*f-.32*k)*s,-1.74+.56*k+.07*f,2.36-1.26*k),
                    .267,dark,bright if k else gold,east,light if k else indigo,not small and k==1,6)
        joint('fan'+l,tip,'wing'+l)
        for j in range(11):
            u=j/10
            A=pt(s*(.16*j),.06*j,.092*j);B=A+pt(s*(1.07+.11*j),.98*u-.71,1.03)
            C=A+pt(s*(1.33+1.63*u),.167+2.71*u,3.18-2.62*u)
            feather(A,B,C,.381,indigo,gold,pt(.5*s,.746,-.711),light if j%2 else dark,not small,8)
            if j%2==0:feather(A+up*.238,B+up*.048,A.lerp(C,.647)+up*.061,.228,dark,bright,pt(.5*s,.73,-.711),light,False,6)
        horn(o,(s*1.12,.21,.13),(s*2.7,1.37,1.16),.202,gold,1,10,6)
    for j in range(7):
        k=j-3
        joint('plume'+str(j),(k*.115,-.277,.62))
        L=4.4-abs(k)*.51
        feather(o,pt(.276*k,-1.747,L*.55),pt(k*.471,.54,L),.312,light,bright,east,dark,not small,12)
        if not small:feather(o,pt(.26*k,-1.65,L*.55),pt(k*.464,.53,L*.93),.11,indigo,gold,east,light,False,10)
    if not small:bossSeal(1.603,.91)
bird('oriole')
bird('courier',True)

# 潮灯水母. A lantern with eight swimming streamers and a bound central iris.
prefix='medusa'
joint('body',(0,1.79,0),'')
lathe(o,[(-.169,1.047),(-.11,1.163),(.13,1.021),(.48,.821),(.71,.506),(.801,.172)],[jade,gold,sea,celadon,jade],3,16,.07)
for j in range(12):
    a=j*T/12
    horn(polar(a,1.121,-.081),polar(a,.78,.897),up*.826,.04,gold,1,5,4)
    q=polar(a,.974,-.13)
    feather(q,q+polar(a,.353,-.225),q+polar(a,.32,-.497),.243,jade,celadon,polar(a+pi/2,1),sea,False,5)
orb((0,-.326,0),(.774,.524,.694),ink,3)
pupil((0,-.314,-.626),.314,celadon)
for j in range(8):
    a=j*T/8
    joint('cord'+str(j),polar(a,.573,-.56))
    v=polar(a,.291,-.612)
    rod(o,v,.054,sea,3,5,.039)
    joint('pend'+str(j),v,'cord'+str(j))
    feather(o,up*-.461+polar(a,.17),up*-.608+polar(a,.434),.146,jade,fire,polar(a+pi/2,1),celadon,False,6)
joint('aureole',(0,.47,0))
hoop(o,.996,.025,fire,2,33,tilt=pi/2)
for j in range(6):
    q=polar(j*T/6,.987)
    orb(q,(.071,)*3,celadon,2,6,3)

# 墨鳐. Lateral sheets in three segments, flicking tail, moth pattern.
prefix='manta'
joint('body',(0,1.15,0),'')
lathe(o,[(-.294,.36,.581),(-.13,.784,1.109),(.11,.787,1.151),(.259,.486,.783),(.307,.1,.291)],[white,ink,indigo,jade],3,14)
for s,l in lr:
    horn((s*.276,.027,-.811),(s*.817,.031,-1.287),(s*.719,.442,-1.718),.151,gold)
    pupil((s*.313,.067,-.984),.131,rose)
    joint('fin'+l,(s*.568,.039,0))
    for j in range(6):
        A=pt(0,.011,j*.277-.773)
        B=pt(.58*s,.212,j*.25-.332);C=pt(1.12*s,.024,j*.176+.132)
        feather(A,B,C,.248,indigo,rose,south,dusk,False,6)
    for j in range(3):
        q=pt(.61*s,.162,.145+j*.148)
        rod(q,q+pt(.229*s,-.019,.196),.024,fire,2,4)
    joint('finTip'+l,(s*1.078,.05,.568),'fin'+l)
    for j in range(5):
        A=pt(0,0,j*.148-.37)
        B=pt(.79*s,.08,.217+j*.082);C=pt((1.17-j*.124)*s,.483,.314+j*.21)
        feather(A,B,C,.118,indigo,rose,south,dusk,False,6)
for j in range(5):
    joint('whip'+str(j),(0,0,.94 if not j else .517),'body' if not j else 'whip'+str(j-1))
    rod(o,south*.548,.112-j*.018,ink,3,6,.099-j*.018)
    rod(o+up*.072,south*.548+up*.051,.019,rose,2,4)
    if j==4:feather(o,south*.391,south*.812,.117,dusk,gold,east,rose,False)

# 报时偶. Glazed cicada clock with an independent pendulum, two arms, two walking feet.
prefix='ticker'
joint('body',(0,1.036,0),'')
lathe(o,[(-.521,.337),(-.442,.562),(-.334,.552),(.33,.489),(.51,.412),(.588,.16)],[bronze,gold,jade,red,ink],3,12)
seal((0,-.096,-.57),.396,fire)
for j in range(9):
    a=j*T/9
    rod(polar(a,.568,-.443),polar(a,.496,.341),.039,gold,1,4)
joint('head',(0,.45,0))
orb((0,.211,0),(.561,.436,.481),indigo,3,12,7)
pupil((0,.25,-.436),.247,fire)
lathe(o,[(.435,.791),(.49,.791),(.792,.198),(.941,.116),(1.052,.038)],[gold,red,bronze,gold],3,10)
for s,l in lr:
    chainbell(pt(s*.699,.424,0),.84,.325)
    joint('arm'+l,pt(.421*s,.184,0))
    rod(o,pt(.338*s,-.312,-.183),.079,bronze,1)
    orb(o,(.194,)*3,gold,1)
    joint('hammer'+l,pt(.338*s,-.312,-.183),'arm'+l)
    rod(o,pt(.021*s,.43,-.497),.065,indigo,3)
    lathe((.021*s,.43,-.497),[(-.25,.192),(-.153,.232),(.146,.229),(.24,.192)],[gold,red,gold],3,8)
    joint('leg'+l,pt(.211*s,-.46,0))
    rod(o,pt(0,-.481,0),.119,gold,1)
    orb((0,-.428,-.073),(.176,.146,.246),indigo,3)
joint('pendulum',(0,-.379,-.496))
chainbell(o,.751,.149)

# Three inhabitants. A common masked costume cut with individually constructed headgear.
for role,c,accent in [('wright',jade,celadon),('keeper',indigo,fire),('scribe',dusk,rose),('postmaster',(59,112,129),fire)]:
    prefix=role
    joint('body',(0,1.06,0),'')
    lathe(o,[(-1.055,.343,.293),(-.997,.349,.317),(-.149,.207,.19),(.095,.198,.157),(.432,.293,.169),(.521,.131,.104)],[gold,c,ink,c,white],3,14)
    for s,l in lr:
        feather(pt(0,.392,-.173),pt(s*.117,.139,-.183),pt(.213*s,-.919,-.272),.089,c,gold,east,ink,True,8)
        joint('arm'+l,(.239*s,.376,0))
        lathe(o,[(-.67,.143,.18,-.078),(-.603,.156,.18,-.069),(-.313,.097,.119),(-.071,.139,.123),(.065,.108,.097)],[gold,c,c,ink],3,10)
        orb((0,-.681,-.082),(.071,.08,.046),pearl,3)
        if s==-1:
            rod((0,-.79,-.122),(0,-.217,-.141),.019,gold,1)
            orb((0,-.196,-.141),(.086,.124,.086),accent,2)
    joint('head',(0,.511,0))
    orb((0,.166,0),(.171,.205,.191),ink,3,14,9)
    lathe((0,.177,-.136),[(-.161,.072,.082),(.019,.156,.112),(.142,.119,.078)], [pearl,white],3,11)
    for s,l in lr:
        rod((s*.023,.201,-.251),(s*.117,.227,-.216),.018,indigo,3,5)
        rod((s*.031,.201,-.265),(s*.099,.219,-.226),.009,accent,2,4)
        horn((s*.123,.181,-.219),(s*.062,.129,-.243),(s*.024,.083,-.213),.021,red,3,6,5)
        chainbell((s*.177,.156,0),.288,.33)
    if role=='wright':
        lathe(o,[(.233,.558),(.249,.56),(.492,.132),(.513,.099)],[gold,(155,113,67),gold],3,20)
        for j in range(12):rod(polar(j*T/12,.541,.262),up*.523,.008,bronze,1,4)
    if role=='keeper':
        lathe(o,[(.319,.22),(.414,.206),(.631,.118),(.668,.143)],[gold,c,gold],3,12)
        seal((0,.45,-.191),.118,accent)
        for s,l in lr:feather(pt(0,.372,0),pt(.293*s,.362,.106),pt(.414*s,.446,.071),.05,indigo,gold,up)
    if role=='postmaster':
        # The red cord stayed bright while her hair turned white.
        for s,l in lr:
            for j in range(5):
                feather(pt(s*.052,.359,-.119+.045*j),pt(s*.297,.346,.096*j-.073),pt(s*.188,-.027,.162+j*.036),.056,white,silver,south,pearl,False)
            horn((.151*s,.28,-.05),(s*.205,.373,.187),(s*.093,.21,.271),.073,silver,3)
        orb((0,.314,.125),(.188,.127,.171),white,3,12)
        orb((0,.342,.209),(.134,.14,.134),silver,3)
        hoop((.146,.257,.172),.087,.015,red,3,22)
        hoop((.046,.274,.207),.072,.016,lacquer,3,22)
        for j in [0,1]:
            feather(pt(.111,.279,.179),pt(.226+j*.102,.242,.412),pt(.387+j*.121,-.196-j*.231,.417),.022,lacquer,gold,east,red,True)
        chainbell((.197,.199,.079),.31,.62)
        horn((-.14,.339,.095),(.014,.391,.148),(.271,.453,.193),.019,gold)
        orb((.271,.453,.193),(.038,)*3,ember,2)
    if role=='scribe':
        for s,l in lr:
            orb((s*.162,.303,.074),(.105,.121,.143),indigo,3)
            feather(pt(s*.137,.167,-.08),pt(s*.268,.389,0),pt(.117*s,.597,.29),.079,red,gold,east,c,True)
        hoop((0,.288,.239),.342,.014,gold,1,36)

# Relic ornaments attached to the player's wrist, unlocked by southern expeditions.
start('bracelet')
hoop(o,.094,.016,gold,1,24,tilt=pi/2)
for j in range(8):
    q=polar(j*T/8,.102)
    orb(q,(.019,)*3,celadon if j%2==0 else fire,2,6,3)

for name,data in parts.items():assemble(name,data)
export()
for i,tag in enumerate(['carapace','vixen','oriole','courier','medusa','manta','ticker','wright','keeper','scribe','bracelet','postmaster']):
    col=place_collection('%02d  |  '%(i+1)+tag)
    for key in parts:
        if key.split('_')[0]!=tag:continue
        ob=bpy.data.objects[key];transfer(ob,col)
        if ob.parent is None:
            ob.location+=V(trans([(8,0,0),(0,0,0),(-9,0,1),(-4,0,-8),(3,0,-7),(-10,0,-9),(7,0,-7),(-.8,0,-6),(0,0,-6),(.8,0,-6),(1.82,1,-6),(-2.13,0,-6)][i]))
            if tag=='courier':ob.scale=(.427,)*3
            if tag=='bracelet':ob.scale=(4,)*3
for j in range(7):
    b=bpy.data.objects['vixen_brush%d0'%j];b.rotation_euler.z=(j-3)*.39;b.rotation_euler.x=-1.11+.17*abs(j-3)
    bpy.data.objects['vixen_brush%d1'%j].rotation_euler.x=-.45
    bpy.data.objects['vixen_brush%d2'%j].rotation_euler.x=.64
finish(pack,(0,1,-3),22)
