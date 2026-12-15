"""Late modelling pass shared between the trial arena and the overworld."""
def resumeModel(name):
    global vertices,faces,colors,style
    vertices,faces,colors,style=parts[name]
def rosette(p,radius,light=False):
    p=V(p)
    for rad,w in [(1,.039),(.878,.016),(.251,.034),(.121,.021)]:
        hoop(p,rad*radius,w*radius,gold if rad<1 else bronze,1,40)
    for i in range(12):
        a=T*i/12
        def petal(d,b=0,z=0):return p+pt(d*sin(a+b),d*cos(a+b),z)*radius
        poly([petal(.23),petal(.451,-.163),petal(.738),petal(.451,.163)],fire if light and not i%3 else (48,95,112) if i%2 else bronze,2 if light and not i%3 else 1)
        for j in [-1,1]:
            line([petal(.269,0,.011),petal(.48,j*.197,.011),petal(.821,0,.011)],radius*.016,gold,1,4)
        spike(petal(.864),petal(1.22 if i%3 else 1.439),radius*.043,gold)
    orb(p,(.106*radius,.106*radius,.093*radius),fire,2,8,4)
def torch(p,dx=.255):
    p=V(p)
    lathe(p,[(-dx*.074,.9*dx),(.166*dx,dx),(.23*dx,.88*dx),(.38*dx,.72*dx),(1*dx,.46*dx)],[bronze,gold,bronze,iron],1,8)
    for j in range(6):
        a=T*j/6
        u=p+polar(a,.59*dx,dx*.47)
        spike(u,u+polar(a,.189*dx,dx*((1.77 if j%2 else 1.39))),dx*.139,gold)
    lathe(p,[(dx*.74,.25*dx),(dx*1.36,.491*dx),(dx*2.83,.005*dx)],[ember,fire],2,8)
def votive(p,s=1):
    p=V(p)
    for j in range(8):
        v=p+polar(j*2.43,.123*sqrt(j)*s)
        w,h=U(.024,.068)*s,U(.075,.365)*s
        lathe(v,[(0,w),(.92*h,w),(h,w*.83)],(209,169,104),3,6)
        lathe(v,[(h,w*.099),(h+.026*s,w*.46),(h+.109*s,0.001,0.001,0,.012*s)],fire,2,5)
def leafbed(p,s,count):
    p=V(p)
    for j in range(count):
        a=U(0,T);v=p+polar(a,U(.12,1.47)*s,U(.012,.026)*s)
        w=U(.034,.096)*s;A=polar(U(0,T),w);B=pt(-A.z,.009*s,A.x)*.63
        col=r.choice([red,(179,32,19),(237,101,26),(189,52,16),(125,58,26)])
        poly([v+A,v+B,v-A,v-B],col,4)
def blooms(p,s,col):
    # Curved blades with darker bases, five petals and a pollen centre.
    p=V(p)
    for k in range(18):
        a=U(0,T);v=p+polar(a,U(.06,.53)*s);tip=v+polar(a,U(.069,.2)*s,U(.167,.41)*s)
        w=polar(a+pi/2,.022*s);mid=v.lerp(tip,.49)+pt(0,.046*s,0)
        poly((v-w,v+w,mid+w*.65,mid-w*.65),(58,82,64),5)
        poly((mid-w*.65,mid+w*.65,tip),r.choice([(123,151,97),(111,110,62),(176,137,69)]),5)
        if k%3:continue
        for l in range(5):
            h=l*T/5
            poly((tip,tip+polar(h,.048*s,.019*s),tip+polar(h+.43,.083*s,.013*s),tip+polar(h+.98,.046*s,.027*s)),scale(col,U(.86,1.15)),5)
        poly([tip+polar(l*T/3,.025*s,.01*s) for l in range(3)],(255,187,65),5)
