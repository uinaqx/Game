"""Build the underwater archive. Blender -b --factory-startup --python work/studio/archive_sea.py"""
from pathlib import Path
exec((Path(__file__).parent/'library.py').read_text('utf-8'))
pack='Undertow'
r.seed(81338)
lands,roads,old=json.loads((root/'layout.json').read_text())
top=json.loads((root/'south.json').read_text())
lands+=top['lands'];roads+=top['paths']
old=[p for i,p in enumerate(old) if i not in set(top['suppress'])]+top['add']
assert len(lands)==32
rooms=[
 [327,0,76,21,'潜潮埠',-1,'fire',0],
 [397,-5,80,22,'旧学堂',-1,'shoal',0],
 [406,-9,-4,19,'玻璃窑',-1,'prism',0],
 [344,-10,-69,17,'珊瑚邮亭',-1,'fire',1],
 [430,-22,-112,26,'下弦阙',-1,'warden',1],
 [505,-19,-69,19,'白瓷滩',-1,'cache',1],
 [542,-24,7,24,'潜书楼',-1,'shoal',0],
 [485,-17,83,22,'承露台',-1,'fire',0],
 [393,-10,161,24,'倒悬戏院',-1,'shoal',1],
 [465,-21,218,20,'螺钿坊',-1,'prism',1],
 [534,-24,173,19,'归潮坝',-1,'fire',0],
 [608,-33,231,27,'无底之庭',-1,'warden',0],
 [583,-31,80,24,'漏天桥',-1,'prism',2],
 [649,-37,5,23,'纸船坟',-1,'shoal',2],
 [728,-41,79,19,'浮字渡',-1,'fire',2],
 [812,-48,79,28,'无名档案馆',-1,'warden',2]]
links=[(26,32),(32,33),(33,34),(34,35),(35,36),(34,36),(37,36),(37,38),(38,34),(38,39),
 (33,39),(33,40),(40,41),(40,39),(41,42),(42,43),(39,42),(39,44),(38,45),(44,45),(45,46),(46,47)]
lands+=rooms;roads+=links
new=[]
lagoon=(19,68,81);midnight=(18,29,56);china=(170,218,216);amethyst=(80,76,145)
haze=(112,125,180);copper=(142,68,38);bloodorange=(253,84,56);turquoise=(42,178,184)
def put(name,p,s=1,a=0,far=215,rad=15):
    new.append([name,*[round(v,3) for v in p],round(s,4),round(a,4),far,rad])
def at(i):return V(lands[i][:3])
def off(i,a,d,y=0):return at(i)+polar(a,d,y)
def edge(p,i,j):
    v=at(j)-at(i);t=p-at(i);v.y=t.y=0
    return (t-v*max(0,min(1,t.dot(v)/v.length_squared))).length
def clear(p,rad):return all(edge(p,i,j)>rad for i,j in links)
def keep(item):
    key,x,y,z,s,*_=item
    if key in ('scroll','camp','sconce','isle','riddleBell','shrineGate') or key.startswith('road'):return True
    gap={'peak':86,'skyHouse':9,'moonShrine':15,'junk':19,'bamboo':1.7,'maple':3,'loft':6,'wheel':1.2,'fossil':5}.get(key,3)*s
    if x<197:return True
    p=pt(x,y,z)
    if key=='peak' and x>255:return False
    if any((pt(x,0,z)-pt(row[0],0,row[2])).length<row[3]+gap+3 for row in rooms):return False
    return clear(p,gap+4.6)
# Mother-of-pearl paving with polygonal volcanic strata. The top is filled by the world's floor shader.
start('seabed')
lathe(o,[(-61,6.8),(-32,13),(-18,14),(-7,16.7),(-4.3,16),(-3.6,18),(-1.3,18.79),(-.26,20),(-.09,20)], [ink,lagoon,slate,midnight,bronze,lagoon,midnight,china],0,40,.16)
for y,radius,w,k in [(-.13,19.93,.129,gold),(-.48,19.76,.042,celadon),(-1.88,18.62,.18,bronze)]:
    hoop((0,y,0),radius,w,k,2 if k==celadon else 1,64,tilt=pi/2)
