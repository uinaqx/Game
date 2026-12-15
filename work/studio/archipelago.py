"""Build the southern archipelago, a playable route from the cape to the sky whale.
blender -b --factory-startup --python-exit-code 1 --python work/studio/archipelago.py
"""
from pathlib import Path
exec((Path(__file__).parent/'library.py').read_text('utf-8'))
pack='South'
r.seed(7103)
lands,roads,old=json.loads((root/'layout.json').read_text())
assert len(lands)==16
southlands=[
 [0,5,204,23,'系舟市',-1,'fire',2],
 [-78,8,181,20,'晒盐场',-1,'shoal',0],
 [-149,11,143,19,'退潮船坞',-1,'fire',0],
 [-208,7,73,20,'白骨湾',-1,'chime',0],
 [-236,14,172,25,'铜壳砦',-1,'warden',0],
 [-168,17,237,18,'潮汐工坊',-1,'cache',0],
 [-87,21,269,20,'星轨台',-1,'chime',2],
 [0,28,291,24,'归帆港',-1,'fire',2],
 [83,6,176,21,'纸灯渡',-1,'shoal',1],
 [149,10,132,22,'青瓷林',-1,'fire',1],
 [213,16,76,18,'听雨廊',-1,'chime',1],
 [234,21,162,25,'假面馆',-1,'warden',1],
 [170,24,225,18,'缄字库',-1,'cache',1],
 [87,25,269,22,'荷神池',-1,'shoal',1],
 [0,42,368,26,'天书台',-1,'warden',2],
 [0,56,462,21,'鲸背长街',-1,'fire',2]]
links=[(0,16),(16,17),(17,18),(18,19),(19,5),(18,20),(19,20),(20,21),(21,22),(17,22),(22,23),
       (16,24),(24,25),(25,26),(26,9),(25,27),(26,27),(27,28),(28,29),(24,29),(29,23),(16,23),(23,30),(30,31)]
lands+=southlands;roads+=links
new=[]
def put(name,p,s=1,a=0,far=220,rad=15):
    new.append([name,*[round(v,3) for v in p],round(s,4),round(a,4),far,rad])
def at(i):return V(lands[i][:3])
def off(i,a,d,y=0):return at(i)+polar(a,d,y)
def dist_to_road(p,i,j):
    rel=p-at(i);v=at(j)-at(i);rel.y=v.y=0
    return (rel-v*min(1,max(0,rel.dot(v)/v.length_squared))).length
def clear(p,radius=6):return all(dist_to_road(p,i,j)>radius for i,j in roads)
def keep_existing(obj):
    key,x,y,z,s,*_=obj
    if key.startswith(('road','inset')) or key in ('isle','camp','treasure','sconce','shrineGate'):return True
    if z<0:return True
    p=pt(x,y,z)
    gap={'peak':62,'belltower':7,'loft':5,'moonShrine':12,'bellRock':5,'keep':10,'maple':2.2,'wheel':.76,'monolith':3.2}.get(key,1.3)*s
    if any((pt(x,0,z)-pt(l[0],0,l[2])).length<l[3]+gap+3 for l in southlands):return False
    return all(dist_to_road(p,i,j)>gap+4.25 for i,j in links)

