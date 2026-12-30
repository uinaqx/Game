"""Edit the 1.7 Sound takes. This optional pass requires the creator's private
masters. Clean game exports use the finished Vorbis cues and do not run it.
Usage: python pipeline/field_sound.py /private/takes /temporary/edit
"""
from pathlib import Path
import argparse
import numpy as np
import subprocess
from scipy import signal
from scipy.io import wavfile
import score
from action_mix import wave
MUSIC={'overture':(112,56,.18,1.5,-18.35,36),
       'suspension':(132,64,.10,.85,-18.6,36),
       'awning':(120,56,.32,1.47,-18.65,32),
       'switchyard':(124,64,.15,1.36,-18.55,38),
       'hothouse':(116,56,.51,1.26,-18.35,34),
       'headland':(136,64,.07,1.12,-18.35,33)}

def main(originals,work):
 work.mkdir(parents=True,exist_ok=True)
 for k,d in MUSIC.items():
  # score.loop needs a working copy of each take for its intermediate 32k masters.
  raw=work/(k+'.wav')
  if not raw.exists():raw.write_bytes((originals/raw.name).read_bytes())
  score.loop(work,k,d)
 a={k:wave(originals/(k+'.wav')) for k in ['longbolt','scatter','breech','belt','rapid','mist','escort']}
 def region(key,on,duration,pitch=1.,hp=34):
  data=a[key][round(48000*on):round(48000*(on+duration))]
  data=signal.sosfilt(signal.butter(2,hp,fs=48000,btype='highpass',output='sos'),data,axis=0)
  return signal.resample_poly(data,200,round(300*pitch),axis=0)
 def cue(name,layers,level,tail=.03):
  span=max(round(t*32000)+len(x) for x,t,g in layers)
  m=np.zeros((span,2))
  for x,t,gain in layers:
   b=round(t*32000)
   x=x.copy()
   x[:12]*=np.linspace(0,1,12)[:,None]
   end=min(800,len(x)//5)
   x[-end:]*=(np.linspace(1,0,end)**2)[:,None]
   m[b:b+len(x)]+=x*gain
  n=min(round(tail*32000),span//2)
  m[-n:]*=(np.linspace(1,0,n)**2)[:,None]
  m*=level/np.max(np.abs(m))
  out=score.DEST/(name+'.ogg')
  subprocess.run(['ffmpeg','-nostdin','-v','error','-y','-f','f32le','-ar','32000','-ac','2','-i','pipe:0','-c:a','libvorbis','-q:a','5','-map_metadata','-1',str(out)],input=m.astype('<f4').tobytes(),check=True)
  print(out.name,'%.3f s %.1f dB RMS'%(span/32000,20*np.log10(np.std(m))))
 # Pinch the ring in hand. The second cue starts on the simulated
 # collision, so a short throw has a shorter silence before the hiss.
 cue('rotorpass',[(region('escort',0.,12.,1.,49),.0,1.)],.794,.91)
 cue('pintab',[(region('mist',.653,.162,.863,155),.0,.98),(region('breech',4.046,.126,1.13,171),.048,.148)],.669,.024)
 cue('smokecan',[(region('mist',.781,.31,.731,98),.0,.19),(region('mist',2.07,4.654,.907,117),.143,18.4),(region('mist',2.241,3.724,.638,117),.294,11.3)],.807,.91)
 # Retain the sound of the actual receiver. Each mechanical close happens
 # later on the actor's animation clock, so cancelling a reload cancels it.
 cue('sniper',[(region('longbolt',.548,1.42,.91),0,1.),(region('rapid',.308,.101,1.15),.006,.36),(region('scatter',.63,1.71,.75),.047,.30)],.909,.36)
 cue('shotgun',[(region('scatter',.628,1.32,.99),0,1.),(region('belt',.270,.104,.89),.007,.34)],.916,.39)
 cue('boltup',[(region('breech',2.726,.405,.94,132),0,1.)],.836,.041)
 cue('boltlock',[(region('breech',4.038,.205,.91,119),0,1.)],.865)
 cue('pump',[(region('breech',5.169,.46,1.08,81),0,1.),(region('breech',6.61,.13,1.15,132),.273,.72)],.849)
 cue('beltlock',[(region('breech',.868,.66,.85,97),0,4.5),(region('breech',4.028,.31,.779,87),.036,.72)],.871)
 for i,(t,w) in enumerate([(.273,.102),(1.876,.105),(4.728,.316)]):
  tail=region('belt',4.852,.52,.97+i*.015)
  cue('lightmg'+str(i+1),[(region('belt',t,w,.925+.013*i),0,1.),(tail,.072,.59)],.873,.24)
  cue('compact'+str(i+1),[(region('rapid',.31,.137,.96+i*.025),0,1.),(region('belt',t,min(.089,w),1.21),.002,.41)],.873,.041)
if __name__=='__main__':
 p=argparse.ArgumentParser()
 p.add_argument('originals',type=Path);p.add_argument('work',type=Path)
 main(**vars(p.parse_args()))
