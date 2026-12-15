"""Original music and Foley made with additive synthesis and filtered impulses.
Only NumPy, SciPy and FFmpeg are needed. No input samples are read.
"""
from pathlib import Path
import subprocess
import numpy as np
from scipy import signal
out=Path(__file__).resolve().parents[1]/'orchestra'
out.mkdir(exist_ok=True)
R=32000; tau=np.pi*2; rng=np.random.default_rng(4309)
def times(sec):return np.arange(round(R*sec),dtype=np.float32)/R
def hz(note):return 440*2**((note-69)/12)
def noise(t,lo=65,hi=6200):
    a=signal.sosfilt(signal.butter(2,(lo,hi),fs=R,btype='bandpass',output='sos'),rng.normal(0,1,t.shape))
    return a/(np.std(a)+1e-5)
def echo(x,room,loop):
    c=np.zeros_like(x)
    for i in (0,1):
        t=times(2.76)
        h=noise(t,154,4780)*np.clip((t-.021)*41,0,1)*np.exp(-3*t)
        h/=np.linalg.norm(h)
        for d,g in [(49,.32),(81,.24),(156,.17),(338,.13)]:h[(d+i*11)*32]+=g
        wet=signal.fftconvolve(x[:,i],h)
        c[:,i]=x[:,i]+wet[:len(x)]*room
        if loop:c[:len(wet)-len(x),i]+=wet[len(x):]*room
    return c
def write(name,w,volume=.114,room=.23,loop=False,rate='112k'):
    w=echo(w,room,loop)
    w*=min(volume/(np.std(w)+1e-7),1.45/np.max(abs(w)))
    if not loop:
        n=min(int(R*.082),len(w)//4);w[-n:]*=np.linspace(1,0,n)[:,None]
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(R),'-ac','2','-i','-','-c:a','libopus','-b:a',rate,str(out/(name+'.ogg'))],input=(np.tanh(w)*.94).astype('<f4').tobytes(),check=True)
    print(name,round(len(w)/R,1),flush=True)
def mix(w,z,time,v,pan=0,loop=True):
    i=int(R*time)%len(w);n=min(len(z),len(w)-i)
    g=np.sqrt([1-pan,1+pan])*v
    w[i:i+n]+=z[:n,None]*g
    if loop and n<len(z):w[:len(z)-n]+=z[n:,None]*g
def pluck(f,d,bend=0):
    t=times(d+.43)
    # Dispersive strings and a slight upward press near the release.
    wave=noise(t,800,5300)*.14*np.exp(-t*95)
    p=f*tau*(t-.00081*np.exp(-31*t)+bend*.0018*np.sin(10*t)*np.clip(t*5,0,1))
    for k in range(1,13):
        env=np.exp(-t*(2.5/d+.591*(k-1)))
        wave+=np.sin(p*k*(1+.00014*k*k)+.017*k)*env*(np.sin(k*.723)+.65)/k**1.13
    return wave*np.minimum(1,t*544)*np.clip((d+.43-t)*3.8,0,1)
def wind(f,d,choir=False):
    t=times(d+.48)
    env=np.minimum(1,t/(.38 if choir else .14))**1.47*np.clip((d+.48-t)*1.81,0,1)**1.48
    wave=noise(t,1800,3600)*(.021 if choir else .045)
    for i in range(4 if choir else 2):
        vib=np.sin((29.5+.88*i)*t+i)*np.clip(t*2-.1,0,1)*.000166
        ph=tau*f*(.998+i*.0016)*(t+vib+.00103*np.exp(-t*15.4))+.021*i
        for k in range(1,12 if choir else 5):
            power=1/k**1.63 if not choir else .58/k+np.exp(-((k*f-713)/188)**2)*.691+.264*np.exp(-((k*f-1202)/243)**2)
            wave+=np.sin(k*ph+k*i*.755)*power*(.44 if choir else .65)
    return wave*env*(.92-.076*np.cos(6.5*t))
def bell(f,d):
    t=times(d);z=np.zeros_like(t)
    for i,(q,v) in enumerate([(1,.727),(2,.517),(2.398,.29),(3.146,.28),(4.14,.201),(5.4,.118),(6.8,.081)]):
        ph=tau*q*f*t
        z+=v*(np.sin(ph)+.37*np.sin(ph*1.002))*np.exp(-(5+i*.618)*t/d)
    return z*np.minimum(1,t*534)
def drum(f):
    t=times(1.43);a=np.minimum(1,t*909)
    return a*((np.sin(tau*(f*t-1.81*np.exp(-49*t)))+.38*np.sin(tau*1.638*f*t))*np.exp(-t*5.78)+
        noise(t,116,799)*.471*np.exp(-t*19.1)+.218*noise(t,760,3621)*np.exp(-t*46))
