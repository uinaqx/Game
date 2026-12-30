"""Build the field cast as joint-space indexed garments, equipment and weapons.
Run with ordinary CPython for Godot, or in Blender to edit the same mesh data.
Costume dimensions are mm. Source vertices are in metres, pelvis at 0.
"""
import argparse, math, subprocess, struct, tempfile
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
if __package__:
    from . import operator_occlusion
    from .operator_arms import gun, barrier
else:
    import operator_occlusion
    from operator_arms import gun, barrier
BONES = ('hip', 'chest', 'head',
         'shoulder_l','elbow_l','wrist_l','fingers_l','tips_l','thumb_l',
         'shoulder_r','elbow_r','wrist_r','fingers_r','tips_r','thumb_r',
         'thigh_l','knee_l','foot_l','thigh_r','knee_r','foot_r',
         'coat_l','coat_r','weapon','magazine','slide','shield')
# Surface categories encoded in alpha.
CLOTH, RUBBER, STEEL, SKIN, LENS, BRASS, THREAD, REFLECT = range(8)
KNIT, DENIM, CANVAS, LEATHER, PAINT, CERAMIC, RIB, SATIN = range(8,16)
PI = math.pi
def tint(color,g=1.):
    if isinstance(color,str):color=tuple(v/255 for v in bytes.fromhex(color))
    return np.clip(np.asarray(color)*g,0,1)
def unit(a):
    return a/max(np.linalg.norm(a),1e-12)
def unit_rows(a):
    return a/np.maximum(1e-10,np.linalg.norm(a,axis=-1,keepdims=True))
def flat(v):
    return np.repeat([v],3,0) if np.size(v)==1 else v
def colors(x):
    # The compatibility renderer stores vertex colours in eight bits.
    return np.clip(np.rint(np.asarray(x,dtype=np.float64)*255.),0,255)/255.
def normals(n):
    return np.round(np.asarray(n,dtype=np.float64),5)
class Model:
    def __init__(self,name,low=False):
        self.name=name
        self.low=low
        self.group='equipment'
        self.j=0
        self.parts=[]
        self.v=0
        self.f=0
    def part(self,name,bone):
        self.group=name
        self.j=bone
    def add(self,v,idx,col=None,kind=CLOTH,j=None,n=None,occlusion=1.):
        v=np.asarray(v,dtype=float)
        idx=np.asarray(idx,dtype=int)
        if j is None:j=self.j
        # Godot clockwise front faces. All primitive indices originally CCW.
        if n is None:
            a,b,c=[v[i] for i in idx.T]
            face=unit_rows(np.cross(b-a,c-a))
            n=np.zeros_like(v)
            for ids in idx.T:np.add.at(n,ids,face)
            n=unit_rows(n)
        if callable(j):j=np.asarray([j(x,y,z) for x,y,z in v],float)
        if np.ndim(j)==0:j=(j,j)
        if np.ndim(j)==1:j=np.tile(j,(len(v),1))
        rgb=np.ones_like(v)*tint(col)
        rgb*=np.asarray(occlusion).reshape(-1,1)
        color=np.column_stack([np.clip(rgb,0,1),np.full(len(v),kind/16.)])
        self.parts.append((self.group,v,n,j,color,idx))
        self.v+=len(v)
        self.f+=len(idx)
    def write(self,path):
        vv,nn,jj,cs,ii=[],[],[],[],[]
        base=0
        for _,v,n,j,c,i in self.parts:
            if self.name.split('_')[0] in ROLES:
                # Binary sub-millimetre positions keep the compressed Web
                # download small. The editable Blender mesh stays unquantized.
                # Canonicalize to the precision of the Blender Rest/BindPair
                # attributes *before* rounding, including half-step ties.
                v=np.rint(v.astype(np.float32)*16384.)/16384.
                pair=j.astype(np.float32).astype(np.float64)
                second=np.floor(pair[:,1])
                pair[:,1]=second+np.minimum(.99999,np.rint((pair[:,1]-second)*2048.)/2048.)
                j=pair
            vv.append(v)
            nn.append(normals(n))
            jj.append(j)
            cs.append(np.column_stack([colors(c[:,:3]),c[:,3]]))
            ii.append(i[:,::-1]+base)
            base+=len(v)
        assert base==self.v
        with path.open('wb') as f:
            f.write(struct.pack('<II',self.v,self.f*3))
            for stream in (vv,nn,jj,cs):
                a=np.vstack(stream)
                assert np.isfinite(a).all()
                f.write(a.astype('<f4').tobytes())
            f.write(np.vstack(ii).astype('<i4').tobytes())

