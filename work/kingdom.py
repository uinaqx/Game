"""Build the connected kingdom. Run with Blender 5 in background."""
from pathlib import Path
src=(Path(__file__).parent/'forge.py').read_text('utf-8-sig')
exec(src.split('# articulated characters')[0])
exec(src[src.index('def spire'):src.index("start('world')")])
exec(src[src.index('def tree('):src.index('for x,z,s in [(-10')].replace('range(28)','range(14)').replace('s,4)','s,3)'))
exec(src[src.index('def trans('):src.index('for name,data in parts.items():')].replace('scene.bin.gz','kingdom.gz'))
import mathutils
# x, y, z, radius, name, challenge, kind, scene tone
lands=[
[0,6,133,16,'落日岬',-1,'fire',2],
[0,9,64,23,'渡鸦庭',-1,'fire',2],
[-67,13,28,18,'白潮水道',0,'minor',0],
[-111,20,-39,18,'月镜院',-1,'fire',0],
[-135,26,-111,22,'雾阶大教堂',0,'boss',0],
[-201,12,-15,15,'鲸骨灯塔',-1,'flask',0],
[73,5,34,18,'殉花径',1,'minor',1],
[118,10,-34,19,'绯叶林',-1,'fire',1],
[149,18,-108,23,'赤绡剧场',1,'boss',1],
[199,17,-2,16,'无名墓园',0,'relic',1],
[0,15,-33,23,'双印王门',-1,'gate',2],
[0,24,-110,17,'悬钟狱',1,'elite',2],
[0,33,-173,15,'长明台',-1,'fire',2],
[0,42,-237,24,'蚀日王座',2,'boss',2],
[-70,29,-167,14,'坠星井',-1,'relic',0],
[80,29,-168,14,'蔷薇殿',1,'relic',1]]
paths=[(0,1),(1,2),(2,3),(3,4),(3,5),(1,6),(6,7),(7,8),(7,9),(1,10),(3,10),(7,10),(10,11),(11,12),(12,13),(4,14),(14,12),(8,15),(15,12)]
# side paths to the upper court also require two seals
placements=[]
def put(name,p,s=1,a=0,far=450,rad=15):
    placements.append([name,*[round(v,3) for v in p],round(s,3),round(a,4),far,rad])
def at(i):return V(lands[i][:3])
o=pt(0,0,0)
start('isle')
lathe(o,[(-84,3),(-42,10),(-16,14),(-7,17),(-3,19.25),(-1.3,19.4),(-.8,20.1),(-.19,20.3),(-.04,20.3)],[slate,stone,slate,stone,trim,stone,slate,bronze],0,64,.12)
for i in range(39):
    p=polar(T*i/39,U(14.6,17.3),-2.9)
    lathe(p,[(-U(33,83),.02),(-9,U(2.1,4)),(-1,2.7),(0,1.6)],r.choice([slate,stone,shadow]),0,6,.2)
for d in (18.94,19.77):
    hoop((0,.018,0),d,.036,bronze,1,80,tilt=pi/2)
start('buttress')
ruin(o,6,.72);spire((0,6,0),4.2,.45,slate)
for i in (-1,1):shard((i*.7,3,0),(i*.7,5.96,0),.093,fire,2)
start('camp')
for i in range(3):
    lathe((0,i*.103,0),[(0,.96-i*.17),(.09,.96-i*.17)],stone if i!=1 else bronze,i%2,12,.07)
for i in range(11):
    v=polar(T*i/11,.41,.26);rod(v,v*.69+pt(0,U(.34,.67),0),.09,bronze,1,5,.021)
    shard(v,v*.65+pt(0,U(.7,.94),0),.085,ember,2)
for d in (.58,.73):
    hoop((0,1.46,0),d,.021,gold,1,48)
shard((0,.44,0),(0,2.6,0),.147,fire,2)
start('treasure')
lathe(o,[(-.2,.94),(.2,.82),(.28,.51),(.72,.45),(.84,.64),(.96,.64)],slate,0,6)
hoop((0,1.6,0),.54,.062,gold,1,12)
shard((0,.92,0),(0,2.3,0),.298,frost,2)
start('arch')
for k in [-1,1]:
    ruin((k*4,0,0),6.2,.81);spire((k*4,6.2,0),7,.62,stone)
    flag((k*3.31,6.6,.73),1.28,4.75,pi/2)
