# -*- coding: utf-8 -*-
# Run with Blender in background. Units in metres. Runtime uses +Y up, -Z forward.
import bpy, sys, os, math, random, gzip, json, struct
from math import sin,cos,pi,sqrt,atan2,exp
from mathutils import Vector as V
from pathlib import Path
root=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
r=random.Random(569)
U=r.uniform
T=2*pi
def polar(a,d,h=0):return V((sin(a)*d,h,-cos(a)*d))
def pt(x,y,z):return V((x,y,z))
def scale(c,k):return tuple(min(255,max(0,int(k*i))) for i in c)
stone=(64,79,85); slate=(35,47,55); shadow=(19,29,38); trim=(112,114,105)
gold=(204,151,76); bronze=(129,84,44);silver=(186,199,199); iron=(65,80,94);void=(17,22,32)
ember=(255,109,37);fire=(255,203,104); frost=(131,231,255);red=(161,19,25);white=(209,202,175)
parts={}; pivots={}; mats={}
def start(name,p=(0,0,0),parent=''):
    global vertices,faces,colors,style
    vertices=[];faces=[];colors=[];style=[]
    parts[name]=(vertices,faces,colors,style);pivots[name]=(p,parent)
def poly(ps,c,m=0):
    i=len(vertices);vertices.extend(map(tuple,ps)); faces.append(tuple(range(i,i+len(ps)))); colors.append(c);style.append(m)
def rings(rr,c,m=0,caps=True,var=0):
    n=len(rr[0])
    for j,(a,b) in enumerate(zip(rr,rr[1:])):
        cc=c[j] if isinstance(c,list) else c
        for i in range(n):
            k=(i+1)%n
            poly((a[i],a[k],b[k],b[i]),scale(cc,U(1-var,1+var)) if var else cc,m)
    if caps:
        poly(rr[0][::-1],c[0] if type(c)==list else c,m)
        poly(rr[-1],c[-1] if type(c)==list else c,m)
def lathe(p,prof,c,m=0,n=10,var=0,phase=0):
    # (height, width, depth, center offset z, center offset x)
    rr=[]
    for row in prof:
        y,w=row[:2]; d=row[2] if len(row)>2 else w
        z=row[3] if len(row)>3 else 0;x=row[4] if len(row)>4 else 0
        rr.append([V(p)+pt(x+w*sin(a*T/n+phase),y,z-d*cos(a*T/n+phase)) for a in range(n)])
    rings(rr,c,m,True,var)
def orb(p,s,c,m=0,n=8,q=5):
    lathe(p,[(s[1]*sin(i*pi/q-pi/2),s[0]*max(.002,sin(i*pi/q)),s[2]*max(.002,sin(i*pi/q))) for i in range(q+1)],c,m,n)
def rod(a,b,w,c,m=0,n=7,w2=None):
    a=V(a);b=V(b);d=(b-a).normalized()
    if d.length<.1:return
    u=d.cross(pt(0,1,0) if abs(d.y)<.95 else pt(1,0,0)).normalized()
    v=d.cross(u)
    ring=[cos(T*i/n)*u+sin(T*i/n)*v for i in range(n)]
    rings([[o+e*z for e in ring] for o,z in [(a,w),(b,w if w2 is None else w2)]],c,m)
def line(ps,w,c,m=0,n=5):
    for a,b in zip(ps,ps[1:]):rod(a,b,w,c,m,n)
def box(p,sz,c,m=0,a=0):
    x,y,z=[i/2 for i in sz];u=pt(cos(a),0,sin(a))*x;v=pt(-sin(a),0,cos(a))*z
    rings([[V(p)+pt(0,h,0)+u*i+v*j for i,j in [(-1,-1),(-1,1),(1,1),(1,-1)]] for h in [-y,y]],c,m)
def hoop(p,d,w,c,m=0,n=48,arcs=(0,T),tilt=0):
    # Halo in vertical plane
    rr=[]
    for i in range(n+1):
        a=arcs[0]+(arcs[1]-arcs[0])*i/n
        e=pt(sin(a),cos(a)*cos(tilt),cos(a)*sin(tilt))
        k=pt(0,-sin(tilt),cos(tilt))
        rr.append([V(p)+e*(d+w),V(p)+e*d+k*w,V(p)+e*(d-w),V(p)+e*d-k*w])
    rings(rr,c,m,False)
