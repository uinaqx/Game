"""Create compact local effects and beds from the original Sound masters.

These are in-game edits, not a runtime synthesizer. Rerunning the optional
editor needs access to the original private WAV files for this production.
"""
import numpy as np
from scipy.io import wavfile
from scipy import signal
from pathlib import Path
from functools import lru_cache
import subprocess,sys
from screenplay import GAME
USER=Path(sys.argv[1])
TARGET=GAME/'sound'
HZ=32000
@lru_cache(maxsize=6)
def read(k):
    sr,x=wavfile.read(USER/(k+'.wav'))
    return signal.resample_poly(x.astype(np.float64)/32768.,HZ,sr,axis=0)
def cut(source,start,stop,speed=1.,at=0.):
    x=read(source)[round(start*HZ):round(stop*HZ)]
    x=x.mean(axis=1)
    if speed!=1.:x=signal.resample(x,round(len(x)/speed))
    x=x.copy()
    for n,side in [(23,1),(min(1115,len(x)//5),-1)]:x[::side][:n]*=np.sin(np.linspace(0,np.pi*.5,n))**2
    return np.r_[np.zeros(round(HZ*at)),x/(np.max(abs(x))+.0001)]
def blend(*pairs):
    result=np.zeros(max([len(x) for x,gain in pairs]))
    for x,gain in pairs:result[:len(x)]+=x*gain
    return result
def rms(x):return float(np.sqrt(np.mean(x*x)))
def wrap(x,overlap):
    n=round(overlap*HZ)
    a=(.5-.5*np.cos(np.linspace(0,np.pi,n)))[:,None]
    return np.vstack([x[n:-n],x[-n:]*(1-a)+x[:n]*a])
def export(k,x,bed=False):
    if not bed:
        x=signal.sosfilt(signal.butter(2,49,fs=HZ,btype='high',output='sos'),x)
        x=.82*np.tanh(x*min(.234/rms(x),1.24/np.max(abs(x))))
    else:
        x=.88*np.tanh(x*.141/rms(x))
    name=TARGET/(k+'.ogg')
    channels='2' if x.ndim==2 else '1'
    subprocess.run(['ffmpeg','-y','-nostdin','-loglevel','error','-f','f32le','-ar',str(HZ),'-ac',channels,'-i','pipe:0','-c:a','libvorbis','-q:a','3.5' if bed else '4.2',str(name)],input=x.astype('<f4').tobytes(),check=True)
    if not bed:review.extend([x,np.zeros(5500)])
    print(k,round(len(x)/HZ,3),round(rms(x),3))
review=[]
shots={
'lighter':('hinge',3.72,4.22),'shut':('hinge',.94,1.34),
'pistol':('breach',5.966,6.94,1.16),'rifle':('breach',1.468,2.2,1.12),
'knife_out':('swap',6.077,6.602,1.18),'latch':('swap',5.329,5.75),
'slide':('swap',6.092,6.711,.84),'static':('murmur',.38,1.31),'short':('murmur',3.55,4.36,1.12),
'tone':('pulse',.294,.66),'scan':('signal',2.679,3.18),'alarm':('signal',4.279,5.2,1.26),
'burn':('pulse',6.07,7.87),'door':('door',1.25,4.61,1.25),'endstop':('door',.597,1.23,.86),
'ring1':('floor',.966,1.275),'ring2':('floor',1.079,1.29),'ring3':('floor',1.491,1.85),
'snap':('rig',.423,.738),'place':('fall',4.92,5.5,1.14),'clap':('hands',2.752,3.25),'water':('rig',4.59,4.94,.79),
'step':('footing',4.966,5.34,.86),'step_b':('footing',5.54,5.94,1.05),'wet':('footing',1.25,1.52,1.16),'wet_b':('footing',1.609,1.898,1.22),
'gasp':('breathing',6.85,8.16,.86),'breath':('breathing',4.47,5.52,.9),
'pat':('fall',.422,.971,1.4),'gear':('gear',6.01,6.4,1.09),'pocket':('gear',8.71,9.68),'cloth':('gear',.061,.95),
'metal':('shatter',2.631,3.34,1.06),'chips':('shatter',5.465,6.45),
'ui':('signal',.159,.473,1.39),'radio':('signal',1.47,1.90,.74),
'tick':('signal',4.785,5.2,1.55)}
# Small moving sounds mixed from the Sound recordings of the hinge, air
# and discharging device. The flame dies away without a mechanical tail.
def soften(x,bands,edges,gains):
    y=signal.sosfilt(signal.butter(3,bands,btype='bandpass',fs=HZ,output='sos'),x)
    y*=np.interp(np.arange(len(x))/HZ,edges,gains)
    return y/max(np.max(np.abs(y)),.00001)
def inserts():
    hiss=soften(cut('pulse',5.979,6.227,.71),[3100.,9400.],[0,.018,.139,.324],[0,1,.66,0])
    release=cut('rig',.423,.593,1.4)
    export('inject',blend((hiss,1.),(release,.18)))
    wick=soften(cut('weather',8.,9.98,.92),[349.,2401.],[0,.036,.101,.245,.95,1.33,1.46,1.71,1.88,2.14],[0,.49,1,.27,.16,.21,.14,.19,.12,0])
    spark=soften(cut('pulse',7.516,7.839,.81),[910.,8260.],[0,.014,.08,.35],[0,1,.18,0])
    export('wick',blend((wick,1.),(spark,.60)))
inserts()
if '--inserts-only' in sys.argv:sys.exit(0)
for k,recipe in shots.items():export(k,cut(*recipe))
export('reload',blend((cut('swap',1.64,2.04,.94),.64),(cut('swap',4.70,5.76,1.18,.14),1.),(cut('swap',6.08,6.68,1.10,1.0),.98)))
export('finalshot',blend((cut('breach',1.468,2.88,.88),1.),(cut('last',.0,1.64,.91,.024),.48),(cut('breach',5.98,7.,.64,.189),.16)))
export('emp',blend((cut('pulse',5.419,7.17,1.19),1.),(cut('shatter',5.47,6.19,.84,.075),.84)))
export('fall',blend((cut('fall',.43,1.3,.81),.91),(cut('gear',2.05,2.83,1.14,.039),.36)))
export('drop',blend((cut('floor',8.61,9.77,.84),1.),(cut('swap',5.34,5.92,.89,.23),.47)))
wavfile.write(USER/'edit_fx.wav',HZ,np.int16(np.clip(np.concatenate(review),-.999,.999)*32767))
# End and start sit on adjacent source samples on every wrapped bed.
for name,src,duration,lap in [('night','weather',15.,1.6),('vent','air',14.,1.5),('title','theme',30.,2.8),('action','revenge',32.,1.65),('deep','under',35.,1.72),('loss','regret',39.,2.47)]:
    x=read(src)
    start=int((.48 if src in ['weather','air','theme'] else 1.23)*HZ)
    clip=x[start:start+round((duration+lap)*HZ)]
    export(name,wrap(clip,lap),True)
