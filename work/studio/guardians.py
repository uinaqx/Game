"""Guardians of the submerged city. Units are in metres, in the same palette as Couriers.blend."""
from pathlib import Path
exec((Path(__file__).parent/'library.py').read_text('utf-8'))
pack='Guardians'
r.seed(59319)
lr=[(-1,'L'),(1,'R')]
def joint(tag,p=(0,0,0),parent='body'):
    start(prefix+'_'+tag,tuple(p),prefix+'_'+parent if parent else '')
def eye(c,s,col=fire):
    p=V(c)
    for z,k,color,m in [(0,1.12,gold,1),(-.36,1,ink,3),(-.54,.8,col,2)]:
        orb(p+south*z*s,(s*k,s*.92*k,s*.737*k),color,m,9,5)
    orb(p-south*s,(s*.157,s*.43,s*.187),void,3,6,3)
    orb(p+pt(-.24,.35,-1.049)*s,(s*.11,)*3,pearl,2,6,3)
def wreath(h,z,radius):
    joint('aureole',(0,h,z))
    hoop(o,radius,.087,bronze,1,45);hoop(o,radius*.942,.021,fire,2,42)
    for j in range(18):
        a=T*j/18;v=pt(cos(a),sin(a),0)
        shard(v*radius*.92,v*radius*(1.39 if j%3==0 else 1.17),radius*.061,gold)
        if j%3==0:orb(v*radius*1.18+pt(0,0,-.1),(.062,)*3,celadon,2,6,4)
def filigree(p,angle,k,col):
    c=V(p);a=pt(cos(angle),sin(angle),0);b=pt(-sin(angle),cos(angle),0)
    poly([c+a*k*.78,c+b*k*.41,c-a*k*.21,c-b*k*.41],col,1)
    shard(c-a*k*.08-south*.01,c+a*k*.42-south*.015,k*.147,fire,2)