pointed((-4,5.8,0),(4,5.8,0),5.1,.85,stone,True)
hoop((0,8.2,0),1.32,.106,gold,1)
shard((0,6.1,0),(0,10.48,0),.25,fire,2)
start('wheel')
for d,w,m in [(1,.019,1),(.96,.006,2),(.88,.029,1),(.68,.009,1),(.35,.012,1),(.296,.004,2)]:
    hoop(o,d,w,fire if m==2 else gold,m,96)
for j in range(48):
    a=j*T/48;v=pt(sin(a),cos(a),0)
    if j%6==0:shard(v*.19,v*1.25,.045,gold)
    rod(v*.85,v*(1.039 if j%3 else 1.16),.008,gold,1,4)
    if j%3==0:shard(v*.684,v*.843,.031,fire,2)
start('belltower')
for a in range(4):
    p=polar(pi/4+a*pi/2,5.9)
    spire(p,38,1.34,stone,1)
    pointed(p+pt(0,14,0),polar(pi/4+(a+1)*pi/2,5.9,14),7,1.3,stone)
lathe(o,[(0,6.95),(6,5.9),(7,6.2),(7.5,5.4)],stone,0,8)
lathe(o,[(21,5.45),(22,6.11),(23,5.1),(26,4.9),(29,3.1),(31,.12)],[stone,trim,bronze,slate,slate],0,8)
lathe((0,9,0),[(0,3.54),(.44,3.5),(.65,3.24),(1.1,3.01),(1.2,3.21),(1.36,3),(2,2.57),(5,2.3),(6,2.26),(7,1.7),(7.36,.46),(12,.3)],[gold,bronze,bronze,gold,bronze,bronze,bronze,gold,bronze,gold,void],1,24)
orb((0,8.94,0),(.67,.9,.67),fire,2)
start('keep')
for a in range(12):
    p=polar(T*a/12,8)
    spire(p,U(28,48),U(1.5,2),stone,2)
    if a%2:flag(p+pt(0,17,1.6),3.2,11.3,pi/2)
    pointed(p+pt(0,8,0),polar(T*(a+1)/12,8,8),7,1,slate)
spire(o,63,5,slate,2)
for a in range(5):spire(polar(T*a/5,4,11),U(36,45),1.77,stone)
start('loft')
spire((0,-52,0),74,3.6,stone,0);spire(o,34,2.3,stone,1)
start('peak')
for j in range(14):
    p=polar(U(0,T),U(0,28),-80)
    lathe(p,[(0,24),(64,17),(U(87,111),9),(U(117,149),.92,1,0,-7)],[slate,slate,stone],0,7,.36)
start('maple');tree(o,1)
start('banner')
flag((0,7,0),1.83,5.65,pi/2)
rod((0,-.4,0),(0,7.3,0),.083,bronze,1)
spike((0,7.25,0),(0,8.1,0),.14,gold)
start('meadow')
for j in range(590):
    p=pt(U(-3.04,3.04),-.067,U(-2.1,2.1));w=U(.012,.04)
    h=U(.149,.54);q=p+pt(.12,h,U(-.12,.12))
    poly((p-pt(w,0,0),q,p+pt(w,0,0)),r.choice([(102,121,92),(156,134,88),(55,91,83),(97,80,43)]),5)
    if j%7==0:
        for i in range(3):
            e=polar(i*T/3,.046,.023)
            poly((q,q+e,q+polar((i+.87)*T/3,.051,.01)),white if j%3 else red,4)
for i in range(20):
    p=pt(U(-2.6,2.6),0,U(-1.94,1.94));s=U(.047,.25)
    box(p,(s*1.4,s*.79,s*.86),stone,0,U(0,4))
start('fall')
for j in range(24):
    x=U(-3,3);c=r.choice([(148,201,203),(168,186,192),(79,156,161)])
    poly([(x,-.26,0),(x+U(.18,.46),-.29,0),(x+.9,-54,U(2,3)),(x+.34,-54,3)],c,6)
# Hand-authored landmark silhouettes and regional details
start('crystal')
for j in range(11):
    p=polar(U(0,T),U(.1,2.6))
    h=U(2,7) if j else 11
    lathe(p,[(-2,.62),(h*.68,.74,.61,0,h*.21),(h,.01,.01,0,h*.26)],[(66,141,185),(161,214,238)],1,5,.25)
    shard(p+pt(.13,.4,.74),p+pt(h*.21,h*.79,.68),.059,frost,2)
