"""Flat faces, narrow chamfers and extruded graphic profiles for the cast.
Dimensions are in millimetres. Surfaces have outward normals and CCW
triangles here. Each of the two Godot writers reverses them exactly once.
"""
from functools import lru_cache
import numpy as np
from math import cos,sin,radians

I=np.eye(3)
@lru_cache(None)
def tilt(x=0,y=0,z=0):
    a,b,c=map(radians,(x,y,z))
    xx=np.array(((1,0,0),(0,cos(a),-sin(a)),(0,sin(a),cos(a))))
    yy=np.array(((cos(b),0,sin(b)),(0,1,0),(-sin(b),0,cos(b))))
    zz=np.array(((cos(c),-sin(c),0),(sin(c),cos(c),0),(0,0,1)))
    return zz@yy@xx

def pigment(color):
    if isinstance(color,str):return np.array(list(bytes.fromhex(color)),float)
    return np.array(color,float)
def shade(color,value):
    return np.clip(pigment(color)*value,0.,255.)

def face(points,out,vertices,normals,indices,weights,value=1.):
    start=len(vertices)
    p=np.array(points,dtype=float)
    n=np.asarray(out,float)
    n/=np.linalg.norm(n)
    if np.dot(np.cross(p[1]-p[0],p[2]-p[0]),n)<0:p=p[::-1]
    vertices.extend(p)
    normals.extend([n]*len(p))
    weights.extend([value]*len(p))
    indices.extend((start,start+j,start+j+1) for j in range(1,len(p)-1))

@lru_cache(maxsize=3072)
def slab(x,y,z,edge):
    """Six plates, twelve 45-degree bevels and eight triangular corners.
    The corners keep the entire wide face flat even on a hard rim light.
    """
    half=np.asarray([x,y,z],float)*.5
    e=min(edge,min(half)*.8)
    assert min(half)>0 and e>=0
    core=half-e
    v,n,i,w=[],[],[],[]
    def patch(pts,axis,value=1.):
        face(pts,axis,v,n,i,w,value)
    for a in range(3):
        b,c=(a+1)%3,(a+2)%3
        for s in (-1,1):
            p=I[a]*s*half[a];u=I[b]*core[b];r=I[c]*core[c]
            patch([p+u+r,p+u-r,p-u-r,p-u+r],I[a]*s)
        if not e:continue
        for t in (-1,1):
            for s in (-1,1):
                axis=I[b]*s+I[c]*t
                p=axis*core;v1=I[a]*core[a];v2=I[b]*s*e;v3=I[c]*t*e
                patch([p+v1+v2,p+v1+v3,p-v1+v3,p-v1+v2],axis,1.027)
    if e:
        for s in (-1,1):
            for t in (-1,1):
                for r in (-1,1):
                    o=np.array([s,t,r],float)
                    patch(o*core+I*o*e,o,1.042)
    return np.asarray(v),np.asarray(n),np.asarray(i),np.asarray(w)
def extrude(points,near,far,axis=2):
    """Extrude an authored convex two-dimensional outline."""
    v,n,i,w=[],[],[],[]
    assert far>near
    a,b=(axis+1)%3,(axis+2)%3
    front=I[axis]
    q=np.asarray(points,float)
    area=np.sum(q[:,0]*np.roll(q[:,1],-1)-q[:,1]*np.roll(q[:,0],-1))
    if area<0:q=q[::-1]
    rim=q[:,:1]*I[a]+q[:,1:]*I[b]
    for depth,d in ((near,-1),(far,1)):
        face(rim+front*depth,d*front,v,n,i,w)
    for x,y in zip(rim,np.roll(rim,-1,axis=0)):
        face([x+near*front,x+far*front,y+far*front,y+near*front],np.cross(y-x,front),v,n,i,w,.965)
    return np.asarray(v),np.asarray(n),np.asarray(i),np.asarray(w)
def transform(shape,origin,angles=(0,0,0)):
    v,n,i,w=shape
    r=tilt(*angles)
    return v@r.T+origin,n@r.T,i,w
