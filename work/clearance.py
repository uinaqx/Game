import json,math
from pathlib import Path
lands,roads,items=json.loads(Path(__file__).with_name("layout.json").read_text("utf-8"))
def d(x,z,i,j):
 a=lands[i];b=lands[j];dx=b[0]-a[0];dz=b[2]-a[2];D=math.hypot(dx,dz);dx/=D;dz/=D
 t=max(a[3]-.82,min(D-b[3]+.82,(x-a[0])*dx+(z-a[2])*dz))
 return math.hypot(x-a[0]-dx*t,z-a[2]-dz*t)
def clear(key,x,z,s,a):
 r=4.1+s*(3.84 if key=='bellRock' else 3.1)
 for k in (range(-24,25,2) if key=='gallery' else [0]):
  u=x+math.cos(a)*k*s;v=z-math.sin(a)*k*s
  if any(d(u,v,i,j)<r for i,j in roads):return False
  if any(math.hypot(u-c[0],v-c[2])<c[3]+r-2 for c in lands):return False
 return True
for key,x,y,z,s,a,*_ in items:
 if key not in ['gallery','bellRock','moonShrine']:continue
 if not clear(key,x,z,s,a):
  for i,j in sorted([(u,v) for u in range(-34,35) for v in range(-34,35)],key=lambda a:math.hypot(*a)):
   if clear(key,x+i,z+j,s,a):
    print(key,x,y,z,'=>',x+i,z+j)
    break

