"""Wildlife for the illustrated field guide.
blender -t 1 -b --factory-startup --python-exit-code 1 --python work/studio/fieldguide.py

Y up, -Z forward in game space. Each palette and folded silhouette is authored
in the same flat-shaded mesh format as the islands. fieldguide.js uses the
exported pivot positions for its animal movement and the player's viewfinder.
"""
from pathlib import Path
exec((Path(__file__).parent/'library.py').read_text('utf-8'))
pack='FieldGuide'
r.seed(2607)

paper=(255,241,208); sand=(222,185,122); oak=(100,64,52); fur=(149,91,56)
cocoa=(105,80,49); blush=(238,114,96); orange=(236,94,36); apricot=(246,151,52)
indian=(31,62,116); lapis=(39,101,172); turquoise=(36,177,160); pale=(186,225,209)
azul=(30,81,102); sky=(112,192,214); deep=(28,44,77); moon=(250,207,82)
moss=(54,105,96); fern=(90,143,87); claret=(137,35,55); plum=(102,51,89)
twins=[(-1,'L'),(1,'R')]

def part(k,pos=(0,0,0),parent=None):
    start('fg_'+k,tuple(pos),'fg_'+parent if parent else '')
def bead(p,s,c,m=3,n=8):
    orb(p,(s,)*3,c,m,n,4)
def strand(a,b,c,w=.008,m=1):
    rod(a,b,w,c,m,4)
def tie(p,w,c):
    p=V(p)
    for s,_ in twins:
        q=p+pt(s*w,w*.29,0)
        poly([p,q+up*.27*w,q+east*s*.13*w,q-up*.59*w],c,3)
        rod(p,p+pt(w*s*.93,-w*(1.41+s*.28),w*.16),w*.087,c,3,4,w*.212)
    bead(p,w*.236,c)
def spindle(rows,c,n=12):
    # z, horizontal radius, height, Y offset
    rr=[]
    for z,w,h,y in rows:
        rr.append([pt(w*cos(T*i/n),h*sin(T*i/n)+y,z) for i in range(n)])
    rings(rr,c,3,True,.045)
def handbill(p,s):
    p=V(p)
    box(p,(.39*s,.231*s,.021*s),paper,3)
    for sign,_ in twins:
        strand(p+pt(sign*.19,.113,-.017)*s,p+pt(0,-.016,-.017)*s,oak,.005*s,3)
    box(p+pt(.101,-.049,-.017)*s,(.061*s,.069*s,.009),lacquer,3)
    box(p+pt(.101,-.049,.017)*s,(.061*s,.069*s,.009),lacquer,3)
    for j in range(3):
        x=(-.1+j*.04)*s
        strand(p+pt(x,.068*s,.016*s),p+pt(x,(-.06+.031*(j%2))*s,.016*s),ink,.005*s,3)

# Folded egret. The darker underside is a second fold, not a second wing texture.
part('egret')
spindle([(-.368,.041,.053,.032),(-.138,.172,.157,.019),(.19,.151,.109,0),(.452,.043,.057,.013),(.743,.011,.017,.082)],
        [paper,pale,pearl,paper],6)
for s,tag in twins:
    poly([(0,.099,.028),(.237*s,.047,.357),(.174*s,.123,.72),(0,.049,.518)],paper,3)
    poly([(.174*s,.123,.72),(.231*s,.093,.639),(.239*s,.046,.349)],indigo,3)
    line([(s*.068,-.04,.214),(s*.076,-.069,.581),(s*.109,.017,.908)],.013,gold,1,5)
    for j in range(2):
        strand((s*.109,.017,.908),(s*(.09+j*.067),-.009,1.01),bronze,.009)
part('egretNeck',(0,.029,-.252),'egret')
rod(o,(0,.294,-.104),.105,pale,3,5,.063)
rod((0,.23,-.117),(0,.353,-.378),.078,paper,3,5,.061)
for s,_ in twins:
    poly([(s*.076,.027,0),(s*.053,.252,-.148),(s*.092,.094,-.028)],gold,1)
