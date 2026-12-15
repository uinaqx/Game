"""A modular cast for the harbour and its neighbouring islands.
blender -t 1 -b --factory-startup --python-exit-code 1 --python work/studio/citizens.py

Model space uses metres, Y up, facing -Z. Each upper arm, sleeve, hand prop
and moving part of a stall is authored about its own joint. citizens.js
solves the arm chains to the handles, paper or thread each frame.
"""
from pathlib import Path
exec((Path(__file__).parent/'library.py').read_text('utf-8'))
pack='Citizens'
r.seed(29830)
wood=(100,58,49); tea=(156,94,59); peach=(245,179,131); straw=(221,163,80)
milk=(255,239,204); porcelain=(216,244,224); gourd=(240,157,52); wine=(133,37,61)
saffron=(243,141,46); umber=(59,35,44); hair=(30,32,51); vermilion=(224,55,36)
lagoon=(29,152,148); wave=(43,94,136); leaf=(105,153,66); lilac=(145,84,138)
plum=(109,43,82); smoke=(142,166,169); grain=(224,192,143); mist=(155,208,199)
# Two cuts. Wide hems for stationary merchants, a shorter jacket and
# individually bound calves for the children and the men on the quay.
wardrobe={
    'river': (wave,ink,pearl,red), 'cinnabar': (wine,plum,pearl,jade),
    'bamboo': (jade,indigo,mist,saffron), 'cloud': (grain,wave,indigo,red),
    'plum': (plum,indigo,rose,pearl), 'sun': (gourd,russet,milk,jade),
    'coral': (lacquer,indigo,pearl,wave), 'reef': (indigo,lagoon,celadon,pearl)
}
short={'sun','coral'}
def name(k):
    return ('distant_' if low else '')+'civ_'+k

def new(key,p=(0,0,0),parent=''):
    start(name(key),tuple(p),name(parent) if parent else '')

def sphere(p,s,c,m=3,n=8,q=4):
    orb(p,s,c,m,5 if low else n,3 if low else q)

def stick(a,b,w,c,m=3,n=5,w2=None):
    rod(a,b,w,c,m,4 if low else n,w2)

def disc(p,h,w,c,m=3,n=10):
    lathe(p,[(-h/2,w),(h/2,w)],c,m,6 if low else n)

def pleats(p,rows,col,n=16):
    rr=[]
    for y,x,z,amount in rows:
        ring=[]
        for i in range(n):
            a=i*T/n
            f=1-amount*(i%2)
            ring.append(V(p)+pt(sin(a)*x*f,y,-cos(a)*z*f))
        rr.append(ring)
    rings(rr,col,3,True,.06)

def knot(p,w,c,trail=.17):
    p=V(p)
    for s in (-1,1):
        v=pt(s*w,.25*w,0)
        poly([p,p+v*.81+up*w*.25,p+v+up*w*.04,p+v*.9-up*.55*w],c,3)
        end=p+pt(.63*s*w,-trail*(1+.16*s),-.021)
        stick(p,end,w*.078,c,3,4,w*.165)
        if not low:stick(end,end-up*.019,w*.16,gold,1,4)
    sphere(p,(w*.28,w*.286,w*.23),c)

def robe(k):
    c,hem,ed,belt=wardrobe[k]
    # Feet and pleated skirt stay grounded when the wearer bows from the waist.
    if k not in short:
        new(k+'_base')
        for s in (-1,1):
            x,z=.129*s,.054*s
            lathe((x,0,z),[(.006,.083,.144,-.038),(.039,.086,.15,-.038),(.109,.076,.117,-.02),(.26,.073,.083)], [bronze,ink,hem],3,6 if low else 9)
        pleats(o,[(.116,.296,.24,.094),(.15,.298,.247,.1),(.192,.287,.243,.105),(.81,.197,.163,0),(.947,.16,.14,0)],
               [hem,ed,hem,c],10 if low else 18)
        # Contrasting apron with a cloud and a double border.
        for s in (-1,1):
            poly([(0,.887,-.158),(s*.115,.885,-.14),(s*.175,.248,-.218),(0,.21,-.245)],c,3)
            if not low:
                line([(0,.243,-.256),(s*.169,.273,-.225),(s*.117,.88,-.16)],.007,ed,3,4)
                for j in range(2):
                    x=s*(.088-.046*j)
                    shard((x,.303+j*.035,-.247),(x,.366+j*.042,-.239),.021,ed,3)
            poly([(0,.869,.163),(s*.12,.88,.138),(s*.16,.25,.22),(0,.22,.25)],c,3)
        if not low:
            shard((0,.322,-.253),(0,.492,-.228),.039,ed,3)
            shard((0,.357,-.259),(0,.433,-.243),.016,belt,3)
    else:
        new(k+'_leg',(.108,.83,0))
        lathe(o,[(-.402,.087,.092),(-.266,.12,.104),(-.066,.11,.113),(.066,.083,.091)],hem,3,6 if low else 9)
        new(k+'_calf',(0,-.401,0),k+'_leg')
        lathe(o,[(-.364,.066,.068),(-.109,.085,.079),(-.068,.101,.094),(.074,.092,.095)],[ed,belt,hem],3,6 if low else 9)
        if not low:
            for y in [-.299,-.25]:disc((0,y,0),.022,.079,hem)
        new(k+'_shoe',(0,-.349,0),k+'_calf')
        lathe(o,[(-.08,.085,.161,-.055),(-.046,.09,.167,-.055),(.018,.086,.15,-.058),(.059,.067,.094)], [gold,ink,c],3,6 if low else 9)
        if not low:
            sphere((0,.004,-.193),(.064,.039,.044),belt)
            for s in (-1,1):stick((s*.08,.015,-.08),(0,.046,-.13),.013,ed)
    new(k+'_coat',(0,.905,0))
    lathe(o,[(-.151,.223,.178),(-.121,.218,.172),(.038,.181,.154),(.141,.162,.132),(.316,.216,.151),(.414,.242,.137),(.478,.144,.116)],
          [ed,c,c,c,c,hem],3,8 if low else 12,.045)
    lathe(o,[(-.067,.218,.175),(-.055,.221,.173),(.031,.207,.166),(.045,.204,.167)],[hem,belt,ed],3,8 if low else 12)
    # Cross collar. The border sits proud of the front of the robe.
    for s in (-1,1):
        pts=[(s*.076,.482,-.085),(s*.107,.413,-.132),(-s*.014,.269,-.167),(-s*.156,.113,-.079)]
        for j in range(3):
            u,v=V(pts[j]),V(pts[j+1])
            n=pt(s*.042,-.019,.011)
            poly([u,u+n,v+n,v],hem,3)
        if not low:line(pts,.013,ed,3,4)
    lathe((0,.451,0),[(0,.108),(.095,.097)],peach,3,7)
    if not low:
        knot((.126,-.011,-.145),.058,belt,.211)
        for j in (-1,1):shard((j*.039,-.05,-.171),(j*.039,.019,-.174),.026,gold,1)
        for h in [0,.042]:
            stick((-.044,.132+h,-.156),(.029,.132+h,-.164),.008,ed)
        # Contrasting tied bow on the back.
        knot((0,.009,.177),.133,belt,.202)
    new(k+'_arm',(.204,.39,0),k+'_coat')
    lathe(o,[(-.357,.086),(-.278,.099),(-.059,.117),(.032,.103),(.085,.064)], [hem,c,c,c],3,6 if low else 9,.042)
    new(k+'_sleeve',(0,-.321,0),k+'_arm')
    lathe(o,[(-.286,.071),(-.254,.115),(-.232,.114),(-.205,.105),(-.049,.09),(.067,.085)], [hem,ed,hem,c,c],3,6 if low else 9,.04)
    sphere((0,-.314,0),(.061,.077,.054),peach,3,7)
    if not low:
        sphere((.035,-.307,-.036),(.027,.051,.028),peach,3,6)
        for j in range(4):
            a=T*j/4
            shard(polar(a,.111,-.201),polar(a,.099,-.132),.018,ed,3)

