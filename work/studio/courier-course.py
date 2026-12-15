"""Flight post fittings. Run 'blender -b --factory-startup -P work/studio/courier-course.py'.
One game unit is one metre. A ring is authored at unit radius, front face toward +Z.
Optional arguments after -- are --blend-only or --mesh-only.
"""
from pathlib import Path
exec((Path(__file__).parent/'library.py').read_text('utf-8'))
pack='Course'
r.seed(711)

def radial(a):
    return pt(sin(a),cos(a),0)

def arc(lo,hi,radius,width,depth,color,mat=3,n=64):
    # A beveled ornamental band. The eye is usually within a few degrees of the face.
    for i in range(n):
        a,b=radial(lo+(hi-lo)*i/n),radial(lo+(hi-lo)*(i+1)/n)
        p=south*depth
        poly((a*radius+p,b*radius+p,b*(radius+width)+p,a*(radius+width)+p),color,mat)

# Thin metal shows against the sky. The dark underpaint silhouettes the lit inner lip.
start('post_rim')
hoop(o,1.054,.067,ink,3,64)
hoop(o,1.118,.013,gold,1,64)
hoop(o,.995,.018,fire,2,64)
arc(0,T,1.016,.079,.065,indigo)
arc(0,T,1.081,.012,.069,gold,1)
for q in range(4):
    a=q*pi*.5
    arc(a+.047,a+pi*.5-.047,1.016,.016,.07,ember,2,15)
    for j in range(1,8):
        u=radial(a+pi*j/16)
        shard(u*1.035+south*.074,u*1.085+south*.074,.009 if j%2 else .016,gold)
    u=radial(a)
    shard(u*.985+south*.079,u*1.218+south*.079,.085,gold)
    shard(u*1.004+south*.083,u*1.173+south*.083,.067,red,3)
    shard(u*1.038+south*.086,u*1.132+south*.086,.032,fire,2)
for s in (-1,1):
    # Vermilion pennants and the two tiny bells under the arch.
    for j in range(3):
        feather((s*1.08,.06,.03),(s*(1.21+j*.043),.053+j*.091,-.025),
                (s*(1.26+j*.104),.093+j*.162,-.081),.042+j*.007,
                red,gold,up,lacquer,False,6)
    p=pt(s*1.081,-.052,0)
    chainbell(p,.243,.874)
    feather(p-up*.286,p-up*.53-east*.037,p-up*.839+east*.081,.048,
            red,gold,east,lacquer,False,7)

# Gold seal at the centre. The dashed circumference marks the exact bonus radius.
start('post_seal')
for i in range(4):
    a=i*pi*.5
    arc(a+.184,a+1.38,.95,.058,0,pearl,3,10)
    u=radial(a)
    shard(u*.818,u*1.132,.06,fire,2)
hoop(o,.412,.053,bronze,1,20)
hoop(o,.391,.026,fire,2,20)
for i in range(4):
    u=radial(i*pi*.5)
    shard(u*.005+south*.08,u*.602+south*.08,.157,(239,169,60),1)
    shard(u*.01+south*.096,u*.474+south*.096,.095,fire,2)
orb(south*.09,(.132,.132,.16),pearl,2,6,4)

# Glazed feather vanes mark a fast gate. They never narrow its usable opening.
start('post_wind')
for s in (-1,1):
    for j in range(3):
        feather((s*.96,.31+j*.075,.071),(s*(1.21+j*.074),.311+j*.136,.052),
                (s*(1.315+j*.164),.338+j*.23,-.27),.064+j*.008,
                jade,celadon,up,sea,True,6)
    horn((s*.714,.84,.072),(s*.94,.64,.062),(s*1.47,.79,-.28),
         .031,celadon,2,7,4)
    for j in range(2):
        a=pt(s*(.89+j*.175),-.08,.097)
        poly((a,a+east*s*.043,a+up*.079+east*s*.061,a+up*.079+east*s*.018),celadon,2)
for i in range(4):
    a=i*pi*.5
    arc(a+.063,a+pi*.5-.063,.962,.035,.072,celadon,2,14)

