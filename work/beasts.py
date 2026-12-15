"""Articulated beasts. Coordinates use Y up, -Z forward. Every part has a local pivot."""
from pathlib import Path
from math import pi,sin,cos,sqrt
import gzip,struct,json
base=Path(__file__).resolve().parent
parts={};pivots={}
def add(a,b):return tuple(i+j for i,j in zip(a,b))
def sub(a,b):return tuple(i-j for i,j in zip(a,b))
def mul(a,k):return tuple(v*k for v in a)
def interp(a,b,t):return add(mul(a,1-t),mul(b,t))
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def unit(a):return mul(a,1/max(1e-9,sqrt(sum(x*x for x in a))))
def color(n,k=0):return (*bytes.fromhex(n),k)
def tint(c,m):return (*[max(0,min(255,round(v*m))) for v in c[:3]],c[3])
def part(n,p=(0,0,0),parent='body'):
    global faces
    key=skin+'_'+n
    pivots[key]=(p,skin+'_'+parent if parent else '')
    parts[key]=faces=[]
def tri(a,b,c,k):
    if sum(x*x for x in cross(sub(b,a),sub(c,a)))>1e-16:faces.append((a,b,c,k))
def quad(a,b,c,d,k):
    tri(a,b,c,k);tri(c,d,a,k)
def tube(path,r,c,N=8,axis=(1,0,0)):
    old=None;axis=unit(axis)
    if isinstance(r,(float,int)):r=[r]*len(path)
    for i,(p,radius) in enumerate(zip(path,r)):
        tangent=unit(sub(path[min(i+1,len(path)-1)],path[max(i-1,0)]))
        up=cross(tangent,axis)
        if sum(q*q for q in up)<.001:up=cross(tangent,(0,1,0) if abs(tangent[1])<.96 else (1,0,0))
        up=unit(up);axis=unit(cross(up,tangent))
        rx,ry=radius if isinstance(radius,tuple) else (radius,radius)
        ring=[add(p,add(mul(axis,rx*cos(j*2*pi/N)),mul(up,ry*sin(j*2*pi/N)))) for j in range(N)]
        tone=c[max(0,i-1)] if isinstance(c,list) else c
        for j in range(N):
            if i==0:tri(p,ring[j],ring[j-1],tone)
            if i==len(path)-1:tri(p,ring[j-1],ring[j],tone)
            if old:quad(old[j-1],old[j],ring[j],ring[j-1],tone)
        old=ring
def egg(p,r,c,N=10,M=6):
    rx,ry,rz=r
    tube([add(p,(0,ry*cos(pi*j/M),0)) for j in range(M+1)],[(rx*sin(pi*j/M),rz*sin(pi*j/M)) for j in range(M+1)],c,N)
def thorn(a,b,w,c,bend=(0,0,0)):
    tube([a,add(interp(a,b,.41),bend),b],[w,w*.61,0],c,6)
def kite(a,b,c,d,v,t,edge=None):
    for x,y in [(a,b),(b,c),(c,d),(d,a)]:tri(x,y,v,t)
    if edge:tube([a,b,c,d,a],.016,edge,5)
def side(i):
    return lambda x,y,z:(i*x,y,z)