copper=(142,68,38);pale=(217,230,218);deep=(20,47,71);cinnabar=(233,48,31);bloom=(224,142,139);lapis=(50,106,153)
# The plump moon carp and flat postal fish share the movement grammar, but not the silhouettes.
for prefix in ['koi','leaflet','eel']:
    large=prefix=='koi';slim=prefix=='eel';paperfish=prefix=='leaflet'
    s=1 if large else .677 if slim else .596
    h=1.87 if large else 1.286
    A,B,C=[(pearl,cinnabar,gold),(pale,jade,bronze),(deep,lapis,celadon)][['koi','leaflet','eel'].index(prefix)]
    joint('body',(0,h,0),None)
    width=(.34 if slim else .51 if paperfish else .91)*s
    height=(.32 if slim else 1.01 if paperfish else 1.08)*s
    profiles=[(-1.21,.45),(-.914,.83),(-.23,1),(.34,.92),(.73,.72),(.961,.59)]
    rings([[pt(sin(j*T/12)*width*w,cos(j*T/12)*height*w,z*s) for j in range(12)] for z,w in profiles],[B,A,A,B,A],3,True,.085)
    for factor,label in lr:
        for j in range(4 if large else 2):
            for k in range(4 if large else 2):
                a=(k-1.5)*.386;z=(j*.358-.71+.17*(k%2))*s
                w=.97-.26*(z/s)**2
                p=pt(factor*width*cos(a)*w,height*sin(a)*w,z)
                side=pt(factor*cos(a),sin(a),0)
                fin=side.cross(south).normalized()
                x=(.209 if large else .13)*s
                poly([p+side*.061*s-fin*x,p+side*.102*s-south*.147*s,p+fin*x+side*.061*s,p+side*.09*s+south*.312*s],C if k%3==0 or j==3 else B if (j+k)%2 else A,1 if j==3 else 3)
        if large:
            for k in range(3):
                p=pt(factor*(.24+k*.16),-.37,.51)
                feather(p,p+pt(.46*factor,-1.18,.72),p+pt(.42*factor,-.75,1.82+k*.558),.211,cinnabar,gold,axis=east,mid=pearl,trim=k==2)
    for k in range(5 if not slim else 3):
        p=pt(0,height*(.81-.036*k),s*(-.877+.33*k))
        feather(p,p+pt(.1,.83,.05)*s,p+pt(.052,.91-.108*k,1.09)*s,.211*s,B,C,axis=south,mid=A)
    if large:
        wreath(.11,.53,1.619)
        joint('lamp',(0,.83,-.54))
        horn(o,(0,1.33,.11),(0,1.37,-.81),.105,gold)
        chainbell(pt(0,1.43,-.78),1.163,.25)
    joint('head',(0,0,-.945*s))
    orb(pt(0,-.15,-.289)*s,(.889*width,height*.79,.77*s),A,3,13,8)
    for factor,label in lr:
        d=pt(factor*width*.604,height*.113,-.737*s)
        eye(d,.198*s if not slim else .119*s,celadon if large else fire)
        p=pt(factor*.37*width,height*.39,-.797*s)
        horn(p,p+pt(factor*.821,.5,-.09)*s,p+pt(factor*.745,.456,.269)*s,.095*s,C,1)
        if large:
            horn((factor*.36,-.38,-.87),(factor*1.29,-.911,-1.81),(factor*1.67,-.179,-1.38),.036,gold,1,12,5)
            filigree((factor*.32,.412,-.741),.5*factor,.23,cinnabar)
        if slim:horn(d+up*.21,d+up*.91,d+up*.84+south*.63,.079,gold)
    orb(pt(0,-.29,-.921)*s,(width*.59,height*.21,.229*s),B,3,11,4)
    orb(pt(0,-.35,-1.11)*s,(width*.44,height*.101,.085*s),ink,3,10,4)
    joint('jaw',(0,-.32*s,-.694*s),'head')
    orb(pt(0,-.127,-.18)*s,(width*.54,.114*s,.329*s),C,1)
    for factor,label in lr:
        joint('fin'+label,(factor*width*.67,-.17*s,-.44*s))
        for k in range(6 if not slim else 3):
            a=k*.286-.27
            end=pt(factor*(1.72-.171*k),.68*cos(a*3.34),.169+1.178*sin(a+.39))*s
            if paperfish:end.x*=1.683;end.y*=.427
            if slim:end*=.573
            feather(o,end*.55+pt(.47*factor,.17,-.18)*s,end,.228*s,B,C,axis=south,mid=A,trim=large and k%3==0)
    length=6 if slim else 3 if large else 2
    for k in range(length):
        joint('tail'+str(k),(0,0,(.78 if not k else .536)*s),'body' if not k else 'tail'+str(k-1))
        rad=lambda x:(.67 if not slim else 1.0)*(1-.769*(k+x)/length)
        rings([[pt(sin(j*T/9)*width*rad(x),cos(j*T/9)*height*rad(x),s*z) for j in range(9)]
               for x,z in [(0,-.127),(.43,.248),(1,.653)]],[A,B] if k%2 else [B,A],3,True,.069)
        if slim:spike(up*.12,pt(0,.32,.21),.042,celadon,2)
        if k==length-1:
            for factor,label in lr:
                for j in range(6):
                    q=pt(.274*factor,factor*(.43+j*.212),2.31-.157*j)*s
                    feather(south*.316*s,q*.63+pt(-.16*factor,.41*factor,-.21)*s,q,.222*s,A,C,axis=up,mid=B,trim=large and j in (0,4))
# The basalt tortoise carries fragments of the first city. Hexes follow the shell's ellipsoid.
prefix='basalt'
joint('body',(0,1.37,0),None)
orb(o,(1.923,1.227,2.181),deep,3,20,11)
for h,x,z,col in [(0,1.971,2.222,gold),(.17,1.924,2.183,jade),(-.148,1.869,2.153,bronze)]:
    line([pt(x*sin(j*T/28),h,z*cos(j*T/28)) for j in range(29)],.082,col,1,5)
def surface(x,z):
    return pt(x,.066+1.263*sqrt(max(0,1-(x/1.941)**2-(z/2.178)**2)),z)
for i in range(-3,4):
    for j in range(-3,4):
        x=i*.551;z=(j+.5*(i%2))*.644
        if (x/1.923)**2+(z/2.16)**2>.86:continue
        outline=[[surface(x+w*cos(j*T/6),z+w*sin(j*T/6))+up*h for j in range(6)] for w,h in [(.36,0),(.319,.047),(.276,.075)]]
        rings(outline,[gold,jade if i%2 else lapis],1,False)
        poly(outline[-1],deep,3)
        if (i+j)%3==0:orb(surface(x,z)+up*.124,(.069,)*3,celadon,2,6,3)