def spike(a,b,s,c,m=1):
    a=V(a);b=V(b)
    rod(a,a.lerp(b,.2),s*.55,c,m,5,s)
    rod(a.lerp(b,.2),b,s,c,m,5,.001)
def shard(a,b,w,c,m=1):
    a=V(a);b=V(b)
    k=(a+b)*.5
    t=(b-a).normalized().cross(pt(0,0,1))*w
    for s in [1,-1]:poly((a,k+t*s,b,k-pt(0,0,w*.5)),c,m)
# articulated characters. each rigid mesh is a child of its own joint
def knight(name,kind):
    boss=kind==2;guard=kind==1; shade=kind==3
    fabric=white if boss else (56,92,112) if guard else (64,33,66) if shade else red
    edge=gold if not guard else silver
    glow=ember if boss else frost if guard else (246,104,180) if shade else fire
    armor=(50,38,42) if boss else (42,59,77) if guard else (46,34,55) if shade else iron
    def joint(k,p,parent=''):
        start(name+k,p,(name+parent) if parent else '')
    joint('body',(0,.96,0))
    lathe((0,0,0),[(-.12,.19,.124),(.075,.149,.115),(.24,.195,.14),(.37,.235,.158),(.44,.208,.119),(.485,.11,.104)],armor,1,14,.04)
    for i in range(4):
        y=.045+i*.046;w=.166+.009*i
        lathe((0,0,0),[(y-.047,w,.132),(y-.038,w+.008,.14),(y,w+.004,.135)],[edge if i==0 else iron,armor],1,12)
    for s in [-1,1]:
        line([(0,.16,-.15),(s*.12,.25,-.134),(s*.211,.354,-.063),(s*.18,.414,-.092)],.012,edge,1)
        for i in range(3):shard((s*.016,.22+i*.042,-.166),(s*(.16-i*.02),.327+i*.038,-.121),.018,edge)
        for k in range(4):
            y=-.028-k*.065;x=s*(.128+.017*k)
            lathe((x,y,.006),[(-.105,.112,.154),(-.093,.111,.157),(0,.09,.131)],[edge,armor],1,8)
    lathe((0,0,0),[(-.057,.203,.157),(.015,.195,.148)],(75,40,32),3)
    for h in [-.05,.015]:lathe((0,0,0),[(h,.207,.16),(h+.008,.207,.16)],edge,1)
    for i in range(16):
        a=T*i/16
        orb((.205*sin(a),-.017,-.16*cos(a)),(.012,.013,.012),edge,1,5,3)
    shard((0,-.083,-.163),(0,.036,-.163),.057,edge)
    shard((0,.217,-.178),(0,.44,-.164),.071,edge)
    shard((0,.25,-.205),(0,.39,-.2),.033,glow,2)
    if guard:
        for s in [-1,1]:
            for i in range(5):
                spike((s*(.174+i*.01),.352+i*.017,.104),(s*(.531-.032*i),.433+.091*i,.099+.06*i),.039,silver)
                rod((s*(.204+i*.01),.382+i*.017,.097),(s*(.523-.032*i),.432+.091*i,.086+.06*i),.004,glow,2,4)
    # gorget and mantle
    for i in range(4):lathe((0,.417+.024*i,0),[(-.035,.25-.026*i,.164-.006*i),(-.025,.251-.026*i,.166-.006*i),(.022,.195-.016*i,.139)],[edge if i==0 else scale(fabric,.68),fabric],3,14,.1)
    joint('head',(0,.493,-.025),'body')
    lathe((0,0,0),[(-.015,.06,.085),(.048,.105,.12),(.146,.122,.13),(.218,.095,.1,.006),(.26,.04,.05,.023),(.27,.004,.009,.02)],armor,1,14)
    for s in [-1,1]:
        poly([(s*.117,.156,-.052),(0,.148,-.16),(0,.103,-.15),(s*.094,.107,-.082)],void)
        line([(s*.1,.146,-.067),(s*.014,.126,-.153)],.006,glow,2)
        poly([(s*.108,.118,-.077),(s*.01,.098,-.16),(0,-.01,-.143),(s*.081,.041,-.087)],iron,1)
        line([(s*.113,.172,-.065),(0,.142,-.164),(0,-.014,-.148)],.009,edge,1)
        line([(s*.116,.135,.008),(s*.09,.232,.06),(0,.26,.045)],.005,edge,1)
        orb((s*.111,.126,.005),(.018,.04,.04),edge,1)
        spike((s*.1,.116,.025),(s*.159,.327,.168),.032,edge)
        if boss or shade:
            seq=[(s*.1,.157,0),(s*.191,.236,.045),(s*.279,.305,.036),(s*.33,.47,.002),(s*.28,.605,-.072)]
            for j in range(4):rod(seq[j],seq[j+1],.044-.009*j,edge,1,7,.035-.0085*j)
            for j in range(3):spike(seq[j+1],(s*(.265+j*.091),.398+.079*j,.113),.023,edge)
        elif not guard:
            for i in range(4):
                spike((s*.08,.154+i*.016,.057),(s*(.16-i*.016),.257+i*.036,.23-i*.019),.024,silver)
    shard((0,.12,-.166),(0,.315,-.047),.025,edge)
    if guard:
        for i in range(-3,4):
            spike((i*.029,.2,.055),(i*.059,.521-.043*abs(i),.092),.024,silver)
            spike((i*.033,.244,.023),(i*.046,.462-.034*abs(i),.038),.01,glow,2)
    if not boss:
        # windblown crest
        for i in range(8):
            seq=[(0,.235,.046),(.006*i,.332,.139),(.047+.01*i,.31,.261),(.113+.014*i,.185,.385),(.19+.01*i,.027,.45+U(0,.12))]
            if kind==0:
                for j in range(4):U(.7,1.35)
                continue
            for j in range(4):rod(seq[j],seq[j+1],.028-.004*j,scale(fabric,U(.7,1.35)),3,5,.024-.004*j if j<3 else .001)
    if boss or shade:
        joint('halo',(0,.568,.24),'body')
        for rad,w,mat in [(.482,.009,1),(.502,.005,2),(.558,.009,1),(.567,.003,2)]:hoop((0,0,0),rad,w,edge if mat==1 else glow,mat,72)
        for i in range(48):
            a=T*i/48;v=V((sin(a),cos(a),0))
            spike(v*.537,v*(.789 if i%6==0 else .653 if i%2==0 else .591),.02 if i%6==0 else .01,edge)
            if i%6==0:shard(v*.568,v*.71,.019,glow,2)
    joint('cape',(0,.432,.094),'body')
    for j in range(39):
        x0=j/39*2-1;x1=(j+1)/39*2-1
        def robe(x,q,z=0):
            l=(1.387 if boss else 1.247)-.235*x*x+.068*sin(x*21)+.042*sin(x*67)
            return (x*(.227+q*.292)+.265*q*q,-q*l,.035+q*.322+q*q*.094+(.023+q*.041)*sin(15*x+q*1.85)-x*x*.08+z)
        for i in range(20):
            u=i/20;v=(i+1)/20
            if i==19 and j%8 in (0,2,5):continue
            c=edge if j in [1,37] or (i==17 and j%4!=0) else scale(fabric,.94-.38*u+.075*sin(x0*15))
            poly([robe(x0,u),robe(x1,u),robe(x1,v),robe(x0,v)],c,7)
    for j in range(22):
        a=pi*(j/21-.5)
        orb((.195*sin(a),-.046-.058*cos(a),.091-.031*abs(sin(a))),(.009,.011,.01),edge,1,6,3)
    # Sun embroidery
    for rad,w in [(.248,.012),(.32,.009)]:
        for j in range(40):
            def emb(k,v):
                a=k*T/40;return robe(v*sin(a),.337+v*.257*cos(a),.032)
            poly([emb(j,rad-w),emb(j+1,rad-w),emb(j+1,rad+w),emb(j,rad+w)],edge,7)
    for i in range(12):
        a=T*i/12
        poly([robe(.332*sin(a-.09),.337+.084*cos(a-.09),.032),robe(.332*sin(a+.09),.337+.084*cos(a+.09),.032),robe(.47*sin(a),.337+(.162 if i%3==0 else .107)*cos(a),.032)],edge,7)
    for i in range(3):
        poly([robe(-.053,.31,.032),robe(.053,.31,.032),robe(0,.44+.134*i,.032)],edge,7)
    if shade:
        for j in range(7):
            a=pi*(j/6-.5)
            spike((.105*sin(a),.026,.04),(.638*sin(a),.37*cos(a),.704),.019,edge)
    # trailing strips of cloth
    for s in [-1,1]:
        for i in range(24):
            def tail(t,h):return (s*(.132+t*.395)+.15*t*t,.027-.48*t+.05*sin(t*8)+h*(1-t**5),.08+t*1.04)
            poly([tail(i/24,-.04),tail(i/24,.04),tail((i+1)/24,.04),tail((i+1)/24,-.04)],fabric,8)
    for sign,label in [(-1,'L'),(1,'R')]:
        joint('thigh'+label,(.111*sign,-.08,0),'body')
        lathe((0,0,0),[(-.422,.063,.071),(-.31,.081,.086),(-.14,.103,.105),(0,.092,.101)],void,3,9)
        joint('shin'+label,(0,-.408,0),'thigh'+label)
        lathe((0,0,0),[(-.417,.054,.068),(-.325,.05,.061),(-.162,.078,.086),(-.12,.083,.095),(-.065,.074,.086),(.009,.06,.069)],[armor,armor,edge,iron,armor],1,10)
        orb((0,0,-.06),(.081,.095,.061),armor,1)
        shard((0,-.112,-.11),(0,.115,-.084),.048,edge)
        joint('foot'+label,(0,-.395,0),'shin'+label)
        lathe((0,0,0),[(-.076,.08,.14,-.055),(-.053,.081,.141,-.055),(-.012,.075,.136,-.055),(.047,.056,.067)],[void,armor,iron],1,10)
        joint('arm'+label,(sign*.218,.377,.008),'body')
        lathe((0,0,0),[(-.329,.054,.055),(-.249,.069,.066),(-.21,.072,.072),(-.062,.084,.089),(0,.081,.089)],[void,edge,armor,void],1)
        for i in range(3):
            w=.102+.019*i
            lathe((sign*.037,-.12+.055*i,0),[(-.017,w,w),(-.002,w+.004,w+.004),(.066,w*.76,w*.7),(.109,.047,.036)],[edge,armor,iron],1,10)
        orb((sign*.16,-.018,0),(.022,.039,.042),edge,1)
        if boss:
            for j in range(4):spike((sign*.077,.056,-.084+.056*j),(sign*(.183+.052*j),.156+.056*j,.08+j*.021),.043,edge)
        joint('fore'+label,(0,-.314,0),'arm'+label)
        lathe((0,0,0),[(-.265,.051,.051),(-.235,.055,.054),(-.153,.069,.075),(-.078,.082,.086),(-.064,.086,.089),(-.04,.067,.07),(.016,.057,.06)],[edge,armor,iron,edge,armor,void],1)
        orb((0,-.292,0),(.054,.076,.07),void,1)
        for j in range(4):orb((sign*.024,-.258-j*.022,-.022),(.035,.015,.052),armor,1,6,3)
    joint('blade',(0,-.293,0),'foreR')
    # fictional light blade extends along local -Z
    rod((0,0,.33),(0,0,-.178),.026,bronze,1,8)
    for i in range(11):rod((0,0,.241-i*.034),(0,0,.232-i*.034),.028,edge,1)
    spike((0,0,.225),(0,0,.414),.045,edge)
    for s in [-1,1]:
        spike((0,0,-.145),(0,s*.264,-.068),.042,edge)
        spike((0,s*.105,-.131),(0,s*.14,-.319),.022,edge)
    orb((0,0,-.157),(.051,.067,.074),edge,1)
    orb((0,0,-.158),(.054,.034,.049),glow,2)
    W=.094 if boss else .058
    L=1.62 if boss else 1.33
    rr=[]
    for z,b in [(.181,.76),(.245,1.2),(.331,1),(.69,.89),(L-.235,.63),(L,.002)]:
        rr.append([(x*b,y*b,-z) for x,y in [(.024,0),(.011,W*.8),(0,W),(-.011,W*.8),(-.024,0),(-.011,-W*.8),(0,-W),(.011,-W*.8)]])
    for a,b in zip(rr,rr[1:]):
        for i in range(8):
            j=(i+1)%8
            poly([a[i],a[j],b[j],b[i]],glow if i in [1,2,5,6] else silver if not boss else bronze,2 if i in [1,2,5,6] else 1)
    for s in [-1,1]:rod((s*.025,0,-.194),(s*.013,0,-L+.133),.008,glow,2,5,.002)
