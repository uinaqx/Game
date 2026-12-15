import json, numpy as np, sys
from pathlib import Path
keys='ground body head armL armR foreL foreR hipL hipR kneeL kneeR footL footR sword toeL heelL handL toeR heelR handR tip'.split()
w=Path(__file__).resolve().parent
for tag in sys.argv[1:] or ['after']:
 print(tag)
 for k,raw in json.loads((w/(tag+'trace.json')).read_text()).items():
    data=np.array(raw,float)
    pts=data[:,4:].reshape(-1,len(keys),3)
    loc=pts-pts[:,0:1]; vel=np.diff(loc,axis=0)*240
    ids=slice(120,410) if k not in ['turn','reverse','stop'] else slice(0,454)
    contact=[]
    for name in ['toeL','toeR']:
        idx=keys.index(name)
        ground=abs(loc[:,idx,1])<.005
        m=(ground[:-1]&ground[1:])[ids]
        contact.extend(np.linalg.norm(np.diff(pts[:,idx],axis=0)[ids][m],axis=1)*240)
    print(k,'vel Y hip/head',np.round(abs(vel[ids,1:3,1]).max(0),2),'max vel (knee,ankle,hand,tip)',np.round([np.linalg.norm(vel[ids,i],axis=1).max()for i in [9,11,16,20]],1),'hits',len(contact),'mean/max drift',np.round([np.mean(contact),max(contact)],3) if len(contact) else [],'min tip',round(min(loc[:,20,1]),3))
    if k in ['run','jog'] and tag=='after':
        i=abs(vel[ids,1,1]).argmax()+120
        print(i,np.round(data[i-3:i+5,0]%1,3),loc[i-3:i+5,1,1].round(3))

