"""Sculpture library, Y up in the game. Build in an independent Blender scene.
Used by Blender Bridge or by: blender -b --factory-startup --python work/myth.py
"""
import bpy, math, random, json, gzip, struct
from pathlib import Path
from math import sin,cos,pi,sqrt,atan2,exp
from mathutils import Vector as V
root=Path(__file__).resolve().parent
src=(root/'forge.py').read_text('utf-8-sig')
sc=bpy.data.scenes.new('墨海 · 驮月鲸')
exec(src[src.index('r=random.Random'):src.index('# articulated characters')])
exec(src[src.index('def trans('):src.index('def export():')])
ink=(22,33,53);blue=(30,61,80);cel=(72,130,147);aqua=(129,182,179)
silk=(245,218,164);bone=(238,230,200);verm=(222,45,26);dark=(84,27,36)
honey=(251,175,47);cloud=(247,233,191)
def eaves(c,d,h,L=1):
    # Swept corners, narrow ivory fascia, soot-dark pan tiles, finials.
    def corner(j,t):
        return V(c)+pt(d*sin(j*pi/4+pi/8),h+t,d*cos(j*pi/4+pi/8))
    for k in range(8):
        def panel(j,f):
            w=.96+f*.136
            p=corner(j,0).lerp(corner(j+1,0),f)-V(c)
            return V(c)+pt(p.x,h+.157*d*abs(2*f-1)**3,p.z)
        for i in range(5):
            a,b=panel(k,i/5),panel(k,(i+1)/5)
            def layers(q):
                rel=q-V(c)-pt(0,h,0)
                return [q-pt(0,.071*d,0),q,V(c)+rel*.541+pt(0,h+.156*d,0),V(c)+pt(0,h+d*.631,0)]
            A,B=layers(a),layers(b)
            for n,col in enumerate([honey,ink,blue if k%3 else slate]):
                poly([A[n],B[n],B[n+1],A[n+1]],col,1 if n==0 else 3)
            if i in (0,2,4):line(A[1:],d*.012,bronze if i==0 else slate,1,4)
        if L:spike(panel(k,0),panel(k,0)+pt(0,d*.211,0),.023*d,honey)
def pagoda(c,d,tiers):
    for i in range(tiers):
        w=(1-.105*i)*d
        y=i*d*.706
        p=V(c)+pt(0,y,0)
        lathe(p,[(-.235*d,.507*w),(.11*d,.517*w),(.14*d,.565*w),(.55*d,.526*w),(.614*d,.633*w)],[ink,bronze,verm,ink],3,8)
        for j in range(8):
            a=j*T/8
            v=p+polar(a,w*.511)
            rod(v+pt(0,d*.067,0),v+pt(0,d*.61,0),.048*d,ink,3,5)
            q=p+polar(a+.395,w*.51,d*.35)
            z=polar(a+.395+pi/2,w*.105)
            poly([q-z-pt(0,d*.14,0),q+z-pt(0,d*.14,0),q+z+pt(0,d*.14,0),q-z+pt(0,d*.14,0)],fire,2)
        eaves(p,w,.62*d,i==tiers-1)
    p=V(c)+pt(0,d*(.71*tiers+.292),0)
    spike(p,p+pt(0,1.23*d,0),.086*d,gold)
    for j in range(4):orb(p+pt(0,(.167+j*.139)*d,0),(.107*d-.015*d*j,.061*d,.107*d-.015*d*j),gold,1,6,3)
def lanternLine(p,h,rad=.136):
    b=V(p)-pt(0,h,0)
    rod(p,b,.016,gold,1,4)
    lathe(b,[(-rad*1.81,.018),(-rad*.79,rad*.63),(0,rad),(rad*.86,rad*.64),(rad,.029)],[verm,fire,honey,bronze],2,8)
    spike(b-pt(0,rad,0),b-pt(0,4*rad,0),rad*.11,verm)
start('leviathan')
# The broad brow narrows to a lifted caudal peduncle. Individual belly pleats
# taper out where the torso meets the flukes.
profile=[(-11.9,.19,.18,.48),(-11.63,1.14,.74,.419),(-10.98,2.24,1.34,.258),
 (-9.85,3.02,2.125,.066),(-8.04,3.63,2.69,-.19),(-5.66,3.94,3.14,-.31),(-2.67,3.67,3.21,-.23),
 (.19,3.29,2.99,-.09),(2.48,2.68,2.52,.025),(5.31,1.99,1.916,.128),
 (7.9,1.38,1.295,.39),(10.22,.837,.91,1.04),(12.48,.57,.512,2.065),(13.82,.392,.335,2.71)]
def skin(n,t,off=0):
    a=min(len(profile)-2,int(n));q=n-a
    x,w,h,y=[i*(1-q)+j*q for i,j in zip(profile[a],profile[a+1])]
    return pt(x,y+(h+off)*sin(t),(.02+w+off)*cos(t))
