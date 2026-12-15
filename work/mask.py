"""White kite mask, swept vanes and fan plates, modelled in joint space, facing -Z."""
def kite():
    pearl=(250,244,211);moon=(206,218,203);slip=(122,157,169);ink=(12,22,35);gilt=(248,177,48)
    lacquer=(219,35,22);wine=(101,12,33);eye=(255,196,62)
    # A new construction. Keep the original head socket and the unaltered neck axis.
    start('hero_head',*pivots['hero_head'])
    lathe((0,0,0),[(-.025,.077,.092),(.09,.13,.132),(.166,.127,.144),(.219,.112,.119,.009),(.265,.063,.09,.017),(.281,.005,.024,.018)],[ink,ink,iron,moon,pearl],1,18)
    for s in [-1,1]:
        def p(x,y,z):return pt(x*s,y,z)
        def face(points,c,style=3):
            poly([p(*a) for a in points],c,style)
        # Faceted beak and hollow swept eye sockets, separate cheek, temple and brow planes.
        A=(0,.263,-.077);B=(.071,.226,-.114);C=(.126,.182,-.067)
        D=(.119,.152,-.095);E=(.046,.122,-.173);F=(0,.103,-.198)
        G=(0,.2,-.162);H=(.126,.087,-.085);I=(.047,.087,-.171)
        J=(0,.043,-.211);K=(.079,.022,-.123);M=(0,-.009,-.144)
        for v,c in [([A,B,G],moon),([B,C,D,E,G],pearl),([F,G,E],pearl),
                    ([D,H,I,F,E],ink),([F,I,J],pearl),([I,H,K],pearl),
                    ([I,K,J],moon),([J,K,M],slip),([A,(.054,.241,.043),C,B],moon),
                    ([H,C,(.158,.148,.02),(.137,.051,.038),K],moon)]:
            face(v,c)
        face([(.015,.101,-.191),(.043,.115,-.182),(.115,.143,-.107),(.068,.105,-.157),(.036,.099,-.184)],eye,2)
        face([(.054,.09,-.17),(.122,.104,-.098),(.092,.082,-.144),(.05,.052,-.175)],lacquer)
        face([(.063,.066,-.161),(.128,.087,-.093),(.104,.061,-.134),(.078,.047,-.147)],lacquer)
        face([(.018,.131,-.19),(.091,.187,-.139),(.165,.216,-.057),(.111,.16,-.121),(.051,.131,-.176)],lacquer)
        face([(.014,.142,-.188),(.066,.211,-.147),(.129,.239,-.075),(.079,.199,-.142)],wine)
        face([(0,.094,-.201),(.021,.059,-.198),(0,.038,-.216)],ink)
        line([p(.139,.171,-.074),p(.098,.15,-.136),p(.048,.122,-.181),p(0,.107,-.201)],.0039,ink,3,5)
        # Long tapered ears. The front and reverse have their own markings.
        base=p(.094,.141,-.049);margin=p(.176,.234,-.031);ear=p(.234,.438,.057)
        top=p(.108,.299,-.022);crest=p(.143,.25,-.062);back=p(.118,.216,.082)
        for a,b,c in [(base,margin,pearl),(margin,ear,moon),(ear,top,pearl),(top,base,moon)]:
            poly([a,b,crest],c,3);poly([a,b,back],pearl if a==ear else moon,3)
        a=p(.115,.205,-.059);b=p(.166,.258,-.048);c=p(.21,.38,.024)
        poly((a,b,c,p(.132,.27,-.043)),lacquer,3)
        poly([p(.124,.2,.091),p(.163,.218,.026),p(.222,.412,.057)],lacquer,3)
        line([base,margin,ear],.0047,gilt,1,4)
        rod(p(.109,.145,.018),p(.148,.145,.018),.037,gilt,1,12)
        orb(p(.154,.145,.018),(.013,.027,.027),lacquer,3,8,4)
        for i in range(3):
            v=p(.099,.153-.039*i,.012);tip=p(.237-.02*i,.204-.071*i,.196)
            u=p(.138,.084-.033*i,.055);w=p(.17,.128-.035*i,.065)
            poly([v,w,tip],pearl,3);poly([u,w,tip],moon,3)
            rod(u,tip,.005,ink,3,4,.001)
        # Braided temple cords and gold bells.
        a=p(.148,.14,.023)
        for j in range(10):
            b=p(.136+.014*cos(j*.84),.13-.012*j,.011+.006*j)
            rod(a,b,.0057,lacquer,3,5);a=b
        orb(a,(.018,.021,.018),gilt,1,9,5)
        for j in range(4):spike(a,p(.145+.01*j,-.069,.024*j+.042),.009,lacquer,3)
        # Curved scale lames protect the nape.
        for j in range(4):
            h=.174-.04*j
            seq=[p(.128,h,.021),p(.094,h,.115),p(0,h,.147)]
            for a,b in zip(seq,seq[1:]):
                c=b+pt(0,-.044,.017);d=a+pt(0,-.044,.017)
                poly([a,b,c,d],ink if j%2 else slip,1);rod(c,d,.0042,gilt,1,4)
    shard((0,.114,-.194),(0,.245,-.125),.025,lacquer,3)
    shard((0,.153,-.184),(0,.219,-.153),.009,eye,2)
    lathe((0,.23,.064),[(0,.041),(.054,.056),(.071,.043,.046,.021),(.09,.038,.038,.044)],[wine,lacquer,gilt],1,12)
    # White ponytail resolves into broad brush-shaped vanes in motion.
    for j in range(16):
        u=(j-7.5)/7.5
        def hair(t,side):
            w=(.023*(1-t**2)**1.22+.00022)*side
            return pt(u*(.022+.084*t)+.127*t*t+.049*sin(t*4.41+u)*t+w,
                .292+(.156-.055*u*u)*sin(pi*t)-(.216-.114*sin(j*4.1))*t*t+.015*sin(j*8)*t-abs(side)*.005,
                .093+t*(.486-.108*u*u+.062*cos(3*j))+.03*sin(4*t)*u)
        for i in range(17):
            a=i/17;b=(i+1)/17
            for h in [-1,1]:
                color=slip if (h<0 and j%3==0) else moon if h<0 else pearl
                if j in [0,3,11,15]:color=lacquer if h>0 else wine
                poly((hair(a,h),hair(a,0),hair(b,0),hair(b,h)),color,3)
    # Flared feather armours, with two distinct heights and a layered silhouette.
    for s,arm in [(-1,'L'),(1,'R')]:
        selectPart('hero_arm'+arm)
        for j in range(4):
            def mark(x,y,z):return pt(s*x,y,z)
            f=j/3
            startP=mark(.012,.056-.071*f,-.13)
            tip=mark(.266-.045*f,.255-.266*f if s<0 else .15-.203*f,.235-.052*f)
            side=mark(.145+.041*f,.047-.13*f,-.103)
            k=mark(.105,.103-.04*f,.063)
            spine=mark(.17+.028*f,.117-.13*f,.012)
            for a,b,c in [(startP,side,moon),(side,tip,pearl),(tip,k,moon),(k,startP,pearl)]:
                poly([a,b,spine],c if j!=2 else lacquer,3)
                poly([a,b,spine-pt(0,.041,0)],iron,1)
            line([startP,side,tip],.006,gilt,1,5)
            rod(spine,tip,.0078,lacquer if j!=2 else ink,3,5,.001)
        selectPart('hero_shin'+arm)
        for j in range(3):
            y=-.148-j*.056
            lathe((0,y,0),[(-.033,.074,.085),(-.028,.078,.091),(.018,.079,.093)],[gilt,moon if j<2 else ink],3,10)
        selectPart('hero_body')
        for j in range(3):
            x=.145+.021*j;y=.005-.072*j
            low=pt(s*(x+.052),y-.139,-.187);high=pt(s*(x+.097),y-.041,-.132)
            lo=pt(s*(x-.071),y-.077,-.19);hi=pt(s*(x-.049),y+.009,-.176)
            poly((lo,hi,high,low),pearl if j!=1 else ink,3)
            line([lo,low,high],.006,gilt,1,5)
kite()