for n,k in [('hero',0),('sentinel',1),('oracle',2),('shade',3)]:knight(n+'_',k)
exec((root/'atelier.py').read_text('utf-8-sig'))
# The flooded sanctuary
def spire(p,h,w,c,detail=1):
    x,y,z=p
    lathe(p,[(0,w*1.4),(.07*h,w*1.4),(.09*h,w),(.59*h,w*.87),(.61*h,w*1.13),(.645*h,w*1.12),(.67*h,w*.74),(.75*h,w*.68),(h,.008)],[c,trim,c,c,slate,c,c,slate],0,8,.12)
    if detail:
        for i in range(6):
            a=i*T/6;v=polar(a,w*.87)
            q=V(p)+v
            rod(q,q+pt(0,h*.71,0),.162*w,c,0,5,.115*w)
            rod(q+pt(0,h*.71,0),q+pt(0,h*U(.76,.86),0),.132*w,slate,0,5,.001)
            if detail>1:
                for j in range(3):
                    u=V(p)+polar(a+pi/6,w*.966,h*(.25+j*.122))
                    rod(u,u+pt(0,h*.066,0),.043*w,fire if r.random()<.45 else shadow,2 if r.random()<.55 else 0,4)
def pointed(a,b,rise,w,c,extra=False):
    a=V(a);b=V(b);axis=(b-a).normalized();across=axis.cross(pt(0,1,0))*w*.62
    for f,t in [(a,b),(b,a)]:
        rr=[]
        for i in range(15):
            u=i/14
            p=f.lerp(t,.5*(1-cos(u*pi/2))*.72+.14*u*u)+pt(0,rise*(sin(u*pi/2)*.62+u*.38),0)
            q=pt(0,w*(.3+.7*u),0)+(f-t).normalized()*w*(1-u)
            rr.append([p+q*k+across*j for k,j in [(-.25,-1),(.75,-1),(.75,1),(-.25,1)]])
        rings(rr,c,0,True,.09)
        if extra:line([v[3]+across*.16 for v in rr],.048,trim,0,5)
