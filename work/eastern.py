"""Art-directed sky bridges, pines and wayside shrines. Called after the main island layout."""
myth=(root/'myth.py').read_text('utf-8-sig')
exec(myth[myth.index('ink=(22,'):myth.index("start('leviathan')")])
r.seed(337)
# Link only the sky sculptures. These keep their own export bundle so they can be edited independently.
with bpy.data.libraries.load(str(root/'Skywhale.blend'),link=False) as (source,target):
    target.objects=['shrineGate','moonShrine','bellRock','leviathan']
for mesh in target.objects:
    mesh.location=(0,0,0)
    sc.collection.objects.link(mesh)
    mesh.hide_set(True);mesh.hide_render=True
def pine():
    # Contoured upper and lower cloud shelves on an old, asymmetric trunk.
    start('inkPine')
    for j in range(7):
        a=j*T/7
        v=polar(a,1.32)
        rod((0,.46,0),v,.241,ink,3,5,.049)
    joints=[(0,0,0),(-.44,1,.04),(-.13,1.48,0),(.66,2.17,.086),(.93,2.72,.01),(.511,3.24,0),(.392,3.88,-.11),(.541,4.495,.16),(-.096,5.121,.067)]
    for i,(a,b) in enumerate(zip(joints,joints[1:])):
        rod(a,b,.336-.034*i,ink,3,7,.302-.034*i)
        rod(V(a)+pt(0,0,.309-.034*i),V(b)+pt(0,0,.27-.034*i),.042,blue,3,4)
    def pad(p,s):
        for h in range(6):
            w=s*(1 if not h else U(.34,.661))
            center=p+polar(h*T/5,.79*s if h else 0,U(-.161,.161)*s)
            height=w*U(.261,.395)
            rows=[]
            for k in range(3):
                rows.append([center+pt(w*m*sin(t*T/9),height*(k-.81)+U(-.141,.119)*height,.762*w*m*cos(t*T/9)) for t,m in enumerate([U(.84,1.15)*[.722,1,.499][k] for j in range(9)])])
            rings(rows,[(23,44,59),(43,89,94),(113,161,146)],3)
            if h%2:
                for j in range(3):
                    a=U(0,T);b=center+polar(a,w*.81,.12*w)
                    poly([b,b+polar(a,w*.477,.029*w),b+pt(0,.185*w,.021)],(126,168,134),3)
    for i,(rootIndex,x,y,z,sz) in enumerate([(2,-3.63,2.112,.159,1.46),(3,3.133,2.84,.291,1.147),(4,1.031,3.027,-1.889,1.333),(5,-1.203,3.281,1.131,1.144),(6,-2.006,4.192,-.41,1.073),(7,1.957,4.972,.05,.999),(8,-.47,5.516,.025,1.49)]):
        p=pt(x,y,z);a=V(joints[rootIndex]);b=a.lerp(p,.44)-pt(0,.463,0);c=a.lerp(p,.81)-pt(0,.477,0)
        rod(a,b,.148,ink,3,6,.124);rod(b,c,.125,ink,3,5,.081);rod(c,p,.081,ink,3,5,.03)
        rod(b,p+pt(-.39,.016,.22),.076,blue,3,5,.025)
        pad(p,sz)
        if i in [0,1,3]:lanternLine(c,.481,.116)
pine()
# Three spans receding into mist, with a covered walk on the upper deck.
start('gallery')
def halfArch(left,r,side):
    for k in range(15):
        def edge(i,h):
            a=pi*i/15
            return pt(left+r+r*cos(a),r*sin(a)+h,side*1.34)
        a,b=edge(k,0),edge(k+1,0)
        poly([a,b,pt(b.x,9.419,b.z),pt(a.x,9.419,a.z)],blue,3)
        poly([a,b,b-pt(0,0,side*2.68),a-pt(0,0,side*2.68)],ink,3)
        rod(a,b,.391,slate if k%2 else stone,0,6)
        rod(a+pt(0,.387,side*.19),b+pt(0,.387,side*.19),.086,bronze,1,4)
for i in range(3):
    for side in (-1,1):halfArch(i*16-24,8,side)
for i in range(4):
    x=i*16-24
    lathe((x,0,0),[(-58,.061),(-14,1.882),(-1.2,1.439),(-.71,1.85),(0,1.969),(.19,1.684),(8.51,1.41),(9.6,2.38)],[blue,stone,ink,bronze,ink,slate,bronze],0,8)
    if i in [0,3]:pagoda((x,9.8,0),2.83,2)
    else:
        lathe((x,9.485,0),[(-.1,1.959),(2.33,1.711),(3.068,1.66)],[verm,ink],3,8)
        eaves((x,9.485,0),3.473,3.02)
    for side in (-1,1):
        lanternLine(pt(x,9.414,2.058*side),3.087,.354)
for y,h,w,c in [(9.43,.386,3.513,ink),(9.781,.262,3.364,verm),(12.57,.151,3.206,honey),(12.824,.402,3.311,blue)]:
    box((0,y,0),(48,h,w),c,3)
