# Wax-white crescent cut from an irregular brush path. Each strip follows the solved cloth.
bone=(255,241,203)
for j in range(66):
    def moon(q,f):
        t=q/66
        a=-.24*pi+1.679*pi*t
        w=sin(pi*t)**1.56*(.072+.003*sin(q*1.51))
        rad=.185+.007*sin(t*11)+.002*cos(t*91)-w*f
        return (.006+rad*sin(a)/.337,.347+rad*cos(a)/1.18)
    for a,b in [(.0,.26),(.26,.63),(.63,1)]:
        stitch([moon(j,a),moon(j+1,a),moon(j+1,b),moon(j,b)],bone,.006)
    if j%9 not in (1,2) and j>3 and j<61:
        stitch([moon(j,-.16),moon(j+1,-.16),moon(j+1,-.066),moon(j,-.066)],lumen,.006)
def star(x,y,s):
    drop(x,y,.029*s,.089*s,bone)
    drop(x,y,.176*s,.011*s,bone)
star(-.112,.312,1.131);star(-.302,.369,.384)
star(.025,.549,.666)
for s in [-1,1]:
    for j in range(4):
        x=s*(.164*j+.086);y=.71-.038*j
        seam([(x+s*.144*t,y+.114*t-.07*t*t) for t in [i/8 for i in range(9)]],.008-j*.001,bone)
    for j in range(4):
        x=s*(.176*j+.132);y=.747-.021*j
        drop(x,y,.047,.062,lumen);drop(x,y,.028,.043,bone)
    seam([(s*(.07+t*.83),.164-.098*t*t) for t in [j/28 for j in range(29)]],.006,lumen)