def ruin(p,h,w):
    prof=[(-1,1.5),(.2,1.5),(.32,1.25),(.43,1.25),(.59,1),(.69,.97),(.77,1.04),(.835,.87),(h-.58,.81),(h-.47,1),(h-.34,1),(h-.25,1.25),(h,1.25)]
    lathe(p,[(v,k*w) for v,k in prof],stone,0,10,.12)
    for a in range(8):
        q=V(p)+polar(a*T/8,w*.828)
        rod(q+pt(0,.369,0),q+pt(0,h-.24,0),w*.145,slate,0,6)
        if a%2==0:
            rod(q+pt(0,h-.42,0),q+pt(0,h+.52,0),w*.215,stone,0,6)
            spike(q+pt(0,h+.52,0),q+pt(0,h+2,0),w*.209,slate,0)
    for y,m in [(.69,1.05),(.88,.98),(h-.385,1.11),(h-.116,1.31)]:lathe(p,[(y,w*m),(y+.047,w*m)],bronze,1,10)
def flag(p,w,d,a):
    def f(u,v):
        return V(p)+polar(a,w*(u-.5),-v*(d-(.58*abs(2*u-1)+.071*sin(27*u)+.07*sin(56*u))*w))+polar(a+pi/2,(.1*sin(u*7+v*2)+v*v*.5)*w)
    rod(f(-.18,0),f(1.18,0),.06,bronze,1)
    for i in range(12):
        for j in range(22):
            c=gold if i in [1,10] or j in [1,18] or abs(2*i-11)+abs(j-8) in [4,5] or i in [5,6] and j in range(5,16) else red
            if j>19 and i in [1,3,8]:continue
            poly([f((i+x)/12,(j+y)/22) for x,y in [(0,0),(0,1),(1,1),(1,0)]],c,9)
