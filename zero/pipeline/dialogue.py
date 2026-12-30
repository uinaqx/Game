"""Plan small studio takes per cast member and retain exact cut points.
Only the game dialogue identifiers are saved here, never workspace voice IDs.
"""
from screenplay import takes,CAST
import json
from pathlib import Path
import sys
def plan():
    cap=52
    out={}
    for actor in CAST:
        batches=[[]]
        budget=0
        for line in (t for t in takes() if t['role']==actor):
            dt=line['seconds']+.85
            if budget>0 and budget+dt>cap:
                batches.append([]);budget=0
            budget+=dt
            batches[-1].append(line)
        if len(batches)>1 and sum(z['seconds']+.85 for z in batches[-1])<18:
            while sum(z['seconds']+.85 for z in batches[-1])<20:
                batches[-1].insert(0,batches[-2].pop())
        for i,group in enumerate(batches):
            t=.56
            table=[]
            for line in group:
                text=line['spoken']
                stop=t+line['seconds']
                table.append(dict(uid=line['uid'],text=('['+line['read']+'] '+text) if line['read'] else text,start=round(t,2),end=round(stop,2)))
                t=stop+.88
            key='read_'+actor+str(i+1)
            out[key]=dict(seconds=round(t+.15,1),role=actor,rows=table)
    return out
if __name__=='__main__':
    if len(sys.argv)>1:
        dest=Path(sys.argv[1])
        dest.write_text(json.dumps(plan(),ensure_ascii=False,indent=2))
    for key,value in plan().items():
        print(key,value['seconds'],' '.join(x['uid'] for x in value['rows']))