part('egretHead',(0,.351,-.358),'egretNeck')
spindle([(-.215,.025,.029,-.021),(-.097,.082,.073,0),(-.009,.092,.084,.004),(.106,.042,.049,-.012)],paper,7)
rod((0,-.01,-.121),(0,-.063,-.573),.043,gold,1,5,.003)
for s,_ in twins:
    poly([(s*.092,.019,0),(s*.068,.03,-.141),(s*.025,-.012,-.214),(s*.088,-.023,-.079)],ink,3)
    bead((s*.084,.01,-.101),.016,fire,2)
    poly([(s*.047,.058,-.062),(s*.022,.072,.037),(s*.022,.071,.257)],ink,3)
orb((0,.066,.006),(.061,.034,.069),lacquer,3,7,4)
part('egretNote',(0,-.046,-.41),'egretHead')
handbill((0,-.066,0),.631)
for s,tag in twins:
    part('egretWing'+tag,(s*.094,.103,-.147),'egret')
    a,b,c,d=pt(0,0,0),pt(s*.59,.033,-.126),pt(.678*s,.022,.32),pt(0,-.031,.433)
    peak=pt(s*.507,.131,.129)
    for j,(v,u) in enumerate([(a,b),(b,c),(c,d),(d,a)]):
        poly([v,u,peak],[paper,pearl,pale,white][j],3)
    strand(a,b,gold,.011)
    poly([a,b*.69,peak*.67],red,3)
    for j in range(4):
        u=j*.25
        l=b.lerp(a,u);v=b.lerp(a,u+.25)
        tip=pt(s*(.904-.138*j),.026,.426+.047*j)
        poly([l,v,tip],paper if j%2 else pale,3)
        poly([v,tip,v.lerp(tip,.807)+up*.037],indigo,3)
    part('egretFan'+tag,tuple(b),'egretWing'+tag)
    for j in range(6):
        u=j/6
        a=pt(s*.031,0,u*.418);b=pt(s*.062,.013,(u+.166)*.414)
        tip=pt(s*(.903-.067*j-.0042*j*j),.081-.023*j,.067+.109*j)
        peak=a.lerp(tip,.618)+up*.049+south*.064
        poly([a,b,peak],pearl if j%2 else paper,3)
        poly([a,peak,tip],paper if j%2 else pale,3)
        poly([b,peak,tip],white,3)
        poly([a.lerp(tip,.75),tip,peak.lerp(tip,.377)],indigo if j!=1 else lacquer,3)
        strand(a,tip,bronze,.005)

# Yin and yang koi. Their scales and fins are two different enamels.
for label,c,border,spot in [('amber',orange,claret,moon),('mist',turquoise,indian,celadon)]:
    part(label)
    spindle([(-.53,.09,.074,.017),(-.461,.163,.143,.01),(-.264,.216,.224,0),(-.071,.218,.235,0),(.144,.169,.186,0),(.326,.082,.092,.002)],
            [paper,c,paper,c,border],12)
    for s,_ in twins:
        v=pt(s*.161,.043,-.397)
        orb(v,(.049,.063,.063),gold,1,7,4)
        orb(v+east*s*.034,(.033,.044,.044),ink,3,7,4)
        bead(v+pt(s*.062,.018,-.016),.018,paper,2,6)
        horn((s*.049,-.005,-.509),(s*.24,-.012,-.673),(s*.281,-.102,-.278),.017,gold,1,5,4)
        for i in range(4):
            z=-.282+.118*i
            for j in range(3):
                y=(j-1)*.109
                p=pt(s*(.218-.026*abs(j-1)-.017*max(0,i-1)),y,z+.048*(j%2))
                q=p+pt(s*.011,0,.118)
                poly([p,p+pt(0,.049,.047),q,p+pt(0,-.049,.047)],paper if (j+2*i)%3==1 else c,3)
                strand(p+pt(0,.049,.047),q,gold,.006)
        poly([(s*.016,.164,-.288),(s*.016,.357,.106),(s*.009,.169,.204)],border,3)
    part(label+'Tail',(0,0,.297),label)
    spindle([(-.061,.12,.123,.017),(.071,.079,.099,0),(.204,.043,.066,.014)],[c,paper],8)
    part(label+'Silk',(0,.014,.197),label+'Tail')
    for s,_ in twins:
        feather(o,pt(0,s*.296,.106),pt(.073,s*.353,.509),.153,c,spot,up,border,False,6)
        strand(o,(.066,s*.318,.439),gold,.009)
    for s,tag in twins:
        part(label+'Fin'+tag,(s*.131,-.076,-.218),label)
        feather(o,pt(s*.336,-.148,.04),pt(s*.424,-.104,.368),.134,c,spot,south,border,False,6)
        strand(o,(s*.352,-.087,.169),gold,.012)

