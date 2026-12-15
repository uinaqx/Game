"""Score for The Eighth Row. Synthesized at source; no sample packs or TTS models needed."""
from instruments import R, tau, rng, np, signal, hz, mix, times, noise, write, pluck, bell, drum, wind
def glass(n,d,harm=.44):
    t=times(d)
    p=hz(n)*tau*(t+.000136*np.sin(t*23)+.00167*np.exp(-t*37))
    v=0
    for i,r in enumerate([1,1.0017,1.999,2.027,3.091,4.077,5.314]):
        v+=np.sin(r*p+.51*i)*(harm**(i/2))*np.exp(-(4.711+i*.97)*t/d)
    return v*np.minimum(1,93*t)*np.clip((d-t)*8,0,1)
def bowl(n,d):
    t=times(d+.57)
    ph=tau*hz(n)*(t-.000371*np.sin(5.13*t)+.0015*np.exp(-6*t))
    z=np.sin(ph)+.351*np.sin(ph*1.999)+.216*np.sin(ph*2.03)+.141*np.sin(ph*2.761)
    return z*(.83+.17*np.sin(t*2.74))*np.sin(t/d*np.pi*.89).clip(0,1)*np.clip((d+.57-t)*2.51,0,1)
def reverseBell(n,d):return glass(n,d,.29)[::-1]
def echoPrint(w):
    for i,s in enumerate([.41,.63,.97]):
        delayed=np.roll(w.copy(),round(R*s),axis=0)
        w+=delayed[:,::-1]*[.181,.099,.047][i]
def shallow():
    s=60/88
    root=[38,34,36,33,38,41,43,45,34,36,38,38,31,34,36,38,43,38,33,38]
    w=np.zeros((round(len(root)*6*s*R),2),np.float32)
    # Twin arched phrases; the upper answer arrives a beat late in the second half.
    aria=[[(69,.25,1.32),(72,2.5,.83),(76,3.5,2.19)],[(74,.46,3.3),(70,4.5,1.32)],
          [(67,.5,2.31),(69,3.,1),(72,4,1.32)],[(69,.52,4.13)],
          [(74,1.5,2.24),(76,4,.63),(77,4.77,1.14)],[(81,.5,2.91),(77,4.5,1.32)],
          [(74,.25,1.74),(70,2.5,.91),(69,4,1.32)],[(69,0,3.39)]]
    for j,n in enumerate(root):
        at=j*6
        mix(w,bowl(n,s*6.2),s*at,.261,.07)
        mix(w,bowl(n+7,s*4.12),s*(at+2.02),.165,.43)
        mix(w,wind(hz(n+12),s*4.5,True),s*(at+.47),.151,-.58)
        for k,interval in enumerate([0,7,12,7,19,12]):
            if j%4==3 and k>2:continue
            mix(w,glass(n+12+interval,2.84),s*(at+k),[.181,.084,.057,.083,.046,.053][k],-.51+k*.18)
        if j%4==0:mix(w,reverseBell(n+31,2.44),s*at-2.44,.136,.61)
        if j<2:continue
        for pitch,delay,length in aria[(j-2)%8]:
            u=(at+delay+(0 if j<10 else .42))*s
            if j<10 or j>=18:
                mix(w,pluck(hz(pitch),length*s,1),u,.29,-.221)
                mix(w,glass(pitch+12,2.31),u+.06,.067,.35)
            else:
                mix(w,wind(hz(pitch),length*s),u,.31,-.17)
                mix(w,glass(pitch-12,3.71),u+.177,.061,.151)
    echoPrint(w);write('subsea',w,.113,.391,True)
def deep():
    # The register's stamps fall in groups of 3+2+2. A 4/4 bar answers every fourth measure.
    notes=[38,36,34,33,38,41,43,45,31,34,36,33,38,45,34,36,38,29,31,36,38,43,45,38,34,36,38,33,31,34,33,38]
    lead=[[74,69,72,74],[72,67,70,72],[70,65,69,70],[69,64,72,76],[77,76,74,69],[72,77,81,79],[79,77,74,70],[69,72,76,69]]
    s=60/204
    size=sum(8 if i%4==3 else 7 for i in range(len(notes)))
    w=np.zeros((round(R*s*size),2),np.float32);at=0
    for j,n in enumerate(notes):
        count=8 if j%4==3 else 7
        mix(w,bowl(n,count*s),at*s,.41,.19)
        mix(w,wind(hz(n+12),count*s,True),at*s,.207,-.53)
        for k in range(count):
            down=k in [0,3,5] or k==7
            if k!=2:mix(w,drum(43 if k==0 else 89 if down else 146),s*(at+k),.784 if down else .16,.214*(-1)**k)
            if k==1 or k==4:mix(w,drum(162),s*(at+k+.5),.19,.563)
            pitch=n+[0,7,12,7,0,7,19,12][k]
            mix(w,pluck(hz(pitch),.52),s*(at+k+.061),.31 if down else .21,-.246)
            if down:mix(w,pluck(hz(pitch+12),.93),s*(at+k+.147),.163,.336)
        if j%8 in [0,3,4,7]:mix(w,bell(hz(n+24),2.45),s*at,.173,.531)
        for k,m in enumerate(lead[j%8]):
            offset=[0,1.47,3.,5.][k]
            if j<8 and k==1:continue
            if j<8 or 16<=j<24:
                mix(w,glass(m-12,1.44,.62),s*(at+offset),.213,-.424)
                mix(w,pluck(hz(m),.81,.37),s*(at+offset),.278,.214)
            else:
                mix(w,wind(hz(m),(.83 if k==1 else 1.46)*s),s*(at+offset),.317,.061)
                mix(w,glass(m,1.27),s*(at+offset),.211,-.424)
        at+=count
    write('undertow',w,.139,.212,True)
def backdrop():
    t=times(21);w=np.zeros((len(t),2),np.float32)
    for i in (0,1):
        v=noise(t,47,221)*(.773+.18*np.cos(t*tau/7))+.071*noise(t,491,1477)
        v*=np.minimum(1,t*2.3)*np.clip((21-t)*1.94,0,1)
        w[:,i]+=v
    for j in range(163):
        t=times(rng.uniform(.086,.196))
        z=np.sin(tau*rng.uniform(297,1391)*(t+t*t*1.49))*np.exp(-t*36)*np.minimum(1,t*417)
        mix(w,z,rng.uniform(0,21),rng.uniform(.083,.38),rng.uniform(-.94,.94))
    for k in [0,8]:mix(w,bowl(43+k,8),k+.14,.148,.3)
    write('undersea',w,.049,.33,True,'80k')
    w=np.zeros((R,2),np.float32)
    mix(w,glass(93,.728,.51),0,.68,-.267)
    mix(w,bell(hz(105),.53),.086,.25,.24)
    write('ink_prism',w,.087,.31)
if __name__=='__main__':
    shallow();deep();backdrop()
