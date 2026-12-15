"""Goldsmith work in joint space. Loaded by forge.py before exporting AshMoon."""
def selectPart(name):
    global vertices,faces,colors,style
    vertices,faces,colors,style=parts[name]
def refineKnight(prefix='hero_'):
    # The decoration is in the mesh, so silhouettes, highlights and shadows agree.
    hero=prefix=='hero_'
    burnish=(171,105,49) if hero else (132,83,44)
    gilt=(244,192,103) if hero else (211,170,96)
    blue=(39,58,81) if hero else (51,32,46)
    sheen=(97,122,142) if hero else (96,71,67)
    dark=(18,27,41);sun=(255,184,66)
    def joint(k):selectPart(prefix+k)
    def jewel(p,w,c=sun):
        orb(p,(w,w*1.3,w*.68),burnish,1,8,4)
        orb(V(p)+pt(0,0,-w*.49),(w*.75,w,w*.51),c,2,6,4)
    def badge(p,d,flip=1):
        hoop(p,d,.0062,gilt,1,24)
        for k in range(12):
            u=k*T/12;v=pt(cos(u),sin(u),0)
            shard(V(p)+v*d*.74,V(p)+v*d*(1.63 if k%3==0 else 1.19),.0066,gilt)
        jewel(V(p)+pt(0,0,-.012*flip),d*.57)
    joint('body')
    # Convex cuisses, scalloped rib plates and a garnet signet.
    for side in (-1,1):
        for k in range(3):
            z=-.165+.001*k;y=.212+.047*k
            rib=[(side*.009,y,z),(side*.101,y+.042,z+.011),(side*.171,y+.102,z+.066),(side*.209,y+.149,z+.114)]
            line(rib,.0057,gilt,1,5)
            for j in range(3):
                a,b=map(V,rib[j:j+2])
                poly((a,b,b+pt(0,.032,.001),a+pt(0,.032,.002)),blue if k==1 else sheen,1)
        for k in range(4):
            a=pt(side*(.129+k*.017),-.028-k*.065,-.149)
            shard(a+pt(-side*.048,.005,.01),a+pt(side*.064,-.073,-.008),.0166,gilt)
            orb(a+pt(side*.022,-.015,-.004),(.009,)*3,gilt,1,6,3)
        # Enameled collar, rope braid, back clasps.
        for s in (-1,1):
            v=pt(side*.172,.428,.123*s)
            orb(v,(.054,.053,.029),burnish,1,10,5)
            hoop(v+pt(0,0,.024*s),.041,.0059,gilt,1,16)
            orb(v+pt(0,0,.029*s),(.026,.027,.016),(191,32,19) if hero else frost,1,8,4)
        for k in range(3):
            line([(0,.361-.019*k,-.177),(side*.104,.383-.018*k,-.154),(side*.17,.433-.015*k,-.137)],.004,gilt if k!=1 else burnish,1,4)
        for j in range(8):
            p=pt(side*(j+.25)*.021,.376+.041*(j/8)**2,-.182+.027*(j/8)**2)
            orb(p,(.007,.009,.006),gilt,1,5,3)
    badge((0,.316,-.219),.051)
    badge((0,-.014,-.193),.034)
    joint('head')
    for side in [-1,1]:
        # Cheek plates and slim black visor, with a gold rim visible from three quarters.
        line([(side*.111,.161,-.073),(side*.067,.152,-.135),(0,.14,-.176)],.007,gilt,1)
        line([(side*.114,.121,-.074),(side*.05,.099,-.146),(0,.087,-.171)],.004,gilt,1)
        for j in range(4):
            x=.024+j*.014
            z=-.159+.64*x
            rod((side*x,.085+j*.005,z-.006),(side*x,.022+j*.009,z+.002),.0044,dark,0,5)
        for j in range(3):
            a=pt(side*(.102+.006*j),.135-j*.031,.013)
            b=pt(side*(.134+.008*j),.205-j*.043,.124-j*.006)
            poly((a,b,a+pt(side*.011,-.041,.063)),sheen,1)
            rod(a,b,.0044,gilt,1,5)
        for j in range(3):
            v=.038*j
            path=[(side*(.112-v*.4),.163,.047+v*.42),(side*(.081-v*.4),.238,.023+v*.21),(side*.016,.272,.012)]
            line(path,.0041,gilt,1,5)
        # A stepped neck lames silhouette underneath the plume.
        for j in range(3):
            h=.121-.034*j
            seq=[pt(side*.114,h,.026),pt(side*.084,h,.108),pt(0,h,.147)]
            for a,b in zip(seq,seq[1:]):
                c=b+pt(0,-.034,.009);d=a+pt(0,-.034,.009)
                poly((a,b,c,d),blue,1);rod(c,d,.0044,gilt,1,4)
        for k in range(6):
            a=pt(side*.123,.126,.008);v=pt(0,cos(k*pi/3),sin(k*pi/3))
            spike(a+v*.016,a+v*.049,.009,gilt)
        orb((side*.134,.127,.008),(.009,.017,.017),burnish,1,8,4)
    jewel((0,.171,-.148),.014)
    if hero:
        lathe((0,.242,.049),[(0,.04),(.028,.056),(.036,.05),(.077,.025,.028,.043)], [burnish,gilt,bronze],1,12)
        # Splayed, curved plume. Keep the first knots fixed in the crest ferrule.
        for j in range(23):
            h=(j-11)/11
            col=(222,54,23) if j%3==1 else (149+11*(j%6),17+4*(j%6),25)
            def tuft(q,edge=0):
                w=(.017*(1-q)**.6+.001)*edge
                return pt(.022*h+.029*sin(pi*q)+.166*q*q+.075*h*q+w,
                          .272+.176*sin(pi*q)-(.18+.049*sin(1.55*j))*q*q+.027*h+.021*cos(q*6+j*.84)*q,
                          .079+.467*q-.067*h*h*q+.026*sin(3*q+j)*q)
            for k in range(16):
                a=k/16;b=(k+1)/16
                poly([tuft(a,-1),tuft(a,1),tuft(b,1),tuft(b,-1)],col,3)
    for side,k in [(-1,'L'),(1,'R')]:
        joint('arm'+k)
        # Overlapping feather motifs. Each follows the shoulder rather than the torso.
        for j in range(5):
            x=.024+.022*j;h=.074-.009*j
            p=pt(side*x,h,-.116+.004*j);q=pt(side*(.139+.013*j),h+.053-.019*j,.066+.024*j)
            r=pt(side*(x+.023),h-.065,-.111)
            crest=p.lerp(q,.48)+pt(side*.022,.026,-.021)
            poly((p,crest,r),blue,1);poly((r,crest,q),sheen,1)
            poly((p,q,crest),burnish,1)
            line([p,crest,q],.0057,gilt,1,5)
        for j in range(3):
            for n in range(7):
                a=n*pi/6;w=.11+.018*j
                v=pt(side*(.037+w*sin(a)),-.124+.055*j,-w*cos(a))
                orb(v,(.006,)*3,gilt,1,4,3)
        joint('fore'+k)
        for j in range(4):
            y=-.106-j*.041;w=.084-j*.007
            lathe((0,y,0),[(-.01,w,w*1.08),(-.003,w+.004,w*1.12),(.005,w,w*1.06)],[burnish,gilt],1,12)
        for n in [-1,1]:
            path=[(side*.058,-.052,n*.067),(side*.077,-.11,n*.029),(side*.056,-.227,n*.012)]
            line(path,.006,gilt,1,5)
        for j in range(4):
            orb((side*.05,-.261-j*.022,-.039),(.017,.011,.019),sheen,1,6,3)
        joint('thigh'+k)
        for y in (-.261,-.31):
            lathe((0,y,0),[(-.022,.092,.098),(-.017,.093,.101),(.007,.09,.099)],[gilt,(77,49,31)],1,12)
        joint('shin'+k)
        for s in (-1,1):
            line([(s*.057,.043,-.1),(s*.043,-.071,-.109),(s*.022,-.155,-.092),(s*.018,-.32,-.064)],.0043,gilt,1)
            shard((s*.012,.024,-.116),(s*.078,.076,-.07),.016,bronze)
        jewel((0,.005,-.13),.016)
        for j in range(3):
            h=-.147-j*.088;w=.081-.011*j
            lathe((0,h,0),[(-.009,w,w+.01),(-.004,w+.002,w+.012),(.009,w,w+.01)],[burnish,sheen],1,12)
        joint('foot'+k)
        for j in range(4):
            z=-.042-j*.037;h=.04-j*.012
            seq=[pt(.069*sin(a*pi/8-pi/2),h-.049+.05*sin(a*pi/8),z) for a in range(9)]
            for a,b in zip(seq,seq[1:]):
                poly((a,b,b+pt(0,-.013,-.037),a+pt(0,-.013,-.037)),sheen if j%2 else blue,1)
            line(seq,.0037,gilt,1,4)
    if hero:
        joint('blade')
        for s in [-1,1]:
            for j in range(5):
                z=-.295-j*.106
                shard((.025*s,0,z),(.025*s,0,z-.073),.012,gilt)
            for k in (-1,1):
                line([(.023*s,0,-.143),(.024*s,k*.099,-.188),(.011*s,k*.166,-.114),(.008*s,k*.24,-.086)],.0056,gilt,1)
                orb((.027*s,k*.098,-.19),(.009,.018,.02),(175,28,28),1,6,4)