for i in range(13):
    for j in range(32):
        a=j*T/32;b=a+T/32
        col=(silk if j%2 else bone) if 17<=j<=30 and i<10 else ink if j in (0,15,16,31) else cel if 4<=j<=11 else blue
        poly([skin(i,a),skin(i+1,a),skin(i+1,b),skin(i,b)],col,3)
for i in (0,13):poly([skin(i,j*T/32) for j in range(32)],ink,3)
for side in [1,-1]:
    def p(n,a,h=.043):return skin(n,a if side==1 else pi-a,h)
    for k in range(6):
        line([p(j,-.213-.219*k) for j in range(1,10)],.025,blue,3,4)
    for k in (0,1):
        line([p(j,-.163-.055*k+.021*sin(j)) for j in range(13)],.055 if not k else .027,honey if k else ink,1,5)
    for k in (5.86,6.15,8.92):
        line([p(k,(j-3)*pi/22,.083) for j in range(15)],.068,gold,1,5)
    for j in range(11):
        n=5.082+.553*j;a=.311+.13*sin(j*2.14)
        poly([p(n-.097,a),p(n,a-.101),p(n+.097,a),p(n,a+.101)],bone if j%3 else verm,3)
    eye=p(4.37,.051,.05)
    orb(eye,(.833,.478,.198),ink,3,16,6)
    orb(eye+pt(-.138,0,side*.166),(.411,.312,.119),honey,2,12,7)
    orb(eye+pt(-.266,0,side*.265),(.146,.234,.062),ink,3,9,4)
    line([p(3.51,.015,.081),p(4.22,.233,.086),p(4.84,.249,.091),p(5.26,.36,.074)],.058,silk,1,5)
    for i in range(4):
        a=p(2.85+i*.47,.537,.054)
        b=a+pt(1.71+.224*i,1.27+.373*i,side*(.584+.51*i))
        c=a.lerp(b,.55)+pt(-.22,-.394,0)
        rod(a,c,.236,silk,3,6,.152);rod(c,b,.156,gold,1,6,.007)
    for j in range(4):
        path=[]
        for k in range(34):
            t=k/33
            a=pt(-8.4+18.9*t,-1.-1.51*sin(t*pi)-.744*j+.354*sin(12*t+2*j),side*(2.53+.423*j+2.49*sin(t*pi)))
            path.append(a)
        for k in range(33):
            dy1=pt(0,(1-k/33)*.118+.015,0);dy2=dy1*.93
            poly([path[k],path[k]+dy1,path[k+1]+dy2,path[k+1]],verm if j%2==0 else gold,3)
    for j in (0,1,2,3):lanternLine(p(5.85+j*.94,-.815),3.25-abs(2-j)*.67,.205)
    # Broad swept pectorals and a deeply forked whale tail, sculpted on both sides.
    for fin in (True,False):
        data=[(-4.6,-.83,2.33,1.41),(-3.21,-1.16,4.22,1.62),(-.94,-1.96,6.05,1.32),(2.31,-3.806,8.106,.79),(5.27,-4.213,9.122,.033)] if fin else [(12.5,2.2,0,.886),(13.57,2.875,1.21,1.411),(14.26,3.62,3.21,1.041),(15.13,4.91,4.83,.536),(16.31,6.93,6.01,.027)]
        arr=[]
        for a,b,z,w in data:
            arr.append([pt(a+w*cos(q*pi/5),b+.274*w*sin(q*pi/5),z*side) for q in range(10)])
        for a,b in zip(arr,arr[1:]):
            for j in range(10):
                k=(j+1)%10
                poly([a[j],a[k],b[k],b[j]],(ink,blue,blue,cel,gold,ink,silk,bone,silk,ink)[j],3)
        for k in [1,4,7]:line([v[k] for v in arr],.034,honey if k==4 else ink,3,4)
    for j in range(4):
        v=p(7.46+j*.5,.946)
        spike(v,v+pt(1.27,1.25-.218*j,side*.49),.326,blue,3)
# The saddle is a full village with a strung bridge between the bell towers.
lathe((-2,2.246,0),[(-.17,5.612,2.91),(.472,5.256,2.51),(.57,5.473,2.652),(.685,5.462,2.65)],[ink,verm,gold],1,16)
for x,z,d,count in [(-2.14,.35,2.421,4),(-5.47,0,1.35,2),(.99,-.58,1.46,3),(-.32,1.48,.75,1),(-4.21,-1.38,.93,1)]:
    pagoda((x,2.91,z),d,count)
for z in [-1,1]:
    for j in range(11):
        v=pt(j*.832-6.29,2.981,z*(2.153-.04*(j-5)**2))
        rod(v-pt(0,.14,0),v+pt(0,.43,0),.07,verm,3,5)
        if j>0:rod(prev+pt(0,.32,0),v+pt(0,.32,0),.037,gold,1,4)
        prev=v
