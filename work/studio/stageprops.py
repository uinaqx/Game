"""Small 3-D objects for the film inserts. Pass the regular Ma Shan Zheng font after --."""
from pathlib import Path
exec((Path(__file__).parent/'library.py').read_text('utf-8'))
pack='Keepsakes'
r.seed(72771)
font=bpy.data.fonts.load(sys.argv[sys.argv.index('--')+1])
charcoal=(26,32,41);gilt=(252,193,99);lacquerRed=(193,44,19);cedar=(129,61,35);blackTea=(63,27,24)
ivory=(249,225,175);peach=(245,174,129);cress=(101,175,102)
def write(text,center,size,color=ink,face=False):
    # Tessellate calligraphy as coloured facets. The ink sits directly on the paper.
    curve=bpy.data.curves.new('Seal','FONT');curve.body=text;curve.font=font
    curve.resolution_u=3
    ob=bpy.data.objects.new('Pen',curve);sc.collection.objects.link(ob)
    dg=bpy.context.evaluated_depsgraph_get()
    src=ob.evaluated_get(dg)
    me=src.to_mesh()
    if not me.vertices:raise ValueError('Empty caption '+text)
    me.calc_loop_triangles()
    ps=[v.co.copy() for v in me.vertices]
    c=(max(x.x for x in ps)+min(x.x for x in ps))*.5
    y=(max(x.y for x in ps)+min(x.y for x in ps))*.5
    s=size/(max(x.x for x in ps)-min(x.x for x in ps))
    def cp(i):
        v=ps[i];u=v.x-c;h=v.y-y
        return V(center)+(pt(u,h,0) if face else pt(u,0,-h))*s
    for tri in me.loop_triangles:
        poly([cp(i) for i in tri.vertices],color,3)
    src.to_mesh_clear();bpy.data.objects.remove(ob,do_unlink=True)
    bpy.data.curves.remove(curve)
def cord(points,thick=.013,color=lacquerRed,sides=5):
    line([V(p) for p in points],thick,color,3,sides)
def circle(p,radius,w,c,m=1):
    hoop(p,radius,w,c,m,40,tilt=pi/2)
def spool(p,s):
    for f in [-1,1]:
        horn(V(p)+pt(0,0,f*.021)*s,V(p)+pt(.111,-.076,f*.217)*s,V(p)+pt(.272,-.682,f*.129)*s,.01*s,red,3,13,5,.55)
        link=V(p)+pt(.188*f,-.173,.064)*s
        rod(p,link,.009*s,red,3,5)
        chainbell(link,.48*s,.94)
    for i in range(2):
        cord([V(p)+pt(cos(t),sin(t)*cos(t),sin(t)*.237)*s*(.176-.084*i) for t in [T*j/48 for j in range(49)]],.016*s)
    orb(p,(.061*s,)*3,gilt,1)
# Objects rest on the y=0 surface of this table.
start('filmTable')
for k in range(10):
    x=-1.44+.32*k
    box((x,-.051,0),(.319,.101,2.01),scale(cedar,U(.82,1.08)),3)
    for j in range(11):
        z=U(-1,.7);z2=U(z+.031,.97)
        w=U(.001,.006);xx=x+U(-.15,.15)
        poly([pt(xx,.001,z),pt(xx+w,.001,z+.136),pt(xx+w,.001,z2),pt(xx-.002,.001,z+.182)],scale(blackTea,U(.91,1.41)),3)
for side in [-1,1]:
    box((0,-.066,side*1.018),(3.266,.148,.056),blackTea,3)
    box((side*1.616,-.066,0),(.071,.143,2.048),blackTea,3)
    box((0,-.047,side*1.052),(3.266,.008,.006),gold,1)
    for f in [-1,1]:
        p=pt(side*1.391,-.11,f*.811)
        lathe(p,[(-1.42,.07),(-.91,.091),(-.849,.077),(-.22,.133),(0,.107)],[bronze,gold,russet,blackTea],3,7)
box((0,.006,-.027),(1.98,.009,1.23),indigo,3)
for x in [-1,1]:
    box((x*.939,.012,-.025),(.014,.004,1.21),gold,1)
    box((0,.012,.537*x-.035),(1.94,.004,.011),gold,1)
    for k in range(19):
        p=pt(-.904+k*.1,.014,x*.461-.041)
        poly([p+east*.021,p+up*.001+south*.039,p-east*.021,p-south*.039],bronze,1)