# A spotted fawn. The four grounded hooves support a bowing neck and independently cupped ears.
part('fawn')
spindle([(-.553,.091,.137,.826),(-.402,.21,.263,.823),(-.164,.236,.254,.832),(.11,.23,.219,.841),(.352,.243,.248,.824),(.512,.191,.206,.814),(.596,.076,.11,.823)],
        [pearl,(197,107,52),fur,(183,96,52),fur,pearl],12)
for s,tag in twins:
    for j in range(7):
        for k in [0,1]:
            z=-.331+j*.122+k*.058
            p=pt(s*(.23-.046*k-.026*(j in (0,6))),.898+.072*k+.026*sin(4*j+k),z)
            orb(p,(.026,.031,.039),paper,3,6,3)
    # Front and hind legs bend in opposite directions. Hooves sit exactly on the paving.
    for front in [False,True]:
        pos=-.353 if front else .374
        p=pt(s*.157,0,pos)
        z=.084*s
        lathe(p,[(.004,.047,.073,z-.027),(.038,.061,.086,z-.028),(.103,.041,.05,z),(.161,.045,.037,z+.032),
                 (.348,.048,.061,.051+.021*s if front else .113),(.467,.059,.063,-.016 if front else .014),
                 (.591,.066,.078,-.016 if front else -.067),(.731,.094,.142),(.885,.078,.137)],
              [ink,cocoa,sand,sand,fur,fur,fur,fur],3,8)
part('fawnNeck',(0,.899,-.329),'fawn')
lathe(o,[(-.148,.13,.173),(.009,.185,.204,-.026),(.228,.147,.159,-.107),(.426,.119,.117,-.224),(.535,.106,.106,-.239)],fur,3,10)
for j in range(5):
    y=j*.083
    horn((0,y+.044,-.18-.037*j),(0,y-.011,-.258-.036*j),(0,y-.114,-.227-.032*j),.07,pearl,3,4,5)
part('fawnHead',(0,.487,-.249),'fawnNeck')
spindle([(-.481,.073,.066,-.091),(-.389,.092,.104,-.077),(-.25,.108,.13,-.014),(-.148,.166,.181,.036),(-.002,.162,.159,.043),(.101,.111,.097,.021)],
        [sand,sand,fur,fur,fur],10)
orb((0,-.069,-.472),(.079,.062,.051),ink,3,9,4)
orb((0,-.136,-.36),(.076,.041,.116),pearl,3,7,4)
for s,tag in twins:
    v=pt(.146*s,.054,-.183)
    orb(v,(.04,.056,.059),ink,3,8,4)
    bead(v+pt(.029*s,.017,-.031),.014,paper,2)
    line([(s*.09,.091,-.273),(s*.164,.121,-.142),(s*.161,.117,-.071)],.013,sand,3,5)
    a=pt(s*.071,.144,-.082);b=pt(s*.118,.338,-.03);c=pt(s*.243,.456,.02)
    rod(a,b,.032,cocoa,3,6,.026);rod(b,c,.027,sand,3,6,.009)
    horn(a.lerp(b,.61),pt(s*.064,.329,-.158),pt(s*.047,.39,-.143),.017,sand,3,4,5)
    horn(b,pt(.144*s,.39,.091),pt(s*.124,.518,.038),.018,sand,3,4,5)
    for k in range(3):
        u=pt(s*(k-1),.716,0).normalized()
        feather(c,c+u*.08,c+u*(.133+.031*(k%2)),.032,red,apricot,pt(-u.y,u.x,0),orange,False,4)
