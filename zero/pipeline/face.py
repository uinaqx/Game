"""Bake the original angular cast, equipment, and four native head LODs.
+Y up, -Z forward, millimetres about the neck. The eye sockets sit 105 mm
above the pivot. The hair is individually cut geometry, never a skin atlas.
"""
import argparse,os,subprocess,tempfile,struct
from pathlib import Path
import numpy as np
if __package__:
    from .blocks import slab,transform,extrude,pigment,shade
else:
    from blocks import slab,transform,extrude,pigment,shade

ROOT=Path(__file__).resolve().parents[1]
FILES=('hero','chief','commander','doctor','guard','heavy','visor','helmet','earpiece')
SKIN,EAR,HAIR,LOCK,RUBBER,METAL,LENS,LAMP,CLOTH,GLINT,COMPOSITE=range(11)
CORNEA,ORAL,LASH,BROW,MARK=range(11,16)
BASE={'hero':'e2a37e','chief':'b6795d','commander':'d39b79','doctor':'efb298'}
BROW_COLOR={'hero':'302021','doctor':'4d2728','chief':'291c1b','commander':'594842'}
# The neutral socket geometry and brow marks are driven by the same controls
# at all distances. Only seam pieces and secondary hair locks drop away.
class Mesh:
    def __init__(self,role,studio=False):
        self.name=role
        self.verts=[];self.norm=[];self.indices=[];self.colors=[];self.uv=[]
        self.lods={d:[] for d in (.00145,.00325,.0067)} if role in BASE and not studio else {}
        self.studio=studio
        self.islands=[]
    def piece(self,shape,color,tag,level=3,aux=0):
        p,n,t,w=shape
        a=len(self.verts)
        self.verts.extend(p)
        self.norm.extend(n)
        # A narrow band of baked ambient shade at the base of each facet.
        # Keep the broad porcelain planes level across the two diagonals.
        albedo=np.broadcast_to(pigment(color),p.shape)
        tints=np.clip(albedo*(w*(.973+.026*n[:,1]-.016*n[:,2]))[:,None],0,255)
        self.colors.extend(np.column_stack((tints,np.full(len(p),255.))))
        self.uv.extend([(tag,aux)]*len(p))
        indices=(t[:,::-1]+a).tolist()
        self.islands.append((a,len(self.verts),len(self.indices),len(indices),tag,level))
        self.indices.extend(indices)
        for lod,stream in enumerate(self.lods.values(),1):
            if lod<=level:stream.extend(indices)
    def box(self,org,size,color,tag=HAIR,edge=0,level=3,angles=(0,0,0),aux=0):
        self.piece(transform(slab(*size,edge),org,angles),color,tag,level,aux)
    def lock(self,outline,z0,z1,color,level=3,tag=HAIR):
        self.piece(extrude(outline,z0,z1),color,tag,level)
    def write(self,path):
        v=np.asarray(self.verts,dtype='<f4')
        n=np.asarray(self.norm,dtype='<f4')
        assert np.isfinite(v).all() and np.isfinite(n).all()
        assert np.max(abs(np.linalg.norm(n,axis=1)-1))<.0005
        with path.open('wb') as f:
            f.write(struct.pack('<II',len(v),len(self.indices)))
            for arr in (v*.001,n,np.asarray(self.colors)/255.,self.uv):f.write(np.asarray(arr,dtype='<f4').tobytes())
            f.write(np.array(self.indices,dtype='<i4').tobytes())
            f.write(struct.pack('<I',len(self.lods)))
            for edge,ids in self.lods.items():
                assert 0<len(ids)<len(self.indices)
                f.write(struct.pack('<fI',edge,len(ids)))
                f.write(np.array(ids,dtype='<i4').tobytes())
        print(self.name,'vertices',len(v),'triangles',[len(x) for x in (self.indices,*self.lods.values())],flush=True)

