"""Deterministic vertex contact shade for the operator's layers.

A small orthographic depth atlas is built from a repeatable surface sampling
for each view of a Fibonacci sphere. Only NumPy is required, including when
rebuilding the editable wardrobe inside Blender. No textures are exported.
"""
import math
import numpy as np

def _display_pose(points,normals,bind):
    # Separate forearms from the belt. This is a baking pose only.
    pivots=np.zeros((27,3))
    spread=np.zeros(27)
    for s,i,k in ((-1,3,15),(1,9,18)):
        pivots[i:i+6]=[s*.208,.465,0.]
        spread[i:i+6]=s*.34
        pivots[k:k+3]=[s*.092,0.,0.]
        spread[k:k+3]=s*.083
    v=np.zeros_like(points)
    n=np.zeros_like(points)
    portion=bind[:,1]%1.
    for ids,weight in zip(bind.astype(int).T,(1.-portion,portion)):
        center=pivots[ids]
        sn=np.sin(spread[ids])
        cs=np.cos(spread[ids])
        def turn(a):
            x,y,z=a.T
            return np.column_stack((cs*x-sn*y,sn*x+cs*y,z))
        v+=(turn(points-center)+center)*weight[:,None]
        n+=turn(normals)*weight[:,None]
    return v,n

def _sampling(pts,faces,scale):
    a,b,c=pts[faces].transpose(1,0,2)
    normal=np.cross(b-a,c-a)
    area=.5*np.linalg.norm(normal,axis=1)
    counts=np.maximum(1,np.floor(area/(scale**2)*1.31+.5).astype(int))
    which=np.repeat(np.arange(len(a)),counts)
    samples=np.arange(len(which))
    f=samples-np.repeat(np.cumsum(counts)-counts,counts)
    u=np.sqrt((f+.5)/counts[which])
    v=((samples+1)*.618033988749895)%1.
    surf=a[which]+u[:,None]*((b-a)[which]+v[:,None]*(c-b)[which])
    # Ten-micrometre fixed point positions. Matching raster cells in Blender
    # and CPython matters more than subpixel precision at the atlas boundary.
    return np.rint(np.vstack((pts,surf))*100000.).astype(np.int32)

def _blur(value,indices):
    # One pass over edge neighbours softens the finite sampling pattern.
    a=indices.ravel()
    b=indices[:,(1,2,0)].ravel()
    n=len(value)
    total=np.bincount(a,value[b],minlength=n)+np.bincount(b,value[a],minlength=n)
    size=np.bincount(a,minlength=n)+np.bincount(b,minlength=n)
    return .64*value+.36*total/np.maximum(1,size)

def bake(m):
    v,n,j=[np.vstack([part[k] for part in m.parts]) for k in (1,2,3)]
    offsets=np.cumsum([0]+[len(part[1]) for part in m.parts])
    faces=np.vstack([part[5]+offset for part,offset in zip(m.parts,offsets)])
    pts,direction=_display_pose(v,n,j)
    pts=np.round(pts,8)
    direction=np.round(direction,8)
    pixel=.0051 if m.low else .0044
    cloud=_sampling(pts,faces,pixel)
    shade=np.zeros(len(v))
    total=np.zeros(len(v))
    # Fixed directions and deterministic raster coverage keep regenerated
    # resources independent of wall time and process RNG state.
    passes=30 if m.low else 48
    for k in range(passes):
        h=2.*(k+.5)/passes-1.
        r=math.sqrt(1.-h*h)
        phi=2.399963229728653*k
        x,z=math.sin(phi),math.cos(phi)
        d=np.array([r*x,h,r*z])
        u=np.array((z,.0,-x))
        # Project in fixed point. Fused float operations can otherwise move a
        # sample to the next cell on a machine with a different BLAS backend.
        basis=np.rint(np.column_stack((u,np.cross(d,u),d))*4096.).astype(np.int32)
        proj=cloud@basis
        xy=proj[:,:2]
        xy-=xy.min(axis=0)
        xy//=round(pixel*100000.)*4096
        width,height=xy.max(axis=0)+1
        cells=xy[:,0]+xy[:,1]*width
        depths=np.full(width*height,-1000000000,np.int32)
        np.maximum.at(depths,cells,proj[:,2])
        distance=(depths[cells[:len(v)]]-proj[:len(v),2])/(100000.*4096.)
        visible_cos=np.maximum(0.,direction@d)
        weight=visible_cos*(1.+.18*h)
        bias=pixel*(1.26-.92*visible_cos)
        blocked=np.clip((distance-bias)/.003,0.,1.)
        # Distant limbs may move independently. Only nearby layers shadow
        # one another strongly. Deep folds keep some ambient illumination.
        shade+=weight*blocked*np.clip(1.18-2.63*distance,.05,1.)
        total+=weight
    occ=_blur(shade/np.maximum(total,.01),faces)
    gain=np.clip(1.012-.58*occ,.49,1.)
    for part,a,b in zip(m.parts,offsets,offsets[1:]):
        pigment=part[4]
        pigment[:,:3]*=gain[a:b,None]
    return m