refineKnight()
refineKnight('oracle_')

# The WebGL solver recovers garment coordinates directly from this rest cut.
# The same coordinates cover the borders and sewn motifs, including detached streamers.
start('hero_cape',(0,.432,.094),'hero_body')
thread=(232,171,78);shadeGold=(155,84,33);lumen=(255,215,131)
def silk(u,d,h=0):
    return pt(u*(.218+.303*d),-d*1.18,.065+.298*d+.089*d*d+.025*cos(13*u+d)-.053*u*u+h)
def hem(u):
    return .965-.144*u*u-.052*cos(4*pi*u+.32)-.067*(.5+.5*cos(10*pi*u))**7+.012*sin(38*u)
def stitch(ps,c=thread,h=.004):
    poly([silk(x,y,h) for x,y in ps],c,7)
def seam(path,w,c=thread,h=.004):
    for (a,b),(x,y) in zip(path,path[1:]):
        tangent=pt(1.18*(y-b),-(x-a)*(.229+.288*y),0)
        if tangent.length<1e-8:continue
        v=tangent.normalized()*w
        dx=v.x/(.222+.274*y);dy=v.y/1.18
        stitch([(a-dx,b-dy),(x-dx,y-dy),(x+dx,y+dy),(a+dx,b+dy)],c,h)