for j in range(7):
    a=T*j/7;p=polar(a,1.09,1.11 if j else .93)
    if j==0:continue
    lathe(p,[(-.31,.23),(.16,.31),(.74,.292),(.78,.375),(1.04,.094)],[bronze,russet,gold,deep],3,6)
    spike(p+up,p+up*(1.45+.22*(j%2)),.089,gold)
    for sign in [-1,1]:box(p+pt(.249*sign,.42,0),(.078,.217,.11),fire,2)
lathe((0,1.14,0),[(0,.591),(.21,.67),(.36,.494),(1.36,.411),(1.392,.768),(1.719,.433),(1.74,.576),(2.17,.086)],
      [gold,slate,cinnabar,gold,deep,gold,bronze],1,8)
orb((0,3.471,0),(.162,)*3,fire,2)
wreath(1.35,1.38,1.916)
joint('neck',(0,-.063,-1.674))
rod(o,(0,.38,-1.01),.568,jade,3,12,.446)
joint('head',(0,.32,-.74),'neck')
orb((0,0,-.32),(.737,.664,.94),jade,3,14,9)
orb((0,-.08,-.841),(.633,.362,.576),pearl,3,12,6)
for s,l in lr:
    eye((s*.47,.151,-.875),.172,fire)
    horn((s*.43,.331,-.986),(s*1.1,.876,-.861),(s*.79,.882,.13),.158,gold)
    horn((s*.44,-.231,-1.293),(s*.98,-.58,-1.401),(s*1.26,-.84,-.82),.064,pearl)
    for k in range(4):
        p=pt(s*.5,.02,-.663+.173*k)
        feather(p,p+pt(.7*s,.48-.13*k,.34),p+pt(.91*s,.406-.19*k,.816),.184,deep,gold,axis=up,mid=sea,trim=k%2==0)
filigree((0,.371,-1.087),pi/2,.419,gold)
joint('jaw',(0,-.243,-.883),'head')
orb((0,-.08,-.093),(.583,.158,.552),bronze,1,12,5)
for s,l in lr:
    for f,b in [(-1,'f'),(1,'h')]:
        joint('leg'+l+b,(s*1.185,-.181,f*1.271))
        leg=pt(s*.834,-.53,f*.584)
        rod(o,leg,.491,jade,3,8,.413)
        orb(leg,(.51,.479,.54),deep,3,11,5)
        joint('foot'+l+b,leg,'leg'+l+b)
        lathe(o,[(-.657,.581),(-.42,.557),(-.39,.625),(-.22,.619),(-.12,.48),(.26,.378)], [jade,bronze,gold,bronze,jade],1,8,.08)
        for j in range(3):
            x=(j-1)*.32
            spike((x,-.46,-.286),(x*1.38,-.62,-.83+.38*abs(x)),.128,pearl)
joint('tail',(0,0,1.848))
horn(o,(0,.224,1.134),(0,.944,1.94),.33,jade,3)
# A hermit snail encloses a round clock face. Its shell can close around the head.
prefix='shell'
joint('body',(0,.773,0),None)
orb(o,(.81,.49,.93),jade,3,11,5)
joint('wheel',(0,.523,.17))
orb(o,(.864,.88,.711),russet,3,14,8)
for d in [.75,.643,.531]:hoop((0,0,-.38),d,.045,gold,1,25)
for j in range(11):
    a=T*j/11;u=pt(cos(a),sin(a),0)
    spike(u*.734,u*1.15,.115,pearl)
seal((0,0,-.729),.498,fire)
joint('head',(0,.011,-.842))
orb(o,(.413,.315,.369),jade,3,9,5)
for s,l in lr:
    line([pt(.18*s,.04,-.154),pt(.391*s,.43,-.259),pt(.617*s,.409,-.58)],.063,bronze,1)
    eye(pt(.617*s,.409,-.58),.101)
    joint('arm'+l,(s*.353,-.143,-.42))
    horn(o,(s*.99,-.546,-.121),(s*1.19,-.688,-.81),.204,lapis,3)
    for f in [-1,1]:
        joint('leg'+l+str(int(f>0)),(s*.477,-.172,.18+.407*f))
        horn(o,(s*.73,-.039,.263*f),(s*.58,-.74,.588*f),.162,copper,1)