start('world')
# distant stratified mountain ridges
for k in range(3):
    n=320;D=92+k*39
    rr=[]
    for i in range(n+1):
        a=(i%n)*T/n; H=(.087+.08*k+.09*sin(7*a+2*k)+.069*sin(14*a-2*k)+.034*sin(37*a)+U(-.019,.019))*D
        H*=.31+.69*min(1,abs(a-pi if False else sin(a))*2.9)
        rr.append([polar(a,D+U(-7,7),H-v*D) for v in (0,.037,.09,.45)])
    for i in range(n):
        for j in range(3):
            a,b=rr[i][j:j+2];d,e=rr[i+1][j:j+2]
            for v in [(a,b,d),(b,d,e)]:poly(v,scale(slate,U(.56,1.3)))
for j in range(26):
    a=T*(j+.4)/26;D=U(44,79)
    if abs(sin(a))<.125 and cos(a)>0:continue
    o=polar(a,D,-4)
    h=U(14,40)
    for i in range(r.randrange(4,10)):
        q=o+pt(U(-6,6),0,U(-6,6))
        spire(q,h*U(.3,1),U(.82,2.51),slate,0 if i>2 else 1)
# two causeways
for radius,amount,height,base in [(37,25,7.85,-5),(60,35,14,-6)]:
    for j in range(amount):
        a=j*T/amount
        if j%9 in (3,4) or abs(sin(a+.12))<.168 and cos(a)>0:continue
        p=polar(a,radius,base);q=polar(a+T/amount,radius,base)
        for v in (p,q):
            rod(v,v+pt(0,height,0),.77,stone,0,8)
        pointed(p+pt(0,height,0),q+pt(0,height,0),4,.829,stone)
        box((p+q)*.5+pt(0,height+4.74,0),((q-p).length+.1,1.5,1.5),stone,0,a+pi/amount)
        if j%2==0:spire(p+pt(0,height+5,0),U(5,13),.952,stone,1)