start('grave')
box((0,.12,0),(2,.39,1),stone)
box((0,1.21,0),(1.12,2.1,.46),slate)
box((0,2,0),(1.47,.19,.68),trim)
hoop((0,2.28,0),.42,.07,gold,1,18)
shard((0,.78,.245),(0,1.96,.245),.079,fire,2)
start('arcade')
for k in [-1,1]:
    p=pt(k*3.3,0,0)
    ruin(p,11,.674)
    spire(p+pt(0,10.9,0),11,.65,slate)
    pointed(p+pt(0,11,0),p+pt(0,5,-6),3,.77,stone)
    spire(p+pt(0,-15,-6),31,1.36,stone)
    rod(p+pt(0,.8,.58),p+pt(0,10,.58),.047,gold,1)
pointed(pt(-3.3,10,0),pt(3.3,10,0),7,.87,stone)
pointed(pt(-3.3,8,0),pt(3.3,8,0),5,.25,bronze)
for k in range(6):
    hoop((1.36*cos(k*pi/3),11.7+1.36*sin(k*pi/3),.27),.73,.049,gold,1,24)
for i in [-1,0,1]:
    p=pt(i*1.53,0,0)
    shard(p+pt(0,.6,0),p+pt(0,8.6-i*i,0),.68,(43,110,150),1)
    shard(p+pt(0,.7,.46),p+pt(0,7.6-i*i,.46),.047,frost,2)
start('drape')
for i in range(9):
    for j in range(15):
        def fab(k,l):
            return pt((k/9-.5)*5,-l*.569+1.7*(k/9-.5)**2+.175*sin(k*.665),.32*sin(k*2.55)+.66*sin(l/6))
        poly([fab(i,j),fab(i+1,j),fab(i+1,j+1),fab(i,j+1)],gold if j in [0,12] or i in [0,8] or abs(i-4)+abs(j-6)==3 else (133,8,23),9)
rod((-2.9,.51,0),(2.9,.51,0),.097,bronze,1)
start('lantern')
lathe(o,[(0,.11),(.2,.52),(.96,.52),(1.28,.03)],[red,(255,79,27),gold],2,8)
for j in range(6):rod(polar(T*j/6,.55,.07),polar(T*j/6,.55,1.13),.027,bronze,1,4)
rod((0,1,0),(0,4,0),.017,bronze,1,4)
start('monolith')
lathe(o,[(-12,.021),(-6,1.34),(2,1.73),(5,1.11),(7,.024)],slate,0,5,.34)
for i in range(6):
    p=polar(i*T/6,1.47)
    shard(p+pt(0,-4.5,0),p+pt(0,3.2,0),.104,ember,2)
for h in [-4.13,2.54]:hoop((0,h,0),1.95,.069,gold,1,16,tilt=pi/2)
start('regalia')
for k in [-1,1]:
    for j in range(14):
        p=pt(k*(j*.88+1.35),.3,0)
        h=(9+18*sin(j/18*pi))*(.89+.12*cos(j*pi))
        q=p+pt(k*(j+1)*.63,h,0)
        spike(p,q,.94,slate,0)
        shard(p+pt(0,0,1.05),q+pt(0,0,.11),.33,gold,1)
        shard(p+pt(0,1,1.39),q+pt(0,0,.19),.048,fire,2)
        box(p+pt(0,1.25,1.65),(1.21,3.6,3),stone)
hoop((0,17,0),8.45,.3,gold,1,96)
hoop((0,17,0),7.55,.053,fire,2,80)
shard((0,2,0),(0,32,0),1.25,gold,1)
shard((0,8,.88),(0,29,.88),.22,fire,2)
def along(i,a,off=0):return at(i)+polar(a,lands[i][3]+off)
def clear(i,a):
    return not any((at(l)-at(i)).normalized().dot(polar(a,1))>.881 for e in paths if i in e for l in e if i!=l)
for i in [2,3,4,5,14]:
    for j in range(15):
        a=T*j/15
        if clear(i,a):
            put('crystal',along(i,a,U(-.25,2.76)),U(.61,1.48),U(0,T),175,17)
for i in [4,11,14]:
    for j in range(20):
        a=T*j/20
        if clear(i,a):put('arcade',along(i,a,2.4),1.09,-a,240,33)