# The Registrar. An ink-wash automaton wears a white opera mask and six hands tied to a spinning register.
prefix='registrar'
joint('body',(0,2.122,0),None)
lathe(o,[(-1.89,1.262,.804),(-1.46,.836,.717),(-.57,.627,.51),(-.42,.548,.53),(.424,.971,.58),(.699,.69,.49),(.886,.37,.334)],
      [indigo,void,bronze,russet,deep,gold],3,10,.071)
for j in range(15):
    a=j*T/15;w=polar(a,.61,-.14);q=polar(a,1.47+.47*abs(sin(a)),-1.96+.27*(j%2))
    feather(w,polar(a,.77,-1.51),q,.35,deep,gold,axis=polar(a+pi/2,1),mid=cinnabar if j%4==1 else indigo,trim=j%2==0)
    if j%3==0:chainbell(polar(a,1.18,-.86),.89,.49)
for y in (-.51,-.371,.67):
    lathe(o,[(y,.756,.675),(y+.08,.802,.658)],gold,1,10)
seal((0,.108,-.564),.341,fire)
for s,l in lr:
    p=pt(.328*s,.226,-.547)
    feather(p,pt(s*.63,.83,-.771),pt(s*1.05,1.423,.13),.234,bronze,gold,axis=east,mid=jade,trim=True)
joint('head',(0,.773,-.19))
lathe(o,[(-.13,.118,.327),(.13,.364,.361),(.47,.423,.386),(.671,.344,.298),(.752,.211,.198)],[pale,pale,ink,gold],3,10)
for s,l in lr:
    p=pt(s*.235,.352,-.332)
    poly([p+pt(-.193*s,.018,-.033),p+pt(.179*s,.21,.06),p+pt(.067*s,-.047,.015),p+pt(-.073*s,-.102,-.042)],void,3)
    eye(p+pt(-.062*s,.041,-.039),.092,ember)
    horn((s*.21,.56,-.202),(s*.617,1.34,-.431),(s*1.34,1.63,.12),.178,gold)
    chainbell(pt(s*.429,.295,.026),.433,.781)
    for i in range(4):
        u=pt(.127*s,.12+i*.14,-.367)
        feather(u,u+pt(.39*s,.1,.024),u+pt(.589*s,.21,.132),.057,cinnabar,gold,axis=up)
    feather(pt(s*.097,.421,-.38),pt(s*.39,.588,-.463),pt(s*.58,.94,-.381),.079,deep,gold,axis=up)
shard((0,.136,-.394),(0,.601,-.432),.089,gold)
shard((0,.529,-.461),(0,.914,-.455),.066,ember,2)
lathe(o,[(.69,.496,.492),(.787,.611,.467),(1,.343,.324),(1.234,.321,.265)],[deep,bronze,indigo],1,9)
for i in range(-2,3):spike((i*.135,1,0),(i*.171,1.79-.14*abs(i),-.147),.091,gold)
joint('aureole',(0,.38,.774))
for radius,w,c in [(1.41,.037,fire),(1.87,.112,gold),(1.979,.022,celadon),(2.456,.031,bronze)]:
    hoop(o,radius,w,c,1 if w>.04 else 2,48)
for j in range(24):
    a=j*T/24;u=pt(cos(a),sin(a),0);v=pt(-sin(a),cos(a),0)
    p=u*2.067
    poly([p-v*.153,p+v*.153,p+v*.119+u*.439,p-v*.12+u*.444],pearl if j%2 else cinnabar,3)
    for k in range(3):
        q=p+u*(.104+k*.081)
        rod(q-v*.076-south*.014,q+v*.065-south*.014,.013,gold if j%2==0 else russet,1,4)
    rod(u*1.421,u*2.066,.027,gold,1,4)