# colonnade, broken arches
for i in range(18):
    a=(i+.5)*T/18
    if i in (0,17):continue
    p=polar(a,18,0);q=polar(a+T/18,18,0)
    h=6.41 if i not in [3,7,10,11,15] else U(1.53,4.63)
    ruin(p,h,.791)
    if h>6:
        spire(p+pt(0,h,0),U(6,12),.74,slate)
        if i in [1,4,5,8,12,13]:
            pointed(p+pt(0,h-.13,0),q+pt(0,h-.13,0),4.53,.67,stone,True)
            for v in [p.lerp(q,.5)]:
                hoop(v+pt(0,h+2.37,0),.998,.076,trim,0,30)
        if i in [1,16,5,9,13]:flag(p+polar(a,-1,6.6),1.36,4.89,a+pi/2)
# flanking abbeys
for s in [-1,1]:
    p=pt(s*11,0,-26)
    spire(p,25,2,stone,2)
    for k in range(6):spire(p+polar(k*T/6,2.16),U(9,21),.75,stone,1)
    q=pt(s*5.63,0,-23)
    ruin(q,7.3,.57)
    pointed(q+pt(0,6.72,0),p+pt(0,6.72,0),5.186,.55,stone,True)
    spire(q+pt(0,7.3,0),7,.503,stone,1)
# waterline rubble
for i in range(500):
    a=U(0,T);d=U(12.6,25);p=polar(a,d,-.21)
    w=U(.24,1.57)
    lathe(p,[(0,w*1.12),(.47*w,w),(w*U(.5,1.24),.559*w,.727*w,0,w*.219)],scale(stone,U(.54,1.21)),0,6,.18,a)
for i in range(72):
    a=i*T/72;h=U(.068,.24)
    box(polar(a,11.35,h-.2),(.935,.39,.63),scale(stone,U(.65,1.21)),0,a)
    if i%6==3:
        p=polar(a,11.41,.15)
        lathe(p,[(0,.455),(.127,.456),(.202,.334),(.251,.333),(.32,.21),(.805,.186),(.853,.259),(.943,.29),(1.06,.43),(1.12,.45),(1.16,.417)],[slate,stone,bronze,stone,slate,bronze,slate,stone,bronze,iron],0,8)
        for j in range(8):spike(p+polar(j*T/8,.336,1.01),p+polar(j*T/8,.437,1.43),.052,bronze)
        for j in range(11):
            v=p+polar(j*2.4,U(0,.248),1.136)
            spike(v,v+pt(.118,U(.18,.789),0),U(.031,.125),fire if j%3 else ember,2)
        if i%12==3:
            q=p+polar(a,1.07)
            rod(q,q+pt(0,5.316,0),.072,bronze,1)
            spike(q+pt(0,5.28,0),q+pt(0,5.976,0),.161,gold)
            flag(q+pt(0,5.16,0),1.031,3.281,a+pi/2)