# Swept eaves. Curved corner rafters, copper ridges, gables, paper lights.
def roof(center,w,d,h,col=indigo,trim=True):
    p=V(center)
    for f in (-1,1):
        for turn in (False,True):
            b=w if not turn else d
            slope= d if not turn else w
            def spot(s,t):
                x=b*s*(1-.86*t);y=h*(t**1.65+.38*(abs(s)**3)*(1-t)**2)
                z=f*slope*(1-t*.86)
                return p+pt(z,y,x) if turn else p+pt(x,y,z)
            for j in range(-6,6):
                for k in range(3):
                    a,b1,c,d1=spot(j/6,k/3),spot((j+1)/6,k/3),spot((j+1)/6,(k+1)/3),spot(j/6,(k+1)/3)
                    poly((a,b1,c,d1),scale(col,U(.86,1.08)),3)
                    if j in (-6,0) or trim and j%2==0:rod(a,d1,.038,gold if j==-6 else iron,1,4)
                    if k==0:
                        rod(a,b1,.08,bronze,1,5)
                        if trim:rod(a-up*.105,b1-up*.105,.043,fire,2,4)
    box(p+up*h,(.28*w,.14,.28*d),bronze,1)
    for i in [-1,1]:
        for j in [-1,1]:
            a=p+pt(i*w,.38*h,j*d)
            horn(a,a+pt(i*.26,.07,j*.26),a+pt(i*.32,.61,j*.32),.1,gold,1,4,5)
            if trim:chainbell(a,.75)

def lamp(p,s=1,c=ember):
    p=V(p)
    lathe(p,[(y*s,x*s) for y,x in [(-.63,.22),(-.56,.22),(-.45,.39),(.41,.4),(.56,.23),(.63,.23)]],[gold,red,c,red,gold],2,8)
    for k in range(4):
        v=polar(k*T/4,.39*s)
        rod(p+v-up*.46*s,p+v+up*.46*s,.023*s,russet,3,4)
    rod(p-up*.63*s,p-up*1.11*s,.032*s,red,3,4,.08*s)

def shop(blue):
    start('tideShop' if blue else 'redShop')
    box((0,-.3,0),(6.9,.82,5),slate)
    box((0,1.87,0),(5.86,3.51,4.12),jade if blue else russet,3)
    for s in (-1,1):
        for i in [-2,-1,0,1,2]:
            x=i*1.46; a=pt(x,.17,2.17*s)
            rod(a,a+up*3.63,.111,red,3,7)
            if i==2:continue
            box(a+pt(.72,1.85,0),(1.32,1.64,.13),celadon if blue else fire,2)
            for k in range(3):
                box(a+pt(.37+k*.36,1.85,s*.08),(.045,1.65,.044),ink)
            for k in [-1,1]:
                box(a+pt(.71,1.85+k*.56,s*.08),(1.45,.04,.04),bronze,1)
        for h in [.98,2.68,3.1,3.51]:box((0,h,2.25*s),(6.45,.137,.17),gold if h==2.68 else ink,1)
        for k in [-1,1]:
            chainbell((2.73*s,3.36,k*2.44),1.4)
            lamp(pt(1.47*k,2.91,2.61*s),.68,celadon if blue else ember)
        # Tiled fabric shopfront split curtain
        for j in range(-3,3):
            x=j*.69
            v=[pt(x,3.46,2.56*s),pt(x+.65,3.46,2.56*s),pt(x+.734,2.41+.05*cos(j),2.89*s),pt(x+.11,2.38,2.88*s)]
            poly(v,indigo if blue else red,3)
            shard(pt(x+.381,3.32,2.624*s),pt(x+.412,2.6,2.886*s),.181,pearl,3)
    roof((0,3.56,0),3.95,3.18,1.39,indigo if not blue else jade)
    box((0,4.95,0),(1.47,.19,.96),gold,1)
    spike((0,4.96,0),(0,6.41,0),.16,gold)
    orb((0,5.28,0),(.26,)*3,fire,2)
shop(False);shop(True)
start('skyHouse')
lathe(o,[(-35,2.3),(-4,5),(0,5.7),(.47,5.7),(.8,4.9)], [slate,stone,trim,bronze],0,8)
for k in range(5):
    w=4.8-k*.65;y=.6+k*4.73
    box((0,y+1.84,0),(1.32*w,3.68,1.32*w),indigo,3)
    for side in [-1,1]:
        for rot in (False,True):
            def post(u,h):
                a,b=u*w,side*.673*w
                return pt(a,y+h,b) if rot else pt(b,y+h,a)
            for j in range(-4,4):
                p=post(j*.16,1.87)
                if j%2:rod(p-up*1.91,p+up*1.91,.176,red,3)
                else:box(p,(.12 if not rot else w*.194,1.93,.12 if rot else w*.194),fire,2)
            for h in (0,.7,2.97,3.48):rod(post(-.71,h),post(.71,h),.112,bronze,1,6)
    roof((0,y+3.61,0),w+1,w+1,2,jade if k==4 else ink,k<2)