for s,tag in twins:
    part('fawnEar'+tag,(.117*s,.126,-.021),'fawnHead')
    for d,col,sz in [(.023,fur,1),(-.018,blush,.68)]:
        feather((0,0,d),pt(s*.163,.09,d+.066)*sz,pt(.299*s,.183,d+.062)*sz,.087*sz,col,sand,pt(-s*.34,.87,0),None,False,5)
part('fawnTail',(0,.944,.463),'fawn')
horn(o,(0,.142,.158),(0,.113,.298),.063,paper,3,5,7)

# A little otter stops on the old mooring to open and listen to its prize.
# The mooring is unmarked scenery. Photographing it alone does not count.
part('bollard')
lathe(o,[(-.04,.308),(.071,.326),(.214,.249),(.551,.256),(.588,.343),(.638,.341),(.687,.307)],
      [bronze,oak,oak,cocoa,sand,oak],3,11,.09)
for j in range(3):
    hoop((0,.297+.06*j,0),.269,.037,bronze if j%2 else sand,3,14,tilt=pi/2)
line([(.087,.46,-.282),(.318,.06,-.298),(.478,.023,-.381),(.579,.02,-.046)],.027,sand,3,6)
for j in range(2):hoop((.589,.023+.044*j,.197),.239,.024,sand,3,13,tilt=pi/2)
part('otter',(0,.687,0))
lathe(o,[(.002,.153,.181),(.099,.246,.274),(.245,.222,.24),(.422,.159,.161),(.553,.127,.123)],cocoa,3,12,.059)
orb((0,.331,-.083),(.164,.224,.147),sand,3,11,6)
for s,_ in twins:
    orb((s*.186,.118,.041),(.096,.104,.149),fur,3,8,4)
    orb((s*.146,.063,-.192),(.087,.041,.148),cocoa,3,8,4)
    for j in range(3):bead((s*(.101+j*.046),.057,-.30-.011*(j%2)),.023,fur)
part('otterTail',(0,.107,.177),'otter')
horn(o,(.298,.043,.217),(.397,-.457,.287),.106,cocoa,3,8,8,.154)
part('otterHead',(0,.561,-.027),'otter')
orb(o,(.235,.199,.211),fur,3,14,7)
orb((0,-.059,-.116),(.185,.135,.127),sand,3,10,6)
for s,_ in twins:
    p=pt(.194*s,.079,.019)
    orb(p,(.059,.067,.043),cocoa,3,9,5)
    bead(p-south*.022,.038,blush)
    v=pt(s*.109,.031,-.179)
    orb(v,(.033,.039,.027),ink,3,9,4)
    bead(v+pt(s*.007,.014,-.022),.011,paper,2)
    orb((.057*s,-.046,-.219),(.083,.058,.041),paper,3,9,4)
    for j in range(3):
        startWhisker=pt(s*.094,-.044-.01*j,-.253)
        strand(startWhisker,pt(s*(.306-.014*j),.003-.06*j,-.247),pearl,.004,3)
orb((0,-.018,-.261),(.047,.033,.028),ink,3,8,4)
for s,tag in twins:
    part('otterPaw'+tag,(s*.129,.438,-.064),'otter')
    end=pt(0,-.241,0)
    rod(o,end,.073,fur,3,8,.056)
    orb(end,(.071,.054,.076),cocoa,3,7,4)
    for k in range(3):bead(end+pt(.031*(k-1),-.051,-.014+.012*k),.022,fur,3,5)
part('shell',(0,.318,-.307),'otter')
for k in range(2):
    if k:part('shellLid',(0,0,0),'shell')
    def shellLip(a):
        return pt(.142*sin(a),0,-.074-.111*cos(a))
    for j in range(-5,5):
        a=j*.456;b=(j+1)*.456
        u,v=shellLip(a),shellLip(b)
        q=(u+v)*.37+up*(.046 if k else -.046)
        poly([o,u,q],turquoise if j%2 else sky,3)
        poly([q,u,v],pale,3)
        poly([q,v,o],jade,3)
        strand(u,v,gold,.006)
    if not k:bead((0,.037,-.088),.039,pearl,2)