# windswept vermilion maple trees
start('trees')
def tree(p,s):
    first=len(vertices)
    def branch(o,vec,w,lv):
        b=o+vec
        mid=o.lerp(b,.49)+pt(U(-.162,.162),U(-.083,.133),U(-.12,.12))*vec.length
        c=(48,32,30)
        rod(o,mid,w,c,0,7,w*.76);rod(mid,b,w*.77,c,0,7,w*.59)
        if lv:
            for j in range(3 if lv>=3 else 2):
                a=U(0,T)
                v=(vec*.39+polar(a,vec.length*U(.42,.82),vec.length*U(-.32,.29)))
                if lv>=3:v.y=vec.length*U(.21,.712)
                if v.length>vec.length*.932:v=v.normalized()*vec.length*.91
                branch(b,v,w*U(.45,.69),lv-1)
        else:
            for j in range(3):
                q=b+polar(U(0,T),U(.1,.86)*s,U(-.14,.375)*s)
                z=U(.572,1.52)*s
                col=r.choice([(125,22,19),(190,28,15),(226,55,19),(255,87,23),(181,24,16)])
                for k in range(28):
                    v=q+polar(U(0,T),z*sqrt(r.random()),U(-.19,.22)*z)
                    u=polar(U(0,T),U(.115,.385)*z,U(-.087,.18)*z)
                    t=polar(U(0,T),.217*z,U(-.217,.213)*z)
                    poly([v-u,v+t,v+u,v-t],scale(col,U(.67,1.16)),4)
    branch(V(p),pt(U(-.94,.941),3.218,U(-.54,.54))*s,.438*s,4)
    for i in range(7):
        a=U(0,T);rod(V(p)+pt(0,.92*s,0),V(p)+polar(a,U(.96,2.254)*s),.306*s,(44,26,25),0,6,.057)
    if p[2]<0:
        side=1 if p[0]>0 else -1
        for j in range(first,len(vertices)):
            x,y,z=vertices[j]
            if side*x<8.8:vertices[j]=(side*(4.54+.484*side*x),y,z)
for x,z,s in [(-10.45,-8.92,1.02),(10,-7.66,1.13),(14,3,1.26),(-13,1,.91),(-6,12,1.14),(8,11,1.03),(1,17,.97)]:tree((x,.02,z),s)
# Keep the eclipse framed between the two old crowns.
start('grass')
for i in range(1050):
    a=U(0,T);d=U(10.294+sin(8*a)*.562,14.085);p=polar(a,d)
    col=r.choice([(107,99,70),(131,125,99),(92,75,48),(180,166,129)])
    for j in range(8):
        o=p+polar(U(0,T),U(0,.382));h=U(.115,.681)
        v=polar(U(0,T),.026)
        tip=o+pt(U(-.073,.289),h,U(-.146,.146))
        poly([o-v,o+v,tip],scale(col,U(.59,1.25)),5)
        if j%4==0:
            poly([tip-v,tip+v,tip+pt(.088,.137,0)],white,5)
for i in range(2750):
    a=U(0,T);d=U(.3,11.15)**.5*3.31;o=polar(a,d,.014)
    if d<6 and r.random()<.75:continue
    v=polar(U(0,T),U(.026,.093));u=pt(v.z*.55,.002,-v.x*.55)
    poly([o+v,o+u,o-v,o-u],r.choice([red,(211,53,17),(231,97,28),(156,31,18)]),4)
exec((root/'ruins.py').read_text('utf-8-sig'))
print('Building scene',flush=True)
def trans(p):return (p[0],-p[2],p[1])
def getMat(k):
    if k not in mats:
        mat=bpy.data.materials.new('Moon_'+str(k))
        mat.use_nodes=True
        nodes=mat.node_tree.nodes;links=mat.node_tree.links;bs=nodes.get('Principled BSDF')
        col=nodes.new('ShaderNodeVertexColor');col.layer_name='Pigment';col.location=(-260,285)
        links.new(col.outputs[0],bs.inputs['Base Color'])
        bs.inputs['Metallic'].default_value=.84 if k==1 else .1
        bs.inputs['Roughness'].default_value=.29 if k==1 else .72
        if k==2:
            links.new(col.outputs[0],bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=5
        mats[k]=mat
    return mats[k]
import numpy as np
def assemble(name,data):
    vs,fs,cs,ms=data
    me=bpy.data.meshes.new(name)
    me.from_pydata(list(map(trans,vs)),[],fs);me.update()
    for i in range(10):me.materials.append(getMat(i))
    me.polygons.foreach_set('material_index',np.array(ms,np.int32))
    col=me.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='CORNER')
    c=np.array(cs,np.float32)/255
    rgba=np.ones((len(fs),4),np.float32);rgba[:,:3]=c
    arr=np.repeat(rgba,list(map(len,fs)),axis=0)
    col.data.foreach_set('color_srgb',arr.ravel())
    ob=bpy.data.objects.new(name,me);sc.collection.objects.link(ob)
    p,parent=pivots[name]
    if parent:ob.parent=bpy.data.objects[parent]
    ob.location=trans(p)
    return ob