for j in range(32):
    a=j*T/32;q=polar(a,U(15.9,18.4),U(-5.41,-2.62))
    lathe(q,[(-U(8,37),.09),(-3,1.6),(0,1.9),(1.86,.657)],r.choice([lagoon,midnight,slate]),0,5,.17)
    if j%2==1:chainbell(polar(a,18.9,-.7),U(1.7,2.8),U(1.83,5.8))
# Coral branches grow in a planar fan with polyps and an illuminated lip.
for mirrored,name in enumerate(('redFan','iceFan')):
    start(name)
    base=[russet,indigo][mirrored];branch=[(230,61,46),(63,177,216)][mirrored]
    def grow(p,u,w,depth):
        v=pt(u.x+U(-.11,.11),u.y+U(-.03,.09),U(-.20,.20))
        q=p+v
        rod(p,q,w,base if depth>=3 else branch,3,5,w*.77)
        if depth:
            for d in (-1,1):
                a=atan2(u.x,u.y)+d*U(.20,.78)
                a=max(-1.53,min(1.53,a))
                grow(q,pt(sin(a),cos(a),0)*u.length*U(.573,.87),w*.691,depth-1)
        else:
            orb(q,(.074,.105,.072),celadon if mirrored else ember,2,5,3)
    for j in range(3):
        angle=(j-1)*.765
        grow(o,pt(1.37*sin(angle),1.72*cos(angle),0),.18,3)
    for j in range(7):
        v=polar(j*2.4,U(.12,.71))
        lathe(v,[(-.37,.51),(.07,.57),(.38,.18)],scale(lagoon,U(.68,1.6)),0,6)
# Silk algae, with root weights in material 9. The upper fronds respond to the running tide.
start('kelp')
for j in range(14):
    w=U(.071,.237);a=U(0,T);x=polar(a,U(.12,.99));u=polar(a,.16)
    h=U(.71,3.68);v=polar(a+pi/2,w)
    points=[]
    for k in range(7):
        t=k/6;z=x+u*(t*2.8+sin(t*5.94+1.74*j)*1.28)+up*(t*h)
        whisk=v*(.054+.94*sin(pi*(t**.89)))
        points.append([z-whisk,z+whisk])
    rings(points,[lagoon,jade,sea if j%3 else pine,jade,turquoise,celadon],9,False)
# A sunken moon gate: broken aureole, suspended glass and stepped stone shoes.
start('moonDoor')
for s in (-1,1):
    p=pt(s*4.32,0,0)
    lathe(p,[(-3.7,.49),(-.41,.36),(.21,.62),(.33,.46),(1.4,.38),(1.68,.47),(1.79,.34)], [lagoon,bronze,china,lagoon,bronze,gold],1,8)
    shard(p+up*1.81,p+up*3.32,.283,celadon,2)
    chainbell(p+pt(-s*.61,5.31,0),1.1,1.74)
for d,w,c,m in [(4.63,.27,lagoon,3),(4.31,.067,gold,1),(4.04,.025,celadon,2),(4.94,.053,gold,1)]:
    hoop((0,2.21,0),d,w,c,m,51,(-1.978,1.978))
for j in range(-11,12):
    a=j*.139;v=pt(sin(a),cos(a),0);p=up*2.21+v*4.31
    rod(p,p+v*(1.28 if j%3==0 else .52),.081,bronze,1,4,.036)
    if j%3==0:orb(p+v*1.29,(.122,)*3,frost,2,6,4)
