# Original score and character voice effects. Python, numpy, FFmpeg.
from pathlib import Path
import numpy as np, json, wave, subprocess,os,math
p=Path(__file__).resolve().parent/'sound';p.mkdir(exist_ok=True)
ff=os.environ.get('FFMPEG','ffmpeg')
R=32000; rng=np.random.default_rng(761); pi=np.pi
def T(n):return np.arange(int(n*R),dtype=np.float32)/R
def noise(t,low,high):
    f=np.fft.rfftfreq(len(t),1/R)
    return np.fft.irfft(np.fft.rfft(rng.normal(size=len(t)))*np.exp(-(f/high)**4)*(1-np.exp(-(f/low)**2)),n=len(t))
def room(x,dry=.6,seconds=3.9,loop=True):
    t=T(seconds); l=len(t); o=[]
    for j in range(2):
        impulse=noise(t,105,3900)*np.exp(-t*6/seconds)*np.minimum(1,np.maximum(0,(t-.023)*35))
        impulse=impulse/np.linalg.norm(impulse)
        for k,g in [(.038,.41),(.094,.32),(.153,.29),(.282,.21)]:impulse[int((k+j*.011)*R)]+=g
        length=len(x)+l
        n=1<<(length-1).bit_length()
        y=np.fft.irfft(np.fft.rfft(x[:,j],n=n)*np.fft.rfft(impulse,n=n),n=n)[:length]*(1-dry)
        y[:len(x)]+=x[:,j]*dry
        if loop:y[:l]+=y[len(x):];y=y[:len(x)]
        o.append(y)
    return np.stack(o,axis=1)
def save(name,x,rate='112k',voice=False):
    loud=np.sqrt(np.mean(x*x));print(name,round(len(x)/R,1),flush=True)
    x=np.tanh(x*(.17 if voice else .145)/max(.0001,loud))
    subprocess.run([ff,'-loglevel','error','-y','-f','s16le','-ar',str(R),'-ac','2','-i','-','-c:a','libopus','-b:a',rate,'-application','audio',str(p/(name+'.ogg'))],input=(x*32000).astype('<i2').tobytes(),check=True)
def dub():
    for name,role,actor,words in json.loads((p.parent/'lines.json').read_text('utf-8-sig')):
        with wave.open(str(p/(name+'.wav'))) as f:
            raw=np.frombuffer(f.readframes(f.getnframes()),'<i2')/32768;sr=f.getframerate()
        ix=np.where(abs(raw)>.005)[0]; raw=raw[max(0,ix[0]-2800):ix[-1]+1800]
        ratio={'晦':.793,'渡鸦':.956,'凛':.91,'弦':.923,'潮声':1.015,'守塔人':.812,'归火者':1.07}[actor]
        t=T(len(raw)/sr/ratio+.16)
        def voice(r,delay):return np.interp((t-delay)*r*sr*ratio,np.arange(len(raw)),raw,left=0,right=0)
        a=voice(1,.03); boss=actor in ['晦','凛']; w=.34 if boss else .112
        breath=noise(t,1700,6500)*np.sqrt(np.convolve(a*a,np.ones(460)/460,'same'))*.18
        x=np.stack([a+breath+w*voice(.994-j*.003,.048+j*.017)+(.26 if boss else .055)*voice(.749,.091+j*.035) for j in range(2)],axis=1)
        x=room(x,.68 if boss else .745,2.4,False)
        save(name,x,'72k',True)
