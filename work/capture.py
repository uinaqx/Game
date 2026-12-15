"""Read CMU ASF/AMC as a measured performance. Only NumPy & the Python standard library."""
from pathlib import Path
from math import cos,sin,pi
import numpy as np
import json,sys,hashlib
home=Path(__file__).resolve().parent
source=home.parent/'motion'
def rotate(axes,values):
    m=np.eye(3)
    for a,v in zip(axes,values):
        v=float(v)*pi/180
        c=cos(v);s=sin(v)
        r=dict(x=[[1,0,0],[0,c,-s],[0,s,c]],y=[[c,0,s],[0,1,0],[-s,0,c]],z=[[c,-s,0],[s,c,0],[0,0,1]])[a[-1].lower()]
        m=np.array(r)@m
    return m
def read(trial):
    raw=(source/'09.asf').read_text()
    axes={};bones={};parent={}
    def vec(vals):return np.asarray(vals,dtype=float)
    lines=raw.split(':bonedata')[1].split(':hierarchy')[0].split('begin')
    for block in lines[1:]:
        props={s.split()[0]:s.split()[1:] for s in block.splitlines() if s.strip()}
        n=props['name'][0]
        axes[n]=rotate('xyz',props['axis'][:3])
        bones[n]=(vec(props['direction'])*float(props['length'][0]),props.get('dof',[]))
    for line in raw.split(':hierarchy')[1].splitlines():
        if not line.strip():continue
        par,*children=line.split()
        for n in children:parent[n]=par
    frames=[]
    for s in (source/f'run{trial:02}.amc').read_text().splitlines():
        if s.startswith(('#',':')) or not s.strip():continue
        if s.strip().isdigit():
            f={};frames.append(f);continue
        n,*d=s.split();f[n]=vec(d)
    out=[]
    for f in frames:
        root=f['root']
        P={'root':root[:3]};R={'root':rotate('xyz',root[3:])}
        def visit(n):
            if n in P:return
            par=parent[n];visit(par)
            d,dof=bones[n];c=axes[n]
            r=R[n]=R[par]@c@rotate(dof,f.get(n,()))@c.T
            P[n]=P[par]+r@d
        for n in parent:visit(n)
        out.append(P)
    Q={n:np.stack([p[n] for p in out]) for n in out[0]}
    # Align the average measured direction of travel with game -Z.
    heading=np.polyfit(np.arange(len(out)),Q['root'][:,[0,2]],1)[0]
    fwd=np.array([heading[0],0,heading[1]]);fwd/=np.linalg.norm(fwd)
    change=np.array([np.cross(fwd,[0,1,0]),[0,1,0],-fwd])
    scale=.803/np.mean([sum(np.linalg.norm(bones[s+n][0]) for n in ['femur','tibia']) for s in 'lr'])
    return {k:q@change.T*scale for k,q in Q.items()}
def stats(t):
    d=read(t)
    n=len(d['root'])
    print('Take',t,n, 'speed',-np.diff(d['root'][:,2]).mean()*120)
    for side in 'rl':
        hip,knee,ankle,toe,tip=[d[side+k] for k in ['hipjoint','femur','tibia','foot','toes']]
        q=ankle[:,2]-hip[:,2]
        lands=[i for i in range(1,n-1) if q[i]<q[i-1] and q[i]<q[i+1]]
        print(side,'min foot',toe[:,1].min(),tip[:,1].min(),'forward most', lands)
    if t==1:
        for i in range(0,n,4):
            def m(a):return a[i]
            root=m(d['root']);hip,knee,ankle,toe,tip=[m(d['r'+k]) for k in ['hipjoint','femur','tibia','foot','toes']]
            def ang(p,q):
                v=q-p;return np.degrees(np.arctan2(-v[2],-v[1]))
            print(i,'rooty%5.2f, foot %+5.2f,%5.2f, knee %+5.2f,%5.2f, thigh %+4.0f° shin %+4.0f° pitch %+4.0f° ball %.2f heel %.2f'%(root[1],*(ankle-root)[[2,1]],*(knee-root)[[2,1]],ang(hip,knee),ang(knee,ankle),ang(ankle,toe)-90,toe[1],ankle[1]))
if __name__=='__main__' and 'stats' in sys.argv:
    for i in range(1,4):stats(i)

def bake():
    # Contacts measured from the forefoot, 120 Hz, right foot at 41, left at 85.
    # Average opposite limbs at a half-cycle offset, with a raised-cosine seam.
    q=read(1);n=len(q['root']);N=88
    pose=[]
    for sign,side in [(1,'r'),(-1,'l')]:
        def sagittal(v):return np.arctan2(-v[:,2],-v[:,1])
        hip,knee,ankle,toe,shoulder,elbow,hand=[q[side+k] for k in ['hipjoint','femur','tibia','foot','clavicle','humerus','radius']]
        pelvis=(q['rhipjoint']+q['lhipjoint'])*.5
        line=(q['rclavicle']-q['lclavicle'])*sign
        axis=(q['rhipjoint']-q['lhipjoint'])*sign
        spine=q['thorax']-q['root']
        arr=np.stack([pelvis[:,1],(ankle-pelvis)[:,2],ankle[:,1],sagittal(toe-ankle)-pi/2,
                sagittal(elbow-shoulder),sagittal(hand-elbow),np.arctan2(-line[:,2],abs(line[:,0])),
                np.arctan2(line[:,1],abs(line[:,0])),np.arctan2(spine[:,2],spine[:,1]),
                np.arctan2(-axis[:,2],abs(axis[:,0])),np.arctan2(axis[:,1],abs(axis[:,0])),
                sign*(ankle-pelvis)[:,0]],axis=1)
        pose.append(arr)
    w=np.sin(np.minimum(1,np.minimum(np.arange(n),n-1-np.arange(n))/31)*pi/2)**2
    table=[]
    for j in range(N):
        rows=[];weights=[]
        for offset,arr in zip([41,85],pose):
            ids=np.where((np.arange(n)-offset)%N==j)[0]
            rows.extend(arr[ids]);weights.extend(w[ids])
        table.append(np.average(rows,axis=0,weights=weights))
    m=np.array(table)
    for j in range(3):
        m=.5*m+.25*(np.roll(m,1,0)+np.roll(m,-1,0))
    for j in [0,6,7,8,9,10]:
        m[:,j]=(m[:,j]+np.roll(m[:,j],N//2)*(1 if j in [0,8] else -1))*.5
    blob='// CMU Graphics Lab, subject 09, take 01. Y up, forward -Z, radians. See capture.py.\n'
    blob+='const measuredRun=[\n'+',\n'.join(json.dumps(row.tolist(),separators=(',',':')) for row in m.round(6))+'\n];\n'
    (home/'runclip.js').write_text(blob,'utf-8')
    print('hip, ankle Z/Y, foot tilt, upper arm, lower arm, chest yaw/bank/pitch, pelvis yaw/bank, ankle X')
    print(m[::8].round(3))
if __name__=='__main__' and 'stats' not in sys.argv:bake()