# Waxed letter tube with brass end caps, a silk knot and paper visible through the gap.
# This is a skeleton attachment. Units here are relative to the bird's unscaled body.
start('courier_mail')
rod(-east*1.194,east*1.194,.32,pearl,3,13)
for s in (-1,1):
    rod(east*(s*.124),east*(s*.848),.349,lacquer,3,12)
    for x,w,d,c,matid in ((.18,.037,.361,gold,1),(.743,.066,.364,gold,1),
                         (.878,.151,.398,bronze,1),(1.101,.091,.417,gold,1),
                         (1.20,.113,.284,indigo,3),(1.274,.051,.197,fire,2)):
        rod(east*(s*(x-w/2)),east*(s*(x+w/2)),d,c,matid,12)
    for i in range(3):
        a=i*.53
        u=pt(0,sin(a),cos(a))
        shard(u*.356+east*(s*.25),u*.356+east*(s*.656),.045,gold)
    feather(east*(s*.172),pt(s*.646,.03,.612),pt(s*1.041,-.04,1.06),.133,red,gold,east,lacquer,False,6)
rod(-east*.161,east*.161,.354,indigo,3,12)
p=pt(0,.246,.231)
orb(p,(.263,.182,.167),gold,1,10,5)
orb(p+pt(0,.061,.071),(.206,.155,.131),red,3,10,5)
shard(p+pt(0,-.117,.219),p+pt(0,.213,.193),.113,fire,2)

# Suspended receiving lantern. Its opening is 1.05 metres across, with enough
# space for the 0.63 metre letter tube. The slot is also the endpoint of its arc.
start('post_house')
lathe(o,[(-.941,.142),(-.829,.394),(-.741,.66),(-.68,.693),(-.601,.616),
         (.485,.616),(.511,.687),(.57,.759),(.628,.764)],
      [gold,red,gold,indigo,lacquer,bronze,indigo,gold],3,8,phase=pi/8)
lathe(o,[(.61,1.022),(.692,1.084),(.744,.912),(.816,.753),(.99,.492),(1.119,.266)],
      [bronze,gold,indigo,pine,indigo],1,8,phase=pi/8)
for j in range(8):
    v=polar((j+.5)*T/8,1)
    rod(v*.627-up*.623,v*.627+up*.511,.042,gold,1,5)
    horn(up*1.139+v*.238,up*.613+v*.853,up*.862+v*1.26,.064,gold,1,6,4)
    shard(up*.897+v*.719,up*.754+v*1.044,.04,sea,3)
    if j in [0,3,4,7]:chainbell(v*1.044+up*.691,.323,.711)
lathe(o,[(1.04,.209),(1.126,.262),(1.186,.082),(1.293,.122)],[gold,bronze,gold],1,8)
orb(up*1.348,(.141,.154,.141),fire,2,7,5)
spike(up*1.425,up*1.723,.057,gold,1)
for s in (-1,1):
    for j in range(4):
        feather((s*.54,.341-.061*j,.099),(s*(.871+j*.042),-.226+.039*j,-.12),
                (s*(.94+j*.157),-.641+.218*j,-.536),.082,jade,gold,up,sea,False,6)
    box((s*.574,.001,.53),(.074,.931,.118),gold,1)
    box((s*.543,.001,.602),(.016,.961,.026),fire,2)
    for j in range(3):
        box((s*(.15+.109*j),-.372,.585),(.051,.251,.036),ember,2)
    chainbell(pt(s*.461,-.722,.276),.373,.46)
for h,w,d,c,m in [(0,1.161,.417,gold,1),(0,1.073,.32,ink,3)]:
    box((0,h,.622 if m==1 else .656),(w,d,.076),c,m)