lathe((0,24.55,0),[(0,1),(1.5,.53),(1.7,.94),(2,.51),(5,.17),(8,.01)],gold,1,9)
for i in range(4):orb((0,27+i*.74,0),(.63-i*.109,.3,.63-i*.109),fire,2)
# Lacquered sky barges, sails segmented on curved bamboo battens.
start('junk')
rr=[]
for j in range(13):
    v=j/6-1;z=v*9;h=1.63*v*v;w=2.74*(1-abs(v)**2.7)+.079
    ring=[pt(x*w,y+h,z) for x,y in [(-1,.82),(-.96,.42),(-.73,-.57),(-.28,-1.48),(.28,-1.48),(.73,-.57),(.96,.42),(1,.82)]]
    rr.append(ring)
    if j>0:
        for ix in (0,1,2,5,6,7):rod(rr[-2][ix],ring[ix],.072 if ix in(0,7) else .046,fire if ix in(1,6) else gold,2 if ix in(1,6) else 1,5)
    if j%2==0:
        for k in (0,7):
            rod(ring[k],ring[k]+up*.78,.062,bronze,1,4)
            if j:rod(rr[-3][k]+up*.78,ring[k]+up*.78,.063,bronze,1,4)
rings(rr,indigo,3)
for k,z in enumerate([-4.1,2.5]):
    height=12+k*3; p=pt(-1,.98,z)
    rod(p,p+up*height,.151,russet,3,7,.074)
    for j in range(7):
        def sail(t,u):
            return p+pt(u*(3.86+.82*k)*(1-.41*t**3)+.42*t,1.17+t*(height-2.72)+u*1.655,.87*sin(pi*u)-1.37*u)
        rod(sail(j/7,-.1),sail(j/7,1.08),.059,gold,1,5)
        for l in range(5):
            s,t=l/5,(l+1)/5
            ps=[sail(j/7,s),sail(j/7,t),sail((j+1)/7,t),sail((j+1)/7,s)]
            poly(ps,pearl if (j==5 or abs(l-2)+abs(j-3)<2) else lacquer if k else jade,3)
    for h in (-1,1):rod(p+up*(height-.5),pt(0,2.24,8.54*h),.031,bronze,1,4)
    lamp(p+up*height,.96)
roof((0,3,5.42),1.87,1.61,.81,ink,False)
box((0,2.33,5.42),(3.1,1.68,2.48),russet,3)
for x in (-1.8,1.8):
    for k in range(4):lamp((x,1.66+.1*k,k*1.71-.72),.55)
horn((0,1.7,-8),(0,1.63,-11),(0,4.61,-11.67),.38,gold)
# Sculpted whale ribs, blossom pools, reeds and the memory press.
start('fossil')
for s in [-1,1]:
    horn((s*3.6,-2,0),(s*6.6,5,1),(s*.37,9,-.21),.74,white,3,11,9)
    horn((s*3.6,-1.16,.59),(s*6.6,5,1.59),(s*.37,9,.09),.14,gold,1,10,6)
    for j in range(3):
        a=curve((s*3.6,-2,0),(s*6.6,5,1),(s*.37,9,-.21),.51+.12*j)
        chainbell(a,1.5,j*.81+.89)
start('lotus')
for j in range(13):
    a=T*j/13
    v=polar(a,1);u=polar(a+pi/2,1)
    feather(o,v*1.72-up*.224,v*2.7+up*.4,.84,jade,pine,u,None,False,4)
    for k in range(2):
        v=polar(a+.13*k,1)
        feather(up*.074,v*(1.45-k*.47)+up*.12,v*(1.97-k*1.15)+up*(.84+k*.79+.31*sin(4*a)),.423-.12*k,pearl,rose,u,(249,164,165),False,6)