# Build the field wardrobe from the same millimetre precision hard-surface
# primitives as the cast's heads. Hard edges keep square silhouettes under
# rotation. Only tucked joint inserts share a pair of bones.
if __package__:
    from .blocks import slab,transform,extrude,shade
else:
    from blocks import slab,transform,extrude,shade

SKINS={'hero':'e2a37e','civil':'e2a37e','chief':'b6795d','doctor':'efb298',
       'home':'efb298','commander':'d39b79'}
# jacket, trousers, light seam, body insert, binding, piping
CLOTHES={
    'hero':      ('3e5a6b','304455','678493','203440','526b76','efb45c'),
    'guard':     ('686f5d','455447','99a085','333f3a','667463','ed863d'),
    'heavy':     ('2b3543','232d39','516171','141e29','394c60','e05538'),
    'chief':     ('35556a','2b4454','7292a3','1d303e','536873','efdfbc'),
    'commander': ('2b4058','213348','425e7a','162438','415a70','ebc379'),
    'doctor':    ('dfe8e6','404150','f2f6ee','8c3848','b6cfd0','db9550'),
    'civil':     ('526675','273949','6d8590','263949','63818f','e4e4da'),
    'home':      ('a53c4b','473843','d17a73','662235','853144','f3c77c')}
DARK='131f2b'; SEAL='0e171e'; IRON='71808e'; PALE='ecebdd'; GLOVE='283a44'; SOLE='18232a'
UNIFORM={'hero','chief','guard','heavy'}