def portrait(k):
    new(k,(0,.47,0))
    grey=k in ['grey','rice']
    h=(173,178,179) if grey else hair
    base=porcelain if k in ('diver','shell') else (255,220,181) if k in ('boy','bun','veil','cook') else pearl
    # Lacquered masks with painted lids and cheeks. No bright combat gaze.
    sphere((0,.166,.028),(.158,.185,.168),h,3,12,6)
    lathe((0,0,-.043),[(.003,.049,.079,-.029),(.052,.115,.122,-.012),(.153,.149,.144),(.231,.143,.14),(.282,.107,.117)],base,3,8 if low else 12)
    if not low:
        for s in (-1,1):
            sphere((s*.14,.115,-.018),(.024,.043,.027),peach,3,5,3)
            eye=[(s*.022,.132,-.187),(s*.062,.137,-.176),(s*.094,.154,-.155)]
            line(eye,.009,ink,3,4)
            stick((s*.036,.168,-.185),(s*.089,.181,-.164),.008,h,3,4,.003)
            stick((s*.063,.107,-.173),(s*.095,.12,-.152),.006,(231,108,75))
            if k in ('flower','bun','veil'):
                stick((s*.125,.096,-.099),(s*.164,.014,-.107),.006,gold,1,4)
                sphere((s*.164,.012,-.107),(.015,.032,.016),vermilion,3,5,3)
            if grey:stick((s*.025,.075,-.175),(s*.104,.011,-.162),.026,h,3,5,.003)
            else:stick((0,.061,-.177),(s*.023,.065,-.173),.005,russet,3,4,.003)
        shard((0,.094,-.194),(0,.134,-.191),.015,peach,3)
    # Distinct silhouettes allow the whole street to read from the bridge.
    lathe(o,[(.195,.161,.171,.008),(.261,.165,.184),(.31,.129,.161),(.342,.072,.09)],h,3,7 if low else 10)
    for s in [-1,1]:
        stick((s*.118,.244,-.084),(s*.151,.061,-.01),.049,h,3,5,.019)
    if k in ('cook','rice','boy'):
        c=milk if k=='cook' else red if k=='rice' else jade
        lathe(o,[(.194,.167,.19),(.247,.174,.191),(.269,.16,.186)],[c,scale(c,.84)],3,8 if low else 12)
        sphere((0,.342,.061),(.091,.099,.091),h)
        disc((0,.308,.061),.046,.105,c)
        if not low:knot((0,.232,.18),.096,c)
    if k in ('flower','bun','veil','grey'):
        if k in ('flower','bun'):
            for s in (-1,1):
                sphere((s*.139,.268,.059),(.1,.106,.103),h,3,9,5)
                if not low:
                    hoop((s*.144,.278,.006),.09,.012,gold if k=='flower' else red,1 if k=='flower' else 3,12)
                    knot((s*.187,.278,-.068),.071,rose if k=='flower' else lacquer,.17)
                if k=='flower':
                    stick((s*.145,.229,.123),(s*.183,-.144,.226),.046,h,3,6,.021)
                    disc((s*.18,-.088,.214),.033,.038,gold,1)
        else:
            sphere((0,.311,.151),(.137,.104,.128),h)
            stick((-.196,.257,.149),(.238,.371,.067),.013,gold,1,6)
            sphere((.229,.369,.069),(.033,)*3,lagoon)
            if not low:
                knot((-.118,.27,.1),.086,vermilion)
                for j in range(4):
                    a=j*pi/2
                    sphere((.227+.049*cos(a),.37+.043*sin(a),.064),(.031,.032,.021),milk)
    if k=='scholar':
        lathe(o,[(.203,.17,.189),(.232,.175,.192),(.274,.179,.193),(.349,.132,.164),(.42,.096,.134)],
              [jade,indigo,ink,indigo],3,8 if low else 12)
        shard((0,.205,-.201),(0,.316,-.171),.038,gold,1)
        stick((-.184,.34,.003),(.22,.376,.003),.011,bronze,1)
        for s in (-1,1):stick((s*.114,.261,.098),(s*.169,-.153,.236),.03,indigo,3,4,.011)
    if k=='straw':
        lathe(o,[(.198,.422),(.22,.437),(.243,.412),(.28,.314),(.391,.104),(.405,.063)],
              [ink,straw,tea,straw,red],3,9 if low else 16)
        if not low:
            for j in range(12):stick(polar(j*T/12,.406,.243),up*.437,.006,tea,3,4)
            for s in [-1,1]:stick((s*.207,.22,0),(s*.027,-.023,-.11),.008,straw)
    if k in ('diver','shell'):
        # The students in the drowned classroom wear copper bells and small fin crests.
        for s in [-1,1]:
            sphere((s*.16,.16,.018),(.05,.088,.088),bronze,1)
            sphere((s*.2,.16,.018),(.021,.051,.05),celadon,2)
            for j in range(2 if low else 3):
                stick((s*.182,.224,.06),(s*(.34-.037*j),.279+j*.084,.15+.061*j),.047,lagoon if j%2 else mist,3,5,.004)
        lathe(o,[(.207,.168,.191),(.235,.172,.195),(.263,.179,.196),(.349,.142,.159),(.372,.088,.073)],
              [gold,ink,lagoon,bronze],3,8 if low else 12)
        shard((0,.207,-.2),(0,.322,-.183),.034,celadon,2)
        if k=='diver':
            stick((0,.354,0),(0,.479,.02),.047,gold,1,5,.016)
            sphere((0,.475,.02),(.036,)*3,celadon,2)
    if k=='bird':
        for s in (-1,1):
            poly([(0,.23,-.174),(s*.216,.305,-.151),(s*.125,.085,-.164),(0,.082,-.203)],milk,3)
            stick((s*.029,.137,-.201),(s*.138,.195,-.191),.017,ink)
            stick((s*.067,.122,-.204),(s*.125,.144,-.19),.009,red)
        rod((0,.128,-.174),(0,.091,-.284),.049,gold,1,4,.002)
        knot((0,.302,.137),.158,vermilion,.26)