# A cloud of stained porcelain butterflies drinking from a broken glaze jar.
part('jar')
lathe(o,[(0,.216),(.052,.22),(.256,.308),(.45,.291),(.583,.151),(.621,.176),(.672,.157)],
      [gold,pale,turquoise,pale,gold,jade],3,12)
for j in range(5):
    a=j*T/5
    p=polar(a,.066,.61)
    q=polar(a,.381+.113*(j%2),.921+.117*(j%3))
    strand(p,q,fern,.017,3)
    for s,_ in twins:
        u=polar(a+s*.85,.291,.164)
        feather(p.lerp(q,.256),p.lerp(q,.43)+u*.69,p.lerp(q,.53)+u,.083,moss,jade,polar(a+s*.85+pi/2,1),n=4)
    for k in range(5):
        v=polar(k*T/5,.113,.046)
        feather(q,q+v*.51,q+v,.036,pearl,blush,polar(k*T/5+pi/2,1),n=4)
    bead(q,.034,moon,2,6)
for j in range(9):
    a=j*T/9
    strand(polar(a,.219,.061),polar(a+.134,.312,.256),bronze,.006)
    strand(polar(a+.134,.312,.256),polar(a-.064,.298,.441),bronze,.008)
    strand(polar(a-.064,.298,.441),polar(a+.05,.151,.574),bronze,.006)
part('moth')
rod((0,0,-.092),(0,0,.147),.029,ink,3,6,.012)
bead((0,.006,-.094),.034,gold,1,6)
for s,tag in twins:
    strand((0,.012,-.084),(.074*s,.071,-.188),bronze,.006)
for s,tag in twins:
    part('mothWing'+tag,(s*.017,0,0),'moth')
    def spot(x,z,h=0):return pt(s*x,h,z)
    for borderPts,base,tip in [
         ([(.008,-.019),(.23,-.281),(.389,-.274),(.33,-.085),(.249,.044),(.136,.049)],lapis,celadon),
         ([(.018,.006),(.227,.018),(.271,.132),(.239,.181),(.172,.313),(.142,.165),(.064,.126)],jade,pearl)]:
        rim=[spot(x,z) for x,z in borderPts]
        hub=spot(.079,.017,.031)
        for j in range(len(rim)):
            a,b=rim[j-1],rim[j]
            p,q=hub.lerp(a,.828),hub.lerp(b,.828)
            poly([hub,p,q],base if j%2 else turquoise,3)
            poly([p,a,b,q],indigo,3)
            if j in [2,3,4]:poly([hub.lerp(p,.88),p.lerp(a,.61),q.lerp(b,.61)],tip,2)
            if j%2:strand(hub,a,bronze,.004)
    for x,z in [(.276,-.172),(.164,.096)]:
        orb(spot(x,z,.016),(.032,.009,.034),moon,2,6,3)
        orb(spot(x,z,.024),(.018,.006,.019),ink,3,6,3)

# The stellar ray at the old clock. Constellations are repeated on the
# underside so the field marks read from the bridge as well as from above.
part('ray')
spindle([(-.883,.071,.047,.013),(-.631,.324,.115,.035),(-.377,.516,.186,.048),(.131,.428,.209,.039),(.588,.235,.123,0),(.941,.069,.06,-.012)],
        [gold,indian,deep,lapis,indigo],12)
for s,tag in twins:
    horn((s*.251,.021,-.599),(s*.637,.16,-.847),(s*.367,.257,-1.227),.104,sky,3,8,7)
    bead((s*.39,.182,-1.132),.063,fire,2)
    v=pt(s*.373,.089,-.518)
    bead(v,.077,bronze,1);bead(v-south*.048,.041,moon,2)
    for k in range(3):
        strand((s*.36,-.064,-.336+.146*k),(s*.171,-.111,-.269+.133*k),sky,.017,3)