for i in [6,7,8,15]:
    for j in range(30):
        a=T*j/30
        if not clear(i,a):continue
        if i==8:
            put('drape',along(i,a,1)+pt(0,10.3+1.7*sin(j*3),0),.94,-a,193)
            for k in range(3):put('lantern',along(i,a+U(-.09,.09),-1)+pt(0,U(3.4,8.3),0),U(.33,.82),0,107)
        else:
            put('lantern',along(i,a,-2)+pt(0,U(3.6,6.7),0),U(.44,.76),0,102)
        if j%3==0:put('maple',along(i,a,2.5),U(2,3.7),U(0,T),141,22)
for i in [9,15]:
    for j in range(65):
        a=U(0,T)
        if clear(i,a):put('grave',along(i,a,U(-6,0)),U(.37,1.39),-a,126)
for i in [13,11,14,12]:
    for j in range(15):
        a=T*j/15
        if clear(i,a):put('monolith',along(i,a,U(1.7,10))+pt(0,U(6,21),0),U(.56,1.66),a,220,27)
put('regalia',along(13,0,1.21),1.057,0,271,39)
put('regalia',along(10,pi/2,1.18),.64,-pi/2,220,33)

start('chain')
for i in range(25):
    x=i*.041-0.5;y=1.27*x*x
    rod((x,y,0),(x+.042,1.27*(x+.042)**2,0),.004,shadow,0,5)
    if i%2==0:rod((x,y,0),(x,y-.04,0),.002,bronze,1,4)
for i,(x,y,z,d,n,e,k,tone) in enumerate(lands):
    mid=at(i)
    put('isle',mid,d/20,0,620,66)
    if k in ['fire','gate']:put('camp',mid+pt(-2,0,2.3),1,0,124)
    if k in ['relic','flask']:put('treasure',mid+pt(0,0,-3),1.2,0,139)
    if k=='gate':put('arch',mid+pt(0,0,-14),2.14)
    if i==0:put('arch',mid+pt(0,0,-10),1.18)
    if k in ['boss','flask','gate','elite','fire','relic']:
        h=2 if i==13 else 1.65 if i==4 else 1 if i!=0 else .67
        offset=1.38 if i in [4,5,8,13,14,15] else 1.91
        spot=mid+pt(0 if i in [4,5,8,13,14,15] else d*1.48,-4,-d*offset)
        put('belltower' if i not in [4,13] else 'keep',spot,h,0,680,86)
        put('wheel',spot+pt(0,h*(32 if i not in [4,13] else 34),h*7),h*12,0,470,41)
    for j in range(33):
        a=T*j/33;r0=mid+polar(a,d)
        if any((at(l)-mid).normalized().dot(polar(a,1))>1-(7.1/d)**2*.5-.035 for e in paths if i in e for l in e if i!=l):continue
        if i in [4,13,14,9] or i==8 and j%3:continue
        if j%4==0 or i in [6,7,8,9] and j%2==0:
            put('maple',mid+polar(a,d*.979),U(1.22,2.26),a,115)
        elif j%4==1:put('buttress',r0,U(.46,1.79),-a,220)
        elif j%4==2:put('banner',mid+polar(a,d*.96),U(.75,1.27),-a,105)
        if j%2:put('meadow',mid+polar(a,d-2.15),1.44,-a,55)
        if j%10==5:put('fall',mid+polar(a,d*1.014),1,pi-a,330,60)
        if j%3==0 and (j not in [0,15,18] or i in [4,8,13]):
            loftp=mid+polar(a,d+U(12,27),-U(4,28))
            if abs(loftp.x)>9:put('loft',loftp,U(.56,1.72),a,440,62)
    if i in [1,2,6,10,11,12,13]:
        for k in [-1,1]:
            p=mid+pt(k*(d+14),-12,-d)
            put('loft',p,1.88)
            put('chain',p+pt(k*22,16.5,0),44,0,260,38)
            put('loft',p+pt(k*44,0,0),1.94)
# Preserve a passable gap around each road and leave sightlines towards the upper court.
def safe(v):
    name,x,y,z,s,*_=v
    if name not in ['keep','belltower','loft','wheel','chain']:return True
    if name=='chain':return True
    for i,j in paths:
        a=at(i);b=at(j);d=b-a;d.y=0;rel=pt(x,0,z)-a;rel.y=0
        if (rel-d*max(0,min(1,rel.dot(d)/d.length_squared))).length<4.9+s*(9 if name=='keep' else 6.3 if name=='belltower' else 3.7 if name=='loft' else .31):return False
    return True
placements[:]=[v for v in placements if safe(v)]
for i in range(44):
    a=T*i/44;p=polar(a,U(305,366),-U(14,56))+pt(0,0,-53)
    put('peak',p,U(.86,2.44),a,780,190)