for j in range(8):
    rod(o,polar(T*j/8,.37,.76),.022,gold,1,4)
    orb(polar(T*j/8,.37,.76),(.072,)*3,fire,2,5,3)
orb((0,.59,0),(.369,.369,.369),fire,2,9,5)
start('bamboo')
for j in range(5):
    p=polar(T*j/5,U(.45,1.65),-.37);step=pt(U(-.31,.31),U(.84,1.66),U(-.32,.32))
    for k in range(9):
        q=p+step
        rod(p,q,.117-.006*k,jade if j%2 else pine,3,5)
        rod(q-step*.063,q,.13-.006*k,bronze,1,5)
        if k>2:
            v=polar(U(0,T),1.27,.68)
            rod(p,p+v,.038,pine,3,4,.014)
            for u in (-1,0,1):
                a=p+v*(.69+.13*u);b=a+v*.51+east*.43*u-up*U(.07,.94)
                poly((a,(a+b)/2+pt(.16,.23,.06),b,(a+b)/2-pt(.117,.014,.14)),sea if k%2 else pine,3)
        p=q
start('riddleBell')
lathe((0,1.91,0),[(-1,.95),(-.92,.99),(-.83,.94),(-.66,.88),(.39,.616),(.74,.55),(.84,.406),(1,.121)],[gold,bronze,gold,bronze,gold,bronze,gold],1,24)
for j in range(12):
    a=j*T/12
    for y in [1.67,1.82,1.97]:
        p=polar(a,.721,y);orb(p,(.064,)*3,gold,1,6,3)
    rod(polar(a,.916,1.22),polar(a,.589,2.64),.034,jade,3,5)
for y,d in [(1,.97),(1.13,.955),(1.42,.874),(2.28,.64),(2.55,.59)]:hoop((0,y,0),d,.03,celadon,2,32,tilt=pi/2)
for s in [-1,1]:
    rod((s*1.61,0,0),(s*1.61,3.6,0),.18,red,3)
    lathe((s*1.61,0,0),[(0,.45),(.2,.4),(.34,.28)],stone)
    chainbell((s*1.34,3.27,0),1.12)
rod((0,2.75,0),(0,3.88,0),.085,bronze,1)
rod((-2.1,3.47,0),(2.1,3.47,0),.19,ink,3)
orb((0,.78,0),(.18,)*3,fire,2)
roof((0,3.66,0),2.39,.84,.82)
start('press')
lathe(o,[(-2,2.65),(.48,2.68),(.73,2),(1,1.96),(1.21,1.46),(6,1.17),(7,.64)],[stone,bronze,gold,stone,jade,bronze],1,10)
for j in range(9):
    a=T*j/9
    rod(polar(a,2,1),polar(a,1.62,5.96),.097,gold,1,6)
    shard(polar(a,1.63,2),polar(a,1.49,5),.174,celadon,2)
for k in range(4):
    hoop((0,6.68,0),2.1+.62*k,.082,gold,1,48,tilt=.44*k)
    ring=2.1+.62*k
    for j in range(8):
        a=j*T/8
        orb((ring*sin(a),ring*cos(a)*cos(.44*k)+6.68,ring*cos(a)*sin(.44*k)),(.167,)*3,fire,2)
orb((0,6.68,0),(1.23,)*3,celadon,2,16,7)
start('scroll')
lathe(o,[(0,.827),(.1,.827),(.24,.667),(.34,.693),(.568,.454),(.61,.514)], [gold,stone,bronze,slate,gold],0,8)
for s in [-1,1]:
    a=pt(.36*s,.51,0)
    rod(a,a+up*.94,.042,bronze,1)
    orb(a+up*.92,(.097,)*3,fire,2)
    chainbell(a+up*.83,.47)