for s,tag in twins:
    part('rayWing'+tag,(s*.214,.034,0),'ray')
    def section(x,q):
        return pt(s*x,.13*sin(pi*q)-.026*x,-.612+.338*x+q*(1.36-.529*x))
    for j in range(5):
        for k in range(5):
            a,b=(j*.207,(j+1)*.207)
            u,v=k/5,(k+1)/5
            poly([section(a,u),section(b,u),section(b,v),section(a,v)],indian if k in (0,3) else deep,3)
        strand(section(j*.207,0),section((j+1)*.207,0),gold,.019)
        strand(section(j*.207,1),section((j+1)*.207,1),sky,.023,3)
    for side in [-1,1]:
        pts=[section(x,t)+up*side*.019 for x,t in [(.114,.128),(.242,.537),(.483,.609),(.544,.361),(.713,.154),(.922,.318)]]
        line(pts,.012,bronze,1,4)
        for j,p in enumerate(pts):bead(p,.045 if j%2 else .063,fire if j%2 else frost,2,6)
    seam=section(1.035,0)
    part('rayTip'+tag,tuple(seam),'rayWing'+tag)
    def blade(x,z):
        return pt(s*x,.116*sin(z*pi)*(1-x*.835)+.17*x*x,.358*x+z*(.81-.714*x))
    for j in range(6):
        for k in range(4):
            a,b=j*.178,(j+1)*.178
            u,v=k/4,(k+1)/4
            poly([blade(a,u),blade(b,u),blade(b,v),blade(a,v)],lapis if k%2 else indian,3)
        strand(blade(a,0),blade(b,0),gold,.014)
        strand(blade(a,1),blade(b,1),celadon,.013,2)
        if j%2:bead(blade(a,.351),.042,moon,2)
    horn(blade(.902,.743),blade(1.129,1)+south*.109,blade(1.116,1)+south*.442,.048,gold,1,6,5)
for j in range(5):
    part('rayTail'+str(j),(.0,.0,.868 if j==0 else .312),'ray' if not j else 'rayTail'+str(j-1))
    rod(o,(0,0,.331),.066-j*.011,indian,3,7,.052-j*.01)
    bead((0,0,.305),.042,fire if j%2 else celadon,2,6)
    if j==4:
        for s,_ in twins:feather(south*.138,(s*.15,.022,.311),(s*.179,.04,.632),.058,sky,fire,east,n=5)

# The letter-bearing hermit crab at the postal reef.
part('runner',(0,.219,0))
orb((0,0,-.117),(.276,.142,.266),orange,3,10,5)
for s,tag in twins:
    eye=pt(.131*s,.182,-.361)
    rod((s*.123,.032,-.263),eye,.023,apricot,3,6,.031)
    bead(eye,.055,paper);bead(eye-south*.035,.034,ink)
    bead(eye+pt(.01,.009,-.062),.009,fire,2)
    horn((s*.124,-.014,-.262),(s*.18,.09,-.438),(s*.292,.086,-.578),.011,sand,3,5,4)
for s,tag in twins:
    part('runnerClaw'+tag,(s*.174,.002,-.214),'runner')
    rod(o,(s*.148,-.011,-.123),.046,claret,3,7,.067)
    orb((s*.184,-.003,-.167),(.103,.083,.107),orange,3,9,5)
    horn((s*.197,0,-.211),(s*.226,.017,-.316),(s*.117,.005,-.369),.072,orange,3,6,6)
    horn((s*.158,.002,-.192),(s*.104,.004,-.272),(s*.082,.061,-.329),.043,paper,3,6,6)
    for j in range(3):
        part('runner'+tag+str(j),(s*.187,0,(j-1)*.141-.037),'runner')
        q=pt(s*(.196+.036*(j%2)),.074,.089*(j-1))
        rod(o,q,.046,apricot,3,6,.031)
        bead(q,.044,claret)
        part('runnerToe'+tag+str(j),tuple(q),'runner'+tag+str(j))
        end=pt(s*.137,-.231,(j-1)*.069)
        rod(o,end,.037,orange,3,6,.026)
        rod(end,(s*.148,-.296,(j-1)*.09),.024,sand,3,5,.008)