def paper_light(p,s,c):
    p=V(p)
    lathe(p,[(s*y,s*x) for y,x in [(-.243,.102),(-.207,.102),(-.144,.177),(.123,.18),(.203,.105),(.23,.102)]],
          [bronze,c,c,c,bronze],3,6 if low else 10)
    lathe(p,[(-.152*s,.179*s),(.131*s,.182*s)],c,2,6 if low else 10)
    if not low:
        for j in range(6):
            u=polar(j*T/6,.187*s)
            stick(p+u-up*.157*s,p+u+up*.137*s,.009*s,russet)
        for y in [-.162,.139]:disc(p+up*y*s,.014*s,.178*s,gold,1)
    stick(p-up*.23*s,p-up*.377*s,.018*s,red,3,5,.042*s)

def plinth(x,z,w,d,h,c):
    box((x,h-.05,z),(2*w,.1,2*d),c,3)
    box((x,h-.113,z),(w*2+.01,.036,d*2+.012),bronze,1)
    for s in [-1,1]:
        for e in [-1,1]:
            a=pt(x+(w-.09)*s,0,z+(d-.075)*e)
            box(a+up*(h*.482),(.102,h*.955,.104),wood,3)
            if not low:box(a+up*.056,(.129,.112,.129),bronze,1)
        if not low:
            box((x,h*.285,z+(d-.075)*s),(1.88*w,.078,.065),wood,3)
            box((x+(w-.09)*s,h*.33,z),(.069,.057,1.81*d),wood,3)
    if not low:
        for j in [-1,1]:box((x,h+.002,z+d*j*.41),(w*2,.006,.012),wood,3)

def awning(c,ed):
    """Three bamboo bows, suspended scalloped silk and split shop curtains."""
    for s in (-1,1):
        x=s*1.264
        stick((x,0,.041),(x,2.478,.041),.052,wood,3,7,.041)
        stick((x,1.731,.041),(x,2.324,-.631),.036,tea)
        stick((x,2.488,.472),(x,2.299,-1.092),.045,tea)
        if not low:
            for y in [.13,.87,1.832,2.33]:disc((x,y,.041),.074,.061,gold,1)
            stick((x,2.176,-.964),(x,.612,-.944),.026,wood)
            stick((x,1.833,-.964),(x,2.319,-.881),.028,bronze,1)
    for z,y in [(.4,2.476),(-1,2.302)]:stick((-1.579,y,z),(1.579,y,z),.051,wood)
    for i in range(-4,4):
        col=c if i%2 else scale(c,.86)
        def seam(u,v):
            x=(i+u)*.38
            return pt(x,2.573-.211*v-.084*sin(v*pi)+.157*(abs(x)/1.52)**4+.03*sin(pi*u),.464-1.54*v)
        for t in range(3):
            poly([seam(0,t/3),seam(1,t/3),seam(1,(t+1)/3),seam(0,(t+1)/3)],col,3)
            if not low:stick(seam(0,t/3),seam(0,(t+1)/3),.009,ed)
        a,b=seam(.019,1),seam(.976,1)
        u=pt(.032,-.232-.054*abs(i+.5),-.038)
        poly([a,b,b+u,a+u],col,3)
        stick(a,b,.018,gold,1)
        stick(a+u,b+u,.012,ed)
        if not low:shard((a+b)*.5+u*.142-south*.019,(a+b)*.5+u*.862-south*.025,.094,ed,3)
    box((0,.521,-.956),(2.43,.552,.026),c,3)
    for j in [-3,-2,2,3]:
        x=.341*j
        shard((x,.389,-.981),(x,.728,-.981),.106,ed,3)
        if not low:shard((x,.438,-1.041),(x,.655,-1.041),.045,c,3)
    if not low:
        for y in [.282,.749]:stick((-1.213,y,-.98),(1.213,y,-.98),.014,ed)
    # A woodcut of the bowl in which the first harbour lamp came ashore.
    poly([(-.266,.542,-.99),(.266,.542,-.99),(.131,.396,-.99),(-.131,.396,-.99)],ed,3)
    box((0,.37,-.991),(.215,.023,.014),ed,3)
    for x in (-.093,0,.093):
        line([(x,.564,-.99),(x-.026,.623,-.99),(x+.031,.674,-.99),(x,.713,-.99)],.011,ed,3,4)