for j in range(5):
    x=-7.31+j*2.712;y=3.32+sin(pi*j*.25)*1.51
    rod((x,1.52,0),(x,y+1,0),.055,ink,3,6)
    for k in range(12):
        def cloth(q,d):
            t=q/12
            return pt(x+2.24*t,y+.57+.27*sin(t*7+j)-.32*t-d*(.626-t**3*.5),.284*cos(q*.5))
        poly([cloth(k,0),cloth(k+1,0),cloth(k+1,1),cloth(k,1)],verm,3)
start('moonShrine')
lathe((0,0,0),[(-39,.052),(-24,2.581),(-12,4.108),(-9,4.722),(-8.41,5.28),(-.789,5.097),(-.16,5.93),(0,6.117)],[stone,blue,slate,honey,ink,bronze,verm],3,10)
for j in range(10):
    a=T*j/10;v=polar(a,4.91,-.398)
    rod(v-pt(0,8.611,0),v,.265,verm,3,6)
    lanternLine(v+polar(a,.96),U(1.88,7.815),.397)
    if j%2:
        pagoda(v+pt(0,.414,0),1.532,2)
        line([v,polar(a+pi/10,6.19,-1.74),polar(a+pi/5,5,-.57)],.069,honey,3)
pagoda((0,0,0),4.88,5)
start('shrineGate')
for s in (-1,1):
    p=pt(s*4.087,0,0)
    lathe(p,[(-.24,.846),(.52,.84),(.76,.665),(.832,.62),(5.398,.426),(5.714,.58),(6.51,.434),(7.293,.4)],[ink,honey,ink,verm,ink,verm,bronze],3,10)
    for j in range(4):
        lathe(p,[(1.121+j*.1,.631),(1.162+j*.1,.631)],bronze,1,10)
    for j in range(2):
        lanternLine(pt(s*(3.124+j*1.77),6.016,.712),1.241+j*.571,.232)
    line([p+pt(0,4.69,0),p+pt(-s*.59,5.452,0),p+pt(-s*1.291,5.776,0)],.135,honey,3,6)
for y,w,c in [(5.93,.29,verm),(6.803,.36,ink),(6.611,.081,honey)]:
    box((0,y,0),(10.892,w,.562),c,3)
for k in range(40):
    def roof(i,j,q):
        u=i/20-1
        return pt(u*6.155,6.969+u**6*.9+.831*(1-abs(j))**3+q,j*.891)
    for j in [-1,1]:
        poly([roof(k,0,0),roof(k,j,0),roof(k+1,j,0),roof(k+1,0,0)],blue,3)
        poly([roof(k,j,0),roof(k,j,-.132),roof(k+1,j,-.132),roof(k+1,j,0)],honey,1)
        rod(roof(k,j,0),roof(k,0,0),.058,ink,3,5)
    if k%4==0:
        lanternLine(roof(k,1,0),.467,.132)
hoop((0,6.481,.729),.791,.097,gold,1,36)
shard((0,5.33,.817),(0,7.869,.817),.39,fire,2)
start('bellRock')
for j in range(8):
    p=polar(T*j/8,U(.14,2.86),0)
    lathe(p,[(-U(21,45),.05),(-5,1.72),(-2.02,1.957),(U(-.56,1.23),1.727)],[slate,blue,stone],3,6,.148)
pagoda((0,.791,0),3.115,2)
for s in (-1,1):lanternLine((s*3.256,0,0),3.83,.399)
# Model library. Local mesh vertices remain at their pivots for game export.
offsets={'leviathan':(0,0,0),'moonShrine':(-24,-2,-9),'shrineGate':(3,-13,-5),'bellRock':(22,-6,-2)}
for key,data in parts.items():
    ob=assemble(key,data);ob.location=trans(offsets[key])
    ob['source']='Ashen Moon / ink edition';ob['unit_scale']=1.0
    ob.data.validate()
    ob.data.calc_loop_triangles()
    print(key,'triangles',len(ob.data.loop_triangles))
cam=bpy.data.objects.new('墨海 · 全景',bpy.data.cameras.new('Ink Lens'))
sc.collection.objects.link(cam);cam.location=trans((4,14,59));cam.rotation_euler=(V(trans((-3,2,0)))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO';cam.data.ortho_scale=65;sc.camera=cam
sc.render.engine='BLENDER_WORKBENCH'
sc.display.shading.color_type='VERTEX'
sc.display.shading.light='STUDIO'
sc.display.shading.show_object_outline=True
sc.display.shading.show_cavity=True
sc.world=bpy.data.worlds.new('宣纸');sc.world.color=(.94,.81,.59)
sc.render.resolution_x=1600;sc.render.resolution_y=1000
if 'MYTH_DEST' not in globals():MYTH_DEST=str(root/'Skywhale.blend')
bpy.data.libraries.write(str(MYTH_DEST),{sc},fake_user=True,compress=True)
print('Sculpture archive complete:',len(sc.objects),Path(MYTH_DEST).stat().st_size)