start('filmBowl')
lathe(o,[(0,.129),(.041,.125),(.059,.148),(.137,.261),(.244,.314),(.256,.314),(.254,.287),(.138,.238),(.071,.098)],
      [jade,pearl,white,indigo,gold,pearl,white,jade],3,24,.025)
circle((0,.193,0),.293,.009,celadon,2)
lathe(o,[(.206,.279),(.211,.28)],(234,175,84),3,28)
for j in range(33):
    p=polar(j*2.424,U(.072,.219),.213)
    if j%5==0:orb(p,(.045,.019,.023),pearl,3,7,3)
    elif j%7==0:orb(p,(.021,.008,.042),lacquerRed,3,6,3)
    else:box(p,(.011,.009,.033),scale(cress,U(.42,.99)),3,j*1.376)
rod((.11,.176,.127),(.37,.368,-.218),.017,bronze,1,8)
orb((.135,.207,.104),(.069,.02,.11),pearl,3)
# Steelyard with polished brass checks. Its beam rotates about the centre bearing.
start('filmScales')
lathe((0,0,-.193),[(0,.32),(.052,.343),(.092,.241),(.121,.179),(.186,.143),(.19,.112)],[blackTea,gold,ink,bronze,gold],1,12)
rod((0,.17,-.193),(0,1.068,-.193),.056,cedar,3,10,.044)
for h in [.283,.931,1.023]:lathe((0,h,-.193),[(0,.071),(.035,.067)],gold,1,10)
rod((0,1.037,-.21),(0,1.037,.107),.056,bronze,1,8)
seal((0,1.037,.133),.138,fire)
spike((0,1.041,-.193),(0,1.38,-.193),.083,gold)
start('filmBeam')
rod((-1.14,0,0),(1.14,0,0),.039,blackTea,3,9,.046)
for i in range(-29,30):
    x=i*.038
    rod((x-.004,0,0),(x+.005,0,0),.052 if i%5==0 else .046,gold if i%5==0 else pearl,1,8)
for s in [-1,1]:
    orb((s*1.16,0,0),(.073,)*3,gilt,1,8,5)
    hoop((s*.869,-.018,0),.063,.008,gold,1,16,tilt=.35)
start('filmDish')
for j in range(3):rod(o,polar(j*T/3,.317,-.587),.0053,bronze,1,4)
lathe((0,-.646,0),[(0,.087),(.039,.296),(.071,.346),(.083,.317),(.052,.231)],[bronze,gilt,gold,bronze],1,18)
start('filmWeight')
cord([o,pt(0,-.333,0)],.009)
hoop((0,-.321,0),.071,.016,gold,1,16)
lathe((0,-.564,0),[(0,.151),(.011,.168),(.052,.164),(.088,.097),(.189,.062),(.202,.078)],[bronze,gold,bronze,iron,gold],1,8)
write('明',(0,-.509,.163),.056,ink,True)
# Fruit: two individually closed halves, seeds, skin, rim and a tapering stem.
profile=[(.01,.035),(.027,.082),(.049,.11),(.105,.126),(.169,.121),(.231,.086),(.309,.063),(.349,.032),(.341,.004)]
start('filmPear')
lathe(o,profile,(233,176,49),3,19,.064)
horn((0,.319,0),(.021,.411,.026),(-.037,.452,.058),.011,cedar,3,6,5,.57)
feather((0,.36,0),(.065,.441,-.082),(.161,.383,-.05),.052,jade,gold,south,cress)
for side in [-1,1]:
    start('filmHalf'+('R' if side>0 else 'L'))
    rows=[[pt(side*w*sin(j*pi/12),h,w*cos(j*pi/12)) for j in range(13)] for h,w in profile]
    for a,b in zip(rows,rows[1:]):
        for x in range(12):poly((a[x],a[x+1],b[x+1],b[x]),scale((234,166,52),U(.94,1.1)),3)
        poly([a[0],a[12],b[12],b[0]],ivory,3)
    for j in [-1,1]:
        orb((-.002*side,.17,j*.024),(.008,.031,.013),cedar,3)
    if side>0:
        horn((0,.319,0),(.021,.411,.026),(-.037,.452,.058),.011,cedar,3,6,5,.57)
        feather((0,.36,0),(.065,.441,-.082),(.161,.383,-.05),.052,jade,gold,south,cress)