def bowl(p,s=1,filled=True):
    p=V(p)
    lathe(p,[(h*s,w*s) for h,w in [(-.093,.065),(-.071,.066),(-.061,.093),(-.018,.143),(.027,.155),(.036,.161)]],
          [jade,porcelain,porcelain,wave,gold],3,6 if low else 11)
    disc(p+up*.037*s,.003*s,.144*s,tea if filled else porcelain)
    if not low and filled:
        for i in range(2):
            v=p+pt((i-.5)*.128,.039,.021*i)*s
            sphere(v,(.059*s,.018*s,.044*s),milk,3,7,3)
            sphere(v+up*.012*s,(.028*s,.016*s,.027*s),gourd,3,6,3)
        for j in range(6):
            a=T*j/6
            box(p+polar(a,.114*s,.043*s),(.039*s,.01,.018*s),leaf,3,a*.7)

def noodle_shop():
    new('kitchen')
    plinth(0,-.61,1.324,.344,.811,tea)
    awning(jade,pearl)
    # Brass stove, broth, forked handles, a stack of bowls, chopsticks, greens.
    p=pt(-.157,.812,-.579)
    lathe(p,[(0,.236),(.048,.234),(.065,.214),(.093,.259),(.178,.288),(.209,.302),(.23,.301)],
          [ink,ember,bronze,iron,ink,gold],3,8 if low else 14)
    disc(p+up*.231,.005,.282,(218,122,49),3,14)
    if not low:
        for j in range(8):
            a=T*j/8
            box(p+polar(a,.183,.239),(.09,.011,.03),leaf if j%2 else grain,3,a)
        for s in [-1,1]:
            line([p+pt(s*.26,.123,0),p+pt(s*.348,.126,0),p+pt(s*.358,.203,0),p+pt(s*.283,.178,0)],.018,gold,1)
    for j in range(2 if low else 5):bowl((.633,.893+.043*j,-.626),.86,False)
    bowl((.992,.898,-.621),.904)
    lathe((-.956,.816,-.63),[(0,.098),(.134,.113),(.174,.094)], [indigo,jade],3,8)
    if not low:
        for j in range(11):
            a=T*j/11
            stick(pt(-.956,.891,-.63)+polar(a,.047),pt(-.956,1.195+.037*cos(5*a),-.63)+polar(a,.124),.009,straw if j%2 else red,3,4)
            stick(pt(-.681,.837,-.678)+polar(a,.039),pt(-.617,1.041+.047*cos(3*a),-.603)+polar(a,.108),.018,leaf,3,4,.011)
        bowl((-.669,.885,-.66),.785,False)
    # The fire carried in a little porcelain bowl is described in the letters.
    stick((-1.259,0,-.653),(-1.537,2.699,-.81),.031,wood)
    bowl((-1.552,2.752,-.813),1.36,False)
    for j in range(3):
        stick(pt(-1.551,2.798,-.813)+polar(T*j/3,.062),pt(-1.562+.05*cos(j),3.093-.051*j,-.813),.071,fire if j==0 else ember,2,6,.002)
    stick((1.327,2.34,-1.058),(1.327,2.088,-1.058),.013,ink)
    paper_light((1.327,1.858,-1.058),1.01,ember)
    new('bowl',(.269,1.13,-.326))
    bowl(o,.863)
    new('spoon',(-.157,1.044,-.579))
    stick((-.043,0,.047),(-.264,.153,.227),.018,tea,3,6,.024)
    disc((0,0,0),.038,.077,bronze,1)
    lathe(o,[(-.041,.036),(-.018,.075),(.021,.092)],[ink,iron],1,8)
    new('broth')
    lathe(o,[(-.01,.077),(.014,.079)],gourd,3,8)
    new('pour')
    stick(o,(0,-1,0),.009,gourd,3,5,.016)
    new('mist')
    # Narrow paper cut steam wisps, faded by scaling at the ends of their arc.
    for j in range(6):
        def curl(t):
            return pt(.047*sin(t*5.31),t*.318,.019*cos(t*4.61))
        a,b=curl(j/6),curl((j+1)/6)
        poly([a-east*.018,a+east*.008,b+east*.009,b-east*.013],(162,158,139),2)
    # The soup choice leaves either a dish of fresh shoots or a covered bowl.
    new('sprouts')
    for j in range(9):
        a=j*T/9
        stick(polar(a,.071,.036),polar(a,.093,.13+.028*sin(2*a)),.008,milk)
        sphere(polar(a,.101,.14+.029*sin(2*a)),(.031,.022,.021),leaf,3,5,3)
    new('cover')
    lathe(o,[(0,.139),(.054,.151),(.082,.137),(.112,.082),(.17,.021)],[red,pearl,lacquer,wine],3,8,.06)
    knot((0,.168,0),.061,red,.048)