gold=color('e6b870',1);bronze=color('926039',1);ivory=color('e7dcc6',1);bone=color('c9b797');ink=color('111321')
frost=color('8bffff',2);ember=color('ff5916',2);star=color('fff2ae',2);cyan=color('42c4de',1)
def creature(dragon):
    global skin
    skin='wyrm' if dragon else 'hart'
    skinC=color('391626' if dragon else '29435a')
    deep=color('271829' if dragon else '172d43',1)
    armor=color('693140' if dragon else '477689',1)
    mane=color('ad2b2a' if dragon else 'a2d6da')
    ridge=color('da6941' if dragon else 'd5eeed',1)
    lit=ember if dragon else frost
    h=1.57 if dragon else 1.62
    Z=1.09 if dragon else .7
    part('body',(0,h,Z),None)
    tube([(0,.02,-1.07),(0,.1,-.77),(0,.12,-.41),(0,0,.29),(0,-.06,.69),(0,0,1.02),(0,.08,1.41)],[(.27,.42),(.64,.82),(.81,.87),(.66,.65),(.55,.54),(.6,.53),(.24,.24)],skinC,14)
    for j in range(6):
        z=-.77+.357*j;y=.87-.068*j
        thorn((0,y-.14,z),(0,y+(.61 if dragon else .23)-.04*j,z+.39),.175,armor,(0,.04,-.05))
        for i in (-1,1):
            S=side(i);w=.78-.045*j
            kite(S(0,y,z-.29),S(w*.81,y*.61,z-.29),S(w,y*.04,z+.27),S(.16,y,z+.12),S(w*.76,y*.83,z+.012),armor if j%2==0 else deep,bronze)
    for i in (-1,1):
        S=side(i)
        for j in range(5):
            x=.5+j*.06
            thorn(S(x,.44-.13*j,-.72),S(1.11,.9-.225*j,-.1),.215,ridge if j%2==0 else armor)
    # plated bib and hanging heartstone
    for j in range(4):
        y=.63-.226*j
        tube([(-.58,y,-.83),(0,y-.32,-1.085),(.58,y,-.83)],[.028,.074,.028],gold,6)
    kite((0,.52,-1.06),(.26,.06,-1.064),(0,-.53,-1.07),(-.26,.06,-1.064),(0,.05,-1.27),lit,gold)
    # Long neck, throat rings and ruff
    part('neck',(0,.24,-.69))
    neck=[(0,0,0),(0,.37,-.31),(0,.81,-.52),(0,1.03,-.88)] if dragon else [(0,0,0),(0,.44,-.16),(0,.89,-.38),(0,1.15,-.59)]
    tube(neck,[(.61,.67),(.52,.58),(.406,.48),(.31,.35)],skinC,12)
    for j in range(6):
        q=j/6
        p=interp(neck[0],neck[-1],q)
        thorn(add(p,(0,.34,.33)),add(p,(0,.98-q*.37,1-q*.26)),.18,mane)
        for i in [1,-1]:
            S=side(i)
            tip=add(p,S(.86-q*.16,.25 if dragon else -.37,.64))
            kite(add(p,S(.28,.49,-.14)),add(p,S(.51,.17,-.24)),tip,add(p,S(.32,.02,.28)),add(p,S(.6,.23,.19)),[armor,mane,ridge][j%3],gold if j%2==0 else None)
    for j in range(4):
        p=interp(neck[0],neck[-1],.22+j*.165)
        tube([add(p,(-.426,.18,-.29)),add(p,(0,0,-.538)),add(p,(.426,.18,-.29))],[.021,.073,.021],gold if j==1 else ridge)
    part('head',neck[-1],'neck')
    width=.516 if dragon else .365
    snout=1.08 if dragon else .749
    tube([(0,.06,.32),(0,.11,0),(0,.01,-.41),(0,-.105,-snout+.133),(0,-.12,-snout)],[(.29,.32),(width,.49),(width*.86,.314),(width*.68,.225),(width*.54,.134)],deep,12)
    for i in (-1,1):
        S=side(i)
        # temple chevrons, eyes, nose
        a=S(.0,.517,.005);b=S(width*1.03,.27,-.083);c=S(.071,.023,-.84*snout);d=S(0,.36,-.439)
        kite(a,b,c,d,S(width*.67,.426,-.292),armor,gold)
        e=S(width*.81,.099,-.478)
        tube([S(width*1.02,.181,-.294),e,S(.108,.006,-.76*snout)],[.026,.089,.008],lit,8)
        tube([S(.104,.068,-.71*snout),S(width*.94,.23,-.422),S(width*1.61,.504,.112)],[.021,.092,0],gold,7)
        thorn(S(width*.8,.04,-.169),S(1.01,.17,.377),.201,ridge)
        thorn(S(width*.77,-.079,-.227),S(.81,-.41,.244),.187,armor)
        egg(S(width*.441,-.08,-snout),(.054,.042,.036),ink,7,4)
        if dragon:
            # layered swept horns
            for j in range(3):
                path=[S(.269,.33-j*.219,0),S(.603,.65-j*.304,.391),S(.81+.167*j,.77-j*.427,.748),S(1.01+j*.182,1.3-j*.637,1.34-j*.13)]
                tube(path,[.209-j*.023,.146,.083,0],[armor,gold,ivory],8)
            for j in range(5):
                x=.341-j*.02;z=-.31-.156*j
                thorn(S(x,-.208,z),S(x+.02,-.381-(j==3)*.137,z-.047),.057,bone)
            thorn(S(.155,.046,-.91),S(.178,.335,-1.08),.102,ivory)
        else:
            # crown antlers, inlaid with thin luminous veins
            path=[S(.243,.267,0),S(.41,.73,.19),S(.902,.969,.421),S(1.53,1.23,.43),S(1.909,1.706,.253),S(2.19,1.971,.027)]
            tube(path,[.144,.133,.105,.081,.053,0],[bronze,gold,gold,ivory,frost],9)
            tube([add(a,(0,0,-.103+i*.018)) for i,a in enumerate(path[:4])],[.018,.027,.02,.006],frost,6)
            for a,b,c in [(path[1],S(.347,1.389,.24),S(.68,1.949,.33)),(path[2],S(1.117,1.771,.56),S(.938,2.302,.648)),(path[3],S(1.58,1.82,.47),S(1.81,2.286,.347)),(path[3],S(2.273,1.333,.463),S(2.711,1.83,.153)),(path[2],S(1.12,1.288,-.04),S(1.268,1.549,-.6))]:
                tube([a,b,c],[.087,.054,0],[gold,frost],7)
            thorn(S(.343,1.279,.24),S(.149,1.58,.064),.061,ivory)
            tube([path[3],S(1.543,.597,.43)],.009,gold,5)
            tube([S(1.543,.687,.43),S(1.543,.52,.43),S(1.543,.238,.43)],[0,.087,0],frost,5)
            thorn(S(.21,.13,.046),S(1.03,.681,.04),.174,bone)
    kite((0,1.038,.182),(.134,.353,-.477),(0,.014,-snout-.006),(-.134,.353,-.477),(0,.396,-.57),gold,bronze)
    egg((0,.377,-.548),(.079,.142,.06),lit)
    part('jaw',(0,-.189,-.021),'head')
    tube([(0,0,0),(0,-.116,-.264),(0,-.137,-snout+.06),(0,-.102,-snout)],[(width*.68,.193),(width*.781,.169),(width*.592,.11),(width*.455,.047)],armor,10)
    if dragon:
        tube([(0,-.017,-.34),(0,-.027,-.966)],[(.25,.113),(.208,.042)],ember)
        for i in [-1,1]:
            for j in range(4):
                a=(i*.253,-.059,-.415-j*.137);thorn(a,add(a,(i*.056,.166,-.039)),.06,ivory)
    else:
        thorn((0,-.189,-.26),(0,-.676,-.03),.134,mane)

    # Four distinct articulated legs. Hind hocks bend in the opposite direction.
    for i in [-1,1]:
        S=side(i);sign='L' if i<0 else 'R'
        for hind in [False,True]:
            k=('h' if hind else 'f')+sign
            pivot=S((.59 if hind else .699) if dragon else (.432 if hind else .519),.015,.874 if hind else -.593)
            part('leg'+k,pivot)
            elbow=S(.286 if dragon else .054,-.718,-.38 if hind else .225)
            thick=.349 if dragon else .259
            tube([(0,.24,0),(0,0,0),interp((0,0,0),elbow,.62),elbow],[.18,thick*1.32,thick,thick*.55],skinC,10)
            egg((0,.066,0),(thick*1.22,.456,.453),armor,10,6)
            for j in range(2):
                tube([S(thick*.16,.241-j*.159,-.374),S(thick*1.18,.044-j*.174,-.092),S(thick*.33,.153-j*.16,.411)],.038,gold,6)
            part('ank'+k,elbow,'leg'+k)
            foot=S(.05,-h-.015+.718+.15,.38 if hind else -.325)
            mid=S(.05,-.347,.404 if hind else -.039)
            tube([(0,0,0),mid,foot],[thick*.61,thick*.54,thick*.466],deep,8)
            egg((0,-.009,0),(thick*.778,thick*.845,thick*.802),armor)
            thorn(mid,add(mid,(i*.073,.229,.292)),.095,ivory)
            for q in [.31,.56]:
                tube([interp(mid,foot,q),interp(mid,foot,q+.137)],thick*.586,gold,9)
            part('paw'+k,foot,'ank'+k)
            if dragon:
                egg((0,.059,-.105),(.278,.175,.334),armor)
                for x in [-1,0,1]:
                    tube([(x*.137,.08,-.198),(x*.192,.063,-.424),(x*.238,-.134,-.76+abs(x)*.111)],[.16,.107,.0],[deep,ivory],7)
            else:
                for x in [-1,1]:
                    tube([(x*.053,.16,0),(x*.074,.016,-.027),(x*.104,-.132,-.083)],[(.066,.088),(.076,.153),(.095,.21)],deep)
                tube([(0,.136,0),(0,.071,-.017)],.167,gold)
    for j in range(7):
        part('tail'+str(j),(0,.04,1.183) if j==0 else (0,0,.535),'tail'+str(j-1) if j else 'body')
        w=.317-.037*j if dragon else .198-.021*j
        tube([(0,0,-.046),(0,0,.192),(0,0,.602)],[w,w*.947,w*.798],armor if dragon else mane)
        thorn((0,w*.7,.17),(0,.46-.023*j,.635),w*.677,ridge)
        if dragon:
            tube([(0,0,.068),(0,0,.157)],w*1.083,gold)
        for i in [-1,1]:
            S=side(i)
            if not dragon or j>4:
                kite((0,w,.094),S(w+.205,.111,.385),S(.236,.22,1.212),(0,-w,.394),S(.161,.124,.44),ridge if j%2 else armor,lit if j==6 else None)
    if dragon:
        # The web between each pair of fingers has a curved trailing edge and bowed ribs.
        for i in [1,-1]:
            S=side(i);k='L' if i<0 else 'R'
            part('wing'+k,S(.516,.485,-.349))
            wrist=S(1.975,1.337,-.134)
            tube([(0,0,0),S(.947,.465,.43),wrist],[.267,.164,.136],[armor,deep],10)
            thorn(S(.941,.403,.43),S(1.106,.978,.754),.141,gold)
            tube([S(.121,.179,-.101),S(.934,.527,.248),S(1.963,1.379,-.266)],[.049,.023,.035],gold,6)
            A=(0,0,0);B=S(.949,.45,.468);C=wrist;D=S(.136,-.57,1.817)
            quad(A,B,C,D,color('631f38'));tri(A,B,D,color('822b3b'))
            part('fan'+k,wrist,'wing'+k)
            fingers=[S(3.549,1.035,1.16),S(3.074,-.583,1.517),S(2.29,-1.979,1.89),S(.893,-2.667,2.407),S(-.602,-2.35,2.172),sub(D,wrist)]
            for j,f in enumerate(fingers):
                def web(a,b,u,v):
                    p=mul(interp(a,b,v),u);bend=sin(pi*v)
                    return add(p,(i*.094*sin(pi*u),u**2*bend*.388+.259*sin(pi*u),.412*u*bend+.143*sin(pi*u)))
                if j:
                    def get(u,v):return web(fingers[j-1],f,u,v)
                    for y in range(9):
                        for x in range(8):
                            u=y/9;v=x/8
                            col=tint(color('b63944'),.41+.38*sin(v*pi)+.29*u-.134*(y%3==0))
                            quad(get(u,v),get(u+1/9,v),get(u+1/9,v+.125),get(u,v+.125),col)
                    tube([get(1,k/12) for k in range(13)],.016,bronze,5)
                    for v in [.17,.84]:
                        tube([get(k/8,v) for k in range(2,9)],[.014,.019,.022,.016,.011,.009,.001],color('ff6235',1),5)
                tube([web(f,f,k/6,0) for k in range(7)],[.112,.096,.074,.052,.044,.026,.007],deep,7)
                thorn(mul(f,.927),add(f,(i*.17,-.116,0)),.049,ivory)
            egg((0,0,0),(.21,.199,.214),gold)
            thorn((0,.084,0),S(.281,.778,-.39),.142,ivory)
            thorn((0,0,0),S(.49,.471,-.364),.104,bronze)
            egg((0,0,-.169),(.104,.134,.096),ember)