for j in range(24):
    for s in [-1,1]:
        x=j*2-24
        box((x,11.218,s*1.183),(.207,2.677,.228),verm,3)
        box((x+1,10.653,s*1.326),(2,.139,.141),verm,3)
        if j%2:lanternLine(pt(x,12.47,s*1.537),.518,.198)
        poly([(x,13,1.656*s),(x+2,13,1.656*s),(x+2,13.942,0),(x,13.942,0)],blue,3)
        rod((x,13.932,0),(x,12.994,1.656*s),.036,ink,3,4)
start('votive')
lathe((0,0,0),[(-.064,.497),(.234,.442),(.347,.249),(1.481,.187),(1.511,.434),(1.623,.422),(1.712,.294),(2.303,.29)],[ink,bronze,verm,ink,honey,ink,fire],3,8)
for j in range(5):
    a=T*j/5
    rod(polar(a,.276,1.68),polar(a,.276,2.346),.042,ink,3,5)
eaves((0,0,0),.695,2.337)
orb((0,2.837,0),(.098,.172,.098),gold,1,6,4)
# Paper cranes. Local forward is negative Z. The skinned tips fold around the white keel.
start('crane')
for s in (-1,1):
    poly([(0,.069,-.268),(.102*s,0,.138),(0,.054,.437),(0,-.083,.081)],bone,3)
    poly([(0,0,-.142),(.206*s,.036,.074),(.049*s,.022,.319)],verm,3)
    poly([(.011*s,.044,-.152),(.498*s,.066,-.035),(.279*s,.098,.163),(.089*s,.08,.153)],bone,3)
    poly([(.279*s,.098,.163),(.498*s,.066,-.035),(.845*s,.16,.089)],ink,3)
rod((0,.011,-.16),(0,.068,-.525),.055,bone,3,5,.031)
orb((0,.068,-.53),(.046,.043,.058),verm,3,6,4)
spike((0,.053,-.547),(0,.046,-.712),.032,ink,3)
def art():
    older=placements[:]
    placements.clear()
    for val in older:
        key,x,y,z,s,yaw,far,extent=val
        if key=='arch' and z>120:
            put('shrineGate',(x,y,z),.87,0,218)
            continue
        if 93<z<132 and 6<x<29:
            if key in ['belltower','wheel','chapel','buttress','loft','banner']:continue
            if key=='maple':x+=8;z+=6;s=.94
        if key=='maple' and z>131 and x>12:x+=4;z+=2;s=.99
        if key in ['wheel','belltower'] and 9<z<60 and x>17:continue
        if key=='loft' and z>74 and 0<x<37:continue
        if key=='maple' and (x<-31 or x<25 and -203<z<105 and int(x+z)%3):
            key='inkPine';s=min(1.732,s*.79)
        if key=='banner' and (x<-30 or (z>70 and abs(x)<6)):
            key='votive';s=1.066
        if key=='loft' and abs(x)<201 and -195<z<68 and int(x*4+z)%3==1:continue
        if key=='arch' and (x>31 or x<-145 or z<-180):key='shrineGate'
        put(key,(x,y,z),s,yaw,far,extent)
    # Use a separate Blender mesh for every distinct type, link the repeated forms.
    for x,y,z,s in [(-31,17,82,.81),(59,18,59,.72),(-84,31,-55,.885),(83,22,-51,1.04),(-165,32,-144,1.34),(185,34,-129,.97),(-45,34,-195,.72),(54,42,-231,1.27)]:
        put('moonShrine',(x,y,z),s,x*.23,287,39)
        for j in range(3):
            a=j*2.15+x
            tx,tz=x+cos(a)*(10+5*j),z+sin(a)*14
            # Clear the paths around the suspended islets and their visible bases.
            dx,dz={(57,45):(-2,5),(-92,-42):(5,-5),(85,-37):(0,-3)}.get((round(tx),round(tz)),(0,0))
            put('bellRock',(tx+dx,y-7+j*4,tz+dz),.621+j*.31,a,218,15)
    for x,y,z,ang,s in [(-28,-1.73,111,-1.39,.791),(38,-3.31,93,1.29,.881),(-78,10,69,.39,1.17),(-172,10,-68,1.37,1.6),(139,6,46,-.27,1.42),(77,4,-81,.09,1.28),(36,17,-135,1.833,1.22),(-193,21,-191,.631,2.94),(125,15,-229,2.32,2.72)]:
        put('gallery',(x,y,z),s,ang,332,s*29)
    for i,j in paths:
        a=at(i);b=at(j);d=b-a;d.y=0;D=d.length;d.normalize();side=pt(-d.z,0,d.x)
        if i in [0,3,6,9,11,12,14] or j in [2,7,12,15]:
            for w in [-1,1]:
                v=a+d*(lands[i][3]+.85)+side*3.613*w;v.y+=(b.y-a.y)*1.67/max(1,D-lands[i][3]-lands[j][3]+1.64)
                put('votive',v,.847,atan2(d.x,d.z),106)
art()