def fish(p,s,c,lit=True):
    """Horizontal fish. Ribbed oiled paper tapers to a double tail."""
    p=V(p)
    ring=[]
    for x,h,z in [(-.344,.064,.06),(-.246,.134,.125),(-.072,.159,.146),(.102,.127,.101),(.264,.034,.039)]:
        n=5 if low else 8
        ring.append([p+pt(x,h*sin(T*j/n),z*cos(T*j/n))*s for j in range(n)])
    rings(ring,[c,fire if lit else white,c,c],2 if lit else 3,True,.08)
    for e in [-1,1]:
        def here(x,y,z):
            return p+pt(x,y,z*e)*s
        a,b=here(.251,0,0),here(.424,.121*e,.038)
        poly([a,b,here(.349,.02*e,-.014),here(.352,-.031*e,.006)],vermilion if lit else wave,3)
        poly([here(-.13,0,.124),here(.094,-.164,.158),here(.044,-.01,.139)],jade if lit else indigo,3)
        eye=here(-.221,.032,.125)
        sphere(eye,(.044*s,.044*s,.024*s),pearl,3,6,3)
        if not low:
            sphere(eye+south*e*.016*s,(.024*s,.024*s,.017*s),ink,3,6,3)
            for j in range(3):
                x=-.068+j*.061
                stick(here(x,.049,.14-.008*j),here(x+.025,-.049,.146-.011*j),.009*s,red if lit else jade,3,4)
    poly([p+pt(-.143,.121,0)*s,p+pt(.061,.24,0)*s,p+pt(.103,.107,0)*s],lacquer if lit else wave,3)
    if lit:
        stick(p-up*.145*s,p-up*.311*s,.011*s,gold,1,5,.014*s)
        stick(p-up*.31*s,p-up*.444*s,.017*s,red,3,6,.041*s)
        if not low:
            for j in (1,2,3):
                for i in range(len(ring[j])):stick(ring[j][i-1],ring[j][i],.006*s,bronze,1,3)

def light_rack():
    new('lightBooth')
    plinth(0,-.633,1.351,.318,.785,wood)
    for s in [-1,1]:
        p=pt(1.251*s,0,.214)
        stick(p,p+up*2.722,.057,tea,3,7,.032)
        disc(p+up*2.604,.137,.064,gold,1)
        stick(p+up*1.872,p+pt(s*.299,2.389,-.242),.021,wood)
        for j in range(2 if low else 4):
            box((s*.991,.817+.028*j,-.628),(.466,.028,.377),[vermilion,straw,pearl,red][j],3,j*.091)
        for j in range(2):
            pos=pt(s*(.527+.18*j),.787,-.689+.038*j)
            lathe(pos,[(0,.074),(.02,.079),(.135,.073),(.151,.08)],[gold,red if j else jade,gold],3,7)
            if not low:disc(pos+up*.171,.04,.029,tea)
    line([(-1.728,2.504,-.077),(-1.219,2.389,.129),(0,2.341,.101),(1.219,2.389,.129),(1.728,2.504,-.077)],.044,wood,3)
    for j in range(-3,3):
        x=j*.496
        poly([(x,2.389,.138),(x+.489,2.389,.138),(x+.479,2.094,.12),(x+.011,2.094,.12)],red if j%2 else wine,3)
        if not low:shard((x+.243,2.111,.08),(x+.243,2.366,.08),.127,pearl,3)
    new('goldfish',(0,1.212,-.442))
    fish(o,.83,ember)
    new('seaFish',(0,1.211,-.442))
    fish(o,.83,sea)
    new('brush',(.091,1.15,-.473))
    stick(o,(0,.033,0),.004,ink,3,6,.019)
    stick((0,.033,0),(0,.096,0),.019,ink,3,6,.012)
    stick((0,.096,0),(0,.406,0),.011,tea,3,6,.014)
    disc((0,.108,0),.031,.014,gold,1)
    disc((0,.396,0),.034,.016,gold,1)
    new('cord')
    stick(o,(0,-1,0),.008,red,3,4)
    new('pole')
    stick((0,-.139,0),(0,.667,0),.019,tea,3,6,.012)
    stick((0,.637,0),(0,.637,-.133),.016,gold,1)
    new('wheel')
    for j in range(5):
        v=polar(T*j/5,1)
        v=pt(v.x,v.z,0);u=pt(-v.y,v.x,0)
        c=[red,sea,pearl,lacquer,gourd][j]
        a,b,d= .201*v-.118*u,.365*v,.289*v+.197*u
        poly([o,a,b,d],c,3)
        poly([o,d,a-south*.079],scale(c,.811),3)
        stick(a,b,.009,pearl)
    sphere((0,0,-.046),(.055,.055,.053),fire,2)
    new('guidingLamp')
    paper_light((0,-.379,0),.852,fire)
    hoop((0,-.122,0),.123,.011,bronze,1,12)

def envelope(p,w=.41,h=.239):
    p=V(p)
    box(p,(w,.022,h),pearl,3)
    for s in (-1,1):stick(p+pt(w*s*.495,.012,h*.481),p+pt(0,.012,-h*.11),.004,tea)
    disc(p+pt(0,.017,-h*.11),.012,w*.085,lacquer)

def scroll(p,s):
    p=V(p)
    box(p,(.284*s,.472*s,.022),milk,3)
    for a in (-1,1):stick(p+pt(-.191,.234*a,0)*s,p+pt(.191,.234*a,0)*s,.019*s,wood)
    if not low:
        for i in range(-2,3):
            for j in range(3):
                y=.18-j*.11
                stick(p+pt(.043*i,y,.013)*s,p+pt(.043*i,y-.075+.021*sin(j+4*i),.013)*s,.005*s,ink,3,4)
    box(p+pt(.062,-.142,.014)*s,(.061*s,.071*s,.008),lacquer,3)
    box(p+pt(.062,-.142,-.014)*s,(.061*s,.071*s,.008),lacquer,3)