seal((0,6.72,-.24),.62,celadon)
# Monumental half-eroded façade. Three levels of shelves have hundreds of painted spines.
start('stacks')
for s in (-1,1):
    lathe((3.3*s,0,0),[(-9,.53),(.12,.56),(.39,.51),(.51,.27),(7,.35),(7.33,.62),(8.4,.37)], [slate,gold,bronze,russet,bronze,jade],3,8)
    chainbell(pt(s*3.81,7.72,-1.3),1.59,1.2)
for j in range(7):
    y=.21+j*1.085
    box((0,y,0),(6.21,.21,1.24),lagoon,3)
    box((0,y,-.628),(6.2,.039,.054),gold,1)
    if j==6:break
    k=-2.98
    while k<2.62:
        w=U(.15,.48);h=U(.44,.88);z=U(-.092,.113)
        if U(0,1)>.21:
            box((k+w*.5,y+.109+h*.5,z),(w*.974,h,.885),r.choice([china,haze,amethyst,russet,lagoon,bronze]),3)
            box((k+w*.5,y+.12+h*.616,z-.453),(w*.43,.21,.032),pearl if j%2 else gold,3)
        k+=w
for s in [-1,1]:
    for j in range(5):
        x=4.42*j/5
        h=8.73+.77*(j/5)**3;d=3.6-2.2*j/5
        box((s*(x+.43),h,0),(.94,.23,d),indigo,3)
        box((s*(x+.43),h-.11,-d*.5),(.94,.17,.13),gold,1)
    spike((s*4.29,9.1,0),(s*5.34,10.02,0),.29,gold)
box((0,7.39,0),(8.16,.59,1.81),russet,3)
seal((0,7.56,-1),.94,fire)
# Hollow clay kilns, sea glass masts and a giant cut shell.
start('kiln')
lathe(o,[(-14,2),(-1,2.29),(.2,2.61),(1.6,2.89),(3.9,2.353),(5.22,1.11),(7.43,.907),(7.66,1.127)], [slate,russet,copper,bronze,russet,lagoon,gold],3,12,.123)
for j in range(10):
    v=polar(j*T/10,2.696,2.33)
    rod(v-up*.87,v+up*.69,.21,ink,3,6,.17)
    rod(v*1.031-up*.7,v*1.031+up*.5,.158,ember,2,5,.075)
    if j%2==0:feather(v,1.27*v+up,v+up*4.98,.35,china,frost,axis=polar(j*T/10+pi/2,1))
for h,d in [(1,2.87),(3,2.65),(4.1,2.17)]:hoop((0,h,0),d,.107,gold,1,19,tilt=pi/2)
start('nacre')
for j in range(15):
    a=(j-7)*.142;p=pt(sin(a),cos(a),0);side=pt(cos(a),-sin(a),0)
    u=o;v=p*4.88+south*1.38;w=p*(6.54+.46*cos(a*3))+south*2.31
    feather(u,v,w,.536,china,celadon,mid=jade if j%3 else sea,axis=side,trim=j%4==0,n=8)
lathe(o,[(-1,.82),(.15,1.34),(1.19,.74)],bronze,1,10)
orb((0,1.91,-.72),(.97,.97,.97),pearl,2,15,9)
hoop((0,1.91,-.59),1.174,.061,gold,1,27)
start('cenotaph')
lathe(o,[(-27,.87),(-.29,1.62),(0,1.74),(.44,1.61),(.81,.89),(U(5.2,8.4),.743),(8.86,.44)], [slate,bronze,slate,gold,lagoon,bronze],0,6,.21)
for j in range(8):
    a=j*3.37;v=polar(a,.728,j*.73+1.25);rod(v,v+up*.372,.046,frost if j%2 else gold,2,4)
for s in (-1,1):feather(pt(0,8,0),pt(1.18*s,10,-.76),pt(1.23*s,12,0),.51,lagoon,gold,trim=True)
start('mirrorTable')
lathe(o,[(0,1.81),(.18,1.77),(.27,1.37),(.49,.71),(.77,.652),(1,1.19),(1.14,1.35),(1.247,1.21)], [bronze,lagoon,china,jade,lagoon,gold,slate],1,10)
for j in range(8):
    a=j*T/8;v=polar(a,1.07,1.21)
    spike(v,v+up*.371,.101,celadon,2)
    rod(v+up*.09,up*1.3,.014,celadon,2,4)