# Lantern moves up a bamboo pole, with a dangling braided knot.
start('filmPole')
rod((-.67,-1.26,0),(-.67,2.39,0),.042,bronze,1,9,.038)
for k in range(11):rod((-.67,k*.32-1,0),(-.67,k*.32-.98,0),.048,gilt,1,8)
rod((-.76,2.314,0),(.4,2.314,0),.038,bronze,1,9)
for x in [-.67,0,.333]:orb((x,2.314,0),(.061,)*3,gold,1)
start('filmLantern')
lathe(o,[(-.422,.212),(-.331,.214),(-.274,.337),(0,.412),(.274,.337),(.331,.214),(.422,.212)],
      [bronze,gold,ember,fire,gold,bronze],2,16)
for j in range(12):
    a=j*T/12
    cord([polar(a,w,h) for h,w in [(-.34,.211),(-.28,.35),(0,.423),(.28,.35),(.34,.211)]],.011,russet)
for h in [-.391,-.32,.32,.391,0]:
    circle((0,h,0),.43 if h==0 else .231,.016,red,3)
spool((0,-.41,0),.739)
for z,w,c,m in [(.432,.249,gold,1),(.438,.228,lacquerRed,3)]:
    poly([(0,w,z),(w,0,z),(0,-w,z),(-w,0,z)],c,m)
write('沈',(0,0,.444),.239,ivory,True)
start('filmCord')
rod(o,up,.009,blackTea,3,6)
# Heavy, double-sided key. The silhouette repeats the tide gauge from the city gates.
start('filmKey')
for z in [-.023,.023]:
    for s in [-1,1]:
        horn((0,.76,z),(s*.213,.353,z),(s*.321,.43,z),.046,gilt)
        horn((s*.198,.081,z),(s*.317,-.091,z),(0,-.392,z),.026,bronze)
    hoop((0,.286,z),.342,.054,gold,1,46)
    hoop((0,.287,z),.281,.014,celadon,2,41)
    seal((0,.302,z),.192,fire)
    shard((0,-.041,z),(0,.253,z),.072,gold)
    box((0,-.353,z),(.114,.641,.072),bronze,1)
    for s in [-1,1]:box((s*.041,-.343,z),(.021,.614,.084),gold,1)
    for k,w in enumerate([.087,.134,.116]):
        box((w*.71,-.393-.121*k,z),(w*1.71,.063,.08),gilt,1)
    box((0,-.706,z),(.166,.064,.096),gold,1)
    for j in range(6):
        v=pt(cos(j*T/6),sin(j*T/6),0)
        orb(v*.34+pt(0,.286,z),(.048,)*3,lacquerRed,3)
spool((-.081,-.096,-.011),.824)
# Outer cover, ink-black calligraphy, stitches and a stamped red label.
for name,title in [('Letter','沈舟亲启'),('Book','鲸背新户册'),('Debt','借日契'),('Permit','末班船')]:
    start('film'+name)
    fill=indigo
    thick=.068 if name in ('Book','Debt') else .018
    box(o,(.856,thick,.551),pearl if name!='Debt' else peach,3)
    for j in [-1,1]:
        box((0,j*thick*.553,0),(.869,.011,.586),fill if name in ('Book','Debt') else ivory,3)
        box((.38,thick*.598+.007,0),(.007,.004,.517),gold if name=='Book' else russet,3)
    if name in ('Book','Debt'):
        box((-.369,thick*.561,.001),(.104,.035,.593),red,3)
        for j in range(6):box((-.37,thick*.827,-.226+.091*j),(.127,.011,.012),pearl,3)
    box((.02,thick*.58+.012,0),(.579,.008,.177),ivory,3)
    write(title,(.024,thick*.59+.019,0),.482,ink)
    box((.297,thick*.59+.019,.166),(.092,.004,.092),lacquerRed,3)
    write('信',(.297,thick*.59+.024,.168),.067,pearl)
    if name=='Debt':
        write('晦',(-.219,thick*.59+.019,.17),.092,gilt)
        write('沈舟',(.03,thick*.59+.019,.18),.157,gilt)
    elif name=='Permit':
        write('哥哥会来的',(.01,thick*.59+.021,.167),.292,russet)