def correspondence():
    new('paper')
    scroll(o,1)
    new('letterBox')
    plinth(0,-.602,1.075,.361,.934,tea)
    # A tall bamboo tube for petitions, a lamp, sheets, a vermilion seal and an inkstone.
    p=pt(-1.034,0,-.39)
    lathe(p,[(0,.147),(.084,.156),(.127,.139),(1.236,.132),(1.287,.151),(1.326,.146)],
          [bronze,pine,jade,lagoon,jade],3,9)
    disc(p+up*1.329,.016,.104,ink)
    for y in [.53,.884,1.252]:disc(p+up*y,.05,.148,gold,1,9)
    box(p+pt(0,1.358,-.043),(.142,.145,.061),pearl,3,.132)
    for j in range(2 if low else 5):
        envelope((.463,.948+j*.028,-.63+.042*cos(j)))
    box((-.026,.944,-.589),(.42,.016,.495),milk,3)
    box((-.257,.965,-.588),(.039,.039,.44),bronze,1)
    box((.204,.965,-.588),(.039,.039,.44),bronze,1)
    if not low:
        for i in range(4):
            for j in range(4):
                x,z=-.178+.063*i,-.793+j*.1
                if i==3 and j>=2:continue
                stick((x,.958,z),(x,.958,z+.076-.019*sin(j+i)),.005,ink,3,4)
        box((.103,.961,-.714),(.061,.006,.058),red,3)
    box((-.449,.959,-.613),(.25,.041,.204),slate,3)
    disc((-.449,.981,-.609),.006,.082,ink)
    box((.721,.976,-.787),(.112,.076,.104),red,3)
    box((.72,1.043,-.786),(.071,.088,.077),bronze,1)
    p=pt(.887,.936,-.571)
    lathe(p,[(0,.139),(.068,.072),(.157,.082),(.225,.112)],[bronze,indigo,jade],3,8)
    for i in range(3):
        stick(p+up*.111,p+polar(2*i,.125,.518-.09*cos(i)),.009,tea,3,4)
    stick((1.048,0,-.307),(1.048,2.27,-.307),.033,wood)
    stick((1.048,2.142,-.307),(1.048,2.157,-1.016),.028,tea)
    stick((1.048,2.159,-.927),(1.048,1.984,-.927),.012,ink)
    paper_light((1.048,1.757,-.927),1.01,fire)
    for j in range(4):
        x=-.772+.412*j
        box((x,.526,-.968),(.394,.392,.031),indigo,3)
        envelope((x,.952,-.918),.312,.096)
        if not low:
            # Four mail slots with small gilt pulls.
            box((x,.604,-.989),(.271,.058,.031),ink,3)
            sphere((x,.438,-.998),(.034,.034,.027),gold,1,6,3)

def weave_basket(p,s):
    p=V(p)
    lathe(p,[(0,.177*s),(.027*s,.196*s),(.292*s,.268*s),(.327*s,.273*s)],[wood,tea,straw],3,7 if low else 10)
    disc(p+up*.329*s,.008*s,.251*s,wood)
    if not low:
        for i in range(10):
            a=i*T/10
            stick(p+polar(a,.198*s,.032*s),p+polar(a,.274*s,.31*s),.009*s,straw)
        for i in range(3):disc(p+up*(.067+.093*i)*s,.011*s,(.213+.024*i)*s,grain)

def netter():
    new('net')
    # A low line of floats and diamond knots. The work edge is within arm's reach.
    for s in (-1,1):
        a=pt(s*1.521,0,-.548)
        stick(a,a+up*2.263,.058,wood,3,7,.041)
        for h in [.241,1.601,2.198]:disc(a+up*h,.048,.065,gold,1)
        for e in [-1,1]:stick(a+south*e*.37,a+up*.603,.049,tea)
    def stitch(x,y):return pt(x,1.142+.417*(x/1.52)**2-y,-.53-.079*sin(y*2.59))
    for j in range(12):
        a=-1.52+j*3.04/12
        stick(stitch(a,0),stitch(a+3.04/12,0),.021,straw)
        sphere(stitch(a,0),(.043,.059,.048),vermilion if j%3 else pearl,3,6,3)
    col=grain
    n=6 if low else 10
    step=1.52/n
    for i in range(2*n):
        for j in range(4 if low else 7):
            x=-1.52+i*step
            u,v=(0,step) if (i+j)%2==0 else (step,0)
            a,b=stitch(x+u,j*step),stitch(x+v,(j+1)*step)
            w=.011 if low else .0075
            poly([a-east*w,a+east*w,b+east*w,b-east*w],col if i%3 else mist,3)
    for j in range(3):
        v=pt(-1.111+.313*j,1.004-.126*(j%2),-.721)
        stick(v+up*.34,v,.014,tea)
        stick(v+up*.053,v-up*.338,.029,jade,3,6,.011)
        sphere(v-up*.123,(.056,.148,.068),silver,1,6,4)
        poly([v+pt(0,-.281,0),v+pt(-.062,-.381,0),v+pt(.073,-.372,0)],jade,3)
    weave_basket((1.123,0,-.972),1.33)
    fish((1.166,.486,-.997),.827,jade,False)
    fish((1.154,.541,-.899),.759,sea,False)
    if not low:
        for j in range(4):hoop((-.969,.033+j*.052,-.989),.245,.029,straw if j%2 else tea,3,15,tilt=pi/2)
        # The lone right shoe has a rolled letter inside.
        lathe((-.914,.223,-.979),[(0,.09,.141),(.036,.091,.144),(.116,.087,.147),(.133,.078,.108,.021)], [grain,red,ink],3,8)
        stick((-.946,.293,-.961),(-.895,.469,-.941),.043,milk)
        stick((-.921,.388,-.952),(-.917,.405,-.95),.045,red)
    new('shuttle')
    lathe(o,[(-.129,.001),(-.062,.026),(.041,.015),(.09,.025),(.16,.004)],[tea,vermilion,tea,gold],3,5)