orb((0,1.71,0),(.362,.362,.362),celadon,2,16,8)
for j in [1,-1]:hoop((0,1.72,0),.714,.031,gold,1,24,tilt=j*.47)
# Glow fish are animated in a school by the game, including caudal fin flexion.
start('shoalfish')
orb(o,(.083,.184,.392),turquoise,3,8,5)
for sign in (-1,1):
    fin=pt(.086*sign,0,-.13)
    orb(fin,(.013,.026,.027),gold,2,4,3)
    feather(fin,pt(.152*sign,.096,.13),pt(.24*sign,.09,.221),.05,gold,fire,axis=up,n=4)
    feather(pt(0,0,.27),pt(.04,.097*sign,.548),pt(0,.236*sign,.674),.092,sea,celadon,axis=up,n=4)
feather(pt(0,.104,-.151),pt(0,.293,.07),pt(0,.28,.35),.078,sea,celadon,axis=up,n=4)
# Place a unique set of readable silhouettes on each stop. Keep every walkable bridge clear.
for i in range(32,48):
    x,y,z,d,label,enemy,kind,season=lands[i];mid=at(i)
    put('seabed',mid,d/20,0,302,74)
    put('scroll',mid+pt(5.4,0,2.8),1.05,-.72,84,3)
    if kind=='fire':put('camp',mid+pt(-2,0,2.3),1,0,122,7)
    if kind=='prism':put('mirrorTable',mid+pt(0,0,-3.8),1.17,0,95,5)
    if i==37:put('treasure',mid+pt(0,0,-3),1.17,0,103,5)
    for j in range(32):
        a=j*T/32;q=off(i,a,d+.71)
        if not clear(q,6.26):continue
        if j%2==0 and i in (33,35,38,40,45,46,47) and clear(q,8.66):
            put('stacks',q,U(.73,1.19),pi-a,164,17)
            if i in (38,45,47) and j%4==0:
                for k in range(2):put('stacks',off(i,a,d+12.37,11*k-.7),1.55,pi-a,196,24)
        elif i in (34,39,44) and j%3==0:put('kiln',q,U(.77,1.5),pi-a,178,14)
        elif i in (37,41,43) and j%3==0:put('nacre',q,U(.92,1.5),pi-a,154,17)
        elif j%3==0:put('cenotaph',q,U(.79,1.77),pi-a,176,31)
        else:put('redFan' if season==1 or j%4==0 else 'iceFan',q,U(.59,1.422),pi-a+.19,103,9)
        if j%2:put('kelp',off(i,a,d-1.71),U(.72,1.46),a,58,6)
        if j%6==0:
            put('lantern',off(i,a,d-1.47,U(5.3,14)),U(.61,1.07),a,94,5)
            put('lotus',off(i,a,d-.53),.763,pi-a,71,5)
    # Columns of cut basalt and distant ruined gates. The outer contours suggest a drowned gorge.
    for j in range(11):
        a=U(0,T);p=off(i,a,d+U(12,42),U(-26,-8))
        if clear(p,9):put('cenotaph',p,U(1.84,4.89),-a,211,44)
    if i in (32,36,39,43,47):
        for j in range(4):
            a=pi/2*j+.74;q=off(i,a,d+U(13,28),-.31)
            if clear(q,11):put('moonDoor',q,U(1.67,2.94),-a,214,29)
    if i in (35,40,45):
        for j in range(3):
            a=j*1.91;v=off(i,a,d+14,U(15,22))
            put('junk',v,U(.68,1.28),-a,202,25)