creature(False)
creature(True)
def watcher():
    global skin
    skin='abyss'
    jade=color('258385',1);deep=color('172634',1);sea=color('4eefa8',2);blue=color('24435a',1)
    part('body',(0,2.533,.48),None)
    # Fluted bell, moonstone eyes and an ancient metal carapace.
    tube([(0,-1.18,0),(0,-.79,0),(0,.17,0),(0,.87,0),(0,1.27,0)],[.29,1.04,1.45,1.09,.37],deep,16)
    for j in range(16):
        angle=2*pi*j/16
        def polar(theta,r,y):return (r*cos(theta+angle),y,r*sin(theta+angle))
        kite(polar(0,.23,1.291),polar(.187,1.462,.234),polar(0,1.652,-.778-(j%2)*.36),polar(-.187,1.462,.234),polar(0,1.637,.182),jade if j%2 else blue,gold)
        thorn(polar(0,1.366,.469),polar(0,1.986,.99+(j%2)*.486),.162,bronze,(0,.159,0))
        egg(polar(0,1.637,.105),(.097,.114,.086),sea,6,4)
    for j in range(3):
        tube([(0,1.083+.21*j,0),(0,1.191+.21*j,0)],[.61-.196*j,.55-.196*j],gold)
    for i in [-1,1]:
        S=side(i)
        tube([S(.08,1.18,0),S(.56,1.567,.116),S(1.21,1.918,.264),S(1.328,2.499,.046)],[.226,.162,.118,0],[blue,gold,ivory])
        for j in range(2):
            tube([S(.978,.328,-1.176),S(1.651,.507+j*.548,-.847),S(2.454,.423+j*.95,-.754)],[.245,.141,0],[jade,ivory])
    # Front rim forms a raised prismatic socket. The iris has an independent look rig.
    def oval(x,y,z,angle):return (x*cos(angle),y*sin(angle),z)
    for j in range(3):
        path=[oval(1.069-.09*j,.908-.086*j,-1.53-.081*j,2*pi*v/36) for v in range(37)]
        tube(path,[.127,.052,.043][j],[bronze,gold,sea][j],8)
    egg((0,0,-1.387),(1.029,.907,.438),deep,24,13)
    for j in range(12):
        q=j*pi/6
        thorn(oval(1,.859,-1.51,q),oval(1.542,.992+(.41 if j%3==0 else .174),-1.88,q),.125,gold)
    part('eye',(0,0,-1.256))
    egg((0,0,-.387),(.656,.686,.385),jade,24,13)
    egg((0,0,-.613),(.515,.573,.183),sea,22,12)
    egg((0,0,-.788),(.146,.498,.047),ink,14,8)
    egg((-.122,.211,-.819),(.092,.092,.037),star,8,5)
    part('halo',(0,0,1.16))
    for r in [2.347,2.507]:
        tube([oval(r,r,0,j*pi/48) for j in range(97)],.024,gold,5)
    for j in range(48):
        q=j*pi/24
        r=2.57+(.401 if j%6==0 else .116 if j%3==0 else 0)
        tube([oval(2.296,2.296,0,q),oval(r,r,0,q)],.034 if j%6==0 else .019,sea if j%6==0 else gold,5)
        if j%6==0:
            kite(oval(2.41,2.41,0,q-.052),oval(3.076,3.076,0,q),oval(2.41,2.41,0,q+.052),oval(2.09,2.09,0,q),oval(2.51,2.51,-.16,q),jade,gold)
    # Eight arms have individual pivots and bend at five joints each.
    for i in range(8):
        for j in range(5):
            n='coil'+str(i)
            part(n+str(j),(1.011*cos(pi*i/4),-.682,1.011*sin(pi*i/4)) if not j else (0,-.696,0),n+str(j-1) if j else 'body')
            w=.254-j*.044
            tube([(0,.061,0),(0,-.161,0),(0,-.447,0),(0,-.767,0)],[w,w*1.115,w,w-.038],[deep,jade,blue],9)
            tube([(0,-.132,0),(0,-.19,0)],w*1.141,gold,9)
            for h in range(3):
                egg((0,-.183-.161*h,-w),(.049,.062,.047),sea if h==1 else bone,5,3)
            if j==4:thorn((0,-.471,0),(0,-1.246,-.147),.125,ivory,(.053,0,.033))