part('spiral',(0,.197,.048),'runner')
lathe(o,[(-.161,.161),(-.089,.279),(.052,.323),(.139,.277),(.188,.232),(.244,.213),(.274,.188),(.319,.146),(.34,.141),(.414,.037),(.441,.017)],
      [plum,blush,sand,pearl,orange,rose,paper,sand,blush,pearl],3,12,.084)
for j in range(12):
    a=T*j/12
    u=polar(a,.319,.042)
    horn(u,polar(a+.236,.399,.115),polar(a+.298,.373,.203),.047,pearl,3,4,5)
    bead(polar(a+.132,.283,.133),.034,celadon,2,6)
line([(.111,-.118,-.24),(.127,.104,-.29),(.108,.213,-.208),(.117,.27,.191),(.123,.024,.331),(.117,-.116,.203)],.019,red,3,5)
for side,_ in twins:
    # The nacre grows in spirals on both cheeks, clear of the front pocket.
    face=pt(.303*side,.12,.011)
    orb(face,(.047,.163,.173),sand,3,10,5)
    for j in range(24):
        def nautilus(n):
            angle=n*T/13
            return face+pt(.049*side,.006*n*cos(angle),.006*n*sin(angle))
        strand(nautilus(j),nautilus(j+1),pearl if j%4 else rose,.011,3)
handbill((0,.218,-.279),.93)
tie((.131,.183,-.307),.091,red)

# A lamp raft built into the scutes of a swimming turtle.
part('turtle')
spindle([(-.88,.126,.136,0),(-.738,.426,.208,.042),(-.411,.632,.31,.049),(0,.681,.367,.067),(.494,.552,.299,.061),(.761,.311,.203,.056),(.897,.095,.106,.014)],
        [jade,moss,indigo,jade,moss,indigo],12)
def shield(x,z,h=0):
    return pt(.739*x,.044+.407*sqrt(max(0,1-x*x-z*z))+h,.961*z)
for j in range(12):
    a=T*j/12
    for k in range(3):
        t=.317+.23*k;u=t+.224
        def q(angle,f):return shield(f*sin(angle),f*cos(angle))
        p,r1,r2,r3=q(a,t),q(a,u),q(a+T/12,u),q(a+T/12,t)
        apex=q(a+T/24,(t+u)/2)+up*.041
        for b,c in [(p,r1),(r1,r2),(r2,r3),(r3,p)]:
            poly([b,c,apex],[jade,turquoise,azul][(j+k)%3],3)
        strand(p,r1,bronze,.012);strand(r1,r2,gold,.013)
        if k==2 and j%2==0:bead(apex,.039,fire,2,7)
    v=polar(a,1)
    p=shield(v.x,v.z)
    if j%3!=0:bead(p,.049,gold,1)
for j in range(3):
    # Pale belly plates are visible from the water below.
    lathe((0,-.242+.016*j,(j-1)*.351),[(-.052,.263,.213),(-.038,.339,.244),(.074,.486,.282)],[sand,pearl],3,9)
part('turtleHead',(0,-.021,-.687),'turtle')
rod(o,(0,.08,-.352),.137,jade,3,9,.123)
orb((0,.122,-.384),(.212,.166,.228),turquoise,3,12,6)
orb((0,.046,-.423),(.162,.087,.189),pearl,3,9,5)
for s,_ in twins:
    v=pt(s*.143,.151,-.516)
    bead(v,.067,gold,1);bead(v+pt(s*.019,0,-.018),.05,ink)
    bead(v+pt(s*.039,.017,-.059),.012,paper,2)
    for j in range(4):bead((s*(.076+.032*j),.229-.022*j,-.42+.028*j),.024,pale)
line([(-.071,.074,-.594),(0,.051,-.61),(.071,.074,-.594)],.009,ink,3,4)
for s,tag in twins:
    part('turtleFin'+tag,(s*.454,-.069,-.437),'turtle')
    def flipper(a,w):
        return pt(s*a,-.176*a-.131*w*w+.13*sin(a*4),.697*a*a-.183+.264*w*(1-a**3))
    for j in range(6):
        a,b=j/6,(j+1)/6
        for k in range(-2,2):
            u,v=k*.5,(k+1)*.5
            poly([flipper(a,u),flipper(a,v),flipper(b,v),flipper(b,u)],(moss,jade,turquoise,pale)[k+2],3)
        strand(flipper(a,-1),flipper(b,-1),gold,.017)
        if j%2==0:bead(flipper(a,.046),.035,celadon,2,6)
    part('turtleBack'+tag,(s*.376,-.067,.551),'turtle')
    feather(o,(s*.416,-.09,.101),(s*.463,-.143,.578),.187,jade,pearl,east,turquoise,True,7)
