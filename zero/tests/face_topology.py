"""Independent topology checks for the cast's block meshes and four LODs.

Every convex island has split normals. A per-island weld checks the faces,
chamfers and corners independently of other overlapping blocks. Each LOD
must retain the same optical centres, lip anchors and the closed skull.
"""
from pathlib import Path
import sys
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'pipeline'))
import face

def test_piece(v,n,triangles,name):
    assert np.isfinite(v).all() and np.isfinite(n).all(), name
    assert np.allclose(np.linalg.norm(n,axis=1),1.,atol=1e-5),name
    a,b,c=v[triangles].transpose(1,0,2)
    cross=np.cross(b-a,c-a)
    assert np.all(np.linalg.norm(cross,axis=1)>1.e-6),name+' degenerate'
    assert np.all(np.sum(cross*n[triangles[:,0]],axis=1)<0),name+' winding'
    vertices,weld=np.unique(np.round(v,5),axis=0,return_inverse=True)
    welded=weld.reshape(-1)[triangles]
    edges=np.vstack((welded[:,[0,1]],welded[:,[1,2]],welded[:,[2,0]]))
    pairs,k,uses=np.unique(np.sort(edges,axis=1),axis=0,return_inverse=True,return_counts=True)
    assert np.all(uses==2),name+' open edge'
    balance=np.sign(edges[:,1]-edges[:,0])
    assert not np.any(np.bincount(k.ravel(),weights=balance)),name+' edge balance'
    assert len(vertices)-len(pairs)+len(triangles)==2,name+' Euler characteristic'

def inspect(role):
    m=face.build(role)
    v=np.array(m.verts);n=np.array(m.norm);uv=np.array(m.uv)
    assert np.all(np.abs(v)<[250,410,250]) and np.isfinite(uv).all()
    streams=(m.indices,*m.lods.values())
    for num,(start,end,f0,count,tag,budget) in enumerate(m.islands):
        ids=np.array(m.indices[f0:f0+count])
        assert ids.min()>=start and ids.max()<end
        assert np.all(uv[start:end,0]==tag)
        test_piece(v[start:end],n[start:end],ids-start,role+' '+str(num))
    counts=[]
    for step,ix in enumerate(streams):
        expected=[tri for a,b,j,ln,t,budget in m.islands if budget>=step for tri in m.indices[j:j+ln]]
        assert expected==ix
        assert len(ix)<=3400 and (step==0 or len(ix)<counts[-1])
        counts.append(len(ix))
        if role not in face.BASE:continue
        sel=np.unique(ix)
        shell=v[sel[uv[sel,0]==face.SKIN]]
        dimensions=np.ptp(shell,axis=0)
        assert 325<dimensions[0]<366 and 296<=dimensions[1]<330 and dimensions[2]==284
        assert len(np.unique(shell[shell[:,2]==-146],axis=0))==4
        for side in (-1,1):
            for mat in [face.CORNEA,face.BROW]:
                subset=sel[(uv[sel,0]==mat)&(uv[sel,1]==side)]
                p=v[subset]
                assert np.isfinite(p).all() and len(subset)>=24
                assert (p[:,0]*side>12.).all()
                if mat==face.CORNEA:
                    center=(p.min(0)+p.max(0))*.5
                    assert np.allclose(center,[side*68,105,-147.8])
                    assert np.all(np.ptp(p,axis=0)>[64,47,5])
                    assert abs(p[:,2].min()+150.5)<.001
        lips=sel[uv[sel,0]==face.ORAL]
        xs=np.unique(np.round(v[lips,0],5))
        assert len(xs)==11 and np.allclose(np.diff(xs),7.6)
        assert np.all(np.ptp(v[lips],axis=0)>[75,7,4])
    if role in face.BASE:assert len(counts)==4 and counts[-1]<counts[0]*.315
    print(role,'closed islands',len(m.islands),'triangle counts',counts)
if __name__=='__main__':
    for role in face.FILES:inspect(role)