for s,l in lr:
    for j in range(3):
        tag=l+str(j)
        joint('elbow'+tag,(s*.616,.71-j*.397,.228))
        orb(o,(.267,)*3,gold,1)
        rod(o,(s*1.09,0,0),.176,indigo,3,10,.234)
        for k in range(4):
            x=.19+k*.145
            rod((s*x,0,0),(s*(x+.086),0,0),.221,bronze,1,9,.243)
        joint('wrist'+tag,(s*1.05,0,0),'elbow'+tag)
        orb(o,(.263,)*3,bronze,1)
        rod(o,(s*1.124,0,0),.171,russet,3,9,.137)
        for k in range(5):
            x=.398+k*.133
            rod((s*x,0,0),(s*(x+.088),0,0),.268,deep if k%2 else gold,1,8,.29)
        joint('hand'+tag,(s*1.097,0,0),'wrist'+tag)
        orb(o,(.25,.203,.162),pearl,3,8,4)
        for k in range(4):
            y=(k-1.5)*.089
            horn(pt(s*.116,y,-.101),pt(s*.337,1.7*y,-.168),pt(s*.339,1.7*y,-.434),.047,gold,1,5,4,.35)
        if j!=1:
            rod((0,-.51,-.19),(0,.532,-.19),.122,bronze,1,8)
            box((0,-.241,-.294),(.49,.394,.25),cinnabar,3)
            box((0,-.244,-.424),(.525,.419,.047),gold,1)
            filigree((0,-.244,-.468),j,.261,russet)
        else:
            orb((0,0,-.301),(.288,)*3,celadon,2)
            hoop((0,0,-.302),.479,.018,gold,1,16)
# The postal diver. The citizen rig in director.js animates the hands and mask.
prefix='diver'
joint('body',o,None)
lathe(o,[(-1.06,.41,.29),(-.73,.381,.27),(-.27,.23,.17),(-.18,.266,.192),(.186,.319,.227),(.339,.227,.138)],
    [deep,sea,bronze,jade,bronze],3,11,.051)
for s,l in lr:
    for i in range(4):box((s*.135,-.33-i*.13,-.284),(.18,.052,.03),gold,1)
    rod((s*.169,-.91,-.103),(s*.169,-1.043,-.238),.089,ink,3,7)
    joint('arm'+l,(s*.294,.12,.023))
    rod(o,(0,-.49,0),.12,jade,3,8,.151)
    rod((0,-.423,0),(0,-.502,0),.152,gold,1,8,.173)
    orb((0,-.581,0),(.086,.126,.08),ink,3)
    if s==1:chainbell(pt(0,-.589,-.041),.424,.098)
joint('head',(0,.341,-.021))
orb((0,.181,0),(.337,.332,.331),bronze,1,15,8)
for radius,z,w,c in [(.263,-.2,.044,gold),(.231,-.221,.017,celadon)]:
    hoop((0,.177,z),radius,w,c,1,21)
orb((0,.181,-.185),(.236,.236,.163),deep,3,14,7)
for s,l in lr:
    eye((s*.086,.178,-.328),.042,celadon)
    chainbell(pt(s*.334,.241,0),.254,.4)
    orb((s*.293,.21,0),(.091,.167,.119),jade,1,8,4)
for j in range(6):
    a=j*T/6;orb((.27*sin(a),.177+.27*cos(a),-.257),(.027,)*3,pale,1,5,3)
spike((0,.433,0),(0,.673,0),.086,gold)
orb((0,.649,0),(.057,)*3,fire,2)
for name,data in parts.items():assemble(name,data)
export()
for n,(tag,pos) in enumerate(zip(['koi','leaflet','eel','basalt','shell','registrar','diver'],
    [(8,0,1),(5,0,-5),(-5,0,-6),(-8,0,1),(1.94,0,-4.8),(0,0,1),(-1.72,0,-4.8)])):
    col=place_collection('%02d | '%(n+1)+tag)
    for key in parts:
        if not key.startswith(tag+'_'):continue
        ob=bpy.data.objects[key];transfer(ob,col)
        if ob.parent is None:ob.location+=V(trans(pos))
        if tag=='registrar' and 'elbow' in key:ob.rotation_euler.y=(1 if 'L' in key else -1)*(.71-int(key[-1])*.74)
finish(pack,(0,2,-.9),22)