box((0,-.161,.751),(1.125,.056,.281),bronze,1)
box((0,-.133,.889),(1.125,.017,.019),fire,2)
box((0,.385,.603),(.694,.331,.083),ink,3)
# The character 信 on the faceplate, assembled as gilded strokes.
for a,b in [((-.087,.122),(-.161,-.018)),((-.12,.051),(-.12,-.125)),
            ((.045,.133),(.064,.109)),((-.048,.079),(.161,.079)),
            ((-.017,.034),(.132,.034)),((-.017,-.013),(.132,-.013)),
            ((-.012,-.052),(.122,-.052)),((-.012,-.052),(-.012,-.136)),
            ((.122,-.052),(.122,-.136)),((-.012,-.124),(.122,-.124))]:
    rod((a[0],a[1]+.385,.648),(b[0],b[1]+.385,.648),.0117,fire,2,4)
chainbell(-up*.917,.484,.227)

for name,data in parts.items():assemble(name,data)
flags=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
if '--blend-only' not in flags:export()

def gallery():
    # Preview transforms are deliberately left unapplied. The two arches share
    # their hoop and seal data, exactly as they do in the game.
    sc.name='飞鸦急递  |  Flight Post'
    sc.unit_settings.system='METRIC'
    def mount(name,dst,p,s,linked='',angle=0):
        ob=bpy.data.objects[name]
        if linked:
            ob=ob.copy()
            ob.name=linked
            dst.objects.link(ob)
        else:transfer(ob,dst)
        ob.location=trans(p)
        ob.scale=(s,)*3
        ob.rotation_euler.z=angle
        ob['game_mesh']=name
        return ob
    ring=place_collection('01  |  铜羽环 · Brass gate')
    wind=place_collection('02  |  青翼环 · Wind gate')
    desk=place_collection('03  |  收信灯 · Receiving post')
    tube=place_collection('04  |  信筒 · Letter tube')
    stamp=place_collection('05  |  金心 · Seal detail')
    stage=place_collection('06  |  摄影棚 · Studio')
    a=(-4.06,.66,0);b=(.05,.66,0)
    active=mount('post_rim',ring,a,1.253)
    mount('post_seal',ring,a,1.253*.49)
    mount('post_rim',wind,b,1.192,'wind_rim_link')
    mount('post_seal',wind,b,1.192*.46,'wind_seal_link')
    mount('post_wind',wind,b,1.192)
    mount('post_house',desk,(4.04,.04,0),1.34,angle=-.25)
    mount('courier_mail',tube,(0,-1.76,.18),1.22,angle=.12)
    mount('post_seal',stamp,(-4.04,-1.74,.12),.714,'seal_detail_link')
    sc.world=bpy.data.worlds.new('Ink Blue')
    sc.world.color=(.034,.067,.093)
    def face(ob,xyz):
        ob.location=trans(xyz)
        ob.rotation_euler=(-ob.location).to_track_quat('-Z','Y').to_euler()
        transfer(ob,stage)
    bpy.ops.object.camera_add()
    camera=bpy.context.object;camera.name='全景 · Fittings'
    face(camera,(.24,1.57,21.21))
    camera.data.type='ORTHO';camera.data.ortho_scale=13.21
    sc.camera=camera
    def light(title,p,size,power,color):
        bpy.ops.object.light_add(type='AREA')
        ob=bpy.context.object;ob.name=title
        face(ob,p);ob.data.size=size;ob.data.energy=power;ob.data.color=color
    light('柔光 · Key',(-3.47,6.1,6.35),6,950,(1,.84,.66))
    light('天光 · Fill',(5.64,.26,6),4.5,643,(.57,.81,1))
    light('边光 · Edge',(0,5.2,-4.67),5.5,1571,(.67,.87,1))
    bpy.ops.object.select_all(action='DESELECT')
    active.select_set(True)
    bpy.context.view_layer.objects.active=active
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type!='VIEW_3D':continue
            v=area.spaces.active
            v.shading.color_type='VERTEX';v.shading.show_cavity=True
            v.shading.background_type='WORLD';v.overlay.show_overlays=False
            v.region_3d.view_perspective='CAMERA';v.region_3d.view_camera_zoom=12
    sc.render.engine='CYCLES';sc.cycles.samples=32;sc.cycles.use_denoising=False
    sc.render.resolution_x=1920;sc.render.resolution_y=1080;sc.render.resolution_percentage=100
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(root/(pack+'.blend')),compress=True)

if '--mesh-only' not in flags:gallery()