def drop(x,y,w,h,c):
    stitch([(x-w,y),(x,y-h),(x+w,y),(x,y+h)],c,.006)
for j in range(56):
    a=j/28-1;b=(j+1)/28-1
    for i in range(32):
        f=i/32;g=(i+1)/32
        def edge(x,l):return (x,l*(1+(hem(x)-1)*l**5))
        tint=1-.417*f+.096*cos(13*a)+.028*cos(32*a)
        c=scale((184,19,35),tint)
        if j in (0,55) or i==31:c=scale((86,10,24),tint)
        elif j in (1,54):c=thread
        elif i==30:c=shadeGold
        stitch([edge(a,f),edge(b,f),edge(b,g),edge(a,g)],c,0)
for s in [-1,1]:
    for x,w in [(.987,.002),(.901,.0025),(.82,.00165)]:
        seam([(s*x,.02+(.98*hem(x)-.02)*i/27) for i in range(28)],w,thread)
    for i in range(15):
        y=.045+.046*i
        drop(s*.857,y,.027,.016,thread if i%3==1 else shadeGold)
exec((root/'crest.py').read_text('utf-8-sig'))
for s in (-1,1):
    def tail(t,w):
        return (s*(.145+t*.37)+.035*sin(t*5),.021-.486*t+.037*sin(t*6.8)+w,.072+t*1.05)
    for i in range(32):
        for j in range(3):
            def ribbonUV(k,l):
                t=k/32
                w=[-.042,-.033,.033,.042][l]*(1-.75*t**8)
                return tail(t,w)
            poly([ribbonUV(i,j),ribbonUV(i,j+1),ribbonUV(i+1,j+1),ribbonUV(i+1,j)],thread if j!=1 or i in (3,27,29) else (169,14,28),8)


exec((root/'mask.py').read_text('utf-8-sig'))
