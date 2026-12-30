"""Offline edit of eight original Sound effects sessions. No dialog or music.
Usage: python pipeline/fortress_sound.py /path/to/takes /path/to/v1.3/game/sound
The second directory contains the dry Foley tracks, before this pass. This
only builds the new and revised effects; the game ships the rendered Oggs.
"""
import argparse
import subprocess
from functools import lru_cache
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('studio',type=Path)
parser.add_argument('dry',type=Path)
parser.add_argument('--out',type=Path,default=Path(__file__).resolve().parents[1]/'game/sound')
args=parser.parse_args()
args.out.mkdir(exist_ok=True,parents=True)
assert args.dry.resolve()!=args.out.resolve(),"Give the original, unprocessed source directory"
written=[]
def frames(t): return round(t*SR)
@lru_cache
def session(k):
    rate,x=wavfile.read(args.studio/(k+'.wav'))
    return signal.resample_poly(x.mean(axis=1)/32768.,SR,rate)
@lru_cache
def dry(k):
    raw=subprocess.check_output(['ffmpeg','-loglevel','error','-i',str(args.dry/(k+'.ogg')),
                                 '-ac','1','-ar',str(SR),'-f','f32le','-'])
    return np.frombuffer(raw,dtype='<f4').astype('float64')
def band(x,lo,hi):
    return signal.sosfilt(signal.butter(2,(lo,hi),fs=SR,output='sos',btype='bandpass'),x)
def detune(x,speed):
    return signal.resample_poly(x,100,round(100*speed)) if speed!=1 else x.copy()
def normal(x): return x/(max(abs(x))+.000001)
def edge(x,attack=.0008,release=.026):
    for fade,stride in ((attack,1),(release,-1)):
        n=min(frames(fade),len(x)//2)
        if n:x[::stride][:n]*=np.sin(np.linspace(.0,np.pi*.5,n))**2
    return x
def mix(*layers):
    length=max(frames(t)+len(x) for t,level,x in layers)
    y=np.zeros(length)
    for t,level,x in layers:
        i=frames(t)
        y[i:i+len(x)]+=x*level
    return y
def grab(k,start,end,speed=1,lo=52,hi=15900):
    x=detune(session(k)[frames(start):frames(end)],speed)
    return normal(edge(band(x,lo,hi),.0005,.062))
def put(name,*layers,level=.86,knee=1.35):
    assert name not in ('parry','red','charge') and name not in written
    x=normal(edge(np.tanh(normal(mix(*layers))*knee),.0006,.023))*level
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','pipe:0',
               '-map_metadata','-1','-c:a','libvorbis','-q:a','5',str(args.out/(name+'.ogg'))],
               input=x.astype('<f4').tobytes(),check=True)
    written.append(name)
    print('%-14s %5.3fs peak@%5.3fs RMS60 %.3f RMS %.3f'%(name,len(x)/SR,np.argmax(abs(x))/SR,
          np.mean(x[:frames(.06)]**2)**.5,np.mean(x**2)**.5))

# Commit the close microphone, action and pressure wave in one stream to
# keep automatic fire at 1 decoder per trigger. Room reflections stay live.
for i,speed in enumerate((1.,.976,1.042),start=1):
    k='carbine'+str(i)
    near=grab('carbine',.748,1.315,speed)
    spring=grab('handling',6.768,7.004,speed*1.22,1080)
    punch=normal(band(near[:frames(.184)],55,184))
    put(k,(0,.88,near),(.002*i,.64,dry(k)),(.001,.34,punch),(.022,.19,spring),
        level=.893,knee=1.48)
    k='sidearm'+str(i)
    snap=grab('pistol',.188,.66,speed) if i!=2 else grab('pistol',4.058,4.578,.95)
    slide=grab('handling',.861,1.033,1.13/speed,680)
    put(k,(0,1.,snap),(.002,.58,dry(k)),(.027+i*.003,.255,slide),
        (.006,.245,normal(band(snap[:frames(.154)],101,297))),level=.894,knee=1.55)
put('deckshot',(0,.81,dry('deckshot')),(0,.79,grab('carbine',.748,1.12,.77,40,11300)),
    (.042,.33,grab('handling',6.769,6.957,.79,310)),level=.9,knee=1.68)
put('muffled',(0,.89,dry('muffled')),(0,.245,grab('pistol',4.062,4.25,.856,95,1450)),
    (.035,.24,grab('handling',.865,.995,1.23,775)),level=.874)
# Fire control, contact and magazine Foley follow the actual animation
# phases in combat/soundscape.gd, even on an interrupted reload.
for name,start,end,speed,blend in [('unseat',.696,.858,.87,.66),('insert',4.539,4.882,.84,.83),
                       ('closebolt',6.770,7.062,1.02,.77),('latchback',.862,1.061,1.03,.75),
                       ('holdgun',2.886,3.279,1.04,.75),('switch',4.232,4.724,1.13,.73)]:
    put(name,(0,blend,grab('handling',start,end,speed,100)),(.003,.63,dry(name)),level=.849,knee=1.63)
put('pickup',(0,.54,grab('handling',2.895,3.34,.88)),(.104,.58,grab('handling',.69,1.16,1.1)),
    (.365,.92,grab('handling',6.768,7.175,.92)))
put('ironstep',(0,.9,grab('treads',.341,.88,.995)),(.03,.24,grab('treads',1.427,1.787,.864)))
put('ironstep_b',(0,.81,grab('treads',4.836,5.324,1.04)),(.018,.32,grab('treads',6.067,6.48,.91)))
# Blade and bullet responses sit behind the original perfect-parry sound.
put('blade_bind',(0,.86,grab('iron',.146,.893,.864,146)),(.016,.57,grab('iron',4.054,5.116,.93,258)))
put('slug_turn',(0,.75,grab('iron',2.094,2.694,1.22,270)),(.026,.68,grab('skip',.056,1.261,1.11,725)))
put('glance',(0,.84,grab('skip',.058,.886,.92,790)),(.002,.34,grab('iron',5.803,6.28,1.24,226)))
put('release_lock',(0,.85,grab('lock',2.38,2.927,1.17)),(.109,.63,grab('lock',5.358,5.924,1.23)))
put('gate_rise',(0,.75,grab('lock',1.013,1.409)),(.035,.52,grab('lock',3.725,4.725,1.25,89,8830)),
    (.457,.835,grab('lock',5.359,6.261,.87)))
put('scan_ok',(0,.6,grab('reader',.793,1.135,1.22)),(.08,.49,grab('reader',5.269,5.998,1.11,310,10700)),
    (.282,.47,grab('lock',.355,.702)))
put('pad_press',(0,.82,grab('reader',4.419,4.659,1.12,205)),(.017,.24,grab('reader',4.739,4.867,.86)))
put('pad_deny',(0,.59,grab('lock',.355,.575,1.13)),(.024,.64,grab('reader',5.572,5.812,.745,270,6600)),
    (.15,.55,grab('reader',5.475,5.695,.66,375,7290)))
put('detent',(0,.72,grab('reader',6.086,6.301,.898)),(.025,.51,grab('handling',.861,1.02,1.08,520)))
print('Edited',len(written),'effects.')
