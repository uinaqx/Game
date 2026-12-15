"""Score and Foley for the surface and the southern islands."""
from instruments import R, tau, rng, np, signal, hz, mix, times, noise, write, pluck, bell, drum, wind
# Four original arrangements. A shared five-note ferry call, inverted for the archive.
def score(name,bpm,bass,melody,style):
    beat=60/bpm;w=np.zeros((round(R*len(bass)*beat*4),2),np.float32)
    for bar,base in enumerate(bass):
        z=bar*4
        for k,n in enumerate((base,base+7,base+12)):
            mix(w,wind(hz(n),beat*3.96,True),(z+.04*k)*beat,[.27,.15,.136][k],[-.376,.32,.591][k])
        if bar%4==0:mix(w,bell(hz(base+24),4.8),z*beat,.184,-.47)
        if style in (0,2,3):
            notes=[0,7,12,19,16 if base in (41,43,46,48) else 15,19,12,7]
            for j in range(8):
                if style==2 and j%3==1:continue
                mix(w,pluck(hz(base+notes[j]+12),beat*1.53),beat*(z+j*.5+.014*rng.random()),(.19 if j%4==0 else .094)*(.81+.18*np.cos(.61*bar)),(-1)**j*.5)
        if style==1:
            for j in range(4):
                mix(w,pluck(hz(base+[0,7,12,19][j]),beat*1.31),beat*(z+j+.03),.214,-.41)
            mix(w,bell(hz(base+31),3.16),beat*(z+2.5),.079,.47)
        if style>=2:
            hits=[0,1.5,2.5] if bar%2==0 else [0,.75,2,3,3.5]
            if style==3:hits+=[.5,1.25,2.75]
            for j,b in enumerate(hits):
                mix(w,drum(48 if j==0 else 89),beat*(z+b),.83 if j==0 else .38,(-1)**j*.31)
            for k in range(4):
                n=base+[12,7,19,7][k]
                mix(w,wind(hz(n),beat*.55),beat*(z+k),.215,.21)
        phrase=melody[bar%len(melody)]
        for n,start,dur in phrase:
            delay=(z+start+.037)*beat
            if style==0 and bar<4 or style==1:
                mix(w,pluck(hz(n),dur*beat,1),delay,.36,-.22)
                if bar%2==1:mix(w,bell(hz(n+12),dur*beat+.47),delay+.23,.073,.31)
            else:
                mix(w,wind(hz(n),dur*beat),delay,.294,-.174)
                mix(w,pluck(hz(n-12),dur*beat),delay-.02,.242,.143)
                if bar>7:mix(w,wind(hz(n-12),dur*beat,True),delay+.091,.204,.52)
    write(name,w,.122,.393,True,'128k')
ori=[[(69,0,1),(72,1.5,.5),(74,2,1.93)],[(76,0,2.4),(74,2.7,.92)],[(69,.5,.75),(67,1.5,1.9)],[(62,0,3.21)],
     [(69,.5,.73),(72,1.25,.67),(76,2,1.24),(79,3.41,.436)],[(74,0,2.18),(72,2.5,.66),(69,3.25,.467)],[(67,0,1.35),(65,1.5,.51),(62,2.41,1.12)],[]]
chords=[38,41,43,38,45,41,36,38,34,41,36,38,45,41,43,38]
song=[[(74,0,1.74),(76,2,1.41)],[(79,0,2.7),(76,3,.65)],[(72,0,.91),(74,1,2.45)],[(69,0,1.41),(67,1.5,.69),(65,2.5,1.23)],
      [(67,0,.75),(69,1,1.35),(72,2.5,.937)],[(74,0,3.22)],[(69,.5,1.2),(67,2,.725)],[(62,0,3.314)]]
score('harbor',78,chords,ori,0)
score('letters',67,chords[::-1],song,1)
score('tempest',126,chords*2,ori[::-1],3)
score('sunward',89,chords,song,2)
# Foley on individually cut stems. Legacy recordings may be switched off at any time.
def impact(name,dur,power,ringHz,low,whoosh=0,hits=1):
    w=np.zeros((round(R*dur),2),np.float32)
    for j in range(hits):
        time=(.63*dur*j/(hits-1)) if hits>1 else 0
        span=dur-time;pan=(-1)**j*.23
        water=times(span)
        if whoosh:
            t=water;peak=min(.164,dur*.191)
            z=np.exp(-((t-peak)/(.831*peak))**2)*noise(t,126,1060)+.471*noise(t,912,6350)*np.exp(-((t-peak*1.41)/peak)**2)
            mix(w,z*np.clip(t*171,0,1),time,.69*whoosh,-pan,False)
        if power:mix(w,drum(low+j*2),time+min(.096,whoosh*.087),power,pan,False)
        if ringHz:mix(w,bell(ringHz*(1+j*.177),span),time,.73,pan,False)
    write('ink_'+name,w,.138 if power else .102,.219,False,'96k')
for data in [
 ('cue',.86,.13,933,133),('parry',1.15,1.4,794,69,.46),('block',.53,.97,313,108,.21),
 ('swing',.38,0,0,80,1),('hit',.412,1.06,553,83,.387),('crush',.94,1.8,121,46,.61),
 ('nav',.371,.19,634,144),('spark',.672,.69,863,94,.68),('surge',.97,1.02,452,75,1.1,2),
 ('shot',.689,.215,1171,117,1.24),('ascent',1.68,.4,374,77,.71,4),('shower',1.91,1.249,736,56,1.06,8),
 ('bell',3.91,.174,163,51),('rest',2.21,.135,356,51,.24,2),('paper',.46,0,0,64,.14),
 ('beast',1.12,1.03,83,62,.92),('victory',3.32,.44,294,70,.57,3)]:
    impact(*data)
# Loop seamlessly using FFT-domain coloured noise and slowly varying amplitude.
for name,rain in [('breeze',False),('rainfall',True)]:
    t=times(15)
    w=np.zeros((len(t),2),np.float32)
    for i in (0,1):
        w[:,i]=noise(t,101,1871 if rain else 432)*(.31+.094*np.sin(t*tau/5+i)+.05*np.sin(t*tau/3))
        if rain:w[:,i]+=.12*noise(t,1550,5600)
    for j in range(262 if rain else 12):
        z=times(.184)
        a=np.sin(tau*rng.uniform(588,1939)*(z-1.21*z*z))*np.exp(-z*43)
        mix(w,a,rng.uniform(.01,14.94),rng.uniform(.087,.415),rng.uniform(-.94,.94))
    write(name,w,.041,.136,True,'80k')
