"""Shared mesh authoring / game export helpers. Run in Blender from archipelago.py or menagerie.py."""
from pathlib import Path
studio = Path(__file__).resolve().parent
src = (studio.parent/'forge.py').read_text('utf-8-sig')
exec(src.split('# articulated characters')[0])
root = studio.parent
exec(src[src.index('def trans('):src.index('for name,data in parts.items():')].replace("root/'scene.bin.gz'","root/(pack+'.gz')"))
from mathutils import Matrix
from math import radians
import mathutils

# All coordinates below are in the game's space. +Y is up. The character faces -Z.
ink=(15,26,43); jade=(26,126,125); sea=(54,192,170); celadon=(99,234,204)
pearl=(246,224,176); lacquer=(201,45,28); russet=(119,35,22); rose=(249,100,138)
dusk=(81,38,92); indigo=(25,48,78); pine=(38,88,71); coal=(18,27,36)
o=pt(0,0,0); up=pt(0,1,0); east=pt(1,0,0); south=pt(0,0,1)

def curve(A,B,C,t):
    return (1-t)**2*V(A)+2*t*(1-t)*V(B)+t*t*V(C)

def horn(A,B,C,s,col,m=1,n=8,q=6,taper=.02):
    """Bent tapered section with parallel cross sections and a banded enamel surface."""
    rows=[]
    for j in range(n+1):
        t=j/n; p=curve(A,B,C,t); tangent=(curve(A,B,C,t+.01)-p).normalized()
        u=tangent.cross(south if abs(tangent.z)<.8 else up).normalized()
        w=tangent.cross(u)
        rad=s*((1-t)**.86+taper*t)
        rows.append([p+(u*cos(a*T/q)+w*sin(a*T/q))*rad for a in range(q)])
    rings(rows,col,m,True,.038)

def feather(A,B,C,width,base,tip,axis=east,mid=None,trim=False,n=7):
    """A folded blade of silk, feather or petal. Set a vein for close-up details."""
    p,q,c=V(A),V(B),V(C)
    def frame(t):
        center=curve(p,q,c,t)
        v=(curve(p,q,c,t+.005)-center).normalized()
        u=V(axis).normalized()
        normal=v.cross(u).normalized()
        taper=.045+.955*max(0,sin(pi*t**1.23))**.72
        return center-u*width*taper,center+normal*.24*width*taper,center+u*width*taper
    a,h,b=frame(0)
    for j in range(n):
        A,H,B=frame((j+1)/n)
        k=j/n;col=tip if j==n-1 or (j==n-2 and not trim) else (mid if mid and k>.34 else base)
        matid=1 if col in (gold,bronze,silver) else (2 if col in (fire,frost,celadon,ember) else 3)
        poly((a,h,H,A),col,matid);poly((b,h,H,B),scale(col,.84),matid)
        if trim:
            poly((b,b.lerp(h,.1),B.lerp(H,.1),B),gold,1)
            if j<n-2:rod(h,H,width*.025,gold,1,4)
        a,h,b=A,H,B

def chainbell(p,s,rope=.53):
    a=V(p); b=a-up*rope*s
    rod(a,b,.015*s,bronze,1,4)
    lathe(b,[(0,.066*s),(-s*.09,s*.15),(-s*.26,s*.2),(-s*.28,s*.215)], [gold,bronze,gold],1,7)
    orb(b-up*.296*s,(.065*s,)*3,fire,2,6,3)
    rod(b-up*.32*s,b-up*.63*s,.022*s,red,3,4,.049*s)

def seal(p,r,c=fire):
    x,y,z=p
    for f,w,k,matid in [(1,.048,gold,1),(.84,.018,c,2),(.7,.024,gold,1)]:hoop(p,r*f,r*w,k,matid,32)
    for j in range(8):
        a=j*T/8
        u=pt(cos(a),sin(a),0)
        shard(V(p)+u*.28*r,V(p)+u*(1.15 if j%2==0 else .86)*r,.085*r,gold)
    shard(V(p)-up*.5*r,V(p)+up*.5*r,.185*r,c,2)

def place_collection(name):
    col=bpy.data.collections.new(name)
    sc.collection.children.link(col)
    return col

def transfer(ob,dst):
    for c in list(ob.users_collection):c.objects.unlink(ob)
    dst.objects.link(ob)

def finish(pack,center,bounds):
    sc.world=bpy.data.worlds.new('Indigo');sc.world.color=(.193,.235,.298)
    bpy.ops.object.light_add(type='SUN',location=(0,3,15));sun=bpy.context.object;sun.rotation_euler=(.65,.37,-.58);sun.data.energy=3.4
    bpy.ops.object.camera_add(location=trans(V(center)+pt(.15,.45,-1.2)*bounds))
    cam=bpy.context.object;cam.rotation_euler=(V(trans(center))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.lens=36;cam.data.clip_end=2200;sc.camera=cam
    if bpy.context.screen:
        for area in bpy.context.screen.areas:
            if area.type=='VIEW_3D':
                a=area.spaces.active;a.shading.color_type='VERTEX';a.shading.show_cavity=True
                a.overlay.show_overlays=False;a.region_3d.view_perspective='CAMERA';a.clip_end=2200
    sc.render.engine='CYCLES';sc.cycles.samples=12
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(root/(pack+'.blend')),compress=True)