box((0,1.23,0),(.565,.781,.046),pearl,3)
for k in (-1,1):rod((-.39,1.23+k*.395,0),(.39,1.23+k*.395,0),.047,ink,3,6)
for k in (-1,1):
    for i in range(6):
        y=1.51-.079*i
        box((.087*k,y,0),(.086+.036*sin(i*5+1),.041,.054),ink,3)
hoop((0,1.23,0),.678,.019,gold,1,32)
start('harborPost')
lathe(o,[(-1,.389),(.43,.34),(.48,.276),(1.12,.206),(1.15,.312),(1.25,.284)],[slate,bronze,red,bronze,gold],3,8)
lamp((0,1.67,0),.68,fire)
roof((0,2.1,0),.57,.57,.36,ink,False)
# On the living whale. Deck is level, fins extend past the walkable sill.
start('ark')
lathe(o,[(-28,.21,3,7),(-25,11,20,3),(-18,20,35),(-11,25,46,-2),(-5,24,48,-1),(-2,19,38),(-.19,14,31)], [pearl,white,stone,indigo,ink,jade],3,32,.05)
for s in [-1,1]:
    for j in range(4):
        horn((s*(23.8-.12*j),-11-j*.97,0),(s*24,-10-j*.73,40),(s*6,-8-j*.53,47),.44 if not j else .21,gold if j%2==0 else celadon,1 if j%2==0 else 2,20,5)
    orb((s*17,-8,31),(3.9,3.6,2.9),gold,1,12,6)
    orb((s*18,-8,32),(3.47,3.2,2.51),ink,3,12,6)
    orb((s*19,-8,33),(.79,1.97,1.83),fire,2)
    feather((s*16,-14,0),(s*44,-8,-4),(s*61,-7,-35),10,indigo,celadon,south,jade,True,15)
    for k in range(7):
        horn((s*12,-15,19+k*2),(s*49,-19,k*3),(s*54,-9,-27+k*2),.27,pearl,3,10,4)
horn((0,-14,-24),(0,-15,-67),(0,7,-81),10.56,indigo,3,16,12,.42)
for s in (-1,1):feather((0,4,-79),(s*13,9,-74),(s*35,16,-90),9,jade,gold,south,indigo,True,18)

# The whale carries a low deck, without the floating kingdoms' stone stilts.
lathe(o,[(-5,22),(-2,23.5),(-.33,24.56),(-.069,24.56)], [indigo,gold,ink],3,64)
hoop((0,-.54,0),24.51,.126,gold,1,64,tilt=pi/2)
for j in range(64):
    a=T*j/64
    rod(polar(a,23.37,-1.97),polar(a,24.49,-.48),.115,bronze,1,6)
    if j%3==0:lamp(polar(a,24.348,-1.77),1.33)