for a in [T*j/31 for j in range(31)]:
    p=pt(535,-92,59)+pt(sin(a)*345,0,cos(a)*252)
    if p.x>316 and clear(p,63):put('peak',p,U(.62,1.67),a,417,140)
for i,j in links:
    key='road%d_%d'%(i,j);start(key)
    a=at(i);b=at(j);v=b-a;v.y=0;L=v.length;v.normalize()
    lo=lands[i][3]-.82;hi=L-lands[j][3]+.82
    side=pt(-v.z,0,v.x);ang=atan2(-v.x,-v.z)
    def axis(t):return a+v*(lo+(hi-lo)*t)+up*(t*(b.y-a.y))
    def span(t,u,x,w,h,y,c,m=0):
        rings([[ax+up*(y+k*h)+side*(x+l*w) for k,l in [(0,-1),(0,1),(-1,1),(-1,-1)]]
              for ax in (axis(t),axis(u))],c,m,True,.062)
    span(-.011,1.011,0,4.17,1.31,-.21,midnight)
    N=round((hi-lo)/1.53)
    for k in range(N):
        t=k/N;u=(k+1)/N
        span(t,u-.00038,0,4.13,.27,.012,scale(lagoon,U(.79,1.21)),3)
        p=axis(t)+up*.043
        if k%5==0:
            for s in (-1,1):
                q=p+side*s*3.914
                rod(q-up*1.37,q+up*.91,.122,bronze,1,5)
                shard(q+up*.91,q+up*1.68,.173,celadon,2)
                if k%15==10:put('kelp',q,.83,ang,61,5)
        if k%4==2:
            for s in (-1,1):
                poly([p+side*s*1.44,p+v*.771,p+v*.92,p+side*s*1.16],gold if k%8==2 else china,1)
    for s in (-1,1):
        for x,h,w,c,m in [(3.9,.84,.093,bronze,1),(3.9,.43,.053,celadon,2),(3.91,.154,.241,slate,0),(3.331,.04,.037,china,1),(2.94,.043,.04,gold,1)]:
            span(0,1,s*x,w,w*1.07,h,c,m)
    for k in [.11,.43,.78]:
        p=axis(k)
        lathe(p,[(-46,1.9),(-5,1.41),(-1.7,3.63),(-.98,3.35)],midnight,3,7,.17)
        for s in [-1,1]:put('sconce',p+side*s*3.78,.77,ang,61,4)
    if j in (32,36,43,44,45,47):put('moonDoor',axis(.53),1.121,ang,133,13)
    if j==32:
        for k in [.12,.246,.38,.69,.79,.91]:
            put('moonDoor',axis(k),1+.25*sin(T*k),ang,156,13)
    put(key,o,1,0,263,91)
for name,data in parts.items():assemble(name,data)
export()
masters=place_collection('00  |  Patterns')
linked=place_collection('01  |  Index of the drowned')
for key in parts:
    master=bpy.data.objects[key]
    transfer(master,masters);master.hide_set(True);master.hide_render=True
for idx,(key,x,y,z,s,yaw,far,rad) in enumerate(new):
    if key not in parts:continue
    ob=bpy.data.objects.new('%04d | '%idx+key,bpy.data.objects[key].data)
    ob['placement']=idx;ob['mesh_key']=key
    ob.location=trans((x,y,z));ob.rotation_euler.z=yaw;ob.scale=(s,)*3
    linked.objects.link(ob)
for idx,row in enumerate(rooms,32):
    bpy.ops.mesh.primitive_cylinder_add(vertices=64,radius=row[3],depth=.18,location=trans(at(idx)-up*.1))
    ob=bpy.context.object;ob.name=row[4];ob.display_type='SOLID'
data={'lands':rooms,'paths':links,'add':new,'suppress':[i for i,v in enumerate(old) if not keep(v)]}
(root/'undertow.json').write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf8')
print('Underwater route',len(links),'bridges',len(new),'props, removed',len(data['suppress']),'obstructions')
finish(pack,(582,-14,39),483)