def export():
    # bake the final Blender meshes to interleaved WebGL vertex buffers
    head={};chunks=[]
    for name,(vs,fs,cs,ms) in parts.items():
        ob=bpy.data.objects[name];me=ob.data;me.calc_loop_triangles()
        n=len(me.loop_triangles)
        v=np.empty((len(vs),3),np.float32);me.vertices.foreach_get('co',v.ravel())
        idx=np.empty((n,3),np.int32);me.loop_triangles.foreach_get('vertices',idx.ravel())
        pc=np.empty(n,np.int32);me.loop_triangles.foreach_get('polygon_index',pc)
        p=v[idx.ravel()][:,[0,2,1]];p[:,2]*=-1
        normal=np.empty((n,3),np.float32);me.loop_triangles.foreach_get('normal',normal.ravel())
        normal=normal[:,[0,2,1]];normal[:,2]*=-1
        data=np.zeros((3*n,20),np.uint8)
        data[:,:12]=np.ascontiguousarray(p).view(np.uint8)
        data[:,12:15]=np.repeat((normal*127).astype(np.int8),3,axis=0)
        data[:,16:19]=np.repeat(np.array(cs,np.uint8)[pc],3,axis=0)
        data[:,19]=np.repeat(np.array(ms,np.uint8)[pc],3)
        chunks.append(data.tobytes())
        head[name]=[n*3,*pivots[name]]
    with gzip.open(root/'scene.bin.gz','wb',compresslevel=6) as f:
        b=json.dumps(head).encode();f.write(struct.pack('<I',len(b)));f.write(b)
        for data in chunks:f.write(data)
    print('Triangles',sum(a[0] for a in head.values())//3,flush=True)
for name,data in parts.items():assemble(name,data)
export()
for k,xyz,s in [('hero',(0,0,6.5),1),('sentinel',(-4,0,-3),1.31),('oracle',(0,0,-5),1.91),('shade',(4,0,-3),1.38)]:
    body=bpy.data.objects[k+'_body'];body.location=trans((xyz[0],.96*s,xyz[2]));body.scale=(s,s,s)
    if k!='hero':body.rotation_euler[2]=pi
    for side in ['L','R']:
        bpy.data.objects[k+'_arm'+side].rotation_euler[1]=-.16 if side=='R' else .16
        bpy.data.objects[k+'_fore'+side].rotation_euler[0]=.32
    bpy.data.objects[k+'_blade'].rotation_euler[0]=-.7
bpy.ops.mesh.primitive_cylinder_add(vertices=144,radius=11.35,depth=.166,location=(0,0,-.091))
floor=bpy.context.object;floor.name='Astrolabe | game uses realtime reflection shader'
mt=bpy.data.materials.new('Obsidian');mt.diffuse_color=(.048,.089,.107,1);mt.metallic=.712;mt.roughness=.233;floor.data.materials.append(mt)
for rad in (1.1,3.1,3.23,7.5,8,9.95,10):
    bpy.ops.mesh.primitive_torus_add(major_segments=120,minor_segments=5,major_radius=rad,minor_radius=.021)
    ob=bpy.context.object;ob.data.materials.append(mt if rad==1.1 else bpy.data.materials.get('Brass') or bpy.data.materials.new('Brass'));ob.data.materials[0].diffuse_color=(.53,.271,.061,1)
sc.world=bpy.data.worlds.new('Dusk');sc.world.color=(.238,.347,.399)
bpy.ops.object.light_add(type='SUN',location=(0,3,12));sun=bpy.context.object;sun.rotation_euler=(1.054,.53,0);sun.data.energy=4
bpy.ops.object.camera_add(location=(1,-10,1.63));cam=bpy.context.object;cam.rotation_euler=(V((0,1,2.16))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=27;sc.camera=cam
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        space=area.spaces.active;space.shading.color_type='VERTEX';space.shading.show_cavity=True;space.overlay.show_overlays=False;space.region_3d.view_perspective='CAMERA'
sc.render.engine='CYCLES';sc.cycles.samples=12
bpy.ops.wm.save_as_mainfile(filepath=str(root/'AshMoon.blend'),compress=True)