def laundry():
    new('washFrame')
    # The moving quilt hangs to the right of its keeper. Its board remains fixed.
    for x in [-.72,2.711]:
        a=pt(x,0,-.456)
        stick(a,a+up*2.313,.057,tea,3,7,.037)
        disc(a+up*2.151,.067,.061,gold,1)
        for e in [-1,1]:stick(a+south*.389*e,a+up*.51,.038,wood)
    stick((-.861,1.971,-.456),(2.844,1.971,-.456),.041,wood)
    for x in [.311,.787,1.502,2.411]:
        box((x,1.954,-.512),(.053,.144,.051),wood,3)
    weave_basket((-.84,0,-.037),1.479)
    for j in range(3):box((-.84,.495+.061*j,-.029),(.436,.078,.452),[ink,lacquer,grain][j],3,.135*j)
    new('quilt',(0,1.971,-.456))
    def silk(x,y,z=0):
        return pt(x,y,.031*cos(x*13)+.022*sin(y*4+x*11)-.056+z)
    for j in range(14):
        x=.21+.166*j
        for a,b,c in [(0,-.111,lagoon),(-.111,-1.013,jade),(-1.013,-1.038,pearl),(-1.038,-1.376,pine),(-1.376,-1.419,gold)]:
            poly([silk(x,a),silk(x+.166,a),silk(x+.166,b),silk(x,b)],scale(c,1-.069*(j%2)),3)
    # Seven embroidered geese, each laid out as three flat colour plates.
    for j in range(7):
        x=.364+j*.329
        def bird(u,v):return silk(x+u,-1.268+v,-.073)
        poly([bird(-.099,.068),bird(-.122,.099),bird(.013,.068),bird(.082,.079),bird(.071,.021),bird(.031,-.003),bird(-.058,.012)],milk,3)
        poly([bird(.031,.025),bird(.067,.132),bird(.057,.183),bird(.101,.187),bird(.105,.152),bird(.088,.111),bird(.077,.033)],milk,3)
        poly([bird(.093,.156),bird(.149,.149),bird(.097,.179)],gourd,3)
        if not low:
            poly([bird(-.078,.047),bird(-.104,.142),bird(.017,.061),bird(-.004,.031)],porcelain,3)
            stick(bird(-.033,-.032),bird(.005,-.026),.008,gourd)
    for i in range(4):
        x=.5+.565*i
        shard(silk(x,-.242,-.06),silk(x,-.821,-.06),.154,sea,3)
        shard(silk(x,-.317,-.133),silk(x,-.742,-.133),.087,jade,3)
    new('beater')
    stick(o,(0,.182,0),.015,tea)
    hoop((0,.275,0),.104,.015,straw,3,10)
    for j in (-1,0,1):stick((j*.052,.195,0),(j*.052,.356,0),.011,tea)

def pear(p,s):
    p=V(p)
    lathe(p,[(s*y,s*w) for y,w in [(-.092,.039),(-.062,.085),(-.011,.096),(.062,.054),(.105,.031)]],
          [gourd,straw,(239,193,66),(229,190,71)],3,5 if low else 7)
    if not low:
        stick(p+up*.086*s,p+pt(.022,.16,0)*s,.013,wood)
        poly([p+up*.119*s,p+pt(-.067,.107,.028)*s,p+pt(-.121,.17,0)*s,p+pt(-.039,.162,-.037)*s],leaf,3)
def orchard():
    new('fruitStand')
    plinth(0,-.599,1.196,.356,.821,wood)
    for s in (-1,1):
        a=pt(s*.674,.823,-.583)
        box(a+up*.013,(.762,.052,.607),tea,3)
        for e in [-1,1]:
            box(a+pt(0,.066,.282*e),(.782,.078,.028),straw,3)
            box(a+pt(.368*e,.072,0),(.038,.103,.589),tea,3)
        for i in range(3):
            for j in range(2):pear(a+pt((i-1)*.217,.121,(j-.5)*.235),1)
        for j in (-1,1):pear(a+pt(.104*j,.263,.008),1)
    weave_basket((-1.267,0,.112),1.422)
    for j in range(4):pear(pt(-1.263,.491,.123)+polar(T*j/4,.213),1.17)
    for i in [-1,1]:
        stick((i*1.107,.79,-.309),(i*1.107,2.43,-.309),.034,tea)
        paper_light((i*1.107,2.307,-.309),.77,fire)
    new('scaleBeam')
    stick((-.382,0,0),(.464,0,0),.018,wood,3,7,.014)
    hoop((0,.046,0),.052,.009,gold,1,12)
    if not low:
        for j in range(8):stick((.044*j+.066,0,0),(.044*j+.079,0,0),.02,pearl)
    new('weight')
    stick(o,(0,-.185,0),.009,bronze)
    lathe((0,-.19,0),[(-.079,.068),(-.056,.067),(.03,.04),(.061,.026)],bronze,1,7)
    new('pan')
    for j in range(3):stick(o,polar(T*j/3,.143,-.273),.006,tea,3,4)
    lathe((0,-.301,0),[(-.038,.066),(.034,.162)],gold,1,9)
    pear((0,-.218,0),.922)

def tabby():
    new('cat',(0,.206,0))
    fur=(234,142,67)
    sphere((0,0,0),(.153,.152,.241),fur,3,9,6)
    sphere((0,-.035,-.096),(.139,.128,.146),milk)
    for s in (-1,1):
        for j in (-1,1):
            x,z=s*(.09 if j<0 else .116),.132*j
            sphere((x,-.083,z),(.06,.104,.068),fur)
            sphere((x,-.166,z-.022),(.059,.039,.074),milk)
    if not low:
        for j in range(3):
            for s in (-1,1):stick((s*.012,.142,.069*j),(s*.139,.036,.032+.06*j),.019,tea,3,5,.006)
    new('catHead',(0,.129,-.166),'cat')
    sphere(o,(.15,.136,.133),fur,3,10,6)
    for s in (-1,1):
        p=pt(s*.104,.202,.009)
        stick((s*.073,.082,.019),p,.069,fur,3,6,.004)
        poly([p-south*.008,(s*.046,.112,-.037),(s*.123,.079,-.035)],wine,3)
        sphere((s*.031,-.043,-.099),(.055,.041,.041),milk)
        stick((s*.037,.012,-.132),(s*.089,.024,-.106),.009,ink)
        if not low:
            for j in [-1,1]:
                stick((s*.049,-.041,-.133),(s*.18,-.031+.031*j,-.131),.003,milk,3,3)
            stick((s*.047,.107,-.067),(s*.029,.057,-.122),.014,tea,3,5,.003)
    sphere((0,-.026,-.141),(.018,.012,.011),umber,3,6,3)
    disc((0,-.104,.01),.036,.126,vermilion)
    sphere((0,-.134,-.121),(.035,)*3,gold,1,7)
    new('catTail',(0,.024,.186),'cat')
    stick(o,(.016,.083,.148),.035,fur,3,6,.043)
    stick((.016,.083,.148),(.009,.103,.236),.043,tea,3,6,.041)
    new('catTip',(.009,.103,.236),'catTail')
    stick(o,(0,.046,.129),.042,fur)
    stick((0,.046,.129),(0,.119,.214),.044,tea)
    sphere((0,.119,.211),(.047,)*3,milk)
    new('stool')
    plinth(0,0,.38,.296,.454,tea)
    box((0,.473,0),(.65,.043,.497),jade,3)
    if not low:
        for j in (-1,1):box((.27*j,.498,0),(.028,.006,.501),pearl,3)

