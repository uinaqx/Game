"""A second, light Blender scene for checking the game layout without perspective."""
import math

import bpy

PAPER = 'EFE3C4'
HALO = 'F9EDCE'
INK = '222F38'
HONEY = 'AB7141'
FAINT = 'D5BE94'
GRID = 'E1D0AD'
CINNABAR = 'AC3024'
TINTS = ('964334','216562','314F73')
PALE = ('E5C8A2','BDD2BD','B8CACE')
TAU = math.tau


def linear(code):
    def srgb(x):
        return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
    return tuple(srgb(int(code[j:j+2],16)/255.) for j in (0,2,4))


def build_chart(name,layout,root):
    lands,routes,_=layout
    scene=bpy.data.scenes.new(name)
    scene.world=bpy.data.worlds.new('海图纸底')
    scene.world.color=linear(PAPER)
    scene.view_settings.view_transform='Standard'
    scene.unit_settings.system='METRIC'
    scene.render.engine='BLENDER_WORKBENCH'
    scene.render.resolution_x=2600;scene.render.resolution_y=1850
    scene.render.resolution_percentage=100
    scene.display.render_aa='8'
    shade=scene.display.shading
    shade.light='FLAT'
    shade.color_type='MATERIAL'
    shade.show_shadows=shade.show_object_outline=shade.show_cavity=False
    shade.show_specular_highlight=False
    scene['purpose']='同一套岛心坐标的垂直投影，路线不表示当前存档已解锁。'
    # The chart's colour is applied to the Workbench material, which also
    # survives when a user changes the viewport from vertex to material mode.
    materials={}
    def pigment(tint):
        if tint not in materials:
            m=bpy.data.materials.new('舆图 · '+tint)
            m.diffuse_color=(*linear(tint),1)
            materials[tint]=m
        return materials[tint]
    def collection(title,tag):
        col=bpy.data.collections.new(title)
        col.color_tag=tag
        scene.collection.children.link(col)
        return col
    paper=collection('图纸 · 比例与方位','COLOR_03')
    bridges=collection('图纸 · 桥路中心线','COLOR_02')
    regions=[collection('图纸 · '+place,'COLOR_0'+tag) for place,tag in zip(
        ['沉钟王国','沉鲸列岛','索海旧城'],['1','4','5'])]
    camera_data=bpy.data.cameras.new('图纸 · 垂直俯视')
    camera_data.type='ORTHO'
    camera_data.ortho_scale=1300
    camera_data.clip_start=.1
    camera_data.clip_end=2000
    camera_data.passepartout_alpha=1
    camera=scene.camera=bpy.data.objects.new(camera_data.name,camera_data)
    paper.objects.link(camera)
    camera.location=(286,-78,800)

    def font(key):
        result=bpy.data.fonts.load(str(root/'work/fonts'/(key+'.woff2')))
        result.pack()
        result.name='图纸 · '+key
        return result
    brush=font('Brush');song=font('SansBold')
    def line_text(col,label,x,y,size,tint=INK,face=song,spacing=1.,z=7):
        curve=bpy.data.curves.new('题字 · '+label,'FONT')
        curve.font=face
        curve.body=label
        curve.size=size
        curve.space_character=spacing
        curve.align_x='CENTER';curve.align_y='CENTER'
        curve.resolution_u=2
        curve.materials.append(pigment(tint))
        obj=bpy.data.objects.new(curve.name,curve)
        col.objects.link(obj)
        obj.location=(x,y,z)
        return obj

    class Print:
        """Independent polygons at several heights, no coplanar seams."""
        def __init__(self):
            self.v=[];self.f=[];self.c=[]
        def shape(self,points,color,z):
            n=len(self.v)
            self.v.extend((x,y,z) for x,y in points)
            self.f.append(tuple(range(n,len(self.v))));self.c.append(color)
        def rect(self,x,y,w,h,color,z):
            self.shape([(x-w/2,y-h/2),(x+w/2,y-h/2),(x+w/2,y+h/2),(x-w/2,y+h/2)],color,z)
        def circle(self,x,y,r,color,z,n=72):
            self.shape([(x+r*math.cos(j*TAU/n),y+r*math.sin(j*TAU/n)) for j in range(n)],color,z)
        def stroke(self,x0,y0,x1,y1,w,color,z):
            length=math.hypot(x0-x1,y0-y1)
            u=w*(y0-y1)/(length*2);v=w*(x1-x0)/(length*2)
            self.shape([(x0-u,y0-v),(x1-u,y1-v),(x1+u,y1+v),(x0+u,y0+v)],color,z)
        def arc(self,x,y,r,w,color,z,a=0,sweep=TAU,n=64):
            for j in range(n):
                a0=a+j*sweep/n;a1=a+(j+1)*sweep/n
                self.shape([(x+u*math.cos(v),y+u*math.sin(v)) for u,v in
                    [(r,a0),(r+w,a0),(r+w,a1),(r,a1)]],color,z)
        def publish(self,col,key,x=0,y=0):
            me=bpy.data.meshes.new(key)
            me.from_pydata(self.v,[],self.f)
            choices=list(dict.fromkeys(self.c))
            for color in choices:me.materials.append(pigment(color))
            me.polygons.foreach_set('material_index',[choices.index(c) for c in self.c])
            me.update()
            obj=bpy.data.objects.new(key,me)
            col.objects.link(obj)
            obj.location=(x,y,0)
            return obj

    # Nominal 50 m grid, true plan coordinates and a shallow relief border.
    base=Print()
    base.rect(286,-78,1320,950,PAPER,-12)
    for x in range(-300,901,50):
        base.rect(x,-85,.4,846,GRID,-11)
    for y in range(-500,351,50):
        base.rect(286,y,1258,.4,GRID,-11)
    for x in range(-300,901,100):
        for y in range(-500,301,100):
            base.rect(x,y,4,.45,FAINT,-10)
            base.rect(x,y,.45,4,FAINT,-10)
    # Distant ink dunes echo the far islands, confined to unoccupied chart margins.
    for x,y,scale in [(-231,-291,.69),(639,254,1.1),(327,-433,.86),(791,-319,.73)]:
        for j in range(7):
            last=None
            for k in range(65):
                a=k/64*math.pi
                p=(x+scale*(k-32)*3.9,y+scale*(j*3.9+math.sin(a)**1.7*(5.1*math.sin(8*a)+7.4*math.sin(5*a))))
                if last:base.stroke(*last,*p,.68,'D5BF96',-9)
                last=p
    for inset,weight,tint in [(13,2.1,HONEY),(18,.64,HONEY)]:
        dx,dy=650-inset,462.5-inset
        for s in (-1,1):
            base.rect(286,-78+s*dy,2*dx,weight,tint,-7)
            base.rect(286+s*dx,-78,weight,2*dy,tint,-7)
    for sx in (-1,1):
        for sy in (-1,1):
            x=286+sx*632;y=-78+sy*444.5
            for k in (8,17,26):
                base.rect(x-sx*k,y-sy*k/2,1.25,k,HONEY,-6)
                base.rect(x-sx*k/2,y-sy*k,k,1.25,HONEY,-6)
    base.publish(paper,'图纸 · 纸地与五十米方格')

    for a,b in routes:
        x0,y0=lands[a][0],-lands[a][2]
        x1,y1=lands[b][0],-lands[b][2]
        v=Print()
        line=TINTS[a//16] if a//16==b//16 else HONEY
        v.stroke(x0,y0,x1,y1,5.3,line,-5)
        v.stroke(x0,y0,x1,y1,2.9,HALO,-4)
        v.stroke(x0,y0,x1,y1,.82,line,-3)
        obj=v.publish(bridges,f'舆图 · 桥 {a:02d}－{b:02d}')
        obj['atlas_route']=[a,b]
    for i,(x,alt,z,r,title,_,kind,_) in enumerate(lands):
        y=-z;g=i//16
        color=TINTS[g]
        col=regions[g]
        stamp=Print()
        stamp.circle(0,0,r,PALE[g],-.7)
        stamp.arc(0,0,r-.9,.9,color,-.4)
        stamp.circle(0,0,11.7,color,.3)
        stamp.arc(0,0,10.1,.45,HALO,.8)
        if i==0:
            stamp.arc(0,0,12.5,1.86,HONEY,.6)
        for k in range(4):
            a=math.pi*k/2
            stamp.stroke(math.cos(a)*(r-1),math.sin(a)*(r-1),math.cos(a)*(r+1.1),math.sin(a)*(r+1.1),.75,color,1.2)
        label_width=11.8*len(title)+10
        stamp.rect(0,-r-6.8,label_width,15.2,PAPER,1.8)
        obj=stamp.publish(col,f'舆图 · 岛 {i:02d} · {title}',x,y)
        obj['atlas_index']=i
        obj['altitude_m']=alt
        obj['radius_m']=r
        number=line_text(col,f'{i:02d}',0,0,12,HALO,song,.96)
        number.parent=obj
        label=line_text(col,title,0,-r-6.4,11.7,INK,song)
        label.parent=obj

    line_text(paper,'墨海舆图',-202,302,51,INK,brush,1.2)
    badge=Print()
    badge.rect(-80,301,24,44,CINNABAR,1)
    badge.rect(-80,301,20.8,40,HALO,1.1)
    badge.rect(-80,301,19.6,38.8,CINNABAR,1.3)
    badge.publish(paper,'烬月 · 朱印')
    line_text(paper,'烬',-80,311,17,HALO,brush)
    line_text(paper,'月',-80,292,17,HALO,brush)
    line_text(paper,'48  座 岛 屿   ·   65  座 桥 梁',-193,259,11.8,HONEY,song)
    for i,(title,x,y) in enumerate([('沉钟王国',-237,136),('沉鲸列岛',-197,-342),('索海旧城',607,164)]):
        c=TINTS[i]
        line_text(paper,title,x,y,24.6,c,brush,1.35)
        rules=Print()
        for sign in (-1,1):
            rules.rect(x+sign*74,y,22,1,c,-1.3)
            rules.circle(x+sign*58,y,1.9,c,-1.2,4)
        rules.publish(paper,'海域 · '+title)
    # Cardinal points in the same axis convention as chart.js.
    x,y=814,239
    rose=Print()
    rose.arc(x,y,39,1,HONEY,1)
    rose.arc(x,y,34,.8,HONEY,1)
    for n in range(32):
        a=math.pi*n/16
        reach=39 if n%4 else 47
        rose.stroke(x+math.cos(a)*34,y+math.sin(a)*34,x+math.cos(a)*reach,y+math.sin(a)*reach,.76,HONEY,1.2)
    for k in range(8):
        a=math.pi*k/4
        r=42 if not k%2 else 26
        def point(u,v):
            return (x+u*math.cos(a)-v*math.sin(a),y+u*math.sin(a)+v*math.cos(a))
        w=7 if not k%2 else 3
        rose.shape([point(0,0),point(r,0),point(8,w)],CINNABAR if k==2 else INK,1.3)
        rose.shape([point(0,0),point(8,-w),point(r,0)],HONEY,1.4)
    rose.circle(x,y,5,HALO,1.5)
    rose.circle(x,y,3,CINNABAR,1.6)
    rose.publish(paper,'方位 · 北上')
    for letter,dx,dy in [('北',0,58),('东',58,0),('南',0,-58),('西',-58,0)]:
        line_text(paper,letter,x+dx,y+dy,16,INK,brush)
    x,y=736,-453
    # Two true 50 m divisions. The gold and ink bars are each 25 metres.
    ruler=Print()
    for k in range(4):
        ruler.rect(x+k*25+12.5,y,25,4.5,INK if k%2==0 else HONEY,1)
    for k in range(3):
        ruler.rect(x+k*50,y+1,.72,10,INK,1.1)
        line_text(paper,['0','50','100 米'][k],x+50*k,y-11,9.6)
    ruler.publish(paper,'比例尺 · 百米')
    line_text(paper,'每格 50 米',786,-433,11,HONEY,song,1.3)
    line_text(paper,'岛心定位  ·  编号从 00 起',453,-483,10.7,HONEY,song,1.1)

    # Blender's solid view follows the workspace's vertex-colour mode when
    # switching scenes. Font objects then appear white, even with a material.
    # Keep editable, packed text in its own collection for F12 and give the
    # viewport triangulated colour copies. The paper shares both colour modes.
    lettering=collection('图纸 · 题字原稿 · 渲染用','COLOR_06')
    preview=collection('图纸 · 题字轮廓 · 视图用','COLOR_08')
    preview.hide_render=True
    layer=scene.view_layers[0]
    layer.update()
    with bpy.context.temp_override(scene=scene,view_layer=layer):
        deps=bpy.context.evaluated_depsgraph_get()
        for obj in list(scene.objects):
            if obj.type!='FONT':continue
            me=bpy.data.meshes.new_from_object(obj.evaluated_get(deps),depsgraph=deps)
            me.name='题字 · '+obj.data.body
            if len(me.materials)==0:me.materials.append(obj.data.materials[0])
            view=bpy.data.objects.new('轮廓 · '+obj.data.body,me)
            view.parent=obj.parent
            view.location=obj.location
            preview.objects.link(view)
            for old in list(obj.users_collection):old.objects.unlink(obj)
            lettering.objects.link(obj)
    for obj in scene.objects:
        if obj.type!='MESH':continue
        me=obj.data
        data=me.color_attributes.new(name='InkProof',type='BYTE_COLOR',domain='CORNER')
        lut=[tuple(mat.diffuse_color) for mat in me.materials]
        data.data.foreach_set('color',[c for face in me.polygons for _ in face.loop_indices for c in lut[face.material_index]])
        me.color_attributes.active_color_index=0
    lettering.hide_viewport=True
    return scene