def track(key,tempo,prog,melod,level):
    beat=60/tempo
    out=np.zeros((round(R*len(prog)*beat*4),2),np.float32)
    def mix(x,b,g,pan=0):
        i=round((b*beat)*R)%len(out)
        xx=np.stack([x*g*np.sqrt(1-pan),x*g*np.sqrt(1+pan)],axis=1)
        k=min(len(out)-i,len(x));out[i:i+k]+=xx[:k]
        if k<len(x):out[:len(x)-k]+=xx[k:]
    def note(ins,m,b,d,g,pan=0):
        sec=d*beat
        attack,release,harm,detunes={'cello':(.16,.43,11,3),'viola':(.42,.63,14,4),'horn':(.165,.52,10,2),'choir':(.52,.89,16,4),'spic':(.033,.122,9,2),'bass':(.23,.43,5,2)}[ins]
        t=T(sec+release);f=440*2**((m-69)/12)
        e=np.clip(t/min(sec*.45,attack),0,1)**.88*np.clip((sec+release-t)/release,0,1)**1.62
        e*=.82+.18*np.sin(t*pi/sec)
        if ins=='spic':e*=np.exp(-t*7)
        if ins=='horn':e*=1-.32*np.cos(t*3.3)
        v=np.zeros_like(t)
        for j in range(detunes):
            vibrato=np.sin(t*rng.uniform(26,34)+rng.uniform(0,6))
            phase=(f*rng.uniform(.9955,1.0045)*(t+.000105*vibrato*np.minimum(1,t*3)+.00023*np.sin(5*t+j)))*2*pi+rng.uniform(0,6)
            for k in range(1,harm+1):
                fq=k*f
                if fq>6700:continue
                h=k**(-1.21)
                if ins=='choir':h=.24/k+.74*np.exp(-((fq-695)/182)**2)+.35*np.exp(-((fq-1150)/207)**2)+.14*np.exp(-((fq-2590)/243)**2)
                if ins=='horn':h=k**-.67*np.exp(-fq/1510)
                if ins=='viola' or ins=='cello':h=k**(-.94)*(.8+.65*np.exp(-((fq-790)/220)**2))
                v+=np.sin(k*phase+j*k*.58)*h
        mix(v/np.sqrt(detunes)*e,b,g,pan)
    def drum(b,g,small=False):
        t=T(1.73); k=1.91 if small else 1
        v=np.sin(2*pi*k*(46*t-2.8*t*t-1.66*np.exp(-35*t)))*np.exp(-t*4.8)
        v+=np.sin(2*pi*k*81*t)*.56*np.exp(-t*6)+noise(t,105,2100)*1.48*np.exp(-t*9.13)
        v+=noise(t,810,5600)*.51*np.exp(-t*24)
        mix(v*np.minimum(1,t*488),b,g,rng.uniform(-.27,.27))
    for i,ch in enumerate(prog):
        b=i*4; root,third,fifth=ch;power=.8+.2*np.sin(i*2.1)
        note('bass',root-12,b,4,.51);note('cello',root,b,3.87,.33,-.28)
        for k,m in enumerate(ch):
            note('viola',m+12,b+.055*k,4,.124,[-.73,.43,.82][k])
            if level>1 or i%8>=4:note('choir',m+12,b+.11*k,3.99,.11+.025*level,[-.5,.66,-.16][k])
        if level:
            for k in range(8):
                note('spic',[root,fifth,third+12,fifth,root,root+12,fifth,third+12][k]+(12 if level==2 and k%3==1 else 0),b+.5*k,.455,[.47,.24,.22,.38,.17,.29,.345,.24][k],.46 if k%2 else -.6)
            for k in ([0,1.5,2.75,3.5] if level==2 else [0,2.5] if i%2 else [0,1.5,3]):
                drum(b+k,1.6 if not k else .89,k in (1.5,3.5))
            if i%4==3:
                for k in range(4):drum(b+3+k/4,.42+.16*k,True)
            if level==2:note('horn',fifth,b+1.5,2,.28,.54)
        elif i%4==0:drum(b,1.07)
        if i%4==0:
            t=T(6.5)
            mix((noise(t,54,354)*.9+noise(t,2500,6100)*.098)*np.exp(-abs(t-1.82)*1.27),b-1.82/beat,1)
        for off,m,d in melod[i%len(melod)]:
            note('horn' if level else 'cello',m,b+off,d,.41*power,.09)
            if i>=8 or level==2:note('viola',m+12,b+off,d,.166,-.38)
    save(key,room(out,.61 if level else .517))
if __name__=='__main__':
    dub()
    d=(38,41,45);b=(34,38,41);a=(33,37,40);c=(36,40,43);g=(31,34,38);e=(39,43,46);f=(41,45,48)
    motif=[[(0,57,2.67),(3,55,.78)],[(0,53,1.38),(1.5,52,.43),(2,50,2)],[(0,48,2),(2,52,1),(3,55,1)],[(0,57,3.7)],[(0,58,2.67),(3,57,.8)],[(0,55,1.5),(1.5,53,.45),(2,52,1.97)],[(0,50,1.3),(1.5,49,.5),(2,45,1.7)],[(0,50,3)]]
    war=[[(0,50,1.44),(1.5,57,.39),(2,62,1.79)],[(0,60,.87),(1,58,.91),(2,57,1.7)],[(0,55,.81),(1,53,.49),(1.5,52,1.2),(3,48,.73)],[(0,49,2.4),(2.5,52,1.3)],[(0,53,2.7),(3,57,.87)],[(0,58,1.5),(1.5,57,.46),(2,55,1.9)],[(0,53,1.9),(2,52,1.45)],[(0,49,2.3),(2.5,45,.85)]]
    track('estuary',72,[d,b,c,d,b,g,a,d,d,b,c,f,g,b,a,d],motif,0)
    track('pursuit',112,[d,b,c,a,d,g,b,a,d,b,c,a,f,g,b,a],war,1)
    track('coronation',136,[d,e,c,a,b,g,d,a,d,b,g,a,f,g,b,a],war[:4]+motif[4:],2)

