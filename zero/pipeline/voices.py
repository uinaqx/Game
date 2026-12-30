"""Trim the performances in dialogue.py, normalize, correct register and mix comms.

The project includes all final takes. This optional editor requires the private
source WAVs, scipy, praat-parselmouth and ffmpeg. No voice identity is shipped.
"""
import json, os, sys, subprocess
from pathlib import Path
from functools import lru_cache
import numpy as np
from scipy.io import wavfile
from scipy import signal
from dialogue import plan
from screenplay import takes, GAME
import parselmouth as pm
SOURCES=Path(sys.argv[1])
PREVIEW=SOURCES/'review'
PREVIEW.mkdir(exist_ok=True)
rows={k['uid']:k for k in takes()}
TAKES=plan()
TARGET=GAME/'voice'
TARGET.mkdir(exist_ok=True)
RATE=24000
def level(x):return np.sqrt(np.mean(x*x)+1e-13)
@lru_cache(maxsize=3)
def read(k):
    sr,x=wavfile.read(SOURCES/(k+'.wav'))
    assert sr==48000 and x.ndim==2
    y=signal.resample_poly(x.mean(axis=1)/32768.,1,2)
    return signal.sosfilt(signal.butter(2,64.,fs=RATE,btype='high',output='sos'),y)
def clean(x):
    n=240
    energy=np.sqrt(np.mean(x[:len(x)//n*n].reshape(-1,n)**2,axis=1))
    live=np.flatnonzero(energy>max(.000035,.008*energy.max()))
    a,b=max(0,live[0]-4),min(len(x)//n,live[-1]+9)
    x=x[:b*n].copy()
    for gap in np.flatnonzero(np.diff(live)>50)[::-1]:
        i,y=(live[gap]+24)*n,(live[gap+1]-20)*n
        env=.5-.5*np.cos(np.linspace(0,np.pi,n))
        x=np.r_[x[:i],x[i:i+n]*(1-env)+x[y-n:y]*env,x[y:]]
    return x[a*n:]
def calibrate(x,k,time):
    row=rows[k]
    role=row['role']
    snd=pm.Sound(x,sampling_frequency=RATE)
    f=snd.to_pitch(pitch_floor=82,pitch_ceiling=485)
    freq=f.selected_array['frequency']
    freq=freq[freq>0]
    pitch=float(np.median(freq)) if len(freq)>0 else 0.
    if role in ('he','du','lin'):
        target={'he':128.,'lin':106.,'du':154.}[role]
        ratio={'he':.844,'lin':.814,'du':.831}[role]
        # Retain the lower register of the unbroken, softly spoken answer.
        if k=='reply0':ratio, target=.984,119.
        elif k in ('recognise0','hold0','truth0'):ratio,target=.835,126.
        elif k=='grief0':target=161.
        elif k=='jam0':target=173.
        elif k=='rec_captain0':target=171.
        elif role=='he' and k.startswith('dinner'):target=136.
        elif role=='lin' and k.startswith('report'):target=103.
        if (pitch<164 and pitch>83 and k not in ['recognise0','hold0','truth0']):ratio=max(.963,ratio)
        if pitch==0:target=0
        try:
            x=pm.praat.call(snd,'Change gender',82.,485.,ratio,target,.98,1.0).values[0].copy()
        except pm.PraatError:
            x=signal.resample(x,round(len(x)*1.04))
    chan=row['channel']
    if chan in ('radio','archive','leak') or role=='gate':
        filt={'radio':(220,4570),'archive':(244,3710),'leak':(392,3150)}.get(chan,(225,7100))
        x=signal.sosfilt(signal.butter(2,filt,btype='bandpass',fs=RATE,output='sos'),x)
        if chan=='leak' or role=='gate':
            delay=round(RATE*.071)
            x[delay:]+=.11*x[:-delay]
    x*=.13/level(x)
    e=np.sqrt(np.maximum(1.e-12,signal.fftconvolve(x*x,np.ones(1101)/1101,mode='same')))
    x*=np.clip((.114/(e+.0006))**.41,.49,1.45)
    x=.92*np.tanh(.134*x/level(x))
    maxlen=row['seconds']+.04
    if k=='jam0':maxlen=5.33
    if k=='wire0':maxlen=2.93
    if k=='reply0':maxlen=3.40
    if k in ('water0','recognise0','hold0','grief0','wire0','reply0') and len(x)/RATE>maxlen:
        speed=len(x)/RATE/maxlen
        x=pm.praat.call(pm.Sound(x,sampling_frequency=RATE),'Lengthen (overlap-add)',74,470,1/speed).values[0].copy()
    for n,sign in [(118,1),(600,-1)]:x[::sign][:n]*=.5-.5*np.cos(np.linspace(0,np.pi,n))
    print('%-18s %-6s %.3f -> %.3f, pitch %3d'%(k,role,time,len(x)/RATE,round(pitch)))
    return x
def edit():
    # No audio is substituted for lines without usable speech. The gate's
    # biometric match appears visually, followed by its audible greeting.
    src={}
    for tag in ('read_he1','read_he3','read_du1','read_she1','read_lin1','read_lin3'):
        for r in TAKES[tag]['rows']:
            if r['uid'] not in ('doubt2','congratulate0','congratulate2'):
                src[r['uid']]=(tag,r['start']-.22,r['end']+.2)
    for r in TAKES['read_he2']['rows']:
        src[r['uid']]=('hefix',r['start']+2.27,r['end']+2.69)
    src['doubt2']=('hefix',.18,2.22)
    src['iris0']=('gateclear',3.04,4.59)
    index={}
    plays=[]
    tags={}
    for k in rows:
        if k not in src:continue
        tag,a,b=src[k]
        x=clean(read(tag)[round(a*RATE):round(b*RATE)])
        x=calibrate(x,k,len(x)/RATE)
        plays.extend([x,np.zeros(7400)])
        wav=PREVIEW/(k+'.wav')
        wavfile.write(wav,RATE,np.int16(np.clip(x,-.96,.96)*32767))
        subprocess.run(['ffmpeg','-nostdin','-y','-v','error','-i',str(wav),'-map_metadata','-1',
            '-ac','1','-ar',str(RATE),'-c:a','libvorbis','-q:a','3.1',str(TARGET/('v'+k+'.ogg'))],check=True)
        unit=RATE//25
        p=np.pad(x,(0,unit-len(x)%unit))
        env=np.sqrt(np.mean(p.reshape(-1,unit)**2,axis=1))
        chips=[int(min(99,round(e*497))) for e in env]+[0]
        r=rows[k];d=len(x)/RATE
        index[k]=[r['who'],r['text'],round(d,3),chips]
        tags.setdefault(tag,[]).append(k)
    wavfile.write(SOURCES/'cast_scene.wav',RATE,np.int16(np.clip(np.concatenate(plays),-.99,.99)*32767))
    (TARGET/'index.json').write_text(json.dumps(index,ensure_ascii=False,separators=(',',':')),encoding='utf8')
    print('Final dialogue',len(index),'of',len(rows),'archival or narrative lines, %.1fs'%sum(r[2] for r in index.values()))
if __name__=='__main__':edit()