# Clip the foundations at the saddle. Two storeys extend along the back.
vs,fs,cs,ms=parts['skyHouse']
start('deckTower')
for f,c,m in zip(fs,cs,ms):poly([(vs[v][0],max(-6.4,vs[v][1]),vs[v][2]) for v in f],c,m)
# A chart with a single source of truth for collision, rendering and the editor.
for i in range(16,len(lands)):
    x,y,z,d,label,enemy,kind,season=lands[i]
    mid=at(i)
    if i==31:
        put('ark',mid,1,-pi/2,550,110)
        put('deckTower',mid+pt(-24,0,0),1.19,pi/2,440,47)
        put('deckTower',mid+pt(27,0,0),.91,-pi/2,440,47)
    else:put('isle',mid,d/20,0,475,75)
    if kind=='fire':put('camp',mid+pt(-2,0,2.3),1,0,120,6)
    if kind=='chime':put('riddleBell',mid+pt(0,0,-3.8),1.21,0,130,8)
    if kind=='cache':put('treasure',mid+pt(0,0,-3),1.31,0,120)
    # Rim silhouettes tell districts apart even across the sea.
    for j in range(32):
        a=T*j/32;v=off(i,a,d+.43)
        if not clear(v,6.8):continue
        if i in [16,18,23,24,28,31] and j%2==0:
            if clear(off(i,a,d+1.67),8.2):
                put('tideShop' if (j//2+i)%4==0 or i==18 else 'redShop',off(i,a,d+1.98),U(.86,1.21),-a,185,8)
                if j%6==0 and i!=31:put('skyHouse',off(i,a,d+12.4,-2.5),U(.77,1.53),-a,350,45)
        elif i in (25,26,27):
            put('bamboo',v,U(.82,1.87),a,127,17)
            if j%7==0:put('maple',off(i,a,d+2.49),U(1.56,2.36),a,146,22)
        elif i in (17,19):
            if j%4==0:put('fossil',off(i,a,d+1.12),U(1.1,1.57),-a,212,16)
            elif j%2==0:put('crystal',v,U(.79,1.31),a,168,14)
        elif i in (20,21,22,30):
            if j%4==0:put('press',off(i,a,d+1),U(.87,2.1),-a,220,22)
            elif j%3==0:put('monolith',off(i,a,d+4.7,U(4,20)),U(.56,1.45),-a,184,21)
            elif j%2==1:put('banner',v,U(.66,1.24),-a,110,12)
        elif i==29:
            put('lotus',v,U(.94,2.4),a,134,6)
            if j%5==0:put('bamboo',v,U(1,1.7),a,129,14)
        elif j%3==0:put('harborPost',off(i,a,d-.6),1,-a,98,3)
        if j%2==0:put('meadow',off(i,a,d-1.65),U(.84,1.54),-a,56,4)
        if j%5==0 and i!=31:put('fall',off(i,a,d+.26),1,pi-a,226,53)
        if j%3==0:put('lantern',off(i,a,d-1.25,U(3.2,9.8)),U(.52,1.05),a,107,4)
    for j in range(11):
        a=U(0,T);v=off(i,a,d+U(13,32),U(-26,-8))
        if clear(v,12) and i!=31:put('loft',v,U(.58,1.76),a,301,58)

# Landmarks and horizon. Avoid parking scenery on a crossing.
for i,a,s in [(16,2.21,1.5),(18,.95,1.34),(17,2.72,.91),(19,4.34,1.51),(20,4.71,2.41),(21,3.92,1.6),(23,2.39,1.32),(23,3.97,1.4),(28,1.55,1.78),(30,2.42,1.68),(30,3.84,1.68),(31,pi,1.54)]:
    v=off(i,a,lands[i][3]+21,-4)
    if i!=31 and clear(v,10):put('skyHouse',v,s,-a,438,57)
for i in [16,18,19,20,23,24,31]:
    for j in range(4):
        a=j*1.65+.36
        v=off(i,a,lands[i][3]+U(17,39),U(-4,16))
        if clear(v,17) and i!=31:put('junk',v,U(.74,1.89),a+1.75,285,27)
for i in (22,27,29,30):
    for j in range(3):
        a=pi+.74*(j-1)
        v=off(i,a,lands[i][3]+19,10 if i!=30 else 18)
        if clear(v,15):put('wheel',v,12+j*3,-a,304,45)
for j in range(22):
    a=T*j/22; v=polar(a,479,U(-45,-20))+pt(0,0,144)
    if v.z>10 and clear(v,83):put('peak',v,U(1.47,2.53),a,835,175)
for i in (16,18,23,25,31):
    for s in [-1,1]:
        put('shrineGate',at(i)+pt(0,0,lands[i][3]*.715*s),.71,0,192,14)
# Interactive paper archives on ALL islands. Each parchment has a distinct handwritten entry.
for i in range(len(lands)):put('scroll',at(i)+pt(5.4,0,2.8),1.05,-.72,94,3)

for i,j in links:
    key='road%d_%d'%(i,j);start(key)
    a=at(i);b=at(j);v=b-a;v.y=0;L=v.length;v.normalize()
    lo=lands[i][3]-.82;hi=L-lands[j][3]+.82
    side=pt(-v.z,0,v.x);ang=atan2(-v.x,-v.z)
    def axis(t):return a+v*(lo+(hi-lo)*t)+up*(t*(b.y-a.y))
    def span(t,u,x,w,h,y,c,m=0):
        rings([[ax+up*(y+k*h)+side*(x+l*w) for k,l in [(0,-1),(0,1),(-1,1),(-1,-1)]]
              for ax in (axis(t),axis(u))],c,m,True,.034)
    timber=i not in (29,30,23,21,22) and j!=30
    N=max(9,round((hi-lo)/1.17))
    span(-.012,1.012,0,4.15,1.46,-.16,slate)
    for k in range(N):
        t=k/N;u=(k+1)/N
        span(t,u-.00038,0,4.14,.23,.019,scale((114,61,42) if timber else stone,U(.77,1.06)),3 if timber else 0)
        if k%4==0:
            for s in (-1,1):
                p=axis(t)+side*s*3.92
                rod(p-up*.53,p+up*.91,.187,russet if timber else slate,3 if timber else 0,6)
                orb(p+up*.96,(.187,)*3,gold,1,6,3)
                if k%12==4:put('harborPost',p,.92,ang,85,4)
        if k%8==3:
            p=axis(t)+up*.053
            for s in (-1,1):
                poly([p+side*s*.7,p+v*.29,p+v*1.71,p+side*s*.33],gold,1)
    for s in (-1,1):
        for offx,h,w,k in [(3.89,.74,.081,bronze),(3.89,.49,.051,red),(3.89,.19,.2,ink),(3.39,.043,.044,gold),(2.78,.041,.029,gold),(2.67,.041,.027,fire)]:
            span(0,1,s*offx,w,w*1.22,h,k,2 if k==fire else 1 if k==gold else 3)
    for k in (.165,.488,.821):
        p=axis(k)
        if j!=31:lathe(p,[(-92,2.28),(-5,1.87),(-2,3.47),(-1.2,3.83)],slate,0,8,.093)
        for s in [-1,1]:
            put('sconce',p+side*s*3.88,1,ang,79,4)
            if i in (19,26,21) or j==20:put('lantern',p+side*s*3.42+up*3.94,.87,ang,86,6)
    if j in (20,27,30,31,16):put('shrineGate',axis(.674),1.03,ang,208,19)
    if j==19 or j==5:
        for k in (.12,.39,.66,.93):put('fossil',axis(k),1.24,ang,163,15)
    put(key,o,1,0,440,91)

for name,data in parts.items():assemble(name,data)
export()
# South.blend stores the editable supplements. Shared old meshes remain in Kingdom.blend.
masters=place_collection('00  |  Pattern library')
linked=place_collection('01  |  Southern islands')
for name in parts:
    master=bpy.data.objects[name]
    transfer(master,masters);master.hide_set(True);master.hide_render=True
for idx,(key,x,y,z,s,yaw,far,rad) in enumerate(new):
    if key not in parts:continue
    ob=bpy.data.objects.new('%04d | '%idx+key,bpy.data.objects[key].data)
    ob['placement']=idx;ob['mesh_key']=key
    ob.location=trans((x,y,z));ob.rotation_euler.z=yaw;ob.scale=(s,s,s)
    linked.objects.link(ob)
for idx,l in enumerate(southlands,16):
    bpy.ops.mesh.primitive_cylinder_add(vertices=64,radius=l[3],depth=.57,location=trans(at(idx)-up*.286))
    ob=bpy.context.object;ob.name=l[4];ob.display_type='SOLID'
data={'lands':southlands,'paths':links,'add':new,'suppress':[idx for idx,x in enumerate(old) if not keep_existing(x)]}
(root/'south.json').write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf-8')
print('Added',len(links),'bridges',len(new),'props, suppressed',len(data['suppress']),'earlier decorations')
finish(pack,(0,5,237),515)