for i in range(52):
    a=T*i/52
    p=polar(a,U(233,328),-U(8,53))+pt(0,0,-38)
    put('keep' if i%7==1 else 'loft',p,U(1,2.3),a,575,146)
for i,j in paths:
    key='road%d_%d'%(i,j);start(key)
    a=at(i);b=at(j);v=b-a;v.y=0;L=v.length;v.normalize()
    lo=lands[i][3]-.82;hi=L-lands[j][3]+.82
    side=pt(-v.z,0,v.x);ang=atan2(-v.x,-v.z)
    def axis(t):
        return a+v*(lo+(hi-lo)*t)+pt(0,t*(b.y-a.y),0)
    def span(t,u,w,h,y,c,m=0,x=0):
        rr=[]
        for center in [axis(t),axis(u)]:
            rr.append([center+pt(0,y+z*h,0)+side*(x+k*w) for z,k in [(0,-1),(0,1),(-1,1),(-1,-1)]])
        rings(rr,c,m,True,.069)
    N=int((hi-lo)/1.27)
    span(-.025,1.025,4.14,1.69,-.18,slate)
    for l in range(N):
        t=l/N;u=(l+1)/N
        for q in range(-1,2):
            span(t,u-.0004,1.344,.47,.018,scale(stone,U(.83,1.2)),0,q*2.7)
        for k in [-1,1]:
            if l%12<10:span(t,u,.294,.75,U(.32,.43),trim,0,k*3.86)
            if l%4==0:
                p=axis(t)+side*k*3.89
                lathe(p,[(-1,.49),(.86,.34),(.96,.397),(1.07,.3)],stone,0,6)
                shard(p+pt(0,1,0),p+pt(0,1.67,0),.139,fire,2)
    for k in [-1,1]:
        for x in [2.417,2.604,3.49]:span(0,1,.03,.08,.036,gold,1,k*x)
    for k in range(3):
        p=axis((k+.5)/3)
        lathe(p,[(-95,3.8),(-5,2.2),(-.62,4.47)],stone,0,8,.22)
        if k:pointed(p+pt(0,-11,0),axis((k-.5)/3)+pt(0,-11,0),10,1.42,stone)
        for s in (-1,1):
            q=p+side*s*4.04
            put('banner' if k!=1 else 'buttress',q,.86,ang,142)
            if k!=1:put('meadow',p+side*s*2.99,.51,ang,45)
    if j in [3,4,5,7,8,11,12,13,14,15]:put('arch',axis(.785),1.12,ang)
    put(key,o,1,0,700,888)
exec((root/'ruins.py').read_text('utf-8-sig'))
exec((root/'eastern.py').read_text('utf-8-sig'))
for name,data in parts.items():assemble(name,data)
export()
(root/'layout.json').write_text(json.dumps([lands,paths,placements],ensure_ascii=False),encoding='utf-8')
# Linked meshes in an editable master scene.
for name in parts:
    ob=bpy.data.objects[name];ob.hide_render=True;ob.hide_set(True)
for name,x,y,z,s,a,far,rad in placements:
    ob=bpy.data.objects.new(name+'_linked',bpy.data.objects[name].data)
    sc.collection.objects.link(ob);ob.location=trans((x,y,z));ob.rotation_euler[2]=a;ob.scale=(s,)*3
bpy.ops.object.light_add(type='SUN', location=(25,-35,92));bpy.context.object.data.energy=3.25
bpy.context.object.rotation_euler=(.78,-.32,-.46)
bpy.ops.object.camera_add(location=(0,-145,10));cam=bpy.context.object;cam.rotation_euler=(1.68,0,0);cam.data.lens=24;cam.data.clip_end=1800;sc.camera=cam
sc.world=bpy.data.worlds.new('Clouds');sc.world.color=(.18,.26,.37)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        space=area.spaces.active
        space.overlay.show_overlays=False
        space.shading.color_type='VERTEX'
        space.shading.show_cavity=True
        space.clip_end=2500
        space.region_3d.view_perspective='CAMERA'
        space.region_3d.view_camera_zoom=6
cam=sc.camera
cam.location=(67,-169,66)
cam.rotation_euler=(V((0,28,18))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.lens=26;cam.data.clip_end=2200
sc.render.engine='CYCLES';sc.cycles.samples=20

bpy.ops.wm.save_as_mainfile(filepath=str(root/'Kingdom.blend'),compress=True)