start('filmQuill')
rod((0,.016,-.347),(0,.016,.223),.012,ink,3,7)
rod((0,.016,.191),(0,.016,.235),.017,gilt,1,8)
rod((0,.016,.229),(0,.016,.312),.017,ivory,3,9,.003)
start('filmRed')
cord([pt(.366*cos(j*T/72),.014+.009*sin(.76+j*T/36),.186*sin(j*T/72)) for j in range(73)],.01)
for j in range(7):
    p=pt((j-3)*.041,.021,.183)
    orb(p,(.019,)*3,celadon if j%2 else gold,1,6,4)
for s in [-1,1]:
    horn((s*.04,.014,-.161),(s*.062,.064,-.331),(s*.421,.018,-.197),.01,lacquerRed,3,11,4,.82)
start('filmDocket')
box((0,0,0),(1.551,.019,.815),ivory,3)
for j in [-1,1]:
    box((.718*j,.012,0),(.009,.002,.747),russet,3)
    box((0,.012,.371*j),(1.44,.002,.007),russet,3)
    rod((j*.793,.009,-.487),(j*.793,.009,.487),.047,blackTea,3,12)
    for a in [-1,1]:rod((j*.793,.009,a*.441),(j*.793,.009,a*.475),.054,gold,1,12)

for k in range(5):box((0,.011,-.156+k*.125),(1.36,.003,.002),bronze,3)
start('filmRoll')
write('第八排',(0,.016,-.266),.354,ink)
start('filmPrint')
for k in range(5):
    angle=(k-2)*.381
    p=pt(.026*(k-2),.001,-.057+.0087*(k-2)**2);v=polar(angle,.058)
    rod(p,p+v,.0118,red,3,5,.009)
    orb(p+v,(.011,.004,.012),red,3,5,3)
orb((0,0,.004),(.052,.007,.058),lacquerRed,3,12,4)
orb((-.031,.001,.037),(.026,.007,.041),russet,3,6,4)
old=parts['filmPrint']
start('filmCyan')
for f,c in zip(old[1],old[2]):poly([old[0][i] for i in f],indigo,3)
start('filmJunk')
# An origami boat with folded pockets that can be seen from above.
for s in [-1,1]:
    poly([(s*.233,-.02,.069),(s*.446,.223,0),(s*.026,.133,.128),(0,-.02,.069)],ivory,3)
    poly([(s*.233,-.02,-.069),(s*.446,.223,0),(s*.026,.133,-.128),(0,-.02,-.069)],peach,3)
    poly([(0,-.02,.069),(0,.143,.127),(s*.274,.187,.061),(s*.232,-.02,.061)],pearl,3)
    for d in [-1,1]:
        poly([(s*.228,-.02,.063*d),(s*.448,.223,0),(s*.208,.06,0)],peach,3)
        poly([(0,.314,0),(s*.227,.024,0),(0,.031,d*.059)],pearl if s==1 else peach,3)
        cord([(s*.446,.223,0),(0,.134,d*.133)],.004,red)
poly([(-.248,-.021,-.064),(.248,-.021,-.064),(.248,-.021,.064),(-.248,-.021,.064)],peach,3)
start('filmPetal')
feather((-1,0,0),(.22,.16,.49),(1,.241,.41),.488,lacquerRed,gold,south,rose,False,5)
for name,data in parts.items():assemble(name,data)
export()
for i,key in enumerate(parts):
    ob=bpy.data.objects[key]
    if key in ('filmScales','filmBeam','filmDish','filmWeight'):
        p={'filmScales':(0,0,0),'filmBeam':(0,1.037,0),'filmDish':(-.869,1.037,0),'filmWeight':(.869,1.037,0)}[key]
    elif key=='filmTable':p=(0,0,0)
    else:p=((i%5-2)*2.13,.16,-2.47*(1+i//5))
    ob.location=trans(p)
# The inscriptions are triangles now. Do not leave a dangling local
# authoring path in an otherwise self-contained art file.
assert not any(ob.type=='FONT' for ob in sc.objects)
bpy.data.fonts.remove(font,do_unlink=True)
finish(pack,(0,.71,-4.39),10.25)