class Costume:
    def __init__(self,m):
        self.m=m
        self.k=m.name
        self.issued=self.k in UNIFORM
        self.heavy=self.k=='heavy'
        self.skin=SKINS.get(self.k,'a9755e')
        self.woman=self.k in ('home','doctor')
        self.top,self.pants,self.light,self.plate,self.web,self.tint=CLOTHES[self.k]
        self.w=352 if self.woman else 398 if self.heavy else 371
        self.d=201 if self.woman else 235 if self.heavy else 218
        self.finish=KNIT if self.k=='home' else CANVAS if self.k=='doctor' else CLOTH
    def island(self,name,joint):self.m.part(name,joint)
    def emit(self,shape,color,kind,j):
        p,n,t,w=shape
        self.m.add(p*.001,t,color,kind,j,n,w)
    def box(self,x,y,z,w,h,d,c,kind=CLOTH,e=0,j=None,order=0,r=(0,0,0)):
        if self.m.low:
            if order>0:return
            e=0
        self.emit(transform(slab(w,h,d,e),(x,y,z),r),c,kind,j)
    def flap(self,outline,z0,z1,c,kind=THREAD,order=0,j=None):
        if self.m.low and order>0:return
        self.emit(extrude(outline,z0,z1),c,kind,j)
    def badge(self,x,y,z,scale,col,outward=-1,order=0):
        # Double slash with a small clock square. Also embroidered on the
        # front chest plate, medical pass and the back of the commuter coat.
        f=outward
        for k in (-1,1):
            self.box(x+13*k*scale,y,z,14*scale,42*scale,3.3,col,REFLECT,0,order=order,r=(0,0,40*f))
        self.box(x-40*f*scale,y-12*scale,z,9*scale,9*scale,3.6,self.tint,REFLECT,0,order=1)
    def neck(self):
        B=self.box
        self.island('01 neckline',1)
        h=534
        B(0,535,0,154,150,143,self.skin,SKIN,5)
        if self.k in ('home','doctor'):
            B(0,h-20,0,216,96,189,self.plate if self.k=='doctor' else self.web,RIB,6)
            B(0,h+17,0,215,25,191,'a3414d',KNIT,4)
            for i in range(-6,7):
                B(15*i,h-13,-96,4,59,4,'7d303d',KNIT,.5,order=1)
        elif self.issued:
            B(0,516,0,218,87,195,self.plate,RUBBER,6)
            B(0,541,0,222,27,201,self.web,THREAD,4)
            B(0,514,-104,24,63,18,DARK,RUBBER,3,order=1)
        else:
            B(0,518,0,204,77,172,PALE if self.k=='commander' else self.plate,CLOTH,7)
    def jacket(self):
        B=self.box
        name=self.k
        self.island('02 tunic',1)
        B(0,289,0,self.w,473,self.d,self.top,self.finish,7)
        # A dark underlay on each moving side is visible as the torso twists.
        B(0,85,0,self.w-14,151,self.d-7,self.web,CLOTH,5)
        B(0,8,0,self.w-13,158,self.d-17,self.pants,DENIM,7,0)
        for s in (-1,1):
            B(s*(self.w/2-21),267,0,45,397,self.d+2,self.web,self.finish,4,order=1)
            B(s*(self.w/2-14),185,self.d/2+2,21,166,4,self.plate,CLOTH,0,order=1)
            B(s*(self.w/2-15),464,0,43,107,206,self.top,self.finish,4,order=1)
        self.neck()
        if self.issued:
            self.armour()
        elif name=='commander':self.dress()
        elif name=='doctor':self.labcoat()
        elif name=='civil':self.street()
        elif name=='home':self.knit()
    def armour(self):
        B=self.box
        self.island('03 vest',1)
        thick=self.heavy
        width=386 if thick else 339
        z=180 if thick else 155
        back=z-10
        B(0,303,0,width,365,self.d+48,self.plate,CLOTH,7)
        B(0,299,-z+27,width,345,61,self.plate,CERAMIC,7)
        B(0,285,-z+7,width-24,255,28,self.web if thick else self.plate,CANVAS,5)
        B(0,309,back-21,width-11,342,63,DARK,CERAMIC,6)
        for s in (-1,1):
            x=s*122
            B(x,405,0,66,251,self.d+16,DARK,RUBBER,5)
            B(x,413,-z+14,56,236,38,self.web,CANVAS,4)
            B(x,409,back+4,53,232,26,self.web,CANVAS,3)
            B(x,516,0,60,24,276,self.web,THREAD,3)
            B(x,460,-z-6,63,25,12,DARK,PAINT,2)
            B(x,459,-z-12,47,9,6,IRON,STEEL,1,order=1)
            B(x,426,-z-5,53,7,4,self.tint,THREAD,0,order=1)
            for h in (389,367,345):
                B(154*s,h,-z-1,34,11,8,self.light,THREAD,0,order=1)
            B(x,468,back+18,57,42,16,DARK,PAINT,3,order=1)
            B(x,466,back+27,43,8,4,self.light,THREAD,0,order=1)
            for i in range(3):
                B((width/2+2)*s,197+i*43,0,19,29,218,self.plate,CLOTH,3,order=1)
        self.island('04 breast patch and radio',1)
        B(0,397,-z-7,171,58,18,DARK,RUBBER,4)
        B(0,397,-z-15,159,45,8,SEAL,CLOTH,2)
        if self.k=='hero':
            self.badge(0,397,-z-21,.784,PALE)
        else:
            for i in range(3 if self.k=='chief' else 2):
                B(-38+i*37 if self.k=='chief' else -24+i*48,397,-z-21,25 if self.k=='chief' else 36,14,4,self.tint,THREAD)
        # Compact, blocky shoulder radio with a cyan status square
        B(-118,436,-z-15,52,79,28,DARK,PAINT,4)
        B(-138,496,-z-5,9,57,11,DARK,RUBBER,1,order=1)
        B(-118,429,-z-29,38,34,6,SEAL,RUBBER,1,order=1)
        for i in range(4):
            B(-118,418+7*i,-z-33,27,3,3,IRON,STEEL,0,order=1)
        B(-108,458,-z-30,13,7,4,'9fdecb',LENS,0,order=1)
        self.island('05 front plates',1)
        if thick:
            for i in range(3):
                y=183+i*65
                B(0,y,-z-7,342,68,37,self.plate,CERAMIC,6)
                B(0,y+13,-z-26,253,28,4,self.web,PAINT,0,order=1)
                for s in (-1,1):B(s*143,y+9,-z-27,10,10,7,IRON,STEEL,1,order=1)
            for i in range(3):
                B(0,241-i*24,-z-30,88-i*16,8,6,self.tint,REFLECT,0,order=1)
        else:
            for i in range(3):
                x=(i-1)*95
                B(x,243,-z-16,83,155,46,DARK,RUBBER,4)
                B(x,238,-z-32,78,122,43,self.web,CANVAS,4)
                B(x,286,-z-47,80,54,21,self.plate,CANVAS,3)
                B(x,269,-z-58,59,7,4,self.light,THREAD,0,order=1)
                B(x,226,-z-54,24,69,9,self.plate,THREAD,1,order=1)
                B(x,238,-z-59,29,20,9,DARK,RUBBER,1,order=1)
                for s in (-1,1):B(x+s*28,214,-z-56,6,67,4,self.plate,CANVAS,0,order=1)
        self.island('06 rear carrier',1)
        B(0,302,back+21,292,295,52,self.plate,CANVAS,6)
        B(0,309,back+43,258,249,41,self.web,CANVAS,6)
        B(0,372,back+65,222,70,11,DARK,CLOTH,3)
        if self.k=='hero':self.badge(0,374,back+72,1.02,PALE,1)
        else:
            for i in (0,1):B(0,361+i*23,back+72,96 if not thick else 127,13,4,self.tint,THREAD)
        B(0,482,back+18,182,26,23,self.web,THREAD,3,order=1)
        for s in (-1,1):
            B(s*98,252,back+64,35,166,13,self.plate,CLOTH,3)
            B(s*100,287,back+73,38,34,17,DARK,PAINT,3,order=1)
            B(s*100,287,back+81,26,8,6,IRON,STEEL,1,order=1)
            B(s*132,412,back+36,30,45,26,self.plate,THREAD,3,order=1)
        for i in range(3):
            B(0,203+i*43,back+64,171,20,13,self.plate,CLOTH,1)
            for s in (-1,1):B(35*s,203+i*43,back+72,5,22,3,self.light,THREAD,order=1)
        B(0,157,back+40,289,61,58,DARK,CANVAS,4)
        B(0,157,back+71,91,23,9,self.web,CANVAS,1,order=1)
        B(0,157,back+76,38,9,4,self.tint,REFLECT,order=1)
    def dress(self):
        B=self.box;F=self.flap
        self.island('03 officer collar',1)
        F([(-103,516),(0,212),(103,516)],-114,-108,'e9e5da',CLOTH)
        F([(-24,489),(-16,433),(17,433),(24,489)],-122,-113,self.plate,SATIN)
        F([(-16,435),(-32,294),(0,240),(32,294),(16,435)],-121,-114,self.plate,SATIN)
        for s in (-1,1):
            def lapel(q,z,c):F([(s*x,y) for x,y in q],z-9,z,c)
            lapel([(8,481),(47,428),(96,521),(34,525)],-119,PALE)
            lapel([(0,191),(118,410),(83,467)],-123,self.light)
            lapel([(117,439),(78,485),(53,502),(72,435)],-126,self.web)
            B(152*s,441,-115,6,82,6,self.web,THREAD,0,order=1)
            B(s*82,153,-115,150,8,4,self.web,THREAD,0,order=1)
        self.island('04 officer medals',1)
        for i in range(4):
            B(0,102+i*45,-127,16,16,8,self.tint,BRASS,2)
            B(0,106+i*45,-132,10,4,2,PALE,REFLECT,0,order=1)
        B(107,333,-119,102,57,13,DARK,CLOTH,2)
        thread=['a64638','d8a241','5c9bad','f5d586','bf693f','427990']
        for i in range(3):
            for j in range(2):
                x=75+i*32;y=320+24*j
                B(x,y,-128,28,19,7,thread[i+3*j],THREAD,1)
                B(x+4,y,-133,6,19,4,PALE,THREAD,0,order=1)
        for s in (-1,1):
            B(-105+s*20,347,-120,44,9,8,self.tint,BRASS,1,r=(0,0,18*s))
            B(-105+s*23,336,-119,29,5,6,self.tint,BRASS,1,order=1,r=(0,0,18*s))
        B(-105,344,-124,17,25,10,self.tint,BRASS,1)
        B(0,210,110,5,332,4,self.plate,CANVAS,0,order=1)
        for s in (-1,1):
            B(s*111,357,111,98,5,5,self.web,THREAD,order=1,r=(0,0,4*s))
    def labcoat(self):
        B=self.box;F=self.flap
        self.island('03 white coat',1)
        z=-self.d/2
        B(0,309,z-3,198,393,8,self.plate,KNIT,1)
        for s in (-1,1):
            B(99*s,278,z-8,158,429,18,self.top,CANVAS,5)
            F([(s*21,211),(s*125,399),(s*87,461)],-132,-115,self.light,CANVAS)
            F([(s*125,449),(s*76,501),(s*47,527),(s*72,408)],-133,-115,PALE,CANVAS)
            B(91*s,172,-122,113,63,6,self.web,CANVAS,2,order=1)
            B(91*s,197,-126,115,13,6,self.light,THREAD,1,order=1)
            self.island('04 coat tails',21 if s<0 else 22)
            B(s*101,-55,0,191,307,238,self.top,CANVAS,5)
            B(s*99,-60,-121,173,286,10,self.top,CANVAS,3,order=1)
            B(s*99,-186,-126,174,6,5,self.web,THREAD,order=1)
            self.island('03 white coat',1)
        self.island('05 access and tools',1)
        B(-99,343,-122,87,116,14,'416377',PAINT,3)
        B(-96,336,-131,70,86,6,'e0ebe4',CLOTH,1)
        B(-99,403,-133,27,37,9,'82a3af',STEEL,2)
        B(-106,355,-135,24,21,4,'bc885c',THREAD)
        B(-106,340,-135,29,13,4,'426878',THREAD,order=1)
        for k in range(3):B(-96,304+k*8,-135,57,4,4,'36505a',THREAD,order=1)
        for i,c in enumerate(['294456','c89a51','7c333f']):
            B(93+i*16,374+i*5,-120,10,77,12,c,PAINT,2,order=int(i==2))
        B(102,317,-124,104,69,12,self.web,CANVAS,2)
        B(102,314,-131,96,61,8,self.top,CANVAS,2)
        B(102,339,-137,104,11,4,self.light,THREAD,order=1)
        B(0,314,105,195,12,8,self.web,CANVAS,order=1)
        B(0,174,105,337,19,10,self.light,CANVAS,order=1)
    def knit(self):
        B=self.box
        self.island('03 winter knit',1)
        B(0,98,0,self.w+8,75,self.d+12,self.web,RIB,4)
        B(0,133,0,self.w+10,9,self.d+14,'bd5e56',KNIT,1)
        for s in (-1,1):
            for i in range(4):
                B(s*(35+37*i),416+17*i,-103,39,9,6,self.web,KNIT,r=(0,0,24*s))
                B(s*(35+37*i),403+17*i,-105,34,6,5,self.light,THREAD,order=1,r=(0,0,24*s))
        for n in range(-3,4):
            x=n*45
            for s in (-1,1):
                for k in range(3):B(x+s*6*(k+1),191-6*k,-102,8,8,4,self.light if n%2==0 else self.web,KNIT,order=1)
            B(x,197,-102,9,9,4,self.tint if n%2==0 else self.light,KNIT)
        for s in (-1,1):
            B(28*s,437,-110,5,135,6,self.tint,BRASS,1,r=(0,0,-s*21))
        B(0,370,-115,19,28,7,self.tint,BRASS,2)
        B(0,368,-119,11,13,3,'477673',PAINT,1,order=1)
    def street(self):
        B=self.box;F=self.flap
        self.island('03 turnout collar',1)
        B(0,324,-107,68,397,12,'a5b5b7',KNIT,1)
        B(0,211,-115,8,292,9,IRON,STEEL,1)
        for s in (-1,1):
            F([(s*30,392),(s*143,461),(s*68,532)],-135,-112,self.web,CANVAS)
            B(111*s,340,-111,103,91,11,self.top,CANVAS,2)
            B(111*s,376,-116,111,29,7,self.light,THREAD,2)
            B(111*s,374,-121,10,10,4,IRON,STEEL,1,order=1)
            B(73*s,181,-114,91,11,6,self.plate,THREAD,r=(0,0,11*s))
        B(0,98,0,384,60,224,self.plate,RIB,3)
        B(0,116,0,385,7,226,self.web,THREAD,order=1)
        B(0,417,111,325,48,9,self.light,THREAD,3,order=1)
    def belt(self):
        B=self.box
        if self.k in ['doctor','home','civil']:return
        self.island('07 belt',0)
        b=394 if self.heavy else 377
        B(0,58,0,b,70,self.d+41,'202a32',LEATHER,4)
        B(0,58,-self.d/2-28,103,54,24,IRON if self.issued else self.tint,STEEL,5)
        B(0,58,-self.d/2-41,76,35,7,SEAL if self.issued else self.plate,RUBBER,2)
        B(0,58,-self.d/2-46,27,9,5,self.tint,BRASS,1,order=1)
        for s in (-1,1):
            B(91*s,59,0,25,77,self.d+48,self.web,THREAD,3,order=1)
            if not self.issued:continue
            B(156*s,76,32,80,127,149,self.plate,CANVAS,4)
            B(131*s,78,143,99,106,67,self.web,CANVAS,3)
            B(131*s,96,169,103,38,29,self.plate,THREAD,3)
            B(131*s,79,180,14,14,10,IRON,PAINT,1,order=1)
            B(156*s,61,-127,78,92,66,self.plate,CANVAS,3)
            B(157*s,77,-158,75,28,17,self.web,CANVAS,2,order=1)
    def sleeve(self,s):
        B=self.box;k=self.k
        a=3 if s<0 else 9
        side='L' if s<0 else 'R'
        w=171 if self.heavy else 149 if self.woman else 157
        thick=w+9
        x=s*(235 if self.heavy else 221 if self.woman else 228)
        # Offset the sleeve around the upper arm without moving its shoulder,
        # wrist or grasp. The elbow seam is a separately bound dark gusset.
        self.island('08 sleeve '+side,a)
        B(x,342,0,w,361,thick,self.top,self.finish,6)
        B(x,170,0,w-9,69,thick-9,self.web,self.finish,6,j=(a,a+1+.43))
        B(x,194,0,w+2,19,thick+2,self.plate if self.issued else self.web,THREAD,2)
        B(x,481,0,w+7,81,thick+9,self.web if self.issued else self.top,self.finish,5)
        B(x,223,-thick*.5,w-17,16,7,self.web,THREAD,1,order=1,r=(0,0,3*s))
        B(x,289,thick*.5,w-12,27,7,self.web,self.finish,2,order=1)
        if self.issued:
            D=thick+24
            B(x,433,0,w+16,161,D,self.plate,CERAMIC,7)
            B(x,455,0,w+21,122,D+7,self.web,CERAMIC,6)
            ox=x+s*(w/2+11)
            B(ox,416,0,9,94,104,self.plate,THREAD,3)
            B(ox+s*6,409,0,5,61,68,DARK,RUBBER,1,order=1)
            # Embroidered harbour unit mark, readable from the chase camera.
            for i in range(2):
                B(ox+10*s,398+i*21,0,5,11,46-i*17,self.tint,THREAD,order=1)
            for i in range(2 if k in ('chief','heavy') else 1):
                B(x,337-i*24,0,w+9,15,D-10,self.tint if k!='hero' else self.light,THREAD,1)
            if k=='hero':
                B(x-s*9,410,-D/2-1,58,15,7,'cfdee2',THREAD,1)
                B(x+s*35,410,-D/2-1,16,15,7,self.tint,REFLECT,1)
                B(x,435,D/2+4,w-27,13,9,self.light,THREAD,1)
                B(x+s*15,457,D/2+5,w-76,11,8,PALE,THREAD,1,order=1)
            if self.heavy:
                for i in (0,1):
                    B(x,478-i*26,0,w+30,16,D+15,self.tint,CERAMIC,1,order=i)
            B(x,258,thick*.5,w-24,106,24,self.plate,CANVAS,3,order=1)
            B(x,294,thick*.5+11,w-30,22,9,self.web,THREAD,1,order=1)
        elif k=='commander':
            B(x,520,0,w-2,27,127,self.plate,PAINT,3)
            B(x,531,0,w-7,17,110,self.tint,BRASS,3)
            for i in range(3):
                B(x+(i-1)*30,541,0,13,5,54,'956634',BRASS,1,order=1)
            B(x,427,-.5*thick,95,51,8,self.plate,THREAD,1,order=1)
            B(x,427,-.5*thick-5,59,10,6,self.tint,BRASS,1,order=1)
        elif k=='doctor':
            B(x,366,0,w+6,42,thick+9,'96b9bb',THREAD,2)
            B(x,364,-thick/2-5,57,27,7,'4f808d',CLOTH,1)
            B(x,364,-thick/2-9,29,7,4,PALE,THREAD,0,order=1)
        elif k=='home':
            B(x,326,0,w+4,17,thick+3,self.light,KNIT,1)
            B(x,294,0,w+4,33,thick+3,self.web,KNIT,1)
            B(x,263,0,w+3,9,thick+4,self.tint,THREAD,1)
        self.island('09 cuff '+side,a+1)
        x=s*215
        B(x,39,0,w-8,258,thick-10,self.top,self.finish,6)
        B(x,119,0,w-5,32,thick-8,self.web,self.finish,3)
        color=self.plate if self.issued else self.top if k in ('doctor','commander') else self.web
        B(x,-69,0,w+1,65,thick-2,color,THREAD if self.issued else RIB,4)
        B(x,-105,0,w-20,25,thick-31,DARK if self.issued else PALE,CLOTH,3)
        B(x,-41,0,w+3,11,thick+2,self.web if self.issued else self.light,THREAD,1,order=1)
        if self.issued:
            B(x,37,thick/2-9,w-34,148,37,self.plate,CERAMIC,4)
            B(x,48,thick/2+10,w-58,86,6,self.web,CERAMIC,1,order=1)
            B(x,44,-thick/2+4,w-47,98,18,self.web,THREAD,3,order=1)
            for h in (34,64):B(x,h,-thick/2-4,w-73,7,7,self.light,THREAD,1,order=1)
            if s<0:
                at=x+s*(w/2)
                B(at,-30,0,24,108,142,DARK,RUBBER,6)
                B(at+s*11,-30,0,11,90,126,IRON,PAINT,4)
                B(at+s*18,-30,0,6,76,114,'112835',LENS,2)
                B(at+s*22,-26,17,4,28,38,'3e899a',LENS,1,order=1)
                for i in range(3):B(at+22*s,-50+i*17,-29,4,6,31,'a6d8d6',LENS,order=1)
        elif k=='commander':
            for h in (-61,-39):B(x,h,0,w+4,10,thick+2,self.tint,BRASS,1)
        elif k=='home':
            for i in range(-3,4):
                B(x+i*17,-65,-thick*.5,4,48,5,'743343',KNIT,order=1)
        else:
            B(x+s*(w/2),-67,-17,5,16,16,self.web,THREAD,2,order=1)
    def palm(self,s):
        B=self.box
        arm=3 if s<0 else 9
        x=208*s
        w=arm+2
        col=GLOVE if self.issued else self.skin
        tag=RUBBER if self.issued else SKIN
        suffix='L' if s<0 else 'R'
        self.island('10 palm '+suffix,w)
        B(x,-146,0,72,101,125,col,tag,5)
        B(x,-112,0,90,43,126,DARK if self.issued else col,tag,4)
        if self.issued:
            B(x+35*s,-144,0,13,55,102,self.web,CERAMIC,3,order=1)
            for k in range(4):
                B(x+36*s,-166,-39+26*k,12,29,17,DARK,LEATHER,1,order=1)
            B(x,-114,0,97,21,132,self.plate,CANVAS,3,order=1)
        self.island('11 knuckles '+suffix,w+1)
        for i in range(4):
            z=-44+i*29
            joint=arm+3
            marked=s>0 and i==0
            root=(w+.25,joint+.8) if marked else joint
            tip=(joint+.25,joint+1+.68) if marked else joint+1
            # The two right-index islands carry the trigger marker through
            # the packed shader. Neither the gun nor its grip is rescaled.
            B(x,-211,z,45,56,28,col,tag,3,j=root)
            B(x,-248+i*2,z,41,43-3*i,26,col,tag,3,j=tip)
            if self.issued:
                B(x+s*20,-212,z,11,26,26,self.web,LEATHER,1,j=root,order=1)
            else:B(x+s*20,-250+i*2,z,4,19,18,'efbfaa',SKIN,1,j=tip,order=1)
        self.island('12 thumb '+suffix,w+3)
        B(x-s*32,-168,-48,49,77,41,col,tag,4,r=(-26,0,s*-19))
        B(x-s*47,-192,-39,38,49,38,col,tag,4,r=(-41,0,s*12))
    def leg(self,s):
        B=self.box
        k=self.k
        j=15 if s<0 else 18
        x=92*s
        w=169 if self.woman else 183 if self.heavy else 178
        d=182 if self.woman else 199
        side='L' if s<0 else 'R'
        self.island('13 trouser '+side,j)
        B(x,-220,0,w,461,d,self.pants,DENIM,6)
        B(x,-451,0,w-7,82,d-8,self.plate if self.issued else self.pants,DENIM,6,j=(j,j+1+.488))
        B(x,-92,-d*.5,5,150,3,self.web if self.issued else self.pants,DENIM,order=1)
        B(x,-279,d*.5,113,5,4,self.web if self.issued else self.pants,DENIM,order=1)
        if self.issued:
            B(x,-222,0,w+4,30,d+9,self.plate,THREAD,2)
            B(x,-333,0,w+5,19,d+7,self.plate,THREAD,2,order=1)
            B(x+s*(.5*w+10),-270,6,45,175,161,self.plate,CANVAS,6)
            B(x+s*(.5*w+25),-258,6,38,115,145,self.web,CANVAS,4)
            B(x+s*(.5*w+43),-224,6,13,56,157,self.plate,THREAD,2)
            B(x+(.5*w+49)*s,-253,6,8,60,27,DARK,RUBBER,1,order=1)
            B(x+(.5*w+50)*s,-243,6,10,13,18,IRON,STEEL,0,order=1)
            B(x,-396,-d/2,122,35,7,self.web,THREAD,1,order=1)
        self.island('14 shin '+side,j+1)
        B(x,-623,0,w-4,369,d-6,self.pants,DENIM,6)
        if self.issued:
            B(x,-476,-92,w-18,161,65,self.plate,CERAMIC,7)
            B(x,-470,-124,w-50,99,22,self.web,CERAMIC,5)
            B(x,-512,-131,w-65,11,13,self.light,THREAD,1,order=1)
            B(x,-541,0,w+1,19,d+2,self.plate,THREAD,1,order=1)
            for i in range(2):B(x,-591-i*24,0,w-9,9,d-4,self.web,THREAD,1,order=1)
        elif k=='commander':
            B(x+s*(w/2),-265,0,5,335,11,self.web,THREAD,1,j=j)
            B(x+s*(w/2-2),-644,0,6,379,11,self.web,THREAD,1)
        elif self.woman:
            B(x,-706,0,w,22,d+2,'615056',THREAD,2)
        height=229 if self.issued else 132 if self.woman else 104
        col='24333c' if self.issued else '42323a' if self.woman else '232735'
        B(x,-890+height*.5,0,w-3,height+34,d-4,col,LEATHER,5)
        B(x,-883+height,0,w+4,38,d+5,'32343b' if self.woman else self.plate,LEATHER,4)
        if self.issued:
            B(x,-772,0,w+4,31,d+7,self.web,THREAD,1)
            B(x,-775,-d/2,w-39,49,25,self.plate,RUBBER,2)
            for i in range(3):B(x,-810-22*i,-d/2,84,7,8,IRON,THREAD,1,order=1)
            B(x,-786,d/2,69,91,16,DARK,LEATHER,3,order=1)
        self.island('15 boot '+side,j+2)
        # Two sole contact planes are shared with the original gait solver.
        B(x,-955,-51,w,38,278,SOLE,RUBBER)
        B(x,-901,-51,w-1,89,277,col,LEATHER,6)
        B(x,-915,-143,w+1,62,92,SOLE if self.issued else col,RUBBER,6)
        B(x,-872,-92,w-14,49,107,col,LEATHER,4,order=1)
        B(x,-904,72,w,69,33,SOLE,LEATHER,3,order=1)
        B(x,-936,79,77,11,19,self.web if self.issued else IRON,PAINT,1,order=1)
        for i in range(4):
            B(x+s*.496*w,-954,48-i*66,6,23,29,'2a343e',RUBBER,1,order=1)
    def bake(self):
        self.jacket()
        self.belt()
        for s in (-1,1):
            self.sleeve(s);self.palm(s);self.leg(s)
        return operator_occlusion.bake(self.m)

def base(m):return Costume(m).bake()

ROLES=['hero','guard','heavy','chief','commander','doctor','home','civil']
WEAPONS=['rifle','pistol','knife']
def generate(low=False):
    if not low:yield barrier(Model("shield"))
    for name in ROLES+WEAPONS:
        if low and name not in ('hero','chief','guard','heavy','rifle','knife','pistol'):continue
        m=(gun if name in WEAPONS else base)(Model(name,low))
        if low:m.name+='_low'
        yield m
def pack(models,folder):
    folder=Path(folder).expanduser().resolve()
    folder.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory() as d:
        command=['godot','--headless','--path',str(ROOT/'game'),'--script',str(ROOT/'pipeline/operator_pack.gd'),'--']
        for m in models:
            path=Path(d)/(m.name+'.bin')
            m.write(path)
            command.extend([str(path),str(folder/('op_'+m.name+'.res'))])
        subprocess.run(command,check=True)

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path,default=ROOT/'game'/'cast')
    parser.add_argument('--wardrobe-only',action='store_true',help='Leave all hand-held props unchanged')
    args=parser.parse_args()
    pack((m for low in (False,True) for m in generate(low) if not args.wardrobe_only or m.name.split('_')[0] in ROLES),args.out)