watcher()
def export():
    blob=bytearray();desc={}
    for name,f in parts.items():
        desc[name]=[len(f)*3,*pivots[name]]
        for a,b,c,k in f:
            norm=[round(x*127) for x in unit(cross(sub(b,a),sub(c,a)))]
            for p in (a,b,c):blob.extend(struct.pack('<3f3bx4B',*p,*norm,*k))
    h=json.dumps(desc).encode()
    (base/'beasts.gz').write_bytes(gzip.compress(struct.pack('<I',len(h))+h+blob,5,mtime=0))
    print('Beasts:',len(parts),'parts',len(blob)//60,'tris')
export()
def blender_file():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats=[]
    for name in ['Enamel','Metal','Luminous']:
        m=bpy.data.materials.new(name);m.use_nodes=True
        nodes=m.node_tree.nodes;bs=nodes.get('Principled BSDF')
        col=nodes.new('ShaderNodeVertexColor');col.layer_name='Pigment';col.location=(-470,50)
        m.node_tree.links.new(col.outputs[0],bs.inputs['Base Color'])
        if name=='Metal':bs.inputs['Metallic'].default_value=.68;bs.inputs['Roughness'].default_value=.33
        if name=='Luminous':
            m.node_tree.links.new(col.outputs[0],bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=2.6
        mats.append(m)
    objects={}
    def b(v):return (v[0],-v[2],v[1])
    for name,f in parts.items():
        me=bpy.data.meshes.new(name);coords={};indices=[]
        for u,v,w,k in f:indices.append([coords.setdefault(b(t),len(coords)) for t in [u,v,w]])
        me.from_pydata(list(coords),[],indices)
        for m in mats:me.materials.append(m)
        ob=objects[name]=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob)
        color=me.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='CORNER')
        for j,(_,_,_,k) in enumerate(f):
            me.polygons[j].material_index=k[3]
            for i in range(3):color.data[j*3+i].color_srgb=(*[v/255 for v in k[:3]],1)
        p,parent=pivots[name]
        if parent:ob.parent=objects[parent]
        else:p=add(p,(3.5 if name.startswith('wyrm') else -4 if name.startswith('hart') else -10,0,0))
        ob.location=b(p)
    for screen in bpy.data.screens:
        for a in screen.areas:
            if a.type=='VIEW_3D':
                view=a.spaces.active;view.shading.color_type='VERTEX';view.overlay.show_overlays=False
                view.region_3d.view_distance=20;view.region_3d.view_location=(-1.5,0,2)
                from mathutils import Vector
                view.region_3d.view_rotation=Vector((-.17,1,-.18)).to_track_quat('-Z','Y')
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(base/'Bestiary.blend'),compress=True)
try:import bpy
except ImportError:pass
else:blender_file()