def silhouettes():
    # Small reflections and outlying shadow casters cost one draw per figure.
    # Keep a matching coat and sash, with a lower hem for the running figures.
    for k,(c,hem,ed,belt) in wardrobe.items():
        new(k+'_figure')
        if k in short:
            for s in (-1,1):
                stick((s*.12,.81,0),(s*.131,.066,s*.138),.111,hem,3,5,.079)
        else:
            lathe(o,[(.024,.245,.216),(.221,.288,.235),(.869,.186,.16)],[hem,c],3,7)
        lathe(o,[(.793,.199,.158),(.931,.202,.164),(1.291,.244,.165,-.03),(1.397,.096,.091,-.031)],[belt,c,hem],3,7)
        sphere((0,1.521,-.059),(.164,.193,.151),hair)
        sphere((0,1.484,-.142),(.133,.143,.114),pearl)
        for s in (-1,1):
            stick((s*.207,1.279,-.049),(s*.269,1.01,-.18),.099,c)
            stick((s*.269,1.01,-.18),(s*.154,1.121,-.411),.097,c)

def generate():
    for k in wardrobe:robe(k)
    for k in ['cook','rice','boy','flower','bun','veil','grey','scholar','straw','diver','shell','bird']:portrait(k)
    for shop in [noodle_shop,light_rack,correspondence,netter,laundry,orchard,tabby]:shop()

for low in (False,True):generate()
silhouettes()
for key,data in parts.items():assemble(key,data)
export()

# Turn the kit into a stage for artists. The source meshes and lower-detail
# alternatives remain in their own hidden collections. Performers are linked
# copies of those meshes, so editing a pattern affects the whole company.
low=False
stage=place_collection('01   |   Harbour  ·  街坊')
templates=place_collection('02   |   Patterns and joints')
distance=place_collection('03   |   Reduced meshes')
for k in parts:transfer(bpy.data.objects[k],distance if k.startswith('distant_') else templates)
for group in (templates,distance):group.hide_render=True;group.hide_viewport=True

def show(k,p=(0,0,0),parent=None,angle=(0,0,0),size=1):
    obj=bpy.data.objects[name(k)].copy();stage.objects.link(obj)
    obj.parent=parent
    obj.location=trans(p)
    obj.rotation_euler=(angle[0],-angle[2],angle[1])
    obj.scale=(size,)*3
    return obj
def origin(p):
    a=bpy.data.objects.new('Peg',None)
    stage.objects.link(a);a.location=trans(p)
    return a
def model(p,cloth,face):
    base=origin(p)
    show(cloth+'_base',parent=base)
    coat=show(cloth+'_coat',(0,.905,0),base,(-.104,0,0))
    head=show(face,(0,.47,0),coat,(-.122,.22,0))
    for e in (-1,1):
        arm=show(cloth+'_arm',(e*.204,.39,0),coat,(.51,0,.453*e))
        show(cloth+'_sleeve',(0,-.321,0),arm,(1.009,.219*e,-.708*e))
    for f,v in [(1,0),(28,.24),(56,-.14),(87,0)]:
        head.rotation_euler[2]=v;head.keyframe_insert('rotation_euler',frame=f)
    return base

cook=model((-3.71,0,-1.777),'river','cook')
show('kitchen',parent=cook)
show('bowl',(.249,1.124,-.463),cook)
show('spoon',(-.178,1.065,-.594),cook)
lamp=model((0,0,-1.777),'plum','flower')
show('lightBooth',parent=lamp)
for j in [-1,1]:
    show('cord',(j*.999,2.32,.144),lamp).scale.z=.82
    fish_obj=show('goldfish' if j<0 else 'seaFish',(j*.999,1.558,.144),lamp)
    for f,v in [(1,0),(28,.42),(58,-.51),(87,0)]:
        fish_obj.rotation_euler[2]=v*j;fish_obj.keyframe_insert('rotation_euler',frame=f)
show('goldfish',(0,1.174,-.482),lamp)
pen=model((3.54,0,-1.777),'bamboo','scholar')
show('letterBox',parent=pen)
show('brush',(-.18,.947,-.485),pen,(.321,0,.321))
cloth=model((-4.061,0,1.051),'cloud','veil')
show('washFrame',parent=cloth)
show('quilt',(0,1.971,-.456),cloth)
ship=model((.714,0,1.051),'reef','straw')
show('net',parent=ship)
fruit=model((4.239,0,1.051),'cinnabar','rice')
show('fruitStand',parent=fruit)
arm=show('scaleBeam',(0,1.496,-.454),fruit)
show('pan',(-.339,0,0),arm);show('weight',(.404,0,0),arm)
show('stool',(-1.931,0,-1.876))
cat=show('cat',(-1.931,.702,-1.876),angle=(0,-.804,0))
show('catHead',(0,.129,-.166),cat)
tail=show('catTail',(0,.024,.186),cat)
show('catTip',(.009,.103,.236),tail)
sc.frame_start=1;sc.frame_end=87;sc.frame_set(1)
finish(pack,(0,1.16,-.457),10.46)