def identity(m):
    role=m.name
    woman=role=='doctor'; older=role=='commander'; soldier=role=='chief'
    skin=BASE[role]
    brow=BROW_COLOR[role]
    # Keep the outline in proportion to the 380 mm torso. Patient, officer
    # and guards retain their own jaw, complexion, brow and hair silhouettes.
    w={'hero':344,'chief':354,'commander':346,'doctor':330}[role]
    chin={'hero':-48,'chief':-53,'commander':-49,'doctor':-43}[role]
    high=256 if not older else 266
    m.box((0,(chin+high)/2,-4),(w,high-chin,284),skin,SKIN,8.5)
    for side in (-1,1):
        x=side*w*.5
        m.box((x+side*6,83,-9),(34,78,49),shade(skin,.92),EAR,6,2,(0,0,side*3))
        m.box((x+side*18,82,-21),(14,47,23),shade(skin,.808),EAR,4,1)
        m.box((x+side*22,87,-22),(8,29,18),shade(skin,.722),EAR,2,0)
        if woman:
            m.box((x+side*18,49,-27),(17,16,12),'92532f',METAL,2,1)
            m.box((x+side*19,49,-34),(11,11,5),'ffd378',LAMP,1,1)
        cx=side*68
        # Real rectangular eye cases, a thin floating lash and articulated brow.
        # Offsets are read in rest space by the expression shader.
        m.box((cx,105,-147.8),(70 if woman else 67,54 if woman else 49,5.4),
              'efe2d9',CORNEA,1.8,3,aux=side)
        m.box((cx,129 if woman else 127,-151.2),(72 if woman else 68,7.1 if woman else 6,4.7),brow,LASH,1.2,2,aux=side)
        if woman:
            m.box((cx+side*37,131,-150.8),(11,6,3.8),brow,LASH,1,1,(0,0,side*19),side)
        if m.studio:
            # Static preview only. In game the moving iris is drawn by face.gdshader.
            m.box((cx-side*2,105,-151.7),(33,40,3.7),'432b28',MARK,0)
            m.box((cx-side*2,109,-154),(22,34,2),'1f1820',MARK)
            m.box((cx+6,115,-155.6),(8,10,2),'fff6df',MARK)
        thickness=16 if soldier else 11 if woman else 14
        slant=-10 if older else 9 if soldier else 4 if not woman else 1
        # Short articulated blades. A deliberate break distinguishes the hero's right brow.
        m.box((cx,157+(4 if woman else 0),-151.2),(80 if not woman else 76,thickness,9.8),
              brow,BROW,1.6,3,(0,0,slant*side),side)
        if older:
            m.box((cx+side*19,158,-157),(37,6,3),'a2907d',BROW,1,1,(0,0,slant*side),side)
        if role=='hero' and side<0:
            m.box((cx-19,158,-157.2),(4,15,3),skin,BROW,.65,1,(0,0,12),side)
        if soldier:
            m.box((cx+7*side,65,-146.75),(48,4,2.2),shade(skin,.83),MARK,.6,1)
        elif older:
            m.box((cx+side*10,69,-146.8),(43,4,2.3),shade(skin,.87),MARK,.7,1,(0,0,-side*6))
    if woman:
        # The small beauty mark persists across both costumes.
        m.box((-108,56,-147),(6.5,6.5,3),'864b42',MARK,.8,1)
    if soldier:
        for i in range(4):
            m.box((110+i*6,127+i*15,-147.5),(5,16,4),'915842',MARK,.5,1,(0,0,-18))
        m.box((0,-42,-141),(126,12,13),'6a4131',MARK,2,1)
        for i in range(-3,4):
            m.box((i*19,-34+abs(i),-147.5),(12,4+abs(i)*2,4),'875541',MARK,0,0)
    # Independent bands keep a slight curve even in an almost closed mouth.
    # The shaded plane has thickness on every side, including a profile view.
    for i in range(10):
        center=(-4.5+i)*7.6
        m.box((center,18,-147.65),(7.6,7.5,4.6),'642f31' if woman else '512829',ORAL,0,3)
    for x,y,a in ((-115,57,0),(109,68,1)):
        if role=='hero':
            m.box((x,y,-146.4),(8 if a else 12,5,1.3),shade(skin,.89),MARK,0,0)
    if __package__:from .face_hair import style
    else:from face_hair import style
    style(m,role)

def build(role,studio=False):
    m=Mesh(role,studio)
    if role in BASE:identity(m)
    else:
        if __package__:from .face_hair import gear
        else:from face_hair import gear
        gear(m,role)
    return m
def reference(variation):return build(variation,True)
def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path,default=ROOT/'game'/'cast')
    parser.add_argument('--godot',default=os.environ.get('GODOT','godot'))
    parser.add_argument('--only',choices=FILES,nargs='+')
    args=parser.parse_args()
    dest=args.out.resolve()
    dest.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory(dir=ROOT,prefix='.face-cache-') as tmp:
        p=Path(tmp)
        (p/'project.godot').write_text('config_version=5\n\n[application]\nconfig/name="Head baker"\n',encoding='utf8')
        command=[args.godot,'--headless','--path',str(p),'--script',str(ROOT/'pipeline'/'face_pack.gd'),'--']
        for role in args.only or FILES:
            data=p/(role+'.raw')
            build(role).write(data)
            command.extend([str(data),str(p/(role+'.res'))])
        subprocess.run(command,check=True)
        for role in args.only or FILES:
            (p/(role+'.res')).replace(dest/f'face_{role}.res')
    print('Compressed head assets',sum(f.stat().st_size for f in dest.glob('face_*.res')))
if __name__=='__main__':main()