part('lantern',(0,.381,.013),'turtle')
lathe(o,[(0,.196),(.088,.249),(.157,.201),(.21,.109),(.247,.161),(.291,.142)],[indigo,gold,ink,bronze,gold],3,8)
lathe(o,[(.271,.14),(.338,.202),(.591,.181),(.655,.141)],[orange,fire,ember],2,8)
for j in range(8):
    a=j*T/8
    line([polar(a,.142,.283),polar(a,.209,.345),polar(a,.19,.603),polar(a,.138,.654)],.012,bronze,1,4)
    if j%2==0:strand(polar(a,.157,.245),polar(a,.266,.665),oak,.018,3)
lathe(o,[(.623,.297),(.676,.281),(.736,.144),(.838,.071),(.874,.08),(.94,.017)],
      [gold,indian,indigo,bronze,gold],3,8)
for s,_ in twins:
    knot=pt(s*.273,.638,0)
    strand(knot,knot-up*.148,red,.009,3)
    bead(knot-up*.15,.037,fire,2,6)
    rod(knot-up*.174,knot-up*.286,.013,lacquer,3,5,.034)

for k,data in parts.items():assemble(k,data)
export()
# A study in two rows. Each species has editable parent-relative origins and a
# short motion preview. The in-game cycles include changes of direction and flight.
studies=[
 ('01   |   归笺鹭',['egret'],(-5.71,1.28,2.06),-.76),
 ('02   |   照水鲤',['amber','mist'],(-4.576,1.16,-1.78),-.956),
 ('03   |   拾红鹿',['fawn'],(-1.879,0,-1.78),-.721),
 ('04   |   听贝獭',['bollard','otter'],(.292,0,-1.78),.42),
 ('05   |   巡星鳐',['ray'],(-1.51,1.366,2.17),-.426),
 ('06   |   霁青蝶',['moth','jar'],(2.529,0,-1.78),.32),
 ('07   |   寄信蟹',['runner'],(4.931,0,-1.78),.427),
 ('08   |   摇灯龟',['turtle'],(3.63,1.044,2.38),.624)
]
for title,roots,pos,yaw in studies:
    col=place_collection(title)
    for base in roots:
        ob=bpy.data.objects['fg_'+base]
        for obj in [ob,*ob.children_recursive]:transfer(obj,col)
        ob.location+=V(trans(pos))
        ob.rotation_euler[2]=yaw
        if base=='moth':ob.location.z+=1.581
        if base=='mist':ob.location.z-=.559;ob.rotation_euler[2]+=pi
for s,tag in twins:bpy.data.objects['fg_otterPaw'+tag].rotation_euler[0]=1.047
for frame,t in [(1,0),(13,1),(25,0),(37,-1),(49,0)]:
    for s,tag in twins:
        for k,amt in [('egretWing',.711),('egretFan',.184),('rayWing',.301),('rayTip',.231),('turtleFin',.391),('mothWing',1.04)]:
            a=bpy.data.objects['fg_'+k+tag]
            a.rotation_euler[1]=-t*s*amt
            a.keyframe_insert('rotation_euler',frame=frame)
    for k,turn0,pitch in [('amberTail',.641,0),('mistTail',-.646,0),('fawnNeck',.101,-.313),('otterHead',.421,.061),('runnerClawR',.315,.19),('turtleHead',-.183,.11)]:
        a=bpy.data.objects['fg_'+k]
        a.rotation_euler[0]=t*pitch;a.rotation_euler[2]=t*turn0
        a.keyframe_insert('rotation_euler',frame=frame)
sc.frame_start=1;sc.frame_end=49;sc.frame_set(7)
finish(pack,(-.531,.903,.108),12.083)