def urbanDetails():
    # Luminous dais flanked by low votive candles.
    resumeModel('camp')
    for h,d in [(.086,.979),(.186,.814),(.29,.655)]:
        lathe(o,[(h-.046,d-.004),(h-.03,d+.009),(h-.009,d+.009),(h,d-.009)],[iron,gold,bronze],1,24)
    for j in range(32):
        a=T*j/32;v=pt(sin(a),cos(a),0)
        p=pt(0,1.46,0)
        spike(p+v*.613,p+v*(1.154 if j%8==0 else .924 if j%4==0 else .759),.034 if j%4==0 else .017,gold)
        if j%4==2:
            orb(p+v*.658,(.041,.041,.041),fire,2,6,4)
        u=polar(a,.88,.108)
        shard(u,u+polar(a,.239,.041),.064,bronze)
    for j in range(12):
        a=T*j/12;u=polar(a,.578,.257);b=polar(a,.44,.64)
        w=polar(a+pi/2,.082,.01)
        mid=polar(a,.596,.427)
        poly((u,mid+w,b,mid),bronze,1);poly((u,mid, b,mid-w),gold,1)
    for j in (-1,1):
        for z in (-.39,.4):
            votive((j*1.074,.023,z),.91 if j>0 else 1.29)
        leafbed((j*1.05,0,.091),1,77)
    resumeModel('treasure')
    rosette((0,1.63,-.19),.713)
    for k in (-1,1):votive((k*.746,.01,.54))
    resumeModel('arch')
    rosette((0,8.2,.099),1.226,True)
    for k in (-1,1):
        v=pt(4*k,0,0)
        for y,w,c in [(1.02,.841,bronze),(1.29,.736,gold),(4.923,.752,bronze),(5.134,.896,gold),(5.35,.886,bronze)]:
            lathe(v,[(y-.041,w),(y,w+.043),(y+.041,w+.043),(y+.098,w)],[slate,c,stone],1,12)
        for h in range(8):
            a=T*h/8
            q=v+polar(a,.816,.998)
            rod(q,q+pt(0,3.991,0),.017,bronze,1,5)
            if h%2==0:spike(q+pt(0,.086,0),q+pt(0,1.58,0),.078,gold)
        for j in (-1,1):
            a=v+pt(0,0,.891*j);votive(a+pt(k*.89,0,0),1.53)
            for n in range(3):blooms(a+pt(n*.53-.47,0,j*.451),1.45,(221,143,85))
            leafbed(a+pt(0,0,.393*j),1.33,81)
            p=a+pt(0,1.66,0)
            rod(p+pt(0,0,-j*.221),p+pt(0,.28,.348*j),.064,bronze,1,6)
            torch(p+pt(0,.28,.337*j),.251)
        # Paired thin ribs and a chain of hanging pendants under the arch.
        for m in range(2):
            path=[pt(k*(3.31-2.31*(1-cos(t*.5*pi))),4.67+(.8*m+2.74)*sin(t*.5*pi),.26+.13*m) for t in [j/14 for j in range(15)]]
            line(path,.037,gold if m==0 else trim,1,5)
            for n in (5,8,11):
                if m:continue
                v=path[n]
                rod(v,v-pt(0,.287,0),.012,bronze,1,4)
                shard(v-pt(0,.211,0),v-pt(0,.61,0),.047,fire,2)
    # Recut the four nearby banners to add a narrow woven edge.
    resumeModel('banner')
    for y in (.225,.707,1.015,2.917,6.904):lathe(o,[(y-.101,.111),(y-.032,.147),(y,.147),(y+.069,.091)],bronze,1,8)
    for s in [-1,1]:
        rod((s*1.21,6.998,0),(s*1.21,6.41,0),.016,gold,1,5)
        shard((s*1.21,6.443,0),(s*1.21,5.96,0),.064,fire,2)
    resumeModel('maple')
    for j in range(16):
        a=T*j/16
        p=polar(a,U(.5,1.54),-.117);w=U(.134,.41)
        lathe(p,[(0,w),(w*.73,w*.91),(w,.54*w)],stone,0,6,.14)
    for j in range(8):blooms(polar(j*T/8,1.4),.77,(219,63,26) if j%3 else white)
    leafbed(o,1.51,156)
    # Densely planted beds containing curved grass, fleabane and golden seedheads.
    start('meadow')
    for i in range(38):
        v=pt(U(-2.85,2.85),-.013,U(-1.91,1.91))
        blooms(v,U(.56,1.12),r.choice([white,(225,89,39),(202,56,28),(217,181,103)]))
        for j in range(2):
            p=v+polar(U(0,T),U(.029,.55));w=U(.052,.251)
            lathe(p,[(0,w),(w*.482,.79*w),(w*.653,.33*w)],r.choice([stone,slate,shadow]),0,5,.26)
    for n in range(5):
        leafbed((U(-2,2),0,U(-1,1)),.84,29)
    # The nearest candle holders and their inset stone screen use linked geometry.
    start('sconce')
    for y,w in [(.39,.452),(.482,.415),(.81,.372),(.908,.408)]:
        lathe(o,[(y-.041,w),(y,w+.026),(y+.027,w),(y+.079,w*.89)],[slate,gold,bronze],1,8)
    for j in range(6):
        a=T*j/6
        v=polar(a,.317,.973)
        spike(v,v+polar(a,-.061,.787 if j%2 else .534),.064,bronze)
        rod(polar(a,.39,.427),v,.021,gold,1,4)
    hoop((0,1.354,0),.327,.029,gold,1,20)
    torch((0,1.036,0),.192)
    # Match the inclined top of each existing bridge using the same landing positions.
    for i,j in paths:
        a=at(i);b=at(j);v=b-a;v.y=0;L=v.length;v.normalize()
        lo=lands[i][3]-.82;hi=L-lands[j][3]+.82;N=int((hi-lo)/1.27)
        side=pt(-v.z,0,v.x);ang=atan2(-v.x,-v.z)
        start('inset%d_%d'%(i,j))
        def rp(t,x,h):
            return a+v*(lo+(hi-lo)*t/N)+pt(0,h+t*(b.y-a.y)/N,0)+side*x
        for j0 in range(N):
            for s in (-1,1):
                # Cut stone inlay and closely fitted diagonal tiles.
                u=s*2.93
                def tile(points,y,c,m):
                    poly([rp(j0+t,s*x,y) for x,t in points],c,m)
                tile([(2.65,.017),(3.44,.017),(3.44,.984),(2.65,.984)],.026,shadow,0)
                tile([(3.048,.036),(3.39,.504),(3.048,.962),(2.7,.49)],.036,bronze,1)
                tile([(3.048,.101),(3.323,.5),(3.048,.894),(2.768,.501)],.043,slate,0)
                tile([(3.048,.33),(3.168,.502),(3.048,.67),(2.912,.49)],.048,gold,1)
                x=s*3.858
                if j0%4==0:put('sconce',rp(j0,x,0),1,ang,57,2)
                if j0%12>=9:continue
                # Carved, pierced rails. Keep the gaps that reveal the cloud sea below.
                for y,w,c in [(.458,.119,slate),(.816,.09,stone),(.895,.028,bronze)]:
                    ends=[]
                    for shift in (0,1):
                        ends.append([rp(j0+shift,x+dx*w*1.47,y+dy*w) for dx,dy in ((-1,-.7),(1,-.7),(1,.7),(-1,.7))])
                    rings(ends,c,1 if c==bronze else 0,False)
                for t in (0,.5):
                    for e in [-1,1]:
                        center=rp(j0+t,x,.584)
                        rod(center,rp(j0+t+.246,x,.659+e*.151),.046,trim if t==0 else bronze,0 if t==0 else 1,4)
                        rod(rp(j0+t+.246,x,.659+e*.151),rp(j0+t+.5,x,.584),.046,trim,0,4)
                if j0%4:
                    rod(rp(j0,x,.412),rp(j0,x,.854),.109,slate,0,6)
                if j0%3==0:
                    for k in range(7):
                        p=rp(j0+U(0,1),s*U(1.681,3.429),.051)
                        w=polar(U(0,T),U(.029,.102));d=pt(w.z*.5,.006,-w.x*.5)
                        poly((p-w,p-d,p+w,p+d),r.choice([red,(220,57,23),gold]),4)
            if j0%8==1:
                for t in (.011,.053,.948,.989):
                    poly([rp(j0+t+q,x,.038) for x,q in ((-2.36,0),(2.36,0),(2.36,.009),(-2.36,.009))],bronze,1)
                for k in range(12):
                    a0=k*T/12
                    def ray(d,da=0):
                        return rp(j0+.5+cos(a0+da)*d*.779,sin(a0+da)*d,.036)
                    poly((ray(.114),ray(.207,-.193),ray(.522 if k%3==0 else .364),ray(.207,.193)),gold,1)
        # World-space geometry gets a nonzero bounding center in the renderer.
        put('inset%d_%d'%(i,j),o,1,0,118,8)
    # Stone wings frame the island rim without crossing bridge paths.
    start('chapel')
    for s in [-1,1]:
        v=pt(s*2.33,0,0)
        lathe(v,[(-4,.89),(.32,.92),(.48,.731),(.73,.49),(5.37,.374),(5.58,.52),(5.69,.62),(6,.44),(9,.052)],[slate,stone,bronze,stone,trim,slate,bronze,stone],0,8)
        for k in [-1,1]:
            rod(v+pt(.259*k,.42,.352),v+pt(.24*k,5.68,.308),.047,bronze,1,4)
        spike(v+pt(0,5.74,0),v+pt(0,9.58,0),.22,bronze)
        q=pt(s*1.12,0,.059)
        box(q+pt(0,.474,0),(1.81,.942,.56),slate)
        for j in range(3):
            y=3.1-.413*j
            rod(q+pt((j-1)*.502,.7,.131),q+pt((j-1)*.502,y,.137),.081,trim,0,6)
            shard(q+pt((j-1)*.502,.962,.261),q+pt((j-1)*.502,y-.2,.267),.062,fire,2)
        line([pt(0,4.86,.171),pt(s*1.07,3.81,.217),pt(s*2.33,2.31,.18)],.096,bronze,1,5)
    pointed((-2.33,5.51,0),(2.33,5.51,0),3.27,.639,stone)
    pointed((-2.33,3.61,0),(2.33,3.61,0),2.14,.39,slate)
    rosette((0,6.43,.161),1.097,True)
    for i in [0,1,2,3,5,6,7,9,10,11,12,13,14,15]:
        for j in range(16):
            angle=T*(j+.5)/16
            if clear(i,angle) and j%4 in (0,1) and (i!=13 or j not in (0,15)):
                point=along(i,angle,1.25)
                put('chapel',point,U(.896,1.27),-angle,134,14)
    # Sunken silver choir for the frost cathedral, dark copper over the throne.
    for key in ['arcade','regalia']:
        resumeModel(key)
        if key=='arcade':
            rosette((0,11.77,.44),1.21)
            for k in [-1,1]:
                for h in range(3):votive((k*(1.37+.62*h),0,.729),1.27)
        else:
            rosette((0,17,.74),6.85)
            for k in [-1,1]:
                for j in range(4):
                    spike((k*(1.72+1.42*j),2,2.63),(k*(1.93+1.74*j),7.75-j*.92,3.1),.287,bronze)
                    votive((k*(1.73+1.48*j),.05,3.372),2.44)
    # Wayside tablets.
    start('rail')
    lathe(o,[(-.18,.741),(.14,.799),(.25,.63),(.841,.493),(.969,.533),(1.132,.411)],[slate,trim,stone,gold,stone],0,8)
    shard((0,.291,.642),(0,.887,.488),.113,gold)
    rosette((0,1.512,0),.463)
    for i in (1,2,3,6,7,12,15):
        for angle in (-.741,.741):
            if clear(i,angle):put('rail',along(i,angle,-2),1.173,-angle,62,3)
def trialDetails():
    resumeModel('world')
    for i in (-1,1):
        rosette((i*9.1,8.736,-23.62),2.186,True)
        for j in range(4):
            a=i*(.48+j*.766)
            v=polar(a,11.32,.195)
            votive(v,1.24)
            leafbed(v-pt(0,.183,0),1.388,66)
    for j in range(12):
        a=T*(j+.5)/12
        p=polar(a,11.41,1.525)
        hoop(p,.393,.023,bronze,1,24)
        for side in (-1,1):
            lathe(p+polar(a+pi/2,.466*side,-1.36),[(0,.123),(.17,.136),(.261,.099),(.707,.064),(.81,.132),(.888,.123)],[stone,gold,slate,stone,bronze],0,6)
    resumeModel('grass')
    for j in range(57):
        a=U(0,T);v=polar(a,U(9.93,11.15),.011)
        blooms(v,U(.83,1.44),r.choice([(197,32,24),white,(238,125,45)]))
        leafbed(v-pt(0,.006,0),.872,14)
if 'camp' in parts:urbanDetails()
else:trialDetails()

